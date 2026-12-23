-- Bottom-right stacked-card notification toast. `show` clones the template, arrives it as the
-- front card, then re-seats every older card one layer back so the stack always reads like a
-- physical pile of cards rather than a list. There is no UIListLayout here on purpose: a list
-- owns the position (and often the size) of what it stacks, which would fight every re-seat tween
-- below on the very next layout pass.
--
-- The ScreenGui and container are built once, the first time any client requires this module; Luau
-- caches the module table per client, so every later require anywhere shares the same stack without
-- the callers having to coordinate.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Panels = require(ReplicatedStorage.UI:WaitForChild("Panels"))
local Kit = require(ReplicatedStorage.UI:WaitForChild("Kit"))

local HOLD_TIME = 4 -- unchanged from the old list version: time a card stays fully readable
local ARRIVAL_TIME = 0.22
local RESEAT_TIME = 0.18
local EXPIRE_TIME = 0.18
local MAX_VISIBLE = 3
-- 420x100 was sized for copy this card never carries: a gain toast is one title word and one short
-- line ("+7 Spraypaint"). 280x64 is the smallest size the Notification template's labels still read
-- well at -- checked live against TitleLabel/MessageLabel's own layout.
local CARD_WIDTH = 280
local CARD_HEIGHT = 64
-- A card carrying a detail line (e.g. the kill toast's "+15 EXP" under "+5 Spraypaint") grows by one
-- line. Cards anchor bottom-right, so the extra height extends upward and the stack offsets still hold.
local DETAIL_LINE_HEIGHT = 20
local DETAIL_ICON_SIZE = 20 -- an icon inside a line (the second one; the first is the card's logo)
local LOGO_SIZE = 34 -- 2026-12-01 (developer: "The logos for the notification is too small"): the first icon fills the badge
local ERROR_RED = Color3.fromRGB(255, 82, 96)
local ERROR_TITLE = Color3.fromRGB(255, 130, 130)
local DEPTH_Y_STEP = 10 -- each older card sits this much higher than the one in front of it
local DEPTH_INSET_STEP = 14 -- ...and this much narrower on each side
local ARRIVAL_OFFSET_X = 40 -- new/expiring cards travel this far past their resting X
local RIGHT_MARGIN = 20
-- The ammo/weapon HUD moved to middle-right (see GuiController), so bottom-right belongs to this
-- stack alone now -- the margin only has to clear the screen edge, not dodge another HUD element.
local BOTTOM_MARGIN = 24

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local guiTemplates = ReplicatedStorage:WaitForChild("GuiTemplates")

local gui = Instance.new("ScreenGui")
gui.Name = "NotificationGui"
-- Every GUI in this game opts out of respawn reset. It matters more here than most: this module is
-- required once and holds a reference to the container below, which a reset would destroy and leave
-- every later notification parented to nothing.
gui.ResetOnSpawn = false
-- Instance.new("ScreenGui") defaults to ZIndexBehavior.Global, under which EVERY descendant is sorted
-- by its absolute ZIndex rather than drawn with its parent. `reseat` gives each card a ZIndex of
-- MAX_VISIBLE + 1 - depth (4/3/2) to stack the depths, and the Notification template's own children sit
-- at ZIndex 1 (TitleLabel, MessageLabel) and 2 (AccentEdge) -- so under Global a card's opaque
-- background painted straight over its own text. Measured: title bounds 88.5x15 at TextTransparency 0,
-- fully rendered and completely hidden. That is the reported blank card, and it is why a RECEDED card
-- still showed faint text (its background dims to 0.3/0.6, so the text bleeds through) while the front
-- card at 0.00 showed none at all -- the detail that made this look like a transparency bug for two
-- rounds when it was never one.
--
-- Sibling is the behaviour this layout assumes: a subtree draws with its parent, and ZIndex orders
-- SIBLINGS -- so the cards still stack by depth under the container, and each card's content draws
-- above its own background.
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
-- in front of every GUI (2026-12-01): an error shows while the panel that caused it is still open. Round 2 ("Notifications
-- is behind every GUI"): 30 sat under the crate screen (40) and its stage (45), tied with the garage (30) and under the
-- effect layers (IconFx 60, UiParticles 90, PuzzleFx 100); 200 is above every ScreenGui in the game.
gui.DisplayOrder = 200
gui.Parent = playerGui

-- UIScaleController skips any ScreenGui that already ships its own UIScale ("a GUI that already
-- ships its own UIScale owns its own scaling policy") -- this card is already sized to read well,
-- so it opts out rather than being blown up to match its widest offset-sized sibling on wide screens.
local uiScale = Instance.new("UIScale")
uiScale.Scale = 1
uiScale.Parent = gui

local container = Instance.new("Frame")
container.Name = "Container"
container.BackgroundTransparency = 1
container.AnchorPoint = Vector2.new(1, 1)
container.Position = UDim2.new(1, -RIGHT_MARGIN, 1, -BOTTOM_MARGIN)
container.Size = UDim2.fromOffset(CARD_WIDTH, CARD_HEIGHT + DEPTH_Y_STEP * (MAX_VISIBLE - 1))
container.Parent = gui

-- UI 2.0 (2026-12-19, boards 03 and 04): bottom right on PC; on touch top right under the minimap, since the thumbs own
-- the bottom right (UI.HudLayout).
local HudLayout = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("HudLayout"))
local function placeContainer()
	local at, scale = HudLayout.toasts()
	uiScale.Scale = scale
	HudLayout.place(container, at)
end
HudLayout.changed:Connect(placeContainer)
task.defer(placeContainer)

local ARRIVE_INFO = TweenInfo.new(ARRIVAL_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local RESEAT_INFO = TweenInfo.new(RESEAT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local EXPIRE_INFO = TweenInfo.new(EXPIRE_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.In)

-- Newest-first: stack[1] is always the front card (depth 0, full detail, highest ZIndex).
local stack = {}

-- Depth 0 is the front card at full width; each step back is narrower (inset on both sides) and
-- higher (peeking out above the card in front), with `dim` fading the whole card -- background and
-- content together (see reseat) -- so a receded card reads as fainter, never as a blank plate with
-- its text switched off underneath a background that is still most of the way opaque.
local function depthGeometry(depth: number, height: number?)
	local inset = DEPTH_INSET_STEP * depth
	local position = UDim2.new(1, -inset, 1, -DEPTH_Y_STEP * depth)
	local size = UDim2.fromOffset(CARD_WIDTH - inset * 2, height or CARD_HEIGHT)
	local dim = math.min(depth * 0.3, 0.6)
	return position, size, dim
end

local function reseat(card, depth: number, tweenInfo: TweenInfo)
	local position, size, dim = depthGeometry(depth, card.height)
	-- ZIndex isn't tweenable and doesn't need to be: siblings under the same parent (the
	-- container) already draw in ZIndex order, so setting it once here is enough.
	card.instance.ZIndex = MAX_VISIBLE + 1 - depth

	-- Content shares the background's own `dim` instead of snapping straight to hidden. Live-measured
	-- (two cards fired back to back): the old snap left a depth-1 card at 70% opaque with title and
	-- message both at full transparency -- a large, blank-looking plate. That is the reported bug.
	local contentTransparency = dim

	TweenService:Create(card.instance, tweenInfo, {
		Position = position,
		Size = size,
		BackgroundTransparency = dim,
	}):Play()
	TweenService:Create(card.titleLabel, tweenInfo, { TextTransparency = contentTransparency }):Play()
	TweenService:Create(card.messageLabel, tweenInfo, { TextTransparency = contentTransparency }):Play()
	TweenService:Create(card.accentEdge, tweenInfo, { BackgroundTransparency = contentTransparency }):Play()
	if card.detailLabel then
		TweenService:Create(card.detailLabel, tweenInfo, { TextTransparency = contentTransparency }):Play()
	end
	for _, icon in card.icons do
		TweenService:Create(icon, tweenInfo, { ImageTransparency = contentTransparency }):Play()
	end
end

-- Re-seats every card except `skipIndex` (the one arriving or leaving under its own tween).
local function reflow(tweenInfo: TweenInfo, skipIndex: number?)
	for index, card in ipairs(stack) do
		if index ~= skipIndex then
			reseat(card, index - 1, tweenInfo)
		end
	end
end

local function expireAndDestroy(card)
	if card.dead then
		return
	end
	card.dead = true

	local position = card.instance.Position + UDim2.fromOffset(ARRIVAL_OFFSET_X, 0)
	local tween = TweenService:Create(card.instance, EXPIRE_INFO, {
		Position = position,
		BackgroundTransparency = 1,
	})
	TweenService:Create(card.titleLabel, EXPIRE_INFO, { TextTransparency = 1 }):Play()
	TweenService:Create(card.messageLabel, EXPIRE_INFO, { TextTransparency = 1 }):Play()
	TweenService:Create(card.accentEdge, EXPIRE_INFO, { BackgroundTransparency = 1 }):Play()
	if card.detailLabel then
		TweenService:Create(card.detailLabel, EXPIRE_INFO, { TextTransparency = 1 }):Play()
	end
	for _, icon in card.icons do
		TweenService:Create(icon, EXPIRE_INFO, { ImageTransparency = 1 }):Play()
	end
	tween.Completed:Connect(function()
		card.instance:Destroy()
	end)
	tween:Play()
end

local NotificationController = {}

-- `title` is the acid headline on the plate. It is optional so every existing single-argument call
-- keeps working unchanged; the Figma plate always shows one, so there is a default rather than a
-- blank line. Split out of the old `show` so `show` itself can queue instead of drawing while a
-- panel is open, with callers none the wiser.
-- A line of card text, optionally led by an icon. `message` accepts this or a plain string, so every
-- existing string caller is unchanged; `detail` is always one of these.
export type Line = { text: string, icon: string?, iconColor: Color3? }
export type Detail = Line

-- Puts an icon in the label's left margin and moves the label right to make room -- the same on the
-- message line and the detail line, so icon-led lines always align with each other.
-- 2026-12-01 (GUI icons): an icon from the full-colour Flow set (ReplicatedStorage.UI.Icons) shows untinted (a tint
-- multiplies it dark) and plays its move as the card comes in (IconOnShow, IconFxBinder). Older white glyphs still tint.
local flowIconName: { [string]: string } = {}
for name, id in require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Icons")) :: any do
	flowIconName[id] = name
end

local function prependIcon(instance: Frame, label: TextLabel, line: Line): ImageLabel
	local icon = Instance.new("ImageLabel")
	icon.Name = label.Name .. "Icon"
	icon.BackgroundTransparency = 1
	icon.Image = line.icon :: string
	local flow = flowIconName[line.icon :: string]
	if flow then
		icon:SetAttribute("IconName", flow)
		icon:SetAttribute("IconOnShow", true)
	else
		icon.ImageColor3 = line.iconColor or label.TextColor3
	end
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Size = UDim2.fromOffset(DETAIL_ICON_SIZE, DETAIL_ICON_SIZE)
	icon.Position = UDim2.fromOffset(
		label.Position.X.Offset,
		label.Position.Y.Offset + (label.Size.Y.Offset - DETAIL_ICON_SIZE) / 2
	)
	icon.ZIndex = label.ZIndex
	icon.Parent = instance
	label.Position += UDim2.fromOffset(DETAIL_ICON_SIZE + 4, 0)
	label.Size -= UDim2.fromOffset(DETAIL_ICON_SIZE + 4, 0)
	return icon
end

-- The detail line is built here rather than added to the template, so a card without one is the
-- template exactly as authored. It copies MessageLabel's font, size and colour and sits one line below
-- it, and the accent edge is stretched to cover both lines. Cloned before the message line takes its
-- own icon, so both lines start from the same margin.
local function addDetail(instance: Frame, detail: Detail): TextLabel
	local message = instance.MessageLabel :: TextLabel
	local label = message:Clone()
	label.Name = "DetailLabel"
	label.Text = detail.text
	label.Position += UDim2.fromOffset(0, DETAIL_LINE_HEIGHT)
	label.Parent = instance

	local edge = instance.AccentEdge :: Frame
	edge.Size += UDim2.fromOffset(0, DETAIL_LINE_HEIGHT)
	return label
end

-- How much taller than its one-line box a message wraps to at the label's width (0 when it fits).
-- Long heist lines (a 20-character name "is robbing the News Station.") wrap to two lines at 240 px.
-- Measured with markup, so a bold name counts at its bold width; a failed measure grows nothing.
local function wrapExtra(label: TextLabel): number
	local params = Instance.new("GetTextBoundsParams")
	params.Text = label.Text
	params.Font = label.FontFace
	params.Size = label.TextSize
	-- The kit's text padding (GUI revamp 2026-12-01) narrows the box the text wraps in: measure inside it.
	local pad = label:FindFirstChildWhichIsA("UIPadding")
	local padX = if pad then pad.PaddingLeft.Offset + pad.PaddingRight.Offset else 0
	local padY = if pad then pad.PaddingTop.Offset + pad.PaddingBottom.Offset else 0
	params.Width = label.Size.X.Offset - padX
	params.RichText = label.RichText
	local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, params)
	if not ok then
		return 0
	end
	return math.max(0, math.ceil(bounds.Y) - (label.Size.Y.Offset - padY))
end

-- The card's badge (AccentEdge) shows the first icon big (the logo) in place of its "!" on a navy square; an error card's
-- badge is red. Swapped once the kit has skinned the badge (KitSkinner, a frame after the card is parented).
local function restyleBadge(edge: Frame, piece: string, tint: Color3)
	task.spawn(function()
		local waited = 0
		while edge.Parent and not edge:GetAttribute("KitPiece") and waited < 2 do
			waited += task.wait()
		end
		if not edge.Parent then
			return
		end
		Kit.set(edge, piece)
		local skin = edge:FindFirstChild("KitSkin")
		if skin and skin:IsA("ImageLabel") then
			skin.ImageColor3 = tint
		end
	end)
end

local function addLogo(edge: Frame, line: Line): ImageLabel
	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.BackgroundTransparency = 1
	logo.AnchorPoint = Vector2.new(0.5, 0.5)
	logo.Position = UDim2.fromScale(0.5, 0.5)
	logo.Size = UDim2.fromOffset(LOGO_SIZE, LOGO_SIZE)
	logo.ScaleType = Enum.ScaleType.Fit
	logo.Image = line.icon :: string
	local flow = flowIconName[line.icon :: string]
	if flow then
		logo:SetAttribute("IconName", flow)
		logo:SetAttribute("IconOnShow", true)
	elseif line.iconColor then
		logo.ImageColor3 = line.iconColor
	end
	logo.ZIndex = 3
	logo.Parent = edge
	local mark = edge:FindFirstChild("Mark")
	if mark and mark:IsA("TextLabel") then
		mark.Text = ""
	end
	return logo
end

local function displayNow(message: string | Line, title: string?, detail: Detail?, isError: boolean?)
	-- a card slides in: the house Notify, Alert for an error (2026-12-09 evening, the sound pass)
	pcall(function()
		require(game:GetService("ReplicatedStorage").UI.Sounds).play(if isError then "Alert" else "Notify")
	end)
	local template = guiTemplates:WaitForChild("Notification")
	local instance = template:Clone()
	instance.Name = "Card"
	instance.AnchorPoint = Vector2.new(1, 1)
	local messageLine: Line = if typeof(message) == "table" then message else { text = message }
	instance.MessageLabel.Text = messageLine.text
	instance.TitleLabel.Text = title or (if isError then "CAN'T DO THAT" else "NOTICE")
	local icons: { ImageLabel } = {}
	local detailLabel, detailIcon
	-- the first icon is the logo in the badge; a second one (the detail line's, when the message has its own) stays inline
	local logoLine: Line? = if messageLine.icon then messageLine elseif detail and detail.icon then detail else nil
	if detail then
		detailLabel = addDetail(instance, detail)
		if detail.icon and logoLine ~= detail then
			detailIcon = prependIcon(instance, detailLabel, detail)
			table.insert(icons, detailIcon)
		end
	end
	local edge = instance.AccentEdge :: Frame
	if logoLine then
		table.insert(icons, addLogo(edge, logoLine))
	end
	if isError then
		instance.TitleLabel.TextColor3 = ERROR_TITLE
		restyleBadge(edge, "SlotWhite", ERROR_RED)
	elseif logoLine then
		restyleBadge(edge, "SquareNavy", Color3.new(1, 1, 1))
	end
	-- A message that wraps grows the card by the extra lines (upward, like the detail line); the detail
	-- line moves down with it so the two never overlap.
	local extra = wrapExtra(instance.MessageLabel)
	if extra > 0 then
		instance.MessageLabel.Size += UDim2.fromOffset(0, extra)
		instance.AccentEdge.Size += UDim2.fromOffset(0, extra)
		if detailLabel then
			detailLabel.Position += UDim2.fromOffset(0, extra)
		end
		if detailIcon then
			detailIcon.Position += UDim2.fromOffset(0, extra)
		end
	end
	instance.Parent = container

	local card = {
		instance = instance,
		titleLabel = instance.TitleLabel,
		messageLabel = instance.MessageLabel,
		accentEdge = instance.AccentEdge,
		detailLabel = detailLabel,
		icons = icons,
		height = (if detail then CARD_HEIGHT + DETAIL_LINE_HEIGHT else CARD_HEIGHT) + extra,
		dead = false,
		expireThread = nil,
	}

	-- Start off-screen to the right and fully transparent -- content included, so it doesn't
	-- flash into view a frame before the tween below catches up with it.
	local restPosition, restSize = depthGeometry(0, card.height)
	instance.Position = restPosition + UDim2.fromOffset(ARRIVAL_OFFSET_X, 0)
	instance.Size = restSize
	instance.BackgroundTransparency = 1
	card.titleLabel.TextTransparency = 1
	card.messageLabel.TextTransparency = 1
	card.accentEdge.BackgroundTransparency = 1
	if detailLabel then
		detailLabel.TextTransparency = 1
	end
	for _, icon in icons do
		icon.ImageTransparency = 1
	end

	table.insert(stack, 1, card)
	reseat(card, 0, ARRIVE_INFO)
	reflow(RESEAT_INFO, 1)

	-- A fourth card pushes the oldest (now past MAX_VISIBLE, at the tail) out immediately --
	-- always the tail, since every card shares the same HOLD_TIME and so always expires FIFO.
	while #stack > MAX_VISIBLE do
		local evicted = table.remove(stack)
		if evicted.expireThread then
			task.cancel(evicted.expireThread)
			evicted.expireThread = nil
		end
		expireAndDestroy(evicted)
	end

	card.expireThread = task.delay(ARRIVAL_TIME + HOLD_TIME, function()
		card.expireThread = nil
		local index = table.find(stack, card)
		if not index then
			return
		end
		table.remove(stack, index)
		reflow(RESEAT_INFO)
		expireAndDestroy(card)
	end)
end

-- Held back while a panel is open -- the weapon shop's own BUY button sits directly under this
-- stack (measured, not guessed). Capped so a long shopping trip cannot grow this unbounded; the
-- OLDEST is dropped on overflow, since a player who shopped for ten minutes wants their recent
-- gains shown, not the first ones from when they walked in.
local QUEUE_CAP = 8
local FLUSH_STAGGER = 0.12 -- seconds between cards on flush, so they arrive in sequence, not a dump
local queue: { { message: string | Line, title: string?, detail: Detail? } } = {}
local flushThread: thread? = nil

local function stopFlush()
	if flushThread then
		task.cancel(flushThread)
		flushThread = nil
	end
end

local function flushQueue()
	stopFlush()
	flushThread = task.spawn(function()
		while #queue > 0 do
			local entry = table.remove(queue, 1)
			displayNow(entry.message, entry.title, entry.detail)
			if #queue > 0 then
				task.wait(FLUSH_STAGGER)
			end
		end
		flushThread = nil
	end)
end

-- A panel reopening mid-flush cancels this thread via stopFlush; whatever flushQueue had not yet
-- pulled off `queue` is simply still sitting there, so it re-flushes on the next close for free.
Panels.onChanged(function(current: string?)
	if current == nil then
		flushQueue()
	else
		stopFlush()
	end
end)

-- `message` is text, or a Line to lead it with an icon. `detail` is optional too: a second line under
-- the message. Omitted, the card is the template as authored.
function NotificationController.show(message: string | Line, title: string?, detail: Detail?)
	if Panels.current() ~= nil then
		table.insert(queue, { message = message, title = title, detail = detail })
		if #queue > QUEUE_CAP then
			table.remove(queue, 1) -- oldest dropped, newest kept -- see cap comment above
		end
		return
	end
	displayNow(message, title, detail)
end

-- An error the player has to see now (2026-12-01, developer: "When there's an error like low money to purchase, make it
-- red, turn it into a notification that comes from the bottom right side"): a red card in front of every panel, never
-- held back for one (the panel that caused it is usually the one open). `message` may lead with an icon (the logo).
function NotificationController.error(message: string | Line, title: string?)
	displayNow(message, title, nil, true)
end

-- The money one, said the same way everywhere: how much more is needed, with the cash logo.
function NotificationController.notEnoughCash(missing: number?)
	local Icons = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Icons")) :: any
	local text = "You don't have enough cash."
	if missing and missing > 0 then
		local grouped = tostring(math.ceil(missing)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
		text = "You need $" .. (grouped:gsub("^,", "")) .. " more."
	end
	displayNow({ text = text, icon = Icons.Cash }, "NOT ENOUGH CASH", nil, true)
end

return NotificationController

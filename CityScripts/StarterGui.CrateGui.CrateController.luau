-- Weapon crates (developer, 2026-11-20 evening; rebuilt 2026-11-30 from the Claude Design board "Weapon Crate Roll").
-- Opened from the weapon panel (CRATES on an unowned weapon fires ReplicatedStorage.Gacha.OpenCrates). Four pages in
-- one panel, never on screen together:
--   Select     the two crates with their odds, the wallet and the pity bars
--   Rolling    the strip races past the marker and eases onto the prize, one tick per card; TAP TO SKIP
--   Reveal     one roll: rays and a glow in the prize's rarity colour, the card zooms in and flips face up
--   TenReveal  ten rolls: face-down cards flip one at a time; tap a card to flip it early, REVEAL ALL for the rest
-- Registered with UI.Panels (one panel at a time, the HUD hidden) and MenuFovBlur (the world blurs behind it, like
-- every menu). The server (GachaService) draws and grants; this only shows. Built in Edit (StarterGui.CrateGui): the
-- Panel with its four pages, and CardTemplate (cloned for the strip and the ten grid). Fitted to the screen by
-- UIScaleController like every panel.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Gacha.Config)
local Effects = require(ReplicatedStorage.UI.Effects)
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
-- 2026-12-01 (developer: "Add money logo on every cash GUI indicator"): the cash icon right before every cash price
local CashIcon = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("CashIcon"))
local MenuFovBlur = require(ReplicatedStorage.Modules.MenuFovBlur)
local Panels = require(ReplicatedStorage.UI.Panels)
local Sounds = require(ReplicatedStorage.UI.Sounds)
local UITheme = require(ReplicatedStorage.SharedSystems.UITheme)
local Kit = require(ReplicatedStorage.UI.Kit)
local WeaponPose = require(ReplicatedStorage.UI.WeaponPose)
local UiParticles = require(ReplicatedStorage.UI.UiParticles)
local CrateStage = require(ReplicatedStorage.Gacha:WaitForChild("CrateStage"))
-- diagonal (2026-12-01, developer: "make all the weapon images diagonal")
local WeaponIcons = require(ReplicatedStorage.UI.WeaponIconsDiagonal) :: { [string]: string }
-- Crew B3 (2026-12-06): the same screen opens the recruit crate (the RECRUITS tab): the weapon crate's prices, odds and
-- pity rules with its own keys, pity counters and free rolls (player attributes Crew*, server Crew.RosterService). A
-- recruit result carries its character (key, name, role, plus, minus, stars) where a weapon result carries `weapon`;
-- until the portraits (crew B6) its art is its letters (`badge`, added here for the cards and the 3D stage).
local CrewConfig = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Config"))
-- (2026-12-08, crew polish: the portraits came; the letters stay only while a look is missing)
local CrewPortrait = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Portrait"))
local KINDS = {
	Weapons = { remotes = ReplicatedStorage.Gacha.Remotes, attr = "Gacha", products = Config.KEY_PRODUCTS, banner = "WEAPON CRATES", crate = "CRATE" },
	Recruits = { remotes = ReplicatedStorage.Crew:WaitForChild("Remotes"), attr = "Crew", products = CrewConfig.KEY_PRODUCTS, banner = "RECRUITS", crate = "RECRUIT" },
}
local kind = KINDS.Weapons
local setKind: (string) -> ()
local function titleOf(result: any): string
	return result.weapon or result.name or "?"
end
local catalog = ReplicatedStorage.Weapons:WaitForChild("Catalog")
local player = Players.LocalPlayer

local gui = script.Parent
local panel = gui:WaitForChild("Panel")
local cardTemplate = gui:WaitForChild("CardTemplate")
local pages = {
	Select = panel:WaitForChild("Select"),
	Rolling = panel:WaitForChild("Rolling"),
	Reveal = panel:WaitForChild("Reveal"),
	TenReveal = panel:WaitForChild("TenReveal"),
}
local selectPage, rollingPage, revealPage, tenPage = pages.Select, pages.Rolling, pages.Reveal, pages.TenReveal
local standard = selectPage:WaitForChild("Standard")
local premium = selectPage:WaitForChild("Premium")
local message = selectPage:WaitForChild("Message") :: TextLabel
local pityRow = selectPage:WaitForChild("Pity")
local subtitle = rollingPage:WaitForChild("Subtitle") :: TextLabel
local revealCard = revealPage:WaitForChild("Card") :: Frame
local rays = revealPage:WaitForChild("Rays") :: Frame
local grid = tenPage:WaitForChild("Grid")
local tenCount = tenPage:WaitForChild("Count") :: TextLabel
local tenSummary = tenPage:WaitForChild("Summary") :: TextLabel
local revealAll = tenPage:WaitForChild("RevealAll") :: TextButton

local ACCENT, MUTED, LINE = UITheme.Color.accent, UITheme.Color.muted, UITheme.Color.line
local REVEAL_SIZE = revealCard.Size
local FLIP_IN = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local FLIP_OUT = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local PULSE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
local FLIP_GAP = 0.35
local RARITY_RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }

local isOpen = false
local busy = false -- a roll is waiting on the server or spinning
local generation = 0 -- bumped by a new roll, DONE and closing, so an older roll's animations stop touching the UI
local skipRequested = false
local lastRoll = { count = 1, crate = "Standard" }
local raysTween: Tween? = nil

-- 2026-12-01 (developer: "There's no transitions between changing frames such as changing the page ... add
-- interactive transitions"): the page shown drifts out as the next drifts in (UI.Transitions.swap); a closed panel
-- just switches.
local PageTransitions = require(ReplicatedStorage.UI:WaitForChild("Transitions"))
local PAGE_ORDER = { Select = 1, Rolling = 2, Reveal = 3, TenReveal = 3 }
local function showPage(name: string)
	local from: GuiObject? = nil
	for key, page in pages do
		if key ~= name and page.Visible then
			from = page
		end
	end
	if panel.Visible and from and from.Name ~= name then
		for key, page in pages do
			if key ~= name and page ~= from then
				page.Visible = false
			end
		end
		PageTransitions.swap(from, pages[name], if (PAGE_ORDER[name] or 1) >= (PAGE_ORDER[from.Name] or 1) then 1 else -1)
		return
	end
	for key, page in pages do
		page.Visible = key == name
	end
end

-- What the shown crate's Standard roll costs now: a recruit gets dearer with each one paid for (2026-12-23, the server's
-- Crew.Config.recruitPrice as player attributes); a weapon does not.
local function rollPrice(count: number): number
	local now = if kind.attr == "Crew" then player:GetAttribute(if count == 10 then "RecruitPriceTen" else "RecruitPrice") else nil
	return tonumber(now) or (if count == 10 then Config.TEN_ROLL_PRICE else Config.ROLL_PRICE)
end

local function commas(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function hex(color: Color3): string
	return "#" .. color:ToHex()
end

local function clear(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function bestOf(results: { any }): any
	local best = results[1]
	for _, result in results do
		if RARITY_RANK[result.rarity] > RARITY_RANK[best.rarity] then
			best = result
		end
	end
	return best
end

-------------------------------------------------------------------------------------------------- weapon art
-- The catalog icon when the weapon has one; otherwise its Blaster model in a ViewportFrame, laid along its longest
-- axis with the thinnest toward the camera (the weapon panel's detail view derives its pose the same way).
local function frameModel(view: ViewportFrame, model: Model, entry: Instance, aspect: number)
	local longLen, midLen, thinLen = WeaponPose.lay(model, entry, true) -- muzzle to the right and up
	-- Long axis now across the screen, the middle one up, the thin one toward the camera.
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local tanHalf = math.tan(math.rad(camera.FieldOfView / 2))
	local distance = math.max(midLen / 2 / tanHalf, longLen / 2 / (tanHalf * aspect)) * 1.12 + thinLen / 2
	camera.CFrame = CFrame.new(Vector3.new(0, 0, distance), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
end

-- `animated`: a recruit plays its idle with its prop, whole body (the single reveal); else a still bust (the ten grid).
local function fillArt(holder: GuiObject, weaponName: string, result: any?, animated: boolean?)
	for _, child in holder:GetChildren() do
		-- never the holder's own kit skin (KitSkin, KitBack_*): only the art put here before
		if (child:IsA("ImageLabel") or child:IsA("ViewportFrame") or child.Name == "Letters") and child.Name:sub(1, 3) ~= "Kit" then
			child:Destroy()
		end
	end
	if result and result.key and CrewPortrait.fill(holder, result.key, animated == true, if animated then 0 else 0.35) then
		return
	end
	if result and result.badge then -- a recruit whose look is missing: its letters in its rarity's colour (crew B3)
		local letters = Instance.new("TextLabel")
		letters.Name = "Letters"
		letters.BackgroundTransparency = 1
		letters.AnchorPoint = Vector2.new(0.5, 0.5)
		letters.Position = UDim2.fromScale(0.5, 0.5)
		letters.Size = UDim2.fromScale(0.7, 0.7)
		letters.Text = result.badge
		letters.TextScaled = true
		letters.TextColor3 = Config.COLORS[result.rarity] or Color3.new(1, 1, 1)
		letters.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
		letters.ZIndex = holder.ZIndex + 1
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = Color3.fromRGB(11, 14, 28)
		stroke.Parent = letters
		letters.Parent = holder
		return
	end
	-- 2026-12-01 (developer: icons "Everywhere a weapon shows"): the developer's weapon icon first
	local iconId = WeaponIcons[weaponName]
	if iconId then
		local image = Instance.new("ImageLabel")
		image.Name = "Icon"
		image.BackgroundTransparency = 1
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.Size = UDim2.fromScale(0.88, 0.88)
		image.ScaleType = Enum.ScaleType.Fit
		image.Image = iconId
		image.ZIndex = holder.ZIndex + 1
		image.Parent = holder
		return
	end
	local entry = catalog:FindFirstChild(weaponName)
	if not entry then
		return
	end
	local icon = entry:GetAttribute("iconId")
	if typeof(icon) == "string" and icon ~= "" then
		local image = Instance.new("ImageLabel")
		image.Name = "Icon"
		image.BackgroundTransparency = 1
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, 0.5)
		image.Size = UDim2.new(1, -12, 1, -12)
		image.ScaleType = Enum.ScaleType.Fit
		image.Image = icon
		image.ZIndex = holder.ZIndex
		image.Parent = holder
		return
	end
	local blaster = entry:FindFirstChild("Blaster")
	if not (blaster and blaster:IsA("Model")) then
		return
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "View"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.ZIndex = holder.ZIndex
	view.Ambient = Color3.fromRGB(225, 225, 225) -- the stylised guns are flat dark colours; this keeps them readable
	view.LightColor = Color3.fromRGB(255, 255, 255)
	view.LightDirection = Vector3.new(-0.4, -0.7, -1)
	local model = blaster:Clone()
	model.Parent = view
	local px = holder.AbsoluteSize
	frameModel(view, model, entry, if px.X > 0 and px.Y > 0 then px.X / px.Y else 1.35)
	view.Parent = holder
end

-------------------------------------------------------------------------------------------------- cards
local function paintCard(card: Frame, result: any)
	local color = Config.COLORS[result.rarity] or Color3.new(1, 1, 1)
	local nameLabel = card:FindFirstChild("NameLabel") :: TextLabel
	nameLabel.Text = titleOf(result)
	local rarityLabel = card:FindFirstChild("RarityLabel") :: TextLabel
	rarityLabel.Text = string.upper(result.rarity)
	rarityLabel.TextColor3 = color
	local dupeLabel = card:FindFirstChild("DupeLabel") :: TextLabel
	dupeLabel.Text = if result.duplicate and (result.cash or 0) > 0 then `+{commas(result.cash)} cash`
		elseif result.key and result.duplicate then string.rep("★", result.stars or 1)
		else ""
	local bar = card:FindFirstChild("Bar") :: Frame
	bar.BackgroundColor3 = color
	local edge = card:FindFirstChildOfClass("UIStroke") :: UIStroke
	edge.Color = color
	fillArt(card:FindFirstChild("Art") :: Frame, result.weapon or "", result)
end

local function makeCard(result: any, parent: Instance): Frame
	local card = cardTemplate:Clone()
	card.Name = titleOf(result)
	card.Visible = true
	card.Parent = parent
	paintCard(card, result)
	return card
end

-- Face down shows only the drawn back: the face's own card skin would peek round the back's rounded corners.
local function faceDown(card: GuiObject, back: GuiObject, down: boolean)
	back.Visible = down
	local skin = card:FindFirstChild("KitSkin")
	if skin and skin:IsA("GuiObject") then
		skin.Visible = not down
	end
end

-- Face up: squash to nothing across, swap faces (onSwap paints what the back hid), spring back. Tweens the card's own
-- Size, so a card in the ten grid sits in a slot (the grid layout sizes the slot, not the card).
local function flip(card: GuiObject, back: GuiObject, full: UDim2, onSwap: (() -> ())?)
	local squash = TweenService:Create(card, FLIP_IN, { Size = UDim2.new(0, 0, full.Y.Scale, full.Y.Offset) })
	squash:Play()
	squash.Completed:Wait()
	faceDown(card, back, false)
	if onSwap then
		onSwap()
	end
	Sounds.click():Play()
	TweenService:Create(card, FLIP_OUT, { Size = full }):Play()
end

-------------------------------------------------------------------------------------------------- single reveal
local function stopRays()
	if raysTween then
		raysTween:Cancel()
		raysTween = nil
	end
end

local function startRays(color: Color3)
	for _, ray in rays:GetChildren() do
		if ray:IsA("Frame") then
			ray.BackgroundColor3 = color
		end
	end
	stopRays()
	rays.Rotation = 0
	raysTween = TweenService:Create(rays, TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 })
	raysTween:Play()
end

local function statsText(entry: Instance?): string
	if not entry then
		return ""
	end
	local parts = {}
	for _, spec in { { "damage", "damage" }, { "rateOfFire", "rpm" }, { "magazineSize", "rounds" } } do
		local value = entry:GetAttribute(spec[1])
		if typeof(value) == "number" and value > 0 then
			table.insert(parts, `<b><font color="#FFFFFF">{math.floor(value)}</font></b> {spec[2]}`)
		end
	end
	return table.concat(parts, "     ")
end

-- `flipped`: the stage already turned the card over (2026-12-01): the page opens face up, no second flip.
local function revealSingle(result: any, myGeneration: number, flipped: boolean?)
	local color = Config.COLORS[result.rarity] or Color3.new(1, 1, 1)
	local entry = catalog:FindFirstChild(result.weapon or "")
	local heading = revealPage:FindFirstChild("Heading") :: TextLabel
	heading.Text = if result.key then (if result.duplicate then "STAR UP" else "NEW RECRUIT")
		elseif result.duplicate then "DUPLICATE" else "NEW WEAPON"
	heading.TextColor3 = color
	for _, name in { "Glow", "GlowInner" } do
		local glow = revealPage:FindFirstChild(name) :: Frame
		glow.BackgroundColor3 = color
	end
	local edge = revealCard:FindFirstChildOfClass("UIStroke") :: UIStroke
	edge.Color = color
	local bar = revealCard:FindFirstChild("Bar") :: Frame
	bar.BackgroundColor3 = color
	local rarityPill = revealCard:FindFirstChild("Rarity") :: Frame
	rarityPill.BackgroundColor3 = color
	local rarityText = rarityPill:FindFirstChild("Text") :: TextLabel
	rarityText.Text = string.upper(result.rarity)
	local category = revealCard:FindFirstChild("Category") :: TextLabel
	category.Text = if result.key then string.upper(result.role or "")
		elseif entry then tostring(entry:GetAttribute("Category") or "") else ""
	local nameLabel = revealCard:FindFirstChild("NameLabel") :: TextLabel
	nameLabel.Text = string.upper(titleOf(result))
	local stats = revealCard:FindFirstChild("Stats") :: TextLabel
	stats.Text = if result.key then `<font color="#9BE15D">{result.plus or ""}</font>     <font color="#FF9F6B">{result.minus or ""}</font>`
		else statsText(entry)
	local dupe = revealCard:FindFirstChild("Dupe") :: TextLabel
	dupe.Text = if result.duplicate and (result.cash or 0) > 0 then `{if result.key then "Max stars." else "Already owned."} +{commas(result.cash)} cash`
		elseif result.key and result.duplicate then `{string.rep("★", result.stars or 1)}  {result.stars} stars`
		elseif result.key then (if (result.slot or 0) >= 1 and result.slot <= CrewConfig.FOLLOWERS then `Crew slot {result.slot}: follows you now`
			elseif (result.slot or 0) > CrewConfig.FOLLOWERS then `Crew slot {result.slot}: stays home`
			elseif (tonumber(player:GetAttribute("CrewSlotsOpen")) or 0) == 0 then "In your roster. Crew slot 1 opens after your first score"
			else "In your roster. Your crew slots are full")
		else ""
	fillArt(revealCard:FindFirstChild("Art") :: Frame, result.weapon or "", result, true)
	local again = revealPage:FindFirstChild("Again") :: TextButton
	CashIcon.inline(again)
	local freeLeft = (tonumber(player:GetAttribute(kind.attr .. "FreeRolls")) or 0) > 0
	again.Text = if lastRoll.crate ~= "Standard" then "OPEN AGAIN  1 KEY"
		elseif freeLeft then "ROLL AGAIN  FREE"
		else `ROLL AGAIN  {commas(rollPrice(1))}`

	local back = revealCard:FindFirstChild("Back") :: Frame
	local zoom = revealCard:FindFirstChild("Zoom") :: UIScale
	faceDown(revealCard, back, not flipped)
	revealCard.Size = REVEAL_SIZE
	zoom.Scale = 0.6
	showPage("Reveal")
	startRays(color)
	if flipped then
		TweenService:Create(zoom, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		return
	end
	local grow = TweenService:Create(zoom, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	grow:Play()
	grow.Completed:Wait()
	if generation ~= myGeneration then
		return
	end
	flip(revealCard, back, REVEAL_SIZE, function()
		-- the flip's moment: the rarity's burst (developer picked "Rarity-scaled")
		UiParticles.rarityBurst(UiParticles.centreOf(revealCard), RARITY_RANK[result.rarity] or 1, color, 1, panel)
	end)
	TweenService:Create(zoom, PULSE, { Scale = 1.06 }):Play()
end

-------------------------------------------------------------------------------------------------- ten reveal
type Slot = { card: Frame, back: GuiButton, result: any, best: boolean, shown: boolean }
local slots: { Slot } = {}

local function refreshTen()
	local shown = 0
	for _, slot in slots do
		if slot.shown then
			shown += 1
		end
	end
	tenCount.Text = `<b>{shown}</b> / {#slots} revealed`
	revealAll.Visible = shown < #slots
	if shown < #slots then
		tenSummary.Text = ""
		return
	end
	local counts, cash = {}, 0
	for _, slot in slots do
		counts[slot.result.rarity] = (counts[slot.result.rarity] or 0) + 1
		cash += slot.result.cash or 0
	end
	local parts = {}
	for i = #Config.ORDER, 1, -1 do
		local rarity = Config.ORDER[i]
		if counts[rarity] then
			table.insert(parts, `<font color="{hex(Config.COLORS[rarity])}">{counts[rarity]} {string.upper(rarity)}</font>`)
		end
	end
	if cash > 0 then
		table.insert(parts, `<font color="{hex(ACCENT)}">+{commas(cash)} CASH</font>`)
	end
	tenSummary.Text = table.concat(parts, "    ")
end

local function flipSlot(slot: Slot)
	if slot.shown then
		return
	end
	slot.shown = true
	refreshTen()
	flip(slot.card, slot.back, UDim2.fromScale(1, 1), function()
		local edge = slot.card:FindFirstChildOfClass("UIStroke") :: UIStroke
		edge.Color = Config.COLORS[slot.result.rarity] or LINE
		if slot.best then
			edge.Thickness = 4
		end
		local bar = slot.card:FindFirstChild("Bar") :: Frame
		bar.Visible = true
		local rank = RARITY_RANK[slot.result.rarity] or 1
		UiParticles.rarityBurst(UiParticles.centreOf(slot.card), rank, Config.COLORS[slot.result.rarity] or Color3.new(1, 1, 1), 0.55, if rank >= 4 then panel else nil)
		if rank >= 4 then
			UiParticles.rain("Coin", Color3.new(1, 1, 1), 1.4, 22)
		end
	end)
	if RARITY_RANK[slot.result.rarity] >= 3 then
		TweenService:Create(slot.card:FindFirstChild("Pop") :: UIScale, PULSE, { Scale = 1.08 }):Play()
	end
end

local function revealTen(results: { any }, best: any, myGeneration: number, flipped: boolean?)
	clear(grid)
	table.clear(slots)
	for i, result in results do
		local holder = Instance.new("Frame")
		holder.Name = "Slot" .. i
		holder.BackgroundTransparency = 1
		holder.LayoutOrder = i
		holder.Parent = grid
		local card = makeCard(result, holder)
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position = UDim2.fromScale(0.5, 0.5)
		card.Size = UDim2.fromScale(1, 1)
		local edge = card:FindFirstChildOfClass("UIStroke") :: UIStroke
		edge.Color = LINE -- the rarity colour (edge and bar) stays hidden until the card flips
		local bar = card:FindFirstChild("Bar") :: Frame
		bar.Visible = false
		local back = card:FindFirstChild("Back") :: TextButton
		faceDown(card, back, true)
		local slot: Slot = { card = card, back = back, result = result, best = result == best, shown = false }
		table.insert(slots, slot)
		back.Activated:Connect(function()
			task.spawn(flipSlot, slot)
		end)
	end
	showPage("TenReveal")
	refreshTen()
	if flipped then
		-- the stage turned all ten over: the grid opens face up (flipSlot's own work, without the turn)
		for _, slot in slots do
			slot.shown = true
			faceDown(slot.card, slot.back, false)
			local edge = slot.card:FindFirstChildOfClass("UIStroke") :: UIStroke
			edge.Color = Config.COLORS[slot.result.rarity] or LINE
			if slot.best then
				edge.Thickness = 4
			end
			(slot.card:FindFirstChild("Bar") :: Frame).Visible = true
		end
		refreshTen()
		return
	end
	task.spawn(function()
		task.wait(0.3)
		for _, slot in slots do
			if generation ~= myGeneration then
				return
			end
			if not slot.shown then
				flipSlot(slot)
				task.wait(FLIP_GAP)
			end
		end
	end)
end

-------------------------------------------------------------------------------------------------- select page
local function refreshWallet()
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	local cashValue = selectPage.Cash:FindFirstChild("Value") :: TextLabel
	cashValue.Text = commas(if cash and cash:IsA("ValueBase") then (cash :: any).Value else 0) -- (the chips' icons say cash and keys)
	local keysValue = selectPage.Keys:FindFirstChild("Value") :: TextLabel
	keysValue.Text = tostring(player:GetAttribute(kind.attr .. "Keys") or 0)
	for name, limit in { Epic = Config.PITY_EPIC, Legendary = Config.PITY_LEGENDARY } do
		local since = math.clamp(tonumber(player:GetAttribute(kind.attr .. "Since" .. name)) or 0, 0, limit)
		local row = pityRow:FindFirstChild(name) :: Frame
		local count = row:FindFirstChild("Count") :: TextLabel
		count.Text = `{since} / {limit}`
		local fill = (row:FindFirstChild("Bar") :: Frame):FindFirstChild("Fill") :: Frame
		fill.Size = UDim2.fromScale(since / limit, 1)
	end
end

-- Live Robux prices (managed pricing can differ by region); the list price until the product exists.
local function refreshPrices()
	local footer = premium:FindFirstChild("Footer")
	for _, product in kind.products do
		local button = footer and footer:FindFirstChild(if product.keys == 1 then "Buy1" else "Buy10") :: TextButton?
		if button then
			local robux = product.robux
			if product.productId ~= 0 then
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(product.productId, Enum.InfoType.Product)
				end)
				if ok and info and info.PriceInRobux then
					robux = info.PriceInRobux
				end
			end
			button.Text = `BUY {product.keys} {if product.keys == 1 then "KEY" else "KEYS"}  R${robux}`
		end
	end
end

-------------------------------------------------------------------------------------------------- flow
local function roll(count: number, crate: string)
	if busy or not isOpen then
		return
	end
	busy = true
	message.Text = ""
	generation += 1
	local myGeneration = generation
	local rolling = kind
	local ok, answer = pcall(function()
		return rolling.remotes.Roll:InvokeServer(count, crate)
	end)
	if generation ~= myGeneration then
		busy = false
		return
	end
	if not ok or typeof(answer) ~= "table" or not answer.ok then
		local why = if ok and typeof(answer) == "table" and answer.message then tostring(answer.message) else "Something went wrong. Try again."
		message.Text = ""
		-- 2026-12-01: the red error card (the server says "Not enough cash." / "Not enough Premium keys.")
		if why == "Not enough cash." then
			-- how much more (2026-12-01): the roll's price against the cash you hold
			local leaderstats = player:FindFirstChild("leaderstats")
			local held = leaderstats and leaderstats:FindFirstChild("Cash")
			local price = rollPrice(count)
			local have = if held and held:IsA("ValueBase") then tonumber((held :: any).Value) or 0 else 0
			NotificationController.notEnoughCash(if price > have then price - have else nil)
		else
			NotificationController.error(why)
		end
		Sounds.denied():Play()
		stopRays()
		showPage("Select")
		refreshWallet()
		busy = false
		return
	end
	lastRoll = { count = count, crate = crate }
	local results = answer.results
	for _, result in results do
		if result.key and result.name then
			result.badge = CrewConfig.badge(result.name)
		end
	end
	local best = bestOf(results)
	subtitle.Text = `{string.upper(crate)} {rolling.crate} · {if count == 10 then "TEN ROLLS" else "ONE ROLL"}`
	skipRequested = false
	stopRays()
	-- 2026-12-01 (developer: "it doesn't feel climatic ... I want that [OBT's cinematic roll] too"): the roll plays on the
	-- 3D crate stage (Gacha.CrateStage). The panel and the menu blur step aside for it, then come back over the stage
	-- with the winners already face up.
	panel.Visible = false
	MenuFovBlur.close()
	local played = CrateStage.play(results, crate, function()
		return generation ~= myGeneration or not isOpen
	end)
	busy = false
	if not played or generation ~= myGeneration or not isOpen then
		return
	end
	MenuFovBlur.open()
	refreshWallet()
	-- The reveal page is filled and switched to while the panel is still hidden (a plain switch), THEN the panel pops in
	-- (2026-12-01, developer: "I got stuck in the reward screen with a complete blank frame but icon": showing the panel
	-- first swapped Select to Reveal during the panel's own fade-in, which read the half-faded page as its resting look).
	if count == 1 then
		revealSingle(best, myGeneration, true)
	else
		revealTen(results, best, myGeneration, true)
	end
	panel.Visible = true
end

-- The reveal card's animated recruit goes with the page (it would keep playing hidden).
local function dropRevealArt()
	local art = revealCard:FindFirstChild("Art")
	local portrait = art and art:FindFirstChild("Portrait")
	if portrait then
		portrait:Destroy()
	end
end

local function backToCrates()
	generation += 1
	stopRays()
	dropRevealArt()
	CrateStage.leave() -- back to the city behind the panel
	showPage("Select")
	refreshWallet()
end

local function close()
	if not isOpen then
		return
	end
	isOpen = false
	generation += 1
	stopRays()
	dropRevealArt()
	CrateStage.leave()
	panel.Visible = false
	Panels.closed("Crates")
	MenuFovBlur.close()
end

-- `kindName` "Weapons" or "Recruits" opens that tab (crew B3); anything else keeps the last one.
local function open(kindName: unknown)
	if typeof(kindName) == "string" and KINDS[kindName] then
		setKind(kindName)
	end
	if isOpen then
		return -- a restricted player (GachaAllowed false) opens it too: free rolls only (2026-12-02)
	end
	isOpen = true
	-- Blur first: Panels.opened closes the weapon panel, which releases its own blur reference.
	MenuFovBlur.open()
	Panels.opened("Crates", close)
	message.Text = ""
	showPage("Select")
	refreshWallet()
	task.spawn(refreshPrices)
	panel.Visible = true -- pop and fade in: UI.Transitions (bound below)
end

-------------------------------------------------------------------------------------------------- wiring
local function bindButton(button: Instance, action: () -> ())
	Effects.bind(button :: GuiButton)
	;(button :: GuiButton).Activated:Connect(action)
end

-- The crate cards lean in 3D (2026-12-01, developer: "I want the cards to be 3d", picked the crate select cards): the
-- card under the pointer lifts, leans a few degrees toward it and catches a soft glare that follows the pointer.
local function tiltCard(card: GuiObject)
	-- 2026-12-02 (developer: "when you hover your mouse over the card, a duplicate of the roulette comes in. The only thing
	-- I want to move when we hover the mouse is the crate icon, and the buttons only"): the card no longer tilts or grows
	-- (a rotated card stops its card strip clipping, so both copies of the strip spilled out); hovering it lifts and tips
	-- the crate's icon instead. The buttons keep their own hover (bindButton). 2026-12-02: the shared card hover
	-- (Effects.bindCard: the same lift and tip, and a white glow), which the weapon cards use too.
	Effects.bindCard(card, card:FindFirstChild("Art") :: GuiObject?)
end

-- 2026-12-01 (developer: "For the rarity bars, I also think the hexagon is better. Use the hexagon design similar to the
-- gun stats. Utilise the open space there is"; picker "Diamond radar + badges"): the odds are a diamond radar in the gun
-- stats' style (UI.RarityRadar) in the open space right of the crate picture; the old bars (Odds) are hidden.
local RarityRadar = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("RarityRadar"))
-- 2026-12-02 (developer: "the chest becomes the icon on top the left of the frame ... move the roll buttons on left side of
-- the frame, remove the '10 rolls saves 300 cash' ... a preview of rolling cards from left to right"): the radar takes the
-- right column (buttons 20..256 on the left), above the card preview (Preview, y 352)
local RADAR_CENTRE = Vector2.new(391, 202) -- (the badge groups centred on it: 12 px to the header and the card strip)
-- (2026-12-02: badges x1.27 with 28 px letters, "make the letters of rarity logos much bigger"; spaced so every badge and
-- tag clears the ring, the header, the card strip and the buttons' inner frame)
local RADAR_SIZES = { ring = 58, d = 106, dSide = 90, tagW = 58, badge = 1.27, letter = 28, tagGap = 24 }
local CardMarquee = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("CardMarquee"))
-- What a crate can give, shuffled: every catalog weapon of a rarity the crate's odds include (up to 16)
local function marqueeItems(crateName: string): { any }
	local odds = Config.ODDS[crateName] or {}
	local items = {}
	for _, character in if kind == KINDS.Recruits then CrewConfig.CHARACTERS else {} do
		if (odds[character.rarity] or 0) > 0 then
			table.insert(items, { text = CrewConfig.badge(character.name), color = Config.COLORS[character.rarity], rarity = character.rarity })
		end
	end
	for _, entry in if kind == KINDS.Recruits then {} else catalog:GetChildren() do
		local rarity = Config.rarityOf(entry)
		local icon = WeaponIcons[entry.Name]
		if rarity and (odds[rarity] or 0) > 0 and icon then
			table.insert(items, { icon = icon, color = Config.COLORS[rarity] or Color3.new(1, 1, 1), rarity = rarity })
		end
	end
	for i = #items, 2, -1 do
		local j = math.random(i)
		items[i], items[j] = items[j], items[i]
	end
	while #items > 16 do
		table.remove(items)
	end
	return items
end
local RADAR_ORDER = { "Rare", "Epic", "Legendary", "Common" } -- top, right, bottom, left
local function oddsText(odds: number): string
	local p = math.round(odds * 1000) / 10 -- 0.28 * 100 is 28.000000000000004
	return if p == math.floor(p) then `{p}%` else string.format("%.1f%%", p)
end
for _, crateFrame in { standard, premium } do
	tiltCard(crateFrame)
	local odds = Config.ODDS[crateFrame.Name]
	local oddsFrame = crateFrame:WaitForChild("Odds")
	oddsFrame.Visible = false
	local entries = {}
	for _, rarity in RADAR_ORDER do
		table.insert(entries, {
			name = string.upper(rarity),
			color = Config.COLORS[rarity] or Color3.new(1, 1, 1),
			odds = odds[rarity] or 0,
			text = oddsText(odds[rarity] or 0),
		})
	end
	RarityRadar.build(crateFrame, RADAR_CENTRE, entries, RADAR_SIZES)
	local preview = crateFrame:FindFirstChild("Preview")
	if preview and preview:IsA("GuiObject") then
		task.spawn(function()
			-- the catalog fills from the server: wait for it before picking the cards
			for _ = 1, 50 do
				if #catalog:GetChildren() > 0 then
					break
				end
				task.wait(0.2)
			end
			CardMarquee.build(preview, marqueeItems(crateFrame.Name))
		end)
	end
	-- GUI revamp 2026-12-01 (developer: "showing the icon of crate instead"): the select card's square slot holds
	-- the crate's icon (Art.CrateIcon, image from the CrateIconImage attribute once the Google Flow icon is
	-- uploaded), not a weapon showcase. The roll reveal still shows the weapon won.
	local crateIcon = crateFrame:WaitForChild("Art"):FindFirstChild("CrateIcon") :: ImageLabel?
	if crateIcon then
		crateIcon.Image = crateFrame:GetAttribute("CrateIconImage") or ""
	end
	bindButton(crateFrame:WaitForChild("One"), function() roll(1, crateFrame.Name) end)
	bindButton(crateFrame:WaitForChild("Ten"), function() roll(10, crateFrame.Name) end)
end
-- the card previews slide while the crate select page shows
RunService.RenderStepped:Connect(function(dt)
	if not (isOpen and panel.Visible and selectPage.Visible) then
		return
	end
	for _, crateFrame in { standard, premium } do
		local preview = crateFrame:FindFirstChild("Preview")
		if preview and preview:IsA("GuiObject") then
			CardMarquee.step(preview, dt)
		end
	end
end)
local standardOne = standard:FindFirstChild("One") :: TextButton
-- A free roll (the first-score reward, 2026-11-30) pays for the next single Standard roll.
-- A restricted player (paid random items, GachaAllowed false) opens free rolls only (2026-12-02); the server refuses the rest.
local function refreshStandardOne()
	local free = tonumber(player:GetAttribute(kind.attr .. "FreeRolls")) or 0
	standardOne.Text = if free > 0 then (if free == 1 then "ROLL  FREE" else `ROLL  FREE x{free}`)
		elseif player:GetAttribute("GachaAllowed") == false then "FREE ROLLS ONLY"
		else `ROLL  {commas(rollPrice(1))}`
end
refreshStandardOne()
CashIcon.inline(standardOne)
local standardTen = standard:FindFirstChild("Ten") :: TextButton
CashIcon.inline(standardTen)
local note = (standard:WaitForChild("Footer")):WaitForChild("Note") :: TextLabel
local function refreshStandardTen()
	standardTen.Text = `ROLL x10  {commas(rollPrice(10))}`
	note.Text = if kind.attr == "Crew" then "Each recruit makes the next one dearer."
		else `Ten rolls save {commas(Config.ROLL_PRICE * 10 - Config.TEN_ROLL_PRICE)} cash`
end
refreshStandardTen()
for _, name in { "RecruitPrice", "RecruitPriceTen" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		refreshStandardOne()
		refreshStandardTen()
	end)
end
local premiumFooter = premium:WaitForChild("Footer")
bindButton(premiumFooter:WaitForChild("Buy1"), function() kind.remotes.BuyKeys:FireServer(kind.products[1].key) end)
bindButton(premiumFooter:WaitForChild("Buy10"), function() kind.remotes.BuyKeys:FireServer(kind.products[2].key) end)

-- A restricted player (paid random items, GachaAllowed false) is offered no paid roll and no keys (2026-12-02, picker
-- "Studio override + free rolls"): the ten-roll and the key buttons hide, the premium crate says NOT AVAILABLE, and
-- the Standard single roll reads FREE ROLLS ONLY until a free roll is earned. The server refuses the rest anyway.
local premiumOneText: string? = nil
local function refreshAccess()
	local restricted = player:GetAttribute("GachaAllowed") == false
	for _, button in { standardTen, premium:FindFirstChild("Ten"), premiumFooter:FindFirstChild("Buy1"), premiumFooter:FindFirstChild("Buy10") } do
		if button and button:IsA("GuiObject") then
			button.Visible = not restricted
		end
	end
	local premiumOne = premium:FindFirstChild("One")
	if premiumOne and premiumOne:IsA("TextButton") then
		premiumOneText = premiumOneText or premiumOne.Text
		premiumOne.Text = if restricted then "NOT AVAILABLE" else premiumOneText :: string
	end
	refreshStandardOne()
end
refreshAccess()
player:GetAttributeChangedSignal("GachaAllowed"):Connect(refreshAccess)

-- WEAPONS / RECRUITS (crew B3, 2026-12-06): the Store's tabs; the shown one is opaque. The recruit tab reads FREE
-- RECRUIT while a free recruit roll waits (the first-score reward).
local tabs = selectPage:WaitForChild("Tabs")
local headerText: { [Instance]: string } = {}
local function refreshTabs()
	for name, tab in { Weapons = tabs:WaitForChild("Weapons"), Recruits = tabs:WaitForChild("Recruits") } do
		tab.BackgroundTransparency = if KINDS[name] == kind then 0 else 0.5
	end
	local label = tabs.Recruits:FindFirstChild("Label") :: TextLabel?
	if label then
		label.Text = if (tonumber(player:GetAttribute("CrewFreeRolls")) or 0) > 0 then "FREE RECRUIT" else "RECRUITS"
	end
end
setKind = function(name: string)
	local changed = KINDS[name] ~= kind
	kind = KINDS[name]
	refreshTabs()
	local banner = panel:FindFirstChild("BannerPlate")
	local title = banner and banner:FindFirstChild("KitTitle", true)
	if title and title:IsA("TextLabel") then
		title.Text = kind.banner
	end
	for _, crateFrame in { standard, premium } do
		local header = crateFrame:FindFirstChild("Header")
		if header and header:IsA("TextLabel") then
			headerText[header] = headerText[header] or header.Text
			header.Text = if kind == KINDS.Recruits then (string.gsub(headerText[header], "CRATE", "RECRUIT")) else headerText[header]
		end
		local preview = crateFrame:FindFirstChild("Preview")
		if changed and preview and preview:IsA("GuiObject") then
			CardMarquee.build(preview, marqueeItems(crateFrame.Name))
		end
	end
	message.Text = ""
	refreshStandardOne()
	refreshStandardTen()
	refreshWallet()
	task.spawn(refreshPrices)
end
for _, name in { "Weapons", "Recruits" } do
	local tab = tabs:WaitForChild(name) :: GuiButton
	Effects.bindTab(tab, function()
		return tab.BackgroundTransparency < 0.1
	end)
	tab.Activated:Connect(function()
		if not busy then
			setKind(name)
		end
	end)
end
refreshTabs()

local closeButton = selectPage:WaitForChild("Close") :: GuiButton
Effects.bindClose(closeButton)
closeButton.Activated:Connect(close)
bindButton(rollingPage:WaitForChild("Skip"), function() skipRequested = true end)
bindButton(revealPage:WaitForChild("Again"), function() roll(1, lastRoll.crate) end)
bindButton(revealPage:WaitForChild("Done"), backToCrates)
bindButton(tenPage:WaitForChild("RevealAll"), function()
	for _, slot in slots do
		if not slot.shown then
			task.spawn(flipSlot, slot)
			task.wait(0.04)
		end
	end
end)
bindButton(tenPage:WaitForChild("Done"), backToCrates)

ReplicatedStorage.Gacha:WaitForChild("OpenCrates").Event:Connect(open)

-- Pop and fade (2026-11-30, picker "Pop and fade"): the panel grows in and fades in on open, shrinks and fades out on
-- close, through the shared UI.Transitions (it drives the panel's Pop UIScale).
require(ReplicatedStorage.UI:WaitForChild("Transitions")).bindFrame(panel, { pop = panel })

-- The CRATES button at the top of the HUD column (developer, 2026-11-30: "Add a new button for crates where I can
-- access immediately"; picker "HUD column, box icon"): one tap opens this screen. Its hover and bounce come from
-- HudButtonEffects like the other column buttons.
task.spawn(function()
	-- (UI 2.2: found in the inventory or TopBarGui, HudLayout.button: it moves to the top bar row)
	local button = require(ReplicatedStorage.UI:WaitForChild("HudLayout")).button("cratesButton", 30)
	if not button then
		return
	end
	button.Activated:Connect(open)
	-- Always shown (2026-12-02): it hid for a restricted player, which read as the crates vanishing; a restricted player
	-- now opens free rolls here and buys the rest in the weapon panel.
	button.Visible = true
end)
player.AttributeChanged:Connect(function(name)
	if name == "GachaFreeRolls" or name == "CrewFreeRolls" then
		refreshStandardOne()
		refreshTabs()
	end
	if isOpen and (name == kind.attr .. "Keys" or string.sub(name, 1, #kind.attr + 5) == kind.attr .. "Since") then
		refreshWallet()
	end
end)
task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats", 30)
	local cash = leaderstats and leaderstats:WaitForChild("Cash", 30)
	if cash and cash:IsA("ValueBase") then
		(cash :: any).Changed:Connect(function()
			if isOpen then
				refreshWallet()
			end
		end)
	end
end)

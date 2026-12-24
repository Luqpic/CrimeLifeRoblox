-- Weapon crates (developer, 2026-11-20 evening; rebuilt 2026-11-30 from the Claude Design board "Weapon Crate Roll").
-- Opened from the top bar's CRATES, the weapon panel (CRATES on an unowned weapon fires ReplicatedStorage.Gacha.OpenCrates)
-- and the crew menu. Since 2026-12-23 ("Getaway Comic") the screen is a place: an ink wipe takes you to a painted street
-- (Gacha.CrateStage) where the crate stands between comic pages (Gacha.CrateStreet: odds, rolls, keys, pity, tabs); ROLL
-- opens it where it stands. After the roll this GUI's Panel shows the result over the stage:
--   Reveal     one roll: rays and a glow in the prize's rarity colour, the card face up
--   TenReveal  ten rolls in a grid, the best one framed; tap a card to flip it early, REVEAL ALL for the rest
-- Registered with UI.Panels (one panel at a time, the HUD hidden); MenuFovBlur blurs the stage behind a result only. The
-- server (GachaService) draws and grants; this only shows.
local MarketplaceService = game:GetService("MarketplaceService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Gacha.Config)
local Economy = require(ReplicatedStorage:WaitForChild("Tycoon"):WaitForChild("Economy"))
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
local CrateStreet = require(ReplicatedStorage.Gacha:WaitForChild("CrateStreet"))
local InkWipe = require(ReplicatedStorage.UI:WaitForChild("InkWipe"))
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
	Weapons = { remotes = ReplicatedStorage.Gacha.Remotes, attr = "Gacha", products = Config.KEY_PRODUCTS, crate = "CRATE" },
	Recruits = { remotes = ReplicatedStorage.Crew:WaitForChild("Remotes"), attr = "Crew", products = CrewConfig.KEY_PRODUCTS, crate = "RECRUIT" },
}
local kind = KINDS.Weapons
local setKind: (string) -> ()
local function titleOf(result: any): string
	return result.weapon or result.name or "?"
end
local catalog = ReplicatedStorage.Weapons:WaitForChild("Catalog")
local player = Players.LocalPlayer

local gui = script.Parent
local street = player:WaitForChild("PlayerGui"):WaitForChild("CrateStreetGui") :: ScreenGui
local panel = gui:WaitForChild("Panel")
local cardTemplate = gui:WaitForChild("CardTemplate")
local pages = {
	Reveal = panel:WaitForChild("Reveal"),
	TenReveal = panel:WaitForChild("TenReveal"),
}
local revealPage, tenPage = pages.Reveal, pages.TenReveal
local revealCard = revealPage:WaitForChild("Card") :: Frame
local rays = revealPage:WaitForChild("Rays") :: Frame
local grid = tenPage:WaitForChild("Grid")
local tenCount = tenPage:WaitForChild("Count") :: TextLabel
local tenSummary = tenPage:WaitForChild("Summary") :: TextLabel
local revealAll = tenPage:WaitForChild("RevealAll") :: TextButton

local ACCENT = UITheme.Color.accent
-- The reveal page on a phone (2026-12-24): there the page is scaled to about 0.4 while words keep their smallest readable
-- size, so the card's five lines lay over each other and DONE was 22 pixels high. A wider card, a shorter picture, one line
-- for each trait, and buttons for a thumb. { position, size, text size }
local PHONE_REVEAL: { [string]: { any } } = {
	Sign = { UDim2.new(0.5, -140, 0, 2), UDim2.fromOffset(280, 84) },
	Heading = { UDim2.new(0.5, 0, 0, 47), UDim2.fromOffset(236, 52) },
	Card = { UDim2.new(0.5, 0, 0, 293), UDim2.fromOffset(520, 446) },
	Art = { UDim2.fromOffset(18, 18), UDim2.new(1, -36, 0, 176) },
	NameLabel = { UDim2.fromOffset(260, 220), UDim2.fromOffset(480, 46) },
	Rarity = { UDim2.fromOffset(125, 266), UDim2.fromOffset(170, 40) },
	Category = { UDim2.fromOffset(360, 266), UDim2.fromOffset(290, 40) },
	Stats = { UDim2.fromOffset(260, 330), UDim2.fromOffset(490, 80) },
	Dupe = { UDim2.fromOffset(260, 402), UDim2.fromOffset(490, 68) },
	Again = { UDim2.new(0.5, -290, 0, 530), UDim2.fromOffset(340, 92), 30 },
	Done = { UDim2.new(0.5, 70, 0, 530), UDim2.fromOffset(220, 92), 34 },
}
local bigReveal: { [string]: { any } } = {} -- the same as the page was made
local function revealPart(name: string): any
	return if name == "Card" then revealCard else revealCard:FindFirstChild(name) or revealPage:FindFirstChild(name)
end
for name in PHONE_REVEAL do
	local o = revealPart(name)
	bigReveal[name] = { o.Position, o.Size, if o:IsA("TextButton") then o.TextSize else nil }
end
-- True on a phone.
local function fitReveal(): boolean
	local phone = workspace.CurrentCamera.ViewportSize.Y < 500
	for name, box in if phone then PHONE_REVEAL else bigReveal do
		local o = revealPart(name)
		o.Position, o.Size = box[1], box[2]
		if box[3] then
			o.TextSize = box[3]
		end
	end
	return phone
end
local FLIP_IN = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local FLIP_OUT = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local PULSE = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
local FLIP_GAP = 0.35
local RARITY_RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }

local isOpen = false
local crateName = "Standard" -- the crate standing on the street
local busy = false -- a roll is waiting on the server or spinning
local generation = 0 -- bumped by a new roll, DONE and closing, so an older roll's animations stop touching the UI
local lastRoll = { count = 1, crate = "Standard" }
local opening = false -- the last roll was a new player's first (Tycoon.OpeningService): a cab brings them, and that is all for now
local raysTween: Tween? = nil

-- 2026-12-01 (developer: "There's no transitions between changing frames such as changing the page ... add
-- interactive transitions"): the page shown drifts out as the next drifts in (UI.Transitions.swap); a closed panel
-- just switches.
local PageTransitions = require(ReplicatedStorage.UI:WaitForChild("Transitions"))
local PAGE_ORDER = { Reveal = 1, TenReveal = 1 }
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

-- What the shown crate's Standard roll costs now: each one paid for makes the next dearer, recruits (2026-12-23) and weapons
-- (2026-12-24) counted apart (Config.rollPrice, worked out on the server and sent as player attributes).
local function rollPrice(count: number): number
	local name = (if kind.attr == "Crew" then "RecruitPrice" else "GachaPrice") .. (if count == 10 then "Ten" else "")
	return tonumber(player:GetAttribute(name)) or Config.rollPrice(0, count)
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
	nameLabel.Text = string.upper(titleOf(result))
	local rarityLabel = card:FindFirstChild("RarityLabel") :: TextLabel
	rarityLabel.Text = string.upper(result.rarity)
	local dupeLabel = card:FindFirstChild("DupeLabel") :: TextLabel
	dupeLabel.Text = if result.duplicate and (result.cash or 0) > 0 then `+{commas(result.cash)} CASH`
		elseif result.key and result.duplicate then string.rep("★", result.stars or 1)
		else ""
	(card:FindFirstChild("Fill") :: ImageLabel).ImageColor3 = color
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
	for _, name in { "Fill", "Rim" } do
		(card:FindFirstChild(name) :: GuiObject).Visible = not down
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
	-- (a melee weapon has no rounds: the same words as the weapons page, UI.WeaponStats)
	local facts = if entry:GetAttribute("Category") == "Melee"
		then { { "damage", "DAMAGE" }, { "rateOfFire", "SPEED" }, { "range", "REACH" } }
		else { { "damage", "DAMAGE" }, { "rateOfFire", "RPM" }, { "magazineSize", "ROUNDS" } }
	for _, spec in facts do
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
	local phone = fitReveal()
	local fullSize = revealCard.Size
	local heading = revealPage:FindFirstChild("Heading") :: TextLabel
	heading.Text = if result.key then (if result.duplicate then "STAR UP" else "NEW RECRUIT")
		elseif result.duplicate then "DUPLICATE" else "NEW WEAPON"
	for _, name in { "Glow", "GlowInner" } do
		local glow = revealPage:FindFirstChild(name) :: Frame
		glow.BackgroundColor3 = color
	end
	(revealCard:FindFirstChild("Fill") :: ImageLabel).ImageColor3 = color
	local rarityPill = revealCard:FindFirstChild("Rarity") :: Frame
	local rarityText = rarityPill:FindFirstChild("Text") :: TextLabel
	rarityText.Text = string.upper(result.rarity)
	local category = revealCard:FindFirstChild("Category") :: TextLabel
	category.Text = if result.key then string.upper(result.role or "")
		elseif entry then string.upper(tostring(entry:GetAttribute("Category") or "")) else ""
	local nameLabel = revealCard:FindFirstChild("NameLabel") :: TextLabel
	nameLabel.Text = string.upper(titleOf(result))
	local stats = revealCard:FindFirstChild("Stats") :: TextLabel
	stats.Text = if result.key then `<font color="#9BE15D">{result.plus or ""}</font>{if phone then "\n" else "     "}<font color="#FF9F6B">{result.minus or ""}</font>`
		else statsText(entry)
	local dupe = revealCard:FindFirstChild("Dupe") :: TextLabel
	dupe.Text = if result.duplicate and (result.cash or 0) > 0 then `{if result.key then "MAX STARS." else "ALREADY OWNED."} +{commas(result.cash)} CASH`
		elseif result.key and result.duplicate then `{string.rep("★", result.stars or 1)}  {result.stars} stars`
		elseif result.key and opening then (if phone then "A cab is on its way" else "A cab is bringing them to your base")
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
		else `ROLL AGAIN  {Economy.short(rollPrice(1))}`
	again.Visible = not opening
	-- (alone under the card, DONE stands in the middle)
	local done = revealPage:FindFirstChild("Done") :: TextButton
	if opening then
		done.Position = UDim2.new(0.5, -done.Size.X.Offset / 2, 0, done.Position.Y.Offset)
	end

	local back = revealCard:FindFirstChild("Back") :: Frame
	local zoom = revealCard:FindFirstChild("Zoom") :: UIScale
	faceDown(revealCard, back, not flipped)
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
	flip(revealCard, back, fullSize, function()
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
	tenCount.Text = `{shown} / {#slots}`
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
		if workspace.CurrentCamera.ViewportSize.Y < 500 then
			-- a phone: the name gets two lines; the card's colour and the tally below say how rare it is
			local name = card:FindFirstChild("NameLabel") :: TextLabel
			name.Position, name.Size = UDim2.fromScale(0.5, 0.745), UDim2.new(1, -24, 0, 64)
			local cap = name:FindFirstChildOfClass("UITextSizeConstraint")
			if cap then
				cap.MaxTextSize = cap.MinTextSize + 2 -- one size for short and long names
			end
			;(card:FindFirstChild("RarityLabel") :: TextLabel).Visible = false
		end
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

-------------------------------------------------------------------------------------------------- the street's pages
-- Live Robux prices (managed pricing can differ by region) by key product; the list price until one is read.
local robuxOf: { [string]: number } = {}

local function refresh()
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	local function number(name: string): number
		return tonumber(player:GetAttribute(kind.attr .. name)) or 0
	end
	local robux = {}
	for i, product in kind.products do
		robux[i] = robuxOf[product.key] or product.robux
	end
	CrateStreet.refresh({
		kind = if kind == KINDS.Recruits then "Recruits" else "Weapons",
		crate = crateName,
		name = `{string.upper(crateName)} {kind.crate}`,
		cash = if cash and cash:IsA("ValueBase") then tonumber((cash :: any).Value) or 0 else 0,
		keys = number("Keys"),
		one = rollPrice(1),
		ten = rollPrice(10),
		free = number("FreeRolls"),
		freeRecruit = (tonumber(player:GetAttribute("CrewFreeRolls")) or 0) > 0,
		-- (paid random items: GachaAllowed false opens free rolls only, 2026-12-02; the server refuses the rest)
		restricted = player:GetAttribute("GachaAllowed") == false,
		since = { Epic = number("SinceEpic"), Legendary = number("SinceLegendary") },
		robux = robux,
	})
end

local function readPrices()
	for _, product in kind.products do
		if product.productId ~= 0 and not robuxOf[product.key] then
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(product.productId, Enum.InfoType.Product)
			end)
			if ok and info and info.PriceInRobux then
				robuxOf[product.key] = info.PriceInRobux
			end
		end
	end
	refresh()
end

-- What the shown crate can give, shuffled (up to 16): the fan of cards along the bottom.
local function refreshCards()
	local odds = Config.ODDS[crateName]
	local items = {}
	if kind == KINDS.Recruits then
		for _, character in CrewConfig.CHARACTERS do
			if (odds[character.rarity] or 0) > 0 then
				table.insert(items, { image = "", text = CrewConfig.badge(character.name), color = Config.COLORS[character.rarity] })
			end
		end
	else
		for _, entry in catalog:GetChildren() do
			local rarity, icon = Config.rarityOf(entry), WeaponIcons[entry.Name]
			if rarity and (odds[rarity] or 0) > 0 and icon then
				table.insert(items, { image = icon, color = Config.COLORS[rarity] })
			end
		end
	end
	for i = #items, 2, -1 do
		local j = math.random(i)
		items[i], items[j] = items[j], items[i]
	end
	for i = #items, 17, -1 do
		items[i] = nil
	end
	CrateStreet.items(items)
end
catalog.ChildAdded:Connect(function() -- the catalog fills from the server
	if isOpen and kind == KINDS.Weapons then
		refreshCards()
	end
end)

local blurred = false
local function blur(on: boolean)
	if on ~= blurred then
		blurred = on
		if on then
			MenuFovBlur.open()
		else
			MenuFovBlur.close()
		end
	end
end

-------------------------------------------------------------------------------------------------- flow
local backToCrates: () -> ()
local function rollNow(count: number, crate: string)
	busy = true
	generation += 1
	local myGeneration = generation
	local rolling = kind
	local first = rolling == KINDS.Recruits and player:GetAttribute("TycoonGoal") == "roll"
	local ok, answer = pcall(function()
		return rolling.remotes.Roll:InvokeServer(count, crate)
	end)
	if generation ~= myGeneration then
		busy = false
		return
	end
	if not ok or typeof(answer) ~= "table" or not answer.ok then
		local why = if ok and typeof(answer) == "table" and answer.message then tostring(answer.message) else "Something went wrong. Try again."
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
		busy = false
		if panel.Visible then
			backToCrates() -- ROLL AGAIN could not be paid: the pages come back over the stage
		end
		refresh()
		return
	end
	lastRoll, opening = { count = count, crate = crate }, first
	local results = answer.results
	for _, result in results do
		if result.key and result.name then
			result.badge = CrewConfig.badge(result.name)
		end
	end
	local best = bestOf(results)
	stopRays()
	-- 2026-12-01 (developer: "it doesn't feel climatic ... I want that [OBT's cinematic roll] too"): the roll plays on the
	-- 3D crate stage (Gacha.CrateStage). The pages leave (or the last result does), then the result comes over the stage.
	CrateStreet.hide()
	panel.Visible = false
	blur(false)
	local played = CrateStage.play(results, crate, function()
		return generation ~= myGeneration or not isOpen
	end)
	busy = false
	if not played or generation ~= myGeneration or not isOpen then
		return
	end
	blur(true)
	-- The reveal page is filled and switched to while the panel is still hidden (a plain switch), THEN the panel pops in
	-- (2026-12-01, developer: "I got stuck in the reward screen with a complete blank frame but icon": showing the panel
	-- first swapped Select to Reveal during the panel's own fade-in, which read the half-faded page as its resting look).
	if count == 1 then
		revealSingle(best, myGeneration, true)
	else
		revealTen(results, best, myGeneration, true)
	end
	panel.Visible = true
	CrateStreet.padTo(pages[if count == 1 then "Reveal" else "TenReveal"], 0.4)
end

-- B on a pad skips the roll; it closed the crates, and what came out was never shown (2026-12-24).
local function roll(count: number, crate: string)
	if busy or not isOpen then
		return
	end
	ContextActionService:BindActionAtPriority("CrateSkip", function(_, state)
		if state == Enum.UserInputState.Begin then
			CrateStage.skip()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.ButtonB)
	rollNow(count, crate)
	ContextActionService:UnbindAction("CrateSkip")
end

-- The reveal card's animated recruit goes with the page (it would keep playing hidden).
local function dropRevealArt()
	local art = revealCard:FindFirstChild("Art")
	local portrait = art and art:FindFirstChild("Portrait")
	if portrait then
		portrait:Destroy()
	end
end

backToCrates = function()
	generation += 1
	stopRays()
	dropRevealArt()
	panel.Visible = false
	blur(false)
	CrateStage.select(crateName)
	refresh()
	CrateStreet.show()
end

local function close()
	if not isOpen then
		return
	end
	isOpen = false
	generation += 1
	stopRays()
	dropRevealArt()
	panel.Visible = false
	blur(false)
	CrateStreet.hide()
	InkWipe.play(function()
		if not isOpen then
			CrateStage.leave()
		end
	end)
	Panels.closed("Crates")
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
	generation += 1
	local myGeneration = generation
	Panels.opened("Crates", close, street)
	InkWipe.play(function()
		if not isOpen or generation ~= myGeneration then
			return
		end
		CrateStage.select(crateName)
		refresh()
		refreshCards()
		CrateStreet.show()
	end)
	task.spawn(readPrices)
end

-------------------------------------------------------------------------------------------------- wiring
local function bindButton(button: Instance, action: () -> ())
	Effects.bind(button :: GuiButton)
	;(button :: GuiButton).Activated:Connect(action)
end

-- WEAPONS / RECRUITS (crew B3, 2026-12-06): the same pages for the recruit crate, with its own keys, pity and prices.
setKind = function(name: string)
	kind = KINDS[name]
	if isOpen then
		refresh()
		refreshCards()
		task.spawn(readPrices)
	end
end

CrateStreet.bind(street, {
	tab = function(name)
		if not busy and KINDS[name] ~= kind then
			setKind(name)
		end
	end,
	pick = function(name)
		if not busy and name ~= crateName then
			crateName = name
			CrateStage.select(name)
			refresh()
			refreshCards()
		end
	end,
	roll = function(count)
		roll(count, crateName)
	end,
	buy = function(which)
		kind.remotes.BuyKeys:FireServer(kind.products[which].key)
	end,
	close = close,
})
bindButton(revealPage:WaitForChild("Again"), function() roll(1, lastRoll.crate) end)
bindButton(revealPage:WaitForChild("Done"), function()
	if opening then
		close() -- (back to the street, where the cab is waiting to come)
	else
		backToCrates()
	end
end)
bindButton(tenPage:WaitForChild("RevealAll"), function()
	for _, slot in slots do
		if not slot.shown then
			task.spawn(flipSlot, slot)
			task.wait(0.04)
		end
	end
end)
bindButton(tenPage:WaitForChild("Done"), backToCrates)
-- the result window's X leaves the crates
local closeButton = panel:WaitForChild("Close") :: GuiButton
Effects.bindClose(closeButton)
closeButton.Activated:Connect(close)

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
	if isOpen and (name == "GachaAllowed" or string.sub(name, 1, 5) == "Gacha" or string.sub(name, 1, 4) == "Crew"
		or string.sub(name, 1, 12) == "RecruitPrice") then
		refresh()
	end
end)
task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats", 30)
	local cash = leaderstats and leaderstats:WaitForChild("Cash", 30)
	if cash and cash:IsA("ValueBase") then
		(cash :: any).Changed:Connect(function()
			if isOpen then
				refresh()
			end
		end)
	end
end)

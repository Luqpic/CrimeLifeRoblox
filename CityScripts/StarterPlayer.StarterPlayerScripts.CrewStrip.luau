--!strict
-- Your crew at a glance, and orders without a menu (2026-12-10, crew AI pass; pickers "Crew status strip" and "Quick
-- commands"). Top left (under MENU on a touch screen, where the thumbstick and the fire buttons never are): a header
-- with three orders and a card per member out with you (within NEAR studs, or down):
--   card    a small comic card with its bust in its rarity's colour on a flat ink plate (2026-12-23, "Getaway Comic"),
--           name, kind (Crew.Config.CLASS_COLORS), what it is doing (character attribute CrewState, Crew.CrewService), a
--           health bar, a light that is gold while its ability is ready (AbilityReadyAt, Crew.CrewAbilities);
--           down: "DOWN 12s" (player attribute CrewBack<slot>)
--   orders  ATTACK (T, pad D-pad left): whoever is under your crosshair becomes the crew's first target; REGROUP (Y,
--           D-pad right): back to you now; HOLD (U, D-pad down): wait here. The CrewCommand remote (Crew.CrewTactics
--           checks every one).
-- Sized by Kit.hudScale like the HUD column, buttons never under 44 px on a touch screen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

local Kit = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Kit"))
local HudLayout = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("HudLayout"))
local CrewConfig = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Config"))
local Portrait = require(ReplicatedStorage.Crew:WaitForChild("Portrait"))
local Sounds = require(ReplicatedStorage.UI:WaitForChild("Sounds"))
-- away with the rest of the HUD while any menu is open (UI.Panels' HUD list: CrewStripGui), the crate roll included, so
-- a member just rolled does not show here before its reveal (2026-12-10, developer: "When i roll a crew, tehy already
-- show at teh top left side"; "Hide teh Crew HUD when you are in otehr menus")
local Panels = require(ReplicatedStorage.UI:WaitForChild("Panels"))
local Gacha = require(ReplicatedStorage:WaitForChild("Gacha"):WaitForChild("Config"))
local command = ReplicatedStorage.Crew:WaitForChild("CrewCommand") :: RemoteEvent

local NEAR = 200
local SLOTS = 5
-- the strip's width: 272 since the level chip (2026-12-11) took 36 px before the name (was 240; the name keeps its 120)
-- UI 2.2 (2026-12-20, developer: "The crew side GUI looks cluttered, rework it to give its own space"): 280 wide, a card
-- 58 tall in two clear rows (LV chip + name over the doing word, kind + health bar), the keys as small caps on the
-- orders' corners.
local W = 280
local CARD_H = 58
local me = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "CrewStripGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local root = Instance.new("Frame")
root.Name = "Strip"
root.BackgroundTransparency = 1
root.AutomaticSize = Enum.AutomaticSize.XY
root.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = root
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 6)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = root

local header = Instance.new("Frame")
header.Name = "Orders"
header.BackgroundTransparency = 1
header.Size = UDim2.fromOffset(W, 40)
header.LayoutOrder = 0
header.Parent = root
local hlist = Instance.new("UIListLayout")
hlist.FillDirection = Enum.FillDirection.Horizontal
hlist.Padding = UDim.new(0, 6)
hlist.VerticalAlignment = Enum.VerticalAlignment.Center
hlist.SortOrder = Enum.SortOrder.LayoutOrder
hlist.Parent = header

local buttons = 0
local function orderButton(name: string, text: string, key: string, colour: string): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	buttons += 1
	b.LayoutOrder = buttons
	b.Size = UDim2.fromOffset(88, 40)
	b.Text = text
	b.TextSize = 13 -- (2026-12-22, developer: "Labels is too big, it overflows": was 15; Kit fits it at 14 at most)
	b.Font = Enum.Font.GothamBlack
	b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = Color3.fromRGB(30, 36, 64)
	b.AutoButtonColor = true
	b.Parent = header
	local k = Instance.new("TextLabel")
	k.Name = "Key"
	k:SetAttribute("KitSkip", true)
	k.AnchorPoint = Vector2.new(0.5, 0.5)
	k.Position = UDim2.fromOffset(4, -3) -- (pokes out above the corner, clear of the word)
	k.Size = UDim2.fromOffset(18, 18)
	k.BackgroundColor3 = Color3.fromRGB(24, 28, 52)
	k.Text = key
	k.TextSize = 13
	k.FontFace = Font.new(Kit.DISPLAY)
	k.TextColor3 = Color3.fromRGB(255, 210, 90)
	k.ZIndex = 5
	Instance.new("UICorner", k).CornerRadius = UDim.new(0, 5)
	local ks = Instance.new("UIStroke")
	ks.Color = Kit.OUTLINE
	ks.Thickness = 1.5
	ks.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ks.Parent = k
	k.Parent = b
	pcall(Kit.skin, b, colour, {})
	pcall(Kit.text, b)
	return b
end
local attackButton = orderButton("Attack", "ATTACK", "T", "ButtonRed")
local regroupButton = orderButton("Regroup", "REGROUP", "Y", "ButtonNavy")
local holdButton = orderButton("Hold", "HOLD", "U", "ButtonNavy")

local status = Instance.new("TextLabel")
status.Name = "Said"
status.BackgroundTransparency = 1
status.Size = UDim2.fromOffset(W, 16)
status.LayoutOrder = 1
status.Text = ""
status.TextSize = 13
status.Font = Enum.Font.GothamBold
status.TextColor3 = Color3.fromRGB(255, 210, 90)
status.TextXAlignment = Enum.TextXAlignment.Left
status:SetAttribute("KitKeepAlign", true)
status.Visible = false
status.Parent = root
pcall(Kit.text, status)

-- A picture of the kit at its own thickness (`thick` 1 = as drawn).
local function piece(parent: Instance, name: string, kit: string, x: number, y: number, w: number, h: number, thick: number?): ImageLabel
	local p = Kit.PIECES[kit]
	local i = Instance.new("ImageLabel")
	i.Name = name
	i.BackgroundTransparency = 1
	i.Position, i.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	i.Image = p.id
	if p.slice then
		i.ScaleType, i.SliceCenter, i.SliceScale = Enum.ScaleType.Slice, p.slice, Kit.SLICE_SCALE * (thick or 1)
	end
	i.Parent = parent
	return i
end

type Card = { frame: Frame, tint: ImageLabel, pic: Frame, letters: TextLabel, name: TextLabel, kind: TextLabel, state: TextLabel,
	fill: ImageLabel, dot: ImageLabel, level: TextLabel, xp: Frame }
local cards: { Card } = {}
for i = 1, SLOTS do
	local f = Instance.new("Frame")
	f.Name = "Member" .. i
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(W, CARD_H)
	f.LayoutOrder = 1 + i
	f.Visible = false
	f.Parent = root
	piece(f, "Plate", "ChipInk", 18, 3, W - 18, CARD_H - 5).ImageTransparency = 0.12
	local mini = Instance.new("Frame")
	mini.Name = "Bust"
	mini.BackgroundTransparency = 1
	mini.Position, mini.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(45, CARD_H)
	mini.ZIndex = 2
	mini.Parent = f
	local tint = piece(mini, "Fill", "FanFill", 3, 3, 39, CARD_H - 6, 0.5)
	local pic = Instance.new("Frame")
	pic.Name = "Pic"
	pic.BackgroundTransparency = 1
	pic.Position, pic.Size = UDim2.fromOffset(5, 5), UDim2.fromOffset(35, CARD_H - 10)
	pic.Parent = mini
	piece(mini, "Rim", "FanCard", 0, 0, 45, CARD_H, 0.5).ZIndex = 3
	-- KitSkip: every word here is drawn here (the kit's text pass would pad and centre it)
	local function label(name: string, x: number, y: number, w: number, size: number, align: Enum.TextXAlignment): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l:SetAttribute("KitSkip", true)
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(x, y)
		l.Size = UDim2.fromOffset(w, size + 4)
		l.FontFace = Font.new(Kit.DISPLAY)
		l.TextScaled = true -- (a long name shrinks to its box)
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextXAlignment = align
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize, cap.MinTextSize = size, 9
		cap.Parent = l
		local pad = Instance.new("UIPadding") -- (Luckiest Guy sits high in its line, Kit.INK)
		local drop = math.round(Kit.INK * size)
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0, drop), UDim.new(0, -drop)
		pad.Parent = l
		local ink = Instance.new("UIStroke")
		ink.Color, ink.Thickness = Color3.fromRGB(11, 10, 23), 2
		ink.Parent = l
		l.Parent = f
		return l
	end
	local letters = label("Letters", 7, 16, 31, 20, Enum.TextXAlignment.Center)
	letters.ZIndex = 3
	-- its level (2026-12-11, developer: "modify the crew's HUD on the top left and their overhead to see their levels
	-- too"; picker "LV chip + XP line"): a chip in its rarity's colour before the name, its XP to the next level along
	-- the bottom.
	local chip = label("Level", 51, 9, 38, 14, Enum.TextXAlignment.Center)
	chip.BackgroundTransparency = 0
	chip.BorderSizePixel = 0
	chip.TextColor3 = Color3.fromRGB(11, 10, 23)
	;(chip:FindFirstChildOfClass("UIStroke") :: UIStroke):Destroy()
	local chipCorner = Instance.new("UICorner")
	chipCorner.CornerRadius = UDim.new(0, 4)
	chipCorner.Parent = chip
	local name = label("Name", 94, 7, 100, 18, Enum.TextXAlignment.Left)
	local state = label("Doing", 198, 9, 72, 14, Enum.TextXAlignment.Right)
	local kind = label("Class", 51, 30, 82, 14, Enum.TextXAlignment.Left)
	local track = piece(f, "Health", "BarTrack", 134, 32, 112, 16, 0.6)
	local room = Instance.new("Frame")
	room.Name = "Room"
	room.BackgroundTransparency = 1
	room.Position, room.Size = UDim2.fromOffset(3, 3), UDim2.new(1, -6, 1, -6)
	room.Parent = track
	local fill = piece(room, "Fill", "FillLime", 0, 0, 0, 0, 0.5)
	fill.Size = UDim2.fromScale(1, 1)
	local dot = piece(f, "Ability", "RoundGold", 250, 30, 19, 20)
	local xpTrack = Instance.new("Frame")
	xpTrack.Name = "Xp"
	xpTrack.BorderSizePixel = 0
	xpTrack.BackgroundColor3 = Color3.fromRGB(52, 58, 96) -- (lighter than the plate: an empty line still reads)
	xpTrack.Position = UDim2.fromOffset(51, 51)
	xpTrack.Size = UDim2.fromOffset(W - 64, 3)
	xpTrack.Parent = f
	local xp = Instance.new("Frame")
	xp.Name = "Fill"
	xp.BorderSizePixel = 0
	xp.Size = UDim2.fromScale(0, 1)
	xp.Parent = xpTrack
	cards[i] = { frame = f, tint = tint, pic = pic, letters = letters, name = name, kind = kind, state = state, fill = fill,
		dot = dot, level = chip, xp = xp }
end

-- The member's bust on its card; its letters while its look is missing.
local function bust(card: Card, key: string, name: string)
	local there = card.pic:FindFirstChild("Portrait")
	if there and there:GetAttribute("Key") == key then
		return
	end
	if there then
		there:Destroy()
	end
	local new = Portrait.fill(card.pic, key, false, 0.35)
	if new then
		new:SetAttribute("Key", key)
	end
	card.letters.Text = if new then "" else CrewConfig.badge(name)
end

gui.Parent = me:WaitForChild("PlayerGui")

------------------------------------------------------------------------------------------------ layout
local function layout()
	local touch = HudLayout.isTouch()
	local s = Kit.hudScale() * 1.25
	scale.Scale = math.clamp(s, 0.7, 1.15)
	-- a touch screen: under MENU and the cash readout, buttons kept at a 44 px touch target (never moved while the HUD
	-- is away: UI.Panels slides it back to where it was)
	if not Panels.hudAway() then
		-- UI 2.2 (2026-12-20, developer: "move them at teh bottom corner"; picker "Bottom left PC, top left phone"): the
		-- strip grows up from the bottom left corner on PC (the orders under the cards, by the edge), under MENU on touch
		HudLayout.place(root, HudLayout.crew())
		header.LayoutOrder = if touch then 0 else 100
		status.LayoutOrder = if touch then 1 else 99
	end
	local h = if touch then math.max(40, 44 / scale.Scale) else 40
	for _, b in { attackButton, regroupButton, holdButton } do
		b.Size = UDim2.fromOffset(88, h)
		local key = b:FindFirstChild("Key") :: TextLabel?
		if key then
			key.Visible = not touch
		end
		-- the word clear of the key cap at the top left (UI 2.2: the cap sat over the A of ATTACK and the R of REGROUP), and
		-- (2026-12-22) clear of the button's dark border on every side: its 2 px outline spilled over the edges, REGROUP
		-- touching both sides (measured on PC: 52 px of word in a 53 px box)
		local word = b:FindFirstChild("KitText") :: TextLabel? -- (Kit.skin draws the word on this child)
		local pad = word and word:FindFirstChildWhichIsA("UIPadding")
		if pad then
			pad.PaddingLeft = UDim.new(0, if touch then 8 else 16)
			pad.PaddingRight = UDim.new(0, if touch then 8 else 12) -- (top and bottom are Kit's: liftText centres the word)
		end
	end
	header.Size = UDim2.fromOffset(W, h)
end
layout()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
me:GetAttributeChangedSignal("DebugTouchLayout"):Connect(layout)
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
HudLayout.changed:Connect(layout)

------------------------------------------------------------------------------------------------ orders
local saidUntil = 0
local function say(text: string)
	status.Text = text
	status.Visible = true
	saidUntil = os.clock() + 2
end

local function mine(model: Model): boolean
	return model:GetAttribute("Faction") == "Crew" and model:GetAttribute("CrewOwner") == me.UserId
end

-- what an ATTACK may name (as Crew.CrewTactics.attackable): gangs, police and posted guards (since 2026-12-16 anywhere)
local function attackable(model: Model): (boolean, string?)
	local faction = model:GetAttribute("Faction")
	if faction == "Criminal" or faction == "Police" then
		return true
	end
	return false, if faction == "Crew" then "Not another crew" else "They can't attack civilians"
end

-- who is under the crosshair: the ray first, else the hostile nearest the aim within AIM_CONE degrees
local AIM_CONE = math.cos(math.rad(8))
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
local function pointedAt(): Model?
	local camera = Workspace.CurrentCamera
	local from, look = camera.CFrame.Position, camera.CFrame.LookVector
	aimParams.FilterDescendantsInstances = { me.Character :: Instance }
	local hit = Workspace:Raycast(from, look * 300, aimParams)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while model and not model:FindFirstChildOfClass("Humanoid") do
		model = model:FindFirstAncestorOfClass("Model")
	end
	if model and not mine(model) and not Players:GetPlayerFromCharacter(model) then
		return model -- (attack() says if it is not one the crew may take)
	end
	local best, bestDot = nil, AIM_CONE
	local enemies = Workspace:FindFirstChild("Enemies")
	for _, m in if enemies then enemies:GetChildren() else {} do
		local r = m:IsA("Model") and m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r and not mine(m :: Model) and attackable(m :: Model) and (r.Position - from).Magnitude < 150 then
			local d = (r.Position - from).Unit:Dot(look)
			if d > bestDot then
				best, bestDot = m :: Model, d
			end
		end
	end
	return best
end

local function attack()
	local target = pointedAt()
	local ok, why = false, nil
	if target then
		ok, why = attackable(target)
	end
	if target and ok then
		command:FireServer("attack", target)
		Sounds.play("Confirm")
		say("Crew: on them!")
	elseif target then
		Sounds.play("Denied")
		say(why or "Not a target")
	else
		Sounds.play("Denied")
		say("Aim at someone first")
	end
end
local function regroup()
	command:FireServer("regroup")
	Sounds.play("Confirm")
	say("Crew: regrouping on you")
end
local function hold()
	command:FireServer("hold")
	Sounds.play("Confirm")
	say("Crew: holding here")
end
attackButton.Activated:Connect(attack)
regroupButton.Activated:Connect(regroup)
holdButton.Activated:Connect(hold)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.T or k == Enum.KeyCode.DPadLeft then
		attack()
	elseif k == Enum.KeyCode.Y or k == Enum.KeyCode.DPadRight then
		regroup()
	elseif k == Enum.KeyCode.U or k == Enum.KeyCode.DPadDown then
		hold()
	end
end)

------------------------------------------------------------------------------------------------ cards
-- levels and XP: the roster the server publishes (RosterService: CrewRoster, JSON by character key)
local roster: { [string]: any } = {}
local function readRoster()
	local ok, data = pcall(HttpService.JSONDecode, HttpService, me:GetAttribute("CrewRoster") or "")
	roster = if ok and type(data) == "table" then data else {}
end
readRoster()
me:GetAttributeChangedSignal("CrewRoster"):Connect(readRoster)
local XP_BLUE, MAXED = Color3.fromRGB(110, 200, 255), Color3.fromRGB(255, 200, 60)

local lastName: { [number]: string } = {}
local lastKey: { [number]: string } = {}
local GREEN, RED = Color3.fromRGB(150, 230, 90), Color3.fromRGB(235, 70, 60)
while true do
	-- still while a menu is up (2026-12-23): cards that showed then stood at the screen's edge, for Panels had slid a
	-- smaller strip away
	if Panels.hudAway() then
		task.wait(0.25)
		continue
	end
	local bySlot: { [number]: Model } = {}
	local enemies = Workspace:FindFirstChild("Enemies")
	local myRoot = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, m in if enemies then enemies:GetChildren() else {} do
		if m:IsA("Model") and mine(m) then
			local slot = tonumber(m:GetAttribute("CrewSlot"))
			local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if slot and r and myRoot and (r.Position - myRoot.Position).Magnitude <= NEAR then
				bySlot[slot] = m
			end
		end
	end
	local now = Workspace:GetServerTimeNow()
	local any = false
	for i, card in cards do
		local m = bySlot[i]
		local backAt = tonumber(me:GetAttribute(`CrewBack{i}`))
		if m then
			local key = tostring(m:GetAttribute("CrewKey") or "")
			lastName[i] = tostring(m:GetAttribute("CrewName") or key)
			lastKey[i] = key
		end
		local down = not m and backAt ~= nil and backAt > now and lastName[i] ~= nil
		card.frame.Visible = m ~= nil or down
		if not card.frame.Visible then
			continue
		end
		any = true
		local key = lastKey[i] or ""
		local class = CrewConfig.classOf(key)
		card.name.Text = string.upper(lastName[i] or "")
		card.kind.Text = string.upper(class)
		card.kind.TextColor3 = CrewConfig.CLASS_COLORS[class] or Color3.new(1, 1, 1)
		local character = CrewConfig.byKey[key]
		local entry = roster[key]
		-- (a guest, 2026-12-23: on loan at the level they came with, not the roster's)
		local level = tonumber(if me:GetAttribute("CrewGuest") == key then me:GetAttribute("CrewGuestLevel") else entry and entry.level) or 1
		local maxed = character ~= nil and level >= CrewConfig.capOf(key)
		card.level.Text = `LV {level}`
		card.level.BackgroundColor3 = Gacha.COLORS[character and character.rarity] or Gacha.COLORS.Common
		card.tint.ImageColor3 = card.level.BackgroundColor3
		bust(card, key, if character then character.name else lastName[i] or "?")
		card.xp.BackgroundColor3 = if maxed then MAXED else XP_BLUE
		card.xp.Size = UDim2.fromScale(if maxed then 1
			else math.clamp((tonumber(entry and entry.xp) or 0) / CrewConfig.xpToNext(level), 0, 1), 1)
		if down then
			card.state.Text = `DOWN {math.ceil((backAt :: number) - now)}s`
			card.state.TextColor3 = RED
			card.fill.Size = UDim2.fromScale(0, 1)
			card.dot.Image = Kit.PIECES.RoundNavy.id
		else
			local humanoid = (m :: Model):FindFirstChildOfClass("Humanoid")
			local share = if humanoid then math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1) else 0
			card.fill.Size = UDim2.fromScale(share, 1)
			card.fill.Image = Kit.PIECES[if share < 0.35 then "FillRed" else "FillLime"].id
			local doing = tostring((m :: Model):GetAttribute("CrewState") or "Following")
			card.state.Text = string.upper(doing)
			card.state.TextColor3 = if doing == "Fighting" then Color3.fromRGB(255, 150, 90)
				elseif doing == "Reviving" then GREEN else Color3.fromRGB(210, 215, 235)
			local readyAt = tonumber((m :: Model):GetAttribute("AbilityReadyAt")) or 0
			card.dot.Image = Kit.PIECES[if readyAt <= now then "RoundGold" else "RoundNavy"].id
		end
	end
	header.Visible = any
	HudLayout.setCrewTop(if any and not HudLayout.isTouch() then root.AbsolutePosition.Y else nil)
	if os.clock() > saidUntil then
		status.Visible = false
	end
	task.wait(0.25)
end

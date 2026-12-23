--!strict
-- Your crew at a glance, and orders without a menu (2026-12-10, crew AI pass; pickers "Crew status strip" and "Quick
-- commands"). Top left (under MENU on a touch screen, where the thumbstick and the fire buttons never are): a header
-- with three orders and a card per member out with you (within NEAR studs, or down):
--   card    its kind's colour (Crew.Config.CLASS_COLORS), name, kind, what it is doing (character attribute CrewState,
--           Crew.CrewService), a health bar, a dot lit while its ability is ready (AbilityReadyAt, Crew.CrewAbilities);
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

type Card = { frame: Frame, stripe: Frame, name: TextLabel, kind: TextLabel, state: TextLabel, fill: Frame, dot: Frame,
	level: TextLabel, xp: Frame }
local cards: { Card } = {}
for i = 1, SLOTS do
	local f = Instance.new("Frame")
	f.Name = "Member" .. i
	f.Size = UDim2.fromOffset(W, CARD_H)
	f.BackgroundColor3 = Color3.fromRGB(24, 28, 52)
	f.BackgroundTransparency = 0.15
	f.LayoutOrder = 1 + i
	f.Visible = false
	f.Parent = root
	pcall(Kit.skin, f, "HudCard", {})
	local stripe = Instance.new("Frame")
	stripe.Name = "Kind"
	stripe.BorderSizePixel = 0
	stripe.Size = UDim2.new(0, 5, 1, -16)
	stripe.Position = UDim2.fromOffset(8, 7)
	stripe.Parent = f
	local function label(name: string, x: number, y: number, w: number, size: number, align: Enum.TextXAlignment): TextLabel
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(x, y)
		l.Size = UDim2.fromOffset(w, size + 2)
		l.TextSize = size
		l.Font = Enum.Font.GothamBold
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextXAlignment = align
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l:SetAttribute("KitKeepAlign", true) -- (Kit.text centres a label otherwise)
		l.Parent = f
		pcall(Kit.text, l)
		return l
	end
	-- its level (2026-12-11, developer: "modify the crew's HUD on the top left and their overhead to see their levels
	-- too"; picker "LV chip + XP line"): a chip in its rarity's colour before the name, its XP to the next level along
	-- the bottom. KitSkip: the kit's 14 px floor and padding are for text, the chip is drawn here.
	local chip = Instance.new("TextLabel")
	chip.Name = "Level"
	chip:SetAttribute("KitSkip", true)
	chip.Position = UDim2.fromOffset(20, 7)
	chip.Size = UDim2.fromOffset(40, 20)
	chip.BorderSizePixel = 0
	chip.FontFace = Font.new(Kit.DISPLAY)
	chip.TextSize = 14
	chip.TextColor3 = Color3.fromRGB(26, 22, 34)
	chip.Parent = f
	local chipCorner = Instance.new("UICorner")
	chipCorner.CornerRadius = UDim.new(0, 5)
	chipCorner.Parent = chip
	-- (Kit.text pads 8 px a side: the text starts 4 px after the chip and has 114 px, where FOLLOWING begins)
	local name = label("Name", 60, 6, 130, 18, Enum.TextXAlignment.Left)
	local kind = label("Class", 12, 31, 96, 13, Enum.TextXAlignment.Left)
	local state = label("Doing", 176, 7, 100, 14, Enum.TextXAlignment.Right)
	local track = Instance.new("Frame")
	track.Name = "Health"
	track.BorderSizePixel = 0
	track.BackgroundColor3 = Color3.fromRGB(12, 14, 28)
	track.Position = UDim2.fromOffset(112, 34)
	track.Size = UDim2.fromOffset(136, 10)
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	track.Parent = f
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Color3.fromRGB(150, 230, 90)
	fill.Size = UDim2.fromScale(1, 1)
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	fill.Parent = track
	local dot = Instance.new("Frame")
	dot.Name = "Ability"
	dot.Size = UDim2.fromOffset(12, 12)
	dot.Position = UDim2.fromOffset(256, 33)
	dot.BorderSizePixel = 0
	dot.Parent = f
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = dot
	local xpTrack = Instance.new("Frame")
	xpTrack.Name = "Xp"
	xpTrack.BorderSizePixel = 0
	xpTrack.BackgroundColor3 = Color3.fromRGB(52, 58, 96) -- (lighter than the card: an empty line still reads)
	xpTrack.Position = UDim2.fromOffset(20, 49)
	xpTrack.Size = UDim2.fromOffset(W - 32, 3)
	xpTrack.Parent = f
	local xp = Instance.new("Frame")
	xp.Name = "Fill"
	xp.BorderSizePixel = 0
	xp.Size = UDim2.fromScale(0, 1)
	xp.Parent = xpTrack
	cards[i] = { frame = f, stripe = stripe, name = name, kind = kind, state = state, fill = fill, dot = dot, level = chip,
		xp = xp }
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
		card.stripe.BackgroundColor3 = CrewConfig.CLASS_COLORS[class] or Color3.new(1, 1, 1)
		card.name.Text = string.upper(lastName[i] or "")
		card.kind.Text = class
		card.kind.TextColor3 = CrewConfig.CLASS_COLORS[class] or Color3.new(1, 1, 1)
		local character = CrewConfig.byKey[key]
		local entry = roster[key]
		-- (a guest, 2026-12-23: on loan at the level they came with, not the roster's)
		local level = tonumber(if me:GetAttribute("CrewGuest") == key then me:GetAttribute("CrewGuestLevel") else entry and entry.level) or 1
		local maxed = character ~= nil and level >= CrewConfig.capOf(key)
		card.level.Text = `LV {level}`
		card.level.BackgroundColor3 = Gacha.COLORS[character and character.rarity] or Gacha.COLORS.Common
		card.xp.BackgroundColor3 = if maxed then MAXED else XP_BLUE
		card.xp.Size = UDim2.fromScale(if maxed then 1
			else math.clamp((tonumber(entry and entry.xp) or 0) / CrewConfig.xpToNext(level), 0, 1), 1)
		if down then
			card.state.Text = `DOWN {math.ceil((backAt :: number) - now)}s`
			card.state.TextColor3 = RED
			card.fill.Size = UDim2.fromScale(0, 1)
			card.dot.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
		else
			local humanoid = (m :: Model):FindFirstChildOfClass("Humanoid")
			local share = if humanoid then math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1) else 0
			card.fill.Size = UDim2.fromScale(share, 1)
			card.fill.BackgroundColor3 = if share < 0.35 then RED else GREEN
			local doing = tostring((m :: Model):GetAttribute("CrewState") or "Following")
			card.state.Text = string.upper(doing)
			card.state.TextColor3 = if doing == "Fighting" then Color3.fromRGB(255, 150, 90)
				elseif doing == "Reviving" then GREEN else Color3.fromRGB(210, 215, 235)
			local readyAt = tonumber((m :: Model):GetAttribute("AbilityReadyAt")) or 0
			card.dot.BackgroundColor3 = if readyAt <= now then Color3.fromRGB(255, 200, 50) else Color3.fromRGB(70, 70, 80)
		end
	end
	header.Visible = any
	HudLayout.setCrewTop(if any and not HudLayout.isTouch() then root.AbsolutePosition.Y else nil)
	if os.clock() > saidUntil then
		status.Visible = false
	end
	task.wait(0.25)
end

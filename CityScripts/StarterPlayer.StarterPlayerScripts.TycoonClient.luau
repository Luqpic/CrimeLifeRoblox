--!strict
-- Your own tycoon on screen (2026-12-23): the ghosts of what you can buy next with their price tags and buy prompts, the
-- NEXT card (what comes next, the cash toward it, income, HOT), the guide arrow while the map has no route of its own, and
-- the news of the server's beats (money home, a line from the crew). Everything here only shows: a buy is a wish sent to
-- the server (ReplicatedStorage.Tycoon.Shop). Machines and workers are TycoonFX and TycoonWorkers, the BUILD and JOBS
-- windows TycoonMenus, the goods TycoonGoods.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = ReplicatedStorage:WaitForChild("UI")
local CashBurst = require(UI:WaitForChild("CashBurst"))
local CashIcon = require(UI:WaitForChild("CashIcon"))
local HudLayout = require(UI:WaitForChild("HudLayout"))
local Icons = require(UI:WaitForChild("Icons")) :: any
local Kit = require(UI:WaitForChild("Kit"))
local OpeningHud = require(UI:WaitForChild("OpeningHud"))
local Panels = require(UI:WaitForChild("Panels"))
local Sounds = require(UI:WaitForChild("Sounds"))
local Notifications = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController")) :: any
local CrewConfig = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Config"))
local Tycoon = ReplicatedStorage:WaitForChild("Tycoon")
local Catalog = require(Tycoon:WaitForChild("Catalog"))
local Economy = require(Tycoon:WaitForChild("Economy"))
local Opening = require(Tycoon:WaitForChild("Opening"))
local Shop = require(Tycoon:WaitForChild("Shop"))
local Remotes = Tycoon:WaitForChild("Remotes")
local ghosts = ReplicatedStorage:WaitForChild("TycoonGhosts")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local BLUE, GOLD = Color3.fromRGB(84, 170, 255), Color3.fromRGB(255, 206, 70)
local HOT = Color3.fromRGB(255, 122, 40)

local cash, run = Shop.cash, Shop.run

-- ===== The plot =====
local tycoons = workspace:WaitForChild("Tycoons")
local myPlot, ownedSet = Shop.plot, Shop.owned
local function marker(name: string): CFrame?
	local plot = myPlot()
	local spot = ghosts:FindFirstChild("Markers") and ghosts.Markers:FindFirstChild(name)
	return if plot and spot and spot:IsA("BasePart") then (plot:GetAttribute("Frame") :: CFrame) * spot.CFrame else nil
end

-- ===== Ghosts, tags and prompts =====
type Ghost = { id: string, model: Model, point: BasePart, prompt: ProximityPrompt, tag: BillboardGui, price: number, label: string,
	pill: TextLabel, pop: UIScale, rich: boolean? }
local folder = Instance.new("Folder")
folder.Name = "TycoonGhostsShown"
folder.Parent = workspace
local shown: { [string]: Ghost } = {}
local order: { string } = {} -- the offers, as Economy lists them
local pointAtGhost = 0 -- os.clock() until which the arrow leads to the next ghost

local function text(parent: Instance, name: string, size: number, at: UDim2, box: UDim2): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Position, t.Size = at, box
	t.TextSize = size
	t.TextColor3 = Color3.new(1, 1, 1)
	t.ZIndex = 3
	t.Text = ""
	t.Parent = parent
	return t
end

local function buy(ghost: Ghost)
	if ghost.id == "GoBigger" then
		Tycoon.OpenBuild:Fire(ghost.id) -- (it burns the base down: asked twice, in the menu)
	else
		Shop.buy(ghost.id, ghost.price)
	end
end

-- The first buy of an offer: a whole room shows its first machine, GO BIGGER stands at the start.
local function sourceOf(id: string): (Instance?, CFrame?)
	local room = string.match(id, "^room:(%a+)$")
	if room then
		local list = Catalog.inRoom[room]
		id = if list then list[1].id else id
	end
	return ghosts:FindFirstChild(id), nil
end

local function make(id: string, plot: Model): Ghost?
	local frame = plot:GetAttribute("Frame") :: CFrame
	local _, price, label = Economy.offer(id, ownedSet(plot), run())
	local source = sourceOf(id)
	local model = if source then source:Clone() :: Model else Instance.new("Model")
	model.Name = id
	local point = model:FindFirstChild("BuyPoint") :: BasePart?
	if not point then
		local start = ghosts:FindFirstChild("Markers") and ghosts.Markers:FindFirstChild("LoadPoint")
		if not (start and start:IsA("BasePart")) then
			return nil
		end
		point = start:Clone()
		;(point :: BasePart).Name = "BuyPoint"
		;(point :: BasePart).Parent = model
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = frame * d.CFrame
			d.Color = BLUE
		end
	end
	local at = point :: BasePart

	local tag = Instance.new("BillboardGui")
	tag.Name = "Tag"
	tag.Adornee = at
	tag.Size = UDim2.fromOffset(210, 74)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 5.2, 0)
	tag.AlwaysOnTop = true
	tag.LightInfluence = 0
	tag.MaxDistance = 95
	tag.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Parent = tag
	local name = text(tag, "Label", 20, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 30))
	name.Text = string.upper(label)
	Kit.text(name)
	local pill = text(tag, "Price", 20, UDim2.new(0.5, -62, 0, 30), UDim2.fromOffset(124, 38))
	pill.Text = Economy.short(price)
	Kit.skin(pill, "PillNavy", { always = true })
	Kit.text(pill)
	CashIcon.attach(pill) -- prices wear the coin, never "$" (2026-12-23)
	tag.Parent = model

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyPrompt"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ActionText = "BUY $" .. Economy.short(price)
	prompt:SetAttribute("PromptLabel", true)
	prompt:SetAttribute("HideIfPlayerAttribute", "CarryingScrap")
	prompt.Parent = at
	model.Parent = folder

	local ghost: Ghost = { id = id, model = model, point = at, prompt = prompt, tag = tag, price = price, label = label, pill = pill, pop = pop }
	prompt.Triggered:Connect(function()
		buy(ghost)
	end)
	return ghost
end

local function paint(ghost: Ghost)
	local rich = cash() >= ghost.price
	if rich ~= ghost.rich then
		ghost.rich = rich
		for _, d in ghost.model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color = if rich then GOLD else BLUE
			end
		end
		Kit.set(ghost.pill, if rich then "PillGold" else "PillNavy")
		if rich and os.clock() > 8 then
			Sounds.play("Notify", 0.35)
		end
	end
end

local function refresh()
	local plot = myPlot()
	local want: { [string]: boolean } = {}
	order = {}
	-- (while the first $250 come from scrap there is one ghost: the press)
	if plot and player:GetAttribute("TycoonCount") ~= nil then
		for _, id in Economy.offers(ownedSet(plot), run()) do
			want[id] = true
			table.insert(order, id)
		end
	end
	for id, ghost in shown do
		-- (each room bought after a Go Bigger makes the next one dearer: the old price stayed on the others, 2026-12-24)
		local price = if want[id] and plot then select(2, Economy.offer(id, ownedSet(plot), run())) else nil
		if not want[id] or not ghost.model.Parent or price ~= ghost.price then
			ghost.model:Destroy()
			shown[id] = nil
		end
	end
	for id in want do
		if not shown[id] and plot then
			shown[id] = make(id, plot) :: Ghost
		end
	end
	for _, ghost in shown do
		paint(ghost)
	end
end

-- ===== The first crate =====
-- (2026-12-24: the first crew member is rolled, not given) It stands in front of a new player until it is opened; only they
-- see it. The roll itself is the crates' own page.
local firstCrate: { model: Model, pop: UIScale, at: Vector3 }? = nil
local function openFirst()
	ReplicatedStorage.Gacha.OpenCrates:Fire("Recruits")
end
local function refreshFirstCrate()
	local plot = myPlot()
	local want = plot ~= nil and player:GetAttribute("TycoonGoal") == "roll"
	if firstCrate and not want then
		firstCrate.model:Destroy()
		firstCrate = nil
	elseif want and not firstCrate then
		local source = ReplicatedStorage.Gacha:FindFirstChild("StageCrateStandard")
		if not (source and source:IsA("Model")) then
			return
		end
		local model = source:Clone()
		model.Name = "FirstCrate"
		local box, size = model:GetBoundingBox()
		local foot = model:GetPivot().Y - (box.Y - size.Y / 2)
		model:PivotTo((plot :: Model):GetAttribute("Frame") :: CFrame * CFrame.new(Opening.CRATE) * CFrame.new(0, foot, 0) * CFrame.Angles(0, math.rad(200), 0))
		local at = model:FindFirstChild("Body") :: BasePart
		local tag = Instance.new("BillboardGui")
		tag.Name = "Tag"
		tag.Adornee = at
		tag.Size = UDim2.fromOffset(260, 74)
		tag.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
		tag.AlwaysOnTop = true
		tag.LightInfluence = 0
		tag.MaxDistance = 160
		tag.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		local pop = Instance.new("UIScale")
		pop.Name = "Pop"
		pop.Parent = tag
		local name = text(tag, "Label", 20, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 30))
		name.Text = "YOUR FIRST CREW MEMBER"
		Kit.text(name)
		local pill = text(tag, "Price", 20, UDim2.new(0.5, -62, 0, 30), UDim2.fromOffset(124, 38))
		pill.Text = "FREE"
		Kit.skin(pill, "PillGold", { always = true })
		Kit.text(pill)
		tag.Parent = model
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "OpenPrompt"
		prompt.HoldDuration, prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 0, 12, false
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt.ActionText = "OPEN CRATE"
		prompt:SetAttribute("PromptLabel", true)
		prompt.Triggered:Connect(openFirst)
		prompt.Parent = at
		model.Parent = folder
		firstCrate = { model = model, pop = pop, at = at.Position }
	end
end

-- The offer the NEXT card names: the cheapest.
local function nextOffer(): Ghost?
	local best: Ghost? = nil
	for _, id in order do -- (the catalogue's order settles a tie: after a Go Bigger every room costs the same, the Foundry first)
		local ghost = shown[id]
		if ghost and (not best or ghost.price < best.price) then
			best = ghost
		end
	end
	return best
end

-- ===== The NEXT card =====
local gui = Instance.new("ScreenGui")
gui.Name = "TycoonHudGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 1
local scale = Instance.new("UIScale")
scale.Name = "HudScale"
scale.Parent = gui

local card = Instance.new("ImageButton")
card.Name = "Next"
card.BackgroundTransparency = 1
card.AutoButtonColor = false
card.Size = UDim2.fromOffset(HudLayout.NEXT.X, HudLayout.NEXT.Y)
card.Visible = false
card.Parent = gui
Kit.setImage(card, "HudCard")
local cardPop = Instance.new("UIScale")
cardPop.Name = "Pop"
cardPop.Parent = card

local title = text(card, "Title", 18, UDim2.fromOffset(16, 9), UDim2.new(1, -120, 0, 24))
title:SetAttribute("KitKeepAlign", true)
title:SetAttribute("KitDisplay", true)
title.TextXAlignment = Enum.TextXAlignment.Left
local priceText = text(card, "Price", 18, UDim2.new(1, -112, 0, 9), UDim2.fromOffset(96, 24))
priceText:SetAttribute("KitKeepAlign", true)
priceText.TextXAlignment = Enum.TextXAlignment.Right
priceText.TextColor3 = Color3.fromRGB(255, 210, 46)
local track = Instance.new("ImageLabel")
track.Name = "Track"
track.BackgroundTransparency = 1
track.Position, track.Size = UDim2.fromOffset(14, 34), UDim2.new(1, -28, 0, 14)
track.ZIndex = 2
track.Parent = card
Kit.setImage(track, "BarTrack")
local clip = Instance.new("Frame")
clip.Name = "Clip"
clip.BackgroundTransparency = 1
clip.ClipsDescendants = true
clip.Position = UDim2.fromOffset(2, 2)
clip.Size = UDim2.new(0, 0, 1, -4)
clip.ZIndex = 3
clip.Parent = track
local fill = Instance.new("ImageLabel")
fill.Name = "Fill"
fill.BackgroundTransparency = 1
fill.Size = UDim2.new(0, HudLayout.NEXT.X - 32, 1, 0)
fill.ZIndex = 3
fill.Parent = clip
Kit.setImage(fill, "FillGold")
local income = text(card, "Income", 15, UDim2.fromOffset(14, 47), UDim2.new(1, -28, 0, 20))
income:SetAttribute("KitDisplay", true)
for _, t in { title, priceText, income } do
	Kit.text(t)
end
CashIcon.inline(priceText)
gui.Parent = playerGui

local GOALS = {
	roll = "OPEN YOUR FREE CRATE",
	scrap = "RIP SCRAP OFF THE CAR",
	ride = "STEAL THE RED CAR",
	robbery = "ROB SLOWFOODS",
} :: { [string]: string }

local pulse: Tween? = nil
local function setPulse(on: boolean)
	if on and not pulse then
		local t = TweenService:Create(cardPop, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.04 })
		pulse = t
		t:Play()
	elseif not on and pulse then
		pulse:Cancel()
		pulse = nil
		cardPop.Scale = 1
	end
end

local function hotLeft(): number
	local plot = myPlot()
	local untilAt = plot and plot:GetAttribute("HotUntil")
	return if typeof(untilAt) == "number" then math.max(0, untilAt - workspace:GetServerTimeNow()) else 0
end

local function drivingHome(): boolean
	for _, car in game:GetService("CollectionService"):GetTagged("PlayerCar") do
		if car:GetAttribute("Stolen") == player.UserId then
			return true
		end
	end
	return false
end

-- The robbery's own strip stands where the card does; on a phone the DROP button of a carried bar or crate too.
local function heistCardUp(): boolean
	local heist = playerGui:FindFirstChild("HeistHUD")
	local strip = heist and heist:FindFirstChild("HeistCard")
	local drop = heist and HudLayout.isTouch() and heist:FindFirstChild("DropSuppliesButton")
	return (strip ~= nil and strip:IsA("GuiObject") and strip.Visible) or (drop and drop:IsA("GuiObject") and drop.Visible) == true
end

local lastFill = -1
local function refreshCard()
	local ghost = nextOffer()
	local goal = player:GetAttribute("TycoonGoal")
	local ready = player:GetAttribute("TycoonCount") ~= nil and myPlot() ~= nil
	card.Visible = ready and not heistCardUp()
	if not card.Visible then
		return
	end
	local have = cash()
	local line = goal and GOALS[goal]
	if goal == "scrap" and player:GetAttribute("CarryingScrap") then
		line = "THROW IT IN THE PRESS"
	elseif goal == "ride" and drivingHome() then
		line = "DRIVE IT HOME"
	elseif player:GetAttribute("HaulWaiting") then
		line = if player:GetAttribute("AtHome") == false then "TAKE THE LOOT HOME" else "LOOT TO THE PRESS"
	elseif goal == "robbery" then
		local states = ReplicatedStorage.HeistShared:FindFirstChild("LocationState")
		if states and states:GetAttribute("SlowFoodsState") == "Cooldown" then
			line = if states:GetAttribute("Gas2GoState") == "Cooldown" then "STEAL A CAR AND CRUSH IT" else "ROB GAS2GO"
		end
	end
	local progress = 0
	if ghost then
		title.Text = line or `NEXT: {string.upper(ghost.label)}`
		priceText.Text = Economy.short(ghost.price)
		progress = math.clamp(have / ghost.price, 0, 1)
		if goal == "roll" then
			priceText.Text, progress = "FREE", 1
		end
	else
		title.Text = line or "NEXT: THE UPPER FLOOR"
		priceText.Text = "SOON"
	end
	setPulse(ghost ~= nil and progress >= 1 and (line == nil or goal == "roll"))
	if math.abs(progress - lastFill) > 0.003 then
		lastFill = progress
		TweenService:Create(clip, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(progress, if progress >= 1 then -4 else 0, 1, -4) }):Play()
	end
	-- the small line: what the base makes, or what waits in the box while you are out
	local hot = hotLeft()
	local rate = tonumber(player:GetAttribute("IncomePerSec")) or 0
	local box = tonumber(player:GetAttribute("CashBox")) or 0
	local boxCap = tonumber(player:GetAttribute("CashBoxCap")) or 0
	local words = if goal == "roll" then "YOUR FIRST CREW MEMBER" elseif rate <= 0 then "50 CASH A PART" else `+{Economy.short(rate)} CASH A SECOND`
	if player:GetAttribute("AtHome") == false and rate > 0 then
		words = if box >= boxCap and boxCap > 0 then `CASH BOX FULL {Economy.short(box)}` else `CASH BOX {Economy.short(box)}`
	end
	if hot > 0 then
		words = string.format("HOT x3  %d:%02d   %s", hot // 60, hot % 60, words)
	end
	income.Text = words
	income.TextColor3 = if hot > 0 then HOT else Color3.fromRGB(190, 214, 255)
end

local function layout()
	if Panels.hudAway() then
		return
	end
	local slot, s = HudLayout.nextBuy(player:GetAttribute("NewPlayer") == true)
	scale.Scale = s
	HudLayout.place(card, slot)
end
HudLayout.changed:Connect(layout)
player:GetAttributeChangedSignal("NewPlayer"):Connect(layout)
Panels.onChanged(function()
	task.delay(0.45, layout)
end)
layout()

card.Activated:Connect(function()
	Sounds.click():Play()
	if player:GetAttribute("TycoonGoal") == "roll" then
		openFirst()
		return
	end
	pointAtGhost = os.clock() + 8 -- (once the menu is closed the arrow still leads to the machine)
	Tycoon.OpenBuild:Fire()
end)

-- ===== The arrow =====
-- GuidePoint belongs to the map's route while one is set; without one it is ours: the opening's goal, or the ghost the
-- NEXT card was tapped for.
local mine: Vector3? = nil
local function steer()
	local now = player:GetAttribute("GuidePoint")
	if now ~= nil and now ~= mine then
		mine = nil
		return
	end
	local want: Vector3? = nil
	local goal = player:GetAttribute("TycoonGoal")
	local ghost = nextOffer()
	if goal == "roll" then
		want = firstCrate and firstCrate.at
	elseif os.clock() < pointAtGhost and ghost then
		want = ghost.point.Position
	elseif player:GetAttribute("HaulWaiting") then
		local press = marker("LoadPoint")
		want = press and press.Position
	elseif goal == "buy" and ghost and cash() >= ghost.price then
		want = ghost.point.Position
	elseif goal == "scrap" and ghost and cash() >= ghost.price then
		want = ghost.point.Position
	elseif goal == "buy" and player:GetAttribute("TycoonCount") == 0 then
		-- the first $250: the car, the press, the car
		local at = marker(if player:GetAttribute("CarryingScrap") then "LoadPoint" else "CarDrop")
		want = at and at.Position
	elseif goal then
		local at = player:GetAttribute("OpeningPoint")
		want = if typeof(at) == "Vector3" then at else nil
	end
	mine = want
	if now ~= want then
		player:SetAttribute("GuidePoint", want)
	end
end

-- ===== The server's beats =====
local function flash(words: string, amount: number?)
	local big = Instance.new("TextLabel")
	big.Name = "Pay"
	big.BackgroundTransparency = 1
	big.AnchorPoint = Vector2.new(0.5, 0)
	big.Position = UDim2.new(card.Position.X.Scale, card.Position.X.Offset, 0, card.Position.Y.Offset + HudLayout.NEXT.Y + 6)
	big.Size = UDim2.fromOffset(420, 44)
	big.TextSize = 34
	big.TextColor3 = Color3.fromRGB(255, 210, 46)
	big.Text = words
	big:SetAttribute("KitDisplay", true)
	big.Parent = gui
	Kit.text(big)
	if amount then
		CashIcon.attach(big)
	end
	local grow = Instance.new("UIScale")
	grow.Name = "Pop"
	grow.Scale = 0.4
	grow.Parent = big
	TweenService:Create(grow, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.7, function()
		TweenService:Create(big, TweenInfo.new(0.35), { TextTransparency = 1, Position = big.Position - UDim2.fromOffset(0, 26) }):Play()
		task.wait(0.4)
		big:Destroy()
	end)
	if amount and card.Visible then
		CashBurst.burstFrom(card, amount)
	end
end

local beats: { [string]: (...any) -> () } = {}
function beats.box(amount: number, offline: boolean)
	Sounds.play("CashOut")
	flash(`+{Economy.short(amount)}`, amount)
	Notifications.show({ text = if offline then `Your crew made {Economy.short(amount)} cash while you were gone.` else `The cash box paid out {Economy.short(amount)} cash.`, icon = Icons.Cash },
		if offline then "WELCOME BACK" else "CASH BOX")
end
function beats.haul(kind: string, amount: number)
	Sounds.play("Reward")
	flash(`+{Economy.short(amount)}`, amount)
	Notifications.show(if kind == "car" then "Crushed. The machines run three times as fast for 4 minutes." else "The loot is in. The machines run three times as fast for 4 minutes.", "RUNNING HOT")
end
function beats.lost(amount: number)
	Notifications.error(`{if amount > 0 then `{Economy.short(amount)} cash` else "The loot"} never got home.`, "LOOT LOST")
end
function beats.full()
	Notifications.show("Every base is taken. You get the next one that opens up.", "NO BASE YET")
end
function beats.base()
	Notifications.show("A base just opened up and it's yours. It's on your map.", "YOUR BASE")
end
function beats.recruit()
	Notifications.show("Word gets around the bar. Open CRATES for a free recruit.", "FREE RECRUIT")
end
function beats.joined(key: string, atPress: boolean)
	local member = CrewConfig.byKey[key]
	if member then
		Sounds.play("CrewRecruit")
		Notifications.show(if atPress then `{member.name} takes the press.` else `{member.name} walks with you now. Buy the Power Press and they'll run it.`, "NEW CREW")
	end
end
function beats.say(key: string, words: string)
	local character = CrewConfig.byKey[key]
	Notifications.show(words, if character then string.upper(character.name) else "CREW")
end
function beats.bigger(userId: number, times: number)
	if userId == player.UserId then
		Sounds.play("RevealLegendary")
		task.delay(2.4, function()
			flash(`INCOME x{Economy.REP ^ times} FOR GOOD`, nil)
		end)
	end
end
Remotes.Beat.OnClientEvent:Connect(function(kind: string, ...)
	local beat = beats[kind]
	if beat then
		beat(...)
	end
end)

-- ===== Life =====
local function watchPlot(plot: Instance)
	plot:GetAttributeChangedSignal("Owned"):Connect(refresh)
	plot:GetAttributeChangedSignal("Run"):Connect(function()
		for id, ghost in shown do
			ghost.model:Destroy()
			shown[id] = nil
		end
		refresh()
	end)
	refresh()
end
tycoons.ChildAdded:Connect(watchPlot)
for _, plot in tycoons:GetChildren() do
	watchPlot(plot)
end
for _, name in { "Plot", "TycoonCount", "TycoonRun" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
OpeningHud.start()

task.spawn(function()
	while true do
		task.wait(0.2)
		for _, ghost in shown do
			paint(ghost)
		end
		refreshFirstCrate()
		refreshCard()
		steer()
	end
end)
-- an affordable tag breathes
RunService.Heartbeat:Connect(function()
	local beat = 1 + 0.07 * math.sin(os.clock() * 5)
	for _, ghost in shown do
		ghost.pop.Scale = if ghost.rich then beat else 1
	end
	if firstCrate then
		firstCrate.pop.Scale = beat
	end
end)

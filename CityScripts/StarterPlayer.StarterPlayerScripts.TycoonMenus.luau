--!strict
-- The tycoon's two windows (2026-12-23):
--   BUILD  everything there is to buy, room by room, with its price; what is on offer can be bought here from anywhere on
--          the plot. Opens from the NEXT card (or N), and from a GO BIGGER ghost, which is asked twice here.
--   JOBS   who works at one post. Opens at the post itself: tap a face to put them there, the best free one first;
--          COME WITH ME takes the worker along in the place of somebody who walks with you.
-- UI.Panels keeps one window open at a time and slides the HUD away; UIScaleController fits both to the screen.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local UI = ReplicatedStorage:WaitForChild("UI")
local CashIcon = require(UI:WaitForChild("CashIcon"))
local Effects = require(UI:WaitForChild("Effects"))
local Kit = require(UI:WaitForChild("Kit"))
local Panels = require(UI:WaitForChild("Panels"))
local Sounds = require(UI:WaitForChild("Sounds"))
local Transitions = require(UI:WaitForChild("Transitions"))
local MenuFovBlur = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MenuFovBlur"))
local Notifications = require(ReplicatedStorage.Modules:WaitForChild("NotificationController")) :: any
local Crew = ReplicatedStorage:WaitForChild("Crew")
local CrewConfig = require(Crew:WaitForChild("Config")) :: any
local Portrait = require(Crew:WaitForChild("Portrait"))
local Gacha = require(ReplicatedStorage:WaitForChild("Gacha"):WaitForChild("Config")) :: any
local Tycoon = ReplicatedStorage:WaitForChild("Tycoon")
local Catalog = require(Tycoon:WaitForChild("Catalog"))
local Economy = require(Tycoon:WaitForChild("Economy"))
local Shop = require(Tycoon:WaitForChild("Shop"))
local Remotes = Tycoon:WaitForChild("Remotes")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local GOLD, SOFT = Color3.fromRGB(255, 210, 46), Color3.new(1, 1, 1) -- (2026-12-23: pale blue washed out on paper)

-- ===== A window =====
type Window = { panel: Frame, title: TextLabel, open: () -> (), close: () -> (), shown: () -> boolean }
local function window(name: string, w: number, h: number, colour: string, words: string, icon: string): Window
	local gui = Instance.new("ScreenGui")
	gui.Name = name .. "Gui"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.DisplayOrder = 30
	local panel = Instance.new("Frame")
	panel.Name = "Window"
	panel.AnchorPoint, panel.Position = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, 14)
	panel.Size = UDim2.fromOffset(w, h)
	panel.BackgroundColor3 = Color3.fromRGB(34, 53, 122)
	panel.Visible = false
	panel.Parent = gui
	Kit.skin(panel, "Paper", { always = true }) -- (2026-12-23: the comic page, like every window)
	local x = Instance.new("ImageButton")
	x.Name = "Close"
	x.BackgroundTransparency = 1
	x.Parent = panel
	Kit.window(panel, colour, words, icon, { close = x })
	gui.Parent = playerGui

	local isOpen = false
	local function close()
		if not isOpen then
			return
		end
		isOpen = false
		MenuFovBlur.close()
		Transitions.pop(panel, false)
		task.delay(0.16, function()
			if not isOpen then
				panel.Visible = false
			end
		end)
		Panels.closed(name)
	end
	local function open()
		if isOpen then
			return
		end
		MenuFovBlur.open()
		Panels.opened(name, close, panel)
		isOpen = true
		panel.Visible = true
		Transitions.pop(panel, true)
	end
	Effects.bindClose(x)
	x.Activated:Connect(close)
	player.CharacterRemoving:Connect(close)
	return { panel = panel, title = (panel :: any).KitHeader.Title, open = open, close = close, shown = function() return isOpen end }
end

local function label(parent: Instance, name: string, at: UDim2, box: UDim2, size: number, align: Enum.TextXAlignment?, plain: boolean?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Position, t.Size = at, box
	t.TextSize = size
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = ""
	t.ZIndex = 3
	if align then
		t:SetAttribute("KitKeepAlign", true)
		t.TextXAlignment = align
	end
	if not plain then
		t:SetAttribute("KitDisplay", true)
	end
	t.Parent = parent
	Kit.text(t)
	return t
end

local function scroller(parent: Instance, at: UDim2, box: UDim2): ScrollingFrame
	local f = Instance.new("ScrollingFrame")
	f.Name = "List"
	f.BackgroundTransparency, f.BorderSizePixel = 1, 0
	f.Position, f.Size = at, box
	f.AutomaticCanvasSize, f.CanvasSize = Enum.AutomaticSize.Y, UDim2.new()
	f.ScrollingDirection = Enum.ScrollingDirection.Y
	f.ScrollBarThickness, f.ScrollBarImageColor3 = 6, GOLD
	f.ZIndex = 2
	f.Parent = parent
	return f
end

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

-- ===== BUILD =====
local build = window("TycoonBuild", 640, 336, "Gold", "BUILD", "Upgrade")
local counted = label(build.panel, "Counted", UDim2.fromOffset(26, 34), UDim2.fromOffset(280, 26), 17, LEFT)
local earning = label(build.panel, "Earning", UDim2.new(1, -306, 0, 34), UDim2.fromOffset(280, 26), 17, RIGHT)
earning.TextColor3 = GOLD
CashIcon.attach(earning)
local list = scroller(build.panel, UDim2.fromOffset(20, 66), UDim2.new(1, -40, 1, -86))
local rowsLayout = Instance.new("UIListLayout")
rowsLayout.Padding, rowsLayout.SortOrder = UDim.new(0, 6), Enum.SortOrder.LayoutOrder
rowsLayout.Parent = list

type Row = { card: Frame, name: TextLabel, what: TextLabel, button: TextButton, piece: string }
local rows: { [string]: Row } = {} -- a buy's id, "room:<Room>" or "GoBigger"
local sureUntil = 0 -- GO BIGGER was tapped once; os.clock()

local function row(id: string, order: number, height: number, piece: string, words: string, what: string): Row
	local card = Instance.new("Frame")
	card.Name = id
	card.LayoutOrder = order
	card.Size = UDim2.new(1, -12, 0, height)
	card.BackgroundColor3 = Color3.fromRGB(43, 68, 141)
	card.Parent = list
	Kit.skin(card, piece, { always = true })
	local name = label(card, "Label", UDim2.fromOffset(16, 0), UDim2.new(0, 236, 1, -4), 18, LEFT)
	name.Text = words
	local about = label(card, "What", UDim2.fromOffset(256, 0), UDim2.new(1, -256 - 158, 1, -4), 15, LEFT, true)
	about.Text, about.TextColor3 = what, SOFT
	local button = Instance.new("TextButton")
	button.Name = "Buy"
	button.AnchorPoint, button.Position = Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, -2)
	button.Size = UDim2.fromOffset(138, 40)
	button.TextSize, button.TextColor3 = 17, Color3.new(1, 1, 1)
	button.BackgroundColor3 = Color3.fromRGB(67, 99, 194)
	button.ZIndex = 3
	button.Parent = card
	Kit.skin(button, "PillNavy", { always = true })
	CashIcon.inline(button) -- prices wear the coin, never "$" (2026-12-23)
	Effects.bind(button)
	return { card = card, name = name, what = about, button = button, piece = "PillNavy" }
end

local function pill(r: Row, piece: string, words: string, dim: boolean?)
	if r.piece ~= piece then
		r.piece = piece
		Kit.set(r.button, piece)
	end
	r.button.Text = words
	r.button.Active, r.button.Selectable = not dim, not dim
	r.name.TextTransparency = if dim and words ~= "OWNED" then 0.4 else 0
	r.button.TextTransparency = if dim and words ~= "OWNED" then 0.4 else 0
end

local paintBuild: () -> ()
local function press(id: string)
	local plot = Shop.plot()
	if not plot then
		return
	end
	local owned = Shop.owned(plot)
	if not table.find(Economy.offers(owned, Shop.run()), id) then
		return
	end
	local _, price = Economy.offer(id, owned, Shop.run())
	if id == "GoBigger" and Shop.cash() >= price and os.clock() > sureUntil then
		sureUntil = os.clock() + 4
		Sounds.click():Play()
		paintBuild()
		task.delay(4.1, paintBuild)
		return
	end
	if Shop.buy(id, price) and id == "GoBigger" then
		build.close() -- (the fire is worth seeing)
	end
end

local function makeRows()
	local order = 0
	for _, room in Catalog.ROOMS do
		order += 1
		local r = row("room:" .. room, order, 46, "Plate", string.upper(room), "")
		r.button.Activated:Connect(function() press("room:" .. room) end)
		rows["room:" .. room] = r
		for _, buy in Catalog.inRoom[room] do
			order += 1
			local gain = if buy.gain > 0 then `+{math.round(buy.gain * 100)}% INCOME` else "STARTS THE MONEY"
			local line = row(buy.id, order, 50, "Card", string.upper(buy.label), if buy.post then gain .. ", A JOB" else gain)
			line.button.Activated:Connect(function() press(buy.id) end)
			rows[buy.id] = line
		end
	end
	local big = row("GoBigger", order + 1, 60, "Card", "GO BIGGER", "BURN IT ALL DOWN. INCOME X2 FOR GOOD.")
	big.button.Activated:Connect(function() press("GoBigger") end)
	rows.GoBigger = big
end

function paintBuild()
	local plot = Shop.plot()
	if not build.shown() or not plot then
		return
	end
	local owned, run, cash = Shop.owned(plot), Shop.run(), Shop.cash()
	local offers = Economy.offers(owned, run)
	local have = 0
	for _, buy in Catalog.BUYS do
		local r = rows[buy.id]
		if owned[buy.id] then
			have += 1
			pill(r, "PillLime", "OWNED", true)
		elseif run > 0 then
			pill(r, "PillNavy", "WITH THE ROOM", true)
		elseif table.find(offers, buy.id) then
			pill(r, if cash >= buy.price then "PillGold" else "PillNavy", (if cash >= buy.price then "BUY " else "") .. Economy.short(buy.price))
		else
			pill(r, "PillNavy", Economy.short(buy.price), true)
		end
	end
	for _, room in Catalog.ROOMS do
		local r = rows["room:" .. room]
		local id = "room:" .. room
		local sold = table.find(offers, id) ~= nil
		r.button.Visible = sold
		if sold then
			local _, price = Economy.offer(id, owned, run)
			pill(r, if cash >= price then "PillGold" else "PillNavy", (if cash >= price then "BUY " else "") .. Economy.short(price))
			r.what.Text = "The whole room back"
		else
			local n = 0
			for _, buy in Catalog.inRoom[room] do
				n += if owned[buy.id] then 1 else 0
			end
			r.what.Text = `{n} of {#Catalog.inRoom[room]}`
		end
	end
	local big = rows.GoBigger
	if table.find(offers, "GoBigger") then
		local rich = cash >= Catalog.GO_BIGGER
		if rich and os.clock() < sureUntil then
			pill(big, "PillRed", "SURE? TAP AGAIN")
		else
			pill(big, if rich then "PillGold" else "PillNavy", Economy.short(Catalog.GO_BIGGER))
		end
	else
		pill(big, "PillNavy", if run >= Catalog.RUNS then "SOON" else Economy.short(Catalog.GO_BIGGER), true)
	end
	counted.Text = `{have} OF {#Catalog.BUYS} BOUGHT`
	earning.Text = `+{Economy.short(tonumber(player:GetAttribute("IncomePerSec")) or 0)} A SECOND`
end

local function openBuild(at: string?)
	if build.shown() then
		build.close()
		return
	end
	local plot = Shop.plot()
	if not plot then
		return
	end
	if not next(rows) then
		makeRows()
	end
	build.open()
	paintBuild()
	-- the first thing on offer in view
	local target = rows[at or Economy.offers(Shop.owned(plot), Shop.run())[1] or "GoBigger"]
	-- (kept on it while the window pops open: a CanvasPosition is in pixels and does not grow with the window)
	task.spawn(function()
		local spent = 0 -- (frames, not the clock: the first opening builds every row, and one long frame would use it all up)
		while target and spent < 0.6 and build.shown() do
			spent += math.min(RunService.Heartbeat:Wait(), 1 / 30)
			local k = math.max(list.AbsoluteSize.X / (640 - 40), 0.05)
			list.CanvasPosition = Vector2.new(0, math.max(0, target.card.AbsolutePosition.Y - list.AbsolutePosition.Y + list.CanvasPosition.Y - 60 * k))
		end
	end)
end
Tycoon:WaitForChild("OpenBuild").Event:Connect(openBuild)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.N and (build.shown() or Panels.current() == nil) then
		openBuild()
	end
end)

-- ===== JOBS =====
local jobs = window("TycoonJobs", 640, 336, "Sky", "JOB", "Crew")
local about = label(jobs.panel, "About", UDim2.fromOffset(26, 34), UDim2.new(1, -52, 0, 26), 16, LEFT, true)
about.TextColor3 = SOFT
local faces = scroller(jobs.panel, UDim2.fromOffset(20, 66), UDim2.new(1, -40, 1, -146))
local facesLayout = Instance.new("UIGridLayout")
facesLayout.CellSize, facesLayout.CellPadding = UDim2.fromOffset(110, 142), UDim2.fromOffset(8, 8)
facesLayout.SortOrder = Enum.SortOrder.LayoutOrder
facesLayout.Parent = faces
local along = Instance.new("TextButton")
along.Name = "ComeWithMe"
along.AnchorPoint, along.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -18)
along.Size = UDim2.fromOffset(260, 50)
along.Text = "COME WITH ME"
along.TextSize, along.TextColor3 = 20, Color3.new(1, 1, 1)
along.BackgroundColor3 = Color3.fromRGB(67, 99, 194)
along.ZIndex = 3
along.Parent = jobs.panel
Kit.skin(along, "ButtonGold", { always = true })
Effects.bind(along)
local nobody = label(jobs.panel, "Nobody", UDim2.fromOffset(40, 110), UDim2.new(1, -80, 0, 60), 18)
nobody.Text = "Nobody to put to work yet. Open CRATES for a recruit."

local post: Catalog.Buy? = nil

local function ask(key: string)
	local id = post and post.id
	local ok, done, why = pcall(function()
		return Remotes.Job:InvokeServer(id, key)
	end)
	if ok and done then
		Sounds.play("CrewRecruit")
		Notifications.show(tostring(why), "CREW")
		jobs.close()
	elseif not ok or why ~= "" then
		Sounds.denied():Play()
		Notifications.error(if ok then tostring(why) else "Try again in a moment.", "CREW")
	end
end
along.Activated:Connect(function() ask("with") end)

local function roster(): { [string]: any }
	local ok, data = pcall(HttpService.JSONDecode, HttpService, tostring(player:GetAttribute("CrewRoster") or "{}"))
	return if ok and type(data) == "table" then data else {}
end

local function paintJobs()
	local buy = post
	local plot = Shop.plot()
	if not (jobs.shown() and buy and plot) then
		return
	end
	for _, c in faces:GetChildren() do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	jobs.title.Text = string.upper(buy.label)
	about.Text = `{buy.trade} crew are half again as good here.`
	local at = Shop.read(plot, "Jobs")
	local where: { [string]: string } = {}
	for id, key in at do
		where[key] = id
	end
	local walking = string.split(tostring(player:GetAttribute("CrewSlots") or ""), ",")
	local trainee = player:GetAttribute("CrewTrainKey")
	local people = {}
	for key, member in roster() do
		local character = CrewConfig.byKey[key]
		if character then
			local home = where[key]
			local kind = if home == buy.id then 0 elseif key == trainee then 4 elseif table.find(walking, key) then 3 elseif home then 2 else 1
			table.insert(people, { key = key, character = character, member = member, kind = kind, home = home,
				worth = Economy.quality(character.rarity, member.stars or 1, CrewConfig.TRADES[key] == buy.trade) })
		end
	end
	table.sort(people, function(a, b)
		if a.kind ~= b.kind then
			return a.kind < b.kind
		elseif a.worth ~= b.worth then
			return a.worth > b.worth
		end
		return a.key < b.key
	end)
	local bestFree = true
	for i, p in people do
		local tile = Instance.new("TextButton")
		tile.Name = p.key
		tile.LayoutOrder = i
		tile.Text = ""
		tile.BackgroundColor3 = Color3.fromRGB(43, 68, 141)
		tile.ZIndex = 2
		tile.Parent = faces
		Kit.skin(tile, if p.kind == 0 then "SlotSelected" else "Slot", { always = true })
		local holder = Instance.new("Frame")
		holder.Name = "Face"
		holder.BackgroundTransparency = 1
		holder.AnchorPoint, holder.Position, holder.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8), UDim2.fromOffset(64, 64)
		holder.ZIndex = 3
		holder.Parent = tile
		Portrait.fill(holder, p.key, false, 0.35)
		local name = label(tile, "Name", UDim2.fromOffset(4, 72), UDim2.new(1, -8, 0, 22), 15)
		name.Text = string.upper(p.member.name or p.character.name)
		name.TextColor3 = Gacha.COLORS[p.character.rarity] or Color3.new(1, 1, 1)
		local worth = label(tile, "Worth", UDim2.fromOffset(4, 92), UDim2.new(1, -8, 0, 22), 17)
		worth.Text = `{math.round(p.worth * 100)}%`
		local tag = label(tile, "Tag", UDim2.fromOffset(4, 112), UDim2.new(1, -8, 0, 20), 14, nil, true)
		tag.TextColor3 = SOFT
		if p.kind == 0 then
			tag.Text, tag.TextColor3 = "WORKS HERE", Color3.fromRGB(155, 225, 93)
		elseif p.kind == 1 then
			tag.Text = if bestFree then "BEST PICK" else "FREE"
			tag.TextColor3 = if bestFree then GOLD else SOFT
			bestFree = false
		elseif p.kind == 2 then
			tag.Text = string.upper((Catalog.byId[p.home :: string] :: any).job or "AT WORK")
		elseif p.kind == 3 then
			tag.Text = "WITH YOU"
		else
			tag.Text = "TRAINING"
		end
		if p.kind ~= 0 and p.kind ~= 4 then
			Effects.bind(tile)
			tile.Activated:Connect(function() ask(p.key) end)
		else
			tile.AutoButtonColor, tile.Selectable = false, false
		end
	end
	nobody.Visible = #people == 0
	along.Visible = at[buy.id] ~= nil
	faces.Size = UDim2.new(1, -40, 1, if along.Visible then -146 else -86)
end

-- The prompts at the posts, for their owner only.
local prompts: { [string]: ProximityPrompt } = {}
local function refreshPrompts()
	local plot = Shop.plot()
	local purchases = plot and plot:FindFirstChild("Purchases")
	local at = Shop.read(plot, "Jobs")
	for _, id in Catalog.POSTS do
		local machine = purchases and purchases:FindFirstChild(id)
		local spot = machine and machine:FindFirstChild("Spot_1")
		local prompt = prompts[id]
		if prompt and prompt.Parent ~= spot then
			prompt:Destroy()
			prompts[id] = nil
			prompt = nil :: any
		end
		-- (the opening gives the first job by itself; the window comes with the second post)
		if spot and spot:IsA("BasePart") and (tonumber(player:GetAttribute("TycoonCount")) or 0) >= 5 then
			if not prompt then
				local p = Instance.new("ProximityPrompt")
				p.Name = "JobPrompt"
				p.Style = Enum.ProximityPromptStyle.Custom
				p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = 0, 8, false
				p:SetAttribute("PromptLabel", true)
				p:SetAttribute("HideIfPlayerAttribute", "CarryingScrap")
				p.Triggered:Connect(function()
					post = Catalog.byId[id]
					jobs.open()
					paintJobs()
				end)
				p.Parent = spot
				prompts[id] = p
				prompt = p
			end
			local words = if at[id] then "CREW" else "PUT TO WORK"
			if prompt.ActionText ~= words then
				prompt.ActionText = words
			end
		end
	end
end

local crewWords = { CrewRoster = true, CrewSlots = true, CrewTrainKey = true }
player.AttributeChanged:Connect(function(name)
	if crewWords[name] then
		paintJobs()
	elseif name == "TycoonCount" or name == "TycoonRun" then
		paintBuild()
	end
end)

task.spawn(function()
	while true do
		task.wait(0.5)
		refreshPrompts()
		if build.shown() then
			paintBuild()
		end
	end
end)

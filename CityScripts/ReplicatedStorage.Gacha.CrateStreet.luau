--!strict
-- The crate screen's pages (2026-12-23, "Getaway Comic"; StarterGui.CrateStreetGui, built by BuildScripts.BuildCrateStreetGui).
-- Shows what CrateController tells it and says what was pressed; it holds no money, keys or rolls. One crate stands on the
-- street at a time: STANDARD and PREMIUM swap it (the 3D crate is Gacha.CrateStage).
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Config = require(script.Parent:WaitForChild("Config"))
local Economy = require(ReplicatedStorage:WaitForChild("Tycoon"):WaitForChild("Economy"))
local Icons = require(UI:WaitForChild("Icons")) :: { [string]: string }
local Kit = require(UI:WaitForChild("Kit"))
local Lively = require(UI:WaitForChild("Lively"))
local Sounds = require(UI:WaitForChild("Sounds"))
local TiltStage = require(UI:WaitForChild("TiltStage"))

local CrateStreet = {}

export type State = {
	kind: string, -- "Weapons" or "Recruits"
	crate: string, -- "Standard" or "Premium"
	name: string, -- under the crate
	cash: number, keys: number,
	one: number, ten: number, -- what a Standard roll costs now
	free: number, -- free Standard rolls waiting
	freeRecruit: boolean,
	restricted: boolean, -- paid random items are closed to this player: free rolls only
	since: { Epic: number, Legendary: number },
	robux: { number }, -- live prices of 1 and 10 keys
}
export type Item = { image: string, text: string?, color: Color3 }

-- Where the buttons sit for each crate: middle y and height (units), the label's size.
local LAYOUT = {
	Standard = { One = { 87, 132 }, Ten = { 197, 74 }, Pity = { 270, 326 } },
	Premium = { One = { 60, 78 }, Ten = { 138, 72 }, Buy = { 210, 66 }, Pity = { 270, 326 } },
}
local ORDER = { "Title", "Tabs", "Wallet", "Left", "Right", "CrateName", "Cards" }
local INK_LIFT = 2 -- a button's lip is under its face: words sit this much above the box's middle
local STEP, CARD = 92, Vector2.new(90, 112) -- the fan of cards
local WIDTH, MIDDLE = 322, 182 -- a page's buttons: how wide, and the page's middle
local PICKED, WAITING = Color3.fromRGB(112, 48, 176), Color3.fromRGB(45, 48, 96) -- the two crates' panels
local FAN_REST, FAN_MOVE = 1.5, 0.45 -- s between steps, s a step takes

local view: any = nil
local pages: { [string]: any } = {}
local current: State? = nil
local cards: { { o: any, item: Item?, lift: number, over: boolean } } = {}
local items: { Item } = {}
local turned = 0 -- how many cards the fan has moved on
local fanClock = 0

local function commas(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function percent(odds: number): string
	local p = math.round(odds * 1000) / 10
	return if p == math.floor(p) then `{p}%` else string.format("%.1f%%", p)
end

local function put(o: GuiObject, x: number, y: number, w: number, h: number)
	o.Position = UDim2.fromOffset(x, y)
	o.Size = UDim2.fromOffset(w, h)
end

-- How wide a price draws at 30 units (Luckiest Guy: digits 17, commas and dots 9).
local function wide(price: string): number
	local _, thin = string.gsub(price, "[,%.]", "")
	return #price * 17 - thin * 8
end

-- A roll button: its word, then what it costs behind the coin or the key; stacked when tall, in one row when not.
-- The row is measured in letters, so it stays centred for "300" and for "12,700".
local function dress(o: any, w: number, h: number, label: string, price: string?, coin: string?)
	o.Size = UDim2.fromOffset(w, h)
	local face = h / 2 - INK_LIFT
	o.Price.Visible, o.Coin.Visible = price ~= nil, price ~= nil and coin ~= nil
	o.Label.Text = label
	if not price then
		put(o.Label, w / 2, face, w - 32, h - 20)
		return
	end
	o.Price.Text = price
	if coin then
		o.Coin.Image = coin
	end
	local digits = wide(price) * (if h >= 100 then 1.4 else 1.13)
	local icon = if coin then 46 else 0
	if h >= 100 then
		put(o.Label, w / 2, face - 25, w - 40, 72)
		local x = (w - digits - icon) / 2
		put(o.Coin, x + 20, face + 34, 44, 44)
		put(o.Price, x + icon + digits / 2, face + 34, digits + 8, 46)
	elseif not coin then
		put(o.Label, w / 2, face - 13, w - 26, 28)
		put(o.Price, w / 2, face + 14, w - 26, 28)
	else
		local words = w - 44 - digits - icon
		put(o.Label, 20 + words / 2, face, words, 46)
		put(o.Coin, 24 + words + 20, face, 42, 42)
		put(o.Price, 24 + words + icon + digits / 2, face, digits + 8, 42)
	end
end

local function fanCard(): any
	local c = Instance.new("Frame")
	c.Name = "Card"
	c.BackgroundTransparency = 1
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(CARD.X, CARD.Y)
	c.Active = true -- (the pointer lifts it)
	local rim = Instance.new("ImageLabel")
	rim.Name = "Rim"
	rim.BackgroundTransparency = 1
	rim.Size = UDim2.fromScale(1, 1)
	rim.ZIndex = 3
	rim.Parent = c
	local fill = Instance.new("ImageLabel") -- the rarity's colour, inside the frame's ink
	fill.Name = "Fill"
	fill.BackgroundTransparency = 1
	fill.Position = UDim2.fromOffset(6, 6)
	fill.Size = UDim2.new(1, -12, 1, -12)
	fill.Parent = c
	for o, name in { [fill] = "FanFill", [rim] = "FanCard" } do
		local p = Kit.PIECES[name]
		o.Image, o.ScaleType, o.SliceCenter = p.id, Enum.ScaleType.Slice, p.slice
		o:SetAttribute("Weight", 1)
	end
	local size = Instance.new("UIScale")
	size.Name = "Zoom"
	size.Parent = c
	local art = Instance.new("ImageLabel")
	art.Name = "Art"
	art.BackgroundTransparency = 1
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.48)
	art.Size = UDim2.fromScale(0.88, 0.8)
	art.ScaleType = Enum.ScaleType.Fit
	art.ZIndex = 2
	art.Parent = c
	local letters = pages.CrateName.Text:Clone()
	letters.Name = "Letters"
	letters.AnchorPoint = Vector2.new(0.5, 0.5)
	letters.Position = UDim2.fromScale(0.5, 0.48)
	letters.Size = UDim2.fromScale(0.8, 0.5)
	letters.ZIndex = 2
	letters.Parent = c
	c.Parent = pages.Cards
	return c
end

-- The fan: the middle card is the big one, the ends fade out as they leave.
local function fan(at: number)
	local n = #cards
	if n == 0 or #items == 0 then
		return
	end
	local half = (n - 1) / 2
	local base = math.floor(at)
	for i, c in cards do
		local slot = i - 1 - half - (at - base)
		local far = math.abs(slot)
		local near = math.max(0, 1 - far)
		local item = items[(base + i - 1) % #items + 1]
		local o = c.o
		o.Position = UDim2.new(0.5, slot * STEP + math.sign(slot) * math.min(far, 1) * 16, 0.5, 14 + far * 3 - near * 16 - c.lift * 14)
		o.Rotation = slot * 2.5
		o.ZIndex = 10 - math.floor(far + 0.5)
		o.Zoom.Scale = 0.96 + 0.28 * near + 0.08 * c.lift
		if c.item ~= item then
			c.item = item
			o.Fill.ImageColor3 = item.color
			o.Art.Image = item.image
			o.Letters.Text = item.text or ""
		end
		o.Visible = far < half
	end
	local glow = pages.Cards.Glow -- behind the middle card; it dips while the next one steps in
	glow.Size = UDim2.fromOffset(220, 190):Lerp(UDim2.fromOffset(120, 110), math.sin(math.clamp(at - base, 0, 1) * math.pi))
end

local function step(dt: number)
	if not (view and view.open) or #items == 0 then
		return
	end
	local held = false
	for _, c in cards do
		c.lift += ((if c.over then 1 else 0) - c.lift) * math.min(1, dt * 14)
		held = held or c.over
	end
	fanClock = if held then math.min(fanClock + dt, FAN_REST) else fanClock + dt -- a card under the pointer waits for it
	local part = math.clamp((fanClock - FAN_REST) / FAN_MOVE, 0, 1)
	fan(turned + TweenService:GetValue(part, Enum.EasingStyle.Back, Enum.EasingDirection.Out))
	if part >= 1 then
		turned += 1
		fanClock = 0
	end
end

function CrateStreet.items(list: { Item })
	items = list
	turned, fanClock = 0, 0
	for _, c in cards do
		c.item = nil
	end
	fan(0)
end

function CrateStreet.refresh(state: State)
	current = state
	local standard = state.crate == "Standard"
	pages.Wallet.Cash.Value.Text = commas(state.cash)
	pages.Wallet.Keys.Value.Text = commas(state.keys)
	pages.CrateName.Text.Text = state.name
	for _, name in { "Weapons", "Recruits" } do
		local tab = pages.Tabs[name]
		local piece = Kit.PIECES[if state.kind == name then "TabOn" else "TabOff"]
		tab.Image = piece.id
		tab.ImageColor3 = Color3.new(1, 1, 1)
	end
	pages.Tabs.Recruits.Free.Visible = state.freeRecruit
	for _, name in { "Standard", "Premium" } do
		local pick, on = pages.Left[name], state.crate == name
		pick.Glow.Visible = on
		pick.Panel.BackgroundColor3 = if on then PICKED else WAITING
		pick.ZIndex = if on then 4 else 3
	end
	for rarity, odds in Config.ODDS[state.crate] do
		local row = pages.Left[rarity]
		row.Odds.Text = percent(odds)
		local dim = if odds > 0 then 0 else 0.6
		row.Badge.ImageTransparency, row.Badge.Letter.TextTransparency = dim, dim
		row.Label.TextTransparency, row.Odds.TextTransparency = dim, dim
	end

	local right = pages.Right
	local place = LAYOUT[state.crate] :: any
	for _, b in { "One", "Ten" } do
		right[b].Position = UDim2.fromOffset(MIDDLE, place[b][1])
	end
	local paid = not state.restricted
	if standard then
		local free = if state.free == 1 then "FREE" else `FREE x{state.free}`
		if state.free > 0 then
			dress(right.One, WIDTH, place.One[2], "ROLL", free, nil)
		elseif paid then
			dress(right.One, WIDTH, place.One[2], "ROLL", Economy.short(state.one), Icons.Cash)
		else
			dress(right.One, WIDTH, place.One[2], "FREE ROLLS ONLY")
		end
		dress(right.Ten, WIDTH, place.Ten[2], "ROLL X10", Economy.short(state.ten), Icons.Cash)
	else
		if paid then
			dress(right.One, WIDTH, place.One[2], "OPEN", "1", Icons.Key)
		else
			dress(right.One, WIDTH, place.One[2], "NOT AVAILABLE")
		end
		dress(right.Ten, WIDTH, place.Ten[2], "OPEN X10", "10", Icons.Key)
		dress(right.Buy1, 159, place.Buy[2], "1 KEY", `R${state.robux[1]}`)
		dress(right.Buy10, 159, place.Buy[2], "10 KEYS", `R${state.robux[2]}`)
		right.Buy1.Position, right.Buy10.Position = UDim2.fromOffset(MIDDLE - 81, place.Buy[1]), UDim2.fromOffset(MIDDLE + 81, place.Buy[1])
	end
	right.Ten.Visible = paid
	right.Buy1.Visible, right.Buy10.Visible = paid and not standard, paid and not standard
	for i, promise in { { "Epic", Config.PITY_EPIC }, { "Legendary", Config.PITY_LEGENDARY } } do
		local row = right[promise[1]]
		local since = math.clamp((state.since :: any)[promise[1]], 0, promise[2] :: number)
		row.Position = UDim2.fromOffset(MIDDLE, place.Pity[i])
		row.Count.Text = `{since}/{promise[2]}`
		row.Bar.Room.Fill.Size = UDim2.fromScale(since / (promise[2] :: number), 1)
		row.Bar.Room.Fill.Visible = since > 0
	end
end

-- Edit shows the screen as a player finds it (BuildScripts.BuildCrateStreetGui).
function CrateStreet.preview(screen: ScreenGui, state: State)
	for _, slot in screen:GetChildren() do
		pages[slot.Name] = slot:FindFirstChild("Page")
	end
	CrateStreet.refresh(state)
end

-- `on` = what a press does: tab(kind), pick(crate), roll(count), buy(1 or 2), close()
function CrateStreet.bind(screen: ScreenGui, on: { [string]: (any) -> () })
	view = TiltStage.new(screen)
	for name, slot in view.slots do
		pages[name] = slot.page
	end
	for _, name in { "Weapons", "Recruits" } do
		local tab = pages.Tabs[name]
		Lively.bind(tab, { grow = 1.05, over = function(over)
			-- the waiting tab lights up in the shown one's blue
			local lit = over and current ~= nil and current.kind ~= name
			tab.ImageColor3 = if lit then Color3.fromRGB(150, 190, 255) else Color3.new(1, 1, 1)
		end })
		tab.Activated:Connect(function()
			on.tab(name)
		end)
	end
	for _, name in { "Standard", "Premium" } do
		local pick = pages.Left[name]
		Lively.bind(pick, { visual = pick.Icon, grow = 1.16, tip = -7, over = function(over)
			if current and current.crate ~= name then
				pick.Panel.BackgroundColor3 = if over then WAITING:Lerp(PICKED, 0.45) else WAITING
			end
		end })
		pick.Activated:Connect(function()
			on.pick(name)
		end)
	end
	for name, count in { One = 1, Ten = 10 } do
		Lively.bind(pages.Right[name], { grow = 1.07, tip = -2 })
		pages.Right[name].Activated:Connect(function()
			on.roll(count)
		end)
	end
	for i, name in { "Buy1", "Buy10" } do
		Lively.bind(pages.Right[name], { tip = if i == 1 then -2 else 2 })
		pages.Right[name].Activated:Connect(function()
			on.buy(i)
		end)
	end
	Lively.bind(pages.Wallet.Close, { grow = 1.14, tip = 8 })
	pages.Wallet.Close.Activated:Connect(function()
		on.close(nil)
	end)
	RunService.RenderStepped:Connect(step)
end

function CrateStreet.show()
	-- fewer cards where the pages reach down beside them (short, wide phones)
	local screen = TiltStage.screen(view.gui)
	local units = screen / TiltStage.unit(screen)
	local n = (if units.Y < 655 or not TiltStage.tilts() then 5 else 7) + 2 -- one spare at each end, for the step
	if #cards ~= n then
		for _, c in cards do
			c.o:Destroy()
		end
		table.clear(cards)
		for i = 1, n do
			local card = { o = fanCard(), lift = 0, over = false }
			card.o.MouseEnter:Connect(function()
				card.over = true
				Sounds.hover():Play()
			end)
			card.o.MouseLeave:Connect(function()
				card.over = false
			end)
			cards[i] = card
		end
		fan(turned)
	end
	view:show(ORDER)
	CrateStreet.padTo(pages.Right, 0.9) -- once the pages are in
end

-- A gamepad starts on `page`'s first button (Panels picks one when a window opens; these pages come in later).
function CrateStreet.padTo(page: Instance, after: number)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		task.delay(after, function()
			local gui = page:FindFirstAncestorWhichIsA("LayerCollector")
			if gui and gui.Enabled then
				GuiService:Select(page)
			end
		end)
	end
end

function CrateStreet.hide()
	view:hide()
	for _, page in pages do
		Lively.rest(page)
	end
	for _, c in cards do
		c.over = false
	end
end

return CrateStreet

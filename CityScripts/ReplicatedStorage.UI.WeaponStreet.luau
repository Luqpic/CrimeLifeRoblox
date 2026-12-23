--!strict
-- The weapon shop's pages (2026-12-23, "Getaway Comic"; StarterGui.WeaponStreetGui, built by BuildScripts.BuildWeaponStreetGui).
-- Shows what WeaponaryShopController tells it and says what was pressed; it holds no money, weapons or skins. The weapon
-- itself hangs on the street between the pages (UI.StreetStage): a drag there turns it, on a gamepad the right stick.
--   left: the six categories and their weapons      right: STATS (buy or upgrade, equip, six bars) or SKINS
--   middle: the weapon's name, rarity and level     bottom: the four weapons you carry
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Icons = require(UI:WaitForChild("Icons")) :: { [string]: string }
local Kit = require(UI:WaitForChild("Kit"))
local Lively = require(UI:WaitForChild("Lively"))
local StreetStage = require(UI:WaitForChild("StreetStage"))
local TiltStage = require(UI:WaitForChild("TiltStage"))
local CrateStreet = require(ReplicatedStorage:WaitForChild("Gacha"):WaitForChild("CrateStreet"))

local WeaponStreet = {}

export type Item = {
	name: string, image: string, color: Color3, -- its rarity's
	state: string, stateColor: Color3, coin: boolean?, -- what it costs, or OWNED, a rarity, GAMEPASS
	owned: boolean, slot: number?,
}
export type Act = { label: string, price: string?, icon: string?, piece: string } -- piece = the button's picture
export type State = {
	tab: string, -- "Stats" or "Skins"
	cash: number, spray: number,
	category: string, items: { Item },
	shown: string, name: string, line: string, note: string, -- the weapon in the middle: which, its name in capitals, rarity and
	-- level (rich text), description
	axes: { any }, gain: { ratio: number, text: string }?, -- what the next upgrade adds to the first bar
	act: Act, equip: { label: string, piece: string }?,
	slots: { [number]: { name: string, image: string, color: Color3 } }, picking: boolean,
	skin: string, skinAct: Act, -- the skin on show: its name, and the button under the swatches
	worn: string, trying: string?, locked: { [string]: string }, -- palette key -> its price in words
}

WeaponStreet.CATEGORIES = {
	{ key = "Melee", word = "MELEE", icon = "Melee" },
	{ key = "Pistol", word = "PISTOL", icon = "Pistol" },
	{ key = "AutoRifle", word = "RIFLES", icon = "Rifle" },
	{ key = "Shotgun", word = "SHOTGUN", icon = "Shotgun" },
	{ key = "Owned", word = "OWNED", icon = "Check" },
	{ key = "Gamepass", word = "PASSES", icon = "Store" },
}
WeaponStreet.ROW = 72 -- units from one weapon to the next
WeaponStreet.EMPTY = Color3.fromRGB(58, 54, 104) -- an empty slot's card

local ORDER = { "Title", "Tabs", "Wallet", "Left", "Right", "Weapon", "Slots" }
local PICKED, WAITING = Color3.fromRGB(112, 48, 176), Color3.fromRGB(45, 48, 96) -- (the crates' two panels)
local WHITE, GOLD = Color3.new(1, 1, 1), Color3.fromRGB(255, 210, 46)
local WIDTH, HALF = 322, 212 -- the main button alone, and with EQUIP beside it
local SETTLE = TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local view: any = nil
local pages: { [string]: any } = {}
local current: State? = nil
local press: { [string]: (any) -> () } = {}
local wired: { [Instance]: boolean } = {}
local cards: { { o: any, lift: number, over: boolean } } = {}
local stepping: RBXScriptConnection? = nil
local hinted = false -- DRAG TO TURN was understood

function WeaponStreet.commas(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function put(o: GuiObject, x: number, y: number, w: number, h: number)
	o.Position = UDim2.fromOffset(x, y)
	o.Size = UDim2.fromOffset(w, h)
end

local function piece(o: any, name: string)
	local p = Kit.PIECES[name]
	o.Image, o.SliceCenter = p.id, p.slice
end

-- A big button: its word and what it costs, centred with its icon for "50" as for "12,700".
local function dress(o: any, w: number, act: Act)
	piece(o, act.piece)
	local h = o.Size.Y.Offset
	o.Size = UDim2.fromOffset(w, h)
	o.Label.Text = act.label
	o.Interactable = act.piece ~= "ButtonGrey" -- grey only says how it is
	o.Price.Visible, o.Icon.Visible = act.price ~= nil, act.price ~= nil and act.icon ~= nil
	if not act.price then
		put(o.Label, w / 2, h / 2 - 3, w - 36, h - 22)
		return
	end
	o.Price.Text = act.price
	o.Icon.Image = act.icon or ""
	local icon = if act.icon then 42 else 0
	local _, thin = string.gsub(act.price, "[,%.]", "")
	local letters = (#act.price - thin * 0.47) * o.Price.Cap:GetAttribute("Weight") * 0.57 -- (how wide Luckiest Guy draws)
	if h >= 90 then
		put(o.Label, w / 2, h * 0.33, w - 30, h * 0.52)
		local x = (w - letters - icon) / 2
		put(o.Icon, x + 19, h * 0.69, 38, 38)
		put(o.Price, x + icon + letters / 2, h * 0.69, letters + 12, h * 0.4)
	else -- one row
		local words = w - 40 - letters - icon
		put(o.Label, 20 + words / 2, h / 2 - 3, words, h - 22)
		put(o.Icon, 20 + words + 19, h / 2 - 3, 38, 38)
		put(o.Price, 20 + words + icon + letters / 2, h / 2 - 3, letters + 8, h - 26)
	end
end

local function row(i: number): any
	local list = pages.Left.List
	local r = list:FindFirstChild("Row" .. i)
	if not r then
		r = list.Row1:Clone()
		r.Name = "Row" .. i
		r.Position = UDim2.fromOffset(r.Position.X.Offset, (i - 0.5) * WeaponStreet.ROW)
		local hover = r:FindFirstChild("Hover") :: UIScale?
		if hover then
			hover.Scale = 1
		end
		r.Parent = list
	end
	if view and not wired[r] then
		wired[r] = true
		Lively.bind(r, { grow = 1.03, tip = 0, over = function(over)
			r.Art.Rotation = if over then -5 else 0
		end })
		r.Activated:Connect(function()
			local item = current and current.items[i]
			if item then
				press.weapon(item.name)
			end
		end)
	end
	return r
end

local function fillList(state: State)
	local list = pages.Left.List
	for i, item in state.items do
		local r = row(i)
		r.Visible = true
		piece(r, if item.name == state.shown then "TabOn" else "TabOff")
		r.Art.Fill.ImageColor3 = item.color
		r.Art.Picture.Image = item.image
		r.Label.Text = string.upper(item.name)
		r.State.Text = item.state
		r.State.TextColor3 = item.stateColor
		r.Coin.Visible = item.coin == true
		r.State.Position = UDim2.fromOffset(if item.coin then 116 else 88, r.State.Position.Y.Offset)
		r.Slot.Visible = item.slot ~= nil
		r.Slot.Number.Text = tostring(item.slot or "")
		r.Lock.Visible = not item.owned
	end
	local i = #state.items + 1
	while list:FindFirstChild("Row" .. i) do
		list["Row" .. i].Visible = false
		i += 1
	end
	list.CanvasSize = UDim2.fromOffset(0, #state.items * WeaponStreet.ROW)
end

local function fillBar(o: any, ratio: number)
	local size = UDim2.fromScale(if ratio > 0 then math.clamp(ratio, 0.08, 1) else 0, 1)
	if view then
		TweenService:Create(o, SETTLE, { Size = size }):Play()
	else
		o.Size = size
	end
end

function WeaponStreet.refresh(state: State)
	current = state
	WeaponStreet.wallet(state.cash, state.spray)
	for _, name in { "Stats", "Skins" } do
		piece(pages.Tabs[name], if state.tab == name then "TabOn" else "TabOff")
		pages.Tabs[name].ImageColor3 = WHITE
		pages.Right[name].Visible = state.tab == name
	end
	for _, c in WeaponStreet.CATEGORIES do
		local pick, on = pages.Left[c.key], state.category == c.key
		pick.Glow.Visible = on
		pick.Panel.BackgroundColor3 = if on then PICKED else WAITING
		pick.ZIndex = if on then 4 else 3
	end
	fillList(state)

	pages.Weapon.Label.Text = state.name
	pages.Weapon.Line.Text = if state.picking then "PICK A SLOT FOR IT" else state.line
	pages.Weapon.Line.TextColor3 = if state.picking then GOLD else WHITE

	local stats = pages.Right.Stats
	stats.Note.Text = string.upper(state.note or "")
	dress(stats.Act, if state.equip then HALF else WIDTH, state.act)
	stats.Act.Position = UDim2.fromOffset(21 + stats.Act.Size.X.Offset / 2, stats.Act.Position.Y.Offset)
	stats.Equip.Visible = state.equip ~= nil
	if state.equip then
		piece(stats.Equip, state.equip.piece)
		stats.Equip.Label.Text = state.equip.label
	end
	for i, axis in state.axes do
		local s = stats["Stat" .. i]
		s.Icon.Image = Icons[axis.icon]
		s.Label.Text = axis.name
		s.Value.Text = axis.text
		fillBar(s.Room.Fill, axis.ratio)
	end
	local gain = state.gain
	stats.Stat1.Room.Gain.Visible = gain ~= nil
	if gain then
		stats.Stat1.Value.Text = `{state.axes[1].text}  <font color="#B7F24A">{gain.text}</font>`
		fillBar(stats.Stat1.Room.Gain, gain.ratio)
	end

	local skins = pages.Right.Skins
	skins.Label.Text = string.upper(state.skin or "")
	dress(skins.Act, WIDTH, state.skinAct)
	for _, chip in skins.Grid:GetChildren() do
		local price = state.locked[chip.Name]
		local on = chip.Name == (state.trying or state.worn)
		chip.Strip.Visible = price ~= nil
		chip.Strip.Price.Text = price or ""
		chip.Rim.ImageColor3 = if on then GOLD else WHITE
		chip.Worn.Visible = chip.Name == state.worn
		chip.ZIndex = if on then 2 else 1
	end

	for i = 1, 4 do
		local o, held = pages.Slots["Slot" .. i], state.slots[i]
		o.Fill.ImageColor3 = if held then held.color else WeaponStreet.EMPTY
		o.Art.Image = if held then held.image else ""
		o.Empty.Visible = held == nil
		o.Rim.ImageColor3 = if state.picking then GOLD else WHITE
		o.Glow.Visible = held ~= nil and held.name == state.shown and not state.picking
	end
end

function WeaponStreet.wallet(cash: number, spray: number)
	pages.Wallet.Cash.Value.Text = WeaponStreet.commas(cash)
	pages.Wallet.Spray.Value.Text = WeaponStreet.commas(spray)
end

-- Refused (not enough cash, a pass missing): the button flashes red.
function WeaponStreet.deny(tab: string)
	local o = pages.Right[tab].Act
	o.ImageColor3 = Color3.fromRGB(255, 80, 80)
	TweenService:Create(o, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageColor3 = WHITE }):Play()
end

-- Where that button is on the screen (the coins fly from it).
function WeaponStreet.spot(tab: string): Vector2
	return view:at(pages.Right[tab].Act)
end

-- A weapon that just landed in a slot jumps.
function WeaponStreet.land(slot: number)
	cards[slot].lift = 2.4
end

local function step(dt: number)
	local picking = current ~= nil and current.picking
	for i, c in cards do
		local goal = (if c.over then 1 else 0) + (if picking then 0.5 + 0.5 * math.sin(os.clock() * 6 + i) else 0)
		c.lift += (goal - c.lift) * math.min(1, dt * 12)
		c.o.Position = UDim2.fromOffset(c.o.Position.X.Offset, c.o:GetAttribute("Rest") - c.lift * 10)
	end
	local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	hinted = hinted or StreetStage.held()
	pages.Weapon.Hint.Visible = not (hinted or pad or picking)
	if pad then
		for _, input in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if input.KeyCode == Enum.KeyCode.Thumbstick2 and math.abs(input.Position.X) > 0.15 then
				StreetStage.spin(input.Position.X * dt * 3)
			end
		end
	end
end

-- Edit shows the screen as a player finds it (BuildScripts.BuildWeaponStreetGui).
function WeaponStreet.preview(screen: ScreenGui, state: State)
	for _, slot in screen:GetChildren() do
		pages[slot.Name] = slot:FindFirstChild("Page")
	end
	WeaponStreet.refresh(state)
end

-- `on` = what a press does: tab(name), category(key), weapon(name), act(), equip(), slot(1..4), skin(key), skinAct(), close()
function WeaponStreet.bind(screen: ScreenGui, on: { [string]: (any) -> () })
	press = on
	view = TiltStage.new(screen)
	for name, slot in view.slots do
		pages[name] = slot.page
	end
	local function pressed(button: any, action: string, value: any, options: any)
		Lively.bind(button, options)
		button.Activated:Connect(function()
			on[action](value)
		end)
	end
	for _, name in { "Stats", "Skins" } do
		local tab = pages.Tabs[name]
		pressed(tab, "tab", name, { grow = 1.05, over = function(over)
			local lit = over and current ~= nil and current.tab ~= name
			tab.ImageColor3 = if lit then Color3.fromRGB(150, 190, 255) else WHITE
		end })
	end
	for _, c in WeaponStreet.CATEGORIES do
		local pick = pages.Left[c.key]
		pressed(pick, "category", c.key, { visual = pick.Icon, grow = 1.2, tip = -7, over = function(over)
			if current and current.category ~= c.key then
				pick.Panel.BackgroundColor3 = if over then WAITING:Lerp(PICKED, 0.45) else WAITING
			end
		end })
	end
	pressed(pages.Right.Stats.Act, "act", nil, { tip = -2 })
	pressed(pages.Right.Stats.Equip, "equip", nil, { tip = 2 })
	pressed(pages.Right.Skins.Act, "skinAct", nil, { tip = -2 })
	for _, chip in pages.Right.Skins.Grid:GetChildren() do
		pressed(chip, "skin", chip.Name, { grow = 1.12, tip = -4 })
	end
	for i = 1, 4 do
		local card = { o = pages.Slots["Slot" .. i], lift = 0, over = false }
		cards[i] = card
		pressed(card.o, "slot", i, { grow = 1.08, tip = if i <= 2 then -3 else 3, over = function(over)
			card.over = over
		end })
	end
	pressed(pages.Wallet.Close, "close", nil, { grow = 1.14, tip = 8 })
end

function WeaponStreet.show()
	view:show(ORDER)
	stepping = stepping or RunService.RenderStepped:Connect(step)
	CrateStreet.padTo(pages.Left.List, 0.9) -- once the pages are in
end

-- The list starts at the weapon on show (`i` = its place in it).
function WeaponStreet.scrollTo(i: number)
	local list = pages.Left.List
	local tall = list.Size.Y.Offset
	list.CanvasPosition = Vector2.new(0, math.max(0, (i + 0.4) * WeaponStreet.ROW - tall) * list.AbsoluteSize.Y / tall)
end

function WeaponStreet.hide()
	view:hide()
	if stepping then
		stepping:Disconnect()
		stepping = nil
	end
	for _, page in pages do
		Lively.rest(page)
	end
end

return WeaponStreet

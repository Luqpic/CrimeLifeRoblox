--!strict
-- The crew menu's pages (2026-12-23, "Getaway Comic"; StarterGui.CrewStreetGui, built by BuildScripts.BuildCrewStreetGui).
-- Shows what CrewController tells it and says what was pressed; it knows no remotes, rosters or rules. The member on the
-- street between the pages is Crew.CrewStage. Left page: the roster, or the chosen member's orders, gear or work (tabs);
-- right page: who that is and what you can do with them; bottom: the five slots and the recruit crate as comic cards.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Config = require(script.Parent:WaitForChild("Config"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local Icons = require(UI:WaitForChild("Icons")) :: { [string]: string }
local Kit = require(UI:WaitForChild("Kit"))
local Lively = require(UI:WaitForChild("Lively"))
local TiltStage = require(UI:WaitForChild("TiltStage"))

local CrewStreet = {}

-- `price` shows behind the coin; `grey` = it can't be done now (a press still says why)
export type Button = { label: string, price: string?, grey: boolean? }
export type Slot = { key: string?, letters: string, color: Color3, tag: string, coin: boolean?, icon: string?, locked: boolean, on: boolean }
export type Person = {
	name: string, stars: number?, status: string, tone: Color3, rename: boolean, -- under them
	rarity: string?, title: string, tint: Color3, line: string, bag: string?, -- the right page's head
	level: string?, xp: string?, share: number?,
	plus: string?, minus: string?, ability: string?, note: string?,
	main: Button?, star: string?, swap: boolean, fire: boolean,
}
-- `pic` = a small picture before the second line; `mark` = a slot's number in a burst, `markIcon` = a picture there
export type Row = {
	id: string, title: string, sub: string, tone: Color3?, pic: string?, key: string?, art: string?, letters: string?,
	color: Color3, mark: string?, markIcon: string?, on: boolean, press: () -> (),
}
export type State = {
	tab: string, cash: number, head: string, picking: boolean, cancel: boolean, note: string?,
	rows: { Row }, orders: { order: string?, target: string, home: boolean }?,
	person: Person, slots: { Slot }, free: boolean,
}

CrewStreet.TABS = { "Roster", "Orders", "Gear", "Work" }
local ORDER = { "Title", "Tabs", "Wallet", "Left", "Right", "Member", "Strip" }
local INK_LIFT = 2 -- a button's lip is under its face: words sit this much above the box's middle
local MIDDLE, WIDTH = 182, 322 -- a page's buttons: the page's middle, and how wide
local ROW = 76 -- a list row and its gap
local TRAITS_TOP, TRAITS_ROOM, TRAITS_TEXT = 128, 128, 25 -- the right page's sentences: where, how much room, letters
local BIG, SMALL = 1.16, 1 -- the chosen slot's card, the others
local ZOOM = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SLIDE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local WHITE = Color3.new(1, 1, 1)

local view: any = nil
local pages: { [string]: any } = {}
local rows: { [string]: any } = {}
local presses: { [string]: () -> () } = {}
local shownTab, shownRow = "", ""
local typing = false -- the prompt has a text box

local function commas(n: number): string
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

-- How wide `text` draws at `size` units, and how high in a column `room` wide.
local function wide(text: string, size: number): number
	return TextService:GetTextSize(text, size, Enum.Font.LuckiestGuy, Vector2.new(4000, 100)).X
end
local function tall(text: string, size: number, room: number): number
	return TextService:GetTextSize(text, size, Enum.Font.LuckiestGuy, Vector2.new(room, 1000)).Y
end

local function wear(o: any, piece: string)
	local p = Kit.PIECES[piece]
	if o.Image ~= p.id then
		o.Image = p.id
		if p.slice then
			o.SliceCenter = p.slice
		end
	end
end

-- A button's word, and what it costs behind the coin: one row, centred together.
local function dress(o: any, button: Button, size: number)
	local w, h = o.Size.X.Offset, o.Size.Y.Offset
	local face = h / 2 - INK_LIFT
	o.Price.Visible, o.Coin.Visible = button.price ~= nil, button.price ~= nil
	o.Label.Text = button.label
	if not button.price then
		put(o.Label, w / 2, face, w - 40, h - 14)
		return
	end
	o.Price.Text = button.price
	local coin = math.min(h * 0.62, 48)
	local digits, word = wide(button.price :: string, size * 0.86) + 6, wide(button.label, size) + 6
	local fit = math.min(1, (w - 48 - coin) / (word + digits)) -- (a long price: both a little smaller, not the word alone)
	digits, word = digits * fit, word * fit
	local x = (w - word - digits - coin - 14) / 2
	put(o.Label, x + word / 2, face, word, h - 14)
	put(o.Coin, x + word + 9 + coin / 2, face, coin, coin)
	put(o.Price, x + word + 14 + coin + digits / 2, face, digits, h - 20)
end

-- A member's still bust in `holder`; `letters` stand in while its look is missing (nil key: nobody there).
local function bust(holder: GuiObject, letters: GuiObject, key: string?)
	local there = holder:FindFirstChild("Portrait")
	if there and there:GetAttribute("Key") == key then
		return
	end
	if there then
		there:Destroy()
	end
	local new = if key then Portrait.fill(holder, key, false, 0.35) else nil
	if new then
		new:SetAttribute("Key", key)
	end
	letters.Visible = new == nil
end

-------------------------------------------------------------------------------------------------- the right page
local function paintPerson(p: Person)
	local member, right = pages.Member, pages.Right
	member.Label.Text = p.name
	local half = math.min(wide(p.name, 46), 352) / 2
	member.Rename.Visible = p.rename
	member.Rename.Position = UDim2.fromOffset(220 + half + 44, 30)
	local stars = p.stars
	member.Stars.Visible = stars ~= nil
	local starsWide = if stars then Config.MAX_STARS * 27 + 10 else 0
	local words = math.min(wide(p.status, 26) + 8, 430 - starsWide)
	local x = 220 - (starsWide + words) / 2
	member.Stars.Position = UDim2.fromOffset(x, 68)
	for i = 1, Config.MAX_STARS do
		wear(member.Stars["Star" .. i], if stars and i <= stars then "StarOn" else "StarOff")
	end
	member.Status.Text, member.Status.TextColor3 = p.status, p.tone
	put(member.Status, x + starsWide + words / 2, 83, words, 34)

	local rarity = p.rarity
	right.Badge.Visible = rarity ~= nil
	if rarity then
		right.Badge.ImageColor3, right.Badge.Letter.TextColor3 = p.tint, p.tint
		right.Badge.Letter.Text = string.sub(rarity, 1, 1)
	end
	right.Bag.Visible = p.bag ~= nil
	right.Bag.Value.Text = p.bag or ""
	local left = if rarity then 74 else 32
	local room = (if p.bag then 224 else 342) - left
	right.Title.Text = p.title -- (ink on the paper: the badge has the colour)
	put(right.Title, left + room / 2, 38, room, 38)
	right.Line.Text = p.line
	put(right.Line, left + room / 2, 68, room, 30)

	right.Level.Visible = p.level ~= nil
	right.Level.Label.Text, right.Level.Xp.Text = p.level or "", p.xp or ""
	local share = p.share or 0
	right.Level.Bar.Room.Fill.Size = UDim2.fromScale(share, 1)
	right.Level.Bar.Room.Fill.Visible = share > 0.02

	-- good, bad, special: each as many lines as it needs, all three squeezed a little when they fill the room
	local total, high = 0, {}
	for _, name in { "Plus", "Minus", "Ability" } do
		local text: string? = (p :: any)[string.lower(name)]
		right[name].Visible = text ~= nil
		if text then
			local words = string.upper(text) -- (the font's small letters are odd capitals)
			right[name].Text.Text = words
			high[name] = tall(words, TRAITS_TEXT, 272) + 7
			total += high[name]
		end
	end
	local fit, y = math.min(1, TRAITS_ROOM / math.max(total, 1)), TRAITS_TOP
	for _, name in { "Plus", "Minus", "Ability" } do
		local h = (high[name] or 0) * fit
		right[name].Position = UDim2.fromOffset(22, y)
		right[name].Size = UDim2.fromOffset(320, h)
		y += h
	end
	right.Note.Visible = p.note ~= nil
	right.Note.Text = string.upper(p.note or "")

	-- the main action the biggest; a star for cash (players the crate is closed to) between it and the small two
	local small = p.swap or p.fire
	right.Main.Visible = p.main ~= nil
	right.Star.Visible = p.star ~= nil
	if p.star then
		put(right.Main, MIDDLE, 291, WIDTH, 62)
		right.Star.Position = UDim2.fromOffset(MIDDLE, if small then 346 else 370)
		right.Star.Size = UDim2.fromOffset(WIDTH, if small then 44 else 64)
		dress(right.Star, { label = "+1 STAR", price = p.star }, 27)
	else
		put(right.Main, MIDDLE, if small then 306 else 344, WIDTH, if small then 88 else 104)
	end
	if p.main then
		wear(right.Main, if p.main.grey then "ButtonGrey" else "ButtonRoll")
		dress(right.Main, p.main, if p.star then 36 else 46)
	end
	right.Swap.Visible, right.Fire.Visible = p.swap, p.fire
end

-------------------------------------------------------------------------------------------------- the strip of cards
local function paintSlots(slots: { Slot }, free: boolean)
	local strip = pages.Strip
	local glow = strip.Glow
	glow.Visible = false
	for i, slot in slots do
		local card = strip["Slot" .. i]
		local face = card.Face
		face.Fill.ImageColor3 = slot.color
		face.Letters.Text = slot.letters
		bust(face.Pic, face.Letters, slot.key)
		face.Lock.Visible = slot.locked
		face.Order.Visible = slot.icon ~= nil
		face.Order.Icon.Image = slot.icon or ""
		face.Tag.Coin.Visible = slot.coin == true
		face.Tag.Text.Text = slot.tag
		local words = math.min(wide(slot.tag, 24) + 4, if slot.coin then 56 else 84)
		local w = words + (if slot.coin then 36 else 12)
		face.Tag.Size = UDim2.fromOffset(w, 31)
		put(face.Tag.Text, w / 2 + (if slot.coin then 13 else 0), 15, words, 27)
		TweenService:Create(card.Zoom, ZOOM, { Scale = if slot.on then BIG else SMALL }):Play()
		card.ZIndex = if slot.on then 4 else 3
		if slot.on then
			glow.Visible = true
			glow.Position = card.Position
		end
	end
	strip.Recruit.Face.Free.Visible = free
end

-------------------------------------------------------------------------------------------------- the left page
-- Only the rows in sight get their bust: thirty bodies at once would stall a phone.
local function bustsInSight()
	local list = pages.Left.List :: ScrollingFrame
	local top, height = list.AbsolutePosition.Y, list.AbsoluteSize.Y
	for _, row in rows do
		local y = row.AbsolutePosition.Y - top
		if y < height and y + row.AbsoluteSize.Y > 0 then
			bust(row.Face.Pic, row.Face.Letters, row:GetAttribute("Who"))
		end
	end
end

local function paintRows(list: { Row })
	local left = pages.Left
	local seen, chosen = {}, nil
	for i, r in list do
		seen[r.id] = true
		presses[r.id] = r.press
		local row = rows[r.id]
		if not row then
			row = left.RowTemplate:Clone()
			row.Name = "Row_" .. r.id
			row.Visible = true
			row.Parent = left.List
			rows[r.id] = row
			Lively.bind(row, { visual = row.Face, grow = 1.03, tip = 0 }) -- (no tip: a turned row is not clipped by the list)
			row.Activated:Connect(function()
				local press = presses[r.id]
				if press then
					press()
				end
			end)
		end
		row.LayoutOrder = i
		row:SetAttribute("Who", r.key)
		local face = row.Face
		wear(face, if r.on then "SlotSelected" else "Slot")
		face.Fill.ImageColor3 = r.color
		face.Letters.Text = r.letters or ""
		face.Art.Image = r.art or ""
		if not r.key then
			bust(face.Pic, face.Letters, nil)
		end
		local marked = r.mark ~= nil or r.markIcon ~= nil
		face.Title.Text = r.title
		face.Title.Size = UDim2.fromOffset(if marked then 172 else 230, 32)
		face.Sub.Text, face.Sub.TextColor3 = r.sub, r.tone or WHITE
		face.Small.Visible = r.pic ~= nil
		face.Small.Image = r.pic or ""
		local x = if r.pic then 98 else 72
		face.Sub.Position = UDim2.fromOffset(x, 37)
		face.Sub.Size = UDim2.fromOffset((if marked then 256 else 302) - x, 28)
		face.Mark.Visible = r.mark ~= nil
		face.Mark.Number.Text = r.mark or ""
		face.MarkIcon.Visible = r.markIcon ~= nil
		face.MarkIcon.Image = r.markIcon or ""
		if r.on then
			chosen = i
		end
	end
	for id, row in rows do
		if not seen[id] then
			row:Destroy()
			rows[id], presses[id] = nil, nil
		end
	end
	local scroll = left.List :: ScrollingFrame
	scroll.CanvasSize = UDim2.fromOffset(0, #list * ROW)
	-- the chosen one stays in sight when the choice moves (a key, a card)
	local id = if chosen then list[chosen].id else ""
	if id ~= shownRow then
		shownRow = id
		if chosen then
			local px = scroll.AbsoluteSize.Y / scroll.Size.Y.Offset -- per unit
			local top, height, at = (chosen - 1) * ROW * px, scroll.AbsoluteSize.Y, scroll.CanvasPosition.Y
			if top < at or top + ROW * px > at + height then
				scroll.CanvasPosition = Vector2.new(0, math.max(0, top - (height - ROW * px) / 2))
			end
		end
	end
	task.defer(bustsInSight)
end

local function paintOrders(orders: { order: string?, target: string, home: boolean })
	local o = pages.Left.Orders
	o.Home.Visible = orders.home
	for _, name in Config.ORDERS do
		o[name].Visible = not orders.home
		wear(o[name], if orders.order == name then "ButtonSky" else "ButtonNavy")
	end
	for _, name in Config.TARGETS do
		wear(o[name], if orders.target == name then "ButtonSky" else "ButtonNavy")
	end
end

function CrewStreet.refresh(state: State)
	pages.Wallet.Cash.Value.Text = commas(state.cash)
	for _, name in CrewStreet.TABS do
		local tab = pages.Tabs[name]
		wear(tab, if state.tab == name then "TabOn" else "TabOff")
		tab:SetAttribute("On", state.tab == name)
		tab.ImageColor3 = WHITE
	end
	local left = pages.Left
	left.Head.Text = state.head
	left.Banner.Visible = state.picking
	left.Cancel.Visible = state.cancel
	left.Note.Visible, left.Note.Text = state.note ~= nil, string.upper(state.note or "")
	left.List.Visible = state.orders == nil
	left.Orders.Visible = state.orders ~= nil
	if state.orders then
		paintOrders(state.orders :: any)
	end
	if shownTab ~= state.tab then -- another list: from its top, sliding up into place
		shownTab, shownRow = state.tab, ""
		left.List.CanvasPosition = Vector2.zero
		for _, name in { "List", "Orders" } do
			local rest = left[name]:GetAttribute("Rest") :: UDim2
			left[name].Position = rest + UDim2.fromOffset(0, 26)
			TweenService:Create(left[name], SLIDE, { Position = rest }):Play()
		end
	end
	paintRows(state.rows)
	paintPerson(state.person)
	paintSlots(state.slots, state.free)
end

-------------------------------------------------------------------------------------------------- the prompt
-- A question over the pages: a name to type (`text`) or a yes to spend cash. Nil closes it.
function CrewStreet.ask(q: { title: string, note: string, ok: Button, text: string?, open: boolean? }?)
	local slot = view.gui.Prompt
	local card = slot.Card
	view.gui.Veil.Visible, slot.Visible = q ~= nil, q ~= nil
	if not q then
		card.Box:ReleaseFocus()
		return
	end
	typing = q.text ~= nil
	card.Title.Text, card.Note.Text = q.title, string.upper(q.note)
	card.Box.Visible, card.Well.Visible = typing, typing
	put(card.Note, 230, if typing then 158 else 112, 400, if typing then 32 else 88)
	-- the two share a row 384 wide; a word and its price need more of it than CANCEL
	local okWide = if q.ok.price then 230 else 192
	local rest = 384 - okWide
	put(card.Ok, 38 + okWide / 2, card.Ok.Position.Y.Offset, okWide, card.Ok.Size.Y.Offset)
	put(card.Cancel, 38 + okWide + rest / 2, card.Cancel.Position.Y.Offset, rest, card.Cancel.Size.Y.Offset)
	put(card.Cancel.Label, rest / 2, card.Cancel.Label.Position.Y.Offset, rest - 32, card.Cancel.Label.Size.Y.Offset)
	dress(card.Ok, q.ok, 32)
	if not q.open then
		return -- (its words only: a countdown)
	end
	card.Box.Text = q.text or ""
	card.PageScale.Scale = 0.8
	TweenService:Create(card.PageScale, ZOOM, { Scale = 1 }):Play()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = card.Ok
	elseif typing then
		card.Box:CaptureFocus()
	end
end

function CrewStreet.asking(): boolean
	return view ~= nil and view.gui.Prompt.Visible
end

-------------------------------------------------------------------------------------------------- wiring
-- How far FIRE has been held, 0 to 1.
function CrewStreet.holding(part: number)
	local fill = pages.Right.Fire.Fill
	fill.Visible = part > 0
	fill.Size = UDim2.new(part, -part * 12, 1, -14)
end

-- The card of slot `i` (a fired member's fades out and back in empty).
function CrewStreet.card(i: number): GuiObject
	return pages.Strip["Slot" .. i].Face
end

-- The free part of the screen the member stands in: between the pages, from under the tabs to their name.
function CrewStreet.room(): (Vector2, Vector2)
	local gui = view.gui
	local inset = GuiService:GetGuiInset()
	local left, right, tabs, name = gui.Left, gui.Right, gui.Tabs, gui.Member
	return Vector2.new(left.AbsolutePosition.X + left.AbsoluteSize.X, tabs.AbsolutePosition.Y + tabs.AbsoluteSize.Y) + inset,
		Vector2.new(right.AbsolutePosition.X, name.AbsolutePosition.Y) + inset
end

-- Edit shows the screen as a player finds it (BuildScripts.BuildCrewStreetGui).
function CrewStreet.preview(screen: ScreenGui, state: State)
	for _, slot in screen:GetChildren() do
		pages[slot.Name] = slot:FindFirstChild("Page")
	end
	shownTab = state.tab
	CrewStreet.refresh(state)
	for i, slot in state.slots do
		pages.Strip["Slot" .. i].Zoom.Scale = if slot.on then BIG else SMALL
	end
end

-- `on` = what a press does: tab(name), slot(i), recruit(), move(-1 | 1), main(), star(), swap(), hold(boolean), rename(),
-- order(name), target(name), cancel() (stop picking), ok(text), no(), close()
function CrewStreet.bind(screen: ScreenGui, on: { [string]: (any) -> () })
	view = TiltStage.new(screen)
	for name, slot in view.slots do
		pages[name] = slot.page
	end
	local function press(button: any, name: string, value: any, options: any?)
		Lively.bind(button, options)
		button.Activated:Connect(function()
			on[name](value)
		end)
	end
	for _, name in CrewStreet.TABS do
		local tab = pages.Tabs[name]
		press(tab, "tab", name, { grow = 1.05, over = function(over)
			tab.ImageColor3 = if over and not tab:GetAttribute("On") then Color3.fromRGB(150, 190, 255) else WHITE
		end })
	end
	press(pages.Wallet.Close, "close", nil, { grow = 1.14, tip = 8 })
	for i = 1, Config.SLOTS do
		local card = pages.Strip["Slot" .. i]
		press(card, "slot", i, { visual = card.Face, grow = 1.1, tip = -3 })
	end
	press(pages.Strip.Recruit, "recruit", nil, { visual = pages.Strip.Recruit.Face, grow = 1.12, tip = 4 })
	press(pages.Member.Rename, "rename", nil, { visual = pages.Member.Rename.Face, grow = 1.16, tip = -8 })
	local right, left = pages.Right, pages.Left
	for _, row in left.List:GetChildren() do -- (the rows Edit shows)
		if row:IsA("GuiButton") then
			row:Destroy()
		end
	end
	press(right.Main, "main", nil, { grow = 1.06, tip = -2 })
	press(right.Star, "star", nil, { grow = 1.05 })
	press(right.Swap, "swap", nil, { grow = 1.07, tip = -2 })
	press(left.Cancel, "cancel", nil, { visual = left.Cancel.Face, grow = 1.16, tip = 8 })
	for _, list in { { "order", Config.ORDERS }, { "target", Config.TARGETS } } do
		for _, name in list[2] :: { string } do
			press(left.Orders[name], list[1] :: string, name, { grow = 1.05 })
		end
	end
	left.List:GetPropertyChangedSignal("CanvasPosition"):Connect(bustsInSight)
	-- FIRE is held (mouse, touch, or A on a pad)
	local fire = right.Fire
	Lively.bind(fire, { grow = 1.07, tip = 2 })
	local function holds(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA
	end
	fire.InputBegan:Connect(function(input)
		if holds(input) then
			on.hold(true)
		end
	end)
	fire.InputEnded:Connect(function(input)
		if holds(input) then
			on.hold(false)
		end
	end)
	fire.MouseLeave:Connect(function()
		on.hold(false)
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonA and GuiService.SelectedObject == fire then
			on.hold(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonA then
			on.hold(false)
		end
	end)
	-- the prompt
	local card = (screen :: any).Prompt.Card
	press(card.Cancel, "no", nil)
	Lively.bind(card.Ok)
	card.Ok.Activated:Connect(function()
		on.ok(card.Box.Text)
	end)
	card.Box.FocusLost:Connect(function(enter)
		if enter and typing and CrewStreet.asking() then
			on.ok(card.Box.Text)
		end
	end)
end

function CrewStreet.show(slot: number)
	view:show(ORDER, 0.06)
	task.defer(bustsInSight)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		task.delay(0.9, function() -- once the cards are in
			if view.gui.Enabled and not CrewStreet.asking() then
				GuiService.SelectedObject = pages.Strip["Slot" .. slot]
			end
		end)
	end
end

function CrewStreet.hide()
	CrewStreet.ask(nil)
	view:hide()
	for _, page in pages do
		Lively.rest(page)
	end
end

return CrewStreet

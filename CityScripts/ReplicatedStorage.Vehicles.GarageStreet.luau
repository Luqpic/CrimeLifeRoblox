--!strict
-- The garage's pages (2026-12-23, "Getaway Comic", the crate screen's layout; StarterGui.GarageStreetGui, built by
-- BuildScripts.BuildGarageStreetGui): tabs along the top, the car's stats left, what you can do right, its name under it and
-- a strip of cards along the bottom. Shows what VehicleClient tells it and says what was pressed; it holds no cash, cars or
-- prices. The car itself stands on Vehicles.GarageStage.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = ReplicatedStorage:WaitForChild("UI")
local CarLook = require(script.Parent:WaitForChild("CarLook"))
local Kit = require(UI:WaitForChild("Kit"))
local Lively = require(UI:WaitForChild("Lively"))
local TiltStage = require(UI:WaitForChild("TiltStage"))

local GarageStreet = {}

export type Stat = { share: number, gain: number?, text: string } -- of a full bar; `gain` = after the upgrade on show
export type State = {
	cash: number,
	tab: string,
	tabs: boolean, -- the row only once the car on show is yours (2026-12-01, developer: no lone CARS tab)
	name: string, blurb: string, color: Color3,
	stats: { [string]: Stat },
	action: { label: string, price: string?, enabled: boolean, word: boolean }, -- `word`: a state (EQUIPPED), nothing to press
	spawn: string?, -- nil = no car to spawn; else a line under SPAWN ("" = none)
	cars: { number }, parts: { number }, -- how many, out of
}
-- A card of the strip. Its picture: a car (`mods` = its look), a wheel, or an image.
export type Item = {
	id: string, title: string?, note: string, coin: boolean, lit: boolean?, level: string?, color: Color3,
	car: string?, mods: any?, rim: BasePart?, image: string?,
}

local ORDER = { "Title", "Tabs", "Wallet", "Left", "Right", "CarName", "Strip" }
local MIDDLE, WIDTH = 170, 296 -- a page's middle, and how wide its buttons are (units)
local LIFT = 2 -- a button's lip is under its face: words sit this much above the box's middle
local PAGE = 352 -- what a page takes of the screen's side
local STEP, GAP = 140, 14 -- from card to card; extra room round the chosen one, for its burst
local HALF, BURST = 68, 112 -- half a card, half the chosen one's burst, with a little air
local ARROW = 44 -- the strip's arrows (mouse only)
local WHITE, LIME, DIM = Color3.new(1, 1, 1), Color3.fromRGB(183, 240, 58), Color3.fromRGB(176, 180, 200)
local QUICK = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local view: any = nil
local pages: { [string]: any } = {}
local template: any = nil
local current: State? = nil
local cards: { { o: any, item: Item, x: number } } = {}
local shownKind: string? = nil -- what the strip holds now
local chosen: string? = nil
local width, total = 1180, 0 -- of the strip, and of all its cards (units)
local big = 1 -- the cards' size: smaller on a short, wide window
local fill = 0 -- bumped when the cards change: an older round of pictures stops
local bannerTurn = 0
local on: { [string]: (any) -> () } = {}

local function commas(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

-- How wide a price draws at `size` units (Luckiest Guy: digits 0.57 of it, commas and dots 0.3).
local function wide(price: string, size: number): number
	local _, thin = string.gsub(price, "[,%.]", "")
	return (#price * 0.57 - thin * 0.27) * size
end

local function put(o: GuiObject, x: number, y: number, w: number, h: number)
	o.Position = UDim2.fromOffset(x, y)
	o.Size = UDim2.fromOffset(w, h)
end

local function paint(o: any, name: string)
	local piece = Kit.PIECES[name]
	if o.Image ~= piece.id then
		o.Image, o.SliceCenter = piece.id, piece.slice
	end
end

-- A button: one word, or a word over a line (its price behind the coin, or whose car it is).
local function dress(o: any, y: number, h: number, label: string, line: string?, coin: boolean)
	local face = h / 2 - LIFT
	o.Position, o.Size = UDim2.fromOffset(MIDDLE, y), UDim2.fromOffset(WIDTH, h)
	o.Label.Text, o.Price.Text = label, line or ""
	o.Price.Visible, o.Coin.Visible = line ~= nil, coin
	if not line then
		put(o.Label, WIDTH / 2, face, WIDTH - 36, math.min(h - 14, 78))
		return
	end
	local small = math.clamp(h * 0.32, 27, 44)
	put(o.Label, WIDTH / 2, face - small * 0.55, WIDTH - 36, h * 0.52)
	local words = if coin then wide(line, small) else WIDTH - 40
	local icon = if coin then small + 6 else 0
	put(o.Price, (WIDTH + icon) / 2, face + h * 0.25, words + 8, small)
	put(o.Coin, (WIDTH - words) / 2 - 3, face + h * 0.25, small + 4, small + 4)
end

local function bar(row: any, share: number, gain: number?, text: string)
	row.Count.Text = text
	local room = row.Bar.Room
	room.Fill.Visible = share > 0
	TweenService:Create(room.Fill, QUICK, { Size = UDim2.fromScale(math.clamp(share, 0.09, 1), 1) }):Play()
	room.Gain.Visible = gain ~= nil and gain > share
	room.Gain.Size = UDim2.fromScale(math.clamp(gain or 0, 0.09, 1), 1)
end

------------------------------------------------------------------------------------------------- the strip of cards
-- Cards shrink to nothing at the strip's ends instead of being cut there.
local function edges()
	local strip = pages.Strip
	local items = strip.Items
	local k = items.AbsoluteSize.X / width
	if k <= 0 then
		return
	end
	local ends = if strip.Prev.Visible then ARROW else 0
	local at = items.CanvasPosition.X / k
	for _, c in cards do
		local x = c.x - at
		local near = math.min(x, width - x) - ends
		local mine = c.item.id == chosen
		c.o.Zoom.Scale = math.clamp(near / (if mine then BURST else HALF) / big, 0, 1) * (if mine then 1.1 else 1) * big
		c.o.Visible = near > 6
	end
end

local function scroll(x: number, now: boolean)
	local items = pages.Strip.Items
	local k = items.AbsoluteSize.X / width
	local goal = Vector2.new(math.clamp(x, 0, math.max(0, total - width)) * k, 0)
	if now then
		items.CanvasPosition = goal
	else
		TweenService:Create(items, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CanvasPosition = goal }):Play()
	end
end

local function place(now: boolean)
	local strip = pages.Strip
	local n = #cards
	local each = STEP * big
	local pick = 0
	for i, c in cards do
		if c.item.id == chosen then
			pick = i
		end
	end
	local arrows = TiltStage.tilts() and n * each + 2 * GAP + 2 * 44 > width
	strip.Prev.Visible, strip.Next.Visible = arrows, arrows
	local side = 44 + (if arrows then ARROW else 0)
	total = math.max(width, side * 2 + n * each + 2 * GAP)
	strip.Items.CanvasSize = UDim2.fromScale(total / width, 0)
	local start = (total - n * each) / 2 -- (a short row stands in the middle)
	for i, c in cards do
		c.x = start + (i - 0.5) * each + (if pick > 0 then math.sign(i - pick) * GAP else 0)
		local at = UDim2.fromOffset(c.x, strip.Size.Y.Offset - 88 * big)
		if now then
			c.o.Position = at
		else
			TweenService:Create(c.o, QUICK, { Position = at }):Play()
		end
	end
	edges()
end

-- The strip runs the whole width under the pages, its cards as big as the room there; on a phone, where they would be too
-- small to read, it runs between the pages at full size.
local function fitStrip()
	local screen = TiltStage.screen(view.gui)
	local units = screen / TiltStage.unit(screen)
	local room = units.Y * 0.7 - 300 -- under the pages (their "At": BuildScripts.BuildGarageStreetGui)
	local between = room < 155 and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	big = if between then 1 else math.clamp(room / 164, 0.7, 1)
	width = math.floor(if between then units.X - 2 * PAGE else units.X - 28)
	for _, name in { "Left", "Right" } do -- with no cards under them the pages stand lower, clear of the title
		local slot = view.slots[name]
		if slot then
			local at = slot.frame:GetAttribute("At")
			slot.frame:SetAttribute("At", UDim2.new(at.X.Scale, at.X.Offset, 0.3, if between then 165 else 130))
		end
	end
	local size = Vector2.new(width, pages.Strip.Size.Y.Offset)
	view.slots.Strip.frame:SetAttribute("Units", size)
	pages.Strip.Size = UDim2.fromOffset(size.X, size.Y)
	place(true)
end

-- A light copy of a car (its look only) or a wheel, three quarters to the front.
local function picture(holder: ViewportFrame, item: Item)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local proto = item.car and (script.Parent:FindFirstChild("Cars") :: Instance):FindFirstChild(item.car)
	if proto and proto:IsA("Model") then
		local model = proto:Clone()
		CarLook.apply(model, item.car :: string, item.mods)
		for _, d in model:GetDescendants() do
			if not d:IsA("BasePart") or d.Transparency >= 1 then
				d:Destroy()
			end
		end
		model:PivotTo(CFrame.Angles(0, math.rad(215), 0) * model:GetPivot())
		model.Parent = holder
		local cf, size = model:GetBoundingBox()
		local reach = math.max(14, math.max(size.X, size.Z)) * 1.95
		camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, reach * 0.34, reach), cf.Position)
	elseif item.rim then
		local wheel = item.rim:Clone()
		wheel.CFrame = CFrame.new()
		wheel.Parent = holder
		local r = wheel.Size.Y
		camera.CFrame = CFrame.lookAt(Vector3.new(r * 2.1, r * 0.3, -r * 0.7), Vector3.zero)
	end
	camera.Parent = holder
	holder.CurrentCamera = camera
end

local function update(c: any, item: Item)
	c.item = item
	local b = c.o.Button
	b.Fill.ImageColor3 = item.color
	b.Title.Text, b.Level.Text = item.title or "", item.level or ""
	b.Art.Image = item.image or ""
	b.Note.Text = item.note
	b.Note.TextColor3 = if item.lit then LIME elseif item.coin and item.lit == false then DIM else WHITE
	b.Coin.Visible = item.coin
	local words = if item.coin then wide(item.note, 24) else 112
	b.Note.Size = UDim2.fromOffset(words + 6, 30)
	b.Note.Position = UDim2.fromOffset(66 + (if item.coin then 15 else 0), 123)
	b.Coin.Position = UDim2.fromOffset(66 - words / 2 - 2, 122)
	c.o.Glow.Visible = item.id == chosen
	c.o.ZIndex = if item.id == chosen then 1 else 2 -- (its light goes behind the neighbours)
end

-- `kind` = what the list is: the same kind again only updates the cards, so a card under the pointer or picked by a
-- gamepad stays. A new kind starts with the chosen card in the middle.
function GarageStreet.items(kind: string, list: { Item }, pick: string?)
	local fresh = kind ~= shownKind or #list ~= #cards
	local moved = fresh or pick ~= chosen
	chosen, shownKind = pick, kind
	if fresh then
		fill += 1
		local mine = fill
		for _, c in cards do
			c.o:Destroy()
		end
		table.clear(cards)
		for i, item in list do
			local o = template:Clone()
			o.Name = item.id
			o.LayoutOrder, o.Visible = i, true
			o.Parent = pages.Strip.Items
			local button = o.Button
			button.Title.Visible = item.title ~= nil
			if item.title == nil then
				button.View.Position, button.View.Size = UDim2.fromOffset(66, 57), UDim2.fromOffset(118, 96)
			end
			if RunService:IsRunning() then
				Lively.bind(button, { grow = 1.07, tip = 0 })
				button.Activated:Connect(function()
					on.pick(item.id)
				end)
			end
			cards[i] = { o = o, item = item, x = 0 }
		end
		local function pictures()
			for i, item in list do
				if fill ~= mine then
					return
				end
				picture(cards[i].o.Button.View, item)
				if i % 2 == 0 and RunService:IsRunning() then
					RunService.Heartbeat:Wait() -- (sixteen cars in one frame was a hitch)
				end
			end
		end
		task.spawn(pictures)
	end
	for i, item in list do
		update(cards[i], item)
	end
	place(fresh)
	for _, c in cards do
		if moved and c.item.id == chosen then
			scroll(c.x - width / 2, fresh)
		end
	end
	edges()
end

------------------------------------------------------------------------------------------------- the pages
function GarageStreet.refresh(state: State)
	current = state
	pages.Wallet.Cash.Value.Text = commas(state.cash)
	pages.CarName.Text.Text = state.name
	pages.Tabs.Parent.Visible = state.tabs
	for _, tab in pages.Tabs:GetChildren() do
		if tab:IsA("GuiButton") then
			paint((tab :: any).Face, if tab.Name == state.tab then "TabOn" else "TabOff");
			(tab :: any).Face.ImageColor3 = WHITE
		end
	end
	pages.Left.About.Text.Text = string.upper(state.blurb)
	pages.Left.About.BackgroundColor3 = state.color
	for name, stat in state.stats do
		bar(pages.Left[name], stat.share, stat.gain, stat.text)
	end

	-- the main action is the biggest thing: BUY, EQUIP, SELECT, UPGRADE; once that is only a state (EQUIPPED), SPAWN is
	local right = pages.Right
	local act, spawn, action = right.Act, right.Spawn, state.action
	paint(act, if action.word then "ChipInk" elseif action.enabled then "ButtonRoll" else "ButtonGrey")
	act.Label.TextColor3 = if action.word then LIME else WHITE
	act.Interactable = not action.word
	spawn.Visible = state.spawn ~= nil
	local line = if state.spawn == "" then nil else state.spawn
	if action.word then
		dress(act, 49, 58, action.label, nil, false)
		dress(spawn, 157, 142, "SPAWN", line, false)
	elseif state.spawn then
		dress(act, 82, 124, action.label, action.price, action.price ~= nil)
		dress(spawn, 189, 80, "SPAWN", line, false)
	else
		dress(act, 122, 200, action.label, action.price, action.price ~= nil)
	end
	if action.word and GuiService.SelectedObject == act then
		GuiService.SelectedObject = spawn -- (a gamepad's pick does not stay on a button that is only a word now)
	end
	bar(right.Cars, state.cars[1] / state.cars[2], nil, `{state.cars[1]}/{state.cars[2]}`)
	bar(right.Parts, state.parts[1] / state.parts[2], nil, `{state.parts[1]}/{state.parts[2]}`)
end

-- NEW CAR, UPGRADED...: a sign over the car for two seconds.
function GarageStreet.banner(title: string, subtitle: string, color: Color3)
	bannerTurn += 1
	local mine = bannerTurn
	pages.Banner.Sign.Title.Text = title
	pages.Banner.Sub.Text = subtitle
	pages.Banner.Sub.TextColor3 = color
	local shown = view.slots.Banner.shown
	shown.Value = 0
	TweenService:Create(shown, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 }):Play()
	task.delay(2, function()
		if bannerTurn == mine then
			TweenService:Create(shown, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = 0 }):Play()
		end
	end)
end

-- Where a stat's bar ends on the screen (viewport px), for the sparks of an upgrade.
function GarageStreet.statAt(name: string): Vector2
	local o = pages.Left[name].Bar.Room.Fill
	local at = o.AbsolutePosition + o.AbsoluteSize * Vector2.new(1, 0.5)
	local slot = view.slots.Left
	if slot.part and slot.gui then -- on the tilted page: from its canvas to the part to the screen
		local share = at / slot.gui.CanvasSize - Vector2.new(0.5, 0.5)
		local world = slot.part.CFrame * Vector3.new(share.X * slot.part.Size.X, -share.Y * slot.part.Size.Y, 0)
		local p = workspace.CurrentCamera:WorldToViewportPoint(world)
		return Vector2.new(p.X, p.Y)
	end
	return at + GuiService:GetGuiInset()
end

-- Edit shows the screen as a player finds it (BuildScripts.BuildGarageStreetGui).
function GarageStreet.preview(screen: ScreenGui, state: State, list: { Item }, pick: string)
	for _, slot in screen:GetChildren() do
		pages[slot.Name] = slot:FindFirstChild("Page")
	end
	template = (screen :: any).Templates.Card
	view = { gui = screen, slots = { Strip = { frame = pages.Strip.Parent } } }
	GarageStreet.refresh(state)
	fitStrip()
	GarageStreet.items(state.tab, list, pick)
end

-- `does` = what a press does: tab(name), pick(id), act(), spawn(), close()
function GarageStreet.bind(screen: ScreenGui, does: { [string]: (any) -> () })
	on = does
	view = TiltStage.new(screen)
	for name, slot in view.slots do
		pages[name] = slot.page
	end
	template = (screen :: any).Templates.Card
	for _, card in pages.Strip.Items:GetChildren() do
		card:Destroy() -- Edit's preview
	end
	for _, tab in pages.Tabs:GetChildren() do
		if tab:IsA("GuiButton") then
			local face = (tab :: any).Face
			Lively.bind(tab, { visual = face, grow = 1.06, over = function(over)
				-- the waiting tab lights up in the shown one's blue
				local lit = over and current ~= nil and current.tab ~= tab.Name
				face.ImageColor3 = if lit then Color3.fromRGB(150, 190, 255) else WHITE
			end })
			tab.Activated:Connect(function()
				on.tab(tab.Name)
			end)
		end
	end
	for name, act in { Act = "act", Spawn = "spawn" } do
		Lively.bind(pages.Right[name], { grow = 1.06, tip = -2 })
		pages.Right[name].Activated:Connect(function()
			on[act](nil)
		end)
	end
	for name, way in { Prev = -1, Next = 1 } do
		Lively.bind(pages.Strip[name], { grow = 1.14, tip = 0 })
		pages.Strip[name].Activated:Connect(function()
			local items = pages.Strip.Items
			scroll(items.CanvasPosition.X / (items.AbsoluteSize.X / width) + way * STEP * 4, false)
		end)
	end
	Lively.bind(pages.Wallet.Close, { grow = 1.14, tip = 8 })
	pages.Wallet.Close.Activated:Connect(function()
		on.close(nil)
	end)
	pages.Strip.Items:GetPropertyChangedSignal("CanvasPosition"):Connect(edges)
	local function again() -- another screen size or another input: the strip's room changes
		if view.open then
			fitStrip()
			view:place()
			edges()
		end
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(again)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(again)
end

function GarageStreet.show()
	fitStrip()
	view:show(ORDER)
	for _, c in cards do
		if c.item.id == chosen then
			scroll(c.x - width / 2, true)
		end
	end
	edges()
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		task.delay(0.9, function() -- once the pages are in
			if view.open and pages.Right.Visible then
				GuiService:Select(pages.Right)
			end
		end)
	end
end

function GarageStreet.hide()
	view:hide()
	for _, page in pages do
		Lively.rest(page)
	end
	bannerTurn += 1
	task.delay(0.4, function()
		if not view.open then -- (nothing of the sixteen little cars stays while you play)
			fill += 1
			shownKind = nil
			for _, c in cards do
				c.o:Destroy()
			end
			table.clear(cards)
		end
	end)
end

return GarageStreet

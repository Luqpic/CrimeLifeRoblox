--!strict
-- Re-runnable Edit build of StarterGui.CrewStreetGui, the crew menu's pages (2026-12-23, "Getaway Comic"; the crate screen,
-- BuildCrateStreetGui, is the pattern). Run it through FreshModules (its header). Sizes in units (UI.TiltStage), pieces from
-- ComicBuild; Crew.CrewStreet drives it. Its LocalScript, CrewController, lives in the GUI and moves over to the new one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local C = require(script.Parent.ComicBuild)
local Icons = require(ReplicatedStorage.UI.Icons) :: { [string]: string }
local Gacha = require(ReplicatedStorage.Gacha.Config)
local Config = require(ReplicatedStorage.Crew.Config)

local LEFT = Enum.TextXAlignment.Left
local INK = C.INK
local NIGHT = Color3.fromRGB(45, 48, 96) -- a card with nobody on it

-- top left corner instead of the middle
local function corner(x: number, y: number, w: number, h: number): { [string]: any }
	return { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }
end

local function hit(name: string, parent: Instance, at: { [string]: any }, z: number): any
	return C.new("ImageButton", name, parent, C.with(at, { ZIndex = z, AutoButtonColor = false }))
end

-- A comic card w x h: the colour, a bust or picture on it, the rim over both. Returns the frame that hovers.
local function card(parent: Instance, name: string, at: { [string]: any }, w: number, h: number, rim: number): any
	local face = C.new("Frame", name, parent, at)
	local inset = 6 * rim
	C.picture("Fill", face, "FanFill", C.box(w / 2, h / 2, w - 2 * inset, h - 2 * inset), 1, rim).ImageColor3 = NIGHT
	C.new("Frame", "Pic", face, C.with(C.box(w / 2, h / 2, w - 3 * inset, h - 3 * inset), { ZIndex = 1 }))
	C.icon("Art", face, "", C.box(w / 2, h / 2, w - 4 * inset, h - 4 * inset), 2)
	C.word("Letters", face, "", math.floor(h * 0.42), C.box(w / 2, h / 2, w - 4 * inset, h * 0.6), 2, C.WHITE, 3)
	C.picture("Rim", face, "FanCard", C.box(w / 2, h / 2, w, h), 3, rim)
	return face
end

-- A button with a word, a coin and a price (CrewStreet.dress sets them).
local function action(name: string, parent: Instance, piece: string, at: { [string]: any }, size: number): any
	local o = C.button(name, parent, piece, at, 2)
	C.word("Label", o, "", size, C.box(0, 0, 100, 40), 2, C.WHITE, 4)
	C.word("Price", o, "", math.floor(size * 0.86), C.box(0, 0, 100, 40), 2, C.WHITE, 4)
	C.icon("Coin", o, Icons.Cash, C.box(0, 0, 40, 40), 3)
	return o
end

return function(): ScreenGui
	local old = StarterGui:FindFirstChild("CrewStreetGui")
	local controller = old and old:FindFirstChild("CrewController")
	if controller then
		controller.Parent = nil
	end
	local gui = C.screen("CrewStreetGui", 40)
	C.title(gui, "CREW", "Lime")
	C.tabs(gui, { "Roster", "Orders", "Gear", "Work" }, 124)
	C.wallet(gui, { { "Cash", Icons.Cash, 160 } })

	------------------------------------------------------------------------------ left: whom, or what for them
	local left = C.page(gui, "Left", "Left", Vector2.new(364, 400))
	gui.Left:SetAttribute("Clear", 24) -- (its heading is ink on the bare paper: the hanging sign must not touch it)
	left.Parent:SetAttribute("At", UDim2.new(0, 20, 0.5, 22))
	left.Parent:SetAttribute("FlatTurn", 0) -- (it holds a list: a turned page does not clip one)
	C.picture("Banner", left, "ButtonGold", C.with(C.box(158, 42, 276, 46), { Visible = false }), 2)
	C.word("Head", left, "4 / 45", 29, corner(26, 22, 268, 38), 3, INK, 4, LEFT)
	local cancel = hit("Cancel", left, C.with(C.box(318, 42, 60, 60), { Visible = false }), 5)
	C.picture("Face", cancel, "CloseSquare", C.box(30, 30, 42, 44), 1)
	local rest = UDim2.fromOffset(24, 66)
	local list = C.new("ScrollingFrame", "List", left, {
		Position = rest, Size = UDim2.fromOffset(322, 310), ZIndex = 3, CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 8,
		ScrollBarImageColor3 = INK, ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		Selectable = false,
	})
	list:SetAttribute("Rest", rest)
	C.new("UIListLayout", "Rows", list, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	C.word("Note", left, "", 27, C.box(182, 200, 290, 200), 4, INK, 0)

	local row = hit("RowTemplate", left, C.with(corner(24, 66, 308, 72), { Visible = false }), 1)
	local face = C.picture("Face", row, "Slot", C.box(154, 36, 308, 72), 1) :: any
	local mini = card(face, "Mini", corner(8, 5, 56, 61), 56, 61, 0.6)
	for _, o in mini:GetChildren() do -- (flat in the row: CrewStreet reads Face.Fill, Face.Pic ...)
		o.Position += UDim2.fromOffset(8, 5)
		o.Parent = face
	end
	mini:Destroy()
	C.word("Title", face, "", 27, corner(72, 7, 230, 32), 2, C.WHITE, 3.5, LEFT)
	C.word("Sub", face, "", 25, corner(72, 37, 230, 28), 2, C.WHITE, 3, LEFT)
	C.icon("Small", face, "", corner(70, 38, 26, 26), 3)
	local mark = C.picture("Mark", face, "RoundGold", C.box(278, 36, 40, 43), 3)
	C.word("Number", mark, "1", 26, C.box(20, 19, 30, 32), 1, INK, 0)
	C.icon("MarkIcon", face, "", C.box(278, 35, 40, 40), 3)

	local orders = C.new("Frame", "Orders", left, C.with(corner(0, 0, 364, 400), { ZIndex = 3, Visible = false }))
	orders:SetAttribute("Rest", UDim2.fromOffset(0, 0))
	local function tile(name: string, x: number, y: number, w: number)
		local entry = Config.MENU[name]
		local o = C.button(name, orders, "ButtonNavy", C.box(x, y, w, 58), 2)
		C.icon("Icon", o, Icons[entry.icon], C.box(29, 26, 38, 38), 2)
		C.word("Label", o, entry.word, 26, C.box(48 + (w - 58) / 2, 26, w - 58, 36), 2, C.WHITE, 3.5)
	end
	for i, name in Config.ORDERS do
		tile(name, if i % 2 == 1 then 101 else 263, 92 + ((i - 1) // 2) * 59, 158)
	end
	C.word("Home", orders, "AT HOME. GUARDS YOUR BASE", 29, C.with(C.box(182, 122, 290, 100), { Visible = false }), 2, INK, 0)
	C.word("First", orders, "FIGHTS FIRST", 29, corner(26, 184, 300, 34), 2, INK, 0, LEFT)
	for i, name in Config.TARGETS do
		local last = i == #Config.TARGETS and i % 2 == 1
		tile(name, if last then 182 elseif i % 2 == 1 then 101 else 263, 245 + ((i - 1) // 2) * 57, if last then 320 else 158)
	end

	------------------------------------------------------------------------------ right: who they are, what you can do
	local right = C.page(gui, "Right", "Right", Vector2.new(364, 430))
	right.Parent:SetAttribute("At", UDim2.new(1, -20, 0.5, 6)) -- (on a phone the RECRUIT card stands in front of this page: its button stays clear)
	local badge = C.picture("Badge", right, "HexBadge", C.box(46, 53, 48, 58), 2)
	C.word("Letter", badge, "L", 28, C.box(24, 28, 32, 34), 2, C.WHITE, 0)
	C.word("Title", right, "LEGENDARY", 33, C.box(155, 38, 162, 38), 2, C.WHITE, 4, LEFT)
	C.word("Line", right, "HITMAN", 26, C.box(155, 68, 162, 30), 2, INK, 0, LEFT)
	local bag = C.picture("Bag", right, "ChipInk", C.box(290, 52, 104, 40), 2)
	C.icon("Icon", bag, Icons.Duffel, C.box(20, 19, 44, 44), 3)
	C.word("Value", bag, "12%", 27, C.box(68, 20, 62, 34), 2, C.WHITE, 3)
	local level = C.new("Frame", "Level", right, C.with(C.box(182, 104, 322, 38), { ZIndex = 2 }))
	local bar = C.picture("Bar", level, "BarTrack", C.box(161, 19, 322, 38), 1)
	local room = C.new("Frame", "Room", bar, { Position = UDim2.fromOffset(5, 4), Size = UDim2.new(1, -10, 1, -10), ZIndex = 1 })
	C.picture("Fill", room, "FillCyan", { Size = UDim2.fromScale(0.4, 1) }, 1).AnchorPoint = Vector2.zero
	C.word("Label", level, "LV 1", 26, corner(14, 3, 150, 32), 2, C.WHITE, 3.5, LEFT)
	C.word("Xp", level, "0/75", 26, corner(160, 3, 150, 32), 2, C.WHITE, 3.5, Enum.TextXAlignment.Right)
	for i, t in { { "Plus", "RoundLime", "+" }, { "Minus", "RoundRed", "-" }, { "Ability", "RoundGold", "!" } } do
		local line = C.new("Frame", t[1], right, C.with(corner(22, 100 + i * 32, 320, 32), { ZIndex = 2 }))
		local dot = C.picture("Icon", line, t[2], C.box(17, 15, 32, 35), 1)
		C.word("Sign", dot, t[3], 26, C.box(16, 15, 26, 30), 2, C.WHITE, 2.5)
		local words = C.word("Text", line, "", 25, { Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 1, 0) }, 1, INK, 0, LEFT)
		words.TextYAlignment = Enum.TextYAlignment.Top
	end
	C.word("Note", right, "", 30, C.with(C.box(182, 180, 300, 150), { Visible = false }), 2, INK, 0)
	action("Main", right, "ButtonRoll", C.box(182, 306, 322, 88), 46)
	action("Star", right, "ButtonGold", C.with(C.box(182, 346, 322, 44), { Visible = false }), 27)
	for i, b in { { "Swap", "ButtonNavy" }, { "Fire", "ButtonRed" } } do
		local entry = Config.MENU[b[1]]
		local o = C.button(b[1], right, b[2], C.box(if i == 1 then 101 else 263, 383, 158, 60), 2)
		if b[1] == "Fire" then
			local fill = C.picture("Fill", o, "FillWhite", { Position = UDim2.fromOffset(6, 5), Size = UDim2.new(1, -12, 1, -14) }, 1)
			fill.AnchorPoint, fill.ImageTransparency, fill.Visible = Vector2.zero, 0.35, false
		end
		C.icon("Icon", o, Icons[entry.icon], C.box(34, 27, 42, 42), 2)
		C.word("Label", o, entry.word, 31, C.box(102, 27, 90, 42), 2, C.WHITE, 4)
	end

	------------------------------------------------------------------------------ the middle: their name, the ones beside them
	local member = C.slot(gui, "Member", Vector2.new(440, 102), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -164), 3, { From = Vector2.new(0, 260) })
	C.word("Label", member, "JOHN WICK", 46, C.with(C.box(220, 30, 370, 56), { Rotation = 0 }), 1, C.WHITE, 5)
	local rename = hit("Rename", member, C.box(400, 30, 66, 66), 2)
	local pen = C.picture("Face", rename, "SquareNavy", C.box(33, 33, 46, 47), 1)
	C.icon("Icon", pen, Icons[Config.MENU.Rename.icon], C.box(23, 21, 34, 34), 2)
	local stars = C.new("Frame", "Stars", member, C.with(corner(120, 68, Config.MAX_STARS * 27, 30), { ZIndex = 2 }))
	for i = 1, Config.MAX_STARS do
		C.picture("Star" .. i, stars, "StarOn", C.box(14 + (i - 1) * 27, 15, 32, 30), 1)
	end
	C.word("Status", member, "FOLLOWING YOU", 26, C.box(300, 83, 200, 34), 2, C.WHITE, 4)
	------------------------------------------------------------------------------ bottom: the five slots and the recruit crate
	local strip = C.slot(gui, "Strip", Vector2.new(640, 172), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0), 3,
		{ Tilt = Vector3.new(-12, 0, 0), Lean = 3, From = Vector2.new(0, 260) })
	C.glow(strip, 360, 96, 180, 172, 1)
	local function slotCard(name: string, x: number): (any, any)
		local b = hit(name, strip, C.box(x, 98, 86, 112), 3)
		C.new("UIScale", "Zoom", b, {})
		local f = card(b, "Face", C.box(43, 56, 86, 112), 86, 112, 1)
		local tag = C.picture("Tag", f, "ChipInk", C.box(43, 98, 80, 31), 5, 0.6)
		C.icon("Coin", tag, Icons.Cash, C.box(16, 14, 32, 32), 3)
		C.word("Text", tag, "LV 1", 25, C.box(40, 15, 70, 27), 2, C.WHITE, 2.5)
		return b, f
	end
	for i = 1, Config.SLOTS do
		-- (1 to 3 come out with you, 4 and 5 stay home: a gap between the two)
		local _, f = slotCard("Slot" .. i, 320 + (i - 3.5) * 92 - 8 + (if i > Config.FOLLOWERS then 10 else -4))
		C.icon("Lock", f, Icons.Locked, C.with(C.box(43, 46, 56, 56), { Visible = false }), 4)
		local order = C.picture("Order", f, "RoundNavy", C.box(12, 12, 38, 41), 5)
		C.icon("Icon", order, "", C.box(19, 18, 26, 26), 2)
	end
	local _, recruit = slotCard("Recruit", 320 + 2.5 * 92 + 14)
	recruit.Fill.ImageColor3 = Color3.fromRGB(146, 214, 52)
	recruit.Art.Image = Icons.CrateStandard
	recruit.Art.Position = UDim2.fromOffset(43, 48)
	recruit.Tag.Coin.Visible = false
	recruit.Tag.Text.Text = "RECRUIT"
	recruit.Tag.Size = UDim2.fromOffset(104, 31)
	recruit.Tag.Text.Position, recruit.Tag.Text.Size = UDim2.fromOffset(52, 15), UDim2.fromOffset(96, 27)
	C.tag("Free", recruit, "FREE", 56, 8, 70, 6).Visible = false
	------------------------------------------------------------------------------ a question over the pages (not a TiltStage page: "Card")
	C.new("Frame", "Veil", gui, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.4, 1.4), ZIndex = 19,
		BackgroundColor3 = INK, BackgroundTransparency = 0.35, Active = true, Visible = false,
	})
	local ask = C.slot(gui, "Prompt", Vector2.new(460, 280), Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, -30), 20, {})
	ask.Name = "Card"
	ask.Parent.Visible = false
	C.picture("Paper", ask, "Page", C.box(230, 140, 460, 280), 1).Active = true
	C.word("Title", ask, "NAME YOUR MEMBER", 36, C.box(230, 48, 396, 46), 2, INK, 0)
	C.picture("Well", ask, "BarTrack", C.box(230, 108, 396, 60), 2)
	local box = C.word("Box", ask, "", 32, C.box(230, 106, 370, 46), 3, C.WHITE, 3.5)
	local typed = Instance.new("TextBox") -- the same letters in a box you can type in
	for _, p in { "AnchorPoint", "Position", "Size", "ZIndex", "TextSize", "TextScaled", "FontFace", "TextColor3", "BackgroundTransparency", "BorderSizePixel" } do
		(typed :: any)[p] = (box :: any)[p]
	end
	typed.Name, typed.Text, typed.PlaceholderText, typed.ClearTextOnFocus = "Box", "", "TYPE A NAME", false
	typed.PlaceholderColor3 = Color3.fromRGB(150, 150, 190)
	typed.TextColor3 = C.WHITE -- (it stands on its own dark well, not on the paper)
	typed:SetAttribute("KitSkip", true)
	for _, o in box:GetChildren() do
		o.Parent = typed
	end
	box:Destroy()
	typed.Parent = ask
	C.word("Note", ask, "", 25, C.box(230, 158, 400, 32), 2, INK, 0)
	action("Ok", ask, "ButtonLime", C.box(134, 222, 192, 68), 32)
	local no = C.button("Cancel", ask, "ButtonNavy", C.box(326, 222, 192, 68), 2)
	C.word("Label", no, "CANCEL", 32, C.box(96, 32, 160, 44), 2, C.WHITE, 4)

	C.finish(gui)
	if controller then
		controller.Parent = gui
	end

	-- as a player with a small crew finds it
	local gold, blue, violet, grey = Gacha.COLORS.Legendary, Gacha.COLORS.Rare, Gacha.COLORS.Epic, Gacha.COLORS.Common
	local street = ReplicatedStorage.Crew.CrewStreet:Clone() -- (a fresh copy: Studio keeps a module's first loaded code)
	street.Parent = ReplicatedStorage.Crew
	local function none() end
	local look = {
		tab = "Roster", cash = 12500, head = "RECRUITED 4 / 45", picking = false, cancel = false, free = true,
		rows = {
			{ id = "a", title = "JOHN WICK", sub = "3 HITMAN", pic = "rbxassetid://105922896260325", letters = "JW", color = gold, mark = "1", on = true, press = none },
			{ id = "b", title = "TOKYO", sub = "1 STEALTH", pic = "rbxassetid://105922896260325", letters = "T", color = blue, mark = "2", on = false, press = none },
			{ id = "c", title = "GUS FRING", sub = "2 INFILTRATOR", pic = "rbxassetid://105922896260325", letters = "GF", color = violet, markIcon = Icons.Engine, on = false, press = none },
			{ id = "d", title = "MARV", sub = "5 TANK", pic = "rbxassetid://105922896260325", letters = "M", color = grey, on = false, press = none },
			{ id = "e", title = "???", sub = "LEGENDARY", tone = gold, letters = "?", color = gold, on = false, press = none },
			{ id = "f", title = "???", sub = "LEGENDARY", tone = gold, letters = "?", color = gold, on = false, press = none },
		},
		person = {
			name = "JOHN WICK", stars = 3, status = "FOLLOWING YOU", tone = Color3.fromRGB(155, 225, 93), rename = true, rarity = "Legendary",
			title = "LEGENDARY", tint = gold, line = "HITMAN", bag = "18%", level = "LV 12/40", xp = "120/350", share = 0.34,
			plus = "Huge damage and accuracy", minus = "Low HP", ability = "Dash: takes down up to 3 enemies",
			main = { label = "TRAIN", price = "14,400" }, swap = true, fire = true,
		},
		slots = {
			{ letters = "JW", color = gold, tag = "LV 12", icon = Icons.CrewFollow, locked = false, on = true },
			{ letters = "T", color = blue, tag = "LV 4", icon = Icons.CrewHold, locked = false, on = false },
			{ letters = "+", color = NIGHT, tag = "EMPTY", locked = false, on = false },
			{ letters = "", color = NIGHT, tag = "15,000", coin = true, locked = true, on = false },
			{ letters = "", color = NIGHT, tag = "LOCKED", locked = true, on = false },
		},
	}
	local ok, err = pcall(function()
		(require(street) :: any).preview(gui, look)
	end)
	street:Destroy()
	assert(ok, err)
	return gui
end

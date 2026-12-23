--!strict
-- Re-runnable Edit build of StarterGui.GarageStreetGui, the garage's pages (2026-12-23, "Getaway Comic"; the crate screen's
-- layout). Run it through FreshModules (its header) or:
--   require(game.ServerStorage.BuildScripts.BuildGarageStreetGui)()
-- Built with ComicBuild: slots, units and `Weight` as UI.TiltStage reads them; Vehicles.GarageStreet drives it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local C = require(script.Parent.ComicBuild)
local Icons = require(ReplicatedStorage.UI.Icons) :: { [string]: string }
local Kit = require(ReplicatedStorage.UI.Kit)

local PAGE = Vector2.new(340, 340)
local MID, WIDE = 170, 304 -- a page's middle, and how wide its content is
local STRIP = 196 -- the strip's height: a card, its light and air
local TABS = { { "CARS", 82 }, { "PAINT", 92 }, { "RIMS", 82 }, { "GLOW", 90 }, { "UPGRADES", 144 } }

-- A comic bar: its word and its number on it. "Gain" (lime) lies under "Fill".
local function bar(page: Instance, name: string, word: string, fill: string, y: number, h: number)
	local row = C.new("Frame", name, page, C.with(C.box(MID, y, WIDE, h), { ZIndex = 2 }))
	local track = C.picture("Bar", row, "BarTrack", C.box(WIDE / 2, h / 2, WIDE, h), 1)
	local room = C.new("Frame", "Room", track, { Position = UDim2.fromOffset(5, 4), Size = UDim2.new(1, -10, 1, -10), ZIndex = 1 })
	for i, o in { { "Gain", "FillLime" }, { "Fill", fill } } do
		C.picture(o[1], room, o[2], { Size = UDim2.fromScale(0.5, 1) }, i).AnchorPoint = Vector2.zero
	end
	C.word("Label", row, word, 27, C.box(90, h / 2 - 1, 150, h - 10), 2, C.WHITE, 3.5, Enum.TextXAlignment.Left)
	C.word("Count", row, "0", 27, C.box(WIDE - 76, h / 2 - 1, 126, h - 10), 2, C.WHITE, 3.5, Enum.TextXAlignment.Right).RichText = true
end

local function template(gui: Instance)
	local card = C.new("Frame", "Card", C.new("Folder", "Templates", gui, {}), { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(132, 148), Visible = false })
	C.new("UIScale", "Zoom", card, {})
	C.glow(card, 66, 74, 206, 190, 1).Visible = false
	local b = C.new("ImageButton", "Button", card, C.with(C.box(66, 74, 132, 148), { ZIndex = 2, AutoButtonColor = false }))
	C.picture("Fill", b, "FanFill", { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12) }, 1)
	-- the car or the wheel; its own light, so a paint reads true
	C.new("ViewportFrame", "View", b, C.with(C.box(66, 70, 112, 74), {
		ZIndex = 2, Ambient = Color3.fromRGB(190, 190, 200), LightColor = Color3.fromRGB(255, 250, 240), LightDirection = Vector3.new(-0.5, -1, -0.7),
	}))
	C.icon("Art", b, "", C.box(66, 70, 74, 68), 2)
	C.new("Frame", "Band", b, { Position = UDim2.fromOffset(9, 108), Size = UDim2.new(1, -18, 0, 31), BackgroundTransparency = 0, BackgroundColor3 = C.INK, ZIndex = 2 })
	C.picture("Rim", b, "FanCard", { Size = UDim2.fromScale(1, 1) }, 3)
	C.word("Title", b, "", 24, C.box(66, 25, 114, 30), 4)
	C.word("Level", b, "", 27, C.box(98, 92, 60, 30), 4)
	C.word("Note", b, "", 24, C.box(66, 123, 112, 30), 4, C.WHITE, 0)
	C.icon("Coin", b, Icons.Cash, C.box(30, 122, 30, 30), 4)
end

return function(): ScreenGui
	local gui = C.screen("GarageStreetGui", (StarterGui:FindFirstChild("GarageGui") :: ScreenGui).DisplayOrder)
	C.title(gui, "GARAGE", "Orange")
	-- the tabs, each as wide as its word (C.tabs makes them equal); the button is taller than its picture: 44 px under a
	-- thumb on the smallest phone
	local units = 10
	for _, tab in TABS do
		units += (tab[2] :: number) + 5
	end
	local tabs = C.slot(gui, "Tabs", Vector2.new(units, 82), Vector2.zero, UDim2.fromOffset(318, 19), 4, { TopBar = "Left", From = Vector2.new(0, -120) })
	local x = 5
	for i, tab in TABS do
		local name, w = tab[1] :: string, tab[2] :: number
		local b = C.new("ImageButton", name, tabs, C.with(C.box(x + w / 2, 41, w + 4, 80), { ZIndex = 1, AutoButtonColor = false }))
		local face = C.picture("Face", b, if i == 1 then "TabOn" else "TabOff", C.box(w / 2 + 2, 40, w, 56), 1)
		C.word("Label", face, name, 25, C.box(w / 2, 26, w - 12, 38), 2)
		x += w + 5
	end
	C.wallet(gui, { { "Cash", Icons.Cash, 180 } })

	-- left page: what kind of car it is, and its stats
	local left = C.page(gui, "Left", "Left", PAGE)
	local about = C.new("Frame", "About", left, C.with(C.box(MID, 62, WIDE, 86), { ZIndex = 2, BackgroundTransparency = 0 }))
	C.new("UIStroke", "Edge", about, { Color = C.INK, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Miter }):SetAttribute("Weight", 4)
	C.word("Text", about, "", 25, C.box(WIDE / 2, 43, WIDE - 20, 78), 2, C.WHITE, 3)
	for i, name in { "SPEED", "ACCEL", "GRIP", "HANDLING" } do
		bar(left, name, name, "FillCyan", 136 + (i - 1) * 51, 47)
	end

	-- right page: the main action, SPAWN, and how far you are (their places per state: GarageStreet.refresh)
	local right = C.page(gui, "Right", "Right", PAGE)
	for _, b in { { "Act", "ButtonRoll", 60, 44 }, { "Spawn", "ButtonLime", 62, 27 } } do
		local o = C.button(b[1] :: string, right, b[2] :: string, C.box(MID, 100, 296, 124), 3)
		C.word("Label", o, "", b[3] :: number, C.box(0, 0, 100, 40), 2, C.WHITE, 5)
		C.word("Price", o, "", b[4] :: number, C.box(0, 0, 100, 40), 2, C.WHITE, 3.5)
		C.icon("Coin", o, Icons.Cash, C.box(0, 0, 38, 38), 3)
	end
	bar(right, "Cars", "CARS", "FillCyan", 255, 42)
	bar(right, "Parts", "UPGRADES", "FillGold", 299, 42)

	for _, page in { left, right } do -- between the title and the cards on every shape (GarageStreet.fitStrip counts on it)
		local slot = page.Parent :: Instance
		local at = slot:GetAttribute("At") :: UDim2
		slot:SetAttribute("At", UDim2.new(at.X.Scale, at.X.Offset, 0.3, 130))
	end

	-- under the car: its name, and the strip of cards
	local name = C.slot(gui, "CarName", Vector2.new(480, 62), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -172), 3, { From = Vector2.new(0, 260) })
	C.word("Text", name, "", 44, C.box(240, 31, 472, 54), 1, C.WHITE, 5)
	template(gui)
	local strip = C.slot(gui, "Strip", Vector2.new(1152, STRIP), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0), 3, { From = Vector2.new(0, 260) })
	C.new("ScrollingFrame", "Items", strip, {
		Size = UDim2.fromScale(1, 1), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Active = true, Selectable = false,
	})
	for i, side in { "Prev", "Next" } do
		local arrow = C.button(side, strip, "TabOff", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(i - 1, if i == 1 then 24 else -24, 1, -88), Size = UDim2.fromOffset(44, 72) }, 2)
		C.word("Label", arrow, if i == 1 then "<" else ">", 34, C.box(22, 34, 36, 44), 2)
	end

	-- a purchase's sign, down from the top (GarageStreet.banner)
	local banner = C.slot(gui, "Banner", Vector2.new(420, 236), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 76), 6, { From = Vector2.new(0, -360) })
	for _, y in { 44, -16, -76 } do
		C.picture("Chain", banner, "SignChain", C.box(100, y, 16, 62), 1)
		C.picture("Chain", banner, "SignChain", C.box(320, y, 16, 62), 1)
	end
	local sign = C.new("Frame", "Sign", banner, C.with(C.box(210, 118, 330, 92), { ZIndex = 2 }))
	local title = C.word("Title", sign, "NEW CAR", 54, C.box(165, 46, 280, 66), 3, C.WHITE, 0)
	Kit.neon(sign, title, "Orange", 1, 1)
	sign.NeonSign:SetAttribute("Weight", 1)
	sign.NeonGlow:SetAttribute("Weight", 1)
	;(title :: any).Neon:SetAttribute("Weight", 2)
	C.word("Sub", banner, "", 36, C.box(210, 200, 416, 50), 2, C.YELLOW, 4.5)

	C.finish(gui)
	local Vehicles = ReplicatedStorage.Vehicles
	local fresh = Vehicles.GarageStreet:Clone() -- (the command context keeps a module's first loaded code)
	fresh.Parent = Vehicles
	local Catalog = require(Vehicles.Catalog)
	local list = {}
	for i, car in Catalog.CARS do
		if i <= 8 then -- (what Edit's window shows; the game makes its own cards)
			table.insert(list, {
				id = car.key, note = if i == 1 then "SELECTED" else tostring(car.price), coin = i > 1, lit = i == 1, car = car.key, mods = {},
				color = if i <= 2 then Color3.fromRGB(170, 176, 188) else Color3.fromRGB(70, 150, 255),
			})
		end
	end
	;(require(fresh) :: any).preview(gui, {
		cash = 12500, tab = "CARS", tabs = true, name = "GETAWAY HATCH", blurb = Catalog.BY_KEY.Hatch.blurb, color = Color3.fromRGB(45, 48, 96),
		stats = { SPEED = { share = 0.62, text = "78" }, ACCEL = { share = 0.7, text = "42" }, GRIP = { share = 0.71, text = "1.4" }, HANDLING = { share = 0.85, text = "34" } },
		action = { label = "SELECTED", enabled = false, word = true }, spawn = "", cars = { 1, 16 }, parts = { 4, 9 },
	}, list, "Hatch")
	;(gui :: any).Banner.Page.Visible = false -- (in Play a page shows only while it is in)
	fresh:Destroy()
	C.finish(gui) -- (again: the cards came after the first layout)
	return gui
end

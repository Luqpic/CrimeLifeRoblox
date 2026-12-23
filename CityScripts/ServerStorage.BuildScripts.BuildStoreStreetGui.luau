--!strict
-- Re-runnable Edit build of StarterGui.StoreStreetGui, the STORE's pages (2026-12-23, "Getaway Comic", laid out like the
-- crate screen). Run through BuildScripts.FreshModules:
--   require(FreshModules:Clone())(function(build) build("BuildStoreStreetGui") end)
-- Sizes in units (UI.TiltStage), pieces from ComicBuild; UI.StoreStreet fills and drives it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.ComicBuild)
local Icons = require(ReplicatedStorage.UI.Icons) :: { [string]: string }

local PAGE = Vector2.new(364, 352)
local LEFT = Enum.TextXAlignment.Left

return function(): ScreenGui
	local gui = C.screen("StoreStreetGui", 40)
	C.title(gui, "STORE", "Gold")
	C.tabs(gui, { "Cash", "Gamepasses" }, 186)
	C.wallet(gui, { { "Cash", Icons.Cash, 160 } })

	-- left page: what you get, and under it what cash buys (CASH) or what the pass does (GAMEPASSES)
	local left = C.page(gui, "Left", "Left", PAGE)
	local what = C.new("Frame", "What", left, C.with(C.box(182, 80, 332, 126), { ZIndex = 3 }))
	local panel = C.new("Frame", "Panel", what, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(112, 48, 176), ZIndex = 1 })
	C.new("UIStroke", "Edge", panel, { Color = C.INK, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Miter }):SetAttribute("Weight", 4)
	C.glow(what, 82, 60, 156, 116, 2)
	C.icon("Icon", what, Icons.Cash, C.box(82, 58, 98, 98), 3)
	C.word("Small", what, "YOU GET", 28, C.box(242, 32, 160, 34), 4, C.YELLOW, 3.5)
	C.word("Title", what, "100,000", 46, C.box(242, 80, 166, 64), 4, C.WHITE, 4.5)
	local spend = C.new("Frame", "Cash", left, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	for i, use in { { "Weapons", "BUY WEAPONS" }, { "Garage", "BUY CARS" }, { "Crew", "HIRE A CREW" }, { "Crates", "ROLL CRATES" } } do
		local y = 171 + (i - 1) * 46
		C.icon(use[1], spend, Icons[use[1]], C.box(48, y, 46, 46), 1)
		C.word(use[1] .. "Label", spend, use[2], 32, C.box(208, y, 256, 42), 1, C.WHITE, 4, LEFT)
	end
	local pass = C.new("Frame", "Gamepasses", left, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	C.word("Line", pass, "", 46, C.box(182, 238, 300, 168), 1, C.WHITE, 4.5)

	-- right page: BUY, then the sum (CASH) or what a pass means (GAMEPASSES)
	local right = C.page(gui, "Right", "Right", PAGE)
	local buy = C.button("Buy", right, "ButtonRoll", C.box(182, 114, 322, 176), 2)
	C.word("Label", buy, "BUY", 68, C.box(161, 60, 282, 76), 2, C.WHITE, 5)
	C.word("Price", buy, "", 42, C.box(161, 122, 282, 50), 2, C.WHITE, 3.5)
	local sum = C.new("Frame", "Cash", right, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	C.row(sum, "After", 182, 270, Icons.Cash, "AFTER", "0", C.YELLOW) -- (the wallet says what you have now)
	local facts = C.new("Frame", "Gamepasses", right, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	C.row(facts, "Keep", 182, 240, Icons.Check, "YOURS FOREVER")
	C.row(facts, "Passes", 182, 298, Icons.Vip, "PASSES", "0/8", nil, "FillGrape")

	-- the thing's name under it, and the strip of cards to pick from
	local thing = C.slot(gui, "Thing", Vector2.new(560, 58), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -176), 3, { From = Vector2.new(0, 260) })
	C.word("Text", thing, "", 44, C.with(C.box(280, 29, 556, 52), { Rotation = 0 }), 1, C.WHITE, 5)
	local strip = C.slot(gui, "Cards", Vector2.new(920, 150), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -12), 3,
		{ Tilt = Vector3.new(-12, 0, 0), Lean = 3, From = Vector2.new(0, 260) })
	C.glow(strip, 460, 83, 210, 190, 1)
	C.new("Frame", "Cash", strip, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	C.new("Frame", "Gamepasses", strip, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	local card = C.new("ImageButton", "CardTemplate", strip, C.with(C.box(0, 0, 100, 122), { ZIndex = 3, AutoButtonColor = false, Visible = false }))
	C.new("UIScale", "Zoom", card, {})
	local body = C.new("Frame", "Body", card, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
	C.picture("Fill", body, "FanFill", C.box(50, 61, 88, 110), 1)
	C.icon("Art", body, "", C.box(50, 47, 66, 66), 2)
	C.picture("Rim", body, "FanCard", C.box(50, 61, 100, 122), 3)
	C.word("Tag", body, "", 27, C.box(50, 96, 78, 34), 4, C.WHITE, 3.5)
	C.icon("Mine", body, Icons.Check, C.with(C.box(88, 14, 42, 42), { Visible = false }), 5)
	C.tag("Best", body, "BEST VALUE", 50, 4, 118, 6).Visible = false
	-- clear of the strip of cards: a little higher than the crate screen's pages, and smaller where they lie flat (phones)
	for side, x in { Left = 20, Right = -20 } do
		local slot = (gui :: any)[side]
		slot:SetAttribute("At", UDim2.new(if x > 0 then 0 else 1, x, 0.5, 4))
		slot:SetAttribute("Flat", 0.92)
	end
	C.finish(gui)
	require(ReplicatedStorage.UI.StoreStreet).preview(gui, {
		tab = "Cash", key = "Cash100K", name = "100,000", amount = 100000, cash = 12500, price = "R$ 749", mine = {},
	})
	return gui
end

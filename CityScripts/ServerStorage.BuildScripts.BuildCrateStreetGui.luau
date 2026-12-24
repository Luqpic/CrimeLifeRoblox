--!strict
-- Re-runnable Edit build of StarterGui.CrateStreetGui, the crate screen's pages (2026-12-23, "Getaway Comic", concept
-- Art/GUI3/concepts/raw/comic_3.jpg). Run from the command bar or execute_luau:
--   require(game.ServerStorage.BuildScripts.BuildCrateStreetGui)()
-- Every slot and page follows UI.TiltStage's rules (sizes in units, `Weight` = thickness in units), built with ComicBuild;
-- Gacha.CrateStreet drives it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local C = require(script.Parent.ComicBuild)
local Icons = require(ReplicatedStorage.UI.Icons) :: { [string]: string }
local Config = require(ReplicatedStorage.Gacha.Config)

return function(): ScreenGui
	local gui = C.screen("CrateStreetGui", (StarterGui:FindFirstChild("CrateGui") :: ScreenGui).DisplayOrder)
	C.title(gui, "CRATES", "Pink")
	local tabs = C.tabs(gui, { "Weapons", "Recruits" })
	C.tag("Free", (tabs :: any).Recruits, "FREE", 136, 56, 70, 3).Visible = false
	C.wallet(gui, { { "Cash", Icons.Cash, 160 }, { "Keys", Icons.Key, 100 } })

	-- left page: which crate (two panels, the picked one lit), and its odds
	local left = C.page(gui, "Left", "Left")
	for i, name in { "Standard", "Premium" } do
		local w = if i == 1 then 182 else 150
		local pick = C.new("ImageButton", name, left, C.with(C.box(if i == 1 then 107 else 273, 80, w, 126), { ZIndex = 5 - i, AutoButtonColor = false }))
		local panel = C.new("Frame", "Panel", pick, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, ZIndex = 1 })
		C.new("UIStroke", "Edge", panel, { Color = C.INK, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Miter }):SetAttribute("Weight", 4)
		C.glow(pick, w / 2, 58, w - 4, 112, 2).Visible = i == 1
		C.icon("Icon", pick, Icons["Crate" .. name], C.box(w / 2, 50, 90, 90), 3)
		C.word("Label", pick, string.upper(name), 27, C.box(w / 2, 105, w - 8, 34), 4, C.WHITE, 4)
	end
	for i, rarity in Config.ORDER do
		local row = C.new("Frame", rarity, left, C.with(C.box(182, 174 + (i - 1) * 52, 320, 50), { ZIndex = 2 }))
		local badge = C.picture("Badge", row, "HexBadge", C.box(23, 25, 44, 53), 1)
		badge.ImageColor3 = Config.COLORS[rarity]
		C.word("Letter", badge, string.sub(rarity, 1, 1), 25, C.box(22, 26, 30, 32), 2, Config.COLORS[rarity], 0)
		C.word("Label", row, string.upper(rarity), 32, C.box(145, 25, 186, 44), 1, Config.COLORS[rarity], 4, Enum.TextXAlignment.Left)
		C.word("Odds", row, "0%", 38, C.box(258, 25, 96, 46), 1, C.WHITE, 4, Enum.TextXAlignment.Right)
	end

	-- right page: the rolls, the keys and the two promises
	local right = C.page(gui, "Right", "Right")
	-- (their places per crate: CrateStreet.LAYOUT)
	for _, b in { { "One", "ButtonRoll", 322, 132, 68, 42 }, { "Ten", "ButtonGold", 322, 74, 34, 34 }, { "Buy1", "ButtonLime", 159, 66, 25, 25 }, { "Buy10", "ButtonLime", 159, 66, 25, 25 } } do
		local o = C.button(b[1] :: string, right, b[2] :: string, C.box(182, 100, b[3] :: number, b[4] :: number), 2)
		C.word("Label", o, "", b[5] :: number, C.box(0, 0, 100, 40), 2, C.WHITE, if b[1] == "One" then 5 else 3.5)
		C.word("Price", o, "", b[6] :: number, C.box(0, 0, 100, 40), 2, C.WHITE, 3.5)
		C.icon("Coin", o, Icons.Cash, C.box(0, 0, 38, 38), 3)
	end
	for i, promise in { { "Epic", "FillGrape", "EPIC" }, { "Legendary", "FillGold", "LEGENDARY" } } do
		local row = C.new("Frame", promise[1], right, C.with(C.box(182, 270 + (i - 1) * 56, 318, 50), { ZIndex = 2 }))
		local bar = C.picture("Bar", row, "BarTrack", C.box(159, 25, 318, 48), 1)
		C.new("Frame", "Room", bar, { Position = UDim2.fromOffset(5, 4), Size = UDim2.new(1, -10, 1, -10), ZIndex = 1 })
		local fill = C.picture("Fill", (bar :: any).Room, promise[2], { Size = UDim2.fromScale(0.4, 1) }, 1)
		fill.AnchorPoint = Vector2.zero
		C.word("Label", row, promise[3], 27, C.box(98, 24, 168, 34), 2, C.WHITE, 3, Enum.TextXAlignment.Left)
		C.word("Count", row, "0/0", 27, C.box(246, 24, 116, 34), 2, C.WHITE, 3, Enum.TextXAlignment.Right)
	end

	-- the crate's name under it, and what it can give: a fan of cards, the middle one in the lamp's light
	local crateName = C.slot(gui, "CrateName", Vector2.new(440, 62), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -170), 3, { From = Vector2.new(0, 260) })
	C.word("Text", crateName, "STANDARD CRATE", 44, C.box(220, 31, 436, 54), 1, C.WHITE, 5)
	local fan = C.slot(gui, "Cards", Vector2.new(720, 172), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0), 3,
		{ Tilt = Vector3.new(-12, 0, 0), Lean = 3, From = Vector2.new(0, 260) })
	C.glow(fan, 360, 84, 220, 190, 1)

	C.finish(gui)
	require(ReplicatedStorage.Gacha.CrateStreet).preview(gui, {
		kind = "Weapons", crate = "Standard", name = "STANDARD CRATE", cash = 12500, keys = 3,
		one = Config.rollPrice(0, 1), ten = Config.rollPrice(0, 10), free = 0, freeRecruit = false, restricted = false,
		since = { Epic = 12, Legendary = 41 }, robux = { 0, 0 },
	})
	return gui
end

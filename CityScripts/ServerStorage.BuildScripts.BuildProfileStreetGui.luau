--!strict
-- Re-runnable Edit build of StarterGui.ProfileStreetGui, a player's PROFILE (2026-12-23, "Getaway Comic", laid out like the
-- crate screen; the person stands on the street in the middle). Run through BuildScripts.FreshModules:
--   require(FreshModules:Clone())(function(build) build("BuildProfileStreetGui") end)
-- Sizes in units (UI.TiltStage), pieces from ComicBuild; StarterPlayerScripts.PlayerCardController fills it. The words here
-- are only what Edit shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.ComicBuild)
local Icons = require(ReplicatedStorage.UI.Icons) :: { [string]: string }

local NAVY = Color3.fromRGB(45, 48, 96) -- the crate screen's panels
local CYAN = Color3.fromRGB(97, 240, 238)

local function panel(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3): Frame
	local p = C.new("Frame", name, parent, C.with(C.box(x, y, w, h), { ZIndex = 3 }))
	local back = C.new("Frame", "Panel", p, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = color, ZIndex = 1 })
	C.new("UIStroke", "Edge", back, { Color = C.INK, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Miter }):SetAttribute("Weight", 4)
	return p
end

return function(): ScreenGui
	local gui = C.screen("ProfileStreetGui", 40)
	C.title(gui, "PROFILE", "Purple")
	C.wallet(gui, {}) -- (the X alone: the cash shown is the person's own, on the left page)

	-- left page: the level in its ring, the rank, then XP, health, armor and cash
	local left = C.page(gui, "Left", "Left")
	local rank = panel(left, "Rank", 182, 80, 332, 126, NAVY)
	local ring = C.picture("Ring", rank, "HexBadge", C.with(C.box(80, 60, 96, 116), { ImageColor3 = CYAN }), 3)
	C.word("Small", ring, "LV", 24, C.box(48, 32, 50, 28), 2, C.WHITE, 3)
	C.word("Level", ring, "24", 48, C.box(48, 68, 74, 52), 2, C.WHITE, 4)
	C.word("Title", rank, "GANG ENFORCER", 42, C.box(240, 63, 166, 96), 4, CYAN, 4.5)
	C.row(left, "XP", 182, 173, Icons.XP, "XP", "180 / 375", nil, "FillCyan")
	C.row(left, "Health", 182, 227, Icons.Health, "HEALTH", "192 / 192", nil, "FillRed")
	C.row(left, "Armor", 182, 281, Icons.Armor, "ARMOR", "12%", nil, "FillWhite").Room.Fill.ImageColor3 = Color3.fromRGB(96, 128, 255)
	C.row(left, "Cash", 182, 335, Icons.Cash, "CASH", "12,500", C.YELLOW)

	-- right page: the combat record, and the one thing to do: SETTINGS (yours) or CHALLENGE CREW (somebody else's)
	local right = C.page(gui, "Right", "Right")
	C.word("Heading", right, "COMBAT RECORD", 36, C.box(182, 44, 310, 44), 2, C.WHITE, 4)
	for i, tile in { { "Criminals", Icons.Skull, NAVY }, { "Police", Icons.CrewPolice, NAVY } } do
		local t = panel(right, tile[1] :: string, if i == 1 then 99 else 265, 154, 166, 164, tile[3] :: Color3)
		C.icon("Icon", t, tile[2] :: string, C.box(83, 40, 70, 70), 2)
		C.word("Count", t, "0", 54, C.box(83, 97, 150, 58), 2, C.WHITE, 4.5)
		C.word("Label", t, string.upper(tile[1] :: string), 26, C.box(83, 142, 150, 34), 2, C.WHITE, 3.5)
	end
	for _, act in { { "Settings", Icons.Settings, "SETTINGS" }, { "Challenge", Icons.Crew, "CHALLENGE CREW" } } do
		local b = C.button(act[1], right, "ButtonRoll", C.box(182, 306, 322, 116), 2)
		C.icon("Icon", b, act[2], C.box(58, 54, 76, 76), 3)
		C.word("Label", b, act[3], 46, C.box(202, 55, 200, 84), 2, C.WHITE, 4.5)
		b.Visible = act[1] == "Settings"
	end

	-- the name under the person
	local who = C.slot(gui, "Who", Vector2.new(560, 66), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -30), 3, { From = Vector2.new(0, 260) })
	C.word("Text", who, "PLAYER NAME", 48, C.with(C.box(280, 33, 556, 58), { Rotation = 0 }), 1, C.WHITE, 5)

	C.finish(gui)
	return gui
end

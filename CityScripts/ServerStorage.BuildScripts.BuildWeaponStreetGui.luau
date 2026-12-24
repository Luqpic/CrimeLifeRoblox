--!strict
-- Re-runnable Edit build of StarterGui.WeaponStreetGui, the weapon shop's pages (2026-12-23, "Getaway Comic"; the crate
-- screen's look and layout). Run it through FreshModules (its header): build("BuildWeaponStreetGui")
-- Built with ComicBuild, in units (UI.TiltStage); UI.WeaponStreet drives it, WeaponaryShopController is the flow.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local C = require(script.Parent.ComicBuild)
local Icons = require(ReplicatedStorage.UI.Icons) :: { [string]: string }
local GachaConfig = require(ReplicatedStorage.Gacha.Config)
local Palettes = require(ReplicatedStorage.Cosmetics.Palettes)
local WeaponIcons = require(ReplicatedStorage.UI.WeaponIconsDiagonal) :: { [string]: string }
local WeaponStats = require(ReplicatedStorage.UI.WeaponStats)
local WeaponStreet = require(ReplicatedStorage.UI.WeaponStreet)

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local TALL = Vector2.new(364, 450) -- both pages: a list and six bars need more than the crates' 388

local function page(gui: Instance, side: string, turn: number): any
	local p = C.page(gui, side, side, TALL)
	local slot = p.Parent :: Instance
	slot:SetAttribute("At", UDim2.new(if side == "Left" then 0 else 1, if side == "Left" then 20 else -20, 0.5, 57))
	slot:SetAttribute("FlatTurn", turn)
	return p
end

-- a comic card: the colour, then the white frame over whatever is drawn between them
local function card(parent: Instance, w: number, h: number): ImageLabel
	C.picture("Rim", parent, "FanCard", C.box(w / 2, h / 2, w, h), 4)
	return C.picture("Fill", parent, "FanFill", C.box(w / 2, h / 2, w - 10, h - 10), 2)
end

local function bigButton(name: string, parent: Instance, art: string, at: { [string]: any }, label: number, price: number): any
	local o = C.button(name, parent, art, at, 2)
	C.word("Label", o, "", label, C.box(0, 0, 100, 40), 2, C.WHITE, 4.5)
	C.word("Price", o, "", price, C.box(0, 0, 100, 40), 2, C.WHITE, 3.5)
	C.icon("Icon", o, Icons.Cash, C.box(0, 0, 38, 38), 3)
	return o
end

-- What Edit shows: pistols on the list, the Mateba in the middle
local function sample(): any
	local items = {}
	for _, tool in ServerStorage.Weapons:GetChildren() do
		if tool:GetAttribute("Category") == "Pistol" then
			local rarity = GachaConfig.rarityOf(tool) or "Common"
			table.insert(items, { name = tool.Name, image = WeaponIcons[tool.Name], color = GachaConfig.COLORS[rarity],
				state = string.upper(rarity), stateColor = GachaConfig.COLORS[rarity], owned = false, price = tool:GetAttribute("Price") or 0 })
		end
	end
	table.sort(items, function(a, b)
		return a.price < b.price
	end)
	items[1].owned, items[1].slot, items[1].state, items[1].stateColor = true, 2, "OWNED", Color3.fromRGB(183, 242, 74)
	local shown = (ServerStorage.Weapons :: any)["Mateba 2006M"]
	local axes, better = WeaponStats.axesFor(shown, 10), WeaponStats.axesFor(shown, 15)
	local locked = {}
	for _, palette in Palettes.list do
		locked[palette.key] = if palette.price then (string.gsub(tostring(palette.price), "(%d)(%d%d%d)$", "%1,%2")) else nil
	end
	return {
		tab = "Stats", cash = 12500, spray = 740, category = "Pistol", items = items,
		shown = shown.Name, name = string.upper(shown.Name), line = `<font color="#{GachaConfig.COLORS.Epic:ToHex()}">EPIC PISTOL</font>  LEVEL 2`,
		note = shown:GetAttribute("Description"), axes = axes, gain = { ratio = better[1].ratio, text = "+5" },
		act = { label = "UPGRADE", price = "3,100", icon = Icons.Cash, piece = "ButtonRoll" }, equip = { label = "EQUIP", piece = "ButtonLime" },
		slots = {
			{ name = "Crowbar", image = WeaponIcons.Crowbar, color = GachaConfig.COLORS.Common },
			{ name = items[1].name, image = items[1].image, color = items[1].color },
		},
		picking = false, skin = "STOCK", skinAct = { label = "WEARING IT", piece = "ButtonGrey" }, worn = "Stock", locked = locked,
	}
end

return function(): ScreenGui
	local gui = C.screen("WeaponStreetGui", 40) -- (the crates' place)
	C.title(gui, "WEAPONS", "Sky")
	C.tabs(gui, { "Stats", "Skins" })
	C.wallet(gui, { { "Cash", Icons.Cash, 160 }, { "Spray", Icons.Spray, 130 } })

	-- left page: six categories (panels like the two crates), then the weapons of the picked one
	local left = page(gui, "Left", 0) -- (never turned: its list must clip)
	for i, c in WeaponStreet.CATEGORIES do
		local x, y = (i - 1) % 3, (i - 1) // 3
		local pick = C.new("ImageButton", c.key, left, C.with(C.box(17 + 55 + x * 110, 18 + 34 + y * 68, 110, 68), { ZIndex = 3, AutoButtonColor = false }))
		local panel = C.new("Frame", "Panel", pick, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, ZIndex = 1 })
		C.new("UIStroke", "Edge", panel, { Color = C.INK, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Miter }):SetAttribute("Weight", 4)
		C.glow(pick, 55, 30, 106, 60, 2).Visible = false
		C.icon("Icon", pick, Icons[c.icon], C.box(55, 24, 48, 48), 3)
		C.word("Label", pick, c.word, 24, C.box(55, 53, 104, 28), 4, C.WHITE, 3.5)
	end
	local list = C.new("ScrollingFrame", "List", left, C.with(C.box(182, 294, 332, 270), {
		ZIndex = 2, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = C.INK,
		VerticalScrollBarInset = Enum.ScrollBarInset.None, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Selectable = false,
	}))
	local row = C.button("Row1", list, "TabOff", C.box(161, WeaponStreet.ROW / 2, 312, 66), 1)
	local art = C.new("Frame", "Art", row, C.with(C.box(45, 31, 76, 54), { ZIndex = 2 }))
	C.picture("Fill", art, "FanFill", C.box(38, 27, 74, 48), 1)
	C.icon("Picture", art, "", C.box(38, 26, 64, 64), 2)
	C.word("Label", row, "", 27, C.box(192, 20, 208, 32), 2, C.WHITE, 3.5, LEFT)
	C.icon("Coin", row, Icons.Cash, C.box(101, 45, 26, 26), 2)
	C.word("State", row, "", 24, C.with(C.box(88, 45, 160, 28), { AnchorPoint = Vector2.new(0, 0.5) }), 2, C.WHITE, 3, LEFT)
	C.icon("Lock", row, Icons.Locked, C.box(284, 45, 28, 28), 2)
	local worn = C.picture("Slot", row, "HexBadge", C.box(283, 45, 27, 32), 2)
	worn.ImageColor3 = C.YELLOW
	C.word("Number", worn, "1", 24, C.box(13.5, 16, 24, 26), 1, C.YELLOW, 0)

	-- right page, STATS: the main action and EQUIP, what the weapon is, its six bars
	local right = page(gui, "Right", -3)
	local stats = C.new("Frame", "Stats", right, { Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	bigButton("Act", stats, "ButtonRoll", C.box(182, 68, 322, 98), 48, 34)
	local equip = C.button("Equip", stats, "ButtonLime", C.box(291, 68, 104, 98), 2)
	C.icon("Icon", equip, Icons.Weapons, C.box(52, 34, 46, 46), 2)
	C.word("Label", equip, "EQUIP", 26, C.box(52, 69, 90, 32), 2, C.WHITE, 3.5)
	C.word("Note", stats, "", 24, C.box(182, 147, 312, 54), 2, C.INK, 0)
	for i = 1, 6 do
		local s = C.new("Frame", "Stat" .. i, stats, C.with(C.box(182, 196 + (i - 1) * 41, 322, 38), { ZIndex = 2 }))
		C.picture("Bar", s, "BarTrack", C.box(243, 19, 138, 38), 1)
		local room = C.new("Frame", "Room", s, { Position = UDim2.fromOffset(179, 4), Size = UDim2.fromOffset(128, 28), ZIndex = 2 })
		if i == 1 then
			C.picture("Gain", room, "FillLime", { Size = UDim2.fromScale(0.5, 1) }, 1).AnchorPoint = Vector2.zero
		end
		C.picture("Fill", room, "FillCyan", { Size = UDim2.fromScale(0.4, 1) }, 2).AnchorPoint = Vector2.zero
		C.icon("Icon", s, "", C.box(17, 20, 36, 36), 3)
		C.word("Label", s, "", 22, C.box(102, 20, 128, 32), 3, C.INK, 0, LEFT) -- beside the bar (over it, it hid a low one); KNOCKBACK is 122
		C.word("Value", s, "", 25, C.box(248, 18, 112, 32), 3, C.WHITE, 3, RIGHT).RichText = true
	end

	-- right page, SKINS: twenty swatches, the one on show named above them, the button under them
	-- (ponytail: 5 rows of 4 fill the page; a 21st palette needs a ScrollingFrame here)
	local skins = C.new("Frame", "Skins", right, { Size = UDim2.fromScale(1, 1), ZIndex = 2, Visible = false })
	C.word("Label", skins, "", 34, C.box(182, 38, 312, 42), 2, C.WHITE, 4)
	local grid = C.new("Frame", "Grid", skins, { Position = UDim2.fromOffset(21, 60), Size = UDim2.fromOffset(322, 306), ZIndex = 2 })
	for i, palette in Palettes.list do
		local chip = C.new("ImageButton", palette.key, grid, C.with(C.box(40 + (i - 1) % 4 * 80.6, 30 + (i - 1) // 4 * 61, 78, 59), { ZIndex = 1, AutoButtonColor = false }))
		card(chip, 78, 59).ImageColor3 = palette.swatch
		local strip = C.new("Frame", "Strip", chip, C.with(C.box(39, 43, 66, 22), { BackgroundTransparency = 0, BackgroundColor3 = C.INK, ZIndex = 5 }))
		C.word("Price", strip, "", 22, C.box(33, 11, 62, 24), 1, C.WHITE, 0)
		C.icon("Worn", chip, Icons.Check, C.box(39, 28, 40, 40), 5)
	end
	bigButton("Act", skins, "ButtonGold", C.box(182, 400, 322, 64), 32, 30)

	-- the middle: the weapon's name under it, then its rarity and level
	local weapon = C.slot(gui, "Weapon", Vector2.new(452, 130), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -146), 3, { From = Vector2.new(0, 260) })
	C.word("Hint", weapon, "DRAG TO TURN", 24, C.box(226, 14, 300, 28), 1, C.WHITE, 3)
	C.word("Label", weapon, "", 46, C.with(C.box(226, 66, 448, 56), { Rotation = 0 }), 1, C.WHITE, 5)
	C.word("Line", weapon, "", 27, C.box(226, 110, 448, 34), 1, C.WHITE, 3.5).RichText = true

	-- bottom: the four weapons you carry
	local slots = C.slot(gui, "Slots", Vector2.new(470, 142), Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0), 3,
		{ Tilt = Vector3.new(-12, 0, 0), Lean = 3, From = Vector2.new(0, 260) })
	for i = 1, 4 do
		local rest = 74 + math.abs(i - 2.5) * 3
		local o = C.new("ImageButton", "Slot" .. i, slots, C.with(C.box(235 + (i - 2.5) * 112, rest, 100, 116), { ZIndex = 2, AutoButtonColor = false, Rotation = (i - 2.5) * 2 }))
		o:SetAttribute("Rest", rest)
		C.glow(o, 50, 56, 170, 164, 1).Visible = false
		card(o, 100, 116)
		C.icon("Art", o, "", C.box(50, 60, 84, 84), 5)
		C.word("Empty", o, "EMPTY", 22, C.box(50, 60, 72, 30), 5, C.WHITE, 2)
		C.word("Number", o, tostring(i), 28, C.box(20, 20, 26, 34), 6, C.YELLOW, 3.5)
	end

	C.finish(gui)
	WeaponStreet.preview(gui, sample())
	return gui
end

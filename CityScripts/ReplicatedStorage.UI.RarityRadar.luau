--!strict
-- The crate odds as a radar (2026-12-01, developer: "For the rarity bars, I also think the hexagon is better. Use the
-- hexagon design similar to the gun stats. Utilise the open space there is"; picker "Diamond radar + badges"): four
-- rarities on a diamond drawn like UI.StatHex (navy rings, coloured sectors, dots, the hexagon badges lettered C R E L
-- in the rarity's colour with the odds on a tag under each), RARE on top, EPIC right, LEGENDARY below, COMMON left. A point's reach is its odds against the crate's best
-- odds (square rooted, so a 2 % Legendary still shows), never below a sliver.
--   RarityRadar.build(card, centre, entries) -> Frame "Radar" (idempotent: builds once, then re-draws)
--   entries: { { name = "RARE", color = Color3, odds = 0.28, text = "28%" }, ... } in the order top, right, bottom, left
local UI = script.Parent
local Kit = require(UI:WaitForChild("Kit"))
local StatHex = require(UI:WaitForChild("StatHex"))

local RarityRadar = {}

local RING = 66 -- the diamond's outer ring, from the centre to a corner
local D, D_SIDE = 100, 104 -- badge centres from the centre (top and bottom, left and right): tags clear the corners
local BADGE_W, BADGE_H, BADGE_CY = 44, 40.25, 19.3 -- the StatHex badge art, scaled (its hexagon's centre at BADGE_CY)
local TAG_W, TAG_H, TAG_GAP = 64, 22, 14 -- (15 px text: "make the text bigger on the small text")
local MIN_RATIO = 0.08
local DIRS = { Vector2.new(0, -1), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(-1, 0) }
local RING_COLOR = Color3.fromRGB(60, 72, 128)
local FILL_COLOR = Color3.fromRGB(20, 26, 56)

local make = StatHex.make

local function diamond(parent: Instance, name: string, centre: Vector2, radius: number, z: number, filled: boolean)
	local side = radius * math.sqrt(2)
	local f = make("Frame", name, parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(centre.X, centre.Y),
		Size = UDim2.fromOffset(side, side),
		Rotation = 45,
		BackgroundTransparency = if filled then 0 else 1,
		BackgroundColor3 = FILL_COLOR,
		ZIndex = z,
	})
	make("UIStroke", "Rim", f, { Color = if filled then Kit.OUTLINE else RING_COLOR, Thickness = if filled then 3 else 1.5 })
	make("UICorner", "Round", f, { CornerRadius = UDim.new(0, if filled then 6 else 3) })
	return f
end

-- opts (2026-12-02, the crate card's right column): ring, d, dSide, tagW override the sizes above
function RarityRadar.build(card: GuiObject, centre: Vector2, entries: { any }, opts: { [string]: number }?): Frame
	local o = opts or {}
	local RING, D, D_SIDE, TAG_W = o.ring or RING, o.d or D, o.dSide or D_SIDE, o.tagW or TAG_W
	-- opts.badge scales the rarity badges, their letters and the tags' drop (2026-12-02, developer: "make the letters of
	-- rarity logos much bigger in the diamond")
	local k = o.badge or 1
	local BADGE_W, BADGE_H, BADGE_CY = BADGE_W * k, BADGE_H * k, BADGE_CY * k
	local TAG_GAP = o.tagGap or TAG_GAP * k -- (the tag's text clear of the badge's box: no logo over text)
	local LETTER = math.floor(o.letter or 17 * k)
	local radar = make("Frame", "Radar", card, {
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
	}) :: Frame
	diamond(radar, "Ring3", centre, RING, 2, true)
	diamond(radar, "Ring2", centre, RING * 2 / 3, 3, false)
	diamond(radar, "Ring1", centre, RING / 3, 3, false)
	for i, axis in { Vector2.new(1, 0), Vector2.new(0, 1) } do
		make("Frame", "Axis" .. i, radar, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(centre.X, centre.Y),
			Size = UDim2.fromOffset(if axis.X > 0 then RING * 2 else 1.5, if axis.Y > 0 then RING * 2 else 1.5),
			BackgroundTransparency = 0,
			BackgroundColor3 = RING_COLOR,
			ZIndex = 3,
		})
	end
	local shape = make("Frame", "Shape", radar, { Size = UDim2.fromScale(1, 1), ZIndex = 4 })

	local best = 0
	for _, e in entries do
		best = math.max(best, e.odds)
	end
	local points = {}
	for i, e in entries do
		local ratio = if best > 0 then math.sqrt(e.odds / best) else 0
		points[i] = centre + DIRS[i] * RING * math.max(MIN_RATIO, ratio)
	end
	for i, e in entries do
		local j = i % #entries + 1
		local t1 = make("ImageLabel", "T" .. (2 * i - 1), shape, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4 })
		local t2 = make("ImageLabel", "T" .. (2 * i), shape, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 4 })
		t1.ImageColor3, t2.ImageColor3 = e.color, e.color
		t1.ImageTransparency, t2.ImageTransparency = 0.15, 0.15
		StatHex.triangle(t1, t2, centre, points[i], points[j])
		local edgeFrame = make("Frame", "Edge" .. i, radar, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 0,
			BackgroundColor3 = Kit.OUTLINE,
			ZIndex = 5,
		})
		make("UICorner", "Round", edgeFrame, { CornerRadius = UDim.new(1, 0) })
		StatHex.edge(edgeFrame, points[i], points[j])
		local dot = make("Frame", "Dot" .. i, radar, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(points[i].X, points[i].Y),
			Size = UDim2.fromOffset(9, 9),
			BackgroundTransparency = 0,
			BackgroundColor3 = e.color,
			ZIndex = 6,
		})
		make("UICorner", "Round", dot, { CornerRadius = UDim.new(1, 0) })
		make("UIStroke", "Rim", dot, { Color = Kit.OUTLINE, Thickness = 2 })

		-- (2026-12-02) lifted by half the tag's drop: each badge-and-tag group centred on the diamond, as on the stats hexagon
		local at = centre + DIRS[i] * (if DIRS[i].X ~= 0 then D_SIDE else D) - Vector2.new(0, (TAG_GAP + TAG_H - BADGE_CY) / 2)
		local badge = make("ImageLabel", "Badge" .. i, radar, {
			Image = StatHex.ART.badge,
			ImageColor3 = e.color,
			Size = UDim2.fromOffset(BADGE_W, BADGE_H),
			Position = UDim2.fromOffset(at.X - BADGE_W / 2, at.Y - BADGE_CY),
			ZIndex = 7,
		})
		make("ImageLabel", "Inner", badge, {
			Image = StatHex.ART.badge,
			ImageColor3 = Color3.fromRGB(40, 50, 96),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(BADGE_W * 0.7, BADGE_H * 0.7),
			Position = UDim2.fromOffset(BADGE_W / 2, BADGE_CY + 0.5),
			ZIndex = 8,
		})
		make("TextLabel", "Letter", badge, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(BADGE_W * 0.6, BADGE_H * 0.6),
			Position = UDim2.fromOffset(BADGE_W / 2, BADGE_CY + 0.5),
			Text = string.sub(e.name, 1, 1),
			TextSize = LETTER,
			TextColor3 = e.color,
			ZIndex = 9,
		})
		local tag = make("TextLabel", "Tag" .. i, radar, {
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(TAG_W, TAG_H),
			Position = UDim2.fromOffset(at.X, at.Y + TAG_GAP),
			Text = e.text, -- the badge's letter and colour name the rarity; hovering it says the name
			TextSize = 15,
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 10,
		})
		if not tag:GetAttribute("KitPiece") then
			Kit.skin(tag, "Tag", { always = true })
			Kit.text(tag)
		end
		badge:SetAttribute("HoverLabel", `{e.name} {e.text}`) -- IconFxBinder's tip (hover, long press)
	end
	return radar
end

return RarityRadar

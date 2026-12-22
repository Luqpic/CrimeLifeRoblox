--!strict
-- Weapon stats as a hexagon radar (2026-12-01, developer: "It looks generic, I want like this style", a hexagon radar
-- infographic as the reference). Replaces the stat rows of the weapon page (WeaponaryShop DetailPanel.StatsContainer):
-- a navy hexagon chart (Art/GUIKit/Stats, tools/guikit/stathex.py) with a magenta to yellow polygon, six coloured
-- hexagon badges around it (the stat's icon) and a value tag under each. Names show on hover and on a long press
-- (IconFx.label, the HUD column's own tips). Guns read damage, fire rate, magazine, range, reload, accuracy; melee
-- reads damage, speed, reach, knockback, bleed, stun (a melee weapon has no magazine or reload).
--
-- Built here for both uses so Edit shows what Play shows: the template in Edit (StatHex.build) and
-- WeaponaryShopController at run time (StatHex.set). The polygon is two right triangle images per sector, each sector
-- one colour of the magenta to yellow ramp by its direction (a cut gem). No EditableImage (it needs the experience's
-- Mesh / Image API setting) and no CanvasGroup (past the device's CanvasGroup memory budget one draws nothing: the
-- first version's fill was blank in Play).
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local UI = script.Parent
local Kit = require(UI:WaitForChild("Kit"))
local IconFx = require(UI:WaitForChild("IconFx"))

local StatHex = {}

StatHex.ART = {
	chart = "rbxassetid://86840425804012", -- HexChart.png 704 x 629 at 4x
	badge = "rbxassetid://87264300853436", -- HexBadge.png 200 x 183 at 4x, white (tinted)
	triL = "rbxassetid://135244331791717", -- right angle top left
	triR = "rbxassetid://90281068391737", -- right angle top right
}

export type Axis = { key: string, name: string, icon: string, color: Color3, ratio: number, text: string }

-- the card is 380 x 312 (2026-12-01 round 2, developer: "increase the size of the stats frame and the height is the same
-- as the preview frame"; it was 272). S scales the whole radar about its centre: the content spans 269 px at S 1 (top
-- badge to bottom tag), CY sits so that leaves about 21 px above and below (round 1, "Can you not make the icons touch
-- the bottom or the top of the stats frame?": they were 2 and 0 px from it). Every gap inside it scales with S.
local CARD_W, CARD_H = 380, 312
local S = 1
local CX, CY = 190, 156 -- the frame's middle (2026-12-02: "The hexagon didn't seem like it was on the center between all the stats")
local CHART = 0.92 * S -- the chart image at 92 % of its 1x size (the top tags clear its rim)
local CHART_W, CHART_H = 176 * CHART, 157.25 * CHART
local CHART_CX, CHART_CY = 88 * CHART, 76.6 * CHART -- the hexagon's centre inside the image
local R = 70 * CHART -- full stat: the chart's outer ring
local D = 122 * S -- badge centres from the chart centre (top and bottom: their tags clear the rim)
local D_SIDE = 108 * S -- left and right: beside the chart
-- 2026-12-02 (developer: "Make the stats logo much bigger as well, they all look so small. This makes the hexagon more
-- prominent to which vertex its leaning to"): the badges x BADGE_K (65 px) with 34 px icons; at D 122 the top badges
-- start 15 px under the frame's top and the bottom tags end 15 px over its bottom, every badge clear of the chart.
local BADGE_K = 1.3
local BADGE_W, BADGE_H = 50 * S * BADGE_K, 45.75 * S * BADGE_K
local BADGE_CY = 21.9 * S * BADGE_K -- the badge hexagon's centre inside its image
local TAG_W, TAG_H = 62 * S, 22 * S -- (15 px text, 2026-12-01: "make the text bigger on the small text")
local TAG_GAP = 26 * S -- tag top below the badge centre (its text clear of the badge's box: no logo over text)
-- Each stat reads as its badge with its tag below, so the badges sit LIFT above their even ring: every badge-and-tag
-- group is then centred on the chart (the top tags no longer crowd its top edge while the bottom badges stand off).
local LIFT = (TAG_GAP + TAG_H - BADGE_CY) / 2
local ICON = 34 * S
local MIN_RATIO = 0.06 -- a stat of nothing still shows a sliver
local ANGLES = { 240, 300, 0, 60, 120, 180 } -- top left, clockwise (y down)
local GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 62, 140)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 140, 30)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 222, 50)),
})
local GROW = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function dir(i: number): Vector2
	local a = math.rad(ANGLES[i])
	return Vector2.new(math.cos(a), math.sin(a))
end

-- the ramp's colour at t (0..1)
local function ramp(t: number): Color3
	local keys = GRADIENT.Keypoints
	for k = 1, #keys - 1 do
		local a, b = keys[k], keys[k + 1]
		if t <= b.Time then
			return a.Value:Lerp(b.Value, (t - a.Time) / (b.Time - a.Time))
		end
	end
	return keys[#keys].Value
end
local RAMP_DIR = Vector2.new(math.cos(math.rad(-40)), math.sin(math.rad(-40))) -- bottom left magenta, top right yellow
local SECTOR_COLOR: { Color3 } = {}
for i = 1, 6 do
	local mid = math.rad(ANGLES[i] + 30)
	SECTOR_COLOR[i] = ramp((Vector2.new(math.cos(mid), math.sin(mid)):Dot(RAMP_DIR) + 1) / 2)
end

local function make(class: string, name: string, parent: Instance, props: { [string]: any }): any
	local o = parent:FindFirstChild(name)
	if not o then
		o = Instance.new(class)
		o.Name = name
		if o:IsA("GuiObject") then
			o.BackgroundTransparency = 1
			o.BorderSizePixel = 0
		end
		o.Parent = parent
	end
	for k, v in props do
		(o :: any)[k] = v
	end
	return o
end

-- Right triangle with the right angle at d, one leg to x, the other to a (perpendicular to it).
local function rightTri(img: ImageLabel, d: Vector2, x: Vector2, a: Vector2)
	-- the two halves of a sector meet on the leg d-a: each reaches 1.5 px past it (same colour), so no seam shows
	local back = d - x
	if back.Magnitude > 0.01 then
		local o = back.Unit * 1.5
		d += o
		a += o
	end
	local n = a - d
	local h = n.Magnitude
	local t = x - d
	local w = t.Magnitude
	if h < 0.05 or w < 0.05 then
		img.Visible = false
		return
	end
	n /= h
	local e1 = Vector2.new(n.Y, -n.X) -- turned so that the image's down axis runs along n
	local flip = e1:Dot(t) < 0
	local centre = if flip then d - e1 * (w / 2) + n * (h / 2) else d + e1 * (w / 2) + n * (h / 2)
	img.Image = if flip then StatHex.ART.triR else StatHex.ART.triL
	img.Size = UDim2.fromOffset(w, h)
	img.Position = UDim2.fromOffset(centre.X, centre.Y)
	img.Rotation = math.deg(math.atan2(e1.Y, e1.X))
	img.Visible = true
end

-- Triangle p1 p2 p3 as two right triangles split at the foot of the height onto the longest side; grown from its centre
-- so neighbours overlap. 2026-12-02 (developer: "Why is there random black lines inside of the fill"): 1.3 px left the
-- pieces' soft edges side by side over the dark chart, and the chart showed through as dark lines; 3 px overlaps them.
local SEAM_GROW = 3
local function triangle(i1: ImageLabel, i2: ImageLabel, p1: Vector2, p2: Vector2, p3: Vector2)
	local g = (p1 + p2 + p3) / 3
	local function grow(p: Vector2): Vector2
		local v = p - g
		return if v.Magnitude > 0.01 then p + v.Unit * SEAM_GROW else p
	end
	p1, p2, p3 = grow(p1), grow(p2), grow(p3)
	local a, b, c = p1, p2, p3
	local ab, bc, ca = (p2 - p1).Magnitude, (p3 - p2).Magnitude, (p1 - p3).Magnitude
	if ab >= bc and ab >= ca then
		a, b, c = p3, p1, p2
	elseif ca >= ab and ca >= bc then
		a, b, c = p2, p3, p1
	end
	local base = c - b
	local len = base.Magnitude
	if len < 0.05 then
		i1.Visible, i2.Visible = false, false
		return
	end
	local u = base / len
	local foot = b + u * (a - b):Dot(u)
	rightTri(i1, foot, b, a)
	rightTri(i2, foot, c, a)
end

local function edge(f: Frame, p: Vector2, q: Vector2)
	local v = q - p
	local mid = (p + q) / 2
	f.Size = UDim2.fromOffset(v.Magnitude + 3, 3.5)
	f.Position = UDim2.fromOffset(mid.X, mid.Y)
	f.Rotation = math.deg(math.atan2(v.Y, v.X))
end

-- The static parts (idempotent): chart, polygon pieces, badges, tags. Returns the "Hex" frame inside the card.
function StatHex.build(card: GuiObject): Frame
	local hex = make("Frame", "Hex", card, {
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		Position = UDim2.fromOffset(0, 0),
		ZIndex = 3,
	}) :: Frame
	make("ImageLabel", "Chart", hex, {
		Image = StatHex.ART.chart,
		Size = UDim2.fromOffset(CHART_W, CHART_H),
		Position = UDim2.fromOffset(CX - CHART_CX, CY - CHART_CY),
		ZIndex = 4,
	})
	local old = hex:FindFirstChild("Shape")
	if old and not old:IsA("Frame") then
		old:Destroy() -- (a first version used a CanvasGroup)
	end
	local shape = make("Frame", "Shape", hex, { Size = UDim2.fromScale(1, 1), ZIndex = 5 }) :: Frame
	for i = 1, 12 do
		make("ImageLabel", "T" .. i, shape, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5 })
	end
	for i = 1, 6 do
		local e = make("Frame", "Edge" .. i, hex, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 0,
			BackgroundColor3 = Kit.OUTLINE,
			ZIndex = 6,
		})
		make("UICorner", "Round", e, { CornerRadius = UDim.new(1, 0) })
		local dot = make("Frame", "Dot" .. i, hex, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(9, 9),
			BackgroundTransparency = 0,
			ZIndex = 7,
		})
		make("UICorner", "Round", dot, { CornerRadius = UDim.new(1, 0) })
		make("UIStroke", "Rim", dot, { Color = Kit.OUTLINE, Thickness = 2 })

		local at = Vector2.new(CX, CY) + dir(i) * (if ANGLES[i] % 180 == 0 then D_SIDE else D) - Vector2.new(0, LIFT)
		local badge = make("ImageButton", "Badge" .. i, hex, {
			Image = StatHex.ART.badge,
			AutoButtonColor = false,
			Size = UDim2.fromOffset(BADGE_W, BADGE_H),
			Position = UDim2.fromOffset(at.X - BADGE_W / 2, at.Y - BADGE_CY),
			ZIndex = 8,
		})
		make("ImageLabel", "Inner", badge, {
			Image = StatHex.ART.badge,
			ImageColor3 = Color3.fromRGB(40, 50, 96),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(BADGE_W * 0.7, BADGE_H * 0.7),
			Position = UDim2.fromOffset(BADGE_W / 2, BADGE_CY + 0.5),
			ZIndex = 9,
		})
		local tag = make("TextLabel", "Tag" .. i, hex, {
			AnchorPoint = Vector2.new(0.5, 0),
			Size = UDim2.fromOffset(TAG_W, TAG_H),
			Position = UDim2.fromOffset(at.X, at.Y + TAG_GAP),
			Text = "",
			TextSize = 15,
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 11,
		})
		if not tag:GetAttribute("KitPiece") then
			Kit.skin(tag, "Tag", { always = true })
			Kit.text(tag)
		end
	end
	return hex
end

local current: { [Frame]: { number } } = setmetatable({}, { __mode = "k" }) :: any
local growing: { [Frame]: RBXScriptConnection } = setmetatable({}, { __mode = "k" }) :: any

local function draw(hex: Frame, ratios: { number })
	local shape = hex:FindFirstChild("Shape") :: Frame
	local centre = Vector2.new(CX, CY)
	local points = {}
	for i = 1, 6 do
		points[i] = centre + dir(i) * R * math.clamp(ratios[i], MIN_RATIO, 1)
	end
	for i = 1, 6 do
		local j = i % 6 + 1
		local t1, t2 = shape:FindFirstChild("T" .. (2 * i - 1)) :: ImageLabel, shape:FindFirstChild("T" .. (2 * i)) :: ImageLabel
		t1.ImageColor3, t2.ImageColor3 = SECTOR_COLOR[i], SECTOR_COLOR[i]
		triangle(t1, t2, centre, points[i], points[j])
		edge(hex:FindFirstChild("Edge" .. i) :: Frame, points[i], points[j])
		local dot = hex:FindFirstChild("Dot" .. i) :: Frame
		dot.Position = UDim2.fromOffset(points[i].X, points[i].Y)
	end
	current[hex] = ratios
end

-- Show six stats; animate grows the polygon from the last stats shown (or from the centre).
function StatHex.set(hex: Frame, axes: { Axis }, animate: boolean?)
	for i, axis in axes do
		local badge = hex:FindFirstChild("Badge" .. i) :: ImageButton
		badge.ImageColor3 = axis.color
		IconFx.place(badge, axis.icon, {
			Size = UDim2.fromOffset(ICON, ICON),
			Position = UDim2.fromOffset(BADGE_W / 2, BADGE_CY),
			ZIndex = 10,
		})
		badge:SetAttribute("HoverLabel", `{axis.name} {axis.text}`) -- IconFxBinder's tip (hover, long press)
		local tag = hex:FindFirstChild("Tag" .. i) :: TextLabel
		tag.Text = axis.text
		local dot = hex:FindFirstChild("Dot" .. i) :: Frame
		dot.BackgroundColor3 = axis.color
	end
	local target = {}
	for i, axis in axes do
		target[i] = axis.ratio
	end
	local from = current[hex] or { 0, 0, 0, 0, 0, 0 }
	if growing[hex] then
		growing[hex]:Disconnect()
		growing[hex] = nil
	end
	if not animate or not RunService:IsRunning() then
		draw(hex, target)
		return
	end
	local start = os.clock()
	growing[hex] = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - start) / GROW.Time, 1)
		local e = TweenService:GetValue(t, GROW.EasingStyle, GROW.EasingDirection)
		local now = {}
		for i = 1, 6 do
			now[i] = from[i] + (target[i] - from[i]) * e
		end
		draw(hex, now)
		if t >= 1 and growing[hex] then
			growing[hex]:Disconnect()
			growing[hex] = nil
		end
	end)
end

-- The six axes for a catalog entry (upgrade bonus added to damage).
local function ratio(v: number, top: number): number
	return math.clamp(v / top, 0, 1)
end
local function num(v: any): number
	return if typeof(v) == "number" then v else 0
end
local function short(v: number): string
	return if v == math.floor(v) then tostring(v) else string.format("%.1f", v)
end
local RED, ORANGE, YELLOW = Color3.fromRGB(255, 82, 96), Color3.fromRGB(255, 160, 40), Color3.fromRGB(255, 212, 60)
local CYAN, LIME, VIOLET, PINK = Color3.fromRGB(70, 200, 255), Color3.fromRGB(150, 222, 60), Color3.fromRGB(170, 112, 255), Color3.fromRGB(255, 96, 176)

function StatHex.axesFor(entry: Instance, bonus: number): { Axis }
	local a = entry:GetAttributes()
	local damage = num(a.damage) + bonus
	if a.Category == "Melee" then
		local bleed = num(a.bleedDuration) * num(a.bleedDamagePerSecond)
		local stun = num(a.stunDuration)
		return {
			{ key = "damage", name = "DAMAGE", icon = "Skull", color = RED, ratio = ratio(damage, 60), text = short(damage) },
			{ key = "speed", name = "SPEED", icon = "SwingSpeed", color = ORANGE, ratio = ratio(num(a.rateOfFire), 120), text = short(num(a.rateOfFire)) },
			{ key = "reach", name = "REACH", icon = "Reach", color = YELLOW, ratio = ratio(num(a.range), 8), text = short(num(a.range)) },
			{ key = "knockback", name = "KNOCKBACK", icon = "Knockback", color = CYAN, ratio = ratio(num(a.knockbackForce), 140), text = short(num(a.knockbackForce)) },
			{ key = "bleed", name = "BLEED", icon = "Bleed", color = PINK, ratio = ratio(bleed, 20), text = short(bleed) },
			{ key = "stun", name = "STUN", icon = "Stun", color = VIOLET, ratio = ratio(stun, 1.5), text = if stun > 0 then short(stun) .. "s" else "0" },
		}
	end
	local pellets = if a.Category == "Shotgun" then math.max(num(a.raysPerShot), 1) else 1
	local reload = num(a.reloadTime)
	local accuracy = math.clamp(math.floor(100 - num(a.spread) * 7 + 0.5), 5, 99)
	return {
		{ key = "damage", name = "DAMAGE", icon = "Skull", color = RED, ratio = ratio(damage * pellets, 60), text = if pellets > 1 then `{short(damage)}x{pellets}` else short(damage) },
		{ key = "fireRate", name = "FIRE RATE", icon = "FireRate", color = ORANGE, ratio = ratio(num(a.rateOfFire), 1200), text = short(num(a.rateOfFire)) },
		{ key = "magazine", name = "MAGAZINE", icon = "Bullet", color = YELLOW, ratio = ratio(num(a.magazineSize), 50), text = short(num(a.magazineSize)) },
		{ key = "range", name = "RANGE", icon = "Range", color = CYAN, ratio = ratio(num(a.range), 1200), text = short(num(a.range)) },
		{ key = "reload", name = "RELOAD", icon = "Reload", color = LIME, ratio = 1 - ratio(reload, 4.5), text = short(reload) .. "s" },
		{ key = "accuracy", name = "ACCURACY", icon = "Aim", color = VIOLET, ratio = accuracy / 100, text = `{accuracy}%` },
	}
end

-- shared with UI.RarityRadar (the crate odds as a 4 point radar in this style, 2026-12-01)
StatHex.make = make
StatHex.triangle = triangle
StatHex.edge = edge

return StatHex

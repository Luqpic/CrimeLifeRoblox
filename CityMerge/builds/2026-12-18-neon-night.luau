--!strict
-- Neon night (2026-12-18; the developer: "transform nighttime into a visually rich, vibrant, atmospheric neon city ...
-- DO NOT BUILD NEW LIGHTS"; picks "Mix: neon landmarks + lit windows", "Purple glow on the living sky").
-- Edit build, re-runnable: each run first puts every instance it touched back to its day values. UNDO = true stops there.
-- Nothing is created: existing parts, Textures and lights get night values; StarterPlayerScripts.DayNight applies them
-- at dusk (building by building) and takes them back at dawn. Edit keeps the day look.
--   1. Buildings (Map.City.Buildings LowerCity / UpperCity / Hood) get a role and a colour scheme from a hash of their
--      position:
--        landmark  a third of the neon buildings, picked by the hash so they spread over the city (the tallest
--                  quarter, first tried, were the whole row by the spawn): full Neon all night.
--        lit       the neon walls turn SmoothPlastic at night, dimmed to WALL_DIM of their colour, so the window
--                  Textures glow warm against a dark wall (first try kept the pastel walls: they read as neon);
--                  pattern Textures take the scheme's accent at a soft glow.
--        plain     (no neon) window Textures glow; with no windows, the horizontal ledges glow as light bands.
--        dark      1 in 10 of the others stay unlit (an empty office block, dimmed walls): contrast.
--      SLIM (set on the buildings 2026-12-11) draws a building past about 330 studs from a composite baked from the
--      Edit look, so a far building kept its day neon at night. Every building that gets a NightSwap tag is therefore
--      LevelOfDetail Disabled and ModelStreamingMode Persistent (attribute NightSlimOff; the undo puts SLIM and Default
--      back); the landmarks keep SLIM (developer pick 2026-12-18: "Mix everywhere, kept loaded").
--      Tag NightSwap; attributes NightMaterial / DayMaterial, NightColor / DayColor, NightTransparency /
--      DayTransparency, NightOrder (0 to 1: when the building lights up in the dusk stagger).
--   2. Road light planes (Map.City.Roads.NIghtLights, 23 SurfaceLights the map shipped switched off): tagged StreetLamp
--      so they come on with the lamps, a colour by district, brightness and range for a soft wash on the street.
--   3. Street lamps: StreetLamp lights warm sodium; StreetLampGlow heads get LitColor (DayColor kept).
local CollectionService = game:GetService("CollectionService")

local UNDO = false

local TAG = "NightSwap"
local WINDOW = {
	["rbxassetid://6126564481"] = true, -- 3 x 3 rounded panes
	["rbxassetid://6904986063"] = true, -- 2 x 2 panes
	["rbxassetid://6905434603"] = true, -- ribbon bands
	["rbxassetid://6905689283"] = true, -- tall strips
}
local rgb = Color3.fromRGB
-- { weight, window, accent }
local SCHEMES = {
	{ 34, rgb(255, 170, 84), rgb(255, 146, 70) }, -- warm amber
	{ 20, rgb(255, 214, 130), rgb(255, 190, 96) }, -- golden
	{ 20, rgb(150, 232, 255), rgb(64, 214, 255) }, -- cyan
	{ 16, rgb(255, 150, 230), rgb(255, 72, 196) }, -- magenta
	{ 10, rgb(196, 160, 255), rgb(150, 96, 255) }, -- violet
}
local WINDOW_GAIN, ACCENT_GAIN, WALL_DIM = 2.2, 2.0, 0.5
local WINDOW_T, ACCENT_T = 0.25, 0.35
local LANDMARK_SHARE, DARK_SHARE = 0.33, 0.1

local function hash(v: Vector3, salt: number): number
	local x = math.sin(v.X * 12.9898 + v.Z * 78.233 + v.Y * 37.719 + salt * 4.1414) * 43758.5453
	return x - math.floor(x)
end
local function gain(c: Color3, g: number): Color3
	return Color3.new(c.R * g, c.G * g, c.B * g)
end
local function extents(p: BasePart): Vector3
	local cf, s = p.CFrame, p.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	return Vector3.new(
		math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z,
		math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z,
		math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z
	)
end

-- 0. undo the last run ------------------------------------------------------------------------------------------------
local undone = 0
for _, inst in CollectionService:GetTagged(TAG) do
	if inst:IsA("Texture") then
		inst.Color3 = inst:GetAttribute("DayColor") or inst.Color3
		inst.Transparency = inst:GetAttribute("DayTransparency") or inst.Transparency
	elseif inst:IsA("BasePart") then
		local mat = inst:GetAttribute("DayMaterial")
		if mat then
			inst.Material = (Enum.Material :: any)[mat]
		end
		inst.Color = inst:GetAttribute("DayColor") or inst.Color
	end
	for _, a in { "NightMaterial", "DayMaterial", "NightColor", "DayColor", "NightTransparency", "DayTransparency", "NightOrder" } do
		inst:SetAttribute(a, nil)
	end
	CollectionService:RemoveTag(inst, TAG)
	undone += 1
end
local roadPlanes = workspace.Map.City.Roads.NIghtLights:GetChildren()
for _, p in roadPlanes do
	local l = p:FindFirstChildOfClass("SurfaceLight")
	if l and l:GetAttribute("OrigColor") then
		l.Color, l.Brightness, l.Range = l:GetAttribute("OrigColor"), l:GetAttribute("OrigBrightness"), l:GetAttribute("OrigRange")
		CollectionService:RemoveTag(l, "StreetLamp")
	end
end
for _, l in CollectionService:GetTagged("StreetLamp") do
	if l:IsA("Light") and l:GetAttribute("OrigColor") then
		l.Color = l:GetAttribute("OrigColor")
	end
end
for _, h in CollectionService:GetTagged("StreetLampGlow") do
	h:SetAttribute("LitColor", nil)
	h:SetAttribute("DayColor", nil)
end
for _, district in { "LowerCity", "UpperCity", "Hood" } do
	for _, m in workspace.Map.City.Buildings[district]:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("NightSlimOff") then
			m.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
			m.ModelStreamingMode = Enum.ModelStreamingMode.Default
			m:SetAttribute("NightSlimOff", nil)
		end
	end
end
if UNDO then
	return `undone {undone}`
end

-- 1. buildings --------------------------------------------------------------------------------------------------------
local function tagPart(p: BasePart, nightMat: string?, nightColor: Color3?, order: number)
	p:SetAttribute("DayMaterial", p.Material.Name)
	p:SetAttribute("NightMaterial", nightMat or p.Material.Name)
	if nightColor then
		p:SetAttribute("DayColor", p.Color)
		p:SetAttribute("NightColor", nightColor)
	end
	p:SetAttribute("NightOrder", order)
	CollectionService:AddTag(p, TAG)
end
local function tagTexture(t: Texture, color: Color3, transparency: number, order: number)
	t:SetAttribute("DayColor", t.Color3)
	t:SetAttribute("DayTransparency", t.Transparency)
	t:SetAttribute("NightColor", color)
	t:SetAttribute("NightTransparency", math.min(t.Transparency, transparency))
	t:SetAttribute("NightOrder", order)
	CollectionService:AddTag(t, TAG)
end
local function scheme(r: number)
	local total = 0
	for _, s in SCHEMES do
		total += s[1]
	end
	local pick = r * total
	for _, s in SCHEMES do
		pick -= s[1]
		if pick <= 0 then
			return s
		end
	end
	return SCHEMES[1]
end

type B = { model: Model, pos: Vector3, size: Vector3, neon: { BasePart }, windows: { Texture }, decos: { Texture }, parts: { BasePart } }
local buildings: { B } = {}
for _, district in { "LowerCity", "UpperCity", "Hood" } do
	for _, m in workspace.Map.City.Buildings[district]:GetChildren() do
		if m:IsA("Model") then
			local cf, size = m:GetBoundingBox()
			local b: B = { model = m, pos = cf.Position, size = size, neon = {}, windows = {}, decos = {}, parts = {} }
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(b.parts, d)
					if d.Material == Enum.Material.Neon and d.Transparency < 1 then
						table.insert(b.neon, d)
					end
				elseif d:IsA("Texture") then
					table.insert(if WINDOW[d.Texture] then b.windows else b.decos, d)
				end
			end
			table.insert(buildings, b)
		end
	end
end
-- a third of the neon buildings are landmarks, spread by the hash
local landmark: { [Model]: boolean } = {}
for _, b in buildings do
	if #b.neon > 0 and hash(b.pos, 3) < LANDMARK_SHARE then
		landmark[b.model] = true
	end
end

local counts = { landmark = 0, lit = 0, plain = 0, dark = 0, parts = 0, textures = 0, ledges = 0 }
for _, b in buildings do
	local order = hash(b.pos, 7)
	local s = scheme(hash(b.pos, 11))
	local win, acc = gain(s[2], WINDOW_GAIN), gain(s[3], ACCENT_GAIN)
	if landmark[b.model] then
		counts.landmark += 1
		continue
	end
	local dark = hash(b.pos, 5) < DARK_SHARE
	for _, p in b.neon do
		tagPart(p, "SmoothPlastic", gain(p.Color, WALL_DIM), order)
		counts.parts += 1
	end
	if dark then
		counts.dark += 1
		continue
	end
	if #b.neon > 0 then
		counts.lit += 1
	else
		counts.plain += 1
	end
	for _, t in b.windows do
		tagTexture(t, win, WINDOW_T, order)
		counts.textures += 1
	end
	for _, t in b.decos do
		if #b.neon > 0 or #b.windows == 0 then
			tagTexture(t, acc, ACCENT_T, order)
			counts.textures += 1
		end
	end
	if #b.neon == 0 and #b.windows == 0 then
		-- ledges: flat horizontal slabs on the walls, not the roof cap
		local top = b.pos.Y + b.size.Y / 2
		for _, p in b.parts do
			local e = extents(p)
			if p.Transparency < 1 and e.Y <= 2.5 and math.max(e.X, e.Z) >= 8 and p.Position.Y + e.Y / 2 < top - 1.5
				and p.Position.Y > b.pos.Y - b.size.Y / 2 + 4 then
				tagPart(p, "Neon", s[3], order)
				counts.ledges += 1
			end
		end
	end
end

-- SLIM composites are baked from Edit: a building that changes at night is drawn live and kept loaded instead
local slimOff = 0
for _, b in buildings do
	local swaps = false
	for _, d in b.model:GetDescendants() do
		if CollectionService:HasTag(d, TAG) then
			swaps = true
			break
		end
	end
	if swaps and b.model.LevelOfDetail == Enum.ModelLevelOfDetail.SLIM and b.model.ModelStreamingMode == Enum.ModelStreamingMode.Default then
		b.model.LevelOfDetail = Enum.ModelLevelOfDetail.Disabled
		b.model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		b.model:SetAttribute("NightSlimOff", true)
		slimOff += 1
	end
end

-- 2. road light planes --------------------------------------------------------------------------------------------------
local function roadColor(pos: Vector3): Color3
	if pos.X < -650 then
		return rgb(235, 84, 196) -- the Hood: magenta
	elseif pos.Z > 3150 then
		return rgb(96, 128, 255) -- the north: electric blue
	elseif pos.X > 300 then
		return rgb(72, 196, 255) -- downtown: cyan
	end
	return rgb(150, 108, 255) -- the spawn and lower city: violet
end
for _, p in roadPlanes do
	local l = p:FindFirstChildOfClass("SurfaceLight")
	if l and p:IsA("BasePart") then
		l:SetAttribute("OrigColor", l.Color)
		l:SetAttribute("OrigBrightness", l.Brightness)
		l:SetAttribute("OrigRange", l.Range)
		l.Color, l.Brightness, l.Range = roadColor(p.Position), 0.9, 22
		l.Enabled = false -- (DayNight switches it with the lamps)
		CollectionService:AddTag(l, "StreetLamp")
	end
end

-- 3. lamps --------------------------------------------------------------------------------------------------------------
local lamps = 0
for _, l in CollectionService:GetTagged("StreetLamp") do
	if l:IsA("Light") and not l:IsA("SurfaceLight") or (l:IsA("SurfaceLight") and not l:IsDescendantOf(workspace.Map.City.Roads.NIghtLights)) then
		if not l:GetAttribute("OrigColor") then
			l:SetAttribute("OrigColor", (l :: Light).Color)
		end
		(l :: Light).Color = rgb(255, 186, 116)
		lamps += 1
	end
end
for _, h in CollectionService:GetTagged("StreetLampGlow") do
	if h:IsA("BasePart") then
		h:SetAttribute("DayColor", h.Color)
		h:SetAttribute("LitColor", rgb(255, 210, 150))
	end
end

return `undone {undone}; buildings {#buildings}: landmark {counts.landmark}, lit {counts.lit}, plain {counts.plain}, dark {counts.dark}; `
	.. `neon walls {counts.parts}, textures {counts.textures}, ledges {counts.ledges}; SLIM off + Persistent {slimOff}; `
	.. `road planes {#roadPlanes}; lamps {lamps}`

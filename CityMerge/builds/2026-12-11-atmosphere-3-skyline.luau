-- Map atmosphere, part 3: no street ends in empty sky (2026-12-11, the YorusDevs realism video, step 11; the developer
-- 2026-12-02: "the maps looks weird when it's cut off"). Run in Edit; re-runnable (it rebuilds Map.Atmosphere.Skyline).
--   * Ground: a skirt of flat ground round the city out to the haze, its top 0.1 under the city's lowest ground
--     (0.75), so the city edge never shows the void or the floating Baseplate. Nothing collides with it, queries
--     or touches it (falling off the map behaves as before).
--   * Skyline: three rings of far building silhouettes 260 to 1300 studs past the city's edge, plain and muted so the
--     Atmosphere's haze turns them into a skyline. The model is Persistent: streaming never takes it away.
--   * SLIM on the 194 city building models: once the place runs in the cloud (SLIM needs a place saved to Roblox and
--     Team Create), streamed-out buildings stay visible as lightweight stand-ins instead of vanishing past 512 studs.
local Map = workspace.Map
local rng = Random.new(1213)

-- the city's footprint (measured 2026-12-11: buildings X -1517..1671, Z 711..3959)
local MIN = Vector2.new(-1520, 700)
local MAX = Vector2.new(1675, 3965)
local GROUND_TOP = 0.65

local root = Map:FindFirstChild("Atmosphere") or Instance.new("Folder")
root.Name = "Atmosphere"
root.Parent = Map
local old = root:FindFirstChild("Skyline")
if old then
	old:Destroy()
end
local sky = Instance.new("Model")
sky.Name = "Skyline"
sky.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

local function block(name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Locked = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = sky
	return p
end

-- Ground skirt: a frame round the city (never over it: the lake and the underpasses sit lower), 10 studs under its
-- edge, out to 2600 past it, in 2048-stud tiles (a part's size limit).
local REACH, LAP = 2600, 10
local x0, x1 = MIN.X - REACH, MAX.X + REACH
local z0, z1 = MIN.Y - REACH, MAX.Y + REACH
local tiles = 0
local function fill(ax: number, az: number, bx: number, bz: number)
	local x = ax
	while x < bx - 0.5 do
		local z = az
		local w = math.min(2048, bx - x)
		while z < bz - 0.5 do
			local d = math.min(2048, bz - z)
			local g = block("Ground", Vector3.new(w, 2, d), Vector3.new(x + w / 2, GROUND_TOP - 1, z + d / 2), Color3.fromRGB(96, 94, 90), Enum.Material.Concrete)
			g.MaterialVariant = "CL_Concrete"
			tiles += 1
			z += d
		end
		x += w
	end
end
fill(x0, z0, x1, MIN.Y + LAP) -- south
fill(x0, MAX.Y - LAP, x1, z1) -- north
fill(x0, MIN.Y + LAP, MIN.X + LAP, MAX.Y - LAP) -- west
fill(MAX.X - LAP, MIN.Y + LAP, x1, MAX.Y - LAP) -- east

-- Skyline: three rings; nearer rings lower and sparser so the city's own edge stays the hero.
local PALETTE = {
	Color3.fromRGB(150, 156, 168), Color3.fromRGB(176, 170, 160), Color3.fromRGB(128, 136, 150),
	Color3.fromRGB(190, 176, 168), Color3.fromRGB(160, 170, 166), Color3.fromRGB(140, 132, 138),
}
local RINGS = {
	{ gap = 260, spacing = 150, h = { 40, 140 } },
	{ gap = 600, spacing = 120, h = { 70, 230 } },
	{ gap = 1050, spacing = 100, h = { 90, 320 } },
}
local towers = 0
for _, ring in RINGS do
	local a, b = MIN - Vector2.new(ring.gap, ring.gap), MAX + Vector2.new(ring.gap, ring.gap)
	local edges = {
		{ Vector2.new(a.X, a.Y), Vector2.new(b.X, a.Y) },
		{ Vector2.new(b.X, a.Y), Vector2.new(b.X, b.Y) },
		{ Vector2.new(b.X, b.Y), Vector2.new(a.X, b.Y) },
		{ Vector2.new(a.X, b.Y), Vector2.new(a.X, a.Y) },
	}
	for _, e in edges do
		local len = (e[2] - e[1]).Magnitude
		local dir = (e[2] - e[1]).Unit
		local out = Vector2.new(dir.Y, -dir.X)
		local t = rng:NextNumber(0, ring.spacing)
		while t < len do
			local at = e[1] + dir * t + out * rng:NextNumber(-60, 60)
			local h = rng:NextNumber(ring.h[1], ring.h[2])
			local w, d = rng:NextNumber(40, 110), rng:NextNumber(40, 110)
			local col = PALETTE[rng:NextInteger(1, #PALETTE)]
			block("Tower", Vector3.new(w, h, d), Vector3.new(at.X, GROUND_TOP + h / 2 - 0.5, at.Y), col, Enum.Material.SmoothPlastic)
			towers += 1
			if rng:NextNumber() < 0.35 then -- a setback top on some
				local tw, td, th = w * rng:NextNumber(0.4, 0.7), d * rng:NextNumber(0.4, 0.7), rng:NextNumber(15, 60)
				block("Tower", Vector3.new(tw, th, td), Vector3.new(at.X, GROUND_TOP + h + th / 2 - 0.5, at.Y), col, Enum.Material.SmoothPlastic)
			end
			t += ring.spacing * rng:NextNumber(0.6, 1.3)
		end
	end
end
sky.Parent = root

-- SLIM on the city buildings
local slim = 0
for _, m in Map.City.Buildings:GetDescendants() do
	if m:IsA("Model") and m.Name:match("^Build") and m.Parent:IsA("Folder") then -- (Workspace IsA Model: test the folder)
		m.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
		slim += 1
	end
end
return string.format("ground tiles %d, towers %d, SLIM buildings %d", tiles, towers, slim)

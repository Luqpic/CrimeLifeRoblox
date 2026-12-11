-- Map atmosphere, part 4: street furniture (2026-12-11, the YorusDevs realism video, step 19 "empty streets look like
-- a model"; picker "More street props"). Run in Edit; re-runnable (it rebuilds Map.Atmosphere.StreetProps).
-- Templates: ServerStorage.AtmosphereProps, Creator Store mesh models only (the developer, 2026-12-11: "find from
-- creator store, not create it yourself"), set up by 2026-12-11-atmosphere-props-templates.luau (scripts, sounds and
-- cameras stripped, real size, pivot under the base, front toward the pivot's LookVector): TrashCan 135586002829822,
-- Hydrant 11452670349, ParkingMeter 108526530258653, BusStop 12408068940, Bollard (City Bollard 1 of 115942669533764),
-- BikeRack 16963566733, Vending 9554118875. The first set (AD Supply plain parts) and its flower planters are gone.
-- Along both kerbs of every city road, in the furniture strip 2.2 studs onto the pavement, 45 to 70 studs apart, never
-- within 32 studs of a road's end (the crossings), only where the pavement is clear: an overlap test finds lamps,
-- trees, ATMs, signs, walls (invisible zones are ignored). Vending machines stand against a wall across the pavement,
-- facing the road; bus stops face the road from the kerb.
local ServerStorage = game:GetService("ServerStorage")
local Map = workspace.Map
local T = ServerStorage.AtmosphereProps
local rng = Random.new(1214)

local root = Map:FindFirstChild("Atmosphere") or Instance.new("Folder")
root.Name = "Atmosphere"
root.Parent = Map
local old = root:FindFirstChild("StreetProps")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "StreetProps"
folder.Parent = root

local WEIGHTS = { { "TrashCan", 30 }, { "ParkingMeter", 20 }, { "Hydrant", 17 }, { "BikeRack", 9 }, { "Bollard", 11 }, { "Vending", 9 }, { "BusStop", 4 } }
-- (no flower planters: the developer, 2026-12-11, "remove the flower pots decoration, I don't like that")
local TOTAL = 0
for _, w in WEIGHTS do
	TOTAL += w[2]
end
local function pick(): string
	local r = rng:NextNumber(0, TOTAL)
	for _, w in WEIGHTS do
		r -= w[2]
		if r <= 0 then
			return w[1]
		end
	end
	return "TrashCan"
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { Map.City.FootPaths, Map.City.BaseBricks }
local function pavementAt(p: Vector3, roadTop: number): number?
	local r = workspace:Raycast(Vector3.new(p.X, roadTop + 12, p.Z), Vector3.new(0, -24, 0), groundParams)
	if r and r.Normal.Y > 0.95 and math.abs(r.Position.Y - roadTop) < 3 then
		return r.Position.Y
	end
	return nil
end

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.FilterDescendantsInstances = { Map.City.FootPaths, Map.City.Roads, Map.City.BaseBricks, root, workspace.Ground }
local function clear(cf: CFrame, size: Vector3): boolean
	for _, p in workspace:GetPartBoundsInBox(cf, size, overlap) do
		if p.Transparency < 0.95 or p.CanCollide then
			return false
		end
	end
	return true
end

local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Include
wallParams.FilterDescendantsInstances = { Map.City.Buildings }

local function place(kind: string, cf: CFrame, gy: number)
	local m = T[kind]:Clone()
	m.Name = kind
	local bcf, bsize = m:GetBoundingBox()
	local lift = m:GetPivot().Position.Y - (bcf.Position.Y - bsize.Y / 2)
	m:PivotTo(CFrame.new(cf.Position.X, gy + lift + 0.02, cf.Position.Z) * cf.Rotation)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanTouch = false
			d.CastShadow = math.max(d.Size.X, d.Size.Y, d.Size.Z) >= 4
			d.Locked = true
		end
	end
	m.Parent = folder
end

local FOOT = {}
for _, m in T:GetChildren() do
	local _, s = m:GetBoundingBox()
	FOOT[m.Name] = s
end

local counts = {}
local roads = {}
for _, d in Map.City.Roads:GetChildren() do
	if d:IsA("BasePart") and d.Name == "Road" then
		table.insert(roads, d)
	end
end
for ri, road in roads do
	local s = road.Size
	local alongX = s.X > s.Z
	local length, width = math.max(s.X, s.Z), math.min(s.X, s.Z)
	local axis = if alongX then road.CFrame.RightVector else road.CFrame.LookVector
	local across = if alongX then road.CFrame.LookVector else road.CFrame.RightVector
	axis = Vector3.new(axis.X, 0, axis.Z).Unit
	across = Vector3.new(across.X, 0, across.Z).Unit
	local roadTop = road.Position.Y + road.Size.Y / 2
	for _, side in { -1, 1 } do
		local out = across * side
		local busDone = false
		local t = -length / 2 + 32 + rng:NextNumber(0, 20)
		while t < length / 2 - 32 do
			local kind = pick()
			if kind == "BusStop" and (busDone or length < 300) then
				kind = "TrashCan"
			end
			local foot = FOOT[kind]
			local kerb = road.Position + axis * t + out * (width / 2)
			local spot, look
			if kind == "Vending" then
				-- against the wall across the pavement, facing the road
				local probe = kerb + out * 1 + Vector3.new(0, roadTop - kerb.Y + 3, 0)
				local w = workspace:Raycast(probe, out * 60, wallParams) -- (pavements run wider than 26)
				if w and w.Normal:Dot(-out) > 0.9 then
					spot = w.Position - out * (foot.Z / 2 + 0.25)
					look = -out
				end
			elseif kind == "BusStop" then
				spot = kerb + out * (2 + foot.Z / 2)
				look = -out
			else
				spot = kerb + out * 2.2
				look = -out -- (every template's front is its LookVector; the bike rack's length runs across it)
			end
			if spot then
				local gy = pavementAt(spot, roadTop)
				-- the whole footprint on the pavement
				local alongReach = foot.X / 2
				if gy and pavementAt(spot + axis * alongReach, roadTop) and pavementAt(spot - axis * alongReach, roadTop) then
					local cf = CFrame.lookAt(Vector3.new(spot.X, gy, spot.Z), Vector3.new(spot.X, gy, spot.Z) + look)
					local box = CFrame.new(spot.X, gy + 0.3 + foot.Y / 2, spot.Z) * cf.Rotation
					-- (a vending machine stands against its wall: no margin behind it)
					if clear(box, foot + (if kind == "Vending" then Vector3.new(1, -0.6, -0.4) else Vector3.new(1.5, 0, 1.5))) then
						if kind == "Bollard" then
							for k = -1, 1 do
								local p = spot + axis * (k * 3.2)
								local g = pavementAt(p, roadTop)
								if g then
									place("Bollard", CFrame.lookAt(Vector3.new(p.X, g, p.Z), Vector3.new(p.X, g, p.Z) + look), g)
								end
							end
						else
							place(kind, cf, gy)
						end
						counts[kind] = (counts[kind] or 0) + 1
						if kind == "BusStop" then
							busDone = true
						end
					end
				end
			end
			t += rng:NextNumber(45, 70)
		end
	end
	if ri % 4 == 0 then
		task.wait()
	end
end

local outText = {}
local n = 0
for k, v in counts do
	table.insert(outText, k .. " " .. v)
	n += v
end
table.sort(outText)
return n .. " placed: " .. table.concat(outText, ", ")

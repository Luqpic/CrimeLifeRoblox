-- Map atmosphere: the Creator Store templates (2026-12-11; the developer: "The objects you put around the town, ensure
-- to find from creator store, not create it yourself. Also remove the flower pots decoration"). Run in Edit after
-- inserting the models into ServerStorage.AtmosphereStaging (ids below); re-runnable from a fresh staging insert.
-- Each model: every script, sound and camera removed; the pivot under the middle of its base, its front toward the
-- pivot's LookVector (YAW turns a model whose front was elsewhere); scaled to a real size (HEIGHT, or LENGTH for the
-- pigeons: 1 m is about 3 studs beside a 5.5-stud avatar); anchored, touching nothing, small parts without shadow.
-- The vending machine came with its body mesh twice in the same place (a z-fight): one is dropped.
-- The puddle is flattened, dark and a little reflective.
--   TrashCan 135586002829822 (MechadkMinerZ16), Hydrant 11452670349 (bayern10), ParkingMeter = the single-head
--   "SM_Prop_ParkingMeter_01" of 14047517631 (lowqualityqwerty; cube3D's 108526530258653 was dropped: its meter is
--   drawn by generator scripts, and stripped it left an empty red frame), BusStop 12408068940 (asurzin), Bollard = "City Bollard 1" of 115942669533764 (sirnolag), BikeRack
--   16963566733 (EnvirobIox), Vending 9554118875 (yhealle8), Puddle 14871452506 (Ruvyzat_4N4),
--   PigeonStand 130289378938249 (kyloren1134), PigeonFly 137833851387818 (Karimos2111).
local ServerStorage = game:GetService("ServerStorage")
local staging = ServerStorage.AtmosphereStaging

local SPEC = {
	TrashCan = { height = 3.3 },
	Hydrant = { height = 2.7 },
	ParkingMeter = { height = 4.4 },
	BusStop = { height = 8, yaw = 90 }, -- (its open side faced -X)
	BikeRack = { height = 3 },
	Vending = { height = 5.8, yaw = 90 }, -- (its glass faced -X)
	Bollard = { height = 3.2 },
	Puddle = { length = 6 },
	PigeonStand = { length = 1.1, yaw = 90 }, -- (its head faced -X)
	PigeonFly = { length = 2.1 },
}

-- the bollard and the parking meter are MeshParts of packs: wrap each in a model
if not staging:FindFirstChild("ParkingMeter") or staging.ParkingMeter:FindFirstChild("DSL", true) then
	local old = staging:FindFirstChild("ParkingMeter")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "ParkingMeter"
	local mesh = staging.MeterPack["Meshes/PolygonCity_Props_SM_Prop_ParkingMeter_01"]:Clone()
	mesh.Parent = m
	m.WorldPivot = mesh.CFrame
	m.Parent = staging
end
if not staging:FindFirstChild("Bollard") then
	local m = Instance.new("Model")
	m.Name = "Bollard"
	staging.BollardPack["City Bollard 1"]:Clone().Parent = m
	m.Parent = staging
end
-- the vending machine's doubled body
local bodies = {}
for _, d in staging.Vending:GetDescendants() do
	if d:IsA("MeshPart") and d.Name == "Vending Machine" then
		table.insert(bodies, d)
	end
end
for i = 2, #bodies do
	bodies[i]:Destroy()
end

local out = staging.Parent:FindFirstChild("AtmosphereProps") or Instance.new("Folder")
out.Name = "AtmosphereProps"
out:ClearAllChildren()
out.Parent = ServerStorage

local report = {}
for name, spec in SPEC do
	local m = staging[name]:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("Camera") or d:IsA("AnimationController") then
			d:Destroy()
		end
	end
	-- turn the pivot so the front is its LookVector, then measure in that frame
	local pivot = m:GetPivot() * CFrame.Angles(0, math.rad(spec.yaw or 0), 0)
	m.WorldPivot = pivot
	local cf, size = m:GetBoundingBox()
	local scale = if spec.height then spec.height / size.Y else spec.length / math.max(size.X, size.Z)
	m:ScaleTo(m:GetScale() * scale)
	cf, size = m:GetBoundingBox()
	local base = cf.Position - Vector3.new(0, size.Y / 2, 0)
	m.WorldPivot = CFrame.new(base) * m:GetPivot().Rotation
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanTouch = false
			d.CastShadow = math.max(d.Size.X, d.Size.Y, d.Size.Z) >= 4
			d.Locked = true
		end
	end
	if name == "Puddle" then
		local p = m:FindFirstChildWhichIsA("BasePart", true) :: BasePart
		p.Size = Vector3.new(p.Size.X, 0.04, p.Size.Z)
		p.Material = Enum.Material.SmoothPlastic -- (Glass read as a raised blue blob)
		p.Color = Color3.fromRGB(28, 30, 34)
		p.Transparency = 0
		p.Reflectance = 0.18 -- (mirrors the sky a little, like wet asphalt)
		p.CanCollide = false
		p.CanQuery = false
		m.WorldPivot = CFrame.new(p.Position - Vector3.new(0, 0.02, 0)) * m:GetPivot().Rotation
	end
	if name == "PigeonStand" or name == "PigeonFly" then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanQuery = false
			end
		end
	end
	m.Name = name
	-- put the pivot's rotation back to identity so clones placed with PivotTo face the asked way
	local piv = m:GetPivot()
	m:PivotTo(CFrame.new(piv.Position))
	m.Parent = out
	local _, s = m:GetBoundingBox()
	table.insert(report, string.format("%s %.1fx%.1fx%.1f", name, s.X, s.Y, s.Z))
end
table.sort(report)
return table.concat(report, ", ")

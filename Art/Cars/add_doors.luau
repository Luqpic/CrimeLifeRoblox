-- Front doors into the installed car rigs (2026-12-19; developer: "Add aniamtion to open doors and get in and get out
-- from teh vehicles", picker "Cut real front doors that swing"). Run in Edit (execute_luau) with the door versions of
-- the Sculta cars in workspace as Import<BlendName> (Art/Cars/Sculta/to_fbx.py cuts DoorL / DoorR and their windows,
-- Export/SC_<Key>.fbx, uploaded by upload_cars.py) and SPEC (below, from Export/cars.json: front, seats D and P1,
-- hinges). Changes only what the doors need, so nothing else on the rigs is rebuilt: the Body and the Glass are swapped
-- for the cut ones (same weld to the Chassis), and each side gets Door<side> (the body's texture, so paint reaches it)
-- on a Motor6D DoorHinge<side> from the Body at the door's front edge, with its window DoorGlass<side> welded on.
-- Closed at rest; VehicleClient swings them by the car's attributes DoorL / DoorR.
local Vehicles = game:GetService("ReplicatedStorage"):WaitForChild("Vehicles")
local HttpService = game:GetService("HttpService")
local SPEC = HttpService:JSONDecode([[__SPEC__]])
local KEY = {
	Hatchback = "Hatch", SUV = "Wagon", Sedan = "Cruiser", Taxi = "Cab", Van = "CrewVan", Muscle = "Mobster",
	Pickup = "Pickup", Coupe = "Coupe", Supercar = "Supercar", BoxTruck = "BoxTruck",
	PoliceCruiser = "PoliceCruiser", PoliceSUV = "PoliceSUV", SWAT = "SWAT", Ambulance = "Ambulance", Limo = "Limo",
	Offroad = "Offroad", TowTruck = "TowTruck", Armored = "Armored", PoliceUnmarked = "PoliceUnmarked", Luxury = "Luxury",
}
local GLASS_TRANSPARENCY = 0.6

local function conv(b): Vector3 -- Blender studs (x right, y front, z up) -> the rig's frame (front -Z)
	return Vector3.new(b[1], b[3], -b[2])
end

local function weldTo(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end

local function glassy(g: BasePart, like: BasePart?)
	g.Anchored, g.CanCollide, g.CanTouch, g.CanQuery, g.Massless = false, false, false, false, true
	g.Material = Enum.Material.Glass
	g.Color = if like then like.Color else Color3.fromRGB(150, 185, 205)
	g.Transparency = if like then like.Transparency else GLASS_TRANSPARENCY
	g.Reflectance = 0.05
	g.CastShadow = false
	g.RenderFidelity = Enum.RenderFidelity.Precise
end

local report = {}
for blendName, s in SPEC do
	local car = Vehicles.Cars:FindFirstChild(KEY[blendName])
	local imp = workspace:FindFirstChild("Import" .. blendName)
	if not (car and imp and s.hinges) then
		table.insert(report, blendName .. ": skipped (rig " .. tostring(car ~= nil) .. ", import " .. tostring(imp ~= nil) .. ")")
		continue
	end
	for _, d in imp:GetChildren() do
		d.Name = (d.Name:gsub("%.%d+$", ""))
	end
	local fi, di = imp.M_Front.Position, imp.M_Seat_D.Position
	local fc, dc = conv(s.front), conv(s.seats.D)
	local vi, vc = (di - fi) * Vector3.new(1, 0, 1), (dc - fc) * Vector3.new(1, 0, 1)
	local yaw = math.atan2(vi.X, vi.Z) - math.atan2(vc.X, vc.Z)
	local T = CFrame.new(fc) * CFrame.Angles(0, -yaw, 0) * CFrame.new(-fi)
	local miss = ((T * imp.M_Seat_P1.Position) - conv(s.seats.P1)).Magnitude
	assert(miss < 0.05, blendName .. ": markers do not fit (" .. miss .. ")")
	-- the rig's frame in the world: rig_cars built the Chassis at (0, mid, 0), unturned; a rig moved since is moved back
	-- by the same offset (its Chassis' X, Z and turn)
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local frame = CFrame.new(chassis.Position.X, 0, chassis.Position.Z) * chassis.CFrame.Rotation
	local oldBody, oldGlass = car:FindFirstChild("Body") :: MeshPart, car:FindFirstChild("Glass") :: MeshPart
	local body = imp.Body:Clone()
	body.CFrame = frame * T * imp.Body.CFrame
	body.Anchored, body.CanCollide, body.CanTouch, body.CanQuery, body.Massless = false, false, false, true, true
	body.TextureID = oldBody.TextureID
	body.RenderFidelity = Enum.RenderFidelity.Precise
	for k, v in oldBody:GetAttributes() do
		body:SetAttribute(k, v)
	end
	for _, c in oldBody:GetChildren() do -- (decals, attachments others hung on the body)
		if not c:IsA("WeldConstraint") then
			c.Parent = body
		end
	end
	body.Parent = car
	weldTo(chassis, body)
	oldBody:Destroy()
	local glass = imp.Glass:Clone()
	glass.CFrame = frame * T * imp.Glass.CFrame
	glassy(glass, oldGlass)
	glass.Parent = car
	weldTo(chassis, glass)
	if oldGlass then
		oldGlass:Destroy()
	end
	local sides = {}
	for _, side in { "L", "R", "RearL", "RearR" } do -- (the rear doors: 2026-12-21 night, picker "Cut rear doors too")
		local d = imp:FindFirstChild("Door" .. side) :: MeshPart?
		local h = s.hinges[side]
		if not (d and h) then
			continue
		end
		local old = car:FindFirstChild("Door" .. side)
		if old then
			old:Destroy()
		end
		local door = d:Clone()
		door.CFrame = frame * T * d.CFrame
		door.Anchored, door.CanCollide, door.CanTouch, door.CanQuery, door.Massless = false, false, false, true, true
		door.TextureID = body.TextureID
		door.RenderFidelity = Enum.RenderFidelity.Precise
		door.Parent = car
		local at = frame * CFrame.new(conv(h))
		local motor = Instance.new("Motor6D")
		motor.Name = "DoorHinge" .. side
		motor.Part0, motor.Part1 = body, door
		motor.C0 = body.CFrame:ToObjectSpace(at)
		motor.C1 = door.CFrame:ToObjectSpace(at)
		motor.Parent = door
		local dg = imp:FindFirstChild("DoorGlass" .. side) :: MeshPart?
		if dg then
			local g = dg:Clone()
			g.Name = "DoorGlass" .. side
			g.CFrame = frame * T * dg.CFrame
			glassy(g, glass)
			g.Parent = door
			weldTo(door, g)
		end
		table.insert(sides, side)
	end
	car:SetAttribute("Doors", table.concat(sides, ",")) -- ("L,R" or "L,R,RearL,RearR")
	table.insert(report, string.format("%s -> %s doors %s", blendName, car.Name, table.concat(sides, "")))
end
for _, m in workspace:GetChildren() do
	if m:IsA("Model") and m.Name:match("^Import") then
		m:Destroy()
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("CrimeLife: car doors")
return table.concat(report, "\n")

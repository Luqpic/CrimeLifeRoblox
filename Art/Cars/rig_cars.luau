-- The Studio rig builder for the Blender cars (2026-12-10; Art/Cars/build_cars.py). Run in Edit (execute_luau,
-- loadstring) with the imported models in workspace as Import<Key> and ImportRims, Export/cars.json and ids.json
-- served at BASE. Builds every rig into ServerStorage.NewCars to the Chassis contract (Vehicles.Chassis), checks each,
-- then swaps them into ReplicatedStorage.Vehicles.Cars (old rigs removed) with the rim pack as Vehicles.Rims.
-- Returns a report. Keys: the six old garage keys keep their names, so saved cars stay owned.
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")
local Vehicles = game:GetService("ReplicatedStorage"):WaitForChild("Vehicles")

local BASE = "http://127.0.0.1:8767/"
local spec = HttpService:JSONDecode(HttpService:GetAsync(BASE .. "cars.json", true))
-- only.json (optional): the Blender names to rebuild, the other rigs left as they are
local gotOnly, onlyRaw = pcall(function()
	return HttpService:GetAsync(BASE .. "only.json", true)
end)
local only: { string }? = if gotOnly then HttpService:JSONDecode(onlyRaw) else nil
local ids = HttpService:JSONDecode(HttpService:GetAsync(BASE .. "ids.json", true))

local KEY = {
	Hatchback = "Hatch", SUV = "Wagon", Sedan = "Cruiser", Taxi = "Cab", Van = "CrewVan", Muscle = "Mobster",
	Pickup = "Pickup", Coupe = "Coupe", Supercar = "Supercar", BoxTruck = "BoxTruck",
	PoliceCruiser = "PoliceCruiser", PoliceSUV = "PoliceSUV", SWAT = "SWAT",
	-- the blueprint folder's six new ones (2026-12-10; picker: garage + traffic, the unmarked car in the police pool)
	Ambulance = "Ambulance", Limo = "Limo", Offroad = "Offroad", TowTruck = "TowTruck", Armored = "Armored",
	PoliceUnmarked = "PoliceUnmarked",
	Luxury = "Luxury", -- the design review's luxury sedan (2026-12-11)
}
-- TopSpeed, Torque, Grip, SteerAngle, DriveSplit (the garage cars' are overwritten by Catalog.tune when they spawn)
local TUNE = {
	Hatch = { 78, 42, 1.35, 34, 0.6 }, Wagon = { 84, 40, 1.35, 31, 0.5 }, Pickup = { 82, 40, 1.4, 30, 0.4 },
	Cruiser = { 92, 44, 1.3, 30, 0.3 }, BoxTruck = { 70, 32, 1.5, 26, 0.3 }, Cab = { 94, 46, 1.35, 31, 0.3 },
	CrewVan = { 86, 38, 1.45, 28, 0.3 }, Coupe = { 108, 54, 1.45, 33, 0.2 }, Mobster = { 104, 50, 1.4, 32, 0.15 },
	Supercar = { 124, 62, 1.55, 34, 0.35 }, PoliceCruiser = { 100, 50, 1.4, 32, 0.3 },
	PoliceSUV = { 96, 48, 1.45, 30, 0.45 }, SWAT = { 82, 38, 1.6, 27, 0.5 },
	Ambulance = { 86, 40, 1.45, 28, 0.3 }, Limo = { 94, 44, 1.35, 26, 0.3 }, Offroad = { 88, 46, 1.6, 33, 0.5 },
	TowTruck = { 76, 36, 1.5, 26, 0.3 }, Armored = { 74, 34, 1.6, 25, 0.4 }, PoliceUnmarked = { 102, 50, 1.4, 32, 0.3 },
	Luxury = { 100, 46, 1.4, 30, 0.3 },
}
-- tougher bodies' health (CarHealth reads BaseHealth; the rest have Catalog.CAR_HEALTH, 100)
local HEALTH = { Armored = 250, SWAT = 200 }
-- the steering wheel's height over the driver's seat part (gen_car.py: dash z1 - seat + 0.5)
local STEER_UP = { Cruiser = 2.3, Hatch = 2.35, Wagon = 2.5, Cab = 2.25, CrewVan = 2.45, Mobster = 2.2, Pickup = 2.45,
	Coupe = 2.1, Supercar = 1.95, PoliceCruiser = 2.2, PoliceSUV = 2.6, SWAT = 2.6, BoxTruck = 2.0, Ambulance = 2.5,
	Limo = 2.2, Offroad = 2.3, TowTruck = 2.5, Armored = 2.6, PoliceUnmarked = 2.4, Luxury = 2.4 }
local STIFFNESS, REST = 2.2, 1.6
local GLASS_TRANSPARENCY = 0.6 -- (developer: "The windows have low opacity so we can see players and crew members inside")

local donor = Vehicles.Cars:FindFirstChild("Cruiser")
local DONOR = Instance.new("Folder")
assert(donor and donor:FindFirstChild("Chassis"), "the old Cruiser rig is the property donor")
for _, n in { "Ballast", "DriveSeat", "Passenger1", "Underglow" } do
	donor:FindFirstChild(n):Clone().Parent = DONOR
end
local donorChassis = donor.Chassis
local donorAttrs = donor:GetAttributes()

local function conv(b): Vector3 -- Blender studs (x right, y front, z up) -> the rig's frame (front -Z)
	return Vector3.new(b[1], b[3], -b[2])
end

local function bare(p: BasePart)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, false, true
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end

-- the rim pack, each style scaled by its own outer radius (a partial rebuild without ImportRims uses the installed one)
local rimsIn = workspace:FindFirstChild("ImportRims")
local rims = if rimsIn then Instance.new("Folder") else Vehicles:WaitForChild("Rims")
rims.Name = "Rims"
for _, p in if rimsIn then rimsIn:GetChildren() else {} do
	if p:IsA("MeshPart") then
		local r = p:Clone()
		bare(r)
		r.CFrame = CFrame.new()
		r.TextureID = "rbxassetid://" .. ids["Image/Factory_Sedan"]
		r:SetAttribute("Radius", r.Size.Y / 2)
		r.RenderFidelity = Enum.RenderFidelity.Precise -- (see the body's note)
		r.Parent = rims
	end
end

local report = {}
local built = Instance.new("Folder")
built.Name = "NewCars"

for blendName, s in spec do
	if only and not table.find(only, blendName) then
		continue
	end
	local key = KEY[blendName]
	local imp = workspace:FindFirstChild("Import" .. blendName)
	assert(imp, "missing Import" .. blendName)
	for _, d in imp:GetDescendants() do
		if d:IsA("PackageLink") then
			d:Destroy()
		end
	end
	for _, d in imp:GetChildren() do -- (a batch export from one Blender session names parts Body.008, M_Front.008)
		d.Name = (d.Name:gsub("%.%d+$", ""))
	end
	-- import -> the rig's frame, from two markers; a third proves there is no mirror
	local fi, di = imp.M_Front.Position, imp.M_Seat_D.Position
	local fc, dc = conv(s.front), conv(s.seats.D)
	local vi, vc = (di - fi) * Vector3.new(1, 0, 1), (dc - fc) * Vector3.new(1, 0, 1)
	local yaw = math.atan2(vi.X, vi.Z) - math.atan2(vc.X, vc.Z)
	local T = CFrame.new(fc) * CFrame.Angles(0, -yaw, 0) * CFrame.new(-fi)
	local miss = ((T * imp.M_Seat_P1.Position) - conv(s.seats.P1)).Magnitude
	assert(miss < 0.05, blendName .. ": markers do not fit (" .. miss .. ")")

	local car = Instance.new("Model")
	car.Name = key
	for k, v in donorAttrs do
		car:SetAttribute(k, v)
	end
	local t = TUNE[key]
	car:SetAttribute("TopSpeed", t[1])
	car:SetAttribute("Torque", t[2])
	car:SetAttribute("Grip", t[3])
	car:SetAttribute("SteerAngle", t[4])
	car:SetAttribute("DriveSplit", t[5])
	car:SetAttribute("Stiffness", STIFFNESS)
	car:SetAttribute("RestLength", REST)
	car:SetAttribute("WheelRadius", s.R)
	car:SetAttribute("BaseHealth", HEALTH[key])
	-- each car's own factory palette, else the police one (black body, white doors) for the marked police cars
	local factory = "rbxassetid://" .. (ids["Image/Factory_" .. blendName] or ids["Image/Factory_" .. (if s.police then "Police" else "Sedan")])
	car:SetAttribute("FactoryTexture", factory)
	car:SetAttribute("RimStyle", s.stock)
	if s.police then
		car:SetAttribute("Police", true)
	end

	-- the collider: the root, a box from just above the ground line to the waist
	local bottom = math.max(s.gc + 0.3, s.R * 0.85)
	local top = s.belt
	local chassis = donorChassis:Clone()
	for _, c in chassis:GetChildren() do
		if not (c.Name == "Root" or c:IsA("VectorForce") or c:IsA("Torque")) then
			c:Destroy()
		end
	end
	chassis.Size = Vector3.new(s.W * 0.88, top - bottom, s.L * 0.92)
	chassis.CFrame = CFrame.new(0, (top + bottom) / 2, 0)
	chassis.Parent = car
	car.PrimaryPart = chassis
	local function here(v: Vector3): Vector3
		return chassis.CFrame:PointToObjectSpace(v)
	end

	local body = imp.Body:Clone()
	body.CFrame = T * imp.Body.CFrame
	body.Anchored, body.CanCollide, body.CanTouch, body.CanQuery, body.Massless = false, false, false, true, true
	body.TextureID = factory
	-- Precise: Roblox's automatic LOD decimates these hollow shells into loose bits (a garage thumbnail, a far car
	-- showed only its wheels; 2026-12-10)
	body.RenderFidelity = Enum.RenderFidelity.Precise
	body.Parent = car
	weld(chassis, body)

	local glass = imp.Glass:Clone()
	glass.CFrame = T * imp.Glass.CFrame
	bare(glass)
	glass.Material = Enum.Material.Glass
	glass.Color = Color3.fromRGB(150, 185, 205)
	glass.Transparency = GLASS_TRANSPARENCY
	glass.Reflectance = 0.05
	glass.CastShadow = false
	glass.RenderFidelity = Enum.RenderFidelity.Precise
	glass.Parent = car
	weld(chassis, glass)

	-- the front doors (2026-12-19, to_fbx.py cut_doors; the same as add_doors.luau did to the installed rigs): Door<side>
	-- on a Motor6D DoorHinge<side> from the Body at s.hinges[side], its window welded on; VehicleClient swings them
	local sides = {}
	for _, side in { "L", "R", "RearL", "RearR" } do -- (the rear doors: 2026-12-21 night, picker "Cut rear doors too")
		local d = imp:FindFirstChild("Door" .. side) :: MeshPart?
		local h = s.hinges and s.hinges[side]
		if d and h then
			local door = d:Clone()
			door.CFrame = T * d.CFrame
			door.Anchored, door.CanCollide, door.CanTouch, door.CanQuery, door.Massless = false, false, false, true, true
			door.TextureID = factory
			door.RenderFidelity = Enum.RenderFidelity.Precise
			door.Parent = car
			local at = CFrame.new(conv(h))
			local motor = Instance.new("Motor6D")
			motor.Name = "DoorHinge" .. side
			motor.Part0, motor.Part1 = body, door
			motor.C0 = body.CFrame:ToObjectSpace(at)
			motor.C1 = door.CFrame:ToObjectSpace(at)
			motor.Parent = door
			local dg = imp:FindFirstChild("DoorGlass" .. side) :: MeshPart?
			if dg then
				local g = dg:Clone()
				g.CFrame = T * dg.CFrame
				bare(g)
				g.Material, g.Color, g.Transparency = glass.Material, glass.Color, glass.Transparency
				g.Reflectance, g.CastShadow, g.RenderFidelity = 0.05, false, Enum.RenderFidelity.Precise
				g.Parent = door
				weld(door, g)
			end
			table.insert(sides, side)
		end
	end
	car:SetAttribute("Doors", table.concat(sides, ",")) -- ("L,R" or "L,R,RearL,RearR")

	-- the lamp lenses (2026-12-10, the Sculta cars): one clear part over every lamp. SmoothPlastic, mostly see-through:
	-- Glass material refracts and reads as white plastic over a lamp
	local lens = imp:FindFirstChild("Lens") :: MeshPart?
	if lens then
		local l = lens:Clone()
		l.CFrame = T * lens.CFrame
		bare(l)
		l.Material = Enum.Material.SmoothPlastic
		l.Color = Color3.fromRGB(235, 242, 248)
		l.Transparency = 0.9 -- (0.62 and 0.82 washed the dark housing out to tan in daylight)
		l.CastShadow = false
		l.RenderFidelity = Enum.RenderFidelity.Precise
		l.Parent = car
		weld(chassis, l)
	end
	-- the low-poly lamps (2026-12-11, the design review: "lights as big flat emissive shapes"): glowing panels
	for name, colour in { LampHead = Color3.fromRGB(255, 244, 214), LampTail = Color3.fromRGB(210, 28, 32) } do
		local lamp = imp:FindFirstChild(name) :: MeshPart?
		if lamp then
			local l = lamp:Clone()
			l.CFrame = T * lamp.CFrame
			bare(l)
			l.Material = Enum.Material.Neon
			l.Color = colour
			l.CastShadow = false
			l.Parent = car
			weld(chassis, l)
		end
	end
	-- a car that carries its own wheel (the Sculta cars, 2026-12-10): it joins the rim pack as Stock_<name>, the car's
	-- stock style (CarLook.setRims and the garage's RIMS tab find it there; it is not one of Catalog.RIMS)
	local own = imp:FindFirstChild("Wheel") :: MeshPart?
	if own and string.sub(s.stock, 1, 6) == "Stock_" then
		local old = rims:FindFirstChild(s.stock)
		if old then
			old:Destroy()
		end
		local r = own:Clone()
		bare(r)
		r.Name = s.stock
		r.CFrame = CFrame.new()
		r.TextureID = factory
		r.RenderFidelity = Enum.RenderFidelity.Precise
		r:SetAttribute("Radius", r.Size.Y / 2)
		-- which way its rim faces at the identity (the source's faces -X): an import turns some meshes in their
		-- vertices and some in the part's CFrame (2026-12-10: the Sculta wheel came in facing inward)
		local n = (CFrame.Angles(0, -yaw, 0) * own.CFrame.Rotation):Inverse() * Vector3.new(-1, 0, 0)
		r:SetAttribute("RimFaces", if n.X >= 0 then 1 else -1)
		r.Parent = rims
	end
	-- wheels: the stock style, four corners; the rim faces +X as imported, so the left ones turn half round
	local proto = rims:FindFirstChild(s.stock) :: MeshPart
	local rimFaces = proto:GetAttribute("RimFaces") or 1 -- (the rim pack's face +X)
	local scale = s.R / proto:GetAttribute("Radius")
	local mountLift = REST - 1 / STIFFNESS
	for corner, w in s.wheels do
		local at = here(conv(w))
		local side = if at.X < 0 then -1 else 1
		local offset = if side * rimFaces < 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
		local a = Instance.new("Attachment")
		a.Name = corner
		a.Position = at + Vector3.new(0, mountLift, 0)
		a:SetAttribute("Front", corner:sub(1, 1) == "F")
		a:SetAttribute("Side", side)
		a.Parent = chassis
		local wheel = proto:Clone()
		wheel.Name = corner .. "_Wheel"
		wheel.Size = proto.Size * scale
		wheel.TextureID = factory
		wheel:SetAttribute("RimStyle", s.stock)
		wheel:SetAttribute("Radius", nil)
		local motor = Instance.new("Motor6D")
		motor.Name = corner .. "_Tyre"
		motor.C0 = CFrame.new(at) * offset
		motor:SetAttribute("Offset", offset)
		wheel.CFrame = chassis.CFrame * motor.C0
		wheel.Parent = car
		motor.Part0, motor.Part1 = chassis, wheel
		motor.Parent = chassis
		local ballast = DONOR.Ballast:Clone()
		ballast.CFrame = chassis.CFrame * CFrame.new(at + Vector3.new(0, mountLift / 2, 0))
		ballast:ClearAllChildren()
		ballast.Parent = car
		weld(chassis, ballast)
	end

	-- seats at the cushions (the seat's top on the cushion's top)
	local names = { D = "DriveSeat", P1 = "Passenger1", P2 = "Passenger2", P3 = "Passenger3" }
	for m, b in s.seats do
		local seat = (if m == "D" then DONOR.DriveSeat else DONOR.Passenger1):Clone()
		seat:ClearAllChildren()
		seat.Name = names[m]
		seat.CFrame = CFrame.new(conv(b) - Vector3.new(0, 0.275, 0))
		seat.Parent = car
		weld(chassis, seat)
	end
	-- (2026-12-11) the steering wheel's grips for the driver's hands (Chassis:poseSteering, VehicleService's steering IK):
	-- the body's own wheel sits 1.55 ahead of the driver's seat, STEER_UP[key] (= gen_car.py's dash z1 - seat + 0.5) above
	-- the seat part's centre, its column tilted 28 degrees toward the driver
	local driveSeat = car:FindFirstChild("DriveSeat")
	if driveSeat and STEER_UP[key] then
		local hub = chassis.CFrame:PointToObjectSpace(driveSeat.Position) + Vector3.new(0, STEER_UP[key], -1.55)
		chassis:SetAttribute("SteerHub", hub)
		chassis:SetAttribute("SteerAxis", Vector3.new(0, -math.sin(math.rad(28)), math.cos(math.rad(28))))
		chassis:SetAttribute("SteerRim", 0.62)
		for _, side in { "Left", "Right" } do
			local sign = if side == "Left" then -1 else 1
			local grip = Instance.new("Attachment")
			grip.Name = side .. "Grip"
			grip.Position = hub + Vector3.new(sign * 0.58, 0.2, 0.1)
			grip.Parent = chassis
			local pole = Instance.new("Attachment")
			pole.Name = side .. "Pole" -- (the elbow's way: out, down and back)
			pole.Position = hub + Vector3.new(sign * 1.4, -1.4, 1.2)
			pole.Parent = chassis
		end
	end

	local glow = DONOR.Underglow:Clone()
	for _, c in glow:GetChildren() do
		if not c:IsA("Light") then
			c:Destroy()
		end
	end
	glow.Size = Vector3.new(s.W * 0.7, 0.12, s.L * 0.72)
	glow.CFrame = CFrame.new(0, math.max(s.gc - 0.15, 0.35), 0)
	glow.Parent = car
	weld(chassis, glow)

	if s.police and imp:FindFirstChild("LightRed") then -- the light bar VehicleFX flashes (LightBar.Red / .Blue)
		local bar = Instance.new("Model")
		bar.Name = "LightBar"
		for from, name in { LightRed = "Red", LightBlue = "Blue" } do
			local lens = imp[from]:Clone()
			lens.Name = name
			lens.CFrame = T * imp[from].CFrame
			bare(lens)
			lens.Material = Enum.Material.Neon
			lens.Color = if name == "Red" then Color3.fromRGB(255, 40, 40) else Color3.fromRGB(40, 90, 255)
			lens.Transparency = 0.6
			lens.CastShadow = false
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Enabled = lens.Color, 14, 3, false
			light.Parent = lens
			lens.Parent = bar
			weld(chassis, lens)
		end
		bar.Parent = car
	end

	-- checks: the parts the Chassis and the garage read, the wheels on the ground line, the size
	local _, size = car:GetBoundingBox()
	local low = math.huge
	for _, c in { "FL", "FR", "RL", "RR" } do
		local w = car:FindFirstChild(c .. "_Wheel") :: BasePart
		low = math.min(low, w.Position.Y - s.R)
	end
	assert(math.abs(low) < 0.05, blendName .. ": wheels off the ground line " .. low)
	table.insert(report, string.format("%s -> %s  %.1f x %.1f x %.1f  seats %d  wheel %s r %.2f%s", blendName, key, size.X,
		size.Y, size.Z, #(function() local n = {} for _ in s.seats do table.insert(n, 1) end return n end)(), s.stock, s.R,
		if s.police then "  police" else ""))
	car.Parent = built
end

-- swap: the old rigs out, the new in (transactional: everything above built and checked first)
for _, old in Vehicles.Cars:GetChildren() do
	if not only or built:FindFirstChild(old.Name) then
		old:Destroy()
	end
end
for _, car in built:GetChildren() do
	car.Parent = Vehicles.Cars
end
if rimsIn then
	local oldRims = Vehicles:FindFirstChild("Rims")
	if oldRims then
		oldRims:Destroy()
	end
	rims.Parent = Vehicles
end
for _, m in workspace:GetChildren() do
	if m:IsA("Model") and m.Name:match("^Import") then
		m:Destroy()
	end
end
DONOR:Destroy()
built:Destroy()
game:GetService("ChangeHistoryService"):SetWaypoint("CrimeLife: Blender cars rigged")
return table.concat(report, "\n")

--!strict
-- Where a car may spawn (2026-12-01; developer: "put your cursor anywhere in the viewport, if it's green it can spawn,
-- if it's red, something is blocking them from spawning"; picked "Near you, one car": within about 150 studs, never
-- inside a building or on another car). The same check runs on the client (the green or red ghost) and on the
-- server (the real spawn), so the colour never lies.
local Players = game:GetService("Players")

local Catalog = require(script.Parent:WaitForChild("Catalog"))
local CarLook = require(script.Parent:WaitForChild("CarLook"))

local Placement = {}

local ROOF_CHECK = 60 -- studs up: something solid above means indoors
local LIFT = 0.4 -- the box starts this far above the ground, so the ground itself never counts
-- 2026-12-03 (developer: "When I am beside a road and there's ground beside me ... it won't let me spawn a car"): a kerb,
-- footpath or step no higher than this is driven over, not in the way; the car is set on the highest one under it
local STEP = 1.5

-- Characters, cars and anything passed in `extra` (the ghost) are not ground and never block for this check's ray;
-- cars and characters DO block the box (a car can't spawn on a car or a player).
local function ignoreList(extra: { Instance }?): { Instance }
	local list: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	local cars = workspace:FindFirstChild("PlayerCars")
	if cars then
		table.insert(list, cars)
	end
	for _, e in extra or {} do
		table.insert(list, e)
	end
	return list
end

-- The top of a part's world box.
local function topOf(p: BasePart): number
	local cf, s = p.CFrame, p.Size
	return cf.Y + (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
end

-- `at`: the point under the cursor; `yaw`: the car's heading (radians, 0 = facing +Z). Returns ok, the car's pivot,
-- the reason when not ok ("Too far", "Too steep", "Indoors", "Blocked", "No ground"), and how far the pivot was lifted
-- onto a kerb (the server lets such a car settle instead of parking it in the air).
function Placement.check(key: string, at: Vector3, yaw: number, from: Vector3, extra: { Instance }?, ownCar: Instance?): (boolean, CFrame?, string?, number)
	local size, pivotOffset = CarLook.footprint(key)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = ignoreList(extra)
	rayParams.RespectCanCollide = true
	local hit = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), rayParams)
	if not hit then
		return false, nil, "No ground", 0
	end
	local ground = hit.Position
	local pivot = CFrame.new(ground) * CFrame.Angles(0, yaw, 0) * pivotOffset
	if (Vector3.new(ground.X, 0, ground.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude > Catalog.SPAWN_RANGE then
		return false, pivot, "Too far", 0
	end
	if hit.Normal.Y < Catalog.MIN_UP then
		return false, pivot, "Too steep", 0
	end
	local roof = workspace:Raycast(ground + Vector3.new(0, 2, 0), Vector3.new(0, ROOF_CHECK, 0), rayParams)
	if roof then
		return false, pivot, "Indoors", 0
	end
	local boxParams = OverlapParams.new()
	boxParams.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = { hit.Instance }
	for _, e in extra or {} do
		table.insert(skip, e)
	end
	if ownCar then
		table.insert(skip, ownCar) -- it goes when the new one comes
	end
	boxParams.FilterDescendantsInstances = skip
	boxParams.RespectCanCollide = true
	local box = CFrame.new(ground) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, size.Y / 2 + LIFT, 0)
	local inBox = workspace:GetPartBoundsInBox(box, size * Vector3.new(0.95, 1, 0.95) - Vector3.new(0, LIFT, 0), boxParams)
	local lift = 0
	for _, p in inBox do
		local rise = if p:IsA("Terrain") then math.huge else topOf(p) - ground.Y
		if rise > STEP then
			return false, pivot, "Blocked", 0
		end
		lift = math.max(lift, rise)
	end
	return true, pivot + Vector3.new(0, lift, 0), nil, lift
end

-- Parking on the ground (2026-12-09, developer: "Prevent cars from being in the air"). Every place that parks a car
-- (anchors it once it is still, or stops a car the springs flung) goes through `park`: it was anchored where it stood,
-- so a car frozen mid-flight, or still on top of a car or a body that later left, hung in the air (measured: a crashed
-- traffic car anchored 23 studs over a road). Not ground: characters, other cars and unanchored parts.
local REST_DOWN = 150 -- studs below the car's top searched for ground
Placement.AIR = 0.8 -- studs of air under the car's lowest point that count as in the air
Placement.UPRIGHT = 0.7 -- a parked car whose up points lower than this (its UpVector.Y) is set back on its wheels
local restParams = RaycastParams.new()
restParams.FilterType = Enum.RaycastFilterType.Exclude
restParams.RespectCanCollide = true
local function notGround(part: BasePart): Instance?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") or model:FindFirstChild("Chassis") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return if part.Anchored or part:IsA("Terrain") then nil else part
end

-- The ground's height under `car` and the air between it and the car's lowest point, or nil with no ground below.
function Placement.groundGap(car: Model): (number?, number?)
	local cf, size = car:GetBoundingBox()
	local filter: { Instance } = { car }
	local from = Vector3.new(cf.X, cf.Y + size.Y / 2 + 1, cf.Z)
	for _ = 1, 6 do
		restParams.FilterDescendantsInstances = filter
		local hit = workspace:Raycast(from, Vector3.new(0, -REST_DOWN, 0), restParams)
		if not hit then
			return nil, nil
		end
		local other = notGround(hit.Instance :: BasePart)
		if not other then
			return hit.Position.Y, (cf.Y - size.Y / 2) - hit.Position.Y
		end
		table.insert(filter, other)
	end
	return nil, nil
end

-- Sets `car` upright on its own heading with its lowest point on `groundY` (+ `lift`).
function Placement.setDown(car: Model, groundY: number, lift: number?)
	local pivot = car:GetPivot()
	local flat = pivot.LookVector * Vector3.new(1, 0, 1)
	if flat.Magnitude < 0.1 then
		flat = pivot.UpVector * Vector3.new(1, 0, 1) -- nose straight down or up
	end
	flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.zAxis
	local upright = CFrame.lookAt(pivot.Position, pivot.Position + flat)
	car:PivotTo(upright)
	local cf, size = car:GetBoundingBox()
	car:PivotTo(upright + Vector3.new(0, groundY - (cf.Y - size.Y / 2) + (lift or 0), 0))
end

-- Stops `car` and anchors it; in the air, or (2026-12-11) not upright, it is first set down upright on its own heading
-- on the ground under it: a car left on its side or roof was anchored that way for good (its roof on the ground is no
-- air).
function Placement.park(car: Model)
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if not chassis then
		return
	end
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	local groundY, gap = Placement.groundGap(car)
	if groundY and gap and (gap > Placement.AIR or chassis.CFrame.UpVector.Y < Placement.UPRIGHT) then
		Placement.setDown(car, groundY)
	end
	chassis.Anchored = true
end

-- A car's collision group (2026-12-05): CarFast (off with people) while it moves, Car (solid to them) when slow or
-- parked. Never solid round a person inside its box (2026-12-11, developer: "Sometimes when I get run over by a car and
-- I am underneath it, I get stuck"): a car slowing to a stop on someone it had passed through, or a body getting up
-- under a parked car, went solid round them and pinned them. While a living person who does not ride it is in the
-- Chassis box (looked at every INSIDE_EVERY s) it stays CarFast, so they walk out. One rule for CarCrash (server) and
-- VehicleClient (the car its driver's machine simulates).
Placement.FAST_ON, Placement.FAST_OFF = 12, 8 -- studs/s
Placement.INSIDE_EVERY = 0.25
local insideAt: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
local insideWas: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local inside = OverlapParams.new()
inside.FilterType = Enum.RaycastFilterType.Exclude

function Placement.personInside(chassis: BasePart): boolean
	local car = chassis.Parent
	if not car then
		return false
	end
	inside.FilterDescendantsInstances = { car }
	for _, part in workspace:GetPartBoundsInBox(chassis.CFrame, chassis.Size + Vector3.new(0.4, 0.4, 0.4), inside) do
		local model = part:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and not (humanoid.SeatPart and humanoid.SeatPart:IsDescendantOf(car)) then
			return true
		end
	end
	return false
end

function Placement.carGroup(chassis: BasePart, now: number): string
	local speed = chassis.AssemblyLinearVelocity.Magnitude
	local want = if chassis.Anchored or speed < Placement.FAST_OFF then "Car"
		elseif speed > Placement.FAST_ON then "CarFast"
		else chassis.CollisionGroup
	if want ~= "Car" then
		insideWas[chassis] = nil
		return want
	end
	if now - (insideAt[chassis] or -math.huge) >= Placement.INSIDE_EVERY then
		insideAt[chassis] = now
		insideWas[chassis] = Placement.personInside(chassis)
	end
	return if insideWas[chassis] then "CarFast" else "Car"
end

return Placement

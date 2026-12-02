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

return Placement

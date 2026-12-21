--!strict
-- The knockable world objects (tag CarKnock: trees, bushes, street lamps, hydrants, bins, benches; attribute KnockKind
-- tree / bush / prop). Shared by a car hitting one (Vehicles.CarCrash) and a car blowing up next to them
-- (Vehicles.CarHealth, 2026-12-02: "When the car blows up, it also blows up the surroundings").
--   Knockables.down(obj, dir)   collisions off for everyone, attributes KnockAt (server time) and KnockDir; every client
--                               topples it toward dir (a bush bursts) and fades it (CarCrashClient); BACK s later KnockAt
--                               clears, the clients fade it back in and it is solid again. False when already down.
--   Knockables.isDown(obj)
--   Knockables.within(centre, radius) -> { Instance }   tagged objects whose box centre is within radius (flat)
local CollectionService = game:GetService("CollectionService")

local Knockables = {}
Knockables.TAG = "CarKnock"
Knockables.BACK = 60 -- s a knocked object stays down

local down: { [Instance]: { [BasePart]: boolean } } = {}

local function boxOf(x: Instance): (CFrame, Vector3)
	if x:IsA("Model") then
		return x:GetBoundingBox()
	end
	return (x :: BasePart).CFrame, (x :: BasePart).Size
end
Knockables.boxOf = boxOf

function Knockables.isDown(obj: Instance): boolean
	return down[obj] ~= nil
end

function Knockables.down(obj: Instance, dir: Vector3): boolean
	if down[obj] or not obj.Parent then
		return false
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.xAxis
	local was: { [BasePart]: boolean } = {}
	local parts = obj:GetDescendants()
	if obj:IsA("BasePart") then
		table.insert(parts, obj)
	end
	for _, p in parts do
		if p:IsA("BasePart") then
			was[p] = p.CanCollide
			p.CanCollide = false
		end
	end
	down[obj] = was
	obj:SetAttribute("KnockDir", flat)
	obj:SetAttribute("KnockAt", workspace:GetServerTimeNow())
	if string.find(string.lower(obj.Name), "hydrant") then -- (2026-12-21 evening) a knocked hydrant bursts: a water geyser
		task.spawn(function()
			require(game:GetService("ServerScriptService").Vehicles.WorldHazards).hydrant(obj)
		end)
	end
	task.delay(Knockables.BACK, function()
		if not obj.Parent then
			down[obj] = nil
			return
		end
		obj:SetAttribute("KnockAt", nil)
		task.wait(1.2) -- the clients' fade in, then solid again
		for p, c in was do
			if p.Parent then
				p.CanCollide = c
			end
		end
		down[obj] = nil
	end)
	return true
end

-- Tagged objects near a point (flat distance from their box centre, less half their width). Streams nothing: the
-- server holds the whole map.
function Knockables.within(centre: Vector3, radius: number): { Instance }
	local list = {}
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local seen: { [Instance]: boolean } = {}
	for _, part in workspace:GetPartBoundsInRadius(centre, radius, params) do
		local node: Instance? = part
		for _ = 1, 6 do
			if not node or node == workspace then
				break
			end
			if CollectionService:HasTag(node, Knockables.TAG) then
				if not seen[node] then
					seen[node] = true
					table.insert(list, node)
				end
				break
			end
			node = node.Parent
		end
	end
	return list
end

return Knockables

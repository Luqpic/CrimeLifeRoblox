--!strict
local Players = game:GetService("Players")

local Zone = {}
Zone.__index = Zone

-- The default sweep: which players' characters are in this volume. Injected in
-- tests so occupancy logic can be exercised without characters.
--
-- Box math, no engine query (2026-12-02 optimisation pass, developer: "Optimise the game"). Every zone is a block,
-- and an engine overlap query (GetPartsInPart, or GetPartBoundsInBox) visits every wall, floor and prop inside a
-- building-sized volume before an Include filter of characters drops them: measured 0.94 ms per zone per sweep both
-- ways, 3.5 s of the server's script time in a 30 s profile (11 zones at 10 Hz), the largest cost on the server.
-- A character counts when its root is inside the box grown by MARGIN (about half a body: the old test counted any
-- character part touching the volume): players x zones point tests, microseconds.
local MARGIN = Vector3.new(1.5, 3, 1.5)
local function defaultQuery(part: BasePart)
	local cf, half = part.CFrame, part.Size / 2 + MARGIN
	local found = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local p = cf:PointToObjectSpace(root.Position)
			if math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z then
				table.insert(found, player)
			end
		end
	end
	return found
end

function Zone.new(part: BasePart, deps)
	assert(part and part:IsA("BasePart"), "Zone requires a BasePart")
	local role = part:GetAttribute("ZoneRole")
	assert(type(role) == "string", "Zone " .. part:GetFullName() .. " is missing a ZoneRole attribute")
	return setmetatable({
		part = part,
		role = role,
		config = deps.config,
		queryOccupants = deps.queryOccupants or defaultQuery,
	}, Zone)
end

function Zone:GetOccupants()
	return self.queryOccupants(self.part)
end

function Zone:Contains(player): boolean
	return table.find(self:GetOccupants(), player) ~= nil
end

-- Zones are pure sensors: nothing to seal or rearm.
function Zone:Seal() end
function Zone:Rearm() end
function Zone:Destroy() end

return Zone

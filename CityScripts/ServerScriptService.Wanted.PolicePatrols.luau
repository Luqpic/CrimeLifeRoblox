-- Police patrols (2026-11-20, developer: "Polices can patrol randomly in the city, if a police sees a criminal and vice
-- versa, they can get into a gun fight"; picker "6, also chase wanted"). Constants.PATROL_COUNT Police walk the city,
-- each from one walkway point by a building to the next; one that dies is replaced PATROL_RESPAWN seconds later. They are
-- loose officers (PoliceDispatcher.spawnLoose: the gang EnemyAI, Police faction, engaging wanted players), so they fight
-- criminals on sight (EnemyAI faction targets) and shoot wanted players; a wanted player the police believe to be within
-- PATROL_RESPOND studs draws them in like a squad. They share POLICE_CAP: a patrol waits while there is no room.
-- start() is called by WantedRunner.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Wanted.Constants)
local PoliceDispatcher = require(script.Parent.PoliceDispatcher)
local Sight = require(script.Parent.Sight)

local PolicePatrols = {}

-- slot = { ai, leg, legSince, freeAt }: a live officer, or the time its replacement may stand up.
PolicePatrols.slots = {}

local function playerRoots(): { BasePart }
	local roots = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and humanoid.RootPart then
			table.insert(roots, humanoid.RootPart)
		end
	end
	return roots
end

local function seenByAny(position: Vector3, roots: { BasePart }): boolean
	for _, root in roots do
		local head = root.Parent and root.Parent:FindFirstChild("Head")
		if head and Sight.inSight(head.Position, position) then
			return true
		end
	end
	return false
end


local function isLive(ai): boolean
	return ai ~= nil and not ai.destroyed and ai.state ~= "Dead"
end

-- Patrol paths (2026-11-20 night, developer: patrols "walk alongside the random buildings only, no need to make them
-- walk around the open platforms"; picker "Footpaths by buildings"). A leg ends on the walkway beside a building: the
-- ground under it a BaseBrick or footpath plate that is not an open platform. Since 2026-11-21 (developer: "walk more
-- nearer to the colorful side buildings all over the map"; picker "Hug buildings, whole map") that point is between
-- PATROL_WALL_GAP and PATROL_BUILDING_NEAR studs from a building, and patrols stand up anywhere in the city (the
-- footpaths' extent), not round the players, and stay however far the players are. Patrol officers' paths cost
-- PATROL_OPEN_COST a stud on the open platforms (PathfindingModifier "OpenLot", set in Edit on the empty BaseBricks and
-- the plots), so they walk round them.
local walkGround = RaycastParams.new()
walkGround.FilterType = Enum.RaycastFilterType.Include
walkGround.RespectCanCollide = true
local nearBuildings = OverlapParams.new()
nearBuildings.FilterType = Enum.RaycastFilterType.Include
nearBuildings.MaxParts = 1
local walkwaysReady = false
local cityMin, cityMax = Vector3.zero, Vector3.zero -- the footpaths' extent (x, z)

-- Gang areas (2026-11-20 night, developer: patrols fought the gangs players want to fight; picker "Out of sight: 200
-- studs"): no leg ends and no patrol stands up within PATROL_GANG_GAP studs of a gang pad (tag EnemySpawnPoint),
-- and their paths pay PATROL_GANG_COST a stud in the "GangTurf" squares round the pads (set in Edit). A wanted player
-- they answer may still draw them in.
local gangPads: { Vector3 }? = nil
local function nearGang(point: Vector3): boolean
	if not gangPads then
		local pads = {}
		for _, part in game:GetService("CollectionService"):GetTagged("EnemySpawnPoint") do
			if part:IsA("BasePart") then
				table.insert(pads, part.Position)
			end
		end
		gangPads = pads
	end
	for _, pad in gangPads :: { Vector3 } do
		if Vector3.new(point.X - pad.X, 0, point.Z - pad.Z).Magnitude < Constants.PATROL_GANG_GAP then
			return true
		end
	end
	return false
end

-- A walkway point by a building from up to PATROL_LEG_SAMPLES (x, z) samples, or nil. `anyPath` (civilians,
-- 2026-12-03): any footpath or BaseBrick clear of buildings, not only one beside a building.
local function walkway(sample: () -> (number, number), anyPath: boolean?): Vector3?
	if not walkwaysReady then
		local city = Workspace.Map.City
		walkGround.FilterDescendantsInstances = { city.BaseBricks, city.FootPaths }
		nearBuildings.FilterDescendantsInstances = { city.Buildings }
		local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, part in city.FootPaths:GetDescendants() do
			if part:IsA("BasePart") then
				low, high = low:Min(part.Position), high:Max(part.Position)
			end
		end
		cityMin, cityMax = low, high
		walkwaysReady = true
	end
	local gap = Constants.PATROL_WALL_GAP * 2
	for i = 1, Constants.PATROL_LEG_SAMPLES do
		if i % 50 == 0 then
			task.wait()
		end
		local x, z = sample()
		local top = Vector3.new(x, Constants.SAMPLE_TOP_Y, z)
		local hit = Workspace:Raycast(top, Vector3.new(0, -Constants.SAMPLE_DEPTH, 0), walkGround)
		if hit and not hit.Instance:FindFirstChild("OpenLot") and not nearGang(hit.Position) then
			local body = hit.Position + Vector3.new(0, 3, 0)
			if #Workspace:GetPartBoundsInBox(CFrame.new(body), Vector3.new(gap, 5, gap), nearBuildings) == 0
				and (anyPath or #Workspace:GetPartBoundsInRadius(body, Constants.PATROL_BUILDING_NEAR, nearBuildings) > 0)
			then
				return body
			end
		end
	end
	return nil
end

-- PATROL_LEG_MIN..MAX studs from `from`.
local function besideBuilding(from: Vector3): Vector3?
	return walkway(function()
		local angle = math.random() * 2 * math.pi
		local radius = Constants.PATROL_LEG_MIN + math.random() * (Constants.PATROL_LEG_MAX - Constants.PATROL_LEG_MIN)
		return from.X + math.cos(angle) * radius, from.Z + math.sin(angle) * radius
	end)
end

-- Anywhere in the city.
local function anywhere(): Vector3?
	return walkway(function()
		return cityMin.X + math.random() * (cityMax.X - cityMin.X), cityMin.Z + math.random() * (cityMax.Z - cityMin.Z)
	end)
end

-- Walk to a new walkway point beside a building (its patrol circles there); false when none was found.
local function newLeg(slot, now: number): boolean
	local ai = slot.ai
	local point = besideBuilding(ai.rootPart.Position)
	if not point or not PoliceDispatcher._reaches(ai.rootPart.Position, point) then
		return false
	end
	slot.leg, slot.legSince = point, now
	ai.spawnPosition = point
	ai.patrolRadius = 6
	ai:_clearPath()
	-- the next leg straight from the AI on arrival (2026-12-03, developer: police "would run and stop and run and stop"):
	-- it picks and paths it while still walking, instead of standing until this loop's next tick (up to 2 s)
	ai.nextPatrolPoint = function(self)
		local nextPoint = besideBuilding(self.rootPart.Position)
		if nextPoint then
			slot.leg, slot.legSince = nextPoint, os.clock()
			self.spawnPosition = nextPoint
		end
		return nextPoint
	end
	return true
end

-- Anywhere in the city by a building (2026-11-21), out of every player's sight.
local function spawnInto(slot, roots: { BasePart }, now: number)
	local point = anywhere()
	if not point or seenByAny(point, roots) then
		return
	end
	local _, ai = PoliceDispatcher.spawnLoose("Police", point)
	if ai then
		ai.character:SetAttribute("Patrol", true)
		ai.config.pathCosts = { OpenLot = Constants.PATROL_OPEN_COST, GangTurf = Constants.PATROL_GANG_COST }
		slot.ai, slot.freeAt = ai, nil
		newLeg(slot, now)
	end
end

local function step(now: number)
	local roots = playerRoots()
	for i = 1, Constants.PATROL_COUNT do
		local slot = PolicePatrols.slots[i]
		if not slot then
			slot = { freeAt = 0 }
			PolicePatrols.slots[i] = slot
		end
		local ai = slot.ai
		if ai and not isLive(ai) then
			slot.ai, slot.freeAt = nil, now + Constants.PATROL_RESPAWN
			ai = nil
		end
		if not ai then
			if #roots > 0 and now >= slot.freeAt and PoliceDispatcher.room() > 0 then
				spawnInto(slot, roots, now)
			end
			continue
		end
		local position = ai.rootPart.Position
		if ai.state ~= "Patrol" and ai.state ~= "Search" then
			continue -- chasing or fighting: its own AI
		end
		-- A wanted player believed near: go there like a squad.
		local respond = nil
		for _, player in Players:GetPlayers() do
			local believed = PoliceDispatcher.believedPosition(player)
			if believed and (believed - position).Magnitude <= Constants.PATROL_RESPOND then
				respond = believed
				break
			end
		end
		if respond then
			ai.spawnPosition = respond
			ai:investigate(respond)
			slot.leg = nil
		elseif ai.state == "Patrol" and not ai.rootPart:GetAttribute("FarAsleep") then -- (asleep: no legs, FarSleep)
			-- arrival is the AI's (nextPatrolPoint); this only starts a patrol and unsticks one
			if slot.leg == nil or now - slot.legSince > Constants.PATROL_LEG_TIMEOUT then
				newLeg(slot, now)
			end
		end
	end
end

-- Shared with Civilians.CivilianService (2026-12-03): the same walkways, the same players and the same sight.
PolicePatrols.walkway = walkway
PolicePatrols.playerRoots = playerRoots
PolicePatrols.seenByAny = seenByAny

function PolicePatrols.start()
	task.spawn(function()
		while true do
			local ok, err = pcall(step, os.clock())
			if not ok then
				warn("[PolicePatrols] step failed: " .. tostring(err))
			end
			task.wait(Constants.PATROL_TICK)
		end
	end)
end

return PolicePatrols

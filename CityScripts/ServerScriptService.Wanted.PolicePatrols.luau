-- Police patrols (2026-11-20, developer: "Polices can patrol randomly in the city, if a police sees a criminal and vice
-- versa, they can get into a gun fight"; picker "6, also chase wanted"). Constants.PATROL_COUNT Police walk the city's
-- roads, each from one random road point to the next; one that dies is replaced PATROL_RESPAWN seconds later. They are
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

local function nearestDistance(position: Vector3, roots: { BasePart }): number
	local best = math.huge
	for _, root in roots do
		best = math.min(best, (root.Position - position).Magnitude)
	end
	return best
end

local function isLive(ai): boolean
	return ai ~= nil and not ai.destroyed and ai.state ~= "Dead"
end

-- Patrol paths (2026-11-20 night, developer: patrols "walk alongside the random buildings only, no need to make them
-- walk around the open platforms"; picker "Footpaths by buildings"). A leg ends on the walkway beside a building: the
-- ground under it a BaseBrick or footpath plate that is not an open platform, a building part within
-- PATROL_BUILDING_NEAR studs and none on the spot. Patrol officers' paths cost PATROL_OPEN_COST a stud on the open
-- platforms (PathfindingModifier "OpenLot", set in Edit on the empty BaseBricks and the plots), so they walk round them.
local walkGround = RaycastParams.new()
walkGround.FilterType = Enum.RaycastFilterType.Include
walkGround.RespectCanCollide = true
local nearBuildings = OverlapParams.new()
nearBuildings.FilterType = Enum.RaycastFilterType.Include
nearBuildings.MaxParts = 1
local walkwaysReady = false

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

local function besideBuilding(from: Vector3): Vector3?
	if not walkwaysReady then
		local city = Workspace.Map.City
		walkGround.FilterDescendantsInstances = { city.BaseBricks, city.FootPaths }
		nearBuildings.FilterDescendantsInstances = { city.Buildings }
		walkwaysReady = true
	end
	for i = 1, Constants.PATROL_LEG_SAMPLES do
		if i % 50 == 0 then
			task.wait()
		end
		local angle = math.random() * 2 * math.pi
		local radius = Constants.PATROL_LEG_MIN + math.random() * (Constants.PATROL_LEG_MAX - Constants.PATROL_LEG_MIN)
		local top = Vector3.new(from.X + math.cos(angle) * radius, Constants.SAMPLE_TOP_Y, from.Z + math.sin(angle) * radius)
		local hit = Workspace:Raycast(top, Vector3.new(0, -Constants.SAMPLE_DEPTH, 0), walkGround)
		if hit and not hit.Instance:FindFirstChild("OpenLot") and not nearGang(hit.Position) then
			local body = hit.Position + Vector3.new(0, 3, 0)
			if #Workspace:GetPartBoundsInBox(CFrame.new(body), Vector3.new(3, 5, 3), nearBuildings) == 0
				and #Workspace:GetPartBoundsInRadius(body, Constants.PATROL_BUILDING_NEAR, nearBuildings) > 0
			then
				return body
			end
		end
	end
	return nil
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
	return true
end

-- Near a random player: the dispatcher's search checks that player's sight while sampling and a path to them
-- (PATROL_SPAWN_PATHS calls at most); the other players' sight after.
local function spawnInto(slot, roots: { BasePart }, now: number)
	local root = roots[math.random(#roots)]
	local player = Players:GetPlayerFromCharacter(root.Parent)
	if player then
		local point = PoliceDispatcher._findSpawn(root.Position, Constants.PATROL_SPAWN_MIN, Constants.PATROL_SPAWN_MAX, player, { paths = Constants.PATROL_SPAWN_PATHS })
		if point and not nearGang(point) and not seenByAny(point, roots) then
			local _, ai = PoliceDispatcher.spawnLoose("Police", point)
			if ai then
				ai.character:SetAttribute("Patrol", true)
				ai.config.pathCosts = { OpenLot = Constants.PATROL_OPEN_COST, GangTurf = Constants.PATROL_GANG_COST }
				slot.ai, slot.freeAt = ai, nil
				newLeg(slot, now)
			end
		end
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
		-- Gone from every player: back near one at once (it did not die).
		if nearestDistance(position, roots) > Constants.PATROL_FAR and not seenByAny(position, roots) then
			ai:destroy() -- removes the character too
			slot.ai, slot.freeAt = nil, now
			continue
		end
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
		elseif ai.state == "Patrol" then
			local arrived = slot.leg ~= nil and Vector3.new(slot.leg.X - position.X, 0, slot.leg.Z - position.Z).Magnitude < 12
			if slot.leg == nil or arrived or now - slot.legSince > Constants.PATROL_LEG_TIMEOUT then
				newLeg(slot, now)
			end
		end
	end
end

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

--!strict
-- Routes for the city map (Phase 1, 2026-11-30; picker "Map line + world trail"). The client asks for a target by id;
-- the server resolves the id to a position itself (never a client position), finds a walking path from the player's
-- character and returns its waypoints, one every Config.ROUTE.SPACING studs. No path: a straight line, so the
-- route still points the way. Ids: "robbery:<name>", "turf:<id>" (Crew.Config.TURFS), "supplier".
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.CityMap.Config)
local MapMath = require(ReplicatedStorage.CityMap.MapMath)
local remote = ReplicatedStorage.CityMap.Remotes.RequestRoute :: RemoteFunction

local lastAsk: { [Player]: number } = {}

local function pivotOf(inst: Instance?): Vector3?
	if not inst then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		return inst:GetPivot().Position
	end
	return nil
end

-- Where an id leads, or nil for an id the server does not know.
local function resolve(id: unknown): Vector3?
	if typeof(id) ~= "string" or #id > 60 then
		return nil
	end
	local kind, name = string.match(id, "^(%a+):(.+)$")
	if id == "supplier" then
		return pivotOf(workspace:FindFirstChild("Illegal Supplier"))
	elseif kind == "robbery" then
		for _, robbery in Config.ROBBERIES do
			if robbery.name == name then
				local markers = workspace:FindFirstChild(robbery.markers)
				return pivotOf(markers and markers:FindFirstChild(robbery.door))
			end
		end
	elseif kind == "turf" then
		for _, turf in require(game:GetService("ReplicatedStorage").Crew.Config).TURFS do
			if turf.id == name then
				local keepOut = workspace:FindFirstChild("PatrolKeepOut")
				return pivotOf(keepOut and keepOut:FindFirstChild(turf.region))
			end
		end
	end
	return nil
end

local PATH_PARAMS = { AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = false, WaypointSpacing = Config.ROUTE.SPACING }

remote.OnServerInvoke = function(player: Player, id: unknown)
	local now = os.clock()
	if lastAsk[player] and now - lastAsk[player] < Config.ROUTE.MIN_INTERVAL then
		return nil
	end
	lastAsk[player] = now
	local goal = resolve(id)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (goal and root and root:IsA("BasePart")) then
		return nil
	end
	local start = root.Position
	local path = PathfindingService:CreatePath(PATH_PARAMS) -- one per request: ComputeAsync yields
	local ok = pcall(function()
		path:ComputeAsync(start, goal)
	end)
	local points: { Vector3 } = {}
	if ok and path.Status == Enum.PathStatus.Success then
		for _, waypoint in path:GetWaypoints() do
			table.insert(points, waypoint.Position)
		end
	else
		points = { start, goal } -- no walkable path found: point straight at it
	end
	return { id = id, goal = goal, points = MapMath.downsample(points, Config.ROUTE.SPACING), walked = ok and path.Status == Enum.PathStatus.Success }
end

Players.PlayerRemoving:Connect(function(player)
	lastAsk[player] = nil
end)

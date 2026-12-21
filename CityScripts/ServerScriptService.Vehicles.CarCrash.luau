--!strict
-- Cars crash (2026-12-02, developer: "Your car can crash into players, enemies and road objects and trees and bushes
-- (can refer to OBT's car crash system)"; picked "Topple, come back later" and "Bullets + hard crashes"). OBT's ram,
-- crash and tree system (studio-mirror ServerScriptService/Vehicles: VehicleService ram, Trees), for CrimeLife:
--   rams     every RAM_EVERY s per driven car: people (players, police, gangs, guards, civilians) in the car's box on
--            the side it moves toward are thrown and hurt by its speed, credited to the driver (ShotResolver.hurt:
--            wanted stars, kill pay); PvP and faction rules (canDamageHumanoid) decide who may be hit. Each one costs
--            the car RAM_SELF health.
--   crashes  a driven car's flat speed dropping by CRASH_DV or more within CRASH_WINDOW s (a wall, a building, another
--            car) costs car health by the drop (CarHealth.hit); clients near play it (Remotes.CarFx "crash").
--   knocks   tag CarKnock (trees, bushes, street lamps, hydrants, bins, benches; attribute KnockKind tree / bush /
--            prop, set in Edit): the driver's client sees one coming (CarCrashClient), stops colliding with it there
--            and asks through Remotes.Knock(obj, dir); checked here, then for everyone its parts stop colliding and it
--            gets attributes KnockAt (server time) and KnockDir; every client topples it (a bush bursts) and fades it
--            out. BACK s later KnockAt clears, the clients fade it back in where it stood and it is solid again.
--   npc rams (2026-12-05, developer: "cars can also ram you over and ragdoll you"): traffic and police cars (tag NpcCar)
--            throw and hurt whoever is on foot in their way from RAM_NPC_MIN up (players too); a police car is its
--            officer's doing ("RUN OVER BY THE POLICE") and passes other police, a traffic car is nobody's.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Vehicles = ReplicatedStorage:WaitForChild("Vehicles")
local Catalog = require(Vehicles:WaitForChild("Catalog"))
local CarHealth = require(script.Parent:WaitForChild("CarHealth"))
local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
local canDamageHumanoid = require(ReplicatedStorage.Blaster.Utility.canDamageHumanoid)

local remotes = Vehicles:WaitForChild("Remotes")
local function remote(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r :: RemoteEvent
end
local Knock, CarFx = remote("Knock"), remote("CarFx")

local TAG = "CarKnock"
local KNOCK_MIN = { bush = 8, prop = 16, tree = 30 } -- studs/s (CarCrashClient asks at the same)
-- car health each one costs (a tree stops the car dead since 2026-12-02: the hard crash it makes is what costs)
local KNOCK_SELF = { bush = 0, prop = 2, tree = 0 }
local REACH, REACH_PER_SPEED = 22, 0.6 -- the request comes ~0.15 s early and the server sees the car a lag behind
local RAM_MIN, RAM_EVERY, RAM_GAP = 18, 0.1, 1
local RAM_NPC_MIN = 12 -- studs/s (traffic stops short of people it sees: TrafficService)
local POLICE_TEMPLATES = require(ReplicatedStorage:WaitForChild("Wanted"):WaitForChild("Constants")).POLICE_TEMPLATES
local RAM_NPC, RAM_PLAYER = 0.9, 0.3 -- of MaxHealth at top speed (OBT: 0.95 walkers, 0.3 players)
-- (2026-12-05 night, developer: running people over should cost the car "way lesser than objects"; was 3)
local RAM_SELF = 1
local LAUNCH_FWD, LAUNCH_GAIN = 0.6, 0.5 -- push: x the car's speed (+ gain x speed share)
local CRASH_WINDOW, CRASH_MIN, CRASH_DV = 0.15, 30, 25 -- s, studs/s before, studs/s lost
local CRASH_FREE, CRASH_RATE = 15, 0.6 -- health = (drop - CRASH_FREE) x CRASH_RATE
local CRASH_GAP = 0.8

local function boxOf(x: Instance): (CFrame, Vector3)
	if x:IsA("Model") then
		return x:GetBoundingBox()
	end
	return (x :: BasePart).CFrame, (x :: BasePart).Size
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- The car this player is driving (their own or one they stole, not wrecked), or nil.
local function drivenBy(player: Player): Model?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Name == "DriveSeat" and seat.Parent
	if car and car:IsA("Model") and CollectionService:HasTag(car, "PlayerCar") and Catalog.driverOf(car) == player.UserId
		and not car:GetAttribute("Wrecked") then
		return car
	end
	return nil
end

------------------------------------------------------------------------------------------------ knocks
local Knockables = require(script.Parent:WaitForChild("Knockables"))
local knockBudget: { [Player]: { n: number, t: number } } = {}

Knock.OnServerEvent:Connect(function(player: Player, obj: unknown, dir: unknown)
	if typeof(obj) ~= "Instance" or typeof(dir) ~= "Vector3" then
		return
	end
	if not CollectionService:HasTag(obj, TAG) or Knockables.isDown(obj) or not obj:IsDescendantOf(workspace) then
		return
	end
	local now = os.clock()
	local budget = knockBudget[player]
	if not budget or now - budget.t > 1 then
		budget = { n = 0, t = now }
		knockBudget[player] = budget
	end
	budget.n += 1
	if budget.n > 12 then
		return
	end
	local car = drivenBy(player)
	local chassis = car and car:FindFirstChild("Chassis") :: BasePart?
	if not (car and chassis) then
		return
	end
	local kind = obj:GetAttribute("KnockKind")
	if kind ~= "bush" and kind ~= "prop" and kind ~= "tree" then
		kind = "prop"
	end
	local speed = flat(chassis.AssemblyLinearVelocity).Magnitude
	if speed < KNOCK_MIN[kind] * 0.6 then
		return
	end
	local cf, size = boxOf(obj)
	if flat(cf.Position - chassis.Position).Magnitude > REACH + REACH_PER_SPEED * speed + math.max(size.X, size.Z) / 2 then
		return
	end
	local d = flat(dir)
	if not (d.Magnitude >= 0.1 and d.Magnitude < 1e6) then -- (NaN compares false: finite only)
		return
	end
	Knockables.down(obj, d.Unit)
	CarHealth.hit(car, KNOCK_SELF[kind], nil)
end)

------------------------------------------------------------------------------------------------ rams and crashes
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
local rammedAt: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any

local function riders(car: Model): { Instance }
	local list: { Instance } = { car }
	for _, seat in car:GetChildren() do
		local occupant = (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and (seat :: any).Occupant
		if occupant and occupant.Parent then
			table.insert(list, occupant.Parent)
		end
	end
	return list
end

-- `driver`: the player at the wheel; nil for an NPC car, whose `officer` (a police car's) is credited, or nobody.
local function ram(car: Model, chassis: BasePart, driver: Player?, officer: Model?)
	local vel = chassis.AssemblyLinearVelocity
	local speed = flat(vel).Magnitude
	if speed < (if driver then RAM_MIN else RAM_NPC_MIN) then
		return
	end
	local police = car:GetAttribute("Police") == true
	local cf, size = car:GetBoundingBox()
	overlap.FilterDescendantsInstances = riders(car)
	local top = math.max(car:GetAttribute("TopSpeed") or 90, RAM_MIN + 1)
	local frac = math.clamp(speed / top, 0.3, 1)
	local seen: { [Humanoid]: boolean } = {}
	local hits = 0
	-- the body itself (2026-12-03, developer: "Car's crash sensitivity hitbox is too high"; picked "Hitbox reaches too
	-- far"): it was 1.5 studs wider on every side
	for _, part in workspace:GetPartBoundsInBox(cf, size, overlap) do
		local model = part:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if not humanoid or seen[humanoid] then
			continue
		end
		seen[humanoid] = true
		local root = humanoid.RootPart
		if not root or humanoid.Health <= 0 or humanoid.SeatPart or os.clock() - (rammedAt[humanoid] or 0) < RAM_GAP then
			continue
		end
		if (root.Position - chassis.Position):Dot(vel) <= 0 then
			continue -- behind the car's motion
		end
		local spared = if driver then not canDamageHumanoid(driver, humanoid)
			else police and POLICE_TEMPLATES[(model :: Model):GetAttribute("EnemyTemplate")] == true
		if spared then
			continue
		end
		rammedAt[humanoid] = os.clock()
		local isPlayer = Players:GetPlayerFromCharacter(model) ~= nil
		local amount = humanoid.MaxHealth * (if isPlayer then RAM_PLAYER else RAM_NPC) * frac
		ShotResolver.hurt(driver or officer, humanoid, amount, flat(vel).Unit, speed * (LAUNCH_FWD + LAUNCH_GAIN * frac), "Car")
		CarFx:FireAllClients("ram", root.Position, frac, car)
		hits += 1
	end
	if hits > 0 then
		CarHealth.hit(car, RAM_SELF * hits, nil)
	end
end

-- (2026-12-05, developer: our car "bugs alot especially when hitting civilians") A moving car passes through people
-- (VehicleService's CarFast group; the ram throws them): a body its client cannot push is a wall to it, and the car
-- bucked (measured: thrown 68 to 89 studs/s up). A slow or parked one is solid to them (group Car). Every car, PlayerCar
-- and NpcCar; its driver's client switches its own car the same way at once (VehicleClient).
-- (2026-12-11: never solid round a person inside it, Vehicles.Placement.carGroup)
local Placement = require(Vehicles:WaitForChild("Placement"))
local function fastGroup(chassis: BasePart)
	local want = Placement.carGroup(chassis, os.clock())
	if chassis.CollisionGroup ~= want then
		chassis.CollisionGroup = want
	end
end

type Track = { hist: { { t: number, v: Vector3 } }, ramT: number, crashAt: number }
local tracks: { [Model]: Track } = setmetatable({}, { __mode = "k" }) :: any

local function crashCheck(car: Model, chassis: BasePart, track: Track, now: number)
	local v = flat(chassis.AssemblyLinearVelocity)
	local hist = track.hist
	table.insert(hist, { t = now, v = v })
	while #hist > 2 and now - hist[2].t >= CRASH_WINDOW do
		table.remove(hist, 1)
	end
	local old = hist[1]
	if now - track.crashAt < CRASH_GAP or now - old.t < CRASH_WINDOW * 0.5 then
		return
	end
	-- (a car it hit is paid by CarDriver's CarHit, half of that car's loss: not twice)
	if now - (car:GetAttribute("CarHitAt") or -math.huge) < 0.6 then
		return
	end
	local before = old.v.Magnitude
	local drop = before - v.Magnitude
	if before >= CRASH_MIN and drop >= CRASH_DV and (old.v - v).Magnitude >= CRASH_DV then
		track.crashAt = now
		table.clear(hist)
		local amount = math.floor((drop - CRASH_FREE) * CRASH_RATE)
		local front = chassis.Position + (if before > 0.1 then old.v.Unit else chassis.CFrame.LookVector) * (car:GetExtentsSize().Z / 2)
		-- into an NPC car: its client's CarHit report pays it (half the other car's loss), whichever arrives first
		for _, part in workspace:GetPartBoundsInRadius(front, 9) do
			local other = part:FindFirstAncestorOfClass("Model")
			while other and not CollectionService:HasTag(other, "NpcCar") do
				other = other:FindFirstAncestorOfClass("Model")
			end
			if other then
				return
			end
		end
		CarFx:FireAllClients("crash", front, math.clamp(drop / 80, 0.2, 1), car)
		CarHealth.hit(car, amount, nil)
	end
end

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for _, car in CollectionService:GetTagged("PlayerCar") do
		local seat = car:FindFirstChild("DriveSeat") :: VehicleSeat?
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		local occupant = seat and seat.Occupant
		local driver = occupant and Players:GetPlayerFromCharacter(occupant.Parent)
		if chassis then
			fastGroup(chassis)
		end
		if not (chassis and driver) or chassis.Anchored or car:GetAttribute("Wrecked") then
			tracks[car] = nil
			continue
		end
		local track = tracks[car]
		if not track then
			track = { hist = {}, ramT = 0, crashAt = 0 }
			tracks[car] = track
		end
		crashCheck(car, chassis, track, now)
		track.ramT -= dt
		if track.ramT <= 0 then
			track.ramT = RAM_EVERY
			ram(car, chassis, driver)
		end
	end
	for _, car in CollectionService:GetTagged("NpcCar") do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		if chassis then
			fastGroup(chassis)
		end
		if not chassis or chassis.Anchored or car:GetAttribute("Wrecked") then
			tracks[car] = nil
			continue
		end
		local track = tracks[car]
		if not track then
			track = { hist = {}, ramT = math.random() * RAM_EVERY, crashAt = 0 }
			tracks[car] = track
		end
		track.ramT -= dt
		if track.ramT <= 0 then
			track.ramT = RAM_EVERY
			local officer = car:GetAttribute("Police") and car:FindFirstChild("Driver")
			ram(car, chassis, nil, if officer and officer:IsA("Model") then officer else nil)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	knockBudget[player] = nil
end)

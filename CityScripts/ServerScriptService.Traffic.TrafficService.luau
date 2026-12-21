--!strict
-- TrafficService (2026-12-04, developer: "What I want from this game is the driving/car system and teh civilians
-- system" (Criminal Life); picker "NPC traffic": civilian drivers on the roads who stop at junctions, honk, swerve and
-- flee from gunfire). Our own build: the city's roads as a graph (RoadGraph), each car moved along its lane by
-- CarDriver.
--   spawning  up to MAX_CARS, each SPAWN_MIN to SPAWN_MAX studs from a player and out of every player's sight, on a
--             random road; one of the six store rigs in a random paint, a dressed driver from the civilians' looks
--             (CivilianService.driverModel) on its seat. Further than DESPAWN from every player, it goes.
--   driving   right-hand traffic, LANE studs right of the centre line, CRUISE studs/s, TURN_SPEED in bends; at a
--             junction (3+ roads) it stops at the line STOP s (a stop sign) and goes once no other car is in the
--             junction; a road's dead end is a U-turn. Next road at random, straight on twice as likely as a turn.
--   ahead     a person, a player or a car in front: it brakes and waits. A player in the way for HONK_AFTER s gets
--             the horn. Something that does not move for OVERTAKE_AFTER s: it swerves into the other lane to pass
--             when that lane is clear.
--   gunfire   a shot within FLEE_RANGE: it honks and speeds off (FLEE_SPEED, no junction stops) for FLEE_TIME s
--   sirens    a police car's siren within YIELD_RANGE behind: over toward the kerb at YIELD_SPEED until it has passed
--   reactions (2026-12-05, picker "Drivers react") a player's car coming straight at it fast: over to the kerb, brakes
--             hard, horn; shot or crashed (its Health drops, or it is knocked loose): the driver gets out and runs (a
--             CivilianService civilian in its place, fleeing); fleeing, it no longer brakes for people (it runs them down)
--   panic     (2026-12-05, developer: "instead of the driver coming out, they sometimes will just keep driving in faster
--             speed, often running over you regardless (out of fear)"; picker "About half floor it") a driver whose car
--             is shot or hit (not knocked loose) decides once: PANIC_SHARE of them floor it on along the road at
--             PANIC_SPEED for PANIC_TIME s (no junction stops, nobody braked for: whoever stands in front is run over);
--             the rest get out as above. Knocked loose, nobody can drive it: the driver gets out.
--   physics   handed to the client of the nearest player driving within 45 studs (CarDriver.handTo): crashes between
--             their car and an NPC car are worked out in one place (to the player's client the NPC car was a wall)
--   knocks    rammed or blasted off its line (CarDriver: loose), it is plain physics; it goes once nobody sees it
--   shots     its health is CarHealth's (tag NpcCar): shot or blasted to nothing, it blows up like any car
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local RoadGraph = require(script.Parent:WaitForChild("RoadGraph"))
local CarDriver = require(script.Parent:WaitForChild("CarDriver"))
local Chassis = require(ReplicatedStorage:WaitForChild("Vehicles"):WaitForChild("Chassis"))
local CarLook = require(ReplicatedStorage:WaitForChild("Vehicles"):WaitForChild("CarLook"))
local Catalog = require(ReplicatedStorage.Vehicles:WaitForChild("Catalog"))
local Placement = require(ReplicatedStorage.Vehicles:WaitForChild("Placement"))
local CarHealth = require(ServerScriptService:WaitForChild("Vehicles"):WaitForChild("CarHealth")) :: any
local CivilianService = require(ServerScriptService:WaitForChild("Civilians"):WaitForChild("CivilianService")) :: any
local PolicePatrols = require(ServerScriptService:WaitForChild("Wanted"):WaitForChild("PolicePatrols")) :: any

local MAX_CARS = 10
local SPAWN_MIN, SPAWN_MAX, DESPAWN = 140, 340, 520
local SPAWN_UNSEEN = 230 -- nearer than this a car spawns only out of every player's sight
local CRUISE, TURN_SPEED, FLEE_SPEED = 34, 16, 52 -- studs/s
local ACCEL, BRAKE = 14, 40 -- studs/s^2
local LANE = RoadGraph.LANE
local TURN_R = 22 -- studs before a node where the turn starts (half a road)
local STOP = 1.2 -- s at a junction's line
local JUNCTION_HOLD = 2.4 -- s a car holds a junction it pulls into
local heldUntil: { [number]: number } = {}
local STEP = 8 -- studs between lane points on a straight
local HONK_AFTER, HONK_GAP, HONK_TIME = 1.0, 5, 0.6
local OVERTAKE_AFTER, OVERTAKE_LEN = 3, 60
local FLEE_RANGE, FLEE_TIME = 90, 10
local PANIC_SHARE, PANIC_SPEED, PANIC_TIME, PANIC_ACCEL = 0.5, 74, 12, 34 -- share, studs/s, s, studs/s^2
local YIELD_RANGE, YIELD_SPEED, YIELD_SIDE = 50, 10, 6 -- a siren behind: studs, studs/s, studs toward the kerb
local LOOSE_GONE = 15 -- s a knocked-loose car stays at least
local HORN_ID = HouseSounds.Horn
local SIT_ID = "rbxassetid://" .. CivilianService.CLIPS.sit

local graph = RoadGraph.fromMap()
CarDriver.start(CarHealth) -- (players' clients report the hits on the NPC cars they run: CarDriver.handTo)
local folder = workspace:FindFirstChild("Traffic") or Instance.new("Folder")
folder.Name = "Traffic"
folder.Parent = workspace

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- an edge's centre line in the direction of travel (from node `from`)
local reversed: { [number]: { Vector3 } } = {}
local function lineOf(e: RoadGraph.Edge, forward: boolean): { Vector3 }
	if forward then
		return e.pts
	end
	local r = reversed[e.id]
	if not r then
		r = {}
		for i = #e.pts, 1, -1 do
			table.insert(r, e.pts[i])
		end
		reversed[e.id] = r
	end
	return r
end
local function along(line: { Vector3 }, d: number): (Vector3, Vector3)
	for i = 2, #line do
		local seg = line[i] - line[i - 1]
		local l = seg.Magnitude
		if d <= l or i == #line then
			local dir = if l > 1e-3 then seg / l else Vector3.zAxis
			return line[i - 1] + dir * math.clamp(d, 0, l), dir
		end
		d -= l
	end
	return line[1], Vector3.zAxis
end
local function laneAt(line: { Vector3 }, d: number): (Vector3, Vector3)
	local p, dir = along(line, d)
	local right = dir:Cross(Vector3.yAxis)
	if right.Magnitude > 1e-3 then
		p += right.Unit * LANE
	end
	return p, dir
end
local function radiusOn(e: RoadGraph.Edge): number
	return math.min(TURN_R, e.len / 2 - 1)
end
-- the lane's points along edge `e` (travel `forward`) from d0 to d1
local function lanePts(e: RoadGraph.Edge, forward: boolean, d0: number, d1: number): { Vector3 }
	local line = lineOf(e, forward)
	local out = {}
	local d = d0
	while d < d1 do
		table.insert(out, (laneAt(line, d)))
		d += if e.curved then 3 else STEP
	end
	table.insert(out, (laneAt(line, d1)))
	return out
end

-- the turn from the end of edge `e1` (travel f1) into `e2` (travel f2) through their shared node
local function turnPts(e1: RoadGraph.Edge, f1: boolean, e2: RoadGraph.Edge, f2: boolean, node: Vector3): { Vector3 }
	local l1, l2 = lineOf(e1, f1), lineOf(e2, f2)
	local p0, tin = laneAt(l1, e1.len - radiusOn(e1))
	local p2, tout = laneAt(l2, radiusOn(e2))
	local a, b = flat(tin), flat(tout)
	local denom = a.X * b.Z - a.Z * b.X
	local control
	if math.abs(denom) > 0.2 then
		local w = flat(p2 - p0)
		local t = (w.X * b.Z - w.Z * b.X) / denom
		control = p0 + tin * t
	elseif a:Dot(b) < 0 then
		control = node + flat(tin).Unit * (TURN_R + 8) -- a U-turn
	else
		control = (p0 + p2) / 2
	end
	local out = {}
	for i = 1, 8 do
		local t = i / 8
		local u = 1 - t
		table.insert(out, p0 * (u * u) + control * (2 * u * t) + p2 * (t * t))
	end
	return out
end

type Car = {
	car: Model, driver: any, person: Model?, edge: RoadGraph.Edge, forward: boolean, node: number,
	waitingAt: number?, blockedSince: number?, honkAt: number, fleeUntil: number, looseAt: number?,
	overtakeFrom: number?, lastS: number, stillSince: number?, sim: any?, knockedAt: number?,
	handT: number?, dodgeUntil: number?, health: number?, bailed: boolean?, panic: boolean?, panicUntil: number?,
}
local cars: { Car } = {}

local function otherEnd(e: RoadGraph.Edge, forward: boolean): number
	return if forward then e.b else e.a
end

local function honk(c: Car)
	local now = os.clock()
	if now - c.honkAt < HONK_GAP then
		return
	end
	c.honkAt = now
	local horn = c.car:FindFirstChild("Chassis") and c.car.Chassis:FindFirstChild("Horn") :: Sound?
	if horn then
		horn:Play()
		task.delay(HONK_TIME, function()
			horn:Stop()
		end)
	end
end

-- the next road at node `n` after arriving on `e`: straight on (the edge that keeps the heading) twice as likely
local function nextEdge(c: Car): (RoadGraph.Edge, boolean)
	local n = graph.nodes[c.node]
	local inDir = select(2, along(lineOf(c.edge, c.forward), c.edge.len - 1))
	local options, weights, total = {}, {}, 0
	for _, id in n.edges do
		if id ~= c.edge.id then
			local e = graph.edges[id]
			local forward = e.a == n.id
			local outDir = select(2, along(lineOf(e, forward), 1))
			local w = if flat(inDir):Dot(flat(outDir)) > 0.8 then 2 else 1
			table.insert(options, { e = e, f = forward })
			table.insert(weights, w)
			total += w
		end
	end
	if #options == 0 then
		return c.edge, not c.forward -- a dead end: back the way it came
	end
	local r = math.random() * total
	for i, o in options do
		r -= weights[i]
		if r <= 0 then
			return o.e, o.f
		end
	end
	return options[1].e, options[1].f
end

-- turns into the next road and drives its straight part up to the next node's line
local function advance(c: Car)
	local e2, f2 = nextEdge(c)
	local node = graph.nodes[c.node].pos
	c.driver:extend(turnPts(c.edge, c.forward, e2, f2, node))
	local r = radiusOn(e2)
	c.driver:extend(lanePts(e2, f2, r, e2.len - r))
	c.edge, c.forward = e2, f2
	c.node = otherEnd(e2, f2)
	c.waitingAt = nil
end

local function junctionBusy(c: Car): boolean
	local at = graph.nodes[c.node].pos
	for _, other in cars do
		if other ~= c and not other.driver.loose and other.driver.speed > 2 then
			local p = other.car:GetPivot().Position
			if flat(p - at).Magnitude < TURN_R + 6 then
				return true
			end
		end
	end
	return false
end

local function remove(c: Car)
	local i = table.find(cars, c)
	if i then
		table.remove(cars, i)
	end
	c.driver:destroy()
	if c.sim then
		c.sim:destroy()
	end
	if c.person then
		c.person:Destroy()
	end
	c.car:Destroy()
end

local function playerRoots(): { BasePart }
	local roots = {}
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			table.insert(roots, root)
		end
	end
	return roots
end

local templates = ReplicatedStorage.Vehicles:WaitForChild("Cars")
local function seat(c: Car)
	local ok, person = pcall(CivilianService.driverModel)
	local driveSeat = c.car:FindFirstChild("DriveSeat") :: VehicleSeat?
	if not ok or not person or not driveSeat then
		return
	end
	local humanoid = person:FindFirstChildOfClass("Humanoid") :: Humanoid
	for _, d in person:GetDescendants() do
		if d:IsA("BasePart") then
			d.Massless = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	person.Name = "Driver"
	person:PivotTo(driveSeat.CFrame + Vector3.new(0, 2, 0))
	person.Parent = c.car
	driveSeat:Sit(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local anim = Instance.new("Animation")
	anim.AnimationId = SIT_ID
	local track = animator:LoadAnimation(anim)
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Action
	track:Play()
	c.person = person
end

local function spawnOne(roots: { BasePart }): boolean
	if #roots == 0 then
		return false
	end
	for _ = 1, 40 do
		local e = graph.edges[math.random(#graph.edges)]
		local r = radiusOn(e)
		if e.curved or e.len < 60 then
			continue
		end
		local forward = math.random() < 0.5
		local d = r + math.random() * (e.len - 2 * r - 20)
		local at = laneAt(lineOf(e, forward), d)
		local nearest = math.huge
		for _, root in roots do
			nearest = math.min(nearest, (root.Position - at).Magnitude)
		end
		-- (out of sight, or far enough not to be noticed popping in)
		if nearest < SPAWN_MIN or nearest > SPAWN_MAX or (nearest < SPAWN_UNSEEN and PolicePatrols.seenByAny(at, roots)) then
			continue
		end
		local crowded = false
		for _, tag in { "NpcCar", "PlayerCar" } do
			for _, other in CollectionService:GetTagged(tag) do
				if other:IsA("Model") and (other:GetPivot().Position - at).Magnitude < 40 then
					crowded = true
				end
			end
		end
		if crowded then
			continue
		end
		-- a garage car (Catalog), never a police one (2026-12-10: the police cars live in the same folder)
		local template = templates:FindFirstChild(Catalog.CARS[math.random(#Catalog.CARS)].key) :: Model
		local car = template:Clone()
		car.Name = "TrafficCar"
		CarLook.apply(car, template.Name, { paint = Catalog.PAINTS[math.random(#Catalog.PAINTS)] })
		local chassis = car:FindFirstChild("Chassis") :: BasePart
		local horn = Instance.new("Sound")
		horn.Name = "Horn"
		horn.SoundId = HORN_ID
		horn.Looped = true
		horn.Volume = 0.5
		horn.RollOffMaxDistance = 200
		horn.Parent = chassis
		car:SetAttribute("Traffic", true)
		car:SetAttribute("Driven", true)
		car.Parent = folder
		CollectionService:AddTag(car, "NpcCar")
		local pts = lanePts(e, forward, d, e.len - r)
		local c: Car = {
			car = car, driver = CarDriver.new(car, template, pts), person = nil, edge = e, forward = forward,
			node = otherEnd(e, forward), waitingAt = nil, blockedSince = nil, honkAt = -math.huge, fleeUntil = 0,
			looseAt = nil, overtakeFrom = nil, lastS = 0, stillSince = nil,
		}
		CarHealth.setup(car)
		seat(c)
		table.insert(cars, c)
		return true
	end
	return false
end

-- The driver gets out and runs: a civilian of CivilianService's in their place at the door, fleeing from `from`.
local function bail(c: Car, from: Vector3)
	if c.bailed then
		return
	end
	c.bailed = true
	c.car:SetAttribute("Driven", nil)
	c.looseAt = c.looseAt or os.clock() -- (gone once nobody sees it, as a knocked car)
	local person = c.person
	local chassis = c.car:FindFirstChild("Chassis") :: BasePart?
	if not person or not chassis then
		return
	end
	local door = (chassis.CFrame * CFrame.new(chassis.Size.X / 2 + 2.5, 0, -1)).Position
	local ok, civ = pcall(CivilianService.spawnAt, door, nil, person) -- (the same person: their look)
	if ok and civ then
		person:Destroy()
		c.person = nil
		pcall(CivilianService.setMode, civ, "flee", { from = from, say = "hurt" })
	end
end

-- a player's car coming straight at this one fast: true for DODGE_TIME s once seen
local DODGE_RANGE, DODGE_SPEED, DODGE_TIME, DODGE_SIDE = 45, 25, 1.4, 7
local function headOn(c: Car): boolean
	local cf = c.driver.chassis.CFrame
	for _, other in CollectionService:GetTagged("PlayerCar") do
		local ch = other:IsA("Model") and other:FindFirstChild("Chassis") :: BasePart?
		if ch and not ch.Anchored then
			local off = ch.Position - cf.Position
			local v = ch.AssemblyLinearVelocity
			local ahead = off:Dot(cf.LookVector)
			local side = math.abs(off:Dot(cf.RightVector))
			if ahead > 0 and ahead < DODGE_RANGE and side < 10 and -v:Dot(off.Unit) > DODGE_SPEED then
				return true
			end
		end
	end
	return false
end

local knocked: (Car, number, number) -> ()
local function drive(c: Car, dt: number, now: number)
	local d = c.driver
	-- shot or crashed: the driver gets out (the car's Health from CarHealth)
	local health = c.car:GetAttribute("Health")
	if typeof(health) == "number" then
		if c.health and health < c.health - 0.5 then
			if c.panic == nil then
				c.panic = math.random() < PANIC_SHARE
			end
			if c.panic and not d.loose and not c.bailed then
				-- floors it on, out of fear (every new hit keeps it going)
				if now >= c.fleeUntil then
					honk(c)
				end
				c.fleeUntil = now + PANIC_TIME
				c.panicUntil = now + PANIC_TIME
				c.car:SetAttribute("Panic", true)
			else
				bail(c, c.car:GetPivot().Position - d.chassis.CFrame.LookVector * 10)
			end
		end
		c.health = health
	end
	if d.loose then
		bail(c, c.car:GetPivot().Position)
		knocked(c, dt, now)
		return
	end
	if c.bailed then
		d.speed = math.max(d.speed - BRAKE * dt, 0) -- (nobody at the wheel: it rolls to a stop)
		d:step(dt)
		return
	end
	local fleeing = now < c.fleeUntil
	-- the next leg: at once past a bend or a plain join; at a junction after the stop (none while fleeing)
	local degree = #graph.nodes[c.node].edges
	if d:left() < 30 and (degree <= 2 or fleeing) and not c.waitingAt then
		advance(c)
	elseif d:left() < 0.5 and degree >= 3 then
		c.waitingAt = c.waitingAt or now
		-- one car at a time through a junction: it holds it while it crosses (two cars waiting there pulled out together);
		-- fleeing (gunfire, a panic) it goes at once (one already waiting at the line sat there in a panic, measured)
		if fleeing or (now - c.waitingAt >= STOP and now >= (heldUntil[c.node] or 0) and not junctionBusy(c)) then
			heldUntil[c.node] = now + JUNCTION_HOLD
			advance(c)
		end
	end
	-- speed: cruise (or flee), slower where the path bends, to a stop at the end of what is planned, and for what is ahead
	local panicking = now < (c.panicUntil or 0)
	if not panicking and c.car:GetAttribute("Panic") then
		c.car:SetAttribute("Panic", nil)
	end
	local want = if panicking then PANIC_SPEED elseif fleeing then FLEE_SPEED else CRUISE
	local _, dirHere = d:sample(d.s)
	local _, dirAhead = d:sample(d.s + 18)
	if dirHere:Dot(dirAhead) < 0.94 then
		want = math.min(want, if panicking then TURN_SPEED * 1.7 else TURN_SPEED) -- (in a panic it takes bends hot)
	end
	want = math.min(want, math.sqrt(2 * BRAKE * 0.5 * math.max(d:left() - 0.5, 0)))
	-- a siren close behind (PoliceCars): over to the kerb and slow until it has passed
	local yielding = false
	local policeCars = workspace:FindFirstChild("PoliceCars")
	if policeCars then
		local cf = d.chassis.CFrame
		for _, p in policeCars:GetChildren() do
			if p:IsA("Model") and p:GetAttribute("Siren") and not p:GetAttribute("Loose") then
				local off = p:GetPivot().Position - cf.Position
				if off.Magnitude < YIELD_RANGE and off:Dot(cf.LookVector) < 0 then
					yielding = true
					break
				end
			end
		end
	end
	if panicking then
		yielding = false -- (nobody in a panic pulls over for a siren)
	end
	if yielding then
		want = math.min(want, YIELD_SPEED)
	end
	if not c.overtakeFrom and now >= (c.dodgeUntil or 0) then
		d.lateral += math.clamp((if yielding then YIELD_SIDE else 0) - d.lateral, -6 * dt, 6 * dt)
	end
	-- a car coming straight at it: to the kerb, brakes on, horn
	if not panicking and headOn(c) then
		if now >= (c.dodgeUntil or 0) then
			honk(c)
		end
		c.dodgeUntil = now + DODGE_TIME
	end
	local dodging = now < (c.dodgeUntil or 0)
	if dodging then
		want = math.min(want, 4)
		if not c.overtakeFrom then
			d.lateral += math.clamp(DODGE_SIDE - d.lateral, -14 * dt, 14 * dt)
		end
	end
	local kind, what = d:blocked(6 + d.speed * 0.9, nil, nil)
	if fleeing and (kind == "person" or kind == "player") then
		kind, what = nil, nil -- (fleeing: it runs people down; CarCrash's ram throws them)
	end
	if kind then
		want = 0
		c.blockedSince = c.blockedSince or now
		local waited = now - c.blockedSince
		if kind == "player" and waited > HONK_AFTER then
			honk(c)
		end
		-- something that does not move: pass it in the other lane once that is clear
		local moving = what and what:IsA("Model") and what.PrimaryPart and what.PrimaryPart.AssemblyLinearVelocity.Magnitude > 3
		-- (only with a long straight ahead: one that swung out by a junction hit a car waiting there)
		if not c.overtakeFrom and not moving and waited > (if fleeing then 1.2 else OVERTAKE_AFTER) and d:left() > OVERTAKE_LEN + 40
			and not c.waitingAt then
			if not d:blocked(OVERTAKE_LEN, nil, -2 * LANE) then
				c.overtakeFrom = d.s
				honk(c)
			end
		end
	else
		c.blockedSince = nil
	end
	if c.overtakeFrom then
		local into = d.s - c.overtakeFrom
		local target = if into < OVERTAKE_LEN then -2 * LANE else 0
		d.lateral += math.clamp(target - d.lateral, -10 * dt, 10 * dt)
		if into >= OVERTAKE_LEN and math.abs(d.lateral) < 0.2 then
			c.overtakeFrom = nil
			d.lateral = 0
		end
		if kind and into < 4 then
			want = math.max(want, 6) -- easing out round it
		end
	end
	d.speed += math.clamp(want - d.speed, -BRAKE * dt, (if panicking then PANIC_ACCEL else ACCEL) * dt)
	d:step(dt)
	d:trim()
end

-- Knocked loose: its own suspension (OBT's Chassis, as a parked player car settles) keeps it on its wheels while it
-- rolls and slides (without it the body dropped 1.7 studs onto its belly); still for SETTLE_STILL s, it is anchored.
local SETTLE_STILL = 3
local FLUNG = 120 -- studs/s
function knocked(c: Car, dt: number, now: number)
	-- (its own flag: bail() sets looseAt first, and keyed on looseAt the suspension was never built: a knocked car sat
	-- on its belly, never parked, and stopped a player's car dead against it; found 2026-12-05 night)
	if not c.knockedAt then
		c.knockedAt = now
		c.looseAt = c.looseAt or now
		honk(c)
		folder:SetAttribute("KnockedLoose", (folder:GetAttribute("KnockedLoose") or 0) + 1)
		local ok, sim = pcall(Chassis.new, c.car)
		c.sim = if ok then sim else nil
	end
	local sim = c.sim
	local chassis = c.car:FindFirstChild("Chassis") :: BasePart?
	if not (sim and chassis) or chassis.Anchored then
		return
	end
	if c.car:GetAttribute("PhysicsBy") then
		-- a player's client runs it (and steps its suspension, VehicleClient): only watch for it to come to rest
		if chassis.AssemblyLinearVelocity.Magnitude < 0.5 then
			c.stillSince = c.stillSince or now
			if now - (c.stillSince :: number) > SETTLE_STILL then
				Placement.park(c.car) -- (on the ground: never anchored in the air)
				c.car:SetAttribute("PhysicsBy", nil)
			end
		else
			c.stillSince = nil
		end
		return
	end
	-- (wedged into something, the springs can throw a car: past FLUNG it is stopped and set down on the ground under it;
	-- until 2026-12-09 it was frozen where it was, in the air)
	if chassis.AssemblyLinearVelocity.Magnitude > FLUNG then
		sim:destroy()
		c.sim = nil
		Placement.park(c.car)
		return
	end
	sim:step(dt, 0, 0, true, false)
	if chassis.AssemblyLinearVelocity.Magnitude < 0.5 then
		c.stillSince = c.stillSince or now
		if now - (c.stillSince :: number) > SETTLE_STILL then
			sim:destroy()
			c.sim = nil
			Placement.park(c.car)
		end
	else
		c.stillSince = nil
	end
end

-- gunfire near: honk and get away
local events = ServerScriptService:WaitForChild("Blaster"):WaitForChild("Events")
local shot = events:WaitForChild("Shot", 10)
if shot and shot:IsA("BindableEvent") then
	shot.Event:Connect(function(_shooter: unknown, origin: unknown)
		if typeof(origin) ~= "Vector3" then
			return
		end
		local now = os.clock()
		for _, c in cars do
			if not c.driver.loose and (c.car:GetPivot().Position - origin).Magnitude < FLEE_RANGE then
				if now >= c.fleeUntil then
					honk(c)
				end
				c.fleeUntil = now + FLEE_TIME
			end
		end
	end)
end

local spawnT = 0
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	local roots = playerRoots()
	for i = #cars, 1, -1 do
		local c = cars[i]
		if c.car:GetAttribute("Stolen") then
			-- (2026-12-21 night) stolen (ServerScriptService.Vehicles.Carjack): no longer traffic, the thief's; its driver
			-- is Carjack's to pull out
			table.remove(cars, i)
			c.driver:destroy()
			if c.sim then
				c.sim:destroy()
			end
			continue
		end
		if not c.car.Parent or c.car:GetAttribute("Wrecked") then
			if not c.car.Parent then
				table.remove(cars, i)
				c.driver:destroy()
			elseif not c.looseAt then
				c.driver:letGo()
				c.looseAt = now -- (wrecked: CarHealth takes it apart; no suspension for it)
			end
			continue
		end
		local at = c.car:GetPivot().Position
		local nearest = math.huge
		for _, root in roots do
			nearest = math.min(nearest, (root.Position - at).Magnitude)
		end
		if nearest > DESPAWN or (c.looseAt and now - c.looseAt > LOOSE_GONE and not PolicePatrols.seenByAny(at, roots)) then
			local why = if nearest > DESPAWN then "RemovedFar" else "RemovedLoose"
			folder:SetAttribute(why, (folder:GetAttribute(why) or 0) + 1)
			remove(c)
			continue
		end
		c.handT = (c.handT or 0) - dt
		if c.handT <= 0 then
			c.handT = 0.25
			c.driver:handTo(CarDriver.nearestDriver(at))
		end
		drive(c, dt, now)
	end
	spawnT -= dt
	if spawnT <= 0 then
		spawnT = 1
		if #cars < math.min(MAX_CARS, 4 + 3 * #roots) then
			spawnOne(roots)
		end
	end
end)

--!strict
-- PoliceCars (2026-12-04, developer: Criminal Life's car system; pickers "Police car chases" and "Only at 3+ stars": police
-- cars chase, ram and box in a wanted player who is driving; 2 cars at 3 stars, 3 at 4, 4 at 5; leave the car and the
-- officers get out on foot). Our own build on CarDriver and RoadGraph; officers on foot stay PoliceDispatcher's.
--   who      a player with WantedStars MIN_STARS+ sitting in a car (any seat); CARS_AT[stars] cars each, CAP over the
--            server (2026-12-05, developer: "their police chase is more chaotic"; picker "More cars, earlier": 1 car at
--            2 stars, 3 at 3, 4 at 4, 6 at 5; roles 5 and 6 ram and cut in like 1 and 2)
--   sent     (2026-12-22 evening, developer: "When Polices appear, make them drive up to you with a police car, not spawned
--            out of nowhere"; pickers "All street police", "About 10 seconds", "Back in the car, drive off") every squad
--            officer and radio backup comes in one too, from 1 star and also to a player on foot: PoliceDispatcher asks
--            (setCarrier, `send`), the crew sits in it (SquadPlan.loads) and joins the squad as it gets out
--   spawn    on the roads ARRIVE_LEN studs of road from someone on foot (CHASE_LEN from a driver), where no player sees
--            it, or else FAR_SEEN studs from every one of them (`roadSpawn`)
--   chase    along the roads' centre lines (clear of both traffic lanes) to the road nearest the target, re-planned
--            every REPLAN s; within DIRECT_RANGE and in sight, straight at them, each car its own role: 1 rams them,
--            2 cuts in ahead, 3 and 4 hit their sides (boxing them in). Faster than traffic, slower round bends.
--   on foot  down the roads to the kerb nearest them (`toKerb`: KEEP_OFF studs clear of them, on their side of the road)
--            and everyone aboard gets out through the doors (Vehicles.SeatHop.npcOut); the parked car keeps its lights
--            on, its siren stops. Somebody standing in front of it stops it there. Also a target
--            whose car stands still (under STILL studs/s) within BOX_RANGE: boxed in, the car pulls up and the officer
--            gets out. Each pull-up stops at a free spot round the target (`freeSpot`: no car within SPOT_CLEAR)
--            (2026-12-05, developer: "The police cars would sometimes stack on top of each other"; measured: 10 cars
--            parked round a stopped target and the next one drove up onto two of them and stayed 5 studs up)
--   stacked  a loose or parked car found resting on another car slides off it (`unstack`, CarDriver.onTopOf)
--   back in  its officers let go of (PoliceDispatcher.startLeaving), or their target driving off CHASE_FROM studs away:
--            they walk back, get in (SeatHop.npcEnter) and drive off, or on after them (`tend`, `board`, `depart`). The
--            car wrecked, stolen or too far: they walk off as before
--   clear    no longer wanted, the target gone or dead: siren off, back onto the roads, away; gone once out of sight
--   knocks   it shoves traffic aside and rams players' cars without letting go; pushed well off its line (CarDriver:
--            loose), it rolls to a stop on its suspension and its officer gets out
--   shooting (2026-12-05, picker "Shooting from cars") the side cars (roles 3 and 4) carry a gunner on the seat that
--            faces the target; from SHOOT_STARS, within SHOOT_RANGE and in sight of a target who drives, he leans out
--            of the window, shows the red aim line SHOOT_TELL s, then fires a burst through ShotResolver (the guards'
--            way: tracer, sound, impact; a car in the way takes the bullets)
--   blocks   (picker "Roadblocks") from BLOCK_STARS, every BLOCK_EVERY s while the target drives fast: two cruisers
--            parked across the road BLOCK_MIN to BLOCK_MAX studs ahead of them, noses in, two officers on foot behind
--            (spawnBackup). Not hardy: rammed hard enough, a block car spins off (CarDriver's knock).
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local RoadGraph = require(script.Parent:WaitForChild("RoadGraph"))
local CarDriver = require(script.Parent:WaitForChild("CarDriver"))
local Chassis = require(ReplicatedStorage:WaitForChild("Vehicles"):WaitForChild("Chassis"))
local Placement = require(ReplicatedStorage.Vehicles:WaitForChild("Placement"))
local Catalog = require(ReplicatedStorage.Vehicles:WaitForChild("Catalog"))
local DriveBy = require(ReplicatedStorage.Vehicles:WaitForChild("DriveBy"))
local DriveByServer = require(ServerScriptService:WaitForChild("Vehicles"):WaitForChild("DriveByServer"))
local SeatHop = require(ServerScriptService.Vehicles:WaitForChild("SeatHop"))
local CarEntry = require(ReplicatedStorage.Vehicles:WaitForChild("CarEntry"))
local CarHealth = require(ServerScriptService:WaitForChild("Vehicles"):WaitForChild("CarHealth")) :: any
local PolicePatrols = require(ServerScriptService:WaitForChild("Wanted"):WaitForChild("PolicePatrols")) :: any
local PoliceDispatcher = require(ServerScriptService.Wanted:WaitForChild("PoliceDispatcher")) :: any
local PoliceBrain = require(ServerScriptService.Wanted:WaitForChild("PoliceBrain")) :: any
local ShotResolver = require(ServerScriptService:WaitForChild("Blaster"):WaitForChild("Scripts"):WaitForChild("ShotResolver")) :: any
local NpcFire = require(ServerScriptService:WaitForChild("Enemy"):WaitForChild("Scripts"):WaitForChild("NpcFire")) :: any
local BlasterConstants = require(ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("Constants")) :: any

local CARS_AT = { [2] = 1, [3] = 3, [4] = 4, [5] = 6 }
local MIN_STARS = 2
local CAP = 12 -- (roadblocks included)
local SHOOT_STARS, SHOOT_RANGE = 3, 95
local SHOOT_EVERY, SHOOT_BURST, SHOOT_GAP, SHOOT_TELL = 2.6, 3, 0.22, 0.45 -- s, shots, s, s
local GUNNER_SEAT = { [3] = "Passenger1", [4] = "Passenger2" } -- role 3 rides on the target's left, 4 on its right
local BLOCK_STARS, BLOCK_EVERY = 4, 25
local BLOCK_MIN, BLOCK_MAX = 170, 420
local BLOCK_TOWARD = 0.85 -- (cosine: about 30 degrees either side of the way they head)
local ARRIVE_LEN, CHASE_LEN = 540, 280 -- studs of road from someone on foot (about 10 s), and from a driver
local NEAR, FAR_SEEN = 150, 320 -- studs from any player: never nearer; in sight only from this far, and only when nowhere
local OUT_OF_WAY = 260 -- hidden is within this many studs of the length wanted
local KERB = 15 -- studs from a road's centre line a car stops at (the pavement starts at 19, measured in the city)
local CAR_GAP = 21 -- studs between two cars stopped along one kerb (they are 17.6 long)
local FOLLOW_GAP = 70 -- studs of road more for each car already on its way to the same player
local RESTARTS = 3 -- times a car knocked off its line, or wedged, on its way sets off again
local KEEP_OFF = 13 -- studs from the player it stops at least
local SEATS = { "DriveSeat", "Passenger1", "Passenger2", "Passenger3" }
local OUT_GAP = 0.35 -- s between one officer and the next getting out
local WALK_BACK, WALK_BACK_CHASE = 120, 70 -- studs an officer walks back to its car: to leave, to give chase
local CHASE_FROM = 100 -- studs their target has driven off
local BOARD_FOR = 20 -- s they have to get back in
local ROAD_SPEED, BEND_SPEED, MAX_SPEED = 70, 30, 92 -- studs/s
local ACCEL, BRAKE = 30, 60
local DIRECT_RANGE = 110
local REPLAN = 0.3
local ROUTE_KEEP = 2.5
local LEAD = 0.45 -- s ahead of the target's motion the cars aim
local BOX_RANGE, STILL = 45, 4 -- studs, studs/s: a target's car this near and this slow is boxed in (pull up, get out)
local SPOT_CLEAR = 9 -- studs from any car (or another pull-up's stop) a pull-up spot must be
local STUCK_FOR = 4
local KNOCKED_FOR = 4
local ON_WAY = 60 -- studs from its target a car still has to drive
local FLUNG = 120 -- studs/s: a parked car going faster than this is stopped where it is
local FALLEN = -30 -- (below this it has fallen off the map)
local GONE_UNSEEN = 20 -- s a parked or leaving car stays once nobody sees it
local SIREN_ID = HouseSounds.SirenLoop -- (was Creator Store "NYPD Rumbler Police Siren (LOOP)")

local graph = RoadGraph.fromMap()
local folder = workspace:FindFirstChild("PoliceCars") or Instance.new("Folder")
folder.Name = "PoliceCars"
folder.Parent = workspace
local cars = ReplicatedStorage.Vehicles:WaitForChild("Cars")
local officers = ServerStorage:WaitForChild("EnemyTemplates")

-- Someone in the car: an officer sat in `seat` (no brain) until they get out. `squad`: one of the target's squad (else radio
-- backup or a chase car's own). `sent`: under the police cap already (PoliceDispatcher.room counts them on the road).
type Rider = { seat: string, template: string, squad: boolean, sent: boolean, person: Model?, onOut: ((any) -> ())? }
type Officer = { ai: any, template: string, squad: boolean, sent: boolean, inside: boolean? }

type Unit = {
	car: Model, template: Model, minStars: number, riders: { Rider }, crew: { Officer }, board: Board?, callAt: Vector3?,
	side: number?, sideAt: number?, tendAt: number?, knockedAt: number?, restarts: number?, driver: any, target: Player?, role: number, mode: string, replanAt: number,
	unseenSince: number?, sim: any?, stillSince: number?, outDone: boolean?, direct: boolean?, want: number?,
	goal: Vector3?, roadUntil: number?, routeUntil: number?, stuckSince: number?, handT: number?, gunner: Gunner?, leanUntil: number?,
	stopAt: Vector3?, stackCheckAt: number?,
}
type Gunner = {
	person: Model, tool: Tool, seat: Seat, side: number, nextAt: number, out: boolean?,
	aimTrack: AnimationTrack?, shootTrack: AnimationTrack?, leaning: boolean?,
}
-- They are getting back in: to leave, or to chase.
type Board = { why: string, since: number, left: number }
local units: { Unit } = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The car `player` sits in (any seat), or nil.
local function carOf(player: Player): Model?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Parent
	return if car and car:IsA("Model") and car:FindFirstChild("Chassis") then car else nil
end

local function starsOf(player: Player): number
	return player:GetAttribute("WantedStars") or 0
end

local function playerRoots(): { BasePart }
	local roots = {}
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		if r then
			table.insert(roots, r)
		end
	end
	return roots
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace:WaitForChild("Map") }
-- (2026-12-05 night, developer: "I saw a floating police cars": the roads' invisible night light panel, 694 x 669 studs
-- at y 14, CanCollide off, took the rays: a chase aimed 10 studs up and the movers lifted the car to it)
groundParams.RespectCanCollide = true
local function ground(at: Vector3): Vector3
	local hit = workspace:Raycast(at + Vector3.new(0, 12, 0), Vector3.new(0, -40, 0), groundParams)
	return if hit then hit.Position else at
end
-- Ground all the way from `from` to `to`? (2026-12-22 evening, Play check: two cars after a target beside the road drove
-- straight at them over a plot with no floor, and fell out of the world)
local function groundBetween(from: Vector3, to: Vector3): boolean
	for i = 1, 4 do
		if not workspace:Raycast(from:Lerp(to, i / 4) + Vector3.new(0, 12, 0), Vector3.new(0, -40, 0), groundParams) then
			return false
		end
	end
	return true
end

local sightParams = RaycastParams.new()
sightParams.FilterType = Enum.RaycastFilterType.Include
sightParams.FilterDescendantsInstances = { workspace.Map }
local function inSight(from: Vector3, to: Vector3): boolean
	local up = Vector3.new(0, 3, 0)
	return workspace:Raycast(from + up, (to + up) - (from + up), sightParams) == nil
end

-- the look: the police cars' own livery and light bar (2026-12-10, built in Blender: LightBar.Red / .Blue, which
-- VehicleFX flashes), else two lights on the roof; a looped siren
local function siren(car: Model, on: boolean)
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	local sound = chassis and chassis:FindFirstChild("Siren") :: Sound?
	if not chassis or not (sound or on) then
		return
	end
	local loop = sound or Instance.new("Sound")
	if not sound then
		loop.Name = "Siren"
		loop.SoundId = SIREN_ID
		loop.Looped = true
		loop.Volume = 0.45
		loop.RollOffMinDistance = 20
		loop.RollOffMaxDistance = 320
		loop.Parent = chassis
	end
	loop.Playing = on
end

local function dress(car: Model)
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	siren(car, true)
	car:SetAttribute("Siren", true)
	if car:FindFirstChild("LightBar") then
		return
	end
	local cf, size = car:GetBoundingBox()
	local roof = chassis.CFrame:PointToObjectSpace(cf.Position + Vector3.new(0, size.Y / 2, 0))
	local bar = Instance.new("Model")
	bar.Name = "LightBar"
	for i, colour in { Color3.fromRGB(255, 40, 40), Color3.fromRGB(40, 90, 255) } do
		local p = Instance.new("Part")
		p.Name = if i == 1 then "Red" else "Blue"
		p.Size = Vector3.new(1.4, 0.5, 0.8)
		p.Material = Enum.Material.Neon
		p.Color = colour
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.CFrame = chassis.CFrame * CFrame.new((i == 1 and -0.8 or 0.8), roof.Y + 0.2, 0.5)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = colour, 14, 3
		light.Parent = p
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = p, chassis
		weld.Parent = p
		p.Parent = bar
	end
	bar.Parent = car
end

local SIT_ID = Catalog.SIT_ID
-- An officer sat in `seatName` (no brain, no collisions, not hit by rays: shoot the car), named for DeathCause ("... BY
-- THE POLICE"); his gun only when `armed`.
local function seatPerson(u: Unit, seatName: string, name: string, armed: boolean, template: string): (Model?, Humanoid?, Animator?)
	local seat = u.car:FindFirstChild(seatName)
	if not (seat and (seat:IsA("Seat") or seat:IsA("VehicleSeat"))) then
		return nil, nil, nil
	end
	local person = (officers:FindFirstChild(template) or officers.Police):Clone()
	for _, d in person:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Massless, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			d.Anchored = false
		end
	end
	local humanoid = person:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		person:Destroy()
		return nil, nil, nil
	end
	local tool = person:FindFirstChildOfClass("Tool")
	if tool and not armed then
		tool:Destroy()
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	person.Name = name
	person:SetAttribute("EnemyTemplate", template)
	person:PivotTo((seat :: BasePart).CFrame + Vector3.new(0, 2, 0))
	person.Parent = u.car;
	(seat :: any):Sit(humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local anim = Instance.new("Animation")
	anim.AnimationId = SIT_ID
	local track = animator:LoadAnimation(anim)
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Action
	track:Play()
	return person, humanoid, animator
end

-- `rider` into their seat. The one whose window faces the target (GUNNER_SEAT) is the car's gunner, with the template's gun
-- at its template's damage (EnemyRig's DamageOverride).
local function seatRider(u: Unit, rider: Rider)
	local seatName = rider.seat
	local gunner = seatName == GUNNER_SEAT[u.role]
	local person, _, animator = seatPerson(u, seatName,
		if seatName == "DriveSeat" then "Driver" elseif gunner then "Gunner" else "Rider", gunner, rider.template)
	rider.person = person
	if not table.find(u.riders, rider) then
		table.insert(u.riders, rider)
	end
	local tool = person and person:FindFirstChildOfClass("Tool")
	local seat = u.car:FindFirstChild(seatName) :: Seat?
	local chassis = u.car:FindFirstChild("Chassis") :: BasePart?
	if not (person and tool and seat and chassis and animator) then
		return
	end
	tool:SetAttribute(BlasterConstants.DAMAGE_ATTRIBUTE, person:GetAttribute("DamageOverride") or 9)
	local clips = tool:FindFirstChild("Animations")
	local function load(clip: string, priority: Enum.AnimationPriority): AnimationTrack?
		local a = clips and clips:FindFirstChild(clip)
		if not (a and a:IsA("Animation")) then
			return nil
		end
		local t = animator:LoadAnimation(a)
		t.Priority = priority
		return t
	end
	u.gunner = {
		person = person, tool = tool, seat = seat,
		side = if chassis.CFrame:PointToObjectSpace(seat.Position).X >= 0 then 1 else -1,
		nextAt = os.clock() + 2,
		aimTrack = load("Idle", Enum.AnimationPriority.Action2),
		shootTrack = load("Shoot", Enum.AnimationPriority.Action3),
	}
end

-- While a burst is on (leanUntil) the gunner is out of his window, turned toward the target; back in his seat after. The
-- lean and the window he smashes for it are everyone's (Vehicles.DriveByServer, 2026-12-22; he had his own, and leaned
-- through the glass). Returns true once he may shoot.
local function lean(u: Unit, now: number)
	local g = u.gunner
	if not g or not g.person.Parent then
		return
	end
	local root = u.target and rootOf(u.target)
	local on = now < (u.leanUntil or 0) and root ~= nil
	if on or g.leaning then
		g.out = DriveByServer.npc(g.person, g.seat, if on and root then root.Position else nil)
	end
	if g.aimTrack then
		if on and not g.aimTrack.IsPlaying then
			g.aimTrack:Play(0.15)
		elseif not on and g.aimTrack.IsPlaying then
			g.aimTrack:Stop(0.2)
		end
	end
	g.leaning = on
end

-- A burst at `root` (the target's): the red aim line first (NpcFire, as every NPC gun), then SHOOT_BURST real shots.
local function shoot(u: Unit, now: number, root: BasePart)
	local g = u.gunner :: Gunner
	g.nextAt = now + SHOOT_EVERY + math.random() * 0.8
	u.leanUntil = now + SHOOT_TELL + SHOOT_BURST * SHOOT_GAP + (if u.car:GetAttribute(DriveBy.key(g.seat) or "BrokenNone") then 0.6 else 1.6)
	local humanoid = root.Parent and (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
	task.spawn(function()
		local stopTell = NpcFire.showTell(g.tool, humanoid)
		local told = os.clock()
		while os.clock() - told < SHOOT_TELL or (not g.out and os.clock() - told < SHOOT_TELL + 1.2) do
			task.wait() -- (the first time he smashes the window before he is out)
		end
		stopTell()
		if not g.out then
			return
		end
		for _ = 1, SHOOT_BURST do
			if not (g.person.Parent and root.Parent and u.mode == "chase" and not u.driver.loose) then
				break
			end
			local from = NpcFire.muzzlePosition(g.tool, g.person)
			local rel = flat(root.AssemblyLinearVelocity - u.driver.chassis.AssemblyLinearVelocity).Magnitude
			local err = math.clamp(3 + (root.Position - from).Magnitude * 0.06 + rel * 0.08, 3, 14)
			local seed = workspace:GetServerTimeNow()
			g.tool:SetAttribute(BlasterConstants.AMMO_ATTRIBUTE, g.tool:GetAttribute(BlasterConstants.MAGAZINE_SIZE_ATTRIBUTE) or 6)
			if g.shootTrack then
				g.shootTrack:Play(0.05)
			end
			pcall(ShotResolver.resolveShot, {
				shooter = g.person, weapon = g.tool, origin = NpcFire.aimOrigin(from, root.Position, err, seed), seed = seed,
			})
			task.wait(SHOOT_GAP)
		end
	end)
end

-- Is `u` after `player` (on its way, pulling up, or its crew getting back in to give chase)?
local function after(u: Unit, player: Player): boolean
	return u.target == player and not u.car:GetAttribute("Wrecked")
		and (u.mode == "chase" or u.mode == "pullup" or (u.board ~= nil and u.board.why == "chase"))
end

local function countFor(player: Player): number
	local n = 0
	for _, u in units do
		if after(u, player) then
			n += 1
		end
	end
	return n
end

-- And parked beside them with its officers out? Those count too for sending more chase cars (2026-12-22 evening, Play check:
-- somebody boxed in and sitting still drew one car after another, 12 of them).
local function besideThem(player: Player, at: Vector3): number
	local n = 0
	for _, u in units do
		if u.target == player and u.mode == "parked" and not u.board and #u.crew > 0
			and flat(u.car:GetPivot().Position - at).Magnitude < CHASE_FROM then
			n += 1
		end
	end
	return n
end

local function freeRole(player: Player): number
	local taken = {}
	for _, u in units do
		if after(u, player) then
			taken[u.role] = true
		end
	end
	for role = 1, 6 do
		if not taken[role] then
			return role
		end
	end
	return 1
end

-- Which police car (2026-12-10, developer: "Build a variety of cars including the police cars"; picker "Police
-- cruiser, Police SUV, SWAT truck"): the SWAT truck leads at 5 stars, the SUVs take the gunner roles, cruisers the rest.
-- The unmarked car (2026-12-10 night, the blueprint folder; picker: "the second police car joins the police pool as an
-- unmarked car") cuts in ahead (role 2) below 5 stars; with no light bar of its own, `dress` gives it the roof pair.
-- Armed Police come in an SUV, in the SWAT truck at 5 stars; a squad's plain officers never in the truck.
local function templateFor(player: Player, role: number, crew: string?): Model
	local stars = starsOf(player)
	local key = if crew == "Armed Police" then (if stars >= 5 then "SWAT" else "PoliceSUV")
		elseif stars >= 5 and role <= 2 and not crew then "SWAT"
		elseif role == 3 or role == 4 then "PoliceSUV"
		elseif role == 2 then "PoliceUnmarked"
		else "PoliceCruiser"
	return cars:WaitForChild(key) :: Model
end

-- A police car at `at` facing `toward`, after `player` in `mode`, with `crew` in it (nobody in a roadblock's).
local function newUnit(player: Player, at: Vector3, toward: Vector3, role: number, mode: string, template: Model, minStars: number, crew: { Rider }): Unit
	local car = template:Clone()
	car.Name = "PoliceCar"
	dress(car)
	car:SetAttribute("Police", true)
	car:SetAttribute("Driven", true)
	car.Parent = folder
	CollectionService:AddTag(car, "NpcCar")
	local u: Unit = {
		car = car, template = template, driver = CarDriver.new(car, template, { at, toward }), target = player,
		minStars = minStars, riders = {}, crew = {}, role = role, mode = mode, replanAt = 0, unseenSince = nil,
	}
	CarHealth.setup(car)
	if #crew > 0 then
		u.driver.hardy = true
		car:SetAttribute("Hardy", true) -- (CarCrashClient: never let go on a hit)
		for _, rider in crew do
			seatRider(u, rider)
		end
	else
		u.outDone = true
	end
	table.insert(units, u)
	return u
end

-- Is there no car (nor another unit's stop) within `gap` studs of `p`? `me`: not counted.
local function clearOf(p: Vector3, gap: number, me: Unit?): boolean
	for _, tag in { "NpcCar", "PlayerCar" } do
		for _, other in CollectionService:GetTagged(tag) do
			if (not me or other ~= me.car) and other:IsA("Model") and flat(other:GetPivot().Position - p).Magnitude < gap then
				return false
			end
		end
	end
	for _, u in units do
		if u ~= me and u.stopAt and flat(u.stopAt - p).Magnitude < gap then
			return false
		end
	end
	return true
end

-- Where a police car for someone at `goal` sets off, about `length` studs of road away: where no player sees it appear (or
-- else FAR_SEEN studs from them all), clear of other cars. The line from there to the road beside them, or nil.
local function roadSpawn(goal: Vector3, roots: { BasePart }, length: number): { Vector3 }?
	local lengthOf = RoadGraph.lengths(graph, goal)
	local spots = {}
	for _, e in graph.edges do
		for d = 20, e.len - 20, 30 do
			local len = lengthOf(e, d)
			if len < math.huge then
				table.insert(spots, { at = RoadGraph.pointAt(e, d), off = math.abs(len - length) + math.random() * 60 })
			end
		end
	end
	table.sort(spots, function(a, b)
		return a.off < b.off
	end)
	for _, inView in { false, true } do
		for _, spot in spots do
			if not inView and spot.off > OUT_OF_WAY then
				break
			end
			local nearest = math.huge
			for _, r in roots do
				nearest = math.min(nearest, (r.Position - spot.at).Magnitude)
			end
			if nearest >= (if inView then FAR_SEEN else NEAR) and clearOf(spot.at, 45)
				and (inView or not PolicePatrols.seenByAny(spot.at + Vector3.new(0, 3, 0), roots)) then
				local line = RoadGraph.path(graph, spot.at, goal)
				if line and #line >= 2 then
					return line
				end
			end
		end
	end
	return nil
end

local function remove(u: Unit)
	local i = table.find(units, u)
	if i then
		table.remove(units, i)
	end
	u.driver:destroy()
	if u.sim then
		u.sim:destroy()
	end
	u.car:Destroy()
end

-- Parked, nobody aboard and nobody to come back to it.
local function isEmpty(u: Unit): boolean
	return u.mode == "parked" and #u.riders == 0 and #u.crew == 0
end

-- Room for one more car under CAP: an empty one goes, one nobody can see first, then one behind everybody's back, the
-- farthest of them (never within EMPTY_NEAR studs in plain sight).
local EMPTY_NEAR = 45
local function makeRoom(roots: { BasePart }): boolean
	if #units < CAP then
		return true
	end
	local best, bestScore = nil, 0
	for _, u in units do
		if not isEmpty(u) then
			continue
		end
		local at, nearest, behind = u.car:GetPivot().Position, math.huge, true
		for _, r in roots do
			nearest = math.min(nearest, (r.Position - at).Magnitude)
			behind = behind and (at - r.Position):Dot(r.CFrame.LookVector) < 0
		end
		local hidden = not PolicePatrols.seenByAny(at, roots)
		local score = math.min(nearest, 999) + (if hidden then 2000 elseif behind then 1000 else 0)
		if (hidden or nearest > EMPTY_NEAR) and score > bestScore then
			best, bestScore = u, score
		end
	end
	if best then
		remove(best)
	end
	return best ~= nil
end

-- One officer out of their seat: the one sat there becomes PoliceDispatcher's officer in the same spot, who gets out
-- through the door (left open, as at a stop) or, from the back of the truck, by its tail.
local function stepOut(u: Unit, rider: Rider)
	local i = table.find(u.riders, rider)
	local seat = u.car:FindFirstChild(rider.seat) :: any
	local chassis = u.car:FindFirstChild("Chassis") :: BasePart?
	if not (i and seat and chassis and u.target) or u.car:GetAttribute("Wrecked") or u.car:GetAttribute("Stolen") then
		return
	end
	if not rider.sent and (PoliceDispatcher.room() or 0) <= 0 then
		return -- (stays in the car)
	end
	table.remove(u.riders, i)
	if u.gunner and u.gunner.person == rider.person then
		u.gunner = nil
	end
	if rider.person then
		rider.person:Destroy()
	end
	seat.Disabled = true -- (or it takes the officer standing up in it back)
	task.delay(3, function()
		if seat.Parent and not u.car:GetAttribute("Wrecked") then
			seat.Disabled = false
		end
	end)
	local character, ai = PoliceDispatcher.stepOut(rider.template, CarEntry.seated(seat), u.target, rider.squad)
	if not (character and ai) then
		return
	end
	table.insert(u.crew, { ai = ai, template = rider.template, squad = rider.squad, sent = true })
	if rider.onOut then
		rider.onOut(ai)
	end
	local animator = ai.humanoid:FindFirstChildOfClass("Animator")
	local sit = animator and SeatHop.playClip(animator, SIT_ID, Enum.AnimationPriority.Action, true)
	local function standing()
		if sit then
			sit:Stop(0.2)
		end
	end
	local function out()
		if ai.destroyed or not u.target then
			return
		end
		local at = PoliceDispatcher.callPosition(u.target)
		if at then
			ai:investigate(at)
		end
		if not rider.squad then
			PoliceBrain.say(ai, "backup")
		end
	end
	if not SeatHop.npcOut(ai, seat, standing, out, true) then
		standing()
		local x = chassis.CFrame:PointToObjectSpace(seat.Position).X
		local back = chassis.CFrame * CFrame.new(math.sign(x) * 1.6, 0, chassis.Size.Z / 2 + 2.5)
		character:PivotTo(CFrame.new(SeatHop.groundBeside(u.car, back.Position) or back.Position) * back.Rotation * CFrame.Angles(0, math.pi, 0))
		out()
	end
end

-- Stopped: everyone aboard gets out, one after the other, the siren off and the lights left on. The car is held still first
-- (2026-12-22 evening, Play check: loose on its springs, it was thrown 30 studs up by the officers standing up inside it).
local function getOut(u: Unit)
	if u.outDone then
		return
	end
	u.outDone = true
	siren(u.car, false)
	Placement.park(u.car)
	u.car:SetAttribute("PhysicsBy", nil)
	for i, rider in table.clone(u.riders) do
		task.delay((i - 1) * OUT_GAP, function()
			local ok, err = pcall(stepOut, u, rider)
			if not ok then
				warn("[PoliceCars] getting out: " .. tostring(err))
			end
		end)
	end
end

-- A stop round `center` for a pull-up coming from `from`: on the near side first, then round, then further out; no car
-- (or another unit's stop) within SPOT_CLEAR.
local function freeSpot(center: Vector3, from: Vector3, me: Unit): Vector3
	local base = flat(from - center)
	base = if base.Magnitude > 0.1 then base.Unit else Vector3.new(1, 0, 0)
	for _, r in { 14, 21, 28 } do
		for _, deg in { 0, 35, -35, 70, -70, 110, -110, 150, -150, 180 } do
			local p = ground(center + (CFrame.Angles(0, math.rad(deg), 0) * base) * r)
			if clearOf(p, SPOT_CLEAR, me) and groundBetween(center, p) then
				return p
			end
		end
	end
	return ground(center + base * 34) -- (crowded all round: it stops further out)
end

-- Off another car it came to rest on: unanchored and slid off, away from the other car's middle.
local function unstack(u: Unit)
	local under = CarDriver.onTopOf(u.car)
	local chassis = u.car:FindFirstChild("Chassis") :: BasePart?
	if not (under and chassis) then
		return
	end
	local away = flat(chassis.Position - under:GetPivot().Position)
	away = if away.Magnitude > 0.5 then away.Unit else chassis.CFrame.RightVector
	chassis.Anchored = false
	u.stillSince = nil
	chassis.AssemblyLinearVelocity = away * 24 + Vector3.new(0, 8, 0)
end

-- Where a car stops for someone at `at`: by the kerb of the road nearest them, on their side if it is free, a few steps up or
-- down it, KEEP_OFF studs clear of them. The spot, and the road's centre beside it.
local KERB_STEPS = { 0, 12, -12, 24, -24, 36, -36, 48, -48, 72, -72 }
local function kerbSpot(at: Vector3, me: Unit): (Vector3, Vector3)
	local e, along = RoadGraph.nearestOn(graph, at)
	local first: Vector3?, firstC = nil, nil :: Vector3?
	for _, mine in { true, false } do
		for _, off in KERB_STEPS do
			if along + off < 0 or along + off > e.len then
				continue
			end
			local c, dir = RoadGraph.pointAt(e, along + off)
			local right = dir:Cross(Vector3.yAxis).Unit
			local side = if (at - c):Dot(right) < 0 then -1 else 1
			local p = ground(c + right * (if mine then side else -side) * KERB)
			if not first then
				first, firstC = p, c
			end
			if flat(p - at).Magnitude >= KEEP_OFF and clearOf(p, CAR_GAP, me) then
				return p, c
			end
		end
	end
	local spot = first or ground(at)
	return spot, firstC or spot
end

-- Someone on foot: down the roads to the kerb nearest them (planned again when they have moved on).
local function toKerb(u: Unit, now: number)
	u.replanAt = now + 1
	local at = PoliceDispatcher.callPosition(u.target :: Player)
	if not at or (u.callAt and (at - u.callAt).Magnitude < 25 and not u.direct and u.driver:left() > 1) then
		return
	end
	local here = u.car:GetPivot()
	local spot, centre = kerbSpot(at, u)
	local line = RoadGraph.path(graph, here.Position, centre, here.LookVector)
	if not line then
		return
	end
	-- (onto the road a little ahead, not square across to it; off it again over the last 24 studs)
	line = RoadGraph.cut(line, 14, 24)
	local heading = flat(centre - line[#line])
	if heading.Magnitude > 2 then
		table.insert(line, spot - heading.Unit * 7)
	end
	table.insert(line, spot)
	u.driver:setPath(line)
	u.callAt, u.stopAt, u.direct, u.goal = at, spot, false, nil
	u.want = ROAD_SPEED
end

-- the plan for a chasing car: the roads to the target's road, or straight at its role's spot when near and in sight
local function plan(u: Unit, now: number, tchassis: BasePart)
	local d = u.driver
	local tpos, tvel = tchassis.Position, tchassis.AssemblyLinearVelocity
	u.callAt, u.stopAt = nil, nil
	local here = u.car:GetPivot().Position
	local dist = flat(tpos - here).Magnitude
	local fwd = if flat(tvel).Magnitude > 4 then flat(tvel).Unit else flat(tpos - here).Unit
	local right = fwd:Cross(Vector3.yAxis)
	local aim: Vector3? = nil
	if dist < DIRECT_RANGE and now >= (u.roadUntil or 0) and inSight(here, tpos) then
		local spot = tpos + tvel * LEAD
		local role = (u.role - 1) % 4 + 1 -- (5 and 6 as 1 and 2)
		-- (5 and 6 had 1's and 2's exact spots: two cars pulled to one point pushed one up onto the other)
		if u.role == 5 then
			spot += -fwd * 9 - right * 4 -- rams from behind on the left
		elseif u.role == 6 then
			spot += fwd * 44 + right * 5 -- cuts in further ahead
		elseif role == 2 then
			spot += fwd * 28 -- cut in ahead
		elseif role == 3 then
			spot += -right * 5 + fwd * 4
		elseif role == 4 then
			spot += right * 5 + fwd * 4
		end
		aim = if groundBetween(here, spot) then spot else nil
	end
	if aim then
		local g = ground(aim)
		d:setPath(if groundBetween(g, g + fwd * 40) then { g, g + fwd * 40 } else { g })
		local tspeed = flat(tvel).Magnitude
		u.direct = true
		u.want = math.clamp(tspeed + (if dist > 25 then 18 else 6), 20, MAX_SPEED)
	else
		-- the roads: a route is kept ROUTE_KEEP s unless the target has gone well off its end (re-routing every plan flipped
		-- between two ways and the car kept turning round). Along the road from where it is (RoadGraph.path: from node to
		-- node it cut off curves, through the corner building, 2026-12-22 evening)
		if u.direct or not u.goal or (tpos - (u.goal :: Vector3)).Magnitude > 60 or now >= (u.routeUntil or 0) or d:left() < 5 then
			local line = RoadGraph.path(graph, here, tpos, u.car:GetPivot().LookVector)
			u.car:SetAttribute("Routed", line ~= nil)
			if line then
				d:setPath(RoadGraph.cut(line, 14, 0))
			end
			u.goal = tpos
			u.routeUntil = now + ROUTE_KEEP
		end
		u.direct = false
		u.want = ROAD_SPEED
	end
	u.replanAt = now + REPLAN
end

-- away along the roads (cleared, or its target gone)
local function leave(u: Unit)
	u.mode = "leave"
	siren(u.car, false)
	u.car:SetAttribute("Siren", nil)
	if u.driver.loose then
		return
	end
	local here = u.car:GetPivot()
	local far, farD = graph.nodes[1], -1
	for _ = 1, 8 do
		local n = graph.nodes[math.random(#graph.nodes)]
		local dd = (n.pos - here.Position).Magnitude
		if dd > farD then
			far, farD = n, dd
		end
	end
	local line = RoadGraph.path(graph, here.Position, far.pos, here.LookVector)
	if line then
		u.driver:setPath(RoadGraph.cut(line, 16, 0))
	end
	u.stopAt, u.direct = nil, false
	u.want = 40
end

------------------------------------------------------------------------------------------------ back in the car
-- May its officers get back in: standing on its wheels, not wrecked, not stolen, nobody else in it?
local function fit(u: Unit): boolean
	local chassis = u.car:FindFirstChild("Chassis") :: BasePart?
	if not (u.car.Parent and chassis) or u.car:GetAttribute("Wrecked") or u.car:GetAttribute("Stolen")
		or chassis.CFrame.UpVector.Y < 0.8 then
		return false
	end
	for _, name in SEATS do
		local seat = u.car:FindFirstChild(name) :: any
		local occupant = seat and seat.Occupant
		if seat and (seat:GetAttribute("HopBy") or (occupant and Players:GetPlayerFromCharacter(occupant.Parent))) then
			return false
		end
	end
	return true
end

-- An officer who is not getting in after all goes on as before.
local function letGoOf(o: Officer)
	if o.ai.boarding then
		o.ai.boarding, o.ai.moveLockUntil = nil, 0
	end
end

-- Nobody gets back in (the car wrecked, stolen, tipped over).
local function callOff(u: Unit)
	u.board = nil
	for _, o in u.crew do
		letGoOf(o)
	end
end

-- A fresh driver for `u` where it stands: it was parked, or knocked off its line.
local function restart(u: Unit)
	if u.sim then
		u.sim:destroy()
		u.sim = nil
	end
	u.driver:destroy()
	local car = u.car
	local cf = car:GetPivot()
	-- (the ground right under it: `ground` looks from 12 studs up, a roof or a canopy over it)
	local hit = workspace:Raycast(cf.Position + Vector3.new(0, 1, 0), Vector3.new(0, -40, 0), groundParams)
	local at, look = if hit then hit.Position else ground(cf.Position), flat(cf.LookVector).Unit
	u.driver = CarDriver.new(car, u.template, { at, at + look * 10 })
	u.driver.hardy = true
	car:SetAttribute("Hardy", true)
	car:SetAttribute("Loose", nil)
	car:SetAttribute("PhysicsBy", nil)
	car:SetAttribute("Driven", true)
	u.outDone, u.stillSince, u.stuckSince, u.unseenSince, u.callAt, u.knockedAt = false, nil, nil, nil, nil, nil
	u.replanAt, u.goal, u.roadUntil = 0, nil, os.clock() + 4 -- (by road first: straight at them it got stuck)
end

-- Everyone who was coming is in (or out of time): the car drives off, after its target or away.
local function depart(u: Unit)
	local why = (u.board :: Board).why
	callOff(u)
	if #u.riders == 0 or not fit(u) then
		return
	end
	local wheel = nil
	for _, rider in u.riders do
		if rider.seat == "DriveSeat" then
			wheel = rider
		end
	end
	if not wheel then -- (the one at the wheel never made it)
		wheel = u.riders[1]
		if wheel.person then
			wheel.person:Destroy()
		end
		wheel.seat = "DriveSeat"
		seatRider(u, wheel)
	end
	local car = u.car
	u.restarts = 0
	for _, side in { "L", "R", "RearL", "RearR" } do
		car:SetAttribute("Door" .. side, nil)
	end
	restart(u)
	if why == "chase" then
		u.mode = "chase"
		siren(car, true)
	else
		leave(u)
	end
end

-- `o` stands at its door: in through it, and the one with a brain becomes the one sat there again.
local function getIn(u: Unit, o: Officer, seatName: string)
	local ai, board = o.ai, u.board
	o.inside = true
	local seat = u.car:FindFirstChild(seatName) :: BasePart
	local _, side = SeatHop.wayIn(seat)
	local ok = if side then SeatHop.npcEnter(ai, seat) else true
	if ok and u.board == board and fit(u) and not ai.destroyed and ai.humanoid.Health > 0 then
		local weld = seat:FindFirstChild("SeatWeld")
		if weld then
			weld:Destroy()
		end
		local i = table.find(u.crew, o)
		if i then
			table.remove(u.crew, i)
		end
		ai:destroy()
		seatRider(u, { seat = seatName, template = o.template, squad = o.squad, sent = o.sent })
	else
		letGoOf(o)
		if ok then
			ai.humanoid.Sit = false -- (stolen, wrecked or called off while they got in)
		end
	end
	if side then
		SeatHop.swingDoor(u.car, side, false, SeatHop.SHUT_AT)
	end
	o.inside = false
	if board then
		board.left -= 1
	end
end

-- `o` walks back to its door and gets in, its own thinking held meanwhile (moveLockUntil, as Crew.CrewService's boarding: left
-- to it, an officer who had been shot at went on shooting and nobody gave chase, 2026-12-22 evening Play check). Hurt on
-- its way to leave, or knocked down, it is let go of again.
local function walkBack(u: Unit, o: Officer, seat: BasePart, why: string)
	local ai, b = o.ai, u.board
	local chassis = u.car:FindFirstChild("Chassis") :: BasePart
	local _, side, door = SeatHop.wayIn(seat)
	local health = ai.humanoid.Health
	ai.boarding = true
	ai:_setState("Patrol")
	ai:_clearPath()
	while u.board == b and not ai.destroyed and chassis.Parent do
		local hum = ai.humanoid
		if hum.Health <= 0 or (why == "leave" and hum.Health < health) or ai.character:GetAttribute("Downed")
			or ai.character:GetAttribute("IsRagdolled") then
			break
		end
		ai.moveLockUntil = os.clock() + 0.6
		local rel = if side and door then SeatHop.standAt(chassis, door, side) else CFrame.new(0, 0, chassis.Size.Z / 2 + 2.5)
		local spot = (chassis.CFrame * rel).Position
		if flat(spot - ai.rootPart.Position).Magnitude < 4 then
			getIn(u, o, seat.Name)
			return
		end
		ai:_followPath(ground(spot), if why == "chase" then ai.config.chaseSpeed else ai.config.walkSpeed, os.clock())
		if not ai.destroyed then
			ai:_updateLocomotionAnimation()
		end
		task.wait(0.15)
	end
	letGoOf(o)
	if b then
		b.left -= 1
	end
end

-- They walk back to their doors, the nearest to the wheel driving.
local function board(u: Unit, who: { Officer }, why: string, now: number)
	local wheel = (u.car:FindFirstChild("DriveSeat") :: BasePart).Position
	table.sort(who, function(a, b)
		return (a.ai.rootPart.Position - wheel).Magnitude < (b.ai.rootPart.Position - wheel).Magnitude
	end)
	u.board = { why = why, since = now, left = math.min(#who, #SEATS) }
	for i, o in who do
		local seatName = SEATS[i]
		local seat = seatName and u.car:FindFirstChild(seatName) :: BasePart?
		if not seat then
			break
		end
		task.spawn(walkBack, u, o, seat, why)
	end
end

-- A parked car's officers: let go of, or left behind by a target who drives off, they get back in.
local function tend(u: Unit, now: number)
	for i = #u.crew, 1, -1 do
		local ai = u.crew[i].ai
		if ai.destroyed or ai.state == "Dead" then
			table.remove(u.crew, i)
		end
	end
	local b = u.board
	if b then
		local busy = false
		for _, o in u.crew do
			busy = busy or o.inside == true
		end
		if not fit(u) then
			callOff(u)
		elseif b.left <= 0 or (#u.crew == 0 and not busy) or (now - b.since > BOARD_FOR and not busy) then
			depart(u)
		end
		return
	end
	if #u.crew == 0 or #u.riders > 0 or (u.restarts or 0) >= RESTARTS or not fit(u) then
		return
	end
	local at = u.car:GetPivot().Position
	local target = u.target
	local tcar = target and target.Parent and starsOf(target) >= 1 and carOf(target)
	local gone = tcar and flat(tcar:GetPivot().Position - at).Magnitude > CHASE_FROM
	local leaving, near = {}, {}
	for _, o in u.crew do
		local d = flat(o.ai.rootPart.Position - at).Magnitude
		local can = os.clock() >= (o.ai.moveLockUntil or 0) and not o.ai.character:GetAttribute("Downed")
			and not o.ai.character:GetAttribute("IsRagdolled")
		if PoliceDispatcher.isLeaving(o.ai) then
			if can and d < WALK_BACK then
				table.insert(leaving, o)
			end
		elseif not gone or not can or d > WALK_BACK_CHASE then
			return -- (someone still has work here: the car waits for them)
		else
			table.insert(near, o)
		end
	end
	if #near > 0 then
		board(u, near, "chase", now)
	elseif #leaving > 0 then
		board(u, leaving, "leave", now)
	end
end

-- knocked loose or parked: its suspension holds it while it rolls to a stop, then it is anchored
local function settle(u: Unit, dt: number, now: number)
	local chassis = u.car:FindFirstChild("Chassis") :: BasePart?
	if not chassis or chassis.Anchored then
		return
	end
	if u.car:GetAttribute("PhysicsBy") then
		-- a player's client runs it and steps its suspension (VehicleClient): only watch it come to rest
		if chassis.AssemblyLinearVelocity.Magnitude < 0.5 then
			u.stillSince = u.stillSince or now
			if now - (u.stillSince :: number) > 2 then
				Placement.park(u.car) -- (on the ground: never anchored in the air)
				u.car:SetAttribute("PhysicsBy", nil)
			end
		else
			u.stillSince = nil
		end
		return
	end
	if not u.sim then
		local ok, sim = pcall(Chassis.new, u.car)
		u.sim = if ok then sim else nil
		if not u.sim then
			return
		end
	end
	-- (a car wedged into another one or a wall: the springs threw one parked car at 155 to 367 studs/s; it is stopped and
	-- set down on the ground under it, not frozen in the air)
	if chassis.AssemblyLinearVelocity.Magnitude > FLUNG then
		u.sim:destroy()
		u.sim = nil
		Placement.park(u.car)
		return
	end
	u.sim:step(dt, 0, 0, true, false)
	if chassis.AssemblyLinearVelocity.Magnitude < 0.5 then
		u.stillSince = u.stillSince or now
		if now - (u.stillSince :: number) > 2 then
			u.sim:destroy()
			u.sim = nil
			Placement.park(u.car)
		end
	else
		u.stillSince = nil
	end
end

local function step(u: Unit, dt: number, now: number, roots: { BasePart })
	local d = u.driver
	local player = u.target
	local wanted = player ~= nil and player.Parent ~= nil and starsOf(player) >= u.minStars and rootOf(player) ~= nil
	if u.mode == "block" then
		-- parked across the road, held on its spot (its movers) until a hard enough ram knocks it loose
		if d.loose then
			settle(u, dt, now)
		else
			d.speed = 0
			d:step(dt)
		end
		u.car:SetAttribute("Mode", "block")
		return
	end
	if (u.mode == "chase" or u.mode == "pullup") and not wanted then
		leave(u)
	end
	if d.loose and u.mode ~= "parked" then
		-- knocked off its line, or wedged. Still on its way there, or driving off: it sets off again once it has rolled out
		-- (2026-12-22 evening, Play check: a crew got out 420 studs away, a leaving one a few studs on)
		local root = player and rootOf(player)
		local onWay = u.mode == "leave" or (root ~= nil and flat(root.Position - u.car:GetPivot().Position).Magnitude > ON_WAY)
		if not (onWay and #u.riders > 0 and (u.restarts or 0) < RESTARTS) then
			u.mode = "parked"
		else
			u.knockedAt = u.knockedAt or now
			local v = d.chassis.AssemblyLinearVelocity.Magnitude
			if (v < 4 or now - (u.knockedAt :: number) > KNOCKED_FOR) and d.chassis.CFrame.UpVector.Y > 0.8
				and not CarDriver.onTopOf(u.car) then
				u.restarts = (u.restarts or 0) + 1
				local leaving = u.mode == "leave"
				restart(u)
				if leaving then
					leave(u)
				else
					u.mode = "chase"
				end
			elseif now - (u.knockedAt :: number) > KNOCKED_FOR * 2 then
				u.mode = "parked"
			else
				settle(u, dt, now)
			end
			return
		end
	end
	if d.loose then
		u.car:SetAttribute("Mode", u.mode)
		-- (knocked loose: once it has rolled out, KNOCKED_FOR s at most)
		u.knockedAt = u.knockedAt or now
		if d.chassis.AssemblyLinearVelocity.Magnitude < 4 or now - (u.knockedAt :: number) > KNOCKED_FOR then
			getOut(u)
		end
		settle(u, dt, now)
		if u.mode == "parked" and now >= (u.tendAt or 0) then
			u.tendAt = now + 0.4
			tend(u, now)
		end
		return
	end
	if u.mode == "chase" then
		local root = rootOf(player :: Player) :: BasePart
		local tcar = carOf(player :: Player)
		local tchassis = tcar and tcar:FindFirstChild("Chassis") :: BasePart?
		local distance = flat(root.Position - u.car:GetPivot().Position).Magnitude
		local boxed = tchassis ~= nil and distance < BOX_RANGE and flat(tchassis.AssemblyLinearVelocity).Magnitude < STILL
		if not tchassis then
			-- on foot: the kerb nearest them; the last stretch is kept to
			if now >= u.replanAt then
				toKerb(u, now)
			end
			if u.callAt and d:left() < 30 then
				u.mode = "pullup"
			end
		elseif boxed then
			-- boxed in: pull up at a free spot beside them, then the officers get out
			u.mode = "pullup"
			local stop = freeSpot(root.Position, u.car:GetPivot().Position, u)
			u.stopAt = stop
			d:setPath({ stop })
			u.want = 25
		elseif now >= u.replanAt then
			plan(u, now, tchassis)
		end
	elseif u.mode == "pullup" then
		local tcar = carOf(player :: Player)
		if tcar and flat(tcar:GetPivot().Position - u.car:GetPivot().Position).Magnitude > CHASE_FROM then
			u.mode, u.replanAt = "chase", 0 -- (they got into a car and drove off meanwhile)
		elseif d:left() < 1 and d.speed < 1 then
			u.mode = "parked"
			d:letGo()
			getOut(u)
		end
		-- (something in the way of the stop: it parks where it is after STUCK_FOR, below)
	end
	-- speed: what the plan wants, slower in bends on the roads, to a stop at the end of a planned route
	local want = u.want or ROAD_SPEED
	if not u.direct then
		local _, a = d:sample(d.s)
		local _, b = d:sample(d.s + 22)
		if a:Dot(b) < 0.9 then
			want = math.min(want, BEND_SPEED)
		end
	end
	if u.mode ~= "chase" or not u.direct then
		want = math.min(want, math.sqrt(2 * BRAKE * 0.5 * math.max(d:left() - 0.5, 0)))
	end
	-- a car or a person ahead on the road: past it on the free side, its own first (odd roles the left, even the right: two
	-- police cars in line used to wait behind each other for good), and slower until it is out from behind it; with
	-- neither side free it holds back (2026-12-22 evening, Play check: it went at them at 70 and rode up onto their roofs)
	local kind = d:blocked(6 + d.speed * 0.6)
	local behind = false
	if kind ~= "car" and kind ~= "person" then
		u.side = nil
	elseif now >= (u.sideAt or 0) then
		u.sideAt = now + 0.4
		local own = if u.role % 2 == 1 then -12 else 12
		local was = u.side or own
		u.side = nil
		for _, side in { was, -was } do
			if not d:blocked(10 + d.speed * 0.5, nil, side - d.lateral) then
				u.side = side
				break
			end
		end
	end
	if kind == "car" then
		behind = u.side == nil or math.abs(d.lateral - u.side) > 5
	end
	-- a player on foot in its way: it stops for them, and there its officers get out
	if kind == "player" and u.mode ~= "leave" and player and not carOf(player) then
		want = 0
		if d.speed < 1 then
			u.mode = "parked"
			d:letGo()
			return
		end
	elseif u.mode == "leave" then
		if d:left() < 5 then
			leave(u) -- (still in sight at the end of its way: on to somewhere else)
		end
	end
	if behind then
		want = math.min(want, if u.side then 24 else 10)
	end
	if u.side then
		d.lateral += math.clamp(u.side - d.lateral, -16 * dt, 16 * dt)
	else
		d.lateral += math.clamp(0 - d.lateral, -8 * dt, 8 * dt)
	end
	d.speed += math.clamp(want - d.speed, -BRAKE * dt, ACCEL * dt)
	d:step(dt)
	d:trim()
	-- wedged (it wants to go and has not moved for STUCK_FOR s): it parks and its officer gets out on foot
	local chassis = d.chassis
	if want > 10 and chassis.AssemblyLinearVelocity.Magnitude < 2 then
		u.stuckSince = u.stuckSince or now
		if now - (u.stuckSince :: number) > STUCK_FOR then
			d:letGo() -- (parks, or sets off again: above)
		end
	else
		u.stuckSince = nil
	end
	-- (read by tests and the admin view: what the car is doing)
	u.car:SetAttribute("Mode", u.mode .. (if u.direct then " direct" else ""))
	u.car:SetAttribute("Want", math.floor(want))
	u.car:SetAttribute("Left", math.floor(d:left()))
	u.car:SetAttribute("Ahead", kind)
	-- the gunner: a burst while the target drives in range, in sight and on his window's side
	local g = u.gunner
	if g and u.mode == "chase" and u.direct and now >= g.nextAt and player and starsOf(player) >= SHOOT_STARS and carOf(player) then
		local root = rootOf(player)
		if root then
			local to = root.Position - chassis.Position
			if flat(to).Magnitude < SHOOT_RANGE and to:Dot(chassis.CFrame.RightVector) * g.side > -2
				and inSight(chassis.Position, root.Position) then
				shoot(u, now, root)
			end
		end
	end
end

-- A roadblock ahead of `player` (driving fast): on a straight road along the way they head, BLOCK_MIN to BLOCK_MAX
-- studs on, out of every player's sight if a spot is; two cars across it, noses in and toward them, two officers on
-- foot behind (PoliceDispatcher.spawnBackup, while there is room under its cap).
local blockAt: { [Player]: number } = {}
local function placeBlock(player: Player, roots: { BasePart }): boolean
	local car = carOf(player)
	local chassis = car and car:FindFirstChild("Chassis") :: BasePart?
	if not chassis then
		return false
	end
	local v = flat(chassis.AssemblyLinearVelocity)
	if v.Magnitude < 25 then
		return false
	end
	local fwd, pos = v.Unit, chassis.Position
	local best: Vector3?, bestDir: Vector3?, bestScore = nil, nil, math.huge
	for _, e in graph.edges do
		if e.curved or e.len < 60 then
			continue
		end
		local dir = flat(e.pts[#e.pts] - e.pts[1])
		if dir.Magnitude < 1 or math.abs(dir.Unit:Dot(fwd)) < 0.9 then
			continue
		end
		for _, t in { 0.3, 0.5, 0.7 } do
			local p = RoadGraph.pointOn(graph, e, t)
			local to = flat(p - pos)
			local dist = to.Magnitude
			if dist < BLOCK_MIN or dist > BLOCK_MAX or to.Unit:Dot(fwd) < BLOCK_TOWARD then
				continue
			end
			-- (nearest their line wins; never where someone sees it appear, unless FAR_SEEN studs off: 2026-12-22 evening)
			if dist < FAR_SEEN and PolicePatrols.seenByAny(p, roots) then
				continue
			end
			local score = (to - fwd * to:Dot(fwd)).Magnitude
			if score < bestScore then
				best, bestDir, bestScore = p, dir.Unit, score
			end
		end
	end
	if not (best and bestDir) or bestScore > 70 then
		return false
	end
	local toward = if bestDir:Dot(fwd) > 0 then -bestDir else bestDir -- back the way they come
	local across = Vector3.yAxis:Cross(bestDir).Unit
	for _, side in { -1, 1 } do
		local at = ground(best + across * side * 10)
		local face = (-across * side + toward * 0.35).Unit
		newUnit(player, at, at + face * 10, 0, "block", templateFor(player, 0), MIN_STARS, {})
		if (PoliceDispatcher.room() or 0) > 0 then
			pcall(PoliceDispatcher.spawnBackup, "Police", ground(at - toward * 8) + Vector3.new(0, 3, 0), player)
		end
	end
	return true
end
Players.PlayerRemoving:Connect(function(p)
	blockAt[p] = nil
end)

-- A car for `player` sets off: with `n` officers of `crew` (PoliceDispatcher's: a squad's, or radio backup), or a chase car
-- of its own (`crew` nil: an officer at the wheel, and the side roles' gunner). False when no road or no room for it.
-- `onOut(ai)`: called with each of them as they get out.
local function sendCar(player: Player, crew: string?, n: number, squad: boolean, roots: { BasePart }, onOut: ((any) -> ())?): boolean
	local goal = PoliceDispatcher.callPosition(player)
	if not goal or not makeRoom(roots) then
		return false
	end
	local driving = carOf(player) ~= nil
	local line = roadSpawn(goal, roots, (if driving then CHASE_LEN else ARRIVE_LEN) + FOLLOW_GAP * countFor(player))
	if not line then
		return false
	end
	local role = freeRole(player)
	local seats = { "DriveSeat" }
	if GUNNER_SEAT[role] then
		table.insert(seats, GUNNER_SEAT[role])
		n = if crew then n else 2
	end
	for _, name in SEATS do
		if not table.find(seats, name) then
			table.insert(seats, name)
		end
	end
	local aboard: { Rider } = {}
	for i = 1, math.min(n, #seats) do
		table.insert(aboard, { seat = seats[i], template = crew or "Police", squad = squad, sent = crew ~= nil, onOut = onOut })
	end
	local u = newUnit(player, line[1], line[2], role, "chase", templateFor(player, role, crew), if crew then 1 else MIN_STARS, aboard)
	u.driver.speed = 40 -- (already on its way)
	return true
end

-- PoliceDispatcher's officers come and go in these cars (its header, `setCarrier`).
local function riding(match: (Unit, Rider) -> ()): ()
	for _, u in units do
		if u.mode ~= "leave" and not u.car:GetAttribute("Wrecked") and not u.car:GetAttribute("Stolen") then
			for _, rider in u.riders do
				match(u, rider)
			end
		end
	end
end
PoliceDispatcher.setCarrier({
	send = function(player: Player, template: string, n: number, squad: boolean, onOut: ((any) -> ())?): boolean
		return sendCar(player, template, n, squad, playerRoots(), onOut)
	end,
	aboard = function(player: Player): (number, number)
		local police, armed = 0, 0
		riding(function(u, rider)
			if u.target == player and rider.squad then
				if rider.template == "Armed Police" then
					armed += 1
				else
					police += 1
				end
			end
		end)
		return police, armed
	end,
	total = function(): number
		local n = 0
		riding(function(_, rider)
			n += if rider.sent then 1 else 0
		end)
		return n
	end,
	sees = function(_: Player, at: Vector3, range: number): boolean
		for _, u in units do
			if #u.riders > 0 and u.mode ~= "leave" and not u.car:GetAttribute("Wrecked") then
				local from = u.car:GetPivot().Position
				if (from - at).Magnitude <= range and inSight(from, at) then
					return true
				end
			end
		end
		return false
	end,
})

local spawnT = 0
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	local roots = playerRoots()
	for i = #units, 1, -1 do
		local u = units[i]
		if u.car:GetAttribute("Stolen") then
			-- (2026-12-21 night) stolen (ServerScriptService.Vehicles.Carjack): no longer a unit, the thief's; its officer
			-- is Carjack's to pull out
			callOff(u)
			table.remove(units, i)
			u.driver:destroy()
			if u.sim then
				u.sim:destroy()
			end
			continue
		end
		if not u.car.Parent then
			table.remove(units, i)
			u.driver:destroy()
			continue
		end
		if u.car:GetAttribute("Wrecked") then
			callOff(u)
			if not u.driver.loose then
				u.driver:letGo()
			end
			continue
		end
		-- (its physics with the nearest player driving: rams on them are worked out on their machine, CarDriver.handTo)
		u.handT = (u.handT or 0) - dt
		if u.handT <= 0 then
			u.handT = 0.25
			u.driver:handTo(CarDriver.nearestDriver(u.car:GetPivot().Position))
		end
		if u.car:GetPivot().Position.Y < FALLEN then
			remove(u)
			continue
		end
		-- (one car's trouble never stops the others: 2026-12-22 evening, Play check: an error in one froze them all)
		local ok, err = pcall(step, u, dt, now, roots)
		if not ok then
			warn("[PoliceCars] " .. tostring(err))
			remove(u)
			continue
		end
		lean(u, now)
		-- (twice a second: a loose or parked car resting on another car slides off it)
		if u.driver.loose and now >= (u.stackCheckAt or 0) then
			u.stackCheckAt = now + 0.5
			unstack(u)
		end
		if u.mode == "block" or u.mode == "leave" or isEmpty(u) then
			local at = u.car:GetPivot().Position
			local stillWanted = u.target and u.target.Parent and starsOf(u.target) >= 1
			if PolicePatrols.seenByAny(at, roots) then -- (never gone before someone's eyes)
				u.unseenSince = nil
			else
				u.unseenSince = u.unseenSince or now
				if now - (u.unseenSince :: number) > (if stillWanted then GONE_UNSEEN else 6) then
					remove(u)
				end
			end
		end
	end
	spawnT -= dt
	if spawnT > 0 then
		return
	end
	spawnT = 0.5
	for _, player in Players:GetPlayers() do
		local want = CARS_AT[math.clamp(starsOf(player), 0, 5)] or 0
		local tcar = want > 0 and carOf(player)
		if tcar and countFor(player) + besideThem(player, tcar:GetPivot().Position) < want then
			sendCar(player, nil, 1, false, roots)
		end
		if starsOf(player) >= BLOCK_STARS and tcar and #units + 2 <= CAP and os.clock() >= (blockAt[player] or 0) then
			if placeBlock(player, roots) then
				blockAt[player] = os.clock() + BLOCK_EVERY
			else
				blockAt[player] = os.clock() + 2
			end
		end
	end
end)

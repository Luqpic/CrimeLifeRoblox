--!strict
-- PoliceCars (2026-12-04, developer: Criminal Life's car system; pickers "Police car chases" and "Only at 3+ stars": police
-- cars chase, ram and box in a wanted player who is driving; 2 cars at 3 stars, 3 at 4, 4 at 5; leave the car and the
-- officers get out on foot). Our own build on CarDriver and RoadGraph; officers on foot stay PoliceDispatcher's.
--   who      a player with WantedStars MIN_STARS+ sitting in a car (any seat); CARS_AT[stars] cars each, CAP over the
--            server (2026-12-05, developer: "their police chase is more chaotic"; picker "More cars, earlier": 1 car at
--            2 stars, 3 at 3, 4 at 4, 6 at 5; roles 5 and 6 ram and cut in like 1 and 2)
--   spawn    on the road network SPAWN_MIN to SPAWN_MAX studs from them, out of every player's sight when nearer than
--            SPAWN_UNSEEN; a Cruiser in black with a red and blue light bar, a siren, an officer at the wheel
--   chase    along the roads' centre lines (clear of both traffic lanes) to the road nearest the target, re-planned
--            every REPLAN s; within DIRECT_RANGE and in sight, straight at them, each car its own role: 1 rams them,
--            2 cuts in ahead, 3 and 4 hit their sides (boxing them in). Faster than traffic, slower round bends.
--   on foot  the target out of the car: the cars pull up beside them and their officers get out (spawnBackup: they
--            leave once the player is clear); the parked car stays, siren on, until nobody sees it. Also a target
--            whose car stands still (under STILL studs/s) within BOX_RANGE: boxed in, the car pulls up and the officer
--            gets out. Each pull-up stops at a free spot round the target (`freeSpot`: no car within SPOT_CLEAR)
--            (2026-12-05, developer: "The police cars would sometimes stack on top of each other"; measured: 10 cars
--            parked round a stopped target and the next one drove up onto two of them and stayed 5 studs up)
--   stacked  a loose or parked car found resting on another car slides off it (`unstack`, CarDriver.onTopOf)
--   clear    under 3 stars, the target gone or dead: siren off, back onto the roads, away; gone once out of sight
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
local CarHealth = require(ServerScriptService:WaitForChild("Vehicles"):WaitForChild("CarHealth")) :: any
local PolicePatrols = require(ServerScriptService:WaitForChild("Wanted"):WaitForChild("PolicePatrols")) :: any
local PoliceDispatcher = require(ServerScriptService.Wanted:WaitForChild("PoliceDispatcher")) :: any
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
local BLOCK_MIN, BLOCK_MAX = 170, 320
local BLOCK_TOWARD = 0.85 -- (cosine: about 30 degrees either side of the way they head)
local SPAWN_MIN, SPAWN_MAX, SPAWN_UNSEEN = 180, 340, 230
local ROAD_SPEED, BEND_SPEED, MAX_SPEED = 70, 30, 92 -- studs/s
local ACCEL, BRAKE = 30, 60
local DIRECT_RANGE = 110
local REPLAN = 0.3
local ROUTE_KEEP = 2.5
local LEAD = 0.45 -- s ahead of the target's motion the cars aim
local OUT_RANGE = 60 -- studs: a car this near a target on foot pulls up and its officer gets out
local BOX_RANGE, STILL = 45, 4 -- studs, studs/s: a target's car this near and this slow is boxed in (pull up, get out)
local SPOT_CLEAR = 9 -- studs from any car (or another pull-up's stop) a pull-up spot must be
local FOOT_SPEED = 30 -- studs/s at most toward a target on foot
local STUCK_FOR = 4
local FLUNG = 120 -- studs/s: a parked car going faster than this is stopped where it is
local GONE_UNSEEN = 20 -- s a parked or leaving car stays once nobody sees it
local SIREN_ID = HouseSounds.SirenLoop -- (was Creator Store "NYPD Rumbler Police Siren (LOOP)")

local graph = RoadGraph.fromMap()
local folder = workspace:FindFirstChild("PoliceCars") or Instance.new("Folder")
folder.Name = "PoliceCars"
folder.Parent = workspace
local cars = ReplicatedStorage.Vehicles:WaitForChild("Cars")
local officerTemplate = ServerStorage:WaitForChild("EnemyTemplates"):WaitForChild("Police") :: Model

type Unit = {
	car: Model, driver: any, person: Model?, target: Player?, role: number, mode: string, replanAt: number,
	unseenSince: number?, sim: any?, stillSince: number?, outDone: boolean?, direct: boolean?, want: number?,
	goal: number?, routeUntil: number?, stuckSince: number?, handT: number?, gunner: Gunner?, leanUntil: number?,
	stopAt: Vector3?, stackCheckAt: number?,
}
type Gunner = {
	person: Model, tool: Tool, seat: Seat, side: number, nextAt: number, out: boolean?,
	aimTrack: AnimationTrack?, shootTrack: AnimationTrack?, leaning: boolean?,
}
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

local sightParams = RaycastParams.new()
sightParams.FilterType = Enum.RaycastFilterType.Include
sightParams.FilterDescendantsInstances = { workspace.Map }
local function inSight(from: Vector3, to: Vector3): boolean
	local up = Vector3.new(0, 3, 0)
	return workspace:Raycast(from + up, (to + up) - (from + up), sightParams) == nil
end

-- the look: the police cars' own livery and light bar (2026-12-10, built in Blender: LightBar.Red / .Blue, which
-- VehicleFX flashes), else two lights on the roof; a looped siren
local function dress(car: Model)
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	if car:FindFirstChild("LightBar") then
		local siren = Instance.new("Sound")
		siren.Name = "Siren"
		siren.SoundId = SIREN_ID
		siren.Looped = true
		siren.Volume = 0.45
		siren.RollOffMinDistance = 20
		siren.RollOffMaxDistance = 320
		siren.Parent = chassis
		siren:Play()
		car:SetAttribute("Siren", true)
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
	local siren = Instance.new("Sound")
	siren.Name = "Siren"
	siren.SoundId = SIREN_ID
	siren.Looped = true
	siren.Volume = 0.45
	siren.RollOffMinDistance = 20
	siren.RollOffMaxDistance = 320
	siren.Parent = chassis
	siren:Play()
	car:SetAttribute("Siren", true)
end

local SIT_ID = Catalog.SIT_ID
-- An officer sat in `seatName` (no brain, no collisions, not hit by rays: shoot the car), named for DeathCause ("... BY
-- THE POLICE"); his gun only when `armed`.
local function seatPerson(u: Unit, seatName: string, name: string, armed: boolean): (Model?, Humanoid?, Animator?)
	local seat = u.car:FindFirstChild(seatName)
	if not (seat and (seat:IsA("Seat") or seat:IsA("VehicleSeat"))) then
		return nil, nil, nil
	end
	local person = officerTemplate:Clone()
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
	person:SetAttribute("EnemyTemplate", officerTemplate.Name)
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

local function seatOfficer(u: Unit)
	u.person = seatPerson(u, "DriveSeat", "Driver", false)
end

-- The side cars' gunner, on the seat whose window faces the target (GUNNER_SEAT), with the template's gun at its
-- template's damage (EnemyRig's DamageOverride).
local function seatGunner(u: Unit)
	local seatName = GUNNER_SEAT[u.role]
	if not seatName then
		return
	end
	local person, _, animator = seatPerson(u, seatName, "Gunner", true)
	local tool = person and person:FindFirstChildOfClass("Tool")
	local seat = u.car:FindFirstChild(seatName) :: Seat?
	local chassis = u.car:FindFirstChild("Chassis") :: BasePart?
	if not (person and tool and seat and chassis and animator) then
		return
	end
	tool:SetAttribute(BlasterConstants.DAMAGE_ATTRIBUTE, officerTemplate:GetAttribute("DamageOverride") or 9)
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

local function countFor(player: Player): number
	local n = 0
	for _, u in units do
		if u.target == player and u.mode == "chase" then
			n += 1
		end
	end
	return n
end

local function freeRole(player: Player): number
	local taken = {}
	for _, u in units do
		if u.target == player and u.mode == "chase" then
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
local function templateFor(player: Player, role: number): Model
	local stars = starsOf(player)
	local key = if stars >= 5 and role <= 2 then "SWAT"
		elseif role == 3 or role == 4 then "PoliceSUV"
		elseif role == 2 then "PoliceUnmarked"
		else "PoliceCruiser"
	return cars:WaitForChild(key) :: Model
end

-- A police car at `at` facing `toward`, its officer at the wheel (and a gunner by role), chasing `player` in `mode`.
local function newUnit(player: Player, at: Vector3, toward: Vector3, role: number, mode: string, crewed: boolean): Unit
	local template = templateFor(player, role)
	local car = template:Clone()
	car.Name = "PoliceCar"
	dress(car)
	car:SetAttribute("Police", true)
	car:SetAttribute("Driven", true)
	car.Parent = folder
	CollectionService:AddTag(car, "NpcCar")
	local u: Unit = {
		car = car, driver = CarDriver.new(car, template, { at, toward }), person = nil, target = player,
		role = role, mode = mode, replanAt = 0, unseenSince = nil,
	}
	CarHealth.setup(car)
	if crewed then
		u.driver.hardy = true
		car:SetAttribute("Hardy", true) -- (CarCrashClient: never let go on a hit)
		seatOfficer(u)
		seatGunner(u)
	else
		u.outDone = true
	end
	table.insert(units, u)
	return u
end

local function spawnFor(player: Player, roots: { BasePart }): boolean
	local target = rootOf(player)
	if not target then
		return false
	end
	for _ = 1, 40 do
		local e = graph.edges[math.random(#graph.edges)]
		if e.len < 40 then
			continue
		end
		local at = RoadGraph.pointOn(graph, e, 0.2 + math.random() * 0.6)
		local d = (at - target.Position).Magnitude
		local nearest = math.huge
		for _, r in roots do
			nearest = math.min(nearest, (r.Position - at).Magnitude)
		end
		if d < SPAWN_MIN or d > SPAWN_MAX or nearest < SPAWN_MIN * 0.8
			or (nearest < SPAWN_UNSEEN and PolicePatrols.seenByAny(at, roots)) then
			continue
		end
		local crowded = false
		for _, tag in { "NpcCar", "PlayerCar" } do
			for _, other in CollectionService:GetTagged(tag) do
				if other:IsA("Model") and (other:GetPivot().Position - at).Magnitude < 30 then
					crowded = true
				end
			end
		end
		if crowded then
			continue
		end
		-- facing the target along the road
		local ahead = RoadGraph.pointOn(graph, e, 0.95)
		local back = RoadGraph.pointOn(graph, e, 0.05)
		local toward = if (ahead - target.Position).Magnitude < (back - target.Position).Magnitude then ahead else back
		newUnit(player, at, toward, freeRole(player), "chase", true)
		return true
	end
	return false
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

-- The officer at the wheel gets out (the visible one becomes PoliceDispatcher's officer on foot at the door).
local function getOut(u: Unit)
	if u.outDone then
		return
	end
	u.outDone = true
	-- (2026-12-19, the front doors) the driver's door swings open as the officer gets out, and is left open, as at a stop
	if u.car:FindFirstChild("DoorL") then
		u.car:SetAttribute("DoorL", true)
	end
	local chassis = u.car:FindFirstChild("Chassis") :: BasePart?
	if u.person then
		u.person:Destroy()
		u.person = nil
	end
	if not chassis or not u.target or starsOf(u.target) < MIN_STARS or (PoliceDispatcher.room() or 0) <= 0 then
		return
	end
	local door = chassis.CFrame * CFrame.new(-chassis.Size.X / 2 - 2.5, 0, -1)
	pcall(PoliceDispatcher.spawnBackup, "Police", ground(door.Position) + Vector3.new(0, 3, 0), u.target)
end

-- A stop round `center` for a pull-up coming from `from`: on the near side first, then round, then further out; no car
-- (or another unit's stop) within SPOT_CLEAR.
local function freeSpot(center: Vector3, from: Vector3, me: Unit): Vector3
	local base = flat(from - center)
	base = if base.Magnitude > 0.1 then base.Unit else Vector3.new(1, 0, 0)
	local function clear(p: Vector3): boolean
		for _, tag in { "NpcCar", "PlayerCar" } do
			for _, other in CollectionService:GetTagged(tag) do
				if other ~= me.car and other:IsA("Model") and flat(other:GetPivot().Position - p).Magnitude < SPOT_CLEAR then
					return false
				end
			end
		end
		for _, u in units do
			if u ~= me and u.stopAt and flat(u.stopAt - p).Magnitude < SPOT_CLEAR then
				return false
			end
		end
		return true
	end
	for _, r in { 14, 21, 28 } do
		for _, deg in { 0, 35, -35, 70, -70, 110, -110, 150, -150, 180 } do
			local p = ground(center + (CFrame.Angles(0, math.rad(deg), 0) * base) * r)
			if clear(p) then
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

-- the plan for a chasing car: the roads to the target's road, or straight at its role's spot when near and in sight
local function plan(u: Unit, now: number)
	local player = u.target :: Player
	local root = rootOf(player)
	local d = u.driver
	if not root then
		return
	end
	local tcar = carOf(player)
	local tpos = if tcar then (tcar:FindFirstChild("Chassis") :: BasePart).Position else root.Position
	local tvel = if tcar then (tcar:FindFirstChild("Chassis") :: BasePart).AssemblyLinearVelocity else root.AssemblyLinearVelocity
	local here = u.car:GetPivot().Position
	local dist = flat(tpos - here).Magnitude
	local fwd = if flat(tvel).Magnitude > 4 then flat(tvel).Unit else flat(tpos - here).Unit
	local right = fwd:Cross(Vector3.yAxis)
	if dist < DIRECT_RANGE and inSight(here, tpos) then
		local aim = tpos + tvel * LEAD
		local role = (u.role - 1) % 4 + 1 -- (5 and 6 as 1 and 2)
		-- (5 and 6 had 1's and 2's exact spots: two cars pulled to one point pushed one up onto the other)
		if u.role == 5 then
			aim += -fwd * 9 - right * 4 -- rams from behind on the left
		elseif u.role == 6 then
			aim += fwd * 44 + right * 5 -- cuts in further ahead
		elseif role == 2 then
			aim += fwd * 28 -- cut in ahead
		elseif role == 3 then
			aim += -right * 5 + fwd * 4
		elseif role == 4 then
			aim += right * 5 + fwd * 4
		end
		local g = ground(aim)
		d:setPath({ g, g + fwd * 40 })
		local tspeed = flat(tvel).Magnitude
		u.direct = true
		u.want = math.clamp(tspeed + (if dist > 25 then 18 else 6), 20, MAX_SPEED)
		if not tcar then
			u.want = math.min(u.want, FOOT_SPEED) -- (a player on foot is pulled up on, not run down)
		end
	else
		-- the roads: a route is kept ROUTE_KEEP s unless the target moves to another node (re-routing every plan flipped
		-- between the nodes either side and the car kept turning round)
		local goal = RoadGraph.nearestNode(graph, tpos)
		if u.direct or goal.id ~= u.goal or now >= (u.routeUntil or 0) or d:left() < 5 then
			local line = RoadGraph.route(graph, RoadGraph.entryToward(graph, here, goal, u.car:GetPivot().LookVector), goal)
			u.car:SetAttribute("Routed", line ~= nil)
			if line then
				table.insert(line, ground(tpos))
				d:setPath(line)
			end
			u.goal = goal.id
			u.routeUntil = now + ROUTE_KEEP
		end
		u.direct = false
		u.want = ROAD_SPEED
	end
	u.replanAt = now + REPLAN
end

-- away from the players along the roads (cleared, or its target gone)
local function leave(u: Unit)
	u.mode = "leave"
	local siren = u.car:FindFirstChild("Chassis") and (u.car:FindFirstChild("Chassis") :: BasePart):FindFirstChild("Siren") :: Sound?
	if siren then
		siren:Stop()
	end
	u.car:SetAttribute("Siren", nil)
	if u.driver.loose then
		return
	end
	local here = u.car:GetPivot().Position
	local far, farD = graph.nodes[1], -1
	for _ = 1, 8 do
		local n = graph.nodes[math.random(#graph.nodes)]
		local dd = (n.pos - here).Magnitude
		if dd > farD then
			far, farD = n, dd
		end
	end
	local line = RoadGraph.route(graph, RoadGraph.entryToward(graph, here, far, u.car:GetPivot().LookVector), far)
	if line then
		u.driver:setPath(line)
	end
	u.want = 40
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
	local wanted = player ~= nil and player.Parent ~= nil and starsOf(player) >= MIN_STARS and rootOf(player) ~= nil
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
	if u.mode == "chase" and not wanted then
		leave(u)
	end
	if d.loose then
		if u.mode == "chase" or u.mode == "pullup" then
			u.mode = "parked"
		end
		u.car:SetAttribute("Mode", u.mode)
		getOut(u)
		settle(u, dt, now)
		return
	end
	if u.mode == "chase" then
		local root = rootOf(player :: Player) :: BasePart
		local tcar = carOf(player :: Player)
		local tchassis = tcar and tcar:FindFirstChild("Chassis") :: BasePart?
		local distance = flat(root.Position - u.car:GetPivot().Position).Magnitude
		local boxed = tchassis ~= nil and distance < BOX_RANGE and flat(tchassis.AssemblyLinearVelocity).Magnitude < STILL
		if (not tcar and distance < OUT_RANGE) or boxed then
			-- on foot and near, or boxed in: pull up at a free spot beside them, then the officer gets out
			u.mode = "pullup"
			local stop = freeSpot(root.Position, u.car:GetPivot().Position, u)
			u.stopAt = stop
			d:setPath({ stop })
			u.want = 25
		elseif now >= u.replanAt then
			plan(u, now)
		end
	elseif u.mode == "pullup" then
		if d:left() < 1 and d.speed < 1 then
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
	-- a car or a person ahead on the road: past it, odd roles on the left, even on the right (two police cars in line
	-- used to wait behind each other for good)
	local kind = d:blocked(6 + d.speed * 0.5)
	local side = if u.role % 2 == 1 then -12 else 12
	if kind == "car" or kind == "person" then
		d.lateral += math.clamp(side - d.lateral, -14 * dt, 14 * dt)
	else
		d.lateral += math.clamp(0 - d.lateral, -8 * dt, 8 * dt)
	end
	d.speed += math.clamp(want - d.speed, -BRAKE * dt, ACCEL * dt)
	d:step(dt)
	d:trim()
	-- wedged (it wants to go and has not moved for STUCK_FOR s): it parks and its officer gets out on foot
	local chassis = d.chassis
	if want > 10 and chassis.AssemblyLinearVelocity.Magnitude < 2 and (u.mode == "chase" or u.mode == "pullup") then
		u.stuckSince = u.stuckSince or now
		if now - (u.stuckSince :: number) > STUCK_FOR then
			u.mode = "parked"
			d:letGo()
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
			-- (nearest their line wins; a spot someone sees counts 40 studs worse)
			local score = (to - fwd * to:Dot(fwd)).Magnitude + (if PolicePatrols.seenByAny(p, roots) then 40 else 0)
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
		newUnit(player, at, at + face * 10, 0, "block", false)
		if (PoliceDispatcher.room() or 0) > 0 then
			pcall(PoliceDispatcher.spawnBackup, "Police", ground(at - toward * 8) + Vector3.new(0, 3, 0), player)
		end
	end
	return true
end
Players.PlayerRemoving:Connect(function(p)
	blockAt[p] = nil
end)

local spawnT = 0
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	local roots = playerRoots()
	for i = #units, 1, -1 do
		local u = units[i]
		if u.car:GetAttribute("Stolen") then
			-- (2026-12-21 night) stolen (ServerScriptService.Vehicles.Carjack): no longer a unit, the thief's; its officer
			-- is Carjack's to pull out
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
		step(u, dt, now, roots)
		lean(u, now)
		-- (twice a second: a loose or parked car resting on another car slides off it)
		if u.driver.loose and now >= (u.stackCheckAt or 0) then
			u.stackCheckAt = now + 0.5
			unstack(u)
		end
		if u.mode ~= "chase" and u.mode ~= "pullup" then
			local at = u.car:GetPivot().Position
			local stillWanted = u.target and u.target.Parent and starsOf(u.target) >= 1
			if PolicePatrols.seenByAny(at, roots) and stillWanted then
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
	local total = #units
	for _, player in Players:GetPlayers() do
		local want = CARS_AT[math.clamp(starsOf(player), 0, 5)] or 0
		if want > 0 and carOf(player) and total < CAP and countFor(player) < want then
			if spawnFor(player, roots) then
				total += 1
			end
		end
		if starsOf(player) >= BLOCK_STARS and carOf(player) and total + 2 <= CAP and os.clock() >= (blockAt[player] or 0) then
			if placeBlock(player, roots) then
				total += 2
				blockAt[player] = os.clock() + BLOCK_EVERY
			else
				blockAt[player] = os.clock() + 2
			end
		end
	end
end)

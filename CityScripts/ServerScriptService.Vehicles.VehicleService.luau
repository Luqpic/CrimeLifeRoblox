--!strict
-- Cars (2026-12-01; developer: "I want to add cars, we can reuse the system from OBT ... you can buy different cars and
-- you can spawn where you want"; picked "Cash only", "Near you, one car", OBT's full set). The server owns everything
-- that costs or persists: owned cars, paints, rims, underglows and upgrade levels (profile.Data.cars), every price,
-- and the spawn (re-checked with the same Placement test the client's ghost uses).
-- One car per player in workspace.PlayerCars, kept streamed to its owner. It spawns parked (anchored); its owner sits
-- in the DriveSeat (nobody else may), the car is unanchored and handed to the owner's client, which drives it with
-- OBT's Chassis (VehicleClient). Left alone and still for a few seconds, it is anchored again: a parked car costs no
-- physics.
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Vehicles = ReplicatedStorage:WaitForChild("Vehicles")
local Catalog = require(Vehicles:WaitForChild("Catalog"))
local CarLook = require(Vehicles:WaitForChild("CarLook"))
local Placement = require(Vehicles:WaitForChild("Placement"))
local ProfileGateway = require(ServerScriptService.Persistence.Scripts.ProfileGateway) :: any
local CarHealth = require(script.Parent:WaitForChild("CarHealth"))

local remotes = Vehicles:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = Vehicles
local request = remotes:FindFirstChild("Garage") or Instance.new("RemoteFunction")
request.Name = "Garage"
request.Parent = remotes

-- Boost and horn (2026-12-04, picker "Handling feel"): the driver's client says when it boosts (the flames and the
-- whoosh on everyone's screen, VehicleFX) and honks (H). Checked here: only a car's driver, at most 10 a second; shown
-- as the car attribute Boost and the Chassis' Horn sound, played by the server so everyone hears it.
local HORN_ID = HouseSounds.Horn -- (was OBT's horn)
local carState = remotes:FindFirstChild("CarState") or Instance.new("RemoteEvent")
carState.Name = "CarState"
carState.Parent = remotes
local stateBudget: { [Player]: { n: number, t: number } } = {}
local function horn(car: Model, on: boolean)
	local chassis = car:FindFirstChild("Chassis")
	if not chassis then
		return
	end
	local sound = chassis:FindFirstChild("Horn") :: Sound?
	if not sound then
		if not on then
			return
		end
		local s = Instance.new("Sound")
		s.Name = "Horn"
		s.SoundId = HORN_ID
		s.Looped = true
		s.Volume = 0.6
		s.RollOffMaxDistance = 220
		s.Parent = chassis
		sound = s
	end
	if on then
		(sound :: Sound):Play()
	else
		(sound :: Sound):Stop()
	end
end
local resetCar: (car: Model, why: string) -> () -- (below: the reset)
carState.OnServerEvent:Connect(function(player: Player, what: unknown, on: unknown)
	if (what ~= "boost" and what ~= "horn" and what ~= "reset") or typeof(on) ~= "boolean" then
		return
	end
	local now = os.clock()
	local budget = stateBudget[player]
	if not budget or now - budget.t > 1 then
		budget = { n = 0, t = now }
		stateBudget[player] = budget
	end
	budget.n += 1
	if budget.n > 10 then
		return
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Name == "DriveSeat" and seat.Parent
	if not (car and car:IsA("Model") and car:FindFirstChild("Chassis")) then
		return
	end
	if what == "boost" then
		car:SetAttribute("Boost", if on then true else nil)
	elseif what == "reset" then
		if on then
			resetCar(car :: Model, "button")
		end
	else
		horn(car, on :: boolean)
	end
end)

-- Collision groups for cars (2026-12-05, developer: "the crimelife car is very unstable and bugs alot especially when
-- hitting civilians and cars"). A car bounced off the bodies it ran into: at 62 studs/s into three people it was thrown
-- 68 to 89 studs/s up and tipped to 0.41 upright. Now people are run over by CarCrash's ram (thrown and hurt), and the
-- car itself only meets the world:
--   Car       a car at rest or slow: solid for everyone, but never ragdolls or corpses (a body under the wheels)
--   CarFast   a moving car (its Chassis, every car: CarCrash.fastGroup by speed; a driver's client switches its own
--             at once, VehicleClient): off with every character too: players, civilians, police and gangs
--   Players   players' characters (they were Default, the map's group, which no group can be off with)
-- Players get every pair Default has.
local PhysicsService = game:GetService("PhysicsService")
local function group(name: string)
	if not PhysicsService:IsCollisionGroupRegistered(name) then
		PhysicsService:RegisterCollisionGroup(name)
	end
end
for _, g in { "Players", "Car", "CarFast" } do
	group(g)
end
for _, g in PhysicsService:GetRegisteredCollisionGroups() do
	PhysicsService:CollisionGroupSetCollidable("Players", g.name, PhysicsService:CollisionGroupsAreCollidable("Default", g.name))
end
PhysicsService:CollisionGroupSetCollidable("Players", "Players", PhysicsService:CollisionGroupsAreCollidable("Default", "Default"))
for _, carGroup in { "Car", "CarFast" } do
	for _, body in { "Ragdoll", "Corpse", "CarrierLedge" } do
		if PhysicsService:IsCollisionGroupRegistered(body) then
			PhysicsService:CollisionGroupSetCollidable(carGroup, body, false)
		end
	end
end
for _, person in { "Players", "Civilians", "EnemyCharacter" } do
	if PhysicsService:IsCollisionGroupRegistered(person) then
		PhysicsService:CollisionGroupSetCollidable("CarFast", person, false)
	end
end
-- (the cars' own pair: both collide, so cars crash into each other)
local function playerParts(character: Model)
	local function set(part: Instance)
		if part:IsA("BasePart") and part.CollisionGroup == "Default" then
			part.CollisionGroup = "Players"
		end
	end
	for _, d in character:GetDescendants() do
		set(d)
	end
	character.DescendantAdded:Connect(set)
end
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(playerParts)
end)
for _, player in Players:GetPlayers() do
	if player.Character then
		playerParts(player.Character)
	end
	player.CharacterAdded:Connect(playerParts)
end
local function carParts(car: Model, name: string)
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") and not d:FindFirstAncestorOfClass("Model"):FindFirstChildOfClass("Humanoid") then
			d.CollisionGroup = name
		end
	end
end
-- (TrafficService and PoliceCars put their cars' parts in Car themselves: CarDriver.new)

local carsFolder = workspace:FindFirstChild("PlayerCars") or Instance.new("Folder")
carsFolder.Name = "PlayerCars"
carsFolder.Parent = workspace

type CarMods = { paint: string, paints: { [string]: boolean }, rim: string, rims: { [string]: boolean }, glow: string, glows: { [string]: boolean }, up: { [string]: number } }
type State = { owned: { [string]: boolean }, selected: string?, mods: { [string]: CarMods } }

local states: { [Player]: State } = {}
local spawned: { [Player]: Model } = {}
local lastSpawn: { [Player]: number } = {}
local lastCall: { [Player]: number } = {}
local PARK_AFTER = 3 -- seconds empty and still

local function newMods(): CarMods
	return { paint = "Factory", paints = { Factory = true }, rim = "Stock", rims = { Stock = true }, glow = "None", glows = { None = true }, up = {} }
end

-- The client's copy (player attribute "Garage", JSON): what the garage menu shows.
local function publish(player: Player, state: State)
	player:SetAttribute("Garage", HttpService:JSONEncode(state))
end

local function save(player: Player, state: State)
	ProfileGateway.mirror(player, function(profile)
		profile.Data.cars = { owned = state.owned, selected = state.selected, mods = state.mods }
	end)
	publish(player, state)
end

-- Saved data is checked against the catalog (a car or option removed later is dropped, never trusted).
local function hydrate(data: any): State
	local state: State = { owned = {}, selected = nil, mods = {} }
	if typeof(data) ~= "table" then
		return state
	end
	for key, yes in (typeof(data.owned) == "table" and data.owned or {}) :: any do
		if yes == true and Catalog.BY_KEY[key] then
			state.owned[key] = true
		end
	end
	for key, m in (typeof(data.mods) == "table" and data.mods or {}) :: any do
		if state.owned[key] and typeof(m) == "table" then
			local mods = newMods()
			for _, list in { { "paints", Catalog.PAINTS }, { "rims", Catalog.RIMS }, { "glows", Catalog.GLOWS } } do
				for name, yes in (typeof(m[list[1]]) == "table" and m[list[1]] or {}) :: any do
					if list[1] == "rims" and Catalog.RIM_RENAMED[name] then
						name = Catalog.RIM_RENAMED[name] -- (a rim bought as another car's wheels, 2026-12-10)
					end
					if yes == true and table.find(list[2], name) then
						(mods :: any)[list[1]][name] = true
					end
				end
			end
			mods.paint = if typeof(m.paint) == "string" and mods.paints[m.paint] then m.paint else "Factory"
			local rim = if typeof(m.rim) == "string" then Catalog.RIM_RENAMED[m.rim] or m.rim else nil
			mods.rim = if rim and mods.rims[rim] then rim else "Stock"
			mods.glow = if typeof(m.glow) == "string" and mods.glows[m.glow] then m.glow else "None"
			for _, stat in Catalog.UPGRADES do
				local level = typeof(m.up) == "table" and tonumber(m.up[stat]) or 0
				mods.up[stat] = math.clamp(math.floor(level or 0), 0, Catalog.UPGRADE_LEVELS)
			end
			state.mods[key] = mods
		end
	end
	if typeof(data.selected) == "string" and state.owned[data.selected] then
		state.selected = data.selected
	end
	return state
end

ProfileGateway.registerHydrator(function(player, profile)
	local state = hydrate(profile.Data.cars)
	states[player] = state
	publish(player, state)
end)

local function cashOf(player: Player): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	return if cash and cash:IsA("ValueBase") then cash :: any else nil
end

local function pay(player: Player, price: number): (boolean, string?)
	local cash = cashOf(player)
	if not cash then
		return false, "Still loading. Try again in a moment."
	end
	if cash.Value < price then
		return false, "Not enough cash."
	end
	cash.Value -= price
	return true
end

local function despawn(player: Player)
	local car = spawned[player]
	spawned[player] = nil
	if car then
		for _, seat in car:GetChildren() do -- the driver and every passenger out first
			local occupant = (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and (seat :: any).Occupant
			if occupant then
				occupant.Sit = false
			end
		end
		car:Destroy()
	end
end

-- Getting in (2026-12-01, developer: "For the car, there's no prompt to get in and drive"; picked "Owner drives, others
-- ride"): a Drive prompt on the DriveSeat (its owner only) and a Ride prompt on each passenger seat (anyone else).
-- Walking into a seat sits nobody (the rigs' seats have CanTouch off); the prompts do, checked here. Each client shows
-- only the prompts it may use (VehicleClient). In and out (2026-12-11): SeatHop's hop and climb, OBT's way, once its
-- clips are uploaded (straight in, and out by F / the Out button / a passenger's jump, until then).
local SeatHop = require(script.Parent:WaitForChild("SeatHop"))
local RiderFit = require(script.Parent:WaitForChild("RiderFit"))
local DriveByServer = require(script.Parent:WaitForChild("DriveByServer"))
DriveByServer.start() -- (shooting out of the windows, 2026-12-22)
local SEAT_REACH = 12
local function seatPrompts(owner: Player, car: Model, carName: string)
	for _, seat in car:GetChildren() do
		if not (seat:IsA("Seat") or seat:IsA("VehicleSeat")) then
			continue
		end
		local drive = seat.Name == "DriveSeat"
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SeatPrompt"
		prompt.ActionText = if drive then "Drive" else "Ride"
		prompt.ObjectText = if drive then carName else `{owner.DisplayName}'s car`
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton -- the nearest seat's only
		prompt:SetAttribute("Drive", drive)
		prompt:SetAttribute("PromptLabel", true) -- UI.PromptUI shows DRIVE / RIDE beside the key
		prompt.Parent = seat
		prompt.Triggered:Connect(function(who: Player)
			local character = who.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not humanoid or not root or humanoid.Health <= 0 or humanoid.SeatPart or (seat :: any).Occupant then
				return
			end
			if drive and who ~= owner then
				return -- only the owner drives
			end
			if (root.Position - (seat :: BasePart).Position).Magnitude > SEAT_REACH then
				return
			end
			SeatHop.hopIn(who, seat :: any)
		end)
	end
end

-- Hands on the wheel (2026-12-11, developer: "add animations for driving"; OBT's VehicleService does the same). Whoever
-- sits in a car's DriveSeat (a player, a police or a traffic driver) gets an IKControl per arm (R15 only: SteerLeft /
-- SteerRight on the Humanoid) from the upper arm to the hand's grip point, aimed at the Chassis' LeftGrip / RightGrip
-- (Chassis:poseSteering keeps them on the rim of the body's steering wheel and turns them with the front wheels), the
-- elbows toward LeftPole / RightPole. They start off: each screen turns on those of the cars it is near
-- (VehicleClient.handsOn), and none while the driver holds a Tool.
-- A police or traffic driver (no player) also leans back in DriveIdle (players' clients play their own, VehicleClient).
local npcDriveIdle: { [Humanoid]: AnimationTrack } = setmetatable({}, { __mode = "k" }) :: any
local function releaseWheel(humanoid: Humanoid?)
	for _, n in { "SteerLeft", "SteerRight" } do
		local ik = humanoid and humanoid:FindFirstChild(n)
		if ik then
			ik:Destroy()
		end
	end
	local track = humanoid and npcDriveIdle[humanoid]
	if track then
		npcDriveIdle[humanoid :: Humanoid] = nil
		track:Stop(0.2)
	end
end
local function gripWheel(car: Model, humanoid: Humanoid)
	releaseWheel(humanoid)
	local chassis = car:FindFirstChild("Chassis")
	local character = humanoid.Parent
	if not (chassis and character) or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	for _, side in { "Left", "Right" } do
		local target = chassis:FindFirstChild(side .. "Grip") :: Attachment?
		local upper = character:FindFirstChild(side .. "UpperArm") :: BasePart?
		local hand = character:FindFirstChild(side .. "Hand") :: BasePart?
		if target and upper and hand then
			local ik = Instance.new("IKControl")
			ik.Name = "Steer" .. side
			ik.Type = Enum.IKControlType.Position
			ik.ChainRoot = upper
			ik.EndEffector = hand:FindFirstChild(side .. "GripAttachment") or hand
			ik.Target = target
			ik.Pole = chassis:FindFirstChild(side .. "Pole")
			ik.SmoothTime = 0.05
			ik.Enabled = false
			ik.Parent = humanoid
		end
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator and not Players:GetPlayerFromCharacter(character) then
		local anim = Instance.new("Animation")
		anim.AnimationId = Catalog.SEAT_CLIPS.DriveIdle
		local track = animator:LoadAnimation(anim)
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action2 -- (over the sit clip PoliceCars and TrafficService play at Action)
		track:Play(0.3)
		npcDriveIdle[humanoid] = track
	end
end
local hooked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function handsFor(car: Instance)
	local seat = car:FindFirstChild("DriveSeat")
	if not (seat and seat:IsA("VehicleSeat")) or hooked[seat] then
		return
	end
	hooked[seat] = true
	local last: Humanoid? = nil
	local function update()
		releaseWheel(last)
		last = seat.Occupant
		if last then
			gripWheel(car :: Model, last)
		end
	end
	seat:GetPropertyChangedSignal("Occupant"):Connect(update)
	update()
end
for _, tag in { "PlayerCar", "NpcCar" } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(handsFor)
	CollectionService:GetInstanceAddedSignal(tag):Connect(RiderFit.watch) -- (2026-12-22: heads under every roof)
	for _, car in CollectionService:GetTagged(tag) do
		task.spawn(handsFor, car)
		task.spawn(RiderFit.watch, car)
	end
end

-- Reset (2026-12-11, developer: "add new features that could help polish the vehicle system such as respawning the car,
-- balancing the car when it's not upright"; ported from OBT's VehicleService, rounds 3 and 5). The driver's RESET
-- (VehicleClient: X, pad Y, the touch RESET button; CarState "reset") puts the car back on its wheels where it stands, or,
-- with no ground under it, where it last drove upright (`lastSafe`, kept every SAFE_EVERY s). It fades out (attribute
-- Fading), is set upright on its heading RESET_DROP studs over the ground (Placement.setDown), anchored for a moment,
-- and fades back in (FadeInAt, server time; VehicleClient draws both on every screen); the riders stay in their seats.
-- RESET_COOLDOWN s apart. The server does it by itself for a driven car that falls under the map (FALL_Y) or lies on
-- its side or roof, stopped, for STUCK_AFTER s (Chassis rights a tipped car by itself first; this is for one wedged).
local RESET_COOLDOWN, FADE, RESET_DROP = 4, 0.35, 1.5
local SAFE_EVERY, STUCK_AFTER = 0.5, 4
local FALL_Y = workspace.FallenPartsDestroyHeight + 80
local lastSafe: { [Model]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local resetAt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
resetCar = function(car: Model, _why: string)
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	local now = os.clock()
	if not chassis or car:GetAttribute("Wrecked") or car:GetAttribute("Fading")
		or now - (resetAt[car] or -math.huge) < RESET_COOLDOWN then
		return
	end
	resetAt[car] = now
	car:SetAttribute("Fading", true)
	task.delay(FADE, function()
		if not car.Parent or car:GetAttribute("Wrecked") then
			return
		end
		chassis.Anchored = true
		chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		local groundY = if chassis.Position.Y > FALL_Y then Placement.groundGap(car) else nil
		local safe = lastSafe[car]
		if not groundY and safe then
			car:PivotTo(safe)
			groundY = Placement.groundGap(car)
		end
		if groundY then
			Placement.setDown(car, groundY, RESET_DROP)
		end
		DriveByServer.repair(car) -- (whole windows again)
		car:SetAttribute("FadeInAt", workspace:GetServerTimeNow())
		car:SetAttribute("Fading", nil)
		task.wait(0.1)
		if not car.Parent then
			return
		end
		local seat = car:FindFirstChild("DriveSeat") :: VehicleSeat?
		local driver = seat and seat.Occupant and Players:GetPlayerFromCharacter(seat.Occupant.Parent)
		if driver then
			chassis.Anchored = false
			pcall(function()
				chassis:SetNetworkOwner(driver)
			end)
		else
			Placement.park(car)
		end
	end)
end

-- The owner only. Their client gets the car; left empty and still, it parks (anchored).
local function watchSeat(player: Player, car: Model)
	local seat = car:FindFirstChild("DriveSeat") :: VehicleSeat
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if not occupant then
			car:SetAttribute("Boost", nil) -- (the driver left mid-boost or mid-honk)
			horn(car, false)
			return
		end
		local who = Players:GetPlayerFromCharacter(occupant.Parent)
		if who ~= player then
			task.defer(function()
				occupant.Sit = false -- not their car
			end)
			return
		end
		chassis.Anchored = false
		pcall(function()
			chassis:SetNetworkOwner(player)
		end)
	end)
	local stillFor, safeT, stuckFor = 0, 0, 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not car.Parent then
			conn:Disconnect()
			return
		end
		-- (2026-12-11) driven: where it last stood upright on the ground, and the reset when it falls or is wedged over
		if seat.Occupant and not chassis.Anchored and not car:GetAttribute("Wrecked") then
			if chassis.Position.Y < FALL_Y then
				resetCar(car, "fell")
			end
			local up = chassis.CFrame.UpVector.Y
			stuckFor = if up < 0.35 and chassis.AssemblyLinearVelocity.Magnitude < 4 then stuckFor + dt else 0
			if stuckFor > STUCK_AFTER then
				stuckFor = 0
				resetCar(car, "stuck")
			end
			safeT += dt
			if safeT >= SAFE_EVERY then
				safeT = 0
				if up > 0.9 then
					local _, gap = Placement.groundGap(car)
					if gap and gap < 2.5 then
						lastSafe[car] = car:GetPivot()
					end
				end
			end
		end
		if chassis.Anchored or seat.Occupant or car:GetAttribute("Wrecked") then
			stillFor = 0
			return
		end
		if chassis.AssemblyLinearVelocity.Magnitude < 1 then
			stillFor += dt
			if stillFor >= PARK_AFTER then
				Placement.park(car) -- (on the ground: never anchored in the air)
				stillFor = 0
			end
		else
			stillFor = 0
		end
	end)
end

local function spawnCar(player: Player, state: State, at: unknown, yaw: unknown): (boolean, string?)
	local key = state.selected
	if not key then
		return false, "Pick a car in the garage first."
	end
	if typeof(at) ~= "Vector3" or typeof(yaw) ~= "number" or yaw ~= yaw or math.abs(yaw) > 100 then
		return false, "Bad spot."
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false, "No character."
	end
	-- a wrecked car (2026-12-02, CarHealth): the garage has a new one ready Catalog.WRECK_WAIT s later
	local readyAt = player:GetAttribute("CarReadyAt")
	if typeof(readyAt) == "number" and readyAt > workspace:GetServerTimeNow() then
		return false, `Your car was wrecked. A new one is ready in {math.ceil(readyAt - workspace:GetServerTimeNow())} s.`
	end
	local now = os.clock()
	if now - (lastSpawn[player] or -math.huge) < Catalog.SPAWN_COOLDOWN then
		return false, `Wait {math.ceil(Catalog.SPAWN_COOLDOWN - (now - (lastSpawn[player] or 0)))} s.`
	end
	local ok, pivot, why, lift = Placement.check(key, at :: Vector3, yaw :: number, root.Position, nil, spawned[player])
	if not ok or not pivot then
		return false, why or "Can't spawn there."
	end
	local template = Vehicles.Cars:FindFirstChild(key) :: Model?
	if not template then
		return false, "That car is missing."
	end
	despawn(player)
	lastSpawn[player] = now
	local car = template:Clone()
	car.Name = player.Name .. "_Car"
	car:SetAttribute("Owner", player.UserId)
	car:SetAttribute("TopSpeed", Catalog.tune(key, state.mods[key] and state.mods[key].up).TopSpeed) -- (CarCrash's ram)
	CarLook.apply(car, key, state.mods[key])
	carParts(car, "Car") -- (CarFast while it moves: CarCrash.fastGroup)
	CarHealth.setup(car, Catalog.OWNED_HEALTH) -- full health (3x a street car's), the smoke and fire it shows when hurt
	car:PivotTo(pivot)
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	chassis.Anchored = lift < 0.05 -- parked until its owner gets in; set on a kerb, it settles first (parks once still)
	car.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	car.Parent = carsFolder
	car:AddPersistentPlayer(player)
	CollectionService:AddTag(car, "PlayerCar")
	spawned[player] = car
	car.Destroying:Connect(function() -- (wrecked: CarHealth takes it apart)
		if spawned[player] == car then
			spawned[player] = nil
		end
	end)
	watchSeat(player, car)
	local info = Catalog.BY_KEY[key]
	seatPrompts(player, car, if info and info.name then info.name else "Car")
	return true, "Your car is here."
end

-- A stolen car (2026-12-21 night, ServerScriptService.Vehicles.Carjack, picker "Traffic + police, +1 star"): its thief's
-- to drive as their own (attribute Thief; Vehicles.Catalog.driverOf: their client drives it, VehicleClient), others may
-- ride; streamed to them, parked when left still (watchSeat). Carjack removes it once left empty a while.
require(script.Parent:WaitForChild("Carjack")).start(function(thief: Player, car: Model)
	car:SetAttribute("Thief", thief.UserId)
	CollectionService:RemoveTag(car, "NpcCar")
	CollectionService:AddTag(car, "PlayerCar")
	car.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	car.Parent = carsFolder
	car:AddPersistentPlayer(thief)
	carParts(car, "Car")
	watchSeat(thief, car)
	seatPrompts(thief, car, if car:GetAttribute("Police") then "Police car" else "Stolen car")
end)

local function mods(state: State, key: string): CarMods
	local m = state.mods[key]
	if not m then
		m = newMods()
		state.mods[key] = m
	end
	return m
end

-- One request: buy, select, paint, rim, glow, upgrade, spawn, despawn. Returns { ok, message }.
request.OnServerInvoke = function(player: Player, action: unknown, a: unknown, b: unknown)
	local now = os.clock()
	if now - (lastCall[player] or 0) < 0.15 then
		return { ok = false, message = "Too fast." }
	end
	lastCall[player] = now
	local state = states[player]
	if not state then
		return { ok = false, message = "Still loading. Try again in a moment." }
	end
	if typeof(action) ~= "string" then
		return { ok = false, message = "Bad request." }
	end
	local key = if typeof(a) == "string" then a else nil
	local car = key and Catalog.BY_KEY[key]
	local function done(ok: boolean, message: string?)
		if ok then
			save(player, state)
		end
		return { ok = ok, message = message or "" }
	end

	if action == "spawn" then
		return done(spawnCar(player, state, a, b))
	elseif action == "despawn" then
		despawn(player)
		return done(true, "Car put away.")
	end
	if not (key and car) then
		return { ok = false, message = "Unknown car." }
	end
	if action == "buy" then
		if state.owned[key] then
			return done(false, "You own it already.")
		end
		local paid, why = pay(player, car.price)
		if not paid then
			return done(false, why)
		end
		state.owned[key] = true
		state.selected = key
		mods(state, key)
		return done(true, `{car.name} is yours.`)
	end
	if not state.owned[key] then
		return done(false, "Buy this car first.")
	end
	local m = mods(state, key)
	if action == "select" then
		state.selected = key
		return done(true, `{car.name} selected.`)
	end
	local option = if typeof(b) == "string" then b else nil
	local function unlockAndSet(listName: string, field: string, list: { string }, price: number, free: string)
		if not (option and table.find(list, option)) then
			return done(false, "Unknown option.")
		end
		local owned = (m :: any)[listName]
		if not owned[option] and option ~= free then
			local paid, why = pay(player, price)
			if not paid then
				return done(false, why)
			end
			owned[option] = true
		end
		(m :: any)[field] = option
		return done(true, "")
	end
	if action == "paint" then
		return unlockAndSet("paints", "paint", Catalog.PAINTS, Catalog.PAINT_PRICE, "Factory")
	elseif action == "rim" then
		return unlockAndSet("rims", "rim", Catalog.RIMS, Catalog.RIM_PRICE, "Stock")
	elseif action == "glow" then
		return unlockAndSet("glows", "glow", Catalog.GLOWS, Catalog.GLOW_PRICE, "None")
	elseif action == "upgrade" then
		if not (option and table.find(Catalog.UPGRADES, option)) then
			return done(false, "Unknown upgrade.")
		end
		local level = m.up[option] or 0
		if level >= Catalog.UPGRADE_LEVELS then
			return done(false, "Fully upgraded.")
		end
		local paid, why = pay(player, Catalog.UPGRADE_PRICE[level + 1])
		if not paid then
			return done(false, why)
		end
		m.up[option] = level + 1
		return done(true, `{option} level {level + 1}.`)
	end
	return { ok = false, message = "Unknown action." }
end

-- A player whose data failed to load still gets an empty garage (like every service's default).
Players.PlayerAdded:Connect(function(player)
	task.delay(10, function()
		if player.Parent and not states[player] then
			local state = hydrate(nil)
			states[player] = state
			publish(player, state)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	despawn(player)
	states[player] = nil
	lastSpawn[player] = nil
	lastCall[player] = nil
	stateBudget[player] = nil
end)

-- Never left in the air (2026-12-09, developer: "Prevent cars from being in the air"): a parked car whose support went
-- (it stopped on a car that drove off or was wrecked, or on a body) is set down on the ground again. Every SWEEP s,
-- each anchored car, players' and NPCs' alike (Placement.park).
local SWEEP = 2
task.spawn(function()
	while true do
		task.wait(SWEEP)
		for _, tag in { "PlayerCar", "NpcCar" } do
			for _, car in CollectionService:GetTagged(tag) do
				local chassis = car:FindFirstChild("Chassis")
				if car:IsA("Model") and chassis and chassis:IsA("BasePart") and chassis.Anchored and car:IsDescendantOf(workspace)
					and not car:GetAttribute("Wrecked") then
					local _, gap = Placement.groundGap(car)
					if gap and gap > Placement.AIR then
						Placement.park(car)
					end
				end
			end
		end
	end
end)

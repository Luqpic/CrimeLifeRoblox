--!strict
-- CrewService (2026-12-06, crew phase B2 "one follower, measured server cost"; the plan and the developer's picker
-- answers are in the vault's Crew Roster Plan). A crew member is an EnemyAI of faction "Crew" (attribute CrewOwner = its
-- owner's UserId) built by EnemyRig from TEMPLATE, which follows its owner where an enemy would patrol (EnemyAI's
-- `follow` hook, run on a patrol think that found no target):
--   follow  to its spot in rows of three behind the owner (formationSpot): while the owner moves it keeps pace (the
--           owner's speed, more the further it is behind: paceSpeed), runs beyond FOLLOW_RUN; with the owner still it
--           stands within FOLLOW_NEAR of the spot (once walking, until FOLLOW_STOP); straight at it while it is in sight,
--           by path round corners; put on the ground there beyond TELEPORT_AT of the owner (a respawn, a teleport, a car
--           it could not ride in)
--   car     the owner in a car (a seat whose model has a DriveSeat): it takes a free passenger seat of that car when
--           within SEAT_REACH (no fights from the seat) and gets out when the owner does; else it waits, and catches up
--   fights  never a player (EnemyAI._accepts) and no player's shot hurts it (canDamageHumanoid); gangs on sight, police
--           only while its owner is wanted, heist guards never (EnemyAI._hostileTo); it breaks off a fight once the
--           owner is DROP_AT away, and follows again instead of searching
--   down    killed: back at the owner's plot BACK_AFTER s later, following again
-- Who comes out (B3): the members in slots 1 to 3 of the owner's roster, each with its name on the plate. Workspace
-- attribute CrewDemo (a load test) overrides that with that many Rookies per player (nil or 0: the roster; at most MAX).
-- The crew menu (B4, Crew.RosterService.slotMember): slots 4 and 5 stand at the owner's plot and guard it; each member's
-- order (follow me; guard the base: at the plot; hold this spot: where the owner stood; stay out of fights: follows,
-- fights nobody), first target (EnemyAI's `rank`: nearest, police, gangs, weakest, protect me: nearest the owner),
-- gear (a weapon the owner owns: the member comes back carrying it) and name. A downed member's slot shows when it is
-- back: player attribute CrewBack<slot> (server time).
-- B6: each character's look (Crew.Looks on the Offender rig, built once at start), its trait (health, damage,
-- speed, accuracy, can't fight, draws police fire) and the abilities that need no new clip (Patch, The Boss, Lou).
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local CrewConfig = require(ReplicatedStorage.Crew.Config)
local GachaConfig = require(ReplicatedStorage.Gacha.Config)
local AnimeFX = require(ReplicatedStorage.Combat.AnimeFX)
local Catalog = require(ReplicatedStorage.Vehicles.Catalog) -- (its SEAT_CLIPS)
local DriveBy = require(ReplicatedStorage.Vehicles.DriveBy)
local DriveByServer = require(game:GetService("ServerScriptService").Vehicles.DriveByServer)
local DAMAGE_ATTRIBUTE = require(ReplicatedStorage.Blaster.Constants).DAMAGE_ATTRIBUTE
local ENEMY_TAG = require(ReplicatedStorage.Enemy.Constants).ENEMY_TAG
local PlotBuild = require(game:GetService("ServerScriptService").Tycoon.PlotBuild)
local RosterService = require(script.Parent.RosterService)
local CrewAbilities = require(script.Parent.CrewAbilities)
local WeaponAnims = require(script.Parent.WeaponAnims)
local Callouts = require(ServerScriptService.Enemy.Scripts.Callouts)
local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
local CrewRobbery = require(script.Parent.CrewRobbery)
local CrewTactics = require(script.Parent.CrewTactics) -- (the crew AI pass, 2026-12-10)
local PlayerRevive = require(script.Parent.PlayerRevive)
local Rivals = require(ReplicatedStorage.Crew.Rivals)
local SeatHop = require(ServerScriptService.Vehicles.SeatHop) -- (the front doors, 2026-12-19)

local CrewService = {}
CrewService.TEMPLATE = "Offender"
CrewService.FOLLOW_NEAR = 7
CrewService.FOLLOW_STOP = 3
CrewService.FOLLOW_RUN = 18
CrewService.TELEPORT_AT = 120
CrewService.SEAT_REACH = 40
CrewService.DROP_AT = 110 -- (was 80; 2026-12-10, picker "Bodyguard reflex": against whoever hurts its owner or crew)
CrewService.DROP_NEAR = 60 -- any other fight it leaves this far from where it belongs (stays by its owner)
CrewService.HOLD_LEASH = 250 -- studs from a HOLD spot its owner may go before the hold ends
CrewService.BACK_AFTER = 20 -- (was 60; 2026-12-10, picker "Tougher in fights")
CrewService.TICK = 0.25
CrewService.MAX = 18
local SIGHT_AT = 40 -- studs: closer than this and in sight, it walks straight at its spot
local LEAD = 0.5 -- s ahead of a moving owner it aims (two thinks)
local SIT_ID = Catalog.SIT_ID
local GREEN = Color3.fromRGB(155, 225, 93)

export type Member = {
	owner: Player,
	index: number, -- its slot
	key: string, -- the character (Crew.Config.CHARACTERS)
	order: string, -- Crew.Config.ORDERS
	target: string, -- Crew.Config.TARGETS
	gear: string?,
	name: string,
	level: number?, -- the roster's (its plate's chip, `showLevel`); nil for CrewDemo's Rookies
	hold: Vector3?,
	health: number?, -- health and damage multipliers: level, stars, trait, The Boss (Crew.Config.memberStats, B5 / B6)
	damage: number?,
	baseHealth: number?, -- the rig's own, before the multipliers
	baseDamage: number?,
	reviveUsed: boolean?, -- Patch (B6): its revive is spent for this life
	nextAt: number?, -- Patch: the next heal; Lookout Lou: the next look (os.clock)
	louNear: boolean?, -- Lookout Lou: police were near at the last look
	louAt: number?, -- Lookout Lou: the next warning it may give
	spawnedGear: string?, -- the gear it came out with (a change brings it back carrying the new one)
	ai: any?,
	seat: Seat?,
	boarding: boolean?, -- (getting into `seat`: sitIn's walk and CarEnter)
	sitTrack: AnimationTrack?,
	rideTrack: AnimationTrack?,
	moving: boolean?,
	backAt: number?,
	relaxed: boolean?, -- its weapon is away and its own idle shows (`relax`)
	passive: boolean?, -- its owner has no weapon out and nothing threatens: weapon away, its calm walk (2026-12-19)
	prop: Model?, -- what it holds while relaxed, and that clip (Crew.Config.holdProp)
	propTrack: AnimationTrack?,
	calmSince: number?, -- when it last became calm and still (os.clock)
	finishing: Model?, -- the downed or dazed hostile it is walking up to finish (`finishStep`)
	fought: boolean?, -- it was fighting at the last tick (a cheer when the fight is over)
	rob: any?, -- what it is robbing for its owner (Crew.CrewRobbery)
	robTracks: { [string]: AnimationTrack }?,
	robTracksFor: Humanoid?,
	-- the crew AI pass (2026-12-10, Crew.CrewTactics, Crew.PlayerRevive)
	stuckSince: number?, -- since when it has not closed on its spot (`rescue`)
	bestToSpot: number?,
	fallingSince: number?,
	reviving: boolean?, -- it is the one picking its downed owner up
	reviveSince: number?, -- running to them since
	ownerHealAt: number?, -- a healer: the next big heal it may give its owner
	channelAt: number?, -- when its kneel beside the owner started
	channelHealth: number?,
	assist: { at: Vector3, untilAt: number }?, -- a heist puzzle it is helping with (stands beside it)
	state: string?, -- what it is doing, for the HUD strip (character attribute CrewState)
	toSpot: boolean?, -- its last follow walked it to its spot behind the owner (what `rescue`'s stuck check watches)
	-- sharper crew fights (2026-12-17 night)
	tight: number?, -- studs from its owner it keeps to in this fight (the bodyguard, an outnumbered crew), else nil
	fallBackUntil: number?, -- hurt: it falls back to a healer or behind its owner until then (os.clock)
	fallBackAt: number?, -- the next fall back it may make
	standoff: Model?, -- another player's crew member it squares off with (calm, not a rival)
	standoffSaid: { [number]: number }?, -- by that crew's owner: when it may call them out again
	saidOutnumbered: boolean?,
	patched: boolean?, -- its healer patched it up in this fall back
	spreadAt: number?, -- the next time it may switch to a foe fewer teammates are on (spreadStep)
}
CrewService.crews = {} :: { [Player]: { [number]: Member } } -- by slot
CrewService.lookoutAt = setmetatable({}, { __mode = "k" }) :: { [Player]: number }

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Member `index`'s spot (1, 2, 3, ...): rows of three 4 studs apart, the first row 5 studs behind the owner.
function CrewService.formationSpot(owner: CFrame, index: number): Vector3
	local col = (index - 1) % 3 - 1
	local row = (index - 1) // 3
	return owner * Vector3.new(col * 4, 0, 5 + row * 4)
end

-- What a member does on this think: "teleport" (the owner TELEPORT_AT away), "stand", "walk" or "run". It never stands
-- while the owner moves (measured: stopping at FOLLOW_STOP and going again at FOLLOW_NEAR behind a walking owner was a
-- stop and go every second think).
function CrewService.mode(toSpot: number, toOwner: number, moving: boolean, ownerMoving: boolean): string
	if toOwner > CrewService.TELEPORT_AT then
		return "teleport"
	end
	if toSpot > CrewService.FOLLOW_RUN then
		return "run"
	end
	if not ownerMoving and toSpot <= (if moving then CrewService.FOLLOW_STOP else CrewService.FOLLOW_NEAR) then
		return "stand"
	end
	return "walk"
end

-- Walk speed behind a moving owner: its speed, 1.5 studs/s more for each stud further than 2 from the spot (less within
-- 2), between 4 and the owner's speed + 8. Toward an owner standing still: STILL_WALK.
CrewService.STILL_WALK = 14
function CrewService.paceSpeed(ownerSpeed: number, toSpot: number): number
	if ownerSpeed < 2 then
		return CrewService.STILL_WALK
	end
	return math.clamp(ownerSpeed + (toSpot - 2) * 1.5, 4, ownerSpeed + 8)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local function refreshIgnore()
	local ignore: { Instance } = {}
	for _, name in { "Enemies", "Civilians", "Traffic", "PoliceCars" } do
		local f = Workspace:FindFirstChild(name)
		if f then
			table.insert(ignore, f)
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
end

-- Standing height over the ground under `at` (from just above it, so a ceiling is not the ground), or nil.
local function ground(at: Vector3): Vector3?
	local hit = Workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), params)
	return hit and hit.Position + Vector3.new(0, 3, 0)
end

local function ownerParts(owner: Player): (BasePart?, Humanoid?)
	local character = owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil, nil
end

-- Whose turn it is at a door (board): one body through a door at a time.
local doorUser: { [BasePart]: Member } = setmetatable({}, { __mode = "k" }) :: any
-- A door in use: another member going through it, someone getting in through it (a seat's HopBy: the owner's hop, a
-- member's walk), or it stands open (swinging, or someone in it).
local function doorBusy(car: Instance, door: BasePart, side: string, mine: Seat?, member: Member?): boolean
	if doorUser[door] and doorUser[door] ~= member then
		return true
	end
	if car:GetAttribute("Door" .. side) then
		return true
	end
	for _, s in car:GetChildren() do
		if s ~= mine and (s:IsA("Seat") or s:IsA("VehicleSeat")) and s:GetAttribute("HopBy") then
			local _, _, d = SeatHop.wayIn(s)
			if d == door then
				return true
			end
		end
	end
	return false
end

-- A free seat (HopBy: someone getting in), the best first (2026-12-22, Play check: two at one door stood in each other,
-- and both took the back with the front seat empty): its own door free (the front passenger's), then a back seat
-- through a free front door, then one with no door (a van's back); a door in use after all of those (its turn waits).
local function freeSeat(car: Instance): Seat?
	local best, bestRank = nil, math.huge
	for _, s in car:GetChildren() do
		if s:IsA("Seat") and s.Occupant == nil and s:GetAttribute("HopBy") == nil then
			local _, side, door, via = SeatHop.wayIn(s)
			local rank = if not (door and side) then 2
				else (if via then 1 else 0) + (if doorBusy(car, door, side, s) then 3 else 0)
			if rank < bestRank then
				best, bestRank = s, rank
			end
		end
	end
	return best
end

-- Is the owner in `car`, or getting into it (SeatHop.boarding)?
local function ownerIn(member: Member, car: Instance): boolean
	local _, ownerHum = ownerParts(member.owner)
	local seat = (ownerHum and ownerHum.SeatPart) or SeatHop.boarding[member.owner]
	return seat ~= nil and seat.Parent == car
end

-- The realistic way in (2026-12-21 night, developer: "Apply the same for crew (shared animation)"): walked to the seat's
-- door (WALK_MAX s at most), then in through it (SeatHop.npcEnter). False when it gave up (the owner left, the car drove off first).
CrewService.WALK_MAX = 3
CrewService.DOOR_WAIT = 3 -- s more a member waits its turn at a door in use
local function board(member: Member, ai: any, seat: Seat): boolean
	local car, side, door = SeatHop.wayIn(seat)
	local chassis = car and car:FindFirstChild("Chassis") :: BasePart?
	local animator = ai.humanoid:FindFirstChildOfClass("Animator")
	if not (car and side and door and chassis and animator) or chassis.AssemblyLinearVelocity.Magnitude > 6 then
		ai.character:PivotTo(seat.CFrame + Vector3.new(0, 2, 0)) -- (no door, or the car already moving: straight in)
		return true
	end
	local standRel = SeatHop.standAt(chassis, door, side)
	local t0 = os.clock()
	-- to the door's stand spot; while someone else is at that door (the owner getting in, another member), a step back
	-- from it, its turn after (DOOR_WAIT s at most: then it goes anyway)
	while os.clock() - t0 < CrewService.WALK_MAX + CrewService.DOOR_WAIT do
		if ai.destroyed or not car.Parent or not ownerIn(member, car) then
			return false
		end
		local busy = doorBusy(car, door, side, seat, member) and os.clock() - t0 < CrewService.WALK_MAX + CrewService.DOOR_WAIT - 0.2
		local stand = chassis.CFrame * standRel
		if chassis.AssemblyLinearVelocity.Magnitude > 6 or (not busy and (os.clock() - t0 >= CrewService.WALK_MAX
			or ((stand.Position - ai.rootPart.Position) * Vector3.new(1, 0, 1)).Magnitude < 1.5)) then
			break
		end
		ai.moveLockUntil = os.clock() + 1
		ai.humanoid:MoveTo((if busy then stand * CFrame.new(0, 0, 2.5) else stand).Position) -- (+Z: away from the car)
		task.wait(0.15)
	end
	doorUser[door] = member
	if ai.destroyed or not car.Parent or seat.Occupant then
		if doorUser[door] == member then
			doorUser[door] = nil
		end
		return false
	end
	local sat = SeatHop.npcEnter(ai, seat)
	if doorUser[door] == member then
		doorUser[door] = nil
	end
	return sat
end

local seated: (Member, any, Seat) -> ()
local function sitIn(member: Member, ai: any, seat: Seat)
	ai:_stopMoving()
	ai:_releaseFacing()
	member.seat = seat
	member.boarding = true
	seat:SetAttribute("HopBy", -member.index) -- (nobody else takes it meanwhile)
	task.spawn(function()
		local ok = board(member, ai, seat)
		seat:SetAttribute("HopBy", nil)
		member.boarding = nil
		if not ok or member.seat ~= seat or ai.destroyed then
			if member.seat == seat then
				member.seat = nil
			end
			local doorCar, doorSide = SeatHop.wayIn(seat)
			if doorCar and doorSide then
				SeatHop.swingDoor(doorCar, doorSide, false)
			end
			return
		end
		seated(member, ai, seat)
	end)
end

-- Sat in `seat` (sitIn, after the way in): welded, the door pulled shut, the sit and ride loops.
seated = function(member: Member, ai: any, seat: Seat)
	seat:Sit(ai.humanoid)
	if ai.weapon then
		ai:setHolstered(true) -- (guns away in the car until a fight: rideFight)
	end
	ai.moveLockUntil = os.clock() + CrewService.TICK * 2
	local animator = ai.humanoid:FindFirstChildOfClass("Animator")
	-- (2026-12-19) a front seat: its door swung open as it gets in, then pulled shut from the seat (DoorShut<side>)
	local doorCar, doorSide, _, via = SeatHop.wayIn(seat)
	if doorCar and doorSide then
		SeatHop.swingDoor(doorCar, doorSide, true)
		SeatHop.swingDoor(doorCar, doorSide, false, 0.25 + SeatHop.SHUT_AT)
		-- (a back seat's arm does not reach the front door: it swings shut alone)
		local id = animator and not via and Catalog.SEAT_CLIPS["DoorShut" .. SeatHop.sideOf(doorSide)]
		if animator and id then
			task.delay(0.25, function()
				if member.seat ~= seat or ai.destroyed then
					return
				end
				local anim = Instance.new("Animation")
				anim.AnimationId = id
				local shut = animator:LoadAnimation(anim)
				shut.Priority = Enum.AnimationPriority.Action4
				shut.Looped = false
				shut:Play(0.1)
			end)
		end
	end
	if animator then
		local anim = Instance.new("Animation")
		anim.AnimationId = SIT_ID
		local track = animator:LoadAnimation(anim)
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action
		track:Play()
		member.sitTrack = track
		-- (2026-12-11) leaning back and looking around (Vehicles.Catalog.SEAT_CLIPS.RideIdle: waist and neck over the sit)
		local ride = Instance.new("Animation")
		ride.AnimationId = Catalog.SEAT_CLIPS.RideIdle
		local rideTrack = animator:LoadAnimation(ride)
		rideTrack.Looped = true
		rideTrack.Priority = Enum.AnimationPriority.Action2
		rideTrack:Play(0.4)
		member.rideTrack = rideTrack
	end
end

-- Shooting out of the car (2026-12-22, developer: "same for your crew too"; picker "On their own in a fight"): riding with
-- you, a member with a gun and a window leans out at the nearest threat it can reach (whoever attacks you, whoever you
-- shoot, the ATTACK target: CrewTactics.threats) and fires bursts; back in with the gun away RIDE_CALM s after the last
-- one, while it reloads, and on HOLD. Melee members and seats with no window stay in. (member.passive is not asked: it
-- is only kept up to date on foot, so a crew that boarded calm would never fight.)
local RIDE_REACH, RIDE_CALM = 130, 1.5
local rideOut: { [any]: { at: number, bursting: boolean? } } = setmetatable({}, { __mode = "k" }) :: any
local function rideFight(member: Member, ai: any)
	local seat = member.seat :: Seat
	local weapon = ai.weapon
	local now = os.clock()
	local ride = rideOut[member]
	local target: Model? = nil
	if weapon and DriveBy.isGun(weapon) and DriveBy.key(seat)
		and CrewConfig.trait(member.key).noFight ~= true and not ai.character:GetAttribute("Disarmed")
		and not CrewTactics.ordersOf(member.owner).hold then
		for _, model in CrewTactics.threats(member.owner, seat.Position) do
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local from = seat.Position + seat.CFrame.UpVector * 3
			if root and humanoid and (root.Position - from).Magnitude <= RIDE_REACH
				and DriveBy.inArc(seat, DriveBy.aimOf(seat, root.Position - from))
				and ShotResolver.hasLineOfSight(ai.character, from, humanoid) then
				target = model
				break
			end
		end
	end
	if not target then
		if ride and now - ride.at > RIDE_CALM then
			rideOut[member] = nil
			DriveByServer.npc(ai.character, seat, nil)
			ai:setHolstered(true)
		end
		return
	end
	if not ride then
		ride = { at = now }
		rideOut[member] = ride
		ai:setHolstered(false)
	end
	local r = ride :: any
	r.at = now
	local root = target:FindFirstChild("HumanoidRootPart") :: BasePart
	if weapon:GetAttribute("_reloading") then
		DriveByServer.npc(ai.character, seat, nil)
		return
	end
	if DriveByServer.npc(ai.character, seat, root.Position) and not r.bursting then
		r.bursting = true
		task.spawn(function()
			for _ = 1, math.random(3, 5) do
				if ai.destroyed or member.seat ~= seat or rideOut[member] ~= r or not root.Parent then
					break
				end
				ai.target = target
				ai:_fireOnce()
				task.wait(math.max(ai:_shotCooldown(), 0.11))
			end
			task.wait(0.5 + math.random() * 0.6)
			r.bursting = nil
		end)
	end
end

-- Where a member stands after getting out of `seat`: on the ground just outside the car, on the seat's side.
local function besideCar(seat: BasePart): Vector3?
	local car = seat:FindFirstAncestorWhichIsA("Model")
	if not car then
		return nil
	end
	local box, size = car:GetBoundingBox()
	local local_ = box:PointToObjectSpace(seat.Position)
	local side = if local_.X >= 0 then 1 else -1
	local out = box:PointToWorldSpace(Vector3.new(side * (size.X / 2 + 2.5), 0, local_.Z))
	refreshIgnore()
	local ignore = params.FilterDescendantsInstances
	table.insert(ignore, car)
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(out + Vector3.new(0, size.Y, 0), Vector3.new(0, -(size.Y + 30), 0), params)
	refreshIgnore()
	return hit and hit.Position + Vector3.new(0, 3, 0)
end

-- Out of the car beside its door, and its body back on the server. The seat's weld is taken off here (2026-12-09
-- evening, developer: "When I leav ethe car, my crew can't leave"): the driver's device simulates the whole car with the
-- member welded in, so the server's Sit = false and a jump never let go of the seat.
local function getOut(member: Member, ai: any?)
	local sitTrack, rideTrack = member.sitTrack, member.rideTrack
	member.sitTrack, member.rideTrack = nil, nil
	local function stopSeatTracks()
		if rideTrack then
			rideTrack:Stop(0.2)
		end
		if sitTrack then
			sitTrack:Stop(0.2)
		end
	end
	local seat = member.seat
	if not seat then
		stopSeatTracks()
		return
	end
	if rideOut[member] and ai and not ai.destroyed then
		DriveByServer.npc(ai.character, seat, nil) -- (in from the window first)
	end
	rideOut[member] = nil
	if ai and not ai.destroyed and ai.weapon then
		ai:setHolstered(member.passive == true or member.relaxed == true or CrewConfig.trait(member.key).noFight == true)
	end
	member.seat = nil
	local doorCar, doorSide = SeatHop.wayIn(seat)
	local live = ai ~= nil and not ai.destroyed and ai.humanoid.Health > 0
	if ai and not ai.destroyed then
		for _, weld in seat:GetChildren() do
			if weld:IsA("Weld") and weld.Name == "SeatWeld" and weld.Part1 and weld.Part1:IsDescendantOf(ai.character) then
				weld:Destroy()
			end
		end
		ai.humanoid.Sit = false
	end
	local function serverOwns()
		task.delay(0.5, function()
			if ai.destroyed or ai.humanoid.SeatPart then
				return -- (still welded to the car: setting the owner would take the car off its driver)
			end
			for _, part in ai.character:GetDescendants() do
				if part:IsA("BasePart") then
					pcall(part.SetNetworkOwner, part, nil)
				end
			end
		end)
	end
	-- the realistic way out through the door (SeatHop.npcOut)
	if ai and live and SeatHop.npcOut(ai, seat, stopSeatTracks, serverOwns) then
		return
	end
	-- no door (or no body to move): out beside the car at once, as before
	stopSeatTracks()
	if doorCar and doorSide then
		SeatHop.swingDoor(doorCar, doorSide, true)
		SeatHop.swingDoor(doorCar, doorSide, false, 0.9)
	end
	if ai and not ai.destroyed then
		local at = besideCar(seat)
		if at then
			ai.character:PivotTo(CFrame.new(at) * (ai.rootPart.CFrame - ai.rootPart.Position))
		else
			ai.humanoid.Jump = true
		end
		ai.moveLockUntil = 0
		serverOwns()
	end
end

local function put(ai: any, at: Vector3, face: Vector3)
	ai:_stopMoving()
	local look = flat(face - at)
	ai.character:PivotTo(if look.Magnitude > 0.1 then CFrame.lookAt(at, at + look) else CFrame.new(at))
end

-- Where a member comes back: the owner's plot (where the owner spawns), or beside the owner without one.
local function homeSpot(owner: Player, index: number): Vector3?
	local plots = Workspace:FindFirstChild("Plots")
	local plot = plots and plots:FindFirstChild(tostring(owner:GetAttribute("Plot") or ""))
	if plot and plot:IsA("BasePart") then
		-- (2026-12-23, the compound stands on the plate) the two home guards at the vehicle gate, the rest at the Foundry
		local gate = index > 3
		local marker = PlotBuild.markerCFrame(plot.Name, if gate then "LaneGate" else "StartSpot")
		if marker then
			return (marker * CFrame.new(if gate then (index - 4.5) * 22 else (index - 2) * 5, 2, if gate then -8 else 3)).Position
		end
		return plot.Position + Vector3.new((index - 3) * 4, plot.Size.Y / 2 + 3, 6)
	end
	local root = ownerParts(owner)
	return root and root.Position
end

-- The spot a guarding or holding member keeps (nil: it follows the owner).
local function postOf(member: Member): Vector3?
	-- a puzzle it helps with, then the owner's "hold" order (2026-12-10, Crew.CrewTactics)
	if member.assist then
		if os.clock() < member.assist.untilAt then
			return member.assist.at
		end
		member.assist = nil
	end
	local orders = CrewTactics.ordersOf(member.owner)
	local hold = orders.hold
	if hold then
		-- the owner gone far off (a teleport, a drive): the hold ends and they follow again
		local root = ownerParts(member.owner)
		if root and (root.Position - hold).Magnitude > CrewService.HOLD_LEASH then
			orders.hold = nil
		else
			return hold + CrewService.formationSpot(CFrame.new(), member.index)
		end
	end
	-- an entrance while its owner robs, for one that cannot rob (2026-12-09 evening, Crew.CrewRobbery)
	local entrance = CrewRobbery.post(member)
	if entrance then
		return entrance
	end
	if member.order == "Guard" then
		return homeSpot(member.owner, member.index)
	elseif member.order == "Hold" then
		return member.hold
	end
	return nil
end

-- Guard the base / hold this spot: walk back to the post, stand there facing out, put there from far away.
-- Relaxed (2026-12-08, crew idles): the gun away (EnemyAI:setHolstered: the Hold clip fades so the idle shows, the
-- weapon hidden) and a prop-idle member takes out its prop (Config.PROP_IDLE). All of it comes back the moment it is not
-- calm, or sets off (follow, keepPost).
CrewService.RELAX_AFTER = 1.5
local function relax(member: Member, ai: any, on: boolean)
	if (member.relaxed == true) == on or not ai.weapon then
		return
	end
	member.relaxed = on
	-- (can't fight: the gun stays away, 2026-12-10; passive: away while walking too, 2026-12-19)
	ai:setHolstered(on or member.passive == true or CrewConfig.trait(member.key).noFight == true)
	if on then
		member.prop, member.propTrack = CrewConfig.holdProp(ai.character, member.key)
	else
		if member.propTrack then
			member.propTrack:Stop(0.12)
		end
		if member.prop then
			member.prop:Destroy()
		end
		member.prop, member.propTrack = nil, nil
	end
end

-- Passive (2026-12-19, developer: "Add aniamtion for each crew member for a passive mode where tehy don't use guns
-- (simulates realism when you walk to a robbery place without having to rob while having them not pull out their
-- weapons)"; picker "Mirror you + any threat"): its weapon stays away while its owner has none out and nothing
-- threatens (no fight, no standoff, no threat to the side); walking, it walks its own calm walk (Crew.Config.CALM_WALK,
-- EnemyAI's AnimWalkCalm). The owner drawing, or any threat, and it draws.
local function ownerArmed(owner: Player): boolean
	local character = owner.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute(DAMAGE_ATTRIBUTE) ~= nil
end
CrewService._ownerArmed = ownerArmed

local function keepPost(member: Member, ai: any, post: Vector3, now: number)
	local root = ai.rootPart :: BasePart
	local toPost = flat(post - root.Position).Magnitude
	if toPost > CrewService.TELEPORT_AT then
		local at = ground(post)
		if at then
			put(ai, at, at + Vector3.new(0, 0, -1))
		end
	elseif toPost <= (if member.moving then CrewService.FOLLOW_STOP else CrewService.FOLLOW_NEAR) then
		member.moving = false
		ai:_stopMoving()
	else
		member.moving = true
		relax(member, ai, false)
		ai:_releaseFacing()
		ai:_followPath(post, CrewService.STILL_WALK, now)
	end
end

-- EnemyAI's `follow` hook: a patrol think that found no target.
CrewService.OTHER_FLOOR = 7 -- studs of height: a threat this far above or below is on another floor (follow)
local function follow(member: Member, ai: any, now: number)
	member.toSpot = false
	local post = postOf(member)
	if post then
		keepPost(member, ai, post, now)
		return
	end
	local ownerRoot, ownerHum = ownerParts(member.owner)
	if not ownerRoot or not ownerHum then
		ai:_stopMoving()
		return
	end
	local root = ai.rootPart :: BasePart
	-- (2026-12-21 night) the owner seated, or getting in: the crew get in with them, each at its own door
	local seatPart = ownerHum.SeatPart or SeatHop.boarding[member.owner]
	local car = seatPart and seatPart.Parent
	if car and car:FindFirstChild("DriveSeat") then
		local sitting = ai.humanoid.SeatPart
		if sitting then
			-- in a seat the crew did not count (a Seat takes a body that touches it): in, as it is
			if sitting.Parent == car and sitting:IsA("Seat") then
				member.seat = sitting
				seated(member, ai, sitting)
			end
			return
		end
		local seat = freeSeat(car)
		if seat and (seat.Position - root.Position).Magnitude <= CrewService.SEAT_REACH then
			sitIn(member, ai, seat)
		else
			ai:_stopMoving() -- waits; catches up once the owner is out (TELEPORT_AT)
		end
		return
	end
	-- whoever hurts the owner or the crew, out of its sight: it goes to them (picker "Bodyguard reflex", 2026-12-10)
	if not ai.peaceful and not CrewTactics.regrouping(member.owner) then
		local threat = CrewTactics.threats(member.owner, ownerRoot.Position)[1]
		local threatRoot = threat and threat:FindFirstChild("HumanoidRootPart") :: BasePart?
		if threatRoot then
			member.moving = true
			relax(member, ai, false)
			ai:_releaseFacing()
			-- one on another floor (2026-12-16, playtest: the News Station's balcony guard shot its owner for 18 s while
			-- the crew stood below; no path leads up there): to its owner's side instead, in the shooter's sight, where
			-- EnemyAI's search finds it
			local goal = threatRoot.Position
			if math.abs(goal.Y - root.Position.Y) > CrewService.OTHER_FLOOR then
				goal = ownerRoot.Position
				-- walking to its owner: the stuck rescue watches it (2026-12-17 night playtest: with the owner up on the
				-- News Station's upper floor too, three members stood under them for 16 s; no path, never put)
				member.toSpot = true
			end
			ai:_followPath(goal, math.max(ownerHum.WalkSpeed, 16) + 6, now)
			return
		end
	end
	local spot = CrewService.formationSpot(ownerRoot.CFrame, member.index)
	local toOwner = (ownerRoot.Position - root.Position).Magnitude
	local toSpot = flat(spot - root.Position).Magnitude
	-- on another floor than its owner it is not there yet, however near across (2026-12-17 night playtest: members stood
	-- 11 studs under their owner on an upper floor, "at" their spots by flat distance)
	if ownerHum.FloorMaterial ~= Enum.Material.Air and math.abs(ownerRoot.Position.Y - root.Position.Y) > CrewService.OTHER_FLOOR then
		toSpot = math.max(toSpot, CrewService.STUCK_FAR)
	end
	local ownerVel = flat(ownerRoot.AssemblyLinearVelocity)
	local mode = CrewService.mode(toSpot, toOwner, member.moving == true, ownerVel.Magnitude >= 2)
	member.moving = mode == "walk" or mode == "run"
	member.toSpot = member.moving
	if member.moving then
		-- the prop away as it sets off (measured 2026-12-08: waiting for the walk clip to show it, it ran a second counting
		-- cash)
		relax(member, ai, false)
	end
	if mode == "teleport" then
		local at = ground(spot) or ground(ownerRoot.Position)
		if at then
			put(ai, at, ownerRoot.Position)
		end
	elseif mode == "stand" then
		ai:_stopMoving()
		-- squaring off with another player's crew (2026-12-17 night, picker "Standoff and callouts"): it faces them
		local rival = member.standoff
		local rivalRoot = rival and rival:FindFirstChild("HumanoidRootPart") :: BasePart?
		ai:_faceTowards(if rivalRoot then rivalRoot.Position else root.Position + flat(ownerRoot.CFrame.LookVector) * 10)
	else
		ai:_releaseFacing()
		local speed = if mode == "run" then math.max(ownerVel.Magnitude, ownerHum.WalkSpeed) + 8
			else CrewService.paceSpeed(ownerVel.Magnitude, toSpot)
		if toOwner < SIGHT_AT and not Workspace:Raycast(root.Position, spot - root.Position, params) then
			ai:_clearPath()
			ai.humanoid.WalkSpeed = speed
			-- aimed where the spot will be at the next think (measured: aimed at where it was, it got there early and
			-- stood till the think, 27 then 0.9 studs/s by turns)
			ai.humanoid:MoveTo(spot + ownerVel * LEAD)
		else
			ai:_followPath(spot, speed, now)
		end
	end
end

local function onDied(member: Member)
	CrewRobbery.drop(member, member.ai and member.ai.rootPart and member.ai.rootPart.Position) -- (its bag falls)
	getOut(member, nil)
	member.ai = nil
	member.moving = nil
	local back = CrewService.BACK_AFTER
	-- a healer with a revive (B6 Patch, 2026-12-08 Polly Gray; Config.HEALERS) up: back that soon, once each life of
	-- the healer; the fastest one up does it
	local medic
	for _, other in CrewService.crews[member.owner] or {} do
		local healer = CrewConfig.HEALERS[CrewConfig.ability(other.key)]
		if other ~= member and healer and healer.revive and other.ai and not other.ai.destroyed and not other.reviveUsed
			and healer.revive < back
		then
			medic, back = other, healer.revive
		end
	end
	if medic then
		medic.reviveUsed = true
		RosterService.news(member.owner, `{medic.name} is patching up {member.name}: back in {back} s.`)
	end
	member.backAt = os.clock() + back
	member.owner:SetAttribute(`CrewBack{member.index}`, Workspace:GetServerTimeNow() + back)
end

-- First targets (B4): EnemyAI's `rank` hook, lowest first. Each choice is the distance with its kind pulled forward.
local FIRST = 1000 -- studs: more than detectionRadius, so a preferred kind always beats a nearer other one
local function rankFor(member: Member): ((any, number) -> number)?
	local target = member.target
	if target == "Police" or target == "Gangs" then
		local want = if target == "Police" then "Police" else "Criminal"
		return function(other: any, distance: number): number
			return if other.character:GetAttribute("Faction") == want then distance - FIRST else distance
		end
	elseif target == "Weakest" then
		return function(other: any, distance: number): number
			return other.humanoid.Health * 10 + distance * 0.01
		end
	elseif target == "Protect" then
		return function(other: any, distance: number): number
			local root = ownerParts(member.owner)
			return if root then (other.rootPart.Position - root.Position).Magnitude else distance
		end
	end
	return nil
end

-- Sharper crew fights (2026-12-17 night; developer: "add more ideas and sharpen the crew system. Especially what happens
-- when a crew engages with another crew"; pickers "Smarter crew fights", "Retreat and rewards", "Standoff and callouts").
CrewService.SPREAD = 25 -- studs of rank a target loses for each teammate already on it (each takes its own opponent)
CrewService.DUEL = 60 -- studs of rank a Legendary gains on another player's Legendary (they seek each other out)
CrewService.FINISH = 40 -- studs of rank a target under FINISH_AT of its health gains: spread out, but finish the weak
CrewService.FINISH_AT = 0.35 -- (live test: three spread Rookies left five rivals at 15 to 90% and downed none in 9 s)
CrewService.GUARD_NEAR = 22 -- studs from its owner the bodyguard keeps to in a fight (one member stays on you)
CrewService.TIGHT = 30 -- studs from its owner an outnumbered crew keeps to (Crew.FeudService's CrewOutnumbered)
CrewService.FALL_BACK_AT = 0.3 -- of its health: it falls back to a healer of its crew, else behind its owner
CrewService.FALL_BACK_FOR = 4
CrewService.FALL_BACK_AGAIN = 15
CrewService.FALL_BACK_HEAL = 0.2 -- of its health a healer gives it once it is there
CrewService.STANDOFF = 35 -- studs: another player's crew member this near and not a rival: it squares off
CrewService.STANDOFF_AGAIN = 45 -- s before it calls out the same crew again

local function modelOf(target: any): Model?
	if typeof(target) == "Instance" then
		if target:IsA("Player") then
			return target.Character
		elseif target:IsA("Model") then
			return target
		end
	end
	return nil
end

-- How many of its teammates already fight `model`.
local function onIt(member: Member, model: Model): number
	local n = 0
	for _, other in CrewService.crews[member.owner] or {} do
		local ai = other ~= member and other.ai
		if ai and not ai.destroyed and modelOf(ai.target) == model then
			n += 1
		end
	end
	return n
end

local function isLegendary(key: unknown): boolean
	local character = typeof(key) == "string" and CrewConfig.byKey[key]
	return character ~= nil and character ~= false and character.rarity == "Legendary"
end

-- The member that stays on its owner in a fight: a healer, else a tank, else the lowest slot, among two or more
-- following members out (one alone fights as before).
local function bodyguardOf(owner: Player): Member?
	local best, bestScore, count = nil, math.huge, 0
	for index, other in CrewService.crews[owner] or {} do
		local ai = other.ai
		if index <= CrewConfig.FOLLOWERS and ai and not ai.destroyed and not other.seat and not ai.peaceful
			and (other.order == "Follow" or other.order == nil)
		then
			count += 1
			local class = CrewConfig.classOf(other.key)
			local score = index + (if class == "HEALER" then -20 elseif class == "TANK" then -10 else 0)
			if score < bestScore then
				best, bestScore = other, score
			end
		end
	end
	return if count >= 2 then best else nil
end
CrewService.bodyguardOf = bodyguardOf

-- Threats first (picker "Bodyguard reflex", 2026-12-10: whoever hurts the owner or the crew, or the owner points at),
-- then the member's own first-target setting. Since 2026-12-17 night: each takes its own opponent (SPREAD), Legendaries
-- seek each other out (DUEL), the badly hurt are finished off (FINISH), and a member kept tight (`tight`) takes only
-- targets near its owner.
local function rankWithThreats(member: Member, base: ((any, number) -> number)?): (any, number) -> number
	return function(other: any, distance: number): number
		local threat = CrewTactics.isThreat(member.owner, other.character)
		-- never one further from its owner than the fight leash (DROP_AT against a threat, DROP_NEAR else): EnemyAI
		-- searches round the member, so a member left far off (its owner teleported or respawned) kept finding the nearest
		-- hostile there and never came back (2026-12-16 playtest: 18 s by a Casino guard 1,900 studs from its owner)
		local ownerRoot = ownerParts(member.owner)
		local at = other.rootPart
		local reach = if threat then CrewService.DROP_AT else CrewService.DROP_NEAR
		if member.tight then
			reach = math.min(reach, member.tight + 20)
		end
		if ownerRoot and at and (at.Position - ownerRoot.Position).Magnitude > reach then
			return math.huge
		end
		local score = if threat then distance - FIRST * 2 elseif base then base(other, distance) else distance
		score += onIt(member, other.character) * CrewService.SPREAD
		local hurt = other.character:FindFirstChildOfClass("Humanoid")
		if hurt and hurt.MaxHealth > 0 and hurt.Health / hurt.MaxHealth < CrewService.FINISH_AT then
			score -= CrewService.FINISH
		end
		if isLegendary(member.key) and other.character:GetAttribute("Faction") == "Crew"
			and isLegendary(other.character:GetAttribute("CrewKey"))
		then
			score -= CrewService.DUEL
		end
		return score
	end
end
CrewService.rankWithThreats = rankWithThreats -- (Crew_Test)

-- Hurt (FALL_BACK_AT of its health) in a fight: it falls back FALL_BACK_FOR s to a healer of its crew (who patches it up
-- FALL_BACK_HEAL), else behind its owner away from the nearest threat, holding its fire. True while it falls back.
local function fallBackStep(member: Member, ai: any, ownerRoot: BasePart, now: number, EnemyAI: any): boolean
	local humanoid = ai.humanoid :: Humanoid
	if member.fallBackUntil and now < member.fallBackUntil then
		local goal, healer = nil, nil
		for _, other in CrewService.crews[member.owner] or {} do
			local otherAi = other ~= member and other.ai
			if otherAi and not otherAi.destroyed and CrewConfig.HEALERS[CrewConfig.ability(other.key)] then
				goal, healer = otherAi.rootPart.Position, other
				break
			end
		end
		if not goal then
			local threat = CrewTactics.threats(member.owner, ownerRoot.Position)[1]
			local threatRoot = threat and threat:FindFirstChild("HumanoidRootPart") :: BasePart?
			local away = if threatRoot then flat(ownerRoot.Position - threatRoot.Position) else Vector3.zero
			goal = ownerRoot.Position + (if away.Magnitude > 0.1 then away.Unit else -ownerRoot.CFrame.LookVector) * 6
		end
		local there = flat((goal :: Vector3) - ai.rootPart.Position).Magnitude <= 5
		if there and healer and not member.patched then
			member.patched = true
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * CrewService.FALL_BACK_HEAL)
		end
		ai:_setTarget(nil)
		ai:_setState(EnemyAI.State.Patrol)
		ai.moveLockUntil = now + CrewService.TICK + 0.1
		member.moving = not there
		relax(member, ai, false)
		if there then
			ai:_stopMoving()
		else
			ai:_releaseFacing()
			ai:_followPath(goal :: Vector3, ai.config.chaseSpeed, now)
		end
		ai:_updateLocomotionAnimation()
		return true
	end
	member.fallBackUntil, member.patched = nil, nil
	local fighting = ai.state == EnemyAI.State.Chase or ai.state == EnemyAI.State.Attack
	if fighting and not ai.peaceful and humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth < CrewService.FALL_BACK_AT
		and now >= (member.fallBackAt or 0)
	then
		member.fallBackUntil = now + CrewService.FALL_BACK_FOR
		member.fallBackAt = now + CrewService.FALL_BACK_AGAIN
		Callouts.say(ai.character, "FallBack", 0.8)
		return true
	end
	return false
end

-- Spread out (2026-12-17 night, Gas2Go playtest: three members took the same officer while a second one shot at them;
-- EnemyAI keeps an NPC target until it drops, so the rank's SPREAD acted only at the moment of picking): a member whose
-- target has more of its teammates on it than another foe fighting the crew moves to that one (a fewer-count foe in
-- reach and in sight); at most once a SPREAD_EVERY s each, never off a badly hurt target (finish it). A target that is
-- gone (despawned) is let go at once (it stood "Fighting" 6 s on nothing).
CrewService.SPREAD_EVERY = 1
CrewService.SPREAD_REACH = 45 -- studs from the member: a foe this near is taken unseen (it goes after it)
local function spreadStep(member: Member, ai: any, ownerRoot: BasePart, now: number, EnemyAI: any)
	local current = modelOf(ai.target)
	if current and current.Parent == nil then
		ai:_setTarget(nil)
		ai:_setState(EnemyAI.State.Patrol)
		return
	end
	if not current or ai.peaceful or now < (member.spreadAt or 0)
		or (ai.state ~= EnemyAI.State.Chase and ai.state ~= EnemyAI.State.Attack)
	then
		return
	end
	member.spreadAt = now + CrewService.SPREAD_EVERY
	local hurt = current:FindFirstChildOfClass("Humanoid")
	if hurt and hurt.MaxHealth > 0 and hurt.Health / hurt.MaxHealth < CrewService.FINISH_AT then
		return
	end
	local others = onIt(member, current)
	if others == 0 then
		return
	end
	local owner = member.owner
	local reach = if member.tight then member.tight + 20 else CrewService.DROP_AT
	local best, bestCount, bestD = nil, others, math.huge
	local function consider(model: Model, root: BasePart?, fightingUs: boolean)
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if model == current or not fightingUs or not root or not humanoid or humanoid.Health <= 0 or EnemyAI.outOfFight(model) then
			return
		end
		local d = (root.Position - ownerRoot.Position).Magnitude
		local n = onIt(member, model)
		-- (in sight, or near enough to go after: shelves hid the second officer in the Gas2Go playtest, so no one moved)
		if d <= reach and (n < bestCount or (best ~= nil and n == bestCount and d < bestD)) and ai:_hostileTo(model)
			and ((root.Position - ai.rootPart.Position).Magnitude <= CrewService.SPREAD_REACH or ai:canSee(model))
		then
			best, bestCount, bestD = model, n, d
		end
	end
	for _, e in EnemyAI.getLive() do
		local on = modelOf(e.target)
		consider(e.character, e.rootPart, e.target == owner or (on ~= nil and on:GetAttribute("CrewOwner") == owner.UserId)
			or CrewTactics.isThreat(owner, e.character))
	end
	for _, guard in CollectionService:GetTagged("Witness") do -- (posted guards: their foe mark, CrewTactics)
		if guard:IsA("Model") and guard:GetAttribute("WitnessRole") == "Guard" then
			consider(guard, guard:FindFirstChild("HumanoidRootPart") :: BasePart?, CrewTactics.isThreat(owner, guard))
		end
	end
	if best then
		ai:_setTarget(best)
		local root = best:FindFirstChild("HumanoidRootPart") :: BasePart?
		ai.lastKnownPosition = root and root.Position
	end
end

-- Another player's crew member near it, in sight and not a rival (a rival it fights: EnemyAI's search), or nil: it
-- squares off with it while calm (`follow` faces it; `tick` keeps its gun out) and calls them out once a while.
local function standoffOf(member: Member, ai: any, now: number): Model?
	if ai.peaceful or ai.target ~= nil then
		return nil
	end
	local root = ai.rootPart :: BasePart
	local best, bestD = nil, CrewService.STANDOFF
	-- (the other players' crews only: every member, every tick, so not the whole Enemy tag)
	for owner, list in CrewService.crews do
		if owner ~= member.owner then
			for _, other in list do
				local otherAi = other.ai
				local model = otherAi and not otherAi.destroyed and otherAi.character
				if model and otherAi.humanoid.Health > 0 and not model:GetAttribute("CrewHidden") then
					local d = (otherAi.rootPart.Position - root.Position).Magnitude
					if d < bestD then
						best, bestD = model, d
					end
				end
			end
		end
	end
	if not best or Rivals.rivals(ai.character, best) or not ai:canSee(best) then
		return nil
	end
	local key = best:GetAttribute("CrewOwner") :: number
	local said = member.standoffSaid or {}
	member.standoffSaid = said
	if now >= (said[key] or 0) then
		said[key] = now + CrewService.STANDOFF_AGAIN
		Callouts.say(ai.character, "Rival", 0.7)
	end
	return best
end

-- The member's settings onto its AI (each tick: the menu can change them at any time).
local function applySettings(member: Member, ai: any)
	ai.peaceful = (member.order == "StayOut" or CrewConfig.trait(member.key).noFight) or nil -- (B6: "Can't fight")
	local want = member.target or "Nearest" -- (a sentinel: the threats' rank is set the first time too)
	if ai.rankFor ~= want then
		ai.rankFor = want
		ai.rank = rankWithThreats(member, rankFor(member))
	end
end

-- Level, stars, trait and The Boss (B5 / B6): health and the weapon's damage times the member's multipliers, kept in
-- step in place (health keeps its share).
local function applyStats(member: Member, ai: any)
	local humanoid = ai.humanoid :: Humanoid
	if member.baseHealth and humanoid and humanoid.Health > 0 then
		local share = humanoid.Health / math.max(humanoid.MaxHealth, 1)
		humanoid.MaxHealth = math.floor(member.baseHealth * (member.health or 1) + 0.5)
		humanoid.Health = humanoid.MaxHealth * share
	end
	local weapon = ai.weapon
	if member.baseDamage and weapon then
		weapon:SetAttribute(DAMAGE_ATTRIBUTE, member.baseDamage * (member.damage or 1))
	end
end

-- ===== Looks (B6) =====
-- The Offender rig dressed once per character (Crew.Looks) at start, kept in ServerStorage.CrewLooks for
-- EnemyRig.build to clone; one still loading or failed comes out as the Offender. Only clothes, accessories, skin and
-- scale change (`GetAppliedDescription` keeps the body parts, so the hand grip and the rig stay as built).
local SKIN = { Color3.fromRGB(255, 224, 196), Color3.fromRGB(241, 194, 160), Color3.fromRGB(234, 184, 146),
	Color3.fromRGB(214, 161, 120), Color3.fromRGB(198, 140, 104), Color3.fromRGB(175, 118, 82),
	Color3.fromRGB(150, 98, 66), Color3.fromRGB(124, 80, 52), Color3.fromRGB(98, 62, 42), Color3.fromRGB(72, 46, 32) }
	-- (CivilianService's tones, the same 0-based index the civilians' outfits use)
local Looks = require(script.Parent.Looks)
local ACCESSORY_PROPS = { h = "HairAccessory", hat = "HatAccessory", face = "FaceAccessory", neck = "NeckAccessory" }
local looks: { [string]: Model } = {}

-- A look is dressed in ServerStorage, where nothing simulates: a new head stays where its asset left it (3 to 745 studs
-- off, 2026-12-08 night), and the still copies (the crew menu's busts, the admin tiles) showed it there. Put it on the
-- neck by the two NeckRigAttachments, and whatever is joined to it (hats, hair, glasses: AccessoryRigidConstraint) the
-- same way.
local function settleHead(model: Model)
	local head, torso = model:FindFirstChild("Head"), model:FindFirstChild("UpperTorso")
	local a = torso and torso:FindFirstChild("NeckRigAttachment")
	local b = head and head:FindFirstChild("NeckRigAttachment")
	if not (head and torso and head:IsA("BasePart") and torso:IsA("BasePart") and a and b and a:IsA("Attachment")
		and b:IsA("Attachment")) then
		return
	end
	local move = torso.CFrame * a.CFrame * b.CFrame:Inverse() * head.CFrame:Inverse()
	head.CFrame = move * head.CFrame
	local moved = { [head] = true, [torso] = true }
	for _, joint in model:GetDescendants() do
		local p0, p1
		if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") then
			p0, p1 = joint.Part0, joint.Part1
		elseif joint:IsA("RigidConstraint") then
			p0, p1 = joint.Attachment0 and joint.Attachment0.Parent, joint.Attachment1 and joint.Attachment1.Parent
		end
		local other = if p1 == head then p0 elseif p0 == head then p1 else nil
		if other and other:IsA("BasePart") and not moved[other] then
			moved[other] = true
			other.CFrame = move * other.CFrame
		end
	end
end

-- The 3D clothes (2026-12-24, developer: "copy real life 1:1 looks ... with 3D clothing"): one skinned mesh a character,
-- ServerStorage.CrewClothes.<key> (made by Art/Crew/kit), worn as an accessory. No WrapLayer: its bones carry the body parts'
-- names, so Roblox moves the skin with the parts, as long as a joint (AnimationConstraint or BallSocket) still holds them.
local function wear(model: Model, humanoid: Humanoid, key: string)
	local clothes = ServerStorage.CrewClothes:FindFirstChild(key):Clone()
	clothes.Name = "Clothes3D"
	local chest = (model:FindFirstChild("UpperTorso") :: any).BodyFrontAttachment :: Attachment
	clothes.Handle.BodyFrontAttachment.Position = chest.Position - Vector3.new(0, clothes:GetAttribute("Rise"), 0)
	humanoid:AddAccessory(clothes)
end

-- The accessories of one kind: how the attachment's name starts (Hair, Hat, Face, Neck), or a word in the item's name.
local function each(model: Model, kind: string, fn: (Accessory, any, any) -> ())
	local done = 0
	for _, a in model:GetChildren() do
		local at = a:IsA("Accessory") and a:FindFirstChildWhichIsA("Attachment", true)
		if at and (at.Name:sub(1, #kind) == kind or a.Name:find(kind, 1, true)) then
			fn(a :: Accessory, a:FindFirstChild("Handle"), at)
			done += 1
		end
	end
	assert(done > 0, "no accessory of kind " .. kind)
end

-- A hair or beard in one flat colour, its own texture off, so the two match.
local function tint(model: Model, kind: string, colour: Color3)
	each(model, kind, function(_, handle)
		for _, d in handle:GetDescendants() do
			if d:IsA("SurfaceAppearance") then
				d:Destroy()
			elseif d:IsA("SpecialMesh") then
				d.TextureId = ""
			end
		end
		if handle:IsA("MeshPart") then
			handle.TextureID = ""
		end
		handle.Color, handle.Material = colour, Enum.Material.SmoothPlastic
	end)
end

-- The accessories of a kind in another size, then moved: { sx, sy, sz, dx, dy, dz }. OriginalSize and OriginalPosition too,
-- or the body's scaling puts the old size back.
local function refit(model: Model, humanoid: Humanoid, kind: string, n: { number })
	local size, move = Vector3.new(n[1], n[2], n[3]), Vector3.new(n[4], n[5], n[6])
	each(model, kind, function(worn)
		local a = worn:Clone()
		worn:Destroy()
		local handle, at = a:FindFirstChild("Handle") :: any, a:FindFirstChildWhichIsA("Attachment", true) :: any
		for _, d in handle:GetDescendants() do
			if d:IsA("JointInstance") or d:IsA("RigidConstraint") or d:IsA("WeldConstraint") then
				d:Destroy()
			end
		end
		handle.Size *= size
		at.Position = at.Position * size + move
		handle.OriginalSize.Value *= size
		at.OriginalPosition.Value = at.OriginalPosition.Value * size + move
		humanoid:AddAccessory(a)
	end)
end

local function dress(model: Model, key: string, look: Looks.Look)
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	for _, child in model:GetChildren() do
		if child:IsA("Accessory") or child:IsA("Clothing") or child:IsA("ShirtGraphic") then
			child:Destroy()
		end
	end
	local d = humanoid:GetAppliedDescription()
	d:SetAccessories({}, true)
	for _, prop in { "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShouldersAccessory",
		"FrontAccessory", "BackAccessory", "WaistAccessory" } do
		(d :: any)[prop] = ""
	end
	d.Shirt, d.Pants, d.GraphicTShirt = 0, 0, 0 -- (no classic clothes: Roblox bakes those down to a blur)
	for slot, prop in ACCESSORY_PROPS do
		local id = (look :: any)[slot] -- (h nil: bald)
		if id then
			(d :: any)[prop] = if type(id) == "table" then table.concat(id, ",") else tostring(id) -- (a slot of several)
		end
	end
	local skin = SKIN[look.skin % #SKIN + 1]
	for _, part in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do
		local cloth = look.body and look.body[part] -- (what shows between the 3D clothes and under them)
		;(d :: any)[part .. "Color"] = if cloth then Color3.fromHex(cloth) else skin
	end
	d.WidthScale, d.DepthScale, d.HeightScale = look.width or 1, look.width or 1, look.height or 1
	d.Head = look.head -- its marketplace dynamic head (2026-12-08), tinted by HeadColor
	humanoid:ApplyDescription(d)
	wear(model, humanoid, key)
	for kind, hex in look.tint or {} do
		tint(model, kind, Color3.fromHex(hex))
	end
	for kind, n in look.fit or {} do
		refit(model, humanoid, kind, n)
	end
	-- The template's visible head is a block head welded over the mesh head (Head.ClassicHead, NpcFaces, with the face
	-- decal). A look with its own head shows that one instead, marked OwnFace: NpcFaces leaves it alone and Crew.Faces
	-- poses its FaceControls. Without one the block head stays, coloured (the description doesn't, 2026-12-08).
	local head = model:FindFirstChild("Head")
	local classic = head and head:FindFirstChild("ClassicHead")
	if head and head:IsA("BasePart") and head:FindFirstChildOfClass("FaceControls") then
		if classic then
			classic:Destroy()
		end
		head.Transparency = 0
		head:SetAttribute("RandomFace", nil)
		head:SetAttribute("OwnFace", true)
		settleHead(model)
	elseif classic and classic:IsA("BasePart") then
		classic.Color = skin
	end
end

-- A look as the crew room shows it (Crew.CrewStage, client, 2026-12-06): the body, clothes and accessories only, in
-- ReplicatedStorage.CrewLooks. No weapon, sounds, ragdoll joints or AI values.
local function shownCopy(model: Model): Model
	local copy = model:Clone()
	for _, d in copy:GetDescendants() do
		if d:IsA("Tool") or d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Folder")
			or d:IsA("ValueBase") or d:IsA("TouchTransmitter") or d:IsA("BallSocketConstraint") or d:IsA("NoCollisionConstraint")
		then
			d:Destroy()
		end
	end
	return copy
end

local function buildLooks()
	local base = ServerStorage.EnemyTemplates:FindFirstChild(CrewService.TEMPLATE)
	if not base then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "CrewLooks"
	folder.Parent = ServerStorage
	local shown = Instance.new("Folder")
	shown.Name = "CrewLooks"
	shown.Parent = ReplicatedStorage
	for key, look in Looks do
		task.spawn(function()
			local model = base:Clone()
			model.Name = "Crew_" .. key
			model.Parent = folder
			local ok, err = pcall(dress, model, key, look)
			if ok then
				looks[key] = model
				shownCopy(model).Parent = shown
			else
				warn(`[Crew] the look of {key} did not load: {err}`)
				model:Destroy()
			end
		end)
	end
end

local function plateText(member: Member): string
	return string.upper(`{member.name} · {CrewConfig.classOf(member.key)}`) -- (its kind: 2026-12-10, was "· <owner>'s crew")
end

-- Its level on its plate: a chip in its rarity's colour left of the name (2026-12-11, developer: "modify the crew's HUD
-- on the top left and their overhead to see their levels too"; picker "Chip left of the name"). KitSkip: Kit.text would
-- pad and outline it; the chip is drawn here. Made once, its text and colour set again on a level up.
local function showLevel(member: Member, character: Model)
	local plate = character:FindFirstChild("CrewGUI", true)
	local info = plate and plate:FindFirstChild("Info", true)
	local name = info and info:FindFirstChild("Name")
	if not info or not name or not name:IsA("TextLabel") then
		return
	end
	local chip = info:FindFirstChild("Level") :: TextLabel?
	if not chip then
		name.Position, name.Size = UDim2.fromScale(0.6, 0.5), UDim2.fromScale(0.76, 0.75)
		local c = Instance.new("TextLabel")
		c.Name = "Level"
		c:SetAttribute("KitSkip", true)
		c.AnchorPoint = Vector2.new(0, 0.5)
		c.Position = UDim2.fromScale(0.02, 0.5)
		c.Size = UDim2.fromScale(0.2, 0.75)
		c.BorderSizePixel = 0
		c.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold) -- (UI.Kit.FONT)
		c.TextScaled = true
		c.TextColor3 = Color3.fromRGB(26, 22, 34)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.35, 0)
		corner.Parent = c
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0.14, 0), UDim.new(0.14, 0)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0.08, 0), UDim.new(0.08, 0)
		pad.Parent = c
		c.Parent = info
		chip = c
	end
	local label = chip :: TextLabel
	local rarity = CrewConfig.byKey[member.key] and CrewConfig.byKey[member.key].rarity
	label.BackgroundColor3 = GachaConfig.COLORS[rarity] or Color3.fromRGB(170, 176, 188)
	label.Text = `LV {member.level or 1}`
end

local function spawnMember(member: Member, at: Vector3?)
	if not at then
		member.backAt = os.clock() + 2 -- (the owner between lives: soon again)
		return
	end
	local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI) :: any
	local EnemyRig = require(ServerScriptService.Enemy.Scripts.EnemyRig) :: any
	local owner = member.owner
	local template = looks[member.key] or ServerStorage.EnemyTemplates:FindFirstChild(CrewService.TEMPLATE)
	local character, weapon, config
	if template then
		character, weapon, config = EnemyRig.build(template, plateText(member), member.gear)
	end
	if not character or not weapon then
		warn("[Crew] no rig from template " .. CrewService.TEMPLATE)
		return
	end
	-- its own hold and fire for this weapon (2026-12-09, Crew.WeaponAnims): before EnemyAI.new loads the Tool's clips
	WeaponAnims.apply(member.key, weapon)
	character:SetAttribute("Faction", "Crew")
	character:SetAttribute("CrewOwner", owner.UserId)
	game:GetService("CollectionService"):AddTag(character, "CrewSide") -- (its side's shots pass through it: Blaster castRays)
	character:SetAttribute("EnemyTemplate", "Crew") -- (no gang kill counts: quests, weapon XP)
	character:SetAttribute("CrewSlot", member.index) -- (the HUD strip, 2026-12-10: StarterPlayerScripts.CrewStrip)
	character:SetAttribute("CrewName", member.name)
	character:SetAttribute("CrewKey", member.key) -- (its kills give it crew XP, Crew.RosterService)
	-- its own idle, walk and run (2026-12-08, a marketplace pack each: Config.MOTION; EnemyAI's AnimIdle, AnimWalk, AnimRun)
	local idle, walk, run = CrewConfig.motion(member.key)
	character:SetAttribute("AnimIdle", idle)
	character:SetAttribute("AnimWalk", walk)
	character:SetAttribute("AnimRun", run)
	character:SetAttribute("AnimWalkCalm", CrewConfig.CALM_WALK[member.key]) -- (its weapon away: passive, 2026-12-19)
	character:SetAttribute("AnimJump", CrewConfig.JUMP.jump) -- (2026-12-11, everyone's: EnemyAI's jump clips)
	character:SetAttribute("AnimFall", CrewConfig.JUMP.fall)
	member.baseHealth = config.maxHealth
	member.baseDamage = tonumber(weapon:GetAttribute(DAMAGE_ATTRIBUTE))
	config.leashRadius = nil
	-- its trait (B6): speed on its walk and chase, accuracy as smaller aim errors, drawing police fire
	local trait = CrewConfig.trait(member.key)
	config.walkSpeed *= trait.speed or 1
	config.chaseSpeed *= trait.speed or 1
	config.attackRate = trait.rate -- (EnemyAI:_shotCooldown, a melee swing's clip and hit)
	if trait.accuracy and config.aim then
		for name, degrees in config.aim do
			if type(degrees) == "number" then
				config.aim[name] = degrees / trait.accuracy
			end
		end
	end
	if trait.taunt then
		character:SetAttribute("Taunt", CrewConfig.TAUNT_RANGE) -- (EnemyAI:_findTaunter)
	end
	member.reviveUsed, member.relaxed, member.calmSince, member.prop, member.propTrack = nil, nil, nil, nil, nil
	-- a friend's plate, not an enemy's red: UI.KitMap skins "CrewGUI" with the fill tinted its own colour
	local plate = character:FindFirstChild("EnemyGUI", true)
	local fill = plate and plate:FindFirstChild("Fill", true)
	if plate and fill and fill:IsA("Frame") then
		plate.Name = "CrewGUI"
		fill.BackgroundColor3 = GREEN
		showLevel(member, character)
	end
	local folder = Workspace:FindFirstChild("Enemies")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Enemies"
		folder.Parent = Workspace
	end
	EnemyRig.place(character, weapon, CFrame.new(at), folder)
	local ai = EnemyAI.new(character, weapon, at, function()
		onDied(member)
	end, config)
	ai.follow = function(self: any, now: number)
		follow(member, self, now)
	end
	member.ai = ai
	member.spawnedGear = member.gear
	applySettings(member, ai)
	applyStats(member, ai)
	if CrewConfig.trait(member.key).noFight then
		ai:setHolstered(true) -- (can't fight: no gun in its hands, ever; 2026-12-10)
	end
	owner:SetAttribute(`CrewBack{member.index}`, nil)
end

-- `keepBag`: only the body is made again (another weapon), so the bag stays on its back.
local function remove(member: Member, keepBag: boolean?)
	local ai = member.ai
	if keepBag then
		CrewRobbery.stop(member, ai)
	else
		CrewRobbery.drop(member, ai and ai.rootPart and ai.rootPart.Position) -- (its bag falls)
	end
	getOut(member, ai)
	member.ai, member.backAt = nil, nil
	member.owner:SetAttribute(`CrewBack{member.index}`, nil)
	if ai and not ai.destroyed then
		ai:destroy()
	end
end

-- What each slot asks for: the roster's (RosterService.slotMember), or CrewDemo's Rookies following.
type Want = { key: string, order: string, target: string, gear: string?, name: string, level: number?, hold: Vector3?,
	health: number?, damage: number?, at: Vector3? }
local function wanted(owner: Player): { [number]: Want }
	local demo = math.clamp(math.floor(tonumber(Workspace:GetAttribute("CrewDemo")) or 0), 0, CrewService.MAX)
	local want = {}
	if demo > 0 then
		for index = 1, demo do
			want[index] = { key = "Rookie", order = "Follow", target = "Nearest", name = "Rookie" }
		end
		return want
	end
	for slot = 1, CrewConfig.SLOTS do
		want[slot] = RosterService.slotMember(owner, slot) -- (nil: none, locked or away training)
	end
	return want
end

-- The members the roster's slots (or CrewDemo) ask for: a slot whose character or gear changed is replaced (gear: it
-- comes back where it stood, carrying the new weapon), new ones appear behind the owner (home slots at the plot); orders,
-- targets and names change in place.
local function sync(owner: Player)
	local want = wanted(owner)
	local crew = CrewService.crews[owner] or {}
	CrewService.crews[owner] = crew
	for index, member in crew do
		local w = want[index]
		if not w or w.key ~= member.key then
			remove(member)
			crew[index] = nil
		else
			member.order, member.target, member.hold, member.gear = w.order, w.target, w.hold, w.gear
			local statsChanged = member.health ~= w.health or member.damage ~= w.damage
			member.health, member.damage = w.health, w.damage
			local ai = member.ai
			if ai and not ai.destroyed then
				if member.spawnedGear ~= w.gear and not member.seat then
					local at = ai.rootPart.Position
					remove(member, true)
					spawnMember(member, at)
					ai = member.ai
				end
				if ai and member.name ~= w.name then
					member.name = w.name
					local label = ai.character:FindFirstChild("Name", true)
					local plate = ai.character:FindFirstChild("CrewGUI", true)
					if plate and label and label:IsA("TextLabel") and label:IsDescendantOf(plate) then
						label.Text = plateText(member)
					end
				end
				if ai and member.level ~= w.level then
					member.level = w.level
					showLevel(member, ai.character)
				end
				if ai then
					applySettings(member, ai)
					if statsChanged then
						applyStats(member, ai)
					end
				end
			end
			member.name, member.level = w.name, w.level
		end
	end
	local root
	for index, w in want do
		if not crew[index] then
			local member: Member = { owner = owner, index = index, key = w.key, order = w.order, target = w.target,
				gear = w.gear, name = w.name, level = w.level, hold = w.hold, health = w.health, damage = w.damage }
			local post = postOf(member)
			if post then
				crew[index] = member
				spawnMember(member, ground(post) or post)
			else
				root = root or ownerParts(owner)
				if root then
					crew[index] = member
					-- (out of the cab, or away from their post: from there, RosterService.land)
					spawnMember(member, ground(w.at or CrewService.formationSpot(root.CFrame, index)) or w.at or root.Position)
				end
			end
		end
	end
end

-- ===== Abilities that need no new clip (B6; the rest wait for clips, Crew.Config.ABILITY_LIVE) =====

local function alive(member: Member): any?
	local ai = member.ai
	return if ai and not ai.destroyed and ai.humanoid.Health > 0 then ai else nil
end
CrewService.alive = alive -- (Crew.TurfService, Crew.ChallengeService)

-- Anime sparkles round a member (a vanish, an offer, a heal; Combat.AnimeFX, 2026-12-08).
local function burst(ai: any, colour: Color3)
	local root = ai.rootPart
	if root then
		AnimeFX.at(root.Position, "Sparkles", colour, 6)
	end
end

-- Police (not heist guards) alive within LOU_RANGE of the owner.
local function policeNear(owner: Player): boolean
	local root = ownerParts(owner)
	if not root then
		return false
	end
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		if model:GetAttribute("Faction") == "Police" and model:GetAttribute("WitnessRole") ~= "Guard" then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local body = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if humanoid and humanoid.Health > 0 and body and (body.Position - root.Position).Magnitude <= CrewConfig.LOU_RANGE then
				return true
			end
		end
	end
	return false
end

local HEAL_GREEN = Color3.fromRGB(110, 235, 130)

-- The healers (Config.HEALERS) heal the crew near them (a green ring and sparkles on each hurt one); Lookout Lou warns the owner, while wanted, when police come near. (Patch's revive:
-- onDied; Thomas Shelby's share: Crew.RosterService; drawing fire: EnemyAI:_findTaunter. The Boss's rally went when
-- Arthur Morgan took the slot with Dead Eye, 2026-12-07 night: Crew.CrewAbilities.)
CrewService.OWNER_HEAL_AT = 0.6
CrewService.OWNER_HEAL = 0.25
CrewService.OWNER_HEAL_EVERY = 10
CrewService.LOOKOUT_EVERY = 20
CrewService.PORTER_REACH = 40
local function abilities(owner: Player, crew: { [number]: Member }, now: number)
	-- the heist lookout (picker "Heist roles", 2026-12-10): in its owner's heist the first SUPPORT member (else any) calls
	-- the police arriving (not the guards), once every LOOKOUT_EVERY s
	if owner:GetAttribute("InHeist") then
		local lookout
		for _, member in crew do
			if alive(member) then
				if CrewConfig.classOf(member.key) == "SUPPORT" then
					lookout = member
					break
				end
				lookout = lookout or member
			end
		end
		local state = CrewService.lookoutAt[owner]
		if lookout and now >= (state or 0) and policeNear(owner) then
			CrewService.lookoutAt[owner] = now + CrewService.LOOKOUT_EVERY
			RosterService.news(owner, `{lookout.name}: police coming in!`)
			Callouts.say(lookout.ai.character, "Spot")
		end
	end
	-- the porter (picker "Heist roles"): a strong member following close carries part of a heavy load (Animate2 lets
	-- the owner go faster under CarrySpeedCap while player attribute CrewPorter is on)
	local porter
	local ownerRoot = ownerParts(owner)
	for _, member in crew do
		local ai = alive(member)
		if ai and ownerRoot and CrewConfig.isStrong(member.key) and not member.seat
			and (ai.rootPart.Position - ownerRoot.Position).Magnitude <= CrewService.PORTER_REACH
		then
			porter = member.name
		end
	end
	if owner:GetAttribute("CrewPorter") ~= porter then
		owner:SetAttribute("CrewPorter", porter)
	end
	for _, member in crew do
		local ai = alive(member)
		if not ai then
			continue
		end
		local ability = CrewConfig.ability(member.key) -- (an icon runs a built ability, 2026-12-07)
		local healer = CrewConfig.HEALERS[ability] -- (Patch, Nairobi, Polly Gray, Poison Ivy)
		-- the owner hurt below OWNER_HEAL_AT and in reach: a big heal on them, on its own (2026-12-10, picker "Abilities on
		-- their own"; healers healed the crew only before)
		local ownerRoot, ownerHum = ownerParts(owner)
		if healer and ownerRoot and ownerHum and ownerHum.Health < ownerHum.MaxHealth * CrewService.OWNER_HEAL_AT
			and now >= (member.ownerHealAt or 0) and (ownerRoot.Position - ai.rootPart.Position).Magnitude <= healer.range
			and not PlayerRevive.isDowned(owner)
		then
			member.ownerHealAt = now + CrewService.OWNER_HEAL_EVERY
			ownerHum.Health = math.min(ownerHum.MaxHealth, ownerHum.Health + ownerHum.MaxHealth * CrewService.OWNER_HEAL)
			AnimeFX.at(ownerRoot.Position, "Heal", HEAL_GREEN, 6)
			RosterService.news(owner, `{member.name} patched you up.`)
		end
		if healer and now >= (member.nextAt or 0) then
			member.nextAt = now + healer.every
			for _, other in crew do
				local otherAi = alive(other)
				if otherAi and (otherAi.rootPart.Position - ai.rootPart.Position).Magnitude <= healer.range then
					local humanoid = otherAi.humanoid
					if humanoid.Health < humanoid.MaxHealth then -- the heal shows on a hurt one only (2026-12-08)
						AnimeFX.at(otherAi.rootPart.Position, "Heal", HEAL_GREEN, 5)
					end
					humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * healer.heal)
				end
			end
		elseif ability == "LookoutLou" and now >= (member.nextAt or 0) then
			member.nextAt = now + 1
			local near = (tonumber(owner:GetAttribute("WantedStars")) or 0) >= 1 and policeNear(owner)
			if near and not member.louNear and now >= (member.louAt or 0) then
				member.louAt = now + CrewConfig.LOU_COOLDOWN
				RosterService.news(owner, `{member.name}: police close by!`)
			end
			member.louNear = near
		end
	end
end

-- what Crew.CrewAbilities (the clip abilities, 2026-12-06) uses from here
local ABILITY_CTX = { alive = alive, news = RosterService.news, ownerParts = ownerParts, burst = burst }

-- Crew finishers (2026-12-09 afternoon, developer: "find more ideas on how we can make teh ai combat feel more entertaining
-- to watch"; picker "Crew finishers": "A crew member walks up to a downed or dazed gang member and plays one of our
-- finisher moves on them (the same clips you use)"): a hostile within FINISH_LOOK studs that is down and crawling or
-- dazed (fighters leave it alone: EnemyAI.outOfFight) is claimed by one member (FINISH_CHANCE, rolled once a body), who
-- runs to it and finishes it (Enemy.Scripts.Finishers.npcFinish). It gives up when the body gets up, dies, is finished
-- by someone else or ends up FINISH_LOOK + 20 studs away. True while it is busy with one (the tick does nothing else).
CrewService.FINISH_LOOK = 30
CrewService.FINISH_CHANCE = 1 -- (was 0.75; 2026-12-17 night Gas2Go playtest: a body left to the roll crawled 8 to 18 s beside
-- idle members and got up to fight again, which read as the crew ignoring it)
local finishRolled: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local finishClaimed: { [Model]: Member } = setmetatable({}, { __mode = "k" }) :: any

local function finishStep(member: Member, ai: any, EnemyAI: any): boolean
	local Finishers = require(ServerScriptService.Enemy.Scripts.Finishers) :: any
	local now = os.clock()
	local body = member.finishing
	if body then
		local humanoid = body:FindFirstChildOfClass("Humanoid")
		local bodyRoot = body.PrimaryPart
		local d = if bodyRoot then (bodyRoot.Position - ai.rootPart.Position).Magnitude else math.huge
		if now < (ai.moveLockUntil or 0) and body:GetAttribute("TakenDown") == true then
			return true -- its own move under way
		end
		if not (humanoid and bodyRoot and body.Parent) or not Finishers.npcCanFinish(body) or d > CrewService.FINISH_LOOK + 20 then
			member.finishing = nil
			finishClaimed[body] = nil
			return false
		end
		if d <= Finishers.NPC_RANGE then
			member.finishing = nil
			finishClaimed[body] = nil
			if Finishers.npcFinish(ai, humanoid) then
				Callouts.say(ai.character, "Finish")
				return true
			end
			return false
		end
		ai.moveLockUntil = now + CrewService.TICK + 0.1 -- (EnemyAI.think waits: this walk is the member's)
		ai:_followPath(bodyRoot.Position, ai.config.chaseSpeed, now)
		ai:_updateLocomotionAnimation()
		return true
	end
	if ai.peaceful or ai.state == EnemyAI.State.Dead or now < (ai.moveLockUntil or 0) then
		return false
	end
	local best, bestDistance = nil, CrewService.FINISH_LOOK
	local function consider(model: Model, bodyRoot: BasePart?)
		if bodyRoot and model ~= ai.character and not finishClaimed[model] and Finishers.npcCanFinish(model)
			and ai:_hostileTo(model)
		then
			local d = (bodyRoot.Position - ai.rootPart.Position).Magnitude
			if d <= bestDistance then
				best, bestDistance = model, d
			end
		end
	end
	for _, e in EnemyAI.getLive() do
		consider(e.character, e.rootPart)
	end
	-- posted heist guards too (GuardPost rigs, not EnemyAIs; 2026-12-17 night playtest: the crew stood idle beside a
	-- guard crawling at 5 health for 10 s, it got up and fought again)
	for _, guard in CollectionService:GetTagged("Witness") do
		if guard:GetAttribute("WitnessRole") == "Guard" and guard:IsA("Model") then
			consider(guard, guard.PrimaryPart)
		end
	end
	if not best then
		return false
	end
	if finishRolled[best] == nil then
		finishRolled[best] = math.random() < CrewService.FINISH_CHANCE
	end
	if not finishRolled[best] then
		return false
	end
	finishClaimed[best] = member
	member.finishing = best
	relax(member, ai, false)
	return true
end

-- Never lost, never in a pit (2026-12-10, developer: "during teh obby, they just fell straight down the pit and were no
-- help, they need to be professional in Obbies and puzzles"; "one of them totally disappeared"): a member falling
-- FALL_FOR s, more than FALL_DROP studs below its owner on solid ground, or not closer to its spot for STUCK_FOR s while
-- more than STUCK_FAR away is put beside the owner in a puff of smoke (on the owner's own floor: ground() looks down
-- from the owner's height). True when it was put.
CrewService.FALL_FOR = 0.6
CrewService.FALL_DROP = 14
CrewService.STUCK_FOR = 3
CrewService.STUCK_FAR = 16
local function besideOwner(member: Member, ai: any, ownerRoot: BasePart): boolean
	local spot = CrewService.formationSpot(ownerRoot.CFrame, member.index)
	local at = ground(Vector3.new(spot.X, ownerRoot.Position.Y, spot.Z)) or ground(ownerRoot.Position)
	if not at then
		return false
	end
	CrewRobbery.stop(member, ai) -- (never carried off still playing its rob clip, 2026-12-11)
	AnimeFX.at(ai.rootPart.Position, "Smoke", nil, 3)
	put(ai, at, ownerRoot.Position)
	AnimeFX.at(at, "Smoke", nil, 3)
	member.stuckSince, member.bestToSpot, member.fallingSince = nil, nil, nil
	return true
end

local function rescue(member: Member, ai: any, ownerRoot: BasePart, ownerHum: Humanoid, now: number): boolean
	local root = ai.rootPart :: BasePart
	local falling = ai.humanoid:GetState() == Enum.HumanoidStateType.Freefall
	member.fallingSince = if falling then member.fallingSince or now else nil
	if member.fallingSince and now - member.fallingSince >= CrewService.FALL_FOR then
		return besideOwner(member, ai, ownerRoot)
	end
	-- only while it walks to its spot behind the owner (not fighting, at a post, robbing or chasing a threat). `moving`
	-- and `toSpot` are only set by a follow: while it robs they stay from its last one, and a robber was put beside its
	-- owner mid-clip (2026-12-11, developer: "when my crew is robbing something, they still teleport to me while playing
	-- their robbing animation"), so a member with a rob job is never "following"
	local following = member.toSpot and member.moving and not member.rob
		and ai.state == require(ServerScriptService.Enemy.Scripts.EnemyAI).State.Patrol
	if following and ownerHum.FloorMaterial ~= Enum.Material.Air and ownerRoot.Position.Y - root.Position.Y > CrewService.FALL_DROP then
		return besideOwner(member, ai, ownerRoot) -- (down in a pit while its owner is up on the course)
	end
	-- stuck: walking to its spot without getting closer
	local spot = CrewService.formationSpot(ownerRoot.CFrame, member.index)
	local toSpot = (spot - root.Position).Magnitude
	-- (a member on another floor than its owner, stood or pacing under them, is stuck however near: 2026-12-17 night)
	local otherFloor = ownerHum.FloorMaterial ~= Enum.Material.Air
		and math.abs(ownerRoot.Position.Y - root.Position.Y) > CrewService.OTHER_FLOOR
	if not following or (toSpot < CrewService.STUCK_FAR and not otherFloor) then
		member.stuckSince, member.bestToSpot = nil, nil
		return false
	end
	-- (on another floor, climbing part of a ladder is no progress: each higher try restarted the clock, 2026-12-17 night)
	if not member.bestToSpot or (toSpot < member.bestToSpot - 2 and not otherFloor) then
		member.bestToSpot, member.stuckSince = toSpot, now
		return false
	end
	if now - (member.stuckSince or now) >= CrewService.STUCK_FOR then
		return besideOwner(member, ai, ownerRoot)
	end
	return false
end
CrewService.rescue = rescue -- (Crew_Test)

-- Picking the downed owner up (Crew.PlayerRevive): the reviver runs to them, kneels CHANNEL s (a hit on it starts the
-- kneel over) and gets them up. True while it is busy with it.
CrewService.REVIVE_RUN = 5
local function reviveStep(member: Member, ai: any, ownerRoot: BasePart, now: number): boolean
	local root = ai.rootPart :: BasePart
	local d = flat(ownerRoot.Position - root.Position).Magnitude
	ai:_setState(require(ServerScriptService.Enemy.Scripts.EnemyAI).State.Patrol)
	ai.moveLockUntil = now + CrewService.TICK * 2
	relax(member, ai, false)
	CrewRobbery.stop(member, ai) -- (it ran over still emptying a register, and was paid for it, 2026-12-24)
	if d > 4 then
		member.channelAt = nil
		member.reviveSince = member.reviveSince or now
		-- round the walls by a path; not there in REVIVE_RUN s (another floor, a locked room): put beside them
		if d > CrewService.TELEPORT_AT or now - (member.reviveSince :: number) > CrewService.REVIVE_RUN then
			member.reviveSince = now
			besideOwner(member, ai, ownerRoot)
			return true
		end
		ai:_followPath(ownerRoot.Position, 24, now)
		member.state = "Reviving"
		return true
	end
	ai.humanoid:MoveTo(root.Position)
	ai:_faceTowards(ownerRoot.Position)
	local health = ai.humanoid.Health
	if not member.channelAt or health < (member.channelHealth or health) - 0.5 then
		member.channelAt, member.channelHealth = now, health -- (started, or started over after a hit)
		local kneel = require(ReplicatedStorage.Combat.Clips).id("KneelDown")
		local animator = ai.humanoid:FindFirstChildOfClass("Animator")
		if kneel and animator then
			local anim = Instance.new("Animation")
			anim.AnimationId = kneel
			local ok, track = pcall(function()
				return animator:LoadAnimation(anim)
			end)
			if ok and track then
				track.Priority = Enum.AnimationPriority.Action3
				track:Play(0.15)
				task.delay(PlayerRevive.CHANNEL, function()
					track:Stop(0.2)
				end)
			end
		end
	end
	member.channelHealth = health
	member.state = "Reviving"
	if now - member.channelAt >= PlayerRevive.CHANNEL then
		member.channelAt, member.reviving, member.reviveSince = nil, nil, nil
		PlayerRevive.revive(member.owner, member.name)
		burst(ai, Color3.fromRGB(110, 235, 130))
		local ownerRoot = member.owner.Character and member.owner.Character:FindFirstChild("HumanoidRootPart")
		if ownerRoot then -- (2026-12-21, Combat.AnimeFX v2: the anime revive column on the one picked up)
			AnimeFX.at(ownerRoot.Position, "Revive", Color3.fromRGB(110, 235, 130), 7)
		end
	end
	return true
end

local function tick(member: Member, EnemyAI: any)
	local ai = member.ai
	if not ai then
		if member.backAt and os.clock() >= member.backAt then
			member.backAt = nil
			spawnMember(member, homeSpot(member.owner, member.index))
		end
		return
	end
	if ai.destroyed then
		member.ai = nil
		return
	end
	local ownerRoot, ownerHum = ownerParts(member.owner)
	local post = postOf(member)
	if member.seat then
		if member.boarding then
			ai.moveLockUntil = os.clock() + CrewService.TICK * 2 -- (getting in: sitIn's walk and CarEnter)
			return
		end
		local ownerSeat = (ownerHum and ownerHum.SeatPart) or SeatHop.boarding[member.owner] -- (sat before the owner: stays)
		if not ownerSeat or ownerSeat.Parent ~= member.seat.Parent or ai.humanoid.SeatPart ~= member.seat then
			getOut(member, ai)
		else
			ai.moveLockUntil = os.clock() + CrewService.TICK * 2 -- riding: no thinking; it fights from its window
			rideFight(member, ai)
		end
		return
	end
	local now = os.clock()
	if ownerRoot and ownerHum then
		-- its downed owner first (Crew.PlayerRevive): the one picked runs over and gets them up
		if PlayerRevive.isDowned(member.owner) then
			local reviver = nil
			for _, other in CrewService.crews[member.owner] or {} do
				if other.reviving and alive(other) then
					reviver = other
				end
			end
			if not reviver then
				local best = math.huge
				for _, other in CrewService.crews[member.owner] or {} do
					local otherAi = alive(other)
					local d = otherAi and not other.seat and (otherAi.rootPart.Position - ownerRoot.Position).Magnitude
					if d and d < best then
						reviver, best = other, d
					end
				end
				if reviver then
					reviver.reviving = true
				end
			end
			if reviver == member then
				reviveStep(member, ai, ownerRoot, now)
				ai.character:SetAttribute("CrewState", member.state)
				return
			end
		else
			member.reviving, member.channelAt, member.reviveSince = nil, nil, nil
		end
		if rescue(member, ai, ownerRoot, ownerHum, now) then
			return
		end
		-- the owner's "regroup" (Crew.CrewTactics): fights dropped, the far ones put beside them
		if CrewTactics.regrouping(member.owner) then
			ai:_setState(EnemyAI.State.Patrol)
			if (ownerRoot.Position - ai.rootPart.Position).Magnitude > CrewTactics.REGROUP_PUT then
				besideOwner(member, ai, ownerRoot)
			end
		end
		-- the fight's shape (2026-12-17 night): the bodyguard and an outnumbered crew keep tight to their owner (EnemyAI's
		-- leash round the owner, no chase slack); an outnumbered crew says so once
		local outnumbered = member.owner:GetAttribute("CrewOutnumbered") == true
		if outnumbered and not member.saidOutnumbered then
			Callouts.say(ai.character, "FallBack", 0.6)
		end
		member.saidOutnumbered = outnumbered
		local engaged = CrewTactics.threats(member.owner, ownerRoot.Position)[1] ~= nil
		member.tight = if post then nil
			elseif outnumbered then CrewService.TIGHT
			elseif engaged and bodyguardOf(member.owner) == member then CrewService.GUARD_NEAR
			else nil
		if member.tight then
			ai.config.leashRadius, ai.spawnPosition, ai.tightLeash = member.tight, ownerRoot.Position, true
		elseif ai.tightLeash then
			ai.config.leashRadius, ai.tightLeash = nil, nil
		end
		-- hurt: it falls back to a healer or behind its owner, and holds its fire meanwhile (not a member at its post: it
		-- would walk across the map to its owner)
		-- (only near its owner: one whose owner was put far away, revived or teleported, catches up first; Casino playtest
		-- C4, two members stayed 960 studs off)
		if not post and (ownerRoot.Position - ai.rootPart.Position).Magnitude <= CrewService.DROP_AT
			and fallBackStep(member, ai, ownerRoot, now, EnemyAI)
		then
			member.calmSince = nil
			member.passive = false
			ai.character:SetAttribute("CrewState", "Falling back")
			return
		end
	end
	member.standoff = if ownerRoot and not member.seat then standoffOf(member, ai, now) else nil
	if ownerRoot then
		spreadStep(member, ai, ownerRoot, now, EnemyAI)
	end
	local state = ai.state
	-- breaks off a fight DROP_AT from where it belongs (its post, or the owner) against a threat, DROP_NEAR against any
	-- other (2026-12-10: it stays by its owner and does not give up on whoever hurts them)
	local anchor = post or (ownerRoot and ownerRoot.Position)
	local target = ai.target
	local targetModel = if typeof(target) == "Instance" and target:IsA("Model") then target
		elseif typeof(target) == "Instance" and target:IsA("Player") then target.Character else nil
	local limit = if targetModel and CrewTactics.isThreat(member.owner, targetModel) then CrewService.DROP_AT
		else CrewService.DROP_NEAR
	if member.tight then
		limit = math.min(limit, member.tight + 20)
	end
	if state == EnemyAI.State.Search or (state ~= EnemyAI.State.Patrol and state ~= EnemyAI.State.Dead
		and (not anchor or (anchor - ai.rootPart.Position).Magnitude > limit))
	then
		-- the target goes too (2026-12-16 playtest): kept, it pulled the member straight back into the chase on its next
		-- think, so it never followed and was never rescued (left by a Casino guard 1,900 studs from its owner)
		ai:_setTarget(nil)
		ai:_setState(EnemyAI.State.Patrol)
	end
	-- robbing with its owner (2026-12-09 evening, Crew.CrewRobbery)
	if CrewRobbery.step(member, ai, os.clock()) then
		member.calmSince = nil
		member.passive = false
		relax(member, ai, false)
		ai.character:SetAttribute("CrewState", "Robbing")
		return
	end
	if finishStep(member, ai, EnemyAI) then
		member.calmSince = nil
		member.passive = false
		ai.character:SetAttribute("CrewState", "Fighting")
		return
	end
	-- a cheer when its fight is over (2026-12-09 afternoon, picker "Callouts and taunts"; Enemy.Scripts.Callouts)
	local fighting = ai.state == EnemyAI.State.Chase or ai.state == EnemyAI.State.Attack
	if member.fought and not fighting and ai.target == nil then
		Callouts.say(ai.character, "Cheer", 0.5)
	end
	member.fought = fighting
	-- calm (no fight) and standing RELAX_AFTER s: the weapon goes away and the character's own idle shows
	local calm = ai.state == EnemyAI.State.Patrol and ai.target == nil and ai.currentLocomotionSet == "idle"
		and not member.moving and not member.standoff -- (squaring off: its gun stays out)
	member.calmSince = if calm then member.calmSince or os.clock() else nil
	member.passive = ownerRoot ~= nil and not fighting and ai.target == nil and ai.state == EnemyAI.State.Patrol
		and not member.standoff and not ownerArmed(member.owner)
		and CrewTactics.threats(member.owner, ownerRoot.Position)[1] == nil
	relax(member, ai, calm and os.clock() - member.calmSince >= CrewService.RELAX_AFTER)
	if not member.relaxed then -- (relax holds it while standing: the prop idle)
		ai:setHolstered(member.passive or CrewConfig.trait(member.key).noFight == true)
	end
	-- what it is doing, for the HUD strip (2026-12-10, picker "Crew status strip": StarterPlayerScripts.CrewStrip)
	ai.character:SetAttribute("CrewState", if fighting then "Fighting"
		elseif member.standoff then "Squaring off"
		elseif member.tight == CrewService.GUARD_NEAR then "Covering you" -- (the bodyguard: it stays on you, not idle)
		elseif member.assist then "Helping"
		elseif post and CrewTactics.ordersOf(member.owner).hold then "Holding"
		elseif post then "Guarding"
		else "Following")
end

local started = false
function CrewService.start()
	if started then
		return
	end
	started = true
	local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI) :: any
	buildLooks() -- (B6: the 25 looks, loading in the background)
	-- the crew room's stand-in rigs are there to see in Edit (Crew.CrewStage puts the real looks on their spots)
	local room = workspace:FindFirstChild("CrewRoom")
	for _, d in if room then room:GetDescendants() else {} do
		if d.Name == "StandIn" then
			d:Destroy()
		end
	end
	CrewAbilities.start()
	-- the crew AI pass (2026-12-10): threats and commands, the revive, the puzzle helper
	CrewTactics.start(CrewService.crews, function(_owner: Player) end)
	PlayerRevive.news = RosterService.news
	PlayerRevive.canSave = function(player: Player): boolean
		local root = ownerParts(player)
		for _, member in CrewService.crews[player] or {} do
			local ai = alive(member)
			if ai and root and not member.seat and (ai.rootPart.Position - root.Position).Magnitude <= PlayerRevive.REACH then
				return true
			end
		end
		return false
	end
	local HeistPuzzles = require(ServerScriptService.Heist.Services.HeistPuzzles) :: any
	HeistPuzzles.helper = function(player: Player, host: BasePart): string?
		local root = ownerParts(player)
		local member = root and CrewTactics.helperOf(CrewService.crews[player] or {}, root.Position)
		if not member then
			return nil
		end
		local side = host.CFrame.RightVector * (3 + member.index)
		member.assist = { at = host.Position + side, untilAt = os.clock() + 45 }
		return member.name
	end
	Players.PlayerRemoving:Connect(function(owner: Player)
		for _, member in CrewService.crews[owner] or {} do
			remove(member)
		end
		CrewService.crews[owner] = nil
		CrewRobbery.forget(owner)
	end)
	while true do
		refreshIgnore()
		for _, owner in Players:GetPlayers() do
			local ok, err = pcall(sync, owner)
			if not ok then
				warn("[Crew] " .. tostring(err))
			end
			for _, member in CrewService.crews[owner] or {} do
				local okTick, errTick = pcall(tick, member, EnemyAI)
				if not okTick then
					warn("[Crew] " .. tostring(errTick))
				end
			end
			local okAbility, errAbility = pcall(abilities, owner, CrewService.crews[owner] or {}, os.clock())
			if not okAbility then
				warn("[Crew] " .. tostring(errAbility))
			end
			local okClip, errClip = pcall(CrewAbilities.step, owner, CrewService.crews[owner] or {}, os.clock(), ABILITY_CTX)
			if not okClip then
				warn("[Crew] " .. tostring(errClip))
			end
		end
		task.wait(CrewService.TICK)
	end
end

return CrewService

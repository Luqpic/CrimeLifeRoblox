--!strict
-- SeatHop (2026-12-11, developer: "Driving animation looks awkward, take inspo from OBT's driving animation"; picker "The
-- OBT way"): the hop into a car seat and the climb out over the side, after OBT's SeatHop. The rider's client carries
-- the body and plays the clips (Vehicles.Catalog.SEAT_CLIPS CarHop, CarSeat, CarExitR, CarExitL: VehicleClient); the
-- server holds the seat (attribute HopBy) and sits them at HOP s whatever their client did, and on the way out puts
-- them beside the car at EXIT s if their client never carried them. Meanwhile the rider passes through the car (group
-- CarRider: Players' pairs, but off with Car and CarFast). Without all four clips: straight in, and out by a jump, as
-- before (VehicleClient fires Exit only when they are ready).
--   SeatHop.ready()                      all four clips have ids
--   SeatHop.hopIn(player, seat)          the hop in (VehicleService's Drive / Ride prompts, after their checks)
--   Remotes.Exit (client -> server)      the climb out of the seat you sit in
-- Front doors (2026-12-19, developer: "Add aniamtion to open doors and get in and get out from teh vehicles"; picker
-- "Cut real front doors that swing"; the rigs' Door<side> on Motor6D DoorHinge<side>, Art/Cars/add_doors.luau): a seat
-- beside one (SeatHop.doorFor) is got into by standing at the door and opening it (DoorOpen<side>, the door swings at
-- OPEN_PULL), the hop, and once seated the door pulled shut (DoorShut<side>, at SHUT_AT); out by pushing it open
-- (DoorPush<side>, at PUSH_AT), the climb out, and the door swings shut behind. The car's attribute
-- Door<side> (true open) is what every client swings (VehicleClient); the rider's own client plays the clips (DoorBeat).
-- The realistic way (2026-12-21 night, developer: "The animation to enter vehicle is not like OBT, I want a more realistic
-- approach to this. Apply the same for crew (shared animation)"): through a door, the hop and the climb are CarEnter<side>
-- (turned along the car, the roof edge, the inner leg in, the duck, sat, the outer leg in) and CarLeave<side> (the outer
-- leg out, the push up and out, standing beside the door facing along the car), then DoorClose<side> swings it shut
-- (DoorBeat "close", the door at CLOSE_AT); the root follows Vehicles.CarEntry's path. A seat with no door keeps the hop.
-- Bodies the server owns (the crew, police officers) go the same way: SeatHop.npcEnter / npcOut.
-- SeatHop.boarding[player] is the seat they are getting into (CrewService's crew board with them); SeatHop.carry moves a
-- body the server owns (a crew member, a pulled-out driver) along such a path.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Vehicles = ReplicatedStorage:WaitForChild("Vehicles")
local Catalog = require(Vehicles:WaitForChild("Catalog"))
local CarEntry = require(Vehicles:WaitForChild("CarEntry"))

local SeatHop = {}
SeatHop.HOP = 0.8 -- s: CarHop's crouch (0.1) and air (0.7)
SeatHop.EXIT = 32 / 30 -- s: CarExit's grip, over the side, landed and standing up
local RIDER = "CarRider"
local SIDE_GAP = 2.5 -- studs from the Chassis' side to where the rider lands

local remotes = Vehicles:WaitForChild("Remotes")
local function remote(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r :: RemoteEvent
end
local HopIn, HopOut, Exit = remote("HopIn"), remote("HopOut"), remote("Exit")
local DoorBeat = remote("DoorBeat")

SeatHop.OPEN = 24 / 30 -- s: DoorOpen (reach, grip, pull, let go)
SeatHop.OPEN_PULL = 12 / 30 -- s: the door swings open from the pull
SeatHop.SHUT_AT = 13 / 30 -- s into DoorShut: the door swings shut
SeatHop.PUSH = 15 / 30 -- s: DoorPush
SeatHop.PUSH_AT = 7 / 30 -- s into DoorPush: the door swings open
SeatHop.STAND_OUT = CarEntry.STAND_OUT -- studs from the Chassis' side where the rider stands to open a door
SeatHop.boarding = {} :: { [Player]: BasePart }

-- The door beside `seat` (its car's Door<side> hung on a DoorHinge, along the car within the door's length): the car,
-- the side ("L" / "R", the rear doors "RearL" / "RearR" since 2026-12-21 night, picker "Cut rear doors too") and the
-- door, or nil. Of the two on the seat's side, the one nearest it along the car.
function SeatHop.doorFor(seat: BasePart): (Model?, string?, BasePart?)
	local car = seat.Parent
	local chassis = car and car:FindFirstChild("Chassis")
	if not (car and car:IsA("Model") and chassis and chassis:IsA("BasePart")) then
		return nil, nil, nil
	end
	local rel = chassis.CFrame:PointToObjectSpace(seat.Position)
	local near = if rel.X < 0 then "L" else "R"
	local best, bestSide, bestGap = nil, nil, math.huge
	for _, side in { near, "Rear" .. near } do
		local door = car:FindFirstChild("Door" .. side)
		if door and door:IsA("BasePart") and door:FindFirstChild("DoorHinge" .. side) then
			local d = chassis.CFrame:PointToObjectSpace(door.Position)
			local gap = math.abs(rel.Z - d.Z)
			if gap <= door.Size.Z / 2 + 1 and gap < bestGap then
				best, bestSide, bestGap = door, side, gap
			end
		end
	end
	if not best then
		return nil, nil, nil -- (a rear seat with no door of its own: a 2-door car, a truck's box)
	end
	return car, bestSide, best
end

-- The door a rider gets in and out of `seat` by: its own (doorFor), or for a back seat with none in the cab (a 2-door
-- body: Coupe, Hatch, Mobster, Offroad) the front door on its side, CABIN_REACH studs past the door's half length at
-- most (a van's back, a truck's box: further, no way through a door, the old hop). Fourth value `via`: the door is not
-- the seat's own (2026-12-22, Play check: the crew teleported into a 2-door car's back seats).
SeatHop.CABIN_REACH = 2.6
function SeatHop.wayIn(seat: BasePart): (Model?, string?, BasePart?, boolean)
	local car, side, door = SeatHop.doorFor(seat)
	if car then
		return car, side, door, false
	end
	local model = seat.Parent
	local chassis = model and model:FindFirstChild("Chassis")
	if not (model and model:IsA("Model") and chassis and chassis:IsA("BasePart")) then
		return nil, nil, nil, false
	end
	local rel = chassis.CFrame:PointToObjectSpace(seat.Position)
	local near = if rel.X < 0 then "L" else "R"
	local front = model:FindFirstChild("Door" .. near)
	if front and front:IsA("BasePart") and front:FindFirstChild("DoorHinge" .. near) then
		local gap = math.abs(rel.Z - chassis.CFrame:PointToObjectSpace(front.Position).Z)
		if gap <= front.Size.Z / 2 + SeatHop.CABIN_REACH then
			return model, near, front, true
		end
	end
	return nil, nil, nil, false
end

-- Where a rider leaving `seat` through `door` lands (chassis space, CarEntry.out): beside the seat, or with the door not
-- the seat's own (`via`) just behind the door's stand spot (clear of the door's swing and the front rider's landing).
function SeatHop.outAt(chassis: BasePart, seat: BasePart, door: BasePart, side: string, via: boolean): CFrame
	local z = if via then SeatHop.standAt(chassis, door, side).Position.Z + 1.5
		else chassis.CFrame:PointToObjectSpace(seat.Position).Z
	return CarEntry.out(chassis, SeatHop.sideOf(side), z)
end

-- "L" or "R": the side of the car a door is on (its clips are the side's: a rear door opens as a front one does)
function SeatHop.sideOf(side: string): string
	return string.sub(side, -1)
end

-- Swing `car`'s door on `side` open or shut (now, or `after` s on).
function SeatHop.swingDoor(car: Model, side: string, open: boolean, after: number?)
	task.delay(after or 0, function()
		if car.Parent then
			car:SetAttribute("Door" .. side, open or nil)
		end
	end)
end

-- Where a rider stands to open the door: outside its rear half, facing the car (chassis space).
function SeatHop.standAt(chassis: BasePart, door: BasePart, side: string): CFrame
	local d = chassis.CFrame:PointToObjectSpace(door.Position)
	local s = if SeatHop.sideOf(side) == "L" then -1 else 1
	local at = Vector3.new(s * (chassis.Size.X / 2 + SeatHop.STAND_OUT), 0, d.Z + door.Size.Z * 0.25)
	return CFrame.lookAt(at, at - Vector3.new(s, 0, 0))
end

SeatHop.ready = Catalog.hopReady

-- The rider through every car for `t` s: its parts in CarRider (Players' pairs, set each time: groups made later, such
-- as Ragdoll, are covered), then back to the group each had.
local function ghost(character: Model, t: number)
	if not PhysicsService:IsCollisionGroupRegistered(RIDER) then
		PhysicsService:RegisterCollisionGroup(RIDER)
	end
	for _, g in PhysicsService:GetRegisteredCollisionGroups() do
		if g.name ~= RIDER then
			local on = g.name ~= "Car" and g.name ~= "CarFast" and PhysicsService:CollisionGroupsAreCollidable("Players", g.name)
			PhysicsService:CollisionGroupSetCollidable(RIDER, g.name, on)
		end
	end
	local was: { [BasePart]: string } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") and d.CollisionGroup ~= RIDER then
			was[d] = d.CollisionGroup
			d.CollisionGroup = RIDER
		end
	end
	task.delay(t, function()
		for part, g in was do
			if part.Parent and part.CollisionGroup == RIDER then
				part.CollisionGroup = g
			end
		end
	end)
end

-- `opened`: the door is open already and they stand at it (Carjack, after pulling the driver out).
function SeatHop.hopIn(player: Player, seat: Seat | VehicleSeat, opened: boolean?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (character and humanoid) or humanoid.Health <= 0 or humanoid.SeatPart or seat.Occupant or seat:GetAttribute("HopBy") then
		return
	end
	if not SeatHop.ready() then
		seat:Sit(humanoid)
		return
	end
	seat:SetAttribute("HopBy", player.UserId)
	SeatHop.boarding[player] = seat
	local function done()
		seat:SetAttribute("HopBy", nil)
		if SeatHop.boarding[player] == seat then
			SeatHop.boarding[player] = nil
		end
	end
	local car, side, door, via = SeatHop.wayIn(seat)
	local chassis = car and car:FindFirstChild("Chassis") :: BasePart?
	local first, hop = 0, SeatHop.HOP
	if car and side and door and chassis then
		-- the door first: stood at it, opened, then in through it (CarEnter)
		hop = CarEntry.ENTER
		if not opened then
			first = SeatHop.OPEN
			DoorBeat:FireClient(player, "open", car, side, SeatHop.standAt(chassis, door, side))
			SeatHop.swingDoor(car, side, true, SeatHop.OPEN_PULL)
		end
	end
	ghost(character, first + hop + 0.3)
	task.delay(first, function()
		if not (humanoid.Parent and humanoid.Health > 0 and seat:IsDescendantOf(workspace)) then
			done()
			if car and side then
				SeatHop.swingDoor(car, side, false)
			end
			return
		end
		HopIn:FireAllClients(character, seat, hop, side)
		task.delay(hop, function()
			done()
			if humanoid.Parent and humanoid.Health > 0 and not humanoid.SeatPart and not seat.Occupant and seat:IsDescendantOf(workspace) then
				seat:Sit(humanoid)
			end
			if car and side then
				-- seated: the door pulled shut (open anyway after a failed sit: it shuts too)
				if humanoid.SeatPart == seat then
					if not via then -- (a back seat's arm does not reach the front door: it swings shut alone)
						DoorBeat:FireClient(player, "shut", car, side)
					end
					SeatHop.swingDoor(car, side, false, SeatHop.SHUT_AT)
				else
					SeatHop.swingDoor(car, side, false)
				end
			end
		end)
	end)
end

-- Out of the seat you sit in, onto the ground on the seat's own side of the car, facing away from it.
function SeatHop.exit(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Parent
	local chassis = car and car:FindFirstChild("Chassis")
	if not (character and humanoid and seat and chassis and chassis:IsA("BasePart")) or not SeatHop.ready() then
		return
	end
	if seat:GetAttribute("Leaving") then
		return -- (already pushing the door)
	end
	local doorCar, side, door, via = SeatHop.wayIn(seat)
	if doorCar and side and door then
		-- the door pushed open first, then the climb out through it; it swings shut behind
		seat:SetAttribute("Leaving", true)
		DoorBeat:FireClient(player, "push", doorCar, side)
		SeatHop.swingDoor(doorCar, side, true, SeatHop.PUSH_AT)
		task.delay(SeatHop.PUSH, function()
			seat:SetAttribute("Leaving", nil)
			if humanoid.SeatPart ~= seat then
				SeatHop.swingDoor(doorCar, side, false)
				return
			end
			SeatHop.climbOut(player, side, door, via)
			-- stood outside: they swing it shut behind them (DoorClose<side>)
			task.delay(CarEntry.LEAVE, function()
				DoorBeat:FireClient(player, "close", doorCar, side)
			end)
			SeatHop.swingDoor(doorCar, side, false, CarEntry.LEAVE + CarEntry.CLOSE_AT)
		end)
		return
	end
	SeatHop.climbOut(player)
end

-- The way out: through the door on `side` (pushed open first: CarLeave, stood beside it facing along the car), or with
-- no door the climb over the side (CarExit, landed facing away from the car).
function SeatHop.climbOut(player: Player, side: string?, door: BasePart?, via: boolean?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Parent
	local chassis = car and car:FindFirstChild("Chassis")
	if not (character and humanoid and seat and chassis and chassis:IsA("BasePart")) then
		return
	end
	local t = if side then CarEntry.LEAVE else SeatHop.EXIT
	ghost(character, t + 0.2)
	local weld = seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	humanoid.Sit = false
	local rel = chassis.CFrame:PointToObjectSpace(seat.Position)
	local s = if rel.X < 0 then -1 else 1
	-- (the spot goes as the car's own, chassis space: a car still rolling carries it on, OBT 2026-11-04)
	local outRel
	if side then
		outRel = if door then SeatHop.outAt(chassis, seat, door, side, via == true)
			else CarEntry.out(chassis, SeatHop.sideOf(side), rel.Z)
	else
		local spot = chassis.CFrame * Vector3.new(s * (chassis.Size.X / 2 + SIDE_GAP), 0, rel.Z)
		local away = chassis.CFrame.RightVector * s * Vector3.new(1, 0, 1)
		if away.Magnitude < 0.1 then -- (a car on its side)
			away = Vector3.new(s, 0, 0)
		end
		outRel = chassis.CFrame:ToObjectSpace(CFrame.lookAt(spot, spot + away))
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local start = root and root.Position
	HopOut:FireAllClients(character, chassis, outRel, t, side, seat) -- (the seat: the way out starts seated in it)
	task.delay(t, function()
		-- placed only if their client never carried them (a body sprinting off is left alone)
		if root and root.Parent and start and chassis.Parent and not humanoid.SeatPart and (root.Position - start).Magnitude < 2 then
			character:PivotTo(chassis.CFrame * outRel + Vector3.new(0, 3, 0))
		end
	end)
end
Exit.OnServerEvent:Connect(SeatHop.exit)

-- The server carries `character`'s root along `path(e)` for `t` s (a crew member, a pulled-out driver: bodies it owns),
-- anchored meanwhile so nothing fights it, then lets go and calls `done`. Stops if the body goes.
function SeatHop.carry(character: Model, t: number, path: (number) -> CFrame, done: (() -> ())?)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	-- never welded into a seat while carried: anchoring the root would anchor the car with it (2026-12-22, Play check:
	-- a member boarding again from inside a seat flung its car)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local inSeat = humanoid and humanoid.SeatPart
	if humanoid and inSeat then
		local weld = inSeat:FindFirstChild("SeatWeld")
		if weld and (weld :: Weld).Part1 == root then
			weld:Destroy()
		end
		humanoid.Sit = false
	end
	root.Anchored = true
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local e = os.clock() - t0
		if not root.Parent then
			conn:Disconnect()
			return
		end
		local ok, cf = pcall(path, math.min(e, t))
		if ok then
			root.CFrame = cf
		end
		if e >= t or not ok then
			conn:Disconnect()
			root.Anchored = false
			if done then
				done()
			end
		end
	end)
end

------------------------------------------------------------------------------------------------ a body the server owns
-- (2026-12-22 evening: Crew.CrewService's way in and out, moved here so Traffic.PoliceCars' officers use the same)

-- Standing height over the ground beside `car` under `at` (people and NPC cars not counted), or nil.
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true
function SeatHop.groundBeside(car: Instance, at: Vector3): Vector3?
	local ignore: { Instance } = { car }
	for _, name in { "Enemies", "Police", "Civilians", "Traffic", "PoliceCars" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(ignore, f)
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	groundParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -34, 0), groundParams)
	return if hit then hit.Position + Vector3.new(0, 3, 0) else nil
end

function SeatHop.playClip(animator: Animator, id: string?, priority: Enum.AnimationPriority, looped: boolean?): AnimationTrack?
	if not id or id == "" then
		return nil
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local ok, track = pcall(animator.LoadAnimation, animator, anim)
	if not ok then
		return nil
	end
	track.Priority = priority
	track.Looped = looped == true
	track:Play(0.1)
	return track
end

-- `ai` (an EnemyAI body) stood at `seat`'s door: the door swung open, CarEnter<side> while it is carried along
-- Vehicles.CarEntry's path onto the seat. Yields until it is there; false when the seat, the car or the body went.
function SeatHop.npcEnter(ai: any, seat: BasePart): boolean
	local car, side, door = SeatHop.wayIn(seat)
	local chassis = car and car:FindFirstChild("Chassis") :: BasePart?
	local animator = ai.humanoid:FindFirstChildOfClass("Animator")
	if not (car and side and door and chassis and animator) then
		return false
	end
	-- (the rest of the way to the stand spot set at once: a walk that took too long, or the car rolling off)
	local stand = chassis.CFrame * SeatHop.standAt(chassis, door, side)
	local at = SeatHop.groundBeside(car, stand.Position) or (stand.Position + Vector3.new(0, 3, 0))
	local fromRel = chassis.CFrame:ToObjectSpace(CFrame.new(at) * stand.Rotation)
	SeatHop.swingDoor(car, side, true)
	ai.moveLockUntil = os.clock() + CarEntry.ENTER + 1
	local enter = SeatHop.playClip(animator, Catalog.SEAT_CLIPS["CarEnter" .. SeatHop.sideOf(side)], Enum.AnimationPriority.Action4)
	local done = false
	SeatHop.carry(ai.character, CarEntry.ENTER, function(e)
		return CarEntry.enter(chassis.CFrame * fromRel, seat, e)
	end, function()
		done = true
	end)
	while not done and not ai.destroyed and ai.character.Parent do
		task.wait()
	end
	if enter then
		task.delay(0.15, function()
			enter:Stop(0.3) -- (into the seated pose and the sit loop)
		end)
	end
	-- (the seat may have taken it already: a Seat sits a body that touches it, and the carry ends on it. 2026-12-22 Play
	-- check: counted as a failed way in, a crew member sat on unknown to the crew, then boarded again welded in, flinging
	-- the car)
	local occupant = (seat :: any).Occupant
	return not ai.destroyed and (occupant == nil or occupant == ai.humanoid) and seat:IsDescendantOf(workspace)
end

-- `ai` out of `seat` (its weld already off) through the door: pushed open from the seat (DoorPush), CarLeave while it is
-- carried out to standing beside it facing along the car, DoorClose behind it (not with `leaveOpen`: the police).
-- `standing` is called as it leaves the seat (stop the seated loops), `done` once it stands outside. False (nothing
-- done) when the seat has no way out through a door.
function SeatHop.npcOut(ai: any, seat: BasePart, standing: () -> (), done: () -> (), leaveOpen: boolean?): boolean
	local car, doorSide, door, via = SeatHop.wayIn(seat)
	local chassis = car and car:FindFirstChild("Chassis") :: BasePart?
	local animator = ai.humanoid:FindFirstChildOfClass("Animator")
	if not (car and doorSide and door and chassis and animator) then
		return false
	end
	local side = SeatHop.sideOf(doorSide)
	local seatedRel = chassis.CFrame:ToObjectSpace(CarEntry.seated(seat))
	local out = chassis.CFrame * SeatHop.outAt(chassis, seat, door, doorSide, via)
	local at = SeatHop.groundBeside(car, out.Position) or (out.Position + Vector3.new(0, 1, 0))
	local landRel = chassis.CFrame:ToObjectSpace(CFrame.new(at) * out.Rotation)
	ai.moveLockUntil = os.clock() + SeatHop.PUSH + CarEntry.LEAVE + 0.6
	SeatHop.playClip(animator, Catalog.SEAT_CLIPS["DoorPush" .. side], Enum.AnimationPriority.Action4)
	SeatHop.swingDoor(car, doorSide, true, SeatHop.PUSH_AT)
	task.delay(SeatHop.PUSH, function()
		standing()
		if not ai.destroyed then
			SeatHop.playClip(animator, Catalog.SEAT_CLIPS["CarLeave" .. side], Enum.AnimationPriority.Action4)
		end
	end)
	SeatHop.carry(ai.character, SeatHop.PUSH + CarEntry.LEAVE, function(e)
		local from = chassis.CFrame * seatedRel
		if e < SeatHop.PUSH then
			return from
		end
		return CarEntry.leave(from, chassis.CFrame * landRel, e - SeatHop.PUSH)
	end, function()
		if not leaveOpen then
			if not ai.destroyed then
				SeatHop.playClip(animator, Catalog.SEAT_CLIPS["DoorClose" .. side], Enum.AnimationPriority.Action4)
				ai.moveLockUntil = os.clock() + 0.3
			end
			SeatHop.swingDoor(car, doorSide, false, CarEntry.CLOSE_AT)
		else
			ai.moveLockUntil = os.clock()
		end
		done()
	end)
	return true
end

return SeatHop

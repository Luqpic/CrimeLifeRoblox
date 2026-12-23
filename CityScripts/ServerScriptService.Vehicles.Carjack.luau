--!strict
-- Carjack (2026-12-21 night, developer: "Add animation where we can steal cars by pulling out the driver and get into teh
-- car"; picker "Traffic + police, +1 star": a civilian driver flees, an officer fights). A Steal prompt on the driver's
-- seat of every traffic and police car (tag NpcCar), open while the car stands about still (under JACK_SPEED studs/s;
-- VehicleClient shows it to players on foot). Pressed by a player on foot at its driver's door (left, within REACH):
--   the car   attribute Stolen = their UserId: TrafficService / PoliceCars let it go; parked here (Placement.park)
--   the pull  stood at the door, CarjackL on their client (DoorBeat "jack"), the door flies open at CarEntry.JACK_OPEN;
--             the driver plays JackedL, out of the seat at JACK_GRAB and carried here to the ground outside (CarEntry.
--             drag), on its back by JACK; GetUpBack, then a fleeing civilian of the same look (CivilianService) or a
--             police officer on foot after the thief (PoliceDispatcher.spawnBackup). A gunner in a police car gets out
--             on foot the same way, at once.
--   the thief +1 wanted star (WantedService.addHeat), then in through the open door (SeatHop.hopIn) and the car is theirs
--             to drive (`adopt`: VehicleService gives it what a garage car has; Vehicles.Catalog.driverOf)
--   left      empty for ABANDON s with its thief AWAY, it goes (the riders out first); and when the thief leaves the game
-- An empty traffic or police car (its driver ran, its officer got out): the same prompt, in as into one's own car.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Vehicles = ReplicatedStorage:WaitForChild("Vehicles")
local Catalog = require(Vehicles:WaitForChild("Catalog"))
local CarEntry = require(Vehicles:WaitForChild("CarEntry"))
local Placement = require(Vehicles:WaitForChild("Placement"))
local Clips = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Clips")) :: any
local SeatHop = require(script.Parent:WaitForChild("SeatHop"))

local Carjack = {}
Carjack.JACK_SPEED = 6 -- studs/s: slower than this a car can be stolen (stopped at a junction, waiting for someone)
Carjack.REACH = 8 -- studs from the driver's door stand
Carjack.ABANDON = 60 -- s a stolen car stands empty, its thief away, before it goes
Carjack.AWAY = 150 -- studs: the thief further than this from it (or dead) counts as away
Carjack.PROMPT = "CarjackPrompt"

local DoorBeat = Vehicles:WaitForChild("Remotes"):WaitForChild("DoorBeat") :: RemoteEvent
local adopt: (Player, Model) -> () = function() end

-- Lazy: these services require much of the server (and the tests load this module alone).
local function service(path: { string }): any
	local at: Instance = ServerScriptService
	for _, name in path do
		at = at:WaitForChild(name)
	end
	return require(at :: ModuleScript)
end

local function npcCar(car: Instance): boolean
	return car:IsA("Model") and CollectionService:HasTag(car, "NpcCar")
end

-- Who sits in `seat` other than a player (the driver, a police gunner), or nil.
local function npcIn(seat: Instance): Model?
	local occupant = (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and (seat :: any).Occupant :: Humanoid?
	local model = occupant and occupant.Parent
	if model and model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
		return model
	end
	return nil
end

-- May `player` steal `car` now? (false and why not).
function Carjack.canJack(player: Player, car: Instance): (boolean, string?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (humanoid and root) or humanoid.Health <= 0 or humanoid.SeatPart or SeatHop.boarding[player] then
		return false, "busy"
	end
	if not npcCar(car) or car:GetAttribute("Stolen") or car:GetAttribute("Wrecked") then
		return false, "car"
	end
	-- (2026-12-23, the tycoon's opening) a car kept for one player
	local reserved = car:GetAttribute("ReservedFor")
	if reserved and reserved ~= player.UserId then
		return false, "taken"
	end
	local seat = car:FindFirstChild("DriveSeat")
	local chassis = car:FindFirstChild("Chassis")
	if not (seat and seat:IsA("VehicleSeat") and chassis and chassis:IsA("BasePart")) or seat:GetAttribute("HopBy") then
		return false, "car"
	end
	if chassis.AssemblyLinearVelocity.Magnitude >= Carjack.JACK_SPEED then
		return false, "moving"
	end
	local _, side, door = SeatHop.doorFor(seat)
	if not (side and door) then
		return false, "door"
	end
	local stand = chassis.CFrame * SeatHop.standAt(chassis, door, side)
	if ((stand.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude > Carjack.REACH then
		return false, "far"
	end
	return true, nil
end

local function play(humanoid: Humanoid, id: string?, priority: Enum.AnimationPriority?): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not (animator and id and id ~= "") then
		return nil
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local ok, track = pcall(animator.LoadAnimation, animator, anim)
	if not ok then
		return nil
	end
	track.Priority = priority or Enum.AnimationPriority.Action4
	track.Looped = false
	track:Play(0.1)
	return track
end

-- The ground under `at` (standing height), the car and the body not counted.
local function standing(at: Vector3, ignore: { Instance }): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local hit = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), params)
	return if hit then hit.Position + Vector3.new(0, 3, 0) else at
end

-- Out on foot where `body` lies: a civilian of the same look, fleeing `thief`; or an officer after them.
local function backOnFoot(body: Model, thief: Player, police: boolean)
	local root = body:FindFirstChild("HumanoidRootPart") :: BasePart?
	local at = if root then root.Position else body:GetPivot().Position
	local thiefRoot = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if police then
		local Dispatcher = service({ "Wanted", "PoliceDispatcher" })
		if (Dispatcher.room() or 0) > 0 then
			pcall(Dispatcher.spawnBackup, "Police", at, thief)
		end
	else
		local Civilians = service({ "Civilians", "CivilianService" })
		local ok, civ = pcall(Civilians.spawnAt, at, nil, body)
		if ok and civ then
			pcall(Civilians.setMode, civ, "flee", { from = if thiefRoot then thiefRoot.Position else at, say = "hurt" })
		end
	end
	body:Destroy()
end

-- The driver pulled out: JackedL, out of the seat at JACK_GRAB, carried to the ground outside the door, GetUpBack, then
-- back on foot (backOnFoot).
local function pullOut(body: Model, seat: VehicleSeat, chassis: BasePart, door: BasePart, side: string, thief: Player,
	police: boolean)
	local humanoid = body:FindFirstChildOfClass("Humanoid")
	local root = body:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (humanoid and root) then
		body:Destroy()
		return
	end
	for _, n in { "SteerLeft", "SteerRight" } do -- (the hands off the wheel at once: they fly up in fright)
		local ik = humanoid:FindFirstChild(n)
		if ik then
			ik:Destroy()
		end
	end
	local jacked = play(humanoid, Catalog.SEAT_CLIPS.JackedL)
	-- held on its last pose (on its back: GetUpBack's first) until the get-up is under way: ended on its own, the rest
	-- pose stood upright between the two on screen (Play check 2026-12-22). By its own clock, not the wall's: a clip's
	-- first use in a server starts it late while it loads
	if jacked then
		local hold
		hold = RunService.Heartbeat:Connect(function()
			if not jacked.IsPlaying then
				hold:Disconnect()
			elseif jacked.Length > 0 and jacked.TimePosition >= jacked.Length - 0.06 then
				jacked:AdjustSpeed(0)
				hold:Disconnect()
			end
		end)
	end
	local doorZ = chassis.CFrame:PointToObjectSpace(door.Position).Z
	local landRel = CarEntry.thrown(chassis, SeatHop.sideOf(side), doorZ)
	task.delay(CarEntry.JACK_GRAB, function()
		if not body.Parent then
			return
		end
		local weld = seat:FindFirstChild("SeatWeld")
		if weld then
			weld:Destroy()
		end
		humanoid.Sit = false
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator then
			for _, t in animator:GetPlayingAnimationTracks() do
				if t ~= jacked then
					t:Stop(0.2) -- (the seated loop)
				end
			end
		end
		body.Parent = workspace -- (out of the car: not the thief's with it)
		local from = root.CFrame
		local world = chassis.CFrame * landRel
		local land = CFrame.new(standing(world.Position, { body, seat.Parent :: Instance })) * world.Rotation
		SeatHop.carry(body, CarEntry.JACK - CarEntry.JACK_GRAB, function(e)
			return CarEntry.drag(from, land, e + CarEntry.JACK_GRAB)
		end, function()
			-- on its back by the car: up through GetUpBack (held where it lies), then on foot
			if not body.Parent then
				return
			end
			root.Anchored = true
			local getUp = play(humanoid, Clips.ids.GetUpBack)
			task.spawn(function() -- (let go once the get-up runs: loading, it holds no pose)
				local t0 = os.clock()
				while getUp and getUp.IsPlaying and getUp.TimePosition < 0.08 and os.clock() - t0 < 1.5 do
					task.wait()
				end
				if jacked then
					jacked:Stop(0.15)
				end
			end)
			task.spawn(function() -- (on its feet by the get-up's own clock: loading, its Length reads 0)
				local t0 = os.clock()
				while getUp and getUp.IsPlaying and (getUp.Length == 0 or getUp.TimePosition < getUp.Length - 0.1)
					and os.clock() - t0 < 5 do
					task.wait()
				end
				if not getUp then
					task.wait(2.2)
				end
				if body.Parent then
					backOnFoot(body, thief, police)
				end
			end)
		end)
	end)
end

-- Left empty ABANDON s while its thief is away (or the thief gone), a stolen car goes: anyone still in it out first.
-- (Stepping out to rob a shop beside it keeps it: the clock runs only with the thief AWAY or dead.)
local function watchAbandon(thief: Player, car: Model)
	local emptyFor = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		if not car.Parent then
			conn:Disconnect()
			return
		end
		local riders = false
		for _, seat in car:GetChildren() do
			if (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and ((seat :: any).Occupant or seat:GetAttribute("HopBy")) then
				riders = true
			end
		end
		local root = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = thief.Character and thief.Character:FindFirstChildOfClass("Humanoid")
		local near = root and humanoid and humanoid.Health > 0
			and (root.Position - car:GetPivot().Position).Magnitude < Carjack.AWAY
		emptyFor = if riders or near then 0 else emptyFor + dt
		if emptyFor >= Carjack.ABANDON or thief.Parent ~= Players then
			conn:Disconnect()
			for _, seat in car:GetChildren() do
				local occupant = (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and (seat :: any).Occupant
				if occupant then
					occupant.Sit = false
				end
			end
			car:Destroy()
		end
	end)
end

local function takeOver(thief: Player, car: Model)
	adopt(thief, car)
	watchAbandon(thief, car)
end

-- Pressed: checked again, then the pull (or, with nobody at the wheel, straight in).
function Carjack.jack(thief: Player, car: Model)
	if not Carjack.canJack(thief, car) then
		return
	end
	local seat = car:FindFirstChild("DriveSeat") :: VehicleSeat
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local _, side, door = SeatHop.doorFor(seat)
	if not (side and door) then
		return
	end
	local police = car:GetAttribute("Police") == true
	car:SetAttribute("Stolen", thief.UserId) -- (its traffic or police loop lets go of it)
	for _, a in { "Driven", "PhysicsBy", "Loose", "Traffic" } do
		car:SetAttribute(a, nil)
	end
	Placement.park(car)
	local prompt = seat:FindFirstChild(Carjack.PROMPT)
	if prompt then
		prompt:Destroy()
	end
	if not car:GetAttribute("NoHeat") then -- (the opening's first car: no police this time)
		pcall(function()
			service({ "Wanted", "WantedService" }).addHeat(thief, 1, "carjack")
		end)
	end
	-- anyone else in it (police: up to three more) gets out on foot at once, each beside their own seat
	for _, other in car:GetChildren() do
		if other ~= seat and (other:IsA("Seat") or other:IsA("VehicleSeat")) then
			local body = npcIn(other)
			if body then
				local rel = chassis.CFrame:PointToObjectSpace(other.Position)
				body.Parent = workspace
				body:PivotTo(CFrame.new(standing((chassis.CFrame * CFrame.new(
					(if rel.X < 0 then -1 else 1) * (chassis.Size.X / 2 + 2.5), 0, rel.Z)).Position,
					{ body, car })))
				backOnFoot(body, thief, police)
			end
		end
	end
	local driver = npcIn(seat)
	if not driver then
		takeOver(thief, car)
		SeatHop.hopIn(thief, seat)
		return
	end
	seat:SetAttribute("HopBy", thief.UserId) -- (nobody else in meanwhile)
	DoorBeat:FireClient(thief, "jack", car, side, SeatHop.standAt(chassis, door, side))
	SeatHop.swingDoor(car, side, true, CarEntry.JACK_OPEN)
	pullOut(driver, seat, chassis, door, side, thief, police)
	task.delay(CarEntry.JACK, function()
		seat:SetAttribute("HopBy", nil)
		if not car.Parent or car:GetAttribute("Wrecked") then
			return
		end
		takeOver(thief, car)
		local humanoid = thief.Character and thief.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and not humanoid.SeatPart then
			SeatHop.hopIn(thief, seat, true)
		end
	end)
end

-- The prompt on each NPC car's driver seat, and its Open attribute (the car about still) kept here.
local function addPrompt(car: Instance)
	local seat = car:FindFirstChild("DriveSeat")
	if not (npcCar(car) and seat and seat:IsA("VehicleSeat")) or seat:FindFirstChild(Carjack.PROMPT) then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = Carjack.PROMPT
	prompt.ActionText = "Steal"
	prompt.ObjectText = if car:GetAttribute("Police") then "Police car" else "Car"
	prompt.HoldDuration = 0.35
	prompt.MaxActivationDistance = Carjack.REACH
	prompt.RequiresLineOfSight = false
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
	prompt:SetAttribute("PromptLabel", true) -- UI.PromptUI shows STEAL beside the key
	prompt:SetAttribute("Open", false)
	prompt.Parent = seat
	prompt.Triggered:Connect(function(who: Player)
		Carjack.jack(who, car :: Model)
	end)
end

-- `adoptFn(player, car)`: VehicleService's hand-over of a stolen car to its thief.
function Carjack.start(adoptFn: (Player, Model) -> ())
	adopt = adoptFn
	CollectionService:GetInstanceAddedSignal("NpcCar"):Connect(function(car)
		task.defer(addPrompt, car) -- (its seats are in by then)
	end)
	for _, car in CollectionService:GetTagged("NpcCar") do
		addPrompt(car)
	end
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, car in CollectionService:GetTagged("NpcCar") do
				local seat = car:FindFirstChild("DriveSeat")
				local prompt = seat and seat:FindFirstChild(Carjack.PROMPT)
				local chassis = car:FindFirstChild("Chassis")
				if prompt and chassis and chassis:IsA("BasePart") then
					local open = not car:GetAttribute("Wrecked") and not car:GetAttribute("Stolen")
						and chassis.AssemblyLinearVelocity.Magnitude < Carjack.JACK_SPEED and seat:GetAttribute("HopBy") == nil
					if prompt:GetAttribute("Open") ~= open then
						prompt:SetAttribute("Open", open)
					end
				end
			end
		end
	end)
end

return Carjack

--!strict
-- Shooting out of a car, the server's side (2026-12-22; the rules and the pose: ReplicatedStorage.Vehicles.DriveBy).
--   Players   a gun taken out in a car seat smashes that seat's window with an elbow (WindowSmash<side>); melee, a long gun
--             at the wheel and a seat with no window are put away again with the reason. Their client says where they aim
--             while out of the window (Remotes.DriveBy: a Vector2 or false); the body is seated there for hits.
--             DriveByServer.mayShoot is Blaster.validateShot's check.
--   NPCs      npc(person, seat, point?) leans the crew's (Crew.CrewService) and the police gunner (Traffic.PoliceCars) out
--             toward a point, or back in; the window smashed first.
--   Windows   shatter(car, key) breaks one (an elbow, a bullet, a blast); breakAll(car); repair(car) (the RESET).
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Vehicles = ReplicatedStorage:WaitForChild("Vehicles")
local DriveBy = require(Vehicles:WaitForChild("DriveBy"))
local Catalog = require(Vehicles:WaitForChild("Catalog"))
local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX")) :: any
local SoundIds = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("SoundIds")) :: any
local RiderFit = require(script.Parent:WaitForChild("RiderFit"))

local DriveByServer = {}
local remotes = Vehicles:WaitForChild("Remotes")
local remote = remotes:FindFirstChild("DriveBy") or Instance.new("RemoteEvent")
remote.Name = "DriveBy"
remote.Parent = remotes

---------------------------------------------------------------------------------------------- windows
local function glassOf(car: Instance, key: string): BasePart?
	local name = string.sub(key, 7) -- (after "Broken")
	local door = car:FindFirstChild("Door" .. name)
	local glass = door and door:FindFirstChild("DoorGlass" .. name)
	return if glass and glass:IsA("BasePart") then glass else nil
end

function DriveByServer.shatter(car: Instance, key: string, at: Vector3?)
	if car:GetAttribute(key) then
		return
	end
	car:SetAttribute(key, true)
	local glass = glassOf(car, key)
	if glass then
		glass:SetAttribute("Whole", glass.Transparency)
		glass.Transparency = 1
		glass.CanCollide, glass.CanQuery, glass.CanTouch = false, false, false
	end
	local where = if glass then glass.Position else at
	if where then
		AnimeFX.at(where, "GlassShatter", nil, 5)
		local s = Instance.new("Sound")
		s.SoundId, s.Volume, s.RollOffMaxDistance = SoundIds.GlassBreak, 0.8, 140
		s.PlaybackSpeed = 0.95 + math.random() * 0.15
		s.Parent = glass or car:FindFirstChild("Chassis") or car
		s:Play()
		Debris:AddItem(s, 5)
	end
end

function DriveByServer.breakAll(car: Instance)
	for _, name in { "L", "R", "RearL", "RearR" } do
		if glassOf(car, "Broken" .. name) then
			DriveByServer.shatter(car, "Broken" .. name)
		end
	end
end

-- The window a hit part is the glass of ("BrokenL"), or nil.
function DriveByServer.windowOf(part: Instance?): (Instance?, string?)
	if part and string.sub(part.Name, 1, 9) == "DoorGlass" then
		local door = part.Parent
		return door and door.Parent, "Broken" .. string.sub(part.Name, 10)
	end
	return nil, nil
end

-- A round that ended on a side window (Blaster.ShotResolver); the armoured bodies' glass (BaseHealth) holds.
function DriveByServer.shoot(part: Instance?)
	local car, key = DriveByServer.windowOf(part)
	if car and key and not car:GetAttribute("BaseHealth") then
		DriveByServer.shatter(car, key)
	end
end

function DriveByServer.repair(car: Instance)
	for name in car:GetAttributes() do
		if string.sub(name, 1, 6) == "Broken" then
			car:SetAttribute(name, nil)
			local glass = glassOf(car, name)
			local whole = glass and glass:GetAttribute("Whole")
			if glass and type(whole) == "number" then
				glass.Transparency = whole
				glass.CanQuery = true
			end
		end
	end
end

---------------------------------------------------------------------------------------------- the body
local smashing: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local clips: { [Humanoid]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any
local function clip(humanoid: Humanoid, name: string, priority: Enum.AnimationPriority, looped: boolean): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local set = clips[humanoid] or {}
	clips[humanoid] = set
	if not set[name] then
		local anim = Instance.new("Animation")
		anim.AnimationId = (Catalog.SEAT_CLIPS :: any)[name]
		local track = animator:LoadAnimation(anim)
		track.Priority, track.Looped = priority, looped
		set[name] = track
	end
	return set[name]
end

-- Breaks the seat's window with an elbow if it is whole; true when it is already open.
local function openWindow(character: Model, humanoid: Humanoid, seat: BasePart): boolean
	local car, key = seat.Parent :: Instance, DriveBy.key(seat)
	if not key then
		return false
	end
	if car:GetAttribute(key) then
		return (smashing[character] or 0) <= os.clock()
	end
	if (smashing[character] or 0) > os.clock() then
		return false
	end
	smashing[character] = os.clock() + 0.62
	local track = clip(humanoid, if DriveBy.sideOf(seat) < 0 then "WindowSmashL" else "WindowSmashR", Enum.AnimationPriority.Action4, false)
	if track then
		track:Play(0.08)
	end
	task.delay(DriveBy.SMASH_AT, function()
		if car.Parent and humanoid.SeatPart == seat and humanoid.Health > 0 then
			local at = seat:GetAttribute("WindowAt") :: Vector3?
			local spot = at and seat.CFrame * Vector3.new(DriveBy.sideOf(seat) * at.X, at.Y + 0.6, at.Z)
			DriveByServer.shatter(car, key :: string, spot)
		end
	end)
	return false
end

-- A rider's place for hits: out of the window at `aim`, or its seat again. Every client eases the same move itself
-- (DriveByClient writes the weld each frame on its own screen). The driver's body stays in its seat.
local function place(character: Model, humanoid: Humanoid, seat: BasePart, aim: Vector2?)
	character:SetAttribute("LeanAim", aim)
	if DriveBy.isDriver(seat) then
		return
	end
	local weld = seat:FindFirstChild("SeatWeld")
	local rest = seat:GetAttribute("RestC0")
	if weld and weld:IsA("Weld") and typeof(rest) == "CFrame" then
		weld.C0 = if aim then DriveBy.rootAt(seat, aim) * weld.C1 else rest
	end
	RiderFit.upright(humanoid, aim ~= nil)
end

local function startGun(character: Model)
	character:SetAttribute("CarGun", true)
	CollectionService:AddTag(character, DriveBy.TAG)
end
local function stopGun(character: Model, humanoid: Humanoid?)
	if not CollectionService:HasTag(character, DriveBy.TAG) then
		return
	end
	local seat = DriveBy.seatOf(humanoid)
	if seat and humanoid then
		place(character, humanoid, seat, nil)
	end
	character:SetAttribute("LeanAim", nil)
	character:SetAttribute("CarGun", nil)
	CollectionService:RemoveTag(character, DriveBy.TAG)
	local set = humanoid and clips[humanoid]
	if set and set.LeanOut then
		set.LeanOut:Stop(0.2)
	end
end

---------------------------------------------------------------------------------------------- NPCs
-- Leans `person` (sat in `seat`, a gun in its hands) out toward the world point `at`, or back in without one. True once
-- it is out, the window gone, and `at` is inside the window's arc: it may shoot.
local outSince: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
function DriveByServer.npc(person: Model, seat: BasePart, at: Vector3?): boolean
	local humanoid = person:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.SeatPart ~= seat then
		outSince[person] = nil
		stopGun(person, humanoid)
		return false
	end
	local aim = at and DriveBy.aimOf(seat, at - (seat.Position + seat.CFrame.UpVector * 3))
	if not aim or not DriveBy.inArc(seat, aim) or not openWindow(person, humanoid, seat) then
		if not aim or not DriveBy.inArc(seat, aim) then
			outSince[person] = nil
			stopGun(person, humanoid)
		end
		return false
	end
	if not outSince[person] then
		outSince[person] = os.clock()
		startGun(person)
		local legs = if DriveBy.isDriver(seat) then nil else clip(humanoid, "LeanOut", Enum.AnimationPriority.Action2, true)
		if legs then
			legs:Play(0.2)
		end
	end
	local want, was = DriveBy.clampAim(seat, aim), person:GetAttribute("LeanAim")
	if typeof(was) ~= "Vector2" or (want - was).Magnitude > 0.04 then -- (the police step this every frame)
		place(person, humanoid, seat, want)
	end
	return os.clock() - outSince[person] >= DriveBy.LEAN_TIME + 0.1
end

---------------------------------------------------------------------------------------------- players
local function notice(player: Player, text: string)
	remote:FireClient(player, text)
end

-- The driver's gun is in the left hand, out of the window; the right one steers.
local function grip(character: Model, left: boolean)
	local right, leftHand = character:FindFirstChild("RightHand"), character:FindFirstChild("LeftHand")
	local weld = right and right:FindFirstChild("RightGrip")
	if not (weld and weld:IsA("Weld") and leftHand and right and leftHand:IsA("BasePart") and right:IsA("BasePart")) then
		return
	end
	local hand: BasePart = if left then leftHand else right
	local at = hand:FindFirstChild(if left then "LeftGripAttachment" else "RightGripAttachment")
	if at and at:IsA("Attachment") then
		weld.Part0 = hand
		weld.C0 = at.CFrame
	end
end

local function drawn(player: Player, character: Model, humanoid: Humanoid, tool: Tool)
	local seat = DriveBy.seatOf(humanoid)
	if not seat then
		return
	end
	local ok, why = DriveBy.mayUse(tool, seat)
	if not ok then
		task.defer(function()
			if tool.Parent == character then
				humanoid:UnequipTools()
			end
		end)
		notice(player, why :: string)
		return
	end
	if not DriveBy.isGun(tool) then
		return
	end
	startGun(character)
	openWindow(character, humanoid, seat)
	if DriveBy.isDriver(seat) then
		local right = character:FindFirstChild("RightHand")
		if right and right:WaitForChild("RightGrip", 1) and tool.Parent == character then
			grip(character, true)
		end
	end
end

local function watch(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local h = humanoid :: Humanoid
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			drawn(player, character, h, child)
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") and not character:FindFirstChildOfClass("Tool") then
			stopGun(character, h)
		end
	end)
	h:GetPropertyChangedSignal("SeatPart"):Connect(function()
		local held = character:FindFirstChildOfClass("Tool")
		if DriveBy.seatOf(h) then
			-- sat down with a weapon in hand: away first (pulling it out is what breaks the window)
			if held and (DriveBy.isGun(held) or DriveBy.isMelee(held)) then
				h:UnequipTools()
			end
		else
			stopGun(character, h)
			grip(character, false)
		end
	end)
end

local budget: { [Player]: { t: number, n: number } } = {}
remote.OnServerEvent:Connect(function(player: Player, aim: unknown)
	local now = os.clock()
	local b = budget[player]
	if not b or now - b.t > 1 then
		b = { t = now, n = 0 }
		budget[player] = b
	end
	b.n += 1
	if b.n > 30 then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = DriveBy.seatOf(humanoid)
	if not (character and humanoid and seat and humanoid.Health > 0) or character:GetAttribute("CarGun") ~= true then
		return
	end
	if typeof(aim) ~= "Vector2" then
		if character:GetAttribute("LeanAim") then
			place(character, humanoid, seat, nil)
		end
		return
	end
	local key = DriveBy.key(seat)
	if aim ~= aim or math.abs(aim.X) > 7 or math.abs(aim.Y) > 7 or not key then
		return
	end
	if not (seat.Parent :: Instance):GetAttribute(key) then
		openWindow(character, humanoid, seat) -- (mended by RESET with the gun still out: smashed again)
		return
	end
	place(character, humanoid, seat, DriveBy.clampAim(seat, aim))
end)

-- Blaster.validateShot: a shot from a car seat only out of its broken window, with a gun that seat may use, inside its arc.
function DriveByServer.mayShoot(character: Model, humanoid: Humanoid, tool: Tool, look: Vector3): boolean
	local seat = DriveBy.seatOf(humanoid)
	if not seat then
		return true
	end
	return DriveBy.isGun(tool) and DriveBy.mayUse(tool, seat) and typeof(character:GetAttribute("LeanAim")) == "Vector2"
		and DriveBy.inArc(seat, DriveBy.aimOf(seat, look), math.rad(20))
end

function DriveByServer.start()
	local function added(player: Player)
		player.CharacterAdded:Connect(function(character)
			watch(player, character)
		end)
		if player.Character then
			task.spawn(watch, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(added)
	for _, player in Players:GetPlayers() do
		task.spawn(added, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		budget[player] = nil
	end)
end

return DriveByServer

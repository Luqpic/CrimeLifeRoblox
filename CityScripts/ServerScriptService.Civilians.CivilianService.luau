--!strict
-- Civilians (2026-12-03, developer: "I want to add civilians to teh game, these civilians will walk around the city,
-- usually by the roadside, or just at random locations. They would also go to the robbery landmarks to interact with
-- teh NPCs in the building there ..."; pickers: a stored pool of about 200 blocky avatars, about 20 near players,
-- police-style lines plus a short talk, reused clips plus new ones from the skill, all four crime ideas (witnesses call
-- the police, hold-ups, panic scatter, fear by reputation) and three city ideas (ambient life, landmark queues,
-- bystanders leave after)).
--
-- One brain for every civilian, on the server. A civilian is a model built from a stored player's look (AvatarPool:
-- blocky user ids; the username is never shown, the head is the classic one, the scale evened out), tagged Civilian,
-- walking with the player's own idle, walk, run and jump clips. Each runs one thread through modes:
--   normal   street legs along the footpaths (PolicePatrols.walkway), something to do where a leg ends (a look round, a
--            phone, a wave at a passing player), sometimes a chat with another civilian ("listen" is the other side),
--            sometimes a visit to an open robbery landmark: a queue at a staff member's counter, the landmark's own
--            clips and lines (the staff answer), out again
--   talk     a player opened the E talk (CivilianClient): stands still facing them
--   cower    their landmark is being robbed: down until it is over, then "leave" (bystanders leave after)
--   duck     a gun on them from further off: down, scared; flees once the gun is off them
--   handsUp  a gun on them from close: hands up; held HOLDUP_SECONDS it is a hold-up, cash drops (CashService) and
--            once the gun is off them they phone the police
--   flee     gunfire, a kill, a feared player: runs away, scared ("avoid" walks off quickly, from a wanted player)
--   call     a witness of a player's crime: off a little way, then phones the police; CALL_TIME later that player's heat
--            rises, unless the caller was stopped first (killed or held up)
-- About MAX_CIVILIANS stand round the players: each appears out of every player's sight on a footpath and is gone once
-- DESPAWN studs from them all. Their lines go over their heads through PoliceRemotes.Callout (PoliceClient's bubble);
-- PoliceClient also reports a gun on them (AimedAt). CivilianRunner calls start().
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local AvatarPool = require(script.Parent.AvatarPool)
local DeathGrunt = require(ServerScriptService.Enemy.Scripts.DeathGrunt)
local PoliceBrain = require(ServerScriptService.Wanted.PoliceBrain)
local PolicePatrols = require(ServerScriptService.Wanted.PolicePatrols)
local Sight = require(ServerScriptService.Wanted.Sight)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController)
local locomotionAnimations = require(ReplicatedStorage.Movement.Scripts.locomotionAnimations) :: any

local CivilianService = {}

CivilianService.TAG = "Civilian"
local MAX_CIVILIANS = 20
local NEAR = 230 -- studs: a civilian counts as round a player inside this
local SPAWN_MIN, SPAWN_MAX, SPAWN_TRIES = 70, 190, 8
local DESPAWN = 320
local WALK_SPEED, HURRY_SPEED, RUN_SPEED = 7, 11, 19
local LEG_MIN, LEG_MAX = 30, 90
local VISIT_RANGE, VISIT_CHANCE, CHAT_CHANCE = 320, 0.3, 0.15
local QUEUE_GAP = 3.2
local TALK_DISTANCE, TALK_LEAVE = 8, 18
local PANIC_RANGE = 80
local HOLDUP_RANGE, AIM_SCARE_RANGE, HOLDUP_SECONDS = 20, 60, 1.6
local CALL_RANGE, CALL_TIME, CALL_HEAT, CALL_COOLDOWN = 100, 6, 0.5, 25
local FEAR_STARS, FEAR_RANGE, DREAD_STARS, DREAD_RANGE, FEAR_AGAIN = 2, 22, 4, 45, 15
local WAVE_RANGE = 14
local CORPSE_TIME = 20
local SAY_RANGE, SAY_EVERY = 140, 3
local CASH_MIN, CASH_MAX = 15, 45
local WARM_TEMPLATES = 40 -- avatars built ahead (variety), one every WARM_EVERY s
local WARM_EVERY = 2
local GROUP = "Civilians"

-- Clip ids. The four reactions borrow the heist civilians' Scared clip (NPCReactionAnimator) and the phone a standing
-- idle, until the new scared, get down, hands up and phone clips (animate-roblox-characters, GIFs to the developer
-- first) are approved and uploaded: then only these ids change.
CivilianService.CLIPS = {
	scared = "88601399527319",
	getDown = "88601399527319",
	handsUp = "88601399527319",
	phone = "129488829548739",
	-- Roblox's own emotes (the default Animate's), one-shot
	wave = "507770239",
	point = "507770453",
	cheer = "507770677",
	laugh = "507770818",
	-- the group's NPC_ clips (Blender/_enemies/ids.json)
	standing = "125576514332579",
	visitor = "129488829548739",
	gleeful = "129879953968084",
	lean = "86495719209131",
	counter = "106087945191011",
	typing = "122644710814420",
	eating = "134880429217990",
	inspecting = "120429127306159",
	lecturing = "96133229516977",
	alert = "132060873466258",
}
local CLIPS = CivilianService.CLIPS
local ONE_SHOT = { wave = true, point = true, cheer = true, laugh = true }
local REACTION = { scared = true, getDown = true, handsUp = true, phone = true }
local AMBIENT = { "standing", "visitor", "phone", "point", "laugh", "gleeful", "inspecting", "standing" }

-- The robbery landmarks with staff to visit: the entrance (its exit marker), staff to skip (the SlowFoods manager stands
-- behind the counter), the clips at the counter and after it.
CivilianService.LANDMARKS = {
	SlowFoods = { marker = { "SlowFoodsMarkers", "SlowFoodsExitSpawn" }, skip = { Manager = true },
		counter = { "lean", "counter" }, after = { "eating", "visitor", "laugh" } },
	Bank = { marker = { "HeistMarkers", "ExitSpawn" }, skip = {},
		counter = { "lean", "typing" }, after = { "visitor", "standing", "typing" } },
	Gas2Go = { marker = { "Gas2GoMarkers", "Gas2GoExitSpawn" }, skip = {},
		counter = { "counter", "lean" }, after = { "inspecting", "visitor" } },
	NewsStation = { marker = { "NewsStationMarkers", "NewsStationExitSpawn" }, skip = {},
		counter = { "lecturing", "alert" }, after = { "gleeful", "visitor", "cheer" } },
}
local LANDMARKS = CivilianService.LANDMARKS

-- Lines, police style (a bubble for SAY_EVERY s at most per civilian). Player-facing: no " - " punctuation.
CivilianService.LINES = {
	street = { "Nice day out.", "Where did I park?", "I need a coffee.", "Late again...", "This city never sleeps.",
		"Is it going to rain?", "Ugh, my feet.", "Traffic was crazy today.", "I should call my mom.", "Smells like burgers." },
	greet = { "Hey there!", "Hi!", "Morning!", "Yo!", "Looking sharp!" },
	chatAsk = { "Did you see the news?", "How's work?", "Heard about the bank?", "You going tonight?", "Crazy week, right?" },
	chatAnswer = { "Don't even get me started.", "Ha, yeah.", "No way!", "Same old, same old.", "I heard that too." },
	SlowFoods = { "One burger, please.", "Extra fries!", "Can I get a shake?", "Number three, no pickles." },
	Bank = { "I'd like to make a deposit.", "Just checking my balance.", "Can I cash this check?", "Is my loan approved?" },
	Gas2Go = { "Pump four, please.", "And a pack of gum.", "Just the snacks today.", "Do you sell ice?" },
	NewsStation = { "Am I on TV?", "I have a story for you!", "Is this live?", "Can I say hi to my mom?" },
	staffSlowFoods = { "Coming right up!", "Anything else?", "That's twelve bucks." },
	staffBank = { "One moment, please.", "Sign here.", "All done. Have a nice day." },
	staffGas2Go = { "That all?", "Have a good one.", "Cash or card?" },
	staffNewsStation = { "We're rolling!", "Look into the camera.", "Great, that's a wrap." },
	robbery = { "Please don't hurt me!", "I just came for lunch!", "Oh no, oh no...", "I have kids!", "Somebody help!" },
	after = { "Is it over?", "I'm getting out of here.", "Never coming back here.", "My heart's still racing." },
	panic = { "Run!", "Gunshots!", "Get down!", "Somebody help!", "Ahh!" },
	aimed = { "Whoa, put that away!", "Don't shoot!", "Easy, easy!", "Please, no!" },
	holdup = { "Don't shoot! Don't shoot!", "Okay, okay!", "Please, I have a family!" },
	robbed = { "Take it! Just take it!", "That's all I have!", "Here, here, take it!" },
	call = { "Police? Someone's shooting!", "Hello, 911? Send help!", "Police! There's a criminal here!", "Yes, hurry, please!" },
	called = { "They're on their way!", "The cops are coming!", "Police are coming for you!" },
	fear = { "That's the one from the news!", "Stay away from me!", "Don't look at them...", "Keep walking, keep walking." },
	hurt = { "Ow!", "What was that for?!", "Help!" },
}
local LINES = CivilianService.LINES

local NAMES = { "Alex", "Sam", "Jordan", "Taylor", "Casey", "Riley", "Jamie", "Morgan", "Avery", "Quinn", "Maya", "Leo",
	"Nina", "Omar", "Priya", "Kenji", "Lucia", "Marco", "Zoe", "Eli", "Hana", "Theo", "Ivy", "Ravi", "Sofia", "Ben",
	"Aisha", "Diego", "Mei", "Noah" }

local SCARED_MODE = { cower = true, duck = true, handsUp = true, flee = true, call = true }
local CALM_MODE = { normal = true, listen = true, leave = true, avoid = true }

------------------------------------------------------------------------------------------------ state
export type Queue = { key: string, loc: string, staff: Model, look: Vector3, spots: { Vector3 }, members: { any } }
CivilianService.civs = {} :: { any }
local civs = CivilianService.civs
local byModel: { [Instance]: any } = {}
local queues: { [string]: Queue } = {}
local folder: Folder? = nil
local Callout: RemoteEvent? = nil

local function pick<T>(list: { T }): T
	return list[math.random(#list)]
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid.RootPart
	end
	return nil
end

------------------------------------------------------------------------------------------------ queues
-- A queue is the spots in front of one staff member's counter (the first is the counter); members stand in order.
function CivilianService._joinQueue(q: Queue, civ: any): number?
	if #q.members >= #q.spots then
		return nil
	end
	table.insert(q.members, civ)
	civ.queue = q
	return #q.members
end

function CivilianService._leaveQueue(civ: any)
	local q = civ.queue
	if q then
		local i = table.find(q.members, civ)
		if i then
			table.remove(q.members, i)
		end
		civ.queue = nil
	end
end
local leaveQueue = CivilianService._leaveQueue

local standRay = RaycastParams.new()
standRay.FilterType = Enum.RaycastFilterType.Exclude
standRay.RespectCanCollide = true
local standBox = OverlapParams.new()
standBox.FilterType = Enum.RaycastFilterType.Exclude
standBox.RespectCanCollide = true

-- Somewhere a civilian can stand at (x, z) near `p`: a floor under it and room for a body, or nil.
local function standAt(p: Vector3, exclude: { Instance }): Vector3?
	standRay.FilterDescendantsInstances = exclude
	local hit = Workspace:Raycast(p + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), standRay)
	if not hit then
		return nil
	end
	local stand = hit.Position + Vector3.new(0, 3, 0)
	standBox.FilterDescendantsInstances = exclude
	if #Workspace:GetPartBoundsInBox(CFrame.new(stand + Vector3.new(0, 0.5, 0)), Vector3.new(2, 4, 2), standBox) > 0 then
		return nil
	end
	return stand
end

local function characters(): { Instance }
	local list: { Instance } = {}
	for _, name in { "Civilians", "Police", "Enemies" } do
		local f = Workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

-- The queue at `staff`'s counter (built once per standing place): the first free spot 5 to 10 studs in front of them,
-- then up to two more behind it.
local function queueFor(loc: string, staff: Model): Queue?
	local root = staff:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local key = string.format("%s %d %d", loc, math.floor(root.Position.X), math.floor(root.Position.Z))
	local q = queues[key]
	if q then
		q.staff = staff
		return if #q.spots > 0 then q else nil
	end
	local look = flat(root.CFrame.LookVector)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	local exclude = characters()
	table.insert(exclude, staff)
	local spots = {}
	for d = 5, 10 do
		local first = standAt(root.Position + look * d, exclude)
		if first then
			table.insert(spots, first)
			for k = 1, 2 do
				local next = standAt(first + look * QUEUE_GAP * k, exclude)
				if not next then
					break
				end
				table.insert(spots, next)
			end
			break
		end
	end
	q = { key = key, loc = loc, staff = staff, look = look, spots = spots, members = {} }
	queues[key] = q :: Queue
	return if #spots > 0 then q else nil
end

------------------------------------------------------------------------------------------------ landmarks
local function locationState(): Instance?
	local shared = ReplicatedStorage:FindFirstChild("HeistShared")
	return shared and shared:FindFirstChild("LocationState")
end

local function isOpen(loc: string): boolean
	local ls = locationState()
	local state = ls and ls:GetAttribute(loc .. "State")
	return state == nil or state == "Idle"
end

local function entranceOf(loc: string): Vector3?
	local lm = LANDMARKS[loc]
	local markers = Workspace:FindFirstChild(lm.marker[1])
	local part = markers and markers:FindFirstChild(lm.marker[2])
	return if part and part:IsA("BasePart") then part.Position else nil
end

local function staffOf(loc: string): { Model }
	local model = Workspace:FindFirstChild(loc)
	local list = {}
	if not model then
		return list
	end
	for _, m in CollectionService:GetTagged("Witness") do
		if m:IsA("Model") and m:IsDescendantOf(model) and not LANDMARKS[loc].skip[m.Name]
			and m:GetAttribute("WitnessRole") ~= "Guard"
		then
			local humanoid = m:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				table.insert(list, m)
			end
		end
	end
	return list
end

-- An open landmark near `civ` with room at a counter: (loc, queue), or nil.
local function landmarkFor(civ: any): (string?, Queue?)
	local options = {}
	for loc in LANDMARKS do
		local entrance = entranceOf(loc)
		if entrance and isOpen(loc) and (entrance - civ.root.Position).Magnitude <= VISIT_RANGE then
			for _, staff in staffOf(loc) do
				local q = queueFor(loc, staff)
				if q and #q.members < #q.spots then
					table.insert(options, { loc, q })
				end
			end
		end
	end
	if #options == 0 then
		return nil, nil
	end
	local choice = pick(options)
	return choice[1], choice[2]
end

------------------------------------------------------------------------------------------------ speech
local function sayText(model: Model, text: string, key: string)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (root and Callout) then
		return
	end
	for _, player in Players:GetPlayers() do
		local theirs = rootOf(player)
		if theirs and (theirs.Position - root.Position).Magnitude <= SAY_RANGE then
			(Callout :: RemoteEvent):FireClient(player, model, text, key)
		end
	end
end

local function say(civ: any, key: string, force: boolean?)
	local lines = LINES[key]
	local now = os.clock()
	if not lines or civ.dead or (not force and now - civ.lastSaid < SAY_EVERY) then
		return
	end
	civ.lastSaid = now
	-- the calls read yellow, like an officer's warning
	sayText(civ.model, pick(lines), if key == "call" or key == "called" then "warn" else "civ")
end

------------------------------------------------------------------------------------------------ animation
local function track(civ: any, key: string): AnimationTrack?
	local loaded = civ.tracks[key]
	if loaded then
		return loaded
	end
	local id = CLIPS[key]
	if not id then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://" .. id
	local ok, result = pcall(civ.animator.LoadAnimation, civ.animator, animation)
	animation:Destroy()
	if not ok then
		return nil
	end
	result.Priority = if REACTION[key] then Enum.AnimationPriority.Action2 else Enum.AnimationPriority.Action
	civ.tracks[key] = result
	return result
end

-- Plays the activity `key` (looped unless it is an emote), stopping the one before; nil just stops.
local function play(civ: any, key: string?)
	local current = civ.activity
	if current and current.IsPlaying then
		current:Stop(0.25)
	end
	civ.activity = nil
	if not key or civ.dead then
		return
	end
	local t = track(civ, key)
	if t then
		t.Looped = not ONE_SHOT[key]
		t:Play(0.25)
		civ.activity = t
	end
end

-- Locomotion from how fast each civilian really moves (EnemyAI's rule: the walk clip at speed / 14.5).
local function updateLocomotion(civ: any)
	local speed = flat(civ.root.AssemblyLinearVelocity).Magnitude
	local set = if speed < 0.6 then "idle" elseif speed > WALK_SPEED + 4 then "run" else "walk"
	if set ~= civ.loco then
		local old = civ.loco and civ.locoTracks[civ.loco]
		if old then
			old:Stop(0.2)
		end
		civ.loco, civ.locoRate = set, nil
		local new = civ.locoTracks[set]
		if new then
			new:Play(0.2)
		end
	end
	local rate = if set == "walk" then math.clamp(speed / 14.5, 0.35, 1.6) else 1
	local t = civ.locoTracks[set]
	if t and math.abs(rate - (civ.locoRate or -1)) > 0.05 then
		t:AdjustSpeed(rate)
		civ.locoRate = rate
	end
end

------------------------------------------------------------------------------------------------ modes
local function setMode(civ: any, mode: string, data: any?)
	if civ.dead then
		return
	end
	leaveQueue(civ)
	civ.mode, civ.data = mode, data or {}
	civ.token += 1
	play(civ, nil)
	civ.humanoid:MoveTo(civ.root.Position)
	civ.model:SetAttribute("Scared", SCARED_MODE[mode] == true)
	civ.model:SetAttribute("Calling", false)
	civ.model:SetAttribute("Mode", mode)
	civ.prompt.MaxActivationDistance = if mode == "normal" or mode == "talk" then TALK_DISTANCE else 0
end
CivilianService.setMode = setMode

local function still(civ: any, token: number): boolean
	return civ.token == token and not civ.dead and civ.model.Parent ~= nil
end

-- Waits `seconds`; false when the civilian was interrupted meanwhile.
local function pause(civ: any, token: number, seconds: number): boolean
	local untilTime = os.clock() + seconds
	while os.clock() < untilTime do
		if not still(civ, token) then
			return false
		end
		task.wait(0.15)
	end
	return still(civ, token)
end

local function face(civ: any, at: Vector3)
	local p = civ.root.Position
	local to = flat(at - p)
	if to.Magnitude > 0.1 and flat(civ.root.CFrame.LookVector):Dot(to.Unit) < 0.98 then
		civ.root.CFrame = CFrame.lookAt(p, p + to)
	end
end

-- Walks a path to `goal` at `speed`; false when there is none, it got stuck or the civilian was interrupted.
local function walkTo(civ: any, token: number, goal: Vector3, speed: number): boolean
	civ.humanoid.WalkSpeed = speed
	local ok = pcall(function()
		civ.path:ComputeAsync(civ.root.Position, goal)
	end)
	if not still(civ, token) then
		return false
	end
	if not ok or civ.path.Status ~= Enum.PathStatus.Success then
		civ.fails += 1
		return false
	end
	local waypoints = civ.path:GetWaypoints()
	for i = 2, #waypoints do
		local wp = waypoints[i]
		if wp.Action == Enum.PathWaypointAction.Jump then
			civ.humanoid.Jump = true
		end
		civ.humanoid:MoveTo(wp.Position)
		local started = os.clock()
		local near = if i == #waypoints then 1.5 else 2.5
		while flat(wp.Position - civ.root.Position).Magnitude > near do
			if not still(civ, token) then
				return false
			end
			if os.clock() - started > 5 then
				civ.fails += 1
				civ.humanoid:MoveTo(civ.root.Position)
				return false
			end
			task.wait(0.1)
		end
	end
	civ.fails = 0
	return true
end

-- A footpath point LEG_MIN..LEG_MAX studs from `from` (any walkway clear of the buildings).
local function legFrom(from: Vector3, min: number?, max: number?): Vector3?
	local lo, hi = min or LEG_MIN, max or LEG_MAX
	return PolicePatrols.walkway(function()
		local angle = math.random() * 2 * math.pi
		local d = lo + math.random() * (hi - lo)
		return from.X + math.cos(angle) * d, from.Z + math.sin(angle) * d
	end, true)
end

local function nearestPlayer(position: Vector3, range: number): (Player?, BasePart?)
	local best, bestRoot, bestD = nil, nil, range
	for _, player in Players:GetPlayers() do
		local theirs = rootOf(player)
		if theirs then
			local d = (theirs.Position - position).Magnitude
			if d <= bestD then
				best, bestRoot, bestD = player, theirs, d
			end
		end
	end
	return best, bestRoot
end

-- Something to do where a leg ends: wave at a player passing close, or one of the AMBIENT clips.
local function idle(civ: any, token: number)
	local player, theirs = nearestPlayer(civ.root.Position, WAVE_RANGE)
	if player and theirs and math.random() < 0.5 then
		face(civ, theirs.Position)
		play(civ, "wave")
		say(civ, "greet")
		if not pause(civ, token, 2.5) then
			return
		end
	end
	play(civ, pick(AMBIENT))
	if math.random() < 0.3 then
		say(civ, "street")
	end
	pause(civ, token, 3 + math.random() * 5)
	play(civ, nil)
end

local MODES: { [string]: (any, number) -> () } = {}

-- A visit: the queue at a counter, the landmark's clip and line there (the staff answer), its after clip a step back,
-- out at the entrance. False when no landmark near is open with room.
local function visit(civ: any, token: number): boolean
	local loc, q = landmarkFor(civ)
	if not (loc and q) then
		return false
	end
	-- walk up first and take a place on arrival: a place taken from across the city kept those already waiting behind
	-- an empty counter (measured 2026-12-03 at Gas2Go)
	if not walkTo(civ, token, q.spots[#q.spots], WALK_SPEED) or not CivilianService._joinQueue(q, civ) then
		return true
	end
	local lm = LANDMARKS[loc]
	while true do
		local i = table.find(q.members, civ)
		if not i or not still(civ, token) then
			return true
		end
		local spot = q.spots[i]
		if flat(spot - civ.root.Position).Magnitude > 1.5 and not walkTo(civ, token, spot, WALK_SPEED) then
			leaveQueue(civ)
			return true
		end
		local staffRoot = q.staff:FindFirstChild("HumanoidRootPart") :: BasePart?
		if staffRoot then
			face(civ, staffRoot.Position)
		end
		if table.find(q.members, civ) == 1 then
			break
		end
		if not civ.activity then
			play(civ, "visitor")
		end
		if not pause(civ, token, 1) then
			return true
		end
	end
	-- at the counter
	play(civ, pick(lm.counter))
	say(civ, loc, true)
	local staff = q.staff
	task.delay(1.6, function()
		local humanoid = staff:FindFirstChildOfClass("Humanoid")
		if staff.Parent and humanoid and humanoid.Health > 0 and civ.mode == "normal" and not civ.dead then
			sayText(staff, pick(LINES["staff" .. loc]), "civ")
		end
	end)
	if not pause(civ, token, 6 + math.random() * 5) then
		return true
	end
	local counterSpot = q.spots[1]
	leaveQueue(civ)
	-- a few steps back from the counter and aside (clear of the queue), the landmark's after clip; only once there, or
	-- it played on the counter place under the next customer (civilians pass through each other)
	local aside = q.look:Cross(Vector3.yAxis) * (if math.random() < 0.5 then -1 else 1) * (4 + math.random() * 3)
	local back = counterSpot + q.look * (3 + math.random() * 3)
	local after = standAt(back + aside, characters()) or standAt(back - aside, characters())
	if after and walkTo(civ, token, after, WALK_SPEED) then
		play(civ, pick(lm.after))
		if not pause(civ, token, 6 + math.random() * 8) then
			return true
		end
		play(civ, nil)
	end
	if not still(civ, token) then
		return true
	end
	local entrance = entranceOf(loc)
	if entrance then
		walkTo(civ, token, entrance, WALK_SPEED)
	end
	return true
end

-- A chat: another calm civilian near stops ("listen"), this one walks up, they trade lines.
local function chat(civ: any, token: number): boolean
	local partner = nil
	for _, other in civs do
		if other ~= civ and not other.dead and other.mode == "normal"
			and (other.root.Position - civ.root.Position).Magnitude < 30
		then
			partner = other
			break
		end
	end
	if not partner then
		return false
	end
	setMode(partner, "listen", { with = civ, untilTime = os.clock() + 25 })
	local function release()
		if partner.mode == "listen" and partner.data.with == civ then
			setMode(partner, "normal")
		end
	end
	local away = flat(civ.root.Position - partner.root.Position)
	local meet = partner.root.Position + (if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis) * 3.2
	if not walkTo(civ, token, meet, WALK_SPEED) then
		release()
		return true
	end
	face(civ, partner.root.Position)
	face(partner, civ.root.Position)
	play(partner, "standing")
	for _ = 1, 2 do
		if partner.mode ~= "listen" then
			break
		end
		play(civ, "lecturing")
		say(civ, "chatAsk", true)
		if not pause(civ, token, 2.6) then
			release()
			return true
		end
		play(civ, "standing")
		if partner.mode == "listen" then
			play(partner, pick({ "laugh", "standing", "gleeful" }))
			say(partner, "chatAnswer", true)
		end
		if not pause(civ, token, 2.6) then
			release()
			return true
		end
	end
	play(civ, "wave")
	release()
	pause(civ, token, 1.5)
	return true
end

MODES.normal = function(civ: any, token: number)
	local roll = math.random()
	if roll < VISIT_CHANCE and visit(civ, token) then
		return
	end
	if roll < VISIT_CHANCE + CHAT_CHANCE and chat(civ, token) then
		return
	end
	local goal = legFrom(civ.root.Position)
	if not still(civ, token) then
		return
	end
	if goal and walkTo(civ, token, goal, WALK_SPEED) then
		idle(civ, token)
	else
		pause(civ, token, 1 + math.random())
	end
end

MODES.listen = function(civ: any, token: number)
	while still(civ, token) and os.clock() < civ.data.untilTime do
		task.wait(0.2)
	end
end

MODES.talk = function(civ: any, token: number)
	play(civ, "standing")
	local player = civ.data.player
	while still(civ, token) and os.clock() < civ.data.untilTime do
		local theirs = rootOf(player)
		if not theirs or (theirs.Position - civ.root.Position).Magnitude > TALK_LEAVE then
			break
		end
		face(civ, theirs.Position)
		task.wait(0.3)
	end
end

MODES.cower = function(civ: any, token: number)
	play(civ, "getDown")
	if math.random() < 0.6 then
		say(civ, "robbery", true)
	end
	while pause(civ, token, 5 + math.random() * 6) do
		if math.random() < 0.3 then
			say(civ, "robbery")
		end
	end
end

-- Away from `from` (data.from) at `speed`, a few directions tried; scared a moment after when `scared`.
local function runFrom(civ: any, token: number, speed: number, scared: boolean)
	local from: Vector3 = civ.data.from or civ.root.Position
	if civ.data.say then
		say(civ, civ.data.say, true)
	end
	local away = flat(civ.root.Position - from)
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
	for attempt = 0, 3 do
		local angle = (if attempt % 2 == 0 then 1 else -1) * math.ceil(attempt / 2) * 0.7
		local goal = civ.root.Position + CFrame.Angles(0, angle, 0):VectorToWorldSpace(away) * (35 + math.random() * 30)
		if walkTo(civ, token, goal, speed) or not still(civ, token) then
			break
		end
	end
	if scared and still(civ, token) then
		play(civ, "scared")
		pause(civ, token, 3 + math.random() * 3)
	end
end

MODES.flee = function(civ: any, token: number)
	runFrom(civ, token, RUN_SPEED, true)
end

MODES.avoid = function(civ: any, token: number)
	runFrom(civ, token, HURRY_SPEED, false)
end

-- A gun on them: down (duck) or hands up (handsUp) while it stays on them; off them for 2.5 s, they move on.
local function heldAt(civ: any, token: number, clip: string): boolean
	play(civ, clip)
	local data = civ.data
	while still(civ, token) do
		local now = os.clock()
		local theirs = rootOf(data.player)
		if theirs then
			face(civ, theirs.Position)
		end
		if clip == "handsUp" and not civ.robbed and now - data.since >= HOLDUP_SECONDS then
			civ.robbed = true
			say(civ, "robbed", true)
			local drop = (require(ServerScriptService.Admin.Hooks) :: any).cashDrop
			if drop then
				drop(civ.root.Position + flat(civ.root.CFrame.LookVector) * 2, math.random(CASH_MIN, CASH_MAX))
			end
		end
		if now - data.last > 2.5 then
			return true
		end
		task.wait(0.2)
	end
	return false
end

MODES.duck = function(civ: any, token: number)
	if heldAt(civ, token, "getDown") then
		local theirs = rootOf(civ.data.player)
		setMode(civ, "flee", { from = if theirs then theirs.Position else civ.root.Position })
	end
end

MODES.handsUp = function(civ: any, token: number)
	if heldAt(civ, token, "handsUp") then
		local player = civ.data.player
		if civ.robbed then
			setMode(civ, "call", { player = player })
		else
			local theirs = rootOf(player)
			setMode(civ, "flee", { from = if theirs then theirs.Position else civ.root.Position })
		end
	end
end

MODES.call = function(civ: any, token: number)
	local player: Player = civ.data.player
	local theirs = rootOf(player)
	local from = if theirs then theirs.Position else civ.root.Position
	-- off a little way first, out of the line of fire
	local away = flat(civ.root.Position - from)
	if away.Magnitude > 0.1 and away.Magnitude < 40 then
		walkTo(civ, token, civ.root.Position + away.Unit * (18 + math.random() * 10), RUN_SPEED)
	end
	if not still(civ, token) then
		return
	end
	play(civ, "phone")
	civ.model:SetAttribute("Calling", true)
	say(civ, "call", true)
	if not pause(civ, token, CALL_TIME) then
		return
	end
	civ.model:SetAttribute("Calling", false)
	if player.Parent == Players then
		require(ServerScriptService.Wanted.WantedService).addHeat(player, CALL_HEAT, "witness call")
	end
	say(civ, "called", true)
	play(civ, "scared")
	if pause(civ, token, 2) then
		setMode(civ, "flee", { from = from })
	end
end

MODES.leave = function(civ: any, token: number)
	say(civ, "after", true)
	local entrance = civ.data.loc and entranceOf(civ.data.loc)
	if entrance and not walkTo(civ, token, entrance, HURRY_SPEED) then
		return
	end
	local goal = legFrom(civ.root.Position, 50, 100)
	if goal and still(civ, token) then
		walkTo(civ, token, goal, HURRY_SPEED)
	end
end

local function live(civ: any)
	while not civ.dead and civ.model.Parent do
		local mode, token = civ.mode, civ.token
		local ok, err = pcall(MODES[mode] or MODES.normal, civ, token)
		if not ok then
			warn("[Civilians] " .. mode .. ": " .. tostring(err))
			task.wait(1)
		end
		if civ.token == token and civ.mode ~= "normal" and not civ.dead then
			setMode(civ, "normal") -- the mode ran its course
		end
		task.wait()
	end
end

------------------------------------------------------------------------------------------------ crimes and reactions
local lastCall: { [Player]: number } = {}

-- A crime by `player` (nil: an NPC's gunfire) at `at`: calm civilians within `range` scatter, and one in sight of it
-- within CALL_RANGE phones the police (one call a player per CALL_COOLDOWN s).
function CivilianService.crime(player: Player?, at: Vector3, range: number)
	for _, civ in civs do
		if not civ.dead and (CALM_MODE[civ.mode] or civ.mode == "talk") and (civ.root.Position - at).Magnitude <= range then
			setMode(civ, "flee", { from = at, say = if math.random() < 0.35 then "panic" else nil })
		end
	end
	if not player or os.clock() - (lastCall[player] or -math.huge) < CALL_COOLDOWN then
		return
	end
	local best, bestD = nil, CALL_RANGE
	for _, civ in civs do
		local head = civ.model:FindFirstChild("Head") :: BasePart?
		local d = (civ.root.Position - at).Magnitude
		if not civ.dead and head and d <= bestD and civ.mode ~= "handsUp" and civ.mode ~= "cower" and civ.mode ~= "call"
			and civ.mode ~= "duck" and Sight.inSight(head.Position, at, folder) == true
		then
			best, bestD = civ, d
		end
	end
	if best then
		lastCall[player] = os.clock()
		setMode(best, "call", { player = player })
	end
end

local function onAimed(player: Player, model: unknown)
	if typeof(model) ~= "Instance" then
		return
	end
	local civ = byModel[model]
	if not civ or civ.dead or civ.mode == "cower" or not PoliceBrain.hasGun(player) or not PoliceBrain.canSee(player, civ.model) then
		return
	end
	local theirs = rootOf(player)
	if not theirs then
		return
	end
	local d = (theirs.Position - civ.root.Position).Magnitude
	local now = os.clock()
	if d <= HOLDUP_RANGE then
		if civ.mode == "handsUp" and civ.data.player == player then
			civ.data.last = now
		else
			setMode(civ, "handsUp", { player = player, since = now, last = now })
			say(civ, "holdup", true)
		end
	elseif d <= AIM_SCARE_RANGE then
		if (civ.mode == "duck" or civ.mode == "handsUp") and civ.data.player == player then
			civ.data.last = now
		elseif civ.mode ~= "flee" and civ.mode ~= "call" then
			setMode(civ, "duck", { player = player, since = now, last = now })
			say(civ, "aimed", true)
		end
	end
end

local function onTalking(player: Player, model: unknown, on: unknown)
	if typeof(model) ~= "Instance" or type(on) ~= "boolean" then
		return
	end
	local civ = byModel[model]
	if not civ or civ.dead then
		return
	end
	if on then
		local theirs = rootOf(player)
		if (civ.mode == "normal" or civ.mode == "listen") and theirs and (theirs.Position - civ.root.Position).Magnitude <= TALK_LEAVE then
			setMode(civ, "talk", { player = player, untilTime = os.clock() + 60 })
		end
	elseif civ.mode == "talk" and civ.data.player == player then
		setMode(civ, "normal")
	end
end

-- Fear by reputation: a wanted player (FEAR_STARS) makes calm civilians close by walk off; a most wanted one
-- (DREAD_STARS) makes them run from further.
local function fearStep(now: number)
	for _, player in Players:GetPlayers() do
		local stars = player:GetAttribute("WantedStars")
		local theirs = rootOf(player)
		if typeof(stars) == "number" and stars >= FEAR_STARS and theirs then
			local range = if stars >= DREAD_STARS then DREAD_RANGE else FEAR_RANGE
			for _, civ in civs do
				if not civ.dead and CALM_MODE[civ.mode] and (civ.root.Position - theirs.Position).Magnitude <= range
					and now - (civ.fearedAt[player] or -math.huge) >= FEAR_AGAIN
				then
					civ.fearedAt[player] = now
					setMode(civ, if stars >= DREAD_STARS then "flee" else "avoid", { from = theirs.Position, say = "fear" })
				end
			end
		end
	end
end

local roofRay = RaycastParams.new()
roofRay.FilterType = Enum.RaycastFilterType.Include

-- Is `p` indoors at landmark `loc`: under its roof and near its staff? (The landmark model's box is no use: it also
-- holds the lot outside, trees and parking, 177 by 233 studs at SlowFoods.)
local function indoorsAt(loc: string, model: Instance, p: Vector3): boolean
	roofRay.FilterDescendantsInstances = { model }
	if not Workspace:Raycast(p, Vector3.new(0, 30, 0), roofRay) then
		return false
	end
	for _, staff in staffOf(loc) do
		local root = staff:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - p).Magnitude < 45 then
			return true
		end
	end
	return false
end

-- A landmark's robbery: civilians inside get down, those outside near its door scatter; when it ends, they leave.
local function onLocationState(loc: string, state: unknown)
	local model = Workspace:FindFirstChild(loc)
	local entrance = entranceOf(loc)
	if state == "Active" and model then
		for _, civ in civs do
			if civ.dead then
				continue
			end
			if indoorsAt(loc, model, civ.root.Position) then
				setMode(civ, "cower", { loc = loc })
			elseif entrance and CALM_MODE[civ.mode] and (civ.root.Position - entrance).Magnitude < 70 then
				setMode(civ, "flee", { from = entrance, say = "panic" })
			end
		end
	elseif state ~= "Active" then
		for _, civ in civs do
			if civ.mode == "cower" and civ.data.loc == loc then
				setMode(civ, "leave", { loc = loc })
			end
		end
	end
end

------------------------------------------------------------------------------------------------ avatars
local templates: { Model } = {}
local tried: { [number]: boolean } = {}

-- The look of the player `userId` as a civilian body: classic head, no animation pack or emotes, the scale evened out
-- (a little height spread), the scripts out, no name or health bar over it. nil when it could not be built.
function CivilianService._build(userId: number): Model?
	local ok, model, ownFace = pcall(function()
		local d = Players:GetHumanoidDescriptionFromUserIdAsync(userId)
		local hasFace = d.Face ~= 0
		d.Head = 0
		for _, prop in { "IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation", "FallAnimation",
			"ClimbAnimation", "SwimAnimation", "MoodAnimation" } do
			(d :: any)[prop] = 0
		end
		pcall(d.SetEmotes, d, {})
		pcall(d.SetEquippedEmotes, d, {})
		d.HeightScale = 0.92 + math.random() * 0.12
		d.WidthScale, d.DepthScale, d.HeadScale = 1, 1, 1
		d.BodyTypeScale, d.ProportionScale = 0, 0
		return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15), hasFace
	end)
	if not ok or not model then
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy()
		end
	end
	model.Name = "Civilian"
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local head = model:FindFirstChild("Head")
	if not humanoid or not model:FindFirstChild("HumanoidRootPart") then
		model:Destroy()
		return nil
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.NameDisplayDistance = 0
	humanoid.DisplayName = " "
	if head and not ownFace then
		-- no face of their own: NpcFaces gives a calm one and a scared one (the default smile goes, or the two overlap)
		local smile = head:FindFirstChildOfClass("Decal")
		if smile then
			smile:Destroy()
		end
		head:SetAttribute("RandomFace", true)
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end

-- Builds avatars from the pool in the background: WARM_TEMPLATES of them, then one more now and then.
local function warm()
	local order = table.clone(AvatarPool)
	for i = #order, 2, -1 do
		local j = math.random(i)
		order[i], order[j] = order[j], order[i]
	end
	for _, id in order do
		if not tried[id] then
			tried[id] = true
			local model = CivilianService._build(id)
			if model then
				table.insert(templates, model)
			end
		end
		task.wait(if #templates < WARM_TEMPLATES then WARM_EVERY else 30)
	end
end

------------------------------------------------------------------------------------------------ spawning
local function remove(civ: any)
	civ.dead = true
	civ.token += 1
	leaveQueue(civ)
	local i = table.find(civs, civ)
	if i then
		table.remove(civs, i)
	end
	byModel[civ.model] = nil
	civ.model:Destroy()
end

local agent = { AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4,
	Costs = { OpenLot = 3, GangTurf = 40 } }

function CivilianService.spawnAt(point: Vector3): any?
	if #templates == 0 or not folder then
		return nil
	end
	local model = pick(templates):Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local name = pick(NAMES)
	model:SetAttribute("CivName", name)
	CollectionService:AddTag(model, CivilianService.TAG)
	humanoid.MaxHealth, humanoid.Health = 100, 100
	humanoid.WalkSpeed = WALK_SPEED
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUP
		end
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TalkPrompt"
	prompt.ActionText = "Talk"
	prompt.ObjectText = name
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = TALK_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	RagdollController.bindCharacter(model)
	model:PivotTo(CFrame.new(point) * CFrame.Angles(0, math.random() * 2 * math.pi, 0))
	model.Parent = folder
	pcall(root.SetNetworkOwner, root, nil)

	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local civ = {
		model = model, humanoid = humanoid, root = root, animator = animator, prompt = prompt,
		path = PathfindingService:CreatePath(agent),
		mode = "normal", data = {}, token = 0, fails = 0, lastSaid = -math.huge, fearedAt = {},
		tracks = {}, locoTracks = {}, activity = nil, loco = nil, locoRate = nil, queue = nil, robbed = false, dead = false,
	}
	for _, set in { "idle", "walk", "run", "jump" } do
		local animation = locomotionAnimations.get(set)
		if animation then
			local t = animator:LoadAnimation(animation)
			t.Priority = if set == "jump" then Enum.AnimationPriority.Movement else Enum.AnimationPriority.Core
			t.Looped = set ~= "jump"
			civ.locoTracks[set] = t
		end
	end
	humanoid.StateChanged:Connect(function(_, new)
		local jump = civ.locoTracks.jump
		if jump and new == Enum.HumanoidStateType.Jumping then
			jump:Play(0.1)
		elseif jump and (new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running) then
			jump:Stop(0.15)
		end
	end)
	humanoid.Died:Connect(function()
		if civ.dead then
			return
		end
		civ.dead = true
		civ.token += 1
		leaveQueue(civ)
		for _, t in animator:GetPlayingAnimationTracks() do
			t:Stop(0)
		end
		model:SetAttribute("Scared", true)
		prompt:Destroy()
		DeathGrunt.play(model)
		task.delay(CORPSE_TIME, remove, civ)
	end)
	table.insert(civs, civ)
	byModel[model] = civ
	model:SetAttribute("Mode", "normal")
	task.spawn(live, civ)
	return civ
end

-- Could a player see a body standing at `point`? In their line of sight (PolicePatrols.seenByAny), closer than
-- SPAWN_MIN * 0.8, or not behind them (their character faces about where their camera looks).
function CivilianService._seen(point: Vector3, roots: { BasePart }): boolean
	for _, r in roots do
		local to = flat(point - r.Position)
		if to.Magnitude < SPAWN_MIN * 0.8 then
			return true
		end
		if flat(r.CFrame.LookVector):Dot(to.Unit) > -0.3 and PolicePatrols.seenByAny(point, { r }) then
			return true
		end
	end
	return false
end

-- One step of the crowd: the far (or stuck and unseen) ones go, and the player with the fewest civilians round them
-- gets one more, out of everyone's sight.
local function populate()
	local roots = PolicePatrols.playerRoots()
	for i = #civs, 1, -1 do
		local civ = civs[i]
		if not civ.dead then
			local near = false
			for _, r in roots do
				if (r.Position - civ.root.Position).Magnitude < DESPAWN then
					near = true
					break
				end
			end
			if not near or (civ.fails >= 3 and CALM_MODE[civ.mode] and not PolicePatrols.seenByAny(civ.root.Position, roots)) then
				remove(civ)
			end
		end
	end
	if #civs >= MAX_CIVILIANS or #roots == 0 or #templates == 0 then
		return
	end
	local target, fewest = nil, math.huge
	for _, r in roots do
		local count = 0
		for _, civ in civs do
			if (civ.root.Position - r.Position).Magnitude < NEAR then
				count += 1
			end
		end
		if count < fewest then
			target, fewest = r, count
		end
	end
	if not target then
		return
	end
	-- up to SPAWN_TRIES footpath points a step: the first nobody can see (out of their line of sight, or behind them)
	for _ = 1, SPAWN_TRIES do
		local point = legFrom(target.Position, SPAWN_MIN, SPAWN_MAX)
		if point and not CivilianService._seen(point, roots) then
			CivilianService.spawnAt(point)
			return
		end
	end
end

------------------------------------------------------------------------------------------------ start
function CivilianService.start()
	local f = Workspace:FindFirstChild("Civilians") or Instance.new("Folder")
	f.Name = "Civilians"
	f.Parent = Workspace
	folder = f :: Folder
	if not PhysicsService:IsCollisionGroupRegistered(GROUP) then
		PhysicsService:RegisterCollisionGroup(GROUP)
	end
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false) -- a crowd on a footpath does not jam
	for _, other in { RagdollController.CORPSE_GROUP, "Ragdoll" } do
		if PhysicsService:IsCollisionGroupRegistered(other) then
			PhysicsService:CollisionGroupSetCollidable(GROUP, other, false)
		end
	end

	local police = ReplicatedStorage:WaitForChild("PoliceRemotes")
	Callout = police:WaitForChild("Callout") :: RemoteEvent
	;(police:WaitForChild("AimedAt") :: RemoteEvent).OnServerEvent:Connect(onAimed)
	local remotes = ReplicatedStorage:FindFirstChild("CivilianRemotes") or Instance.new("Folder")
	remotes.Name = "CivilianRemotes"
	remotes.Parent = ReplicatedStorage
	local talking = remotes:FindFirstChild("Talking") or Instance.new("RemoteEvent")
	talking.Name = "Talking"
	talking.Parent = remotes
	;(talking :: RemoteEvent).OnServerEvent:Connect(onTalking)

	local events = ServerScriptService.Blaster.Events
	local shot = events:FindFirstChild("Shot")
	if shot then
		(shot :: BindableEvent).Event:Connect(function(shooter: unknown, origin: unknown)
			if typeof(origin) == "Vector3" then
				local player = if typeof(shooter) == "Instance" and shooter:IsA("Player") then shooter else nil
				CivilianService.crime(player, origin, PANIC_RANGE)
			end
		end)
	end
	events.Damaged.Event:Connect(function(attacker: unknown, humanoid: unknown)
		if typeof(attacker) ~= "Instance" or not attacker:IsA("Player") or typeof(humanoid) ~= "Instance" then
			return
		end
		local civ = byModel[(humanoid :: Instance).Parent :: Instance]
		if civ and not civ.dead then
			local theirs = rootOf(attacker)
			setMode(civ, "flee", { from = if theirs then theirs.Position else civ.root.Position, say = "hurt" })
		end
		local theirs = rootOf(attacker)
		if theirs then
			CivilianService.crime(attacker, theirs.Position, 45)
		end
	end)
	events.Eliminated.Event:Connect(function(attacker: unknown, humanoid: unknown)
		if typeof(attacker) == "Instance" and attacker:IsA("Player") and typeof(humanoid) == "Instance"
			and humanoid:IsA("Humanoid") and humanoid.RootPart
		then
			CivilianService.crime(attacker, humanoid.RootPart.Position, 70)
		end
	end)

	task.spawn(function()
		local ls = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("LocationState")
		ls.AttributeChanged:Connect(function(attribute)
			local loc = string.match(attribute, "^(.+)State$")
			if loc and LANDMARKS[loc] then
				onLocationState(loc, ls:GetAttribute(attribute))
			end
		end)
	end)

	task.spawn(warm)
	task.spawn(function()
		local acc = 0
		while true do
			local dt = task.wait(0.15)
			for _, civ in civs do
				if not civ.dead then
					updateLocomotion(civ)
				end
			end
			acc += dt
			if acc >= 1 then
				acc = 0
				fearStep(os.clock())
				populate()
			end
		end
	end)
end

return CivilianService

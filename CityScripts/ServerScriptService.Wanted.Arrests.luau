--!strict
-- Arrests (2026-12-03, developer: "When Polices are near you, they'll try to arrest you (holding a handcuffs, find in
-- creator store and add an animation for this). If they do arrest you, you'll be in handcuffs pose, and then after 2
-- seconds, they'll be a GUI prompt with an E at your character hands. Clicking it would trigger another puzzle ..., if
-- you fail teh puzzle, you'll get busted (same thing as dying but you lose money)"; pickers "Low stars cuff, high shoot",
-- "5% of cash per star", "Free, officers dazed 3s").
--
-- At 1 to MAX_STARS stars an officer the suspect has not attacked or threatened (EnemyAI provokedBy) walks up with the
-- cuffs out and its gun away (EnemyAI:_thinkArrest, wants, holdCuffs) and cuffs them within REACH (tryCuff); only one
-- officer walks up (isArrester), the rest stand spread round the suspect RING_NEAR to RING_FAR out (ringSpot). The suspect
-- is held still (root anchored, tools put away), cuffs on the wrists, player attributes Cuffed and CuffedAt (server
-- time). PROMPT_AFTER s later the client (ArrestClient) shows an E at the hands for PROMPT_SECONDS; E opens the cuffs
-- puzzle (remote PoliceRemotes.Arrest "pick"), whose result comes back as ("result", won). Won: the cuffs snap off, the
-- officers within DAZE_RADIUS are dazed DAZE_SECONDS, the stars stay, and nobody cuffs them again for COOLDOWN s. Lost,
-- or no answer in time: BUSTED (bust). No officer fires at a cuffed suspect (wants; 2026-12-03, developer: "The
-- surrounding police still try to shoot at me while I am handcuffed").
-- The puzzle runs on the client; the server takes one answer per arrest, no sooner than MIN_PUZZLE s after the pick
-- and no later than PUZZLE_SECONDS. ponytail: a forged "won" only frees a 1 to 2 star suspect; a server-run puzzle is
-- the upgrade if that is ever abused.
--
-- Requiring this connects nothing: WantedRunner calls start().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Wanted.Constants)
local AnimeFX = require(ReplicatedStorage.Combat.AnimeFX)
local PoliceBrain = require(script.Parent.PoliceBrain)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController)
local Sight = require(script.Parent.Sight)

local Arrests = {}
Arrests.MAX_STARS = 2
Arrests.REACH = 5 -- studs, root to root, flat
Arrests.PROMPT_AFTER = Constants.ARREST_PROMPT_AFTER
Arrests.PROMPT_SECONDS = Constants.ARREST_PROMPT_SECONDS
Arrests.PUZZLE_SECONDS = Constants.ARREST_PUZZLE_READY + Constants.ARREST_PUZZLE_SECONDS + 2
Arrests.MIN_PUZZLE = Constants.ARREST_PUZZLE_READY + 0.8
Arrests.GRACE = 1 -- latency allowance on the deadlines
Arrests.DAZE_SECONDS = 3
Arrests.RING_NEAR = 14 -- studs from the suspect, the first eight watching officers
Arrests.RING_FAR = 19 -- the next eight, between them
Arrests.CLAIM_MARGIN = 6
Arrests.DAZE_RADIUS = Arrests.RING_FAR + 3 -- slipping the cuffs dazes the whole ring
Arrests.COOLDOWN = 8
Arrests.FINE_PER_STAR = 0.05
Arrests.BUSTED_HOLD = Constants.BUSTED_HOLD
Arrests.ROAST_RANGE, Arrests.ROAST_EVERY = 26, 2.2 -- studs, s: the officers mocking a cuffed suspect
-- Where the cuffs sit: on the officer's right hand, dangling, and round the suspect's wrists (the Root's X axis runs
-- from cuff to cuff).
Arrests.HOLD_OFFSET = CFrame.new(0, -0.45, -0.1) * CFrame.Angles(0, 0, math.rad(90))
Arrests.WRIST_OFFSET = CFrame.new(-0.5, -0.25, 0)
-- The cuffing scene (2026-12-19; Constants CUFF_SCENE_*): the officer stands SCENE_GAP behind the suspect, held there
-- for SCENE_SECONDS; the cuffs leave its hand and close round the wrists at the click, SCENE_CLICK s in (CuffGrabCop
-- frame 37).
Arrests.SCENE_SECONDS = Constants.CUFF_SCENE_SECONDS
Arrests.SCENE_GAP = Constants.CUFF_SCENE_GAP
Arrests.SCENE_CLICK = 37 / 30
-- The tackle (2026-12-19, developer: "police tackling a player down and arrest, they have a chance of tackling us
-- down"; picker "Fleeing at 1-2 stars, 30%"): the arresting officer within TACKLE_RUSH studs of a suspect running away
-- from it (at least TACKLE_FLEE studs/s away) rolls TACKLE_CHANCE once every TACKLE_EVERY s. On a hit it sprints at
-- RUSH_SPEED for up to RUSH_SECONDS (EnemyAI:_thinkArrest; police chase at about 12 and never closed on a running
-- player at 20, measured: 17 to 62 studs; a sprint at 38 still gets away) and dives once TACKLE_MIN to TACKLE_MAX
-- studs behind: PoliceTackle, its root carried over TACKLE_FLIGHT s of the clip to land TACKLE_SHORT behind where the
-- suspect will be (no dive past TACKLE_REACH). At TACKLE_IMPACT the suspect goes down for TACKLE_DOWN s
-- (RagdollController.stagger, pushed along the dive) and gets up the way any body does; then the officer, right
-- there, cuffs them. A suspect is tackled once every TACKLE_COOLDOWN s at most.
Arrests.TACKLE_CHANCE = 0.3
Arrests.TACKLE_MIN, Arrests.TACKLE_MAX = 3.5, 8
Arrests.TACKLE_RUSH = 22
Arrests.RUSH_SPEED, Arrests.RUSH_SECONDS = 26, 3
Arrests.TACKLE_REACH = 14
Arrests.TACKLE_FLEE = 8
Arrests.TACKLE_EVERY = 2.5
Arrests.TACKLE_COOLDOWN = 8
Arrests.TACKLE_FLIGHT = { 5 / 30, 19 / 30 }
Arrests.TACKLE_IMPACT = 15 / 30
Arrests.TACKLE_SHORT = 1.6
Arrests.TACKLE_DOWN = 1.8
Arrests.TACKLE_PUSH = 16
Arrests.TACKLE_CLIP = 44 / 30

type Cuff = { officer: any, at: number, picked: number?, busted: boolean?, model: Model?, conn: RBXScriptConnection? }
local cuffs: { [Player]: Cuff } = {}
local freedAt: { [Player]: number } = {}
local tackledAt: { [Player]: number } = {}

local remotes = ReplicatedStorage:WaitForChild("PoliceRemotes")
local Arrest = remotes:FindFirstChild("Arrest") or Instance.new("RemoteEvent")
Arrest.Name = "Arrest"
Arrest.Parent = remotes

local function EnemyAI(): any
	return require(ServerScriptService.Enemy.Scripts.EnemyAI)
end

-- The fine for `stars` on `cash`: FINE_PER_STAR of it per star, whole dollars, never more than the cash.
function Arrests.fine(cash: number, stars: number): number
	if cash <= 0 or stars <= 0 then
		return 0
	end
	return math.clamp(math.floor(cash * Arrests.FINE_PER_STAR * math.min(stars, 5)), 0, math.floor(cash))
end

local function money(n: number): string
	local text = tostring(math.floor(n))
	local formatted = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	return (string.gsub(formatted, "^,", "")) .. " cash"
end
Arrests._money = money

local function cuffsModel(): Model?
	local kit = ServerStorage:FindFirstChild("ArrestKit")
	local model = kit and kit:FindFirstChild("Handcuffs")
	return if model and model:IsA("Model") then model:Clone() else nil
end

local function attach(model: Model, hand: BasePart, offset: CFrame)
	local root = model.PrimaryPart :: BasePart
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = hand, root, offset
	weld.Parent = root
	model:PivotTo(hand.CFrame * offset)
	model.Parent = hand.Parent
end

local function play(humanoid: Humanoid, id: string, priority: Enum.AnimationPriority?): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator or id == "rbxassetid://0" then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = animator:LoadAnimation(animation)
	track.Priority = priority or Enum.AnimationPriority.Action2
	track.Looped = false
	track:Play(0.15)
	return track
end

-- A police AI on a player at 1 to MAX_STARS stars who has not attacked or threatened it: it arrests instead of shooting.
-- A cuffed suspect, whatever the stars or the provoking: every officer holds its fire and watches (EnemyAI:_thinkArrest).
function Arrests.wants(ai: any, player: any): boolean
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return false
	end
	if cuffs[player] then
		return true
	end
	local stars = player:GetAttribute("WantedStars")
	if typeof(stars) ~= "number" or stars < 1 or stars > Arrests.MAX_STARS then
		return false
	end
	local provoked = ai.provokedBy and ai.provokedBy[player]
	return not (provoked and os.clock() < provoked)
end

function Arrests.isCuffed(player: Player): boolean
	return cuffs[player] ~= nil
end

-- One officer walks up, the rest keep their distance (2026-12-03, developer: "I am not a big fan of all them surrounding
-- me in such a small clustered space, it looks unrealistic"; picker "Loose ring 12-20 studs"). The arrester is the
-- cuffing officer once the cuffs are on, before that the nearest officer with its cuffs out (another takes over only
-- when CLAIM_MARGIN studs nearer). Every other officer on the suspect holds a RING slot: 8 bearings 45 degrees apart
-- RING_NEAR out, then 8 between them RING_FAR out, each taking the free slot nearest its own bearing (no walking round).
local arresters: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any -- [player] = ai
local rings: { [any]: { [any]: number } } = setmetatable({}, { __mode = "k" }) :: any -- [player] = { [ai] = slot }
local RING: { Vector3 } = {}
for i = 0, 15 do
	local far = i >= 8
	local angle = math.rad(i * 45 + (if far then 22.5 else 0))
	RING[i + 1] = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (if far then Arrests.RING_FAR else Arrests.RING_NEAR)
end

local function onSuspect(ai: any, player: any): boolean
	return ai.cuffsOut ~= nil and ai.target == player and ai.character ~= nil and ai.character.Parent ~= nil
		and ai.humanoid ~= nil and ai.humanoid.Health > 0 and ai.rootPart ~= nil
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Is `ai` the one officer to walk up to `player` (standing at `at`) and cuff them?
function Arrests.isArrester(ai: any, player: any, at: Vector3): boolean
	local cuff = cuffs[player]
	if cuff then
		return cuff.officer == ai
	end
	local current = arresters[player]
	if current ~= ai and current and onSuspect(current, player)
		and flatDistance(current.rootPart.Position, at) <= flatDistance(ai.rootPart.Position, at) + Arrests.CLAIM_MARGIN then
		return false
	end
	arresters[player] = ai
	local ring = rings[player]
	if ring then
		ring[ai] = nil
	end
	return true
end

-- A slot's point from `at`, pulled in 2 studs short of a wall (never nearer than 4), and how far out it is.
local function ringPoint(at: Vector3, offset: Vector3, params: RaycastParams): (Vector3, number)
	local hit = Workspace:Raycast(at, offset, params)
	local reach = if hit then math.max(4, hit.Distance - 2) else offset.Magnitude
	return at + offset.Unit * reach, reach
end

-- Where `ai`, not the arrester, stands round `player` (at `at`): its ring slot. Slots a wall cuts short of 8 studs
-- are taken last.
function Arrests.ringSpot(ai: any, player: any, at: Vector3): Vector3
	local params = Sight.params()
	local ring = rings[player]
	if not ring then
		ring = {}
		rings[player] = ring
	end
	local slot = ring[ai]
	if not slot then
		local arrester = if cuffs[player] then cuffs[player].officer else arresters[player]
		local taken = {}
		for other, s in ring do
			if onSuspect(other, player) and other ~= arrester then
				taken[s] = true
			else
				ring[other] = nil -- gone, retargeted or now the arrester
			end
		end
		local bearing = Vector3.new(ai.rootPart.Position.X - at.X, 0, ai.rootPart.Position.Z - at.Z)
		bearing = if bearing.Magnitude > 0.1 then bearing.Unit else Vector3.xAxis
		local best, bestScore = 1, -math.huge
		for i, offset in RING do
			if not taken[i] then
				local _, reach = ringPoint(at, offset, params)
				-- the near ring fills first, walled-in slots last
				local score = offset.Unit:Dot(bearing) - (if i > 8 then 2 else 0) - (if reach < 8 then 4 else 0)
				if score > bestScore then
					best, bestScore = i, score
				end
			end
		end
		slot = best -- ponytail: past 16 officers the extras share slot 1; the squad cap keeps it far off
		ring[ai] = slot
	end
	return (ringPoint(at, RING[slot], params))
end

-- The officer's gun away and the cuffs in its right hand (on), or back (off). Safe to call every think.
function Arrests.holdCuffs(ai: any, on: boolean)
	if (ai.cuffsOut ~= nil) == on then
		return
	end
	local weapon = ai.weapon
	if on then
		local hand = ai.character:FindFirstChild("RightHand") :: BasePart?
		local model = hand and cuffsModel()
		if not (hand and model) then
			return
		end
		attach(model, hand, Arrests.HOLD_OFFSET)
		ai.cuffsOut = model
		PoliceBrain.say(ai, "cuffsOut")
	else
		ai.cuffsOut:Destroy()
		ai.cuffsOut = nil
	end
	if weapon then
		for _, part in weapon:GetDescendants() do
			if part:IsA("BasePart") then
				if on and part.Transparency < 1 then
					part:SetAttribute("ArrestShown", part.Transparency)
					part.Transparency = 1
				elseif not on and part:GetAttribute("ArrestShown") ~= nil then
					part.Transparency = part:GetAttribute("ArrestShown") :: number
					part:SetAttribute("ArrestShown", nil)
				end
			end
		end
	end
end

local function release(player: Player, cuff: Cuff)
	if cuffs[player] ~= cuff then
		return
	end
	cuffs[player] = nil
	if cuff.conn then
		cuff.conn:Disconnect()
	end
	if cuff.model then
		cuff.model:Destroy()
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
	end
	player:SetAttribute("Cuffed", nil)
	player:SetAttribute("CuffedAt", nil)
end

-- BUSTED (2026-12-03, developer: "I died while being busted, don't make me die, just give the busted GUI and teleport
-- me"): the fine (FINE_PER_STAR of the cash per star) goes and the stars clear at once, so the officers walk off
-- (PoliceDispatcher); the suspect stays cuffed under the BUSTED screen (player attributes BustedLine, then BustedAt:
-- DeathScreen) for BUSTED_HOLD s, then gets a fresh body at their spawn (their plot, PlotService) under the black. A character removed without dying
-- forfeits a carried haul like a death (HeistServer, LocationServer), so a bust is never a free getaway to the spawn.
local function bust(player: Player, cuff: Cuff)
	if cuffs[player] ~= cuff or cuff.busted then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		release(player, cuff)
		return
	end
	cuff.busted = true
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	local stars = player:GetAttribute("WantedStars")
	local balance = cash and cash:IsA("ValueBase") and (cash :: any).Value
	local fine = if typeof(balance) == "number" and typeof(stars) == "number" then Arrests.fine(balance, stars) else 0
	fine = require(game:GetService("ServerScriptService").PlayerData.CurrencyService):Most(player.UserId, fine) -- (two minutes of income at most)
	if fine > 0 then
		(cash :: any).Value -= fine
	end
	PoliceBrain.say(cuff.officer, "suspectDown", true)
	require(script.Parent.WantedService).clear(player)
	player:SetAttribute("BustedLine",
		if fine > 0 then `You got busted! The police fined you {money(fine)}.` else "You got busted!")
	player:SetAttribute("BustedAt", Workspace:GetServerTimeNow())
	task.delay(Arrests.BUSTED_HOLD, function()
		release(player, cuff)
		if player.Parent == Players and player.Character == character and humanoid.Health > 0 then
			local ok, err = pcall(player.LoadCharacterAsync, player)
			if not ok then
				warn("[Arrests] busted respawn failed: " .. tostring(err))
			end
		end
	end)
end

local function free(player: Player, cuff: Cuff)
	if cuffs[player] ~= cuff then
		return
	end
	release(player, cuff)
	freedAt[player] = os.clock()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local HitReaction = require(ServerScriptService.Enemy.Scripts.HitReaction)
	for _, ai in EnemyAI().getLive() do
		if PoliceBrain.isPolice(ai) and ai.rootPart and ai.humanoid
			and (ai.rootPart.Position - root.Position).Magnitude <= Arrests.DAZE_RADIUS then
			HitReaction.daze(ai.humanoid, Arrests.DAZE_SECONDS)
			PoliceBrain.say(ai, "escaped", true)
		end
	end
end

-- `ai` within REACH of `player`: cuff them. False while they cannot be (already cuffed, just escaped, in a seat, down).
function Arrests.tryCuff(ai: any, player: Player): boolean
	local now = os.clock()
	if cuffs[player] or now - (freedAt[player] or -math.huge) < Arrests.COOLDOWN then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (character and humanoid and root) or humanoid.Health <= 0 or humanoid.SeatPart
		or RagdollController.isRagdolled(character) then
		return false
	end
	local cuff: Cuff = { officer = ai, at = now }
	cuffs[player] = cuff
	humanoid:UnequipTools()
	-- a tool equipped while cuffed goes straight back
	cuff.conn = character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(function()
				humanoid:UnequipTools()
			end)
		end
	end)
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	player:SetAttribute("CuffedAt", Workspace:GetServerTimeNow())
	player:SetAttribute("Cuffed", true)
	PoliceBrain.say(ai, "arrest", true)
	-- the scene: the officer SCENE_GAP behind, facing the way the suspect faces, held there; its CuffGrabCop over the
	-- suspect's CuffGrabbed (ArrestClient); the cuffs pass from its hand to the wrists at the click
	local officerRoot = ai.rootPart :: BasePart?
	if officerRoot and ai.humanoid then
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = if look.Magnitude > 0.1 then look.Unit else Vector3.new(0, 0, -1)
		local spot = root.Position - look * Arrests.SCENE_GAP
		officerRoot.Anchored = true
		officerRoot.CFrame = CFrame.lookAt(Vector3.new(spot.X, officerRoot.Position.Y, spot.Z),
			Vector3.new(spot.X, officerRoot.Position.Y, spot.Z) + look)
		ai.moveLockUntil = now + Arrests.SCENE_SECONDS
		play(ai.humanoid, Constants.CUFF_SCENE_COP, Enum.AnimationPriority.Action4)
		task.delay(Arrests.SCENE_SECONDS, function()
			if officerRoot.Parent and ai.humanoid and ai.humanoid.Health > 0 then
				officerRoot.Anchored = false
			end
		end)
	end
	task.delay(Arrests.SCENE_CLICK, function()
		if cuffs[player] ~= cuff or not character.Parent then
			return
		end
		local hand = character:FindFirstChild("RightHand") :: BasePart?
		local model = hand and cuffsModel()
		if hand and model then
			attach(model, hand, Arrests.WRIST_OFFSET)
			cuff.model = model
		end
		local held = ai.cuffsOut :: Model?
		if held then
			for _, part in held:GetDescendants() do
				if part:IsA("BasePart") then
					part.Transparency = 1
				end
			end
		end
	end)
	-- the roast (2026-12-05 evening, developer: "give a ragebait speech by the polices mocking you"): while the cuffs are
	-- on, the officers within ROAST_RANGE take turns, one line every ROAST_EVERY s, never the same officer twice running
	task.spawn(function()
		local last = nil
		task.wait(1.6)
		while cuffs[player] == cuff and not cuff.busted and character.Parent and humanoid.Health > 0 do
			local near = {}
			for _, other in EnemyAI().getLive() do
				if PoliceBrain.isPolice(other) and other.rootPart and other ~= last
					and (other.rootPart.Position - root.Position).Magnitude <= Arrests.ROAST_RANGE then
					table.insert(near, other)
				end
			end
			local speaker = near[math.random(math.max(#near, 1))] or last
			if speaker then
				PoliceBrain.say(speaker, "roast", true)
				last = speaker
			end
			task.wait(Arrests.ROAST_EVERY + math.random() * 0.8)
		end
	end)
	humanoid.Died:Once(function()
		release(player, cuff)
	end)
	task.delay(Arrests.PROMPT_AFTER + Arrests.PROMPT_SECONDS + Arrests.GRACE, function()
		if cuffs[player] == cuff and not cuff.picked then
			bust(player, cuff)
		end
	end)
	return true
end

-- One think of an officer with its cuffs out (EnemyAI, every think, before its state's own): the tackle (see TACKLE_*).
-- True while it is the think: sprinting (RUSH_SPEED, straight at where the suspect will be a second on: the path's
-- waypoint stops held a chase to about 12 studs/s) or diving. False leaves the officer to its usual arrest.
function Arrests.tackleStep(ai: any, now: number): boolean
	local player = ai.target
	if typeof(player) ~= "Instance" or not player:IsA("Player") or cuffs[player] then
		ai.rushUntil = nil
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local officerRoot = ai.rootPart :: BasePart?
	if not (character and humanoid and root and officerRoot and ai.humanoid) or humanoid.Health <= 0 or humanoid.SeatPart
		or RagdollController.isRagdolled(character) or root.Anchored then
		ai.rushUntil = nil
		return false
	end
	local away = (root.Position - officerRoot.Position) * Vector3.new(1, 0, 1)
	local flat = away.Magnitude
	if flat < 0.1 then
		return false
	end
	local dir = away.Unit
	local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local fleeing = velocity:Dot(dir) >= Arrests.TACKLE_FLEE
	local rushing = now < (ai.rushUntil or 0)
	if not rushing then
		if not fleeing or flat < Arrests.TACKLE_MIN or flat > Arrests.TACKLE_RUSH
			or now - (tackledAt[player] or -math.huge) < Arrests.TACKLE_COOLDOWN
			or now - (ai.tackleRollAt or -math.huge) < Arrests.TACKLE_EVERY then
			return false
		end
		ai.tackleRollAt = now
		if math.random() >= Arrests.TACKLE_CHANCE then
			return false
		end
		ai.rushUntil = now + Arrests.RUSH_SECONDS
	end
	-- the dive: TACKLE_SHORT behind where the suspect will be at the impact, within TACKLE_REACH
	local from = officerRoot.CFrame
	local aim = root.Position + velocity * Arrests.TACKLE_IMPACT - dir * Arrests.TACKLE_SHORT
	if flat <= Arrests.TACKLE_MAX and ((aim - from.Position) * Vector3.new(1, 0, 1)).Magnitude <= Arrests.TACKLE_REACH then
		ai.rushUntil = nil
		tackledAt[player] = now
		local to = CFrame.lookAt(Vector3.new(aim.X, from.Position.Y, aim.Z), Vector3.new(aim.X, from.Position.Y, aim.Z) + dir)
		ai.moveLockUntil = now + Arrests.TACKLE_CLIP
		if ai._stopMoving then
			ai:_stopMoving()
		end
		officerRoot.Anchored = true
		officerRoot.CFrame = CFrame.lookAt(from.Position, from.Position + dir)
		play(ai.humanoid, Constants.TACKLE_ANIMATION, Enum.AnimationPriority.Action4)
		PoliceBrain.say(ai, "arrest", true)
		task.spawn(function()
			local t0 = os.clock()
			local start = officerRoot.CFrame
			local a, b = Arrests.TACKLE_FLIGHT[1], Arrests.TACKLE_FLIGHT[2]
			local hit = false
			while officerRoot.Parent and os.clock() - t0 < b do
				local t = os.clock() - t0
				if t >= a then
					local s = math.clamp((t - a) / (b - a), 0, 1)
					officerRoot.CFrame = start:Lerp(to, 1 - (1 - s) * (1 - s)) -- (fast off the ground, slowing into the landing)
				end
				if not hit and t >= Arrests.TACKLE_IMPACT then
					hit = true
					if character.Parent and humanoid.Health > 0 and not humanoid.SeatPart
						and (root.Position - officerRoot.Position).Magnitude <= Arrests.TACKLE_MAX then
						RagdollController.stagger(character, Arrests.TACKLE_DOWN)
						RagdollController.push(character, dir * Arrests.TACKLE_PUSH + Vector3.new(0, 4, 0))
						AnimeFX.at(root.Position, "Tackle", nil, 5) -- (2026-12-22: a 3D POW and dust)
					else
						AnimeFX.at(to.Position, "DiveDust", nil, 4)
					end
				end
				task.wait()
			end
			if officerRoot.Parent then
				officerRoot.CFrame = to
			end
			task.wait(math.max(Arrests.TACKLE_CLIP - (os.clock() - t0), 0))
			if officerRoot.Parent and ai.humanoid and ai.humanoid.Health > 0 then
				officerRoot.Anchored = false
			end
		end)
		return true
	end
	-- the sprint, straight at where the suspect will be a second on
	ai.humanoid.WalkSpeed = Arrests.RUSH_SPEED
	ai.humanoid:MoveTo(root.Position + velocity)
	return true
end

function Arrests._onRemote(player: Player, action: unknown, won: unknown)
	local cuff = cuffs[player]
	if not cuff or cuff.busted then
		return
	end
	local now = os.clock()
	if action == "pick" and not cuff.picked and now - cuff.at >= Arrests.PROMPT_AFTER - 0.3 then
		cuff.picked = now
		task.delay(Arrests.PUZZLE_SECONDS + Arrests.GRACE, function()
			bust(player, cuff)
		end)
	elseif action == "result" and cuff.picked then
		local took = now - cuff.picked
		if won == true and took >= Arrests.MIN_PUZZLE and took <= Arrests.PUZZLE_SECONDS + Arrests.GRACE then
			free(player, cuff)
		else
			bust(player, cuff)
		end
	end
end

function Arrests.start()
	Arrest.OnServerEvent:Connect(Arrests._onRemote)
	Players.PlayerRemoving:Connect(function(player)
		local cuff = cuffs[player]
		if cuff then
			release(player, cuff)
		end
		freedAt[player] = nil
		tackledAt[player] = nil
	end)
end

return Arrests

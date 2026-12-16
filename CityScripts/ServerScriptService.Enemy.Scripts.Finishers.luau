--!strict
-- Wounded enemies, finishers and stealth takedowns (combat, developer picker 2026-11-20).
-- Wounded: an EnemyAI NPC a player's hit leaves below WOUNDED_FRACTION of its health has a WOUNDED_CHANCE (once per
-- life) to be dazed for WOUNDED_SECONDS: stunned (EnemyAI holds fire and stays put), the Dazed loop (Combat.Clips;
-- 2026-12-02, developer: "dazed and spinning (instead of crouching which looks awkward)"), attribute Wounded on the
-- model (FinisherClient shows FINISH THEM and stars over it). Then it comes round. A player within FINISH_RANGE presses
-- E (CombatActions) to finish it.
-- Finish (2026-12-02, developer: "Add an animation that finishes them off with a melee weapon when you get close, add 3
-- for variation"; pickers: with a gun, swap to melee; seen by all, keep the bonus): one of MOVES at random. Both stand on
-- their marks facing each other, anchored, and play the move's paired clips; a copy of the player's melee weapon is in
-- his hand meanwhile (the gun or tool he held goes away and comes back after). Combat.Remotes.FinishFx tells every
-- client each blow ("Impact": the hit VFX) and the finisher when it starts ("Begin": the cinematic camera). On the
-- enemy's Kill frame it is released and killed.
-- Takedown: a player crouched (Stealth) within TAKEDOWN_RANGE behind an enemy that has no target (EnemyAI publishes
-- Aware) presses E for a silent kill (no stealth breaker fires).
-- Both kills fire Blaster's Tagged and Eliminated with the player as the shooter, so XP, the cash drop and quest
-- credit come as for any kill, plus BONUS of the kill's XP and cash (Admin.Hooks.killBonus / cashBonus).
-- Stomp (2026-12-05 night, developer: "Add a stomp finisher (only happens when they are in the ground or crawling)";
-- picker "Finisher prompt on bodies"): E on someone crawling (a civilian, police or a gang member downed by
-- Enemy.Scripts.Downed; only crawling since 2026-12-05 late, picker "Only while crawling") within FINISH_RANGE: the
-- crawl freezes in its pose (Downed.hold), the player stands the move's gap from its torso facing it and plays the move's
-- clip; its blow (FinisherMoves impacts, launch) kills it, with the same reward and bonus as a finisher. Since 2026-12-09
-- one of six moves (FinisherMoves.GROUND: the stomp and five more, developer: "I want more crawling finishers, add
-- more"), never the same twice running.
-- Blows in sync (2026-12-05 late, developer: "sounds doesn't sync with finishers"): the blows' times go to every client
-- once (FinishFx "Blows": the model, the player, the clip's use, the times, the sound) and each plays a blow when its own
-- copy of the player's clip reaches it (a clip can start late on a screen that loads it); the server starts the clips
-- only once they have loaded here, so its kill lines up with them too.
-- Thirteen moves (2026-12-08, developer: "Create 10 more finishers, I want a vareity of finishers and esnure all finishers
-- have their sound sync to teh aniamtion. Get creative with it"): the moves, their names, frames, launches and sound cues
-- are Combat.FinisherMoves. One is picked for the melee weapon (unarmed moves for anyone, a weapon's own moves weighted
-- up, never the player's last one twice). Each runs on a timeline at the clips' speed (no slow motion since 2026-12-09),
-- and on its launch frame the enemy goes limp, is pushed off (a ragdoll launch: straight up, flung
-- back, spun away) and dies; the player plays on to the end of its clip (claps, a bow, a shoulder brush) and is released.
-- FinishFx "Move" (the model, the player, the move, the weapon's hit and swing sounds) tells every client, which plays
-- the move's sounds, hit VFX and the name stamp on its own copy of the clip; calm civilians nearby film it
-- (Civilians.CivilianService.film).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local EnemyConstants = require(ReplicatedStorage.Enemy.Constants)
local Clips = require(ReplicatedStorage.Combat.Clips)
local FinisherMoves = require(ReplicatedStorage.Combat.FinisherMoves)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController) :: any

local Finishers = {}

Finishers.WOUNDED_FRACTION = 0.2
Finishers.WOUNDED_CHANCE = 0.4
Finishers.WOUNDED_SECONDS = 6
Finishers.FINISH_RANGE = 8
Finishers.TAKEDOWN_RANGE = 5
Finishers.BEHIND_DOT = -0.5 -- the enemy's look direction against the direction to the player
Finishers.BONUS = 0.5
-- The close kill's reward (2026-12-02, combat brief: "rewards the player with a small burst of HP/ammo"): this much
-- health back and every gun's magazine full, for a finisher and a takedown alike.
Finishers.REWARD_HEALTH = 25
Finishers.REQUEST_GAP = 0.4
Finishers.KNEEL_CLIP = "rbxassetid://89055632668771" -- Animate2's crouch idle (only if the Dazed clip has no id)
Finishers.CHOKE_SECONDS = 1.6
-- studs behind the enemy's root (1.6 until 2026-12-02, developer: "the silent kill (choke), I want the player to get
-- closer to the enemy"; the two torsos are 1 stud deep, so 1.15 leaves a hair between them)
Finishers.CHOKE_BEHIND = 1.15
-- The moves: Combat.FinisherMoves (the first three's frames were here until 2026-12-08, `kill` now `launch`).
Finishers.FPS = FinisherMoves.FPS
Finishers.MOVES = FinisherMoves.MOVES
Finishers.PROP_FALLBACK = "Baseball Bat" -- ServerStorage.Weapons: in the hand of a player who owns no melee weapon
local Downed = require(script.Parent:WaitForChild("Downed")) :: any
-- Finishers draw blood too (2026-12-17, developer: "Apply for finishers too"): the killing blow's wound, and a blade's
-- may take an arm or a leg (Enemy.Scripts.Injuries.finish). The chokehold stays clean (a silent kill).
local Injuries = require(script.Parent:WaitForChild("Injuries")) :: any
local MELEE_ATTRIBUTE = "meleeHitEffect" -- (Blaster.Constants.MELEE_HIT_EFFECT_ATTRIBUTE: set on every melee weapon)

-- Has the enemy not noticed the player? An EnemyAI with no target, or searching (it lost sight; 2026-11-21, developer:
-- "You can also do a sneak attack to polices too": a cop hunting a wanted player who lost him); a heist guard (no
-- EnemyAI, GuardPost) without Aware.
function Finishers.unaware(ai: any?, model: Instance): boolean
	if ai then
		return ai.target == nil or ai.state == "Search"
	end
	return model:GetAttribute("Aware") ~= true
end

-- Pure: is a player at `playerPos` behind an enemy at `enemyCFrame` (within range, outside its view)?
function Finishers.isBehind(enemyCFrame: CFrame, playerPos: Vector3, range: number): boolean
	local offset = playerPos - enemyCFrame.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude > range or flat.Magnitude < 0.01 then
		return false
	end
	local look = Vector3.new(enemyCFrame.LookVector.X, 0, enemyCFrame.LookVector.Z)
	return look.Magnitude > 0.01 and look.Unit:Dot(flat.Unit) <= Finishers.BEHIND_DOT
end

-- Pure: where the two stand for a finisher: the enemy at `enemyPos` turned toward `dir` (flat, unit: toward the player),
-- the player `gap` studs out along it facing back, its root at height `playerY`.
function Finishers.stand(enemyPos: Vector3, dir: Vector3, gap: number, playerY: number): (CFrame, CFrame)
	local spot = Vector3.new(enemyPos.X + dir.X * gap, playerY, enemyPos.Z + dir.Z * gap)
	return CFrame.lookAt(enemyPos, enemyPos + dir), CFrame.lookAt(spot, spot - dir)
end

local rolled: { [Humanoid]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local dazedTracks: { [Humanoid]: AnimationTrack } = setmetatable({}, { __mode = "k" }) :: any
local lastRequest: { [Player]: number } = {}
local lastMove: { [Player]: number } = {}
local lastGround: { [Player]: string } = {}
local random = Random.new()

local function aiFor(humanoid: Humanoid): any?
	local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI) :: any
	for _, ai in EnemyAI.getLive() do
		if ai.humanoid == humanoid then
			return ai
		end
	end
	return nil
end

local function wound(ai: any)
	local humanoid: Humanoid = ai.humanoid
	local character: Model = ai.character
	local root: BasePart = ai.rootPart
	local now = os.clock()
	character:SetAttribute("Wounded", true)
	root:SetAttribute("StunnedUntil", math.max(root:GetAttribute("StunnedUntil") or 0, now + Finishers.WOUNDED_SECONDS))
	local track: AnimationTrack? = nil
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local loaded = Clips.track(animator, "Dazed", {})
		if not loaded then
			local ok, kneel = pcall(function()
				local animation = Instance.new("Animation")
				animation.AnimationId = Finishers.KNEEL_CLIP
				return animator:LoadAnimation(animation)
			end)
			loaded = if ok then kneel else nil
		end
		if loaded then
			track = loaded
			-- Action4: at Action it blended with the held weapon's own Action clips and hardly showed, so a wounded
			-- enemy just stood still for 6 s ("Thugs freeze with health left", 2026-11-20).
			loaded.Priority = Enum.AnimationPriority.Action4
			loaded.Looped = true
			loaded:Play(0.2)
			dazedTracks[humanoid] = loaded
		end
	end
	task.delay(Finishers.WOUNDED_SECONDS, function()
		if track and dazedTracks[humanoid] == track then
			track:Stop(0.25)
			dazedTracks[humanoid] = nil
		end
		if character.Parent and humanoid.Health > 0 then
			character:SetAttribute("Wounded", nil)
		end
	end)
end

-- Tagged listener: a player's hit that leaves an EnemyAI NPC low may wound it.
local function onTagged(attacker: any, humanoid: any)
	if typeof(attacker) ~= "Instance" or not attacker:IsA("Player") or typeof(humanoid) ~= "Instance" or not humanoid:IsA("Humanoid") then
		return
	end
	if rolled[humanoid] or humanoid.Health <= 0 or humanoid.Health > humanoid.MaxHealth * Finishers.WOUNDED_FRACTION
		or (humanoid.Parent and Downed.isDown(humanoid.Parent)) then
		return
	end
	rolled[humanoid] = true
	local ai = aiFor(humanoid)
	if ai and random:NextNumber() < Finishers.WOUNDED_CHANCE then
		wound(ai)
	end
end

local function kill(player: Player, humanoid: Humanoid, kind: string)
	local events = ServerScriptService.Blaster.Events
	local amount = humanoid.Health
	humanoid:TakeDamage(amount)
	events.Tagged:Fire(player, humanoid, amount)
	events.Eliminated:Fire(player, humanoid, amount, kind)
	local Hooks = require(ServerScriptService.Admin.Hooks) :: any
	local character = humanoid.Parent :: Model
	for _, name in { "killBonus", "cashBonus" } do
		local hook = Hooks[name]
		if hook then
			pcall(hook, player, character, Finishers.BONUS)
		end
	end
	-- the reward: health, and the magazines of the guns carried (a gun's own count resyncs when it comes back out)
	local own = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local healed = 0
	if own and own.Health > 0 then
		local before = own.Health
		own.Health = math.min(own.MaxHealth, own.Health + Finishers.REWARD_HEALTH)
		healed = math.floor(own.Health - before + 0.5)
	end
	local refilled = 0
	for _, holder in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		for _, tool in (if holder then holder:GetChildren() else {}) do
			local size = tool:GetAttribute("magazineSize")
			if tool:IsA("Tool") and typeof(size) == "number" and not tool:GetAttribute(MELEE_ATTRIBUTE)
				and not tool:GetAttribute("infiniteAmmo") and (tool:GetAttribute("_ammo") or 0) < size then
				tool:SetAttribute("_ammo", size)
				refilled += 1
			end
		end
	end
	ReplicatedStorage.Combat.Remotes.FinishFx:FireClient(player, "Reward", character, healed, refilled, kind)
end

-- Untouchable during a finisher or a chokehold (2026-12-03, developer: "Enemies can't hurt you when you are performing a
-- finish off mode"): the character's TakingDown attribute starts it, and while it is set an invisible ForceField (the
-- plots' shield) refuses every TakeDamage: shots, melee, splash, bleed, police.
local SHIELD = "FinisherShield"
local function takingDown(character: Model)
	character:SetAttribute("TakingDown", true)
	if character:FindFirstChild(SHIELD) then
		return
	end
	local field = Instance.new("ForceField")
	field.Name = SHIELD
	field.Visible = false
	field.Parent = character
	local watch: RBXScriptConnection
	watch = character:GetAttributeChangedSignal("TakingDown"):Connect(function()
		if character:GetAttribute("TakingDown") ~= true then
			watch:Disconnect()
			field:Destroy()
		end
	end)
end

-- The takedown (developer picker 2026-11-20, "Prompt + chokehold"): a CHOKE_SECONDS chokehold from behind, both locked
-- in place (the enemy stunned, both roots anchored, the player CHOKE_BEHIND studs behind it facing the same way), the
-- player's Choker clip and the enemy's Choked clip (Combat.Clips), then the kill. It finishes even if another enemy sees
-- it ("It still finishes").
local function chokehold(player: Player, humanoid: Humanoid, enemyRoot: BasePart, root: BasePart)
	local model = humanoid.Parent :: Model
	local character = root.Parent :: Model
	model:SetAttribute("TakenDown", true)
	enemyRoot:SetAttribute("StunnedUntil", math.max(enemyRoot:GetAttribute("StunnedUntil") or 0, os.clock() + Finishers.CHOKE_SECONDS + 0.3))
	-- both hands are on him: a gun or tool in hand goes away for the hold and comes back after (2026-12-02)
	local own = character:FindFirstChildOfClass("Humanoid")
	local previous = character:FindFirstChildOfClass("Tool")
	if own and previous then
		own:UnequipTools()
	end
	enemyRoot.Anchored = true
	root.Anchored = true
	character:PivotTo(enemyRoot.CFrame * CFrame.new(0, 0, Finishers.CHOKE_BEHIND))
	local tracks: { AnimationTrack } = {}
	for _, pair in { { humanoid, "Choked" }, { character:FindFirstChildOfClass("Humanoid"), "Choker" } } do
		local animator = pair[1] and (pair[1] :: Humanoid):FindFirstChildOfClass("Animator")
		local track = animator and Clips.track(animator, pair[2] :: string, {})
		if track then
			track.Looped = pair[2] == "Choked"
			track:Play(0.1)
			table.insert(tracks, track)
		end
	end
	task.delay(Finishers.CHOKE_SECONDS, function()
		for _, track in tracks do
			track:Stop(0.15)
		end
		if root.Parent then
			root.Anchored = false
		end
		if enemyRoot.Parent then
			enemyRoot.Anchored = false
			pcall(enemyRoot.SetNetworkOwner, enemyRoot, nil) -- back to the server (unanchoring sets it automatic)
		end
		model:SetAttribute("TakenDown", nil)
		if humanoid.Health > 0 then
			kill(player, humanoid, "Takedown")
		end
		if own and previous and previous.Parent and own.Health > 0 and character.Parent then
			own:EquipTool(previous)
		end
	end)
end

-- The melee weapon for the show: the one in hand, else the first in the backpack, else PROP_FALLBACK.
local function meleeTool(player: Player, character: Model): Tool?
	local held = character:FindFirstChildOfClass("Tool")
	if held and held:GetAttribute(MELEE_ATTRIBUTE) ~= nil then
		return held
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, tool in (if backpack then backpack:GetChildren() else {}) do
		if tool:IsA("Tool") and tool:GetAttribute(MELEE_ATTRIBUTE) ~= nil then
			return tool
		end
	end
	local weapons = ServerStorage:FindFirstChild("Weapons")
	local fallback = weapons and weapons:FindFirstChild(Finishers.PROP_FALLBACK)
	return if fallback and fallback:IsA("Tool") then fallback else nil
end

-- A copy of `tool`'s parts welded in the right hand exactly as the engine holds a tool (the RightGripAttachment and the
-- tool's Grip: 2026-12-02, developer: "welded where the weapon is perpendicular to the palm, just like other gears").
-- Never equipped: an equip would start the weapon's own shoulder camera, crosshair and first-person viewmodel.
local function holdCopy(tool: Tool, character: Model): Model?
	local hand = character:FindFirstChild("RightHand") :: BasePart?
	local grip = hand and hand:FindFirstChild("RightGripAttachment") :: Attachment?
	local copy = tool:Clone()
	local handle = copy:FindFirstChild("Handle") :: BasePart?
	if not (hand and grip and handle) then
		copy:Destroy()
		return nil
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.Massless = false, false, false, false, true
		end
	end
	local prop = Instance.new("Model")
	prop.Name = "FinisherWeapon"
	for _, child in copy:GetChildren() do
		child.Parent = prop
	end
	copy:Destroy()
	local weld = Instance.new("Weld")
	weld.Name = "FinisherGrip"
	weld.Part0, weld.Part1 = hand, handle
	weld.C0, weld.C1 = grip.CFrame, tool.Grip
	weld.Parent = handle
	prop.Parent = character
	return prop
end

-- The way to the player's mark: toward where he stands, else turned 90, -90 or 180 degrees, the first with nothing
-- solid within the gap (never into a wall).
local function clearDirection(enemyRoot: BasePart, root: BasePart, model: Model, character: Model, gap: number): Vector3
	local flat = root.Position - enemyRoot.Position
	flat = Vector3.new(flat.X, 0, flat.Z)
	local look = Vector3.new(enemyRoot.CFrame.LookVector.X, 0, enemyRoot.CFrame.LookVector.Z)
	local first = if flat.Magnitude > 0.05 then flat.Unit elseif look.Magnitude > 0.05 then look.Unit else Vector3.zAxis
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model, character }
	params.RespectCanCollide = true
	for _, turn in { 0, 90, -90, 180 } do
		local dir = CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(first)
		if not workspace:Raycast(enemyRoot.Position, dir * (gap + 1), params) then
			return dir
		end
	end
	return first
end

-- The finisher itself (see the top). False when a clip will not load (the caller then kills at once).
-- Waits (a moment at most) for a clip to load, so the server's timers start with it.
local function loaded(track: AnimationTrack)
	local t0 = os.clock()
	while track.Length <= 0 and os.clock() - t0 < 0.6 do
		task.wait()
	end
end

-- The weapon's own sounds for the move's "hit" and "swing" cues: its Hit... sound (the Knife has two) and its Swing, else
-- Shoot1 (the melee weapons' swing). "" for none.
local function weaponSounds(tool: Tool?): (string, string)
	local hit, swing = "", ""
	for _, d in (if tool then tool:GetDescendants() else {}) do
		if d:IsA("Sound") then
			if hit == "" and string.sub(d.Name, 1, 3) == "Hit" then
				hit = d.SoundId
			elseif d.Name == "Swing" or (d.Name == "Shoot1" and swing == "") then
				swing = d.SoundId
			end
		end
	end
	return hit, swing
end

-- Runs `move`'s clock on Heartbeat at the clips' speed: `onLaunch` on the launch frame, `onEnd` at the end of the
-- player's clip; both at once when `alive` turns false (the player dead or gone, the body gone).
local function timeline(move: any, alive: () -> boolean, onLaunch: () -> (), onEnd: () -> ())
	local t, launched = 0, false
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt: number)
		t += dt
		local frame = t * FinisherMoves.FPS
		local ok = alive()
		if not launched and (frame >= move.launch or not ok) then
			launched = true
			task.spawn(onLaunch)
		end
		if frame >= move.length or not ok then
			connection:Disconnect()
			task.spawn(onEnd)
		end
	end)
end

-- Calm civilians nearby film it (picker extra "Civilians film it"; Civilians.CivilianService.film).
local function filmed(at: Vector3, seconds: number)
	local folder = ServerScriptService:FindFirstChild("Civilians")
	local service = folder and folder:FindFirstChild("CivilianService")
	if service then
		local ok, CivilianService = pcall(require, service)
		if ok and type(CivilianService) == "table" and CivilianService.film then
			task.spawn(CivilianService.film, at, seconds)
		end
	end
end

-- The launch: the enemy goes limp in the pose its clip left it in, is pushed off (the move's push and spin, along
-- `away` from the player and the player's `right`) and dies (EnemyAI's death then finds it limp already and only times
-- the corpse).
local function launch(killIt: () -> (), humanoid: Humanoid, enemyRoot: BasePart, enemyTrack: AnimationTrack, move: any,
	away: Vector3, right: Vector3)
	local model = humanoid.Parent :: Model
	if enemyRoot.Parent then
		enemyRoot.Anchored = false
		RagdollController.ragdoll(model, { keepMomentum = true })
		local push: Vector3? = move.push
		local spin: Vector3? = move.spin
		if push or spin then
			local velocity = if push then away * push.X + Vector3.yAxis * push.Y + right * push.Z else Vector3.zero
			local turn = if spin then right * spin.X + Vector3.yAxis * spin.Y + away * spin.Z else Vector3.zero
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then
					part.AssemblyLinearVelocity = velocity
					part.AssemblyAngularVelocity = turn
				end
			end
		end
	end
	enemyTrack:Stop(0.1)
	model:SetAttribute("TakenDown", nil)
	if humanoid.Health > 0 then
		killIt()
	end
end

local function finisher(player: Player, humanoid: Humanoid, enemyRoot: BasePart, root: BasePart, own: Humanoid): boolean
	local model = humanoid.Parent :: Model
	local character = root.Parent :: Model
	local enemyAnimator = humanoid:FindFirstChildOfClass("Animator")
	local animator = own:FindFirstChildOfClass("Animator")
	if not (enemyAnimator and animator) then
		return false
	end
	local previous = character:FindFirstChildOfClass("Tool")
	local tool = meleeTool(player, character)
	local n = FinisherMoves.pick(if tool then tool.Name else nil, lastMove[player], random)
	local move = if n then FinisherMoves.MOVES[n] else nil
	local enemyTrack = if move then Clips.track(enemyAnimator, "Finished" .. n, {}) else nil
	local playerTrack = if move then Clips.track(animator, "Finish" .. n, {}) else nil
	if not (move and enemyTrack and playerTrack) then
		return false
	end
	lastMove[player] = n
	local seconds = FinisherMoves.duration(move)
	model:SetAttribute("TakenDown", true)
	takingDown(character)
	enemyRoot:SetAttribute("StunnedUntil", math.max(enemyRoot:GetAttribute("StunnedUntil") or 0, os.clock() + seconds + 0.5))

	-- the weapon: what was in hand goes away; a copy of the melee weapon goes in it (none for an unarmed move)
	own:UnequipTools()
	local armed = if move.unarmed then nil else tool
	local prop = if armed then holdCopy(armed, character) else nil
	-- the same weapon is not on the back at the same time (BackHolster's look-only copy of loadout slot 1)
	local backHidden: { [BasePart]: number } = {}
	local back = character:FindFirstChild("BackWeapon")
	if armed and back and back:GetAttribute("Tool") == armed.Name then
		for _, d in back:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				backHidden[d] = d.Transparency
				d.Transparency = 1
			end
		end
	end
	local hitSoundId, swingSoundId = weaponSounds(armed)

	-- both on their marks, facing each other, on the enemy's floor
	local dir = clearDirection(enemyRoot, root, model, character, move.gap)
	local floor = enemyRoot.Position.Y - enemyRoot.Size.Y / 2 - humanoid.HipHeight
	local enemyCFrame, playerCFrame = Finishers.stand(enemyRoot.Position, dir, move.gap, floor + own.HipHeight + root.Size.Y / 2)
	enemyRoot.Anchored = true
	root.Anchored = true
	enemyRoot.CFrame = enemyCFrame
	root.CFrame = playerCFrame

	-- the daze and anything else at the top priority (a stagger) give way to the move, or they would blend into it
	dazedTracks[humanoid] = nil
	for _, track in enemyAnimator:GetPlayingAnimationTracks() do
		if track.Priority == Enum.AnimationPriority.Action4 then
			track:Stop(0.12)
		end
	end
	enemyTrack.Looped, playerTrack.Looped = false, false
	loaded(playerTrack)
	loaded(enemyTrack)
	enemyTrack:Play(0.12)
	playerTrack:Play(0.12)
	local remotes = ReplicatedStorage.Combat.Remotes
	remotes.FinishFx:FireClient(player, "Begin", model, seconds + 0.2)
	remotes.FinishFx:FireAllClients("Move", model, player, n, hitSoundId, swingSoundId)
	filmed(enemyRoot.Position, seconds)

	timeline(move, function()
		return root.Parent ~= nil and own.Health > 0 and model.Parent ~= nil
	end, function()
		launch(function()
			Injuries.finish(humanoid, armed, player, "Finish")
			kill(player, humanoid, "Finish")
		end, humanoid, enemyRoot, enemyTrack, move, -dir, playerCFrame.RightVector)
	end, function()
		playerTrack:Stop(0.3)
		if prop then
			prop:Destroy()
		end
		for part, transparency in backHidden do
			if part.Parent then
				part.Transparency = transparency
			end
		end
		if root.Parent then
			root.Anchored = false
		end
		character:SetAttribute("TakingDown", nil)
		if previous and previous.Parent and own.Health > 0 and character.Parent then
			own:EquipTool(previous)
		end
	end)
	return true
end

-- Crawling and alive (downed by Enemy.Scripts.Downed, the crawl playing): the only bodies a stomp takes.
function Finishers.onGround(model: Instance): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and Downed.isCrawling(model)
end

local function stomp(player: Player, humanoid: Humanoid, model: Model, root: BasePart, own: Humanoid): boolean
	local character = root.Parent :: Model
	local animator = own:FindFirstChildOfClass("Animator")
	local key = FinisherMoves.pickGround(lastGround[player], random)
	local move = FinisherMoves.GROUND[key]
	local track = animator and Clips.track(animator, key, {})
	local body = (model:FindFirstChild("UpperTorso") or model.PrimaryPart) :: BasePart?
	if not (track and body) then
		return false
	end
	lastGround[player] = key
	model:SetAttribute("TakenDown", true)
	takingDown(character)
	Downed.hold(model) -- (it stays in its crawl pose, where it lies)
	local flat = Vector3.new(body.Position.X - root.Position.X, 0, body.Position.Z - root.Position.Z)
	local dir = if flat.Magnitude > 0.2 then flat.Unit else Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local at = Vector3.new(body.Position.X, root.Position.Y, body.Position.Z) - dir * move.gap
	root.Anchored = true
	root.CFrame = CFrame.lookAt(at, at + dir)
	track.Priority = Enum.AnimationPriority.Action4
	track.Looped = false
	loaded(track)
	track:Play(0.1)
	local remotes = ReplicatedStorage.Combat.Remotes
	-- (the shot lasts the clip: the seat's thumbs up and the landing's hold come after the kill)
	local shot = math.max(FinisherMoves.at(move, move.launch) + 0.7, FinisherMoves.duration(move))
	remotes.FinishFx:FireClient(player, "Begin", model, shot, key)
	remotes.FinishFx:FireAllClients("Move", model, player, key, "", "")
	filmed(body.Position, FinisherMoves.duration(move))
	timeline(move, function()
		return root.Parent ~= nil and own.Health > 0 and model.Parent ~= nil
	end, function()
		if humanoid.Health > 0 then
			Injuries.finish(humanoid, nil, player, "Stomp")
			kill(player, humanoid, "Stomp")
		end
	end, function()
		-- (the body held to the end of the move, not let go on the kill: it slid a stud while the player sat on it,
		-- 2026-12-09)
		local enemyRoot = model.PrimaryPart
		if enemyRoot then
			enemyRoot.Anchored = false
		end
		if root.Parent then
			root.Anchored = false
		end
		model:SetAttribute("TakenDown", nil)
		character:SetAttribute("TakingDown", nil)
	end)
	return true
end

-- ================================================================================================ crew finishers
-- A crew member finishes a hostile that is down and crawling (a ground move: the stomp and the five others) or dazed
-- (a standing move, paired with the victim's clip), 2026-12-09 afternoon, picker "Crew finishers": "A crew member walks
-- up to a downed or dazed gang member and plays one of our finisher moves on them (the same clips you use)".
-- Crew.CrewService brings it within NPC_RANGE and calls this. Everyone sees the move (FinishFx "Move" with the member's
-- model: its sounds and blows, Combat.FinisherMoves) and nearby civilians film it; no camera and no reward (those are a
-- player's). The kill is the member's (Blaster's Tagged and Eliminated: its crew XP). A gun is put away for the move
-- (an unarmed one); a melee weapon stays in hand and may get that weapon's own move.
Finishers.NPC_RANGE = 6
local npcLastMove: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local npcLastGround: { [Model]: string } = setmetatable({}, { __mode = "k" }) :: any

local function npcKill(attacker: Model, humanoid: Humanoid, kind: string)
	local events = ServerScriptService.Blaster.Events
	local amount = humanoid.Health
	humanoid:TakeDamage(amount)
	events.Tagged:Fire(attacker, humanoid, amount)
	events.Eliminated:Fire(attacker, humanoid, amount, kind)
end

-- What `ai` may finish: a living ENEMY_TAG body crawling or dazed, not already being finished.
function Finishers.npcCanFinish(model: Instance): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and model:GetAttribute("TakenDown") ~= true
		and CollectionService:HasTag(model, EnemyConstants.ENEMY_TAG)
		and (Finishers.onGround(model) or model:GetAttribute("Wounded") == true)
end

function Finishers.npcFinish(ai: any, humanoid: Humanoid): boolean
	local model = humanoid.Parent
	local character: Model = ai.character
	local root: BasePart = ai.rootPart
	local own: Humanoid = ai.humanoid
	local enemyRoot = model and model:IsA("Model") and model.PrimaryPart
	local animator = own:FindFirstChildOfClass("Animator")
	if not (model and enemyRoot and animator) or own.Health <= 0 or not Finishers.npcCanFinish(model)
		or (enemyRoot.Position - root.Position).Magnitude > Finishers.NPC_RANGE + 2
	then
		return false
	end
	model = model :: Model
	ai.finishTracks = ai.finishTracks or {}
	local remotes = ReplicatedStorage.Combat.Remotes
	local function free()
		if root.Parent then
			root.Anchored = false
		end
		if not ai.destroyed then
			ai:_releaseFacing()
			ai:setHolstered(false)
		end
	end
	ai:_stopMoving()

	if Finishers.onGround(model) then
		local key = FinisherMoves.pickGround(npcLastGround[character], random)
		local move = FinisherMoves.GROUND[key]
		local track = Clips.track(animator, key, ai.finishTracks)
		local body = (model:FindFirstChild("UpperTorso") or model.PrimaryPart) :: BasePart?
		if not (track and body) then
			return false
		end
		npcLastGround[character] = key
		local seconds = FinisherMoves.duration(move)
		model:SetAttribute("TakenDown", true)
		Downed.hold(model)
		ai.moveLockUntil = os.clock() + seconds + 0.2
		ai:setHolstered(true) -- (every ground move is unarmed)
		local flat = Vector3.new(body.Position.X - root.Position.X, 0, body.Position.Z - root.Position.Z)
		local dir = if flat.Magnitude > 0.2 then flat.Unit else Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
		local at = Vector3.new(body.Position.X, root.Position.Y, body.Position.Z) - dir * move.gap
		root.Anchored = true
		root.CFrame = CFrame.lookAt(at, at + dir)
		track.Priority = Enum.AnimationPriority.Action4
		track.Looped = false
		loaded(track)
		track:Play(0.1)
		remotes.FinishFx:FireAllClients("Move", model, character, key, "", "")
		filmed(body.Position, seconds)
		timeline(move, function()
			return root.Parent ~= nil and own.Health > 0 and model.Parent ~= nil
		end, function()
			if humanoid.Health > 0 then
				Injuries.finish(humanoid, nil, character, "Stomp")
				npcKill(character, humanoid, "Stomp")
			end
		end, function()
			local enemyRootNow = model.PrimaryPart
			if enemyRootNow then
				enemyRootNow.Anchored = false
			end
			model:SetAttribute("TakenDown", nil)
			free()
		end)
		return true
	end

	-- dazed: a standing move, both on their marks facing each other (as a player's finisher)
	local enemyAnimator = humanoid:FindFirstChildOfClass("Animator")
	local melee = ai.weapon and ai.weapon:GetAttribute(MELEE_ATTRIBUTE) ~= nil
	local n = FinisherMoves.pick(if melee then ai.weapon.Name else nil, npcLastMove[character], random)
	local move = if n then FinisherMoves.MOVES[n] else nil
	local enemyTrack = if move and enemyAnimator then Clips.track(enemyAnimator, "Finished" .. n, {}) else nil
	local ownTrack = if move then Clips.track(animator, "Finish" .. n, ai.finishTracks) else nil
	if not (move and enemyTrack and ownTrack) then
		return false
	end
	npcLastMove[character] = n
	local seconds = FinisherMoves.duration(move)
	model:SetAttribute("TakenDown", true)
	enemyRoot:SetAttribute("StunnedUntil", math.max(enemyRoot:GetAttribute("StunnedUntil") or 0, os.clock() + seconds + 0.5))
	ai.moveLockUntil = os.clock() + seconds + 0.2
	if move.unarmed then
		ai:setHolstered(true)
	end
	local hitSoundId, swingSoundId = weaponSounds(if move.unarmed then nil else ai.weapon)
	local dir = clearDirection(enemyRoot, root, model, character, move.gap)
	local floor = enemyRoot.Position.Y - enemyRoot.Size.Y / 2 - humanoid.HipHeight
	local enemyCFrame, ownCFrame = Finishers.stand(enemyRoot.Position, dir, move.gap, floor + own.HipHeight + root.Size.Y / 2)
	enemyRoot.Anchored = true
	root.Anchored = true
	enemyRoot.CFrame = enemyCFrame
	root.CFrame = ownCFrame
	dazedTracks[humanoid] = nil
	for _, t in (enemyAnimator :: Animator):GetPlayingAnimationTracks() do
		if t.Priority == Enum.AnimationPriority.Action4 then
			t:Stop(0.12)
		end
	end
	enemyTrack.Looped, ownTrack.Looped = false, false
	ownTrack.Priority = Enum.AnimationPriority.Action4
	loaded(ownTrack)
	loaded(enemyTrack)
	enemyTrack:Play(0.12)
	ownTrack:Play(0.12)
	remotes.FinishFx:FireAllClients("Move", model, character, n, hitSoundId, swingSoundId)
	filmed(enemyRoot.Position, seconds)
	timeline(move, function()
		return root.Parent ~= nil and own.Health > 0 and model.Parent ~= nil
	end, function()
		launch(function()
			Injuries.finish(humanoid, if move.unarmed then nil else ai.weapon, character, "Finish")
			npcKill(character, humanoid, "Finish")
		end, humanoid, enemyRoot, enemyTrack, move, -dir, ownCFrame.RightVector)
	end, function()
		ownTrack:Stop(0.3)
		free()
	end)
	return true
end

-- E from CombatActions: kind "Finish", "Takedown" or "Stomp" on `model`. Checked here; true when it killed.
function Finishers.request(player: Player, model: unknown, kind: unknown): boolean
	local now = os.clock()
	if now - (lastRequest[player] or -math.huge) < Finishers.REQUEST_GAP then
		return false
	end
	lastRequest[player] = now
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return false
	end
	local civilian = CollectionService:HasTag(model, "Civilian")
	if not CollectionService:HasTag(model, EnemyConstants.ENEMY_TAG) and not (civilian and kind == "Stomp") then
		return false
	end
	if model:GetAttribute("Faction") == "Crew" then
		return false -- a player's crew (2026-12-06, Crew.CrewService)
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local enemyRoot = model.PrimaryPart
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local own = character and character:FindFirstChildOfClass("Humanoid")
	if not (humanoid and enemyRoot and root and own) or humanoid.Health <= 0 or own.Health <= 0 then
		return false
	end
	if model:GetAttribute("TakenDown") == true or character:GetAttribute("TakingDown") == true then
		return false -- one at a time
	end
	if kind == "Stomp" then
		if not Finishers.onGround(model) or (enemyRoot.Position - root.Position).Magnitude > Finishers.FINISH_RANGE then
			return false
		end
		return stomp(player, humanoid, model, root, own)
	elseif kind == "Finish" then
		if model:GetAttribute("Wounded") ~= true or (enemyRoot.Position - root.Position).Magnitude > Finishers.FINISH_RANGE then
			return false
		end
	elseif kind == "Takedown" then
		local Stealth = require(ServerScriptService.Movement.Scripts.Stealth) :: any
		local ai = aiFor(humanoid)
		if not (Stealth.isCrouched(player) and Finishers.unaware(ai, model) and Finishers.isBehind(enemyRoot.CFrame, root.Position, Finishers.TAKEDOWN_RANGE)) then
			return false
		end
	else
		return false
	end
	if kind == "Takedown" then
		takingDown(character :: Model)
		task.delay(Finishers.CHOKE_SECONDS, function()
			(character :: Model):SetAttribute("TakingDown", nil)
		end)
		chokehold(player, humanoid, enemyRoot, root)
		return true
	end
	if finisher(player, humanoid, enemyRoot, root, own) then
		return true
	end
	kill(player, humanoid, kind :: string)
	return true
end

local started = false
function Finishers.start()
	if started then
		return
	end
	started = true
	Downed.listen()
	ServerScriptService.Blaster.Events.Tagged.Event:Connect(onTagged)
	ReplicatedStorage.Combat.Remotes.Finish.OnServerEvent:Connect(function(player: Player, model: unknown, kind: unknown)
		Finishers.request(player, model, kind)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
		lastMove[player] = nil
		lastGround[player] = nil
	end)
end

return Finishers

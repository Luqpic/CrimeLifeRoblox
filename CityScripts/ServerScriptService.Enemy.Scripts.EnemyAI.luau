-- AI enemy state machine: Patrol -> Chase -> Attack -> Search -> Patrol, plus Dead.
--
-- The enemy does not implement shooting. It calls the same server-side resolver the player's Shoot
-- RemoteEvent calls (ServerScriptService.Blaster.Scripts.ShotResolver), passing its real muzzle
-- position and aim, so range, spread, damage, headshots, occlusion and replication are the player's
-- code paths verbatim. Its engagement range is derived from the equipped weapon's own `range`
-- attribute for the same reason -- there is no NPC-only range number to drift out of sync.
--
-- Scheduling: every enemy "thinks" on Constants.THINK_INTERVAL, not per frame, and enemies are given
-- random phase offsets so their ticks spread across the interval instead of landing on one frame.
-- Between thinks the engine moves them via Humanoid:MoveTo, which costs us nothing per frame.
--
-- Readable gunfights (combat balance, 2026-11-20): a gun fires in bursts, only while holding one of its target's
-- shooter tokens, after a wind-up with a red aim line, through an aim cone that tightens with continuous sight
-- (Enemy.Scripts.NpcFire, numbers in ReplicatedStorage.Enemy.Combat). Melee weapons swing as before.
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local AnimationPriorities = require(ReplicatedStorage.Modules.AnimationPriorities)
local BlasterConstants = require(ReplicatedStorage.Blaster.Constants)
local CharacterAnimationController = require(ReplicatedStorage.Blaster.Scripts.CharacterAnimationController)
local Combat = require(ReplicatedStorage.Enemy.Combat)
local Constants = require(ReplicatedStorage.Enemy.Constants)
local Rivals = require(ReplicatedStorage.Crew.Rivals)
local NpcFire = require(ServerScriptService.Enemy.Scripts.NpcFire)
local DeathGrunt = require(ServerScriptService.Enemy.Scripts.DeathGrunt)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController)
local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver)
local castRays = require(ReplicatedStorage.Blaster.Utility.castRays)
local findOwningHumanoid = require(ReplicatedStorage.Blaster.Utility.findOwningHumanoid)
local locomotionAnimations = require(ReplicatedStorage.Movement.Scripts.locomotionAnimations)
local templateConfig = require(ReplicatedStorage.Enemy.templateConfig)
local Stealth = require(ServerScriptService.Movement.Scripts.Stealth)
local Tactics = require(ServerScriptService.Enemy.Scripts.Tactics)
local EnemyMoves = require(ServerScriptService.Enemy.Scripts.EnemyMoves)
local PoliceBrain = require(ServerScriptService.Wanted.PoliceBrain)
local Callouts = require(ServerScriptService.Enemy.Scripts.Callouts)
local Throwables = require(ServerScriptService.Enemy.Scripts.Throwables)
local Arrests = require(ServerScriptService.Wanted.Arrests)
local Clips = require(ReplicatedStorage.Combat.Clips)
local HeldProps = require(ReplicatedStorage.HeldProps)
local FarSleep = require(ServerScriptService.Enemy.Scripts.FarSleep)

local taggedEvent = ServerScriptService.Blaster.Events.Tagged

-- The player's Animate2 plays the walk clip at speed / 14.5 (WALK_SPEED_SCALE) and the run clip at 1.3
-- (RUN_ANIM_SPEED); NPCs play the same clips the same way (_updateLocomotionAnimation).
local WALK_CLIP_SPEED = 14.5
local RUN_CLIP_RATE = 1.3

local STATE = {
	Patrol = "Patrol",
	Chase = "Chase",
	Attack = "Attack",
	Search = "Search",
	Dead = "Dead",
}

local EnemyAI = {}
EnemyAI.__index = EnemyAI
EnemyAI.State = STATE
local SPACE = 2.2 -- studs: closer than this to another enemy on patrol, it steps aside (think)
-- Gunmen strafe while they hold their ground (2026-12-09 afternoon, picker "Strafe and dodge"): a step of STRAFE_STEP
-- studs every STRAFE_EVERY_MIN to MAX s, run (not walked) STRAFE_RUN_CHANCE of the time.
local STRAFE_EVERY_MIN, STRAFE_EVERY_MAX, STRAFE_STEP, STRAFE_RUN_CHANCE = 0.9, 1.8, 4.5, 0.3
-- Fighters keep apart too (2026-12-09 afternoon, picker "Spread out, no stacking"): in a fight, one within FIGHT_SPACE
-- studs of another (flat, |dy| < 3, checked every FIGHT_SPACE_CHECK s) steps FIGHT_SPACE_STEP studs away for
-- FIGHT_SPACE_HOLD s, still shooting.
local FIGHT_SPACE, FIGHT_SPACE_CHECK, FIGHT_SPACE_STEP, FIGHT_SPACE_HOLD = 3, 0.3, 3.5, 0.35

-- Every live enemy, plus a humanoid -> enemy lookup so the single shared Tagged connection below can
-- find who was shot in O(1) instead of scanning.
local activeEnemies: { [any]: boolean } = {}
local enemiesByHumanoid: { [Humanoid]: any } = {}
local schedulerConnection: RBXScriptConnection? = nil
EnemyAI._activeEnemies = activeEnemies -- read by getLive; exposed for EnemyTargetFilter_Test only

-- ============================================================================
-- HELPERS
-- ============================================================================

local function getAimPosition(humanoid: Humanoid): Vector3?
	local rootPart = humanoid.RootPart
	return rootPart and rootPart.Position or nil
end

-- A target is a Player or, for faction fights (2026-11-20), a hostile NPC's character Model.
-- An NPC out of the fight (2026-12-09 afternoon): down and crawling (Enemy.Scripts.Downed), dazed (Finishers' Wounded)
-- or being finished (TakenDown). Fighters leave it alone, as if dead: the crew walk up and finish it (Crew.CrewService),
-- a player can too. Players' characters never carry these.
local function outOfFight(model: Instance?): boolean
	return model ~= nil and model:IsA("Model") and (model:GetAttribute("Downed") == true
		or model:GetAttribute("Wounded") == true or model:GetAttribute("TakenDown") == true
		or model:GetAttribute("Fleeing") == true) -- (disarmed and running, Enemy.Scripts.Injuries)
end
EnemyAI.outOfFight = outOfFight

local function characterOf(target: any): Model?
	if typeof(target) == "Instance" and target:IsA("Model") then
		return target
	end
	return target and target.Character
end

-- ============================================================================
-- CONSTRUCTION
-- ============================================================================

-- `character` must already be parented to Workspace, tagged Constants.ENEMY_TAG, and holding
-- `weapon` (the Tool that came with its rig template). The spawner does all of that.
--
-- `config` carries this enemy TYPE's tunables, read off its rig template's attributes. Omit it and
-- the shared defaults are used, which is what a template with no attributes resolves to anyway.
function EnemyAI.new(
	character: Model,
	weapon: Tool,
	spawnPosition: Vector3,
	onDied: ((any) -> ())?,
	config: templateConfig.EnemyConfig?
)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	assert(humanoid, `{character:GetFullName()} has no Humanoid`)
	assert(humanoid.RootPart, `{character:GetFullName()} has no RootPart`)

	local self = setmetatable({
		character = character,
		humanoid = humanoid,
		rootPart = humanoid.RootPart,
		weapon = weapon,
		spawnPosition = spawnPosition,
		onDied = onDied,
		-- Reading the character itself works because the spawner clones the template, so the clone
		-- carries the same attributes the designer set on the template.
		config = config or templateConfig.read(character),

		state = STATE.Patrol,
		target = nil :: Player?,
		-- When the current target was acquired, for AimConfig's reaction-lag term.
		targetAcquiredTime = 0,
		lastKnownPosition = nil :: Vector3?,

		-- Path state. A path is reused until it goes stale or its destination moves far enough.
		waypoints = nil :: { PathWaypoint }?,
		waypointIndex = 1,
		pathDestination = nil :: Vector3?,
		pathComputedAt = 0,

		patrolDwellUntil = 0,
		searchUntil = 0,
		-- One-shot guard for the Search-state look-around. Reset on every fresh entry into Search,
		-- see _setState.
		hasLookedAround = false,
		-- The spot a search is sweeping toward (2026-11-20), nil until the last known position is reached.
		searchPoint = nil :: Vector3?,
		fireGeneration = 0,
		-- Used to average travel speed across think ticks for locomotion animation selection.
		lastSpeedPosition = nil :: Vector3?,
		lastSpeedSampleTime = nil :: number?,
		-- Real time of the last shot that actually left the barrel, so the weapon's own rate of fire
		-- gates the AI the same way it gates a player between clicks.
		lastShotTime = 0,
		-- Accumulated recoil, in radians, folded into the aim origin of every shot. See _decayRecoil.
		recoilOffset = Vector2.new(0, 0),
		lastRecoilTime = nil :: number?,
		thinking = false,
		destroyed = false,
		nextThinkTime = 0,
		-- True on the previous think while StunnedUntil (see ShotResolver) was in the future.
		-- Lets the stun handling in `think` tell "just became stunned" / "still stunned" /
		-- "just recovered" apart with one flag instead of three separate checks.
		wasStunned = false,
		-- Readable gunfights (2026-11-20). sightSince: when continuous sight of the target began (the focus ramp);
		-- lastSightAt: the last think with sight (a fresh wind-up after Combat.REACQUIRE_AFTER without); windupDone:
		-- this engagement's wind-up is behind it; pauseUntil: the pause after a burst; shotAfter: a flinch's delay of
		-- the next shot; flinchedAt: the last flinch; bursting: a burst thread runs; hideTell: takes the aim line down.
		sightSince = nil :: number?,
		lastSightAt = nil :: number?,
		windupDone = false,
		pauseUntil = 0,
		shotAfter = 0,
		flinchedAt = -math.huge,
		bursting = false,
		hideTell = nil :: (() -> ())?,
		-- Smarter enemies (combat depth, 2026-11-20): coverPoint / coverUntil: the spot taken after a burst and until
		-- when; attackSince: when this Attack began (an earlier attacker on the same target holds its line, later ones
		-- flank); flankDegrees: this Attack's flank angle; tactic: the published Tactic attribute.
		coverPoint = nil :: Vector3?,
		coverUntil = 0,
		attackSince = 0,
		flankDegrees = nil :: number?,
		-- this enemy's chase lane (studs to the side of its line to the target, + right / - left; see _laneGoal)
		lane = (if math.random() < 0.5 then -1 else 1) * (Constants.LANE_MIN + math.random() * (Constants.LANE_MAX - Constants.LANE_MIN)),
		tactic = nil :: string?,

		connections = {},
	}, EnemyAI)

	character:SetAttribute("AIState", self.state)
	self:_setupAnimations()

	-- Smooth facing (2026-11-20, developer: enemies "jitter and lag a lot while running and chasing"; measured: moving
	-- shooters snapped their facing 12 to 55 degrees a frame, AutoRotate turning them toward the walk and _faceTowards
	-- snapping them back to the target 4 times a second). In Attack this AlignOrientation turns the body toward the
	-- target over a few frames, with AutoRotate off; elsewhere AutoRotate faces the walk as before.
	local facingAttachment = Instance.new("Attachment")
	facingAttachment.Name = "FacingAttachment"
	facingAttachment.Parent = self.rootPart
	local facing = Instance.new("AlignOrientation")
	facing.Name = "Facing"
	facing.Mode = Enum.OrientationAlignmentMode.OneAttachment
	facing.Attachment0 = facingAttachment
	facing.Responsiveness = 30
	facing.MaxTorque = math.huge
	facing.Enabled = false
	facing.Parent = self.rootPart
	self.facing = facing

	table.insert(self.connections, humanoid.Died:Connect(function()
		self:_enterDead()
	end))
	-- Fluid movement (2026-11-20, developer: police "freeze as if they have high ping"; measured: chasing Thugs
	-- spent 13 to 35 % of frames nearly still): the next waypoint goes out the moment one is reached, not at the
	-- next think, 0.25 s later (a 4-stud waypoint takes a runner 0.2 s).
	table.insert(self.connections, humanoid.MoveToFinished:Connect(function()
		self:_nextWaypoint()
	end))

	activeEnemies[self] = true
	enemiesByHumanoid[humanoid] = self

	-- Stagger the first think randomly inside the interval so a batch of enemies spawned on the same
	-- frame does not think on the same frame forever after.
	self.nextThinkTime = os.clock() + math.random() * Constants.THINK_INTERVAL

	EnemyAI._ensureScheduler()
	return self
end

-- An Animation for a clip id given as digits or as a full content id.
local function animationFor(id: string): Animation
	local animation = Instance.new("Animation")
	animation.AnimationId = if string.match(id, "^%d+$") then "rbxassetid://" .. id else id
	return animation
end

function EnemyAI:_setupAnimations()
	-- Shoot/reload come from the Tool's own Animations folder through the shared controller -- the
	-- same third-person animations a player's character plays, on the shared priority scheme.
	local ok, controller = pcall(function()
		local animationController = CharacterAnimationController.new(self.weapon)
		animationController:enable()
		return animationController
	end)
	self.animationController = if ok then controller else nil
	if not ok then
		warn(`EnemyAI: could not load weapon animations for {self.character:GetFullName()}: {controller}`)
	end

	-- Locomotion. Driven here because the runtime-built rig's own `Animate` LocalScript is stripped
	-- by the spawner, but the animations come from the player's movement animations -- the same
	-- Animation instances Animate2 plays -- so an enemy and a player walking look identical and
	-- there is no second id list to drift.
	local animator = self.humanoid:FindFirstChildOfClass("Animator")
		or Instance.new("Animator", self.humanoid)

	--
	-- A template's own clips (2026-12-08, police sets; extended by attribute): AnimIdle, AnimWalk and AnimRun (an id) play
	-- in place of the player's, AnimHit (ids, comma separated) on a flinch (_flinch), and Holster puts the gun away on
	-- patrol (setHolstered). No death clip: see _enterDead. The crew's own idles come as AnimIdle too.
	self.locomotionTracks, self.calmTracks, self.drawTracks = EnemyAI.loadClips(self.character, animator, self.weapon)
	self.currentLocomotionSet = nil :: string?
	self.currentLocomotionTrack = nil :: AnimationTrack?

	-- Jumps (2026-12-11, developer: "I didn't see Ryder's running and jumping animation"; picker "Jump + fall for all
	-- crew"): AnimJump (the take-off, a one-shot) and AnimFall (in the air, a loop), ids by attribute like the others
	-- (the crew's: Crew.Config.JUMP). In the air the walk or run is off, back on landing. A step off a kerb (a Freefall
	-- shorter than FALL_AFTER s) keeps the walk. Neither set: the hop shows the pose it was in, as before.
	local jumpId, fallId = self.character:GetAttribute("AnimJump"), self.character:GetAttribute("AnimFall")
	if type(jumpId) == "string" and jumpId ~= "" and type(fallId) == "string" and fallId ~= "" then
		local jump = animator:LoadAnimation(animationFor(jumpId))
		jump.Priority, jump.Looped = AnimationPriorities.Locomotion, false
		local fall = animator:LoadAnimation(animationFor(fallId))
		fall.Priority, fall.Looped = AnimationPriorities.Locomotion, true
		self.airTracks = { jump = jump, fall = fall }
		self.humanoid.StateChanged:Connect(function(_, state)
			self:_airState(state)
		end)
	end

	self.hitTracks = {}
	local hits = self.character:GetAttribute("AnimHit")
	if type(hits) == "string" then
		for id in string.gmatch(hits, "%d+") do
			local track = animator:LoadAnimation(animationFor(id))
			track.Priority = Enum.AnimationPriority.Action2 -- over the weapon's Hold (Action): a torso-only clip, the arms ride it
			track.Looped = false
			table.insert(self.hitTracks, track)
		end
	end
	self.holsters = self.character:GetAttribute("Holster") == true
	if self.holsters then
		-- (2026-12-19) on patrol from the start: the gun is away before anyone sees it, no put-away played (a far officer
		-- sleeps until a player comes near: it used to wake with the gun out and only then put it away)
		EnemyAI.holsterGun(self, true, true)
	end
end

-- The clips a character names by attribute (2026-12-08 police sets; 2026-12-19 calm and draw, developer: "create
-- animation for a police set, also include an animation for them where they walk without a gun (when in passive mode)
-- and only draw out their guns when they need to (same for security)"). Shared by EnemyAI and GuardPost.
--   locomotion  AnimIdle / AnimWalk / AnimRun (else the player's clips): the gun out
--   calm        AnimIdleCalm / AnimWalkCalm: the idle and walk while the gun is away (setHolstered; a run keeps AnimRun)
--   draw        AnimDraw / AnimHolster: once, over the weapon's Hold, as the gun comes out or goes away; without them
--               the player's own draw and put-away for the weapon's Category (Blaster.CategoryClips: a pistol from the
--               hip, a long gun from the back), with their grab and let-go moments (draw.grab, draw.stow, s)
local CategoryClips = require(ReplicatedStorage.Blaster.CategoryClips)
function EnemyAI.loadClips(character: Model, animator: Animator, weapon: Instance?)
	local locomotion, calm, draw = {}, {}, {}
	-- (an NPC's copy of a gun carries no Category: the shop's copy in ServerStorage.Weapons says it)
	local shop = weapon and game:GetService("ServerStorage"):FindFirstChild("Weapons")
	local shopCopy = shop and weapon and shop:FindFirstChild(weapon.Name)
	local category = weapon and (weapon:GetAttribute("Category") or (shopCopy and shopCopy:GetAttribute("Category")))
	local row = category and CategoryClips[category]
	if row then
		local hip = category == "Pistol"
		for key, field in { draw = if hip then "EquipHip" else "EquipBack", holster = if hip then "HolsterHip" else "HolsterBack" } do
			if row[field] then
				local track = animator:LoadAnimation(animationFor(row[field]))
				track.Priority = Enum.AnimationPriority.Action2
				track.Looped = false
				draw[key] = track
			end
		end
		draw.grab = if hip then row.HipGrab else row.BackDrawn
		draw.stow = if hip then row.HipStow else row.BackStow
	end
	for _, setName in { "idle", "walk", "run" } do
		local own = character:GetAttribute("Anim" .. string.upper(string.sub(setName, 1, 1)) .. string.sub(setName, 2))
		local animation = if type(own) == "string" and own ~= "" then animationFor(own) else locomotionAnimations.get(setName)
		if animation then
			local track = animator:LoadAnimation(animation)
			track.Priority = AnimationPriorities.Locomotion
			track.Looped = true
			locomotion[setName] = track
		end
	end
	for setName, attribute in { idle = "AnimIdleCalm", walk = "AnimWalkCalm" } do
		local id = character:GetAttribute(attribute)
		if type(id) == "string" and id ~= "" then
			local track = animator:LoadAnimation(animationFor(id))
			track.Priority = AnimationPriorities.Locomotion
			track.Looped = true
			calm[setName] = track
		end
	end
	for key, attribute in { draw = "AnimDraw", holster = "AnimHolster" } do
		local id = character:GetAttribute(attribute)
		if type(id) == "string" and id ~= "" then
			local track = animator:LoadAnimation(animationFor(id))
			track.Priority = Enum.AnimationPriority.Action2 -- (over the weapon's Hold, Action)
			track.Looped = false
			draw[key] = track
		end
	end
	return locomotion, calm, draw
end

-- The gun away (on) or out (2026-12-08; was the crew's relax, CrewService): the weapon's Hold clip fades so the idle and
-- walk show the arms, and the weapon's parts hide (their own transparency kept in HolsterShown). Safe every think.
-- `state` is an EnemyAI or a GuardPost's locomotion table: weapon, animationController, drawTracks, holstered. With a
-- draw clip the gun shows at once (it rides the hand up); with a holster clip it hides HOLSTER_HIDE_AT s in, as the hand
-- reaches the hip. True when it changed.
local HOLSTER_HIDE_AT = 0.32 -- (a template's own AnimHolster; a category's put-away says its own: draw.stow)
function EnemyAI.holsterGun(state: any, on: boolean, quiet: boolean?): boolean
	if (state.holstered == true) == on or not state.weapon then
		return false
	end
	state.holstered = on
	local controller = state.animationController
	local hold = controller and controller.animationTracks and controller.animationTracks.Idle
	if hold then
		hold:AdjustWeight(if on then 0.001 else 1, if on then 0.3 else 0.12)
	end
	local clips = if quiet then nil else state.drawTracks
	local clip = clips and clips[if on then "holster" else "draw"]
	local other = clips and clips[if on then "draw" else "holster"]
	if other and other.IsPlaying then
		other:Stop(0.1)
	end
	if clip then
		clip:Play(0.1)
	end
	local weapon = state.weapon
	local function show(visible: boolean)
		for _, part in weapon:GetDescendants() do
			if part:IsA("BasePart") or part:IsA("Decal") or part:IsA("Texture") then
				if not visible then
					if part:GetAttribute("HolsterShown") == nil then
						part:SetAttribute("HolsterShown", part.Transparency)
					end
					part.Transparency = 1
				else
					local shown = part:GetAttribute("HolsterShown")
					if shown ~= nil then
						part.Transparency = shown
						part:SetAttribute("HolsterShown", nil)
					end
				end
			end
		end
	end
	local at = clips and (if on then clips.stow else clips.grab)
	if clip and on then
		-- in the hand until the hand lets go of it at the holster
		task.delay(at or HOLSTER_HIDE_AT, function()
			if state.holstered and weapon.Parent then
				show(false)
			end
		end)
	elseif clip and at then
		-- still away until the hand takes it
		task.delay(at, function()
			if not state.holstered and weapon.Parent then
				show(true)
			end
		end)
	else
		show(not on)
	end
	return true
end

function EnemyAI:setHolstered(on: boolean)
	if EnemyAI.holsterGun(self, on) and not on then
		self:_dropEmote() -- (no notepad or flashlight with the gun out)
	end
end

-- ============================================================================
-- MOVEMENT
-- ============================================================================

function EnemyAI:_clearPath()
	self.waypoints = nil
	self.pathDestination = nil
	self.waypointIndex = 1
end

-- Computes a path only when the current one is stale or its destination has moved far enough. This
-- is the expensive call in the whole system, so it is deliberately rate limited rather than run per
-- think, let alone per frame.
function EnemyAI:_needsNewPath(destination: Vector3, now: number): boolean
	if not self.waypoints or not self.pathDestination then
		return true
	end
	if now - self.pathComputedAt < Constants.PATH_REPLAN_INTERVAL then
		return false
	end
	return (destination - self.pathDestination).Magnitude > Constants.PATH_REPLAN_DISTANCE
end

function EnemyAI:_computePath(destination: Vector3, now: number): boolean
	-- AgentRadius 1.5 (was 2, 2026-11-20): at 2 the navmesh had no way into SlowFoods (NoPath to every point inside),
	-- so police never followed a robber in; 1.75 and below get in, and an R15 body is about 2 studs wide.
	local path = PathfindingService:CreatePath({
		AgentRadius = 1.5,
		AgentHeight = 5,
		AgentCanJump = true,
		-- An AI's own costs (2026-11-20 night: patrol police walk round the open platforms, Wanted.PolicePatrols).
		Costs = self.config.pathCosts,
	})

	local ok = pcall(function()
		path:ComputeAsync(self.rootPart.Position, destination)
	end)

	if not ok or path.Status ~= Enum.PathStatus.Success then
		self:_clearPath()
		return false
	end

	self.waypoints = path:GetWaypoints()
	self.waypointIndex = 1
	self.pathDestination = destination
	self.pathComputedAt = now
	return true
end

-- Gang areas (2026-11-20 night, developer: "Ensure the criminals never leave their designated area (but can still
-- attack from a distance)"; picker "Their 70-stud wander circle"): an enemy whose config has leashRadius (EnemySpawner
-- sets it for the gangs) never walks further than that from its spawn point; a goal beyond it moves onto the edge,
-- from where it still fires at a target in range.
-- A gang on a turf (config.leashBox, 2026-12-08 evening) keeps to its turf's box the same way: a goal outside moves onto
-- the box's edge.
function EnemyAI:_leashed(point: Vector3): Vector3
	local radius = self.config.leashRadius
	if not radius then
		return point
	end
	-- (2026-11-30, picker "Chase while they see you") a melee member that saw its target lately chases further out
	local slack = if self.leashSlackUntil and os.clock() < self.leashSlackUntil then (self.leashSlack or Tactics.MELEE_CHASE_SLACK) else 0
	radius += slack
	local box = self.config.leashBox
	if box then
		local p = box.cframe:PointToObjectSpace(point)
		local hx, hz = box.half.X + slack, box.half.Z + slack
		if math.abs(p.X) <= hx and math.abs(p.Z) <= hz then
			return point
		end
		local edge = box.cframe:PointToWorldSpace(Vector3.new(math.clamp(p.X, -hx, hx), p.Y, math.clamp(p.Z, -hz, hz)))
		return Vector3.new(edge.X, point.Y, edge.Z)
	end
	local home = self.spawnPosition
	local flat = Vector3.new(point.X - home.X, 0, point.Z - home.Z)
	if flat.Magnitude <= radius then
		return point
	end
	local edge = home + flat.Unit * radius
	return Vector3.new(edge.X, point.Y, edge.Z)
end

-- Melee gang members leave their area to attack (developer, 2026-11-30; picker "Chase while they see you"): each think
-- that sees the target stretches a melee member's leash by Tactics.MELEE_CHASE_SLACK for Tactics.MELEE_CHASE_MEMORY
-- seconds, unless the target is further out than that; then the leash is back at once and it walks home. A gun member
-- keeps its circle and shoots from the edge. Since 2026-12-09 afternoon (picker "Gangs leave turf in a fight") a gun member
-- goes out too, Tactics.GUN_CHASE_SLACK studs.
function EnemyAI:_extendLeash(targetPosition: Vector3)
	local radius = self.config.leashRadius
	if not radius then
		return
	end
	-- a crew member kept tight to its owner (2026-12-17 night, Crew.CrewService: the bodyguard, an outnumbered crew) never
	-- chases out past it
	if self.tightLeash then
		self.leashSlackUntil = nil
		return
	end
	local slack = if self:_isMelee() then Tactics.MELEE_CHASE_SLACK else Tactics.GUN_CHASE_SLACK
	self.leashSlack = slack
	self.leashSlackUntil = if Tactics.mayChaseOut(self.spawnPosition, targetPosition, radius, slack)
		then os.clock() + Tactics.MELEE_CHASE_MEMORY
		else nil
end

function EnemyAI:_followPath(destination: Vector3, speed: number, now: number)
	destination = self:_leashed(destination)
	self.humanoid.WalkSpeed = speed

	if self:_needsNewPath(destination, now) then
		if not self.waypoints then
			self.humanoid:MoveTo(destination) -- under way at once: a first path takes a moment to compute
		end
		self:_computePath(destination, now)
	end

	local waypoints = self.waypoints
	if not waypoints then
		-- No route available: walk straight at the destination so the enemy still behaves rather than
		-- standing still. Pathfinding will be retried on the next replan.
		self.humanoid:MoveTo(destination)
		return
	end

	local waypoint = self:_currentWaypoint()
	if not waypoint then
		self:_clearPath()
		self.humanoid:MoveTo(destination)
		return
	end

	if waypoint.Action == Enum.PathWaypointAction.Jump then
		self.jumpAt = waypoint.Position -- EnemyMoves.checkJump: climb, vault or jump there
	end
	self.humanoid:MoveTo(waypoint.Position)
end

-- The first waypoint of the current path not yet reached (more than 4 studs away, flat), stepping past the rest.
function EnemyAI:_currentWaypoint(): PathWaypoint?
	local waypoints = self.waypoints
	if not waypoints then
		return nil
	end
	while self.waypointIndex <= #waypoints do
		local offset = waypoints[self.waypointIndex].Position - self.rootPart.Position
		if Vector3.new(offset.X, 0, offset.Z).Magnitude > 4 then
			break
		end
		self.waypointIndex += 1
	end
	return waypoints[self.waypointIndex]
end

-- MoveToFinished: on to the next waypoint of the path being followed (none while stopped, stunned or dead).
function EnemyAI:_nextWaypoint()
	if self.destroyed or self.state == STATE.Dead or self.humanoid.WalkSpeed <= 0 then
		return
	end
	local waypoint = self:_currentWaypoint()
	if waypoint then
		if waypoint.Action == Enum.PathWaypointAction.Jump then
			self.jumpAt = waypoint.Position -- EnemyMoves.checkJump: climb, vault or jump there
		end
		self.humanoid:MoveTo(waypoint.Position)
	end
end

function EnemyAI:_stopMoving()
	self.humanoid:MoveTo(self.rootPart.Position)
	self:_clearPath()
end

-- Turn to face a position, yaw only, so an attacking enemy looks at its target while standing still
-- (Humanoid.AutoRotate only turns us while we are walking somewhere).
function EnemyAI:_faceTowards(position: Vector3)
	local from = self.rootPart.Position
	local flat = Vector3.new(position.X - from.X, 0, position.Z - from.Z)
	if flat.Magnitude < 0.1 or not self.facing then
		return
	end
	-- Smoothly (the Facing AlignOrientation, see new), also while it moves; the root is no longer snapped.
	self.facing.CFrame = CFrame.lookAt(Vector3.zero, flat)
	if not self.facing.Enabled then
		self.facing.Enabled = true
		self.humanoid.AutoRotate = false
	end
end

-- Back to turning with the walk: leaving Attack, stunned, dead (an enabled Facing would hold a ragdoll upright).
function EnemyAI:_releaseFacing()
	if self.facing and self.facing.Enabled then
		self.facing.Enabled = false
		self.humanoid.AutoRotate = true
	end
end

-- In the air or down again (the jump clips, see new).
local FALL_AFTER = 0.2
function EnemyAI:_airState(state: Enum.HumanoidStateType)
	local air = self.airTracks
	if not air or self.destroyed then
		return
	end
	local function lift()
		if self.airborne then
			return
		end
		self.airborne = true
		local loco = self.currentLocomotionTrack
		if loco then
			loco:Stop(0.1)
		end
		self.currentLocomotionSet = nil
		self.currentLocomotionTrack = nil
	end
	if state == Enum.HumanoidStateType.Jumping then
		lift()
		air.fall:Stop(0.1)
		air.jump:Play(0.05)
	elseif state == Enum.HumanoidStateType.Freefall then
		if self.airborne then
			air.fall:Play(0.25) -- (from the take-off)
			return
		end
		task.delay(FALL_AFTER, function()
			if not self.destroyed and not self.airborne and self.humanoid:GetState() == Enum.HumanoidStateType.Freefall then
				lift()
				air.fall:Play(0.15)
			end
		end)
	elseif self.airborne then
		self.airborne = false
		air.jump:Stop(0.15)
		air.fall:Stop(0.15)
		self:_updateLocomotionAnimation()
	end
end

-- Picks idle / walk / run from what the character is actually doing, and crossfades only when the
-- choice changes.
function EnemyAI:_updateLocomotionAnimation()
	local tracks = self.locomotionTracks
	if not tracks or self.airborne then
		return
	end

	-- Keyed off how far the character actually travelled since the last think, averaged over that
	-- interval.
	--
	-- Two signals were tried and rejected. Humanoid.MoveDirection reads zero for a server-driven
	-- humanoid navigating with MoveTo even while it is walking, so it made every enemy look
	-- permanently idle. Instantaneous AssemblyLinearVelocity (what Animate2 uses, correctly, for a
	-- continuously-controlled player) also reads zero most of the time here, because MoveTo
	-- navigation is stop-and-go: the character reaches a path waypoint, halts, and waits for the next
	-- think to be sent onward. Averaging over the interval sees through those gaps.
	local now = os.clock()
	local position = self.rootPart.Position
	local speed = 0
	if self.lastSpeedSampleTime and now > self.lastSpeedSampleTime then
		local travelled = position - (self.lastSpeedPosition or position)
		speed = Vector3.new(travelled.X, 0, travelled.Z).Magnitude / (now - self.lastSpeedSampleTime)
	end
	self.lastSpeedPosition = position
	self.lastSpeedSampleTime = now

	local desiredSet
	-- (2026-12-19) a calm walk is walked up to its fastest rate (1.6 x WALK_CLIP_SPEED): a passive crew member at its
	-- owner's 20 studs/s ran with its gun away, and the calm walk never showed
	local calmWalk = self.holstered and self.calmTracks and self.calmTracks.walk
	if speed <= Constants.IDLE_SPEED_THRESHOLD then
		desiredSet = "idle"
	elseif speed > math.max(self.config.walkSpeed + Constants.RUN_SPEED_MARGIN, if calmWalk then WALK_CLIP_SPEED * 1.6 else 0) then
		desiredSet = "run"
	else
		desiredSet = "walk"
	end

	-- the gun away: the calm idle or walk where the character has one (loadClips)
	local chosen = (self.holstered and self.calmTracks and self.calmTracks[desiredSet]) or tracks[desiredSet]
	if desiredSet ~= self.currentLocomotionSet or chosen ~= self.currentLocomotionTrack then
		local previous = self.currentLocomotionTrack
		if previous and previous ~= chosen and previous.IsPlaying then
			previous:Stop(0.25)
		end
		self.currentLocomotionSet = desiredSet
		self.currentLocomotionTrack = chosen
		self.locomotionRate = nil
		if chosen and not chosen.IsPlaying then
			chosen:Play(0.25)
		end
	end

	-- Feet that match the ground (2026-11-30, developer: guards were "not moving smoothly"): the walk clip plays at
	-- the rate the player's Animate2 gives it, speed / WALK_SPEED_SCALE (a guard's beat at 6 studs/s played it at
	-- full rate and its feet slid), the run clip at Animate2's RUN_ANIM_SPEED.
	local rate = if desiredSet == "walk" then math.clamp(speed / WALK_CLIP_SPEED, 0.35, 1.6)
		elseif desiredSet == "run" then RUN_CLIP_RATE
		else 1
	local track = chosen
	if track and math.abs(rate - (self.locomotionRate or -1)) > 0.05 then
		track:AdjustSpeed(rate)
		self.locomotionRate = rate
	end
end

-- ============================================================================
-- PERCEPTION
-- ============================================================================

function EnemyAI:_eyePosition(): Vector3
	local head = self.character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		return head.Position
	end
	return self.rootPart.Position
end

function EnemyAI:_muzzlePosition(): Vector3
	local muzzle = self.weapon:FindFirstChild("MuzzleAttachment", true)
	if muzzle and muzzle:IsA("Attachment") then
		return muzzle.WorldPosition
	end
	local handle = self.weapon:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		return handle.Position
	end
	return self:_eyePosition()
end

-- The engagement distance, derived from the equipped weapon's own range rather than an NPC-only
-- number. See Constants.ENGAGE_RANGE_FRACTION for why a fraction of it is used.
function EnemyAI:_engageRange(): number
	local range = self.weapon:GetAttribute(BlasterConstants.RANGE_ATTRIBUTE) or 0
	if self:_isMelee() then
		return range * math.max(self.config.engageRangeFraction, Constants.MELEE_ENGAGE_FRACTION)
	end
	return range * self.config.engageRangeFraction
end

-- Police and wanted (2026-11-17): an enemy whose config carries `targetFilter` (police: wanted players
-- only) never takes, keeps or retaliates against a player the filter refuses. Gangs pass no filter, so for
-- them this is always true and nothing changes.
function EnemyAI:_accepts(player): boolean
	if typeof(player) == "Instance" and player:IsA("Model") then
		return self:_hostileTo(player) -- an NPC: by faction, not by the player filter
	end
	if self:_faction() == "Crew" then
		-- a player's crew fights a player only on a rival side in a turf or a challenge (B7, 2026-12-07, Crew.Rivals)
		return typeof(player) == "Instance" and Rivals.rivals(self.character, player)
	end
	-- Remembers who attacked it or held a gun on it (2026-12-02, developer: "not target me despite me shooting at them"):
	-- hits on police raise no heat, so a filter of wanted players alone let a shooter go unanswered. Only while they are
	-- wanted (2026-12-03, developer: "Police still target me even when I have no stars"): every provoke raises them to a
	-- star (PoliceBrain), so a starless player is one the law let go: a death, a bust, the stars run out, or a backup
	-- officer spawned provoked after that.
	local provoked = self.provokedBy and self.provokedBy[player]
	if provoked and os.clock() < provoked
		and (typeof(player) ~= "Instance" or ((player :: any):GetAttribute("WantedStars") or 0) >= 1)
	then
		return true
	end
	local filter = self.config.targetFilter
	return filter == nil or filter(player) == true
end

-- The player list _findVisibleTarget scans; a seam so EnemyTargetFilter_Test can serve stand-ins.
function EnemyAI._players(): { Player }
	return Players:GetPlayers()
end

-- The nearest hostile NPC (another faction, faction fights 2026-11-20) in sight within detectionRadius, or nil. A crew
-- member's `rank` hook (its first-target setting, crew B4 2026-12-06) orders them instead of the distance: lowest first.
function EnemyAI:_findHostileNpc(): (Model?, Humanoid?)
	if not self:_faction() then
		return nil, nil
	end
	local eyePosition = self:_eyePosition()
	local rank = self.rank
	local best, bestHumanoid, bestScore = nil, nil, math.huge
	-- `other`: an EnemyAI, or a stand-in { character, humanoid, rootPart } for a posted guard (the shape `rank` reads)
	local function weigh(other: any)
		local humanoid = other.humanoid
		local aimPosition = humanoid.Health > 0 and getAimPosition(humanoid)
		local distance = if aimPosition then (aimPosition - eyePosition).Magnitude else math.huge
		local score = if rank and aimPosition then rank(other, distance) else distance
		if distance > self.config.detectionRadius or score >= bestScore then
			return
		end
		if ShotResolver.hasLineOfSight(self.character, eyePosition, humanoid) then
			best, bestHumanoid, bestScore = other.character, humanoid, score
		end
	end
	for other in activeEnemies do
		if other == self or other.destroyed or other.state == STATE.Dead or outOfFight(other.character)
			or not self:_hostileTo(other.character)
		then
			continue
		end
		weigh(other)
	end
	-- Posted heist guards (Heist.Components.GuardPost: Witness-tagged rigs with WitnessRole "Guard") are not EnemyAIs, so a
	-- crew never saw one: it stood by while a guard shot its owner (2026-12-16, developer: "my crew won't attack ready made
	-- polices that are in the new station place"). A crew member weighs them like any NPC; _hostileTo decides
	-- (Crew.Rivals.crewMayFightGuard).
	if self:_faction() == "Crew" and not self.peaceful then
		for _, guard in CollectionService:GetTagged("Witness") do
			if guard:GetAttribute("WitnessRole") ~= "Guard" or not guard:IsA("Model") or outOfFight(guard) then
				continue
			end
			local humanoid = guard:FindFirstChildOfClass("Humanoid")
			local root = guard:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 and self:_hostileTo(guard) then
				weigh({ character = guard, humanoid = humanoid, rootPart = root })
			end
		end
	end
	return best, bestHumanoid
end

-- Priority (2026-11-20 night, developer: "police prioritise players but criminals still prioritise police"; NPCs of both
-- sides putting each other first backfired): a criminal takes a police NPC in sight before any player and, while
-- fighting a player, switches to one that comes into sight; police take a player first and a criminal NPC only when
-- no player is in sight, and while fighting a criminal switch to a player who comes into sight (live test: a cop
-- locked on a gang member ignored a wanted player beside him). Looked for at most every FACTION_RECHECK seconds.
-- True when it switched.
local POLICE_FACTION = "Police"
local FACTION_RECHECK = 0.5

-- Drawing fire (crew B6, 2026-12-06 night: Dozer's ability, Echo's strength): a crew member whose model carries the
-- attribute Taunt (a range in studs, Crew.Config.TAUNT_RANGE) is what police in that range and in sight shoot first,
-- before any player. Only one this officer may fight (`_hostileTo`: its owner is wanted).
function EnemyAI:_findTaunter(): (Model?, Humanoid?)
	if self:_faction() ~= POLICE_FACTION then
		return nil, nil
	end
	local eyePosition = self:_eyePosition()
	for other in activeEnemies do
		local range = tonumber(other.character:GetAttribute("Taunt"))
		if not range or other == self or other.destroyed or other.state == STATE.Dead or not self:_hostileTo(other.character) then
			continue
		end
		local humanoid = other.humanoid
		local aimPosition = humanoid.Health > 0 and getAimPosition(humanoid)
		if aimPosition and (aimPosition - eyePosition).Magnitude <= range
			and ShotResolver.hasLineOfSight(self.character, eyePosition, humanoid)
		then
			return other.character, humanoid
		end
	end
	return nil, nil
end

function EnemyAI:_preferBetterTarget(now: number): boolean
	local target = self.target
	if target == nil or now < (self.nextFactionCheck or 0) then
		return false
	end
	local police = self:_faction() == POLICE_FACTION
	local onModel = typeof(target) == "Instance" and target:IsA("Model")
	if (police and onModel and target:GetAttribute("Taunt") ~= nil) or (not police and onModel) then
		return false -- already on what it wants first: police on a taunter, criminals on an NPC
	end
	self.nextFactionCheck = now + FACTION_RECHECK
	local better, humanoid
	if police then
		better, humanoid = self:_findTaunter() -- (a taunter first, B6; then a player over a criminal NPC)
		if not better and onModel then
			better, humanoid = self:_findVisiblePlayer()
		end
	else
		better, humanoid = self:_findHostileNpc()
	end
	if not better or not humanoid then
		return false
	end
	self:_setTarget(better)
	self.lastKnownPosition = getAimPosition(humanoid)
	return true
end

function EnemyAI:_findVisibleTarget(): (any, Humanoid?)
	local npcFirst = self:_faction() ~= POLICE_FACTION
	if not npcFirst then
		local taunter, taunterHumanoid = self:_findTaunter()
		if taunter then
			return taunter, taunterHumanoid
		end
	end
	if npcFirst then
		local npc, npcHumanoid = self:_findHostileNpc()
		if npc then
			return npc, npcHumanoid
		end
	end
	local player, humanoid = self:_findVisiblePlayer()
	if player or npcFirst then
		return player, humanoid
	end
	return self:_findHostileNpc()
end

-- Nearest living player inside DETECTION_RADIUS with a clear line of sight, using the resolver's own
-- occlusion query so "can I see you" and "can I shoot you" cannot disagree. An enemy whose config has
-- `preferTarget` (police: its squad's player) takes that player whenever it is visible.
function EnemyAI:_findVisiblePlayer(): (any, Humanoid?)
	local eyePosition = self:_eyePosition()
	local bestPlayer, bestHumanoid, bestDistance = nil, nil, math.huge
	local preferred = self.config.preferTarget and self.config.preferTarget()

	for _, player in EnemyAI._players() do
		if not self:_accepts(player) then
			continue
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			continue
		end
		local aimPosition = getAimPosition(humanoid)
		if not aimPosition then
			continue
		end

		local distance = (aimPosition - eyePosition).Magnitude
		-- Crouch stealth (2026-11-20): a crouched or hidden player is noticed only within its StealthRange.
		if distance > Stealth.noticeRange(character, self.config.detectionRadius) or (distance >= bestDistance and player ~= preferred) then
			continue
		end
		-- Crouch stealth (2026-11-20): a crouched or hidden player behind the enemy (outside its front half) goes unseen,
		-- so a takedown from behind is possible. A standing player is seen all round, as before.
		if character:GetAttribute("StealthRange") ~= nil and self.rootPart.CFrame.LookVector:Dot((aimPosition - eyePosition).Unit) < 0 then
			continue
		end
		if not ShotResolver.hasLineOfSight(self.character, eyePosition, humanoid) then
			continue
		end
		if player == preferred then
			return player, humanoid
		end

		bestPlayer, bestHumanoid, bestDistance = player, humanoid, distance
	end

	return bestPlayer, bestHumanoid
end

-- Public line-of-sight check from this enemy's eyes, the same one detection uses (the wanted service's
-- "seen"). Always a boolean.
function EnemyAI:canSee(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and ShotResolver.hasLineOfSight(self.character, self:_eyePosition(), humanoid) == true
end

-- Single place the target changes, so the acquisition timestamp behind AimConfig's reaction-lag term
-- cannot be forgotten at one of the call sites. Re-acquiring the same target after losing it also
-- re-stamps, which is the point: the enemy has to re-settle its aim.
function EnemyAI:_setTarget(player: Player?)
	if player ~= self.target then
		self.targetAcquiredTime = os.clock()
		-- A new target is a new engagement: a running burst (with its token and aim line) ends; wind-up and focus
		-- start over.
		if self.bursting then
			self:_stopFiring()
		end
		self.windupDone = false
		self.sightSince = nil
		self.lastSightAt = nil
	end
	local spotted = self.target == nil and player ~= nil
	self.target = player
	-- Takedowns (combat, 2026-11-20): whether this enemy has a target, for the client's TAKEDOWN hint.
	if self.character:GetAttribute("Aware") ~= (player ~= nil) then
		self.character:SetAttribute("Aware", player ~= nil)
	end
	if spotted then
		self:_alertAllies(player :: Player)
		if self:_faction() == POLICE_FACTION and typeof(player) == "Instance" and (player :: any):IsA("Player") then
			PoliceBrain.say(self, "spot")
		else
			Callouts.say(self.character, "Spot", 0.6) -- (gangs and crew, 2026-12-09 afternoon)
		end
	end
end

-- Sight of the current target this think (combat balance, 2026-11-20): continuous sight drives the focus ramp, and
-- sight back after more than Combat.REACQUIRE_AFTER without it needs a fresh wind-up.
function EnemyAI:_noteSight(now: number, visible: boolean)
	if not visible then
		self.sightSince = nil
		return
	end
	if self.lastSightAt == nil or now - self.lastSightAt > Combat.REACQUIRE_AFTER then
		self.windupDone = false
	end
	self.sightSince = self.sightSince or now
	self.lastSightAt = now
end

function EnemyAI:_targetHumanoid(): Humanoid?
	local player = self.target
	if player and not self:_accepts(player) then
		return nil -- e.g. a wanted player's heat reached 0 mid-fight: no longer chased or shot
	end
	local character = characterOf(player)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and not outOfFight(character) then
		return humanoid
	end
	return nil
end

-- True only if we still have a target AND its humanoid exists but has died (Health <= 0) -- as
-- opposed to simply being unreachable (player disconnected, character not loaded). This is what
-- lets Chase/Attack tell "the target died" (give up immediately, ignore the corpse entirely)
-- apart from "lost track of a still-living target" (searching its last known position is
-- correct and unchanged).
function EnemyAI:_isTargetDead(): boolean
	local player = self.target
	local character = characterOf(player)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and (humanoid.Health <= 0 or outOfFight(character)) -- (down, dazed or being finished: as dead)
end

-- ============================================================================
-- FIRING
-- ============================================================================

function EnemyAI:_stopFiring()
	-- Invalidating the generation is what stops a running burst; a stale burst can never fire again. Its shooter
	-- token and aim line go with it.
	self.fireGeneration += 1
	self:_dropToken()
end

function EnemyAI:_dropToken()
	NpcFire.tokens:releaseShooter(self)
	if self.hideTell then
		self.hideTell()
		self.hideTell = nil
	end
end

function EnemyAI:_isMelee(): boolean
	return self.weapon:GetAttribute(BlasterConstants.MELEE_HIT_EFFECT_ATTRIBUTE) ~= nil
end

-- Automatic weapons hold the trigger down; semi-automatic weapons fire once per trigger pull. This
-- is read off the weapon, exactly as BlasterController reads it for a player.
function EnemyAI:_isAutomatic(): boolean
	return self.weapon:GetAttribute(BlasterConstants.FIRE_MODE_ATTRIBUTE) == BlasterConstants.FIRE_MODE.AUTO
end

-- Minimum interval between shots, from the weapon's own rateOfFire. Same constant and same role it
-- plays for a player: BlasterController blocks a semi-auto weapon for 60/rateOfFire after a click.
function EnemyAI:_shotCooldown(): number
	local rateOfFire = self.weapon:GetAttribute(BlasterConstants.RATE_OF_FIRE_ATTRIBUTE) or 600
	return 60 / math.max(rateOfFire, 1) / (self.config.attackRate or 1) -- (a crew trait's rate, 2026-12-09)
end

-- One swing, for a melee weapon (guns fire bursts since 2026-11-20: _gunTick, _startBurst).
--
-- A player's cadence on a semi-auto is set by how fast they can click, with the weapon's rateOfFire
-- only imposing a ceiling. The AI's equivalent of a click is one Attack think tick, and the same
-- rateOfFire ceiling is enforced on top -- so a slow-firing weapon is still limited by its own
-- config, and a fast one is limited by the trigger pull rather than firing like an automatic.
--
-- lastShotTime only advances when a shot actually left the barrel, so a pull wasted on a blocked
-- line of sight or an empty magazine does not eat into the next one.
function EnemyAI:_tryFire(now: number)
	if now - self.lastShotTime < self:_shotCooldown() then
		return
	end
	if self:_fireOnce() then
		self.lastShotTime = now
	end
end

-- Open items pass 2026-11-18: would this shot be wasted on an ally? True when the first thing on the line of
-- fire (the bullet's own radius, muzzle to aim point) belongs to a humanoid this enemy cannot damage (another
-- enemy, police, a Witness NPC) other than the target; records that ally's position for _sidestep. Melee is
-- exempt: a swing fans its rays across the arc, and a ring of melee enemies (the 2026-09-21 cluster) must
-- keep swinging.
function EnemyAI:_allyInLine(from: Vector3, to: Vector3, targetHumanoid: Humanoid): boolean
	if self.weapon:GetAttribute(BlasterConstants.MELEE_HIT_EFFECT_ATTRIBUTE) then
		return false
	end
	local radius = self.weapon:GetAttribute(BlasterConstants.RAY_RADIUS_ATTRIBUTE) or 0.1
	local hit = castRays(self.character, from, { to - from }, radius, false)[1]
	local humanoid = hit and hit.instance and findOwningHumanoid(hit.instance)
	if not humanoid or humanoid == targetHumanoid or hit.taggedHumanoid then
		return false
	end
	local root = humanoid.RootPart
	self.allyInLine = if root then root.Position else hit.position
	self.allyInLineAt = os.clock()
	return true
end

-- Steps across the line of fire, away from the ally in it, so the next shot has a clear line. Called each
-- Attack think while an ally was in the line within the last two thinks; an enemy never stands behind an
-- ally holding its fire.
function EnemyAI:_sidestep(aimPosition: Vector3)
	local from = self.rootPart.Position
	local toTarget = (aimPosition - from) * Vector3.new(1, 0, 1)
	if toTarget.Magnitude < 1e-3 then
		return
	end
	local side = toTarget.Unit:Cross(Vector3.yAxis)
	if (self.allyInLine - from):Dot(side) > 0 then
		side = -side
	end
	self:_clearPath()
	self.humanoid.WalkSpeed = self.config.walkSpeed
	self.humanoid:MoveTo(self:_leashed(from + side * Constants.ALLY_SIDESTEP))
end

-- ============================================================================
-- TACTICS (smarter enemies, combat depth 2026-11-20; geometry in Enemy.Scripts.Tactics)
-- ============================================================================

-- This enemy's side: the Faction attribute its template carries (Criminal, Police), else config.faction.
function EnemyAI:_faction(): string?
	return self.character:GetAttribute("Faction") or self.config.faction
end

-- Faction fights (2026-11-20, developer: "if a police sees a criminal and vice versa, they can get into a gun fight"):
-- an NPC of another faction (Police against Criminal, the models' Faction attributes) is a target like a player, and
-- canDamageHumanoid lets their shots land.
function EnemyAI:_hostileTo(model: Model): boolean
	local mine, theirs = self:_faction(), model:GetAttribute("Faction")
	if mine == "Crew" and theirs == "Crew" and not self.peaceful and not model:GetAttribute("CrewHidden") then
		return Rivals.rivals(self.character, model) -- two players' crews in a turf or a challenge (B7, Crew.Rivals)
	end
	if not (mine ~= nil and theirs ~= nil and mine ~= theirs and model ~= self.character) or self.peaceful
		or model:GetAttribute("CrewHidden")
	then
		return false -- (peaceful: a crew member ordered to stay out of fights, crew B4; CrewHidden: Ghost's ability)
	end
	-- An ordered attack (Crew.CrewTactics "attack", 2026-12-10, developer: "When I aim at someone and click t, the crew
	-- just walks up and doesn't attack"): the target is fair game for that crew, and an officer fights back a crew
	-- that was sent at the police (its attribute AggroUntil, server time)
	if mine == "Crew" and EnemyAI.ordered and EnemyAI.ordered(self.character, model) then
		return true
	end
	if mine == POLICE_FACTION and theirs == "Crew" and (tonumber(model:GetAttribute("AggroUntil")) or 0) > workspace:GetServerTimeNow() then
		return true
	end
	-- A player's crew and the police fight only while that player is wanted (2026-12-06, crew phase B2).
	-- Heist guards (Police, WitnessRole Guard) and a crew fight in that crew's owner's heist (2026-12-10, the crew AI pass)
	-- and, since 2026-12-16 (picker "When they fight you"), whenever the guard fights the owner: Crew.Rivals.crewMayFightGuard.
	if mine == POLICE_FACTION and theirs == "Crew" then
		return if self.character:GetAttribute("WitnessRole") == "Guard" then EnemyAI.crewMayFightGuard(model, self.character) else EnemyAI.crewWanted(model)
	elseif mine == "Crew" and theirs == POLICE_FACTION then
		return if model:GetAttribute("WitnessRole") == "Guard" then EnemyAI.crewMayFightGuard(self.character, model) else EnemyAI.crewWanted(self.character)
	end
	return true
end

-- Crew.CrewTactics sets it: (crew member, model) -> was that model named by its owner's ATTACK order (still on), or did
-- it hurt the owner or a member lately (a threat, since 2026-12-16)?
EnemyAI.ordered = nil :: ((Model, Model) -> boolean)?

-- Whether crew member `crew` may fight posted guard `guard` (its owner in a heist, or the guard its owner's foe:
-- Crew.Rivals.crewMayFightGuard); a seam for Crew_Test.
function EnemyAI.crewMayFightGuard(crew: Model, guard: Model): boolean
	return Rivals.crewMayFightGuard(crew, guard)
end

-- Whether a crew member's owner (attribute CrewOwner, a UserId) is wanted; a seam for Crew_Test.
function EnemyAI.crewWanted(crew: Model): boolean
	local owner = Players:GetPlayerByUserId(crew:GetAttribute("CrewOwner") or 0)
	return owner ~= nil and (owner:GetAttribute("WantedStars") or 0) >= 1
end

-- What the Attack think is doing (Cover, Flank, BackOff, or nil), published like AIState for Studio.
function EnemyAI:_setTactic(tactic: string?)
	if self.tactic ~= tactic then
		self.tactic = tactic
		self.character:SetAttribute("Tactic", tactic)
	end
end

-- An enemy that takes a target sends the enemies of its faction within Tactics.ALERT_RADIUS that have none to look
-- where the player is (investigate: they come over and must still see the player to fight).
function EnemyAI:_alertAllies(player: Player)
	local faction = self:_faction()
	local character = characterOf(player)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not faction or not root then
		return
	end
	for ally in activeEnemies do
		if
			ally ~= self
			and not ally.destroyed
			and ally.target == nil
			and ally:_faction() == faction
			and Tactics.inAlertRange(self.rootPart.Position, ally.rootPart.Position)
			and ally:_accepts(player)
		then
			ally:investigate((root :: BasePart).Position)
		end
	end
end

-- After a burst, a gun enemy that is not backing off may (Tactics.COVER_CHANCE) take a spot the target cannot see
-- for Tactics.COVER_SECONDS. Then Attack's sight check sends it to Chase, which brings it out to shoot again after
-- a fresh wind-up.
function EnemyAI:_maybeTakeCover(targetHumanoid: Humanoid)
	local vsNpc = not Combat.atPlayer(self.target) -- (2026-12-09 afternoon: Tactics.NPC_COVER_*)
	if Tactics.shouldBackOff(self.humanoid.Health, self.humanoid.MaxHealth)
		or math.random() >= (if vsNpc then Tactics.NPC_COVER_CHANCE else Tactics.COVER_CHANCE)
	then
		return
	end
	local targetRoot = targetHumanoid.RootPart
	if not targetRoot then
		return
	end
	local spot = Tactics.findCover(self.rootPart.Position, targetRoot.Position, function(a: Vector3, b: Vector3): boolean
		return Stealth.solidCast(a, b - a)
	end)
	if spot then
		self.coverPoint = spot
		self.coverUntil = os.clock() + (if vsNpc then Tactics.NPC_COVER_SECONDS else Tactics.COVER_SECONDS)
		self.pauseUntil = math.max(self.pauseUntil, self.coverUntil)
		-- Roll there when it is far enough (2026-11-20, "Roll to reach cover").
		if (spot - self.rootPart.Position).Magnitude >= EnemyMoves.COVER_ROLL_MIN then
			EnemyMoves.rollTo(self, spot)
		end
	end
end

-- When another enemy entered Attack on the same target earlier, a point Tactics.FLANK_MIN to MAX_DEGREES round the
-- target from it (the side picked once per Attack), at the current distance (at least FLANK_MIN_DISTANCE, at most
-- the preferred range). nil for the first attacker, which holds its line.
-- Where to run when chasing `goal` (2026-12-02, combat brief: "so they don't clump in a single-file conga line"): the
-- goal moved sideways by this enemy's own lane, across the line from it to the goal, narrowing to the goal itself over
-- the last LANE_FADE studs, so a pack fans out on the way and comes in from different sides.
function EnemyAI:_laneGoal(goal: Vector3): Vector3
	local here = self.rootPart.Position
	local flat = Vector3.new(goal.X - here.X, 0, goal.Z - here.Z)
	local d = flat.Magnitude
	if d < 1 or not self.lane then
		return goal
	end
	local across = Vector3.new(-flat.Z, 0, flat.X) / d
	local k = math.clamp((d - 4) / Constants.LANE_FADE, 0, 1)
	return self:_leashed(goal + across * self.lane * k)
end

function EnemyAI:_flankPoint(aimPosition: Vector3, distance: number, engageRange: number): Vector3?
	local first = nil
	for other in activeEnemies do
		if
			other ~= self
			and not other.destroyed
			and other.state == STATE.Attack
			and other.target == self.target
			and other.attackSince < self.attackSince
			and (first == nil or other.attackSince < first.attackSince)
		then
			first = other
		end
	end
	if not first then
		self.flankDegrees = nil
		return nil
	end
	if not self.flankDegrees then
		local degrees = Tactics.FLANK_MIN_DEGREES + math.random() * (Tactics.FLANK_MAX_DEGREES - Tactics.FLANK_MIN_DEGREES)
		self.flankDegrees = if math.random() < 0.5 then -degrees else degrees
	end
	local preferred = math.max(Tactics.FLANK_MIN_DISTANCE, engageRange * self.config.preferredRangeFraction)
	local radius = math.clamp(distance, Tactics.FLANK_MIN_DISTANCE, preferred)
	-- The spot must see the target (2026-11-20: in the Gas2Go shop three flankers piled up against a wall short of a
	-- spot behind it). A walled-off side tries the other side; both walled off, no flank.
	for _ = 1, 2 do
		local point = Tactics.flankPoint(aimPosition, first.rootPart.Position, radius, self.flankDegrees :: number)
		if not Stealth.solidCast(aimPosition, point - aimPosition) then
			return point
		end
		self.flankDegrees = -(self.flankDegrees :: number)
	end
	return nil
end

function EnemyAI:_reload()
	local weapon = self.weapon
	if weapon:GetAttribute(BlasterConstants.RELOADING_ATTRIBUTE) then
		return
	end
	if self:_faction() == POLICE_FACTION and self.target then
		PoliceBrain.say(self, "reload")
	elseif self.target then
		Callouts.say(self.character, "Reload", 0.5) -- (gangs and crew, 2026-12-09 afternoon)
	end

	-- Same attributes and the same reloadTime the player's reload uses, read off the same Tool.
	local reloadTime = weapon:GetAttribute(BlasterConstants.RELOAD_TIME_ATTRIBUTE) or 1
	local magazineSize = weapon:GetAttribute(BlasterConstants.MAGAZINE_SIZE_ATTRIBUTE) or 1

	weapon:SetAttribute(BlasterConstants.RELOADING_ATTRIBUTE, true)
	if self.animationController then
		pcall(function()
			self.animationController:playReloadAnimation(reloadTime)
		end)
	end

	task.delay(reloadTime, function()
		if self.destroyed then
			return
		end
		weapon:SetAttribute(BlasterConstants.AMMO_ATTRIBUTE, magazineSize)
		weapon:SetAttribute(BlasterConstants.RELOADING_ATTRIBUTE, false)
	end)
end

-- Rotates a perfect aim direction by a random amount inside an error cone: NpcFire's cone (AimConfig's error for the
-- range, the target's speed and this template, widened by the focus ramp of combat balance 2026-11-20, the widest
-- against a rolling target), drawn with getRayDirections on a seed offset from the shot's own.
function EnemyAI:_applyAimError(trueOrigin: CFrame, targetHumanoid: Humanoid, seed: number): CFrame
	local targetRoot = targetHumanoid.RootPart
	if not targetRoot then
		return trueOrigin
	end
	local now = os.clock()
	local distance = (targetRoot.Position - trueOrigin.Position).Magnitude
	local focusSeconds = if self.sightSince then now - self.sightSince else 0
	local errorDegrees =
		NpcFire.errorDegrees(self.config.aim, distance, targetRoot, now - (self.targetAcquiredTime or 0), focusSeconds)
	-- a hurt arm spoils the aim (Enemy.Scripts.Injuries' AimPenalty, 2026-12-17)
	local penalty = self.character:GetAttribute("AimPenalty")
	if typeof(penalty) == "number" then
		errorDegrees *= penalty
	end
	return NpcFire.aimOrigin(trueOrigin.Position, trueOrigin.Position + trueOrigin.LookVector, errorDegrees, seed)
end

-- Decays the accumulated recoil toward zero based on real elapsed time since it was last touched.
-- Called lazily right before each shot rather than on a separate timer -- a long gap since the last
-- shot (e.g. the enemy stopped firing entirely) naturally decays it back to ~0 in one lump, which is
-- correct and needs no separate "stopped firing" handling.
function EnemyAI:_decayRecoil(now: number)
	local elapsed = now - (self.lastRecoilTime or now)
	self.lastRecoilTime = now

	local magnitude = self.recoilOffset.Magnitude
	if magnitude <= 1e-4 then
		self.recoilOffset = Vector2.new(0, 0)
		return
	end
	local decay = math.min(Constants.RECOIL_DECAY_RATE * elapsed, magnitude)
	self.recoilOffset -= self.recoilOffset.Unit * decay
end

-- Adds one shot's worth of kick, same random-in-range math as BlasterController:recoil() for the
-- player, so an enemy's recoil feel matches the player's for the same weapon.
function EnemyAI:_accumulateRecoil()
	-- A per-template override applies only here, inside the AI -- a player holding the same Tool
	-- still reads the weapon's own attributes and feels unchanged recoil.
	local recoilMin = self.config.recoilMinOverride or self.weapon:GetAttribute(BlasterConstants.RECOIL_MIN_ATTRIBUTE)
	local recoilMax = self.config.recoilMaxOverride or self.weapon:GetAttribute(BlasterConstants.RECOIL_MAX_ATTRIBUTE)
	if not recoilMin or not recoilMax then
		return
	end

	local xDif = recoilMax.X - recoilMin.X
	local yDif = recoilMax.Y - recoilMin.Y
	local kick = Vector2.new(
		math.rad(-(recoilMin.X + math.random() * xDif)),
		math.rad(recoilMin.Y + math.random() * yDif)
	)

	self.recoilOffset += kick
	local maxRadians = math.rad(Constants.RECOIL_MAX_OFFSET_DEGREES)
	if self.recoilOffset.Magnitude > maxRadians then
		self.recoilOffset = self.recoilOffset.Unit * maxRadians
	end
end

function EnemyAI:_fireOnce(): boolean
	-- its gun arm ruined or cut off (Enemy.Scripts.Injuries, 2026-12-17): the gun is on the floor
	if self.character:GetAttribute("Disarmed") then
		return false
	end
	local weapon = self.weapon
	if weapon:GetAttribute(BlasterConstants.RELOADING_ATTRIBUTE) then
		return false
	end

	local ammo = weapon:GetAttribute(BlasterConstants.AMMO_ATTRIBUTE) or 0
	if ammo <= 0 then
		self:_reload()
		return false
	end

	local targetHumanoid = self:_targetHumanoid()
	if not targetHumanoid then
		return false
	end
	local aimPosition = getAimPosition(targetHumanoid)
	if not aimPosition then
		return false
	end

	local muzzlePosition = self:_muzzlePosition()
	if not ShotResolver.hasLineOfSight(self.character, muzzlePosition, targetHumanoid) then
		return false
	end
	if self:_allyInLine(muzzlePosition, aimPosition, targetHumanoid) then
		return false -- hold fire: the ally would absorb the shot
	end

	-- Aim at the torso. Enemies do not deliberately go for the head; a headshot only happens if the
	-- aim error or the weapon's own spread happens to put a ray there, as it would for a player.
	--
	-- The aim is then deliberately spoiled before the shot is resolved, by an amount that grows with
	-- range and with how fast the target is moving (see AimConfig). The resolver is handed an
	-- already-adjusted direction and stays completely unaware of who is shooting.
	local seed = Workspace:GetServerTimeNow()
	local origin = self:_applyAimError(CFrame.lookAt(muzzlePosition, aimPosition), targetHumanoid, seed)

	-- Recoil is folded in BEFORE this shot's own kick is accumulated below, so a shot is thrown off
	-- by every PREVIOUS shot's recoil and never by its own -- matching how a real weapon's kick
	-- spoils the follow-up shot rather than the one that caused it. Unlike the aim cone above, this
	-- term persists between shots, which is what makes a held trigger walk off target.
	self:_decayRecoil(os.clock())
	origin = origin * CFrame.Angles(self.recoilOffset.Y, self.recoilOffset.X, 0)

	if self.animationController then
		pcall(function()
			self.animationController:playShootAnimation(nil, self.config.attackRate)
		end)
	end

	-- Melee weapons declare a swingDelay so the hit lands when the swing visually reaches the
	-- target -- the same problem BlasterController's own player-facing fix already solved. Without
	-- this, a melee enemy's damage resolves the instant the swing starts, before the animation has
	-- moved the weapon anywhere near the target. Guns leave this unset/0, so their behaviour
	-- (instant hit) is completely unchanged.
	--
	-- Recoil still accumulates synchronously below, exactly as before: origin already has the
	-- PREVIOUS shots' recoil baked in further up, so this shot's own kick has only ever affected
	-- the next shot, deferred hit or not.
	local swingDelay = (weapon:GetAttribute(BlasterConstants.SWING_DELAY_ATTRIBUTE) or 0) / (self.config.attackRate or 1)
	local character = self.character
	local function resolveHit()
		if self.destroyed or not character.Parent then
			return -- the enemy died or was cleaned up during the delay
		end
		ShotResolver.resolveShot({
			shooter = character,
			weapon = weapon,
			origin = origin,
			seed = seed,
			-- No claimedTags: there is no client here to claim hits, so the server's own cast
			-- resolves them. This is the single difference between this call and the player's.
		})
	end

	if swingDelay > 0 then
		task.delay(swingDelay, resolveHit)
	else
		resolveHit()
	end

	self:_accumulateRecoil()

	return true
end

-- Readable gunfights (combat balance, 2026-11-20): a gun fires only while holding one of its target's shooter tokens
-- (NpcFire: at most two NPCs fire at one player; the others keep aiming, repositioning and waiting). Each Attack
-- think, outside a burst and its pause, takes a token if one is free and starts a burst.
function EnemyAI:_gunTick(now: number, targetHumanoid: Humanoid)
	if self.bursting or now < self.pauseUntil then
		return
	end
	if self.weapon:GetAttribute(BlasterConstants.RELOADING_ATTRIBUTE) then
		return
	end
	-- (2026-12-09 afternoon, picker "Everyone shoots": the two-shooter cap is for a player's sake; any number shoot an NPC)
	if Combat.atPlayer(self.target) and not NpcFire.tokens:acquire(self.target, self) then
		return
	end
	self:_startBurst(targetHumanoid)
end

-- One burst, on its own thread (an automatic's cadence is faster than the think interval): the wind-up first when
-- this engagement has not had one (the red aim line for Combat.reactionTime), then Combat.burstShots shots
-- Combat.shotInterval apart (a flinch pushes the next one back), then the token goes back for Combat.burstPause. A
-- state change, stun, death or a shot that cannot leave the barrel (no sight, an ally in the line, an empty
-- magazine) ends it early.
function EnemyAI:_startBurst(targetHumanoid: Humanoid)
	self.fireGeneration += 1
	local generation = self.fireGeneration
	self.bursting = true
	local function live(): boolean
		return not self.destroyed and self.fireGeneration == generation and self.state == STATE.Attack
	end

	-- An NPC target (2026-12-09 afternoon, picker "Instant reactions"): no aim line, Combat's NPC_ pace.
	local vsNpc = not Combat.atPlayer(self.target)
	task.spawn(function()
		if not self.windupDone then
			if not vsNpc then
				self.hideTell = NpcFire.showTell(self.weapon, targetHumanoid)
			end
			task.wait(Combat.reactionTime(self:_isAutomatic(), vsNpc))
			if self.hideTell then
				self.hideTell()
				self.hideTell = nil
			end
			self.windupDone = live()
		end
		local shots = Combat.burstShots()
		local interval = Combat.shotInterval(self:_isAutomatic(), self:_shotCooldown(), vsNpc)
		local fired = 0
		while fired < shots and live() do
			local hold = self.shotAfter - os.clock()
			if hold > 0 then
				task.wait(hold)
			elseif self:_fireOnce() then
				self.lastShotTime = os.clock()
				fired += 1
				if fired < shots then
					task.wait(interval)
				end
			else
				break
			end
		end
		NpcFire.tokens:releaseShooter(self)
		self.pauseUntil = os.clock() + Combat.burstPause(nil, vsNpc)
		self.bursting = false
		if fired > 0 and live() then
			self:_maybeTakeCover(targetHumanoid)
		end
	end)
end

-- A hit on this enemy (combat balance, 2026-11-20): its focus goes back Combat.FLINCH_FOCUS_SETBACK and its next
-- shot waits Combat.FLINCH_SHOT_DELAY; at most once per Combat.FLINCH_COOLDOWN.
function EnemyAI:_flinch(now: number)
	if now - (self.flinchedAt or -math.huge) < Combat.FLINCH_COOLDOWN then -- or: a stand-in enemy in the specs
		return
	end
	self.flinchedAt = now
	local hits = self.hitTracks
	if hits and #hits > 0 then
		hits[math.random(#hits)]:Play(0.05)
	end
	if self.sightSince then
		self.sightSince = math.min(now, self.sightSince + Combat.FLINCH_FOCUS_SETBACK)
	end
	self.shotAfter = now + Combat.FLINCH_SHOT_DELAY
end

-- ============================================================================
-- STATE TRANSITIONS
-- ============================================================================

function EnemyAI:_setState(newState: string)
	if self.state == newState or self.state == STATE.Dead then
		return
	end

	-- Every change of state lets go of a held facing (2026-12-02, developer: "When the thugs chase me, they don't change
	-- their body direction yet run to me"): a patrol glance or the search look-around (2026-12-02, _faceOpen) left the
	-- facing on with AutoRotate off, so a chase that began from them ran with the body turned away. Attack takes it
	-- again on its next think (_faceTowards).
	self:_releaseFacing()
	self:_dropEmote()
	if self.state == STATE.Attack then
		self:_stopFiring()
		-- Leaving Attack ends its cover, its flank side and its tactic.
		self.coverUntil = 0
		self.flankDegrees = nil
		self:_setTactic(nil)
	end

	self.state = newState
	-- Published as an attribute so the state machine is inspectable in Studio while the game runs,
	-- the same way this game exposes IsSprinting/IsCrouching/Stamina.
	self.character:SetAttribute("AIState", newState)
	self:_clearPath()

	-- Entering Attack starts nothing: each Attack think swings a melee weapon or starts a gun's burst.
	if newState == STATE.Search and self:_faction() == POLICE_FACTION and self.target then
		PoliceBrain.say(self, "lost")
	end
	if newState == STATE.Search then
		self.searchUntil = os.clock() + Constants.SEARCH_DURATION
		self.hasLookedAround = false
		self.searchPoint = nil
	elseif newState == STATE.Attack then
		self.attackSince = os.clock()
	elseif newState == STATE.Patrol then
		self:_setTarget(nil)
		self.lastKnownPosition = nil
		self.patrolDwellUntil = 0
	end
end

function EnemyAI:_enterDead()
	if self.state == STATE.Dead then
		return
	end

	self.state = STATE.Dead
	self.character:SetAttribute("AIState", STATE.Dead)
	DeathGrunt.play(self.character) -- a short grunt, quiet, at the body (2026-12-03)
	-- an officer down: the nearest officer still standing says so (2026-12-02, PoliceBrain callouts)
	if self:_faction() == POLICE_FACTION then
		local best, bestDistance = nil, 70
		for other in activeEnemies do
			if other ~= self and not other.destroyed and other.state ~= STATE.Dead and other:_faction() == POLICE_FACTION then
				local d = (other.rootPart.Position - self.rootPart.Position).Magnitude
				if d < bestDistance then
					best, bestDistance = other, d
				end
			end
		end
		if best then
			PoliceBrain.say(best, "officerDown", true)
		end
	end
	self:_stopFiring()
	self:_clearPath()
	self:_releaseFacing()
	NpcFire.tokens:clear(self.character) -- the shooter tokens other NPCs held on this one as a target

	for _, set in { self.locomotionTracks or {}, self.calmTracks or {}, self.drawTracks or {} } do
		for _, track in set do
			if typeof(track) == "Instance" and track.IsPlaying then -- (drawTracks also holds its grab and stow times)
				track:Stop(0.1)
			end
		end
	end
	for _, track in self.airTracks or {} do
		track:Stop(0.1)
	end
	self.airborne = false
	self.currentLocomotionSet = nil
	self.currentLocomotionTrack = nil
	if self.animationController then
		pcall(function()
			self.animationController:disable()
		end)
	end

	-- (2026-12-08: no death clip for the police sets. A dead Humanoid's Animator stops, so a clip started here stays at
	-- time 0 and weight 0; the death is the ragdoll and the shot's push.)
	if Constants.DEATH_ANIMATION_ID ~= "" then
		pcall(function()
			local animator = self.humanoid:FindFirstChildOfClass("Animator")
			if not animator then
				return
			end
			local animation = Instance.new("Animation")
			animation.AnimationId = Constants.DEATH_ANIMATION_ID
			local track = animator:LoadAnimation(animation)
			track.Priority = AnimationPriorities.CombatAction
			track:Play()
		end)
	end

	-- Hand the corpse to physics, through the same module player deaths use. This also owns the
	-- corpse's lifetime: cleanup is the end of the death presentation, so it lives here rather than
	-- in the spawner, which is only responsible for counting and for scheduling the replacement.
	RagdollController.ragdoll(self.character, {
		holdDuration = Constants.CORPSE_LINGER_DURATION,
		onFinished = function()
			-- a headless corpse stays longer (Injuries sets LostHead; a body is still cut up for KILL_GRACE after death)
			local extra = Constants.DECAPITATED_LINGER_DURATION - Constants.CORPSE_LINGER_DURATION
			if extra > 0 and self.character and self.character:GetAttribute("LostHead") then
				task.delay(extra, function()
					self:destroy()
				end)
			else
				self:destroy()
			end
		end,
	})

	-- Tell the spawner, so it decrements its live count and schedules the respawn. Fired immediately,
	-- and deliberately not gated on the ragdoll finishing -- respawn timing must not depend on how
	-- long a corpse happens to lie around. The spawner never polls for death independently of this.
	if self.onDied then
		task.spawn(self.onDied, self)
	end
end

-- ============================================================================
-- THINK
-- ============================================================================

function EnemyAI:_thinkPatrol(now: number)
	local player, humanoid = self:_findVisibleTarget()
	if player and humanoid then
		self:_setTarget(player)
		self.lastKnownPosition = getAimPosition(humanoid)
		self:_setState(STATE.Chase)
		return
	end
	-- A crew member (2026-12-06, Crew.CrewService) follows its owner instead of patrolling.
	if self.follow then
		self.follow(self, now)
		return
	end

	if now < self.patrolDwellUntil then
		self:_stopMoving()
		-- Waiting is looking (2026-12-02, developer: "Often I would see them randomly facing walls"): it turns to the
		-- most open view on arrival, then glances somewhere new every so often, over the stop's emote (_patrolEmote).
		if now >= (self.glanceAt or 0) then
			self.glanceAt = now + 1.4 + math.random() * 1.6
			self:_faceOpen(if self.glanced then self.rootPart.CFrame.LookVector else nil)
			self.glanced = true
		end
		return
	end
	self.glanced = false
	self:_releaseFacing()

	if not self.pathDestination then
		local point = self:_patrolPoint()
		if point then
			self:_computePath(point, now)
		end
		if not self.pathDestination then
			return
		end
	end

	local destination = self.pathDestination :: Vector3
	self:_followPath(destination, self.config.walkSpeed, now)

	local offset = destination - self.rootPart.Position
	if Vector3.new(offset.X, 0, offset.Z).Magnitude < 6 then
		self:_clearPath()
		-- Walk on without a stop (2026-12-03, developer: police and criminals "would run and stop and run and stop. I want
		-- them to move continuously, they only stop to emote"; measured 10 to 15 stops a minute): the next point is picked
		-- and its path computed now, while it still walks its last few studs; only now and then it stops, and then for an
		-- emote (the radio or a look round).
		if math.random() < Constants.PATROL_DWELL_CHANCE then
			self.patrolDwellUntil = now + Constants.PATROL_DWELL_DURATION
			self:_patrolEmote(now)
		else
			local point = self:_patrolPoint()
			if point and self:_computePath(point, now) then
				self:_followPath(point, self.config.walkSpeed, now)
			end
		end
	end
end

-- The next point to walk to on patrol: the owner's `nextPatrolPoint` (Wanted.PolicePatrols' road legs), or a reachable
-- point near the spawn point chosen for open ground (2026-12-02: a random point next to a wall left them staring at it)
-- and ahead rather than back the way it came (2026-12-03: no turning round on the spot between legs). If it turns out to
-- be unreachable the path simply fails and a different point is tried on the next think.
function EnemyAI:_patrolPoint(): Vector3?
	if self.nextPatrolPoint then
		return self.nextPatrolPoint(self)
	end
	local here = self.rootPart.Position
	local heading = self.rootPart.CFrame.LookVector
	heading = Vector3.new(heading.X, 0, heading.Z)
	heading = if heading.Magnitude > 0.1 then heading.Unit else Vector3.zAxis
	local bestPoint, bestScore = nil, -math.huge
	for _ = 1, 6 do
		local angle = math.random() * math.pi * 2
		local distance = 12 + math.random() * math.max((self.patrolRadius or Constants.PATROL_RADIUS) - 12, 1)
		local point = self:_leashed(self.spawnPosition + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance))
		local way = Vector3.new(point.X - here.X, 0, point.Z - here.Z)
		if way.Magnitude >= 15 then
			local eye = point + Vector3.new(0, 2.5, 0)
			local score = 0
			for k = 0, 3 do
				local a = k * math.pi / 2
				score += self:_openness(eye, Vector3.new(math.cos(a), 0, math.sin(a)), 15)
			end
			score += 12 * heading:Dot(way.Unit)
			if score > bestScore then
				bestPoint, bestScore = point, score
			end
		end
	end
	return bestPoint
end

-- A patrol stop is an emote: police check the radio (the earpiece clip, everyone hears the squelch) or look round,
-- the rest look round (Roblox's own idle look, 507766666). An officer with the gun away (Holster) also writes in the
-- ticket book, and has the props out (2026-12-08, picker "Police (handcuffs, radio, flashlight, ticket notepad)"): the
-- radio to the mouth, the notepad in both hands, the flashlight on a look round. Each for the clip's length (seconds).
local EMOTE_PROPS = { radio = { "Radio", 2.5 }, ticket = { "Notepad", 3.2 }, look = { "Flashlight", 4.3 } }
function EnemyAI:_patrolEmote(now: number)
	local animator = self.humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local police = self:_faction() == POLICE_FACTION
	local radio = police and now >= (self.radioCheckAt or 0) and math.random() < 0.6
	local ticket = police and not radio and self.holstered and math.random() < 0.5
	local anim = Instance.new("Animation")
	anim.AnimationId = if radio then PoliceBrain.RADIO_ANIMATION
		elseif ticket then Clips.ids.DeviceBrowse
		else Constants.PATROL_LOOK_ANIMATION
	local ok, track = pcall(animator.LoadAnimation, animator, anim)
	if not (ok and track) then
		return
	end
	self:_dropEmote()
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = false
	track:Play(0.2)
	self.emoteTrack = track
	if radio then
		self.radioCheckAt = now + 25 + math.random() * 35
		self.character:SetAttribute("Radio", workspace:GetServerTimeNow())
	end
	local spec = police and self.holstered and EMOTE_PROPS[if radio then "radio" elseif ticket then "ticket" else "look"]
	local prop = spec and HeldProps.attach(self.character, spec[1])
	if prop then
		self.emoteProp = prop
		task.delay(spec[2], function()
			if self.emoteProp == prop then
				self:_dropEmote()
			end
		end)
	end
end

-- A patrol stop's clip and its prop, gone (the clip's end, leaving Patrol, the gun out).
function EnemyAI:_dropEmote()
	local track, prop = self.emoteTrack, self.emoteProp
	self.emoteTrack, self.emoteProp = nil, nil
	if track and track.IsPlaying then
		track:Stop(0.15)
	end
	if prop then
		prop:Destroy()
	end
end

function EnemyAI:_thinkChase(now: number)
	self:_preferBetterTarget(now)
	local targetHumanoid = self:_targetHumanoid()
	if not targetHumanoid then
		-- Dead means ignore it entirely and return to Patrol -- searching a corpse's last known
		-- position is exactly the "runs at the dead body" behavior being fixed here. Anything else
		-- (player disconnected, character not yet loaded) keeps the existing Search behavior.
		self:_setState(if self:_isTargetDead() then STATE.Patrol else STATE.Search)
		return
	end

	local aimPosition = getAimPosition(targetHumanoid)
	if not aimPosition then
		self:_setState(STATE.Search)
		return
	end

	local eyePosition = self:_eyePosition()
	local distance = (aimPosition - eyePosition).Magnitude

	-- DETECTION_RADIUS bounds pursuit as well as acquisition, and deliberately regardless of line of
	-- sight: an enemy should not track a target from further away than it could have spotted it in
	-- the first place. Without this, a target that stays visible on open ground is chased across the
	-- entire map and the Search state is unreachable.
	if distance > Stealth.noticeRange(targetHumanoid.Parent, self.config.detectionRadius) then -- hidden: lost
		self:_setState(STATE.Search)
		return
	end

	-- On an arrest and not the one walking up: keep to the ring spot even while another officer's body hides the
	-- suspect (measured 2026-12-03: an officer chasing a hidden suspect crept in to 1.7 studs).
	local targetRoot = targetHumanoid.RootPart
	if self.cuffsOut and targetRoot and (targetRoot.Position - self.rootPart.Position).Magnitude <= Arrests.RING_FAR + 10
		and not Arrests.isArrester(self, self.target, targetRoot.Position)
	then
		self:_holdRing(now, targetRoot)
		return
	end

	local visible = ShotResolver.hasLineOfSight(self.character, eyePosition, targetHumanoid)
	self:_noteSight(now, visible)
	if visible then
		self.lastKnownPosition = aimPosition
		self:_extendLeash(aimPosition)
		if distance <= self:_engageRange() then
			self:_setState(STATE.Attack)
			return
		end
		if self:_isMelee() and self:_lunge(targetHumanoid) then
			return
		end
	elseif self.lastKnownPosition then
		-- Lost sight and reached where the target was last seen: search there (2026-11-20). Chase used to go on
		-- standing on that spot for as long as the target stayed in range ("Thugs freeze with health left").
		local offset = self:_leashed(self.lastKnownPosition) - self.rootPart.Position -- at its area's edge counts
		if Vector3.new(offset.X, 0, offset.Z).Magnitude < 6 then
			self:_setState(STATE.Search)
			return
		end
	end

	self:_followPath(self:_laneGoal(self.lastKnownPosition or aimPosition), self.config.chaseSpeed, now)
end

function EnemyAI:_thinkAttack(now: number)
	self:_preferBetterTarget(now)
	local targetHumanoid = self:_targetHumanoid()
	if not targetHumanoid then
		local dead = self:_isTargetDead()
		if dead and self:_faction() == POLICE_FACTION then
			PoliceBrain.say(self, "suspectDown")
		end
		self:_setState(if dead then STATE.Patrol else STATE.Search)
		return
	end

	local aimPosition = getAimPosition(targetHumanoid)
	if not aimPosition then
		self:_setState(STATE.Search)
		return
	end

	-- Smarter enemies (combat depth, 2026-11-20): behind cover after a burst it neither shoots nor chases until
	-- coverUntil; then the sight check below brings it back out.
	if now < self.coverUntil and self.coverPoint then
		self:_setTactic("Cover")
		self:_clearPath()
		self.humanoid.WalkSpeed = self.config.chaseSpeed
		self.humanoid:MoveTo(self:_leashed(self.coverPoint))
		return
	end

	local eyePosition = self:_eyePosition()
	if not ShotResolver.hasLineOfSight(self.character, eyePosition, targetHumanoid) then
		-- Cover broke the shot: go back to closing the distance, and remember where they were.
		self:_noteSight(now, false)
		self:_setState(STATE.Chase)
		return
	end

	self:_noteSight(now, true)
	self.lastKnownPosition = aimPosition
	self:_extendLeash(aimPosition)
	if self.cuffsOut then
		self:_thinkArrest(now, targetHumanoid)
		return
	end
	local distance = (aimPosition - eyePosition).Magnitude
	local engageRange = self:_engageRange()

	if distance > engageRange then
		self:_setState(STATE.Chase)
		return
	end

	-- Hold a firing line instead of walking into the player.
	self:_faceTowards(aimPosition)
	-- A taunt now and then (2026-12-09 afternoon, picker "Callouts and taunts"; Enemy.Scripts.Callouts: gangs and crew)
	if now >= (self.tauntAt or 0) then
		local first = self.tauntAt == nil
		self.tauntAt = now + 4 + math.random() * 5
		if not first then
			Callouts.say(self.character, "Taunt", 0.45)
		end
	end
	-- A grenade or a molotov now and then (2026-12-09 afternoon, picker "Throwables"; gang members only)
	if targetHumanoid.RootPart and Throwables.consider(self, targetHumanoid.RootPart, now) then
		return
	end

	-- On the radio for backup (PoliceBrain.startRadio): it holds still, looking at the suspect, and does not fire.
	if self.radioUntil and now < self.radioUntil then
		self:_stopMoving()
		return
	end

	-- One swing per think for a melee weapon; a gun starts a burst when it may (_gunTick).
	if self:_isMelee() then
		self:_tryFire(now)
	else
		self:_gunTick(now, targetHumanoid)
	end
	-- Smarter enemies (combat depth, 2026-11-20): a gun enemy badly hurt backs away while it fires, then holds there
	-- (it never flanks or closes in again); a later attacker on the same target flanks. Melee enemies keep rushing.
	local gun = not self:_isMelee()
	local hurt = gun and Tactics.shouldBackOff(self.humanoid.Health, self.humanoid.MaxHealth)
	local flank = if gun and not hurt then self:_flankPoint(aimPosition, distance, engageRange) else nil
	-- Cops keep their distance (2026-11-30, picker "Cops keep 15 to 40 studs"): a gun officer steps back while it fires
	-- when the target is nearer than Tactics.POLICE_MIN_RANGE and closes in beyond Tactics.POLICE_MAX_RANGE.
	local spacing = if gun and not hurt and self:_faction() == "Police" then Tactics.policeSpacing(distance) else nil
	if hurt then
		self:_setTactic("BackOff")
		if distance < engageRange * Tactics.BACK_OFF_UNTIL then
			self:_clearPath()
			self.humanoid.WalkSpeed = self.config.walkSpeed
			self.humanoid:MoveTo(self:_leashed(Tactics.backOffPoint(self.rootPart.Position, aimPosition)))
		else
			self:_stopMoving()
		end
	elseif spacing == "back" then
		self:_setTactic("KeepDistance")
		self:_clearPath()
		self.humanoid.WalkSpeed = self.config.walkSpeed
		self.humanoid:MoveTo(self:_leashed(Tactics.backOffPoint(self.rootPart.Position, aimPosition)))
	elseif self.allyInLineAt and now - self.allyInLineAt <= Constants.THINK_INTERVAL * 2 then
		self:_setTactic(nil)
		self:_sidestep(aimPosition)
	elseif gun and self:_faction() == POLICE_FACTION and PoliceBrain.roleOf(self) then
		-- Squad roles (2026-12-02, PoliceBrain): the nearest officer holds and suppresses, stepping aside every few seconds
		-- so it is never a still target; the others go round the left and the right, firing whenever they see the suspect.
		local role = PoliceBrain.roleOf(self)
		if role ~= self.lastRole then
			self.lastRole = role
			PoliceBrain.say(self, if role == "FlankLeft" then "flankLeft" elseif role == "FlankRight" then "flankRight" else "suppress")
		end
		local here = self.rootPart.Position
		local fromTarget = Vector3.new(here.X - aimPosition.X, 0, here.Z - aimPosition.Z)
		fromTarget = if fromTarget.Magnitude > 0.1 then fromTarget.Unit else Vector3.xAxis
		if role == "FlankLeft" or role == "FlankRight" then
			self:_setTactic("Flank")
			local side = if role == "FlankLeft" then 1 else -1
			local turned = CFrame.Angles(0, math.rad(70) * side, 0):VectorToWorldSpace(fromTarget)
			local reach = math.clamp(engageRange * 0.55, 16, 36)
			local goal = self:_leashed(aimPosition + turned * reach)
			local offset = goal - here
			if Vector3.new(offset.X, 0, offset.Z).Magnitude > Tactics.FLANK_REACHED then
				self:_followPath(goal, self.config.chaseSpeed, now)
			else
				self:_stopMoving()
			end
		else
			self:_setTactic("Suppress")
			self:_strafe(now, aimPosition, 1.8, 3.4, 5)
		end
	elseif flank then
		self:_setTactic("Flank")
		local offset = flank - self.rootPart.Position
		if Vector3.new(offset.X, 0, offset.Z).Magnitude > Tactics.FLANK_REACHED then
			self:_followPath(flank, self.config.chaseSpeed, now)
		else
			self:_stopMoving()
		end
	elseif spacing == "close" or (spacing == nil and distance > engageRange * self.config.preferredRangeFraction and not (gun and self:_faction() == "Police")) then
		self:_setTactic(nil)
		self:_followPath(self:_laneGoal(aimPosition), self.config.chaseSpeed, now)
	elseif gun then
		-- (2026-12-09 afternoon, picker "Strafe and dodge": gunmen stood still once in range) side to side while it shoots
		self:_setTactic("Strafe")
		self:_strafe(now, aimPosition, STRAFE_EVERY_MIN, STRAFE_EVERY_MAX, STRAFE_STEP)
	else
		self:_setTactic(nil)
		self:_stopMoving()
	end
end

-- A step across the line to the target while it fights (police suppressing since 2026-12-02; every gunman holding its
-- ground since 2026-12-09 afternoon): every `everyMin` to `everyMax` s, `step` studs (up to 1.5 x) to one side where
-- there is room (_openness), at walk speed, or a run now and then; between steps it stands and shoots.
function EnemyAI:_strafe(now: number, aimPosition: Vector3, everyMin: number, everyMax: number, step: number)
	if now < (self.strafeAt or 0) then
		if now >= (self.strafeUntil or 0) then
			self:_stopMoving()
		end
		return
	end
	self.strafeAt = now + everyMin + math.random() * (everyMax - everyMin)
	local here = self.rootPart.Position
	local fromTarget = Vector3.new(here.X - aimPosition.X, 0, here.Z - aimPosition.Z)
	fromTarget = if fromTarget.Magnitude > 0.1 then fromTarget.Unit else Vector3.xAxis
	local across = Vector3.new(-fromTarget.Z, 0, fromTarget.X) * (if math.random() < 0.5 then 1 else -1)
	local reach = step * (1 + math.random() * 0.5)
	local eye = self:_eyePosition()
	if self:_openness(eye, across, reach + 2) < reach + 1 then
		across = -across
		if self:_openness(eye, across, reach + 2) < reach + 1 then
			self:_stopMoving()
			return
		end
	end
	local run = math.random() < STRAFE_RUN_CHANCE
	local speed = if run then self.config.chaseSpeed else self.config.walkSpeed
	self:_clearPath()
	self.humanoid.WalkSpeed = speed
	self.humanoid:MoveTo(self:_leashed(here + across * reach))
	self.strafeUntil = now + reach / math.max(speed, 1) + 0.15
end

-- Arrests (2026-12-03): the one arrester (Arrests.isArrester) walks up without firing and, within reach, stands and
-- cuffs the suspect (Wanted.Arrests); every other officer on them walks to its ring slot 14 to 19 studs out
-- (Arrests.ringSpot) and watches (developer: "I am not a big fan of all them surrounding me in such a small clustered
-- space").
local RING_REACHED = 2.5
function EnemyAI:_holdRing(now: number, target: BasePart)
	self:_stopFiring()
	self:_setTactic("Arrest")
	local spot = Arrests.ringSpot(self, self.target, target.Position)
	local away = spot - self.rootPart.Position
	local gap = Vector3.new(away.X, 0, away.Z).Magnitude
	if gap > RING_REACHED then
		self:_releaseFacing()
		-- runs to catch up with a suspect on the move, walks the last few studs into place
		self:_followPath(spot, if gap > 12 then self.config.chaseSpeed else self.config.walkSpeed, now)
	else
		self:_stopMoving()
		self:_faceTowards(target.Position)
	end
end

function EnemyAI:_thinkArrest(now: number, targetHumanoid: Humanoid)
	self:_stopFiring()
	self:_setTactic("Arrest")
	local target = targetHumanoid.RootPart
	if not target then
		return
	end
	local player = self.target
	if not Arrests.isArrester(self, player, target.Position) then
		self:_holdRing(now, target)
		return
	end
	local offset = target.Position - self.rootPart.Position
	local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
	if flat <= Arrests.REACH or (flat <= Arrests.REACH + 3 and Arrests.isCuffed(player)) then
		self:_stopMoving()
		self:_faceTowards(target.Position)
		Arrests.tryCuff(self, player)
	elseif now < (self.moveLockUntil or 0) then
		return -- (mid-dive or mid-scene: Arrests carries the root)
	else
		self:_releaseFacing()
		self:_followPath(target.Position, self.config.chaseSpeed, now)
	end
end

function EnemyAI:_thinkSearch(now: number)
	-- Re-acquire if they come back into view.
	local player, humanoid = self:_findVisibleTarget()
	if player and humanoid then
		self:_setTarget(player)
		self.lastKnownPosition = getAimPosition(humanoid)
		self:_setState(STATE.Chase)
		return
	end

	if now >= self.searchUntil then
		self:_setState(STATE.Patrol)
		return
	end

	local lastKnown = self.lastKnownPosition
	if not lastKnown then
		self:_setState(STATE.Patrol)
		return
	end

	-- Search sweep (2026-11-20): it goes to the last known position, looks round once, then keeps walking to spots
	-- within SEARCH_SWEEP_RADIUS of it until the search ends (it used to stand there the whole SEARCH_DURATION, which
	-- read as frozen).
	local goal = self:_leashed(self.searchPoint or lastKnown)
	local offset = goal - self.rootPart.Position
	if Vector3.new(offset.X, 0, offset.Z).Magnitude < 6 then
		if not self.hasLookedAround then
			-- Once per Search entry: left unconditional it turned the enemy 50 degrees every think, spinning in place.
			self.hasLookedAround = true
			self:_stopMoving()
			self:_faceOpen(self.rootPart.CFrame.LookVector) -- a look into the open, not at the wall (2026-12-02)
			if self:_faction() == POLICE_FACTION then
				PoliceBrain.say(self, "search")
			end
			return
		end
		-- 8 studs or more out, and 7 or more from where it stands: a spot within the 6-stud arrival distance counted as
		-- reached at once, so it picked again without moving (measured: stops of 0.3 s and more in Search).
		local here = self.rootPart.Position
		for _ = 1, 6 do
			local angle = math.random() * 2 * math.pi
			local radius = 8 + math.random() * (Constants.SEARCH_SWEEP_RADIUS - 8)
			local point = lastKnown + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			if Vector3.new(point.X - here.X, 0, point.Z - here.Z).Magnitude >= 7 then
				self.searchPoint = point
				break
			end
		end
		self:_clearPath()
		if self.searchPoint then
			self:_releaseFacing() -- walk facing the way it goes, not the look-around's direction (2026-12-02)
			self:_followPath(self.searchPoint, self.config.walkSpeed, now) -- off at once, not a think later
		end
	else
		self:_releaseFacing()
		self:_followPath(goal, if self.searchPoint then self.config.walkSpeed else self.config.chaseSpeed, now)
	end
end

-- Far sleep (2026-12-17 night, picker "Fewer NPCs far away"; Enemy.Scripts.FarSleep): true while this enemy sleeps,
-- anchored and not thinking. Calm is patrolling with no target, no owner to follow (crew) and on its own feet; it is
-- looked at once a second, and damage or a seat wakes it at once (FarSleep).
function EnemyAI:_farAsleep(now: number): boolean
	local root = self.rootPart
	local asleep = FarSleep.asleep(root)
	if not asleep and now < (self.sleepCheckAt or 0) then
		return false
	end
	self.sleepCheckAt = now + 1
	local calm = self.state == STATE.Patrol and self.target == nil and not self.follow and self.humanoid.Health > 0
		and not self.character:GetAttribute("Downed") and not self.character:GetAttribute("IsRagdolled")
	if calm and FarSleep.want(root.Position, asleep) then
		if not asleep then
			self:_stopMoving()
			FarSleep.sleep(root, self.humanoid)
			self.lastSpeedPosition = root.Position -- (stands: the idle clip)
			self:_updateLocomotionAnimation()
		end
		return FarSleep.asleep(root)
	end
	if asleep then
		FarSleep.wake(root)
	end
	return false
end

function EnemyAI:think(now: number)
	if self.destroyed or self.state == STATE.Dead then
		return
	end
	if not self.character.Parent or not self.rootPart.Parent then
		return
	end
	if self.humanoid.Health <= 0 then
		self:_enterDead()
		return
	end

	-- Shared signal written by ShotResolver on a hit from a weapon declaring stunDuration -- the
	-- same attribute SprintAuthority reads to freeze a stunned PLAYER. An enemy has no sprint
	-- system to hook into, so it is enforced directly here instead.
	local stunnedUntil = self.rootPart:GetAttribute("StunnedUntil") or 0
	local isStunned = now < stunnedUntil
	if isStunned then
		if not self.wasStunned then
			-- Just got stunned: kill any in-progress automatic-fire loop and cancel movement
			-- immediately rather than waiting for the current path/attack to finish naturally.
			self:_stopFiring()
			self:_stopMoving()
			self.wasStunned = true
		end
		self:_releaseFacing()
		-- (a Downed body crawls away while stunned: Enemy.Scripts.Downed sets its speed and its way, 2026-12-05 night)
		-- (and one running with its gun arm gone: Enemy.Scripts.Injuries' flee, 2026-12-17)
		if not (self.character:GetAttribute("Downed") or self.character:GetAttribute("Fleeing")) then
			self.humanoid.WalkSpeed = 0
		end
		return
	elseif self.wasStunned then
		self.wasStunned = false -- the next Attack think starts a new burst
	end

	-- Climb, vault and roll (2026-11-20, Enemy.Scripts.EnemyMoves): the AI waits while a move runs; a stuck enemy in a
	-- moving state goes over the obstacle in front of it when it can.
	if now < (self.moveLockUntil or 0) then
		return
	end
	if EnemyMoves.checkJump(self, now) or (self.state ~= STATE.Patrol and EnemyMoves.checkStuck(self, now)) then
		return
	end

	-- Arrests (2026-12-03, Wanted.Arrests): an officer after an unprovoked suspect at 1 to 2 stars has the cuffs out and
	-- its gun away (Attack then walks up and cuffs them: _thinkArrest).
	if self:_faction() == POLICE_FACTION then
		Arrests.holdCuffs(self, (self.state == STATE.Chase or self.state == STATE.Attack) and Arrests.wants(self, self.target))
		-- the tackle (2026-12-19, Arrests.tackleStep): an officer with its cuffs out on a fleeing suspect may sprint and
		-- dive; while it does, the step is the think
		if self.cuffsOut and Arrests.tackleStep(self, now) then
			return
		end
	end
	-- Holster (2026-12-08, police sets): a template with Holster walks its patrol with the gun away and draws it the moment
	-- it has a target or leaves Patrol; while the cuffs are out they keep the gun hidden themselves. On the radio for backup
	-- (PoliceBrain.startRadio) any officer has the gun away and the radio out.
	if self.radioUntil and os.clock() < self.radioUntil then
		if not self.cuffsOut then
			self:setHolstered(true)
		end
	elseif self.holsters and not self.cuffsOut then
		self:setHolstered(self.state == STATE.Patrol and self.target == nil)
	end

	-- Personal space (2026-12-05 evening, developer: "There were bugs in the overhead of the criminals", two Thugs' name
	-- and health bars merged: enemies do not collide with each other (EnemyRig's group), so two could stand in one spot):
	-- on patrol or searching, one within SPACE studs of another steps aside (for 0.7 s: patrol's own MoveTo and dwell
	-- stop would undo it on the same think).
	local calm = self.state == STATE.Patrol or self.state == STATE.Search
	if calm and now < (self.steppingUntil or 0) then
		self:_updateLocomotionAnimation()
		return
	end
	if calm and now >= (self.spaceCheckAt or 0) then
		self.spaceCheckAt = now + 0.5
		local mine = self.rootPart.Position
		for _, other in EnemyAI.getLive() do
			if other ~= self and other.rootPart then
				local off = mine - other.rootPart.Position
				local flatOff = Vector3.new(off.X, 0, off.Z)
				if flatOff.Magnitude < SPACE and math.abs(off.Y) < 3 then
					local away = if flatOff.Magnitude > 0.05 then flatOff.Unit
						else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
					self:_clearPath()
					self.humanoid.WalkSpeed = self.config.walkSpeed
					self.humanoid:MoveTo(self:_leashed(mine + away * (SPACE + 1.5)))
					self.steppingUntil = now + 0.7
					self:_updateLocomotionAnimation()
					return
				end
			end
		end
	end

	if self.state == STATE.Patrol then
		self:_thinkPatrol(now)
	elseif self.state == STATE.Chase then
		self:_thinkChase(now)
	elseif self.state == STATE.Attack then
		self:_thinkAttack(now)
	elseif self.state == STATE.Search then
		self:_thinkSearch(now)
	end
	if self.state == STATE.Chase or self.state == STATE.Attack then
		self:_keepApart(now)
	end

	self:_updateLocomotionAnimation()
end

-- In a fight (2026-12-09 afternoon, picker "Spread out, no stacking": two Smugglers stood in one spot at their block's
-- edge): within FIGHT_SPACE studs of a fighter on its own side it steps FIGHT_SPACE_STEP away for FIGHT_SPACE_HOLD s,
-- over whatever the state's think asked (firing goes on, on its own thread). Its target and their side never count.
function EnemyAI:_keepApart(now: number)
	if now < (self.apartUntil or 0) and self.apartGoal then
		self.humanoid:MoveTo(self.apartGoal)
		return
	end
	if now < (self.apartCheckAt or 0) then
		return
	end
	self.apartCheckAt = now + FIGHT_SPACE_CHECK
	local mine = self.rootPart.Position
	local push = Vector3.zero
	for other in activeEnemies do
		if other == self or other.destroyed or other.state == STATE.Dead or not other.rootPart or self:_hostileTo(other.character) then
			continue
		end
		local off = mine - other.rootPart.Position
		local flatOff = Vector3.new(off.X, 0, off.Z)
		if flatOff.Magnitude < FIGHT_SPACE and math.abs(off.Y) < 3 then
			push += if flatOff.Magnitude > 0.05 then flatOff.Unit
				else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
		end
	end
	if push.Magnitude < 0.05 then
		return
	end
	self.apartGoal = self:_leashed(mine + push.Unit * FIGHT_SPACE_STEP)
	self.apartUntil = now + FIGHT_SPACE_HOLD
	self:_clearPath()
	self.humanoid.WalkSpeed = math.max(self.humanoid.WalkSpeed, self.config.walkSpeed)
	self.humanoid:MoveTo(self.apartGoal :: Vector3)
end

-- A melee fighter's lunge at its target (2026-12-09 afternoon, picker "Melee lunges"; EnemyMoves.lunge): it swings the
-- moment it lands, and an NPC it lands on staggers (a shoulder charge).
function EnemyAI:_lunge(targetHumanoid: Humanoid): boolean
	local targetRoot = targetHumanoid.RootPart
	if not targetRoot then
		return false
	end
	local npc = not Combat.atPlayer(self.target)
	return EnemyMoves.lunge(self, targetRoot, function()
		self.lastShotTime = 0
		if npc and targetHumanoid.Health > 0 and targetRoot.Parent
			and (targetRoot.Position - self.rootPart.Position).Magnitude <= EnemyMoves.LUNGE_STOP + 1.5
		then
			local HitReaction = require(script.Parent.HitReaction) :: any
			HitReaction.daze(targetHumanoid, EnemyMoves.CHARGE_STUN)
		end
	end)
end

-- Head for `position` the way Search heads for a last known position (police going where they believe the
-- player is). Only from Patrol or Search: while chasing or attacking, the AI's own pursuit wins, and Search
-- itself switches to Chase the moment a target is seen.
function EnemyAI:investigate(position: Vector3)
	if self.state ~= STATE.Patrol and self.state ~= STATE.Search then
		return
	end
	if not self.lastKnownPosition or (position - self.lastKnownPosition).Magnitude > Constants.SEARCH_SWEEP_RADIUS then
		self.searchPoint = nil -- a new place to search, not a sweep round the old one
	end
	self.lastKnownPosition = position
	self:_setState(STATE.Search)
	self.searchUntil = os.clock() + Constants.SEARCH_DURATION
end

-- Turns on `player` for `seconds` whatever its target filter says (PoliceBrain: shot at, held a gun on).
function EnemyAI:provoke(player: Player, seconds: number)
	self.provokedBy = self.provokedBy or setmetatable({}, { __mode = "k" })
	self.provokedBy[player] = os.clock() + seconds
end

-- The most open way to look from where it stands (2026-12-02, developer: "Often I would see them randomly facing walls,
-- walk randomly"): eight flat rays from the eyes, the longest free one wins (ties go to the side it already faces).
local openParams = RaycastParams.new()
openParams.FilterType = Enum.RaycastFilterType.Exclude
openParams.RespectCanCollide = true
function EnemyAI:_openness(at: Vector3, dir: Vector3, reach: number): number
	openParams.FilterDescendantsInstances = { self.character }
	local hit = workspace:Raycast(at, dir * reach, openParams)
	return if hit then hit.Distance else reach
end
function EnemyAI:_faceOpen(avoid: Vector3?)
	local eye = self:_eyePosition()
	local look = self.rootPart.CFrame.LookVector
	local best, bestScore = nil, -math.huge
	for k = 0, 7 do
		local a = k * math.pi / 4
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local score = self:_openness(eye, dir, 30) + dir:Dot(look) * 2
		if avoid and dir:Dot(avoid) > 0.7 then
			score -= 12 -- glance somewhere new
		end
		if score > bestScore then
			best, bestScore = dir, score
		end
	end
	if best then
		self:_faceTowards(self.rootPart.Position + best * 10)
	end
end

-- Called when something damages this enemy. Being shot from outside the detection radius is itself a
-- detection event, otherwise an enemy would ignore a sniper indefinitely.
function EnemyAI:onDamagedBy(attacker: Player | Model)
	if self.state == STATE.Dead or typeof(attacker) ~= "Instance" then
		return
	end
	-- A player, or an NPC of another faction (faction fights, 2026-11-20).
	if not attacker:IsA("Player") and not (attacker:IsA("Model") and self:_hostileTo(attacker)) then
		return
	end
	self:_flinch(os.clock())
	Callouts.say(self.character, "Hurt", 0.2) -- (gangs and crew, 2026-12-09 afternoon)
	-- Police answer whoever shoots them (2026-12-02): a callout, this officer and the squad nearby turn on the shooter,
	-- who is wanted (at least 1 star) from then on (PoliceBrain).
	if attacker:IsA("Player") and self:_faction() == POLICE_FACTION then
		PoliceBrain.onOfficerShot(self, attacker)
	end
	if not Constants.RETALIATION_DETECTION then
		return
	end

	local character = characterOf(attacker)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or not self:_accepts(attacker) then
		return
	end

	-- Roll to dodge (2026-11-20): a gun enemy already fighting sometimes rolls aside when shot (only a shooter it may
	-- fight: police do not roll from a player who is not wanted).
	if self.weapon and not self:_isMelee() and (self.state == STATE.Attack or self.state == STATE.Chase) and humanoid.RootPart then
		EnemyMoves.dodge(self, humanoid.RootPart.Position)
	end

	-- Priority (2026-11-20 night): a player's shot does not pull a criminal off a police NPC it is fighting; police turn to the player.
	if attacker:IsA("Player") and self:_faction() ~= POLICE_FACTION and typeof(self.target) == "Instance" and self.target:IsA("Model") and self:_targetHumanoid() then
		return
	end

	self:_setTarget(attacker)
	self.lastKnownPosition = getAimPosition(humanoid)
	if self.state == STATE.Patrol or self.state == STATE.Search then
		self:_setState(STATE.Chase)
	end
end

function EnemyAI:destroy()
	self.destroyed = true
	self:_stopFiring()
	activeEnemies[self] = nil
	enemiesByHumanoid[self.humanoid] = nil

	for _, connection in self.connections do
		connection:Disconnect()
	end
	table.clear(self.connections)

	if self.animationController then
		pcall(function()
			self.animationController:destroy()
		end)
		self.animationController = nil
	end

	if self.character.Parent then
		self.character:Destroy()
	end
end

-- ============================================================================
-- SCHEDULER
-- ============================================================================

-- One Heartbeat connection for every enemy. Each enemy is only thought about when its own interval
-- is due, and each think runs on its own thread because path computation yields -- one enemy waiting
-- on ComputeAsync must not stall the others.
function EnemyAI._ensureScheduler()
	if schedulerConnection then
		return
	end

	schedulerConnection = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for enemy in activeEnemies do
			if enemy.destroyed then
				activeEnemies[enemy] = nil
				continue
			end
			if now < enemy.nextThinkTime or enemy.thinking then
				continue
			end
			if enemy:_farAsleep(now) then -- (looked at again in a second)
				enemy.nextThinkTime = now + 1
				continue
			end

			-- (2026-12-09 afternoon, picker "Instant reactions": a fighting NPC decides FIGHT_THINK_INTERVAL apart)
			local fighting = enemy.state == STATE.Chase or enemy.state == STATE.Attack
			enemy.nextThinkTime = now + (if fighting then Combat.FIGHT_THINK_INTERVAL else Constants.THINK_INTERVAL)
			enemy.thinking = true
			task.spawn(function()
				local ok, err = pcall(function()
					enemy:think(now)
				end)
				enemy.thinking = false
				if not ok then
					warn(`EnemyAI think error: {err}`)
				end
			end)
		end
	end)
end

-- A kill's lines (2026-12-09 afternoon, picker "Callouts and taunts"): an NPC that kills says so now and then, and the
-- nearest of the victim's own side within 40 studs calls it out.
ServerScriptService.Blaster.Events.Eliminated.Event:Connect(function(attacker: unknown, humanoid: unknown)
	if typeof(attacker) == "Instance" and attacker:IsA("Model") then
		Callouts.say(attacker, "Kill", 0.6)
	end
	local victim = enemiesByHumanoid[humanoid :: any]
	if not victim or not victim.rootPart then
		return
	end
	local nearest, best = nil, 40
	for other in activeEnemies do
		if other ~= victim and not other.destroyed and other.state ~= STATE.Dead and other.rootPart
			and other:_faction() == victim:_faction()
		then
			local d = (other.rootPart.Position - victim.rootPart.Position).Magnitude
			if d < best then
				nearest, best = other, d
			end
		end
	end
	if nearest then
		Callouts.say(nearest.character, "Down", 0.5)
	end
end)

-- A single shared Tagged listener routes "you were shot" to the right enemy. Note the attacker may
-- be a Player or an enemy character Model -- the resolver generalized that parameter.
taggedEvent.Event:Connect(function(attacker: Player | Model, humanoid: Humanoid)
	local enemy = enemiesByHumanoid[humanoid]
	if enemy then
		enemy:onDamagedBy(attacker)
	end
end)

-- Every live enemy instance (not destroyed, not dead); police are the ones with config.faction "Police".
function EnemyAI.getLive(): { any }
	local live = {}
	for enemy in activeEnemies do
		if not enemy.destroyed and enemy.state ~= STATE.Dead then
			table.insert(live, enemy)
		end
	end
	return live
end

function EnemyAI.getActiveCount(): number
	local count = 0
	for _ in activeEnemies do
		count += 1
	end
	return count
end

return EnemyAI

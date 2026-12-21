--!strict
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local AnimationPriorities = require(ReplicatedStorage.Modules.AnimationPriorities)
local BlasterConstants = require(ReplicatedStorage.Blaster.Constants)
local CharacterAnimationController = require(ReplicatedStorage.Blaster.Scripts.CharacterAnimationController)
local Combat = require(ReplicatedStorage.Enemy.Combat)
local NpcFire = require(ServerScriptService.Enemy.Scripts.NpcFire) :: any
local Stealth = require(ServerScriptService.Movement.Scripts.Stealth)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController)
local locomotionAnimations = require(ReplicatedStorage.Movement.Scripts.locomotionAnimations)
local templateConfig = require(ReplicatedStorage.Enemy.templateConfig)
local EditRig = require(ServerScriptService.Heist.EditRig)
local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI) :: any
local FarSleep = require(ServerScriptService.Enemy.Scripts.FarSleep)
local Tactics = require(ServerScriptService.Enemy.Scripts.Tactics)
local Rivals = require(ReplicatedStorage.Crew.Rivals)

-- s a guard stays a player's foe (Crew.Rivals.crewMayFightGuard: that player's crew may fight it) after it last had
-- them as its target (2026-12-16, developer: "my crew won't attack ready made polices")
local FOE_HOLD = 10
local function isPlayer(x: any): boolean
	return typeof(x) == "Instance" and x:IsA("Player")
end

local GuardPost = {}
GuardPost.__index = GuardPost

-- The weapon clips of each EnemyTemplates guard (its shoot animation), by guard model.
local animationOf = setmetatable({}, { __mode = "k" })

-- Guards walk (developer, 2026-11-20 morning: the pinned guards "didn't move at all"). A walk is one path per goal,
-- computed off the update thread, then its waypoints in turn; it ends within WALK_ARRIVE studs (flat) of the goal or
-- after WALK_GIVE_UP seconds.
local WALK_ARRIVE = 2
local WALK_GIVE_UP = 10
local PATH_AGENT = { AgentRadius = 2, AgentHeight = 5, AgentCanJump = true }
-- Before a robbery: a beat round the post, a point within PATROL_RADIUS at PATROL_WALK_SPEED, then a pause.
local PATROL_RADIUS = 8
local PATROL_WALK_SPEED = 6
local PATROL_DWELL_MIN, PATROL_DWELL_MAX = 3, 6
-- A beat point needs floor within BEAT_FLOOR_DROP studs under the post's height, else it is skipped (a balcony edge, the pit).
local BEAT_FLOOR_DROP = 6
-- ...and its path keeps within BEAT_LEVEL studs of the post's height (waypoints run about 0.8 over the floor).
local BEAT_LEVEL = 2.5
local floorParams = RaycastParams.new()
floorParams.RespectCanCollide = true
-- A melee guard (Security's Baton) has no use for cover: it goes for its target anywhere within the location's
-- GuardSightRange of its post (its building), and having lost sight of it goes where it was last seen for MELEE_MEMORY
-- seconds before its beat (developer, 2026-11-30: the guard "keep s backing away from me despite them havig a melee
-- weapon"; picker "Cops keep 15 to 40 studs": baton guards chase, back to their beat after 6 s without sight; it used
-- to walk back to the post, facing the robber, whenever the robber was more than 20 studs from it). A gun guard steps
-- back while it fires when its target comes within Tactics.POLICE_MIN_RANGE.
local MELEE_MEMORY = 6
-- During a robbery (developer, 2026-11-20 night: the guards "were stuck in the air and isn't moving. I need them to
-- move around"): with no robber in sight for ENGAGE_HOLD seconds a guard walks a beat ROBBERY_BEAT_RADIUS round its
-- post at its own pace and gives its cover back; a gun guard ending a burst moves to another free cover point with
-- COVER_SHIFT_CHANCE.
local ROBBERY_BEAT_RADIUS = 14
-- A melee guard's swing (2026-12-02, developer: "The security guard has such a huge hitbox"): it starts only with the
-- target within `reach` studs root to root on the flat (the old test, the target within the weapon's 6-stud range of the
-- baton's raised tip, started swings from about 7 studs); its rays run `range` studs from the tip (held about 3 studs
-- over the guard's root and 1.8 in front, measured), over `spread` degrees, `rays` of `radius`.
local GUARD_SWING = { reach = 4, range = 5.5, spread = 8, rays = 3, radius = 0.5 }
local ENGAGE_HOLD = 4
local COVER_SHIFT_CHANCE = 0.4

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- The idle / walk / run clips of a guard that can walk, in the shape EnemyAI:_updateLocomotionAnimation reads (it picks
-- the clip from how far the root travelled between updates, as for every enemy). Nil for an anchored guard.
-- Since 2026-12-19 the template's own clips (EnemyAI.loadClips: its police set, the calm idle and walk, the draw and
-- holster), and the gun away while the guard is passive (developer: "only draw out their guns when they need to (same
-- for security)"; Update: EnemyAI.holsterGun on this table).
local function locomotionOf(guard: Model, humanoid: Humanoid?, walkSpeed: number, weapon: Tool?)
	local root = guard.PrimaryPart
	if not humanoid or not root or root.Anchored then
		return nil
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local tracks, calm, draw = EnemyAI.loadClips(guard, animator :: Animator)
	return { locomotionTracks = tracks, calmTracks = calm, drawTracks = draw, rootPart = root,
		config = { walkSpeed = walkSpeed }, currentLocomotionSet = nil, currentLocomotionTrack = nil,
		weapon = weapon, animationController = animationOf[guard] }
end

-- Pure decisions, unit-testable. Movement quality can only be judged in Play.

function GuardPost.assignCover(guardPosition: Vector3, coverPoints, claimed): (number?, Vector3?)
	local bestIndex, bestPosition, bestDistance = nil, nil, math.huge
	for index, position in ipairs(coverPoints) do
		if not claimed[index] then
			local distance = (position - guardPosition).Magnitude
			if distance < bestDistance then
				bestIndex, bestPosition, bestDistance = index, position, distance
			end
		end
	end
	return bestIndex, bestPosition
end

-- Police and wanted Task 3 fix round 1: a guard shoots only a participant of its location's robbery or a
-- wanted player (WantedStars >= 1); bystanders are left alone, at the Bank and NewsStation alike.
function GuardPost.mayTarget(bank, player): boolean
	return bank:IsParticipant(player) or (player:GetAttribute("WantedStars") or 0) >= 1
end

-- `mayTarget` (optional): candidates it refuses are skipped.
function GuardPost.selectTarget(guardPosition: Vector3, candidates, sightRange: number, mayTarget: ((any) -> boolean)?)
	local best, bestDistance = nil, math.huge
	for _, candidate in ipairs(candidates) do
		if candidate.visible and (mayTarget == nil or mayTarget(candidate.player)) then
			local distance = (candidate.position - guardPosition).Magnitude
			if distance <= sightRange and distance < bestDistance then
				best, bestDistance = candidate.player, distance
			end
		end
	end
	return best
end

-- The designer's requirement is that guards hold their posts until players
-- breach the guard room, then run for cover. `Active` spans the whole 600s
-- heist, so gating on session state alone would send guards to cover before
-- players had even cleared the laser rooms. Proximity to the post is the
-- stand-in for "the door has been opened".
function GuardPost.shouldActivate(postPosition: Vector3, playerPositions, range: number): boolean
	for _, position in ipairs(playerPositions) do
		if (position - postPosition).Magnitude <= range then
			return true
		end
	end
	return false
end

function GuardPost.shouldFire(now: number, lastFired: number?, interval: number): boolean
	if lastFired == nil then return true end
	return (now - lastFired) >= interval
end

-- Heist police and Bank guards (2026-11-20): config.GuardTemplates names ServerStorage.EnemyTemplates rigs by post
-- number, wrapping (the Bank's { "Security", "Police" }: GuardPost1 Security, GuardPost2 Police, ...). Nil without a
-- list (NewsStation keeps GuardTemplate).
function GuardPost.templateFor(markerName: string, templates: { string }?): string?
	if not templates or #templates == 0 then
		return nil
	end
	local n = tonumber(string.match(markerName, "%d+$")) or 1
	return templates[(n - 1) % #templates + 1]
end

-- Clone-from-template rather than resetting a corpse: unragdolling a dead R15
-- rig and rebuilding its Motor6Ds is far more bug-prone than starting fresh.
-- `lift` (config.GuardSpawnLift, default 3 as before): studs above the marker for the template's pivot.
-- GuardTemplate's pivot is at its feet; an EnemyTemplates rig's is its root, 3.2 over its feet.
-- A guard built from `template` (its post's Edit rig, or ServerStorage.EnemyTemplates[name]) the way police are
-- (EnemyRig: look, weapon held, health, nameplate, ragdoll on death; nameplate and EnemyTemplate from the template's
-- name), kept a witness and a guard. Free to walk (2026-11-20 morning): GuardPost drives its walk and its clips.
local function templateSpawn(template: Model, targetCFrame: CFrame, lift: number?): Model?
	local EnemyRig = require(ServerScriptService.Enemy.Scripts.EnemyRig) :: any
	local guard, weapon = EnemyRig.build(template, template.Name)
	if not guard or not weapon then
		return nil
	end
	guard.Name = "Guard"
	CollectionService:AddTag(guard, "Witness")
	guard:SetAttribute("WitnessRole", "Guard")
	;(guard.PrimaryPart :: BasePart).Anchored = false -- an Edit rig stands anchored so it cannot fall before Play takes it
	EnemyRig.place(guard, weapon, targetCFrame + Vector3.new(0, lift or 3, 0), workspace)
	pcall(function()
		local controller = CharacterAnimationController.new(weapon)
		controller:enable()
		animationOf[guard] = controller
	end)
	local humanoid = guard:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.Died:Once(function()
		RagdollController.ragdoll(guard)
	end)
	return guard
end

-- `template` (the post's Edit rig) or `templateName` (config.GuardTemplates: that EnemyTemplates rig) builds a rig;
-- with neither, ServerStorage.GuardTemplate.
local function defaultSpawn(targetCFrame: CFrame, lift: number?, templateName: string?, template: Model?): Model?
	if not template and templateName then
		local templates = ServerStorage:FindFirstChild("EnemyTemplates")
		template = templates and templates:FindFirstChild(templateName) :: any
		if not template then
			warn("[GuardPost] ServerStorage.EnemyTemplates." .. templateName .. " is missing")
			return nil
		end
	end
	if template then
		return templateSpawn(template, targetCFrame, lift)
	end
	local template = ServerStorage:FindFirstChild("GuardTemplate")
	if not template then
		warn("[GuardPost] ServerStorage.GuardTemplate is missing")
		return nil
	end
	local guard = template:Clone()
	guard.Name = "Guard"
	guard:PivotTo(targetCFrame + Vector3.new(0, lift or 3, 0))
	guard.Parent = workspace
	return guard
end

-- Heist police and Bank guards (2026-11-20): a player's hit on a guard (Blaster's Tagged: every shot, swing and
-- bleed tick) provokes it (Provoke). One listener for every post, found by the guard's humanoid.
local postByHumanoid = setmetatable({}, { __mode = "k" })
local listening = false
local function listenForHits()
	if listening then return end
	local blaster = ServerScriptService:FindFirstChild("Blaster")
	local events = blaster and blaster:FindFirstChild("Events")
	local tagged = events and events:FindFirstChild("Tagged")
	if not tagged then return end
	listening = true
	local event = (tagged :: BindableEvent).Event
	event:Connect(function(attacker, humanoid)
		local post = postByHumanoid[humanoid]
		if post and typeof(attacker) == "Instance" and attacker:IsA("Player") then
			post:Provoke(attacker)
		elseif post and typeof(attacker) == "Instance" and attacker:IsA("Model") and attacker:GetAttribute("Faction") == "Crew" then
			-- a player's crew hit it (2026-12-16): it turns on that crew's owner, as if they had shot it themselves
			local owner = Players:GetPlayerByUserId(attacker:GetAttribute("CrewOwner") or 0)
			if owner then
				post:Provoke(owner)
			end
		end
	end)
end

-- The guard behind a humanoid turns on `player` (2026-12-02, PoliceBrain: a player who keeps a gun on a guard).
function GuardPost.provokeGuard(humanoid: Humanoid, player: Player)
	local post = postByHumanoid[humanoid]
	if post then
		post:Provoke(player)
	end
end

local function humanoidOf(player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- Readable gunfights (combat balance, 2026-11-20): a guard's shot is a real shot through the Blaster's ShotResolver
-- from its weapon's muzzle (tracer, flash, sound and impact for everyone, its shoot animation, Tagged, NPC range
-- falloff and level armor), aimed at the target's root inside the shared NPC cone (NpcFire: the template's aim, the
-- focus ramp, the widest cone at a rolling target). Its weapon deals config.GuardDamage (set at spawn) and never runs
-- dry: guards do not reload.
local function shootDefault(post, target)
	local guard = post._guard
	local weapon = guard and guard:FindFirstChildOfClass("Tool")
	local humanoid = humanoidOf(target)
	local root = humanoid and humanoid.RootPart
	if not weapon or not root then return end
	local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
	local from = NpcFire.muzzlePosition(weapon, guard)
	local seed = workspace:GetServerTimeNow()
	local focus = post:_focusSeconds()
	local errorDegrees = NpcFire.errorDegrees(post._aim, (root.Position - from).Magnitude, root, focus, focus)
	local origin = NpcFire.aimOrigin(from, root.Position, errorDegrees, seed)
	weapon:SetAttribute(BlasterConstants.AMMO_ATTRIBUTE, weapon:GetAttribute(BlasterConstants.MAGAZINE_SIZE_ATTRIBUTE) or 1)
	local animation = animationOf[guard]
	if animation then
		pcall(function() animation:playShootAnimation() end)
	end
	local function resolve()
		if guard.Parent then
			ShotResolver.resolveShot({ shooter = guard, weapon = weapon, origin = origin, seed = seed })
		end
	end
	local swingDelay = weapon:GetAttribute(BlasterConstants.SWING_DELAY_ATTRIBUTE)
	if typeof(swingDelay) == "number" and swingDelay > 0 then
		task.delay(swingDelay, resolve)
	else
		resolve()
	end
end

-- The red aim line from the guard's weapon to the target for its wind-up (NpcFire); returns its remover.
local function showTellDefault(post, target): () -> ()
	local guard = post._guard
	return NpcFire.showTell(guard and guard:FindFirstChildOfClass("Tool"), humanoidOf(target))
end

-- config.GuardsAlwaysPosted (NewsStation, police and wanted Task 3, 2026-11-17; the Bank since 2026-11-20): the
-- guard stands at its post from boot, through Idle and Cooldown, and a fresh one replaces it at Rearm; a guard alive
-- at Seal stays. Without the flag guards exist only while a session is Active. A config whose Tags have no
-- HeistCoverPoint gives guards no cover to run to: they hold their posts and fire from there.
function GuardPost.new(marker: BasePart, deps)
	assert(marker and marker:IsA("BasePart"), "GuardPost requires a marker BasePart")
	local self = setmetatable({
		marker = marker,
		config = deps.config,
		bank = deps.bank,
		now = deps.now or function() return workspace:GetServerTimeNow() end,
		spawnGuard = deps.spawnGuard or defaultSpawn,
		onGuardDied = deps.onGuardDied or function() end,
		-- Called once, only after spawnGuard actually returns a guard. HeistServer
		-- wires this to bank:NotifyGuardSpawned() so the guard-clear counter tracks
		-- guards that really exist, not Config.GuardCount.
		onGuardSpawned = deps.onGuardSpawned or function() end,
		-- Combat balance (2026-11-20): shoot(post, target) fires one shot or swing (the visible ShotResolver shot by
		-- default); tokens: the players' shooter tokens (NpcFire's); showTell(post, target) puts up the aim line.
		shoot = deps.shoot or shootDefault,
		tokens = deps.tokens or NpcFire.tokens,
		showTell = deps.showTell or showTellDefault,
		_guard = nil,
		_humanoid = nil,
		_spawnedThisSession = false,
		_deathReported = false,
		_coverTarget = nil,
		_lastFired = nil,
		_activated = false,
		_diedConn = nil,
		-- [Player] = until when a player who hurt this guard is its target (Provoke).
		_provoked = setmetatable({}, { __mode = "k" }),
		-- Combat balance (2026-11-20): the target being fired at, when its sight began (focus) and was last had (a
		-- fresh wind-up after Combat.REACQUIRE_AFTER), the wind-up's end and whether this engagement had one, the
		-- shots left in the burst, the pause after it, a flinch's delay, and the guard's weapon (melee, automatic)
		-- and aim template.
		_target = nil,
		_lastTarget = nil,
		_sightSince = nil,
		_lastSightAt = nil,
		_windupUntil = nil,
		_windupDone = false,
		_hideTell = nil,
		_burstLeft = nil,
		_pauseUntil = -math.huge,
		_shotAfter = -math.huge,
		_flinchedAt = -math.huge,
		_melee = false,
		_automatic = false,
		_aim = nil,
		-- Walking (2026-11-20 morning): the post's Edit rig (its guard's template), the clips EnemyAI's locomotion
		-- update reads, the walk in progress (goal, waypoints, start) or the last one ended, the next patrol leg, and
		-- the template's walk speed.
		_template = nil,
		_loco = nil,
		_walkGoal = nil,
		_walkDone = nil,
		_waypoints = nil,
		_waypointIndex = 1,
		_walkStartedAt = 0,
		_patrolNextAt = -math.huge,
		_walkSpeed = 16,
		-- Smooth facing (2026-11-30): the guard's Facing AlignOrientation, made on first use.
		_facingAO = nil,
	}, GuardPost)
	-- Edit is the truth (developer rule, 2026-11-20): the post's Edit rig is its guard's template, and the post stands
	-- where that rig stands.
	self._template = EditRig.take(marker, if deps.config and deps.config.GuardSpawnLift then deps.config.GuardSpawnLift else 3)
	if self:_alwaysPosted() then
		self:OnSessionStart()
	end
	return self
end

function GuardPost:_alwaysPosted(): boolean
	return self.config ~= nil and self.config.GuardsAlwaysPosted == true
end

function GuardPost:IsAlive(): boolean
	if not self._spawnedThisSession then return false end
	if self._deathReported then return false end
	return self._guard ~= nil and self._guard.Parent ~= nil
end

function GuardPost:OnSessionStart()
	if self._spawnedThisSession then
		-- Heist police and Bank guards (2026-11-20): an always-posted guard meets each robbery whole.
		-- BankInstance:TryStart zeroed the guard count, so a standing guard is counted again and a dead one is
		-- replaced now: the Bank's guard-room gate opens when this session's guards fall.
		if self:_alwaysPosted() and self.bank:GetState() == "Active" then
			if self:IsAlive() then
				local ok, err = pcall(self.onGuardSpawned)
				if not ok then warn("[GuardPost] onGuardSpawned failed: " .. tostring(err)) end
			else
				self:_respawn()
			end
		end
		return
	end
	self._spawnedThisSession = true
	self._deathReported = false
	self._lastFired = nil

	local templateName = self.config and GuardPost.templateFor(self.marker.Name, self.config.GuardTemplates)
	local guard = self.spawnGuard(self.marker.CFrame, self.config and self.config.GuardSpawnLift, templateName, self._template)
	self._guard = guard
	if not guard then return end

	local ok, err = pcall(self.onGuardSpawned)
	if not ok then warn("[GuardPost] onGuardSpawned failed: " .. tostring(err)) end

	-- Combat balance (2026-11-20): what the guard holds decides how it fights (a melee weapon swings within reach, a
	-- gun fires like every NPC shooter); its hits deal config.GuardDamage; it aims with its template's cone.
	local weapon = guard:FindFirstChildOfClass("Tool")
	self._melee = weapon ~= nil and weapon:GetAttribute(BlasterConstants.MELEE_HIT_EFFECT_ATTRIBUTE) ~= nil
	self._automatic = weapon ~= nil
		and weapon:GetAttribute(BlasterConstants.FIRE_MODE_ATTRIBUTE) == BlasterConstants.FIRE_MODE.AUTO
	self._aim = templateConfig.read(guard).aim
	self._windupDone, self._lastTarget, self._pauseUntil = false, nil, -math.huge
	if weapon and self.config and typeof(self.config.GuardDamage) == "number" then
		weapon:SetAttribute(BlasterConstants.DAMAGE_ATTRIBUTE, self.config.GuardDamage)
	end
	-- A guard's swing is short and narrow (2026-12-02, picker "Baton hits me from too far"): GUARD_SWING, not the
	-- player's baton (6 rays over 20 degrees, 6 studs past its tip).
	if weapon and self._melee then
		weapon:SetAttribute(BlasterConstants.RANGE_ATTRIBUTE, GUARD_SWING.range)
		weapon:SetAttribute(BlasterConstants.SPREAD_ATTRIBUTE, GUARD_SWING.spread)
		weapon:SetAttribute(BlasterConstants.RAYS_PER_SHOT_ATTRIBUTE, GUARD_SWING.rays)
		weapon:SetAttribute(BlasterConstants.RAY_RADIUS_ATTRIBUTE, GUARD_SWING.radius)
	end

	self._humanoid = guard:FindFirstChildOfClass("Humanoid")
	-- Its clips follow its feet, and it walks a beat round the post until it is needed.
	self._walkGoal, self._walkDone, self._waypoints, self._patrolNextAt = nil, nil, nil, -math.huge
	self._walkSpeed = if self._humanoid then self._humanoid.WalkSpeed else 16
	local locoOk, loco = pcall(locomotionOf, guard, self._humanoid, self._walkSpeed, weapon)
	self._loco = if locoOk then loco else nil
	if self._humanoid then
		self._diedConn = self._humanoid.Died:Connect(function()
			self:_handleDeath()
		end)
		postByHumanoid[self._humanoid] = self
		listenForHits()
	end
end

function GuardPost:_handleDeath()
	if self._deathReported then return end
	self._deathReported = true
	self:_track(nil)
	self._diedAt = self.now()
	local ok, err = pcall(self.onGuardDied)
	if not ok then warn("[GuardPost] onGuardDied failed: " .. tostring(err)) end
end

-- Engaged where the place has cover: claim the nearest free HeistCoverPoint once and walk there.
function GuardPost:_moveToCover()
	if not self._guard or not self._humanoid then return end
	local root = self._guard.PrimaryPart
	if not root then return end
	if not self.config.Tags.HeistCoverPoint then return end -- no cover here: hold the post
	if root.Anchored then return end -- a body that cannot move holds its post

	if self._coverTarget == nil then
		-- ONE GetTagged call, held in `markers`, and every index derived from it.
		-- CollectionService:GetTagged returns instances in unspecified order, so
		-- calling it twice and indexing the second result with an index computed
		-- from the first can claim the WRONG cover point.
		local markers = CollectionService:GetTagged(self.config.Tags.HeistCoverPoint)
		local points, claimed = {}, {}
		for i, marker in ipairs(markers) do
			points[i] = marker.Position
			if marker:GetAttribute("ClaimedBy") ~= nil then
				claimed[i] = true
			end
		end
		local index, position = GuardPost.assignCover(root.Position, points, claimed)
		if not position then return end
		self._coverTarget = position
		markers[index]:SetAttribute("ClaimedBy", self.marker.Name)
	end
	self:_walkTo(self._coverTarget, true)
end

-- Gives this guard's cover point back (it claims one again when it next engages).
function GuardPost:_releaseCover()
	if self._coverTarget == nil then return end
	self._coverTarget = nil
	local coverTag = self.config.Tags.HeistCoverPoint
	for _, marker in ipairs(if coverTag then CollectionService:GetTagged(coverTag) else {}) do
		if marker:GetAttribute("ClaimedBy") == self.marker.Name then
			marker:SetAttribute("ClaimedBy", nil)
		end
	end
end

-- After a burst: on to the nearest other free cover point, if there is one.
function GuardPost:_shiftCover()
	local old = self._coverTarget
	local coverTag = self.config.Tags.HeistCoverPoint
	local root = self._guard and self._guard.PrimaryPart
	if old == nil or not coverTag or not root then return end
	local markers = CollectionService:GetTagged(coverTag) -- one call, indices from it (see _moveToCover)
	local points, claimed = {}, {}
	for i, marker in ipairs(markers) do
		points[i] = marker.Position
		claimed[i] = marker:GetAttribute("ClaimedBy") ~= nil or marker.Position == old
	end
	local index, position = GuardPost.assignCover(root.Position, points, claimed)
	if not position then return end
	self:_releaseCover()
	self._coverTarget = position
	markers[index]:SetAttribute("ClaimedBy", self.marker.Name)
	self:_walkTo(position, true)
end

-- Starts a walk to `goal`; a no-op while already walking there or once the last walk there has ended (so a guard in
-- cover computes no more paths). The path is computed on its own thread; with none the guard goes straight at the
-- goal when `straight`, else the walk ends.
function GuardPost:_walkTo(goal: Vector3, straight: boolean)
	local root = self._guard and self._guard.PrimaryPart
	if not root or root.Anchored or not self._humanoid then return end
	if self._walkGoal == goal or self._walkDone == goal then return end
	self._walkGoal, self._walkDone, self._waypoints = goal, nil, nil
	self._walkStartedAt = self.now()
	task.spawn(function()
		local path = PathfindingService:CreatePath(PATH_AGENT)
		local ok = pcall(function() path:ComputeAsync(root.Position, goal) end)
		if self._walkGoal ~= goal then return end -- a newer walk since
		if ok and path.Status == Enum.PathStatus.Success and not straight then
			-- a beat stays on its post's floor (2026-12-03): the nav mesh ran the casino guards' beats over the couches, the
			-- plant pots and the divider walls' tops, and off the balcony to the lounge below, where they stood for good
			local y = self.marker.Position.Y
			for _, waypoint in path:GetWaypoints() do
				if math.abs(waypoint.Position.Y - y) > BEAT_LEVEL then
					self:_endWalk()
					return
				end
			end
		end
		if ok and path.Status == Enum.PathStatus.Success then
			self._waypoints, self._waypointIndex = path:GetWaypoints(), 2
		elseif straight then
			self._waypoints, self._waypointIndex = { { Position = goal, Action = Enum.PathWaypointAction.Walk } } :: any, 1
		else
			self:_endWalk()
		end
	end)
end

function GuardPost:_endWalk()
	self._walkDone, self._walkGoal, self._waypoints = self._walkGoal, nil, nil
end

-- One update of the walk in progress: on to the next waypoint within WALK_ARRIVE. True once there is no walk (it
-- reached its goal, gave up after WALK_GIVE_UP, or ran out of waypoints).
function GuardPost:_stepWalk(now: number): boolean
	local goal = self._walkGoal
	local root = self._guard and self._guard.PrimaryPart
	if not goal or not root or not self._humanoid then return true end
	if flatDistance(root.Position, goal) <= WALK_ARRIVE or now - self._walkStartedAt > WALK_GIVE_UP then
		self:_endWalk()
		return true
	end
	local waypoints = self._waypoints
	if not waypoints then return false end -- the path is still being computed
	local waypoint = waypoints[self._waypointIndex]
	while waypoint and flatDistance(root.Position, waypoint.Position) <= WALK_ARRIVE do
		self._waypointIndex += 1
		waypoint = waypoints[self._waypointIndex]
	end
	if not waypoint then
		self:_endWalk()
		return true
	end
	if waypoint.Action == Enum.PathWaypointAction.Jump then
		self._humanoid.Jump = true
	end
	self._humanoid:MoveTo(waypoint.Position)
	return false
end

function GuardPost:_pace(speed: number)
	if self._humanoid then self._humanoid.WalkSpeed = speed end
	if self._loco then self._loco.config.walkSpeed = speed end
end

-- Before a robbery, with no provocation running (developer picker, 2026-11-20 morning): a beat round the post at
-- PATROL_WALK_SPEED, to a point within PATROL_RADIUS, then a pause of PATROL_DWELL_MIN to MAX seconds; a point with
-- no path is skipped.
function GuardPost:_patrol(now: number, radius: number?, speed: number?)
	self:_pace(speed or PATROL_WALK_SPEED)
	if self._walkGoal then
		if self:_stepWalk(now) then
			self._patrolNextAt = now + PATROL_DWELL_MIN + math.random() * (PATROL_DWELL_MAX - PATROL_DWELL_MIN)
		end
		return
	end
	-- Personal space (2026-12-05 evening, the criminals' overheads merged: rigs pass through each other): a guard that
	-- stops within 2.2 studs of another enemy or guard walks on now instead of standing inside it.
	if now < self._patrolNextAt and now >= (self._spaceAt or 0) then
		self._spaceAt = now + 0.5
		local root = self._guard and self._guard:FindFirstChild("HumanoidRootPart")
		if root then
			for _, other in CollectionService:GetTagged("Enemy") do
				local otherRoot = other ~= self._guard and other:FindFirstChild("HumanoidRootPart")
				if otherRoot then
					local off = otherRoot.Position - root.Position
					if Vector3.new(off.X, 0, off.Z).Magnitude < 2.2 and math.abs(off.Y) < 3 then
						self._patrolNextAt = now
						break
					end
				end
			end
		end
	end
	if now < self._patrolNextAt then return end
	self._patrolNextAt = now + PATROL_DWELL_MAX -- the wait when this leg's path fails
	local angle, distance = math.random() * 2 * math.pi, (radius or PATROL_RADIUS) * math.sqrt(math.random())
	local point = self.marker.Position + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
	-- the post's own floor only (2026-12-03): a point past a balcony edge pathed the casino's upstairs guards down to the
	-- lounge, where they stood under their post for good and blocked the visitors' only way to the south couches
	floorParams.FilterDescendantsInstances = { self._guard }
	if not workspace:Raycast(point + Vector3.new(0, 3, 0), Vector3.new(0, -3 - BEAT_FLOOR_DROP, 0), floorParams) then return end
	self:_walkTo(point, false)
end

-- A melee guard goes straight for its target (in sight) while the target stays within its sight range of the post
-- (its building); further out it goes back to the post.
function GuardPost:_chase(candidates, target)
	for _, candidate in ipairs(candidates) do
		if candidate.player == target and flatDistance(candidate.position, self.marker.Position) <= (self.config.GuardSightRange or 120) then
			self._walkGoal, self._walkDone, self._waypoints = nil, nil, nil
			self._lastSeenPosition = candidate.position
			if self._humanoid then self._humanoid:MoveTo(candidate.position) end
			return
		end
	end
	self._lastSeenPosition = nil
	self:_walkTo(self.marker.Position, true)
	self:_stepWalk(self.now())
end

-- A gun guard's target within Tactics.POLICE_MIN_RANGE: it steps straight back, facing it (and still firing).
function GuardPost:_stepBack(candidates, target): boolean
	local root = self._guard and self._guard.PrimaryPart
	if not root or root.Anchored or not self._humanoid then return false end
	for _, candidate in ipairs(candidates) do
		if candidate.player == target and flatDistance(candidate.position, root.Position) < Tactics.POLICE_MIN_RANGE then
			self._walkGoal, self._walkDone, self._waypoints = nil, nil, nil
			self._humanoid:MoveTo(Tactics.backOffPoint(root.Position, candidate.position))
			return true
		end
	end
	return false
end

function GuardPost:_candidates()
	local root = self._guard and self._guard.PrimaryPart
	if not root then return {} end
	local candidates = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if playerRoot and humanoid and humanoid.Health > 0 then
			-- The shared line of sight (2026-11-20 night): a plain ray stopped at the vault's invisible zone boxes, so a
			-- guard never saw a robber across them; ShotResolver's (castRays) passes them, as every shot does.
			local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
			local direction = playerRoot.Position - root.Position
			local clear = ShotResolver.hasLineOfSight(self._guard, root.Position, humanoid)
			table.insert(candidates, {
				player = player,
				position = playerRoot.Position,
				-- crouch stealth (2026-11-20): a crouched or hidden player is seen only within its StealthRange
				visible = clear and direction.Magnitude <= Stealth.noticeRange(character, math.huge),
			})
		end
	end
	return candidates
end

-- Fix round 1: a posted guard dead while no session is Active is back at its post GuardRespawnSeconds after
-- it died (otherwise a guard killed between robberies would stay dead until the next Rearm).
function GuardPost:_respawnIfDue()
	if not self:_alwaysPosted() or not self._deathReported or not self._diedAt then return end
	if self.now() - self._diedAt < (self.config.GuardRespawnSeconds or math.huge) then return end
	self:_respawn()
end

-- A fresh guard at the post now.
function GuardPost:_respawn()
	self:_despawn()
	self._spawnedThisSession = false
	self._diedAt = nil
	self._activated = false
	self:OnSessionStart()
end

-- Turn the guard (anchored: it never turns by itself) toward the target it fires at. A target straight above or
-- below is not faced (CFrame.lookAt would be NaN), nor one it already faces within FACE_TOLERANCE (each PivotTo
-- replicates every part of the rig; review minor).
-- Smooth facing (2026-11-30, developer: the casino guards "were not moving smoothly"): a guard that can walk turns
-- toward its target through a Facing AlignOrientation over a few frames, with AutoRotate off, as enemies do
-- (EnemyAI, 2026-11-20); the old PivotTo snapped it 10 times a second against AutoRotate. An anchored guard still
-- snaps (it has no physics to turn).
local FACE_TOLERANCE = math.cos(math.rad(2))
function GuardPost:_facingConstraint(): AlignOrientation?
	local root = self._guard and self._guard.PrimaryPart
	if not root or root.Anchored or not self._humanoid then return nil end
	local ao = self._facingAO
	if ao and ao.Parent == root then return ao end
	local attachment = Instance.new("Attachment")
	attachment.Name = "FacingAttachment"
	attachment.Parent = root
	ao = Instance.new("AlignOrientation")
	ao.Name = "Facing"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = attachment
	ao.Responsiveness = 30
	ao.MaxTorque = math.huge
	ao.Enabled = false
	ao.Parent = root
	self._facingAO = ao
	return ao
end

-- Back to turning with the walk (no target, moving, dead: an enabled Facing would hold a ragdoll upright).
function GuardPost:_releaseFacing()
	local ao = self._facingAO
	if ao and ao.Enabled then
		ao.Enabled = false
		if self._humanoid then self._humanoid.AutoRotate = true end
	end
end

function GuardPost:_face(candidates, target)
	for _, candidate in ipairs(candidates) do
		if candidate.player == target then
			local pivot = self._guard:GetPivot()
			local flat = Vector3.new(candidate.position.X, pivot.Position.Y, candidate.position.Z)
			local offset = flat - pivot.Position
			if offset.Magnitude <= 0.1 then return end
			local ao = self:_facingConstraint()
			if ao then
				ao.CFrame = CFrame.lookAt(Vector3.zero, offset)
				if not ao.Enabled then
					ao.Enabled = true
					self._humanoid.AutoRotate = false
				end
			elseif pivot.LookVector:Dot(offset.Unit) < FACE_TOLERANCE then
				self._guard:PivotTo(CFrame.lookAt(pivot.Position, flat))
			end
			return
		end
	end
end

-- Combat balance (2026-11-20): the guard's hold on its target. A new target (or the same one back after more than
-- Combat.REACQUIRE_AFTER out of sight) needs a fresh wind-up; focus counts from when sight began; losing the target
-- gives its shooter token back and takes the aim line down.
function GuardPost:_track(target, now: number?)
	if target == self._target then
		if target then self._lastSightAt = now end
		return
	end
	if self._target then self.tokens:release(self._target, self) end
	if not target then self:_releaseFacing() end
	self._burstLeft = nil
	self._windupUntil = nil
	self:_endTell()
	if target then
		if target ~= self._lastTarget or (now :: number) - (self._lastSightAt or -math.huge) > Combat.REACQUIRE_AFTER then
			self._windupDone = false
		end
		self._sightSince = now
		self._lastTarget, self._lastSightAt = target, now
	end
	self._target = target
	-- Takedowns and faces (2026-11-21): whether the guard has a target, as EnemyAI publishes it.
	if self._guard then
		self._guard:SetAttribute("Aware", if target then true else nil)
	end
end

function GuardPost:_endTell()
	if self._hideTell then
		self._hideTell()
		self._hideTell = nil
	end
end

function GuardPost:_focusSeconds(): number
	return if self._sightSince then self.now() - self._sightSince else 0
end

-- A gun guard fires like every NPC shooter: with one of its target's shooter tokens (NpcFire), after the wind-up
-- with the aim line (Combat.reactionTime) before its first shot at a fresh target, in bursts of Combat.burstShots
-- shots GuardFireInterval apart (_shotFired), then the token goes back for Combat.burstPause.
function GuardPost:_ready(target, now: number): boolean
	if now < self._pauseUntil or not self.tokens:acquire(target, self) then return false end
	if self._windupDone then return true end
	if not self._windupUntil then
		self._windupUntil = now + Combat.reactionTime(self._automatic)
		self._hideTell = self.showTell(self, target)
	end
	if now < self._windupUntil then return false end
	self._windupDone = true
	self._windupUntil = nil
	self:_endTell()
	self._lastFired = nil
	return true
end

function GuardPost:_shotFired(target, now: number)
	self._burstLeft = (self._burstLeft or Combat.burstShots()) - 1
	if self._burstLeft <= 0 then
		self._burstLeft = nil
		self.tokens:release(target, self)
		self._pauseUntil = now + Combat.burstPause()
		if not self._melee and math.random() < COVER_SHIFT_CHANCE then
			self:_shiftCover()
		end
	end
end

function GuardPost:_fire(target)
	local ok, err = pcall(self.shoot, self, target)
	if not ok then warn("[GuardPost] shot failed: " .. tostring(err)) end
end

-- A melee guard's reach: the target's root within GUARD_SWING.reach of its own root on the flat (2026-12-02).
function GuardPost:_inReach(target): boolean
	local weapon = self._guard and self._guard:FindFirstChildOfClass("Tool")
	local own = self._guard and self._guard:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = humanoidOf(target)
	local root = humanoid and humanoid.RootPart
	if not weapon or not root or not own then return false end
	local offset = root.Position - own.Position
	return Vector3.new(offset.X, 0, offset.Z).Magnitude <= GUARD_SWING.reach
end

-- Still staggered by a stun (ShotResolver's StunnedUntil, os.clock), or within GuardFireInterval of getting up.
function GuardPost:_staggered(target): boolean
	local humanoid = humanoidOf(target)
	local root = humanoid and humanoid.RootPart
	local stunnedUntil = root and root:GetAttribute("StunnedUntil")
	return typeof(stunnedUntil) == "number" and os.clock() < stunnedUntil + self.config.GuardFireInterval
end

-- No player near enough to keep a passive guard awake (FarSleep). A method so the specs, whose posts stand far from
-- every player, can stand one near.
function GuardPost:_farAway(at: Vector3, asleep: boolean): boolean
	return FarSleep.want(at, asleep)
end

function GuardPost:Update()
	local active = self.bank:GetState() == "Active"
	if not active then
		self:_respawnIfDue()
	end
	if not self:IsAlive() then return end
	local root = self._guard.PrimaryPart
	if not root then return end
	if self._guard:GetAttribute("TakenDown") then return end -- held in a takedown (Finishers, 2026-11-21)
	local now = self.now()
	-- Guard pay (developer, 2026-11-20 morning): XP, cash, spraypaint and quest credit only for a guard killed during a
	-- robbery (CashService, LevelingService, QuestService and SpraypaintService skip a NoKillReward body).
	local unpaid = if active then nil else true
	if self._guard:GetAttribute("NoKillReward") ~= unpaid then
		self._guard:SetAttribute("NoKillReward", unpaid)
	end
	if self._loco then
		EnemyAI._updateLocomotionAnimation(self._loco) -- idle / walk / run from how far it moved since the last update
	end

	-- Outside a robbery a guard is passive unless a player hurt it (heist police and Bank guards, 2026-11-20); passive,
	-- it walks its beat.
	local passive = not active and not self:_anyProvoked() and not self:_anyWantedNear()
	if self._loco and not self._melee then
		EnemyAI.holsterGun(self._loco, passive) -- (a baton stays in hand)
	end
	if passive then
		self:_track(nil)
		-- Far sleep (2026-12-17 night, picker "Fewer NPCs far away"; Enemy.Scripts.FarSleep): a passive guard with no
		-- player near stands anchored, off its beat, until one comes (or it is hurt)
		local asleep = FarSleep.asleep(root)
		if self._humanoid and self:_farAway(root.Position, asleep) then
			if not asleep then
				self:_endWalk()
				FarSleep.sleep(root, self._humanoid)
			end
			if FarSleep.asleep(root) then
				return
			end
		elseif asleep then
			FarSleep.wake(root)
		end
		self:_patrol(now)
		return
	end
	if FarSleep.asleep(root) then -- (a robbery, a provocation or a wanted player near: awake at once)
		FarSleep.wake(root)
	end
	local candidates = self:_candidates()

	-- Hold fire until a player is actually near. See shouldActivate.
	if not self._activated then
		local positions = {}
		for _, candidate in ipairs(candidates) do
			table.insert(positions, candidate.position)
		end
		if GuardPost.shouldActivate(self.marker.Position, positions, self.config.GuardActivationRange) then
			self._activated = true
		end
	end

	local target = if self._activated
		then GuardPost.selectTarget(root.Position, candidates, self.config.GuardSightRange, function(player)
			return GuardPost.mayTarget(self.bank, player) or self:_isProvokedBy(player)
		end)
		else nil
	self:_track(target, now)
	if isPlayer(target) and self._guard then
		Rivals.markGuardFoe(self._guard, target.UserId, FOE_HOLD) -- (it fights them: their crew may fight it back)
	end

	-- No robber in sight for ENGAGE_HOLD (2026-11-20 night): a beat round the post at its own pace, cover given back.
	if not target and now - (self._lastSightAt or -math.huge) >= (if self._melee then MELEE_MEMORY else ENGAGE_HOLD) then
		self._lastSeenPosition = nil
		self:_releaseCover()
		self:_patrol(now, ROBBERY_BEAT_RADIUS, self._walkSpeed)
		return
	end
	self:_pace(self._walkSpeed)

	-- Engaged (developer picker, 2026-11-20 morning): a gun guard runs for cover at once (back to its post where the
	-- place has none); a melee guard goes for its target below.
	local backingUp = false
	if not self._melee then
		backingUp = target ~= nil and self:_stepBack(candidates, target)
	end
	if not self._melee and not backingUp then
		if self.config.Tags.HeistCoverPoint then
			self:_moveToCover()
		else
			self:_walkTo(self.marker.Position, true)
		end
		self:_stepWalk(now)
	end

	if self._melee then
		-- Combat balance (2026-11-20): a guard holding a melee weapon (Security's Baton) strikes only within its
		-- weapon's reach (turned toward the target first: reach is measured from the muzzle), and not at a target
		-- still staggered by its last strike. No token, no aim line. Out of reach it closes in (_chase).
		if not target then
			-- lost sight: where the target was last seen, for MELEE_MEMORY (then the beat above)
			self:_walkTo(self._lastSeenPosition or self.marker.Position, true)
			self:_stepWalk(now)
			return
		end
		self:_face(candidates, target)
		if not self:_inReach(target) then
			self:_chase(candidates, target)
			return
		end
		if self:_staggered(target) then return end
		if not GuardPost.shouldFire(now, self._lastFired, self.config.GuardFireInterval) then return end
		self._lastFired = now
		self:_fire(target)
		return
	end
	if not target then return end

	-- A gun guard fires standing, not while it runs for cover (and turns with its walk meanwhile).
	if not backingUp and self._loco and self._loco.currentLocomotionSet ~= nil and self._loco.currentLocomotionSet ~= "idle" then
		self:_releaseFacing()
		return
	end
	self:_face(candidates, target)
	if not self:_ready(target, now) then return end
	if now < self._shotAfter or not GuardPost.shouldFire(now, self._lastFired, self.config.GuardFireInterval) then return end
	self._lastFired = now
	self:_fire(target)
	self:_shotFired(target, now)
end

-- Heist layers 2026-11-17: engage at once, as if a player had come within GuardActivationRange.
-- Targeting (mayTarget, sight range, line of sight) is unchanged. No-op when the guard is dead.
function GuardPost:Alert()
	if not self:IsAlive() then return end
	self._activated = true
end

-- Heist police and Bank guards (2026-11-20): a player who hurt this guard is its target for GuardProvokeSeconds
-- after the hit (also outside a session, when it is otherwise passive), and it engages at once, as after Alert().
-- No-op when the guard is dead.
function GuardPost:Provoke(player)
	if not self:IsAlive() then return end
	local now = self.now()
	self._provoked[player] = now + (self.config.GuardProvokeSeconds or 0)
	self._activated = true
	if isPlayer(player) and self._guard then
		Rivals.markGuardFoe(self._guard, player.UserId, math.max(self.config.GuardProvokeSeconds or 0, FOE_HOLD))
	end
	-- Combat balance (2026-11-20): the hit makes it flinch like every NPC shooter (Combat.FLINCH_*), at most once per
	-- Combat.FLINCH_COOLDOWN.
	if now - self._flinchedAt < Combat.FLINCH_COOLDOWN then return end
	self._flinchedAt = now
	if self._sightSince then
		self._sightSince = math.min(now, self._sightSince + Combat.FLINCH_FOCUS_SETBACK)
	end
	self._shotAfter = now + Combat.FLINCH_SHOT_DELAY
end

function GuardPost:_isProvokedBy(player): boolean
	local untilTime = self._provoked[player]
	return untilTime ~= nil and self.now() < untilTime
end

-- Is a provocation still running? Spent ones are dropped.
-- A wanted player (WantedStars >= 1) alive within the guard's sight range of its post (2026-12-02, developer: "When I
-- have wanted stars and I go to police at the casino or news station, the police there won't target me"): outside a
-- robbery a posted guard was passive unless hurt, so `mayTarget`'s wanted rule never ran there.
function GuardPost:_anyWantedNear(): boolean
	local range = self.config.GuardSightRange or 120
	for _, player in Players:GetPlayers() do
		if (player:GetAttribute("WantedStars") or 0) >= 1 then
			local character = player.Character
			local playerRoot = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if playerRoot and humanoid and humanoid.Health > 0
				and flatDistance(playerRoot.Position, self.marker.Position) <= range then
				return true
			end
		end
	end
	return false
end

function GuardPost:_anyProvoked(): boolean
	local now = self.now()
	for player, untilTime in self._provoked do
		if now < untilTime then return true end
		self._provoked[player] = nil
	end
	return false
end

function GuardPost:_despawn()
	table.clear(self._provoked)
	self:_track(nil)
	if self._diedConn then
		self._diedConn:Disconnect()
		self._diedConn = nil
	end
	if self._guard then
		self._guard:Destroy()
		self._guard = nil
	end
	self._humanoid = nil
end

-- Stage 1: guards leave the world when the session seals.
function GuardPost:Seal()
	if self:_alwaysPosted() and self:IsAlive() then return end
	self:_despawn()
end

-- Stage 2: allow a fresh guard for the next session (an always-posted one stands
-- again at once).
function GuardPost:Rearm()
	self:_despawn()
	self._spawnedThisSession = false
	self._deathReported = false
	self._coverTarget = nil
	self._lastFired = nil
	self._activated = false
	self._walkGoal, self._walkDone, self._waypoints = nil, nil, nil
	local coverTag = self.config.Tags.HeistCoverPoint
	for _, marker in ipairs(if coverTag then CollectionService:GetTagged(coverTag) else {}) do
		if marker:GetAttribute("ClaimedBy") == self.marker.Name then
			marker:SetAttribute("ClaimedBy", nil)
		end
	end
	if self:_alwaysPosted() then
		self:OnSessionStart()
	end
end

function GuardPost:Destroy()
	self:_despawn()
end

return GuardPost

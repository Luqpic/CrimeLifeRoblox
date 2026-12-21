-- One ragdoll implementation, used by both player deaths and AI enemy deaths.
--
-- HOW THESE RIGS ACTUALLY WORK, because it decides the whole approach:
--
-- Both the player's avatar and the runtime-built enemy rig are modern R15. They contain NO Motor6D
-- joints at all. Instead each of the 15 joints is an AnimationConstraint (which drives the pose from
-- animation), and 14 of those 15 joints ALREADY have a BallSocketConstraint alongside them with
-- sensible limits authored in (elbows 20 degrees, knees 5, neck 45, and so on).
--
-- So ragdolling is not a matter of converting Motor6Ds into physics constraints -- the physics
-- constraints are already there and enabled. It is a matter of taking the ANIMATION away, by
-- disabling the AnimationConstraints, at which point the BallSockets are the only thing left holding
-- the joints and the body goes limp.
--
-- Note also what this module does NOT do: it never converts Motor6D joints, because these rigs have
-- none. That means a Tool's auto-created grip joint (RightGrip/LeftGrip) is inherently untouched --
-- there is no generic "convert every Motor6D" pass for it to be caught by. An equipped weapon stays
-- rigidly attached to the hand and passively follows the ragdolled arm, which is what we want.
--
-- The one exception is `Root` (HumanoidRootPart -> LowerTorso): it is the single joint of the 15
-- with no BallSocketConstraint counterpart, so with nothing holding it the torso drifts free of the
-- root part and the character visibly comes apart (measured: LowerTorso 4.6 studs from the root,
-- Head 6.6). Simply leaving that one AnimationConstraint enabled is NOT enough -- the engine's own
-- death handling disables the AnimationConstraints too, so it gets switched off from under us. A
-- real WeldConstraint is created for that joint instead, which nothing else touches.
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local RagdollController = {}

-- Marks a character as already ragdolled, so a second Died signal or a double call is a no-op.
local RAGDOLLED_ATTRIBUTE = "IsRagdolled"
-- Set while a non-player character plays its get-up clip (see getUp below).
local GETTING_UP_ATTRIBUTE = "GettingUp"
RagdollController.GETTING_UP_ATTRIBUTE = GETTING_UP_ATTRIBUTE
local WALK_BASELINE = require(game:GetService("ReplicatedStorage"):WaitForChild("Movement"):WaitForChild("Constants")).WALK_SPEED_BASELINE
-- The part the HumanoidRootPart is welded to; see the note about the Root joint above.
local STRUCTURAL_PART_NAME = "LowerTorso"

-- Ragdolled limbs go into their own collision group that does not collide with itself.
--
-- A character rig's limbs genuinely overlap each other -- measured 31 overlapping body-part pairs on
-- a rig at the moment of death. While alive that does not matter, because the joints hold everything
-- rigid. The instant the pose is handed to physics, every one of those overlaps becomes a collision
-- the solver has to push apart. The rig's own 19 NoCollisionConstraints only cover directly adjacent
-- pairs, leaving the rest to fight: the corpse never came to rest, twitching between 0.4 and 3.8
-- studs/s indefinitely. Bodies still collide with the world, and bullets still hit them, because
-- only Ragdoll-vs-Ragdoll is switched off.
local RAGDOLL_COLLISION_GROUP = "Ragdoll"
RagdollController.CORPSE_GROUP = "Corpse"
local collisionGroupReady = false

-- A limp body never leans on the living (2026-12-18, developer: "When I die, the player just hangs rather than ragdoll to
-- the ground"): a player's crew follows a step behind, and the dead body fell onto it and stayed propped up at 30 to 48
-- degrees (Ragdoll collided with EnemyCharacter and Players). Limp bodies pass through living NPCs and players (players
-- already walked through corpses on their own screens, CorpseClient) and still land on the floor and the props. Set
-- once each group exists (they register at their own scripts' start).
local LIVING_GROUPS = { "EnemyCharacter", "Players" }
local livingDone = false
local function separateFromLiving()
	if livingDone or not RunService:IsServer() then
		return
	end
	local all = true
	for _, group in LIVING_GROUPS do
		if PhysicsService:IsCollisionGroupRegistered(group) then
			pcall(PhysicsService.CollisionGroupSetCollidable, PhysicsService, RAGDOLL_COLLISION_GROUP, group, false)
		else
			all = false
		end
	end
	-- the Corpse group (a client's own view of a body) is off with players only: see ensureCollisionGroup
	if PhysicsService:IsCollisionGroupRegistered("Players") and PhysicsService:IsCollisionGroupRegistered(RagdollController.CORPSE_GROUP) then
		pcall(PhysicsService.CollisionGroupSetCollidable, PhysicsService, RagdollController.CORPSE_GROUP, "Players", false)
	end
	livingDone = all
end

local function ensureCollisionGroup(): boolean
	if collisionGroupReady then
		separateFromLiving()
		return true
	end
	-- Collision groups are a server-side registry; a client has nothing to register.
	if not RunService:IsServer() then
		return false
	end

	local ok = pcall(function()
		-- Registering twice throws, and this may well already exist from a previous call.
		if not PhysicsService:IsCollisionGroupRegistered(RAGDOLL_COLLISION_GROUP) then
			PhysicsService:RegisterCollisionGroup(RAGDOLL_COLLISION_GROUP)
		end
		PhysicsService:CollisionGroupSetCollidable(RAGDOLL_COLLISION_GROUP, RAGDOLL_COLLISION_GROUP, false)
		-- CorpseClient puts a dead body's parts in this group on its own screen only (a client-side CanCollide does not
		-- hold: the Humanoid writes its torso's back every step): players walk through it there. It meets the floor
		-- (Default) since 2026-12-19: it was off with Default when players were in Default, and a body piece whose
		-- physics a player's screen ran (a cut, a weld or a dropped gun after the ragdoll hands a piece back to automatic
		-- ownership) fell through the world there (developer: "Soemtimes killing a civilian or enemy and decpaitate
		-- their limb, tehy would no clip and drop to bewlo teh world"). Players are in their own group (VehicleService).
		if not PhysicsService:IsCollisionGroupRegistered(RagdollController.CORPSE_GROUP) then
			PhysicsService:RegisterCollisionGroup(RagdollController.CORPSE_GROUP)
		end
		PhysicsService:CollisionGroupSetCollidable(RagdollController.CORPSE_GROUP, "Default", true)
		if PhysicsService:IsCollisionGroupRegistered("Players") then
			PhysicsService:CollisionGroupSetCollidable(RagdollController.CORPSE_GROUP, "Players", false)
		end
		PhysicsService:CollisionGroupSetCollidable(RagdollController.CORPSE_GROUP, RagdollController.CORPSE_GROUP, false)
		PhysicsService:CollisionGroupSetCollidable(RagdollController.CORPSE_GROUP, RAGDOLL_COLLISION_GROUP, false)
	end)

	collisionGroupReady = ok
	if ok then
		separateFromLiving()
	end
	if not ok then
		warn("RagdollController: could not register the ragdoll collision group; limbs will self-collide")
	end
	return ok
end

export type RagdollOptions = {
	-- How long the corpse is guaranteed to stay before `onFinished` runs. The two callers differ only
	-- in this and in what they do afterwards.
	holdDuration: number?,
	-- Called once holdDuration has elapsed. The enemy path destroys the corpse here; the player path
	-- leaves it nil, because Roblox's own respawn flow removes the character.
	onFinished: (() -> ())?,
	-- A living player's stagger (2026-12-02): keep the player's own physics. Pinning it to the server for the stun
	-- and handing it back a second later rubber-banded the player at every baton hit (developer: "Player glitches
	-- and walkspeed becomes slow when you get flinched by the baton from the security").
	keepOwner: boolean?,
	-- A stumble or a landing (2026-12-04): keep the body's own motion instead of zeroing it (it trips forward).
	keepMomentum: boolean?,
}

-- Call this while the character is still ALIVE (on spawn).
--
-- BreakJointsOnDeath has to be cleared before death, not after: if it is still true when the
-- humanoid dies, the engine tears the character's joints apart at that moment and there is nothing
-- coherent left to ragdoll.
function RagdollController.prepare(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	humanoid.BreakJointsOnDeath = false
	-- Otherwise removing/loosening the neck can itself kill or error the humanoid mid-ragdoll.
	humanoid.RequiresNeck = false
end

-- Prepares the character now and ragdolls it when it dies. Returns the Died connection so a caller
-- that manages its own lifetime can disconnect it.
function RagdollController.bindCharacter(character: Model, options: RagdollOptions?): RBXScriptConnection?
	RagdollController.prepare(character)

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end

	if humanoid.Health <= 0 then
		RagdollController.ragdoll(character, options)
		return nil
	end

	return humanoid.Died:Connect(function()
		RagdollController.ragdoll(character, options)
	end)
end

function RagdollController.isRagdolled(character: Model): boolean
	return character:GetAttribute(RAGDOLLED_ATTRIBUTE) == true
end

-- A dead body (not a stagger) is tagged Corpse (2026-12-03, developer: "During combat, I would suddenly jump high (or
-- fling idk) when I run top of their dead corpse"): CorpseClient stops each player's own character colliding with it.
-- Tagged after the body's collisions are set below, so a client never ghosts parts the server then switches back on.
RagdollController.CORPSE_TAG = "Corpse"
-- With the tag, attribute DIED_AT (server time, once): Enemy.Scripts.Injuries leaves a body alone once it has been dead
-- longer than its KILL_GRACE (2026-12-19, developer: "Gore system still apply to corpse").
RagdollController.DIED_AT = "DiedAt"
local function markCorpse(character: Model, humanoid: Humanoid)
	if humanoid.Health <= 0 then
		if character:GetAttribute(RagdollController.DIED_AT) == nil then
			character:SetAttribute(RagdollController.DIED_AT, workspace:GetServerTimeNow())
		end
		CollectionService:AddTag(character, RagdollController.CORPSE_TAG)
	end
end

-- The fall at death: the whole body leant TOPPLE_STEP degrees over the outer edge of its feet on the falling side, then
-- turned over it at TOPPLE_RATE rad/s; the loop in ragdoll repeats it until the torso leans past TOPPLE_LEAN (about
-- 32 degrees: past the feet, gravity finishes it). A push alone slid the whole body along the floor instead of tipping
-- it (measured: feet sliding 0.5 to 0.9 studs, the torso still upright, 3 deaths of 4). Skipped for a body already low
-- (crawling, downed, cut legs).
RagdollController.TOPPLE_RATE = 2.4
RagdollController.TOPPLE_STEP = 8 -- degrees a try
RagdollController.TOPPLE_AFTER = 0.15 -- s after death (the server owns the body by then)
RagdollController.TOPPLE_STILL = 2 -- studs/s: a body moving faster is already falling or flung
RagdollController.TOPPLE_EVERY, RagdollController.TOPPLE_TRIES = 0.12, 8
RagdollController.TOPPLE_LEAN = 0.85 -- the torso's up vector's height: under it the body is falling
local function topple(character: Model, humanoid: Humanoid, rootPart: BasePart?)
	local upper = character:FindFirstChild("UpperTorso")
	if not (upper and upper:IsA("BasePart")) or upper.CFrame.UpVector.Y < 0.6 then
		return
	end
	local away: Vector3? = nil
	local from = humanoid:GetAttribute("HitFrom")
	if typeof(from) == "Vector3" then
		away = (upper.Position - from) * Vector3.new(1, 0, 1)
	end
	if not away or away.Magnitude < 0.1 then
		away = -((rootPart or upper).CFrame.LookVector * Vector3.new(1, 0, 1))
	end
	if away.Magnitude < 0.1 then
		away = Vector3.xAxis
	end
	local dir = (away :: Vector3).Unit
	-- the outer edge of the soles on the falling side: as far along `dir` as a foot's box reaches, at the lowest sole
	-- (sideways the two feet side by side reach 1 stud out, forward or back half a foot: a pivot inside that edge pushed
	-- the outer foot into the floor and the body stood back up)
	local feet: { BasePart } = {}
	local centre = Vector3.zero
	for _, name in { "LeftFoot", "RightFoot" } do
		local foot = character:FindFirstChild(name)
		if foot and foot:IsA("BasePart") and not CollectionService:HasTag(foot, "SeveredLimb") then
			table.insert(feet, foot)
			centre += foot.Position
		end
	end
	local pivot
	if #feet > 0 then
		centre /= #feet
		local out, sole = 0, math.huge
		for _, foot in feet do
			local cf, half = foot.CFrame, foot.Size / 2
			local function extent(axis: Vector3): number
				return math.abs(cf.RightVector:Dot(axis)) * half.X + math.abs(cf.UpVector:Dot(axis)) * half.Y
					+ math.abs(cf.LookVector:Dot(axis)) * half.Z
			end
			out = math.max(out, (foot.Position - centre):Dot(dir) + extent(dir))
			sole = math.min(sole, foot.Position.Y - extent(Vector3.yAxis))
		end
		pivot = Vector3.new(centre.X, sole, centre.Z) + dir * out
	else
		pivot = upper.Position - Vector3.new(0, 3, 0)
	end
	local axisUnit = Vector3.yAxis:Cross(dir)
	local turn = CFrame.new(pivot) * CFrame.fromAxisAngle(axisUnit, math.rad(RagdollController.TOPPLE_STEP)) * CFrame.new(-pivot)
	local parts, frames = {}, {}
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") and not CollectionService:HasTag(part, "SeveredLimb") then
			table.insert(parts, part)
			table.insert(frames, turn * part.CFrame)
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	local axis = axisUnit * RagdollController.TOPPLE_RATE
	for _, part in parts do
		if not part:FindFirstAncestorOfClass("Tool") and not CollectionService:HasTag(part, "Gore") then
			part.AssemblyLinearVelocity = axis:Cross(part.Position - pivot)
			part.AssemblyAngularVelocity = axis
		end
	end
end

-- Hands the character's pose over to physics. Safe to call more than once.
function RagdollController.ragdoll(character: Model, options: RagdollOptions?)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	-- Scheduled BEFORE the already-ragdolled guard below, so it runs even when the body is already
	-- limp. A stagger (see RagdollController.stagger) can have ragdolled this character a moment
	-- before it died, and the death path's onFinished -- which destroys an enemy corpse -- has to
	-- run regardless. Returning early from the top used to skip it and leave the corpse forever.
	local holdDuration = options and options.holdDuration
	local onFinished = options and options.onFinished
	if onFinished then
		task.delay(holdDuration or 0, onFinished)
	end

	if RagdollController.isRagdolled(character) then
		markCorpse(character, humanoid) -- (a stagger had it down already, then it died)
		return
	end
	character:SetAttribute(RAGDOLLED_ATTRIBUTE, true)

	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false

	local rootPart = humanoid.RootPart
	-- killed mid get-up (its root is held still for the clip): let it fall like any body
	if rootPart and character:GetAttribute(GETTING_UP_ATTRIBUTE) then
		rootPart.Anchored = false
		character:SetAttribute(GETTING_UP_ATTRIBUTE, nil)
	end

	-- 1. Weld the HumanoidRootPart to the torso before anything else, so the body cannot come apart
	-- at the one joint that has no BallSocketConstraint behind it.
	local structuralPart = character:FindFirstChild(STRUCTURAL_PART_NAME)
	if rootPart and structuralPart and structuralPart:IsA("BasePart") then
		local weld = Instance.new("WeldConstraint")
		weld.Name = "RagdollRootWeld"
		weld.Part0 = rootPart
		weld.Part1 = structuralPart
		weld.Parent = rootPart
	end

	-- 2. Take animation control away from every system at once.
	--
	-- Disabling the AnimationConstraints is the authoritative step, and it is why this works for
	-- players as well as enemies: a player's locomotion animations are played by a LocalScript on
	-- their own machine, so the server cannot stop those tracks -- but it does not need to. The
	-- constraints are what physically move the limbs, so switching them off neutralises any animation
	-- source, client or server. The 14 BallSocketConstraints left behind become the joints.
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("AnimationConstraint") then
			descendant.Enabled = false
		end
	end

	-- Belt and braces for anything the server itself loaded (the enemy AI's locomotion tracks and the
	-- shared CharacterAnimationController's weapon tracks both live on the server's Animator).
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in animator:GetPlayingAnimationTracks() do
			pcall(function()
				track:Stop(0)
			end)
		end
	end

	-- 3. Stop the humanoid trying to stand, balance or walk. PlatformStand is also the flag the
	-- client-side movement scripts already treat as "not under player control", so Animate2's
	-- locomotion resolver stops evaluating for this character too.
	humanoid.PlatformStand = true
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	-- Nothing should still be trying to turn the body to face anywhere.
	humanoid.AutoRotate = false
	pcall(function()
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end)

	-- 4. Let the limbs meet the floor, and put the whole body in a collision group that does not
	-- collide with itself (see RAGDOLL_COLLISION_GROUP). The rig's own NoCollisionConstraints only
	-- cover directly adjacent limbs, which is not enough on its own.
	--
	-- CanCollide is not touched on the HumanoidRootPart -- it is the humanoid's driving part rather
	-- than a body part, and it already ships colliding. It cannot fight the torso it is welded to,
	-- because the collision group covers it too.
	local useCollisionGroup = ensureCollisionGroup()
	for _, descendant in character:GetDescendants() do
		-- wounds, stump caps and bruises (Combat.Gore, 2026-12-17) are looks only: never switched on to collide
		if CollectionService:HasTag(descendant, "Gore") or CollectionService:HasTag(descendant, "Bruise") then
			continue
		end
		if descendant:IsA("BasePart") then
			local isCarried = descendant:FindFirstAncestorOfClass("Tool") ~= nil

			-- Only body parts have their collision switched on. A carried weapon keeps whatever it
			-- shipped with. So do accessories and worn gear (2026-12-18): a hat, a back-holstered gun, a
			-- scythe on the back used to be switched on too, and the long ones dug into the floor and held
			-- the dead body up like a kickstand (developer: "the player just hangs rather than ragdoll to the
			-- ground"; measured on a scythe avatar: the upper torso held at 1.00 while the hips leant 30 degrees).
			if not isCarried and descendant ~= rootPart and descendant.Parent == character then
				descendant.CanCollide = true
			elseif not isCarried and descendant:FindFirstAncestorOfClass("Accessory") then
				descendant.CanCollide = false -- (an avatar item that ships colliding; a stagger's recover puts it back)
			end

			-- The collision group covers carried parts too. An equipped gun stays rigidly welded to the
			-- hand through its grip and its visible parts ship with CanCollide true, so leaving it in
			-- the default group means it grinds into the arm and torso the moment they go limp.
			if useCollisionGroup then
				descendant.CollisionGroup = RAGDOLL_COLLISION_GROUP
			end
		end

		if descendant:IsA("BasePart") then
			-- 5. Drop whatever the character was carrying into the ragdoll. A body that was sprinting
			-- at 38 studs/s, or that was mid-animation, would otherwise start its ragdoll with that
			-- momentum and spin, which compounds with anything else pushing on it.
			-- (a limb cut off by the killing blow keeps its throw: it is no part of the body any more)
			if not (options and options.keepMomentum) and not CollectionService:HasTag(descendant, "SeveredLimb") then
				descendant.AssemblyLinearVelocity = Vector3.zero
				descendant.AssemblyAngularVelocity = Vector3.zero
			end

			-- 6. Server-owned physics, so every client sees the same ragdoll rather than each
			-- simulating its own. Consistent with how enemy network ownership is already pinned
			-- server-side. A player's own character is client-owned while alive, so this is a real
			-- handover.
			if not (options and options.keepOwner) then
				pcall(function()
					descendant:SetNetworkOwner(nil)
				end)
			end
		end
	end

	-- 7. A dead body falls (2026-12-18, developer: "When I die, the player just hangs rather than ragdoll to the ground").
	-- Step 5 leaves it at rest, and a standing rig on straight legs (knees 5 degrees) balances there for good: measured,
	-- a player killed with no push stood 3 s and more, torso upright (root 4.11 studs, unchanged); a 7 studs/s shove on
	-- the chest died away in 0.13 s. NPC kills fell only because a knockback came after. The body now turns over its feet
	-- away from the killing hit (the Humanoid's HitFrom, Wanted.DeathCause) or backward: lying flat in 0.85 s. Applied
	-- TOPPLE_AFTER s later: a player's body is still their client's this frame, and its last physics update wiped a tip
	-- given now (measured: no fall). Only a body still standing and at rest tips, so a kill's fling (flingRagdoll, a
	-- blast, push) is never overwritten. Given again every TOPPLE_EVERY s (TOPPLE_TRIES at most) until the torso leans
	-- past TOPPLE_LEAN: under a slow Studio frame one tip died away in 0.1 s with the body still up (1 of 3 deaths).
	if humanoid.Health <= 0 and not (options and options.keepMomentum) then
		task.spawn(function()
			task.wait(RagdollController.TOPPLE_AFTER)
			for try = 1, RagdollController.TOPPLE_TRIES do
				local upper = character:FindFirstChild("UpperTorso")
				if not (character.Parent and RagdollController.isRagdolled(character) and upper and upper:IsA("BasePart"))
					or upper.CFrame.UpVector.Y < RagdollController.TOPPLE_LEAN then
					return -- gone, or on its way down
				end
				if try == 1 and upper.AssemblyLinearVelocity.Magnitude >= RagdollController.TOPPLE_STILL then
					return -- flung by the kill: it falls its own way
				end
				topple(character, humanoid, rootPart)
				task.wait(RagdollController.TOPPLE_EVERY)
			end
		end)
	end

	markCorpse(character, humanoid)
end

-- ============================================================================
-- STAGGER: a ragdoll the character gets back up from
-- ============================================================================
--
-- ragdoll() is one-way by design -- it is the death presentation, and a corpse never stands up. A
-- baton stun needs the same limpness for a moment and then a recovery, so what ragdoll() overwrites
-- has to be captured first. It is captured rather than assumed: limbs do not all ship with the same
-- CanCollide, and an enemy's parts sit in their own collision group rather than Default, so putting
-- back a guessed value would quietly change how the rig collides for the rest of its life.
local staggerSnapshots: { [Model]: any } = setmetatable({}, { __mode = "k" }) :: any

local function captureForRecovery(character: Model, humanoid: Humanoid)
	local parts, constraints = {}, {}
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, {
				part = descendant,
				canCollide = descendant.CanCollide,
				collisionGroup = descendant.CollisionGroup,
			})
		elseif descendant:IsA("AnimationConstraint") then
			table.insert(constraints, { constraint = descendant, enabled = descendant.Enabled })
		end
	end
	return {
		parts = parts,
		constraints = constraints,
		walkSpeed = humanoid.WalkSpeed,
		jumpPower = humanoid.JumpPower,
		autoRotate = humanoid.AutoRotate,
		platformStand = humanoid.PlatformStand,
	}
end

-- Getting up (2026-12-04, developer: Criminal Life's ragdoll civilians; picker "Animation skill, GIF first" for the
-- clip). A non-player body stands up through a clip instead of snapping upright: Combat.Clips GetUpBack (lying on its
-- back, feet toward the root's front) or GetUpFront (on its belly, head toward the front), picked from how the chest
-- lies. The root is set upright where the hips lie, facing along the body, and held still (anchored) for the clip:
-- whatever drives the NPC (CivilianService, EnemyAI) cannot walk it off mid-clip. Attribute GettingUp is set meanwhile.
-- Players too since 2026-12-05 (developer: "cars can also ram you over and ragdoll you"): their root is handed back to
-- them once the clip is done.
local GETUP_FALLBACK = 1.2 -- s held when a clip is missing or fails to load
-- A clip cannot move the root, and both end on the rest pose over it: at their first frame the LowerTorso part lies
-- this far behind the root (studs along the facing, measured in Studio on the clips; Blender's joint offsets were 1.3
-- and 0.95), so the root goes that far ahead of it.
-- Crawl (2026-12-05 late, Enemy.Scripts.Downed sets CrawlNext): a body downed while it lay as a ragdoll recovers straight
-- into the crawl's first pose, face down, head toward the front (crawl_clips.py: the hips 1.1 behind the root, 0.5 up)
local GETUP_HIPS_BEHIND = { GetUpBack = 1.5, GetUpFront = 0.75, Crawl = 1.1 }
-- and this high above the floor (measured the same way): the root's height comes from where the hips really lie, within
-- GETUP_FLOOR_SLACK of the floor under them (a body on a kerb or a bench dropped 1.1 studs when the clip took over)
local GETUP_HIPS_UP = { GetUpBack = 0.46, GetUpFront = 0.77, Crawl = 0.5 }
local GETUP_FLOOR_SLACK = 0.8
local getUpTracks: { [Humanoid]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any
-- The body's clip cache (Combat.Clips.track): Downed takes the crawl track recover started from here.
function RagdollController.clipCache(humanoid: Humanoid): { [string]: AnimationTrack }
	local cache = getUpTracks[humanoid] or {}
	getUpTracks[humanoid] = cache
	return cache
end
local function flatten(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Each clip's first pose as joint Transforms (by AnimationConstraint name), read once per server off a hidden copy of
-- the first body that gets up. The animator writes only enabled joints and switched-on joints keep their last target
-- for a frame, so the body flashed its standing pose (the hips 2 studs up and back) unless the joints already hold the
-- clip's first pose when they come back on.
local firstPose: { [string]: { [string]: CFrame } } = {}
local function readFirstPose(character: Model, use: string, animationId: string): { [string]: CFrame }?
	if firstPose[use] then
		return firstPose[use]
	end
	local was = character.Archivable
	character.Archivable = true
	local ok, probe = pcall(function()
		return character:Clone()
	end)
	character.Archivable = was
	if not ok or not probe then
		return nil
	end
	for _, d in probe:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("ProximityPrompt") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Transparency, d.CanCollide, d.CanQuery, d.CanTouch = 1, false, false, false
		elseif d:IsA("Decal") then
			d.Transparency = 1
		end
	end
	CollectionService:RemoveTag(probe, RagdollController.CORPSE_TAG)
	for _, tag in CollectionService:GetTags(probe) do
		CollectionService:RemoveTag(probe, tag)
	end
	local pose: { [string]: CFrame } = {}
	local okRun = pcall(function()
		local probeRoot = probe:FindFirstChild("HumanoidRootPart") :: BasePart
		probeRoot.Anchored = true
		for _, d in probe:GetDescendants() do
			if d:IsA("AnimationConstraint") then
				d.Enabled = true
			end
		end
		probe:PivotTo(CFrame.new(0, 2000, 0)) -- (high up: below the map the fall-out kill would take it)
		probe.Parent = workspace
		local animator = (probe:FindFirstChildOfClass("Humanoid") :: Humanoid):FindFirstChildOfClass("Animator") :: Animator
		local animation = Instance.new("Animation")
		animation.AnimationId = animationId
		local track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action4
		track:Play(0)
		track:AdjustSpeed(0)
		local t0 = os.clock()
		while track.Length <= 0 and os.clock() - t0 < 2 do
			RunService.Heartbeat:Wait()
		end
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()
		for _, d in probe:GetDescendants() do
			if d:IsA("AnimationConstraint") then
				pose[d.Name] = d.Transform
			end
		end
	end)
	probe:Destroy()
	if not okRun or next(pose) == nil then
		return nil
	end
	firstPose[use] = pose
	return pose
end

-- Before the constraints are back on: plays the clip from its lying pose and returns how long to hold the root, and the
-- clip's first pose for the joints.
local function startGetUp(character: Model, humanoid: Humanoid, rootPart: BasePart): (number, { [string]: CFrame }?)
	local lower = character:FindFirstChild("LowerTorso") :: BasePart?
	local upper = character:FindFirstChild("UpperTorso") :: BasePart?
	local head = character:FindFirstChild("Head") :: BasePart?
	if not (lower and upper and head) then
		return 0
	end
	local onFront = upper.CFrame.LookVector.Y < 0 -- the chest faces the ground
	local along = flatten(head.Position - lower.Position)
	if along.Magnitude < 0.2 then
		along = flatten(upper.CFrame.UpVector)
	end
	if along.Magnitude < 0.05 then
		along = Vector3.new(0, 0, -1)
	end
	local crawl = character:GetAttribute("CrawlNext") == true
	local facing = if onFront or crawl then along.Unit else -along.Unit
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local use = if crawl then "Crawl" elseif onFront then "GetUpFront" else "GetUpBack"
	local hit = workspace:Raycast(lower.Position + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), params)
	local groundY = lower.Position.Y - GETUP_HIPS_UP[use]
	if hit then
		groundY = math.clamp(groundY, hit.Position.Y - GETUP_FLOOR_SLACK, hit.Position.Y + GETUP_FLOOR_SLACK)
	end
	local at = Vector3.new(lower.Position.X, groundY + humanoid.HipHeight + rootPart.Size.Y / 2, lower.Position.Z)
		+ facing * GETUP_HIPS_BEHIND[use]
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local ok, Clips = pcall(function()
		return require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("Clips")) :: any
	end)
	local cache = getUpTracks[humanoid] or {}
	getUpTracks[humanoid] = cache
	local track = if ok and animator then Clips.track(animator, use, cache) else nil
	local pose = if track then readFirstPose(character, use, Clips.id(use)) else nil
	if not track or not pose then
		return 0, nil -- no clip: up the old way (the GettingUp state)
	end
	rootPart.Anchored = true
	rootPart.CFrame = CFrame.lookAt(at, at + facing)
	character:SetAttribute(GETTING_UP_ATTRIBUTE, true)
	track.Priority = Enum.AnimationPriority.Action4
	track.Looped = crawl
	local started = os.clock()
	track:Play(0)
	if crawl then
		return 0.05, pose -- crawling at once: the root is let go straight after (Downed moves it)
	end
	while track.Length <= 0 and os.clock() - started < 1 do
		task.wait()
	end
	local length = track.Length
	-- held for what is left of the clip (the wait for it to load used to come on top: 1.3 to 2.3 s held)
	return if length > 0 then math.max(length - (os.clock() - started), 0.05) else GETUP_FALLBACK, pose
end

-- Stands a staggered character back up. Returns false if there was nothing to recover, or if the
-- character died while it was down -- death owns the body from that point and the corpse stays
-- where it fell.
function RagdollController.recover(character: Model): boolean
	local snapshot = staggerSnapshots[character]
	if not snapshot then
		return false
	end
	staggerSnapshots[character] = nil

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end

	-- The weld ragdoll() adds for the one joint with no BallSocketConstraint behind it. It must go,
	-- or the root stays fused to the torso and the rig cannot animate.
	local rootPart = humanoid.RootPart
	local weld = rootPart and rootPart:FindFirstChild("RagdollRootWeld")
	if weld then
		weld:Destroy()
	end
	local isPlayer = Players:GetPlayerFromCharacter(character) ~= nil
	local hold, pose = 0, nil
	if rootPart then
		hold, pose = startGetUp(character, humanoid, rootPart)
	end

	-- Re-enabling the AnimationConstraints is what hands the pose back to animation; everything
	-- else here is undoing the physics setup around that.
	-- With a get-up clip, each joint takes the clip's first pose before it comes back on (see readFirstPose), just before
	-- a physics step: a switched-on joint rebuilds the body from its rest pose until a step applies its Transform, so
	-- switched on after a step the body stood for that frame.
	if pose then
		RunService.PreSimulation:Wait()
	end
	for _, entry in snapshot.constraints do
		local c = entry.constraint
		if c.Parent then
			local first = pose and pose[c.Name]
			if first then
				c.Transform = first
			end
			c.Enabled = entry.enabled
		end
	end
	for _, entry in snapshot.parts do
		if entry.part.Parent then
			entry.part.CanCollide = entry.canCollide
			entry.part.CollisionGroup = entry.collisionGroup
		end
	end

	humanoid.PlatformStand = snapshot.platformStand
	humanoid.AutoRotate = snapshot.autoRotate
	-- A player's client drives WalkSpeed; the server's copy can be stale and low (a landing clamp), and writing it back
	-- slowed the player after a stun (2026-12-02). Never below the walk speed: the client eases it to its own target.
	humanoid.WalkSpeed = if isPlayer then math.max(snapshot.walkSpeed, WALK_BASELINE) else snapshot.walkSpeed
	humanoid.JumpPower = snapshot.jumpPower
	if hold <= 0 then
		pcall(function()
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end)
	end

	character:SetAttribute(RAGDOLLED_ATTRIBUTE, nil)
	if hold > 0 and rootPart then
		task.delay(hold, function()
			if character:GetAttribute(GETTING_UP_ATTRIBUTE) and humanoid.Health > 0 then
				rootPart.Anchored = false
				-- out of the ragdoll's Physics state, or the humanoid does not balance (the root tipped flat after a clip)
				pcall(function()
					humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
				end)
				character:SetAttribute(GETTING_UP_ATTRIBUTE, nil)
				pcall(function()
					rootPart:SetNetworkOwner(Players:GetPlayerFromCharacter(character))
				end)
			end
		end)
	end

	-- ragdoll() pins every part to the server. A player has to drive their own character again;
	-- an enemy was server-owned before the stagger and stays that way.
	local player = Players:GetPlayerFromCharacter(character)
	if player and rootPart then
		pcall(function()
			rootPart:SetNetworkOwner(player)
		end)
	end

	return true
end

-- A body thrown through the air (a car, a blast) stood up mid-flight after the stagger's time: it now stays down
-- until it is nearly still (under SETTLE_SPEED for SETTLE_FOR s), SETTLE_MAX s more at most.
local SETTLE_SPEED, SETTLE_FOR, SETTLE_MAX = 3, 0.3, 4
local function waitSettled(character: Model)
	local lower = character:FindFirstChild("LowerTorso") :: BasePart?
	if not lower then
		return
	end
	local t0, still = os.clock(), 0
	while os.clock() - t0 < SETTLE_MAX and still < SETTLE_FOR and lower.Parent do
		local dt = task.wait(0.1)
		still = if lower.AssemblyLinearVelocity.Magnitude < SETTLE_SPEED then still + dt else 0
	end
end

-- A velocity for every body part of a limp character (not a carried Tool's). A player's body stays their own client's
-- physics even while limp (keepOwner, so a stagger never rubber-bands), and a server write never shows there: the
-- player was never thrown by a blast (2026-12-17, developer: "the player should be flinged from the explosion while
-- ragdolled"). Their own client applies it instead (Combat.Remotes.RagdollPush, StarterPlayerScripts.RagdollPushClient).
function RagdollController.push(character: Model, velocity: Vector3)
	local player = Players:GetPlayerFromCharacter(character)
	if player and RunService:IsServer() then
		local combat = game:GetService("ReplicatedStorage"):FindFirstChild("Combat")
		local remote = combat and combat:FindFirstChild("Remotes") and combat.Remotes:FindFirstChild("RagdollPush")
		if remote and remote:IsA("RemoteEvent") then
			remote:FireClient(player, velocity)
		end
		return
	end
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then
			part.AssemblyLinearVelocity = velocity
		end
	end
end

export type StaggerOptions = {
	-- trip forward with the body's own motion instead of dropping where it stands
	keepMomentum: boolean?,
	-- a velocity (studs/s) given to every body part once it is limp: a shove, a throw
	push: Vector3?,
}

-- Drops the character for `duration` seconds (and until it has come to rest), then stands it back up. A no-op on a
-- character that is already down (dead, or mid-stagger) so a second hit cannot stack two recoveries.
function RagdollController.stagger(character: Model, duration: number, options: StaggerOptions?): boolean
	if RagdollController.isRagdolled(character) or character:GetAttribute(GETTING_UP_ATTRIBUTE) then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end

	staggerSnapshots[character] = captureForRecovery(character, humanoid)
	local keepMomentum = options ~= nil and options.keepMomentum == true
	RagdollController.ragdoll(character, {
		keepOwner = Players:GetPlayerFromCharacter(character) ~= nil,
		keepMomentum = keepMomentum,
	})
	local push = options and options.push
	if push then
		RagdollController.push(character, push)
	end
	task.delay(duration, function()
		waitSettled(character)
		RagdollController.recover(character)
	end)
	return true
end

-- Convenience for the player path: prepare + ragdoll every character this player spawns.
function RagdollController.bindPlayer(player: Player, options: RagdollOptions?)
	local function onCharacterAdded(character: Model)
		RagdollController.bindCharacter(character, options)
	end

	if player.Character then
		task.spawn(onCharacterAdded, player.Character)
	end
	player.CharacterAdded:Connect(onCharacterAdded)
end

return RagdollController

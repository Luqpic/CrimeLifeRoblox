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

local function ensureCollisionGroup(): boolean
	if collisionGroupReady then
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
		-- hold: the Humanoid writes its torso's back every step): players (Default) walk through it there. The server
		-- never uses it, so the body still lies on the floor.
		if not PhysicsService:IsCollisionGroupRegistered(RagdollController.CORPSE_GROUP) then
			PhysicsService:RegisterCollisionGroup(RagdollController.CORPSE_GROUP)
		end
		PhysicsService:CollisionGroupSetCollidable(RagdollController.CORPSE_GROUP, "Default", false)
		PhysicsService:CollisionGroupSetCollidable(RagdollController.CORPSE_GROUP, RagdollController.CORPSE_GROUP, false)
		PhysicsService:CollisionGroupSetCollidable(RagdollController.CORPSE_GROUP, RAGDOLL_COLLISION_GROUP, false)
	end)

	collisionGroupReady = ok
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
local function markCorpse(character: Model, humanoid: Humanoid)
	if humanoid.Health <= 0 then
		CollectionService:AddTag(character, RagdollController.CORPSE_TAG)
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
		if descendant:IsA("BasePart") then
			local isCarried = descendant:FindFirstAncestorOfClass("Tool") ~= nil

			-- Only body parts have their collision switched on. A carried weapon keeps whatever it
			-- shipped with.
			if not isCarried and descendant ~= rootPart then
				descendant.CanCollide = true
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
			descendant.AssemblyLinearVelocity = Vector3.zero
			descendant.AssemblyAngularVelocity = Vector3.zero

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

	-- Re-enabling the AnimationConstraints is what hands the pose back to animation; everything
	-- else here is undoing the physics setup around that.
	for _, entry in snapshot.constraints do
		if entry.constraint.Parent then
			entry.constraint.Enabled = entry.enabled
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
	local isPlayer = Players:GetPlayerFromCharacter(character) ~= nil
	humanoid.WalkSpeed = if isPlayer then math.max(snapshot.walkSpeed, WALK_BASELINE) else snapshot.walkSpeed
	humanoid.JumpPower = snapshot.jumpPower
	pcall(function()
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end)

	character:SetAttribute(RAGDOLLED_ATTRIBUTE, nil)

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

-- Drops the character for `duration` seconds, then stands it back up. A no-op on a character that is
-- already down (dead, or mid-stagger) so a second hit cannot stack two recoveries.
function RagdollController.stagger(character: Model, duration: number): boolean
	if RagdollController.isRagdolled(character) then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return false
	end

	staggerSnapshots[character] = captureForRecovery(character, humanoid)
	RagdollController.ragdoll(character, if Players:GetPlayerFromCharacter(character) then { keepOwner = true } else nil)
	task.delay(duration, function()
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

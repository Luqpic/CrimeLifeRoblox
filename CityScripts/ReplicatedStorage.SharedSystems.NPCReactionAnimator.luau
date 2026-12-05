--!strict
local NPCReactionAnimator = {}
NPCReactionAnimator.__index = NPCReactionAnimator

-- Killable civilians (2026-11-20 night, developer: they "ragdoll like everyone else"): the shared RagdollController,
-- so a killing shot's push (ShotResolver.flingRagdoll) throws them like any body.
local RagdollController = require((game:GetService("ReplicatedStorage") :: any).Modules.RagdollController)

-- Universal reaction-animation IDs (spec addendum, 2026-09-06): identical
-- for every NPC population that uses this module (Bank Clerks, SlowFoods
-- Cashiers, and any future location) -- not per-location config, because
-- the numbers themselves are the same regardless of which robbery site the
-- NPC belongs to.
local ANIMATION_IDS = {
	Idle = "125474693216077",
	Surprised = "102739588935526",
	-- the one surrender clip, hands up (Route C CivHandsUp; 2026-12-03, developer: "Let's just stick with one surrender
	-- animation, use the one you created via teh skill"); was the braced desk clip 88601399527319
	Scared = "114053985703924",
}

-- How long a ragdoll is left physics-simulated before being frozen in place
-- (spec addendum, 2026-09-07) -- long enough for a typical collapse to
-- fully resolve, short enough to bound the ongoing physics cost for
-- however long remains of the session AND the whole cooldown, now that a
-- ragdolled NPC is never revived in place -- it just needs to stop costing
-- physics until SharedSystems.NPCSpawnManager destroys it and clones a
-- fresh replacement at cooldown-end (spec addendum, 2026-09-09).
-- 4 s since 2026-11-20 night (2.5 before): the kill push now carries the body further before it lands.
local DEFAULT_RAGDOLL_SETTLE_DELAY = 4

local function loadTrack(animator: Animator, id: string, looped: boolean, priority: Enum.AnimationPriority)
	local anim = Instance.new("Animation")
	anim.AnimationId = "rbxassetid://" .. id
	local track = animator:LoadAnimation(anim)
	track.Looped = looped
	track.Priority = priority
	anim:Destroy()
	return track
end

local function setAllAnchored(model: Instance, anchored: boolean)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = anchored
		end
	end
end

-- Owns ONE NPC instance's DURING-session lifecycle: Idle loops whenever
-- RobberyActive == false; the instant it becomes true, Surprised plays
-- once, then hands off to a looping Scared for the rest of the active
-- robbery. Death (Humanoid.Died) ragdolls the NPC instead -- persisting on
-- the ground, settled and anchored, for the rest of the session and the
-- whole cooldown. A surviving NPC still reverts Scared -> Idle at session
-- end exactly as before.
--
-- Recloning replaced restore-in-place (spec addendum, 2026-09-09): this
-- module no longer revives a dead NPC in place at cooldown-end -- instead,
-- SharedSystems.NPCSpawnManager destroys EVERY NPC at a location
-- (regardless of whether it died) and clones fresh replacements from
-- NPCSpawner placeholders every cooldown-end, guaranteeing a clean reset
-- independent of any specific ragdoll-restore edge case. Accordingly, this
-- module no longer implements Rearm, no longer tracks a "did this die"
-- attribute (Humanoid.Health is the single source of truth for whether an
-- NPC is currently dead), and no longer caches a spawn CFrame (the
-- placeholder's CFrame is now the authoritative spawn transform, owned by
-- NPCSpawnManager, not this per-instance controller).
--
-- Originally built as Heist.Components.BankClerk (spec addendum,
-- 2026-09-05); moved to SharedSystems and made tag/location-agnostic (spec
-- addendum, 2026-09-06) so SlowFoods' Cashiers reuse the exact same state
-- machine instead of a second copy of this logic.
function NPCReactionAnimator.new(model: Instance, deps)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	assert(humanoid, "NPCReactionAnimator requires a Humanoid")
	local animator = humanoid:FindFirstChildOfClass("Animator")
	assert(animator, "NPCReactionAnimator requires an Animator under its Humanoid")
	local rootPart = model:FindFirstChild("HumanoidRootPart")
	assert(rootPart and rootPart:IsA("BasePart"), "NPCReactionAnimator requires a HumanoidRootPart")

	deps = deps or {}
	local ids = deps.animationIds or ANIMATION_IDS

	-- Prevents the engine's own default death-collapse from fighting with
	-- the explicit ChangeState(Ragdoll) call below.
	humanoid.BreakJointsOnDeath = false
	-- Ragdoll is a real, always-available HumanoidStateType, but not every
	-- rig has it enabled for external ChangeState calls by default --
	-- explicit and idempotent, matching this project's defensive style.
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)

	local self = setmetatable({
		model = model,
		humanoid = humanoid,
		rootPart = rootPart,
		idleTrack = loadTrack(animator, ids.Idle, true, Enum.AnimationPriority.Idle),
		surprisedTrack = loadTrack(animator, ids.Surprised, false, Enum.AnimationPriority.Action),
		scaredTrack = loadTrack(animator, ids.Scared, true, Enum.AnimationPriority.Action),
		ragdollSettleDelay = deps.ragdollSettleDelay or DEFAULT_RAGDOLL_SETTLE_DELAY,
		_runId = 0,
	}, NPCReactionAnimator)

	-- Anchored at spawn, unanchored only once -- exactly at the ragdoll
	-- trigger (spec addendum, 2026-09-09, recommended and confirmed): these
	-- NPCs never walk/patrol, so there is nothing for an unanchored root to
	-- do while alive except drift from physics nudges or player-collision
	-- push-out. Anchoring it for the NPC's WHOLE alive lifetime (both Idle
	-- and Scared) prevents that outright, rather than toggling it an extra
	-- time at the Surprised -> Scared boundary.
	rootPart.Anchored = true

	self.idleTrack:Play()

	self._diedConn = humanoid.Died:Connect(function()
		self:_ragdoll()
	end)
	-- Adopted (2026-12-05 evening, CivilianService.adopt): a player's hit made it a civilian; its clips stop and the
	-- robbery's reactions leave it alone (NPCSpawnManager restocks the post).
	self._adoptConn = model:GetAttributeChangedSignal("Adopted"):Connect(function()
		self._runId += 1
		self.idleTrack:Stop()
		self.surprisedTrack:Stop()
		self.scaredTrack:Stop()
	end)

	return self
end

-- A killed NPC ragdolls and stays down for the rest of this session AND
-- the whole cooldown -- no revival, no animation resumes; it is simply an
-- inert ragdoll prop until NPCSpawnManager destroys and replaces it at
-- cooldown-end.
function NPCReactionAnimator:_ragdoll()
	-- Idempotency guard (root-caused live, 2026-09-09): Humanoid.Died was
	-- observed firing repeatedly -- once per frame, ~7 times over ~0.13s --
	-- for a single lethal hit under this project's BreakJointsOnDeath=false
	-- + SetStateEnabled(Ragdoll, true) setup. Without this guard, every
	-- refire re-unanchors the root and reschedules the settle timer below,
	-- making the settle-anchor delay drift unpredictably instead of firing
	-- a fixed ragdollSettleDelay after the actual death.
	if self._ragdolled then
		return
	end
	self._ragdolled = true

	-- Unanchor FIRST, before triggering the ragdoll state (spec addendum,
	-- 2026-09-09): if the root stayed anchored while the rest of the body
	-- went limp, the NPC would ragdoll from the neck/limbs down while its
	-- root stayed frozen in the air -- a broken-looking half-ragdoll.
	self.rootPart.Anchored = false

	-- Whichever track was playing at the moment of death stops -- physics
	-- fully drives the body now, not animation.
	self.idleTrack:Stop()
	self.surprisedTrack:Stop()
	self.scaredTrack:Stop()

	-- The shared ragdoll (2026-11-20 night); the Humanoid's own Ragdoll state if it fails.
	local ok, err = pcall(RagdollController.ragdoll, self.model :: Model)
	if not ok then
		warn("[NPCReactionAnimator] RagdollController.ragdoll failed: " .. tostring(err))
		pcall(function()
			self.humanoid:ChangeState(Enum.HumanoidStateType.Ragdoll)
		end)
	end

	-- Settle-then-anchor (confirmed, spec addenda 2026-09-07 and
	-- 2026-09-09): a fixed delay rather than velocity polling -- simpler,
	-- and sufficient for a background-detail NPC rather than a physics
	-- showcase. Guarded only by the model still existing (NOT by runId --
	-- once dead, nothing else ever legitimately advances runId for THIS
	-- npc again except a same-session OnSessionStart landing in the gap
	-- before this timer fires, which must NOT be allowed to strand the
	-- corpse permanently unanchored): if NPCSpawnManager has already
	-- destroyed this NPC (cooldown-end reclone) before this fires, skip --
	-- the model is gone, there's nothing left to anchor.
	task.delay(self.ragdollSettleDelay, function()
		if not self.model.Parent then return end
		setAllAnchored(self.model, true)
	end)
end

-- RobberyActive becomes true.
function NPCReactionAnimator:OnSessionStart()
	if self.model:GetAttribute("Adopted") then
		return
	end
	self._runId += 1
	local runId = self._runId
	-- Robbed: the scared face (NpcFaces, 2026-11-20 night) follows this mark.
	self.model:SetAttribute("Scared", true)

	self.idleTrack:Stop()
	self.scaredTrack:Stop()
	self.surprisedTrack:Play()

	-- Surprised -> Scared handoff, guarded by runId: if Seal() fires (and
	-- bumps runId) before Surprised naturally finishes, Seal's own explicit
	-- surprisedTrack:Stop() call ALSO fires this same Stopped event -- the
	-- guard below is what stops that forced stop from incorrectly kicking
	-- off Scared right after the session already ended.
	local conn
	conn = self.surprisedTrack.Stopped:Connect(function()
		conn:Disconnect()
		if self._runId ~= runId then return end
		self.scaredTrack:Play()
	end)
end

-- Session end, regardless of success/failure/timeout. A killed NPC
-- (Humanoid.Health <= 0 -- the Humanoid's own health is the single source
-- of truth; no separate "did this die" attribute is tracked anymore, spec
-- addendum 2026-09-09) is removed here (2026-11-20 night; it used to stay
-- ragdolled through the whole cooldown); NPCSpawnManager clones a fresh one
-- at cooldown-end. A
-- surviving NPC still reverts its reaction animation exactly as before.
function NPCReactionAnimator:Seal()
	if self.humanoid.Health <= 0 then
		-- Killable civilians (2026-11-20 night, developer: they "disappear once the robbery ends" and are back alive at
		-- the next opening, NPCSpawnManager:Rearm): the body goes now.
		self.model:Destroy()
		return
	end
	if self.model:GetAttribute("Adopted") then
		return -- (a civilian now: CivilianService drives it)
	end

	self._runId += 1
	self.model:SetAttribute("Scared", false)
	self.scaredTrack:Stop()
	self.surprisedTrack:Stop()
	self.idleTrack:Play()
end

function NPCReactionAnimator:Destroy()
	if self._diedConn then self._diedConn:Disconnect() end
	if self._adoptConn then self._adoptConn:Disconnect() end
	self.idleTrack:Stop()
	self.surprisedTrack:Stop()
	self.scaredTrack:Stop()
end

return NPCReactionAnimator

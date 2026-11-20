local TestRunner = require(game.ReplicatedStorage.HeistShared.TestRunner)

return function()
	local NPCReactionAnimator = TestRunner.freshRequire(game.ReplicatedStorage.SharedSystems.NPCReactionAnimator)
	local suite = TestRunner.new("NPCReactionAnimator")

	-- name defaults to "Bank Clerk" but is overridable, so one test can prove
	-- this module doesn't care what the NPC/tag is named -- the same class is
	-- reused verbatim for both BankClerk- and Cashier-tagged instances.
	local function tempNPC(name: string?)
		local model = Instance.new("Model")
		model.Name = name or "Bank Clerk"
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Anchored = true
		root.Parent = model
		-- A couple of extra limb-like parts, unanchored (matching a real
		-- rig's non-root parts), so the anchor-everything-on-settle /
		-- unanchor-everything-on-restore behavior is actually exercised
		-- across more than one part.
		for _, partName in ipairs({ "LeftArm", "RightArm" }) do
			local limb = Instance.new("Part")
			limb.Name = partName
			limb.Anchored = false
			limb.Parent = model
		end
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
		local animator = Instance.new("Animator")
		animator.Parent = humanoid
		model.Parent = workspace
		return model
	end

	local function allAnchored(model): boolean
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") and not part.Anchored then
				return false
			end
		end
		return true
	end

	suite:test("construction plays Idle looped immediately, nothing else playing", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		expect.truthy(npc.idleTrack.IsPlaying, "idle playing")
		expect.truthy(npc.idleTrack.Looped, "idle looped")
		expect.falsy(npc.surprisedTrack.IsPlaying, "surprised not playing")
		expect.falsy(npc.scaredTrack.IsPlaying, "scared not playing")
		model:Destroy()
	end)

	suite:test("works identically for a differently-named/tagged NPC (e.g. a Cashier)", function(expect)
		local model = tempNPC("Cashier")
		local npc = NPCReactionAnimator.new(model, {})
		expect.truthy(npc.idleTrack.IsPlaying, "idle playing")
		npc:OnSessionStart()
		expect.truthy(npc.surprisedTrack.IsPlaying, "surprised playing")
		model:Destroy()
	end)

	suite:test("Idle and Scared are looped; Surprised is not", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		expect.truthy(npc.idleTrack.Looped, "idle looped")
		expect.falsy(npc.surprisedTrack.Looped, "surprised not looped")
		expect.truthy(npc.scaredTrack.Looped, "scared looped")
		model:Destroy()
	end)

	suite:test("priorities: Idle track is Idle priority, reaction tracks are Action priority", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		expect.equal(npc.idleTrack.Priority, Enum.AnimationPriority.Idle, "idle priority")
		expect.equal(npc.surprisedTrack.Priority, Enum.AnimationPriority.Action, "surprised priority")
		expect.equal(npc.scaredTrack.Priority, Enum.AnimationPriority.Action, "scared priority")
		model:Destroy()
	end)

	suite:test("OnSessionStart() stops Idle and plays Surprised once", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		npc:OnSessionStart()
		expect.falsy(npc.idleTrack.IsPlaying, "idle stopped")
		expect.truthy(npc.surprisedTrack.IsPlaying, "surprised playing")
		expect.falsy(npc.scaredTrack.IsPlaying, "scared not playing yet")
		model:Destroy()
	end)

	suite:test("Surprised finishing naturally hands off to a looping Scared", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		npc:OnSessionStart()
		npc.surprisedTrack:Stop() -- simulates the track reaching its natural end
		task.wait(0.1)
		expect.truthy(npc.scaredTrack.IsPlaying, "scared now playing")
		expect.truthy(npc.scaredTrack.Looped, "scared looped")
		model:Destroy()
	end)

	suite:test("Seal() mid-Scared stops the reaction and resumes looping Idle", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		npc:OnSessionStart()
		npc.surprisedTrack:Stop()
		task.wait(0.1)
		expect.truthy(npc.scaredTrack.IsPlaying, "scared playing before Seal")

		npc:Seal()
		expect.falsy(npc.scaredTrack.IsPlaying, "scared stopped")
		expect.falsy(npc.surprisedTrack.IsPlaying, "surprised stopped")
		expect.truthy(npc.idleTrack.IsPlaying, "idle resumed")
		expect.truthy(npc.idleTrack.Looped, "idle looped")
		model:Destroy()
	end)

	-- The race this guards against: the session ends (Seal) WHILE Surprised
	-- is still mid-play. Seal's own explicit surprisedTrack:Stop() call fires
	-- the exact same Stopped event the natural-completion handoff listens
	-- for -- without the runId guard, that forced stop would incorrectly
	-- kick off Scared immediately after the session already ended.
	suite:test("Seal() during Surprised prevents the pending Scared handoff from ever firing", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		npc:OnSessionStart()
		expect.truthy(npc.surprisedTrack.IsPlaying, "surprised playing")

		npc:Seal() -- fires before Surprised ever naturally completes
		expect.truthy(npc.idleTrack.IsPlaying, "idle resumed immediately")
		expect.falsy(npc.scaredTrack.IsPlaying, "scared did not start")

		-- Give the (now-stale) Stopped connection every chance to misfire.
		task.wait(0.2)
		expect.falsy(npc.scaredTrack.IsPlaying, "scared still never started")
		expect.truthy(npc.idleTrack.IsPlaying, "idle still playing")
		model:Destroy()
	end)

	suite:test("session end resumes Idle regardless of cause, even if Surprised was somehow still mid-play", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		npc:OnSessionStart()
		npc:Seal()
		expect.truthy(npc.idleTrack.IsPlaying, "idle resumed")
		model:Destroy()
	end)

	suite:test("repeated robbery cycles behave correctly each time", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		for i = 1, 3 do
			npc:OnSessionStart()
			expect.truthy(npc.surprisedTrack.IsPlaying, "surprised playing (cycle " .. i .. ")")
			npc.surprisedTrack:Stop()
			task.wait(0.1)
			expect.truthy(npc.scaredTrack.IsPlaying, "scared playing (cycle " .. i .. ")")
			npc:Seal()
			expect.truthy(npc.idleTrack.IsPlaying, "idle resumed (cycle " .. i .. ")")
		end
		model:Destroy()
	end)

	suite:test("multiple NPCs react simultaneously from the same dispatch, no staggering", function(expect)
		local BankInstance = TestRunner.freshRequire(game.ServerScriptService.Heist.BankInstance)
		local Config = TestRunner.freshRequire(game.ReplicatedStorage.HeistShared.Config)
		local now = function() return 1000 end
		local inst = BankInstance.new({ config = Config, now = now })

		local modelA = tempNPC()
		local modelB = tempNPC("Cashier")
		local npcA = NPCReactionAnimator.new(modelA, {})
		local npcB = NPCReactionAnimator.new(modelB, {})
		inst:RegisterComponent(npcA)
		inst:RegisterComponent(npcB)

		inst:TryStart("playerA")
		expect.truthy(npcA.surprisedTrack.IsPlaying, "NPC A reacting")
		expect.truthy(npcB.surprisedTrack.IsPlaying, "NPC B reacting")

		modelA:Destroy()
		modelB:Destroy()
	end)

	-- Proves this ties into the SAME RobberyActive-become-true / session-end
	-- functions every other component already uses (TryStart/_seal via the
	-- standard RegisterComponent/_eachComponent lifecycle), not a separate,
	-- parallel trigger.
	suite:test("wired through BankInstance's real TryStart/_seal lifecycle at the exact trigger points", function(expect)
		local BankInstance = TestRunner.freshRequire(game.ServerScriptService.Heist.BankInstance)
		local Config = TestRunner.freshRequire(game.ReplicatedStorage.HeistShared.Config)
		local t = 1000
		local now = function() return t end
		local inst = BankInstance.new({ config = Config, now = now })
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		inst:RegisterComponent(npc)

		expect.truthy(npc.idleTrack.IsPlaying, "idle before the robbery starts")

		inst:TryStart("playerA")
		expect.truthy(npc.surprisedTrack.IsPlaying, "reacting the instant RobberyActive becomes true")

		t += Config.SessionDuration
		inst:Step()
		expect.equal(inst:GetState(), "Cooldown", "session ended")
		expect.truthy(npc.idleTrack.IsPlaying, "idle resumed at session end")
		expect.falsy(npc.scaredTrack.IsPlaying, "scared stopped")
		expect.falsy(npc.surprisedTrack.IsPlaying, "surprised stopped")

		model:Destroy()
	end)

	-- Ragdoll-on-death (spec addenda, 2026-09-07 and 2026-09-09).
	--
	-- Testability note: Edit-mode command execution (which is how this whole
	-- suite runs) does not run Roblox's live Humanoid state-machine
	-- simulation -- confirmed empirically while building this feature:
	-- neither Humanoid.Died nor ChangeState()-driven state transitions fire
	-- reliably here, even against a fully-formed rig, even after waiting.
	-- These tests therefore call the internal :_ragdoll() handler directly
	-- (same "test the handler, not the unsimulatable real event" approach
	-- already used for CashRegister's ProximityPrompt.Triggered) and never
	-- assert on humanoid:GetState(). The Died -> _ragdoll wiring itself,
	-- and the real Ragdoll state transition, were verified live against the
	-- real Bank Clerk/Cashier rigs instead.
	--
	-- Recloning replaced restore-in-place (spec addendum, 2026-09-09): a
	-- dead NPC is never revived by this module anymore -- SharedSystems.
	-- NPCSpawnManager destroys it and clones a fresh replacement at
	-- cooldown-end instead. Accordingly there is no Rearm, no DiedThisSession
	-- attribute, and no SpawnCFrame caching to test here anymore -- see
	-- NPCSpawnManagerSpec for the reclone-cycle tests that replace them.
	suite:test("the Died event is wired to the ragdoll handler", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		expect.truthy(npc._diedConn ~= nil, "connected")
		expect.truthy(npc._diedConn.Connected, "still connected")
		model:Destroy()
	end)

	suite:test("HumanoidRootPart is anchored immediately at construction (spawn time)", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		expect.truthy(npc.rootPart.Anchored, "anchored at spawn")
		model:Destroy()
	end)

	suite:test("HumanoidRootPart stays anchored through Idle and the whole Surprised -> Scared cycle", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		expect.truthy(npc.rootPart.Anchored, "anchored during Idle")

		npc:OnSessionStart()
		expect.truthy(npc.rootPart.Anchored, "still anchored during Surprised")

		npc.surprisedTrack:Stop()
		task.wait(0.1)
		expect.truthy(npc.rootPart.Anchored, "still anchored during Scared")
		model:Destroy()
	end)

	suite:test("dying (:_ragdoll()) unanchors HumanoidRootPart FIRST, then stops every track", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		npc:OnSessionStart() -- Surprised playing, mid-reaction
		npc.humanoid.Health = 0 -- Health reaches 0 before Died (and _ragdoll) fires, in reality

		npc:_ragdoll()
		expect.falsy(npc.rootPart.Anchored, "root unanchored -- otherwise a broken half-ragdoll (root frozen, rest limp)")
		expect.falsy(npc.idleTrack.IsPlaying, "idle stopped")
		expect.falsy(npc.surprisedTrack.IsPlaying, "surprised stopped")
		expect.falsy(npc.scaredTrack.IsPlaying, "scared stopped")
		model:Destroy()
	end)

	-- Root-caused live (2026-09-09): Humanoid.Died was observed firing
	-- repeatedly for a single lethal hit -- once per frame, ~7 times over
	-- ~0.13s -- under this project's BreakJointsOnDeath=false +
	-- SetStateEnabled(Ragdoll, true) setup. Without a guard, every refire
	-- re-ran the whole trigger body, including unconditionally re-unanchoring
	-- the root.
	suite:test("_ragdoll() is idempotent -- a second call is a no-op (guards against Humanoid.Died refiring)", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, { ragdollSettleDelay = 0.05 })
		npc.humanoid.Health = 0
		npc:_ragdoll()
		expect.truthy(npc._ragdolled, "guard flag set after the first call")

		-- Manually restore the anchor, then call _ragdoll() again exactly as
		-- an unguarded Humanoid.Died refire would. An unguarded second call
		-- would unconditionally set Anchored = false again.
		npc.rootPart.Anchored = true
		npc:_ragdoll()
		expect.truthy(npc.rootPart.Anchored, "second call left the anchor alone -- proves it's a no-op")
		model:Destroy()
	end)

	-- The settle timer used to also check runId, matching OnSessionStart's
	-- own Surprised -> Scared guard -- but that meant a same-session
	-- OnSessionStart landing in the gap between death and settle (edge
	-- case: a new robbery starts before this corpse has been recloned yet)
	-- would invalidate the ONLY pending timer and strand the corpse
	-- physics-simulating for the rest of the cooldown. The settle timer now
	-- checks only whether the model still exists.
	suite:test("a same-session OnSessionStart landing between death and settle does not strand the corpse unanchored", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, { ragdollSettleDelay = 0.05 })
		npc.humanoid.Health = 0
		npc:_ragdoll()

		npc:OnSessionStart() -- bumps _runId; must not invalidate the pending settle timer

		task.wait(0.15)
		expect.truthy(allAnchored(model), "corpse still settles despite the intervening OnSessionStart")
		model:Destroy()
	end)

	suite:test("after the settle delay, every BasePart -- including the root -- becomes anchored again", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, { ragdollSettleDelay = 0.05 })
		npc.humanoid.Health = 0
		npc:_ragdoll()
		expect.falsy(allAnchored(model), "not anchored immediately on death")

		task.wait(0.2)
		expect.truthy(allAnchored(model), "every BasePart anchored once settled")
		expect.truthy(npc.rootPart.Anchored, "including the root specifically")
		model:Destroy()
	end)

	-- 2026-11-20 night (developer: killed civilians "disappear once the robbery ends"): the body leaves at Seal.
	suite:test("Seal() removes a dead NPC's body -- it disappears when the robbery ends", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, { ragdollSettleDelay = 0.05 })
		npc.humanoid.Health = 0
		npc:_ragdoll()
		task.wait(0.2) -- settle and anchor, the common case

		npc:Seal()
		expect.equal(model.Parent, nil, "the body left the world")
		expect.falsy(npc.idleTrack.IsPlaying, "idle NOT resumed")
	end)

	suite:test("a robbery marks the NPC Scared (its face follows) and Seal calms a survivor", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		expect.falsy(model:GetAttribute("Scared"), "calm before a robbery")
		npc:OnSessionStart()
		expect.equal(model:GetAttribute("Scared"), true, "scared while robbed")
		npc:Seal()
		expect.equal(model:GetAttribute("Scared"), false, "calm again after")
		model:Destroy()
	end)

	suite:test("a surviving NPC (never killed) gets the normal Scared -> Idle reversion, no ragdoll steps", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		npc:OnSessionStart()
		npc:Seal()
		expect.truthy(npc.humanoid.Health > 0, "never died")
		expect.truthy(npc.idleTrack.IsPlaying, "idle resumed via the normal path")
		expect.truthy(npc.rootPart.Anchored, "root stayed anchored the whole time -- never touched for a survivor")
		model:Destroy()
	end)

	suite:test("repeated robbery cycles for a survivor behave correctly each time", function(expect)
		local model = tempNPC()
		local npc = NPCReactionAnimator.new(model, {})
		for cycle = 1, 3 do
			npc:OnSessionStart()
			expect.truthy(npc.surprisedTrack.IsPlaying, "surprised playing (cycle " .. cycle .. ")")
			npc.surprisedTrack:Stop()
			task.wait(0.1)
			expect.truthy(npc.scaredTrack.IsPlaying, "scared playing (cycle " .. cycle .. ")")
			npc:Seal()
			expect.truthy(npc.idleTrack.IsPlaying, "idle resumed (cycle " .. cycle .. ")")
		end
		model:Destroy()
	end)

	suite:test("multiple NPCs react simultaneously from the same dispatch, no staggering", function(expect)
		local BankInstance = TestRunner.freshRequire(game.ServerScriptService.Heist.BankInstance)
		local Config = TestRunner.freshRequire(game.ReplicatedStorage.HeistShared.Config)
		local now = function() return 1000 end
		local inst = BankInstance.new({ config = Config, now = now })

		local modelA = tempNPC()
		local modelB = tempNPC("Cashier")
		local npcA = NPCReactionAnimator.new(modelA, {})
		local npcB = NPCReactionAnimator.new(modelB, {})
		inst:RegisterComponent(npcA)
		inst:RegisterComponent(npcB)

		inst:TryStart("playerA")
		expect.truthy(npcA.surprisedTrack.IsPlaying, "NPC A reacting")
		expect.truthy(npcB.surprisedTrack.IsPlaying, "NPC B reacting")

		modelA:Destroy()
		modelB:Destroy()
	end)

	-- Proves this ties into the SAME RobberyActive-become-true / session-end
	-- functions every other component already uses, and that a killed NPC
	-- genuinely stays ragdolled through session end rather than being
	-- revived here -- revival no longer happens in this module at all.
	suite:test("wired through BankInstance's real TryStart/_seal lifecycle: a survivor reverts, a killed NPC's body goes", function(expect)
		local BankInstance = TestRunner.freshRequire(game.ServerScriptService.Heist.BankInstance)
		local Config = TestRunner.freshRequire(game.ReplicatedStorage.HeistShared.Config)
		local t = 1000
		local now = function() return t end
		local inst = BankInstance.new({ config = Config, now = now })

		local survivorModel = tempNPC()
		local survivor = NPCReactionAnimator.new(survivorModel, {})
		inst:RegisterComponent(survivor)

		local victimModel = tempNPC("Cashier")
		local victim = NPCReactionAnimator.new(victimModel, { ragdollSettleDelay = 0.05 })
		inst:RegisterComponent(victim)

		inst:TryStart("playerA")
		expect.truthy(survivor.surprisedTrack.IsPlaying, "survivor reacting")
		expect.truthy(victim.surprisedTrack.IsPlaying, "victim reacting")

		victim.humanoid.Health = 0
		victim:_ragdoll()
		task.wait(0.2)

		t += Config.SessionDuration
		inst:Step() -- Active -> Cooldown, fires Seal via _eachComponent
		expect.equal(inst:GetState(), "Cooldown", "session ended")

		expect.truthy(survivor.idleTrack.IsPlaying, "survivor reverted to idle")
		expect.equal(victimModel.Parent, nil, "the victim's body is gone at session end (2026-11-20 night)")

		survivorModel:Destroy()
		victimModel:Destroy()
	end)

	return suite:run()
end

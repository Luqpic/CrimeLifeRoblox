local TestRunner = require(game.ReplicatedStorage.HeistShared.TestRunner)

return function()
	local DuffelBagAttachment = TestRunner.freshRequire(game.ServerScriptService.Heist.Services.DuffelBagAttachment)
	local suite = TestRunner.new("DuffelBagAttachment")

	-- R15-only (spec addendum, 2026-09-14): the weld target is always
	-- UpperTorso -- this fixture matches that exactly.
	local function tempCharacter()
		local model = Instance.new("Model")
		model.Name = "TestCharacter"
		local torso = Instance.new("Part")
		torso.Name = "UpperTorso"
		torso.Anchored = true
		torso.CFrame = CFrame.new(0, 5, 0)
		torso.Parent = model
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
		model.Parent = workspace
		return model
	end

	local function tempTemplate()
		local model = Instance.new("Model")
		model.Name = "DuffelBag"
		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Anchored = false
		handle.Parent = model
		model.PrimaryPart = handle
		model.Parent = workspace
		return model
	end

	local function fakePlayer(character)
		return { Character = character }
	end

	-- Regression for the DuffelBag disappearance (root-caused
	-- 2026-09-12). The live template's only part was Anchored=false AND
	-- CanCollide=false, so it fell through the Baseplate and the engine
	-- removed it at FallenPartsDestroyHeight ~3.2s into every session --
	-- which the four location scripts' boot-time assert and WorldSpec's
	-- existence check both quietly depend on not happening. The template is
	-- now Anchored in Workspace.
	--
	-- That fix is only safe because of the coupling this test pins: clones
	-- inherit Anchored, and _attach welds clone.PrimaryPart to UpperTorso
	-- with a WeldConstraint, whose Part0 must be UNANCHORED to follow Part1.
	-- Had the module simply inherited the template's anchoring, anchoring the
	-- Workspace copy would have left every player's bag hanging motionless in
	-- mid-air. Fixture teardown runs BEFORE the assertions so a failure can't
	-- leak instances.
	suite:test("clones are unanchored even when the template is anchored, so the weld can follow", function(expect)
		local template = tempTemplate()
		template.PrimaryPart.Anchored = true -- the real stored template is anchored
		local character = tempCharacter()
		local attachment = DuffelBagAttachment.new({ template = template })
		attachment:Sync(fakePlayer(character), true)

		local clone = character:FindFirstChild("DuffelBag")
		local clonePart = clone and clone.PrimaryPart
		local anchored = clonePart and clonePart.Anchored
		local weld = clonePart and clonePart:FindFirstChildOfClass("WeldConstraint")
		local part0Anchored = weld and weld.Part0 and weld.Part0.Anchored

		template:Destroy()
		character:Destroy()

		expect.truthy(clone ~= nil, "a clone was attached despite the anchored template")
		expect.falsy(anchored, "the clone's PrimaryPart is unanchored")
		expect.truthy(weld ~= nil, "the WeldConstraint exists")
		expect.falsy(part0Anchored, "the weld's Part0 is unanchored, so it follows UpperTorso")
	end)

	local function countNamed(character, name: string): number
		local count = 0
		for _, d in ipairs(character:GetChildren()) do
			if d.Name == name and d:IsA("Model") then count += 1 end
		end
		return count
	end

	-- Pop-in/pop-out (spec addendum, 2026-09-17): attach/detach now start a
	-- real TweenService animation rather than acting synchronously. Confirmed
	-- live (this spec, first draft): Tween:Cancel() does NOT synchronously
	-- invoke Completed in this environment -- exactly why RobbableObject/
	-- Safe's own Seal() manually re-applies the final state itself rather
	-- than trusting a cancelled tween's own callback. DuffelBagAttachment has
	-- no such mid-flight interrupt in production (nothing ever cancels these
	-- but natural 0.4s completion, which real gameplay's always-stepping
	-- RunService reliably delivers) -- so these tests only assert the
	-- SYNCHRONOUS "started correctly" state, same discipline already
	-- established by RobbableObjectSpec/VaultDoorSpec/SafeSpec for their own
	-- real bounce/door tweens. cancelPop exists purely to stop an in-flight
	-- tween from continuing to fire ScaleTo against a part a later step in
	-- the SAME test is about to destroy -- it is cleanup, not a way to
	-- observe the tween's end state.
	local function cancelPop(attachment, player)
		local tween = attachment._popTweens[player]
		if tween then
			pcall(function() tween:Cancel() end)
			attachment._popTweens[player] = nil
		end
	end

	suite:test("construction requires a Model template", function(expect)
		local ok = pcall(function() DuffelBagAttachment.new({ template = Instance.new("Part") }) end)
		expect.falsy(ok, "a non-Model template must fail loudly, not silently no-op")
	end)

	suite:test("construction requires the template to have a PrimaryPart", function(expect)
		local model = Instance.new("Model")
		Instance.new("Part").Parent = model -- a part exists, but PrimaryPart is never set
		local ok = pcall(function() DuffelBagAttachment.new({ template = model }) end)
		expect.falsy(ok, "a Model with no PrimaryPart must fail loudly")
		model:Destroy()
	end)

	suite:test("Sync(player, true) clones the template onto the character, welded to UpperTorso", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local character = tempCharacter()
		local player = fakePlayer(character)

		attachment:Sync(player, true)
		expect.equal(countNamed(character, "DuffelBag"), 1, "exactly one DuffelBag model parented under the character")

		local clone = character:FindFirstChild("DuffelBag")
		local weld = clone and clone.PrimaryPart:FindFirstChildOfClass("WeldConstraint")
		expect.truthy(weld ~= nil, "a WeldConstraint exists on the clone's PrimaryPart")
		if weld then
			expect.equal(weld.Part0, clone.PrimaryPart, "Part0 is the clone's own PrimaryPart")
			expect.equal(weld.Part1, character.UpperTorso, "Part1 is the character's UpperTorso")
		end
		character:Destroy()
		template:Destroy()
	end)

	suite:test("Sync(player, true) twice in a row does not equip a second copy", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local character = tempCharacter()
		local player = fakePlayer(character)

		attachment:Sync(player, true)
		attachment:Sync(player, true)
		expect.equal(countNamed(character, "DuffelBag"), 1, "still exactly one")
		character:Destroy()
		template:Destroy()
	end)

	suite:test("Sync(player, false) starts a pop-out shrink immediately -- the clone is NOT destroyed synchronously", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local character = tempCharacter()
		local player = fakePlayer(character)

		attachment:Sync(player, true)

		attachment:Sync(player, false)
		expect.equal(countNamed(character, "DuffelBag"), 1, "still present -- shrinking, not yet destroyed")
		expect.equal(attachment._worn[player], nil, "tracking cleared immediately regardless")
		local tween = attachment._popTweens[player]
		expect.truthy(tween ~= nil, "a pop-out tween is in flight")
		if tween then
			expect.equal(tween.PlaybackState, Enum.PlaybackState.Playing, "actively playing")
		end

		cancelPop(attachment, player)
		character:Destroy()
		template:Destroy()
	end)

	suite:test("Sync(player, false) with nothing equipped is a harmless no-op", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local character = tempCharacter()
		local player = fakePlayer(character)

		local ok = pcall(function() attachment:Sync(player, false) end)
		expect.truthy(ok, "no error")
		character:Destroy()
		template:Destroy()
	end)

	-- Spec addendum, 2026-09-13: must destroy the SPECIFIC tracked clone, not
	-- search-and-destroy by name -- a decoy model that happens to share the
	-- name must survive.
	suite:test("detach destroys only the specific tracked clone, never a name-based search", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local character = tempCharacter()
		local player = fakePlayer(character)

		local decoy = template:Clone()
		decoy.Parent = character -- something else's DuffelBag-named model, never tracked by this module

		attachment:Sync(player, true)
		expect.equal(countNamed(character, "DuffelBag"), 2, "decoy plus the tracked clone")

		attachment:Sync(player, false)
		expect.equal(countNamed(character, "DuffelBag"), 2, "both still present -- the tracked one is only mid-shrink, not yet destroyed")
		expect.truthy(decoy.Parent ~= nil, "the decoy specifically is untouched -- only the tracked clone was ever targeted")
		cancelPop(attachment, player)
		character:Destroy()
		template:Destroy()
	end)

	suite:test("Sync(player, true) with no Character/UpperTorso yet is a harmless no-op, retried later", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local player = fakePlayer(nil)

		local ok = pcall(function() attachment:Sync(player, true) end)
		expect.truthy(ok, "no error with no character")

		-- Retried once a character actually exists.
		local character = tempCharacter()
		player.Character = character
		attachment:Sync(player, true)
		expect.equal(countNamed(character, "DuffelBag"), 1, "attaches once a character with UpperTorso is present")
		character:Destroy()
		template:Destroy()
	end)

	-- Spec addendum, 2026-09-14: unlike an Accessory, a welded clone has no
	-- engine-level persistence -- if it's ever torn down alongside an old
	-- Character without going through :_detach (e.g. a respawn that outraces
	-- the DuffelChanged/pushDuffel chain), the stale tracked reference must
	-- not permanently block re-attaching on a new Character.
	suite:test("a stale tracked reference destroyed without going through detach does not block re-attaching", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local charA = tempCharacter()
		local player = fakePlayer(charA)

		attachment:Sync(player, true)
		cancelPop(attachment, player) -- stop the pop-in from firing against a part about to vanish
		charA:Destroy() -- the whole old character (and the tracked clone with it) is gone, :_detach never ran

		local charB = tempCharacter()
		player.Character = charB
		local ok = pcall(function() attachment:Sync(player, true) end)
		expect.truthy(ok, "no error despite the stale reference")
		expect.equal(countNamed(charB, "DuffelBag"), 1, "re-attached fresh onto the new character")
		charB:Destroy()
		template:Destroy()
	end)

	suite:test("ForceDetachAll removes the clone from every listed player, and is a no-op for those with none", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local charA, charB = tempCharacter(), tempCharacter()
		local playerA, playerB = fakePlayer(charA), fakePlayer(charB)

		attachment:Sync(playerA, true)
		-- playerB never got one -- ForceDetachAll must tolerate that.

		local ok = pcall(function() attachment:ForceDetachAll({ playerA, playerB }) end)
		expect.truthy(ok, "no error even for a player with nothing equipped")
		expect.equal(attachment._worn[playerA], nil, "A's tracking cleared -- pop-out started")
		expect.truthy(attachment._popTweens[playerA] ~= nil, "A's clone is mid-shrink, not yet destroyed")
		expect.equal(countNamed(charB, "DuffelBag"), 0, "B still has none")
		cancelPop(attachment, playerA)
		charA:Destroy()
		charB:Destroy()
		template:Destroy()
	end)

	suite:test("Forget removes any equipped clone, same as an explicit detach", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local character = tempCharacter()
		local player = fakePlayer(character)

		attachment:Sync(player, true)
		attachment:Forget(player)
		expect.equal(attachment._worn[player], nil, "tracking cleared -- pop-out started, same as an explicit detach")
		expect.truthy(attachment._popTweens[player] ~= nil, "clone is mid-shrink, not yet destroyed")
		cancelPop(attachment, player)
		character:Destroy()
		template:Destroy()
	end)

	suite:test("two players each independently track their own welded clone", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local charA, charB = tempCharacter(), tempCharacter()
		local playerA, playerB = fakePlayer(charA), fakePlayer(charB)

		attachment:Sync(playerA, true)
		attachment:Sync(playerB, true)
		attachment:Sync(playerA, false)

		expect.equal(attachment._worn[playerA], nil, "A detaching -- tracking cleared")
		expect.truthy(attachment._popTweens[playerA] ~= nil, "A mid-shrink")
		expect.equal(countNamed(charB, "DuffelBag"), 1, "B untouched")
		cancelPop(attachment, playerA)
		cancelPop(attachment, playerB)
		charA:Destroy()
		charB:Destroy()
		template:Destroy()
	end)

	-- Pop-in (spec addendum, 2026-09-17): starts small and tweens up to full
	-- size with an Elastic "pop" -- confirmed live that Model:ScaleTo()
	-- leaves PrimaryPart.CFrame unchanged (it scales around the model's own
	-- pivot), so this only ever checks Size, never position/weld drift.
	suite:test("Sync(player, true) starts the clone at a small scale and pops it up to full size", function(expect)
		local template = tempTemplate()
		local originalSize = template.PrimaryPart.Size
		local attachment = DuffelBagAttachment.new({ template = template })
		local character = tempCharacter()
		local player = fakePlayer(character)

		attachment:Sync(player, true)
		local clone = character:FindFirstChild("DuffelBag")
		expect.truthy(clone ~= nil, "clone exists")
		local shrunkSize = clone.PrimaryPart.Size
		expect.truthy(shrunkSize.X < originalSize.X * 0.5, "starts noticeably smaller than full size")

		local tween = attachment._popTweens[player]
		expect.truthy(tween ~= nil, "a pop-in tween is in flight")
		if tween then
			expect.equal(tween.PlaybackState, Enum.PlaybackState.Playing, "actively playing")
		end

		cancelPop(attachment, player)
		character:Destroy()
		template:Destroy()
	end)

	suite:test("detach's pop-out immediately starts shrinking the still-present clone (destruction deferred to natural completion)", function(expect)
		local template = tempTemplate()
		local originalSize = template.PrimaryPart.Size
		local attachment = DuffelBagAttachment.new({ template = template })
		local character = tempCharacter()
		local player = fakePlayer(character)

		attachment:Sync(player, true)
		local clone = character:FindFirstChild("DuffelBag")

		attachment:Sync(player, false)
		expect.truthy(clone.Parent ~= nil, "still present -- shrinking, not yet destroyed")
		-- ScaleTo(1) is re-applied synchronously at the START of the pop-out
		-- (tweenScale's own fromScale snap) regardless of whatever scale the
		-- pop-in tween had reached -- so this checks it is AT full size at the
		-- instant the shrink begins, not that it has already shrunk.
		-- (full size is WORN_SCALE of the template since 2026-12-17 night: the bag no longer runs through the torso)
		expect.truthy((clone.PrimaryPart.Size - originalSize * DuffelBagAttachment.WORN_SCALE).Magnitude < 0.01,
			"snapped to its worn size at the instant the shrink starts")

		cancelPop(attachment, player)
		character:Destroy()
		template:Destroy()
	end)

	-- Spec addendum, 2026-09-17: claim/forfeiture/forced-eject must never be
	-- held up by a cosmetic shrink -- a fresh attach for the SAME player must
	-- be able to start immediately, independent of any still-shrinking old
	-- clone left over from a prior detach.
	suite:test("a fresh attach right after detach starts independently, without waiting on the old clone's pop-out", function(expect)
		local template = tempTemplate()
		local attachment = DuffelBagAttachment.new({ template = template })
		local character = tempCharacter()
		local player = fakePlayer(character)

		attachment:Sync(player, true)
		cancelPop(attachment, player)
		local oldClone = character:FindFirstChild("DuffelBag")

		attachment:Sync(player, false) -- old clone starts shrinking, NOT yet destroyed
		expect.truthy(oldClone.Parent ~= nil, "old clone still mid-shrink")

		local ok = pcall(function() attachment:Sync(player, true) end) -- immediately re-attach
		expect.truthy(ok, "no error")
		expect.equal(countNamed(character, "DuffelBag"), 2, "old (shrinking) clone and new (growing) clone coexist briefly")
		expect.truthy(attachment._worn[player] ~= oldClone, "tracking points at the NEW clone, not the old one")

		-- Let the old clone's own pop-out finish on its own -- it is not
		-- tracked by attachment._popTweens[player] anymore (overwritten by the
		-- new pop-in), so it must be found and settled directly for cleanup.
		for _, d in ipairs(character:GetChildren()) do
			if d == oldClone then
				pcall(function() oldClone:Destroy() end)
			end
		end
		cancelPop(attachment, player)
		character:Destroy()
		template:Destroy()
	end)

	return suite:run()
end

-- The crew rob with you (2026-12-09 evening, developer: "When you rob places, I wnat the crew to spread out and help you
-- rob, tehy can also carry duffel bag sizes for you too actually. (for crew that can rob)"; pickers "Rob + own duffel",
-- "By rarity"): who may rob and how big a bag (Crew.Config), the crew's bags (Heist.Services.CrewBags) against a
-- stand-in bank, and a crew member's rob of a stand-in register (SharedSystems.RobbableObject:CrewRob).
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerScriptService = game:GetService("ServerScriptService")
	local CrewConfig = require(ReplicatedStorage.Crew.Config)
	local CrewBags = require(ServerScriptService.Heist.Services.CrewBags)
	local RobbableObject = require(ReplicatedStorage.SharedSystems.RobbableObject)
	local expect = t.expect

	-- A bank with the parts CrewBags and RobbableObject ask: state, run id, who takes part, the bag cap.
	local function standInBank()
		local bank = { state = "Active", runId = 1, inRun = {} }
		function bank:GetState() return self.state end
		function bank:GetRunId() return self.runId end
		function bank:IsParticipant(p) return self.inRun[p] == true end
		function bank:GetDuffelCap() return 4000 end -- (the owner's own passes: never the crew's)
		function bank:GetBaseDuffelCap() return 1000 end
		return bank
	end
	local owner = game:GetService("Players"):GetPlayers()[1] or (Instance.new("Folder") :: any)

	t.test("who robs: everyone but Marv and Trevor; Penny twice as fast; bags by rarity", function()
		expect.falsy(CrewConfig.canRob("Dozer"))
		expect.falsy(CrewConfig.canRob("Titan"))
		expect.truthy(CrewConfig.canRob("Penny"))
		expect.truthy(CrewConfig.canRob("Vinnie"))
		expect.equal(CrewConfig.trait("Penny").robSpeed, 2)
		for _, character in CrewConfig.CHARACTERS do
			local share = CrewConfig.bagShare(character.key)
			-- (times its trait's bag: Fredo the Bag man since 2026-12-18)
			expect.near(share, CrewConfig.BAG_SHARE[character.rarity] * (CrewConfig.trait(character.key).bag or 1), 0.0001)
			-- the minus line says so for exactly the ones that cannot
			expect.equal(CrewConfig.canRob(character.key), string.find(character.minus, "can't rob", 1, true) == nil)
		end
		expect.truthy(CrewConfig.BAG_SHARE.Common < CrewConfig.BAG_SHARE.Rare and CrewConfig.BAG_SHARE.Epic < CrewConfig.BAG_SHARE.Legendary)
	end)

	t.test("the crew bag limit (2026-12-17 night): a share of the base bag, x2 with CREW DUFFELS only", function()
		local CrewRobbery = require(ServerScriptService.Crew.CrewRobbery)
		local bank = standInBank()
		local who = Instance.new("Folder") -- (a stand-in owner: only its pass attribute is read)
		expect.equal(CrewConfig.BAG_SHARE.Common, 0.25)
		expect.equal(CrewConfig.BAG_SHARE.Legendary, 0.75)
		expect.equal(CrewRobbery.capFor({ key = "Rookie", owner = who }, bank), 250)
		expect.equal(CrewRobbery.capFor({ key = "Goldie", owner = who }, bank), 750)
		who:SetAttribute("GamepassOwned_" .. CrewConfig.BAG_PASS, true)
		expect.equal(CrewRobbery.capFor({ key = "Rookie", owner = who }, bank), 500)
		expect.equal(CrewRobbery.capFor({ key = "Goldie", owner = who }, bank), 1500)
		-- the pass is a real shop entry whose key the crew reads
		local Constants = require(ReplicatedStorage.Monetization.Constants)
		local found = false
		for _, pass in Constants.Gamepasses do
			found = found or pass.key == CrewConfig.BAG_PASS
		end
		expect.truthy(found)
		expect.equal(Constants.ownedAttributeFor(CrewConfig.BAG_PASS), "GamepassOwned_" .. CrewConfig.BAG_PASS)
		who:Destroy()
	end)

	t.test("never stuck walking (2026-12-17 night): no 1.5 studs gained in WALK_STUCK s gives the object up for SKIP_FOR s", function()
		local CrewRobbery = require(ServerScriptService.Crew.CrewRobbery)
		local object = {}
		local member, job = {}, { object = object }
		expect.truthy(CrewRobbery.progressing(member, job, 20, 0))
		expect.truthy(CrewRobbery.progressing(member, job, 19, 3)) -- (under 1.5 gained, still inside WALK_STUCK)
		expect.truthy(CrewRobbery.progressing(member, job, 17, 3.5)) -- (gained: the clock starts over)
		expect.truthy(CrewRobbery.progressing(member, job, 16.5, 7))
		expect.falsy(CrewRobbery.progressing(member, job, 16.5, 3.5 + CrewRobbery.WALK_STUCK + 0.1))
		expect.equal(member.skip[object], 3.5 + CrewRobbery.WALK_STUCK + 0.1 + CrewRobbery.SKIP_FOR)
	end)

	t.test("crew bags: count only in their own live run, bank with the owner, a dead member's bag taken out", function()
		local bank, other = standInBank(), standInBank()
		bank.inRun[owner] = true
		other.inRun[owner] = true
		CrewBags.forget(owner)
		CrewBags.add(owner, bank, 1, 300)
		CrewBags.add(owner, bank, 1, 200)
		CrewBags.add(owner, bank, 2, 400)
		CrewBags.add(owner, other, 3, 50)
		CrewBags.add(owner, bank, 2, -5) -- (refused)
		CrewBags.add(owner, bank, 2, 0 / 0) -- (refused)
		expect.equal(CrewBags.bag(owner, 1), 500)
		expect.equal(CrewBags.bag(owner, 1, other), 0)
		expect.equal(CrewBags.total(owner, bank), 900)
		local taken, from = CrewBags.take(owner, 2)
		expect.equal(taken, 400)
		expect.equal(from, bank)
		expect.equal(CrewBags.total(owner, bank), 500)
		bank.inRun[owner] = nil
		expect.equal(CrewBags.total(owner, bank), 0) -- (not taking part: nothing banks)
		bank.inRun[owner] = true
		expect.equal(CrewBags.claim(owner, bank), 500)
		expect.equal(CrewBags.total(owner, bank), 0)
		expect.equal(CrewBags.total(owner, other), 50)
		other.runId += 1 -- (that run ended: its bags are gone)
		expect.equal(CrewBags.total(owner, other), 0)
		CrewBags.forget(owner)
		CrewBags.publish(owner) -- (the HUD's attributes off again)
		expect.equal(owner:GetAttribute("CrewBag"), nil)
	end)

	t.test("a crew member robs a register for its owner once, with the robbed state; not outside the run", function()
		local model = Instance.new("Model")
		local part = Instance.new("Part")
		part.Anchored = true
		part.Parent = model
		Instance.new("ParticleEmitter").Parent = part
		Instance.new("Highlight").Parent = model
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Rob Register"
		prompt.HoldDuration = 2
		local bank = standInBank()
		local object = RobbableObject.new(model, { bank = bank, promptTemplate = prompt, amount = 250 })
		expect.truthy(RobbableObject.live[object])
		object:OnSessionStart()
		expect.falsy(object:IsOpenFor(owner)) -- (the owner is not in the run)
		expect.equal(object:CrewRob(owner), nil)
		bank.inRun[owner] = true
		expect.truthy(object:IsOpenFor(owner))
		expect.equal(object:CrewRob(owner), 250)
		expect.equal(model:GetAttribute("Robbed"), true)
		expect.equal(object:CrewRob(owner), nil) -- (once)
		object:Destroy()
		expect.falsy(RobbableObject.live[object])
		model:Destroy()
	end)
end

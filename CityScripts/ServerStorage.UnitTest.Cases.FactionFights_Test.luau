-- Faction fights (2026-11-20): police and criminal NPCs take each other as targets (EnemyAI:_accepts / _hostileTo) and
-- their shots land on each other (canDamageHumanoid); same-faction NPCs and heist guards stay safe from AI fire.
return function(t)
	local CollectionService = game:GetService("CollectionService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerScriptService = game:GetService("ServerScriptService")
	local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI)
	local EnemyConstants = require(ReplicatedStorage.Enemy.Constants)
	local canDamageHumanoid = require(ReplicatedStorage.Blaster.Utility.canDamageHumanoid)
	local expect = t.expect

	local made = {}
	local function npc(faction: string, guard: boolean?): Model
		local model = Instance.new("Model")
		model:SetAttribute("Faction", faction)
		if guard then
			model:SetAttribute("WitnessRole", "Guard")
		end
		CollectionService:AddTag(model, EnemyConstants.ENEMY_TAG)
		Instance.new("Humanoid").Parent = model
		table.insert(made, model)
		return model
	end
	local function fakeEnemy(model: Model)
		return setmetatable({ character = model, config = {} }, EnemyAI)
	end

	local ok, err = pcall(function()
		local cop, cop2, thug, guard = npc("Police"), npc("Police"), npc("Criminal"), npc("Police", true)

		t.test("a police NPC accepts a criminal NPC, not another officer or itself", function()
			local ai = fakeEnemy(cop)
			expect.truthy(ai:_accepts(thug))
			expect.falsy(ai:_accepts(cop2))
			expect.falsy(ai:_accepts(cop))
		end)

		t.test("a criminal NPC accepts a police NPC", function()
			expect.truthy(fakeEnemy(thug):_accepts(cop))
		end)

		t.test("priority: a criminal takes a police NPC before a nearer player; police take the player first, and both switch to it mid-fight", function()
			local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver)
			local savedPlayers, savedSight = EnemyAI._players, ShotResolver.hasLineOfSight
			local function body(x: number, faction: string?): (Model, Humanoid)
				local model = Instance.new("Model")
				local root = Instance.new("Part")
				root.Name = "HumanoidRootPart"
				root.Anchored = true
				root.Position = Vector3.new(x, 5000, 0)
				root.Parent = model
				local humanoid = Instance.new("Humanoid")
				humanoid.Parent = model
				if faction then
					model:SetAttribute("Faction", faction)
				end
				model.Parent = workspace
				table.insert(made, model)
				return model, humanoid
			end
			local playerBody = body(5)
			local crookBody, crookHumanoid = body(40, "Criminal")
			local copNpcBody, copNpcHumanoid = body(40, "Police")
			local crook = { character = crookBody, humanoid = crookHumanoid, state = "Patrol", destroyed = false }
			local copNpc = { character = copNpcBody, humanoid = copNpcHumanoid, state = "Patrol", destroyed = false }
			EnemyAI._activeEnemies[crook] = true
			EnemyAI._activeEnemies[copNpc] = true
			local stand = { Name = "P", Character = playerBody }
			EnemyAI._players = function() return { stand } end
			ShotResolver.hasLineOfSight = function() return true end
			local function fighter(faction: string)
				local ai = setmetatable({ character = npc(faction), config = { detectionRadius = 100 } }, EnemyAI)
				ai._eyePosition = function() return Vector3.new(0, 5000, 0) end
				return ai
			end
			local cop, criminal = fighter("Police"), fighter("Criminal")
			local okCase, errCase = pcall(function()
				expect.equal(cop:_findVisibleTarget(), stand) -- police: the player first
				expect.equal(criminal:_findVisibleTarget(), copNpcBody) -- criminals: the police NPC first
				EnemyAI._players = function() return {} end
				expect.equal(cop:_findVisibleTarget(), crookBody) -- police with no player in sight: the criminal
				-- While fighting: a cop on a criminal switches to a player who comes into sight; a criminal on a player
				-- switches to a police NPC; one already on what it wants first stays.
				EnemyAI._players = function() return { stand } end
				cop.target = crookBody
				expect.truthy(cop:_preferBetterTarget(1))
				expect.equal(cop.target, stand)
				criminal.target = stand
				expect.truthy(criminal:_preferBetterTarget(1))
				expect.equal(criminal.target, copNpcBody)
				expect.falsy(criminal:_preferBetterTarget(5))
				expect.falsy(cop:_preferBetterTarget(5))
			end)
			EnemyAI._activeEnemies[crook] = nil
			EnemyAI._activeEnemies[copNpc] = nil
			EnemyAI._players, ShotResolver.hasLineOfSight = savedPlayers, savedSight
			if not okCase then
				error(errCase, 0)
			end
		end)

		t.test("drawing fire (crew B6): police take a crew member with Taunt in its range before the player, also mid-fight; out of range, the player", function()
			local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver)
			local savedPlayers, savedSight, savedWanted = EnemyAI._players, ShotResolver.hasLineOfSight, EnemyAI.crewWanted
			local function body(x: number, faction: string?): (Model, Humanoid)
				local model = Instance.new("Model")
				local root = Instance.new("Part")
				root.Name = "HumanoidRootPart"
				root.Anchored = true
				root.Position = Vector3.new(x, 5000, 0)
				root.Parent = model
				local humanoid = Instance.new("Humanoid")
				humanoid.Parent = model
				if faction then
					model:SetAttribute("Faction", faction)
				end
				model.Parent = workspace
				table.insert(made, model)
				return model, humanoid
			end
			local playerBody = body(5)
			local tankBody, tankHumanoid = body(40, "Crew")
			tankBody:SetAttribute("Taunt", 60)
			local tank = { character = tankBody, humanoid = tankHumanoid, state = "Patrol", destroyed = false }
			EnemyAI._activeEnemies[tank] = true
			local stand = { Name = "P", Character = playerBody }
			EnemyAI._players = function() return { stand } end
			ShotResolver.hasLineOfSight = function() return true end
			EnemyAI.crewWanted = function() return true end
			local cop = setmetatable({ character = npc("Police"), config = { detectionRadius = 100 } }, EnemyAI)
			cop._eyePosition = function() return Vector3.new(0, 5000, 0) end
			local okCase, errCase = pcall(function()
				expect.equal(cop:_findVisibleTarget(), tankBody) -- the taunter before the nearer player
				cop.target = stand
				expect.truthy(cop:_preferBetterTarget(1)) -- on the player: switches to the taunter
				expect.equal(cop.target, tankBody)
				expect.falsy(cop:_preferBetterTarget(5)) -- on the taunter: stays
				tankBody:SetAttribute("Taunt", 20) -- 40 studs off, a 20-stud range: out of it
				expect.equal(cop:_findVisibleTarget(), stand)
				EnemyAI.crewWanted = function() return false end -- its owner not wanted: police leave it alone
				tankBody:SetAttribute("Taunt", 60)
				expect.equal(cop:_findVisibleTarget(), stand)
			end)
			EnemyAI._activeEnemies[tank] = nil
			EnemyAI._players, ShotResolver.hasLineOfSight, EnemyAI.crewWanted = savedPlayers, savedSight, savedWanted
			if not okCase then
				error(errCase, 0)
			end
		end)

		t.test("AI shots hurt the other faction only, never a heist guard", function()
			expect.truthy(canDamageHumanoid(cop, thug:FindFirstChildOfClass("Humanoid") :: Humanoid))
			expect.truthy(canDamageHumanoid(thug, cop:FindFirstChildOfClass("Humanoid") :: Humanoid))
			expect.falsy(canDamageHumanoid(cop, cop2:FindFirstChildOfClass("Humanoid") :: Humanoid))
			expect.falsy(canDamageHumanoid(thug, guard:FindFirstChildOfClass("Humanoid") :: Humanoid))
		end)
	end)
	for _, model in made do
		model:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

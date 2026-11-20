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

		t.test("a hostile NPC in sight comes before a nearer player (faction priority)", function()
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
			local crook = { character = crookBody, humanoid = crookHumanoid, state = "Patrol", destroyed = false }
			EnemyAI._activeEnemies[crook] = true
			EnemyAI._players = function() return { { Name = "P", Character = playerBody } } end
			ShotResolver.hasLineOfSight = function() return true end
			local copBody = npc("Police")
			local ai = setmetatable({ character = copBody, config = { detectionRadius = 100 } }, EnemyAI)
			ai._eyePosition = function() return Vector3.new(0, 5000, 0) end
			local okCase, errCase = pcall(function()
				expect.equal(ai:_findVisibleTarget(), crookBody)
			end)
			EnemyAI._activeEnemies[crook] = nil
			EnemyAI._players, ShotResolver.hasLineOfSight = savedPlayers, savedSight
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

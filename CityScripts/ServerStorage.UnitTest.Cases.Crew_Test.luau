-- Crew (2026-12-06, crew phase B2, Crew.CrewService): where a member stands and when it moves, and who it fights and hurts
-- (EnemyAI:_accepts / _hostileTo, canDamageHumanoid).
return function(t)
	local CollectionService = game:GetService("CollectionService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerScriptService = game:GetService("ServerScriptService")
	local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI)
	local CrewService = require(ServerScriptService.Crew.CrewService)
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
	local function hum(model: Model): Humanoid
		return model:FindFirstChildOfClass("Humanoid") :: Humanoid
	end

	local savedWanted = EnemyAI.crewWanted
	local ok, err = pcall(function()
		t.test("spots: rows of three, 4 studs apart, the first row 5 behind the owner", function()
			local owner = CFrame.new(10, 0, 0) -- facing -Z, so behind is +Z
			expect.equal(CrewService.formationSpot(owner, 1), Vector3.new(6, 0, 5))
			expect.equal(CrewService.formationSpot(owner, 2), Vector3.new(10, 0, 5))
			expect.equal(CrewService.formationSpot(owner, 3), Vector3.new(14, 0, 5))
			expect.equal(CrewService.formationSpot(owner, 4), Vector3.new(6, 0, 9))
		end)

		t.test("moves: stands near its spot, walks and runs after it, put back beyond TELEPORT_AT", function()
			expect.equal(CrewService.mode(5, 10, false, false), "stand")
			expect.equal(CrewService.mode(10, 14, false, false), "walk")
			expect.equal(CrewService.mode(5, 10, true, false), "walk") -- once moving, on until FOLLOW_STOP
			expect.equal(CrewService.mode(2, 6, true, false), "stand")
			expect.equal(CrewService.mode(1, 6, false, true), "walk") -- never stands behind a moving owner
			expect.equal(CrewService.mode(30, 34, false, true), "run")
			expect.equal(CrewService.mode(30, CrewService.TELEPORT_AT + 1, false, false), "teleport")
		end)

		t.test("pace: the owner's speed on the spot, faster behind it, slower ahead, never stopped", function()
			expect.equal(CrewService.paceSpeed(20, 2), 20)
			expect.equal(CrewService.paceSpeed(20, 6), 26)
			expect.equal(CrewService.paceSpeed(20, 15), 28)
			expect.equal(CrewService.paceSpeed(20, 0), 17)
			expect.equal(CrewService.paceSpeed(3, 0), 4)
			expect.equal(CrewService.paceSpeed(0, 10), CrewService.STILL_WALK)
		end)

		local crew, crew2, cop, guard, thug = npc("Crew"), npc("Crew"), npc("Police"), npc("Police", true), npc("Criminal")

		t.test("targets: never a player; police only while the owner is wanted; gangs always; guards never", function()
			local player = {} -- (a stand-in: a crew member refuses every player before reading it)
			expect.falsy(fakeEnemy(crew):_accepts(player))
			EnemyAI.crewWanted = function()
				return false
			end
			expect.falsy(fakeEnemy(crew):_accepts(cop))
			expect.falsy(fakeEnemy(cop):_accepts(crew))
			expect.truthy(fakeEnemy(crew):_accepts(thug))
			expect.truthy(fakeEnemy(thug):_accepts(crew))
			EnemyAI.crewWanted = function()
				return true
			end
			expect.truthy(fakeEnemy(crew):_accepts(cop))
			expect.truthy(fakeEnemy(cop):_accepts(crew))
			expect.falsy(fakeEnemy(crew):_accepts(guard))
			expect.falsy(fakeEnemy(guard):_accepts(crew))
			expect.falsy(fakeEnemy(crew):_accepts(crew2))
			EnemyAI.crewWanted = savedWanted
		end)

		t.test("wanted: a member with no owner in the game is not", function()
			expect.falsy(EnemyAI.crewWanted(crew))
		end)

		t.test("damage: a player never hurts a crew; police and gangs do; crews never hurt each other", function()
			local player = { IsA = function(_, class: string): boolean
				return class == "Player"
			end }
			expect.falsy(canDamageHumanoid(player :: any, hum(crew)))
			expect.truthy(canDamageHumanoid(player :: any, hum(thug))) -- (as before)
			expect.truthy(canDamageHumanoid(cop, hum(crew)))
			expect.truthy(canDamageHumanoid(thug, hum(crew)))
			expect.truthy(canDamageHumanoid(crew, hum(cop)))
			expect.falsy(canDamageHumanoid(crew, hum(crew2)))
			expect.falsy(canDamageHumanoid(crew, hum(guard)))
		end)
	end)
	EnemyAI.crewWanted = savedWanted
	for _, model in made do
		model:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

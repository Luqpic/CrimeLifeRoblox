-- NPC against NPC (2026-12-09 afternoon, developer: "it feels sluggish, unresponsive and not chaotic enough"; pickers
-- "Instant reactions", "Everyone shoots", "Hit reactions between NPCs", "Strafe and dodge", "Melee lunges", "Gangs leave
-- turf in a fight", "Spread out, no stacking", "Crew finishers", "Callouts and taunts", "Throwables", kill time "About 4
-- s"): the pure parts (Enemy.Combat's NPC pace, Tactics' gun slack, EnemyMoves' lunge reach, Throwables' odds, Callouts'
-- lines) and the rules on stand-in models (who is out of a fight, who goes down, what a crew member may finish).
return function(t)
	local CollectionService = game:GetService("CollectionService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerScriptService = game:GetService("ServerScriptService")
	local Combat = require(ReplicatedStorage.Enemy.Combat)
	local ENEMY_TAG = require(ReplicatedStorage.Enemy.Constants).ENEMY_TAG
	local Scripts = ServerScriptService.Enemy.Scripts
	local expect = t.expect

	local function body(attributes: { [string]: any }, health: number?, tagged: boolean?): Model
		local model = Instance.new("Model")
		local humanoid = Instance.new("Humanoid")
		humanoid.MaxHealth = 100
		humanoid.Health = health or 100
		humanoid.Parent = model
		for k, v in attributes do
			model:SetAttribute(k, v)
		end
		if tagged ~= false then
			CollectionService:AddTag(model, ENEMY_TAG)
		end
		return model
	end

	t.test("pace: no aim line and Combat's NPC_ numbers against an NPC; players keep theirs", function()
		local someone = game:GetService("Players"):GetPlayers()[1]
		if someone then
			expect.truthy(Combat.atPlayer(someone))
		end
		expect.falsy(Combat.atPlayer(Instance.new("Model")))
		expect.falsy(Combat.atPlayer(nil))
		expect.equal(Combat.reactionTime(false, true), Combat.NPC_REACTION)
		expect.equal(Combat.reactionTime(true, true), Combat.NPC_REACTION)
		expect.equal(Combat.reactionTime(false), 0.6) -- (a player still gets the wind-up)
		expect.truthy(Combat.NPC_REACTION < 0.3)
		local rng = Random.new(3)
		for _ = 1, 100 do
			local pause = Combat.burstPause(rng, true)
			expect.truthy(pause >= Combat.NPC_BURST_PAUSE_MIN and pause <= Combat.NPC_BURST_PAUSE_MAX)
			expect.truthy(Combat.burstPause(rng) >= Combat.BURST_PAUSE_MIN)
		end
		expect.near(Combat.shotInterval(false, 60 / 480, true), Combat.NPC_SEMI_MIN_INTERVAL)
		expect.near(Combat.shotInterval(false, 60 / 480), Combat.SEMI_MIN_INTERVAL)
		expect.near(Combat.shotInterval(true, 0.1, true), 0.1)
		expect.near(Combat.npcOnNpc(4), 4 * Combat.NPC_VS_NPC_DAMAGE)
		expect.near(Combat.npcOnNpc(4, true), 4 * Combat.NPC_ON_CREW_DAMAGE)
		expect.truthy(Combat.NPC_ON_CREW_DAMAGE < Combat.NPC_VS_NPC_DAMAGE)
		expect.truthy(Combat.FIGHT_THINK_INTERVAL < require(ReplicatedStorage.Enemy.Constants).THINK_INTERVAL)
	end)

	t.test("turf: a gun member chases GUN_CHASE_SLACK studs out, a melee one MELEE_CHASE_SLACK", function()
		local Tactics = require(Scripts.Tactics)
		local home = Vector3.zero
		expect.truthy(Tactics.mayChaseOut(home, Vector3.new(60 + 39, 0, 0), 60, Tactics.GUN_CHASE_SLACK))
		expect.falsy(Tactics.mayChaseOut(home, Vector3.new(60 + 41, 0, 0), 60, Tactics.GUN_CHASE_SLACK))
		expect.truthy(Tactics.mayChaseOut(home, Vector3.new(60 + 59, 0, 0), 60)) -- (melee: the default slack)
		expect.truthy(Tactics.NPC_COVER_SECONDS < Tactics.COVER_SECONDS and Tactics.NPC_COVER_CHANCE < Tactics.COVER_CHANCE)
	end)

	t.test("lunge: only from LUNGE_MIN to LUNGE_RANGE studs, stopping LUNGE_STOP short", function()
		local EnemyMoves = require(Scripts.EnemyMoves)
		expect.equal(EnemyMoves.lungeReach(Vector3.zero, Vector3.new(EnemyMoves.LUNGE_MIN - 1, 0, 0)), nil)
		expect.equal(EnemyMoves.lungeReach(Vector3.zero, Vector3.new(EnemyMoves.LUNGE_RANGE + 1, 0, 0)), nil)
		expect.near(EnemyMoves.lungeReach(Vector3.zero, Vector3.new(10, 3, 0)) :: number, 10 - EnemyMoves.LUNGE_STOP)
	end)

	t.test("throwables: a group draws more throws than a lone target; grenade or molotov by the roll", function()
		local Throwables = require(Scripts.Throwables)
		local points = { Vector3.new(0, 0, 0), Vector3.new(3, 5, 0), Vector3.new(20, 0, 0) }
		expect.equal(Throwables.countNear(points, Vector3.zero, Throwables.GROUP_RADIUS), 2)
		expect.equal(Throwables.chance(2), Throwables.GROUP_CHANCE)
		expect.equal(Throwables.chance(1), Throwables.LONE_CHANCE)
		expect.truthy(Throwables.GROUP_CHANCE > Throwables.LONE_CHANCE)
		expect.equal(Throwables.kindFor(0), "Grenade")
		expect.equal(Throwables.kindFor(0.99), "Molotov")
		expect.equal(type(Throwables.lob), "function")
	end)

	t.test("callouts: a line per side, registered with the officers' bubble, no dash as punctuation", function()
		local Callouts = require(Scripts.Callouts)
		local PoliceBrain = require(ServerScriptService.Wanted.PoliceBrain)
		local gang, crew, cop = Instance.new("Model"), Instance.new("Model"), Instance.new("Model")
		gang:SetAttribute("Faction", "Criminal")
		crew:SetAttribute("Faction", "Crew")
		cop:SetAttribute("Faction", "Police")
		expect.equal(Callouts.keyFor(gang, "Taunt"), "gangTaunt")
		expect.equal(Callouts.keyFor(crew, "Finish"), "crewFinish")
		expect.equal(Callouts.keyFor(cop, "Taunt"), nil)
		expect.equal(Callouts.keyFor(gang, "Finish"), nil) -- (a gang has no finisher line)
		for key, lines in Callouts.LINES do
			expect.equal(PoliceBrain.LINES[key], lines)
			for _, line in lines do
				expect.falsy(string.find(line, " - ", 1, true))
			end
		end
	end)

	t.test("out of a fight: down, dazed or being finished; never a crew member down", function()
		local EnemyAI = require(Scripts.EnemyAI)
		local Downed = require(Scripts.Downed)
		expect.truthy(EnemyAI.outOfFight(body({ Downed = true })))
		expect.truthy(EnemyAI.outOfFight(body({ Wounded = true })))
		expect.truthy(EnemyAI.outOfFight(body({ TakenDown = true })))
		expect.falsy(EnemyAI.outOfFight(body({})))
		expect.falsy(EnemyAI.outOfFight(nil))
		expect.truthy(Downed.willDown(body({ Faction = "Criminal" }, 20)))
		expect.falsy(Downed.willDown(body({ Faction = "Crew" }, 20)))
		expect.falsy(Downed.willDown(body({ Faction = "Criminal" }, 60)))
	end)

	t.test("crew finishers: a living tagged body crawling or dazed, not one already being finished", function()
		local Finishers = require(Scripts.Finishers)
		expect.truthy(Finishers.npcCanFinish(body({ Wounded = true })))
		expect.truthy(Finishers.npcCanFinish(body({ Crawling = true })))
		expect.falsy(Finishers.npcCanFinish(body({ Wounded = true, TakenDown = true })))
		expect.falsy(Finishers.npcCanFinish(body({})))
		expect.falsy(Finishers.npcCanFinish(body({ Wounded = true }, nil, false)))
		expect.falsy(Finishers.npcCanFinish(body({ Wounded = true }, 0)))
	end)
end

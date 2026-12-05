-- Wounded finishers and stealth takedowns (combat, 2026-11-20): ServerScriptService.Enemy.Scripts.Finishers.
return function(t)
	local Finishers = require(game:GetService("ServerScriptService").Enemy.Scripts.Finishers)
	local expect = t.expect

	t.test("isBehind: within range and outside the enemy's front half-cone only", function()
		local enemy = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -1)) -- looking toward -z
		expect.equal(Finishers.isBehind(enemy, Vector3.new(0, 0, 3), 5), true)
		expect.equal(Finishers.isBehind(enemy, Vector3.new(1, 0, 3), 5), true)
		expect.equal(Finishers.isBehind(enemy, Vector3.new(0, 0, -3), 5), false)
		expect.equal(Finishers.isBehind(enemy, Vector3.new(3, 0, 0), 5), false)
		expect.equal(Finishers.isBehind(enemy, Vector3.new(0, 0, 6), 5), false)
	end)

	t.test("unaware: no target or searching; a guard without Aware (2026-11-21)", function()
		local model = Instance.new("Model")
		expect.equal(Finishers.unaware({ target = nil, state = "Patrol" }, model), true)
		expect.equal(Finishers.unaware({ target = "someone", state = "Search" }, model), true)
		expect.equal(Finishers.unaware({ target = "someone", state = "Attack" }, model), false)
		expect.equal(Finishers.unaware(nil, model), true)
		model:SetAttribute("Aware", true)
		expect.equal(Finishers.unaware(nil, model), false)
		model:Destroy()
	end)

	t.test("stand: the enemy faces the player's mark, the player stands gap studs out facing back (2026-12-02)", function()
		local enemyCFrame, playerCFrame = Finishers.stand(Vector3.new(10, 3, 0), Vector3.new(1, 0, 0), 4.4, 2.5)
		expect.near((playerCFrame.Position - Vector3.new(14.4, 2.5, 0)).Magnitude, 0, 1e-4)
		expect.near(enemyCFrame.LookVector:Dot(Vector3.new(1, 0, 0)), 1, 1e-4)
		expect.near(playerCFrame.LookVector:Dot(Vector3.new(-1, 0, 0)), 1, 1e-4)
		expect.near((enemyCFrame.Position - Vector3.new(10, 3, 0)).Magnitude, 0, 1e-4)
	end)

	t.test("MOVES: every finisher's blows land before its kill, and the clips are listed (2026-12-02)", function()
		local Clips = require(game:GetService("ReplicatedStorage").Combat.Clips)
		expect.equal(#Finishers.MOVES, 3)
		for n, move in Finishers.MOVES do
			for _, frame in move.impacts do
				expect.truthy(frame < move.length and frame < move.kill)
			end
			expect.truthy(Clips.id("Finish" .. n))
			expect.truthy(Clips.id("Finished" .. n))
		end
		expect.truthy(Clips.id("Dazed"))
	end)

	t.test("stomp only while crawling; who goes down (2026-12-05 late)", function()
		local CollectionService = game:GetService("CollectionService")
		local ENEMY_TAG = require(game:GetService("ReplicatedStorage").Enemy.Constants).ENEMY_TAG
		local Downed = require(game:GetService("ServerScriptService").Enemy.Scripts.Downed)
		local function body(tag: string, health: number): (Model, Humanoid)
			local model = Instance.new("Model")
			local humanoid = Instance.new("Humanoid")
			humanoid.MaxHealth = 100
			humanoid.Health = health
			humanoid.Parent = model
			CollectionService:AddTag(model, tag)
			return model, humanoid
		end
		-- the stomp: a downed body only once its crawl plays (not while it lands, not while it gets up)
		local civ, civHumanoid = body("Civilian", 5)
		civ:SetAttribute("Downed", true)
		expect.equal(Finishers.onGround(civ), false)
		civ:SetAttribute("Crawling", true)
		expect.equal(Finishers.onGround(civ), true)
		civHumanoid.Health = 0
		expect.equal(Finishers.onGround(civ), false)
		civ:Destroy()
		-- down at 35 % (civilians) or 30 % (police, gangs), once a life, never when wounded
		local walker, walkerHumanoid = body("Civilian", 50)
		expect.equal(Downed.willDown(walker), false)
		walkerHumanoid.Health = 30
		expect.equal(Downed.willDown(walker), true)
		walker:SetAttribute("WasDowned", true)
		expect.equal(Downed.willDown(walker), false)
		walker:Destroy()
		local cop, copHumanoid = body(ENEMY_TAG, 32)
		expect.equal(Downed.willDown(cop), false)
		copHumanoid.Health = 25
		expect.equal(Downed.willDown(cop), true)
		cop:SetAttribute("Wounded", true)
		expect.equal(Downed.willDown(cop), false)
		cop:Destroy()
	end)

	t.test("request: refuses a model that is not a tagged enemy", function()
		local player = game:GetService("Players"):GetPlayers()[1]
		expect.truthy(player)
		local model = Instance.new("Model")
		Instance.new("Humanoid").Parent = model
		expect.equal(Finishers.request(player, model, "Finish"), false)
		expect.equal(Finishers.request(player, "nope", "Takedown"), false)
		model:Destroy()
	end)
end

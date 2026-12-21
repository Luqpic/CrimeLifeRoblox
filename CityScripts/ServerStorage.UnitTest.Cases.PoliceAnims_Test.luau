-- Police animation sets (2026-12-08, own set 2026-12-19): the template attributes EnemyAI reads (AnimIdle, AnimWalk,
-- AnimRun, AnimHit, AnimIdleCalm, AnimWalkCalm, Holster) and EnemyAI.setHolstered.
return function(t)
	local expect = t.expect
	local templates = game:GetService("ServerStorage").EnemyTemplates
	local EnemyAI = require(game:GetService("ServerScriptService").Enemy.Scripts.EnemyAI)

	t.test("Police and Armed Police have their own alert and calm sets and three hits, and both holster", function()
		for _, name in { "Police", "Armed Police" } do
			local template = templates[name]
			expect.equal(template:GetAttribute("Holster"), true) -- (gun away until needed, 2026-12-19)
			for _, key in { "AnimIdle", "AnimWalk", "AnimRun", "AnimIdleCalm", "AnimWalkCalm" } do
				expect.truthy(string.match(tostring(template:GetAttribute(key)), "^%d+$"))
			end
			local hits = 0
			for _ in string.gmatch(tostring(template:GetAttribute("AnimHit") or ""), "%d+") do
				hits += 1
			end
			expect.equal(hits, 3)
		end
	end)

	t.test("loadClips gives the calm set and a draw and holster with their grab and stow times", function()
		local rig = templates.Police:Clone()
		local animator = rig:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator")
			or Instance.new("Animator", rig:FindFirstChildOfClass("Humanoid"))
		local weapon = Instance.new("Model")
		weapon:SetAttribute("Category", "Pistol") -- (a pistol draws from the hip: CategoryClips' EquipHip and HolsterHip)
		local _, calm, draw = EnemyAI.loadClips(rig, animator, weapon)
		expect.truthy(calm.idle and calm.walk)
		expect.truthy(draw.draw and draw.holster)
		expect.truthy(type(draw.grab) == "number" and type(draw.stow) == "number")
		weapon:Destroy()
		rig:Destroy()
	end)

	t.test("setHolstered hides the weapon and gives each part back its own transparency", function()
		local weapon = Instance.new("Model")
		local solid = Instance.new("Part")
		solid.Parent = weapon
		local glass = Instance.new("Part")
		glass.Transparency = 0.5
		glass.Parent = weapon
		local ai = setmetatable({ weapon = weapon }, { __index = EnemyAI }) -- (drawing drops a patrol emote: _dropEmote)
		EnemyAI.setHolstered(ai, true)
		expect.equal(solid.Transparency, 1)
		expect.equal(glass.Transparency, 1)
		EnemyAI.setHolstered(ai, true) -- again: nothing overwritten
		EnemyAI.setHolstered(ai, false)
		expect.equal(solid.Transparency, 0)
		expect.equal(glass.Transparency, 0.5)
		weapon:Destroy()
	end)
end

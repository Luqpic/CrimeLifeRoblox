-- Police animation sets (2026-12-08): the template attributes EnemyAI reads (AnimIdle, AnimWalk, AnimRun, AnimHit,
-- Holster) and EnemyAI.setHolstered.
return function(t)
	local expect = t.expect
	local templates = game:GetService("ServerStorage").EnemyTemplates
	local EnemyAI = require(game:GetService("ServerScriptService").Enemy.Scripts.EnemyAI)

	t.test("Police and Armed Police have their own idle, walk, run and three hits; only Police holsters", function()
		for _, name in { "Police", "Armed Police" } do
			local template = templates[name]
			for _, key in { "AnimIdle", "AnimWalk", "AnimRun" } do
				expect.truthy(string.match(tostring(template:GetAttribute(key)), "^%d+$"))
			end
			local hits = 0
			for _ in string.gmatch(tostring(template:GetAttribute("AnimHit") or ""), "%d+") do
				hits += 1
			end
			expect.equal(hits, 3)
		end
		expect.equal(templates.Police:GetAttribute("Holster"), true)
		expect.equal(templates["Armed Police"]:GetAttribute("Holster"), nil)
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

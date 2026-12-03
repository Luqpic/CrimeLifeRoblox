-- Arrests and death causes (2026-12-03): the busted fine (5 % of cash per star, whole dollars, capped at five stars
-- and at the cash), its money text, and the death screen's banner and sentence for each cause (a fresh note names the
-- killer, a stale or missing one is a reset, an arrest's line wins, your own blast is your own doing). Pure: the
-- clock is injected through DeathCause._deps and restored.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Arrests = require(ServerScriptService.Wanted.Arrests)
	local DeathCause = require(ServerScriptService.Wanted.DeathCause)
	local expect = t.expect

	t.test("the fine is 5 % of cash per star, whole, capped", function()
		expect.equal(Arrests.fine(1000, 1), 50)
		expect.equal(Arrests.fine(1000, 2), 100)
		expect.equal(Arrests.fine(1000, 9), 250) -- five stars at most
		expect.equal(Arrests.fine(10, 3), 1)
		expect.equal(Arrests.fine(0, 2), 0)
		expect.equal(Arrests.fine(500, 0), 0)
		expect.equal(Arrests._money(1234567), "$1,234,567")
		expect.equal(Arrests._money(999), "$999")
		expect.equal(Arrests.wants({}, workspace), false) -- only players are arrested
	end)

	t.test("the death screen names the cause", function()
		local saved = DeathCause._deps.now
		local clock = 100
		DeathCause._deps.now = function() return clock end
		local humanoid = Instance.new("Humanoid")
		local cop = Instance.new("Model")
		cop:SetAttribute("EnemyTemplate", "Police")
		local me = Instance.new("Model") -- stands in for the dying player

		expect.equal(select(2, DeathCause.describe(me :: any, humanoid)), "You gave up on life.")
		DeathCause.note(humanoid, "shot", cop)
		local title, line = DeathCause.describe(me :: any, humanoid)
		expect.equal(title, "SHOT DOWN")
		expect.equal(line, "You were shot by the Police.")

		DeathCause.note(humanoid, "pit")
		clock += DeathCause.FRESH_SECONDS + 0.5 -- too old to be the killing blow
		expect.equal((DeathCause.describe(me :: any, humanoid)), "GAVE UP")

		DeathCause.note(humanoid, "blast", me)
		expect.equal(select(2, DeathCause.describe(me :: any, humanoid)), "You blew yourself up.")
		DeathCause.note(humanoid, "busted", nil, "You got busted! The police fined you $50.")
		title, line = DeathCause.describe(me :: any, humanoid)
		expect.equal(title, "BUSTED!")
		expect.equal(line, "You got busted! The police fined you $50.")
		DeathCause.note(humanoid, "wreck")
		expect.equal(select(2, DeathCause.describe(me :: any, humanoid)), "You crashed and your car went up in flames.")

		for kind, text in DeathCause.TEXT do
			for _, s in text do
				expect.equal(string.find(s, " - ", 1, true), nil)
			end
		end
		DeathCause._deps.now = saved
		humanoid:Destroy()
		cop:Destroy()
		me:Destroy()
	end)
end

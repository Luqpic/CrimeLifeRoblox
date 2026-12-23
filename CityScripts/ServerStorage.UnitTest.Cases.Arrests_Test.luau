-- Arrests and death causes (2026-12-03): the busted fine (5 % of cash per star, whole dollars, capped at five stars
-- and at the cash), its money text, and the death screen's banner and sentence for each cause (a fresh note names the
-- killer, a stale or missing one is a reset, your own blast is your own doing; a bust is no death since round 2, so
-- there is no busted cause), and the arrest ring (one officer walks up, the rest stand spread round). Pure: the clock is
-- injected through DeathCause._deps and restored.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Arrests = require(ServerScriptService.Wanted.Arrests)
	local DeathCause = require(ServerScriptService.Wanted.DeathCause)
	local expect = t.expect

	-- The tackle (2026-12-19, picker: "Fleeing at 1-2 stars, 30%"): a 30 % roll, a sprint faster than a running player
	-- (20), a dive that lands within its reach, and only a player is ever tackled.
	t.test("the tackle rolls 30 %, outruns a runner and only takes players", function()
		expect.equal(Arrests.TACKLE_CHANCE, 0.3)
		expect.truthy(Arrests.RUSH_SPEED > 20)
		expect.truthy(Arrests.TACKLE_MIN < Arrests.TACKLE_MAX and Arrests.TACKLE_MAX < Arrests.TACKLE_REACH)
		expect.truthy(Arrests.TACKLE_FLIGHT[1] < Arrests.TACKLE_IMPACT and Arrests.TACKLE_IMPACT < Arrests.TACKLE_FLIGHT[2])
		local ai = { target = workspace, rushUntil = os.clock() + 5 }
		expect.equal(Arrests.tackleStep(ai, os.clock()), false)
		expect.equal(ai.rushUntil, nil)
	end)

	t.test("the fine is 5 % of cash per star, whole, capped", function()
		expect.equal(Arrests.fine(1000, 1), 50)
		expect.equal(Arrests.fine(1000, 2), 100)
		expect.equal(Arrests.fine(1000, 9), 250) -- five stars at most
		expect.equal(Arrests.fine(10, 3), 1)
		expect.equal(Arrests.fine(0, 2), 0)
		expect.equal(Arrests.fine(500, 0), 0)
		expect.equal(Arrests._money(1234567), "1,234,567 cash")
		expect.equal(Arrests._money(999), "999 cash")
		expect.equal(Arrests.wants({}, workspace), false) -- only players are arrested
	end)

	-- Round 2 (developer: "I am not a big fan of all them surrounding me in such a small clustered space"). Up in the
	-- empty sky, so no wall cuts a slot short.
	t.test("one officer walks up, the rest spread round on the ring", function()
		local at = Vector3.new(0, 4000, 0)
		local suspect = {}
		local function officer(offset: Vector3): any
			return {
				cuffsOut = true,
				target = suspect,
				character = { Parent = workspace },
				humanoid = { Health = 100 },
				rootPart = { Position = at + offset },
			}
		end
		local far, near, closest = officer(Vector3.new(40, 0, 0)), officer(Vector3.new(0, 0, 36)), officer(Vector3.new(-10, 0, 0))
		expect.equal(Arrests.isArrester(far, suspect, at), true) -- first in
		expect.equal(Arrests.isArrester(near, suspect, at), false) -- only 4 studs nearer: inside CLAIM_MARGIN
		expect.equal(Arrests.isArrester(closest, suspect, at), true) -- 30 nearer takes over
		expect.equal(Arrests.isArrester(far, suspect, at), false)
		local spots = {}
		for _, ai in { far, near } do
			local spot = Arrests.ringSpot(ai, suspect, at)
			local d = (spot - at).Magnitude
			expect.equal(d >= 12 and d <= 20, true)
			table.insert(spots, spot)
		end
		expect.equal((spots[1] - (at + Vector3.new(Arrests.RING_NEAR, 0, 0))).Magnitude < 0.01, true) -- the slot on its own bearing
		expect.equal((spots[1] - spots[2]).Magnitude > 8, true) -- spread, not stacked
		expect.equal(Arrests.ringSpot(far, suspect, at), spots[1]) -- keeps its slot
		closest.humanoid.Health = 0 -- the arrester goes down: the next one in claims the walk-up
		expect.equal(Arrests.isArrester(near, suspect, at), true)
	end)

	t.test("the death screen names the cause", function()
		local saved = DeathCause._deps.now
		local clock = 100
		DeathCause._deps.now = function() return clock end
		local humanoid = Instance.new("Humanoid")
		local cop = Instance.new("Model")
		cop:SetAttribute("EnemyTemplate", "Police")
		local me = Instance.new("Model") -- stands in for the dying player

		local function isRoast(kind, line, own)
			return table.find(DeathCause.TEXT[kind][if own then 5 else 4], line) ~= nil
		end
		local title, line = DeathCause.describe(me :: any, humanoid)
		expect.equal(title, "GAVE UP ON LIFE")
		expect.equal(isRoast("reset", line), true)
		DeathCause.note(humanoid, "shot", cop)
		title, line = DeathCause.describe(me :: any, humanoid)
		expect.equal(title, "SHOT BY THE POLICE")
		expect.equal(isRoast("shot", line), true)

		DeathCause.note(humanoid, "pit")
		clock += DeathCause.FRESH_SECONDS + 0.5 -- too old to be the killing blow
		expect.equal((DeathCause.describe(me :: any, humanoid)), "GAVE UP ON LIFE")

		DeathCause.note(humanoid, "blast", me)
		title, line = DeathCause.describe(me :: any, humanoid)
		expect.equal(title, "BLEW YOURSELF UP")
		expect.equal(isRoast("blast", line, true), true)
		expect.equal(DeathCause.TEXT.busted, nil)
		expect.equal(Arrests.BUSTED_HOLD > 0, true)
		DeathCause.note(humanoid, "wreck")
		expect.equal((DeathCause.describe(me :: any, humanoid)), "CAR CRASH")

		for _, text in DeathCause.TEXT do
			for i = 1, 3 do
				-- uppercase apart from the killer slot (%s)
				expect.equal(text[i] == nil or (string.find(text[i], " - ", 1, true) == nil and string.find((string.gsub(text[i], "%%s", "")), "%l") == nil), true)
			end
			for i = 4, 5 do
				for _, s in text[i] or {} do
					expect.equal(string.find(s, " - ", 1, true), nil)
				end
			end
		end
		DeathCause._deps.now = saved
		humanoid:Destroy()
		cop:Destroy()
		me:Destroy()
	end)
end

-- Tests for ReplicatedStorage.World.DayCycle (2026-12-11): the clock of the day and night cycle.
return function(t)
	local DayCycle = require(game:GetService("ReplicatedStorage").World.DayCycle)
	local expect = t.expect

	t.test("the day (06:00 to 18:00) takes two thirds of the cycle, the night the last third", function()
		expect.near(DayCycle.clockOf(0), 6, 1e-6)
		expect.near(DayCycle.clockOf(1 / 3), 12, 1e-6)
		expect.near(DayCycle.clockOf(2 / 3), 18, 1e-6)
		expect.near(DayCycle.clockOf(5 / 6), 0, 1e-6)
		expect.near(DayCycle.clockOf(0.999999), 6, 1e-3)
	end)

	t.test("phaseOf undoes clockOf all round the clock", function()
		for clock = 0, 23.5, 0.5 do
			expect.near(DayCycle.clockOf(DayCycle.phaseOf(clock)), clock, 1e-6)
		end
	end)

	t.test("offsetFor puts the clock where asked, at any server time", function()
		for _, now in { 0, 1234.5, 98765.25 } do
			for _, clock in { 0, 6, 7.5, 13.25, 18, 23.9 } do
				local got = DayCycle.clockAt(now, DayCycle.offsetFor(now, clock))
				expect.near((got - clock + 12) % 24 - 12, 0, 1e-6) -- (round the clock: 23.9999999 is midnight)
			end
		end
	end)

	t.test("a full day lasts LENGTH seconds: 16 min of day and 8 of night", function()
		local offset = DayCycle.offsetFor(0, 6)
		expect.near(DayCycle.clockAt(16 * 60, offset), 18, 1e-6)
		expect.near(DayCycle.clockAt(24 * 60, offset), 6, 1e-6)
	end)

	t.test("nextMark skips to sunrise, noon, sunset or midnight, never one within half an hour", function()
		expect.equal(DayCycle.nextMark(7.5), 12)
		expect.equal(DayCycle.nextMark(11.8), 18)
		expect.equal(DayCycle.nextMark(17), 18)
		expect.equal(DayCycle.nextMark(20), 0)
		expect.equal(DayCycle.nextMark(23.9), 6)
	end)

	t.test("lamps light from dusk to dawn; the clock reads as 12-hour time", function()
		expect.truthy(DayCycle.lampsOn(22))
		expect.truthy(DayCycle.lampsOn(3))
		expect.falsy(DayCycle.lampsOn(12))
		expect.equal(DayCycle.format(0), "12:00 AM")
		expect.equal(DayCycle.format(6.5), "6:30 AM")
		expect.equal(DayCycle.format(13.25), "1:15 PM")
		expect.equal(DayCycle.format(23.99), "11:59 PM")
	end)
end

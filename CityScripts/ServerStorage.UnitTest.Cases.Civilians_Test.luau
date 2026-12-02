-- Civilians (2026-12-03): the stored avatar pool, the lines (player-facing: no " - "), the clip ids, the landmarks'
-- steps and props, the spawn spacing, and the counter queues (join in order, a full queue refuses, leaving moves
-- everyone behind up). Pure: no civilian is spawned.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local AvatarPool = require(ServerScriptService.Civilians.AvatarPool)
	local CivilianService = require(ServerScriptService.Civilians.CivilianService)
	local expect = t.expect

	t.test("the pool holds about 200 distinct user ids", function()
		expect.equal(#AvatarPool >= 150, true)
		local seen = {}
		for _, id in AvatarPool do
			expect.equal(type(id) == "number" and id > 0 and id % 1 == 0, true)
			expect.equal(seen[id], nil)
			seen[id] = true
		end
	end)

	t.test("no line uses a dash as punctuation", function()
		for key, lines in CivilianService.LINES do
			expect.equal(#lines > 0, true)
			for _, line in lines do
				expect.equal(string.find(line, " - ", 1, true), nil)
			end
		end
	end)

	t.test("every clip is an asset id, and every landmark's steps, lines and props exist", function()
		for key, id in CivilianService.CLIPS do
			expect.equal(string.match(id, "^%d+$") ~= nil and id ~= "0", true)
		end
		for _, spec in CivilianService.PROPS do
			expect.equal(CivilianService.CLIPS[spec.clip] ~= nil, true)
		end
		local steps = { queue = true, seat = true, browse = true, look = true, machine = true }
		for loc, lm in CivilianService.LANDMARKS do
			expect.equal(CivilianService.LINES[loc] ~= nil, true)
			expect.equal(lm.noStaff == true or CivilianService.LINES["staff" .. loc] ~= nil, true)
			expect.equal(lm.take == nil or CivilianService.PROPS[lm.take] ~= nil, true)
			for _, step in lm.steps do
				expect.equal(steps[string.match(step, "^(%a+)%??$") or ""] == true, true)
			end
		end
	end)

	t.test("spawns keep their distance", function()
		local civs = CivilianService.civs
		local fake = { dead = false, root = { Position = Vector3.new(0, 0, 0) } }
		table.insert(civs, fake)
		local ok, err = pcall(function()
			expect.equal(CivilianService._spaced(10, 10), false)
			expect.equal(CivilianService._spaced(100, 0), true)
		end)
		table.remove(civs, table.find(civs, fake))
		assert(ok, err)
	end)

	t.test("a queue fills in order, refuses when full, and moves up", function()
		local q = { key = "q", loc = "Bank", staff = Instance.new("Model"), look = Vector3.zAxis,
			spots = { Vector3.zero, Vector3.zAxis, Vector3.zAxis * 2 }, members = {} }
		local a, b, c, d = {}, {}, {}, {}
		expect.equal(CivilianService._joinQueue(q :: any, a), 1)
		expect.equal(CivilianService._joinQueue(q :: any, b), 2)
		expect.equal(CivilianService._joinQueue(q :: any, c), 3)
		expect.equal(CivilianService._joinQueue(q :: any, d), nil)
		CivilianService._leaveQueue(a)
		expect.equal(table.find(q.members, b), 1)
		expect.equal(table.find(q.members, c), 2)
		expect.equal((a :: any).queue, nil)
		expect.equal(CivilianService._joinQueue(q :: any, d), 3)
	end)
end

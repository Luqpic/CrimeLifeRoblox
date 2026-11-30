-- The new heist puzzles (2026-11-30): ServerScriptService.Heist.Services.HeistPuzzles, its pure rules.
return function(t)
	local HeistPuzzles = require(game:GetService("ServerScriptService").Heist.Services.HeistPuzzles)
	local expect = t.expect

	t.test("makeWire: the same colours on both sides, never straight across", function()
		for seed = 1, 30 do
			local state = HeistPuzzles.makeWire(4, Random.new(seed))
			expect.equal(#state.left, 4)
			expect.equal(#state.right, 4)
			expect.truthy(table.concat(state.left) ~= table.concat(state.right))
			local sorted = table.clone(state.right)
			table.sort(sorted)
			local left = table.clone(state.left)
			table.sort(left)
			expect.equal(table.concat(sorted, ","), table.concat(left, ","))
		end
	end)

	t.test("judgeWire: wrong colour, taken ends, then solved on the last wire", function()
		local state = { left = { "Red", "Blue" }, right = { "Blue", "Red" }, done = {} }
		expect.equal(HeistPuzzles.judgeWire(state, 1, 1), "wrong")
		expect.equal(HeistPuzzles.judgeWire(state, 1, 2), "ok")
		expect.equal(HeistPuzzles.judgeWire(state, 1, 2), "taken")
		expect.equal(HeistPuzzles.judgeWire(state, 9, 1), "bad")
		expect.equal(HeistPuzzles.judgeWire(state, 2, 1), "solved")
	end)

	t.test("makePattern: the length asked, pads 1 to 9, never the same pad twice in a row", function()
		local pattern = HeistPuzzles.makePattern(40, Random.new(7))
		expect.equal(#pattern, 40)
		for i, pad in pattern do
			expect.truthy(pad >= 1 and pad <= HeistPuzzles.PADS)
			expect.truthy(pad ~= pattern[i - 1])
		end
	end)

	t.test("judgePress: a wrong pad restarts the round; the last press of the last round solves", function()
		local rng = Random.new(3)
		local state = HeistPuzzles.makeMemory({ 2, 3 }, rng)
		local first = state.seq
		local wrongPad = if first[1] == 1 then 2 else 1
		expect.equal(HeistPuzzles.judgePress(state, wrongPad, rng), "wrong")
		expect.equal(state.pos, 1)
		expect.equal(HeistPuzzles.judgePress(state, first[1], rng), "ok")
		expect.equal(HeistPuzzles.judgePress(state, first[2], rng), "round")
		expect.equal(state.round, 2)
		expect.equal(#state.seq, 3)
		local second = state.seq
		expect.equal(HeistPuzzles.judgePress(state, second[1], rng), "ok")
		expect.equal(HeistPuzzles.judgePress(state, second[2], rng), "ok")
		expect.equal(HeistPuzzles.judgePress(state, second[3], rng), "solved")
	end)

	t.test("makeFingerprint: 8 pieces, 4 from the target at different spots; decoys differ from the target", function()
		for seed = 1, 20 do
			local state = HeistPuzzles.makeFingerprint(Random.new(seed))
			expect.equal(#state.pieces, HeistPuzzles.PIECES)
			local fromTarget, spots = 0, {}
			for i, piece in state.pieces do
				if piece.from == 0 then
					fromTarget += 1
					expect.truthy(state.answer[i])
				end
				local key = piece.x .. "," .. piece.y
				expect.equal(spots[key], nil)
				spots[key] = true
			end
			expect.equal(fromTarget, HeistPuzzles.PICK)
			expect.equal(#state.decoys, 2)
			for _, decoy in state.decoys do
				expect.truthy(HeistPuzzles.printsDiffer(decoy, state.target))
			end
		end
	end)

	t.test("judgePicks: exactly the target's pieces solve; a decoy is wrong; malformed is bad", function()
		local state = HeistPuzzles.makeFingerprint(Random.new(11))
		local right, decoy = {}, nil
		for i in state.pieces do
			if state.answer[i] then
				table.insert(right, i)
			else
				decoy = decoy or i
			end
		end
		expect.equal(HeistPuzzles.judgePicks(state, right), "solved")
		local mixed = table.clone(right)
		mixed[4] = decoy
		expect.equal(HeistPuzzles.judgePicks(state, mixed), "wrong")
		expect.equal(HeistPuzzles.judgePicks(state, { right[1], right[1], right[2], right[3] }), "bad")
		expect.equal(HeistPuzzles.judgePicks(state, { 1, 2, 3 }), "bad")
		expect.equal(HeistPuzzles.judgePicks(state, "1,2,3,4"), "bad")
	end)
end

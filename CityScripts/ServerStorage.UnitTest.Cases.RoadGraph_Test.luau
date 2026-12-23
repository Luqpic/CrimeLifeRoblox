-- RoadGraph (2026-12-04, traffic and police cars): the road network read from road strips.
local ServerScriptService = game:GetService("ServerScriptService")
local RoadGraph = require(ServerScriptService.Traffic.RoadGraph)

local function strip(cf: CFrame, length: number): Part
	local p = Instance.new("Part")
	p.Size = Vector3.new(49, 1, length)
	p.CFrame = cf
	return p
end

return function(t)
	t.test("a T junction is one node with three roads", function()
		-- a north-south road 300 long, and an east road ending at its side
		local ns = strip(CFrame.new(0, 0, 0), 300)
		local ew = strip(CFrame.new(100, 0, 0) * CFrame.Angles(0, math.rad(90), 0), 151)
		local g = RoadGraph.build({ ns, ew }, {})
		local three = 0
		for _, n in g.nodes do
			if #n.edges == 3 then
				three += 1
				t.expect.near(n.pos.X, 0, 0.5)
				t.expect.near(n.pos.Z, 0, 0.5)
			end
		end
		t.expect.equal(three, 1)
		t.expect.equal(#g.edges, 3)
	end)

	t.test("two roads ending near a square corner are joined by a curve", function()
		local a = strip(CFrame.new(0, 0, 0), 200) -- ends at z = -100 and z = 100
		local b = strip(CFrame.new(160, 0, 160) * CFrame.Angles(0, math.rad(90), 0), 200) -- ends at x = 60 and 260
		local g = RoadGraph.build({ a, b }, {})
		local curves = 0
		for _, e in g.edges do
			if e.curved then
				curves += 1
			end
		end
		t.expect.equal(curves, 1)
	end)

	t.test("the city's roads are connected and a route runs between far nodes", function()
		local g = RoadGraph.fromMap()
		t.expect.truthy(#g.nodes > 40)
		local dist = RoadGraph.distances(g, g.nodes[1])
		local reached = 0
		for _ in dist do
			reached += 1
		end
		t.expect.truthy(reached >= #g.nodes * 0.9)
		local far, farD = g.nodes[1], 0
		for id, d in dist do
			if d > farD then
				far, farD = g.nodes[id], d
			end
		end
		local line = RoadGraph.route(g, g.nodes[1], far)
		t.expect.truthy(line ~= nil and #line >= 2)
	end)

	-- (2026-12-22 evening, police cars drive up)
	t.test("a path runs along the roads from any spot to any spot, its length the one `lengths` gives", function()
		local g = RoadGraph.fromMap()
		local rng = Random.new(5)
		for _ = 1, 12 do
			local ea, eb = g.edges[rng:NextInteger(1, #g.edges)], g.edges[rng:NextInteger(1, #g.edges)]
			local da, db = rng:NextNumber(0, ea.len), rng:NextNumber(0, eb.len)
			local a, b = RoadGraph.pointAt(ea, da), RoadGraph.pointAt(eb, db)
			local line, len = RoadGraph.path(g, a, b)
			if not line then
				continue -- (a road joined to nothing)
			end
			t.expect.near((line[1] - a).Magnitude, 0, 1)
			t.expect.near((line[#line] - b).Magnitude, 0, 1)
			local sum = 0
			for i = 2, #line do
				sum += (line[i] - line[i - 1]).Magnitude
			end
			t.expect.near(sum, len, 2)
			t.expect.near(RoadGraph.lengths(g, b)(ea, da), len, 2)
		end
	end)

	t.test("cut takes the ends off a line, and never turns it round", function()
		local line = { Vector3.zero, Vector3.new(0, 0, 100), Vector3.new(50, 0, 100) }
		local cut = RoadGraph.cut(line, 10, 20)
		t.expect.near((cut[1] - Vector3.new(0, 0, 10)).Magnitude, 0, 0.01)
		t.expect.near((cut[#cut] - Vector3.new(30, 0, 100)).Magnitude, 0, 0.01)
		t.expect.equal(#cut, 3)
		local all = RoadGraph.cut(line, 200, 200)
		t.expect.near((all[#all] - line[3]).Magnitude, 0, 0.01)
	end)
end

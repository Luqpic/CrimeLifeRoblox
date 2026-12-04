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
end

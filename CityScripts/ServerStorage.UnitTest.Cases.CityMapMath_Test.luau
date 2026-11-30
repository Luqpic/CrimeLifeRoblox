-- Tests for ReplicatedStorage.CityMap.MapMath (Phase 1, 2026-11-30): plot order, the map projection, the footprint
-- rotation the map art uses, and route thinning.
return function(t)
	local MapMath = require(game.ReplicatedStorage.CityMap.MapMath)
	local Config = require(game.ReplicatedStorage.CityMap.Config)
	local expect = t.expect

	t.test("plots go nearest to SlowFoods first, skipping taken ones", function()
		local order = Config.PLOT_ORDER
		expect.equal(MapMath.pickPlot(order, {}), "Plot3")
		expect.equal(MapMath.pickPlot(order, { Plot3 = true }), "Plot1")
		expect.equal(MapMath.pickPlot(order, { Plot3 = true, Plot1 = true, Plot2 = true }), "Plot4")
	end)

	t.test("no plot once all six are taken", function()
		local taken = {}
		for _, name in Config.PLOT_ORDER do
			taken[name] = true
		end
		expect.equal(MapMath.pickPlot(Config.PLOT_ORDER, taken), nil)
	end)

	t.test("the map corner and the far corner map to 0 and 1, north up", function()
		local map = { X0 = -100, Z0 = 200, SPAN = 400 }
		local fx, fy = MapMath.toMap(map, -100, 200)
		expect.equal(fx, 0)
		expect.equal(fy, 0)
		fx, fy = MapMath.toMap(map, 300, 600)
		expect.equal(fx, 1)
		expect.equal(fy, 1)
	end)

	t.test("a part turned 90 degrees about Y draws turned 90 degrees clockwise on the map", function()
		local x, z, w, d, r = MapMath.footprint(CFrame.Angles(0, math.rad(90), 0) + Vector3.new(10, 0, 20), Vector3.new(40, 1, 8))
		expect.equal(x, 10)
		expect.equal(z, 20)
		expect.equal(math.round(w), 40)
		expect.equal(math.round(d), 8)
		expect.equal(math.round(r), -90)
	end)

	t.test("a part standing on its edge has no footprint", function()
		local x = MapMath.footprint(CFrame.Angles(math.rad(90), 0, 0), Vector3.new(2, 50, 2))
		expect.equal(x, nil)
	end)

	t.test("route thinning keeps the ends and points at least the spacing apart", function()
		local points = {}
		for i = 0, 20 do
			table.insert(points, Vector3.new(i * 2, 0, 0))
		end
		local kept = MapMath.downsample(points, 8)
		expect.equal(kept[1], points[1])
		expect.equal(kept[#kept], points[#points])
		for i = 2, #kept - 1 do
			expect.truthy((kept[i] - kept[i - 1]).Magnitude >= 8, "spacing")
		end
	end)
end

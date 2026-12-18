-- Z-fighting guard (2026-12-11, the developer: "fix that and ensure it never happens again in the future").
-- The whole world (ZFight.roots: the map, the robbery places, the plots, the props) must hold no pair of faces that
-- face the same way, overlap where it can be seen, and sit either exactly together (under 0.005 studs) or, both being
-- big (16 square studs or more), under ZFight.GAP (0.05 studs) apart. Any build that adds one fails the city suite
-- here, with the offending parts named. Fix with ServerStorage.WorldChecks.ZFight.fix (CityMerge/builds/
-- 2026-12-11-zfight-fix.luau) or by placing layers at least 0.06 apart. The scan does not yield (the runner's 5 s
-- timeout bounds only yielding cases).
-- Far (2026-12-18, the developer: "I notice the buildings have some z-fighting"): 0.06 still flickers on a building
-- a few hundred studs off, so the buildings and the skyline (ZFight.farRoots) are held to ZFight.FAR_GAP (0.19): fix
-- with ZFight.fix(pair, q, ZFight.FAR_GAP) (CityMerge/builds/2026-12-18-zfight-far.luau) or place layers 0.2 apart.
return function(t)
	local ServerStorage = game:GetService("ServerStorage")
	local ZFight = require(ServerStorage.WorldChecks.ZFight)
	local expect = t.expect

	t.test("the finder catches two plates sharing a top face, and not plates 0.06 apart", function()
		local box = Instance.new("Folder")
		local function plate(size: Vector3, pos: Vector3): Part
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = size
			p.Position = pos
			p.Parent = box
			return p
		end
		local floor = plate(Vector3.new(20, 1, 20), Vector3.new(0, -5000, 0))
		local stripe = plate(Vector3.new(4, 1, 10), Vector3.new(2, -5000, 0))
		box.Parent = workspace
		local ok, err = pcall(function()
			local found = ZFight.scan({ box })
			expect.truthy(#found >= 1)
			expect.truthy(found[1].a == floor or found[1].b == floor)
			-- the fix brings the smaller one's faces (its top and its bottom both fight) in front: nothing left
			for _, pair in found do
				ZFight.fix(pair)
			end
			expect.equal(#ZFight.scan({ box }), 0)
			expect.truthy(stripe.Position.Y + stripe.Size.Y / 2 >= -5000 + 0.5 + 0.05) -- (its top now clears the floor's)
		end)
		box:Destroy() -- (even on a failure: left in the world, the plates would fail the world scan below)
		if not ok then
			error(err, 0)
		end
	end)

	t.test("the far rule catches big plates 0.06 apart and its fix stands them 0.2 clear (2026-12-18)", function()
		local box = Instance.new("Folder")
		local function plate(size: Vector3, pos: Vector3): Part
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = size
			p.Position = pos
			p.Parent = box
			return p
		end
		plate(Vector3.new(20, 1, 20), Vector3.new(0, -5000, 0))
		local slab = plate(Vector3.new(8, 1.12, 10), Vector3.new(2, -5000, 0)) -- 0.06 proud of the floor's top and bottom
		box.Parent = workspace
		local ok, err = pcall(function()
			expect.equal(#ZFight.scan({ box }), 0) -- the near rule lets 0.06 pass
			local found = ZFight.scan({ box }, nil, ZFight.FAR_GAP)
			expect.truthy(#found >= 1)
			for _, pair in found do
				ZFight.fix(pair, nil, ZFight.FAR_GAP)
			end
			expect.equal(#ZFight.scan({ box }, nil, ZFight.FAR_GAP), 0)
			expect.truthy(slab.Position.Y + slab.Size.Y / 2 >= -5000 + 0.5 + 0.19)
		end)
		box:Destroy()
		if not ok then
			error(err, 0)
		end
	end)

	t.test("no two faces on the buildings or the skyline fight from afar (2026-12-18)", function()
		local found = ZFight.scan(ZFight.farRoots(), nil, ZFight.FAR_GAP)
		if #found > 0 then
			local lines = {}
			for i = 1, math.min(8, #found) do
				local p = found[i]
				table.insert(lines, string.format("%s | %s (gap %.3f)", p.a:GetFullName(), p.b:GetFullName(), p.gap))
			end
			error(string.format("%d far z-fighting pairs, e.g.\n%s", #found, table.concat(lines, "\n")))
		end
	end)

	t.test("no two faces anywhere in the world fight where they can be seen", function()
		local found = ZFight.scan(ZFight.roots())
		if #found > 0 then
			local lines = {}
			for i = 1, math.min(8, #found) do
				local p = found[i]
				table.insert(lines, string.format("%s | %s (gap %.3f)", p.a:GetFullName(), p.b:GetFullName(), p.gap))
			end
			error(string.format("%d z-fighting pairs, e.g.\n%s", #found, table.concat(lines, "\n")))
		end
	end)
end

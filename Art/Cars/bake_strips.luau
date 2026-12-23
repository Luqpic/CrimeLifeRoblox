-- Bakes where Vehicles.VehicleFX's boost streaks start on each rig in ReplicatedStorage.Vehicles.Cars (2026-12-22 evening),
-- as attributes of the rig (Chassis space, the right side; the left is its mirror):
--   StripDoor  on the side's skin, as far forward as the metal behind it never sticks out past it, at the height where that
--              side runs closest to one straight line back to the tail
--   StripTail  on the rear corner, at the tail lamps' height
-- Each is OUT studs off the metal. Run in Edit after a new or re-cut body, a few cars a call (ONLY).
local ONLY: { string }? = ...
local OUT = 0.06
local AS = game:GetService("AssetService")
local out = {}
for _, car in game.ReplicatedStorage.Vehicles.Cars:GetChildren() do
	if ONLY and not table.find(ONLY, car.Name) then
		continue
	end
	local chassis = car.Chassis
	local meshes = {}
	for _, pn in { "Body", "Glass", "DoorR", "DoorRearR", "LampTail" } do
		local p = car:FindFirstChild(pn)
		if p and p:IsA("MeshPart") then
			local em = AS:CreateEditableMeshAsync(p.MeshContent)
			local mn, mx = Vector3.one * 1e9, -Vector3.one * 1e9
			for _, v in em:GetVertices() do
				local q = em:GetPosition(v)
				mn, mx = mn:Min(q), mx:Max(q)
			end
			table.insert(meshes, { p = p, em = em, k = (mx - mn) / p.Size, c = (mn + mx) / 2 })
		end
	end
	-- the first metal from `at` along `dir` (Chassis space), or nil
	local function cast(at: Vector3, dir: Vector3): Vector3?
		local best, bestD = nil, math.huge
		local from, way = chassis.CFrame * at, chassis.CFrame:VectorToWorldSpace(dir)
		for _, m in meshes do
			local tri, pt = m.em:RaycastLocal(m.p.CFrame:PointToObjectSpace(from) * m.k + m.c, m.p.CFrame:VectorToObjectSpace(way) * m.k)
			if tri and pt then
				local hit = chassis.CFrame:PointToObjectSpace(m.p.CFrame * ((pt - m.c) / m.k))
				local d = (hit - at).Magnitude
				if d < bestD then
					best, bestD = hit, d
				end
			end
		end
		return best
	end
	local function boxIn(p: BasePart): (Vector3, Vector3)
		local c, s = chassis.CFrame:ToObjectSpace(p.CFrame), p.Size / 2
		local e = Vector3.new(math.abs(c.RightVector.X) * s.X + math.abs(c.UpVector.X) * s.Y + math.abs(c.LookVector.X) * s.Z,
			math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z,
			math.abs(c.RightVector.Z) * s.X + math.abs(c.UpVector.Z) * s.Y + math.abs(c.LookVector.Z) * s.Z)
		return c.Position - e, c.Position + e
	end
	local dlo, dhi = boxIn(car.DoorR)
	local _, bhi = boxIn(car.Body)
	-- the doors: from a fifth back along the front door to a stud short of the tail
	local z0, z1 = dlo.Z + (dhi.Z - dlo.Z) * 0.2, bhi.Z - 1
	-- It starts as far forward as nothing further back sticks out past it (an ambulance's box, a supercar's rear wing: a
	-- strip off the narrower door ran into them and came out of the back): `gap` = its average stand-off from the metal,
	-- `score` also counts how far back it had to start.
	local door, doorGap, best = nil, math.huge, math.huge
	for f = 0.25, 0.7, 0.05 do
		local y = dlo.Y + (dhi.Y - dlo.Y) * f
		local widest, sum, n = -math.huge, 0, 0
		for i = 14, 0, -1 do
			local z = z0 + (z1 - z0) * i / 14
			local hit = cast(Vector3.new(9, y, z), Vector3.new(-9, 0, 0))
			if not hit or hit.X < dhi.X * 0.7 then
				continue -- (open at this height, or only something well inside it: a tow truck's bed and its boom)
			end
			widest = math.max(widest, hit.X)
			sum += hit.X
			n += 1
			local gap = widest - sum / n
			local score = gap + (widest - hit.X) * 3 + i * 0.06
			if n >= 3 and widest - hit.X < 0.12 and score < best then
				door, doorGap, best = Vector3.new(widest + OUT, y, z), gap, score
			end
		end
	end
	-- the tail: over the lamp, at its outer end, the metal straight ahead of a ray from behind
	local tlo, thi = boxIn(car.LampTail)
	local ty, tail = (tlo.Y + thi.Y) / 2, nil
	for _, f in { 0.94, 0.88, 0.82, 0.75 } do
		local hit = cast(Vector3.new(thi.X * f, ty, bhi.Z + 6), Vector3.new(0, 0, -9))
		if hit and hit.Z > bhi.Z - 2.5 then
			tail = Vector3.new(hit.X, hit.Y, hit.Z + OUT)
			break
		end
	end
	car:SetAttribute("StripDoor", door)
	car:SetAttribute("StripTail", tail)
	table.insert(out, string.format("%s door %s off %.2f | tail %s", car.Name, tostring(door), doorGap, tostring(tail)))
	for _, m in meshes do
		m.em:Destroy()
	end
	task.wait()
end
return table.concat(out, "\n")

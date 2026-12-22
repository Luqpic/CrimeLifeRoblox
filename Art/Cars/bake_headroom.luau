-- Bakes what Vehicles.RiderFit and CarEntry read off each seat of the rigs in ReplicatedStorage.Vehicles.Cars (2026-12-22):
--   HeadRoom  studs from the seat's centre up to the roof or glass over a head
--   SideRoom  studs from the seat's centre out to the door's outside, at the height of the arms (not a middle seat)
-- Run in Edit after a new or re-cut body, a few cars a call (ONLY; about 1.3 s + 3.6 s a car: every MeshPart of every
-- car in one go froze Studio for 90 s). The roof ray starts above the seat backs (2.0).
local ONLY: { string }? = nil -- e.g. { "Coupe" }
local AS = game:GetService("AssetService")
local out = {}
for _, car in game.ReplicatedStorage.Vehicles.Cars:GetChildren() do
	if ONLY and not table.find(ONLY, car.Name) then
		continue
	end
	local meshes = {}
	for _, pn in { "Body", "Glass", "DoorL", "DoorR", "DoorRearL", "DoorRearR" } do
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
	local function cast(m, at: Vector3, dir: Vector3): Vector3?
		local tri, pt = m.em:RaycastLocal(m.p.CFrame:PointToObjectSpace(at) * m.k + m.c, m.p.CFrame:VectorToObjectSpace(dir) * m.k)
		return if tri and pt then m.p.CFrame * ((pt - m.c) / m.k) else nil
	end
	local row = { car.Name }
	for _, sn in { "DriveSeat", "Passenger1", "Passenger2", "Passenger3" } do
		local s = car:FindFirstChild(sn)
		if not s then
			continue
		end
		local head = math.huge
		for _, x in { -0.45, 0, 0.45 } do
			for z = -0.4, 1.0, 0.35 do
				for _, m in meshes do
					local hit = (m.p.Name == "Body" or m.p.Name == "Glass")
						and cast(m, (s.CFrame * CFrame.new(x, 2.06, z)).Position, Vector3.new(0, 8, 0))
					if hit then
						head = math.min(head, s.CFrame:PointToObjectSpace(hit).Y)
					end
				end
			end
		end
		s:SetAttribute("HeadRoom", if head < math.huge then math.round(head * 100) / 100 else nil)
		local sx = car.Chassis.CFrame:PointToObjectSpace(s.Position).X
		local side = math.huge
		if math.abs(sx) > 0.8 then
			for _, y in { 0.9, 1.5, 1.9 } do
				for _, z in { -0.7, -0.1, 0.4 } do
					local far, best = math.sign(sx) * 5, nil
					for _, m in meshes do
						local hit = m.p.Name ~= "Glass" and cast(m, (s.CFrame * CFrame.new(far, y, z)).Position, s.CFrame.RightVector * -far)
						if hit then
							best = math.max(best or 0, math.abs(s.CFrame:PointToObjectSpace(hit).X))
						end
					end
					side = math.min(side, best or math.huge)
				end
			end
		end
		s:SetAttribute("SideRoom", if side < math.huge then math.round(side * 100) / 100 else nil)
		table.insert(row, string.format("%s %.2f %.2f", sn, head, side))
	end
	for _, m in meshes do
		m.em:Destroy()
	end
	table.insert(out, table.concat(row, " "))
	task.wait()
end
return table.concat(out, "\n")

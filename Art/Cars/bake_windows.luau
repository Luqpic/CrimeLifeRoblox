-- Bakes the window each seat shoots from (Vehicles.DriveBy) onto the rigs in ReplicatedStorage.Vehicles.Cars (2026-12-22):
--   Window     L, R, RearL, RearR (a door's glass) or Body (a rear quarter pane of a two-door body); none: no shooting
--   WindowAt   the sill: how far out, how high, how far along; WindowTop: the roof's edge, how far out and how high
-- Run in Edit after a new or re-cut body (ONLY = { "Coupe" } for some cars), after bake_headroom.luau.
local ONLY: { string }? = nil
local AS = game:GetService("AssetService")
local cars = game.ReplicatedStorage.Vehicles.Cars
local out = {}
local function box(s, p)
	local c = s.CFrame:ToObjectSpace(p.CFrame) local q = p.Size/2
	local e = Vector3.new(math.abs(c.RightVector.X)*q.X + math.abs(c.UpVector.X)*q.Y + math.abs(c.LookVector.X)*q.Z, math.abs(c.RightVector.Y)*q.X + math.abs(c.UpVector.Y)*q.Y + math.abs(c.LookVector.Y)*q.Z, math.abs(c.RightVector.Z)*q.X + math.abs(c.UpVector.Z)*q.Y + math.abs(c.LookVector.Z)*q.Z)
	return c.Position - e, c.Position + e
end
for _, car in cars:GetChildren() do
	if ONLY and not table.find(ONLY, car.Name) then continue end
	local row = { car.Name }
	local bodyless = {}
	for _, sn in { "DriveSeat", "Passenger1", "Passenger2", "Passenger3" } do
		local s = car:FindFirstChild(sn)
		if not s then continue end
		s:SetAttribute("Window", nil) s:SetAttribute("WindowAt", nil) s:SetAttribute("WindowTop", nil)
		local x = car.Chassis.CFrame:PointToObjectSpace(s.Position).X
		if math.abs(x) < 0.8 then row[#row+1] = sn .. " mid" continue end
		local sd = x > 0 and "R" or "L"
		local found
		for _, w in { sd, "Rear" .. sd } do
			local door = car:FindFirstChild("Door" .. w)
			local glass = door and door:FindFirstChild("DoorGlass" .. w)
			if glass then
				local a, b = box(s, glass)
				if a.Z < -0.35 and b.Z > 0.15 then found = { w, math.max(math.abs(a.X), math.abs(b.X)), a.Y, math.clamp((a.Z + b.Z) / 2, -0.4, 0.4), math.min(math.abs(a.X), math.abs(b.X)), b.Y } break end
			end
		end
		if found then
			s:SetAttribute("Window", found[1]) s:SetAttribute("WindowAt", Vector3.new(found[2], found[3], found[4])) s:SetAttribute("WindowTop", Vector3.new(found[5], found[6], 0))
			row[#row+1] = string.format("%s %s x%.2f y%.2f z%.2f top %.2f %.2f", sn, found[1], found[2], found[3], found[4], found[5], found[6])
		else bodyless[#bodyless+1] = s end
	end
	if #bodyless > 0 then
		local m = {}
		for _, pn in { "Body", "Glass" } do local p = car:FindFirstChild(pn) if p and p:IsA("MeshPart") then
			local em = AS:CreateEditableMeshAsync(p.MeshContent) local mn, mx = Vector3.one * 1e9, -Vector3.one * 1e9
			for _, v in em:GetVertices() do local q = em:GetPosition(v) mn = mn:Min(q) mx = mx:Max(q) end
			m[pn] = { p = p, em = em, k = (mx - mn) / p.Size, c = (mn + mx) / 2 } end end
		for _, s in bodyless do
			local sg = math.sign(car.Chassis.CFrame:PointToObjectSpace(s.Position).X)
			local lo, hi, xs = nil, nil, {}
			for y = 1.6, 4.6, 0.15 do
				local d = {}
				for pn, q in m do
					local tri, pt = q.em:RaycastLocal(q.p.CFrame:PointToObjectSpace((s.CFrame * CFrame.new(sg * 5, y, 0)).Position) * q.k + q.c, q.p.CFrame:VectorToObjectSpace(s.CFrame.RightVector * -sg * 5) * q.k)
					if tri and pt then d[pn] = math.abs(s.CFrame:PointToObjectSpace(q.p.CFrame * ((pt - q.c) / q.k)).X) end
				end
				if d.Glass and d.Glass > (d.Body or 0) - 0.12 then lo = lo or y hi = y xs[#xs+1] = d.Glass end
			end
			if lo and hi - lo > 0.4 then
				s:SetAttribute("Window", "Body") s:SetAttribute("WindowAt", Vector3.new(xs[1], lo, 0)) s:SetAttribute("WindowTop", Vector3.new(xs[#xs], hi, 0))
				row[#row+1] = string.format("%s Body x%.2f y%.2f top %.2f %.2f", s.Name, xs[1], lo, xs[#xs], hi)
			else row[#row+1] = s.Name .. " NONE" end
		end
		for _, q in m do q.em:Destroy() end
		task.wait()
	end
	out[#out+1] = table.concat(row, " | ")
end
-- By eye, over the rays: the Coupe's and the SWAT truck's back panes are too low and narrow to lean out of; the rear
-- panes of these two saloons end just ahead of the seat's middle, so the test above misses them.
for _, n in { "Coupe", "SWAT" } do
	for _, sn in { "Passenger2", "Passenger3" } do
		for _, a in { "Window", "WindowAt", "WindowTop" } do cars[n][sn]:SetAttribute(a, nil) end
	end
end
for _, n in { "Luxury", "PoliceUnmarked" } do
	for sn, w in { Passenger2 = "RearL", Passenger3 = "RearR" } do
		local s = cars[n][sn]
		s:SetAttribute("Window", w) s:SetAttribute("WindowAt", Vector3.new(1.64, 2.21, -0.85)) s:SetAttribute("WindowTop", Vector3.new(0.70, 3.81, 0))
	end
end
return table.concat(out, "\n")

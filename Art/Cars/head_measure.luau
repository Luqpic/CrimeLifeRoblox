-- Measures head_stage.luau's row on the Client, 2 s after it: how far each head and each hat still shown stands over its
-- seat's HeadRoom, and how low the feet come. Paste into execute_luau (Client, Play).
local stage = workspace:WaitForChild("HeadStage", 5)
local bad, seats, worst, hidden, lowest = {}, 0, -9, 0, 9
for _, car in stage:GetChildren() do
	for _, sn in { "DriveSeat", "Passenger1", "Passenger2", "Passenger3" } do
		local s, r = car:FindFirstChild(sn), car:FindFirstChild(sn .. "Rider")
		local head = r and r:FindFirstChild("Head")
		if s and head then
			seats += 1
			local top = -9
			local function reach(p)
				local cf = s.CFrame:ToObjectSpace(p.CFrame)
				local h = p.Size / 2
				return cf.Y + math.abs(cf.RightVector.Y) * h.X + math.abs(cf.UpVector.Y) * h.Y + math.abs(cf.LookVector.Y) * h.Z
			end
			top = reach(head)
			for _, a in r:GetChildren() do
				local handle = a:IsA("Accessory") and a:FindFirstChild("Handle")
				if handle then
					if handle.Transparency < 1 then top = math.max(top, reach(handle)) else hidden += 1 end
				end
			end
			for _, f in { "LeftFoot", "RightFoot" } do local p = r:FindFirstChild(f) if p then lowest = math.min(lowest, s.CFrame:PointToObjectSpace(p.Position).Y - p.Size.Y / 2) end end
			local over = top - s:GetAttribute("HeadRoom")
			worst = math.max(worst, over)
			if over > 0 then table.insert(bad, string.format("%s %s +%.2f", car.Name, sn, over)) end
		end
	end
end
return string.format("seats %d, over the roof %d, worst %.2f, hats off %d, lowest foot %.2f\n%s", seats, #bad, worst, hidden, lowest, table.concat(bad, "\n"))

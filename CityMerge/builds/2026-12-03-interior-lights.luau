-- Interior lights (2026-12-03, developer: "I think the interiors look dark, add lights in every interior of a building.
-- Keep it optimised, I was thinking more of a nice ambient cinematic lighting"; picker: a mood per place).
-- Run in Edit (execute_luau, Edit data model). Re-running clears every InteriorLights_* model first.
--
-- How: a grid of columns over each place's zone. Down each column every visible top surface is a candidate floor; up
-- from it the first visible surface is its ceiling (6+ studs, else furniture). Spans that overlap merge (a table under a
-- chandelier is the same room), so each storey under a roof gets one light at min(ceiling - 1.5, floor + 11). A column
-- whose top is under open sky skips its first surface (the roof's top). maxFloor caps a place at the floors players
-- stand on (the casino's gallery; the underground's main floor). Each light is its own tiny invisible part so it
-- streams in with its room (StreamingEnabled). Shadows off, no collision, query or touch.
local GOLD, PURPLE = Color3.fromRGB(255, 186, 96), Color3.fromRGB(186, 110, 255)
local wh = workspace.Map.Robbery["WareHouseRobbery(NotUnderGroundPart)"]
local whCF, whSize = wh:GetBoundingBox()
local PLAN = {
	{ zone = workspace.SlowFoodsZones.RestaurantZone, home = workspace.SlowFoods, colors = { Color3.fromRGB(255, 196, 140) }, bright = 1.0, spacing = 28 },
	{ zone = workspace.Gas2GoZones.Gas2GoZone, home = workspace.Gas2Go, colors = { Color3.fromRGB(228, 240, 255) }, bright = 1.0, spacing = 28 },
	{ zone = workspace.HeistZones.BankZone, home = workspace.Bank, colors = { Color3.fromRGB(236, 242, 255) }, bright = 0.9, spacing = 32 },
	{ zone = workspace.HeistZones.VaultZone, home = workspace.BankVault, colors = { Color3.fromRGB(205, 222, 255) }, bright = 0.8, spacing = 28 },
	{ zone = workspace.HeistZones.BankVaultZone1, home = workspace.BankVault, colors = { Color3.fromRGB(205, 222, 255) }, bright = 0.8, spacing = 28 },
	{ zone = workspace.HeistZones.BankVaultZone2, home = workspace.BankVault, colors = { Color3.fromRGB(205, 222, 255) }, bright = 0.8, spacing = 28 },
	{ zone = workspace.HeistZones.BankVaultZone3, home = workspace.BankVault, colors = { Color3.fromRGB(205, 222, 255) }, bright = 0.8, spacing = 28 },
	{ zone = workspace.NewsStationZones.NewsroomZone, home = workspace.NewsStation, colors = { Color3.fromRGB(255, 250, 240) }, bright = 1.1, spacing = 30 },
	{ zone = workspace.CasinoZones.WingAZone, home = workspace.Map.Robbery.CasinoMain, colors = { GOLD, PURPLE }, bright = 0.9, spacing = 32, maxFloor = 35 },
	{ zone = workspace.CasinoZones.WingBZone, home = workspace.Map.Robbery.CasinoMain, colors = { PURPLE, GOLD }, bright = 0.9, spacing = 32, maxFloor = 35 },
	{ zone = workspace.CasinoZones.UndergroundZone, home = workspace.Map.Robbery.CasinoUnderground, colors = { GOLD, PURPLE }, bright = 0.8, spacing = 34, maxFloor = -330 },
	{ name = "WarehouseZone", cframe = whCF, size = whSize, home = wh, colors = { Color3.fromRGB(255, 170, 90) }, bright = 0.8, spacing = 40 },
}
local exclude = {}
for _, f in workspace:GetChildren() do
	if (f:IsA("Folder") and (string.sub(f.Name, -5) == "Zones" or f.Name == "Civilians" or f.Name == "Enemies" or f.Name == "Police" or f.Name == "PlayerCars")) or (f:IsA("Model") and f:FindFirstChildOfClass("Humanoid")) then
		table.insert(exclude, f)
	end
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = exclude
params.RespectCanCollide = true
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.FilterDescendantsInstances = exclude
overlap.RespectCanCollide = true
for _, d in workspace:GetDescendants() do
	if string.sub(d.Name, 1, 14) == "InteriorLights" and (d:IsA("BasePart") or d:IsA("Model")) then
		d:Destroy()
	end
end
local function visible(h: RaycastResult): boolean
	return h.Instance == workspace.Terrain or (h.Instance :: BasePart).Transparency < 0.95
end
-- the first visible surface along a vertical ray (passes through invisible blockers)
local function castVisible(from: Vector3, dy: number): RaycastResult?
	local cur, left, step = from, math.abs(dy), math.sign(dy)
	for _ = 1, 10 do
		local h = workspace:Raycast(cur, Vector3.new(0, step * left, 0), params)
		if not h then
			return nil
		end
		if visible(h) then
			return h
		end
		left -= math.abs(h.Position.Y - cur.Y) + 0.05
		if left <= 0 then
			return nil
		end
		cur = h.Position + Vector3.new(0, step * 0.05, 0)
	end
	return nil
end
local probe = Instance.new("Part")
probe.Shape = Enum.PartType.Ball
probe.Size = Vector3.new(1.2, 1.2, 1.2)
probe.Anchored, probe.CanCollide, probe.CanQuery, probe.CanTouch = true, false, false, false
probe.Parent = workspace
-- exact geometry (a building mesh's bounding box covers its whole interior, so GetPartBoundsIn* would say "inside")
local function insideSolid(p: Vector3): boolean
	probe.Position = p
	for _, hit in workspace:GetPartsInPart(probe, overlap) do
		if hit.Transparency < 0.95 then
			return true
		end
	end
	return false
end
local out, total = {}, 0
for _, plan in PLAN do
	local cf = plan.zone and plan.zone.CFrame or plan.cframe
	local size = plan.zone and plan.zone.Size or plan.size
	local name = plan.zone and plan.zone.Name or plan.name
	local model = Instance.new("Model")
	model.Name = "InteriorLights_" .. name
	model:SetAttribute("Why", "Interior ambient lights, a mood per place (2026-12-03). Rebuild: CityMerge/builds/2026-12-03-interior-lights.luau")
	local nx = math.max(1, math.round(size.X / plan.spacing))
	local nz = math.max(1, math.round(size.Z / plan.spacing))
	local placed, k, skippedSolid = 0, 0, 0
	for i = 1, nx do
		for j = 1, nz do
			local lx = (i - 0.5) / nx * size.X - size.X / 2
			local lz = (j - 0.5) / nz * size.Z - size.Z / 2
			local top = cf:PointToWorldSpace(Vector3.new(lx, size.Y / 2 + 2, lz))
			local bottom = cf:PointToWorldSpace(Vector3.new(lx, -size.Y / 2 - 20, lz)).Y
			local roofFirst = castVisible(top, 150) == nil -- the top is outdoors: the first surface is the roof's top
			local spans = {}
			local cur = top
			local first = true
			for _ = 1, 16 do
				local h = workspace:Raycast(cur, Vector3.new(0, bottom - cur.Y, 0), params)
				if not h then
					break
				end
				if visible(h) then
					if not (first and roofFirst) and h.Position.Y <= (plan.maxFloor or math.huge) then
						local up = castVisible(h.Position + Vector3.new(0, 3, 0), 150)
						if up and up.Position.Y - h.Position.Y >= 6 then
							table.insert(spans, { floor = h.Position.Y, ceil = up.Position.Y, x = h.Position.X, z = h.Position.Z })
						end
					end
					first = false
				end
				cur = h.Position - Vector3.new(0, 0.05, 0)
			end
			-- spans that overlap (furniture inside a room) merge: one light per storey
			table.sort(spans, function(a, b)
				return a.floor < b.floor
			end)
			local rooms = {}
			for _, s in spans do
				local last = rooms[#rooms]
				if last and s.floor < last.ceil - 0.5 then
					last.ceil = math.max(last.ceil, s.ceil)
				else
					table.insert(rooms, { floor = s.floor, ceil = s.ceil, x = s.x, z = s.z })
				end
			end
			for _, room in rooms do
				local p = Vector3.new(room.x, math.min(room.ceil - 1.5, room.floor + 11), room.z)
				if insideSolid(p) then
					p -= Vector3.new(0, 2, 0)
				end
				if insideSolid(p) then
					skippedSolid += 1
				else
					k += 1
					local part = Instance.new("Part")
					part.Name = "Light" .. k
					part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
					part.Transparency = 1
					part.Size = Vector3.new(0.2, 0.2, 0.2)
					part.Position = p
					local light = Instance.new("PointLight")
					light.Color = plan.colors[(k - 1) % #plan.colors + 1]
					light.Brightness = plan.bright
					light.Range = math.min(plan.spacing + 4, 40)
					light.Shadows = false
					light.Parent = part
					part.Parent = model
					placed += 1
				end
			end
		end
	end
	model.Parent = plan.home
	total += placed
	table.insert(out, string.format("%s: %d lights over %d columns (in solid %d)", name, placed, nx * nz, skippedSolid))
end
probe:Destroy()
return table.concat(out, "\n") .. "\ntotal " .. total

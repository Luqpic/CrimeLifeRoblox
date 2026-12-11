-- Map atmosphere, part 2: grime and puddles (2026-12-11, the YorusDevs realism video, steps 14, 16 and 20; picker
-- "Dry, a few puddles"). Run in Edit; re-runnable (it rebuilds Workspace.Map.Atmosphere.Grime and .Puddles).
--   * Wall feet: a dark dirt gradient 5 studs tall where every city building wall meets the ground (the video's baked
--     contact shadow, done as decals): found by rays, one strip per flat run of wall.
--   * Rain streaks: under the roofline of about a third of the long walls.
--   * Roads: manholes (a quarter steam, with a hiss), patches and oil stains along the lanes, never at crossings.
--   * Puddles: a few at the kerbs, the Creator Store puddle (14871452506) set up in ServerStorage.AtmosphereProps.
-- Every piece is an anchored, invisible carrier part that nothing collides with, queries or touches, with no shadow.
local Map = workspace.Map
local rng = Random.new(1211)

local TEX = {
	foot = "rbxassetid://117244926232945",
	streak = "rbxassetid://122995739495906",
	manhole = "rbxassetid://117917826095795",
	patch = "rbxassetid://134157160434649",
	oil = "rbxassetid://96144071783979",
	steam = "rbxassetid://109499148424842",
}
local STEAM_SOUND = "rbxassetid://124659588842240"
local ASPHALT = Color3.fromRGB(140, 140, 142)
-- Every layer sits clear of the surface under it (2026-12-11, z-fighting: 0.03 and 0.04 flickered at a distance;
-- ZFighting_Test fails anything under 0.05). The carriers are 0.05 thick, so a decal face sits LIFT + 0.025 out.
local LIFT_ROAD, LIFT_WALL = 0.1, 0.08
local PUDDLE = game:GetService("ServerStorage").AtmosphereProps.Puddle -- Creator Store 14871452506 (Ruvyzat_4N4)

local root = Map:FindFirstChild("Atmosphere") or Instance.new("Folder")
root.Name = "Atmosphere"
root.Parent = Map
for _, name in { "Grime", "Puddles" } do
	local old = root:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
local grime = Instance.new("Folder")
grime.Name = "Grime"
local puddles = Instance.new("Folder")
puddles.Name = "Puddles"

local function quiet(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Locked = true
end

local function carrier(name: string, cf: CFrame, size: Vector3, texture: string, face: Enum.NormalId): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	quiet(p)
	local d = Instance.new("Decal")
	d.Texture = texture
	d.Face = face
	d.Parent = p
	return p
end

-- Ground under a point: the first opaque, upward-facing surface of the city's ground folders.
local GROUND = { Map.City.FootPaths, Map.City.Roads, Map.City.BaseBricks, Map.Loose, workspace.Ground }
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = GROUND
local function groundAt(p: Vector3): (number?, BasePart?)
	local origin = Vector3.new(p.X, 60, p.Z)
	for _ = 1, 4 do
		local r = workspace:Raycast(origin, Vector3.new(0, -120, 0), groundParams)
		if not r then
			return nil
		end
		if r.Instance.Transparency < 0.5 and r.Normal.Y > 0.9 then
			return r.Position.Y, r.Instance :: BasePart
		end
		origin = r.Position - Vector3.new(0, 0.05, 0)
	end
	return nil
end

-- Wall feet and streaks ---------------------------------------------------------------------------------------------
local buildings = {}
for _, m in Map.City.Buildings:GetDescendants() do
	if m:IsA("Model") and m.Name:match("^Build") and not (m.Parent and m.Parent:FindFirstAncestorWhichIsA("Model") and m.Parent:FindFirstAncestorWhichIsA("Model").Name:match("^Build")) then
		table.insert(buildings, m)
	end
end

local STEP = 3
local feet, streaks = 0, 0
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Include
for bi, model in buildings do
	wallParams.FilterDescendantsInstances = { model }
	local cf, size = model:GetBoundingBox()
	local top = cf.Position.Y + size.Y / 2
	for _, side in {
		{ cf.RightVector, size.X / 2, cf.LookVector, size.Z },
		{ -cf.RightVector, size.X / 2, cf.LookVector, size.Z },
		{ cf.LookVector, size.Z / 2, cf.RightVector, size.X },
		{ -cf.LookVector, size.Z / 2, cf.RightVector, size.X },
	} do
		local n, half, along, length = side[1], side[2], side[3], side[4]
		n = Vector3.new(n.X, 0, n.Z).Unit
		local samples = {}
		for t = -length / 2 + 1.5, length / 2 - 1.5, STEP do
			local onSide = cf.Position + n * half + along * t
			local gy = groundAt(onSide + n * 2)
			if gy then
				local origin = Vector3.new(onSide.X, gy + 1.5, onSide.Z) + n * 4
				local r = workspace:Raycast(origin, -n * (half * 2 + 8), wallParams)
				if r and r.Normal:Dot(n) > 0.85 and r.Instance.Transparency < 0.5 and r.Material ~= Enum.Material.Neon
					and r.Material ~= Enum.Material.Glass then
					table.insert(samples, { t = t, at = r.Position, gy = gy, depth = (r.Position - origin):Dot(-n) })
				else
					table.insert(samples, false)
				end
			else
				table.insert(samples, false)
			end
		end
		-- runs of the same wall plane at the same ground height
		local run = {}
		local function flush()
			if #run >= 2 then
				local a, b = run[1], run[#run]
				local width = (b.t - a.t) + STEP
				local mid = (a.at + b.at) / 2
				local gy = math.huge
				for _, s in run do
					gy = math.min(gy, s.gy)
				end
				local base = Vector3.new(mid.X, gy, mid.Z) + n * LIFT_WALL
				local look = CFrame.lookAt(base, base + n)
				carrier("WallDirt", look * CFrame.new(0, 2.35, 0), Vector3.new(width, 5, 0.05), TEX.foot, Enum.NormalId.Front).Parent = grime
				feet += 1
				-- a rain streak under the roofline, on the same plane
				if width >= 10 and rng:NextNumber() < 0.33 then
					local roof = workspace:Raycast(Vector3.new(mid.X, top + 10, mid.Z) - n * 0.4, Vector3.new(0, -(top + 60), 0), wallParams)
					if roof and roof.Position.Y - gy > 24 then
						local h = math.min(14, roof.Position.Y - gy - 10)
						local y = roof.Position.Y - 1 - h / 2
						local check = workspace:Raycast(Vector3.new(mid.X, y, mid.Z) + n * 4, -n * 10, wallParams)
						if check and math.abs((check.Position - mid):Dot(n)) < 0.6 then
							local w = math.min(width, rng:NextNumber(8, 16))
							local p = Vector3.new(mid.X, y, mid.Z) + n * (LIFT_WALL + 0.01) + along * rng:NextNumber(-(width - w) / 2, (width - w) / 2)
							carrier("RainStreaks", CFrame.lookAt(p, p + n), Vector3.new(w, h, 0.05), TEX.streak, Enum.NormalId.Front).Parent = grime
							streaks += 1
						end
					end
				end
			end
			run = {}
		end
		for _, s in samples do
			if not s then
				flush()
			else
				local last = run[#run]
				if last and (math.abs(s.depth - last.depth) > 0.6 or math.abs(s.gy - last.gy) > 0.6) then
					flush()
				end
				table.insert(run, s)
			end
		end
		flush()
	end
	if bi % 10 == 0 then
		task.wait()
	end
end

-- Roads: manholes, patches, oil, puddles ----------------------------------------------------------------------------
local roadParams = RaycastParams.new()
roadParams.FilterType = Enum.RaycastFilterType.Exclude
roadParams.FilterDescendantsInstances = { Map.City.Roads:FindFirstChild("NIghtLights"), root }
local function topIs(part: BasePart, p: Vector3): Vector3?
	local r = workspace:Raycast(p + Vector3.new(0, 40, 0), Vector3.new(0, -60, 0), roadParams)
	if r and r.Instance == part then
		return r.Position
	end
	return nil
end

local manholes, patches, oils, steams, puddleCount = 0, 0, 0, 0, 0
local roads = {}
for _, d in Map.City.Roads:GetChildren() do
	if d:IsA("BasePart") and d.Name == "Road" then
		table.insert(roads, d)
	end
end
for _, road in roads do
	local s = road.Size
	local alongX = s.X > s.Z
	local length = math.max(s.X, s.Z)
	local axis = if alongX then road.CFrame.RightVector else road.CFrame.LookVector
	local across = if alongX then road.CFrame.LookVector else road.CFrame.RightVector
	local placed = {} -- this road's decals: a puddle keeps 9 studs from them (no overlapping layers)
	local t = -length / 2 + 35
	while t < length / 2 - 35 do
		local roll = rng:NextNumber()
		local kind = if roll < 0.32 then "manhole" elseif roll < 0.66 then "patch" else "oil"
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		local off = if kind == "manhole" then side * rng:NextNumber(4, 14)
			elseif kind == "oil" then side * (12 + rng:NextNumber(-2, 2))
			else rng:NextNumber(-18, 18)
		local p = road.Position + axis * t + across * off
		local hit = topIs(road, p)
		if hit then
			local size = if kind == "manhole" then 3.4 elseif kind == "oil" then rng:NextNumber(4, 6.5) else rng:NextNumber(9, 14)
			local cf = CFrame.new(hit + Vector3.new(0, LIFT_ROAD, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
			local part = carrier(if kind == "manhole" then "Manhole" elseif kind == "oil" then "OilStain" else "RoadPatch", cf,
				Vector3.new(size, 0.05, size), TEX[kind], Enum.NormalId.Top)
			if kind == "patch" then
				part.Decal.Color3 = Color3.new(0.42, 0.42, 0.43) -- (untinted, the scan read as a pasted light square)
			elseif kind == "oil" then
				part.Decal.Transparency = 0.25
			end
			part.Parent = grime
			table.insert(placed, hit)
			if kind == "manhole" then
				manholes += 1
				if steams < 14 and rng:NextNumber() < 0.3 then
					steams += 1
					local e = Instance.new("ParticleEmitter")
					e.Name = "Steam"
					e.Texture = TEX.steam
					e.EmissionDirection = Enum.NormalId.Top
					e.Rate = 5
					e.Lifetime = NumberRange.new(3, 5)
					e.Speed = NumberRange.new(2, 4)
					e.SpreadAngle = Vector2.new(12, 12)
					e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 6) })
					e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.55), NumberSequenceKeypoint.new(1, 1) })
					e.Color = ColorSequence.new(Color3.fromRGB(235, 235, 232))
					e.LightInfluence = 1
					e.Rotation = NumberRange.new(0, 360)
					e.RotSpeed = NumberRange.new(-20, 20)
					e.Drag = 0.6
					e.WindAffectsDrag = true
					e.Parent = part
					local hiss = Instance.new("Sound")
					hiss.Name = "Hiss"
					hiss.SoundId = STEAM_SOUND
					hiss.Looped = true
					hiss.Volume = 0.22
					hiss.RollOffMode = Enum.RollOffMode.InverseTapered
					hiss.RollOffMinDistance = 5
					hiss.RollOffMaxDistance = 40
					hiss.Playing = true
					hiss.Parent = part
				end
			elseif kind == "patch" then
				patches += 1
			else
				oils += 1
			end
		end
		t += rng:NextNumber(45, 75)
	end
	-- a puddle on each long road (22 in all), 4.5 to 7 studs in from a kerb; up to 6 tries clear of crossings and lines
	local width = math.min(s.X, s.Z)
	local hit, p
	for _ = 1, if length > 120 and puddleCount < 22 then 6 else 0 do
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		p = road.Position + axis * rng:NextNumber(-length / 2 + 40, length / 2 - 40) + across * side * (width / 2 - rng:NextNumber(4.5, 7))
		hit = topIs(road, p)
		for _, q in placed do
			if hit and (q - hit).Magnitude < 9 then
				hit = nil
			end
		end
		if hit then
			break
		end
	end
	do
		if hit then
			puddleCount += 1
			local m = PUDDLE:Clone()
			m.Name = "Puddle"
			local _, size = m:GetBoundingBox()
			m:ScaleTo(m:GetScale() * rng:NextNumber(4.5, 7.5) / math.max(size.X, size.Z))
			local bcf, bsize = m:GetBoundingBox()
			local lift = m:GetPivot().Position.Y - (bcf.Position.Y - bsize.Y / 2)
			m:PivotTo(CFrame.new(hit + Vector3.new(0, lift + LIFT_ROAD, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
			-- the pavement slabs overlap the road's edge: step it in until its outer edge lands on asphalt
			local toKerb = across * math.sign((hit - road.Position):Dot(across))
			local _, footprint = m:GetBoundingBox()
			local reach = math.max(footprint.X, footprint.Z) / 2 + 1
			for _ = 1, 12 do
				if topIs(road, m:GetPivot().Position + toKerb * reach) then
					break
				end
				m:PivotTo(m:GetPivot() - toKerb)
			end
			for _, part in m:GetDescendants() do
				if part:IsA("BasePart") then
					quiet(part)
				end
			end
			m.Parent = puddles
		end
	end
end

grime.Parent = root
puddles.Parent = root
return string.format("buildings %d, wall feet %d, streaks %d, manholes %d (steam %d), patches %d, oil %d, puddles %d",
	#buildings, feet, streaks, manholes, steams, patches, oils, puddleCount)

--!strict
-- The city's air and life (2026-12-11, the map atmosphere batch, from the YorusDevs realism video's "wind and dust" and
-- "rain as a switch"; the developer's picks "Dust and leaves in wind", "Birds and steam", "Rain as a switch").
-- Client only: nothing here replicates.
--   * Air: dust motes in the light round the camera; leaves and paper litter carried along the ground by
--     Workspace.GlobalWind (outdoors only).
--   * Pigeons: small flocks on the pavement near you bob and peck; running at them, a car, or firing near them scatters
--     them with a wing flap (UI.SoundIds PigeonFlap1/2); a new flock lands somewhere else a little later.
--   * Rain: while Workspace's Weather attribute is "Rain" (the admin panel's SERVER tab, RAIN), rain and splashes round
--     the camera (none under a roof), the rain bed and thunder, a darker, hazier sky, and the city's roads swap to the
--     wet scan (MaterialService CL_AsphaltWet) on this client. Clear weather tweens every value back.
-- Phones (touch) run half the particles and one pigeon flock instead of two. The emitters carry PhoneRate so FarCuts
-- does not halve them a second time.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SoundIds = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("SoundIds"))

local PHONE = UserInputService.PreferredInput == Enum.PreferredInput.Touch
local SCALE = if PHONE then 0.5 else 1
local FLOCKS = if PHONE then 1 else 2
local player = Players.LocalPlayer
local rng = Random.new()

local TEX = {
	dust = "rbxassetid://102329370426659",
	leaves = "rbxassetid://133182070526027",
	litter = "rbxassetid://93659346336263",
	rain = "rbxassetid://114432208583348",
	splash = "rbxassetid://110664563738016",
}

local fx = Instance.new("Folder")
fx.Name = "CityLifeFX"
fx.Parent = Workspace

local function anchor(name: string, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = fx
	return p
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e:SetAttribute("PhoneRate", true)
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function seq(...: number): NumberSequence
	local args = { ... }
	local kps = {}
	for i = 1, #args, 2 do
		table.insert(kps, NumberSequenceKeypoint.new(args[i], args[i + 1]))
	end
	return NumberSequence.new(kps)
end

-- Air ----------------------------------------------------------------------------------------------------------------
local air = anchor("Air", Vector3.new(70, 26, 70))
emitter(air, {
	Texture = TEX.dust, Rate = 30 * SCALE, Lifetime = NumberRange.new(7, 11), Speed = NumberRange.new(0.1, 0.4),
	SpreadAngle = Vector2.new(180, 180), Size = seq(0, 0.05, 0.5, 0.12, 1, 0.05),
	Transparency = seq(0, 1, 0.25, 0.4, 0.75, 0.4, 1, 1), Color = ColorSequence.new(Color3.fromRGB(255, 236, 200)),
	LightEmission = 0.4, LightInfluence = 1, Drag = 2, WindAffectsDrag = true, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})
local ground = anchor("Wind", Vector3.new(110, 3, 110))
local leaves = emitter(ground, {
	Texture = TEX.leaves, Rate = 3 * SCALE, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.5, 2),
	SpreadAngle = Vector2.new(180, 30), Acceleration = Vector3.new(0, -1, 0), Drag = 0.8, WindAffectsDrag = true,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-180, 180), Size = NumberSequence.new(0.55),
	Transparency = seq(0, 1, 0.1, 0, 0.85, 0, 1, 1), LightInfluence = 1, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
	FlipbookMode = Enum.ParticleFlipbookMode.Random, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})
local litter = emitter(ground, {
	Texture = TEX.litter, Rate = 1.2 * SCALE, Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(0.5, 1.5),
	SpreadAngle = Vector2.new(180, 20), Acceleration = Vector3.new(0, -1.5, 0), Drag = 0.7, WindAffectsDrag = true,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Size = NumberSequence.new(0.6),
	Transparency = seq(0, 1, 0.1, 0, 0.85, 0, 1, 1), LightInfluence = 1, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
	FlipbookMode = Enum.ParticleFlipbookMode.Random, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})
local LEAF_RATE, LITTER_RATE = leaves.Rate, litter.Rate

-- Rain emitters (Rate 0 until it rains)
local cloud = anchor("Rain", Vector3.new(90, 1, 90))
local rainDrops = emitter(cloud, {
	Texture = TEX.rain, Rate = 0, Lifetime = NumberRange.new(0.7), Speed = NumberRange.new(60, 70),
	EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(4, 4), Size = NumberSequence.new(0.35),
	Squash = NumberSequence.new(2.5), Transparency = NumberSequence.new(0.35), LightInfluence = 0.6,
	Color = ColorSequence.new(Color3.fromRGB(210, 220, 235)), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
})
local puddle = anchor("Splash", Vector3.new(50, 0.1, 50))
local splashes = emitter(puddle, {
	Texture = TEX.splash, Rate = 0, Lifetime = NumberRange.new(0.25), Speed = NumberRange.new(0.01),
	EmissionDirection = Enum.NormalId.Top, Size = seq(0, 0.2, 1, 1.1), Transparency = seq(0, 0.3, 1, 1),
	LightInfluence = 0.7, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
})
local RAIN_RATE, SPLASH_RATE = 700 * SCALE, 160 * SCALE

-- Rays: the ground under the camera and a roof over it
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function refreshFilter()
	local list: { Instance } = { fx }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	rayParams.FilterDescendantsInstances = list
end
refreshFilter()

-- the first opaque hit (the roads' huge invisible NightLights parts and the zone boxes are skipped)
local function solidHit(origin: Vector3, dir: Vector3): RaycastResult?
	local skip = table.clone(rayParams.FilterDescendantsInstances)
	for _ = 1, 4 do
		local r = Workspace:Raycast(origin, dir, rayParams)
		if not r or r.Instance.Transparency < 0.9 then
			rayParams.FilterDescendantsInstances = skip
			return r
		end
		local list = rayParams.FilterDescendantsInstances
		table.insert(list, r.Instance)
		rayParams.FilterDescendantsInstances = list
	end
	rayParams.FilterDescendantsInstances = skip
	return nil
end

local groundY, underRoof = 0, false
task.spawn(function()
	while true do
		refreshFilter()
		local camera = Workspace.CurrentCamera
		if camera then
			local at = camera.CFrame.Position
			local down = solidHit(at, Vector3.new(0, -80, 0))
			groundY = if down then down.Position.Y else at.Y - 6
			underRoof = solidHit(at, Vector3.new(0, 120, 0)) ~= nil
		end
		task.wait(0.3)
	end
end)

local raining = false
RunService.Heartbeat:Connect(function()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local at = camera.CFrame.Position
	air.CFrame = CFrame.new(at)
	ground.CFrame = CFrame.new(at.X, groundY + 1.5, at.Z)
	cloud.CFrame = CFrame.new(at.X, at.Y + 35, at.Z)
	puddle.CFrame = CFrame.new(at.X, groundY + 0.1, at.Z)
	local outdoors = not underRoof
	leaves.Rate = if outdoors then LEAF_RATE else 0
	litter.Rate = if outdoors and not raining then LITTER_RATE else 0
	rainDrops.Rate = if raining and outdoors then RAIN_RATE else 0
	splashes.Rate = if raining and outdoors then SPLASH_RATE else 0
end)

-- Pigeons -----------------------------------------------------------------------------------------------------------
local GREY, DARK, NECK, WING, BEAK = Color3.fromRGB(128, 134, 148), Color3.fromRGB(96, 102, 116), Color3.fromRGB(86, 122, 112), Color3.fromRGB(108, 114, 128), Color3.fromRGB(45, 45, 48)

local function bit(model: Model, name: string, size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = model
	return p
end

-- One bird; its parts are placed from a root CFrame each frame (offsets in the bird's space, facing -Z).
type Bird = { model: Model, parts: { [string]: Part }, root: CFrame, peck: number, nextMove: number, vel: Vector3?, flap: number }
local SHAPE = {
	Body = { CFrame.new(0, 0.32, 0), Vector3.new(0.5, 0.45, 0.8), GREY, Enum.PartType.Ball },
	Neck = { CFrame.new(0, 0.55, -0.28), Vector3.new(0.34, 0.34, 0.34), NECK, Enum.PartType.Ball },
	Head = { CFrame.new(0, 0.72, -0.38), Vector3.new(0.28, 0.28, 0.28), DARK, Enum.PartType.Ball },
	Beak = { CFrame.new(0, 0.7, -0.55), Vector3.new(0.07, 0.07, 0.14), BEAK, nil },
	WingL = { CFrame.new(-0.2, 0.36, 0.08) * CFrame.Angles(0, 0, 0.25), Vector3.new(0.06, 0.24, 0.62), WING, nil }, -- (folded)
	WingR = { CFrame.new(0.2, 0.36, 0.08) * CFrame.Angles(0, 0, -0.25), Vector3.new(0.06, 0.24, 0.62), WING, nil },
	Tail = { CFrame.new(0, 0.3, 0.5) * CFrame.Angles(math.rad(-15), 0, 0), Vector3.new(0.3, 0.05, 0.35), DARK, nil },
}

local function newBird(root: CFrame, parent: Instance): Bird
	local m = Instance.new("Model")
	m.Name = "Pigeon"
	local parts = {}
	for name, s in SHAPE do
		parts[name] = bit(m, name, s[2], s[3], s[4])
	end
	m.Parent = parent
	return { model = m, parts = parts, root = root, peck = 0, nextMove = os.clock() + rng:NextNumber(0.5, 2), vel = nil, flap = 0 }
end

local function pose(b: Bird, now: number)
	local headDip = if b.peck > now then CFrame.new(0, -0.22, -0.12) else CFrame.new()
	local flapAngle = if b.vel then math.sin(now * 28) * math.rad(70) else 0
	for name, s in SHAPE do
		local offset = s[1]
		if name == "Head" or name == "Beak" then
			offset = headDip * offset
		elseif name == "WingL" then
			offset = offset * CFrame.Angles(0, 0, flapAngle)
		elseif name == "WingR" then
			offset = offset * CFrame.Angles(0, 0, -flapAngle)
		end
		b.parts[name].CFrame = b.root * offset
	end
end

type Flock = { birds: { Bird }, center: Vector3, folder: Folder, fled: boolean }
local flocks: { Flock } = {}
local Map = Workspace:WaitForChild("Map")
local clearParams = OverlapParams.new()
clearParams.FilterType = Enum.RaycastFilterType.Exclude

-- any flat, open ground near your feet (pavements, plazas, the plots), never the road asphalt or under a roof
local function landFlock(near: Vector3): Flock?
	for _ = 1, 12 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(40, 110)
		local p = near + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local hit = solidHit(Vector3.new(p.X, near.Y + 60, p.Z), Vector3.new(0, -140, 0))
		local plots = Workspace:FindFirstChild("Plots")
		if hit and hit.Normal.Y > 0.95 and hit.Material ~= Enum.Material.Asphalt and math.abs(hit.Position.Y - near.Y) < 8
			and (hit.Instance:IsDescendantOf(Map) or (plots ~= nil and hit.Instance:IsDescendantOf(plots))) -- (not a car roof)
			and not solidHit(hit.Position + Vector3.new(0, 1, 0), Vector3.new(0, 60, 0)) then
			clearParams.FilterDescendantsInstances = { fx, hit.Instance }
			local crowd = Workspace:GetPartBoundsInBox(CFrame.new(hit.Position + Vector3.new(0, 2, 0)), Vector3.new(8, 3, 8), clearParams)
			if #crowd == 0 then
				local folder = Instance.new("Folder")
				folder.Name = "Flock"
				folder.Parent = fx
				local flock: Flock = { birds = {}, center = hit.Position, folder = folder, fled = false }
				for _ = 1, rng:NextInteger(4, 6) do
					local o = Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5))
					local root = CFrame.new(hit.Position + o) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
					table.insert(flock.birds, newBird(root, folder))
				end
				return flock
			end
		end
	end
	return nil
end

local function playFlap(at: Vector3)
	local holder = anchor("FlapSound", Vector3.new(1, 1, 1))
	holder.Position = at
	local s = Instance.new("Sound")
	s.SoundId = if rng:NextNumber() < 0.5 then SoundIds.PigeonFlap1 else SoundIds.PigeonFlap2
	s.Volume = 0.7
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 70
	s.Parent = holder
	s:Play()
	task.delay(4, function()
		holder:Destroy()
	end)
end

local function scatter(flock: Flock)
	if flock.fled then
		return
	end
	flock.fled = true
	playFlap(flock.center)
	local away = rng:NextNumber(0, math.pi * 2)
	for _, b in flock.birds do
		local dir = Vector3.new(math.cos(away + rng:NextNumber(-0.6, 0.6)), 0, math.sin(away + rng:NextNumber(-0.6, 0.6)))
		task.delay(rng:NextNumber(0, 0.25), function()
			b.vel = dir * rng:NextNumber(10, 14) + Vector3.new(0, rng:NextNumber(8, 12), 0)
			b.root = CFrame.lookAt(b.root.Position, b.root.Position + dir)
		end)
	end
	task.delay(4, function()
		flock.folder:Destroy()
		local i = table.find(flocks, flock)
		if i then
			table.remove(flocks, i)
		end
	end)
end

-- a shot near a flock: the local player's tool fired (any click or tap while a Tool is held)
local lastShot = -1
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local fire = input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2
		or input.UserInputType == Enum.UserInputType.Touch
	local character = player.Character
	if fire and character and character:FindFirstChildOfClass("Tool") then
		lastShot = os.clock()
	end
end)

local nextLanding = 0
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local focus = if hrp then hrp.Position elseif camera then camera.CFrame.Position else nil
	if not focus then
		return
	end
	-- keep FLOCKS flocks near you (not while it rains: pigeons shelter)
	local living = 0
	for _, f in flocks do
		if not f.fled then
			living += 1
		end
	end
	if living < FLOCKS and now > nextLanding and not raining then
		nextLanding = now + rng:NextNumber(12, 25)
		local f = landFlock(focus)
		if f then
			table.insert(flocks, f)
		end
	end
	local speed = if hrp then hrp.AssemblyLinearVelocity.Magnitude else 0
	for _, f in table.clone(flocks) do
		local d = (f.center - focus).Magnitude
		if not f.fled then
			if d > 170 then
				f.folder:Destroy()
				table.remove(flocks, table.find(flocks, f) :: number)
				continue
			end
			if (d < 8) or (d < 14 and speed > 13) or (d < 28 and speed > 30) or (now - lastShot < 0.2 and d < 45) or raining then
				scatter(f)
			end
		end
		for _, b in f.birds do
			if b.vel then
				b.vel += Vector3.new(0, 2 * dt, 0)
				b.root = b.root + b.vel * dt
			elseif now > b.nextMove then
				b.nextMove = now + rng:NextNumber(0.6, 2.4)
				local roll = rng:NextNumber()
				if roll < 0.45 then
					b.peck = now + 0.18
				elseif roll < 0.75 then
					b.root = b.root * CFrame.Angles(0, rng:NextNumber(-1.2, 1.2), 0)
				else
					local step = b.root.LookVector * rng:NextNumber(0.3, 0.7)
					if (b.root.Position + step - f.center).Magnitude < 3.5 then
						b.root = b.root + step
					end
				end
			end
			pose(b, now)
		end
	end
end)

-- Rain --------------------------------------------------------------------------------------------------------------
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local grade = Lighting:FindFirstChild("CinematicGrade") :: ColorCorrectionEffect?
local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")

-- { instance, { property = rain value } }; the clear values are read once from Edit's look.
local RAIN_LOOK: { { any } } = {
	{ Lighting, { Brightness = 1.8, ExposureCompensation = -0.15 } },
	{ atmosphere, { Density = 0.42, Haze = 2.4, Glare = 0, Color = Color3.fromRGB(158, 163, 173), Decay = Color3.fromRGB(115, 122, 140) } },
	{ grade, { Saturation = -0.18, TintColor = Color3.fromRGB(230, 240, 255) } },
	{ sunRays, { Intensity = 0 } },
	{ bloom, { Intensity = 0.35 } },
	{ clouds, { Cover = 0.88, Density = 0.85, Color = Color3.fromRGB(140, 145, 158) } },
}
local CLEAR_LOOK: { { any } } = {}
for _, row in RAIN_LOOK do
	local inst = row[1]
	if inst then
		local saved = {}
		for prop in row[2] do
			saved[prop] = inst[prop]
		end
		table.insert(CLEAR_LOOK, { inst, saved })
	end
end
local FADE = TweenInfo.new(6, Enum.EasingStyle.Sine)
local function look(rows: { { any } })
	for _, row in rows do
		if row[1] then
			TweenService:Create(row[1], FADE, row[2]):Play()
		end
	end
end

local main = SoundService:FindFirstChild("Main")
local ambience = main and main:FindFirstChild("Ambience")
local rainBed = Instance.new("Sound")
rainBed.Name = "RainBed"
rainBed.SoundId = SoundIds.AmbRain
rainBed.Looped = true
rainBed.Volume = 0
rainBed.SoundGroup = ambience :: SoundGroup?
rainBed.Parent = SoundService

-- the city's roads: CL_Asphalt dry, CL_AsphaltWet in the rain (this client only; new parts streaming in follow)
local function wetRoad(part: Instance)
	if part:FindFirstAncestor("Puddles") then
		return -- (the kerb puddles stay wet in any weather)
	end
	if part:IsA("BasePart") and (part.MaterialVariant == "CL_Asphalt" or part.MaterialVariant == "CL_AsphaltWet") then
		part.MaterialVariant = if raining then "CL_AsphaltWet" else "CL_Asphalt"
	end
end
local function wetAll()
	for _, d in Map:GetDescendants() do
		wetRoad(d)
	end
end
Map.DescendantAdded:Connect(function(d)
	if raining then
		wetRoad(d)
	end
end)

local thunderToken = 0
local function setWeather()
	local now = Workspace:GetAttribute("Weather") == "Rain"
	if now == raining then
		return
	end
	raining = now
	look(if raining then RAIN_LOOK else CLEAR_LOOK)
	wetAll()
	if raining then
		rainBed:Play()
	end
	thunderToken += 1
	local token = thunderToken
	if raining then
		task.spawn(function()
			while token == thunderToken do
				task.wait(rng:NextNumber(20, 50))
				if token ~= thunderToken then
					break
				end
				local s = Instance.new("Sound")
				s.SoundId = if rng:NextNumber() < 0.5 then SoundIds.Thunder1 else SoundIds.Thunder2
				s.Volume = rng:NextNumber(0.4, 0.8)
				s.SoundGroup = ambience :: SoundGroup?
				s.Parent = SoundService
				s:Play()
				s.Ended:Once(function()
					s:Destroy()
				end)
			end
		end)
	end
end
Workspace:GetAttributeChangedSignal("Weather"):Connect(setWeather)
setWeather()

-- the rain bed: louder outdoors, muffled under a roof, silent when dry
task.spawn(function()
	while true do
		local target = if raining then (if underRoof then 0.18 else 0.55) else 0
		if math.abs(rainBed.Volume - target) > 0.01 then
			TweenService:Create(rainBed, TweenInfo.new(1.5), { Volume = target }):Play()
		end
		if not raining and rainBed.IsPlaying and rainBed.Volume < 0.02 then
			rainBed:Stop()
		end
		task.wait(0.5)
	end
end)

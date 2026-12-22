--!strict
-- What a car's crashes look and sound like (2026-12-02, developer: "Your car can crash into players, enemies and road
-- objects and trees and bushes (can refer to OBT's car crash system)"; picked "Topple, come back later"). OBT's
-- Vehicles.Crash (studio-mirror ReplicatedStorage/Vehicles/Crash.lua), for CrimeLife's tag CarKnock:
--   the driver   each frame, an object just ahead (tree, bush, street lamp, hydrant, bin, bench) at its kind's
--                speed stops colliding here at once (the car would hit it before the server heard), the server is
--                asked to knock it (Vehicles.Remotes.Knock), and the hit plays here at once: sound, chips, a camera
--                kick and a little lost speed
--   everyone     on its KnockAt (ServerScriptService.Vehicles.CarCrash) a tree or a prop turns about its base toward
--                KnockDir, accelerating like a falling body until its top meets the ground, bounces a little, lies
--                LIE s and fades; a bush bursts into leaves and is gone. When KnockAt clears it fades back in where
--                it stood. Moved and faded locally (PivotTo, LocalTransparencyModifier): nothing replicates. The
--                place streams, so objects are watched as they stream in; one that arrives down stays hidden.
--   Remotes.CarFx  "crash" (a hard crash: the crash sound and chips by how hard, a kick for whoever rides it) and
--                "ram" (someone run down: a thud)
--   bumps        (2026-12-05) every hit of the car you drive, at once: sparks, a crunch and a camera kick by how hard;
--                an NPC car hit is reported (Remotes.CarHit) and, run on your machine, spins off at once
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Vehicles"):WaitForChild("Remotes")
local Knock = Remotes:WaitForChild("Knock") :: RemoteEvent
local CarFx = Remotes:WaitForChild("CarFx") :: RemoteEvent

local TAG = "CarKnock"
local KNOCK_MIN = { bush = 8, prop = 16, tree = 30 } -- studs/s (Vehicles.CarCrash checks the same)
-- of the car's speed left after the hit (2026-12-02, developer: "If you crash against a tree, you will still knockdown the
-- tree but your car will stop against that location and the camera shakes"): a tree stops the car dead
local SLOW = { bush = 0.97, prop = 0.92, tree = 0 }
local KICK = { bush = 0.15, prop = 0.35, tree = 1.1 }
local LIE, FADE = 2.5, 0.9
local SOUNDS = {
	crash = HouseSounds.CarCrash, -- (was Creator Store "car crash HARD5")
	wood = HouseSounds.WoodSnap, -- (was "Wood Snapping")
	brush = HouseSounds.Brush, -- (was Pro Sound Effects "Kelp Impact Big 26" (machete on thick brush))
	metal = HouseSounds.MetalClang, -- (was Pro Sound Effects metal clang)
	-- a car hitting a person (2026-12-05 evening: the metal crash bang read as gunshots round a civilian fight, people
	-- running into the traffic): Pro Sound Effects "Body Impact 1"
	body = HouseSounds.BodyHit,
}

------------------------------------------------------------------------------------------------ effects
local function sound(id: string, position: Vector3, volume: number, speed: number?)
	local a = Instance.new("Attachment")
	a.WorldPosition = position
	a.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed or (0.95 + math.random() * 0.1)
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 260
	s.Parent = a
	s:Play()
	Debris:AddItem(a, 5)
end

-- Low poly chips: a few small local parts burst out and up, then fade (no collisions: they live under a second).
local function chips(position: Vector3, color: Color3, material: Enum.Material, count: number, size: number, up: number)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Size = Vector3.new(size, size * 0.6, size) * (0.6 + math.random() * 0.8)
		p.Color = color
		p.Material = material
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.CFrame = CFrame.new(position + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 2)
			* CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		local out = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
		out = if out.Magnitude > 0.05 then out.Unit else Vector3.xAxis
		p.AssemblyLinearVelocity = out * (8 + math.random() * 14) + Vector3.yAxis * (up + math.random() * up)
		p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20
		p.Parent = workspace
		TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.35), { Transparency = 1 }):Play()
		Debris:AddItem(p, 0.9)
	end
end

-- Camera kick for whoever rides the car, and since 2026-12-17 for whoever stands near a crash or a knocked-down tree:
-- Combat.CameraFX (was UI.CameraShake).
local CameraFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CameraFX"))
local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX")) :: any
local MeshFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("MeshFX")) :: any
local Catalog = require(ReplicatedStorage:WaitForChild("Vehicles"):WaitForChild("Catalog"))
local function shake(amount: number)
	CameraFX.shake(amount)
end

local function ridesCar(car: Instance?): boolean
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return car ~= nil and seat ~= nil and seat:IsDescendantOf(car)
end

local function kindOf(obj: Instance): string
	local kind = obj:GetAttribute("KnockKind")
	return if kind == "bush" or kind == "tree" then kind else "prop"
end

local function partsOf(obj: Instance): { BasePart }
	local list = {}
	if obj:IsA("BasePart") then
		table.insert(list, obj)
	end
	for _, d in obj:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

local function boxOf(obj: Instance): (CFrame, Vector3)
	if obj:IsA("Model") then
		return obj:GetBoundingBox()
	end
	return (obj :: BasePart).CFrame, (obj :: BasePart).Size
end

local function looks(obj: Instance): (Color3, Enum.Material)
	local best: BasePart? = nil
	for _, p in partsOf(obj) do
		if p.Transparency < 1 and (not best or p.Size.Magnitude > best.Size.Magnitude) then
			best = p
		end
	end
	return if best then best.Color else Color3.fromRGB(90, 140, 60), if best then best.Material else Enum.Material.Grass
end

local localHit: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any -- the driver played it already
local function playHit(obj: Instance, at: Vector3)
	local kind = kindOf(obj)
	local cf, size = boxOf(obj)
	local foot = Vector3.new(cf.Position.X, cf.Position.Y - size.Y / 2 + 1.5, cf.Position.Z)
	local color, material = looks(obj)
	if kind == "tree" then
		sound(SOUNDS.wood, at, 1)
		sound(SOUNDS.crash, at, 0.5)
		chips(foot, Color3.fromRGB(120, 84, 50), Enum.Material.Wood, 8, 0.8, 14)
	elseif kind == "bush" then
		sound(SOUNDS.brush, at, 0.9)
		chips(cf.Position, color, material, 14, 0.9, 16)
	else
		sound(SOUNDS.metal, at, 0.8)
		chips(at, color, material, 6, 0.5, 10)
	end
	MeshFX.play("Dust", CFrame.new(foot), math.clamp(size.Magnitude * 0.4, 4, 9)) -- (2026-12-22: 3D dust at its foot)
end

------------------------------------------------------------------------------------------------ falling and rising
type State = { pivot: CFrame, token: number }
local state: { [Instance]: State } = setmetatable({}, { __mode = "k" }) :: any

local function setFade(parts: { BasePart }, f: number)
	for _, p in parts do
		p.LocalTransparencyModifier = f
	end
end

local function fade(s: State, token: number, parts: { BasePart }, from: number, to: number, time: number): boolean
	local t0 = os.clock()
	while s.token == token do
		local u = math.min((os.clock() - t0) / time, 1)
		setFade(parts, from + (to - from) * u)
		if u >= 1 then
			return true
		end
		RunService.Heartbeat:Wait()
	end
	return false
end

local probe = RaycastParams.new()
probe.FilterType = Enum.RaycastFilterType.Exclude
probe.RespectCanCollide = true -- (the roads' night light is one huge non-colliding panel at y 14: not the ground)
-- the angle (degrees) at which the falling object's top meets the ground (slopes, kerbs, cars in the way)
local function fallAngle(obj: Instance, base: Vector3, axis: Vector3, height: number): number
	local ignore: { Instance } = { obj }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	probe.FilterDescendantsInstances = ignore
	for deg = 40, 100, 4 do
		local tip = base + CFrame.fromAxisAngle(axis, math.rad(deg)):VectorToWorldSpace(Vector3.yAxis) * height * 0.92
		local r = workspace:Raycast(tip + Vector3.yAxis * height, -Vector3.yAxis * height * 2, probe)
		if r and tip.Y <= r.Position.Y + 0.5 then
			return deg
		end
	end
	return 86
end

local function stateOf(obj: Instance): State
	local s = state[obj]
	if not s then
		s = { pivot = (if obj:IsA("Model") then obj:GetPivot() else (obj :: BasePart).CFrame), token = 0 }
		state[obj] = s
	end
	return s :: State
end

local function pivotTo(obj: Instance, cf: CFrame)
	if obj:IsA("Model") then
		obj:PivotTo(cf)
	else
		(obj :: BasePart).CFrame = cf
	end
end

local function fall(obj: Instance, fresh: boolean)
	local s = stateOf(obj)
	s.token += 1
	local token = s.token
	pivotTo(obj, s.pivot)
	local parts = partsOf(obj)
	local kind = kindOf(obj)
	if not fresh then -- down already when it streamed in (or a late join): hidden until it returns
		setFade(parts, 1)
		return
	end
	setFade(parts, 0)
	if kind == "bush" then -- it bursts: gone in a blink
		task.spawn(fade, s, token, parts, 0, 1, 0.12)
		return
	end
	local cf, size = boxOf(obj)
	local base = cf.Position - Vector3.yAxis * size.Y / 2
	local dir = obj:GetAttribute("KnockDir")
	dir = if typeof(dir) == "Vector3" and dir.Magnitude > 0.01 then dir.Unit else Vector3.xAxis
	local axis = Vector3.yAxis:Cross(dir :: Vector3)
	axis = if axis.Magnitude > 1e-3 then axis.Unit else Vector3.zAxis
	local target = math.rad(fallAngle(obj, base, axis, size.Y))
	local fallTime = if kind == "tree"
		then math.clamp(0.55 * math.sqrt(size.Y / 8), 1, 2.4) -- taller trees take longer, as they would
		else math.clamp(0.35 * math.sqrt(size.Y / 8), 0.35, 1)
	local function pose(a: number)
		pivotTo(obj, CFrame.new(base) * CFrame.fromAxisAngle(axis, a) * CFrame.new(-base) * s.pivot)
	end
	task.spawn(function()
		local t0 = os.clock()
		while s.token == token do -- accelerating, like a body toppling under gravity
			local u = (os.clock() - t0) / fallTime
			if u >= 1 then
				break
			end
			pose(target * u * u)
			RunService.Heartbeat:Wait()
		end
		if s.token ~= token then
			return
		end
		local b0 = os.clock()
		while s.token == token do -- it meets the ground and bounces a little
			local u = (os.clock() - b0) / 0.35
			if u >= 1 then
				break
			end
			pose(target - math.rad(5) * math.sin(u * math.pi) * (1 - u))
			RunService.Heartbeat:Wait()
		end
		if s.token ~= token then
			return
		end
		pose(target)
		local foot = base + (dir :: Vector3) * size.Y * 0.5
		chips(foot, Color3.fromRGB(150, 140, 120), Enum.Material.Ground, if kind == "tree" then 8 else 3, 0.9, 6)
		task.wait(LIE)
		if s.token ~= token then
			return
		end
		if fade(s, token, parts, 0, 1, FADE) then
			pivotTo(obj, s.pivot) -- hidden, standing again for its return
		end
	end)
end

local function rise(obj: Instance)
	local s = stateOf(obj)
	s.token += 1
	pivotTo(obj, s.pivot)
	task.spawn(fade, s, s.token, partsOf(obj), 1, 0, 1)
end

local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function watch(obj: Instance)
	if not (obj:IsA("Model") or obj:IsA("BasePart")) then
		return
	end
	if obj:GetAttribute("KnockAt") then -- down when it streamed in
		stateOf(obj)
		task.defer(function()
			setFade(partsOf(obj), 1)
		end)
	end
	if watched[obj] then
		return
	end
	watched[obj] = true
	obj:GetAttributeChangedSignal("KnockAt"):Connect(function()
		local at = obj:GetAttribute("KnockAt")
		if typeof(at) == "number" then
			local fresh = workspace:GetServerTimeNow() - at < 2
			if fresh and not (localHit[obj] and os.clock() - localHit[obj] < 3) then
				local cf = boxOf(obj)
				if (workspace.CurrentCamera.CFrame.Position - cf.Position).Magnitude < 300 then
					playHit(obj, cf.Position)
					CameraFX.near("crashNear", cf.Position, 35, { scale = if kindOf(obj) == "tree" then 0.8 else 0.4 })
				end
			end
			fall(obj, fresh)
		else
			rise(obj)
		end
	end)
	if obj:IsA("Model") then -- a part arriving while it is down comes in hidden
		obj.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") and obj:GetAttribute("KnockAt") then
				d.LocalTransparencyModifier = 1
			end
		end)
	end
end
for _, obj in CollectionService:GetTagged(TAG) do
	watch(obj)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(watch)

------------------------------------------------------------------------------------------------ the driver: objects ahead
local knockOf: { [BasePart]: Instance | false } = setmetatable({}, { __mode = "k" }) :: any
local function knockableOf(part: BasePart): Instance?
	local cached = knockOf[part]
	if cached ~= nil then
		return cached or nil
	end
	local found: Instance? = nil
	local node: Instance? = part
	for _ = 1, 6 do
		if not node or node == workspace then
			break
		end
		if CollectionService:HasTag(node, TAG) then
			found = node
			break
		end
		node = node.Parent
	end
	knockOf[part] = found or false
	return found
end

------------------------------------------------------------------------------------------------ bumps
-- (2026-12-05, developer: "Add more reactions to cars"; picker "Bump feedback": sparks, a crunch and a camera kick by
-- how hard.) Every hit of the car you drive, read off the engine's collision summaries of its Chassis (its only solid
-- part) here, where it is simulated: from BUMP_MIN studs/s of closing speed. People never count (the ram throws them).
-- An NPC car hit at REPORT_MIN or more is reported (Remotes.CarHit: CarDriver knocks it loose, hurts it and shows the
-- crash to everyone else); one your machine runs (attribute PhysicsBy, CarDriver.handTo) lets go here at once and
-- spins off by the hit, before the server's word arrives. A chasing police car keeps its line (attribute Hardy,
-- CarDriver's hardy); a roadblock's does not.
local CarHit = Remotes:WaitForChild("CarHit") :: RemoteEvent
local BUMP_MIN, REPORT_MIN, LOOSE_MIN = 10, 18, 20 -- studs/s (CarDriver lets go at 20)
local BUMP_GAP = 0.25 -- s between two bump effects
local SPARK = Color3.fromRGB(255, 190, 90)
local bumpConn: RBXScriptConnection?, bumpCar: Model? = nil, nil
local bumpAt = 0
local reportedAt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function carModelOf(part: Instance?): Model?
	local m = part and part:FindFirstAncestorOfClass("Model")
	while m and not CollectionService:HasTag(m, "NpcCar") and not CollectionService:HasTag(m, "PlayerCar") do
		m = m:FindFirstAncestorOfClass("Model")
	end
	return m
end

local function onBumps(car: Model, summaries: { any }, driven: boolean)
	local best, bestSpeed = nil, 0
	for _, hit in summaries do
		local other = hit.Part1 :: BasePart?
		local body = other and other:FindFirstAncestorOfClass("Model")
		if not other or (body and body:FindFirstChildOfClass("Humanoid")) then
			continue
		end
		local speed = math.abs((hit.RelativeVelocity :: Vector3):Dot(hit.Normal :: Vector3))
		if speed > bestSpeed then
			best, bestSpeed = hit, speed
		end
	end
	if not best or bestSpeed < BUMP_MIN then
		return
	end
	local now = os.clock()
	local point = best.Point :: Vector3
	local other = carModelOf(best.Part1)
	if other and other ~= car and CollectionService:HasTag(other, "NpcCar") and bestSpeed >= REPORT_MIN
		and now - (reportedAt[other] or 0) > 0.4 then
		reportedAt[other] = now
		CarHit:FireServer(other, bestSpeed, point)
		local oc = other:FindFirstChild("Chassis") :: BasePart?
		if oc and bestSpeed >= LOOSE_MIN and other:GetAttribute("PhysicsBy") == player.UserId and not other:GetAttribute("Hardy") then
			for _, name in { "DriveAlign", "DriveTurn" } do
				local c = oc:FindFirstChild(name)
				if c then
					(c :: any).Enabled = false
				end
			end
			local torque = ((point - oc.Position):Cross(best.Normal :: Vector3)).Y
			oc.AssemblyAngularVelocity += Vector3.yAxis * math.sign(torque) * math.clamp(bestSpeed / 20, 0.6, 3.5)
		end
	end
	if now - bumpAt < BUMP_GAP then
		return
	end
	bumpAt = now
	local a = math.clamp((bestSpeed - BUMP_MIN) / 60, 0, 1)
	sound(SOUNDS.metal, point, 0.35 + 0.4 * a)
	if bestSpeed >= 25 then
		sound(SOUNDS.crash, point, 0.3 + 0.6 * a)
		-- (2026-12-22) your own crash gets the anime burst and its 3D puffs and stars too (the server's "crash" is skipped
		-- on this screen after a bump, so until now only other players saw them)
		AnimeFX.burst("CrashHit", CFrame.new(point), nil, 4 + 6 * a)
	end
	chips(point, SPARK, Enum.Material.Neon, math.floor(3 + 9 * a), 0.25, 6 + 8 * a)
	if driven then
		shake(0.15 + 0.9 * a)
	end
end

local function bindBumps(car: Model?)
	if car == bumpCar then
		return
	end
	if bumpConn then
		bumpConn:Disconnect()
		bumpConn = nil
	end
	bumpCar = car
	local chassis = car and car:FindFirstChild("Chassis") :: BasePart?
	if car and chassis then
		bumpConn = chassis:BindToCollisionSummaries(function(summaries: { any })
			onBumps(car, summaries, true)
		end)
	end
end

-- Pile-ups: an NPC car knocked loose and run on this machine (PhysicsBy) reports what it hits in turn, the same way.
local looseBound: { [Model]: RBXScriptConnection } = {}
local pileT = 0
local function pileUps(dt: number)
	pileT -= dt
	if pileT > 0 then
		return
	end
	pileT = 0.25
	for car, conn in looseBound do
		if not car.Parent or car:GetAttribute("PhysicsBy") ~= player.UserId then
			conn:Disconnect()
			looseBound[car] = nil
		end
	end
	for _, car in CollectionService:GetTagged("NpcCar") do
		local chassis = car:FindFirstChild("Chassis")
		if not looseBound[car] and chassis and chassis:IsA("BasePart") and car:GetAttribute("PhysicsBy") == player.UserId
			and car:GetAttribute("Loose") then
			looseBound[car] = chassis:BindToCollisionSummaries(function(summaries: { any })
				onBumps(car, summaries, false)
			end)
		end
	end
end

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
-- The look-ahead box tests real shapes (2026-12-05 night, developer: "even when I believe the car hasn't collided yet, it
-- has collided with the objects especially when I am driving in narrow areas like behind the SlowFoods"): a bounding
-- box query reads a rotated trunk or prop by its axis box, and it knocked trees up to 9 studs early (1.7 on average),
-- props 5.5, bushes 2.5 (measured round SlowFoods). This invisible part, posed as the box, asks GetPartsInPart.
local probe = Instance.new("Part")
probe.Name = "CarKnockProbe"
probe.Anchored, probe.CanCollide, probe.CanQuery, probe.CanTouch = true, false, false, false
probe.Transparency = 1
probe.Parent = workspace.CurrentCamera
local pending: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local extents: { [Model]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any

RunService.Heartbeat:Connect(function(dt)
	pileUps(dt)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Name == "DriveSeat" and seat.Parent
	if not (car and car:IsA("Model") and Catalog.driverOf(car) == player.UserId and not car:GetAttribute("Wrecked")) then
		bindBumps(nil)
		return
	end
	bindBumps(car)
	local root = car:FindFirstChild("Chassis") :: BasePart?
	if not root or root.Anchored then
		return
	end
	local vel = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
	local speed = vel.Magnitude
	if speed < KNOCK_MIN.bush then
		return
	end
	local ext = extents[car] or car:GetExtentsSize()
	extents[car] = ext
	-- where the car will be in about 0.05 s (2026-12-03, developer: "Car's crash sensitivity hitbox is too high": it was
	-- 0.15 s + 3 studs, 16 studs at speed); that is still ahead of the next physics step, so it never stops the car
	local ahead = speed * 0.05 + 1.5
	local heading = vel.Unit
	local box = CFrame.lookAt(root.Position, root.Position + heading) * CFrame.new(0, 0, -(ext.Z / 2 + ahead / 2 - 1))
	overlap.FilterDescendantsInstances = { car, player.Character :: Instance }
	probe.Size = Vector3.new(ext.X, ext.Y, ahead)
	probe.CFrame = box
	if probe.Parent ~= workspace.CurrentCamera then
		probe.Parent = workspace.CurrentCamera
	end
	for _, part in workspace:GetPartsInPart(probe, overlap) do
		local obj = knockableOf(part)
		if not obj or pending[obj] or obj:GetAttribute("KnockAt") then
			continue
		end
		local kind = kindOf(obj)
		if not part.CanCollide and kind ~= "bush" then
			continue -- a canopy or a palm's leaves: their box reaches far past the trunk the car would hit
		end
		if speed < KNOCK_MIN[kind] then
			continue -- too slow: the car hits it (a hard enough hit is a crash)
		end
		pending[obj] = true
		local ghosted = {}
		for _, p in partsOf(obj) do
			if p.CanCollide then
				p.CanCollide = false
				table.insert(ghosted, p)
			end
		end
		Knock:FireServer(obj, heading)
		localHit[obj] = os.clock()
		playHit(obj, root.Position + heading * ext.Z / 2)
		shake(KICK[kind])
		root.AssemblyLinearVelocity *= SLOW[kind]
		if kind == "tree" then
			root.AssemblyAngularVelocity = Vector3.zero
			sound(SOUNDS.crash, root.Position + heading * ext.Z / 2, 1)
		end
		task.delay(1.5, function()
			if not obj:GetAttribute("KnockAt") then -- refused: solid again here
				for _, p in ghosted do
					p.CanCollide = true
				end
			end
			pending[obj] = nil
		end)
	end
end)

------------------------------------------------------------------------------------------------ crashes and rams
-- The character whose root is nearest a ram's point (the server sends the hit one's root position), within 4 studs.
local function hitAt(position: Vector3): Model?
	local best, bestD = nil, 4
	for _, part in workspace:GetPartBoundsInRadius(position, 4) do
		if part.Name == "HumanoidRootPart" then
			local d = (part.Position - position).Magnitude
			local model = part.Parent
			if d < bestD and model and model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then
				best, bestD = model, d
			end
		end
	end
	return best
end

CarFx.OnClientEvent:Connect(function(kind: string, position: Vector3, amount: number, car: Instance?)
	if typeof(position) ~= "Vector3" then
		return
	end
	local mine = ridesCar(car)
	if not mine and (workspace.CurrentCamera.CFrame.Position - position).Magnitude > 300 then
		return
	end
	local a = if type(amount) == "number" then math.clamp(amount, 0, 1) else 0.5
	if kind == "crash" and mine and os.clock() - bumpAt < 0.6 then
		return -- the bump played it here already
	end
	if kind == "crash" then
		sound(SOUNDS.crash, position, 0.5 + 0.7 * a)
		-- (2026-12-21, Combat.AnimeFX v2) the anime crash: a metal star, sparks, glass specks, a dust ring
		AnimeFX.burst("CrashHit", CFrame.new(position), nil, 4 + 6 * a)
		chips(position, Color3.fromRGB(70, 70, 76), Enum.Material.Metal, math.floor(4 + 8 * a), 0.5, 10)
		if mine then
			shake(0.5 + 0.8 * a)
		else
			CameraFX.near("crashNear", position, 50, { scale = 0.5 + a }) -- a car slamming into something near you
		end
	elseif kind == "ram" then
		-- a thud and a pain voice where they were hit, louder and heavier the faster the car (a = its share of top speed),
		-- for whoever is hit: you, another player, an NPC
		-- (UI 2.2, 2026-12-20, developer: "add sounds whne you get hit by a car and other people"; picker "Thud + pain
		-- voice, 3D"): the voice is the fights' (Combat.CombatAudio: a woman's or a man's, one per body at a time), from
		-- whoever is nearest the hit
		sound(SOUNDS.body, position, 0.6 + 0.6 * a, 1.05 - 0.15 * a)
		local victim = hitAt(position)
		if victim then
			local CombatAudio = require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("CombatAudio")) :: any
			CombatAudio.voice(victim, if victim:GetAttribute("Voice") == "f" then "HurtF" else "GruntM", true)
		end
		if mine then
			shake(0.3 + 0.3 * a)
		end
	end
end)

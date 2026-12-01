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
local SLOW = { bush = 0.97, prop = 0.92, tree = 0.8 } -- of the car's speed left after the hit
local KICK = { bush = 0.15, prop = 0.35, tree = 0.7 }
local LIE, FADE = 2.5, 0.9
local SOUNDS = {
	crash = "rbxassetid://7340406466", -- Creator Store "car crash HARD5"
	wood = "rbxassetid://1924099373", -- "Wood Snapping"
	brush = "rbxassetid://9116143977", -- Pro Sound Effects "Kelp Impact Big 26" (machete on thick brush)
	metal = "rbxassetid://9125819216", -- Pro Sound Effects metal clang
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

-- Camera kick for whoever rides the car (decays over KICK_TIME).
local KICK_TIME = 0.35
local kick, kickAt = 0, 0
local function shake(amount: number)
	kick, kickAt = math.max(kick * math.max(1 - (os.clock() - kickAt) / KICK_TIME, 0), amount), os.clock()
end
-- The kick is taken off again before the camera scripts run (they read the camera's own look): no drift.
local applied: CFrame? = nil
RunService:BindToRenderStep("CarCrashKickUndo", Enum.RenderPriority.Camera.Value - 1, function()
	if applied then
		local camera = workspace.CurrentCamera
		camera.CFrame *= applied:Inverse()
		applied = nil
	end
end)
RunService:BindToRenderStep("CarCrashKick", Enum.RenderPriority.Camera.Value + 2, function()
	local left = 1 - (os.clock() - kickAt) / KICK_TIME
	if left <= 0 or kick <= 0 then
		return
	end
	local a = math.rad(2.2) * kick * left
	local offset = CFrame.Angles((math.random() - 0.5) * a, (math.random() - 0.5) * a, (math.random() - 0.5) * a * 0.6)
	local camera = workspace.CurrentCamera
	camera.CFrame *= offset
	applied = offset
end)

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

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
local pending: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local extents: { [Model]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any

RunService.Heartbeat:Connect(function()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Name == "DriveSeat" and seat.Parent
	if not (car and car:IsA("Model") and car:GetAttribute("Owner") == player.UserId and not car:GetAttribute("Wrecked")) then
		return
	end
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
	local ahead = speed * 0.15 + 3 -- where the car will be in about 0.15 s
	local heading = vel.Unit
	local box = CFrame.lookAt(root.Position, root.Position + heading) * CFrame.new(0, 0, -(ext.Z / 2 + ahead / 2 - 1))
	overlap.FilterDescendantsInstances = { car, player.Character :: Instance }
	for _, part in workspace:GetPartBoundsInBox(box, Vector3.new(ext.X, ext.Y, ahead), overlap) do
		local obj = knockableOf(part)
		if not obj or pending[obj] or obj:GetAttribute("KnockAt") then
			continue
		end
		local kind = kindOf(obj)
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
CarFx.OnClientEvent:Connect(function(kind: string, position: Vector3, amount: number, car: Instance?)
	if typeof(position) ~= "Vector3" then
		return
	end
	local mine = ridesCar(car)
	if not mine and (workspace.CurrentCamera.CFrame.Position - position).Magnitude > 300 then
		return
	end
	local a = if type(amount) == "number" then math.clamp(amount, 0, 1) else 0.5
	if kind == "crash" then
		sound(SOUNDS.crash, position, 0.5 + 0.7 * a)
		chips(position, Color3.fromRGB(70, 70, 76), Enum.Material.Metal, math.floor(4 + 8 * a), 0.5, 10)
		if mine then
			shake(0.5 + 0.8 * a)
		end
	elseif kind == "ram" then
		sound(SOUNDS.crash, position, 0.35 + 0.3 * a, 1.15)
		if mine then
			shake(0.3 + 0.3 * a)
		end
	end
end)

--!strict
-- Purple blood as this player sees it (2026-12-17, realistic injuries; pickers "Spurts, drips, pools, splats" and
-- "Setting, on by default"). The server (Enemy.Scripts.Injuries) makes the wounds, stumps and drips on the bodies and
-- tells each nearby client every hit (Combat.Remotes.Gore: kind, point, surface normal, shot direction, style, damage):
--   hit    a spurt back out of the wound (and out the far side of a shot), a splat on what is behind, drops on the floor
--   sever  a big spurt at the cut and a splat under it
-- A dead NPC (tag Corpse) and every stump (tag GoreStump) gets a pool spreading under it once it lies still. Splats and
-- pools are this screen's own, at most MAX_MARKS (the oldest goes), fading after MARK_LIFE s (phones first).
-- Gore off (player attribute GoreOff, the GORE button on your player card): nothing is drawn, every Gore-tagged wound,
-- stump and bleeding emitter is hidden on this screen, and each cut limb piece (tag SeveredLimb) is held where it sat
-- on the body (CutFrom, CutOffset), so limbs never come off.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Gore = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Gore"))
-- each hit's gore sound (2026-12-17 later, Combat.CombatAudio.gore): a blade's wet layer by its kind, the cut, the crack
-- and choke of a decapitation, a living body's scream, a bone breaking (kind "bone": a sound only)
local CombatAudio = require(ReplicatedStorage.Combat:WaitForChild("CombatAudio"))
local goreRemote = ReplicatedStorage.Combat:WaitForChild("Remotes"):WaitForChild("Gore") :: UnreliableRemoteEvent
local player = Players.LocalPlayer

local RANGE = 150
local MAX_MARKS = 40
local MARK_LIFE = 30
local FADE = 2
-- Phones (2026-12-17 night, picker "Lower effects on phones"; a touch screen, as CityLife decides it): fewer, shorter
-- marks, half the spray, no second spray out the far side, no streak on a flying limb, a trail drop every other step.
local PHONE_MARKS, PHONE_LIFE, PHONE_SPRAY = 16, 15, 0.5
local function phone(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function on(): boolean
	return Gore.isOn(player)
end

local function near(at: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - at).Magnitude <= RANGE
end

------------------------------------------------------------------------------------------------ marks: splats, pools
local folder = Instance.new("Folder")
folder.Name = "GoreMarks"
folder.Parent = Workspace
local marks: { BasePart } = {}

local function mark(at: Vector3, normal: Vector3, texture: string, size: number, grow: number?, life: number?)
	local up = if math.abs(normal.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis
	local p = Instance.new("Part")
	p.Name = "GoreMark"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	local full = Vector3.new(size, size, 0.05)
	p.Size = if grow then Vector3.new(size * 0.2, size * 0.2, 0.05) else full
	-- (a hair above the surface, a little higher for each newer mark, so overlapping ones never flicker)
	p.CFrame = CFrame.lookAt(at + normal * (0.02 + (#marks % 20) * 0.002), at + normal * 2, up)
		* CFrame.Angles(0, 0, math.random() * math.pi * 2)
	local decal = Instance.new("Decal")
	decal.Texture = texture
	decal.Color3 = Gore.COLOR
	decal.Face = Enum.NormalId.Front
	decal.Parent = p
	p.Parent = folder
	table.insert(marks, p)
	while #marks > (if phone() then PHONE_MARKS else MAX_MARKS) do
		local old = table.remove(marks, 1)
		if old then
			old:Destroy()
		end
	end
	if grow then
		TweenService:Create(p, TweenInfo.new(grow, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = full }):Play()
	end
	task.delay(math.min(life or MARK_LIFE, if phone() then PHONE_LIFE else math.huge), function()
		if not p.Parent then
			return
		end
		TweenService:Create(decal, TweenInfo.new(FADE), { Transparency = 1 }):Play()
		task.wait(FADE)
		local i = table.find(marks, p)
		if i then
			table.remove(marks, i)
		end
		p:Destroy()
	end)
end

local function clearMarks()
	for _, p in marks do
		p:Destroy()
	end
	table.clear(marks)
end

-- The first still surface along `dir` from `from`: past bodies (anything with a Humanoid), never on a moving part.
local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Exclude
castParams.RespectCanCollide = true
local function surface(from: Vector3, dir: Vector3): RaycastResult?
	local ignore: { Instance } = { folder }
	for _ = 1, 4 do
		castParams.FilterDescendantsInstances = ignore
		local r = Workspace:Raycast(from, dir, castParams)
		if not r then
			return nil
		end
		local model = r.Instance:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			table.insert(ignore, model)
		elseif r.Instance:IsA("BasePart") and (r.Instance.Anchored or r.Instance == Workspace.Terrain) then
			return r
		else
			return nil
		end
	end
	return nil
end

------------------------------------------------------------------------------------------------ spurts
local fx: Attachment? = nil
local function emitters(): Attachment
	if fx and fx.Parent then
		return fx
	end
	local a = Instance.new("Attachment")
	a.Name = "GoreFx"
	local function emitter(name: string, texture: string, size0: number, size1: number, life: NumberRange, speed: NumberRange,
		spread: number, fall: number, drag: number)
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		e.Texture = texture
		e.Color = ColorSequence.new(Gore.DROP, Gore.DARK)
		e.LightInfluence = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size0), NumberSequenceKeypoint.new(1, size1) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0),
			NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = life
		e.Speed = speed
		e.SpreadAngle = Vector2.new(spread, spread)
		e.Acceleration = Vector3.new(0, -fall, 0)
		e.Drag = drag
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Enabled = false
		e.Parent = a
	end
	-- the spray: quick, wide, soon gone; the drops: heavier, fly further and fall
	emitter("Spray", Gore.TEXTURE.Spray, 0.45, 1.1, NumberRange.new(0.16, 0.3), NumberRange.new(8, 16), 24, 45, 5)
	emitter("Drops", Gore.TEXTURE.Drop, 0.12, 0.08, NumberRange.new(0.45, 0.8), NumberRange.new(10, 20), 32, 110, 1)
	a.Parent = Workspace.Terrain
	fx = a
	return a
end

local COUNT = { shot = { 7, 9 }, slash = { 12, 16 }, blast = { 18, 24 }, blunt = { 4, 5 }, bruise = { 4, 5 },
	sever = { 22, 30 } } :: { [string]: { number } }
local function burst(at: Vector3, dir: Vector3, style: string, scale: number)
	local a = emitters()
	a.WorldCFrame = CFrame.lookAt(at, at + dir) * CFrame.Angles(-math.pi / 2, 0, 0) -- (+Y, the emitters' Top, along dir)
	local n = COUNT[style] or COUNT.shot
	scale *= if phone() then PHONE_SPRAY else 1
	;(a:FindFirstChild("Spray") :: ParticleEmitter):Emit(math.ceil(n[1] * scale))
	;(a:FindFirstChild("Drops") :: ParticleEmitter):Emit(math.ceil(n[2] * scale))
end

goreRemote.OnClientEvent:Connect(function(kind: unknown, at: unknown, normal: unknown, dir: unknown, style: unknown,
	damage: unknown, extra: unknown, model: unknown)
	if not on() or typeof(at) ~= "Vector3" or typeof(normal) ~= "Vector3" or typeof(dir) ~= "Vector3" or not near(at) then
		return
	end
	-- extra: the hit's sound kind ("stab", "slash", "chop", "blast"), or the cut joint; model: the body
	local body = if typeof(model) == "Instance" and model:IsA("Model") then model else nil
	CombatAudio.gore(if type(kind) == "string" then kind else "", at, if type(extra) == "string" then extra else nil, body,
		if type(extra) == "string" then extra else nil)
	local s = if type(style) == "string" then style else "shot"
	local below = surface(at, Vector3.new(0, -9, 0))
	-- (2026-12-21 later; developer: "give a VFX for ... gore system too") the anime spurt along the hit, with the purple
	-- sprays below as its droplets; a blast flings the body's purple wide
	local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
	local spurt = if typeof(dir) == "Vector3" and dir.Magnitude > 0.1 then dir.Unit else normal
	if kind == "hit" and s ~= "bruise" and s ~= "blunt" then
		AnimeFX.burst(if s == "blast" then "GoreBlast" else "GoreSpray", CFrame.lookAt(at, at + spurt) * CFrame.Angles(-math.pi / 2, 0, 0),
			nil, if s == "slash" then 3.2 elseif s == "blast" then 4 else 2.6)
	end
	if kind == "hit" then
		burst(at, normal, s, 1)
		if s == "shot" and not phone() then
			burst(at + dir * 1.2, dir, s, 0.6) -- out the far side
		end
		if s ~= "bruise" and s ~= "blunt" then
			local behind = surface(at + dir * 0.5, dir * 12)
			if behind then
				mark(behind.Position, behind.Normal, Gore.TEXTURE.Splat,
					math.clamp(1.4 + (if type(damage) == "number" then damage else 0) / 25, 1.4, 3))
			end
		end
		if below and (s == "slash" or s == "blast" or (s == "shot" and math.random() < 0.6)) then
			mark(below.Position, below.Normal, Gore.TEXTURE.Splat, 1 + math.random() * 0.6)
		end
	elseif kind == "sever" then
		burst(at, normal, "sever", 1)
		if below then
			mark(below.Position, below.Normal, Gore.TEXTURE.Splat, 2)
		end
	end
end)

------------------------------------------------------------------------------------------------ pools
-- under `part` once it lies still (5 s at most), on a floor (not a wall)
local function poolUnder(part: BasePart, size: number)
	task.spawn(function()
		local t0 = os.clock()
		repeat
			task.wait(0.25)
		until not part.Parent or part.AssemblyLinearVelocity.Magnitude < 2 or os.clock() - t0 > 5
		if not (on() and part.Parent and near(part.Position)) then
			return
		end
		local below = surface(part.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, -8, 0))
		if below and below.Normal.Y > 0.6 then
			mark(below.Position, below.Normal, Gore.TEXTURE.Pool, size, 4)
		end
	end)
end

CollectionService:GetInstanceAddedSignal("Corpse"):Connect(function(model)
	if not model:IsA("Model") or Players:GetPlayerFromCharacter(model) then
		return -- (NPCs only, as the rest of the gore)
	end
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("LowerTorso")
	if torso and torso:IsA("BasePart") then
		poolUnder(torso, 4 + math.random() * 1.5)
	end
end)
-- A body's stump leaves drops behind it as it runs or crawls (2026-12-17 night, picker "Bleeding trail"): a small
-- splat each TRAIL_STEP studs it moves, for TRAIL_SECONDS after the cut, gone after TRAIL_LIFE s.
local TRAIL_STEP, TRAIL_SECONDS, TRAIL_LIFE = 1.6, 25, 15
local trails: { [BasePart]: { last: Vector3, untilT: number } } = {}
CollectionService:GetInstanceAddedSignal(Gore.STUMP_TAG):Connect(function(cap)
	if cap:IsA("BasePart") then
		poolUnder(cap, if cap:GetAttribute("LimbSide") then 1.3 else 2.2)
		if not cap:GetAttribute("LimbSide") then
			trails[cap] = { last = cap.Position, untilT = os.clock() + TRAIL_SECONDS }
		end
	end
end)
task.spawn(function()
	while true do
		task.wait(0.25)
		local now = os.clock()
		for cap, t in trails do
			if not cap.Parent or now > t.untilT then
				trails[cap] = nil
			elseif on() and (cap.Position - t.last).Magnitude >= TRAIL_STEP * (if phone() then 2 else 1) and near(cap.Position) then
				t.last = cap.Position
				local below = surface(cap.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, -9, 0))
				if below and below.Normal.Y > 0.6 then
					mark(below.Position, below.Normal, Gore.TEXTURE.Splat, 0.55 + math.random() * 0.35, nil, TRAIL_LIFE)
				end
			end
		end
	end
end)

-- A cut piece flying off: a purple streak for its first second and a half (picker "Limbs fly with the blow").
CollectionService:GetInstanceAddedSignal(Gore.SEVERED_TAG):Connect(function(piece)
	if not (piece:IsA("BasePart") and on() and near(piece.Position)) or phone() then
		return
	end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local half = math.max(piece.Size.X, piece.Size.Y, piece.Size.Z) * 0.3
	a0.Position, a1.Position = Vector3.new(0, half, 0), Vector3.new(0, -half, 0)
	a0.Parent, a1.Parent = piece, piece
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(Gore.DROP, Gore.DARK)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	trail.Lifetime = 0.3
	trail.LightInfluence = 1
	trail.Parent = piece
	task.delay(1.5, function()
		trail.Enabled = false
		task.wait(0.4)
		trail:Destroy()
		a0:Destroy()
		a1:Destroy()
	end)
end)

------------------------------------------------------------------------------------------------ Gore off
-- (a plain table, not weak-keyed: an Instance key in a weak table can be dropped while the Instance still exists,
-- which left the wounds hidden after Gore came back on; destroyed ones are pruned every PRUNE_EVERY entries)
local hidden: { [Instance]: any } = {}
local added = 0
local PRUNE_EVERY = 200

local function hideOne(d: Instance)
	if hidden[d] ~= nil then
		return
	end
	added += 1
	if added % PRUNE_EVERY == 0 then
		for old in hidden do
			if not old.Parent then
				hidden[old] = nil
			end
		end
	end
	if d:IsA("Decal") then
		hidden[d] = d.Transparency
		d.Transparency = 1
	elseif d:IsA("ParticleEmitter") then
		-- (Transparency, not Enabled: the server switches a stump's spurt on and off as it runs)
		hidden[d] = d.Transparency
		d.Transparency = NumberSequence.new(1)
	elseif d:IsA("BasePart") then
		hidden[d] = true
		d.LocalTransparencyModifier = 1
	end
end

local function hide(instance: Instance)
	if on() then
		return
	end
	hideOne(instance)
	for _, d in instance:GetDescendants() do
		hideOne(d)
	end
end

local function showAll()
	for d, was in hidden do
		if d.Parent then
			if d:IsA("Decal") or d:IsA("ParticleEmitter") then
				(d :: any).Transparency = was
			elseif d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			end
		end
	end
	table.clear(hidden)
end

-- Cut limb pieces held on the body while Gore is off: each frame, where it sat on its CutFrom part. `server` keeps the
-- last position the server sent, to put it back when Gore comes on again.
-- ponytail: held rigid in the pose it was cut in (no animation on the limb); a skinned copy if that ever reads badly.
type Held = { written: CFrame?, server: CFrame? }
local severed: { [BasePart]: Held } = {}

local function track(piece: Instance)
	if piece:IsA("BasePart") and not severed[piece] then
		severed[piece] = {}
	end
end

RunService:BindToRenderStep("GoreHoldLimbs", Enum.RenderPriority.Last.Value, function()
	if on() then
		return
	end
	for piece, held in severed do
		local model = piece.Parent
		if not model then
			severed[piece] = nil
			continue
		end
		local from = model:FindFirstChild((piece:GetAttribute("CutFrom") :: string?) or "")
		local offset = piece:GetAttribute("CutOffset")
		if from and from:IsA("BasePart") and typeof(offset) == "CFrame" then
			if held.written == nil or piece.CFrame ~= held.written then
				held.server = piece.CFrame
			end
			local cf = from.CFrame * offset
			piece.CFrame = cf
			held.written = piece.CFrame
		end
	end
end)

local function refresh()
	if on() then
		showAll()
		for piece, held in severed do
			if piece.Parent and held.server then
				piece.CFrame = held.server
			end
			held.written, held.server = nil, nil
		end
	else
		clearMarks()
		for _, instance in CollectionService:GetTagged(Gore.TAG) do
			hide(instance)
		end
	end
end

CollectionService:GetInstanceAddedSignal(Gore.TAG):Connect(hide)
CollectionService:GetInstanceAddedSignal(Gore.SEVERED_TAG):Connect(track)
for _, piece in CollectionService:GetTagged(Gore.SEVERED_TAG) do
	track(piece)
end
player:GetAttributeChangedSignal(Gore.OFF_ATTRIBUTE):Connect(refresh)
refresh()

--!strict
-- The thrown grenade or molotov as this player sees it coming (2026-12-17, developer: "improve the VFX for the
-- projectile warning"; Enemy.Scripts.Throwables puts the marker and throws the model). Was a flat neon disc.
--   ThrowableWarning (Mode Incoming)  where it lands: a hazard ring turning faster and faster, a fill that spreads from
--       the middle and reaches the rim the moment it goes off (the countdown you can read), a light pulsing with it, and
--       an icon over it (a warning sign, a flame for a molotov) bobbing and pulsing faster, seen through walls.
--   ThrowableWarning (Mode Burn)      the molotov's fire patch: the ring flickering orange, the flame icon, for its time.
--   ThrownProjectile                  the thing in the air: a streak behind it; the grenade's light blinks faster as its
--       fuse runs down.
-- Red for a grenade, orange for a molotov. Textures: tools/vfx/throw_warning_textures.py.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TEX = {
	Ring = "rbxassetid://139067749693016",
	Fill = "rbxassetid://89455265071889",
	Warn = "rbxassetid://74745955445325",
	Fire = "rbxassetid://83242447641259",
}
local COLOR = { Grenade = Color3.fromRGB(255, 45, 35), Molotov = Color3.fromRGB(255, 135, 25) }
local ICON_SIZE = 2.6 -- studs

local folder = Instance.new("Folder")
folder.Name = "ThrowableWarnings"
folder.Parent = Workspace

local function flat(size: number, cf: CFrame, texture: string, color: Color3, transparency: number): (Part, Decal)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(size, 0.05, size)
	p.CFrame = cf
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = texture
	d.Color3 = color
	d.Transparency = transparency
	d.Parent = p
	p.Parent = folder
	return p, d
end

local function draw(mark: Instance)
	if not mark:IsA("BasePart") then
		return
	end
	local kind = mark:GetAttribute("Kind")
	local burn = mark:GetAttribute("Mode") == "Burn"
	local radius = mark:GetAttribute("Radius")
	local start, blast, untilT = mark:GetAttribute("Start"), mark:GetAttribute("Blast"), mark:GetAttribute("Until")
	if type(radius) ~= "number" or type(start) ~= "number" or type(blast) ~= "number" or type(untilT) ~= "number" then
		return
	end
	local color = COLOR[kind :: string] or COLOR.Grenade
	local at = mark.Position
	local base = CFrame.new(at + Vector3.new(0, 0.07, 0))
	local ring, ringDecal = flat(radius * 2, base, TEX.Ring, color, 0)
	local fill, fillDecal = flat(0.1, base + Vector3.new(0, 0.02, 0), TEX.Fill, color, 0.2)
	fill.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = radius * 1.2
	light.Brightness = 1
	light.Shadows = false
	light.Parent = ring
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(ICON_SIZE, ICON_SIZE)
	board.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	board.AlwaysOnTop = true -- (seen behind cover: you have to know where it lands)
	board.LightInfluence = 0
	board.MaxDistance = 180
	board.Adornee = ring
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(1, 1)
	icon.Image = if kind == "Molotov" then TEX.Fire else TEX.Warn
	icon.ImageColor3 = color
	icon.Parent = board
	board.Parent = ring

	local turn = 0
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		local now = Workspace:GetServerTimeNow()
		if now > untilT or not mark.Parent then
			connection:Disconnect()
			ring:Destroy()
			fill:Destroy()
			return
		end
		if burn then
			-- the fire's patch: a slow turn, a flicker, the flame bobbing; it fades out over its last half second
			turn += dt * 0.4
			local fade = math.clamp((untilT - now) / 0.5, 0, 1)
			ringDecal.Transparency = 1 - fade * (0.65 + 0.25 * math.noise(now * 6, at.X))
			ring.CFrame = base * CFrame.Angles(0, turn, 0)
			light.Brightness = 1.2 + math.noise(now * 9, at.Z)
			board.StudsOffsetWorldSpace = Vector3.new(0, 3 + 0.25 * math.sin(now * 3), 0)
			icon.ImageTransparency = 1 - fade
			return
		end
		-- incoming: u runs 0 -> 1 from the throw to the blast
		local u = math.clamp((now - start) / math.max(blast - start, 0.05), 0, 1)
		local beat = 0.5 + 0.5 * math.sin(now * math.pi * 2 * (2 + 9 * u))
		turn += dt * (0.5 + 3.5 * u)
		ring.CFrame = base * CFrame.Angles(0, turn, 0)
		ringDecal.Transparency = 0.25 * (1 - beat)
		local r = radius * 2 * (1 - (1 - u) ^ 2) -- (eases out: most of the spread early, the rim exactly at the blast)
		fill.Size = Vector3.new(math.max(r, 0.1), 0.05, math.max(r, 0.1))
		fillDecal.Transparency = 0.45 - 0.3 * u * beat
		light.Brightness = 0.8 + 3 * u * beat
		icon.Size = UDim2.fromScale(0.85 + 0.25 * beat * (0.4 + u), 0.85 + 0.25 * beat * (0.4 + u))
		board.StudsOffsetWorldSpace = Vector3.new(0, 3 + 0.2 * math.sin(now * 5), 0)
		if now > blast then
			ringDecal.Transparency, fillDecal.Transparency, icon.ImageTransparency = 1, 1, 1
		end
	end)
end

-- the thing in the air: a streak, and the grenade's light blinking ever faster
local function dress(projectile: Instance)
	if not projectile:IsA("BasePart") then
		return
	end
	local kind = projectile:GetAttribute("Kind")
	local color = COLOR[kind :: string] or COLOR.Grenade
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 0.18, 0), Vector3.new(0, -0.18, 0)
	a0.Parent, a1.Parent = projectile, projectile
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	trail.Lifetime = 0.22
	trail.LightEmission = 0.6
	trail.FaceCamera = true
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.Parent = projectile
	if kind ~= "Grenade" then
		return -- (the molotov's rag burns on its own)
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 6
	light.Brightness = 0
	light.Parent = projectile
	local born = os.clock()
	task.spawn(function()
		while projectile.Parent do
			local age = os.clock() - born
			local gap = math.max(0.06, 0.22 - age * 0.12)
			light.Brightness = 5
			task.wait(gap * 0.5)
			light.Brightness = 0
			task.wait(gap * 0.5)
		end
	end)
end

CollectionService:GetInstanceAddedSignal("ThrowableWarning"):Connect(draw)
CollectionService:GetInstanceAddedSignal("ThrownProjectile"):Connect(dress)
for _, mark in CollectionService:GetTagged("ThrowableWarning") do
	task.spawn(draw, mark)
end

--[[
	GuideArrow (client, 2026-11-30; developer: "Fix the guide beam arrow, just make it like OBT's arrow"; picker "OBT shape,
	CrimeLife lime"). Outbreak Tycoon's GuideBeam (its 2026-11-25 form) in CrimeLife's lime: a glowing line from your
	upper torso straight to the target over a soft glow strip, arrow chevrons flowing along it (one every SPACING studs,
	SPEED studs a second), both ends fading (FADE_IN studs from you, FADE_OUT into the target), and a pulsing ring with its
	halo flat on the ground at the target. It replaces the Phase 1 flat strip along the route.
	The target is the player attribute GuidePoint (a Vector3), set by CityMapController while a route is set (the map's
	ROUTE button, the first robbery guide) and cleared on arrival. Hidden within ARRIVED studs, while a UI.Panels panel
	is open, and with no target. Everything is client-only, under the camera. The textures are OBT's (guide_glow, the
	ring and the halo).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Panels = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Panels"))

local player = Players.LocalPlayer
local COLOR = Color3.fromRGB(203, 242, 60) -- #CBF23C, the HUD accent
local SPACING, SPEED, MAX_ARROWS, ARRIVED = 4, 7, 12, 6
local FADE_IN, FADE_OUT, SEGMENTS, GLOW_W = 4, 10, 24, 3.4
local GLOW = "rbxassetid://134101191846719" -- (OBT guide_glow: a soft strip, bright along its middle)
local RING, HALO, ZOFF, LIFT = "rbxassetid://90214944465297", "rbxassetid://78288535072743", 1.2, 0.2

local folder = Instance.new("Folder")
folder.Name = "GuideArrow"
local anchor = Instance.new("Part")
anchor.Name, anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.Transparency = "Anchor", true, false, false, false, 1
anchor.Size = Vector3.new(0.2, 0.2, 0.2)
anchor.Parent = folder
local a0 = Instance.new("Attachment")
a0.Parent = anchor
local a1 = Instance.new("Attachment")
a1.Parent = anchor
local beam = Instance.new("Beam")
beam.Attachment0, beam.Attachment1 = a0, a1
beam.Color, beam.LightEmission, beam.LightInfluence, beam.Brightness = ColorSequence.new(COLOR), 1, 0, 2.5
beam.Width0, beam.Width1, beam.FaceCamera, beam.Segments = 0.8, 0.8, true, SEGMENTS
beam.Parent = anchor
local glow = Instance.new("Beam")
glow.Attachment0, glow.Attachment1 = a0, a1
glow.Color, glow.LightEmission, glow.LightInfluence, glow.Brightness = ColorSequence.new(COLOR), 1, 0, 1
glow.Texture, glow.TextureMode, glow.TextureLength, glow.TextureSpeed = GLOW, Enum.TextureMode.Stretch, 1, 0
glow.Width0, glow.Width1, glow.FaceCamera, glow.Segments, glow.ZOffset = GLOW_W, GLOW_W, true, SEGMENTS, -0.1
glow.Parent = anchor

-- both ends fade: transparent at you, the line's own look by FADE_IN studs, transparent again over the last FADE_OUT
local function fades(length: number, mid: number): NumberSequence
	local a = math.clamp(FADE_IN / length, 0.001, 0.49)
	local b = math.clamp(1 - FADE_OUT / length, a + 0.001, 0.998)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(a, mid),
		NumberSequenceKeypoint.new(b, mid),
		NumberSequenceKeypoint.new(1, 1),
	})
end
local shownLength: number? = nil

local function arm(): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size = Enum.Material.Neon, COLOR, Vector3.new(0.3, 0.15, 1.2)
	p.Parent = folder
	return p
end
local arrows = {}
for i = 1, MAX_ARROWS do
	arrows[i] = { arm(), arm() }
end

-- the ring and its halo: flat quads on the ground at the target, pulsing and turning (ZOffset keeps them over the floor)
local function flatBeam(texture: string, z: number): (Beam, Attachment, Attachment)
	local b0, b1 = Instance.new("Attachment"), Instance.new("Attachment")
	b0.Parent, b1.Parent = anchor, anchor
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = b0, b1, false, 1
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = texture, Enum.TextureMode.Stretch, 1, 0
	b.LightInfluence, b.ZOffset = 0, z
	b.Parent = anchor
	return b, b0, b1
end
local ringBeam, r0, r1 = flatBeam(RING, ZOFF + 0.05)
ringBeam.Color, ringBeam.LightEmission, ringBeam.Brightness = ColorSequence.new(COLOR), 0.3, 2.2
local haloBeam, h0, h1 = flatBeam(HALO, ZOFF - 0.15)
haloBeam.Color, haloBeam.LightEmission, haloBeam.Brightness = ColorSequence.new(COLOR), 1, 1.5
local function lay(a: Attachment, p: Vector3, dir: Vector3) -- an attachment lying flat at p, X along dir
	local across = Vector3.yAxis:Cross(dir)
	a.WorldCFrame = CFrame.fromMatrix(p, dir, if across.Magnitude > 1e-3 then across.Unit else Vector3.zAxis)
end

-- the ground under a point: collidable surfaces and Terrain, through characters and NPCs
local groundParams = RaycastParams.new()
groundParams.FilterType, groundParams.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
local function bodyOf(part: Instance): Model?
	local m = part:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then
			return m
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return nil
end
local function ground(p: Vector3, up: number, down: number): Vector3?
	local skip: { Instance } = { folder }
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(skip, pl.Character)
		end
	end
	for _ = 1, 4 do
		groundParams.FilterDescendantsInstances = skip
		local hit = workspace:Raycast(p + Vector3.new(0, up, 0), Vector3.new(0, -(up + down), 0), groundParams)
		local body = hit and bodyOf(hit.Instance)
		if not body then
			return hit and hit.Position
		end
		table.insert(skip, body)
	end
	return nil
end
local ringFor: Vector3?, ringAt: Vector3 = nil, Vector3.zero

local panelOpen = false
Panels.onChanged(function(name: string?)
	panelOpen = name ~= nil
end)

local shown = false
local function show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	folder.Parent = if on then workspace.CurrentCamera else nil
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local to = player:GetAttribute("GuidePoint")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if panelOpen or typeof(to) ~= "Vector3" or not root then
		show(false)
		return
	end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or root
	local from = (torso :: BasePart).Position
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	if flat.Magnitude < ARRIVED then
		show(false)
		return
	end
	show(true)
	a0.WorldPosition, a1.WorldPosition = from, to + Vector3.new(0, 0.3, 0)
	local d = flat.Unit
	local r = Vector3.new(-d.Z, 0, d.X)
	local length = (to - from).Magnitude
	-- the two-end fade, rebuilt only when the length moves by a stud (a NumberSequence a frame is waste)
	if not shownLength or math.abs(shownLength - length) > 1 then
		shownLength = length
		beam.Transparency, glow.Transparency = fades(length, 0.2), fades(length, 0.55)
	end
	local phase = (now * SPEED) % SPACING
	for i, pair in ipairs(arrows) do
		local s = (i - 1) * SPACING + phase + 2
		local visible = s < length - 1.5
		local t = if visible
			then 0.1 + 0.9 * math.max(1 - math.clamp(s / FADE_IN, 0, 1), 1 - math.clamp((length - s) / FADE_OUT, 0, 1))
			else 1
		for k, p in ipairs(pair) do
			p.Transparency = t
			if visible then
				local tip = from:Lerp(to, s / length) + Vector3.new(0, 0.35, 0)
				local back = if k == 1 then (d + r) else (d - r)
				local mid = tip - back * 0.38
				p.CFrame = CFrame.lookAt(mid, mid + back)
			end
		end
	end
	-- the ring at the target: on its floor (found once per target), pulsing and turning slowly, its halo round it
	if ringFor ~= to then
		ringFor, ringAt = to, (ground(to, 4, 12) or to) + Vector3.new(0, LIFT, 0)
	end
	local pulse = 0.5 + 0.5 * math.sin(now * 4)
	local size = 4.4 + 1.2 * pulse
	local spin = Vector3.new(math.cos(now * 0.8), 0, math.sin(now * 0.8))
	lay(r0, ringAt - spin * size / 2, spin)
	lay(r1, ringAt + spin * size / 2, spin)
	ringBeam.Width0, ringBeam.Width1 = size, size
	local halo = size * 2
	lay(h0, ringAt - spin * halo / 2, spin)
	lay(h1, ringAt + spin * halo / 2, spin)
	haloBeam.Width0, haloBeam.Width1 = halo, halo
	haloBeam.Transparency = NumberSequence.new(0.2 + 0.3 * pulse)
end)

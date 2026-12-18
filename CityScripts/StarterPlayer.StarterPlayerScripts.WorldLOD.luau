--!strict
-- World level of detail on this screen (2026-12-18, developer: "Research how open worlds and GTA like games tend to optimise
-- their games, and how roblox optimised their heavy open worlds and apply to this game. it gets laggy when you have
-- fights"; pickers "Lights only near you", "Far NPCs animate less"). Measured: the client is render-bound in fights,
-- the map has 1,425 lights (1,400 on) and 114 characters with 2,400 shadow-casting parts.
--   Lights: like GTA's distant lights (the glowing bulb stays, the light it casts only near), every map light farther
--     than LIGHT_ON studs from the camera casts nothing on this screen (Range 0) and fades in as you come near
--     (LIGHT_FADE s). Enabled is never touched: a light the server switches (a robbery's alarm, AlarmEffects) keeps
--     the server's state. Lights on characters and cars, and this screen's own (the crate,
--     the finisher), are left alone.
--   Characters: an NPC (or another player) farther than SHADOW_ON studs casts no shadow here; near, its own setting
--     back. Their animation is already slowed far away by Roblox (Workspace.ClientAnimatorThrottling, Default).
-- One pass over the lights and characters every STEP s, spread over frames.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local LIGHT_ON = 160
local LIGHT_HYST = 15 -- on within LIGHT_ON, off past LIGHT_ON + LIGHT_HYST (no flicker at the edge)
local LIGHT_FADE = 0.5
local SHADOW_ON = 90
local STEP = 0.4

local me = Players.LocalPlayer

-- ===== lights
-- Off means a Range of 0 on this screen, never Enabled: the server switches lights (AlarmEffects) and a value already
-- false here never tells this screen when the server sets false too (no change, no event), so writing Enabled lost the
-- server's state (measured: an alarm light switched off while far came back on when near). Nothing writes a map
-- light's Range, so its Enabled stays the server's. The fade restores the light's own Brightness (kept at `full`).
type LightState = { light: Light, off: boolean, range: number, full: number, fade: Tween? }
local lights: { [Light]: LightState } = {}

local function managed(light: Instance): boolean
	if not light:IsA("Light") or not light:IsDescendantOf(workspace) or light:IsDescendantOf(workspace.CurrentCamera) then
		return false
	end
	-- (an ancestor walk only: Workspace.Map is one model of 100,000 parts, never searched)
	local a = light.Parent
	while a and a ~= workspace do
		if a:FindFirstChildOfClass("Humanoid") or CollectionService:HasTag(a, "PlayerCar") or CollectionService:HasTag(a, "NpcCar") then
			return false -- a character's or a car's: they move and switch their own
		end
		a = a.Parent
	end
	return true
end

local function track(light: Instance)
	if lights[light :: Light] or not managed(light) then
		return
	end
	local l = light :: Light
	local range = (l :: any).Range :: number
	if not range or range <= 0 then
		return
	end
	lights[l] = { light = l, off = false, range = range, full = l.Brightness, fade = nil }
	l.AncestryChanged:Connect(function()
		if not l:IsDescendantOf(workspace) then
			lights[l] = nil
		end
	end)
end

-- where the light is, seen from `eye`: for a light on a part, the part's nearest point. (2026-12-18, the neon night: the
-- road light planes, Map.City.Roads.NIghtLights, are up to 1,816 studs long; measured from their centre they stayed
-- off on the very street under them.)
local function where(light: Light, eye: Vector3): Vector3?
	local p = light.Parent
	if p and p:IsA("BasePart") then
		local half = p.Size / 2
		local at = p.CFrame:PointToObjectSpace(eye)
		return p.CFrame:PointToWorldSpace(Vector3.new(
			math.clamp(at.X, -half.X, half.X),
			math.clamp(at.Y, -half.Y, half.Y),
			math.clamp(at.Z, -half.Z, half.Z)
		))
	elseif p and p:IsA("Attachment") then
		return p.WorldPosition
	end
	return nil
end

-- (an alarm's pulse drives its own brightness: AlarmEffects' DefaultBrightness; those come back at once)
local function fades(l: Light): boolean
	return l:GetAttribute("DefaultBrightness") == nil and l.Enabled
end

local function setLight(s: LightState, on: boolean)
	local l = s.light :: any
	if s.fade then
		s.fade:Cancel()
		s.fade = nil
		l.Brightness = s.full
	end
	s.off = not on
	if on then
		l.Range = s.range
		if fades(s.light) and s.full > 0 then
			l.Brightness = 0
			s.fade = TweenService:Create(l, TweenInfo.new(LIGHT_FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = s.full })
			;(s.fade :: Tween):Play()
		end
	else
		l.Range = 0
	end
end

-- the characters in the world (kept as they come and go: a whole-world scan is 150,000 instances)
local characters: { [Model]: boolean } = {}
local function consider(d: Instance)
	if d:IsA("Light") then
		task.defer(track, d) -- (its parent chain is in by then)
	elseif d:IsA("Humanoid") and d.Parent and d.Parent:IsA("Model") then
		characters[d.Parent :: Model] = true
	end
end
for _, d in workspace:GetDescendants() do
	if d:IsA("Light") then
		track(d)
	else
		consider(d)
	end
end
workspace.DescendantAdded:Connect(consider)

-- ===== character shadows
local shadowless: { [BasePart]: boolean } = {} -- parts this screen turned off: their own setting was on
local function characterShadows(model: Model, on: boolean)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			if on then
				if shadowless[p] then
					shadowless[p] = nil
					p.CastShadow = true
				end
			elseif p.CastShadow then
				shadowless[p] = true
				p.CastShadow = false
			end
		end
	end
end
local far: { [Model]: boolean } = {}

-- ===== the pass, a slice of each list every frame so no frame pays for all of it
local lightList: { LightState } = {}
local charList: { Model } = {}
local li, ci = 0, 0
local sinceRebuild = math.huge
RunService.Heartbeat:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	sinceRebuild += dt
	if sinceRebuild >= STEP then
		sinceRebuild = 0
		table.clear(lightList)
		for _, s in lights do
			table.insert(lightList, s)
		end
		table.clear(charList)
		for model in characters do
			if not model:IsDescendantOf(workspace) then
				characters[model] = nil
			elseif model ~= me.Character then
				table.insert(charList, model)
			end
		end
		li, ci = 0, 0
	end
	-- this frame's share: the whole list once per STEP at 60 fps
	local frames = math.max(1, math.floor(STEP / math.max(dt, 1 / 240)))
	local lightsNow = math.ceil(#lightList / frames)
	for _ = 1, lightsNow do
		li += 1
		local s = lightList[li]
		if not s then
			break
		end
		local at = where(s.light, eye)
		if at then
			local d = (at - eye).Magnitude
			if s.off and d <= LIGHT_ON then
				setLight(s, true)
			elseif not s.off and d > LIGHT_ON + LIGHT_HYST then
				setLight(s, false)
			end
		end
	end
	local charsNow = math.ceil(#charList / frames)
	for _ = 1, charsNow do
		ci += 1
		local model = charList[ci]
		if not model then
			break
		end
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and model.Parent then
			local isFar = (root.Position - eye).Magnitude > SHADOW_ON
			if isFar ~= (far[model] == true) then
				far[model] = if isFar then true else nil
				characterShadows(model, not isFar)
			end
		end
	end
	-- forget the gone
	if sinceRebuild == 0 then
		for model in far do
			if not model.Parent then
				far[model] = nil
			end
		end
		for p in shadowless do
			if not p.Parent then
				shadowless[p] = nil
			end
		end
	end
end)

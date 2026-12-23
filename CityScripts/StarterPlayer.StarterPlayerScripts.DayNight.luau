--!strict
-- Day and night (2026-12-11; the developer: "add a day and night cycle with a GUI of it at the same row as the roblox
-- menu"; picks "Living sky", "24 min, short night"). Client only, the one writer of the city's light while playing:
--   * The clock comes from ReplicatedStorage.World.DayCycle (server time + Workspace.DayOffset): 16 min of day,
--     8 of night. The sun moves (latitude 0: up at 06:00, overhead-ish at noon, down at 18:00) under Roblox's own sky.
--   * The look follows keyframes round the clock: night, blue hour, the golden sunrise (Edit's own look, read at start,
--     so the cinematic grade picked on 2026-12-02 is the golden hour), morning, noon, afternoon, golden sunset, blue
--     hour, night. Lighting, Atmosphere, CinematicGrade, Bloom, SunRays and the Clouds are blended between them.
--   * Rain (Workspace.Weather == "Rain", the admin panel's RAIN) is laid over whatever the hour gives, fading in and out
--     over 6 s: darker, hazier, greyer, no sun rays, heavy clouds. CityLife does the rain itself (drops, sound, roads).
--   * Street lamps (tags StreetLamp on the lights, StreetLampGlow on the glowing heads, set by the day-night build)
--     come on at dusk and go off at dawn; their heads are Neon only while lit.
--   * The clock sits in the Roblox top bar row (StarterGui.DayClock, ScreenInsets TopbarSafeInsets): a sun or moon and
--     the time.
--   * The neon night (2026-12-18; the developer: "transform nighttime into a visually rich, vibrant, atmospheric neon
--     city ... DO NOT BUILD NEW LIGHTS"; picks "Mix: neon landmarks + lit windows", "Purple glow on the living sky"):
--     NIGHT is an indigo-to-violet sky with purple clouds over a lilac moonlit city, a softer, lower bloom threshold so
--     neon and windows glow; BLUE is a violet-pink twilight. Bloom size and threshold now blend too (the day keeps
--     Edit's). Buildings tagged NightSwap (CityMerge/builds/2026-12-18-neon-night.luau: windows and patterns that glow,
--     neon walls that go matte, ledges that light up) take their Night* attributes at dusk, building by building over
--     an hour (NightOrder), and their Day* ones at dawn. The road light planes come on with the lamps (tag StreetLamp);
--     lamp heads take their LitColor while lit.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DayCycle = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("DayCycle"))

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local grade = Lighting:FindFirstChild("CinematicGrade") :: ColorCorrectionEffect?
local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
local sunRays = Lighting:FindFirstChildOfClass("SunRaysEffect")
local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")

Lighting.GeographicLatitude = 0

-- Keyframes ---------------------------------------------------------------------------------------------------------
type Look = {
	Brightness: number, Exposure: number, Outdoor: Color3, Ambient: Color3, ShiftTop: Color3, ShiftBottom: Color3,
	Diffuse: number, Specular: number, Density: number, Haze: number, Glare: number, AtmColor: Color3, Decay: Color3,
	Tint: Color3, Saturation: number, Contrast: number, Bloom: number, BloomSize: number, BloomThreshold: number, Rays: number,
	Cover: number, CloudColor: Color3,
}
local rgb = Color3.fromRGB

-- the golden hour is Edit's look, read once
local GOLDEN: Look = {
	Brightness = Lighting.Brightness, Exposure = Lighting.ExposureCompensation, Outdoor = Lighting.OutdoorAmbient,
	Ambient = Lighting.Ambient, ShiftTop = Lighting.ColorShift_Top, ShiftBottom = Lighting.ColorShift_Bottom,
	Diffuse = Lighting.EnvironmentDiffuseScale, Specular = Lighting.EnvironmentSpecularScale,
	Density = if atmosphere then atmosphere.Density else 0.27, Haze = if atmosphere then atmosphere.Haze else 1,
	Glare = if atmosphere then atmosphere.Glare else 0.4, AtmColor = if atmosphere then atmosphere.Color else rgb(214, 178, 140),
	Decay = if atmosphere then atmosphere.Decay else rgb(120, 96, 120), Tint = if grade then grade.TintColor else rgb(255, 242, 226),
	Saturation = if grade then grade.Saturation else 0.04, Contrast = if grade then grade.Contrast else 0.22,
	Bloom = if bloom then bloom.Intensity else 0.55, BloomSize = if bloom then bloom.Size else 30,
	BloomThreshold = if bloom then bloom.Threshold else 1.15, Rays = if sunRays then sunRays.Intensity else 0.14,
	Cover = if clouds then clouds.Cover else 0.42, CloudColor = if clouds then clouds.Color else rgb(255, 255, 255),
}
local NOON: Look = {
	Brightness = 3, Exposure = 0, Outdoor = rgb(133, 135, 143), Ambient = rgb(51, 51, 56), ShiftTop = rgb(255, 247, 235),
	ShiftBottom = rgb(41, 48, 59), Diffuse = 1, Specular = 1, Density = 0.24, Haze = 0.4, Glare = 0.1,
	AtmColor = rgb(199, 212, 230), Decay = rgb(128, 148, 179), Tint = rgb(255, 252, 247), Saturation = 0.06, Contrast = 0.16,
	Bloom = 0.45, BloomSize = GOLDEN.BloomSize, BloomThreshold = GOLDEN.BloomThreshold, Rays = 0.06, Cover = 0.45,
	CloudColor = rgb(255, 255, 255),
}
local function mix(a: Look, b: Look, t: number): Look
	local out = {}
	for k, va in a :: any do
		local vb = (b :: any)[k]
		out[k] = if typeof(va) == "Color3" then (va :: Color3):Lerp(vb, t) else va + (vb - va) * t
	end
	return out :: any
end
local MORNING = mix(GOLDEN, NOON, 0.5)
-- (2026-12-18 neon night: the twilight leans violet-pink, the bridge from the golden hour to the purple night)
local BLUE: Look = {
	Brightness = 1.5, Exposure = 0.15, Outdoor = rgb(108, 96, 132), Ambient = rgb(56, 50, 74), ShiftTop = rgb(235, 150, 170),
	ShiftBottom = rgb(36, 30, 70), Diffuse = 0.7, Specular = 0.9, Density = 0.26, Haze = 2, Glare = 0.15,
	AtmColor = rgb(196, 110, 160), Decay = rgb(60, 44, 120), Tint = rgb(250, 238, 252), Saturation = 0.06, Contrast = 0.2,
	Bloom = 0.75, BloomSize = 27, BloomThreshold = 1.05, Rays = 0.05, Cover = 0.5, CloudColor = rgb(200, 140, 190),
}
-- (night was first 0.8 bright, outdoor 61,66,92: characters and trees went black, 2026-12-11 Play check; from 2026-12-18
-- the neon night: moonlit lilac ambient, an indigo sky turning violet and magenta at the skyline, purple clouds, little
-- sky fill (Diffuse) so the city is not all purple, full sky reflections, a slightly vivid grade, a tighter and lower
-- bloom so neon, windows and lamps glow without washing out)
local NIGHT: Look = {
	Brightness = 1.25, Exposure = 0.4, Outdoor = rgb(112, 102, 142), Ambient = rgb(70, 62, 92), ShiftTop = rgb(150, 160, 225),
	ShiftBottom = rgb(34, 26, 62), Diffuse = 0.45, Specular = 1, Density = 0.2, Haze = 2.2, Glare = 0,
	AtmColor = rgb(150, 72, 168), Decay = rgb(22, 16, 62), Tint = rgb(255, 242, 252), Saturation = 0.12, Contrast = 0.22,
	Bloom = 0.9, BloomSize = 24, BloomThreshold = 0.95, Rays = 0, Cover = 0.6, CloudColor = rgb(132, 86, 200),
}
-- (2026-12-24, developer: "clean ... easily readable") the comic menus' own light (UI.StreetSet), the same at any hour and
-- in any weather: a bright neutral room, white paper, soft contrast; each stage's lamps do the rest
local STUDIO: Look = table.clone(NOON :: any) :: any
STUDIO.Brightness, STUDIO.Exposure, STUDIO.Outdoor, STUDIO.Ambient = 1, 0.3, rgb(165, 162, 172), rgb(165, 162, 172)
STUDIO.Tint, STUDIO.Saturation, STUDIO.Contrast = rgb(255, 255, 255), 0.04, 0.06
STUDIO.Bloom, STUDIO.Diffuse, STUDIO.Specular = 0.25, 0, 0.3
-- { clock, look }, in order round the day
local KEYS: { { any } } = {
	{ 0, NIGHT }, { 4.8, NIGHT }, { 5.6, BLUE }, { 6.6, GOLDEN }, { 8.5, MORNING }, { 12, NOON }, { 15.5, MORNING },
	{ 17.4, GOLDEN }, { 18.3, BLUE }, { 19.2, NIGHT }, { 24, NIGHT },
}
local function lookAt(clock: number): Look
	for i = 1, #KEYS - 1 do
		local a, b = KEYS[i], KEYS[i + 1]
		if clock >= a[1] and clock <= b[1] then
			local t = (clock - a[1]) / (b[1] - a[1])
			t = t * t * (3 - 2 * t) -- ease the change between keyframes
			return mix(a[2], b[2], t)
		end
	end
	return NIGHT
end

-- rain laid over the hour's look (rain 0 to 1)
local function rained(l: Look, rain: number): Look
	if rain <= 0 then
		return l
	end
	local light = math.clamp(l.Brightness / 3.4, 0.25, 1)
	local grey = rgb(153, 158, 168):Lerp(rgb(0, 0, 0), 1 - light)
	local wet: Look = table.clone(l :: any) :: any
	wet.Brightness = l.Brightness * 0.55
	wet.Exposure = l.Exposure - 0.15
	wet.Density = l.Density + 0.15
	wet.Haze = l.Haze + 1.3
	wet.Glare = 0
	wet.AtmColor = grey
	wet.Decay = grey:Lerp(rgb(0, 0, 0), 0.3)
	wet.Tint = rgb(230, 240, 255)
	wet.Saturation = l.Saturation - 0.2
	wet.Bloom = l.Bloom * 0.65
	wet.Rays = 0
	wet.Cover = 0.88
	wet.CloudColor = rgb(140, 145, 158):Lerp(rgb(0, 0, 0), 1 - light)
	return mix(l, wet, rain)
end

local function apply(l: Look, clock: number)
	Lighting.ClockTime = clock
	Lighting.Brightness = l.Brightness
	Lighting.ExposureCompensation = l.Exposure
	Lighting.OutdoorAmbient = l.Outdoor
	Lighting.Ambient = l.Ambient
	Lighting.ColorShift_Top = l.ShiftTop
	Lighting.ColorShift_Bottom = l.ShiftBottom
	Lighting.EnvironmentDiffuseScale = l.Diffuse
	Lighting.EnvironmentSpecularScale = l.Specular
	if atmosphere then
		atmosphere.Density = l.Density
		atmosphere.Haze = l.Haze
		atmosphere.Glare = l.Glare
		atmosphere.Color = l.AtmColor
		atmosphere.Decay = l.Decay
	end
	if grade then
		grade.TintColor = l.Tint
		grade.Saturation = l.Saturation
		grade.Contrast = l.Contrast
	end
	if bloom then
		bloom.Intensity = l.Bloom
		bloom.Size = math.round(l.BloomSize)
		bloom.Threshold = l.BloomThreshold
	end
	if sunRays then
		sunRays.Intensity = l.Rays
	end
	if clouds then
		clouds.Cover = l.Cover
		clouds.Color = l.CloudColor
	end
end

-- Street lamps ------------------------------------------------------------------------------------------------------
local lampsLit: boolean? = nil
local function setLamp(inst: Instance, on: boolean)
	if inst:IsA("Light") then
		inst.Enabled = on
	elseif inst:IsA("BasePart") then
		inst.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local color = inst:GetAttribute(if on then "LitColor" else "DayColor")
		if typeof(color) == "Color3" then
			inst.Color = color -- (a warm head while lit, its own colour by day: 2026-12-18)
		end
	end
end
local function setLamps(on: boolean)
	lampsLit = on
	for _, tag in { "StreetLamp", "StreetLampGlow" } do
		for _, inst in CollectionService:GetTagged(tag) do
			setLamp(inst, on)
		end
	end
end
for _, tag in { "StreetLamp", "StreetLampGlow" } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst)
		if lampsLit ~= nil then
			setLamp(inst, lampsLit) -- (a lamp streaming in takes the hour's state)
		end
	end)
end

-- The neon night on the buildings (tag NightSwap) -------------------------------------------------------------------
-- Each tagged part or Texture carries its night and day values; NightOrder (0 to 1) puts its building in one of
-- SWAP_GROUPS groups that light up one after another from SWAP_ON and go dark one after another from SWAP_OFF, so the
-- city switches on like people coming home. Only a group whose state changes is walked (a few hundred instances, twice a
-- day); an instance streaming in takes its group's state.
local SWAP_TAG = "NightSwap"
local SWAP_GROUPS = 8
local SWAP_ON, SWAP_ON_SPAN = 18.1, 1.2 -- groups light from 18:06 to 19:18 ...
local SWAP_OFF, SWAP_OFF_SPAN = 4.9, 0.8 -- ... and go dark from 04:54 to 05:42
local swapGroups: { { [Instance]: boolean } } = {}
local swapNight: { [number]: boolean } = {}
for g = 1, SWAP_GROUPS do
	swapGroups[g] = {}
end
local function groupOf(inst: Instance): number
	local order = inst:GetAttribute("NightOrder")
	return math.clamp(math.floor((if typeof(order) == "number" then order else 0) * SWAP_GROUPS), 0, SWAP_GROUPS - 1) + 1
end
local function groupWantsNight(g: number, clock: number): boolean
	local step = (g - 1) / (SWAP_GROUPS - 1)
	return clock >= SWAP_ON + step * SWAP_ON_SPAN or clock < SWAP_OFF + step * SWAP_OFF_SPAN
end
local function setSwap(inst: Instance, night: boolean)
	local side = if night then "Night" else "Day"
	local color = inst:GetAttribute(side .. "Color")
	if inst:IsA("Texture") then
		local t = inst:GetAttribute(side .. "Transparency")
		if typeof(color) == "Color3" then
			inst.Color3 = color
		end
		if typeof(t) == "number" then
			inst.Transparency = t
		end
	elseif inst:IsA("BasePart") then
		local mat = inst:GetAttribute(side .. "Material")
		if typeof(mat) == "string" then
			inst.Material = (Enum.Material :: any)[mat]
		end
		if typeof(color) == "Color3" then
			inst.Color = color
		end
	end
end
local function addSwap(inst: Instance)
	local g = groupOf(inst)
	swapGroups[g][inst] = true
	if swapNight[g] ~= nil then
		setSwap(inst, swapNight[g] :: boolean)
	end
end
for _, inst in CollectionService:GetTagged(SWAP_TAG) do
	addSwap(inst)
end
CollectionService:GetInstanceAddedSignal(SWAP_TAG):Connect(addSwap)
CollectionService:GetInstanceRemovedSignal(SWAP_TAG):Connect(function(inst)
	for _, group in swapGroups do
		group[inst] = nil
	end
end)
local function updateSwaps(clock: number)
	for g = 1, SWAP_GROUPS do
		local night = groupWantsNight(g, clock)
		if swapNight[g] ~= night then
			swapNight[g] = night
			for inst in swapGroups[g] do
				setSwap(inst, night)
			end
		end
	end
end

-- The clock in the top bar ------------------------------------------------------------------------------------------
local player = Players.LocalPlayer
local timeLabel: TextLabel?, sunIcon: ImageLabel?, moonIcon: ImageLabel? = nil, nil, nil
-- (2026-12-24: beside the loop and without a time limit: a join slower than 30 s left the clock standing for good)
task.spawn(function()
	local pill = player:WaitForChild("PlayerGui"):WaitForChild("DayClock"):WaitForChild("Pill")
	sunIcon, moonIcon = pill:WaitForChild("Sun") :: ImageLabel, pill:WaitForChild("Moon") :: ImageLabel
	timeLabel = pill:WaitForChild("Time") :: TextLabel
end)
local shownText = ""

-- Loop --------------------------------------------------------------------------------------------------------------
local rain = 0
-- (2026-12-17 night optimisation: the light is set 10 times a second, not every frame; a 24-minute day moves the sun
-- 0.025 degrees in that time, and the twenty Lighting writes a frame were the client's third largest cost)
local APPLY_EVERY = 0.1
local since = APPLY_EVERY
RunService.RenderStepped:Connect(function(frameDt)
	since += frameDt
	if since < APPLY_EVERY then
		return
	end
	local dt = since
	since = 0
	local clock = DayCycle.clockAt(Workspace:GetServerTimeNow(), Workspace:GetAttribute("DayOffset") or 0)
	local wantRain = if Workspace:GetAttribute("Weather") == "Rain" then 1 else 0
	rain += math.clamp(wantRain - rain, -dt / 6, dt / 6)
	apply(if (Lighting:GetAttribute("Streets") or 0) > 0 then STUDIO else rained(lookAt(clock), rain), clock)
	local on = DayCycle.lampsOn(clock)
	if on ~= lampsLit then
		setLamps(on)
	end
	updateSwaps(clock)
	if timeLabel then
		local text = DayCycle.format(clock)
		if text ~= shownText then
			shownText = text
			timeLabel.Text = text
			local night = clock >= 18 or clock < 6
			if sunIcon then
				sunIcon.Visible = not night
			end
			if moonIcon then
				moonIcon.Visible = night
			end
		end
	end
end)

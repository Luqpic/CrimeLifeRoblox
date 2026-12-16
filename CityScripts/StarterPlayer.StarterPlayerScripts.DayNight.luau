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
	Tint: Color3, Saturation: number, Contrast: number, Bloom: number, Rays: number, Cover: number, CloudColor: Color3,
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
	Bloom = if bloom then bloom.Intensity else 0.55, Rays = if sunRays then sunRays.Intensity else 0.14,
	Cover = if clouds then clouds.Cover else 0.42, CloudColor = if clouds then clouds.Color else rgb(255, 255, 255),
}
local NOON: Look = {
	Brightness = 3, Exposure = 0, Outdoor = rgb(133, 135, 143), Ambient = rgb(51, 51, 56), ShiftTop = rgb(255, 247, 235),
	ShiftBottom = rgb(41, 48, 59), Diffuse = 1, Specular = 1, Density = 0.24, Haze = 0.4, Glare = 0.1,
	AtmColor = rgb(199, 212, 230), Decay = rgb(128, 148, 179), Tint = rgb(255, 252, 247), Saturation = 0.06, Contrast = 0.16,
	Bloom = 0.45, Rays = 0.06, Cover = 0.45, CloudColor = rgb(255, 255, 255),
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
local BLUE: Look = {
	Brightness = 1.5, Exposure = 0.15, Outdoor = rgb(100, 94, 125), Ambient = rgb(52, 49, 70), ShiftTop = rgb(217, 140, 140),
	ShiftBottom = rgb(31, 36, 64), Diffuse = 0.8, Specular = 0.8, Density = 0.3, Haze = 1.6, Glare = 0.15,
	AtmColor = rgb(115, 102, 140), Decay = rgb(64, 56, 102), Tint = rgb(242, 235, 255), Saturation = -0.02, Contrast = 0.2,
	Bloom = 0.65, Rays = 0.05, Cover = 0.45, CloudColor = rgb(179, 153, 179),
}
-- (night was first 0.8 bright, outdoor 61,66,92: characters and trees went black, 2026-12-11 Play check)
local NIGHT: Look = {
	Brightness = 1.4, Exposure = 0.35, Outdoor = rgb(100, 108, 140), Ambient = rgb(58, 60, 80), ShiftTop = rgb(140, 158, 217),
	ShiftBottom = rgb(20, 26, 46), Diffuse = 0.6, Specular = 0.7, Density = 0.32, Haze = 1.2, Glare = 0,
	AtmColor = rgb(51, 61, 87), Decay = rgb(26, 31, 56), Tint = rgb(217, 230, 255), Saturation = -0.12, Contrast = 0.18,
	Bloom = 0.85, Rays = 0, Cover = 0.4, CloudColor = rgb(64, 69, 89),
}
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

-- The clock in the top bar ------------------------------------------------------------------------------------------
local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("DayClock", 30) :: ScreenGui?
local pill = gui and gui:FindFirstChild("Pill") :: Frame?
local timeLabel = pill and pill:FindFirstChild("Time") :: TextLabel?
local sunIcon = pill and pill:FindFirstChild("Sun") :: ImageLabel?
local moonIcon = pill and pill:FindFirstChild("Moon") :: ImageLabel?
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
	apply(rained(lookAt(clock), rain), clock)
	local on = DayCycle.lampsOn(clock)
	if on ~= lampsLit then
		setLamps(on)
	end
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

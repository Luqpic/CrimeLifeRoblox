-- Map atmosphere, part 5: day and night (2026-12-11; the developer: "add a day and night cycle with a GUI of it at the
-- same row as the roblox menu"; picks "Living sky", "24 min, short night"). Run in Edit after the props-templates
-- build; re-runnable. StarterPlayerScripts.DayNight runs the cycle; this puts in place what it uses.
--   * Sky: Roblox's own living sky (a default Sky: sun, moon, 3,000 stars, coloured by the Atmosphere as the sun moves)
--     instead of the painted Honey Sun Sky, which waits in ServerStorage.LightingSpares (move it back to undo).
--   * Street lamps: every light in a lamp model of the city (Map.City.Lights, and lamp props named Light, Lights,
--     OutsideLights under Map.Props) is tagged StreetLamp, its glowing Neon head StreetLampGlow.
--   * StarterGui.DayClock: the clock in the Roblox top bar row (ScreenInsets TopbarSafeInsets, after Roblox's own
--     buttons), a dark pill like theirs with the sun or the moon (Creator Store 5012125463, 5012126128, WOOFER137) and
--     the time.
--   * ReplicatedStorage.CityLifeAssets: the Creator Store pigeons (from ServerStorage.AtmosphereProps) for CityLife.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterGui = game:GetService("StarterGui")

local SUN_IMAGE = "rbxthumb://type=Asset&id=5012125463&w=150&h=150" -- decal 5012125463 (WOOFER137); its Texture reads back as the decal id, which an ImageLabel cannot load, so the asset thumbnail
local MOON_IMAGE = "rbxthumb://type=Asset&id=5012126128&w=150&h=150" -- decal 5012126128 (WOOFER137)

-- Sky ---------------------------------------------------------------------------------------------------------------
local spares = ServerStorage:FindFirstChild("LightingSpares") or Instance.new("Folder")
spares.Name = "LightingSpares"
spares.Parent = ServerStorage
for _, sky in Lighting:GetChildren() do
	if sky:IsA("Sky") and sky.Name ~= "LivingSky" then
		sky.Parent = spares
	end
end
local sky = Lighting:FindFirstChild("LivingSky") or Instance.new("Sky")
sky.Name = "LivingSky"
sky.CelestialBodiesShown = true
sky.StarCount = 3000
sky.SunAngularSize = 11
sky.MoonAngularSize = 9
sky.Parent = Lighting

-- Street lamps ------------------------------------------------------------------------------------------------------
local lamps, glows = 0, 0
local function tagLamp(model: Instance)
	for _, d in model:GetDescendants() do
		if d:IsA("Light") and not CollectionService:HasTag(d, "StreetLamp") then
			CollectionService:AddTag(d, "StreetLamp")
			lamps += 1
		elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon and not CollectionService:HasTag(d, "StreetLampGlow") then
			CollectionService:AddTag(d, "StreetLampGlow")
			glows += 1
		end
	end
end
tagLamp(workspace.Map.City.Lights)
for _, m in workspace.Map.Props:GetChildren() do
	if m.Name == "Light" or m.Name == "Lights" or m.Name == "OutsideLights" then
		tagLamp(m)
	end
end

-- The clock ---------------------------------------------------------------------------------------------------------
local old = StarterGui:FindFirstChild("DayClock")
if old then
	old:Destroy()
end
local gui = Instance.new("ScreenGui")
gui.Name = "DayClock"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
gui.DisplayOrder = 2

local pill = Instance.new("Frame")
pill.Name = "Pill"
pill.AnchorPoint = Vector2.new(0, 0.5)
pill.Position = UDim2.new(0, 0, 0.5, 0)
pill.Size = UDim2.fromOffset(0, 44)
pill.AutomaticSize = Enum.AutomaticSize.X
pill.BackgroundColor3 = Color3.new(0, 0, 0)
pill.BackgroundTransparency = 0.3
pill.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = pill
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 10)
pad.PaddingRight = UDim.new(0, 14)
pad.Parent = pill
local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Horizontal
list.VerticalAlignment = Enum.VerticalAlignment.Center
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 6)
list.Parent = pill
for _, spec in { { "Sun", SUN_IMAGE, true }, { "Moon", MOON_IMAGE, false } } do
	local icon = Instance.new("ImageLabel")
	icon.Name = spec[1]
	icon.Image = spec[2]
	icon.Visible = spec[3]
	icon.Size = UDim2.fromOffset(26, 26)
	icon.BackgroundTransparency = 1
	icon.LayoutOrder = 1
	icon.Parent = pill
end
local label = Instance.new("TextLabel")
label.Name = "Time"
label.Text = "7:30 AM"
label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
label.TextSize = 18
label.TextColor3 = Color3.new(1, 1, 1)
label.BackgroundTransparency = 1
label.Size = UDim2.fromOffset(0, 26)
label.AutomaticSize = Enum.AutomaticSize.X
label.LayoutOrder = 2
label.Parent = pill
gui.Parent = StarterGui

-- Pigeons for CityLife ----------------------------------------------------------------------------------------------
local assets = ReplicatedStorage:FindFirstChild("CityLifeAssets") or Instance.new("Folder")
assets.Name = "CityLifeAssets"
assets:ClearAllChildren()
for _, name in { "PigeonStand", "PigeonFly" } do
	ServerStorage.AtmosphereProps[name]:Clone().Parent = assets
end
assets.Parent = ReplicatedStorage

return string.format("sky %s; lamps tagged %d, glows %d; clock gui in StarterGui; pigeons %d", sky.Name, lamps, glows, #assets:GetChildren())

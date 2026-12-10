-- Map atmosphere, part 1: light and real materials (2026-12-11, the YorusDevs realism video; picker "Real walls, keep
-- the colours"). Run in Edit; re-runnable (it replaces its own variants and re-points the same parts).
--   * Lighting: environment light 1 / 1 (the video's step 5: every surface reflects the sky), shade fill retuned.
--   * MaterialService: CC0 scans from AmbientCG (Art/Materials/build_materials.py, uploaded by upload_materials.py) as
--     MaterialVariants: CL_Asphalt (roads), CL_AsphaltWet (the rain switch swaps roads to it on clients),
--     CL_Pavement (footpaths), CL_Concrete (the highways), CL_Plaster / CL_PlasterP (city building walls: a bright,
--     neutral map that the part's own Color tints, so every building keeps its colour and its pattern Textures).
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")

local IDS = {
	CL_Asphalt = { 94878463758441, 105923737419234, 108623603012443 },
	CL_AsphaltWet = { 89035958029012, 84504677479048, 84212144368619 },
	CL_Pavement = { 78371742341707, 133010985254995, 105392379485558 },
	CL_Concrete = { 78709444549424, 81672169127538, 128247667564757 },
	CL_Plaster = { 94822957656704, 108105699792288, 112716192732912 },
}
-- name = { maps, base material, studs per tile, pattern }
local VARIANTS = {
	CL_Asphalt = { "CL_Asphalt", Enum.Material.Asphalt, 14, Enum.MaterialPattern.Organic },
	CL_AsphaltWet = { "CL_AsphaltWet", Enum.Material.Asphalt, 14, Enum.MaterialPattern.Organic },
	CL_Pavement = { "CL_Pavement", Enum.Material.Concrete, 9, Enum.MaterialPattern.Regular },
	CL_Concrete = { "CL_Concrete", Enum.Material.Concrete, 16, Enum.MaterialPattern.Organic },
	CL_Plaster = { "CL_Plaster", Enum.Material.SmoothPlastic, 14, Enum.MaterialPattern.Organic },
	CL_PlasterP = { "CL_Plaster", Enum.Material.Plastic, 14, Enum.MaterialPattern.Organic },
}

-- Light ------------------------------------------------------------------------------------------------------------
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 1

-- Variants ---------------------------------------------------------------------------------------------------------
local folder = MaterialService:FindFirstChild("CrimeLifeAtmosphere") or Instance.new("Folder")
folder.Name = "CrimeLifeAtmosphere"
folder:ClearAllChildren()
for name, spec in VARIANTS do
	local maps = IDS[spec[1]]
	local v = Instance.new("MaterialVariant")
	v.Name = name
	v.BaseMaterial = spec[2]
	v.ColorMap = "rbxassetid://" .. maps[1]
	v.NormalMap = "rbxassetid://" .. maps[2]
	v.RoughnessMap = "rbxassetid://" .. maps[3]
	v.StudsPerTile = spec[3]
	v.MaterialPattern = spec[4]
	v.Parent = folder
end
folder.Parent = MaterialService

-- Parts ------------------------------------------------------------------------------------------------------------
local Map = workspace.Map
local counts = {}
local function set(part: BasePart, variant: string)
	if part.MaterialVariant ~= variant then
		part.MaterialVariant = variant
	end
	counts[variant] = (counts[variant] or 0) + 1
end

for _, d in Map:GetDescendants() do
	if d:IsA("BasePart") and d.Material == Enum.Material.Asphalt then
		set(d, "CL_Asphalt")
	end
end
for _, d in Map.City.FootPaths:GetDescendants() do
	if d:IsA("BasePart") and d.Material == Enum.Material.Concrete then
		set(d, "CL_Pavement")
	end
end
for _, d in Map.Roads:GetDescendants() do
	if d:IsA("BasePart") and d.Material == Enum.Material.Concrete then
		set(d, "CL_Concrete")
	end
end
-- Roads were "Black" (27, 42, 53), which multiplied the asphalt scan to near black: an asphalt grey instead.
local ASPHALT = Color3.fromRGB(140, 140, 142) -- (albedo ~0.25 with the scan, as real asphalt)
for _, d in Map:GetDescendants() do
	if d:IsA("BasePart") and d.Material == Enum.Material.Asphalt and d.Color ~= ASPHALT then
		d:SetAttribute("WasColor", d.Color)
		d.Color = ASPHALT
	end
end
-- (Tried and undone the same night: the 326 Neon facades as lit plaster. In the shade yellow read olive and magenta
-- dark purple, against the picker "keep the colours". They stay Neon; offered to the developer as a choice.)
-- Walls: the city's ordinary buildings (not the robbery places, whose rooms are designed); opaque, not trim-sized.
for i, d in Map.City.Buildings:GetDescendants() do
	if d:IsA("BasePart") and d.Transparency < 0.5 and math.max(d.Size.X, d.Size.Y, d.Size.Z) >= 4 then
		if d.Material == Enum.Material.SmoothPlastic then
			set(d, "CL_Plaster")
		elseif d.Material == Enum.Material.Plastic then
			set(d, "CL_PlasterP")
		end
	end
	if i % 3000 == 0 then
		task.wait()
	end
end

-- Billboards (the video's step 23, "glowing signs + lights"): the 12 screens of Map.City.Advertisement glow a little
-- (LightInfluence 0.45, about the video's 55 %) and each lights the street in front of it (one SurfaceLight, no shadow).
for _, sg in Map.City.Advertisement:GetDescendants() do
	if sg:IsA("SurfaceGui") then
		sg.LightInfluence = 0.45
		local board = (sg.Adornee or sg.Parent) :: BasePart
		local name = "ScreenLight_" .. sg.Face.Name
		local light = board:FindFirstChild(name) or Instance.new("SurfaceLight")
		light.Name = name
		light.Face = sg.Face
		light.Brightness = 0.8
		light.Range = 18
		light.Angle = 80
		light.Shadows = false
		light.Color = Color3.fromRGB(255, 244, 228)
		light.Parent = board
		counts.ScreenLight = (counts.ScreenLight or 0) + 1
	end
end

local s = {}
for k, v in counts do
	table.insert(s, k .. " " .. v)
end
table.sort(s)
return table.concat(s, ", ")

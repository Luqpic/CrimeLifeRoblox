--!strict
-- The CrimeLife loading screen. A comic page since 2026-12-23 ("Getaway Comic"): the painted night street, the paper
-- border, the CRIMELIFE logo on a burst (LOGO_IMAGE; the words in Luckiest Guy without it), the mascot's spot
-- (MASCOT_IMAGE, the waving raccoon), an ink-framed gold progress bar and a rotating tip. It holds until the game has loaded, every asset in reach is fetched (UI 2.2) and the
-- HUD is in, then lifts in 0.4 s.
-- ReplicatedFirst runs before anything else replicates: nothing here may require game modules or kit art that has not
-- arrived, so the look is built from plain instances and the kit's uploaded ids are preloaded with it.

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local LOGO_IMAGE = "rbxassetid://103108632680234" -- the Flow CRIMELIFE logo (rbxassetid://...) when the developer sends it
local MASCOT_IMAGE = "rbxassetid://100391741900771" -- the Flow raccoon, waving
local BAR_TRACK = "rbxassetid://83999184244841" -- UI 2.0 kit BarTrack (Art/GUIKit, tools/guikit/out2/roblox_ids.json)
local BAR_FILL = "rbxassetid://106793895560965" -- FillGold
local HUD_CARD = "rbxassetid://113279848202164" -- HudCard
local STREET_A = "rbxassetid://108548909234926" -- kit StreetA / StreetB, PageFrame, ButtonGold (UI 3.0)
local STREET_B = "rbxassetid://108262221203667"
local PAGE_FRAME = "rbxassetid://96629033499522"
local BUTTON_GOLD = "rbxassetid://104927380026367"
local FONT_DISPLAY = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
local FONT_BODY = Font.new("rbxasset://fonts/families/FredokaOne.json")
local INK = Color3.fromRGB(11, 10, 23)
local YELLOW = Color3.fromRGB(255, 210, 46)

local TIPS = {
	"Bank your cash before the cops catch you.",
	"Hire a crew: they fight, carry and drive for you.",
	"Red on the map is gang turf. Take it with your crew.",
	"Lose the cops by breaking line of sight, then hide.",
	"Open crates for rarer guns and skins.",
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 1000
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local sky = Instance.new("Frame")
sky.Name = "Sky"
sky.Size = UDim2.fromScale(1, 1)
sky.BackgroundColor3 = INK
sky.ClipsDescendants = true
sky.Active = true -- (a tap on the loading screen went through it, onto the buttons already loaded behind, 2026-12-24)
sky.Parent = gui

local function picture(parent: Instance, name: string, id: string, z: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Image = id
	image.ZIndex = z
	image.Parent = parent
	return image
end

local street = Instance.new("Frame")
street.Name = "Street"
street.BackgroundTransparency = 1
street.AnchorPoint = Vector2.new(0.5, 0.5)
street.Position = UDim2.fromScale(0.5, 0.5)
street.Parent = sky
for i, id in { STREET_A, STREET_B } do -- (two halves: one picture this wide is shrunk on upload)
	local half = picture(street, "Half" .. i, id, 0)
	half.Position = UDim2.fromScale((i - 1) / 2, 0)
	half.Size = UDim2.fromScale(0.5, 1)
end
local edges = picture(sky, "PageFrame", PAGE_FRAME, 3)
edges.ScaleType = Enum.ScaleType.Slice
edges.SliceCenter = Rect.new(400, 400, 560, 562)
-- the street covers the screen whatever its shape; the border keeps the kit's weight (TiltStage.unit / 4)
local function cover()
	local size = gui.AbsoluteSize
	local width = math.max(size.X, size.Y * 16 / 9)
	street.Size = UDim2.fromOffset(width, width * 9 / 16)
	edges.SliceScale = math.max(math.min(size.X / 1180, size.Y / 600) / 4, 0.05)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(cover)

local column = Instance.new("Frame")
column.Name = "Column"
column.BackgroundTransparency = 1
column.AnchorPoint = Vector2.new(0.5, 0.5)
column.Position = UDim2.fromScale(0.5, 0.47)
column.Size = UDim2.fromScale(0.7, 0.86)
column.ZIndex = 2
column.Parent = sky
local list = Instance.new("UIListLayout")
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.VerticalAlignment = Enum.VerticalAlignment.Center
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0.018, 0)
list.Parent = column

local mascot = Instance.new("ImageLabel")
mascot.Name = "Mascot"
mascot.BackgroundTransparency = 1
mascot.Size = UDim2.fromScale(0.26, 0.26)
mascot.ScaleType = Enum.ScaleType.Fit
mascot.Image = MASCOT_IMAGE
mascot.Visible = MASCOT_IMAGE ~= ""
mascot.LayoutOrder = 1
mascot.Parent = column
local mascotRatio = Instance.new("UIAspectRatioConstraint")
mascotRatio.AspectRatio = 1.2
mascotRatio.Parent = mascot

local logo: GuiObject
if LOGO_IMAGE ~= "" then
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Image = LOGO_IMAGE
	img.ScaleType = Enum.ScaleType.Fit
	img.Size = UDim2.fromScale(0.9, 0.2)
	logo = img
else
	local word = Instance.new("TextLabel")
	word.BackgroundTransparency = 1
	word.Text = "CRIMELIFE"
	word.FontFace = FONT_DISPLAY
	word.TextColor3 = YELLOW
	word.TextScaled = true
	word.Size = UDim2.fromScale(0.9, 0.2)
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = 6
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = word
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 120
	cap.Parent = word
	logo = word
end
logo.Name = "Logo"
local title = Instance.new("Frame")
title.Name = "Title"
title.BackgroundTransparency = 1
title.Size = UDim2.fromScale(0.9, 0.26)
title.LayoutOrder = 2
title.Parent = column
logo.AnchorPoint = Vector2.new(0.5, 0.5)
logo.Position = UDim2.fromScale(0.5, 0.5)
logo.Size = UDim2.fromScale(0.8, 1)
logo.ZIndex = 2
logo.Parent = title

local barBox = Instance.new("Frame")
barBox.Name = "Bar"
barBox.BackgroundTransparency = 1
barBox.Size = UDim2.new(0.6, 0, 0, 30)
barBox.LayoutOrder = 3
barBox.Parent = column
local barMax = Instance.new("UISizeConstraint")
barMax.MaxSize = Vector2.new(520, 30)
barMax.Parent = barBox
local track = Instance.new("ImageLabel")
track.Name = "Track"
track.BackgroundTransparency = 1
track.Image = BAR_TRACK
track.ScaleType = Enum.ScaleType.Slice
track.SliceCenter = Rect.new(56, 44, 712, 48)
track.SliceScale = 0.3
track.Size = UDim2.fromScale(1, 1)
track.Parent = barBox
local fill = Instance.new("ImageLabel")
fill.Name = "Fill"
fill.BackgroundTransparency = 1
fill.Image = BAR_FILL
fill.ScaleType = Enum.ScaleType.Slice
fill.SliceCenter = Rect.new(48, 36, 704, 40)
fill.SliceScale = 0.3
fill.Position = UDim2.new(0, 4, 0, 4)
fill.Size = UDim2.new(0.04, 0, 1, -8)
fill.Parent = barBox

local status = Instance.new("TextLabel")
status.Name = "Status"
status.BackgroundTransparency = 1
status.FontFace = FONT_BODY
status.TextColor3 = Color3.new(1, 1, 1)
status.TextSize = 18
status.Text = "Loading the city"
status.Size = UDim2.new(0.6, 0, 0, 24)
status.LayoutOrder = 4
status.Parent = column
local statusStroke = Instance.new("UIStroke")
statusStroke.Color = INK
statusStroke.Thickness = 2
statusStroke.Parent = status

local tipCard = Instance.new("ImageLabel")
tipCard.Name = "Tip"
tipCard.BackgroundTransparency = 1
tipCard.Image = HUD_CARD
tipCard.ScaleType = Enum.ScaleType.Slice
tipCard.SliceCenter = Rect.new(96, 96, 272, 220)
tipCard.SliceScale = 0.25
tipCard.Size = UDim2.new(0.75, 0, 0, 50)
tipCard.LayoutOrder = 5
tipCard.Parent = column
local tipMax = Instance.new("UISizeConstraint")
tipMax.MaxSize = Vector2.new(640, 50)
tipMax.Parent = tipCard
local tipLabel = Instance.new("TextLabel")
tipLabel.BackgroundTransparency = 1
tipLabel.Size = UDim2.new(1, -32, 1, -8)
tipLabel.Position = UDim2.fromOffset(16, 2)
tipLabel.FontFace = FONT_BODY
tipLabel.TextColor3 = Color3.new(1, 1, 1)
tipLabel.TextScaled = true
tipLabel.Text = TIPS[math.random(#TIPS)]
tipLabel.Parent = tipCard
local tipCap = Instance.new("UITextSizeConstraint")
tipCap.MaxTextSize = 18
tipCap.MinTextSize = 12
tipCap.Parent = tipLabel

gui.Parent = playerGui
cover()
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- UI 2.2 (2026-12-20, developer: "For the loading scree, that shoudl act as a buffer time to load all teh assets in eth game
-- so tehre wouldn't be any asset where I aver to click to load first"; picker "Wait for all, SKIP after 15 s"): once the
-- game has loaded, every asset this client can reach is fetched before the screen lifts: each image, sound, animation,
-- mesh and texture under ReplicatedStorage, the GUIs, Lighting, the backpack and the streamed world round the spawn,
-- plus every kit piece, icon, house sound and clip id the scripts set later. The bar counts them for real. After
-- SKIP_AFTER s a SKIP button shows; skipping lifts the screen and the rest keeps loading behind.
local SKIP_AFTER = 15
local GIVE_UP = 120 -- a stuck fetch never holds the screen past this

local shown = 0.02
local function setProgress(target: number)
	if target <= shown then
		return
	end
	shown = target
	TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.new(target, -8 * target, 1, -8) }):Play()
end

task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, { sky, track, fill, tipCard })
end)

-- SKIP, under the tip card after SKIP_AFTER s
local skipped = false
local skip = Instance.new("TextButton")
skip.Name = "Skip"
skip.AutoButtonColor = false
skip.BackgroundTransparency = 1
skip.Size = UDim2.fromOffset(170, 56)
skip.Text = ""
skip.LayoutOrder = 6
skip.Visible = false
skip.Parent = column
do
	local face = picture(skip, "Face", BUTTON_GOLD, 1)
	face.ScaleType = Enum.ScaleType.Slice
	face.SliceCenter = Rect.new(120, 100, 520, 110)
	face.SliceScale = 0.25
	local word = Instance.new("TextLabel")
	word.Name = "Word"
	word.BackgroundTransparency = 1
	word.Size = UDim2.fromScale(1, 1)
	word.FontFace = FONT_DISPLAY
	word.Text = "SKIP"
	word.TextSize = 28
	word.TextColor3 = Color3.new(1, 1, 1)
	word.ZIndex = 2
	word.Parent = skip
	local ink = Instance.new("UIStroke")
	ink.Color = INK
	ink.Thickness = 3
	ink.Parent = word
	local grow = Instance.new("UIScale")
	grow.Parent = skip
	skip.MouseEnter:Connect(function()
		grow.Scale = 1.06
	end)
	skip.MouseLeave:Connect(function()
		grow.Scale = 1
	end)
	skip.MouseButton1Down:Connect(function()
		grow.Scale = 0.95
	end)
	skip.MouseButton1Up:Connect(function()
		grow.Scale = 1
	end)
end
skip.Activated:Connect(function()
	skipped = true
end)

local started = os.clock()
local tipAt = os.clock()
local function tick()
	if os.clock() - tipAt > 4 then
		tipAt = os.clock()
		tipLabel.Text = TIPS[math.random(#TIPS)]
	end
	if not skip.Visible and os.clock() - started >= SKIP_AFTER then
		skip.Visible = true
	end
end

-- 1. the game itself (the first tenth of the bar)
while not game:IsLoaded() and os.clock() - started < 40 and not skipped do
	setProgress(math.min(0.1, 0.02 + (os.clock() - started) / 40))
	tick()
	task.wait(0.1)
end

-- 2. every asset in reach
local CONTENT = {
	Decal = { "Texture" }, Texture = { "Texture" }, ImageLabel = { "Image" }, ImageButton = { "Image" },
	Sound = { "SoundId" }, Animation = { "AnimationId" }, MeshPart = { "MeshId", "TextureID" },
	SpecialMesh = { "MeshId", "TextureId" }, ParticleEmitter = { "Texture" }, Beam = { "Texture" }, Trail = { "Texture" },
	Shirt = { "ShirtTemplate" }, Pants = { "PantsTemplate" }, ShirtGraphic = { "Graphic" },
	Sky = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "SunTextureId", "MoonTextureId" },
}
-- a bare id string preloads as an image ("Asset type does not match" for the rest), so ids the scripts hold go in as
-- the instance that uses them: a Sound (SoundIds), an Animation (Clips), an image otherwise (the kit, the icons)
local wanted: { [string]: boolean } = {}
local list: { any } = {}
local holders = Instance.new("Folder") -- (never parented: PreloadAsync reads the ids off the instances)
local function want(id: any, as: string?)
	if type(id) == "string" and not wanted[id] and (string.sub(id, 1, 13) == "rbxassetid://" or string.sub(id, 1, 4) == "http") then
		wanted[id] = true
		if as == "Sound" then
			local sound = Instance.new("Sound")
			sound.SoundId = id
			sound.Parent = holders
			table.insert(list, sound)
		elseif as == "Animation" then
			local anim = Instance.new("Animation")
			anim.AnimationId = id
			anim.Parent = holders
			table.insert(list, anim)
		else
			table.insert(list, id)
		end
	end
end
local function wantTable(t: any, depth: number, as: string?)
	if type(t) ~= "table" or depth > 3 then
		return
	end
	for _, v in t do
		if type(v) == "table" then
			wantTable(v, depth + 1, as)
		else
			want(v, as)
		end
	end
end
local function gather(root: Instance)
	local all = root:GetDescendants()
	for i, d in all do
		local props = CONTENT[d.ClassName]
		if props then
			for _, prop in props do
				local ok, v = pcall(function()
					return (d :: any)[prop]
				end)
				if ok then
					-- (an instance's id goes in as the instance itself, so its type is right)
					if type(v) == "string" and not wanted[v] and string.sub(v, 1, 13) == "rbxassetid://" then
						wanted[v] = true
						table.insert(list, d)
					end
				end
			end
		end
		if i % 4000 == 0 then
			tick()
			task.wait()
		end
	end
end

if not skipped then
	status.Text = "Finding the city's assets"
	-- the world round the spawn streams in with the character
	local waitAt = os.clock()
	while not player.Character and os.clock() - waitAt < 10 and not skipped do
		tick()
		task.wait(0.1)
	end
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	for _, root in { ReplicatedStorage, playerGui, game:GetService("Lighting"), game:GetService("SoundService"),
		player:FindFirstChildOfClass("Backpack") or player, workspace } do
		gather(root :: Instance)
		setProgress(math.min(0.15, shown + 0.008))
	end
	-- ids the scripts set later (kit pieces, icons, house sounds, character clips)
	local UI = ReplicatedStorage:FindFirstChild("UI")
	local Combat = ReplicatedStorage:FindFirstChild("Combat")
	for _, pair in {
		{ UI and UI:FindFirstChild("Kit"), nil }, { UI and UI:FindFirstChild("Icons"), nil },
		{ UI and UI:FindFirstChild("SoundIds"), "Sound" }, { Combat and Combat:FindFirstChild("Clips"), "Animation" },
	} do
		local m = pair[1]
		if m and m:IsA("ModuleScript") then
			local ok, mod = pcall(require, m)
			if ok then
				wantTable(if pair[2] == "Animation" and type(mod) == "table" then mod.ids else mod, 0, pair[2])
			end
		end
	end
end

local total = #list
local done = 0
local finished: { [string]: boolean } = {}
local function counted(contentId: string)
	-- (fires once per id an instance holds, a mesh and its texture both: only the wanted ids count, once each)
	if wanted[contentId] and not finished[contentId] then
		finished[contentId] = true
		done += 1
	end
end
local function countText(): string
	local function commas(n: number): string
		return (string.gsub(string.reverse((string.gsub(string.reverse(tostring(n)), "(%d%d%d)", "%1,"))), "^,", ""))
	end
	return `Loading assets {commas(done)} / {commas(total)}`
end
-- four fetches at once over chunks of the list; the bar runs 0.15 to 0.95 with them
local CHUNK = 150
local chunks = math.ceil(total / CHUNK)
local nextChunk = 1
local running = 0
local function worker()
	running += 1
	while nextChunk <= chunks do
		local c = nextChunk
		nextChunk += 1
		local part = table.move(list, (c - 1) * CHUNK + 1, math.min(c * CHUNK, total), 1, {})
		pcall(ContentProvider.PreloadAsync, ContentProvider, part, counted)
	end
	running -= 1
end
if total > 0 then
	for _ = 1, 4 do
		task.spawn(worker)
	end
end
while running > 0 and not skipped and os.clock() - started < GIVE_UP do
	status.Text = countText()
	setProgress(0.15 + 0.8 * math.clamp(done / math.max(total, 1), 0, 1))
	tick()
	task.wait(0.1)
end

-- 3. the HUD in (the level bar is the last HUD piece built)
if not skipped then
	status.Text = "Getting your crew ready"
	local hudAt = os.clock()
	while os.clock() - hudAt < 15 and not skipped do
		local leveling = playerGui:FindFirstChild("LevelingGui")
		if leveling and leveling:FindFirstChild("LevelingBar") and player.Character then
			break
		end
		tick()
		task.wait(0.1)
	end
end
script:SetAttribute("Assets", total)
script:SetAttribute("AssetsLoaded", done)
setProgress(1)
status.Text = if skipped then "Loading the rest as you play" else "Welcome to the city"
skip.Visible = false
task.delay(30, function()
	holders:Destroy()
end)
task.wait(0.45)
-- Studio only: the script's attribute HoldInStudio keeps it up for a look (Studio loads too fast to see it)
if game:GetService("RunService"):IsStudio() then
	while script:GetAttribute("HoldInStudio") do
		task.wait(0.1)
	end
end

-- lift: the column rises and the sky fades
local lift = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
TweenService:Create(column, lift, { Position = UDim2.fromScale(0.5, 0.38) }):Play()
for _, d in gui:GetDescendants() do
	if d:IsA("Frame") then
		TweenService:Create(d, lift, { BackgroundTransparency = 1 }):Play()
	elseif d:IsA("TextLabel") then
		TweenService:Create(d, lift, { TextTransparency = 1 }):Play()
	elseif d:IsA("ImageLabel") then
		TweenService:Create(d, lift, { ImageTransparency = 1 }):Play()
	elseif d:IsA("UIStroke") then
		TweenService:Create(d, lift, { Transparency = 1 }):Play()
	end
end
task.wait(0.45)
gui:Destroy()

--!strict
-- The CrimeLife loading screen (UI 2.0 overhaul, 2026-12-19, Claude Design board 06 "Loading screen"). Before it, players
-- saw Roblox's default loader. Midnight-navy night sky, the city skyline, the CRIMELIFE wordmark in Luckiest Guy (the Flow
-- logo replaces it when it arrives: set LOGO_IMAGE), the mascot's spot (MASCOT_IMAGE, the waving raccoon), a yellow
-- progress bar and a rotating tip. It holds until the game has loaded and the HUD is in, then lifts in 0.4 s.
-- ReplicatedFirst runs before anything else replicates: nothing here may require game modules or kit art that has not
-- arrived, so the look is built from plain instances and the kit's uploaded ids are preloaded with it.

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local LOGO_IMAGE = "" -- the Flow CRIMELIFE logo (rbxassetid://...) when the developer sends it
local MASCOT_IMAGE = "" -- the Flow raccoon, waving
local BAR_TRACK = "rbxassetid://93535135552157" -- UI 2.0 kit BarTrack (Art/GUIKit, tools/guikit/out2/roblox_ids.json)
local BAR_FILL = "rbxassetid://110127337900201" -- FillGold
local HUD_CARD = "rbxassetid://138724873764619" -- HudCard
local FONT_DISPLAY = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
local FONT_BODY = Font.new("rbxasset://fonts/families/FredokaOne.json")
local INK = Color3.fromRGB(10, 16, 48)
local YELLOW = Color3.fromRGB(255, 210, 46)
local MIST = Color3.fromRGB(185, 199, 242)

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
sky.BackgroundColor3 = Color3.fromRGB(19, 34, 106)
sky.Parent = gui
local glow = Instance.new("UIGradient")
glow.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(44, 75, 176)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(19, 34, 106)),
	ColorSequenceKeypoint.new(1, INK),
})
glow.Rotation = 90
glow.Parent = sky

-- skyline: a row of ink blocks with lit windows along the bottom
local skyline = Instance.new("Frame")
skyline.Name = "Skyline"
skyline.BackgroundTransparency = 1
skyline.AnchorPoint = Vector2.new(0, 1)
skyline.Position = UDim2.fromScale(0, 1)
skyline.Size = UDim2.fromScale(1, 0.3)
skyline.Parent = sky
local BLOCKS = { { 0, 0.55, 0.07 }, { 0.06, 0.8, 0.06 }, { 0.115, 0.45, 0.08 }, { 0.19, 1, 0.07 }, { 0.255, 0.62, 0.05 },
	{ 0.3, 0.85, 0.09 }, { 0.385, 0.5, 0.06 }, { 0.44, 0.95, 0.08 }, { 0.515, 0.6, 0.06 }, { 0.57, 0.75, 0.07 },
	{ 0.635, 0.5, 0.05 }, { 0.68, 1, 0.08 }, { 0.755, 0.65, 0.06 }, { 0.81, 0.85, 0.07 }, { 0.875, 0.55, 0.06 },
	{ 0.93, 0.9, 0.07 } }
for i, b in BLOCKS do
	local block = Instance.new("Frame")
	block.Name = "B" .. i
	block.BorderSizePixel = 0
	block.BackgroundColor3 = INK
	block.AnchorPoint = Vector2.new(0, 1)
	block.Position = UDim2.fromScale(b[1], 1)
	block.Size = UDim2.fromScale(b[3] + 0.002, b[2])
	block.Parent = skyline
	if i % 3 ~= 0 then
		local window = Instance.new("Frame")
		window.BorderSizePixel = 0
		window.BackgroundColor3 = YELLOW
		window.BackgroundTransparency = 0.25
		window.Position = UDim2.fromScale(0.3, 0.18)
		window.Size = UDim2.fromScale(0.16, 0.06)
		window.Parent = block
	end
end

local column = Instance.new("Frame")
column.Name = "Column"
column.BackgroundTransparency = 1
column.AnchorPoint = Vector2.new(0.5, 0.5)
column.Position = UDim2.fromScale(0.5, 0.47)
column.Size = UDim2.fromScale(0.7, 0.86)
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
mascot.Size = UDim2.fromScale(0.34, 0.34)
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
logo.LayoutOrder = 2
logo.Parent = column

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
tipLabel.TextColor3 = MIST
tipLabel.TextScaled = true
tipLabel.Text = TIPS[math.random(#TIPS)]
tipLabel.Parent = tipCard
local tipCap = Instance.new("UITextSizeConstraint")
tipCap.MaxTextSize = 18
tipCap.MinTextSize = 12
tipCap.Parent = tipLabel

gui.Parent = playerGui
ReplicatedFirst:RemoveDefaultLoadingScreen()

-- progress: the game's own loading first, then the HUD arriving (the level badge is the last HUD piece built)
local shown = 0.04
local function setProgress(target: number)
	if target <= shown then
		return
	end
	shown = target
	TweenService:Create(fill, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.new(target, -8 * target, 1, -8) }):Play()
end

task.spawn(function()
	pcall(ContentProvider.PreloadAsync, ContentProvider, { track, fill, tipCard })
end)

local started = os.clock()
local tipAt = os.clock()
while not game:IsLoaded() and os.clock() - started < 40 do
	setProgress(math.min(0.6, 0.04 + (os.clock() - started) / 20))
	if os.clock() - tipAt > 4 then
		tipAt = os.clock()
		tipLabel.Text = TIPS[math.random(#TIPS)]
	end
	task.wait(0.1)
end
setProgress(0.7)
status.Text = "Getting your crew ready"
local hudAt = os.clock()
while os.clock() - hudAt < 15 do
	local leveling = playerGui:FindFirstChild("LevelingGui")
	if leveling and leveling:FindFirstChild("LevelBadge") and player.Character then
		break
	end
	setProgress(math.min(0.95, 0.7 + (os.clock() - hudAt) / 20))
	task.wait(0.1)
end
setProgress(1)
status.Text = "Welcome to the city"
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

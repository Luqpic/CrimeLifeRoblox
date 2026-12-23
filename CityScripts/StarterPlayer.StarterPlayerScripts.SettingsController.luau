--!strict
-- SETTINGS window (UI 2.0 overhaul, 2026-12-19, Claude Design board 05 "Profile and Settings"). The gore switch and the
-- sliders used to hide on your own player card (SETTINGS and GORE buttons there, 2026-12-17); they get their own window
-- behind PROFILE's SETTINGS button, the same remotes and saved values:
--   Gore            Combat.Remotes.SetGore(off: boolean)   (Persistence.Scripts.GoreSetting; player attribute GoreOff)
--   Combat, Ambience, Menu volume, Camera shake   Combat.Remotes.SetVolume(attribute, 0..1) on release (attributes
--                   VolCombat, VolAmbience, VolInterface, CamShake: the sound follows at once, the server saves)
--   Sound credits   the CC BY credits list (UI.SoundCredits)
-- Opens from UI.OpenSettings (PROFILE's SETTINGS button, PlayerCardController), registers with UI.Panels (one window at a time, the HUD
-- slides away, a free cursor), raises MenuFovBlur, pops in and out (UI.Transitions), closes with its X, B on a pad, or
-- another window opening. On a pad the first row is selected when it opens; Left / Right move a slider by 10.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Panels = require(UI:WaitForChild("Panels"))
local Effects = require(UI:WaitForChild("Effects"))
local IconFx = require(UI:WaitForChild("IconFx"))
local Transitions = require(UI:WaitForChild("Transitions"))
local MenuFovBlur = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MenuFovBlur"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local PANEL = "Settings"
local W, H = 580, 310 -- wide and short: landscape phones fit it at a readable scale
local SLIDERS = { -- attribute, word, icon (UI.Icons)
	{ "VolCombat", "COMBAT VOLUME", "Speaker" },
	{ "VolAmbience", "AMBIENCE VOLUME", "Speaker" },
	{ "VolInterface", "MENU VOLUME", "Speaker" },
	{ "CamShake", "CAMERA SHAKE", "CameraShake" },
}

local open = UI:FindFirstChild("OpenSettings") :: BindableEvent?
if not open then
	local e = Instance.new("BindableEvent")
	e.Name = "OpenSettings"
	e.Parent = UI
	open = e
end

local gui = Instance.new("ScreenGui")
gui.Name = "SettingsGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 30
gui.Enabled = true

local panel = Instance.new("Frame")
panel.Name = "Settings"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.new(0.5, 0, 0.5, 14)
panel.Size = UDim2.fromOffset(W, H)
panel.BackgroundColor3 = Color3.fromRGB(34, 53, 122)
panel.Visible = false
panel.Parent = gui
Kit.skin(panel, "Paper", { always = true }) -- a paper page, ink cards on it (2026-12-23)

-- UI 2.1 (2026-12-20): the shared window header (UI.Kit.window): a navy bar with the gear, SETTINGS, the square close
local close = Instance.new("ImageButton")
close.Name = "Close"
close.BackgroundTransparency = 1
close.Parent = panel
Kit.window(panel, "Navy", "SETTINGS", "Settings", { close = close })

local list = Instance.new("Frame")
list.Name = "Rows"
list.BackgroundTransparency = 1
list.Position = UDim2.fromOffset(22, 32) -- (2026-12-22: the same room over and under the rows)
list.Size = UDim2.new(1, -44, 1, -54)
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 10)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function rowCard(name: string, height: number, order: number): Frame
	local card = Instance.new("Frame")
	card.Name = name
	card.Size = UDim2.new(1, 0, 0, height)
	card.LayoutOrder = order
	card.BackgroundColor3 = Color3.fromRGB(43, 68, 141)
	card.Parent = list
	Kit.skin(card, "Card", { always = true })
	return card
end

local function label(parent: Instance, text: string, x: number, y: number, w: number, h: number, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(x, y)
	l.Size = UDim2.new(0, w, 0, h)
	l.Text = text
	l.TextSize = size
	l.TextColor3 = Color3.new(1, 1, 1)
	l:SetAttribute("KitKeepAlign", true)
	l:SetAttribute("KitDisplay", true)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.ZIndex = 3
	l.Parent = parent
	Kit.text(l)
	return l
end

-- Each row leads with its icon (2026-12-22, the Midnight Candy set).
local function rowIcon(parent: Instance, name: string, x: number, y: number, size: number)
	IconFx.place(parent, name, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		ZIndex = 3,
	})
end

-- Gore switch
local goreRow = rowCard("Gore", 52, 1)
rowIcon(goreRow, "Bleed", 12, 26, 34)
label(goreRow, "GORE", 48, 0, 200, 52, 20)
local goreToggle = Instance.new("ImageButton")
goreToggle.Name = "Toggle"
goreToggle.BackgroundTransparency = 1
goreToggle.AnchorPoint = Vector2.new(1, 0.5)
goreToggle.Position = UDim2.new(1, -14, 0.5, 0)
goreToggle.Size = UDim2.fromOffset(84, 41)
goreToggle.ZIndex = 3
goreToggle.Parent = goreRow
local function paintGore()
	Kit.setImage(goreToggle, if player:GetAttribute("GoreOff") == true then "ToggleOff" else "ToggleOn")
end
paintGore()
player:GetAttributeChangedSignal("GoreOff"):Connect(paintGore)
local function toggleGore()
	local remote = ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Remotes"):FindFirstChild("SetGore") :: RemoteEvent?
	if remote then
		remote:FireServer(player:GetAttribute("GoreOff") ~= true)
	end
end
goreToggle.Activated:Connect(toggleGore)
Effects.bind(goreToggle)

-- Sliders: a candy track, a yellow fill, a white knob; tap or drag (mouse or touch), Left / Right on a pad. Two columns.
local grid = Instance.new("Frame")
grid.Name = "Sliders"
grid.BackgroundTransparency = 1
grid.Size = UDim2.new(1, 0, 0, 64 * 2 + 10)
grid.LayoutOrder = 2
grid.Parent = list
local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0.5, -5, 0, 64)
gridLayout.CellPadding = UDim2.fromOffset(10, 10)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = grid
local sliderRows: { GuiObject } = {}
local function slider(attribute: string, word: string, iconName: string, order: number)
	local card = Instance.new("Frame")
	card.Name = attribute
	card.LayoutOrder = order
	card.BackgroundColor3 = Color3.fromRGB(43, 68, 141)
	card.Parent = grid
	Kit.skin(card, "Card", { always = true, behind = false })
	rowIcon(card, iconName, 10, 19, 28)
	label(card, word, 36, 4, 170, 30, 16)
	local value = label(card, "", 0, 4, 0, 30, 16)
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, -12, 0, 4)
	value.Size = UDim2.fromOffset(52, 30)
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.TextColor3 = Color3.fromRGB(255, 210, 46)
	value:SetAttribute("KitDisplay", nil)
	Kit.text(value)
	local track = Instance.new("ImageButton")
	track.Name = "Track"
	track.AutoButtonColor = false
	track.BackgroundTransparency = 1
	track.Position = UDim2.new(0, 14, 0, 36)
	track.Size = UDim2.new(1, -28, 0, 18)
	track.ZIndex = 3
	track.Selectable = true
	track.Parent = card
	Kit.setImage(track, "BarTrack")
	local fill = Instance.new("ImageLabel")
	fill.Name = "Fill"
	fill.BackgroundTransparency = 1
	fill.Position = UDim2.fromOffset(3, 2)
	fill.ZIndex = 4
	fill.Parent = track
	Kit.setImage(fill, "FillGold")
	local knob = Instance.new("ImageLabel")
	knob.Name = "Knob"
	knob.BackgroundTransparency = 1
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(30, 32)
	knob.ZIndex = 5
	knob.Parent = track
	Kit.setImage(knob, "Knob")
	local function show()
		local v = player:GetAttribute(attribute)
		local f = if type(v) == "number" then math.clamp(v, 0, 1) else 1
		fill.Size = UDim2.new(f, -6 * f, 1, -4)
		fill.Visible = f > 0.01
		knob.Position = UDim2.new(f, 15 - 30 * f, 0.5, 0) -- (2026-12-22: the knob stays on the track at 0 and at 100)
		value.Text = tostring(math.floor(f * 100 + 0.5))
	end
	show()
	player:GetAttributeChangedSignal(attribute):Connect(show)
	local function save()
		local remote = ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Remotes"):FindFirstChild("SetVolume") :: RemoteEvent?
		if remote then
			remote:FireServer(attribute, player:GetAttribute(attribute))
		end
	end
	local function setAt(x: number)
		local half = knob.AbsoluteSize.X / 2
		local f = (x - track.AbsolutePosition.X - half) / math.max(track.AbsoluteSize.X - 2 * half, 1)
		player:SetAttribute(attribute, math.floor(math.clamp(f, 0, 1) * 100 + 0.5) / 100)
	end
	local dragging: InputObject? = nil
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = input
			setAt(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragging) then
			setAt(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = nil
			save()
		end
	end)
	-- a pad (or keyboard) on the selected track: Left / Right by 10
	track:SetAttribute("SliderAttribute", attribute)
	table.insert(sliderRows, track)
	return track, save
end
local saves: { [string]: () -> () } = {}
for i, s in SLIDERS do
	local _, save = slider(s[1], s[2], s[3], i)
	saves[s[1]] = save
end

local creditsButton = Instance.new("TextButton")
creditsButton.Name = "Credits"
creditsButton.Size = UDim2.new(1, 0, 0, 44)
creditsButton.LayoutOrder = 99
creditsButton.Text = "SOUND CREDITS"
creditsButton.TextSize = 18
creditsButton.TextColor3 = Color3.new(1, 1, 1)
creditsButton.BackgroundColor3 = Color3.fromRGB(67, 99, 194)
creditsButton.Parent = list
Kit.skin(creditsButton, "PillNavy", { always = true })
Effects.bind(creditsButton)

-- The credits page: a scrolling list over the rows (UI.SoundCredits; no links: Roblox allows no off-platform links)
local credits = Instance.new("ScrollingFrame")
credits.Name = "CreditsPage"
credits.BackgroundTransparency = 1
credits.Position = UDim2.fromOffset(22, 32)
credits.Size = UDim2.new(1, -44, 1, -54)
credits.AutomaticCanvasSize = Enum.AutomaticSize.Y
credits.CanvasSize = UDim2.new()
credits.ScrollBarThickness = 6
credits.ScrollBarImageColor3 = Color3.fromRGB(255, 210, 46)
credits.Visible = false
credits.ZIndex = 3
credits.Parent = panel
local creditsLayout = Instance.new("UIListLayout")
creditsLayout.Padding = UDim.new(0, 8)
creditsLayout.SortOrder = Enum.SortOrder.LayoutOrder
creditsLayout.Parent = credits
local back = Instance.new("TextButton")
back.Name = "Back"
back.Size = UDim2.new(1, -10, 0, 44)
back.LayoutOrder = 0
back.Text = "BACK"
back.TextSize = 18
back.TextColor3 = Color3.new(1, 1, 1)
back.BackgroundColor3 = Color3.fromRGB(67, 99, 194)
back.Parent = credits
Kit.skin(back, "PillNavy", { always = true })
Effects.bind(back)
local filled = false
local function fillCredits()
	if filled then
		return
	end
	filled = true
	local entries = require(UI:WaitForChild("SoundCredits")) :: any
	local lines = { "Sound effects found through Openverse, mostly from Freesound, trimmed and levelled for the game. These are under Creative Commons Attribution:" }
	for _, c in entries do
		table.insert(lines, `"{c.title}" by {c.creator}, {c.license}`)
	end
	table.insert(lines, "Combat sounds: Roblox's licensed Pro Sound Effects library. Every other sound: CC0 or public domain, and our own.")
	for i, text in lines do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, -10, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.TextWrapped = true
		l.TextSize = 15
		l.TextColor3 = Color3.fromRGB(11, 10, 23) -- (ink: it lies on the paper)
		l.Text = text
		l.LayoutOrder = i
		l:SetAttribute("KitKeepAlign", true)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.ZIndex = 3
		l.Parent = credits
		Kit.text(l)
	end
end
local function showCredits(shown: boolean)
	if shown then
		fillCredits()
	end
	credits.Visible = shown
	list.Visible = not shown
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = if shown then back else creditsButton
	end
end
creditsButton.Activated:Connect(function()
	showCredits(true)
end)
back.Activated:Connect(function()
	showCredits(false)
end)

gui.Parent = playerGui

------------------------------------------------------------------------------------------------ open and close
local isOpen = false
local function stepSlider(direction: number)
	local selected = GuiService.SelectedObject
	local attribute = selected and selected:GetAttribute("SliderAttribute")
	if typeof(attribute) ~= "string" then
		return
	end
	local v = player:GetAttribute(attribute)
	local f = if type(v) == "number" then v else 1
	player:SetAttribute(attribute, math.clamp(math.floor((f + direction * 0.1) * 10 + 0.5) / 10, 0, 1))
	saves[attribute]()
end

local function closeWindow()
	if not isOpen then
		return
	end
	isOpen = false
	ContextActionService:UnbindAction("SettingsPad")
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
		GuiService.SelectedObject = nil
	end
	MenuFovBlur.close()
	Transitions.pop(panel, false)
	task.delay(0.16, function()
		if not isOpen then
			panel.Visible = false
		end
	end)
	Panels.closed(PANEL)
end

local function openWindow()
	if isOpen then
		closeWindow()
		return
	end
	MenuFovBlur.open() -- (before Panels.opened closes another menu: the blur never flickers)
	Panels.opened(PANEL, closeWindow, panel) -- (B closes and the pad selects through UI.Panels)
	isOpen = true
	credits.Visible, list.Visible = false, true
	panel.Visible = true
	Transitions.pop(panel, true)
	ContextActionService:BindAction("SettingsPad", function(_, state, input)
		if state ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		local sel = GuiService.SelectedObject
		if sel and sel:GetAttribute("SliderAttribute") then
			if input.KeyCode == Enum.KeyCode.DPadLeft or input.KeyCode == Enum.KeyCode.Left then
				stepSlider(-1)
				return Enum.ContextActionResult.Sink
			elseif input.KeyCode == Enum.KeyCode.DPadRight or input.KeyCode == Enum.KeyCode.Right then
				stepSlider(1)
				return Enum.ContextActionResult.Sink
			end
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.Left, Enum.KeyCode.Right)
end

Effects.bindClose(close)
close.Activated:Connect(closeWindow)
;(open :: BindableEvent).Event:Connect(openWindow)

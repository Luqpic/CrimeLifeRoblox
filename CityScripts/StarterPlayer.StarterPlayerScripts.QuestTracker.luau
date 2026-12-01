-- QuestTracker (2026-11-21, developer: "When you are doing an active quest like the police quests, have the side HUD
-- show the quests"; picker "Right side, under stars"). Each taken quest's name and objective with progress, at most
-- MAX_SHOWN, under the wanted star meter (WantedHud's spot: top centre +160 px, left of centre on a small screen; it
-- moves up while the meter is hidden). A quest ready to hand in shows a tick and where to return; a handed-in one fades
-- out. Hidden while a full-screen panel is open (UI.Panels, like the rest of the HUD). Reads only QuestService's
-- player attributes (QuestConfig's names).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local QuestConfig = require(ReplicatedStorage:WaitForChild("Quests"):WaitForChild("QuestConfig"))
local UITheme = require(ReplicatedStorage:WaitForChild("SharedSystems"):WaitForChild("UITheme"))
local Panels = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Panels"))
local SMALL_SCREEN = require(ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("Constants")).UI_SMALL_SCREEN_THRESHOLD

local player = Players.LocalPlayer
local C, F = UITheme.Color, UITheme.Font

local WIDTH, ROW, GAP, MAX_SHOWN = 220, 54, 6, 3
local STARS_HEIGHT = 36 -- WantedHud's plate: a 24 px star and 6 px padding above and below
local FADE = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local gui = Instance.new("ScreenGui")
gui.Name = "QuestTracker"
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
Instance.new("UIScale").Parent = gui -- its own, as WantedHud's, so UIScaleController leaves the size alone

local column = Instance.new("Frame")
column.Name = "Quests"
column.BackgroundTransparency = 1
column.Size = UDim2.fromOffset(WIDTH, 0)
column.AutomaticSize = Enum.AutomaticSize.Y
column.Parent = gui
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, GAP)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = column

local function label(parent: Instance, name: string, font: Font, size: number, color: Color3, position: UDim2, width: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Position = position
	text.Size = UDim2.fromOffset(width, size + 2)
	text.FontFace = font
	text.TextSize = size
	text.TextColor3 = color
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextTruncate = Enum.TextTruncate.AtEnd
	text.Parent = parent
	return text
end

type Row = { frame: CanvasGroup, detail: TextLabel, tick: TextLabel, fill: Frame }
local rows: { [string]: Row } = {}

local function newRow(questId: string, quest): Row
	local frame = Instance.new("CanvasGroup") -- fades out as one
	frame.Name = questId
	frame.BackgroundColor3 = C.panel
	frame.BackgroundTransparency = 0.15
	frame.Size = UDim2.fromOffset(WIDTH, ROW)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.line
	stroke.Parent = frame
	label(frame, "Title", F.Display, 13, C.white, UDim2.fromOffset(10, 7), WIDTH - 40).Text = quest.name
	local tick = label(frame, "Tick", F.Display, 16, C.accent, UDim2.fromOffset(WIDTH - 26, 6), 18)
	tick.Text = "\u{2713}"
	local detail = label(frame, "Detail", F.UI, 13, C.muted, UDim2.fromOffset(10, 24), WIDTH - 20)
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = C.inset
	track.Position = UDim2.fromOffset(10, ROW - 12)
	track.Size = UDim2.fromOffset(WIDTH - 20, 4)
	track.Parent = frame
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = C.accent
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	for _, bar in { track, fill } do
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = bar
	end
	frame.Parent = column
	return { frame = frame, detail = detail, tick = tick, fill = fill }
end

-- The quests taken now (accepted or ready to hand in), lowest level first.
local function taken(): { string }
	local ids = {}
	for questId in QuestConfig.Quests do
		local state = player:GetAttribute(QuestConfig.stateAttributeFor(questId))
		if state == QuestConfig.STATE_ACCEPTED or state == QuestConfig.STATE_READY_TO_TURN_IN then
			table.insert(ids, questId)
		end
	end
	table.sort(ids, function(a, b)
		return QuestConfig.Quests[a].requiredLevel < QuestConfig.Quests[b].requiredLevel
	end)
	return ids
end

local panelOpen = false
local function place()
	local camera = workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize
	local left = viewport ~= nil and math.min(viewport.X, viewport.Y) < SMALL_SCREEN
	local starsShown = (tonumber(player:GetAttribute("WantedHeat")) or 0) > 0
	-- while a panel is up UI.Panels has the column away (slide and fade with the whole HUD): leave it there
	if Panels.hudAway() then
		return
	end
	column.AnchorPoint = Vector2.new(if left then 1 else 0, 0)
	column.Position = UDim2.new(0.5, if left then -160 else 160, 0, if starsShown then 6 + STARS_HEIGHT + GAP else 6)
end

local function refresh()
	local shown = {}
	for order, questId in taken() do
		if order > MAX_SHOWN then
			break
		end
		shown[questId] = true
		local quest = QuestConfig.Quests[questId]
		local row = rows[questId] or newRow(questId, quest)
		rows[questId] = row
		row.frame.LayoutOrder = order
		local target = quest.objectiveTarget
		local progress = math.clamp(tonumber(player:GetAttribute(QuestConfig.progressAttributeFor(questId))) or 0, 0, target)
		local ready = player:GetAttribute(QuestConfig.stateAttributeFor(questId)) == QuestConfig.STATE_READY_TO_TURN_IN
		row.detail.Text = if ready
			then "Done! Return to the officer"
			else string.format("Defeat %s  %d / %d", quest.objectiveEnemyNamePlural, progress, target)
		row.detail.TextColor3 = if ready then C.accent else C.muted
		row.tick.Visible = ready
		row.fill.Size = UDim2.fromScale(if ready then 1 else progress / math.max(target, 1), 1)
	end
	for questId, row in rows do
		if not shown[questId] then
			rows[questId] = nil
			local fade = TweenService:Create(row.frame, FADE, { GroupTransparency = 1 })
			fade.Completed:Once(function()
				row.frame:Destroy()
			end)
			fade:Play()
		end
	end
	place()
end

-- The first-score guide (Phase 1, 2026-11-30; picker "Auto steps + route"): one card above the quests while
-- FirstScoreStep is 1 to 4 (the step now in white, the rest after it in grey, SKIP); on finishing it says so for a
-- few seconds and a FIRST SCORE notification points to the free crate roll. Config: ReplicatedStorage.CityMap.Config.
local CityMapConfig = require(ReplicatedStorage:WaitForChild("CityMap"):WaitForChild("Config"))
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
local FS = CityMapConfig.FIRST_SCORE
local GUIDE_HEIGHT = 128
local guide = Instance.new("CanvasGroup")
guide.Name = "FirstScore"
guide.LayoutOrder = 0
guide.BackgroundColor3 = C.panel
guide.BackgroundTransparency = 0.1
guide.Size = UDim2.fromOffset(WIDTH, GUIDE_HEIGHT)
guide.Visible = false
do
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = guide
	local edge = Instance.new("UIStroke")
	edge.Color = C.accent
	edge.Thickness = 1.5
	edge.Parent = guide
end
label(guide, "Title", F.Display, 13, C.white, UDim2.fromOffset(10, 8), 110).Text = FS.TITLE
local count = label(guide, "Count", F.UI, 12, C.muted, UDim2.fromOffset(118, 9), 40)
local skip = Instance.new("TextButton")
skip.Name = "Skip"
skip.Text = "SKIP"
skip.FontFace = F.UI
skip.TextSize = 12
skip.TextColor3 = C.muted
skip.BackgroundTransparency = 1
skip.AnchorPoint = Vector2.new(1, 0)
skip.Position = UDim2.new(1, -8, 0, 6)
skip.Size = UDim2.fromOffset(46, 22)
skip.Parent = guide
do
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 6)
	round.Parent = skip
	local edge = Instance.new("UIStroke")
	edge.Color = C.line
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = skip
end
local current = label(guide, "Current", F.Display, 13, C.white, UDim2.fromOffset(10, 32), WIDTH - 20)
current.TextWrapped = true
current.TextTruncate = Enum.TextTruncate.None
current.Size = UDim2.fromOffset(WIDTH - 20, 34)
current.TextYAlignment = Enum.TextYAlignment.Top
local after = label(guide, "Next", F.UI, 12, C.muted, UDim2.fromOffset(10, 68), WIDTH - 20)
after.TextWrapped = true
after.TextTruncate = Enum.TextTruncate.None
after.TextYAlignment = Enum.TextYAlignment.Top
after.Size = UDim2.fromOffset(WIDTH - 20, 30)
local prize = label(guide, "Reward", F.UI, 12, C.accent, UDim2.fromOffset(10, 104), WIDTH - 20)
prize.Text = "Reward: 1 free crate roll"
guide.Parent = column

skip.Activated:Connect(function()
	(ReplicatedStorage.CityMap.Remotes:WaitForChild("SkipFirstScore") :: RemoteEvent):FireServer()
end)

local lastGuideStep = tonumber(player:GetAttribute("FirstScoreStep")) or 0
local function refreshGuide()
	local step = tonumber(player:GetAttribute("FirstScoreStep")) or 0
	local was = lastGuideStep
	lastGuideStep = step
	if step >= 1 and step <= #FS.STEPS then
		guide.GroupTransparency = 0
		guide.Visible = true
		count.Text = `{step} / {#FS.STEPS}`
		current.Text = FS.STEPS[step]
		local rest = {}
		for i = step + 1, #FS.STEPS do
			table.insert(rest, FS.STEPS[i])
		end
		after.Text = if #rest > 0 then "Then: " .. rest[1] else "Last step"
		skip.Visible = true
	elseif step == FS.DONE and was >= 1 and was <= #FS.STEPS then
		count.Text = ""
		current.Text = "Banked! Your free crate roll is ready."
		after.Text = "Open the crates to use it."
		skip.Visible = false
		-- 2026-12-01 (GUI icons): led by the Flow crate, which hops as the card comes in.
		NotificationController.show({ text = "Your free crate roll is ready.", icon = (require(ReplicatedStorage.UI.Icons) :: any).Crates }, FS.TITLE)
		task.delay(4, function()
			if lastGuideStep == FS.DONE then
				TweenService:Create(guide, FADE, { GroupTransparency = 1 }):Play()
				task.delay(0.6, function()
					guide.Visible = false
				end)
			end
		end)
	else
		guide.Visible = false
	end
end
refreshGuide()

player.AttributeChanged:Connect(function(name: string)
	if name == "FirstScoreStep" then
		refreshGuide()
	elseif string.sub(name, 1, 6) == "Quest_" then
		refresh()
	elseif name == "WantedHeat" then
		place()
	end
end)

-- The camera can be nil this early and can be replaced later: follow workspace.CurrentCamera.
local viewportConn: RBXScriptConnection? = nil
local function bindCamera()
	if viewportConn then
		viewportConn:Disconnect()
	end
	local camera = workspace.CurrentCamera
	viewportConn = if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(place) else nil
	place()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

Panels.onChanged(function(name: string?) -- fires once now, then on every open and close
	panelOpen = name ~= nil
	place()
end)
refresh()
gui.Parent = player:WaitForChild("PlayerGui")

--!strict
-- Makes every placed icon move (2026-12-01; developer: "make the icons interactive"; picked "Shared pop + themed
-- flourish", "React to changes", "Label on hover"). Any ImageLabel marked IconName (UI.IconFx.place, or set in Edit) in
-- any PlayerGui GUI, now or later, is bound to the button it sits on (UI.IconFx.bind). An icon marked IconStatus
-- reacts when its value changes: "cash" (leaderstats Cash), "xp" (XP), "keys" (GachaKeys), "spray" (Spraypaint).
-- A button marked HoverLabel gets its tooltip (the HUD column; HoverLabelSide "above" for a row of tabs). An icon on no button moves on hover; one marked
-- IconOnShow plays its move each time it comes on screen. The heist timer, the duffel and the eye bar react
-- from their own scripts (HeistClient, StealthVignetteController).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IconFx = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("IconFx"))
local SprayConstants = require(ReplicatedStorage:WaitForChild("Spraypaint"):WaitForChild("Constants"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local statusIcons: { [string]: { [GuiObject]: boolean } } = { cash = {}, xp = {}, keys = {}, spray = {} }
for _, set in statusIcons do
	setmetatable(set, { __mode = "k" })
end

local function buttonFor(icon: GuiObject): GuiButton?
	if icon:IsA("GuiButton") then
		return icon
	end
	local node = icon.Parent
	for _ = 1, 3 do
		if not node then
			return nil
		end
		if node:IsA("GuiButton") then
			return node
		end
		node = node.Parent
	end
	return nil
end

-- IconOnShow: the icon plays its move each time it comes on screen (its GUI enabled, it and its frames visible).
local function onShow(icon: GuiObject)
	local was = false
	local function check()
		local shown = icon.Visible
		local node = icon.Parent
		while shown and node and not node:IsA("LayerCollector") do
			if node:IsA("GuiObject") and not node.Visible then
				shown = false
			end
			node = node.Parent
		end
		if shown and node and node:IsA("LayerCollector") then
			shown = (node :: LayerCollector).Enabled
		end
		if shown and not was then
			task.delay(0.15, function()
				IconFx.react(icon)
			end)
		end
		was = shown
	end
	local node: Instance? = icon
	while node and not node:IsA("PlayerGui") do
		if node:IsA("GuiObject") then
			node:GetPropertyChangedSignal("Visible"):Connect(check)
		elseif node:IsA("LayerCollector") then
			node:GetPropertyChangedSignal("Enabled"):Connect(check)
		end
		node = node.Parent
	end
	check()
end

local function consider(d: Instance)
	if d:IsA("GuiObject") then
		local name = d:GetAttribute("IconName")
		if name then
			local button = buttonFor(d)
			if button then
				IconFx.bind(button, d)
			else
				IconFx.hover(d)
			end
			if d:GetAttribute("IconOnShow") then
				onShow(d)
			end
			local status = d:GetAttribute("IconStatus")
			if typeof(status) == "string" and statusIcons[status] then
				statusIcons[status][d] = true
			end
		end
		local label = d:GetAttribute("HoverLabel")
		if typeof(label) == "string" and d:IsA("GuiButton") then
			IconFx.label(d, label, d:GetAttribute("HoverLabelSide") :: string?)
		end
	end
end

-- A title's icon (an ImageLabel named TitleIcon beside a TextLabel named Title, every puzzle window) sits a fixed gap left
-- of the title's text as it is drawn (2026-12-01, developer: "ensure to check all the puzzle UI and their logo and title
-- doesn't become awkward"): the kit redraws titles larger in Play than Edit measures them, so positions written in Edit
-- drifted onto the text. Follows the text when it changes.
local TITLE_GAP = 8
local alignedTitles: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function alignTitleIcon(icon: Instance)
	if alignedTitles[icon] or not icon:IsA("GuiObject") or icon.Name ~= "TitleIcon" then
		return
	end
	local title = icon.Parent and icon.Parent:FindFirstChild("Title")
	if not (title and title:IsA("TextLabel")) then
		return
	end
	alignedTitles[icon] = true
	local t = title :: TextLabel
	local function place()
		local drawn = t:FindFirstChild("KitText")
		local source = if drawn and drawn:IsA("TextLabel") then drawn else t
		local w = source.TextBounds.X
		if w <= 0 then
			return
		end
		local iconW = icon.Size.X.Offset
		local ax = t.AnchorPoint.X
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(
			t.Position.X.Scale + t.Size.X.Scale * (0.5 - ax),
			t.Position.X.Offset + t.Size.X.Offset * (0.5 - ax) - w / 2 - TITLE_GAP - iconW,
			t.Position.Y.Scale + t.Size.Y.Scale * (0.5 - t.AnchorPoint.Y),
			t.Position.Y.Offset + t.Size.Y.Offset * (0.5 - t.AnchorPoint.Y)
		)
	end
	t:GetPropertyChangedSignal("TextBounds"):Connect(place)
	task.delay(0.5, function()
		local drawn = t:FindFirstChild("KitText")
		if drawn and drawn:IsA("TextLabel") then
			drawn:GetPropertyChangedSignal("TextBounds"):Connect(place)
		end
		place()
	end)
	place()
end

local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function watch(gui: Instance)
	if not gui:IsA("LayerCollector") or watched[gui] then
		return
	end
	watched[gui] = true
	for _, d in gui:GetDescendants() do
		consider(d)
		alignTitleIcon(d)
	end
	gui.DescendantAdded:Connect(function(d)
		task.defer(function()
			if d.Parent then
				consider(d)
				alignTitleIcon(d)
			end
		end)
	end)
end
for _, gui in playerGui:GetChildren() do
	task.spawn(watch, gui)
end
playerGui.ChildAdded:Connect(function(gui)
	task.defer(watch, gui)
end)

local function react(kind: string)
	for icon in statusIcons[kind] do
		if icon.Parent and icon.Visible then
			IconFx.react(icon)
		end
	end
end

task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats", 60)
	local cash = leaderstats and leaderstats:WaitForChild("Cash", 60)
	if cash and cash:IsA("ValueBase") then
		cash.Changed:Connect(function()
			react("cash")
		end)
	end
end)
player:GetAttributeChangedSignal("XP"):Connect(function()
	react("xp")
end)
player:GetAttributeChangedSignal("GachaKeys"):Connect(function()
	react("keys")
end)
player:GetAttributeChangedSignal(SprayConstants.ATTRIBUTE):Connect(function()
	react("spray")
end)

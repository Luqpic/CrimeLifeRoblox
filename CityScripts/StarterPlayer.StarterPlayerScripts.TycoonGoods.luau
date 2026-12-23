--!strict
-- What the rooms make, drawn (2026-12-23, ReplicatedStorage.Tycoon.Goods): the goods on the racks by the back doors of every
-- plot nearby, the strip that shows what comes along when you walk out (two seconds, no menu), a word when a plate breaks,
-- and the City Map Wall: the real map with every robbery's state, live. The server decides (Tycoon.GoodsService).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = ReplicatedStorage:WaitForChild("UI")
local HudLayout = require(UI:WaitForChild("HudLayout"))
local Icons = require(UI:WaitForChild("Icons")) :: any
local Kit = require(UI:WaitForChild("Kit"))
local Sounds = require(UI:WaitForChild("Sounds"))
local Notifications = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController")) :: any
local CityConfig = require(ReplicatedStorage:WaitForChild("CityMap"):WaitForChild("Config"))
local MapMath = require(ReplicatedStorage.CityMap:WaitForChild("MapMath"))
local Tycoon = ReplicatedStorage:WaitForChild("Tycoon")
local Goods = require(Tycoon:WaitForChild("Goods"))
local Shop = require(Tycoon:WaitForChild("Shop"))
local Remotes = Tycoon:WaitForChild("Remotes")
local models = ReplicatedStorage:WaitForChild("TycoonGoods")
local markers = ReplicatedStorage:WaitForChild("TycoonGhosts"):WaitForChild("Markers")
local states = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("LocationState")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local tycoons = workspace:WaitForChild("Tycoons")
local GOLD = Color3.fromRGB(255, 210, 46)

-- ===== The racks =====
local SHELF_NEAR = 150 -- studs from the camera
local folder = Instance.new("Folder")
folder.Name = "TycoonGoodsShown"
folder.Parent = workspace
local shelves: { [string]: Model } = {} -- "<plot>/<good>/<place>"

local function drawShelves(eye: Vector3)
	local keep: { [string]: boolean } = {}
	for _, plot in tycoons:GetChildren() do
		local frame = plot:GetAttribute("Frame")
		if typeof(frame) ~= "CFrame" or (frame.Position - eye).Magnitude > SHELF_NEAR + 180 then
			continue
		end
		local counts = Shop.read(plot, "Goods")
		for _, good in Goods.LIST do
			local marker = markers:FindFirstChild(good.shelf) :: BasePart?
			local source = models:FindFirstChild(good.id)
			local n = tonumber(counts[good.id]) or 0
			if n <= 0 or not marker or not source then
				continue
			end
			local at = frame * marker.CFrame
			if (at.Position - eye).Magnitude > SHELF_NEAR then
				continue
			end
			for i = 1, math.min(n, 4) do
				local id = `{plot.Name}/{good.id}/{i}`
				keep[id] = true
				if not shelves[id] then
					local model = source:Clone() :: Model
					model:PivotTo(at * CFrame.new(-2.4 + (i - 1) * 1.6, 0, 0))
					model.Parent = folder
					shelves[id] = model
					model:ScaleTo(0.3)
					local size = Instance.new("NumberValue")
					size.Value = 0.3
					size.Changed:Connect(function(s) model:ScaleTo(s) end)
					local grow = TweenService:Create(size, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 })
					grow.Completed:Once(function() size:Destroy() end)
					grow:Play()
				end
			end
		end
	end
	for id, model in shelves do
		if not keep[id] then
			model:Destroy()
			shelves[id] = nil
		end
	end
end

-- ===== The strip =====
local gui = Instance.new("ScreenGui")
gui.Name = "TycoonKitGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 2
local scale = Instance.new("UIScale")
scale.Name = "HudScale"
scale.Parent = gui
local strip = Instance.new("CanvasGroup")
strip.Name = "Kit"
strip.BackgroundTransparency = 1
strip.Visible = false
strip.Parent = gui
local along = Instance.new("UIListLayout")
along.FillDirection, along.Padding = Enum.FillDirection.Horizontal, UDim.new(0, 8)
along.HorizontalAlignment, along.VerticalAlignment = Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center
along.SortOrder = Enum.SortOrder.LayoutOrder
along.Parent = strip
gui.Parent = playerGui

local CHIP = Vector2.new(212, 60)
local function chip(order: number, icon: string, name: string, line: string)
	local c = Instance.new("Frame")
	c.Name = "Item"
	c.LayoutOrder = order
	c.Size = UDim2.fromOffset(CHIP.X, CHIP.Y)
	c.BackgroundColor3 = Color3.fromRGB(26, 32, 70)
	c.Parent = strip
	Kit.skin(c, "HudCard", { always = true })
	local picture = Instance.new("ImageLabel")
	picture.Name = "Icon"
	picture.BackgroundTransparency = 1
	picture.ScaleType = Enum.ScaleType.Fit
	picture.Image = Icons[icon] or ""
	picture.AnchorPoint, picture.Position, picture.Size = Vector2.new(0, 0.5), UDim2.new(0, 10, 0.5, -2), UDim2.fromOffset(40, 40)
	picture.ZIndex = 3
	picture.Parent = c
	for i, words in { name, line } do
		local t = Instance.new("TextLabel")
		t.Name = if i == 1 then "Name" else "Line"
		t.BackgroundTransparency = 1
		t.Position, t.Size = UDim2.fromOffset(54, if i == 1 then 6 else 28), UDim2.new(1, -62, 0, 22)
		t.TextSize = if i == 1 then 16 else 14
		t.TextColor3 = if i == 1 then Color3.new(1, 1, 1) else GOLD
		t.Text = words
		t:SetAttribute("KitKeepAlign", true)
		if i == 1 then
			t:SetAttribute("KitDisplay", true)
		end
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.ZIndex = 3
		t.Parent = c
		Kit.text(t)
	end
end

local shown = 0
-- One row under the NEXT card. On touch the crew strip and the cash chip leave no room for a row (measured on an iPhone 7:
-- it covered the cash, words of 8 px): there the goods come one after another, each as wide as the NEXT card.
local function showStrip(items: { { any } }, seconds: number)
	shown += 1
	local mine = shown
	local touch = HudLayout.isTouch()
	local rows = { items }
	if touch then
		rows = {}
		for _, item in items do
			table.insert(rows, { item })
		end
	end
	task.spawn(function()
		for _, row in rows do
			for _, c in strip:GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
			for i, item in row do
				chip(i, item[1], item[2], item[3])
			end
			local slot, s = HudLayout.nextBuy(player:GetAttribute("NewPlayer") == true)
			local left, right = HudLayout.centreSpan()
			local width = #row * CHIP.X + (#row - 1) * 8 + 12
			local fit = math.min(if touch then HudLayout.NEXT.X * s / width else s, (right - left) / width)
			scale.Scale = fit
			strip.Size = UDim2.fromOffset(width, CHIP.Y + 12)
			local at = HudLayout.inSpan(slot, width * fit)
			HudLayout.place(strip, { x = at.x, y = slot.y + (HudLayout.NEXT.Y + 8) * s, anchor = Vector2.new(0.5, 0) } :: any)
			local rest = strip.Position
			strip.Visible = true
			strip.GroupTransparency = 1
			strip.Position = rest - UDim2.fromOffset(0, 24)
			TweenService:Create(strip, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { GroupTransparency = 0, Position = rest }):Play()
			task.wait(if #rows > 1 then 1.8 else seconds)
			if shown ~= mine then
				return
			end
			TweenService:Create(strip, TweenInfo.new(0.3), { GroupTransparency = 1, Position = rest - UDim2.fromOffset(0, 24) }):Play()
			task.wait(0.32)
			if shown ~= mine then
				return
			end
			strip.Visible = false
		end
	end)
end

local beats: { [string]: (...any) -> () } = {}
function beats.kit(took: { string }, place: string?)
	local items = {}
	for _, id in took do
		local good = Goods.byId[id]
		table.insert(items, { good.icon, string.upper(good.name), if id == "tip" and place then `{string.upper(place)} +25%` else good.chip })
	end
	Sounds.play("Notify", 0.5)
	showStrip(items, 2.6)
end
function beats.used(id: string)
	local good = Goods.byId[id]
	if id == "plate" then
		Sounds.play("Denied", 0.4)
	end
	showStrip({ { good.icon, string.upper(good.name), good.used } }, 2)
end
function beats.good(id: string, first: boolean)
	local good = Goods.byId[id]
	Notifications.show(if first then `Your crew made something: {good.name}. {good.line} It comes along when you leave.` else `On the shelf: {good.name}. {good.line}`,
		"NEW GOODS")
end
Remotes.Beat.OnClientEvent:Connect(function(kind: string, ...)
	local beat = beats[kind]
	if beat then
		beat(...)
	end
end)

-- ===== The City Map Wall =====
local WALL_NEAR = 90
local OPEN, BUSY, SHUT = Color3.fromRGB(110, 231, 135), Color3.fromRGB(255, 96, 84), Color3.fromRGB(170, 180, 205)
type Wall = { part: BasePart, gui: SurfaceGui, rows: { [string]: { dot: Frame, state: TextLabel } }, you: Frame }
local wall: Wall? = nil

local function wallText(parent: Instance, words: string, size: number, at: UDim2, box: UDim2, color: Color3, align: Enum.TextXAlignment): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
	t.Position, t.Size, t.TextSize = at, box, size
	t.TextColor3, t.Text, t.TextXAlignment = color, words, align
	t.ZIndex = 5
	t.Parent = parent
	return t
end

local function drawWall(part: BasePart): Wall?
	local cityMap = playerGui:FindFirstChild("CityMapGui")
	local art = cityMap and cityMap:FindFirstChild("Art", true)
	if not art then
		return nil
	end
	local g = Instance.new("SurfaceGui")
	g.Name = "CityMapWall"
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 50
	g.LightInfluence = 0
	g.Brightness = 1
	g.MaxDistance = WALL_NEAR + 20
	g.ClipsDescendants = true
	g.Adornee = part
	local w, h = part.Size.X * 50, part.Size.Y * 50
	local back = Instance.new("Frame")
	back.BackgroundColor3, back.BorderSizePixel, back.Size = Color3.fromRGB(16, 24, 58), 0, UDim2.fromScale(1, 1)
	back.Parent = g
	local square = Instance.new("Frame")
	square.Name = "Map"
	square.BackgroundTransparency = 1
	square.ClipsDescendants = true
	square.Size = UDim2.fromOffset(h, h)
	square.Parent = g
	local copy = art:Clone() :: GuiObject
	copy.Size, copy.Position, copy.AnchorPoint = UDim2.fromScale(1, 1), UDim2.new(), Vector2.zero
	copy.Parent = square
	for _, name in { "Pins", "Route" } do
		local extra = copy:FindFirstChild(name)
		if extra then
			extra:ClearAllChildren()
		end
	end
	local function dot(at: UDim2, size: number, color: Color3): Frame
		local d = Instance.new("Frame")
		d.AnchorPoint, d.Position, d.Size = Vector2.new(0.5, 0.5), at, UDim2.fromOffset(size, size)
		d.BackgroundColor3, d.ZIndex = color, 20
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = d
		local rim = Instance.new("UIStroke")
		rim.Color, rim.Thickness = Color3.fromRGB(10, 16, 48), 4
		rim.Parent = d
		d.Parent = square
		return d
	end
	wallText(g, "THE CITY", 62, UDim2.fromOffset(h + 26, 22), UDim2.fromOffset(w - h - 40, 66), GOLD, Enum.TextXAlignment.Left)
	local rows = {}
	for i, robbery in CityConfig.ROBBERIES do
		local where = workspace:FindFirstChild(robbery.markers)
		local anchor = where and where:FindFirstChild("StatusBillboardAnchor")
		local x, y = 0.5, 0.5
		if anchor and anchor:IsA("BasePart") then
			x, y = MapMath.toMap(CityConfig.MAP, anchor.Position.X, anchor.Position.Z)
		end
		local top = 108 + (i - 1) * 98
		wallText(g, string.upper(robbery.name), 42, UDim2.fromOffset(h + 26, top), UDim2.fromOffset(w - h - 40, 46), Color3.new(1, 1, 1), Enum.TextXAlignment.Left)
		local d = dot(UDim2.fromScale(x, y), 30, SHUT)
		d.Visible = anchor ~= nil
		rows[robbery.name] = { dot = d, state = wallText(g, "", 34, UDim2.fromOffset(h + 26, top + 44), UDim2.fromOffset(w - h - 40, 38), SHUT, Enum.TextXAlignment.Left) }
	end
	local you = dot(UDim2.fromScale(0.5, 0.5), 22, Color3.fromRGB(84, 170, 255))
	g.Parent = part
	return { part = part, gui = g, rows = rows, you = you }
end

local function paintWall(w: Wall)
	local tip = player:GetAttribute("TipPlace")
	for name, r in w.rows do
		local now = states:GetAttribute(name .. "State")
		local color, words = OPEN, "OPEN"
		if now == "Active" then
			color, words = BUSY, "BEING ROBBED"
		elseif now == "Cooldown" then
			local left = math.max(0, (tonumber(states:GetAttribute(name .. "CooldownEndsAt")) or 0) - workspace:GetServerTimeNow())
			color, words = SHUT, string.format("SEALED %d:%02d", left // 60, left % 60)
		end
		r.dot.BackgroundColor3 = color
		r.state.TextColor3, r.state.Text = color, if name == tip then words .. "  +25%" else words
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local x, y = MapMath.toMap(CityConfig.MAP, root.Position.X, root.Position.Z)
		w.you.Position = UDim2.fromScale(x, y)
	end
end

-- the nearest wall that stands, one at a time: four hundred frames of map are only worth it up close
local function refreshWall(eye: Vector3)
	local best: BasePart?, near = nil, WALL_NEAR
	for _, plot in tycoons:GetChildren() do
		local purchases = plot:FindFirstChild("Purchases")
		local model = purchases and purchases:FindFirstChild("CityMapWall")
		local part = model and model:FindFirstChild("Map")
		if part and part:IsA("BasePart") and (part.Position - eye).Magnitude < near then
			best, near = part, (part.Position - eye).Magnitude
		end
	end
	if wall and (wall.part ~= best or not wall.gui.Parent) then
		wall.gui:Destroy()
		wall = nil
	end
	if best and not wall then
		wall = drawWall(best)
		local board = best.Parent and best.Parent:FindFirstChild("Board")
		if wall and board and board:IsA("BasePart") and not board:FindFirstChild("MapPrompt") then
			local p = Instance.new("ProximityPrompt")
			p.Name = "MapPrompt"
			p.Style = Enum.ProximityPromptStyle.Custom
			p.ActionText = "CITY MAP"
			p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = 0, 10, false
			p:SetAttribute("PromptLabel", true)
			p.Triggered:Connect(function()
				UI.OpenMap:Fire()
			end)
			p.Parent = board
		end
	end
	if wall then
		paintWall(wall)
	end
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local camera = workspace.CurrentCamera
		if camera then
			local ok, err = pcall(function()
				drawShelves(camera.CFrame.Position)
				refreshWall(camera.CFrame.Position)
			end)
			if not ok then
				warn("[Tycoon] goods: " .. tostring(err))
			end
		end
	end
end)

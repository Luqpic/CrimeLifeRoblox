-- Re-runnable Edit build of StarterGui.CityMapGui (the full map) and StarterGui.MinimapGui (Phase 1, 2026-11-30).
-- The map art is drawn from the place's own parts (developer picker "Drawn from the real roads"): City.Roads,
-- the two highways, every building model's footprint and the six plots, as Frames placed in 0..1 fractions of a
-- square, so one art serves the full map and the minimap at any size. Run from the command bar or execute_luau:
--   require(game.ServerStorage.BuildScripts.BuildCityMapGui)()
-- Layout follows the Claude Design canvas "City Map" (https://claude.ai/artifact/CJr5CqvMLZy1QWQmybDXap).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local UITheme = require(ReplicatedStorage.SharedSystems.UITheme)
local Config = require(ReplicatedStorage.CityMap.Config)
local MapMath = require(ReplicatedStorage.CityMap.MapMath)
local C, F = UITheme.Color, UITheme.Font
local MAP = Config.MAP

local ROAD = Color3.fromRGB(58, 64, 80)
local HIGHWAY = Color3.fromRGB(74, 81, 102)
local BUILDING = Color3.fromRGB(35, 40, 54)
local PLOT = Color3.fromRGB(70, 150, 255)

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end

local function corner(parent: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local function stroke(parent: Instance, color: Color3, thickness: number, transparency: number?)
	new("UIStroke", { Color = color, Thickness = thickness, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

local function text(parent: Instance, name: string, value: string, font: Font, size: number, color: Color3, props: { [string]: any }?): TextLabel
	local label = new("TextLabel", {
		Name = name, Text = value, FontFace = font, TextSize = size, TextColor3 = color,
		BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	for k, v in props or {} do
		(label :: any)[k] = v
	end
	return label
end

-- One footprint as a Frame in 0..1 fractions of the art square.
local function rect(parent: Instance, x: number, z: number, w: number, d: number, rotation: number, color: Color3, z_index: number)
	local fx, fy = MapMath.toMap(MAP, x, z)
	return new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(fx, fy),
		Size = UDim2.fromScale(w / MAP.SPAN, d / MAP.SPAN), Rotation = rotation,
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z_index,
	}, parent)
end

local function buildArt(): Frame
	local art = new("Frame", { Name = "Art", BackgroundColor3 = C.inset, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
	local layers = {}
	for i, name in { "Districts", "Plots", "Roads", "Highways", "Buildings" } do
		layers[name] = new("Folder", { Name = name }, art)
	end
	local counts = { roads = 0, districts = 0, highways = 0, buildings = 0 }
	local city = workspace.Map.City
	for _, part in city.Roads:GetDescendants() do
		if part:IsA("BasePart") and part.Size.X * part.Size.Z > 150 then
			local x, z, w, d, r = MapMath.footprint(part.CFrame, part.Size)
			if x and w > 200 and d > 200 then
				rect(layers.Districts, x, z, w, d, r, C.panel, 1)
				counts.districts += 1
			elseif x and w > 2 and d > 2 then
				rect(layers.Roads, x, z, w, d, r, ROAD, 3)
				counts.roads += 1
			end
		end
	end
	for _, highway in { workspace.Map.Roads.CityHighway1, workspace.Map.Roads.Highway2 } do
		for _, part in highway:GetDescendants() do
			if part:IsA("BasePart") and part.Size.X * part.Size.Z > 400 and part.Size.Y < 6 then
				local x, z, w, d, r = MapMath.footprint(part.CFrame, part.Size)
				if x and w > 6 and d > 6 then
					rect(layers.Highways, x, z, w, d, r, HIGHWAY, 4)
					counts.highways += 1
				end
			end
		end
	end
	for _, area in { "LowerCity", "UpperCity", "Hood" } do
		for _, building in city.Buildings[area]:GetChildren() do
			if building:IsA("Model") then
				local cf, size = building:GetBoundingBox()
				local x, z, w, d, r = MapMath.footprint(cf, size)
				if x then
					rect(layers.Buildings, x, z, w, d, r, BUILDING, 5)
					counts.buildings += 1
				end
			end
		end
	end
	for _, plot in workspace.Plots:GetChildren() do
		if plot:IsA("BasePart") then
			local frame = rect(layers.Plots, plot.Position.X, plot.Position.Z, plot.Size.X, plot.Size.Z, 0, PLOT, 2)
			frame.Name = plot.Name
			frame.BackgroundTransparency = 0.94
			stroke(frame, PLOT, 1.5, 0.55)
		end
	end
	art:SetAttribute("Counts", string.format("roads %d, districts %d, highways %d, buildings %d", counts.roads, counts.districts, counts.highways, counts.buildings))
	new("Frame", { Name = "Route", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, art)
	new("Frame", { Name = "Pins", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 8 }, art)
	return art
end

return function()
	for _, name in { "CityMapGui", "MinimapGui" } do
		local old = StarterGui:FindFirstChild(name)
		if old then
			-- Keep the controller script across rebuilds.
			local controller = old:FindFirstChild("CityMapController")
			if controller then
				controller.Parent = ReplicatedStorage
			end
			old:Destroy()
		end
	end

	-------------------------------------------------------------------- full map
	local gui = new("ScreenGui", {
		Name = "CityMapGui", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, DisplayOrder = 20,
	})
	local panel = new("Frame", {
		Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1200, 660), BackgroundColor3 = C.deep, BackgroundTransparency = 0.18, Visible = false,
	}, gui)
	corner(panel, 18)
	stroke(panel, C.line, 1.5)
	new("UIScale", { Name = "Pop" }, panel)

	-- A CanvasGroup, not a Frame (2026-11-30, developer: "The map corners are poking out its pointy corners over the
	-- map"): ClipsDescendants clips to the square box, so the square map art drew past the rounded corner. A
	-- CanvasGroup clips its children to its UICorner.
	local mapFrame = new("CanvasGroup", {
		Name = "MapFrame", Position = UDim2.fromOffset(20, 20), Size = UDim2.fromOffset(620, 620),
		BackgroundColor3 = C.inset, ClipsDescendants = true,
	}, panel)
	corner(mapFrame, 14)
	stroke(mapFrame, C.line, 2)
	local art = buildArt()
	art.Parent = mapFrame
	text(mapFrame, "North", "N", F.Display, 14, C.muted, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(20, 18), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9 })

	local side = new("Frame", { Name = "Side", BackgroundTransparency = 1, Position = UDim2.fromOffset(670, 24), Size = UDim2.fromOffset(510, 612) }, panel)
	text(side, "Title", "CITY MAP", F.Display, 34, C.white, { Size = UDim2.fromOffset(400, 44) })
	local donorClose = StarterGui.CrateGui.Panel.Select:FindFirstChild("Close")
	local close = donorClose:Clone()
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, 0, 0, 2)
	close.Parent = side
	text(side, "RobberiesHeading", "ROBBERIES", F.UI, 13, C.muted, { Position = UDim2.fromOffset(0, 62), Size = UDim2.fromOffset(300, 16) })

	local list = new("Frame", { Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 86), Size = UDim2.fromOffset(510, 5 * 58 + 4 * 8) }, side)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for order, robbery in Config.ROBBERIES do
		local row = new("Frame", { Name = robbery.name, LayoutOrder = order, Size = UDim2.fromOffset(510, 58), BackgroundColor3 = C.raised }, list)
		corner(row, 12)
		stroke(row, C.line, 1.5)
		new("Frame", { Name = "Logo", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(40, 40) }, row)
		text(row, "Name", robbery.name, F.Display, 17, C.white, { Position = UDim2.fromOffset(62, 9), Size = UDim2.fromOffset(200, 20) })
		text(row, "State", "OPEN", F.UI, 13, C.accent, { Position = UDim2.fromOffset(62, 31), Size = UDim2.fromOffset(200, 16) })
		text(row, "Distance", "", F.UI, 14, C.muted, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -124, 0.5, 0), Size = UDim2.fromOffset(110, 18), TextXAlignment = Enum.TextXAlignment.Right })
		local button = new("TextButton", {
			Name = "Route", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(104, 40),
			BackgroundColor3 = C.accent, BackgroundTransparency = 1, Text = "ROUTE", FontFace = F.Display, TextSize = 14, TextColor3 = C.accent, AutoButtonColor = false,
		}, row)
		corner(button, 10)
		stroke(button, C.accent, 2)
	end

	text(side, "PeopleHeading", "PEOPLE", F.UI, 13, C.muted, { Position = UDim2.fromOffset(0, 418), Size = UDim2.fromOffset(300, 16) })
	local people = new("Frame", { Name = "People", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 442), Size = UDim2.fromOffset(510, 36) }, side)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, people)
	for order, chip in { { "Quests", "Quest givers  6" }, { "Supplier", "Illegal Supplier" }, { "Friends", "Friends here  0" } } do
		local frame = new("TextLabel", {
			Name = chip[1], LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34),
			BackgroundColor3 = C.raised, Text = chip[2], FontFace = F.UI, TextSize = 14, TextColor3 = C.white,
		}, people)
		corner(frame, 17)
		stroke(frame, C.line, 1)
		new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, frame)
	end
	text(side, "Legend", "Ring colour: open, being robbed, sealed (time left). Your plot is outlined in blue.", F.UI, 13, C.muted,
		{ Position = UDim2.fromOffset(0, 556), Size = UDim2.fromOffset(510, 18), TextWrapped = true })
	text(side, "Hint", "M or the minimap to close. Tap a robbery, a tag or ROUTE to set a route.", F.UI, 13, C.muted,
		{ Position = UDim2.fromOffset(0, 580), Size = UDim2.fromOffset(510, 18), TextWrapped = true })

	-- Pin templates, cloned by the controller. A hidden Frame, not a Folder: a Folder does not hide GUI children, and the
	-- templates showed cut off at the screen's top-left corner in Edit and Play (2026-11-30).
	local templates = new("Frame", { Name = "Templates", Visible = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0) }, gui)
	local tag = new("TextButton", {
		Name = "TagPin", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(52, 20), BackgroundColor3 = C.deep,
		Text = "LV 1", FontFace = F.UI, TextSize = 11, TextColor3 = C.gold, AutoButtonColor = false, ZIndex = 9,
	}, templates)
	corner(tag, 6)
	stroke(tag, C.gold, 1.5)
	local friend = new("ImageLabel", {
		Name = "FriendPin", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(44, 53, 80),
		Image = "", ZIndex = 10,
	}, templates)
	corner(friend, 14)
	stroke(friend, Color3.fromRGB(70, 150, 255), 2.5)
	local robbery = new("TextButton", {
		Name = "RobberyPin", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1,
		Text = "", AutoButtonColor = false, ZIndex = 11,
	}, templates)
	text(robbery, "Label", "", F.UI, 11, C.white, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(120, 14),
		TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.3, ZIndex = 12,
	})
	local you = text(templates, "YouPin", "\u{25B2}", F.Display, 20, C.white, {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(24, 24), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 13,
	})
	stroke(you, C.deep, 1.5)
	you:FindFirstChildOfClass("UIStroke").ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	gui.Parent = StarterGui

	-------------------------------------------------------------------- minimap
	local mini = new("ScreenGui", {
		Name = "MinimapGui", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, DisplayOrder = 5,
	})
	new("UIScale", { Name = "OptOut", Scale = 1 }, mini) -- UIScaleController skips a ScreenGui that has a UIScale
	-- Bottom left above the cash display (the notification stack owns the bottom right); the controller places and
	-- scales it. Its UIScale sits on the frame, so UIScaleController leaves it alone and it scales about its anchor.
	-- Authored where Play puts it at the HUD's full scale (2026-11-30, Edit matches Play): its bottom 10 px above the
	-- cash display (x 115, top 95 from the bottom), so in Edit it no longer covers the button column.
	-- A CanvasGroup, not a Frame (2026-11-30, developer: "The map corners are poking out its pointy corners over the
	-- map"): ClipsDescendants clips to the square box, so the square map art drew past the rounded corner. A
	-- CanvasGroup clips its children to its UICorner.
	local frame = new("CanvasGroup", {
		Name = "Minimap", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 115, 1, -105), Size = UDim2.fromOffset(220, 220),
		BackgroundColor3 = C.inset, ClipsDescendants = true,
	}, mini)
	new("UIScale", {}, frame)
	corner(frame, 12)
	stroke(frame, C.line, 2)
	local miniArt = art:Clone()
	miniArt.Size = UDim2.fromOffset(1373, 1373)
	-- centred on the first plot new players get (Config.PLOT_ORDER[1]) so Edit shows what Play shows at spawn
	local firstPlot = workspace:FindFirstChild(Config.PLOT_ORDER[1], true)
	if firstPlot and firstPlot:IsA("BasePart") then
		local fx, fy = MapMath.toMap(MAP, firstPlot.Position.X, firstPlot.Position.Z)
		miniArt.Position = UDim2.fromOffset(110 - fx * 1373, 110 - fy * 1373)
	end
	miniArt.Parent = frame
	text(frame, "North", "N", F.Display, 12, C.muted, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(16, 14), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 20 })
	local hint = text(frame, "Hint", "MAP  M", F.UI, 12, Color3.fromRGB(201, 206, 218), {
		Position = UDim2.new(0, 8, 1, -28), Size = UDim2.fromOffset(64, 20), BackgroundColor3 = C.deep, BackgroundTransparency = 0.15,
		TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 20,
	})
	corner(hint, 6)
	local edge = robbery:Clone()
	edge.Name = "Edge"
	edge.Visible = false
	edge.ZIndex = 19
	edge.Parent = frame
	local miniYou = you:Clone()
	miniYou.Name = "You"
	miniYou.Position = UDim2.fromScale(0.5, 0.5)
	miniYou.Parent = frame
	new("TextButton", { Name = "Open", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 30 }, frame)
	mini.Parent = StarterGui

	local controller = ReplicatedStorage:FindFirstChild("CityMapController")
	if controller then
		controller.Parent = gui
	end
	return art:GetAttribute("Counts")
end

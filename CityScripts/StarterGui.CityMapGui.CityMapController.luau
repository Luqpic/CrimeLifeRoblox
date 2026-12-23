--!strict
-- City map and minimap (Phase 1, 2026-11-30; [[2026-11-30 Phase 1 First Minute]], design "City Map" on Claude Design).
-- Full map on M or a tap on the minimap; the minimap always on the HUD (bottom left above the cash, top right on touch
-- so it clears the jump button). Pins: each robbery wears its own overhead badge (cloned from its StatusBillboard, the
-- ring sprite following Idle / Active / Cooldown like the badge), quest givers and the supplier their name tags,
-- friends their profile picture (developer: "use the logos corresponding to teh overheadGUIs ... for friends, use
-- their profile picture"). A route (server path) draws on both maps and points the world arrow (GuideArrow) at its
-- goal, clears on arrival, and is set by itself while the first-score guide asks for SlowFoods.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("CityMap"):WaitForChild("Config"))
local MapMath = require(ReplicatedStorage.CityMap:WaitForChild("MapMath"))
local UITheme = require(ReplicatedStorage:WaitForChild("SharedSystems"):WaitForChild("UITheme"))
local Panels = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Panels"))
local Effects = require(ReplicatedStorage.UI:WaitForChild("Effects"))
local Sounds = require(ReplicatedStorage.UI:WaitForChild("Sounds"))
local Kit = require(ReplicatedStorage.UI:WaitForChild("Kit"))
local HudLayout = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("HudLayout"))
local MenuFovBlur = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("MenuFovBlur"))
local SMALL_SCREEN = require(ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("Constants")).UI_SMALL_SCREEN_THRESHOLD

local player = Players.LocalPlayer
local C = UITheme.Color
local MAP = Config.MAP
local remotes = ReplicatedStorage.CityMap:WaitForChild("Remotes")
local requestRoute = remotes:WaitForChild("RequestRoute") :: RemoteFunction
local latest = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("LocationState")

local gui = script.Parent
local panel = gui:WaitForChild("Panel") :: Frame
local mapArt = panel:WaitForChild("MapFrame"):WaitForChild("Art") :: Frame
local side = panel:WaitForChild("Side")
local list = side:WaitForChild("List")
local friendsChip = side:WaitForChild("People"):WaitForChild("Friends") :: TextLabel
local templates = gui:WaitForChild("Templates")

local miniGui = player:WaitForChild("PlayerGui"):WaitForChild("MinimapGui") :: ScreenGui
local mini = miniGui:WaitForChild("Minimap") :: Frame
local miniScale = mini:WaitForChild("UIScale") :: UIScale
local miniArt = mini:WaitForChild("Art") :: Frame
local miniYou = mini:WaitForChild("You") :: TextLabel
local edge = mini:WaitForChild("Edge") :: GuiButton
local MINI_SIZE = 220
-- Phones and tablets (2026-12-01, developer: "I don't want to crowd the screen ... mobile and tablet players"; picker
-- "Smaller minimap"): the minimap is a small circle top right; a tap opens the city map, so its MAP M hint is hidden and
-- the route's edge marker rides the circle, not the square.
local miniRound = false
local MINI_TOUCH_SCALE = 0.5
local MINI_ART = miniArt.Size.X.Offset -- px for the whole map square in the minimap (0.44 px a stud)

local STATE_IMAGE = { Idle = UITheme.Assets.StatusIdle, Active = UITheme.Assets.StatusActive, Cooldown = UITheme.Assets.StatusCooldown }
local STATE_COLOR = { Idle = C.accent, Active = C.danger, Cooldown = C.muted }

local function fraction(position: Vector3): UDim2
	local fx, fy = MapMath.toMap(MAP, position.X, position.Z)
	return UDim2.fromScale(fx, fy)
end

-------------------------------------------------------------------------------------------- pins
type RobberyPin = { name: string, anchor: BasePart, pins: { GuiButton }, row: Frame }
local robberies: { RobberyPin } = {}
local routeTo: (id: string) -> ()

local function badgeClone(markersName: string): Frame?
	local markers = workspace:WaitForChild(markersName, 20)
	local anchor = markers and markers:WaitForChild("StatusBillboardAnchor", 20)
	local billboard = anchor and anchor:WaitForChild("StatusBillboard", 20)
	local badge = billboard and billboard:WaitForChild("Badge", 20)
	if not badge then
		return nil
	end
	local copy = badge:Clone()
	copy.AnchorPoint = Vector2.new(0, 0)
	copy.Position = UDim2.fromScale(0, 0)
	copy.Size = UDim2.fromScale(1, 1)
	return copy
end

local function robberyPin(parent: Instance, robbery, anchor: BasePart, badge: Frame, labelled: boolean): GuiButton
	local pin = (templates:WaitForChild("RobberyPin") :: GuiButton):Clone()
	pin.Name = robbery.name
	pin.Position = fraction(anchor.Position)
	badge.Parent = pin
	local label = pin:FindFirstChild("Label") :: TextLabel
	label.Visible = labelled
	label.Text = string.upper(robbery.name)
	pin.Parent = parent
	pin.Activated:Connect(function()
		routeTo("robbery:" .. robbery.name)
	end)
	return pin
end

for order, robbery in Config.ROBBERIES do
	task.spawn(function()
		local markers = workspace:WaitForChild(robbery.markers, 20)
		local anchor = markers and markers:WaitForChild("StatusBillboardAnchor", 20)
		local forMap, forMini, forRow = badgeClone(robbery.markers), badgeClone(robbery.markers), badgeClone(robbery.markers)
		if not (anchor and anchor:IsA("BasePart") and forMap and forMini and forRow) then
			return
		end
		local row = list:WaitForChild(robbery.name) :: Frame
		forRow.Parent = row:WaitForChild("Logo")
		local entry = {
			name = robbery.name, anchor = anchor, row = row,
			pins = { robberyPin(mapArt.Pins, robbery, anchor, forMap, true), robberyPin(miniArt.Pins, robbery, anchor, forMini, false) },
		}
		table.insert(robberies, entry)
		local button = row:WaitForChild("Route") :: TextButton
		Effects.bind(button)
		button.Activated:Connect(function()
			routeTo("robbery:" .. robbery.name)
		end)
	end)
end

-- 2026-12-01 (GUI icons): a tag leads with its Flow icon (UI.Icons, quest giver or supplier), the words padded right of
-- it; hovering the tag plays the icon's move (UI.IconFx through IconFxBinder).
local IconFx = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("IconFx"))
local TAG_ICON = 16
local function tagPin(parent: Instance, text: string, color: Color3, position: Vector3, id: string, iconName: string): TextButton
	local pin = (templates:WaitForChild("TagPin") :: TextButton):Clone()
	pin.Text = text
	pin.TextColor3 = color
	local stroke = pin:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = color
	end
	pin.Size = UDim2.fromOffset(math.max(52, #text * 8 + 14) + TAG_ICON + 2, 20)
	local pinPad = pin:FindFirstChildWhichIsA("UIPadding")
	IconFx.place(pin, iconName, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 2 - (if pinPad then pinPad.PaddingLeft.Offset else 0), 0.5, 0),
		Size = UDim2.fromOffset(TAG_ICON, TAG_ICON),
		ZIndex = pin.ZIndex + 2,
	})
	-- the words show through the kit's KitText mirror when the pin is skinned, else the pin's own text
	local words = pin:FindFirstChild("KitText") or pin
	local wordsPad = words:FindFirstChildWhichIsA("UIPadding")
	if wordsPad then
		wordsPad.PaddingLeft += UDim.new(0, TAG_ICON + 2)
	end
	pin.Position = fraction(position)
	pin.Parent = parent
	pin.Activated:Connect(function()
		routeTo(id)
	end)
	return pin
end

-- The gangs' turfs (crew phase B7, 2026-12-07, in place of the quest givers; ReplicatedStorage.Crew.Turfs from
-- Crew.TurfService): a pin each with the gang's name in red, the holder's in gold, YOUR TURF in green; a tap routes there.
-- The skull while the gang holds it, the holder's head once a player does (2026-12-08; colours from Crew.TurfLook, the
-- turf's look in the world).
local TurfLook = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("TurfLook"))
task.spawn(function()
	local turfs = ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Turfs", 60)
	for _, info in (if turfs then turfs:GetChildren() else {}) do
		local center = info:GetAttribute("Center")
		if typeof(center) ~= "Vector3" then
			continue
		end
		local pins: { TextButton } = {}
		local function paint()
			for _, pin in pins do
				pin:Destroy()
			end
			table.clear(pins)
			local ownerId = tonumber(info:GetAttribute("OwnerId")) or 0
			local text = if ownerId == player.UserId then "YOUR TURF"
				elseif ownerId ~= 0 then string.upper(tostring(info:GetAttribute("OwnerName")))
				else tostring(info:GetAttribute("Name"))
			local color = TurfLook.COLOR[TurfLook.side(ownerId, player.UserId)]
			for _, art in { mapArt, miniArt } do
				local pin = tagPin(art.Pins, text, color, center, "turf:" .. info.Name, "Skull")
				local icon = pin:FindFirstChild("Icon")
				if ownerId ~= 0 and icon and icon:IsA("ImageLabel") then
					-- the head: a ringed bubble a little bigger than the tag, so a face reads at map size
					icon.Image = TurfLook.headshot(ownerId)
					icon.ScaleType = Enum.ScaleType.Crop
					icon.Size = UDim2.fromOffset(TAG_ICON + 8, TAG_ICON + 8)
					icon.Position -= UDim2.fromOffset(6, 0)
					icon.BackgroundColor3 = C.panel
					icon.BackgroundTransparency = 0
					local round = Instance.new("UICorner")
					round.CornerRadius = UDim.new(1, 0)
					round.Parent = icon
					local ring = Instance.new("UIStroke")
					ring.Color = color
					ring.Thickness = 1.5
					ring.Parent = icon
				end
				table.insert(pins, pin)
			end
		end
		paint()
		info:GetAttributeChangedSignal("OwnerId"):Connect(paint)
	end
end)

-- The supplier's plate reads "ILLEGAL SUPPLIER": the tag is SUPPLIER (Claude's ruling: a full name does not fit a map tag).
task.spawn(function()
	local supplier = workspace:WaitForChild("Illegal Supplier", 20)
	if supplier and supplier:IsA("Model") then
		for _, art in { mapArt, miniArt } do
			tagPin(art.Pins, "SUPPLIER", C.white, supplier:GetPivot().Position, "supplier", "Supplier")
		end
	end
end)

-- Tags never overlap a robbery's pin or name, or each other (GUI rule: no overlapping text): worked out in the art's
-- own pixels for each map size, then each tag that collides is nudged down, up, further down... until clear.
type Box = { x: number, y: number, w: number, h: number }
local function hits(a: Box, b: Box): boolean
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end
local function declutter(art: Frame, artPx: number, labelled: boolean)
	local fixed: { Box } = {}
	local tags = {}
	for _, pin in art.Pins:GetChildren() do
		if pin:IsA("GuiObject") and pin.Name ~= "YouPin" then
			local px, py = pin.Position.X.Scale * artPx, pin.Position.Y.Scale * artPx
			local w, h = pin.Size.X.Offset, pin.Size.Y.Offset
			if pin.Name == "TagPin" then
				table.insert(tags, pin)
			elseif pin:FindFirstChild("Label") then
				table.insert(fixed, { x = px - w / 2, y = py - h / 2, w = w, h = h })
				if labelled then
					table.insert(fixed, { x = px - 60, y = py + h / 2 + 2, w = 120, h = 14 })
				end
			end
		end
	end
	for _, tag in tags do
		local px, py = tag.Position.X.Scale * artPx, tag.Position.Y.Scale * artPx
		local w, h = tag.Size.X.Offset, tag.Size.Y.Offset
		for _, dy in { 0, 24, -24, 48, -48, 72, -72 } do
			local box = { x = px - w / 2, y = py - h / 2 + dy, w = w, h = h }
			local clear = true
			for _, other in fixed do
				if hits(box, other) then
					clear = false
					break
				end
			end
			if clear then
				tag.Position = UDim2.new(tag.Position.X.Scale, 0, tag.Position.Y.Scale, dy)
				table.insert(fixed, box)
				break
			end
		end
	end
end
task.delay(6, function() -- after the pins have arrived (they wait on streamed markers)
	declutter(mapArt, 620, true)
	declutter(miniArt, MINI_ART, false)
end)

-- Your plot: outlined in blue on both maps.
local function showPlot()
	local mine = player:GetAttribute("Plot")
	for _, art in { mapArt, miniArt } do
		for _, plot in art:WaitForChild("Plots"):GetChildren() do
			if plot:IsA("Frame") then
				local isMine = plot.Name == mine
				plot.BackgroundTransparency = if isMine then 0.82 else 0.94
				local stroke = plot:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Transparency = if isMine then 0 else 0.55
					stroke.Thickness = if isMine then 2.5 else 1.5
				end
			end
		end
	end
end
player:GetAttributeChangedSignal("Plot"):Connect(showPlot)
showPlot()

-- You: an arrow at your position, turned to where the camera looks (north up).
local mapYou = (templates:WaitForChild("YouPin") :: TextLabel):Clone()
mapYou.Parent = mapArt.Pins

-- Friends: their profile picture, at the position the server publishes (MapPos).
type FriendPins = { map: ImageLabel, mini: ImageLabel }
local friends: { [Player]: FriendPins } = {}
local friendCheck: { [number]: boolean } = {}
local function isFriend(other: Player): boolean
	if friendCheck[other.UserId] == nil then
		local ok, result = pcall(function()
			return player:IsFriendsWith(other.UserId)
		end)
		friendCheck[other.UserId] = ok and result == true
	end
	return friendCheck[other.UserId]
end
local function addFriend(other: Player)
	if other == player or friends[other] or not isFriend(other) then
		return
	end
	local function make(parent: Instance): ImageLabel
		local pin = (templates:WaitForChild("FriendPin") :: ImageLabel):Clone()
		pin.Name = other.Name
		pin.Image = `rbxthumb://type=AvatarHeadShot&id={other.UserId}&w=48&h=48`
		pin.Visible = false
		pin.Parent = parent
		return pin
	end
	friends[other] = { map = make(mapArt.Pins), mini = make(miniArt.Pins) }
end
Players.PlayerAdded:Connect(function(other)
	task.spawn(addFriend, other)
end)
Players.PlayerRemoving:Connect(function(other)
	local pins = friends[other]
	if pins then
		pins.map:Destroy()
		pins.mini:Destroy()
		friends[other] = nil
	end
end)
for _, other in Players:GetPlayers() do
	task.spawn(addFriend, other)
end

-------------------------------------------------------------------------------------------- route
-- `next`: the point you are heading for. The route is live (2026-12-01, developer: "Map is not updated real time"):
-- the line starts at you every frame, the part behind you is gone, and straying off it asks for a new route.
type Route = { id: string, goal: Vector3, points: { Vector3 }, at: number, next: number }
local route: Route? = nil
local asking = false
local head: { [string]: Frame } = {} -- the live segment from you to `next`, one per map
local OFF_ROUTE = 45 -- studs from the route before it is asked again
local lastReroute = -math.huge

-- The world arrow (StarterPlayerScripts.GuideArrow, OBT's guide beam in lime since 2026-11-30) points at the player
-- attribute GuidePoint: the route's goal while a route is set.
-- The edge marker's badge follows the routed robbery: forget it when the route changes (clearDrawn, a new target).
local function resetEdge()
	for _, child in edge:GetChildren() do
		if child.Name == "Badge" then
			child:Destroy()
		end
	end
end
local function clearLines()
	for _, art in { mapArt, miniArt } do
		art.Route:ClearAllChildren()
	end
end
local function clearDrawn()
	clearLines()
	player:SetAttribute("GuidePoint", nil)
	edge.Visible = false
	resetEdge()
end

local function placeLine(line: Frame, a: Vector3, b: Vector3, thickness: number)
	local ax, ay = MapMath.toMap(MAP, a.X, a.Z)
	local bx, by = MapMath.toMap(MAP, b.X, b.Z)
	local length = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
	line.Visible = length > 0
	line.Position = UDim2.fromScale((ax + bx) / 2, (ay + by) / 2)
	line.Size = UDim2.new(length, thickness, 0, thickness) -- the art is square, so x fractions measure both ways
	line.Rotation = math.deg(math.atan2(by - ay, bx - ax))
end

local function drawLine(parent: Instance, a: Vector3, b: Vector3, thickness: number): Frame
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BackgroundColor3 = C.accent
	line.BorderSizePixel = 0
	line.ZIndex = 7
	placeLine(line, a, b, thickness)
	line.Parent = parent
	return line
end

-- The route from `next` on; the head (you to `next`) is placed every frame. 2026-12-01 (developer: "The icons in the map
-- is flickering too"): a redraw as you pass each point only swaps the lines. It used to clear everything: the edge marker
-- hid and its badge was destroyed (re-made a quarter second later), and GuidePoint went nil and back (the world arrow).
local function drawRoute()
	clearLines()
	if not route then
		clearDrawn()
		return
	end
	local points = route.points
	for i = route.next, #points - 1 do
		drawLine(mapArt.Route, points[i], points[i + 1], 4)
		drawLine(miniArt.Route, points[i], points[i + 1], 6)
	end
	local target = points[route.next]
	head.map = drawLine(mapArt.Route, target, target, 4)
	head.mini = drawLine(miniArt.Route, target, target, 6)
	player:SetAttribute("GuidePoint", route.goal)
end

local function setRowStates()
	for _, entry in robberies do
		local button = entry.row:FindFirstChild("Route") :: TextButton
		local active = route ~= nil and route.id == "robbery:" .. entry.name
		button.Text = if active then "ROUTE SET" else "ROUTE"
		button.BackgroundTransparency = if active then 0 else 1
		button.TextColor3 = if active then C.deep else C.accent
		local stroke = entry.row:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if active then C.accent else C.line
		end
	end
end

local function clearRoute()
	route = nil
	clearDrawn()
	setRowStates()
end

-- `reroute`: the same target asked again because you left the route (never clears it).
local function ask(id: string, quiet: boolean, reroute: boolean?)
	if asking then
		return
	end
	if route and route.id == id and not reroute then
		clearRoute() -- a second tap on the same target clears it
		return
	end
	asking = true
	local ok, answer = pcall(function()
		return requestRoute:InvokeServer(id)
	end)
	asking = false
	if ok and typeof(answer) == "table" and typeof(answer.points) == "table" and #answer.points >= 2 then
		if not (route and route.id == id) then
			resetEdge() -- a new target: its own badge on the edge marker
		end
		route = { id = id, goal = answer.goal, points = answer.points, at = 1, next = 1 }
		drawRoute()
		setRowStates()
		if not quiet then
			Sounds.click():Play()
		end
	elseif not quiet then
		Sounds.denied():Play()
	end
end
routeTo = function(id: string)
	ask(id, false)
end

-------------------------------------------------------------------------------------------- open / close
local isOpen = false
local function close()
	if not isOpen then
		return
	end
	isOpen = false
	panel.Visible = false
	Panels.closed("CityMap")
	MenuFovBlur.close()
end
local function open()
	if isOpen then
		return
	end
	isOpen = true
	declutter(mapArt, 620, true)
	declutter(miniArt, MINI_ART, false)
	MenuFovBlur.open()
	Panels.opened("CityMap", close)
	panel.Visible = true -- pop and fade in: UI.Transitions (bound below)
end
-- Pop and fade (2026-11-30, picker "Pop and fade"): the map grows and fades in, shrinks and fades out. The minimap
-- leaves with the whole HUD while a panel is up (UI.Panels, 2026-12-01).
do
	local Transitions = require(ReplicatedStorage.UI:WaitForChild("Transitions"))
	Transitions.bindFrame(panel, { pop = panel }) -- drives the panel's Pop UIScale
end
local function toggle()
	if isOpen then
		close()
	else
		open()
	end
end
local closeButton = side:WaitForChild("Close") :: GuiButton
Effects.bindClose(closeButton)
closeButton.Activated:Connect(close)
local openButton = mini:WaitForChild("Open") :: GuiButton
openButton.Activated:Connect(toggle)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.M then
		toggle()
	end
end)

ReplicatedStorage.UI:WaitForChild("OpenMap").Event:Connect(open) -- (the City Map Wall, TycoonGoods)

-- The minimap: hidden while any full panel is open. Mouse and gamepad: bottom left, just above the cash display and at
-- the HUD's own scale (Custom Inventory's ClusterScale, at least 0.75 so pins stay readable); the bottom right is the
-- notification stack's (NotificationController) and nothing may overlap. Touch: top right at 0.6, clear of the jump
-- button and the thumbstick.
local panelOpen = false
local cashDisplay: GuiObject? = nil
local clusterScale: UIScale? = nil
task.spawn(function()
	local inventory = player.PlayerGui:WaitForChild("Custom Inventory", 30)
	cashDisplay = inventory and inventory:WaitForChild("cashDisplay", 30) :: GuiObject?
	clusterScale = inventory and inventory:FindFirstChild("ClusterScale") :: UIScale?
end)
local function placeMinimap()
	if Panels.hudAway() then
		return -- UI.Panels has it away with the HUD (it follows the cash display, which is sliding too)
	end
	-- (Studio only: player attribute DebugTouchLayout shows the touch layout on a mouse, as HudTouchLayout does)
	local touch = HudLayout.isTouch()
	miniRound = touch
	local corner = mini:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = if touch then UDim.new(0.5, 0) else UDim.new(0, 12)
	end
	local hint = mini:FindFirstChild("Hint")
	if hint and hint:IsA("GuiObject") then
		hint.Visible = not touch
	end
	local north = mini:FindFirstChild("North")
	if north and north:IsA("GuiObject") then
		-- the square's top right corner is outside the circle: N sits at the top centre
		north.AnchorPoint = if touch then Vector2.new(0.5, 0) else Vector2.new(1, 0)
		north.Position = if touch then UDim2.new(0.5, 0, 0, 6) else UDim2.new(1, -8, 0, 6)
	end
	-- UI 2.0 (2026-12-19, boards 03 and 04): top right on every device, the corner players look for (UI.HudLayout)
	if touch then
		miniScale.Scale = MINI_TOUCH_SCALE
	else
		miniScale.Scale = HudLayout.minimapSide() / 220 -- (UI 2.1: with the HUD at 0.85 of it, down to 110 px on small windows)
	end
	HudLayout.place(mini, HudLayout.minimap())
	-- 2026-12-01 (developer: "the map also doesn't have the outline"): the kit's dark rim at the HUD buttons' weight
	-- on screen, square or round (the old 2 px grey stroke read as no outline)
	local rim = mini:FindFirstChildOfClass("UIStroke")
	if rim then
		rim.Color = Color3.fromRGB(11, 10, 23) -- the comic ink (2026-12-23)
		rim.Transparency = 0
		rim.Thickness = Kit.SLICE_SCALE * 20 * Kit.hudScale() / math.max(miniScale.Scale, 0.05)
	end
end
Panels.onChanged(function(name: string?)
	panelOpen = name ~= nil
	placeMinimap()
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placeMinimap)
HudLayout.changed:Connect(placeMinimap)
player:GetAttributeChangedSignal("DebugTouchLayout"):Connect(placeMinimap)
local function bindCamera()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(placeMinimap)
	end
	placeMinimap()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
bindCamera()

-------------------------------------------------------------------------------------------- update loop
local function stateOf(name: string): (string, number?)
	local state = latest:GetAttribute(name .. "State")
	local ends = if state == "Cooldown" then latest:GetAttribute(name .. "CooldownEndsAt") else latest:GetAttribute(name .. "EndsAt")
	return (if typeof(state) == "string" then state else "Idle"), (if typeof(ends) == "number" then ends else nil)
end

local function clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local lastSlow = 0
RunService.RenderStepped:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	if not (root and root:IsA("BasePart")) then
		return
	end
	local position = root.Position
	local fx, fy = MapMath.toMap(MAP, position.X, position.Z)
	-- Minimap: keep the art centred on you.
	miniArt.Position = UDim2.fromOffset(MINI_SIZE / 2 - fx * MINI_ART, MINI_SIZE / 2 - fy * MINI_ART)
	local look = if camera then camera.CFrame.LookVector else root.CFrame.LookVector
	local heading = math.deg(math.atan2(look.X, -look.Z))
	miniYou.Rotation = heading
	mapYou.Rotation = heading
	mapYou.Position = UDim2.fromScale(fx, fy)

	-- Route: progress, arrival, the off-map edge marker.
	if route then
		local points = route.points
		local nearest, best = route.at, math.huge
		for i = route.at, math.min(#points, route.at + 12) do
			local d = MapMath.flat(points[i], position)
			if d < best then
				best, nearest = d, i
			end
		end
		route.at = nearest
		-- past the nearest point (along the route) means heading for the one after it
		local nextIndex = nearest
		if nearest < #points then
			local along = points[nearest + 1] - points[nearest]
			if (position - points[nearest]):Dot(along) > 0 then
				nextIndex = nearest + 1
			end
		end
		if nextIndex ~= route.next then
			route.next = nextIndex
			drawRoute()
		end
		if head.map and head.mini then
			placeLine(head.map, position, points[route.next], 4)
			placeLine(head.mini, position, points[route.next], 6)
		end
		-- off the route: flat distance to the segment you are on (points can be far apart on a long straight)
		local a = points[math.max(1, route.next - 1)]
		local b = points[route.next]
		local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local ap = Vector3.new(position.X - a.X, 0, position.Z - a.Z)
		local t = if ab.Magnitude > 0 then math.clamp(ap:Dot(ab) / ab:Dot(ab), 0, 1) else 0
		local off = (ap - ab * t).Magnitude
		if off > OFF_ROUTE and not asking and os.clock() - lastReroute > 3 then
			lastReroute = os.clock()
			task.spawn(ask, route.id, true, true)
		end
		if MapMath.flat(route.goal, position) <= Config.ROUTE.ARRIVE then
			clearRoute()
		else
			local gx, gy = MapMath.toMap(MAP, route.goal.X, route.goal.Z)
			local dx, dy = (gx - fx) * MINI_ART, (gy - fy) * MINI_ART
			local half = MINI_SIZE / 2 - (if miniRound then 22 else 16)
			local far = if miniRound then math.sqrt(dx * dx + dy * dy) else math.max(math.abs(dx), math.abs(dy))
			local outside = far > half
			edge.Visible = outside
			if outside then
				local k = half / far
				edge.Position = UDim2.fromOffset(MINI_SIZE / 2 + dx * k, MINI_SIZE / 2 + dy * k)
			end
		end
	end

	local now = os.clock()
	if now - lastSlow < 0.25 then
		return
	end
	lastSlow = now
	placeMinimap()
	-- Robbery pins and rows: the badge's ring follows the state; the row says it in words.
	local serverNow = workspace:GetServerTimeNow()
	for _, entry in robberies do
		local state, ends = stateOf(entry.name)
		for _, pin in entry.pins do
			local image = pin:FindFirstChild("StatusImage", true)
			if image and image:IsA("ImageLabel") and STATE_IMAGE[state] then
				image.Image = STATE_IMAGE[state]
			end
		end
		local rowImage = entry.row:FindFirstChild("StatusImage", true)
		if rowImage and rowImage:IsA("ImageLabel") and STATE_IMAGE[state] then
			rowImage.Image = STATE_IMAGE[state]
		end
		local stateLabel = entry.row:FindFirstChild("State") :: TextLabel
		stateLabel.Text = if state == "Active" then "BEING ROBBED"
			elseif state == "Cooldown" then "SEALED " .. clock((ends or serverNow) - serverNow)
			else "OPEN"
		-- (2026-12-23: a tip from the tycoon's Dispatch)
		local tipped = player:GetAttribute("TipPlace") == entry.name
		if tipped then
			stateLabel.Text ..= "  +25%"
		end
		local name = entry.pins[1]:FindFirstChild("Label") :: TextLabel
		name.Text = string.upper(entry.name) .. (if tipped then " +25%" else "")
		name.TextColor3 = if tipped then C.accent else Color3.new(1, 1, 1)
		stateLabel.TextColor3 = STATE_COLOR[state] or C.accent
		local distance = entry.row:FindFirstChild("Distance") :: TextLabel
		distance.Text = string.format("%d STUDS", math.floor(MapMath.flat(entry.anchor.Position, position)))
		if route and route.id == "robbery:" .. entry.name and edge.Visible then
			local edgeImage = edge:FindFirstChild("StatusImage", true)
			if not edgeImage then
				local badge = entry.pins[2]:FindFirstChild("Badge")
				if badge then
					badge:Clone().Parent = edge
				end
			end
		end
	end
	-- Friends.
	local here = 0
	for other, pins in friends do
		local at = other:GetAttribute("MapPos")
		local shown = typeof(at) == "Vector3"
		pins.map.Visible = shown
		pins.mini.Visible = shown
		if shown then
			here += 1
			pins.map.Position = fraction(at)
			pins.mini.Position = fraction(at)
		end
	end
	friendsChip.Text = `FRIENDS  {here}`
end)


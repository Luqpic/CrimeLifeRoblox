--!strict
-- Builds ServerStorage.TycoonTemplate: the compound's run 1 rooms at the exact size of the approved floor plan, painted
-- concrete and steel, dressed with props from the old HQ (ServerStorage.TycoonKit). Re-runnable, Edit only:
--   require(ServerStorage.BuildScripts.BuildTycoonTemplate:Clone())()
-- Plan coordinates: x 0..361 (west to east), z 0..300 (north to south), y 0 = the top of the plate. The model stands with the
-- plan's centre at the origin, so PlotBuild places it with one CFrame. The builder's rooms replace these by name:
-- Shell, Markers, Sheets.<Room>, Rooms.<Room>, Purchases.<id> (each with a BuyPoint; a post also has Spot_1).
-- Heights that keep surfaces apart: ground 0.1, lanes 0.2, floors 0.3, paint +0.07.

local ServerStorage = game:GetService("ServerStorage")

local RGB = Color3.fromRGB
local M = Enum.Material
local CX, CZ = 180.5, 150
local WALL_TOP = 19
local GHOST_PARTS = 40 -- a ghost shows its biggest parts

local STEEL, DARK, RUBBER = RGB(96, 106, 120), RGB(44, 50, 62), RGB(34, 36, 42)
local CONCRETE, PALE, AMBER = RGB(150, 156, 166), RGB(196, 200, 206), RGB(244, 176, 44)
local ASPHALT, PAVING, WOOD = RGB(74, 80, 92), RGB(120, 126, 136), RGB(126, 82, 52)
local NAVY, GOLD, RED = RGB(24, 34, 74), RGB(255, 200, 60), RGB(206, 52, 46)

local kit: Folder

local function style(p: BasePart, color: Color3, material: Enum.Material?)
	p.Anchored = true
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanTouch = false
end

-- A box by its edges in plan coordinates.
local function box(parent: Instance, name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
	p.CFrame = CFrame.new((x0 + x1) / 2 - CX, (y0 + y1) / 2, (z0 + z1) / 2 - CZ)
	style(p, color, material)
	p.Parent = parent
	return p
end

local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x - CX, y, z - CZ)
end

-- A cylinder whose axis runs along "x", "y" or "z".
local function tube(parent: Instance, name: string, x: number, y: number, z: number, radius: number, length: number, axis: string, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(length, radius * 2, radius * 2)
	local turn = if axis == "y" then CFrame.Angles(0, 0, math.rad(90)) elseif axis == "z" then CFrame.Angles(0, math.rad(90), 0) else CFrame.identity
	p.CFrame = at(x, y, z) * turn
	style(p, color, material)
	p.Parent = parent
	return p
end

local function group(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.Parent = parent
	return m
end

-- An invisible marker lying on the floor. yaw 0 looks north (-Z).
local function marker(parent: Instance, name: string, x: number, z: number, yaw: number?, sx: number?, sz: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(sx or 2, 1, sz or 2)
	p.CFrame = at(x, 0.8, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	style(p, GOLD)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function prop(parent: Instance, name: string, x: number, y: number, z: number, yaw: number?, scale: number?): Model
	local m = (kit:FindFirstChild(name) :: Model):Clone()
	if scale then m:ScaleTo(scale) end
	m:PivotTo(at(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	m:SetAttribute("Size", nil)
	m.Parent = parent
	return m
end

-- Lettering on a board. face: the side people read.
local function letters(board: BasePart, face: Enum.NormalId, text: string, color: Color3?)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Letters"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0.2
	gui.MaxDistance = 260
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.92, 0.82)
	label.Position = UDim2.fromScale(0.5, 0.52)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.FontFace = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = RGB(10, 16, 48)
	stroke.Thickness = 5
	stroke.Parent = label
	gui.Parent = board
end

type Hole = { side: string, from: number, to: number, top: number }

-- Four walls around holes, a painted band to waist height, a steel cap and a floor.
local function room(parent: Instance, x0: number, x1: number, z0: number, z1: number, holes: { Hole }, wall: Color3, band: Color3, floorColor: Color3, floorMaterial: Enum.Material?)
	box(parent, "Floor", x0, x1, 0, 0.3, z0, z1, floorColor, floorMaterial or M.Concrete)
	local function piece(side: string, a: number, b: number, y0: number, y1: number, color: Color3, material: Enum.Material, out: number)
		if side == "N" then box(parent, "Wall", a, b, y0, y1, z0, z0 + 1 + out, color, material)
		elseif side == "S" then box(parent, "Wall", a, b, y0, y1, z1 - 1 - out, z1, color, material)
		elseif side == "W" then box(parent, "Wall", x0, x0 + 1 + out, y0, y1, a, b, color, material)
		else box(parent, "Wall", x1 - 1 - out, x1, y0, y1, a, b, color, material) end
	end
	for _, side in { "N", "S", "W", "E" } do
		local along = side == "N" or side == "S"
		local from, to = if along then x0 else z0 + 1, if along then x1 else z1 - 1
		local cuts: { Hole } = {}
		for _, h in holes do if h.side == side then table.insert(cuts, h) end end
		table.sort(cuts, function(a, b) return a.from < b.from end)
		local cursor = from
		local function solid(a: number, b: number)
			if b - a < 0.05 then return end
			local a2 = if not along and a == from then a + 0.12 else a
			local b2 = if not along and b == to then b - 0.12 else b
			piece(side, a2, b2, 0.3, 3.6, band, M.SmoothPlastic, 0.12)
			piece(side, a, b, 3.6, WALL_TOP, wall, M.Concrete, 0)
		end
		for _, h in cuts do
			solid(cursor, h.from)
			piece(side, h.from, h.to, h.top, WALL_TOP, wall, M.Concrete, 0)
			cursor = h.to
		end
		solid(cursor, to)
	end
end

-- A flat roof of steel strips with skylights between them, and lamps that light the room.
local function roof(parent: Instance, x0: number, x1: number, z0: number, z1: number, color: Color3, lamps: number, light: Color3, brightness: number)
	local strips = math.max(2, math.floor((x1 - x0) / 20))
	local w = (x1 - x0) / strips
	for i = 0, strips - 1 do
		local a = x0 + i * w
		box(parent, "Roof", a, a + w - 5, WALL_TOP, WALL_TOP + 0.6, z0, z1, color, M.Metal)
		local glass = box(parent, "Skylight", a + w - 5, a + w, WALL_TOP + 0.1, WALL_TOP + 0.4, z0, z1, RGB(180, 220, 255), M.Glass)
		glass.Transparency = 0.6
		glass.CastShadow = false
	end
	for i = 1, lamps do
		local x = x0 + (x1 - x0) * (i - 0.5) / lamps
		local z = (z0 + z1) / 2
		local lamp = box(parent, "Lamp", x - 3, x + 3, WALL_TOP - 1.4, WALL_TOP - 0.9, z - 0.7, z + 0.7, light, M.Neon)
		lamp.CastShadow = false
		box(parent, "LampArm", x - 0.15, x + 0.15, WALL_TOP - 0.9, WALL_TOP, z - 0.15, z + 0.15, DARK, M.Metal)
		local glow = Instance.new("PointLight")
		glow.Color = light
		glow.Range = 34
		glow.Brightness = brightness
		glow.Shadows = false
		glow.Parent = lamp
	end
end

-- A name board over a door, readable from outside.
local function nameBoard(parent: Instance, text: string, x: number, y: number, z: number, w: number, side: string)
	local board
	if side == "N" then board = box(parent, "Sign", x - w / 2, x + w / 2, y, y + 3.2, z - 0.5, z - 0.1, NAVY); letters(board, Enum.NormalId.Front, text, GOLD)
	elseif side == "S" then board = box(parent, "Sign", x - w / 2, x + w / 2, y, y + 3.2, z + 0.1, z + 0.5, NAVY); letters(board, Enum.NormalId.Back, text, GOLD)
	elseif side == "E" then board = box(parent, "Sign", x + 0.1, x + 0.5, y, y + 3.2, z - w / 2, z + w / 2, NAVY); letters(board, Enum.NormalId.Right, text, GOLD)
	else board = box(parent, "Sign", x - 0.5, x - 0.1, y, y + 3.2, z - w / 2, z + w / 2, NAVY); letters(board, Enum.NormalId.Left, text, GOLD) end
end

local BOX_COLORS = { RGB(196, 150, 96), RGB(178, 132, 82), RGB(208, 164, 110) }
local function crates(parent: Instance, x0: number, x1: number, y: number, z: number, count: number, seed: number)
	local rnd = Random.new(seed)
	local step = (x1 - x0) / count
	for i = 1, count do
		local w = math.min(step - 0.3, rnd:NextNumber(1.6, 2.6))
		local h, d = rnd:NextNumber(1, 1.7), rnd:NextNumber(1.6, 2.6)
		local x = x0 + step * (i - 0.5)
		local b = box(parent, "Crate", x - w / 2, x + w / 2, y, y + h, z - d / 2, z + d / 2, BOX_COLORS[rnd:NextInteger(1, 3)], M.Cardboard)
		b.CastShadow = false
	end
end

-- A press: two posts, a head, and a Ram that clients move (Travel = studs down).
local function press(m: Model, x: number, z: number, w: number, d: number, h: number, color: Color3, travel: number)
	local a, b, c, e = x - w / 2, x + w / 2, z - d / 2, z + d / 2
	box(m, "Base", a - 0.4, b + 0.4, 0.3, 1.1, c - 0.4, e + 0.4, DARK, M.Metal)
	box(m, "Bed", a + 1.4, b - 1.4, 1.1, 2.4, c, e, STEEL, M.Metal)
	box(m, "PostL", a, a + 1.3, 1.1, h, c + 0.4, e - 0.4, color)
	box(m, "PostR", b - 1.3, b, 1.1, h, c + 0.4, e - 0.4, color)
	box(m, "Head", a - 0.2, b + 0.2, h, h + 2, c, e, color)
	for i = 0, 2 do
		local s = box(m, "Hazard", a + 0.6 + i * (w - 1.2) / 3, a + 0.6 + (i + 0.5) * (w - 1.2) / 3, h + 0.4, h + 1.6, c - 0.12, c, RUBBER)
		s.CastShadow = false
	end
	tube(m, "Cylinder", x, h + 2.9, z, w * 0.16, 1.8, "y", DARK, M.Metal)
	local ram = box(m, "Ram", a + 1.7, b - 1.7, h - 2.2, h - 0.1, c + 0.5, e - 0.5, PALE, M.Metal)
	ram:SetAttribute("Travel", travel)
	local lamp = tube(m, "Light", b - 0.65, h - 1, c + 0.3, 0.35, 0.3, "z", RGB(80, 230, 110), M.Neon)
	lamp.CastShadow = false
end

local function buy(purchases: Instance, id: string, x: number, z: number, build: (Model) -> ()): Model
	local m = group(purchases, id)
	build(m)
	marker(m, "BuyPoint", x, z)
	return m
end

-- The shelf by a room's back door where its goods for the city lie (Tycoon.Goods): the clients put them on the top board.
local function kitRack(parent: Instance, x: number)
	local rack = group(parent, "KitRack")
	for _, dx in { -3.4, 3.4 } do for _, z in { 77.2, 78.5 } do
		box(rack, "Post", x + dx - 0.15, x + dx + 0.15, 0.3, 6.2, z - 0.15, z + 0.15, STEEL, M.Metal)
	end end
	for _, y in { 1.2, 3.4 } do box(rack, "Board", x - 3.2, x + 3.2, y, y + 0.2, 77, 78.7, WOOD, M.Wood) end
	box(rack, "Toolbox", x - 2.6, x - 0.8, 1.4, 2.4, 77.4, 78.4, RED, M.Metal)
	box(rack, "ToolboxGrip", x - 2.1, x - 1.3, 2.4, 2.6, 77.8, 78, DARK, M.Metal)
	box(rack, "Carton", x + 0.4, x + 2.4, 1.4, 2.7, 77.3, 78.5, RGB(196, 150, 96), M.Cardboard)
	letters(box(rack, "Sign", x - 2.6, x + 2.6, 6.3, 7.8, 78.2, 78.6, NAVY), Enum.NormalId.Front, "YOUR KIT", GOLD)
end

local function feeder(m: Model, x: number)
	-- a hopper on legs, a chute down to the belt; Mouth is where scrap falls from
	for _, dx in { -3, 3 } do for _, z in { 39.4, 44.6 } do box(m, "Leg", x + dx - 0.35, x + dx + 0.35, 0.3, 6.6, z - 0.35, z + 0.35, DARK, M.Metal) end end
	box(m, "Hopper", x - 4, x + 4, 6.6, 11, 38, 46, AMBER)
	box(m, "Rim", x - 4.3, x + 4.3, 11, 11.6, 37.7, 46.3, DARK, M.Metal)
	local rnd = Random.new(x)
	for i = 1, 5 do
		local s = box(m, "Scrap", 0, rnd:NextNumber(1.4, 2.6), 0, rnd:NextNumber(0.5, 1.4), 0, rnd:NextNumber(1.4, 2.6), ({ RGB(150, 84, 50), RGB(120, 130, 142), RGB(86, 94, 108) })[rnd:NextInteger(1, 3)], M.CorrodedMetal)
		s.CFrame = at(x + rnd:NextNumber(-2.4, 2.4), 11.8, 42 + rnd:NextNumber(-2.4, 2.4)) * CFrame.Angles(rnd:NextNumber(-0.5, 0.5), rnd:NextNumber(0, 6), rnd:NextNumber(-0.5, 0.5))
		s.CanCollide = false
	end
	local chute = box(m, "Chute", 0, 3, 0, 0.4, 0, 11.6, STEEL, M.Metal)
	chute.CFrame = CFrame.lookAt(at(x, 5.4, 51).Position, at(x, 2.6, 56).Position)
	chute.CanCollide = false
	local mouth = marker(m, "Mouth", x, 57)
	mouth.CFrame = at(x, 3, 57)
end

return function(): Model
	kit = ServerStorage:FindFirstChild("TycoonKit") :: Folder
	assert(kit, "ServerStorage.TycoonKit is missing")
	local old = ServerStorage:FindFirstChild("TycoonTemplate")
	if old then old:Destroy() end
	local top = Instance.new("Model")
	top.Name = "TycoonTemplate"

	---------------------------------------------------------------- Shell: what stands from the first second
	local shell = group(top, "Shell")
	box(shell, "Ground", 0, 361, 0, 0.1, 0, 300, PAVING, M.Concrete)
	box(shell, "ServiceLane", 2, 300, 0, 0.2, 2, 36, ASPHALT, M.Asphalt)
	box(shell, "EastLane", 268, 300, 0, 0.2, 36, 300, ASPHALT, M.Asphalt)
	box(shell, "Yard", 56, 216, 0, 0.2, 80, 228, RGB(92, 98, 110), M.Concrete)
	for z = 50, 280, 23 do box(shell, "LaneDash", 283.6, 284.4, 0, 0.27, z, z + 10, PALE).CastShadow = false end
	for x = 60, 220, 23 do box(shell, "LaneDash", x, x + 10, 0, 0.27, 18.6, 19.4, PALE).CastShadow = false end
	-- the walk from the entrance to Reception
	box(shell, "Path", 118, 142, 0, 0.2, 280, 300, PALE, M.Concrete)
	-- up to the pavement, which stands one stud above the plates
	for _, r in { { 268.5, 299.5, ASPHALT, M.Asphalt }, { 118.5, 141.5, PALE, M.Concrete } } :: { { any } } do
		local ramp = Instance.new("WedgePart")
		ramp.Name = "Ramp"
		ramp.Size = Vector3.new(r[2] - r[1], 0.8, 6)
		ramp.CFrame = at((r[1] + r[2]) / 2, 0.6, 297)
		style(ramp, r[3], r[4])
		ramp.Parent = shell
	end
	-- perimeter wall, its cap and pillars (openings: vehicle gate x 268..300, walk-in entrance x 118..142, south side)
	local function perimeter(x0: number, x1: number, z0: number, z1: number)
		box(shell, "Perimeter", x0, x1, 0.1, 15, z0, z1, CONCRETE, M.Concrete)
		box(shell, "PerimeterCap", x0 - 0.3, x1 + 0.3, 15, 16, z0 - 0.3, z1 + 0.3, NAVY)
	end
	perimeter(2.4, 358.6, 0.4, 2)
	perimeter(0.4, 2, 0.4, 299.6)
	perimeter(359, 360.6, 0.4, 299.6)
	perimeter(2.4, 115.4, 298, 299.6)
	perimeter(144.6, 265.4, 298, 299.6)
	perimeter(302.6, 358.6, 298, 299.6)
	for _, x in { 117, 143, 267, 301 } do
		box(shell, "GatePost", x - 1.4, x + 1.4, 0.2, 18, 297.2, 299.9, DARK)
		box(shell, "GateLamp", x - 1, x + 1, 18, 19.4, 297.6, 299.6, GOLD, M.Neon).CastShadow = false
	end
	-- the sliding gate, open
	for i = 0, 7 do box(shell, "GateBar", 303.4 + i * 4, 304 + i * 4, 0.6, 12, 296.7, 297.2, STEEL, M.Metal) end
	for _, y in { 1, 6, 11.4 } do box(shell, "GateRail", 302.8, 332.2, y, y + 0.6, 296, 296.7, DARK, M.Metal) end

	-- the Foundry
	local foundry = group(shell, "Foundry")
	room(foundry, 168, 268, 36, 80, {
		{ side = "N", from = 240, to = 264, top = 14 }, { side = "S", from = 184, to = 196, top = 10 }, { side = "W", from = 52, to = 64, top = 10 },
	}, PALE, AMBER, RGB(132, 138, 148))
	roof(foundry, 168, 268, 36, 80, RGB(70, 80, 98), 4, RGB(255, 226, 178), 1.1)
	tube(foundry, "ShutterRoll", 252, 14.9, 35.2, 1, 24, "x", STEEL, M.Metal)
	for _, x in { 239, 265 } do
		box(foundry, "DoorPost", x - 0.8, x + 0.8, 0.2, 14, 34.6, 36, RUBBER)
		for i = 0, 3 do box(foundry, "DoorStripe", x - 0.86, x + 0.86, 1.4 + i * 3.4, 3 + i * 3.4, 34.5, 34.6, AMBER).CastShadow = false end
	end
	nameBoard(foundry, "SCRAP FOUNDRY", 252, 15.9, 36, 26, "N")
	nameBoard(foundry, "FOUNDRY", 190, 11, 80, 14, "S")
	kitRack(foundry, 202)
	for _, line in { { 240, 264, 34.2, 34.6 }, { 240, 240.4, 10, 34.2 }, { 263.6, 264, 10, 34.2 }, { 240, 264, 9.6, 10 } } do
		box(shell, "DropLine", line[1], line[2], 0, 0.27, line[3], line[4], AMBER).CastShadow = false
	end
	-- the hand press: an old baler with an open mouth
	local hand = group(shell, "HandPress")
	prop(hand, "Baler", 260, 0.3, 43.4, 0, 0.62)

	-- the scrap heap that never runs out
	local heap = group(shell, "ScrapHeap")
	local rnd = Random.new(7)
	for i = 1, 22 do
		local s = rnd:NextNumber(1.6, 4)
		local r = rnd:NextNumber(0, 1) ^ 0.7 * 7
		local a = rnd:NextNumber(0, math.pi * 2)
		local p = box(heap, "Junk", 0, s, 0, rnd:NextNumber(0.5, 1.6), 0, s * rnd:NextNumber(0.5, 1), ({ RGB(150, 84, 50), RGB(120, 130, 142), RGB(86, 94, 108), RGB(170, 60, 48), RGB(60, 96, 150) })[rnd:NextInteger(1, 5)], M.CorrodedMetal)
		p.CFrame = at(226 + math.cos(a) * r, 0.9 + (7 - r) * 0.55, 20 + math.sin(a) * r) * CFrame.Angles(rnd:NextNumber(-0.7, 0.7), rnd:NextNumber(0, 6), rnd:NextNumber(-0.7, 0.7))
		p.CanCollide = i <= 10
	end
	for i, spot in { { 221, 15 }, { 231, 25 }, { 222, 26 } } do
		tube(heap, "Tyre", spot[1], 0.9 + i * 0.1, spot[2], 1.7, 1.2, "y", RUBBER)
	end

	-- the yard: cover, benches, a painted ring where crew settle things
	local yard = group(shell, "YardDressing")
	local function container(x0: number, x1: number, z0: number, z1: number, color: Color3)
		box(yard, "Container", x0, x1, 0.2, 9, z0, z1, color, M.Metal)
		local long = x1 - x0 > z1 - z0
		for i = 1, 5 do
			if long then local x = x0 + (x1 - x0) * i / 6; box(yard, "Rib", x - 0.3, x + 0.3, 0.6, 8.6, z0 - 0.2, z1 + 0.2, color:Lerp(Color3.new(0, 0, 0), 0.18), M.Metal)
			else local z = z0 + (z1 - z0) * i / 6; box(yard, "Rib", x0 - 0.2, x1 + 0.2, 0.6, 8.6, z - 0.3, z + 0.3, color:Lerp(Color3.new(0, 0, 0), 0.18), M.Metal) end
		end
	end
	container(196, 206, 150, 174, RGB(46, 104, 176))
	container(66, 90, 206, 216, RGB(190, 72, 52))
	for _, z in { 134, 160 } do
		box(yard, "BenchSeat", 84, 88, 1.8, 2.2, z, z + 12, WOOD, M.WoodPlanks)
		for _, dz in { 1, 10 } do box(yard, "BenchLeg", 84.6, 87.4, 0.2, 1.8, z + dz, z + dz + 1, DARK, M.Metal) end
	end
	local ring = tube(yard, "Ring", 136, 0.2, 140, 15, 0.14, "y", RGB(206, 176, 128), M.Sand)
	ring.CastShadow = false
	prop(yard, "Plant", 112, 0.2, 224, 0, 1.2)
	prop(yard, "Plant", 148, 0.2, 224, 90, 1.2)

	-- rooms that open with a later Go Bigger: a fenced slab and its sign
	local later = group(shell, "Later")
	for _, r in {
		{ "TAILOR", 4, 56, 190, 228, 2 }, { "STAIRS", 4, 56, 150, 190, 2 }, { "WEAPON SHOP", 4, 98, 230, 280, 3 }, { "ARMORY", 162, 216, 230, 280, 3 },
		{ "CHOP SHOP", 218, 266, 80, 130, 4 }, { "GARAGE", 218, 266, 130, 200, 4 }, { "SHOWROOM", 218, 266, 200, 280, 4 },
	} :: { { any } } do
		local text, x0, x1, z0, z1, run = r[1], r[2] + 1, r[3] - 1, r[4] + 1, r[5] - 1, r[6]
		box(later, "Slab", x0, x1, 0, 0.3, z0, z1, RGB(136, 140, 148), M.Concrete)
		for _, c in { { x0 + 0.5, z0 + 0.5 }, { x1 - 0.5, z0 + 0.5 }, { x0 + 0.5, z1 - 0.5 }, { x1 - 0.5, z1 - 0.5 } } do
			box(later, "Post", c[1] - 0.5, c[1] + 0.5, 0.3, 7, c[2] - 0.5, c[2] + 0.5, AMBER)
		end
		for _, y in { 3, 5.8 } do
			box(later, "Rail", x0 + 1, x1 - 1, y, y + 0.5, z0 + 0.3, z0 + 0.7, STEEL, M.Metal)
			box(later, "Rail", x0 + 1, x1 - 1, y, y + 0.5, z1 - 0.7, z1 - 0.3, STEEL, M.Metal)
			box(later, "Rail", x0 + 0.3, x0 + 0.7, y, y + 0.5, z0 + 1, z1 - 1, STEEL, M.Metal)
			box(later, "Rail", x1 - 0.7, x1 - 0.3, y, y + 0.5, z0 + 1, z1 - 1, STEEL, M.Metal)
		end
		-- the sign stands on the side people walk past
		local yardSide = if x1 < 100 and z1 < 230 then "E" elseif x0 > 210 then "W" else "N"
		local sx, sz = if yardSide == "E" then x1 elseif yardSide == "W" then x0 else (x0 + x1) / 2, if yardSide == "N" then z0 else (z0 + z1) / 2
		local board = if yardSide == "N" then box(later, "Sign", sx - 9, sx + 9, 7, 12, sz, sz + 0.6, NAVY) else box(later, "Sign", sx - 0.3, sx + 0.3, 7, 12, sz - 9, sz + 9, NAVY)
		letters(board, if yardSide == "N" then Enum.NormalId.Front elseif yardSide == "E" then Enum.NormalId.Right else Enum.NormalId.Left, text .. "\nGO BIGGER " .. (run - 1), GOLD)
	end

	---------------------------------------------------------------- Markers
	local markers = group(top, "Markers")
	marker(markers, "StartSpot", 252, 7, 180)
	marker(markers, "LoadPoint", 260, 37, 180, 4, 4)
	marker(markers, "CarDrop", 252, 22, 0, 24, 26)
	marker(markers, "HeapPoint", 233, 20, 90)
	marker(markers, "LaneGate", 284, 296, 0, 6, 6)
	marker(markers, "LaneTurn", 284, 20, 0, 6, 6)
	marker(markers, "CarStop", 270, 20, 90, 6, 6)
	marker(markers, "ForeDoor", 250, 34, 180)
	marker(markers, "Entrance", 130, 296, 0, 6, 6)
	for name, x in { KitFoundry = 202, KitBar = 97.5, KitDispatch = 151.5 } do
		marker(markers, name, x, 77.85, 0).CFrame = at(x, 3.6, 77.85) -- (on the top board)
	end

	---------------------------------------------------------------- Sheets: run 1 rooms that are not open yet
	local sheets = Instance.new("Folder")
	sheets.Name = "Sheets"
	sheets.Parent = top
	local function sheet(id: string, text: string, x0: number, x1: number, z0: number, z1: number, open: { string }, signs: { { any } })
		local m = group(sheets, id)
		box(m, "Slab", x0, x1, 0, 0.3, z0, z1, RGB(136, 140, 148), M.Concrete)
		for _, c in { { x0 + 0.6, z0 + 0.6 }, { x1 - 0.6, z0 + 0.6 }, { x0 + 0.6, z1 - 0.6 }, { x1 - 0.6, z1 - 0.6 } } do
			box(m, "Post", c[1] - 0.4, c[1] + 0.4, 0.3, 13, c[2] - 0.4, c[2] + 0.4, STEEL, M.Metal)
		end
		local function plastic(a: number, b: number, c: number, d: number)
			local p = box(m, "Plastic", a, b, 0.6, 12.6, c, d, RGB(196, 224, 250), M.SmoothPlastic)
			p.Transparency = 0.45
			p.CastShadow = false
		end
		if not table.find(open, "N") then plastic(x0 + 1, x1 - 1, z0 + 0.5, z0 + 0.7) end
		if not table.find(open, "S") then plastic(x0 + 1, x1 - 1, z1 - 0.7, z1 - 0.5) end
		if not table.find(open, "W") then plastic(x0 + 0.5, x0 + 0.7, z0 + 1, z1 - 1) end
		if not table.find(open, "E") then plastic(x1 - 0.7, x1 - 0.5, z0 + 1, z1 - 1) end
		for _, s in signs do nameBoard(m, text, s[1], 6, s[2], 18, s[3]) end
	end
	sheet("Bar", "BAR", 4, 112, 36, 80, {}, { { 112, 58, "E" }, { 86, 80, "S" } })
	sheet("Warehouse", "WAREHOUSE", 4, 56, 80, 150, {}, { { 56, 114, "E" } })
	sheet("Dispatch", "DISPATCH", 112, 168, 36, 80, { "E", "W", "S" }, { { 140, 36.8, "S" } })
	sheet("Reception", "RECEPTION", 100, 160, 228, 280, {}, { { 130, 228, "N" }, { 130, 280, "S" } })

	---------------------------------------------------------------- Rooms: walls, floor and lights, free with the first buy
	local rooms = Instance.new("Folder")
	rooms.Name = "Rooms"
	rooms.Parent = top

	local bar = group(rooms, "Bar")
	room(bar, 4, 112, 36, 80, { { side = "S", from = 80, to = 92, top = 10 }, { side = "E", from = 52, to = 64, top = 10 } }, RGB(120, 62, 52), RGB(74, 40, 34), RGB(146, 96, 62), M.WoodPlanks)
	roof(bar, 4, 112, 36, 80, RGB(58, 40, 40), 4, RGB(255, 178, 104), 1.3)
	nameBoard(bar, "THE BAR", 86, 11, 80, 18, "S")
	kitRack(bar, 97.5)
	for i = 0, 1 do
		local x = 42 + i * 18
		prop(bar, "Sofa", x, 0.3, 72, 0)
		prop(bar, "Sofa", x + 11, 0.3, 72, 180)
		box(bar, "TableTop", x + 3.2, x + 7.8, 3, 3.4, 68, 76, WOOD, M.Wood)
		box(bar, "TableLeg", x + 5, x + 6, 0.3, 3, 71.5, 72.5, DARK, M.Metal)
	end

	local warehouse = group(rooms, "Warehouse")
	room(warehouse, 4, 56, 80, 150, { { side = "E", from = 108, to = 120, top = 10 } }, PALE, RGB(58, 110, 178), RGB(132, 138, 148))
	roof(warehouse, 4, 56, 80, 150, RGB(70, 80, 98), 2, RGB(226, 238, 255), 1.2)
	nameBoard(warehouse, "WAREHOUSE", 56, 11, 114, 18, "E")

	local dispatch = group(rooms, "Dispatch")
	room(dispatch, 112, 168, 36, 80, { { side = "W", from = 52, to = 64, top = 10 }, { side = "E", from = 52, to = 64, top = 10 }, { side = "S", from = 134, to = 146, top = 10 } }, PALE, RGB(36, 138, 132), RGB(132, 138, 148))
	roof(dispatch, 112, 168, 36, 80, RGB(70, 80, 98), 2, RGB(226, 238, 255), 1.2)
	nameBoard(dispatch, "DISPATCH", 140, 11, 80, 18, "S")
	kitRack(dispatch, 151.5)
	for _, x in { 120.5, 159.5 } do
		prop(dispatch, "Pallet", x, 0.3, 43.4)
		crates(dispatch, x - 5, x + 5, 1.45, 41.6, 4, x)
		crates(dispatch, x - 5, x + 5, 1.45, 45, 4, x + 1)
	end

	local reception = group(rooms, "Reception")
	room(reception, 100, 160, 228, 280, { { side = "N", from = 118, to = 142, top = 10 }, { side = "S", from = 118, to = 142, top = 10 } }, RGB(206, 210, 220), NAVY, RGB(150, 156, 170), M.Marble)
	roof(reception, 100, 160, 228, 280, RGB(70, 80, 98), 2, RGB(255, 236, 200), 1.2)
	nameBoard(reception, "RECEPTION", 130, 11, 228, 20, "N")
	prop(reception, "Desk", 112, 0.3, 262, 90)
	prop(reception, "Computer", 109.5, 3.8, 262, 270)
	prop(reception, "Chair", 105, 0.3, 262, 90)
	prop(reception, "Sofa", 156, 0.3, 254, 180)
	prop(reception, "Plant", 105, 0.3, 275)
	prop(reception, "Plant", 155, 0.3, 275, 90)
	prop(reception, "Plant", 155, 0.3, 233, 180)
	local rug = box(reception, "Rug", 122, 138, 0, 0.37, 234, 274, RGB(150, 36, 44), M.Fabric)
	rug.CastShadow = false

	---------------------------------------------------------------- Purchases: one Model per buy
	local purchases = Instance.new("Folder")
	purchases.Name = "Purchases"
	purchases.Parent = top

	local m = buy(purchases, "PowerPress", 250, 36.6, function(p)
		press(p, 250, 43, 7.4, 6.4, 9, RED, 4.2)
		-- the worker's panel on the near post: a button to slam and a valve wheel to crank (TycoonPress's hands go there)
		box(p, "Panel", 245.95, 246.3, 3.4, 5.3, 41.5, 44.5, DARK, M.Metal)
		tube(p, "ButtonRing", 245.9, 4.3, 43.25, 0.43, 0.1, "x", AMBER)
		tube(p, "Button", 245.77, 4.3, 43.25, 0.32, 0.36, "x", RGB(236, 58, 52))
		tube(p, "WheelHub", 245.8, 4.3, 42.28, 0.12, 0.3, "x", STEEL, M.Metal)
		tube(p, "Wheel", 245.62, 4.3, 42.28, 0.42, 0.12, "x", PALE, M.Metal)
	end)
	marker(m, "Spot_1", 244, 43, -90)

	for i, x in { 180, 190, 200, 210, 220, 230 } do
		buy(purchases, "Feeder" .. i, x, 50, function(p) feeder(p, x) end)
	end

	buy(purchases, "Conveyor", 234, 53.6, function(p)
		box(p, "Frame", 177, 240, 0.3, 1.4, 56, 60, DARK, M.Metal)
		box(p, "Belt", 177.2, 239.8, 1.4, 1.75, 56.5, 59.5, RUBBER, M.Fabric)
		for _, z in { 56, 59.5 } do box(p, "Rail", 177, 240, 1.4, 2.1, z, z + 0.5, AMBER) end
		for _, x in { 177, 240 } do tube(p, "Roller", x, 1.25, 58, 0.5, 3, "z", STEEL, M.Metal) end
	end)

	m = buy(purchases, "LoaderSpot", 232, 74, function(p)
		box(p, "Bin", 228, 236, 0.3, 3.4, 62.4, 67.4, RGB(58, 110, 178), M.Metal)
		box(p, "BinRim", 227.7, 236.3, 3.4, 3.8, 62.1, 67.7, DARK, M.Metal)
		local r = Random.new(3)
		for i = 1, 6 do
			local s = box(p, "Scrap", 0, r:NextNumber(1.2, 2.4), 0, 0.8, 0, r:NextNumber(1.2, 2.2), ({ RGB(150, 84, 50), RGB(120, 130, 142) })[r:NextInteger(1, 2)], M.CorrodedMetal)
			s.CFrame = at(r:NextNumber(229.5, 234.5), 4.1, r:NextNumber(63.6, 66.2)) * CFrame.Angles(r:NextNumber(-0.4, 0.4), r:NextNumber(0, 6), r:NextNumber(-0.4, 0.4))
			s.CanCollide = false
		end
		box(p, "Mat", 228.6, 235.4, 0, 0.37, 68.4, 72, AMBER).CastShadow = false
		box(p, "LowCrate", 230.9, 233.1, 0.3, 1.24, 68.05, 69.5, RGB(128, 82, 48), M.WoodPlanks) -- (TycoonLoad sets its crate on it)
	end)
	marker(m, "Spot_1", 232, 70, 0)

	buy(purchases, "Moulder", 256.5, 56, function(p)
		box(p, "Base", 240.6, 251.6, 0.3, 1.2, 54, 66, DARK, M.Metal)
		box(p, "Furnace", 241.4, 250.8, 1.2, 9, 54.8, 65.2, RGB(82, 92, 110), M.Metal)
		box(p, "Shoulder", 242.4, 249.8, 9, 10.4, 56, 64, AMBER)
		tube(p, "Chimney", 246, 14.4, 60, 1.4, 8, "y", STEEL, M.Metal)
		box(p, "Mouth", 241.2, 241.4, 2, 5, 57, 63, RGB(255, 132, 40), M.Neon).CastShadow = false
		box(p, "Outlet", 250.8, 251, 1.6, 4, 57.6, 62.4, RGB(255, 168, 60), M.Neon).CastShadow = false
		box(p, "Tray", 251.6, 255.6, 0.3, 1.4, 57, 63, STEEL, M.Metal)
		for i = 0, 2 do box(p, "Ingot", 252.2, 255, 1.4, 2.1, 57.5 + i * 1.9, 58.9 + i * 1.9, RGB(204, 210, 220), M.Metal) end
	end)

	buy(purchases, "CashBox", 260, 67.5, function(p)
		box(p, "Safe", 257, 263, 0.3, 6.4, 71.6, 77.6, RGB(56, 66, 86), M.Metal)
		box(p, "SafeDoor", 257.6, 262.4, 1, 5.8, 71.2, 71.6, RGB(78, 90, 114), M.Metal)
		tube(p, "Dial", 260.9, 3.6, 71, 0.8, 0.4, "z", GOLD, M.Metal)
		box(p, "Handle", 258.4, 258.9, 2.6, 4.6, 70.8, 71.2, GOLD, M.Metal)
		for i = 0, 2 do box(p, "Bills", 257.6 + i * 1.7, 259 + i * 1.7, 6.4, 7.1 + i * 0.3, 73, 76, RGB(92, 176, 96), M.Fabric) end
	end)

	m = buy(purchases, "BarCounter", 116, 58, function(p)
		box(p, "Counter", 41, 103, 0.3, 3.4, 43.4, 45.6, RGB(92, 48, 36), M.WoodPlanks)
		box(p, "CounterTop", 40, 104, 3.4, 3.9, 42.8, 46.4, RGB(48, 30, 26), M.Wood)
		box(p, "FootRail", 41, 103, 0.9, 1.2, 46, 46.3, GOLD, M.Metal)
		prop(p, "BottleWall", 57, 0.3, 38.4)
		prop(p, "BottleWall", 85, 0.3, 38.4)
		for _, x in { 52, 90 } do
			tube(p, "Tap", x, 4.6, 44, 0.25, 1.4, "y", GOLD, M.Metal)
			box(p, "TapHead", x - 0.8, x + 0.8, 5.3, 5.8, 43.7, 44.3, GOLD, M.Metal)
		end
		local glass = tube(p, "Glass", 72.32, 4.25, 43.75, 0.22, 0.7, "y", RGB(255, 190, 90), M.Glass) -- (the shaker is poured into it)
		glass.Transparency = 0.25
	end)
	marker(m, "Spot_1", 72, 41.4, 180)

	m = buy(purchases, "Stools", 74, 53, function(p)
		for i = 0, 7 do
			local x = 44 + i * 8
			tube(p, "StoolBase", x, 0.45, 48.6, 0.9, 0.3, "y", STEEL, M.Metal)
			tube(p, "StoolPole", x, 1.5, 48.6, 0.22, 1.9, "y", STEEL, M.Metal)
			tube(p, "StoolSeat", x, 2.7, 48.6, 1.15, 0.5, "y", RED, M.Fabric)
		end
	end)
	for i, x in { 52, 68, 92 } do marker(m, "Guest_" .. i, x, 48.6, 0) end

	buy(purchases, "LootShelves", 59.5, 114, function(p)
		for row, z in { 92, 108 } do
			for i = 0, 3 do
				local x = 13 + i * 10.4
				prop(p, "Shelf", x, 0.3, z)
				crates(p, x - 4, x + 4, 1.2, z, 2, row * 10 + i)
				if (row + i) % 2 == 0 then crates(p, x - 4, x + 4, 5.6, z, 2, row * 20 + i) end
			end
		end
	end)

	m = buy(purchases, "SorterSpot", 215, 74, function(p)
		box(p, "Table", 208.5, 221.5, 2.6, 3.1, 63, 66.6, STEEL, M.Metal)
		for _, x in { 209, 220 } do box(p, "Leg", x, x + 1, 0.3, 2.6, 63.4, 66.2, DARK, M.Metal) end
		for i, c in { RGB(206, 52, 46), RGB(58, 150, 88), RGB(58, 110, 178) } do
			local x = 209.8 + (i - 1) * 3.6 -- (the side tubs where the sorter's arm ends)
			box(p, "Tub", x, x + 3.2, 3.1, 4.5, 63.6, 66, c)
			local s = box(p, "Scrap", x + 0.5, x + 2.7, 4.5, 4.9, 64, 65.6, RGB(120, 130, 142), M.CorrodedMetal)
			s.CanCollide = false
		end
		box(p, "Mat", 211.6, 218.4, 0, 0.37, 67.6, 71.2, AMBER).CastShadow = false
	end)
	marker(m, "Spot_1", 215, 69.3, 0)

	buy(purchases, "OrderBoard", 108, 242, function(p)
		box(p, "Frame", 101.2, 101.7, 3.4, 12.6, 234, 250, WOOD, M.Wood)
		box(p, "Cork", 101.7, 101.9, 4, 12, 234.6, 249.4, RGB(206, 160, 106), M.Fabric)
		local title = box(p, "Title", 101.9, 102.1, 10, 11.8, 236.5, 247.5, NAVY)
		letters(title, Enum.NormalId.Right, "ORDERS", GOLD)
		local r = Random.new(5)
		for i = 0, 5 do
			local z = 235.4 + (i % 3) * 4.8
			local y = if i < 3 then 7.2 else 4.4
			box(p, "Paper", 101.9, 102, y, y + 2.3, z, z + 3, if i % 2 == 0 then RGB(250, 246, 226) else RGB(255, 226, 140)).CastShadow = false
		end
		box(p, "PhoneShelf", 101.2, 103.6, 3, 3.4, 251.4, 255, WOOD, M.Wood)
		box(p, "Phone", 101.6, 103, 3.4, 4.3, 252, 254.4, RED)
		box(p, "Receiver", 101.9, 102.7, 4.3, 4.8, 251.8, 254.6, RGB(150, 30, 30))
	end)

	buy(purchases, "Jukebox", 100, 72, function(p) prop(p, "Jukebox", 108, 0.3, 72, -90, 0.75) end)

	buy(purchases, "Forklift", 42, 117, function(p) prop(p, "Forklift", 30, 0.3, 116.4, 180, 0.62) end)

	m = buy(purchases, "RadioDesk", 126, 61.5, function(p)
		box(p, "DeskTop", 119, 133, 3, 3.5, 67, 71.4, WOOD, M.Wood)
		for _, x in { 119.6, 130.8 } do box(p, "DeskSide", x, x + 1.6, 0.3, 3, 67.4, 71, DARK, M.Metal) end
		box(p, "Radio", 121, 125.4, 3.5, 5.6, 67.6, 69.8, RGB(40, 56, 60), M.Metal)
		for i = 0, 2 do tube(p, "Knob", 121.8 + i * 1.3, 4.3, 70, 0.35, 0.3, "z", GOLD, M.Metal) end
		tube(p, "Antenna", 121.6, 8, 68, 0.1, 4.8, "y", STEEL, M.Metal)
		prop(p, "Computer", 129, 3.5, 69.4, 0)
		prop(p, "Chair", 129.6, 0.3, 74.6, 0)
	end)
	marker(m, "Spot_1", 124.6, 74, 0)

	buy(purchases, "RunnersVan", 147.4, 94, function(p)
		-- a panel van, nose to the west
		box(p, "Body", 157, 173, 2, 9.4, 88, 96.4, RGB(236, 240, 246))
		box(p, "Cab", 152.6, 157, 2, 7.4, 88, 96.4, RGB(236, 240, 246))
		box(p, "Bonnet", 149.4, 152.6, 2, 4.8, 88.2, 96.2, RGB(236, 240, 246))
		local screen = box(p, "Windscreen", 152.3, 152.6, 4.9, 7.1, 88.6, 95.8, RGB(60, 90, 120), M.Glass); screen.Reflectance = 0.1
		for _, z in { 87.9, 96.4 } do
			box(p, "Stripe", 153, 172.6, 3.6, 4.8, z, z + 0.1, RGB(36, 138, 132)).CastShadow = false
			box(p, "SideWindow", 153.2, 156.4, 4.9, 7, z, z + 0.1, RGB(60, 90, 120)).CastShadow = false
		end
		for _, z in { 89, 94.2 } do box(p, "Headlight", 149.3, 149.4, 3, 4, z, z + 1.4, RGB(255, 240, 200), M.Neon).CastShadow = false end
		box(p, "Bumper", 148.9, 173.3, 1.4, 2, 88.1, 96.3, DARK)
		for _, x in { 153.6, 168.6 } do for _, z in { 88.6, 95.8 } do
			tube(p, "Wheel", x, 1.75, z, 1.55, 1.2, "z", RUBBER)
			tube(p, "Hub", x, 1.75, z + (if z < 90 then -0.63 else 0.63), 0.8, 0.12, "z", PALE, M.Metal)
		end end
	end)

	buy(purchases, "HydraulicPress", 203, 63.6, function(p) press(p, 203, 72.6, 9.4, 8, 11, RGB(58, 110, 178), 5.4) end)

	buy(purchases, "StageLights", 34, 58, function(p)
		box(p, "Stage", 6, 30, 0.3, 2.3, 40, 76, RGB(92, 48, 36), M.WoodPlanks)
		box(p, "StageLip", 30, 30.5, 0.3, 2.5, 40, 76, GOLD, M.Metal)
		box(p, "StageStep", 30.5, 33, 0.3, 1.3, 53, 63, RGB(74, 40, 34), M.WoodPlanks)
		prop(p, "Curtains", 7.2, 2.3, 58, 180)
		prop(p, "Drums", 14, 2.3, 58, 90)
		prop(p, "Mic", 24, 2.3, 58, 90)
		box(p, "Truss", 28.4, 29.2, 16.4, 17.2, 40, 76, DARK, M.Metal)
		for i, c in { RGB(255, 80, 120), RGB(255, 200, 60), RGB(80, 170, 255), RGB(180, 90, 255) } do
			local lamp = tube(p, "Spotlight", 28.8, 15.6, 36 + i * 8.8, 0.8, 1.6, "y", c, M.Neon)
			lamp.CastShadow = false
			if i % 2 == 1 then
				local l = Instance.new("SpotLight")
				l.Face = Enum.NormalId.Left
				l.Angle = 70
				l.Range = 26
				l.Brightness = 2
				l.Color = c
				l.Shadows = false
				l.Parent = lamp
			end
		end
	end)

	buy(purchases, "SecondShelves", 53, 124, function(p)
		for row, z in { 125.4, 141.4 } do
			for i = 0, 3 do
				local x = 13 + i * 10.4
				prop(p, "Shelf", x, 0.3, z)
				crates(p, x - 4, x + 4, 1.2, z, 2, row * 30 + i)
				if (row + i) % 2 == 1 then crates(p, x - 4, x + 4, 5.6, z, 2, row * 40 + i) end
			end
		end
	end)

	buy(purchases, "SouthsideSign", 130, 288, function(p)
		for _, x in { 117, 143 } do box(p, "Mast", x - 0.6, x + 0.6, 19.4, 28, 298, 299.2, DARK, M.Metal) end
		local board = box(p, "Board", 112, 148, 21, 29, 298.2, 299, NAVY)
		letters(board, Enum.NormalId.Back, "SOUTHSIDE", GOLD)
		letters(board, Enum.NormalId.Front, "SOUTHSIDE", GOLD)
		for _, y in { 20.6, 29 } do box(p, "Tube", 111.6, 148.4, y, y + 0.4, 297.9, 299.3, RGB(255, 80, 120), M.Neon).CastShadow = false end
	end)

	m = buy(purchases, "CityMapWall", 140, 45, function(p)
		box(p, "Frame", 128.4, 151.6, 3, 17.4, 37.2, 37.6, DARK, M.Metal)
		local map = box(p, "Map", 129.4, 150.6, 4, 16.4, 37.6, 37.8, RGB(30, 44, 82))
		map:SetAttribute("CityMap", true) -- (TycoonGoods draws the live map on it)
	end)
	marker(m, "Board", 140, 42, 0, 16, 6)

	buy(purchases, "DoubleMoulder", 255, 70, function(p)
		box(p, "Base", 240.6, 251.6, 0.3, 1.2, 67, 78, DARK, M.Metal)
		box(p, "Furnace", 241.4, 250.8, 1.2, 9, 67.8, 77.2, RGB(82, 92, 110), M.Metal)
		box(p, "Shoulder", 242.4, 249.8, 9, 10.4, 69, 76, RED)
		tube(p, "Chimney", 246, 14.4, 72.5, 1.4, 8, "y", STEEL, M.Metal)
		box(p, "Outlet", 250.8, 251, 1.6, 4, 70, 75, RGB(255, 168, 60), M.Neon).CastShadow = false
		box(p, "Bridge", 245, 247, 6, 7.4, 65.2, 67.8, STEEL, M.Metal)
	end)

	---------------------------------------------------------------- the wreck of the opening: a garage car on blocks, apart in your hands
	do
		local car = game:GetService("ReplicatedStorage").Vehicles.Cars.Wagon
		local wreck = Instance.new("Model")
		wreck.Name = "Wreck"
		local turn = at(247.5, 0.2, 21.5) * CFrame.Angles(0, math.rad(8), 0) -- (left of the middle: the way to the press stays open)
		local chassis = car.Chassis.CFrame
		local LOOSE = { DoorL = 1, DoorR = 1, DoorRearL = 1, DoorRearR = 1, FL_Wheel = 1, FR_Wheel = 1, RL_Wheel = 1, RR_Wheel = 1, LampHead = 1, LampTail = 1, Glass = 1 }
		for _, d in car:GetChildren() do
			if d:IsA("MeshPart") then
				local p = d:Clone()
				p:ClearAllChildren()
				p.Anchored, p.CanCollide, p.CanTouch = true, d.Name == "Body", false
				p.CFrame = turn * CFrame.new(0, 3.55, 0) * chassis:ToObjectSpace(d.CFrame)
				if LOOSE[d.Name] then p:SetAttribute("Loose", true) end
				if d.Name == "Glass" then p.Color = RGB(90, 100, 110) end
				p.Parent = wreck
			end
		end
		for _, x in { -2.1, 2.1 } do for _, z in { -5.2, 5.2 } do
			local b = Instance.new("Part")
			b.Name, b.Anchored, b.Size, b.Material, b.Color = "Block", true, Vector3.new(1.6, 1.7, 2.4), M.Concrete, RGB(128, 130, 134)
			b.CFrame = turn * CFrame.new(x, 0.85, z)
			b.Parent = wreck
		end end
		wreck.PrimaryPart = nil
		wreck.WorldPivot = turn
		wreck.Parent = top
	end

	top.Parent = ServerStorage

	---------------------------------------------------------------- no two faces in one plane (rule: No Coplanar Faces)
	local ZFight = require(ServerStorage.WorldChecks.ZFight:Clone()) :: any
	for _, roots in { { top.Shell, top.Rooms, top.Purchases }, { top.Shell, top.Sheets } } do
		for _ = 1, 10 do
			local found = ZFight.scan(roots)
			if #found == 0 then break end
			for _, pair in found do
				if ZFight.fix(pair) == "duplicate" then pair.b:Destroy() end
			end
		end
	end
	for _, d in top:GetDescendants() do
		if d:GetAttribute("ZFightSize") then d:SetAttribute("ZFightSize", nil) d:SetAttribute("ZFightCFrame", nil) end
	end

	---------------------------------------------------------------- Ghosts: what each buy will look like, for the clients
	local shared = game:GetService("ReplicatedStorage")
	local oldGhosts = shared:FindFirstChild("TycoonGhosts")
	if oldGhosts then oldGhosts:Destroy() end
	local ghosts = Instance.new("Folder")
	ghosts.Name = "TycoonGhosts"
	for _, source in purchases:GetChildren() do
		local ghost = Instance.new("Model")
		ghost.Name = source.Name
		local parts = {}
		for _, d in source:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then table.insert(parts, d) end
		end
		table.sort(parts, function(a, b) return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z end)
		for i = 1, math.min(#parts, GHOST_PARTS) do
			local p = parts[i]:Clone()
			for _, d in p:GetChildren() do if not d:IsA("DataModelMesh") then d:Destroy() end end
			p.Material = M.SmoothPlastic
			p.Transparency = 0.5
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
			if p:IsA("MeshPart") then p.TextureID = "" end
			p.Parent = ghost
		end
		local point = source:FindFirstChild("BuyPoint") :: BasePart
		local spot = point:Clone()
		spot.Parent = ghost
		ghost.Parent = ghosts
	end
	local spots = markers:Clone()
	spots.Parent = ghosts
	ghosts.Parent = shared

	---------------------------------------------------------------- the goods, standing on y 0 at the origin
	local oldGoods = shared:FindFirstChild("TycoonGoods")
	if oldGoods then oldGoods:Destroy() end
	local goods = Instance.new("Folder")
	goods.Name = "TycoonGoods"
	local plate = group(goods, "plate")
	box(plate, "Chest", CX - 0.62, CX + 0.62, 0.05, 1.35, CZ - 0.16, CZ + 0.16, RGB(118, 130, 148), M.DiamondPlate)
	box(plate, "Ridge", CX - 0.1, CX + 0.1, 0.12, 1.28, CZ - 0.26, CZ - 0.16, PALE, M.Metal)
	for _, x in { -0.5, 0.26 } do box(plate, "Strap", CX + x, CX + x + 0.24, 1.2, 1.75, CZ - 0.1, CZ + 0.24, DARK, M.Fabric) end
	for _, x in { -0.48, 0.48 } do for _, y in { 0.2, 1.1 } do tube(plate, "Rivet", CX + x, y, CZ - 0.2, 0.08, 0.1, "z", GOLD, M.Metal) end end
	local round = group(goods, "round")
	tube(round, "Tray", CX, 0.08, CZ, 0.68, 0.14, "y", GOLD, M.Metal)
	for i, s in { { -0.3, 0.14 }, { 0.3, 0.14 }, { 0, -0.3 } } do
		local color = ({ RGB(150, 82, 30), RGB(40, 120, 66), RGB(150, 82, 30) })[i]
		tube(round, "Bottle", CX + s[1], 0.6, CZ + s[2], 0.2, 0.9, "y", color, M.Glass)
		tube(round, "Neck", CX + s[1], 1.22, CZ + s[2], 0.08, 0.36, "y", color, M.Glass)
		tube(round, "Cap", CX + s[1], 1.45, CZ + s[2], 0.1, 0.1, "y", GOLD, M.Metal)
	end
	local tip = group(goods, "tip")
	box(tip, "Envelope", CX - 0.7, CX + 0.7, 0.05, 1, CZ - 0.05, CZ + 0.05, RGB(222, 182, 116), M.Cardboard)
	box(tip, "Flap", CX - 0.62, CX + 0.62, 0.66, 0.94, CZ - 0.09, CZ - 0.05, RGB(196, 152, 88), M.Cardboard)
	tube(tip, "Seal", CX, 0.66, CZ - 0.13, 0.16, 0.1, "z", RED)
	box(tip, "Note", CX - 0.5, CX + 0.36, 0.5, 1.42, CZ + 0.06, CZ + 0.09, RGB(250, 246, 226))
	for _, d in goods:GetDescendants() do
		if d:IsA("BasePart") then d.CanCollide, d.CanQuery, d.CastShadow = false, false, false end
	end
	for _, m in goods:GetChildren() do (m :: Model).WorldPivot = CFrame.identity end
	goods.Parent = shared
	return top
end

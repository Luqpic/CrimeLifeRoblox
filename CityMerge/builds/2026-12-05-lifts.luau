-- Lift cabs (2026-12-05, developer: "For the bank teleporting to the underground, I want like a lift building tween door
-- instead of just an abrupt teleport ... Also for the casino lift, the doors were sticking out when you open them, fix
-- it and polish it"; picker "Step-in lift cabs, both"). Run once in Edit (Studio command bar or MCP execute_luau);
-- re-running replaces Workspace.Lifts and leaves the moved props where they are.
--   BankLobby / BankVault   a cab behind each of the bank's existing freight-lift door props (the lobby's behind the
--                           C4 lattice gate, the vault's at the gold corridor's dead end), the same size so a ride maps
--                           1:1; the two door panels and their seam bars become the sliding doors (Doors folder)
--   CasinoTop               the vestibule behind the vault door is the cab (its two slabs are the doors, CasinoServer);
--                           the brown lift-door prop on its back wall goes to ServerStorage.LiftBackups, a cab back
--                           panel, a light and an indicator go in
--   CasinoUnder             a cab behind the underground lift doors: the west wall and its trims are shortened by the
--                           cab's width (old size and CFrame kept as attributes LiftOldSize / LiftOldCFrame), the two
--                           brown panels and their seam become the doors, set back into the wall line
-- Each cab Model: Frame (invisible part: interior floor centre, LookVector out through the doors; attribute Size = the
-- interior), Panel (the inside button), Doors (ObjectValues with attribute Slide, a world offset), Indicators (parts with
-- a SurfaceGui TextLabel).
local ServerStorage = game:GetService("ServerStorage")

local METAL = Color3.fromRGB(176, 181, 187)
local DARK = Color3.fromRGB(46, 48, 54)
local AMBER = Color3.fromRGB(255, 176, 50)

local old = workspace:FindFirstChild("Lifts")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "Lifts"
local backups = ServerStorage:FindFirstChild("LiftBackups") or Instance.new("Folder")
backups.Name = "LiftBackups"
backups.Parent = ServerStorage

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Metal
	p.Color = METAL
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function findPart(container: Instance, at: Vector3, size: Vector3?): BasePart?
	for _, d in container:GetDescendants() do
		if d:IsA("BasePart") and (d.Position - at).Magnitude < 0.06 and (not size or (d.Size - size).Magnitude < 0.06) then
			return d
		end
	end
	return nil
end

local function indicator(parent: Instance, name: string, cf: CFrame, width: number, face: Enum.NormalId, text: string)
	local p = part(parent, name, Vector3.new(width, 0.9, 0.1), cf, { Color = DARK, Material = Enum.Material.SmoothPlastic,
		CanCollide = false, CanQuery = false, CastShadow = false })
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = AMBER
	label.Text = text
	label.Parent = gui
	return p
end

-- A cab's inside: floor plate, three walls, ceiling and its light, a handrail, the button panel, the inside indicator.
-- `walls` false: the room's own walls stay (CasinoTop).
local function dress(model: Model, frame: CFrame, size: Vector3, label: string, walls: boolean)
	local w, h, d = size.X, size.Y, size.Z
	local f = part(model, "Frame", size, frame * CFrame.new(0, h / 2, 0), { Transparency = 1, CanCollide = false,
		CanQuery = false, CanTouch = false })
	f:SetAttribute("Size", size)
	f:SetAttribute("FrameCFrame", frame)
	if walls then
		-- (2026-12-05 evening: no two faces in one plane, ServerStorage.BuildTools.ZFightCheck: the floor 0.03 over the
		-- room's floor, the ceiling 0.05 over the cab's top, each part a different size from the one it meets)
		part(model, "Floor", Vector3.new(w + 0.5, 0.2, d + 0.5), frame * CFrame.new(0, 0.03 - 0.1, 0),
			{ Material = Enum.Material.DiamondPlate, Color = Color3.fromRGB(90, 92, 96) })
		part(model, "Back", Vector3.new(w + 0.64, h + 0.4, 0.3), frame * CFrame.new(0, h / 2, d / 2 + 0.15))
		part(model, "SideL", Vector3.new(0.3, h + 0.6, d - 0.1), frame * CFrame.new(-w / 2 - 0.15, h / 2, 0.05))
		part(model, "SideR", Vector3.new(0.3, h + 0.6, d - 0.1), frame * CFrame.new(w / 2 + 0.15, h / 2, 0.05))
		part(model, "Ceiling", Vector3.new(w + 0.52, 0.3, d + 0.52), frame * CFrame.new(0, h + 0.2, 0),
			{ Color = Color3.fromRGB(225, 225, 228), Material = Enum.Material.SmoothPlastic })
	else
		part(model, "Back", Vector3.new(w, h, 0.2), frame * CFrame.new(0, h / 2, d / 2 + 0.1))
	end
	local light = part(model, "Light", Vector3.new(math.max(w - 2, 1), 0.1, math.max(d - 1.6, 0.8)),
		frame * CFrame.new(0, h - 0.06, 0), { Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 244, 225),
			CanCollide = false, CastShadow = false })
	local glow = Instance.new("SurfaceLight")
	glow.Face = Enum.NormalId.Bottom
	glow.Brightness = 1.6
	glow.Range = h + 2
	glow.Angle = 120
	glow.Color = Color3.fromRGB(255, 240, 220)
	glow.Parent = light
	part(model, "Handrail", Vector3.new(math.max(w - 1, 1), 0.18, 0.18), frame * CFrame.new(0, 3.1, d / 2 - 0.25),
		{ Shape = Enum.PartType.Block, Material = Enum.Material.Metal, Color = Color3.fromRGB(205, 205, 210), CanCollide = false })
	-- the button panel on the right wall by the doors (the ride prompt sits on it)
	local panel = part(model, "Panel", Vector3.new(0.15, 1.8, 0.9), frame * CFrame.new(w / 2 - 0.08, 4, -d / 2 + 0.9),
		{ Color = DARK, Material = Enum.Material.SmoothPlastic, CanCollide = false })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Left
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 80
	gui.Parent = panel
	for i, text in { "^", "v" } do
		local b = Instance.new("TextLabel")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.3 + (i - 1) * 0.4)
		b.Size = UDim2.fromScale(0.6, 0.3)
		b.BackgroundColor3 = Color3.fromRGB(70, 72, 78)
		b.TextColor3 = AMBER
		b.Font = Enum.Font.GothamBlack
		b.TextScaled = true
		b.Text = text
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = b
		b.Parent = gui
	end
	-- inside indicator above the doors, facing in
	local ind = Instance.new("Folder")
	ind.Name = "Indicators"
	ind.Parent = model
	indicator(ind, "Inside", frame * CFrame.new(0, h - 0.9, -d / 2 + 0.12), math.min(3.4, w - 1), Enum.NormalId.Back, label)
	return ind
end

local function doorLinks(model: Model, list: { { BasePart | nil } })
	local folder = Instance.new("Folder")
	folder.Name = "Doors"
	folder.Parent = model
	for _, entry in list do
		local p, slide = entry[1] :: BasePart?, entry[2] :: Vector3
		if p then
			local v = Instance.new("ObjectValue")
			v.Name = p.Name
			v.Value = p
			v:SetAttribute("Slide", slide)
			v:SetAttribute("Shut", p.CFrame)
			v.Parent = folder
		else
			warn("[lifts] a door part was not found")
		end
	end
end

------------------------------------------------------------------------ the bank: both cabs 9.8 x 12 x 5.4
local CAB = Vector3.new(9.8, 12, 5.4)
do
	local bank = workspace.Bank
	local lobby = Instance.new("Model")
	lobby.Name = "BankLobby"
	local frame = CFrame.lookAt(Vector3.new(1274.25, 9.78, 2343.02), Vector3.new(1260, 9.78, 2343.02))
	local ind = dress(lobby, frame, CAB, "LOBBY", true)
	indicator(ind, "Outside", CFrame.lookAt(Vector3.new(1270.87, 22.77, 2343.02), Vector3.new(1260, 22.77, 2343.02)), 3.4,
		Enum.NormalId.Front, "LOBBY")
	local bars = {}
	for _, d in bank:GetChildren() do
		if d:IsA("BasePart") and (d.Position - Vector3.new(1271.38, 15.77, 2343.02)).Magnitude < 0.06 and d.Size.X > 11 then
			table.insert(bars, d)
		end
	end
	doorLinks(lobby, {
		{ findPart(bank, Vector3.new(1271.38, 15.77, 2340.45), Vector3.new(4.88, 12, 0.25)), Vector3.new(0, 0, -4.45) },
		{ findPart(bank, Vector3.new(1271.38, 15.77, 2345.58), Vector3.new(4.88, 12, 0.25)), Vector3.new(0, 0, 4.45) },
		{ bars[1], Vector3.new(0, 0, -4.45) },
		{ bars[2], Vector3.new(0, 0, 4.45) },
	})
	lobby.Parent = root

	local vaultFolder = workspace.BankVault
	local vault = Instance.new("Model")
	vault.Name = "BankVault"
	local vframe = CFrame.lookAt(Vector3.new(1404.3, -118.0, 2303.3), Vector3.new(1404.3, -118.0, 2290))
	local vind = dress(vault, vframe, CAB, "VAULT", true)
	indicator(vind, "Outside", CFrame.lookAt(Vector3.new(1404.3, -105.0, 2299.89), Vector3.new(1404.3, -105.0, 2290)), 3.4,
		Enum.NormalId.Front, "VAULT")
	local vbars = {}
	for _, d in vaultFolder:GetChildren() do
		if d:IsA("BasePart") and (d.Position - Vector3.new(1404.3, -112, 2300.38)).Magnitude < 0.06 and d.Size.X > 11 then
			table.insert(vbars, d)
		end
	end
	doorLinks(vault, {
		{ findPart(vaultFolder, Vector3.new(1401.74, -112, 2300.38), Vector3.new(4.88, 12, 0.25)), Vector3.new(-4.45, 0, 0) },
		{ findPart(vaultFolder, Vector3.new(1406.86, -112, 2300.38), Vector3.new(4.88, 12, 0.25)), Vector3.new(4.45, 0, 0) },
		{ vbars[1], Vector3.new(-4.45, 0, 0) },
		{ vbars[2], Vector3.new(4.45, 0, 0) },
	})
	vault.Parent = root
end

------------------------------------------------------------------------ the casino
do
	local casino = workspace.Map.Robbery.CasinoMain
	local door = casino.CasinoVaultDoor
	local c = door:GetAttribute("Center") :: Vector3
	local inward = door:GetAttribute("Inward") :: Vector3
	local outward = -inward
	-- the vestibule's own lift-door prop (CasinoVaultDoor.Elevator: posts, header, seam, two panels; Creator Store
	-- 12332039513) to the backups, whole
	local elev = door:FindFirstChild("Elevator")
	if elev then
		local existing = backups:FindFirstChild("CasinoTopElevatorProp")
		if existing then
			existing:Destroy()
		end
		elev.Name = "CasinoTopElevatorProp"
		elev:SetAttribute("LiftOldParent", door:GetFullName())
		elev.Parent = backups
	end
	local top = Instance.new("Model")
	top.Name = "CasinoTop"
	local floorY = 3.4
	local centre = Vector3.new(c.X, floorY, c.Z) + outward * 1.85
	local frame = CFrame.lookAt(centre, centre + inward)
	dress(top, frame, Vector3.new(6.0, 8.4, 3.0), "CASINO", false)
	top.Parent = root

	local ug = workspace.Map.Robbery.CasinoUnderground
	local lift = ug.CasinoLiftDown
	-- the west wall and its trims start past the cab (z 2612.3 on)
	local CUT_TO = 2612.3
	for _, p in ug:GetChildren() do
		if p:IsA("BasePart") and p.Name == "Part" and p.Position.X < -705.9 and p.Position.X > -708.5
			and p.Size.X > 40 and math.abs(p.Orientation.Y + 90) < 1 then
			local half = p.Size.X / 2
			local zMin = p.Position.Z - half
			if zMin < CUT_TO and p.Position.Z + half > CUT_TO then
				if not p:GetAttribute("LiftOldSize") then
					p:SetAttribute("LiftOldSize", p.Size)
					p:SetAttribute("LiftOldCFrame", p.CFrame)
				end
				local zMax = p.Position.Z + half
				local newLen = zMax - CUT_TO
				p.Size = Vector3.new(newLen, p.Size.Y, p.Size.Z)
				p.CFrame = CFrame.new(p.Position.X, p.Position.Y, CUT_TO + newLen / 2) * p.CFrame.Rotation
			end
		end
	end
	local under = Instance.new("Model")
	under.Name = "CasinoUnder"
	local uframe = CFrame.lookAt(Vector3.new(-710.0, -319.25, 2608.49), Vector3.new(-700, -319.25, 2608.49))
	dress(under, uframe, Vector3.new(6.6, 8.2, 5.4), "VAULT", true)
	-- the brown panels and the seam become the doors, set back into the wall line (x -706.9)
	local panels, seam = {}, nil
	for _, p in lift.Elevator:GetChildren() do -- (the panels sit in the prop's Elevator model)
		if p:IsA("BasePart") then
			if math.abs(p.Size.X - 3.14) < 0.05 and math.abs(p.Size.Y - 7.08) < 0.05 then
				table.insert(panels, p)
			elseif math.abs(p.Size.X - 0.1666) < 0.01 and math.abs(p.Size.Y - 7.0797) < 0.01 then
				seam = p
			end
		end
	end
	table.sort(panels, function(a, b)
		return a.Position.Z < b.Position.Z
	end)
	local back = Vector3.new(-1.3, 0, 0)
	for _, p in panels do
		if not p:GetAttribute("LiftOldCFrame") then
			p:SetAttribute("LiftOldCFrame", p.CFrame)
			p.CFrame = p.CFrame + back
		end
	end
	if seam and not seam:GetAttribute("LiftOldCFrame") then
		seam:SetAttribute("LiftOldCFrame", seam.CFrame)
		seam.CFrame = seam.CFrame + back
	end
	local uind = under:FindFirstChild("Indicators") :: Folder
	indicator(uind, "Outside", CFrame.lookAt(Vector3.new(-705.24, -310.3, 2608.49), Vector3.new(-695, -310.3, 2608.49)), 2.8,
		Enum.NormalId.Front, "VAULT")
	doorLinks(under, {
		{ panels[1], Vector3.new(0, 0, -3.2) },
		{ panels[2], Vector3.new(0, 0, 3.2) },
		{ seam, Vector3.new(0, 0, 3.2) },
	})
	under.Parent = root
end

root.Parent = workspace
-- the build rule (10 Rules/No Coplanar Faces): nothing flickers
local Z = require(game:GetService("ServerStorage").BuildTools.ZFightCheck)
return "lifts built: " .. #root:GetChildren() .. "; " .. Z.text(Z.scan(root))

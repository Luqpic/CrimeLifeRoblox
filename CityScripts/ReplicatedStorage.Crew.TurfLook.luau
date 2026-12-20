--!strict
-- A gang turf's look in the world (2026-12-08, developer: "For the Turf, you should add particles (find from creator
-- store) that rises from the ground of the turf or the gradient with light and with an icon on the map and the overworld
-- overheadGUI that shows the logo of a player's head when claimed. Shows another logo when it isn't"; pickers "a light
-- wall plus particles", "coloured by who holds it", "the skull when free"). Client only (StarterPlayerScripts.TurfVisuals):
-- each viewer sees its own colours. Built from a turf's Configuration (Crew.TurfService: Center, Size, Floor):
--   wall      a Beam up each edge, as wide as the edge (a FaceCamera-off Beam's width runs along its attachments' Y
--             axis), bright at the floor and gone at WALL_HEIGHT
--   motes     soft glows and a few sparkles rising from the edges and across the floor (the textures of Rei's Particle
--             Pack, Creator Store 10198615035 by ReiAkaris)
--   overhead  a BillboardGui over the centre: the holder's head (the skull while the gang holds it) in a ring of the
--             colour, the name under it; seen from across the city
-- Colours (the city map's turf pins use them too): the gang's red, yours green, another player's gold. Far turfs stop
-- drawing their wall and motes (SHOW_WITHIN, from the camera); the overhead stays.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Icons"))
local UITheme = require(ReplicatedStorage:WaitForChild("SharedSystems"):WaitForChild("UITheme"))

local TurfLook = {}
TurfLook.WALL_HEIGHT = 22
TurfLook.SHOW_WITHIN = 700 -- studs from the camera to the turf's nearest point
-- over the floor, clear of the tallest roofs in a turf (55). The badge stays smaller and higher than the robbery
-- markers' (100 px; developer, 2026-12-08 evening: "decrease teh overhead circular size and teh tlabel of teh turfs,
-- their landmark markers aren't as prominent as teh robbery markers. And make their markers higher at the top").
TurfLook.OVERHEAD_UP = 110
TurfLook.BADGE = 36 -- px (was 62): under the robbery markers' smallest (44, far away)
TurfLook.LABEL = 14 -- px (was 18; the GUI floor)
TurfLook.COLOR = {
	gang = Color3.fromRGB(255, 96, 96),
	mine = Color3.fromRGB(155, 225, 93),
	other = Color3.fromRGB(255, 213, 74),
}
local MOTE, SPARK = "rbxassetid://4509687978", "rbxassetid://1084970835"

function TurfLook.headshot(userId: number): string
	return `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
end

-- Pure: whose colour a viewer sees: "gang" (no player holds it), "mine" or "other" (Crew_Test).
function TurfLook.side(ownerId: number, viewerId: number): string
	return if ownerId == 0 then "gang" elseif ownerId == viewerId then "mine" else "other"
end

-- Pure: the overhead's words (no " - " in player text): the gang turf's name, YOUR TURF, or the holder's name.
function TurfLook.label(ownerId: number, ownerName: string, turfName: string, viewerId: number): string
	local side = TurfLook.side(ownerId, viewerId)
	return if side == "mine" then "YOUR TURF" elseif side == "other" then string.upper(ownerName) else string.upper(turfName)
end

local function invisible(name: string, size: Vector3, cf: CFrame, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function motes(part: BasePart, rate: number, speed: number, life: number): { ParticleEmitter }
	local glow = Instance.new("ParticleEmitter")
	glow.Name = "Motes"
	glow.Texture = MOTE
	glow.Shape = Enum.ParticleEmitterShape.Box
	glow.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	glow.EmissionDirection = Enum.NormalId.Top
	glow.Rate = rate
	glow.Speed = NumberRange.new(speed * 0.6, speed)
	glow.Acceleration = Vector3.new(0, 1.5, 0)
	glow.Lifetime = NumberRange.new(life * 0.7, life)
	glow.SpreadAngle = Vector2.new(12, 12)
	glow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.25, 1.8),
		NumberSequenceKeypoint.new(1, 0) })
	glow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.55),
		NumberSequenceKeypoint.new(1, 1) })
	glow.LightEmission = 0.5
	glow.LightInfluence = 0
	glow.Brightness = 0.75
	glow.Parent = part
	local spark = Instance.new("ParticleEmitter")
	spark.Name = "Sparks"
	spark.Texture = SPARK
	spark.Shape = Enum.ParticleEmitterShape.Box
	spark.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	spark.EmissionDirection = Enum.NormalId.Top
	spark.Rate = rate * 0.15
	spark.Speed = NumberRange.new(speed, speed * 1.6)
	spark.Lifetime = NumberRange.new(life * 0.4, life * 0.6)
	spark.Rotation = NumberRange.new(0, 360)
	spark.RotSpeed = NumberRange.new(-90, 90)
	spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 2.6),
		NumberSequenceKeypoint.new(1, 0) })
	spark.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	spark.LightEmission = 0.5
	spark.LightInfluence = 0
	spark.Brightness = 1.5
	spark.Parent = part
	return { glow, spark }
end

export type Look = {
	model: Model,
	paint: (ownerId: number, ownerName: string, viewerId: number) -> (),
	setShown: (shown: boolean) -> (),
	distance: (at: Vector3) -> number,
}

-- The look of turf `info` (its Center, Size and Floor attributes) in `parent`, gang-coloured until painted; nil when
-- the turf lacks them.
function TurfLook.build(info: Instance, parent: Instance): Look?
	local center, size = info:GetAttribute("Center"), info:GetAttribute("Size")
	if typeof(center) ~= "Vector3" or typeof(size) ~= "Vector3" then
		return nil
	end
	local floorAttr = info:GetAttribute("Floor")
	local floor = if type(floorAttr) == "number" then floorAttr else center.Y - size.Y / 2
	local model = Instance.new("Model")
	model.Name = info.Name
	local holder = invisible("Wall", Vector3.one, CFrame.new(center.X, floor, center.Z), model)
	local beams: { Beam } = {}
	local emitters: { ParticleEmitter } = {}
	local hx, hz = size.X / 2, size.Z / 2
	local corners = {
		Vector3.new(-hx, 0, -hz), Vector3.new(hx, 0, -hz), Vector3.new(hx, 0, hz), Vector3.new(-hx, 0, hz),
	}
	for i, a in corners do
		local b = corners[i % 4 + 1]
		local along = (b - a).Unit
		local mid = Vector3.new(center.X, floor, center.Z) + (a + b) / 2
		local axes = CFrame.fromMatrix(Vector3.zero, along:Cross(Vector3.yAxis), along)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = holder, holder
		a0.WorldCFrame = CFrame.new(mid) * axes
		a1.WorldCFrame = CFrame.new(mid + Vector3.new(0, TurfLook.WALL_HEIGHT, 0)) * axes
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Width0, beam.Width1 = (b - a).Magnitude, (b - a).Magnitude
		beam.FaceCamera = false
		beam.Segments = 1
		-- half the shine of 2026-12-08 (developer, that evening: "lower the gradient's shine opacity")
		beam.LightEmission = 0.5
		beam.LightInfluence = 0
		beam.Brightness = 1
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(0.3, 0.83),
			NumberSequenceKeypoint.new(1, 1) })
		beam.Parent = holder
		table.insert(beams, beam)
		-- the edge's motes: a strip just inside the wall
		local inward = (Vector3.new(center.X, floor, center.Z) - mid).Unit
		local at = mid + inward * 2 + Vector3.new(0, 0.5, 0)
		local strip = invisible("Edge" .. i, Vector3.new((b - a).Magnitude, 1, 3), CFrame.lookAt(at, at + inward), model)
		for _, e in motes(strip, 14, 5, 4) do
			table.insert(emitters, e)
		end
	end
	local ground = invisible("Floor", Vector3.new(size.X - 8, 1, size.Z - 8), CFrame.new(center.X, floor + 0.5, center.Z), model)
	for _, e in motes(ground, 20, 4, 5) do
		table.insert(emitters, e)
	end

	-- the overhead
	local top = invisible("Overhead", Vector3.one, CFrame.new(center.X, floor + TurfLook.OVERHEAD_UP, center.Z), model)
	local board = Instance.new("BillboardGui")
	board.Name = "TurfBoard"
	board.Adornee = top
	board.AlwaysOnTop = true
	board.LightInfluence = 0
	board.MaxDistance = 2500
	board.Size = UDim2.fromOffset(160, TurfLook.BADGE + TurfLook.LABEL + 18)
	board.Parent = top
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.fromScale(0.5, 0)
	badge.Size = UDim2.fromOffset(TurfLook.BADGE, TurfLook.BADGE)
	badge.BackgroundColor3 = UITheme.Color.panel
	badge.Parent = board
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = badge
	local ring = Instance.new("UIStroke")
	ring.Thickness = 3
	ring.Parent = badge
	local rim = Instance.new("UIStroke") -- (the kit's dark outline round the colour ring)
	rim.Name = "Rim"
	rim.Thickness = 5
	rim.Color = Color3.fromRGB(14, 16, 34)
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Parent = image
	local image = Instance.new("ImageLabel")
	image.Name = "Logo"
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(0.86, 0.86)
	image.ScaleType = Enum.ScaleType.Crop
	image.Parent = badge
	local imageRound = round:Clone()
	imageRound.Parent = image
	-- UI 2.2 (2026-12-20, developer: "The turf GUI should sync with the otehr billboard GUI designs"): the name on a kit
	-- plate in Luckiest Guy with the ink outline (UI.Kit through KitMap "Billboard:TurfBoard", as the quest givers' and
	-- the upload labels'), the ring thick like the kit's rims
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.fromScale(0.5, 1)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, TurfLook.LABEL + 12)
	label.FontFace = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
	label.TextSize = TurfLook.LABEL
	label.TextStrokeTransparency = 1
	label:SetAttribute("KitDisplay", true)
	label.Parent = board

	model.Parent = parent
	local turfName = tostring(info:GetAttribute("Name") or info.Name)
	local look: Look = {
		model = model,
		paint = function(ownerId: number, ownerName: string, viewerId: number)
			local color = TurfLook.COLOR[TurfLook.side(ownerId, viewerId)]
			for _, beam in beams do
				beam.Color = ColorSequence.new(color)
			end
			for _, e in emitters do
				e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), if e.Name == "Sparks" then 0.55 else 0.25), color)
			end
			ring.Color = color
			label.TextColor3 = color
			label.Text = TurfLook.label(ownerId, ownerName, turfName, viewerId)
			image.Image = if ownerId ~= 0 then TurfLook.headshot(ownerId) else Icons.Skull
			image.ScaleType = if ownerId ~= 0 then Enum.ScaleType.Crop else Enum.ScaleType.Fit
		end,
		setShown = function(shown: boolean)
			for _, beam in beams do
				beam.Enabled = shown
			end
			for _, e in emitters do
				e.Enabled = shown
			end
		end,
		distance = function(at: Vector3): number
			local dx = math.max(math.abs(at.X - center.X) - hx, 0)
			local dz = math.max(math.abs(at.Z - center.Z) - hz, 0)
			return math.sqrt(dx * dx + dz * dz)
		end,
	}
	look.paint(0, "", 0)
	return look
end

return TurfLook

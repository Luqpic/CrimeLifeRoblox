--!strict
-- The painted comic street behind a full screen menu (2026-12-23, "Getaway Comic"; cut out of Gacha.CrateStage so every
-- screen shares one): a painted night street that always puts its pool of light under the thing on show, whatever the
-- camera's pose and the screen's shape, and the screen's paper border with speed lines in the corners.
--   local set = StreetSet.new(folder, origin, { spot = Vector3.new(0, 1.2, 0) })   origin: the scene's CFrame, high above the map
--   set:follow(camera.CFrame)   every frame, after the camera is placed
--   StreetSet.ink(model)        the black line round a 3D thing
-- `spot` = where the thing stands, in the origin's space; `shadow` = studs across of its halftone shadow (0 = none);
-- `place` = whose painted place it is (developer, 2026-12-24: "each menu have their own background similar to teh crates
-- menu with a spotlight, same accent and color but different objects"): Kit.PIECES <place>A and <place>B, all with the
-- pool of light at the same spot (POOL); none = the crates' street.
-- `walls = false` leaves out the dark box that keeps the city's sun and sky out; `away` = studs to the painted street.
-- Client only. Destroying the folder takes it all away.
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TiltStage = require(script.Parent:WaitForChild("TiltStage"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local StreetSet = {}
StreetSet.__index = StreetSet

StreetSet.INK = Color3.fromRGB(11, 10, 23)
local DEEP = Color3.fromRGB(8, 7, 20)
local SHAPE, POOL = 16 / 9, Vector2.new(0.515, 0.625) -- the picture's shape, and where its pool of light is on it (0..1)
local BORDER_AWAY = 9 -- behind the pages, in front of the thing on show
local NOTCH = 1.15 -- ViewportSize leaves a phone's notch out (up to 7% of the width a side), the picture still has to reach there

export type Options = { spot: Vector3?, shadow: number?, walls: boolean?, away: number?, border: boolean?, place: string? }
export type Set = typeof(setmetatable({} :: { origin: CFrame, spot: Vector3, away: number, street: Part, border: Part? }, StreetSet))

local function block(parent: Instance, name: string, size: Vector3, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = DEEP
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function sheet(part: Part, name: string, face: Enum.NormalId, canvas: Vector2): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Name = name
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = canvas
	g.LightInfluence = 0
	g.Parent = part
	return g
end

local function picture(parent: Instance, name: string, piece: string): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = name
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.Image = Kit.PIECES[piece].id
	i.Parent = parent
	return i
end

-- The street behind everything: sized and placed so it fills the view with its painted pool of light under the thing.
-- `base` = the thing's foot seen from the camera; `half` = half the view in studs at `away`. Returns its middle and width.
function StreetSet.plateFor(base: Vector3, half: Vector2, away: number): (Vector2, number)
	local x, y = base.X * away / -base.Z, base.Y * away / -base.Z
	local width = math.max(
		(half.X + x) / POOL.X, (half.X - x) / (1 - POOL.X),
		(half.Y - y) / POOL.Y * SHAPE, (half.Y + y) / (1 - POOL.Y) * SHAPE) * 1.03
	return Vector2.new(x - (POOL.X - 0.5) * width, y + (POOL.Y - 0.5) * width / SHAPE), width
end

function StreetSet.ink(model: Instance): Highlight
	local line = Instance.new("Highlight")
	line.Name = "Ink"
	line.FillTransparency = 1
	line.OutlineColor = StreetSet.INK
	line.OutlineTransparency = 0
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = model
	return line
end

function StreetSet.new(parent: Instance, origin: CFrame, options: Options?): Set
	local opts: Options = options or {}
	local spot = opts.spot or Vector3.zero
	if opts.walls ~= false then
		for _, w in {
			{ "Floor", Vector3.new(142, 1, 92), Vector3.new(0, -46, -5) }, { "Ceiling", Vector3.new(142, 1, 92), Vector3.new(0, 60, -5) },
			{ "Back", Vector3.new(142, 106, 1), Vector3.new(0, 7, -51) }, { "Front", Vector3.new(142, 106, 1), Vector3.new(0, 7, 41) },
			{ "Left", Vector3.new(1, 106, 92), Vector3.new(-71, 7, -5) }, { "Right", Vector3.new(1, 106, 92), Vector3.new(71, 7, -5) },
		} do
			block(parent, w[1] :: string, w[2] :: Vector3, origin * CFrame.new(w[3] :: Vector3)).CastShadow = true
		end
	end
	local street = block(parent, "Street", Vector3.new(16, 9, 0.05), origin)
	local scene = sheet(street, "Scene", Enum.NormalId.Back, Vector2.new(1376, 768))
	local place = if opts.place and Kit.PIECES[opts.place .. "A"] then opts.place else "Street"
	for i, half in { "A", "B" } do -- two halves: one picture this wide would be shrunk on upload
		local image = picture(scene, half, place .. half)
		image.Position = UDim2.fromScale((i - 1) / 2, 0)
		image.Size = UDim2.fromScale(0.5, 1)
	end
	local border: Part? = nil
	if opts.border ~= false then
		local panel = block(parent, "PageFrame", Vector3.new(16, 9, 0.05), origin)
		panel.Transparency = 1
		local edges = picture(sheet(panel, "Sheet", Enum.NormalId.Back, Vector2.new(1376, 768)), "Edges", "PageFrame")
		edges.ScaleType, edges.SliceCenter = Enum.ScaleType.Slice, Kit.PIECES.PageFrame.slice :: Rect
		border = panel
	end
	local shadow = opts.shadow or 8.6
	if shadow > 0 then
		local ground = block(parent, "Ground", Vector3.new(shadow, 0.05, shadow), origin * CFrame.new(spot - Vector3.new(0, 0.03, 0)))
		ground.Transparency = 1
		picture(sheet(ground, "Shade", Enum.NormalId.Top, Vector2.new(512, 512)), "Dark", "ShadowDots")
	end
	-- (2026-12-24: the city's hour used to light the hero: burnt out at noon, black at dusk. While a street is up DayNight
	-- holds its STUDIO look; a count, because one menu opens before the last one is gone)
	Lighting:SetAttribute("Streets", (Lighting:GetAttribute("Streets") or 0) + 1)
	street.Destroying:Once(function()
		Lighting:SetAttribute("Streets", math.max(0, (Lighting:GetAttribute("Streets") or 1) - 1))
	end)
	return setmetatable({ origin = origin, spot = spot, away = opts.away or 34, street = street, border = border }, StreetSet)
end

function StreetSet.follow(self: Set, cf: CFrame)
	local camera = workspace.CurrentCamera
	local vp = camera.ViewportSize
	local slope = math.tan(math.rad(camera.FieldOfView) / 2)
	local tall = self.away * slope
	local middle, width = StreetSet.plateFor(cf:PointToObjectSpace(self.origin * self.spot), Vector2.new(tall * vp.X / vp.Y * (if UserInputService.TouchEnabled then NOTCH else 1), tall), self.away)
	self.street.Size = Vector3.new(width, width / SHAPE, 0.05)
	self.street.CFrame = cf * CFrame.new(middle.X, middle.Y, -self.away)
	local border = self.border
	if border then
		local high = 2 * BORDER_AWAY * slope
		border.Size = Vector3.new(high * vp.X / vp.Y, high, 0.05)
		border.CFrame = cf * CFrame.new(0, 0, -BORDER_AWAY)
		local page = border:FindFirstChild("Sheet") :: any
		page.CanvasSize = vp
		page.Edges.SliceScale = TiltStage.unit(vp) / 4 -- (the kit's art is 4x)
	end
end

-- The other menus' places come down once in the background after the game has loaded: the first opening is never dark.
if RunService:IsClient() and RunService:IsRunning() then
	task.spawn(function()
		if not game:IsLoaded() then
			game.Loaded:Wait()
		end
		for _, place in { "Weapons", "Store", "Garage", "Crew", "Profile" } do
			for _, half in { "A", "B" } do
				local piece = Kit.PIECES[place .. half]
				if piece then
					ContentProvider:PreloadAsync({ piece.id })
				end
			end
		end
	end)
end

return StreetSet

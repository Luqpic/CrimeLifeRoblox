--!strict
-- How overheads size with distance (each client sizes its own copy).
--
-- 2026-12-02 (evening, developer picked "Glued to the NPC": "The overheadGUI of the NPCs and the healthbar of the
-- enemies, please ensure that they don't scale based on distance, They stay a fixated size"): an overhead on a
-- CHARACTER (an NPC's or a player's plate, a quest giver's name; FINISH THEM by its OverheadGlued attribute) behaves
-- like part of the body. The plate keeps its pixel design (the kit lays it out at that size, PX_PER_STUD = how it looks
-- at about 15 studs) and each of its root elements carries a "Glue" UIScale, set every frame to how big a stud looks from
-- the camera over PX_PER_STUD, with its place scaled about the plate's centre: text, bar, padding, outlines and kit rims
-- (UI.Kit treats Glue as transient) grow and shrink together, never apart. Stud sizing alone left the kit's pixel padding
-- eating the text (11 x 4 px of text in a 99 px plate at 16 studs, 2026-12-02). Closer than about 9 studs it stops
-- growing (GLUE_MAX_SCALE: melee range would fill the screen); past GLUED_MAX studs it stops drawing.
-- A billboard marked OverheadStuds (the dazed stars: pictures only) stays in studs, the engine scales it natively.
--
-- Every other world overhead (robbery and place badges, upload labels, countdowns) keeps one size on screen, as before
-- (2026-12-02 morning, developer: "every overhead gui, the text label will scale but the background would stay
-- fixated, I want the label to stay fixated too"): a stud size becomes pixels. Talk bubbles live in PlayerGui and size
-- themselves (developer, 2026-12-01: the speech "doesn't scale as I go further or nearer").
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PX_PER_STUD = 34
local DEFAULT_MAX = 120 -- studs
local GLUED_MAX = 60 -- studs: a glued plate is too small to read past this
local GLUE_MAX_SCALE = 1.6
local GLUE_MIN_SCALE = 0.15

-- The character this overhead hangs on (its adornee, else its parent), or nil.
local function characterOf(bb: BillboardGui): Model?
	local anchor: Instance? = bb.Adornee or bb.Parent
	local model = anchor and anchor:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

local function isGlued(bb: BillboardGui): boolean
	if bb:GetAttribute("OverheadGlued") then
		return true
	end
	return bb:IsDescendantOf(workspace) and characterOf(bb) ~= nil
end

------------------------------------------------------------------------------------------------ glue
-- A root element of a glued plate: where its centre sits from the plate's centre (Scale and Offset parts), and its Glue.
type Root = { o: GuiObject, glue: UIScale, sx: number, ox: number, sy: number, oy: number }
type Plate = { bb: BillboardGui, roots: { [GuiObject]: Root }, f: number }
local plates: { [BillboardGui]: Plate } = setmetatable({}, { __mode = "k" }) :: any

local function adopt(plate: Plate, o: Instance)
	if not o:IsA("GuiObject") or plate.roots[o] or o.Name:sub(1, 8) == "KitBack_" then
		return -- (a KitBack_ skin follows its element by itself)
	end
	local g = o :: GuiObject
	local own = g:FindFirstChildOfClass("UIScale")
	if own and own.Name ~= "Glue" then
		return -- two UIScales on one element fight: such a root keeps its size
	end
	-- re-anchor at its centre, the same place: centre = position + (0.5 - anchor) * size
	local p, s, a = g.Position, g.Size, g.AnchorPoint
	local sx, ox = p.X.Scale + (0.5 - a.X) * s.X.Scale, p.X.Offset + (0.5 - a.X) * s.X.Offset
	local sy, oy = p.Y.Scale + (0.5 - a.Y) * s.Y.Scale, p.Y.Offset + (0.5 - a.Y) * s.Y.Offset
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = UDim2.new(sx, ox, sy, oy)
	local glue = own or Instance.new("UIScale")
	glue.Name = "Glue"
	glue.Parent = g
	plate.roots[g] = { o = g, glue = glue, sx = sx - 0.5, ox = ox, sy = sy - 0.5, oy = oy }
	plate.f = -1 -- place it on the next frame
end

local function glue(bb: BillboardGui)
	if plates[bb] then
		return
	end
	local plate: Plate = { bb = bb, roots = {}, f = -1 }
	plates[bb] = plate
	for _, c in bb:GetChildren() do
		adopt(plate, c)
	end
	bb.ChildAdded:Connect(function(c)
		adopt(plate, c)
	end)
end

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local view = camera.CFrame
	local eye = view.Position
	local look = view.LookVector
	-- pixels a stud covers one stud from the camera
	local perStud = camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView) / 2))
	for bb, plate in plates do
		if not bb.Parent then
			plates[bb] = nil
			continue
		end
		local anchor = bb.Adornee or bb.Parent
		if not (bb.Enabled and anchor and anchor:IsA("BasePart")) then
			continue
		end
		local at = (anchor :: BasePart).Position + bb.StudsOffsetWorldSpace + view:VectorToWorldSpace(bb.StudsOffset)
		local d = (at - eye).Magnitude
		-- (2026-12-17 night optimisation: one behind the camera is not drawn; it is sized when it comes round)
		if d > bb.MaxDistance or (d > 4 and (at - eye):Dot(look) < 0) then
			continue
		end
		local f = math.clamp(perStud / math.max(d, 0.5) / PX_PER_STUD, GLUE_MIN_SCALE, GLUE_MAX_SCALE)
		if math.abs(f - plate.f) < 0.004 then
			continue
		end
		plate.f = f
		for _, r in plate.roots do
			r.glue.Scale = f
			r.o.Position = UDim2.new(0.5 + r.sx * f, r.ox * f, 0.5 + r.sy * f, r.oy * f)
		end
	end
end)

------------------------------------------------------------------------------------------------ sizes
local function fix(bb: BillboardGui)
	if bb:GetAttribute("OverheadStuds") then
		return
	end
	local s = bb.Size
	if isGlued(bb) then
		-- the pixel design (a stud size becomes how it looks at about 15 studs), then glued
		if s.X.Scale ~= 0 or s.Y.Scale ~= 0 then
			bb.Size = UDim2.fromOffset(s.X.Scale * PX_PER_STUD + s.X.Offset, s.Y.Scale * PX_PER_STUD + s.Y.Offset)
		end
		if bb.MaxDistance <= 0 or bb.MaxDistance == math.huge or bb.MaxDistance > GLUED_MAX then
			bb.MaxDistance = GLUED_MAX
		end
		glue(bb)
		return
	end
	if s.X.Scale == 0 and s.Y.Scale == 0 then
		return
	end
	bb.Size = UDim2.fromOffset(s.X.Scale * PX_PER_STUD + s.X.Offset, s.Y.Scale * PX_PER_STUD + s.Y.Offset)
	if bb.MaxDistance <= 0 or bb.MaxDistance == math.huge then
		bb.MaxDistance = DEFAULT_MAX
	end
end

local watched: { [BillboardGui]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function watch(o: Instance)
	if not o:IsA("BillboardGui") or watched[o] then
		return
	end
	local bb = o :: BillboardGui
	watched[bb] = true
	fix(bb)
	bb:GetPropertyChangedSignal("Size"):Connect(function()
		fix(bb)
	end)
	bb:GetPropertyChangedSignal("Adornee"):Connect(function()
		fix(bb)
	end)
end

-- PlayerGui holds the talk bubbles, police callouts and prompts (adorned to heads but not glued: they keep pixels;
-- FINISH THEM is glued by its attribute).
for _, root in { workspace :: Instance, Players.LocalPlayer:WaitForChild("PlayerGui") } do
	for _, d in root:GetDescendants() do
		watch(d)
	end
	root.DescendantAdded:Connect(watch)
end

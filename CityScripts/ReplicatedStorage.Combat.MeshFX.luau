--!strict
-- 3D VFX (2026-12-21 late; developer: "Not every VFX has to be in image forms, you can use blender or sculta to make 3d
-- vfx as well (you decide where to add on top of them)", "I am also expecting more variety of 3d explosion FX"; picker
-- "Own look per source"): toon meshes built at run time with EditableMesh, since this place cannot upload a mesh (a local
-- file: Open Cloud's asset:write is not granted). Each shape is coloured per face in three cel tones lit from one side
-- (multiplied by the part's colour), puffs carry an ink outline (an inverted hull), and one stepper animates every piece:
-- grow, move, spin, wobble, colour ramp, fade. Client only; Combat.AnimeFX plays a style as a recipe layer
-- ({ mesh = "Grenade", ... }). A published game needs Game Settings > Security > "Allow Mesh / Image APIs" on; without
-- it the shapes fail once, quietly, and the particle layers still play.
local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local MeshFX = {}

MeshFX.MAX_PIECES = 160 -- alive at once (phones PHONE_MAX); past it new pieces are skipped
MeshFX.PHONE_MAX = 70
MeshFX.PHONE_COUNT = 0.5 -- phones: pieces per style x this

local function C(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WHITE = C(255, 255, 255)
local INK = C(12, 10, 16)
local LIGHT = Vector3.new(-0.4, 0.85, 0.35).Unit -- the cel light: high, from one side

type Tones = { Color3 } -- light, mid, dark
local GREY: Tones = { C(255, 255, 255), C(196, 196, 196), C(118, 118, 118) }
local FLAT: Tones = { WHITE, WHITE, WHITE }
local WATER: Tones = { C(240, 252, 255), C(95, 205, 255), C(30, 115, 225) }
local WATER_IN = C(22, 88, 196)

-- Colour ramps over a piece's life: { time 0..1, colour }
type Ramp = { { any } }
MeshFX.FIREBALL = {
	{ 0, C(255, 250, 215) }, { 0.08, C(255, 214, 70) }, { 0.2, C(255, 130, 35) }, { 0.38, C(170, 62, 40) },
	{ 0.6, C(82, 74, 76) }, { 1, C(62, 58, 60) },
} :: Ramp
MeshFX.DARKSMOKE = {
	{ 0, C(255, 170, 70) }, { 0.06, C(240, 110, 40) }, { 0.16, C(95, 70, 85) }, { 0.45, C(56, 48, 62) }, { 1, C(40, 36, 46) },
} :: Ramp
MeshFX.BLUESMOKE = {
	{ 0, C(215, 240, 255) }, { 0.06, C(90, 165, 255) }, { 0.18, C(46, 58, 100) }, { 0.5, C(32, 36, 62) }, { 1, C(24, 26, 42) },
} :: Ramp
MeshFX.NITRO = { -- (2026-12-22) a nitro flame: white-hot, cyan, blue, a deep blue as it clears
	{ 0, C(235, 250, 255) }, { 0.12, C(120, 220, 255) }, { 0.35, C(55, 130, 255) }, { 0.7, C(40, 70, 190) }, { 1, C(36, 48, 120) },
} :: Ramp

MeshFX.DUSTY = { -- (2026-12-22) toon dust: a pale tan going grey as it clears
	{ 0, C(246, 236, 214) }, { 0.35, C(218, 200, 168) }, { 1, C(170, 158, 140) },
} :: Ramp
MeshFX.MUZZLE = { -- a shotgun's blast puffs: hot at once, then gun smoke
	{ 0, C(255, 244, 200) }, { 0.1, C(255, 190, 90) }, { 0.3, C(205, 200, 195) }, { 1, C(172, 170, 168) },
} :: Ramp
local STAR = C(255, 222, 60)
local GLASS: Tones = { C(245, 252, 255), C(190, 228, 250), C(125, 175, 220) }
local GREEN: Tones = { C(160, 225, 140), C(110, 185, 100), C(62, 125, 66) }
local GREEN_IN: Tones = { C(78, 158, 82), C(62, 130, 66), C(44, 96, 50) }

local PHONE = false
if RunService:IsClient() then
	PHONE = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		PHONE = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end)
end

---------------------------------------------------------------------------------------------- shapes
-- A shape is built once at unit size (radius or height 1), its origin where it is placed and grown from.
-- ink: the first triangle of its ink outline (an inverted hull), if it has one.
type Mesh = { verts: { Vector3 }, tris: { { number } }, colours: { Color3 }, ink: number? }

local function newMesh(): Mesh
	return { verts = {}, tris = {}, colours = {} }
end

local function tone(n: Vector3, tones: Tones): Color3
	local d = n:Dot(LIGHT)
	return if d > 0.4 then tones[1] elseif d > -0.15 then tones[2] else tones[3]
end

-- One triangle, coloured flat or by its normal's cel tone; `out` turns it to face away from (true) or toward (false) the
-- shape's centre (closed blobs).
local function face(m: Mesh, a: number, b: number, c: number, paint: Tones | Color3, out: boolean?)
	local va, vb, vc = m.verts[a], m.verts[b], m.verts[c]
	local n = (vb - va):Cross(vc - va)
	if n.Magnitude < 1e-9 then
		return
	end
	if out ~= nil and (n:Dot(va + vb + vc) > 0) ~= out then
		b, c = c, b
		n = -n
	end
	table.insert(m.tris, { a, b, c })
	table.insert(m.colours, if typeof(paint) == "Color3" then paint else tone(n.Unit, paint :: Tones))
end

local function around(angle: number): Vector3
	return Vector3.new(math.sin(angle), 0, math.cos(angle)) -- (with u round and v up, a grid's faces point out)
end

-- A (cols+1) x (rows+1) sheet of points; `back` adds the far side (flat or toned).
local function grid(m: Mesh, cols: number, rows: number, point: (number, number) -> Vector3, front: Tones | Color3,
	back: (Tones | Color3)?)
	local start = #m.verts
	for c = 0, cols do
		for r = 0, rows do
			table.insert(m.verts, point(c / cols, r / rows))
		end
	end
	local function id(c: number, r: number): number
		return start + c * (rows + 1) + r + 1
	end
	for c = 0, cols - 1 do
		for r = 0, rows - 1 do
			local a, b, cc, d = id(c, r), id(c + 1, r), id(c + 1, r + 1), id(c, r + 1)
			face(m, a, b, cc, front)
			face(m, a, cc, d, front)
			if back then
				face(m, a, cc, b, back)
				face(m, a, d, cc, back)
			end
		end
	end
end

local function icosphere(level: number): ({ Vector3 }, { { number } })
	local t = (1 + math.sqrt(5)) / 2
	local v = {}
	for _, p in { { -1, t, 0 }, { 1, t, 0 }, { -1, -t, 0 }, { 1, -t, 0 }, { 0, -1, t }, { 0, 1, t }, { 0, -1, -t },
		{ 0, 1, -t }, { t, 0, -1 }, { t, 0, 1 }, { -t, 0, -1 }, { -t, 0, 1 } } do
		table.insert(v, Vector3.new(p[1], p[2], p[3]).Unit)
	end
	local f = { { 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 },
		{ 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 }, { 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 },
		{ 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 } }
	for _ = 1, level do
		local mid: { [number]: number } = {}
		local function m(a: number, b: number): number
			local key = if a < b then a * 4096 + b else b * 4096 + a
			local hit = mid[key]
			if hit then
				return hit
			end
			table.insert(v, ((v[a] + v[b]) / 2).Unit)
			mid[key] = #v
			return #v
		end
		local nf = {}
		for _, tr in f do
			local a, b, c = tr[1], tr[2], tr[3]
			local ab, bc, ca = m(a, b), m(b, c), m(c, a)
			table.insert(nf, { a, ab, ca })
			table.insert(nf, { b, bc, ab })
			table.insert(nf, { c, ca, bc })
			table.insert(nf, { ab, bc, ca })
		end
		f = nf
	end
	return v, f
end

-- A lumpy cartoon puff (radius about 1), cel toned, with an ink outline when `ink`.
local function puff(seed: number, ink: boolean, tones: Tones): Mesh
	local m = newMesh()
	local dirs, faces = icosphere(3) -- (1280 faces: round enough to read as a puff, not a rock)
	local rnd = Random.new(seed)
	local o = Vector3.new(rnd:NextNumber(0, 50), rnd:NextNumber(0, 50), rnd:NextNumber(0, 50))
	local lumps = {}
	for i = 1, 5 do
		lumps[i] = rnd:NextUnitVector()
	end
	local pos = {}
	for i, d in dirs do
		local k = 1 + 0.16 * math.noise(d.X * 1.6 + o.X, d.Y * 1.6 + o.Y, d.Z * 1.6 + o.Z)
		for _, l in lumps do
			k += 0.22 * math.max(0, d:Dot(l) - 0.55) / 0.45
		end
		local p = d * k
		pos[i] = Vector3.new(p.X, p.Y * 0.92, p.Z)
		table.insert(m.verts, pos[i])
	end
	for _, tr in faces do
		face(m, tr[1], tr[2], tr[3], tones, true)
	end
	if ink then
		m.ink = #m.tris + 1
		local base = #m.verts
		for i, p in pos do
			table.insert(m.verts, p + dirs[i] * 0.08)
		end
		for _, tr in faces do
			face(m, base + tr[1], base + tr[2], base + tr[3], INK, false)
		end
	end
	return m
end

local function teeth(count: number, seed: number): { number }
	local rnd = Random.new(seed)
	local t = {}
	for i = 1, count do
		t[i] = if i % 2 == 0 then rnd:NextNumber(0.7, 1) else rnd:NextNumber(0, 0.25)
	end
	return t
end

-- (2026-12-22) a closed flat prism from an outline in the XZ plane that the origin sees all of (a star, a shard),
-- `h` thick (Y), cel toned, with an ink hull when `ink` (inverted faces just outside it: the cartoon outline)
local function prism(m: Mesh, pts: { Vector3 }, h: number, tones: Tones, ink: boolean)
	local function build(off: number, out: boolean, paint: Tones | Color3)
		local base = #m.verts
		local y = h / 2 + off * 0.6
		table.insert(m.verts, Vector3.new(0, y, 0))
		table.insert(m.verts, Vector3.new(0, -y, 0))
		for _, p in pts do
			local q = p + p.Unit * off
			table.insert(m.verts, Vector3.new(q.X, y, q.Z))
			table.insert(m.verts, Vector3.new(q.X, -y, q.Z))
		end
		local count = #pts
		for i = 1, count do
			local j = i % count + 1
			local ti, bi, tj, bj = base + 1 + 2 * i, base + 2 + 2 * i, base + 1 + 2 * j, base + 2 + 2 * j
			face(m, base + 1, ti, tj, paint, out)
			face(m, base + 2, bj, bi, paint, out)
			face(m, ti, bi, bj, paint, out)
			face(m, ti, bj, tj, paint, out)
		end
	end
	build(0, true, tones)
	if ink then
		m.ink = #m.tris + 1
		build(0.09, false, INK)
	end
end

-- a box round the origin (lo..hi), cel toned
local function box(m: Mesh, lo: Vector3, hi: Vector3, tones: Tones)
	local base = #m.verts
	for _, x in { lo.X, hi.X } do
		for _, y in { lo.Y, hi.Y } do
			for _, z in { lo.Z, hi.Z } do
				table.insert(m.verts, Vector3.new(x, y, z))
			end
		end
	end
	local function id(x: number, y: number, z: number): number
		return base + x * 4 + y * 2 + z + 1
	end
	for _, q in {
		{ id(0, 0, 0), id(0, 0, 1), id(0, 1, 1), id(0, 1, 0) }, { id(1, 0, 0), id(1, 1, 0), id(1, 1, 1), id(1, 0, 1) },
		{ id(0, 0, 0), id(1, 0, 0), id(1, 0, 1), id(0, 0, 1) }, { id(0, 1, 0), id(0, 1, 1), id(1, 1, 1), id(1, 1, 0) },
		{ id(0, 0, 0), id(0, 1, 0), id(1, 1, 0), id(1, 0, 0) }, { id(0, 0, 1), id(1, 0, 1), id(1, 1, 1), id(0, 1, 1) },
	} do
		face(m, q[1], q[2], q[3], tones, true)
		face(m, q[1], q[3], q[4], tones, true)
	end
end

-- a faceted cartoon rock (debris, rubble), cel toned per facet, inked
local function rock(seed: number): Mesh
	local m = newMesh()
	local dirs, faces = icosphere(1)
	local rnd = Random.new(seed)
	local pos = {}
	for i, d in dirs do
		local k = rnd:NextNumber(0.75, 1.15)
		pos[i] = Vector3.new(d.X * k, d.Y * k * 0.75, d.Z * k)
		table.insert(m.verts, pos[i])
	end
	for _, tr in faces do
		face(m, tr[1], tr[2], tr[3], GREY, true)
	end
	m.ink = #m.tris + 1
	local base = #m.verts
	for i, p in pos do
		table.insert(m.verts, p + dirs[i] * 0.1)
	end
	for _, tr in faces do
		face(m, base + tr[1], base + tr[2], base + tr[3], INK, false)
	end
	return m
end

local BUILD: { [string]: () -> Mesh } = {
	Puff1 = function()
		return puff(11, true, GREY)
	end,
	Puff2 = function()
		return puff(23, true, GREY)
	end,
	Puff3 = function()
		return puff(37, true, GREY)
	end,
	Blob = function() -- a glowing core (Neon, no outline)
		return puff(7, false, FLAT)
	end,
	Spike = function() -- a glow streak, its root at the origin, 1 long up Y
		local m = newMesh()
		grid(m, 4, 2, function(u, v)
			local a = 2 * math.pi * u
			if v <= 0.5 then
				return around(a) * (v * 2 * 0.5) + Vector3.new(0, v * 2 * 0.15, 0)
			end
			return around(a) * ((1 - v) * 2 * 0.5) + Vector3.new(0, 0.15 + (v - 0.5) * 2 * 0.85, 0)
		end, WHITE, WHITE)
		return m
	end,
	Ring = function() -- flat, round the Y axis, radius 1
		local m = newMesh()
		grid(m, 40, 1, function(u, v)
			return around(2 * math.pi * u) * (0.8 + 0.2 * v)
		end, WHITE, WHITE)
		return m
	end,
	Crescent = function() -- a 200 degree wind crescent in the XZ plane, tapering to nothing at both ends
		local m = newMesh()
		grid(m, 28, 1, function(u, v)
			local w = 0.24 * math.sin(math.pi * u)
			return around(math.rad(-100 + 200 * u)) * (1 - w + w * v)
		end, WHITE, WHITE)
		return m
	end,
	Column = function() -- a lumpy water column, its foot at the origin, 1 high
		local m = newMesh()
		grid(m, 18, 8, function(u, v)
			local a = 2 * math.pi * u
			local k = 1 + 0.18 * math.noise(math.cos(a) * 1.3 + 3.1, v * 3.1, math.sin(a) * 1.3 + 7.7)
			return around(a) * k * (1 - 0.15 * v) + Vector3.new(0, v, 0)
		end, WATER, WATER_IN)
		return m
	end,
	Crown = function() -- a water crown flaring up and out, its rim torn into teeth
		local m = newMesh()
		local t = teeth(16, 5)
		grid(m, 16, 4, function(u, v)
			local i = math.floor(u * 16 + 0.5) % 16 + 1
			local r = 0.55 + 0.5 * v ^ 1.6
			return around(2 * math.pi * u) * r + Vector3.new(0, v * (0.6 + 0.4 * t[i]), 0)
		end, WATER, WATER_IN)
		return m
	end,
	Star = function() -- (2026-12-22) a cartoon star, flat in the XZ plane (faces +Y), radius 1, inked
		local m = newMesh()
		local pts = {}
		for i = 0, 9 do
			table.insert(pts, around(math.rad(36 * i)) * (if i % 2 == 0 then 1 else 0.45))
		end
		prism(m, pts, 0.28, GREY, true)
		return m
	end,
	Chunk = function() -- a faceted rock of debris, radius about 1
		return rock(17)
	end,
	Bill = function() -- a bank note, 1 long (X), half as wide (Z), its middle printed darker on both faces
		local m = newMesh()
		box(m, Vector3.new(-0.5, -0.02, -0.25), Vector3.new(0.5, 0.02, 0.25), GREEN)
		box(m, Vector3.new(-0.3, -0.024, -0.15), Vector3.new(0.3, 0.024, 0.15), GREEN_IN)
		return m
	end,
	Shard = function() -- a shard of glass, flat in the XZ plane, about 1 long, inked
		local m = newMesh()
		prism(m, { Vector3.new(0, 0, 1), Vector3.new(0.55, 0, -0.55), Vector3.new(-0.45, 0, -0.35) }, 0.08, GLASS, true)
		return m
	end,
	Bell = function() -- a water bell (an umbrella of water) falling from the column's top, torn rim
		local m = newMesh()
		local t = teeth(16, 9)
		grid(m, 16, 5, function(u, v)
			local i = math.floor(u * 16 + 0.5) % 16 + 1
			local phi = (1 - v) * (1.55 + 0.45 * t[i]) -- (v = 0 the rim, 1 the top)
			return around(2 * math.pi * u) * math.sin(phi) + Vector3.new(0, math.cos(phi) * 0.6, 0)
		end, WATER, WATER_IN)
		return m
	end,
}
MeshFX.SHAPES = BUILD

-- plain, hull: an inked shape's body and its outline apart (2026-12-22). A see-through part does not hide its own far
-- side, so an inked shape fading in one piece shows black patches: it fades as these two instead (see update).
type Template = { part: MeshPart, base: Vector3, center: Vector3, plain: Template?, hull: Template? }
local templates: { [string]: Template | false } = {}

-- A part of the mesh's triangles first..last
local function bake(m: Mesh, first: number, last: number): Template
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for i = first, last do
		for _, v in m.tris[i] do
			lo, hi = lo:Min(m.verts[v]), hi:Max(m.verts[v])
		end
	end
	local center = (lo + hi) / 2
	local em = AssetService:CreateEditableMesh()
	local ids: { [number]: number } = {}
	local function vertex(v: number): number
		local id = ids[v]
		if not id then
			id = em:AddVertex(m.verts[v] - center)
			ids[v] = id
		end
		return id
	end
	local colourIds: { [string]: number } = {}
	for i = first, last do
		local tr = m.tris[i]
		local f = em:AddTriangle(vertex(tr[1]), vertex(tr[2]), vertex(tr[3]))
		local col = m.colours[i]
		local key = col:ToHex()
		local cid = colourIds[key]
		if not cid then
			cid = em:AddColor(col, 1)
			colourIds[key] = cid
		end
		em:SetFaceColors(f, { cid, cid, cid })
	end
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(em))
	em:Destroy()
	assert(result == Enum.CreateContentResult.Success, "content: " .. tostring(result))
	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Massless = true
	part.Material = Enum.Material.SmoothPlastic
	return { part = part, base = part.Size, center = center }
end

-- The shape's template part (built once; a failure is remembered and warned once)
local function template(name: string): Template?
	local hit = templates[name]
	if hit ~= nil then
		return hit or nil
	end
	local ok, res = pcall(function(): Template
		local m = BUILD[name]()
		local t = bake(m, 1, #m.tris)
		if m.ink then
			t.plain, t.hull = bake(m, 1, m.ink - 1), bake(m, m.ink, #m.tris)
		end
		return t
	end)
	if not ok then
		warn("MeshFX: shape " .. name .. " not built: " .. tostring(res))
		templates[name] = false
		return nil
	end
	templates[name] = res
	return res
end

-- Client: build every shape now (in the background at the client's start, so the first blast does not wait).
function MeshFX.warm()
	for name in BUILD do
		template(name)
	end
end

---------------------------------------------------------------------------------------------- pieces
type Piece = {
	part: MeshPart,
	hull: MeshPart?, -- its ink outline, apart, while that fades
	hullT: Template?,
	t: Template,
	born: number,
	life: number,
	s0: Vector3,
	s1: Vector3,
	grow: number,
	shrink: number,
	shrinkTo: number?,
	t0: number,
	t1: number,
	fadeAt: number,
	ramp: Ramp?,
	cf: CFrame,
	move: Vector3,
	spin: Vector3?,
	fall: number,
	wobble: number,
	phase: number,
	follow: BasePart?,
}
export type Def = {
	shape: string,
	cf: CFrame, -- where the shape's origin goes (relative to `follow` when it follows)
	life: number,
	delay: number?,
	s0: Vector3 | number, -- studs per unit at the start (a number: the same on every axis)
	s1: (Vector3 | number)?, -- at full growth (default s0)
	grow: number?, -- s to grow from s0 to s1 (eased out); default a third of life
	shrink: number?, -- s at the end to fall back to s0
	shrinkTo: number?, -- (else s0) fall back only to this part of s1 while it fades: it fades out, not pops (2026-12-22)
	t0: number?, -- Transparency at the start
	t1: number?, -- at the end
	fadeAt: number?, -- the part of life (0..1) the fade starts
	colour: Color3?,
	ramp: Ramp?,
	neon: boolean?,
	move: Vector3?, -- studs over its life (eased out)
	spin: Vector3?, -- radians/s round its own axes
	fall: number?, -- (2026-12-22) gravity, studs/s/s, on top of `move` (thrown debris, cash, shards)
	wobble: number?, -- a breathing of its width (water)
	follow: BasePart?,
}

local pieces: { Piece } = {}
local folder: Folder? = nil
local stepper: RBXScriptConnection? = nil
local rng = Random.new()

local function v3(x: Vector3 | number): Vector3
	return if typeof(x) == "number" then Vector3.one * x else x :: Vector3
end

local function rampAt(ramp: Ramp, a: number): Color3
	for i = 2, #ramp do
		local t1 = ramp[i][1] :: number
		if a <= t1 then
			local t0 = ramp[i - 1][1] :: number
			return (ramp[i - 1][2] :: Color3):Lerp(ramp[i][2] :: Color3, (a - t0) / math.max(t1 - t0, 1e-4))
		end
	end
	return ramp[#ramp][2] :: Color3
end

MeshFX.INK_FADE = 0.15 -- s an outline takes to fade, just before its body does

-- Swaps an inked piece for its plain body and its outline, looking the same
local function split(p: Piece)
	local plain, hull = p.t.plain :: Template, p.t.hull :: Template
	local old = p.part
	local function twin(t: Template): MeshPart
		local c = t.part:Clone()
		c.Material, c.Color, c.Transparency = old.Material, old.Color, 0
		c.Parent = old.Parent
		return c
	end
	p.part, p.hull, p.t = twin(plain), twin(hull), plain
	p.hullT = hull
	old:Destroy()
end

-- Places a piece at its age; false when its life is over (the part is gone)
local function update(p: Piece, now: number): boolean
	local age = now - p.born
	if age < 0 then
		return true
	end
	if age >= p.life or (p.follow and not p.follow.Parent) then
		p.part:Destroy()
		if p.hull then
			p.hull:Destroy()
		end
		return false
	end
	local a = age / p.life
	local inkAt = math.max(p.fadeAt - MeshFX.INK_FADE / p.life, p.fadeAt * 0.3) -- (never at birth: add places it whole)
	if p.t.plain and a >= inkAt then
		split(p)
	end
	local g = if p.grow > 0 then math.clamp(age / p.grow, 0, 1) else 1
	local s = p.s0:Lerp(p.s1, 1 - (1 - g) ^ 3)
	if p.shrink > 0 and age > p.life - p.shrink then
		local k = (age - (p.life - p.shrink)) / p.shrink
		s = s:Lerp(if p.shrinkTo then p.s1 * p.shrinkTo else p.s0, k * k)
	end
	if p.wobble > 0 then
		local w = 1 + p.wobble * math.sin(age * 9 + p.phase)
		s = Vector3.new(s.X * w, s.Y, s.Z * (2 - w))
	end
	p.part.Size = p.t.base * s
	local f = if a > p.fadeAt then (a - p.fadeAt) / (1 - p.fadeAt) else 0
	p.part.Transparency = p.t0 + (p.t1 - p.t0) * f
	if p.ramp then
		p.part.Color = rampAt(p.ramp, a)
	end
	local cf = p.cf + p.move * (1 - (1 - a) ^ 2)
	if p.fall > 0 then
		cf -= Vector3.new(0, 0.5 * p.fall * age * age, 0)
	end
	if p.spin then
		cf *= CFrame.fromEulerAnglesXYZ(p.spin.X * age, p.spin.Y * age, p.spin.Z * age)
	end
	if p.follow then
		cf = p.follow.CFrame * cf
	end
	p.part.CFrame = cf * CFrame.new(p.t.center * s)
	local hull = p.hull
	if hull then
		local k = (a - inkAt) / (p.fadeAt - inkAt)
		if k >= 1 then
			hull:Destroy()
			p.hull = nil
		else
			local t = p.hullT :: Template
			hull.Size, hull.CFrame, hull.Transparency = t.base * s, cf * CFrame.new(t.center * s), math.max(k, 0)
		end
	end
	return true
end

local function step()
	local now = os.clock()
	for i = #pieces, 1, -1 do
		if not update(pieces[i], now) then
			table.remove(pieces, i)
		end
	end
end

local function holder(): Folder
	local f = folder
	if not f or not f.Parent then
		f = Instance.new("Folder")
		f.Name = "MeshFX"
		f.Parent = Workspace
		folder = f
	end
	return f :: Folder
end

-- Client: one piece; false when over budget or its shape is not available.
function MeshFX.add(d: Def): boolean
	if not RunService:IsClient() or #pieces >= (if PHONE then MeshFX.PHONE_MAX else MeshFX.MAX_PIECES) then
		return false
	end
	local t = template(d.shape)
	if not t then
		return false
	end
	local part = t.part:Clone()
	part.Material = if d.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color = d.colour or (if d.ramp then d.ramp[1][2] :: Color3 else WHITE)
	part.Transparency = 1
	local s0 = v3(d.s0)
	local p: Piece = {
		part = part,
		t = t,
		born = os.clock() + (d.delay or 0),
		life = d.life,
		s0 = s0,
		s1 = if d.s1 then v3(d.s1) else s0,
		grow = d.grow or d.life / 3,
		shrink = d.shrink or 0,
		shrinkTo = d.shrinkTo,
		t0 = if t.plain then 0 else d.t0 or 0, -- (an inked shape is solid until it fades: see Template)
		t1 = d.t1 or 1,
		fadeAt = d.fadeAt or 0.5,
		ramp = d.ramp,
		cf = d.cf,
		move = d.move or Vector3.zero,
		spin = d.spin,
		fall = d.fall or 0,
		wobble = d.wobble or 0,
		phase = rng:NextNumber(0, 6.28),
		follow = d.follow,
	}
	update(p, math.max(os.clock(), p.born))
	if (d.delay or 0) > 0 then
		part.Transparency = 1
	end
	part.Parent = holder()
	table.insert(pieces, p)
	if not stepper then
		stepper = RunService.RenderStepped:Connect(step)
	end
	return true
end

function MeshFX.alive(): number
	return #pieces
end

---------------------------------------------------------------------------------------------- styles
-- (2026-12-22; developer: "When an explosion happens, when it disappears, fade it out. and make it last longer"; picker
-- "2x longer") an explosion's puffs live BLAST_TIME times as long, drift on, and fade to nothing while shrinking only a
-- little (they shrank to a quarter as they cleared, which read as popping away); its flash (spikes, rings, cores) stays quick
MeshFX.BLAST_TIME = 2
MeshFX.BLAST_FADE = { fadeAt = 0.45, shrink = 0.45, shrinkTo = 0.7 } -- (the part of life the fade starts; shrink: of life)
local function n(k: number): number
	return if PHONE then math.max(1, math.ceil(k * MeshFX.PHONE_COUNT)) else k
end
local function puffName(i: number): string
	return "Puff" .. (i % 3 + 1)
end
local function turned(at: Vector3): CFrame
	return CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
end

-- Glow streaks thrown out of `at` (up-biased, or `low` along the ground, or `all` round)
local function spikes(at: Vector3, S: number, count: number, colour: Color3, mode: string?)
	for _ = 1, n(count) do
		local d = rng:NextUnitVector()
		if mode == "low" then
			d = Vector3.new(d.X, math.abs(d.Y) * 0.25 + 0.05, d.Z).Unit
		elseif mode ~= "all" then
			d = Vector3.new(d.X, math.abs(d.Y) + 0.15, d.Z).Unit
		end
		local L = S * rng:NextNumber(0.45, 0.8)
		local w = S * 0.06
		MeshFX.add({ shape = "Spike", neon = true, cf = CFrame.lookAt(at, at + d) * CFrame.Angles(-math.pi / 2, 0, 0),
			life = 0.26, delay = rng:NextNumber(0, 0.04), s0 = Vector3.new(w, L * 0.15, w),
			s1 = Vector3.new(w * 0.6, L, w * 0.6), grow = 0.1, fadeAt = 0.35, colour = colour, move = d * S * 0.25 })
	end
end
local function shockRing(at: Vector3, S: number, colour: Color3)
	MeshFX.add({ shape = "Ring", neon = true, cf = CFrame.new(at + Vector3.new(0, 0.3, 0)), life = 0.42,
		s0 = Vector3.new(S * 0.2, 1, S * 0.2), s1 = Vector3.new(S * 1.1, 1, S * 1.1), grow = 0.42, t0 = 0.1, fadeAt = 0.2,
		colour = colour })
end
local function cores(at: Vector3, S: number, count: number, colour: Color3, spread: number, life: number)
	for _ = 1, n(count) do
		MeshFX.add({ shape = "Blob", neon = true, cf = turned(at + rng:NextUnitVector() * S * spread), life = life,
			s0 = S * 0.05, s1 = S * 0.2, grow = 0.12, fadeAt = 0.3, colour = colour })
	end
end
-- A cluster of toon puffs round `at` within `radius` (times S), each `r0..r1` (times S) wide, rising `rise` (times S)
local function cluster(at: Vector3, S: number, count: number, ramp: Ramp, o: { [string]: any })
	for i = 1, n(count) do
		local d = rng:NextUnitVector()
		if o.up then
			d = Vector3.new(d.X, math.abs(d.Y) * 0.8 + 0.1, d.Z)
		end
		local r = S * rng:NextNumber(o.r0, o.r1)
		local life = rng:NextNumber(o.life * 0.85, o.life * 1.15) * MeshFX.BLAST_TIME
		local F = MeshFX.BLAST_FADE
		MeshFX.add({ shape = puffName(i), cf = turned(at + d * S * rng:NextNumber(0.05, o.radius)), life = life,
			delay = rng:NextNumber(0, o.stagger or 0.08), s0 = r * 0.25, s1 = r, grow = o.grow or 0.2,
			fadeAt = o.fadeAt or F.fadeAt, shrink = life * F.shrink, shrinkTo = F.shrinkTo,
			ramp = ramp, move = (d * (o.out or 0.25) + Vector3.yAxis * (o.rise or 0.35) * 1.4) * S })
	end
end

type Style = (cf: CFrame, S: number, colour: Color3?, seconds: number, follow: BasePart?) -> ()
local STYLES: { [string]: Style } = {}
MeshFX.STYLES = STYLES

-- a grenade (and a crew ability's blast): the cartoon cluster of orange and yellow puffs, sparks
STYLES.Grenade = function(cf, S)
	local o = cf.Position
	cluster(o, S, 9, MeshFX.FIREBALL, { up = true, radius = 0.32, r0 = 0.16, r1 = 0.26, life = 1.3 })
	cores(o + Vector3.new(0, S * 0.12, 0), S, 3, C(255, 236, 160), 0.08, 0.32)
	spikes(o, S, 8, C(255, 220, 120))
	shockRing(o, S, C(255, 210, 140))
end
-- the RPG: a tall dark anime smoke stack with fire in its heart and long spike lines
STYLES.RPG = function(cf, S)
	local o = cf.Position
	for i = 1, n(10) do
		local h = rng:NextNumber(0, 1)
		local r = S * rng:NextNumber(0.16, 0.24) * (1 - h * 0.3)
		local at = o + Vector3.new(rng:NextNumber(-1, 1) * S * 0.18, h * S * 0.75, rng:NextNumber(-1, 1) * S * 0.18)
		local life = rng:NextNumber(1.6, 2.2) * MeshFX.BLAST_TIME
		MeshFX.add({ shape = puffName(i), cf = turned(at), life = life, delay = h * 0.22, s0 = r * 0.3, s1 = r, grow = 0.25,
			fadeAt = 0.5, shrink = life * 0.4, shrinkTo = 0.75, ramp = MeshFX.DARKSMOKE, move = Vector3.new(0, S * 0.6, 0) })
	end
	cores(o + Vector3.new(0, S * 0.2, 0), S, 4, C(255, 150, 50), 0.15, 0.45)
	spikes(o + Vector3.new(0, S * 0.15, 0), S * 1.2, 10, C(255, 235, 190))
	shockRing(o, S, C(255, 170, 80))
end
-- a car going up: toon puffs rolling out along the ground, low glow streaks, a fireball over the wreck
STYLES.Car = function(cf, S)
	local o = cf.Position - Vector3.new(0, S * 0.1, 0)
	local count = n(11)
	for i = 1, count do
		local a = (i / count) * 2 * math.pi + rng:NextNumber(-0.25, 0.25)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local r = S * rng:NextNumber(0.13, 0.2)
		local life = rng:NextNumber(1.2, 1.7) * MeshFX.BLAST_TIME
		MeshFX.add({ shape = puffName(i), cf = turned(o + dir * S * rng:NextNumber(0.15, 0.4)),
			life = life, delay = rng:NextNumber(0, 0.06), s0 = Vector3.new(r * 0.3, r * 0.2, r * 0.3),
			s1 = Vector3.new(r * 1.1, r * 0.75, r * 1.1), grow = 0.22, fadeAt = 0.45, shrink = life * 0.45, shrinkTo = 0.7,
			ramp = MeshFX.FIREBALL, move = dir * S * 0.55 + Vector3.new(0, S * 0.15, 0) })
	end
	cluster(o + Vector3.new(0, S * 0.15, 0), S, 3, MeshFX.FIREBALL, { up = true, radius = 0.12, r0 = 0.18, r1 = 0.24,
		life = 1.6, rise = 0.35, out = 0.1 })
	cores(o + Vector3.new(0, S * 0.12, 0), S, 3, C(255, 220, 140), 0.1, 0.35)
	spikes(o, S, 10, C(255, 190, 90), "low")
	shockRing(o, S * 1.1, C(255, 190, 120))
end
-- a petrol pump: the biggest fireball, on a stem of smoke
STYLES.Pump = function(cf, S)
	local o = cf.Position
	local c = o + Vector3.new(0, S * 0.35, 0)
	cluster(c, S, 14, MeshFX.FIREBALL, { radius = 0.3, r0 = 0.18, r1 = 0.28, life = 2.3, grow = 0.3, out = 0.3, rise = 0.6,
		stagger = 0.1 })
	for i = 1, n(5) do
		local h = i / 5
		MeshFX.add({ shape = puffName(i), cf = turned(o + Vector3.new(0, S * 0.35 * h, 0)), life = 2.2 * MeshFX.BLAST_TIME,
			delay = 0.15 + h * 0.1, s0 = S * 0.05, s1 = S * (0.13 - 0.03 * h), grow = 0.4, fadeAt = 0.45,
			shrink = 2.2 * MeshFX.BLAST_TIME * 0.45, shrinkTo = 0.7, ramp = MeshFX.DARKSMOKE, move = Vector3.new(0, S * 0.45, 0) })
	end
	cores(c, S * 1.3, 5, C(255, 240, 170), 0.1, 0.5)
	spikes(c, S, 12, C(255, 225, 140))
	shockRing(o, S * 1.2, C(255, 190, 110))
end
-- a heist C4 charge: the blue anime blast: dark smoke, blue fire inside, blue spike lines
STYLES.C4 = function(cf, S)
	local o = cf.Position
	cluster(o, S, 9, MeshFX.BLUESMOKE, { up = true, radius = 0.3, r0 = 0.17, r1 = 0.25, life = 1.6, rise = 0.35, out = 0.2 })
	cores(o + Vector3.new(0, S * 0.12, 0), S, 4, C(110, 190, 255), 0.12, 0.5)
	spikes(o + Vector3.new(0, S * 0.1, 0), S * 1.1, 10, C(170, 225, 255))
	shockRing(o, S, C(120, 190, 255))
end
-- (2026-12-22; developer: "Give VFX for cars when you nitro"; picker "Cartoon jets + burst") nitro, with VehicleFX:
-- NitroJet  a cartoon flame jet out of one exhaust: `cf` the exhaust in `follow`'s space, its +Y pointing back; a blue
--           cone round a white-hot core riding the car, flickering (VehicleFX re-makes it every JET_EVERY s), and a toon
--           puff left behind in the air now and then, so a boosting car draws a trail of blue puffs
-- NitroBurst  the kick-in: a ring facing back behind the car, blue toon puffs thrown back, spike lines back
STYLES.NitroJet = function(cf, S, colour, _, follow)
	local L = S * rng:NextNumber(0.85, 1.3)
	local w = S * 0.3
	MeshFX.add({ shape = "Spike", neon = true, follow = follow, cf = cf, life = 0.13, s0 = Vector3.new(w, L * 0.55, w),
		s1 = Vector3.new(w * 1.15, L, w * 1.15), grow = 0.05, t0 = 0.1, fadeAt = 0.45, colour = colour or C(70, 160, 255),
		wobble = 0.2 })
	MeshFX.add({ shape = "Spike", neon = true, follow = follow, cf = cf, life = 0.1, s0 = Vector3.new(w * 0.45, L * 0.3, w * 0.45),
		s1 = Vector3.new(w * 0.5, L * 0.55, w * 0.5), grow = 0.04, fadeAt = 0.5, colour = C(235, 250, 255) })
	if follow and rng:NextNumber() < (if PHONE then 0.25 else 0.5) then
		local world = follow.CFrame * cf
		local back = world.UpVector
		local r = S * rng:NextNumber(0.28, 0.42)
		local life = rng:NextNumber(0.35, 0.5)
		MeshFX.add({ shape = puffName(math.random(1, 3)), cf = turned(world.Position + back * L * 0.7), life = life,
			s0 = r * 0.4, s1 = r, grow = 0.1, fadeAt = 0.35, shrink = life * 0.5, shrinkTo = 0.6, ramp = MeshFX.NITRO,
			move = back * S * 0.6 + Vector3.new(0, S * 0.25, 0) })
	end
end
STYLES.NitroBurst = function(cf, S, colour, _, follow)
	local world = if follow then follow.CFrame * cf else cf -- (left in the air: the car shoots away from it)
	local o, back = world.Position, world.UpVector
	MeshFX.add({ shape = "Ring", neon = true, cf = world, life = 0.38, s0 = Vector3.new(S * 0.3, 1, S * 0.3),
		s1 = Vector3.new(S * 1.6, 1, S * 1.6), grow = 0.38, t0 = 0.15, fadeAt = 0.25, colour = colour or C(130, 210, 255) })
	MeshFX.add({ shape = "Ring", neon = true, cf = world + back * S * 0.5, life = 0.32, delay = 0.06,
		s0 = Vector3.new(S * 0.2, 1, S * 0.2), s1 = Vector3.new(S * 1.1, 1, S * 1.1), grow = 0.32, t0 = 0.3, fadeAt = 0.2,
		colour = C(235, 250, 255) })
	for i = 1, n(7) do
		local d = (back + rng:NextUnitVector() * 0.55).Unit
		local r = S * rng:NextNumber(0.22, 0.34)
		local life = rng:NextNumber(0.55, 0.8)
		MeshFX.add({ shape = puffName(i), cf = turned(o + d * S * 0.2), life = life, delay = rng:NextNumber(0, 0.05),
			s0 = r * 0.3, s1 = r, grow = 0.15, fadeAt = 0.4, shrink = life * 0.45, shrinkTo = 0.65, ramp = MeshFX.NITRO,
			move = d * S * 1.4 + Vector3.new(0, S * 0.2, 0) })
	end
	for _ = 1, n(7) do
		local d = (back + rng:NextUnitVector() * 0.35).Unit
		local L = S * rng:NextNumber(0.9, 1.4)
		local w = S * 0.07
		MeshFX.add({ shape = "Spike", neon = true, cf = CFrame.lookAt(o, o + d) * CFrame.Angles(-math.pi / 2, 0, 0),
			life = 0.24, delay = rng:NextNumber(0, 0.04), s0 = Vector3.new(w, L * 0.15, w), s1 = Vector3.new(w * 0.6, L, w * 0.6),
			grow = 0.1, fadeAt = 0.35, colour = C(200, 235, 255), move = d * S * 0.6 })
	end
end
-- a burst hydrant: the anime water splash (the developer's reference, a Blender toon-water tutorial): a lumpy turning
-- column of deep blue, cyan and white, a torn crown and a bell of water at its top, a splash crown at its foot, rings
-- running down it and out over the ground
STYLES.Geyser = function(cf, S, _, seconds)
	seconds = math.max(seconds, 1.5)
	local o = cf.Position
	local H, R = S * 4, S * 0.55
	MeshFX.add({ shape = "Column", cf = CFrame.new(o), life = seconds, s0 = Vector3.new(R * 0.6, H * 0.05, R * 0.6),
		s1 = Vector3.new(R, H, R), grow = 0.35, shrink = 0.45, t0 = 0.05, fadeAt = 0.93, spin = Vector3.new(0, 2.2, 0),
		wobble = 0.06 })
	MeshFX.add({ shape = "Crown", cf = CFrame.new(o + Vector3.new(0, H * 0.9, 0)), life = seconds - 0.3, delay = 0.3,
		s0 = Vector3.new(R * 0.4, R * 0.2, R * 0.4), s1 = Vector3.new(R * 1.6, R * 1.2, R * 1.6), grow = 0.25, shrink = 0.3,
		t0 = 0.05, fadeAt = 0.93, spin = Vector3.new(0, -1.6, 0), wobble = 0.08 })
	MeshFX.add({ shape = "Bell", cf = CFrame.new(o + Vector3.new(0, H * 0.97, 0)), life = seconds - 0.3, delay = 0.3,
		s0 = Vector3.new(R * 0.5, R * 0.3, R * 0.5), s1 = Vector3.new(R * 2.3, R * 1.1, R * 2.3), grow = 0.3, shrink = 0.3,
		t0 = 0.05, fadeAt = 0.93, spin = Vector3.new(0, 1.2, 0), wobble = 0.1 })
	MeshFX.add({ shape = "Crown", cf = CFrame.new(o), life = seconds, s0 = Vector3.new(R * 0.5, R * 0.2, R * 0.5),
		s1 = Vector3.new(R * 1.9, R * 1.1, R * 1.9), grow = 0.25, shrink = 0.3, t0 = 0.05, fadeAt = 0.93,
		spin = Vector3.new(0, -1.2, 0), wobble = 0.1 })
	task.spawn(function()
		local stop = os.clock() + seconds - 0.4
		local k = 0
		while os.clock() < stop do
			k += 1
			MeshFX.add({ shape = "Ring", cf = CFrame.new(o + Vector3.new(0, 0.2, 0)), life = 0.8,
				s0 = Vector3.new(R * 0.9, 1, R * 0.9), s1 = Vector3.new(R * 3.2, 1, R * 3.2), grow = 0.8, t0 = 0.15, fadeAt = 0.1,
				colour = C(215, 245, 255) })
			if k % 2 == 0 then -- a ring running down the column
				MeshFX.add({ shape = "Ring", cf = CFrame.new(o + Vector3.new(0, H * 0.9, 0)), life = 0.9,
					s0 = Vector3.new(R * 1.15, 1, R * 1.15), s1 = Vector3.new(R * 1.5, 1, R * 1.5), grow = 0.9, t0 = 0.25,
					t1 = 0.9, fadeAt = 0.6, colour = C(190, 240, 255), move = Vector3.new(0, -H * 0.85, 0) })
			end
			task.wait(if PHONE then 0.55 else 0.3)
		end
	end)
end
-- a roll (the developer's reference clip): big faint wind crescents turning round the body in the roll's plane, a ring
-- across it, and a ring on the ground where it started
STYLES.RollWind = function(cf, S, colour, _, follow)
	local plane = (if follow then CFrame.new() else cf) * CFrame.Angles(0, 0, math.pi / 2) -- (the body's up-forward plane)
	local col = colour or WHITE
	MeshFX.add({ shape = "Crescent", neon = true, follow = follow, cf = plane, life = 0.45, s0 = S * 0.45, s1 = S * 0.6,
		grow = 0.45, t0 = 0.55, fadeAt = 0.2, colour = col, spin = Vector3.new(0, -16, 0) })
	MeshFX.add({ shape = "Crescent", neon = true, follow = follow, cf = plane * CFrame.Angles(0, 2, 0), life = 0.42,
		delay = 0.12, s0 = S * 0.6, s1 = S * 0.8, grow = 0.42, t0 = 0.68, fadeAt = 0.2, colour = col,
		spin = Vector3.new(0, -12, 0) })
	MeshFX.add({ shape = "Ring", neon = true, follow = follow, cf = plane, life = 0.3, s0 = S * 0.25, s1 = S * 0.55,
		grow = 0.3, t0 = 0.62, fadeAt = 0.1, colour = col })
	local ground = (if follow then follow.CFrame else cf).Position - Vector3.new(0, 2.8, 0)
	MeshFX.add({ shape = "Ring", neon = true, cf = CFrame.new(ground), life = 0.4, s0 = Vector3.new(S * 0.15, 1, S * 0.15),
		s1 = Vector3.new(S * 0.6, 1, S * 0.6), grow = 0.4, t0 = 0.4, fadeAt = 0.1, colour = col })
end
-- a big reveal or a killing blow: spike lines all round and two shock rings (one flat, one facing you)
STYLES.Shock = function(cf, S, colour)
	local o = cf.Position
	local col = colour or C(255, 245, 220)
	spikes(o, S, 12, col, "all")
	shockRing(o - Vector3.new(0, S * 0.2, 0), S, col)
	local camera = Workspace.CurrentCamera
	if camera then
		MeshFX.add({ shape = "Ring", neon = true, cf = CFrame.lookAt(o, camera.CFrame.Position) * CFrame.Angles(-math.pi / 2, 0, 0),
			life = 0.35, s0 = S * 0.15, s1 = S * 0.7, grow = 0.35, t0 = 0.2, fadeAt = 0.2, colour = col })
	end
end

---------------------------------------------------------------------------------------------- 2026-12-22: more 3D
-- (developer: "I really like the 3d cartoon-like vfx, find more situations around the map that we can add more of it";
-- picker: cars, weapons, robbery, movement and world). Each is short, few pieces, halved on phones (n), and skipped
-- where it would sit in your own face.

-- a puff of toon smoke or dust (one piece)
local function puffAt(at: Vector3, r: number, life: number, move: Vector3, o: { [string]: any }?)
	local x = o or {}
	MeshFX.add({ shape = puffName(rng:NextInteger(1, 3)), cf = turned(at), life = life, delay = x.delay,
		s0 = r * 0.3, s1 = r, grow = x.grow or 0.15, fadeAt = x.fadeAt or 0.35, shrink = life * 0.5,
		shrinkTo = 0.65, ramp = if x.colour then nil else (x.ramp or MeshFX.DUSTY), colour = x.colour, move = move })
end
-- cartoon stars popping out of `at` and falling, spinning
local function stars(at: Vector3, S: number, count: number, colour: Color3?, spread: number)
	for _ = 1, n(count) do
		local d = rng:NextUnitVector()
		d = Vector3.new(d.X, math.abs(d.Y) * 0.7 + 0.3, d.Z).Unit
		local r = S * rng:NextNumber(0.09, 0.14)
		MeshFX.add({ shape = "Star", cf = CFrame.new(at) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), 0),
			life = 0.6, delay = rng:NextNumber(0, 0.05), s0 = r * 0.2, s1 = r, grow = 0.12, fadeAt = 0.55,
			colour = colour or STAR, move = d * S * spread, fall = S * 1.2,
			spin = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-10, 10), 0) })
	end
end
-- debris rocks thrown along `dir` (spread round it), falling
local function chunks(at: Vector3, S: number, count: number, dir: Vector3, colour: Color3, size: number)
	for _ = 1, n(count) do
		local d = (dir + rng:NextUnitVector() * 0.65).Unit
		local r = S * rng:NextNumber(size * 0.6, size)
		MeshFX.add({ shape = "Chunk", cf = turned(at), life = 0.75, s0 = r, s1 = r, grow = 0, fadeAt = 0.7, colour = colour,
			move = (d + Vector3.yAxis * 0.5) * S * 0.6, fall = S * 3, spin = rng:NextUnitVector() * 10 })
	end
end
local GROUND = RaycastParams.new()
GROUND.RespectCanCollide = true
local function nearCamera(at: Vector3, within: number): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - at).Magnitude < within
end

-- toon dust thrown out along the ground (a hard landing, a slam, a tackle, a car landing a jump, a prop knocked down)
STYLES.Dust = function(cf, S, colour)
	local o = cf.Position
	-- (a blow's point is at the body: the dust goes down to the ground under it)
	local below = Workspace:Raycast(o + Vector3.new(0, 1, 0), Vector3.new(0, -9, 0), GROUND)
	if below then
		o = below.Position
	end
	local count = 6
	for i = 1, n(count) do
		local d = around((i / count + rng:NextNumber(-0.06, 0.06)) * 2 * math.pi)
		puffAt(o + d * S * 0.15, S * rng:NextNumber(0.16, 0.24), rng:NextNumber(0.75, 1),
			d * S * 0.45 + Vector3.yAxis * S * 0.12, { delay = rng:NextNumber(0, 0.04), colour = colour })
	end
	MeshFX.add({ shape = "Ring", cf = CFrame.new(o + Vector3.new(0, 0.2, 0)), life = 0.35, s0 = Vector3.new(S * 0.15, 1, S * 0.15),
		s1 = Vector3.new(S * 0.7, 1, S * 0.7), grow = 0.35, t0 = 0.2, fadeAt = 0.2, colour = colour or C(245, 236, 216) })
end
-- a car's crash: grey puffs burst out, cartoon stars, white streaks
STYLES.Crash = function(cf, S)
	local o = cf.Position
	for _ = 1, n(4) do
		local d = rng:NextUnitVector()
		d = Vector3.new(d.X, math.abs(d.Y) * 0.6 + 0.2, d.Z).Unit
		puffAt(o, S * rng:NextNumber(0.13, 0.2), rng:NextNumber(0.8, 1.1), d * S * 0.4, { delay = rng:NextNumber(0, 0.05) })
	end
	stars(o, S, 4, nil, 0.45)
	spikes(o, S * 0.7, 5, C(255, 240, 200), "all")
end
-- a melee blow: a big star POW facing you, small stars flying, streaks
STYLES.Pow = function(cf, S, colour)
	local o = cf.Position
	local camera = Workspace.CurrentCamera
	local facing = if camera then CFrame.lookAt(o, camera.CFrame.Position) * CFrame.Angles(-math.pi / 2, 0, 0) else cf
	MeshFX.add({ shape = "Star", cf = facing * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0), life = 0.36, s0 = S * 0.08,
		s1 = S * 0.32, grow = 0.08, fadeAt = 0.6, shrink = 0.12, shrinkTo = 0.8, colour = colour or STAR })
	stars(o, S, 3, colour, 0.5)
	spikes(o, S * 0.6, 6, C(255, 250, 230), "all")
end
-- gun smoke: one toon puff drifting off the muzzle (never on your own first-person gun: it would fill the screen)
STYLES.MuzzleSmoke = function(cf, S)
	if nearCamera(cf.Position, 7.5) then
		return
	end
	local fwd = cf.LookVector
	puffAt(cf.Position + fwd * S * 0.3, S * rng:NextNumber(0.3, 0.4), 0.7, fwd * S * 0.9 + Vector3.yAxis * S * 0.5,
		{ grow = 0.12, fadeAt = 0.25, colour = C(215, 212, 208) })
end
-- a shotgun's blast: a cone of hot puffs growing down the barrel's line, and streaks
STYLES.ShotgunCone = function(cf, S)
	if nearCamera(cf.Position, 7.5) then
		return
	end
	local o, fwd = cf.Position, cf.LookVector
	local count = 5
	for i = 1, n(count) do
		local k = i / count
		local d = (fwd + rng:NextUnitVector() * 0.22).Unit
		puffAt(o + d * S * (0.3 + 1.2 * k), S * (0.18 + 0.22 * k), rng:NextNumber(0.5, 0.75), d * S * 0.8 + Vector3.yAxis * S * 0.2,
			{ delay = k * 0.03, grow = 0.1, fadeAt = 0.3, ramp = MeshFX.MUZZLE })
	end
	for _ = 1, n(4) do
		local d = (fwd + rng:NextUnitVector() * 0.15).Unit
		MeshFX.add({ shape = "Spike", neon = true, cf = CFrame.lookAt(o, o + d) * CFrame.Angles(-math.pi / 2, 0, 0), life = 0.12,
			s0 = Vector3.new(S * 0.05, S * 0.3, S * 0.05), s1 = Vector3.new(S * 0.03, S * 1.6, S * 0.03), grow = 0.06,
			fadeAt = 0.3, colour = C(255, 225, 140) })
	end
end
-- a round into a wall: a dust puff off the surface (cf looks along its normal) and rocks of it
STYLES.Chunks = function(cf, S, colour)
	local o, nrm = cf.Position, cf.LookVector
	puffAt(o + nrm * S * 0.1, S * 0.16, 0.6, nrm * S * 0.3 + Vector3.yAxis * S * 0.15, { grow = 0.12, fadeAt = 0.3 })
	chunks(o, S, 3, nrm, colour or C(150, 142, 132), 0.07)
end
-- a vault, a safe or an ATM blown or torn out: a ring of dust, rubble, stars
STYLES.Rubble = function(cf, S, colour)
	local o = cf.Position
	for i = 1, n(6) do
		local d = around((i / 6 + rng:NextNumber(-0.08, 0.08)) * 2 * math.pi)
		puffAt(o + d * S * 0.1, S * rng:NextNumber(0.14, 0.22), rng:NextNumber(1, 1.3), d * S * 0.5 + Vector3.yAxis * S * 0.25,
			{ delay = rng:NextNumber(0, 0.06) })
	end
	chunks(o, S, 7, Vector3.yAxis, colour or C(140, 140, 146), 0.06)
	stars(o, S, 2, nil, 0.5)
end
-- 3D cash bursting up and fluttering down, spinning
STYLES.Cash = function(cf, S)
	local o = cf.Position
	for _ = 1, n(10) do
		local d = rng:NextUnitVector()
		d = Vector3.new(d.X * 0.7, math.abs(d.Y) * 0.5 + 0.6, d.Z * 0.7)
		local L = S * 0.22
		MeshFX.add({ shape = "Bill", cf = CFrame.new(o) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), 0),
			life = rng:NextNumber(1.1, 1.5), delay = rng:NextNumber(0, 0.1), s0 = L * 0.3, s1 = L, grow = 0.12, fadeAt = 0.75,
			move = d * S * 1.1, fall = S * 0.9, spin = Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-9, 9), rng:NextNumber(-6, 6)) })
	end
end
-- glass shot through: shards thrown out of the pane (cf looks along its normal), falling, spinning
STYLES.Glass = function(cf, S)
	local o, nrm = cf.Position, cf.LookVector
	for _ = 1, n(7) do
		local d = (nrm + rng:NextUnitVector() * 0.7).Unit
		local r = S * rng:NextNumber(0.06, 0.12)
		MeshFX.add({ shape = "Shard", cf = CFrame.new(o) * CFrame.Angles(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), 0),
			life = 0.75, s0 = r, s1 = r, grow = 0, fadeAt = 0.65, move = d * S * 0.7, fall = S * 3.5,
			spin = rng:NextUnitVector() * 12 })
	end
end
-- a drifting car's tyre smoke: one white toon puff left on the road
STYLES.TyrePuff = function(cf, S)
	local life = rng:NextNumber(0.9, 1.2)
	puffAt(cf.Position, S * rng:NextNumber(0.35, 0.5), life,
		Vector3.new(rng:NextNumber(-0.3, 0.3), 0.5, rng:NextNumber(-0.3, 0.3)) * S, { grow = 0.25, fadeAt = 0.3,
			colour = C(234, 232, 230) })
end
-- a car scraping a wall: low sparks and now and then a puff
STYLES.Scrape = function(cf, S)
	local o = cf.Position
	spikes(o, S, 3, C(255, 200, 110), "low")
	if rng:NextNumber() < 0.4 then
		puffAt(o, S * 0.25, 0.6, Vector3.yAxis * S * 0.3, { fadeAt = 0.3 })
	end
end

-- Client: play `style` at `cf`, `size` studs (the effect's size), for `seconds` when it lasts (the geyser), on `follow`
-- when it rides a moving part (`cf` is then ignored). Returns the pieces alive afterwards (0: nothing played).
function MeshFX.play(style: string, cf: CFrame, size: number, colour: Color3?, seconds: number?, follow: BasePart?): number
	local fn = STYLES[style]
	if not fn or not RunService:IsClient() then
		return 0
	end
	local before = #pieces
	fn(cf, size, colour, seconds or 0, follow)
	return #pieces - before
end

return MeshFX

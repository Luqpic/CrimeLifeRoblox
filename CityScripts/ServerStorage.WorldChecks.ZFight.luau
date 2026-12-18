--!strict
-- Z-fighting finder (2026-12-11, the developer: "I notice z-fighting in the map, fix that and ensure it never happens
-- again in the future"). Two faces z-fight when they face the same way, lie in (nearly) the same plane and overlap:
-- the renderer cannot tell which is in front and they flicker. Counted: faces under EXACT (0.005 studs) apart, which
-- flicker at any distance, and big faces (both at least BIG_AREA, 16 square studs) under GAP (0.05) apart, because
-- depth precision falls with distance and a 0.03-stud layer over a road flickers a few hundred studs away. Small faces
-- that close (a pile of 0.033-stud paper sheets) are seen only up close, where they hold. A pair whose shared patch
-- is covered (a solid part fills the point 0.02 in front of it, as when two layers recede behind a wall's face) cannot
-- be seen and is not counted.
--
-- ZFight.roots() -> the world to check: every Workspace child but the moving things in SKIP and characters.
-- ZFight.scan(roots, yieldEvery?) -> { { a: BasePart, b: BasePart, normal: Vector3, gap: number } }
--   Faces read: every face of a block Part, the bottom and the tall back face of a WedgePart, and the face of any
--   Decal or Texture on an invisible part (a decal carrier hovering over a surface counts). Skipped: invisible parts
--   without a decal, parts with a mesh (SpecialMesh, BlockMesh), MeshParts, unions, balls, cylinders and wedge slopes
--   (their faces are not flat rectangles), and anything under a name in SKIP or inside a model with a Humanoid.
-- ZFight.fix(pair, quarantine) -> what it did: the smaller face's part grows GAP + 0.01 in front of the larger face
--   (the larger part does not move, so no gap opens and a stripe or sign stays on top); a part already grown MAX_GROW
--   (0.25) recedes behind the larger face instead (its far side stays put); an exact duplicate part is moved to the
--   quarantine folder. Every part it touches keeps its first Size and CFrame in the ZFightSize / ZFightCFrame
--   attributes (to undo: set them back).
-- Far (2026-12-18, the developer: "I notice the buildings have some z-fighting"): 0.06 apart still flickers on a
-- building or a skyline block a few hundred studs off. ZFight.farRoots() (the city's buildings and the skyline) are held
-- to FAR_GAP: scan(ZFight.farRoots(), n, ZFight.FAR_GAP) and fix(pair, q, ZFight.FAR_GAP) step them 0.2 apart.
-- Users: ServerStorage.UnitTest.Cases.ZFighting_Test (the guard: any pair fails the city suite),
-- CityMerge/builds/2026-12-11-zfight-fix.luau and 2026-12-18-zfight-far.luau (the fixes) and every build that places
-- parts (run the scan after it).
local ZFight = {}

ZFight.GAP = 0.05
ZFight.FAR_GAP = 0.19
ZFight.EXACT = 0.005
ZFight.BIG_AREA = 16
ZFight.MAX_GROW = 0.5 -- 0.25 until 2026-12-18; a part grown 0.06 must find room to stand 0.2 clear
ZFight.SKIP = {
	Civilians = true, Enemies = true, Police = true, Traffic = true, PlayerCars = true, PoliceCars = true,
	CarReview = true, DriveTest = true, Testing = true, FX = true, AnimVM = true, CityLifeFX = true,
}
local CELL = 48
local MIN_OVERLAP = 0.05 -- faces that only touch along an edge do not flicker

type Face = { part: BasePart, n: Vector3, c: Vector3, u: Vector3, v: Vector3, hu: number, hv: number, d: number, area: number }
export type Pair = { a: BasePart, b: BasePart, normal: Vector3, gap: number }

function ZFight.farRoots(): { Instance }
	local list = {}
	local map = workspace:FindFirstChild("Map")
	for _, path in { { "City", "Buildings" }, { "Atmosphere", "Skyline" } } do
		local node = map and map:FindFirstChild(path[1])
		node = node and node:FindFirstChild(path[2])
		if node then
			table.insert(list, node)
		end
	end
	return list
end

function ZFight.roots(): { Instance }
	local list = {}
	for _, c in workspace:GetChildren() do
		if not ZFight.SKIP[c.Name] and not c:IsA("Terrain") and not c:IsA("Camera")
			and not (c:IsA("Model") and c:FindFirstChildOfClass("Humanoid")) then
			table.insert(list, c)
		end
	end
	return list
end

local function face(part: BasePart, id: Enum.NormalId, list: { Face })
	local cf, s = part.CFrame, part.Size
	local R, U, L = cf.RightVector, cf.UpVector, cf.LookVector
	local n, c, u, v, hu, hv
	if id == Enum.NormalId.Right or id == Enum.NormalId.Left then
		n = if id == Enum.NormalId.Right then R else -R
		u, v, hu, hv = U, L, s.Y / 2, s.Z / 2
		c = cf.Position + n * (s.X / 2)
	elseif id == Enum.NormalId.Top or id == Enum.NormalId.Bottom then
		n = if id == Enum.NormalId.Top then U else -U
		u, v, hu, hv = R, L, s.X / 2, s.Z / 2
		c = cf.Position + n * (s.Y / 2)
	else
		n = if id == Enum.NormalId.Back then L else -L
		u, v, hu, hv = R, U, s.X / 2, s.Y / 2
		c = cf.Position + n * (s.Z / 2)
	end
	table.insert(list, { part = part, n = n, c = c, u = u, v = v, hu = hu, hv = hv, d = n:Dot(c), area = 4 * hu * hv })
end

local ALL = { Enum.NormalId.Right, Enum.NormalId.Left, Enum.NormalId.Top, Enum.NormalId.Bottom, Enum.NormalId.Back, Enum.NormalId.Front }

local function facesOf(part: BasePart, list: { Face })
	local isBlock = part:IsA("Part") and part.Shape == Enum.PartType.Block
	if not (isBlock or part:IsA("WedgePart")) or part:FindFirstChildWhichIsA("DataModelMesh") then
		return
	end
	if part.Transparency < 0.98 then
		if isBlock then
			for _, id in ALL do
				face(part, id, list)
			end
		else
			face(part, Enum.NormalId.Bottom, list)
			face(part, Enum.NormalId.Back, list)
		end
	else
		for _, d in part:GetChildren() do
			if (d:IsA("Decal") or d:IsA("Texture")) and d.Transparency < 0.98 then
				face(part, d.Face, list)
			end
		end
	end
end

local function collect(node: Instance, list: { Face })
	for _, child in node:GetChildren() do
		if ZFight.SKIP[child.Name] or (child:IsA("Model") and child:FindFirstChildOfClass("Humanoid")) then
			continue
		end
		if child:IsA("BasePart") then
			facesOf(child, list)
		end
		collect(child, list)
	end
end

-- do two same-plane rectangles overlap by more than MIN_OVERLAP on every separating axis?
local function overlap(a: Face, b: Face): boolean
	for _, axis in { a.u, a.v, b.u, b.v } do
		local ca, cb = a.c:Dot(axis), b.c:Dot(axis)
		local ra = math.abs(a.u:Dot(axis)) * a.hu + math.abs(a.v:Dot(axis)) * a.hv
		local rb = math.abs(b.u:Dot(axis)) * b.hu + math.abs(b.v:Dot(axis)) * b.hv
		if math.min(ca + ra, cb + rb) - math.max(ca - ra, cb - rb) <= MIN_OVERLAP then
			return false
		end
	end
	return true
end

-- is the middle of the shared patch covered by a solid third part just in front of it?
local coverParams = OverlapParams.new()
coverParams.FilterType = Enum.RaycastFilterType.Exclude
local PROBE = Vector3.new(0.01, 0.01, 0.01)
local function covered(a: Face, b: Face): boolean
	local point = a.c
	for _, axis in { a.u, a.v } do
		local ca, cb = a.c:Dot(axis), b.c:Dot(axis)
		local ra = math.abs(a.u:Dot(axis)) * a.hu + math.abs(a.v:Dot(axis)) * a.hv
		local rb = math.abs(b.u:Dot(axis)) * b.hu + math.abs(b.v:Dot(axis)) * b.hv
		local mid = (math.max(ca - ra, cb - rb) + math.min(ca + ra, cb + rb)) / 2
		point += axis * (mid - ca)
	end
	point += a.n * (math.max(a.d, b.d) - a.d + 0.02)
	coverParams.FilterDescendantsInstances = { a.part, b.part }
	for _, p in workspace:GetPartBoundsInBox(CFrame.new(point), PROBE, coverParams) do
		if p.Transparency < 0.5 then
			return true
		end
	end
	return false
end

local function normalKey(n: Vector3): number
	return (math.round(n.X * 500) + 500) * 1002001 + (math.round(n.Y * 500) + 500) * 1001 + (math.round(n.Z * 500) + 500)
end

function ZFight.scan(roots: { Instance }, yieldEvery: number?, gap: number?): { Pair }
	local GAP = gap or ZFight.GAP
	local faces: { Face } = {}
	for _, root in roots do
		if root:IsA("BasePart") then
			facesOf(root, faces)
		end
		collect(root, faces)
		if yieldEvery then
			task.wait()
		end
	end
	-- grid[normal][slab][cell] = faces; a face goes in every cell its extent covers
	local grid: { [number]: { [number]: { [number]: { Face } } } } = {}
	for fi, f in faces do
		local nk = normalKey(f.n)
		local slab = math.floor(f.d / GAP)
		local byNormal = grid[nk]
		if not byNormal then
			byNormal = {}
			grid[nk] = byNormal
		end
		local bySlab = byNormal[slab]
		if not bySlab then
			bySlab = {}
			byNormal[slab] = bySlab
		end
		local ex = math.abs(f.u.X) * f.hu + math.abs(f.v.X) * f.hv
		local ey = math.abs(f.u.Y) * f.hu + math.abs(f.v.Y) * f.hv
		local ez = math.abs(f.u.Z) * f.hu + math.abs(f.v.Z) * f.hv
		for gx = math.floor((f.c.X - ex) / CELL), math.floor((f.c.X + ex) / CELL) do
			for gy = math.floor((f.c.Y - ey) / CELL), math.floor((f.c.Y + ey) / CELL) do
				for gz = math.floor((f.c.Z - ez) / CELL), math.floor((f.c.Z + ez) / CELL) do
					local cell = (gx + 2000) * 16000000 + (gy + 2000) * 4000 + (gz + 2000)
					local bucket = bySlab[cell]
					if not bucket then
						bucket = {}
						bySlab[cell] = bucket
					end
					table.insert(bucket, f)
				end
			end
		end
		if yieldEvery and fi % yieldEvery == 0 then
			task.wait()
		end
	end
	local found: { Pair } = {}
	local seen: { [BasePart]: { [BasePart]: boolean } } = {}
	local function test(a: Face, b: Face)
		local gap = math.abs(a.d - b.d)
		if a.part == b.part or gap >= GAP or a.n:Dot(b.n) < 0.9999 then
			return
		end
		if gap >= ZFight.EXACT and math.min(a.area, b.area) < ZFight.BIG_AREA then
			return
		end
		local p, q = a.part, b.part
		local s1 = seen[p]
		if s1 and s1[q] then
			return
		end
		if overlap(a, b) and not covered(a, b) then
			s1 = s1 or {}
			seen[p] = s1
			s1[q] = true
			local s2 = seen[q] or {}
			seen[q] = s2
			s2[p] = true
			table.insert(found, { a = p, b = q, normal = a.n, gap = math.abs(a.d - b.d) })
		end
	end
	local checked = 0
	for _, byNormal in grid do
		seen = {} -- (once per pair of parts and facing: a stripe can fight on its top and its bottom)
		for slab, bySlab in byNormal do
			local upper = byNormal[slab + 1]
			for cell, bucket in bySlab do
				for i = 1, #bucket do
					for j = i + 1, #bucket do
						test(bucket[i], bucket[j])
					end
				end
				local above = upper and upper[cell]
				if above then
					for i = 1, #bucket do
						for j = 1, #above do
							test(bucket[i], above[j])
						end
					end
				end
				checked += 1
				if yieldEvery and checked % 5000 == 0 then
					task.wait()
				end
			end
		end
	end
	return found
end

-- the face of `part` with normal n: its centre, in-plane axes and half sizes, and the axis index along n
local function faceInfo(part: BasePart, n: Vector3): (Vector3?, number?, number?)
	local cf, s = part.CFrame, part.Size
	local axes = { { cf.RightVector, s.X / 2, s.Y * s.Z }, { cf.UpVector, s.Y / 2, s.X * s.Z }, { cf.LookVector, s.Z / 2, s.X * s.Y } }
	for i, a in axes do
		local dot = a[1]:Dot(n)
		if math.abs(dot) > 0.999 then
			return cf.Position + a[1] * a[2] * math.sign(dot), i, a[3]
		end
	end
	return nil
end

function ZFight.fix(pair: Pair, quarantine: Instance?, gap: number?): string
	local GAP = gap or ZFight.GAP
	local a, b, n = pair.a, pair.b, pair.normal
	if a.ClassName == b.ClassName and (a.Size - b.Size).Magnitude < 0.002 and a.CFrame:FuzzyEq(b.CFrame, 0.002) then
		b:SetAttribute("ZFightDuplicateOf", a:GetFullName())
		b.Parent = quarantine
		return "duplicate"
	end
	local ca, ia, areaA = faceInfo(a, n)
	local cb, ib, areaB = faceInfo(b, n)
	if not (ca and cb and ia and ib and areaA and areaB) then
		return "skipped"
	end
	local minor, cMinor, axis, cMajor = b, cb, ib, ca
	if areaA < areaB or (areaA == areaB and a:GetDebugId() > b:GetDebugId()) then
		minor, cMinor, axis, cMajor = a, ca, ia, cb
	end
	if not minor.Anchored then
		return "skipped"
	end
	for _, p in { a, b } do
		if p:GetAttribute("ZFightSize") == nil then
			p:SetAttribute("ZFightSize", p.Size)
			p:SetAttribute("ZFightCFrame", p.CFrame)
		end
	end
	local function along(v: Vector3): Vector3
		return if axis == 1 then Vector3.new(v.X, 0, 0) elseif axis == 2 then Vector3.new(0, v.Y, 0) else Vector3.new(0, 0, v.Z)
	end
	local grown = along(minor.Size - minor:GetAttribute("ZFightSize")).Magnitude
	local grow = n:Dot(cMajor - cMinor) + GAP + 0.01
	if grown + grow <= ZFight.MAX_GROW then
		minor.Size += along(Vector3.new(grow, grow, grow))
		minor.CFrame += n * (grow / 2)
		return "grown"
	end
	-- recede: its face goes GAP + 0.01 behind the larger face, if the part stays at least 0.02 thick
	local shrink = n:Dot(cMinor - cMajor) + GAP + 0.01
	local thickness = along(minor.Size).Magnitude
	if thickness - shrink >= 0.02 then
		minor.Size -= along(Vector3.new(shrink, shrink, shrink))
		minor.CFrame -= n * (shrink / 2)
		return "receded"
	end
	return "skipped"
end

return ZFight

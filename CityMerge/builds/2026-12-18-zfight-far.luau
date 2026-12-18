-- Far z-fighting (2026-12-18; the developer: "I notice the buildings have some z-fighting"). The 2026-12-11 fix stepped
-- faces 0.06 apart: up close that holds, but a slab edge, trim band or roof cap 0.06 off a wall still flickers on a
-- building a few hundred studs away (2,854 pairs on the buildings, 816 on the skyline blocks at 0.19). This holds the
-- buildings and the skyline (ServerStorage.WorldChecks.ZFight.farRoots) to FAR_GAP and keeps the whole world under the
-- near rule (GAP) as well: each call scans both, then
--   * normal pass: ZFight.fix grows the smaller face FAR_GAP + 0.01 in front of the larger (at most MAX_GROW, 0.5 since
--     this batch), else recedes it behind; near-rule pairs get the 0.06 step. Undo per part from ZFightSize /
--     ZFightCFrame (the first change keeps them, 2026-12-11 or this batch).
--   * SETTLE (run with the argument "settle" once the normal passes stall, pairs trading places as both faces hit the
--     cap): one face recedes STEP behind the other's plane, never leaving a part under 0.3 studs thick. A building part
--     moves first when the other part is not a building's (a building's bottom on a BaseBrick ground slab or on a
--     RestrictedArea blocker), else the smaller face.
-- Run in Edit, one call a pass (a long call drops the MCP link), until it reports "far 0, world 0"; ZFighting_Test then
-- guards both rules in every city suite run.
-- First run, 2026-12-18: far 3,584 > 1,693 > 420 > 191 > 143, stalled near 130; settle 125 > 73 > 27 > 6 > 2 > 0; the
-- world rule then found 7 building bottoms on ground slabs (fixed in 3 passes), which left 6 far pairs on the
-- RestrictedArea blockers (settled in 2). Parts carrying ZFightSize: 18,608 > 18,964 (3,395 on the buildings, 494 on the
-- skyline); largest change on one axis 0.50 studs; no duplicates. A first try outside the module (a separate script,
-- no rescan) left 4 exactly flush faces on Hood Building_4 and was reverted.
local ServerStorage = game:GetService("ServerStorage")
local ZFight = require(ServerStorage.WorldChecks.ZFight:Clone())
local q = ServerStorage:FindFirstChild("CityQuarantine") or Instance.new("Folder")
q.Name = "CityQuarantine"
q.Parent = ServerStorage
local dup = q:FindFirstChild("Duplicates") or Instance.new("Folder")
dup.Name = "Duplicates"
dup.Parent = q
local SETTLE = (... :: any) == "settle"
local STEP = ZFight.FAR_GAP + 0.02
local farRoots = ZFight.farRoots()
local buildings = workspace.Map.City.Buildings
local districts = { buildings.LowerCity, buildings.UpperCity, buildings.Hood }

local function under(part: Instance, roots: { Instance }): boolean
	for _, r in roots do
		if part:IsDescendantOf(r) then
			return true
		end
	end
	return false
end
local function axisOf(part: BasePart, n: Vector3): number?
	for i, v in { part.CFrame.RightVector, part.CFrame.UpVector, part.CFrame.LookVector } do
		if math.abs(v:Dot(n)) > 0.999 then
			return i
		end
	end
	return nil
end
local function along(i: number, v: Vector3): Vector3
	if i == 1 then
		return Vector3.new(v.X, 0, 0)
	elseif i == 2 then
		return Vector3.new(0, v.Y, 0)
	end
	return Vector3.new(0, 0, v.Z)
end
local function faceD(part: BasePart, n: Vector3, i: number): number
	return n:Dot(part.Position) + along(i, part.Size).Magnitude / 2
end
local function area(part: BasePart, n: Vector3): number
	local i = axisOf(part, n)
	return if i then part.Size.X * part.Size.Y * part.Size.Z / along(i, part.Size).Magnitude else math.huge
end
-- the face of `part` along n goes back to `target` (a plane distance); false if the part would get under 0.3 thick
local function recede(part: BasePart, n: Vector3, target: number): boolean
	local i = axisOf(part, n)
	if not i then
		return false
	end
	local shrink = faceD(part, n, i) - target
	if shrink <= 0 or along(i, part.Size).Magnitude - shrink < 0.3 then
		return false
	end
	if part:GetAttribute("ZFightSize") == nil then
		part:SetAttribute("ZFightSize", part.Size)
		part:SetAttribute("ZFightCFrame", part.CFrame)
	end
	part.Size -= along(i, Vector3.new(shrink, shrink, shrink))
	part.CFrame -= n * (shrink / 2)
	return true
end
local function settle(a: BasePart, b: BasePart, n: Vector3): BasePart?
	local mover, other = a, b
	local aIn, bIn = under(a, districts), under(b, districts)
	if aIn == bIn then
		if area(b, n) < area(a, n) then
			mover, other = b, a
		end
	elseif bIn then
		mover, other = b, a
	end
	for _ = 1, 2 do
		local io = axisOf(other, n)
		if io and recede(mover, n, faceD(other, n, io) - STEP) then
			return mover
		end
		mover, other = other, mover
	end
	return nil
end

local far = ZFight.scan(farRoots, 30000, ZFight.FAR_GAP)
local world = ZFight.scan(ZFight.roots(), 30000)
local counts = { grown = 0, receded = 0, duplicate = 0, skipped = 0, settled = 0, stuck = 0, waiting = 0 }
local changed: { [BasePart]: boolean } = {}
local done = 0
for _, list in { far, world } do
	for _, pair in list do
		local a, b = pair.a, pair.b
		if changed[a] or changed[b] or not a.Parent or not b.Parent or a:IsDescendantOf(dup) or b:IsDescendantOf(dup) then
			counts.waiting += 1 -- the next pass sees it again with the new sizes
		elseif SETTLE then
			local moved = settle(a, b, pair.normal)
			if moved then
				changed[moved] = true
				counts.settled += 1
			else
				counts.stuck += 1
			end
		else
			local sa, sb = a.Size, b.Size
			local gap = if under(a, farRoots) or under(b, farRoots) then ZFight.FAR_GAP else nil
			local what = ZFight.fix(pair, dup, gap)
			counts[what] += 1
			if a.Size ~= sa or a.Parent == dup then
				changed[a] = true
			end
			if b.Size ~= sb or b.Parent == dup then
				changed[b] = true
			end
		end
		done += 1
		if done % 500 == 0 then
			task.wait()
		end
	end
end
return string.format("far %d, world %d; grown %d, receded %d, duplicates %d, settled %d, stuck %d, skipped %d, waiting %d",
	#far, #world, counts.grown, counts.receded, counts.duplicate, counts.settled, counts.stuck, counts.skipped,
	counts.waiting)

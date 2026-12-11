-- The z-fighting fix (2026-12-11; the developer: "I notice z-fighting in the map, fix that and ensure it never happens
-- again in the future"). Run in Edit, in calls of one or two passes (a long call drops the MCP connection), until a
-- pass reports 0 pairs; then ServerStorage.UnitTest.Cases.ZFighting_Test holds the line.
--   * ServerStorage.WorldChecks.ZFight.scan finds the pairs that can be seen (same facing, exactly coplanar or big and
--     under 0.05 apart, overlapping, not covered by a third part).
--   * ZFight.fix grows the smaller face 0.06 in front of the larger (at most 0.25 in all), else recedes it 0.06 behind;
--     exact duplicate parts go to ServerStorage.CityQuarantine.Duplicates. Undo: each changed part keeps its first Size
--     and CFrame in ZFightSize / ZFightCFrame.
--   * Pairs that keep trading places (thin trims whose faces both hit the cap) are settled by SETTLE below: the smaller
--     face recedes 0.07 behind the larger plane (or the larger behind the smaller when the smaller is too thin);
--     a decal carrier of Map.Atmosphere moves 0.08 out instead.
--   * A pad under an Edit rig (tags EnemySpawnPoint, NPCSpawner) is moved under its rig in Play (Heist.EditRig: its
--     top goes to the rig's root - 3.2): fix such a pad by moving its rig, or the fix is undone in Play (the
--     OffenderSpawner pad, 2026-12-11: its rig raised 0.07). ZFighting_Test runs in Play and catches these.
-- First run, 2026-12-11: 32,122 pairs under the first, stricter rule (every face pair under 0.05), then 2,232 under
-- the exact-or-big rule, 82 once covered patches were left out, 0 after the settle passes. 18,608 parts changed by at
-- most 0.36 studs; 33 duplicates quarantined (a first pass under the strict rule grew a pile of 0.033-stud paper sheets
-- in the Bank to 1 stud: 1,831 parts grown past 0.25 were put back, and the rule changed).
local ServerStorage = game:GetService("ServerStorage")
local ZFight = require(ServerStorage.WorldChecks.ZFight:Clone())
local q = ServerStorage:FindFirstChild("CityQuarantine") or Instance.new("Folder")
q.Name = "CityQuarantine"
q.Parent = ServerStorage
local dup = q:FindFirstChild("Duplicates") or Instance.new("Folder")
dup.Name = "Duplicates"
dup.Parent = q
local atmosphere = workspace.Map:FindFirstChild("Atmosphere")
local SETTLE = (... :: any) == "settle" -- run with the argument "settle" for the last, stuck pairs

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
local function recede(part: BasePart, n: Vector3, target: number): boolean
	local i = axisOf(part, n)
	if not i then
		return false
	end
	local shrink = faceD(part, n, i) - target
	if along(i, part.Size).Magnitude - shrink < 0.02 then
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

local found = ZFight.scan(ZFight.roots(), 30000)
local counts = { grown = 0, receded = 0, duplicate = 0, skipped = 0, waiting = 0, settled = 0 }
local changed: { [BasePart]: boolean } = {}
for i, pair in found do
	local a, b, n = pair.a, pair.b, pair.normal
	if changed[a] or changed[b] or not a.Parent or not b.Parent or a:IsDescendantOf(dup) or b:IsDescendantOf(dup) then
		counts.waiting += 1
	elseif SETTLE then
		local mine = if atmosphere and a:IsDescendantOf(atmosphere) then a elseif atmosphere and b:IsDescendantOf(atmosphere) then b else nil
		if mine then
			mine.CFrame += n * 0.08
			changed[mine] = true
		else
			local ia, ib = axisOf(a, n), axisOf(b, n)
			local areaA = if ia then a.Size.X * a.Size.Y * a.Size.Z / along(ia, a.Size).Magnitude else math.huge
			local areaB = if ib then b.Size.X * b.Size.Y * b.Size.Z / along(ib, b.Size).Magnitude else math.huge
			local minor, major = a, b
			if areaB < areaA then
				minor, major = b, a
			end
			local im, iM = axisOf(minor, n), axisOf(major, n)
			if iM and recede(minor, n, faceD(major, n, iM) - 0.07) then
				changed[minor] = true
			elseif im and recede(major, n, faceD(minor, n, im) - 0.07) then
				changed[major] = true
			end
		end
		counts.settled += 1
	else
		local sa, sb = a.Size, b.Size
		local what = ZFight.fix(pair, dup)
		counts[what] += 1
		if a.Size ~= sa or a.Parent == dup then
			changed[a] = true
		end
		if b.Size ~= sb or b.Parent == dup then
			changed[b] = true
		end
	end
	if i % 500 == 0 then
		task.wait()
	end
end
return string.format("%d pairs; grown %d, receded %d, duplicates %d, settled %d, skipped %d, waiting %d", #found, counts.grown,
	counts.receded, counts.duplicate, counts.settled, counts.skipped, counts.waiting)

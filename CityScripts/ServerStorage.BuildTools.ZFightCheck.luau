--!strict
-- ZFightCheck (2026-12-05 evening, developer: "There were z-fighting in the elevator models you created, fix this and
-- ensure no builds have this issue in the future"; vault rule 10 Rules/No Coplanar Faces): finds faces that flicker.
-- Two visible block faces z-fight when they point the same way, lie in the same plane (within TOLERANCE) and overlap.
--   ZFightCheck.scan(root: Instance, opts?) -> { report }   every visible block under `root` against every visible
--       block near it (its own build and the world round it). opts.tolerance (studs, default 0.02), opts.minArea
--       (default 0.01). Each report: { a, b, area, normal, gap }.
--   ZFightCheck.text(reports) -> string                      one line each, for an execute_luau run.
-- Run it on every new build before calling it done (Studio command bar or the MCP's execute_luau):
--   local Z = require(game.ServerStorage.BuildTools.ZFightCheck); print(Z.text(Z.scan(workspace.Lifts)))
-- Blocks only (Part, Shape Block, and WedgeParts' flat faces are not checked); meshes and unions are skipped.
local ZFightCheck = {}

local function visible(p: BasePart): boolean
	return p.Transparency < 0.98 and p:IsA("Part") and (p :: Part).Shape == Enum.PartType.Block
end

-- The six faces of a block: { normal, offset (normal . point on the face), centre, u, v, hu, hv }.
local function faces(p: BasePart)
	local cf, half = p.CFrame, p.Size / 2
	local out = {}
	local dirs = { cf.RightVector, cf.UpVector, -cf.LookVector }
	local halves = { half.X, half.Y, half.Z }
	for i = 1, 3 do
		local j, k = i % 3 + 1, (i + 1) % 3 + 1
		for _, sign in { 1, -1 } do
			local n = dirs[i] * sign
			local centre = cf.Position + n * halves[i]
			table.insert(out, { n = n, d = n:Dot(centre), c = centre, u = dirs[j], v = dirs[k], hu = halves[j], hv = halves[k] })
		end
	end
	return out
end

-- The overlap area of two rectangles in the same plane (each centre, two unit axes, half sizes), sampled on A's axes.
local function overlap(a, b): number
	-- B's extent along A's u and v (B's rectangle projected: exact when the axes line up, a box bound otherwise)
	local function span(axis: Vector3, r): (number, number)
		local c = r.c:Dot(axis)
		local e = math.abs(r.u:Dot(axis)) * r.hu + math.abs(r.v:Dot(axis)) * r.hv
		return c - e, c + e
	end
	local area = 1
	for _, axis in { a.u, a.v } do
		local a0, a1 = span(axis, a)
		local b0, b1 = span(axis, b)
		local len = math.min(a1, b1) - math.max(a0, b0)
		if len <= 0 then
			return 0
		end
		area *= len
	end
	return area
end

function ZFightCheck.scan(root: Instance, opts: { tolerance: number?, minArea: number? }?): { any }
	local tol = (opts and opts.tolerance) or 0.02
	local minArea = (opts and opts.minArea) or 0.01
	local reports = {}
	local seen: { [BasePart]: { [BasePart]: boolean } } = {} -- (pairs by instance: GetDebugId needs plugin rights)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list = if root:IsA("BasePart") then { root } else root:GetDescendants()
	for _, a in list do
		if not (a:IsA("BasePart") and visible(a)) then
			continue
		end
		local fa = faces(a)
		for _, b in workspace:GetPartBoundsInBox(a.CFrame, a.Size + Vector3.one * (tol * 4), params) do
			if b == a or not visible(b) then
				continue
			end
			if (seen[b] and seen[b][a]) or (seen[a] and seen[a][b]) then
				continue
			end
			seen[a] = seen[a] or {}
			seen[a][b] = true
			for _, x in fa do
				for _, y in faces(b) do
					if x.n:Dot(y.n) > 0.999 then
						local gap = math.abs(y.d - x.d)
						if gap <= tol then
							local area = overlap(x, y)
							if area >= minArea then
								table.insert(reports, { a = a, b = b, area = area, normal = x.n, gap = gap })
							end
						end
					end
				end
			end
		end
	end
	return reports
end

function ZFightCheck.text(reports: { any }): string
	if #reports == 0 then
		return "no coplanar faces"
	end
	local lines = { #reports .. " coplanar face pair(s):" }
	for _, r in reports do
		local n = r.normal
		table.insert(lines, string.format("  %s | %s  normal (%.2f, %.2f, %.2f) gap %.3f area %.2f", r.a:GetFullName(), r.b:GetFullName(),
			n.X, n.Y, n.Z, r.gap, r.area))
	end
	return table.concat(lines, "\n")
end

return ZFightCheck

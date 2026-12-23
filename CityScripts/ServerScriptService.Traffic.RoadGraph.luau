--!strict
-- RoadGraph (2026-12-04, developer: Criminal Life's car system, picker "NPC traffic"): the city's roads as a graph for
-- traffic and police cars, read from the map at server start (nothing stored, so a moved road needs no rebuild).
--   segments  every straight road strip under Map.City.Roads (a part ROAD_WIDTH studs wide; ramps included): its
--             centre line on the top surface
--   nodes     the strips' ends and the points where two centre lines cross (a junction), merged within MERGE studs
--   edges     consecutive nodes along a strip; and a curve between two loose ends that meet at a corner (their roads'
--             centre lines cross at about a right angle, a short way ahead of both), bent through that crossing.
--             (Read from the geometry, not from the corner pieces: most corners are wedges, some 122-stud unions.)
-- Lanes are not stored: a car drives LANE studs to the right of an edge's centre line (TrafficService).
-- The highways (Map.Roads) are not in it: their curved ramps are many small concrete pieces (open item).
local RoadGraph = {}

RoadGraph.ROAD_WIDTH = 49
RoadGraph.LANE = 12 -- studs right of the centre line
local MERGE = 28 -- studs: points closer than this are one node (half a road and a little)
local ON_LINE = 16 -- studs off a strip's centre line a node may lie and still be on it
local LEVEL = 5 -- studs of height two crossing strips may differ by and still meet
local CORNER_REACH = 110 -- studs from a loose end to where its road meets the other one's, at most
local CORNER_SKEW = 45 -- studs the two reaches may differ by (a corner is about square)
local CURVE_STEPS = 8 -- points on a square corner's curve
local CORNER_PAD = 30 -- studs round a corner piece a loose end or the far node may lie
local CORNER_LINK = 175 -- studs between two corner pieces' middles that make one bend

export type Node = { id: number, pos: Vector3, edges: { number } }
-- pts: the edge's centre line from node a to node b (two points on a straight, more on a curve); len along it
export type Edge = { id: number, a: number, b: number, len: number, pts: { Vector3 }, curved: boolean }
export type Graph = { nodes: { Node }, edges: { Edge } }
type Segment = { c: Vector3, axis: Vector3, half: number }

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- A strip's centre line, or nil when the part is not a straight strip (a square pad, a sliver).
local function segmentOf(part: BasePart): Segment?
	local size, cf = part.Size, part.CFrame
	local axes = {
		{ s = size.X, v = cf.RightVector },
		{ s = size.Y, v = cf.UpVector },
		{ s = size.Z, v = cf.LookVector },
	}
	table.sort(axes, function(p, q)
		return p.s < q.s
	end)
	local thick = axes[1]
	local width, travel
	if math.abs(axes[2].s - RoadGraph.ROAD_WIDTH) < 3 then
		width, travel = axes[2], axes[3]
	elseif math.abs(axes[3].s - RoadGraph.ROAD_WIDTH) < 3 then
		width, travel = axes[3], axes[2]
	else
		return nil
	end
	if travel.s < 8 or math.abs(travel.s - width.s) < 1 then
		return nil -- a sliver, or a 49 x 49 pad (a junction's middle)
	end
	local up = if thick.v.Y < 0 then -thick.v else thick.v
	if up.Y < 0.5 then
		return nil -- standing on its side
	end
	return { c = cf.Position + up * thick.s / 2, axis = travel.v.Unit, half = travel.s / 2 }
end

-- Where two strips' centre lines cross (on the flat), within both strips, at about one height.
local function crossing(p: Segment, q: Segment): Vector3?
	local d1, d2 = flat(p.axis), flat(q.axis)
	local denom = d1.X * d2.Z - d1.Z * d2.X
	if math.abs(denom) < 0.3 then
		return nil -- (near) parallel
	end
	local w = flat(q.c - p.c)
	local t = (w.X * d2.Z - w.Z * d2.X) / denom
	local u = (w.X * d1.Z - w.Z * d1.X) / denom
	local reach = RoadGraph.ROAD_WIDTH / 2 + 2
	if math.abs(t) > p.half / flat(p.axis).Magnitude + reach or math.abs(u) > q.half / flat(q.axis).Magnitude + reach then
		return nil
	end
	local a = p.c + p.axis * (t / flat(p.axis).Magnitude)
	local b = q.c + q.axis * (u / flat(q.axis).Magnitude)
	if math.abs(a.Y - b.Y) > LEVEL then
		return nil
	end
	return (a + b) / 2
end

function RoadGraph.build(strips: { BasePart }, corners: { BasePart }): Graph
	local segs: { Segment } = {}
	for _, part in strips do
		local s = segmentOf(part)
		if s then
			table.insert(segs, s)
		end
	end
	-- candidate points: every crossing first, then every end
	local points: { { p: Vector3, fixed: boolean } } = {}
	for i = 1, #segs do
		for j = i + 1, #segs do
			local x = crossing(segs[i], segs[j])
			if x then
				table.insert(points, { p = x, fixed = true })
			end
		end
	end
	for _, s in segs do
		table.insert(points, { p = s.c + s.axis * s.half, fixed = false })
		table.insert(points, { p = s.c - s.axis * s.half, fixed = false })
	end
	-- merge: an end near a crossing joins it and leaves it where it is (on both centre lines); ends near each other meet
	-- halfway
	local nodes: { Node } = {}
	local weight: { number } = {}
	local fixedNode: { [number]: boolean } = {}
	for _, point in points do
		local p = point.p
		local into: Node? = nil
		for _, n in nodes do
			if flat(n.pos - p).Magnitude < MERGE and math.abs(n.pos.Y - p.Y) < LEVEL then
				into = n
				break
			end
		end
		if into then
			if point.fixed == (fixedNode[into.id] == true) then
				local w = weight[into.id]
				into.pos = (into.pos * w + p) / (w + 1)
				weight[into.id] = w + 1
			end
		else
			local n = { id = #nodes + 1, pos = p, edges = {} }
			table.insert(nodes, n)
			weight[n.id] = 1
			fixedNode[n.id] = point.fixed
		end
	end
	local edges: { Edge } = {}
	local seen: { [string]: boolean } = {}
	-- `pts`: the curve's points between a and b (nil for a straight)
	local function link(a: Node, b: Node, pts: { Vector3 }?)
		if a == b then
			return
		end
		local key = if a.id < b.id then a.id .. ":" .. b.id else b.id .. ":" .. a.id
		if seen[key] then
			return
		end
		seen[key] = true
		local line = { a.pos }
		for _, p in pts or {} do
			table.insert(line, p)
		end
		table.insert(line, b.pos)
		local len = 0
		for i = 2, #line do
			len += (line[i] - line[i - 1]).Magnitude
		end
		local e = { id = #edges + 1, a = a.id, b = b.id, len = len, pts = line, curved = pts ~= nil }
		table.insert(edges, e)
		table.insert(a.edges, e.id)
		table.insert(b.edges, e.id)
	end
	-- along each strip: the nodes on its centre line, in order
	for _, s in segs do
		local on: { { t: number, n: Node } } = {}
		for _, n in nodes do
			local rel = n.pos - s.c
			local t = rel:Dot(s.axis)
			local off = (rel - s.axis * t)
			if math.abs(t) <= s.half + MERGE and flat(off).Magnitude < ON_LINE and math.abs(off.Y) < LEVEL then
				table.insert(on, { t = t, n = n })
			end
		end
		table.sort(on, function(p, q)
			return p.t < q.t
		end)
		for i = 1, #on - 1 do
			link(on[i].n, on[i + 1].n)
		end
	end
	-- corners: loose ends paired by how well their roads meet (shortest reach to the crossing first)
	local function out(n: Node): Vector3
		local e = edges[n.edges[1]]
		local other = nodes[if e.a == n.id then e.b else e.a]
		return flat(n.pos - other.pos).Unit
	end
	local pairs = {}
	local loose: { Node } = {}
	for _, n in nodes do
		if #n.edges == 1 then
			table.insert(loose, n)
		end
	end
	for i = 1, #loose do
		for j = i + 1, #loose do
			local a, b = loose[i], loose[j]
			local da, db = out(a), out(b)
			local denom = da.X * db.Z - da.Z * db.X
			if math.abs(denom) > 0.8 and math.abs(a.pos.Y - b.pos.Y) < LEVEL then
				local w = flat(b.pos - a.pos)
				local ta = (w.X * db.Z - w.Z * db.X) / denom
				local tb = (w.X * da.Z - w.Z * da.X) / denom
				-- a + da * ta = b + db * tb: both ends must head toward the crossing
				if ta > 2 and tb > 2 and ta < CORNER_REACH and tb < CORNER_REACH and math.abs(ta - tb) < CORNER_SKEW then
					table.insert(pairs, { a = a, b = b, cost = ta + tb, control = a.pos + da * ta + Vector3.new(0, (b.pos.Y - a.pos.Y) / 2, 0) })
				end
			end
		end
	end
	table.sort(pairs, function(p, q)
		return p.cost < q.cost
	end)
	local used: { [Node]: boolean } = {}
	for _, p in pairs do
		if not used[p.a] and not used[p.b] then
			used[p.a], used[p.b] = true, true
			local pts = {}
			for i = 1, CURVE_STEPS - 1 do
				local t = i / CURVE_STEPS
				local u = 1 - t
				table.insert(pts, p.a.pos * (u * u) + p.control * (2 * u * t) + p.b.pos * (t * t))
			end
			link(p.a, p.b, pts)
		end
	end
	-- the bends the square corner test can't read (an S of two corner pieces between parallel roads, a corner whose
	-- far side meets a junction): from a loose end through the corner piece it lies in (and the next one, when they
	-- touch) to the nearest node at the far side, smoothed
	local function inside(corner: BasePart, p: Vector3, pad: number): boolean
		local rel = corner.CFrame:PointToObjectSpace(p)
		return math.abs(rel.X) <= corner.Size.X / 2 + pad and math.abs(rel.Z) <= corner.Size.Z / 2 + pad
			and math.abs(p.Y - corner.Position.Y) < 8
	end
	local function chaikin(line: { Vector3 }): { Vector3 }
		for _ = 1, 3 do
			local smooth = { line[1] }
			for i = 1, #line - 1 do
				table.insert(smooth, line[i]:Lerp(line[i + 1], 0.25))
				table.insert(smooth, line[i]:Lerp(line[i + 1], 0.75))
			end
			table.insert(smooth, line[#line])
			line = smooth
		end
		return line
	end
	for _, a in nodes do
		if #a.edges ~= 1 then
			continue
		end
		local chain: { BasePart } = {}
		for _, corner in corners do
			if inside(corner, a.pos, CORNER_PAD) then
				table.insert(chain, corner)
				break
			end
		end
		if #chain == 0 then
			continue
		end
		local neighbour: { [number]: boolean } = { [a.id] = true }
		for _, id in a.edges do
			neighbour[edges[id].a], neighbour[edges[id].b] = true, true
		end
		local b: Node? = nil
		while not b and #chain <= 3 do
			local last = chain[#chain]
			local best, bestD = nil, math.huge
			for _, n in nodes do
				if not neighbour[n.id] and inside(last, n.pos, CORNER_PAD) then
					local d = (n.pos - a.pos).Magnitude
					if d < bestD then
						best, bestD = n, d
					end
				end
			end
			if best then
				b = best
				break
			end
			local nextCorner = nil
			for _, corner in corners do
				if not table.find(chain, corner) and (flat(corner.Position - last.Position)).Magnitude < CORNER_LINK then
					nextCorner = corner
					break
				end
			end
			if not nextCorner then
				break
			end
			table.insert(chain, nextCorner)
		end
		if b then
			local line = { a.pos }
			for _, corner in chain do
				table.insert(line, corner.Position + Vector3.new(0, corner.Size.Y / 2, 0))
			end
			table.insert(line, b.pos)
			local smooth = chaikin(line)
			table.remove(smooth, 1)
			table.remove(smooth, #smooth)
			link(a, b, smooth)
		end
	end
	return { nodes = nodes, edges = edges }
end

-- The point `d` studs along edge `e` from its node a (clamped to the edge).
function RoadGraph.pointAt(e: Edge, d: number): (Vector3, Vector3)
	local pts = e.pts
	for i = 2, #pts do
		local seg = pts[i] - pts[i - 1]
		local l = seg.Magnitude
		if d <= l or i == #pts then
			local dir = if l > 1e-3 then seg / l else Vector3.zAxis
			return pts[i - 1] + dir * math.clamp(d, 0, l), dir
		end
		d -= l
	end
	return pts[1], Vector3.zAxis
end

-- A point `t` (0..1) along edge `e`, from its node a to b.
function RoadGraph.pointOn(_g: Graph, e: Edge, t: number): Vector3
	return (RoadGraph.pointAt(e, e.len * t))
end

-- The node nearest `pos` (flat distance; height within 12 studs when one is).
function RoadGraph.nearestNode(g: Graph, pos: Vector3): Node
	local best, bestD = g.nodes[1], math.huge
	for _, n in g.nodes do
		local d = flat(n.pos - pos).Magnitude + (if math.abs(n.pos.Y - pos.Y) > 12 then 400 else 0)
		if d < bestD then
			best, bestD = n, d
		end
	end
	return best
end

-- Road distance from node `from` to every node it reaches, and the edge each was reached by (Dijkstra; 59 nodes).
function RoadGraph.distances(g: Graph, from: Node, stop: Node?): ({ [number]: number }, { [number]: Edge })
	local dist: { [number]: number } = { [from.id] = 0 }
	local via: { [number]: Edge } = {}
	local open: { [number]: boolean } = { [from.id] = true }
	while true do
		local cur, best = nil, math.huge
		for id in open do
			if dist[id] < best then
				cur, best = id, dist[id]
			end
		end
		if not cur or (stop and cur == stop.id) then
			break
		end
		open[cur] = nil
		for _, eid in g.nodes[cur].edges do
			local e = g.edges[eid]
			local other = if e.a == cur then e.b else e.a
			local d = best + e.len
			if d < (dist[other] or math.huge) then
				dist[other] = d
				via[other] = e
				open[other] = true
			end
		end
	end
	return dist, via
end

-- The node to join the roads at from `pos` on the way to node `to`: of the ENTRY_CHOICE nearest nodes (the ends of the
-- road the car is on, as a rule), the one that makes the whole trip (straight to it, then along the roads) shortest.
-- (The nearest node is often behind the car: a chase that re-planned from it kept turning back. Any node at all sent
-- one car off the road at a building.)
local ENTRY_CHOICE = 3
-- `facing` (optional): only nodes ahead of it count while there is one (a node behind turned the car round).
function RoadGraph.entryToward(g: Graph, pos: Vector3, to: Node, facing: Vector3?): Node
	local dist = RoadGraph.distances(g, to)
	local near = table.clone(g.nodes)
	table.sort(near, function(p, q)
		return flat(p.pos - pos).Magnitude < flat(q.pos - pos).Magnitude
	end)
	local ahead = {}
	for i = 1, math.min(ENTRY_CHOICE, #near) do
		local n = near[i]
		if not facing or flat(n.pos - pos):Dot(flat(facing)) > -2 then
			table.insert(ahead, n)
		end
	end
	if #ahead == 0 then
		ahead = { near[1] }
	end
	local best, bestD = ahead[1], math.huge
	for _, n in ahead do
		local rd = dist[n.id]
		if rd then
			local d = flat(n.pos - pos).Magnitude * 1.5 + rd -- (off-road counts more than road)
			if d < bestD then
				best, bestD = n, d
			end
		end
	end
	return best
end

-- The centre line from node `from` to node `to` along the shortest roads, or nil.
function RoadGraph.route(g: Graph, from: Node, to: Node): { Vector3 }?
	local dist, via = RoadGraph.distances(g, from, to)
	if not dist[to.id] then
		return nil
	end
	local legs: { { Vector3 } } = {}
	local at = to.id
	while at ~= from.id do
		local e = via[at]
		local forward = e.b == at
		local pts = {}
		if forward then
			pts = e.pts
		else
			for i = #e.pts, 1, -1 do
				table.insert(pts, e.pts[i])
			end
		end
		table.insert(legs, 1, pts)
		at = if forward then e.a else e.b
	end
	local line = { from.pos }
	for _, pts in legs do
		for i = 2, #pts do
			table.insert(line, pts[i])
		end
	end
	return line
end

-- The point of the roads nearest `pos` (flat; a road more than 12 studs over or under it counts 400 further): its edge,
-- how far along the edge from its node a, and the point.
function RoadGraph.nearestOn(g: Graph, pos: Vector3): (Edge, number, Vector3)
	local best, bestAt, bestPoint, bestD = g.edges[1], 0, g.edges[1].pts[1], math.huge
	for _, e in g.edges do
		local along = 0
		for i = 2, #e.pts do
			local a, seg = e.pts[i - 1], e.pts[i] - e.pts[i - 1]
			local f = flat(seg)
			local t = if f.Magnitude > 1e-3 then math.clamp(flat(pos - a):Dot(f) / f:Dot(f), 0, 1) else 0
			local p = a + seg * t
			local d = flat(p - pos).Magnitude + (if math.abs(p.Y - pos.Y) > 12 then 400 else 0)
			if d < bestD then
				best, bestAt, bestPoint, bestD = e, along + seg.Magnitude * t, p, d
			end
			along += seg.Magnitude
		end
	end
	return best, bestAt, bestPoint
end

-- Edge `e`'s line from `d0` to `d1` studs along it (either way round), both ends included.
local function slice(e: Edge, d0: number, d1: number): { Vector3 }
	local out = { (RoadGraph.pointAt(e, math.min(d0, d1))) }
	local along = 0
	for i = 2, #e.pts - 1 do
		along += (e.pts[i] - e.pts[i - 1]).Magnitude
		if along > math.min(d0, d1) and along < math.max(d0, d1) then
			table.insert(out, e.pts[i])
		end
	end
	table.insert(out, (RoadGraph.pointAt(e, math.max(d0, d1))))
	if d0 > d1 then
		local back = {}
		for i = #out, 1, -1 do
			table.insert(back, out[i])
		end
		return back
	end
	return out
end

-- The centre line between any two places, each joined to the roads where it is nearest them, along the shortest roads,
-- and its length; nil when no road joins them. `facing`: a start back the way it came counts TURN_BACK studs longer.
-- (2026-12-22 evening, police cars pulling up beside someone: `route` only runs from junction to junction.)
RoadGraph.TURN_BACK = 90
function RoadGraph.path(g: Graph, from: Vector3, to: Vector3, facing: Vector3?): ({ Vector3 }?, number)
	local ea, da = RoadGraph.nearestOn(g, from)
	local eb, db = RoadGraph.nearestOn(g, to)
	local function back(e: Edge, d: number, towardB: boolean): number
		if not facing then
			return 0
		end
		local _, dir = RoadGraph.pointAt(e, d)
		return if flat(dir * (if towardB then 1 else -1)):Dot(flat(facing)) < 0 then RoadGraph.TURN_BACK else 0
	end
	local best, bestLine = math.huge, nil :: { Vector3 }?
	local bestLen = 0
	if ea == eb then
		best, bestLine, bestLen = math.abs(db - da) + back(ea, da, db > da), slice(ea, da, db), math.abs(db - da)
	end
	for _, first in { ea.a, ea.b } do
		local toFirst = if first == ea.a then da else ea.len - da
		local dist = RoadGraph.distances(g, g.nodes[first])
		for _, last in { eb.a, eb.b } do
			local fromLast = if last == eb.a then db else eb.len - db
			local mid = dist[last]
			if not mid then
				continue
			end
			local len = toFirst + mid + fromLast
			local cost = len + back(ea, da, first == ea.b)
			if cost < best then
				local line = slice(ea, da, if first == ea.a then 0 else ea.len)
				for _, p in RoadGraph.route(g, g.nodes[first], g.nodes[last]) or {} do
					table.insert(line, p)
				end
				for _, p in slice(eb, if last == eb.a then 0 else eb.len, db) do
					table.insert(line, p)
				end
				best, bestLine, bestLen = cost, line, len
			end
		end
	end
	return bestLine, bestLen
end

-- `line` without its first `a` and last `b` studs.
function RoadGraph.cut(line: { Vector3 }, a: number, b: number): { Vector3 }
	local len = 0
	for i = 2, #line do
		len += (line[i] - line[i - 1]).Magnitude
	end
	return slice({ id = 0, a = 0, b = 0, len = len, pts = line, curved = false }, math.min(a, len), math.clamp(len - b, math.min(a, len), len))
end

-- How far it is by road to `to` from any spot on the roads (an edge and how far along it), worked out once for them all.
function RoadGraph.lengths(g: Graph, to: Vector3): (Edge, number) -> number
	local eb, db = RoadGraph.nearestOn(g, to)
	local fromA, fromB = RoadGraph.distances(g, g.nodes[eb.a]), RoadGraph.distances(g, g.nodes[eb.b])
	return function(e: Edge, d: number): number
		local best = if e == eb then math.abs(d - db) else math.huge
		for node, off in { [e.a] = d, [e.b] = e.len - d } do
			best = math.min(best, off + math.min((fromA[node] or math.huge) + db, (fromB[node] or math.huge) + eb.len - db))
		end
		return best
	end
end

-- The city's graph from the place's own folders.
function RoadGraph.fromMap(): Graph
	local roads = workspace:WaitForChild("Map"):WaitForChild("City"):WaitForChild("Roads")
	local strips, corners = {}, {}
	for _, d in roads:GetDescendants() do
		if d:IsA("BasePart") and d.Material == Enum.Material.Asphalt then
			if d:IsA("UnionOperation") and d.Size.X > 100 and d.Size.Z > 100 and d.Size.X < 200 then
				table.insert(corners, d)
			elseif d.Name == "Road" then
				table.insert(strips, d)
			end
		end
	end
	return RoadGraph.build(strips, corners)
end

return RoadGraph

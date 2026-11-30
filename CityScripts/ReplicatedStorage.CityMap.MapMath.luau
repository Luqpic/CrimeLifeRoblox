--!strict
-- Pure helpers shared by the map build script, the map client and the plot service. No instances, no services.
local MapMath = {}

export type Map = { X0: number, Z0: number, SPAN: number }

-- World X/Z to the map's 0..1 fractions (north up).
function MapMath.toMap(map: Map, x: number, z: number): (number, number)
	return (x - map.X0) / map.SPAN, (z - map.Z0) / map.SPAN
end

-- A part's footprint seen from above: centre X/Z, width along its own X, depth along its own Z, and the screen
-- rotation in degrees (a GuiObject.Rotation, clockwise). Nil for a part standing on its edge.
function MapMath.footprint(cf: CFrame, size: Vector3)
	local right, look, up = cf.RightVector * size.X, cf.LookVector * size.Z, cf.UpVector * size.Y
	local w = Vector3.new(right.X, 0, right.Z).Magnitude
	local d = Vector3.new(look.X, 0, look.Z).Magnitude
	if Vector3.new(up.X, 0, up.Z).Magnitude > math.max(w, d) then
		return nil
	end
	local yaw = math.deg(math.atan2(-cf.LookVector.X, -cf.LookVector.Z))
	return cf.X, cf.Z, w, d, -yaw
end

-- The first plot in `order` nobody holds.
function MapMath.pickPlot(order: { string }, taken: { [string]: any }): string?
	for _, name in order do
		if not taken[name] then
			return name
		end
	end
	return nil
end

-- Keep a point at least `spacing` studs (horizontal) after the last kept one, plus the final point.
function MapMath.downsample(points: { Vector3 }, spacing: number): { Vector3 }
	local out = {}
	for i, p in points do
		local last = out[#out]
		if i == 1 or i == #points or not last or Vector3.new(p.X - last.X, 0, p.Z - last.Z).Magnitude >= spacing then
			table.insert(out, p)
		end
	end
	return out
end

-- Horizontal distance.
function MapMath.flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

return MapMath

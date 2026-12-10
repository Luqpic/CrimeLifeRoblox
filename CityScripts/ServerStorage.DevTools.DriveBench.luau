--!nocheck
-- DriveBench (ServerStorage.DevTools, 2026-12-11, the driving polish batch): a dev tool, required only by hand in Play
-- (Server). Every car rig in ReplicatedStorage.Vehicles.Cars on its own lane of a flat slab far off the map
-- (ORIGIN), stepped by the server through ReplicatedStorage.Vehicles.Chassis with scripted inputs, measured, and
-- removed again. Nothing runs unless required. Usage (Server, in Play):
--   local B = require(game.ServerStorage.DevTools.DriveBench)
--   B.start({ "unanchor", "launch", "lock", "kerb", "drop", "flip", "wash" }, A, B?, hold?)   -- in the background
--   B.done(), B.report(), B.clear()
-- Tests: unanchor (set down at ride height: the bob), launch (full throttle from rest: pitch, hop), lock (full lock at
-- 85 % of top speed: roll, flips; odd and even lanes apart), kerb (a 1-stud kerb at 60 studs/s: the kick), drop (from 6
-- studs: the bounce), flip (upside down, no input: seconds to upright), wash (0.6-stud bumps every 9 studs at 50).
local Bench = {}
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Vehicles = RS.Vehicles
local Chassis = require(Vehicles.Chassis)
-- Bench.start(list, a, b): with a second Chassis version every car runs twice, side by side in the same frames ("Key A",
-- "Key B"): Studio's frame rate swings with its focus (17 to 60 fps), and two separate runs never match
Bench.versions = { Chassis }
local CarLook = require(Vehicles.CarLook)
local Catalog = require(Vehicles.Catalog)

local ORIGIN = Vector3.new(4000, 500, -4000)
local GAP = 150
local keys = {}
for _, c in Vehicles.Cars:GetChildren() do table.insert(keys, c.Name) end
table.sort(keys)

local folder, cars
local function laneX(i) return ORIGIN.X + (i - 1) * GAP end
local START_Z = ORIGIN.Z + 300
local function strip(name, y, h, z, d)
	local list = {}
	local x0 = ORIGIN.X - 550 -- (half a tile of margin each side: a car circling at full lock stays on)
	for k = 0, math.ceil((#cars * GAP + 1000) / 1000) - 1 do
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = Vector3.new(1000, h, d)
		p.Position = Vector3.new(x0 + k * 1000 + 500, y, z)
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = folder
		table.insert(list, p)
	end
	return list
end
local function build()
	folder = workspace:FindFirstChild("DriveBench") or Instance.new("Folder")
	folder.Name = "DriveBench"
	folder:ClearAllChildren()
	folder.Parent = workspace
	cars = {}
	for _, key in keys do
		for v = 1, if Bench.versions[2] then 2 else 1 do
			local car = Vehicles.Cars[key]:Clone()
			if Catalog.BY_KEY[key] then pcall(CarLook.apply, car, key, nil) end
			local ch = car.Chassis
			-- (template at the origin: wheels on y = 0)
			table.insert(cars, { key = key, v = v, name = if Bench.versions[2] then key .. (if v == 1 then " A" else " B") else key, car = car, ch = ch, h = ch.Position.Y })
		end
	end
	strip("Slab", ORIGIN.Y - 2, 4, ORIGIN.Z - 300, 1600)
	for i, c in cars do
		c.ch.Anchored = true
		c.car:PivotTo(CFrame.new(laneX(i), ORIGIN.Y + c.h, START_Z))
		c.car.Parent = folder
	end
end
local function upright(i, dy, rot)
	local c = cars[i]
	c.ch.Anchored = true
	c.car:PivotTo(CFrame.new(laneX(i), ORIGIN.Y + c.h + (dy or 0), START_Z) * (rot or CFrame.identity))
	c.ch.AssemblyLinearVelocity, c.ch.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
end

local function pitchRoll(cf)
	local up, fwd = cf.UpVector, cf.LookVector
	return math.deg(math.asin(math.clamp(fwd.Y, -1, 1))), math.deg(math.asin(math.clamp(cf.RightVector.Y, -1, 1))), up.Y
end

local function run(name, dur, setup, input, measure)
	for i, c in cars do
		setup(i, c)
		if c.sim then c.sim:destroy() end
		c.sim = Bench.versions[c.v].new(c.car)
		c.rec = { maxVy = 0, minVy = 0, maxPitch = 0, maxRoll = 0, minUp = 1, air = 0, flipped = false, t = 0, y0 = nil, maxRise = 0 }
	end
	task.wait(0.1)
	for _, c in cars do
		c.ch.Anchored = false
		pcall(function() c.ch:SetNetworkOwner(nil) end)
	end
	-- measured in simulated time, not the wall clock (Studio unfocused drops to ~17 fps and slows the simulation too);
	-- Bench.HOLD > 1 updates the forces only every HOLD frames, as a slower machine would
	local t, frames, acc, held = 0, 0, 0, 0
	local conn
	conn = RunService.PreSimulation:Connect(function(dt)
		t += dt
		frames += 1
		acc += dt
		held += 1
		local stepNow = held >= Bench.HOLD
		for i, c in cars do
			if not c.car.Parent then continue end
			if stepNow then
				local th, st, hb, bo = input(t, c, i)
				c.sim:step(acc, th or 0, st or 0, hb or false, bo or false)
			end
			local cf = c.ch.CFrame
			local v = c.ch.AssemblyLinearVelocity
			local p, r, u = pitchRoll(cf)
			local rec = c.rec
			rec.t = t
			rec.y0 = rec.y0 or cf.Position.Y
			if measure then measure(t, c, rec, cf, v, p, r, u) end
		end
		if stepNow then held, acc = 0, 0 end
	end)
	while t < dur do task.wait() end
	conn:Disconnect()
	Bench.fps[name] = frames / t / Bench.HOLD
	local out = {}
	for _, c in cars do
		c.sim:stop()
		out[c.name] = c.rec
	end
	Bench.results[name] = out
	return out
end

local function common(t, c, rec, cf, v, p, r, u)
	rec.maxVy = math.max(rec.maxVy, v.Y)
	rec.minVy = math.min(rec.minVy, v.Y)
	rec.maxPitch = math.max(rec.maxPitch, math.abs(p))
	rec.maxRoll = math.max(rec.maxRoll, math.abs(r))
	rec.minUp = math.min(rec.minUp, u)
	if u < 0 then rec.flipped = true end
	if c.sim.grounded == 0 then rec.air += 1 end
	rec.speed = v:Dot(cf.LookVector)
	rec.maxRise = math.max(rec.maxRise, cf.Position.Y - (ORIGIN.Y + c.h))
end

local tests = {}
-- T1 unanchor at the rig's own ride height: the bob
tests.unanchor = function()
	return run("unanchor", 3, function(i) upright(i) end, function() return 0, 0, true, false end, function(t, c, rec, cf, v, p, r, u)
		common(t, c, rec, cf, v, p, r, u)
		local still = math.abs(v.Y) < 0.3 and c.ch.AssemblyAngularVelocity.Magnitude < 0.05
		if not still then rec.settle = t end
	end)
end
-- T2 launch: full throttle from rest for 3 s
tests.launch = function()
	return run("launch", 3, function(i) upright(i) end, function(t) return if t > 0.5 then 1 else 0 end, common)
end
-- T3 full lock at speed: up to 85 % of top speed, then full lock for 2.5 s
-- an A / B pair circles together (the same frames), the next pair waits
local function laneGroup(i) return if Bench.versions[2] then math.ceil(i / 2) else i end
tests.lock = function()
	local merged = {}
	for half = 0, 1 do
		local out = run("lock", 7, function(i, c) upright(i) c.lockAt = nil end, function(t, c, i)
			if laneGroup(i) % 2 ~= half then return 0, 0, true, false end -- (the other half waits: circles never meet)
			local top = c.car:GetAttribute("TopSpeed") or 90
			if not c.lockAt and (c.sim.speed > top * 0.85 or t > 4.5) then c.lockAt = t c.lockSpeed = c.sim.speed end
			if c.lockAt then return 1, 1 end
			return 1, 0
		end, function(t, c, rec, cf, v, p, r, u)
			if c.lockAt then
				common(t, c, rec, cf, v, p, r, u)
				rec.lockSpeed = c.lockSpeed
			end
		end)
		for i, c in cars do
			if laneGroup(i) % 2 == half then merged[c.name] = out[c.name] end
		end
	end
	Bench.results.lock = merged
	return merged
end
tests.kerb = function()
	local kerbs = strip("Kerb", ORIGIN.Y + 0.5, 1, START_Z - 160, 3)
	local kerb = kerbs[1]
	local out = run("kerb", 6, function(i, c) upright(i) c.hit = nil end, function(t, c)
		local s = c.sim.speed
		return if s < 60 then 1 elseif s > 64 then -0.3 else 0.15, 0
	end, function(t, c, rec, cf, v, p, r, u)
		if cf.Position.Z < kerb.Position.Z + 12 then
			rec.kerbSpeed = rec.kerbSpeed or c.sim.speed
			common(t, c, rec, cf, v, p, r, u)
		end
	end)
	for _, k in kerbs do k:Destroy() end
	return out
end
-- T5 drop from 6 studs: the bounce
tests.drop = function()
	return run("drop", 3, function(i, c) upright(i, 6) c.landed = nil c.rising = nil end, function() return 0, 0, true, false end, function(t, c, rec, cf, v, p, r, u)
		common(t, c, rec, cf, v, p, r, u)
		if c.landed and v.Y > 1.5 and not c.rising then rec.bounces = (rec.bounces or 0) + 1 c.rising = true end
		if v.Y < -1 then c.landed = c.landed or c.sim.grounded > 0 c.rising = false end
		if c.landed then rec.rebound = math.max(rec.rebound or 0, v.Y) end
	end)
end
-- T6 upside down, no input: seconds until upright (up.Y > 0.8)
tests.flip = function()
	return run("flip", 8, function(i, c) upright(i, 4, CFrame.Angles(0, 0, math.pi)) c.rightAt = nil end, function() return 0, 0 end,
		function(t, c, rec, cf, v, p, r, u)
			if u > 0.8 and not rec.rightAt then rec.rightAt = t end
			rec.minUp = math.min(rec.minUp, u)
			rec.finalUp = u
		end)
end
-- T7 washboard: 0.6-stud bumps every 9 studs for 180 studs, at ~50 studs/s
tests.wash = function()
	local bumps = {}
	for n = 0, 19 do
		for _, b in strip("Bump", ORIGIN.Y + 0.3, 0.6, START_Z - 120 - n * 9, 1.5) do table.insert(bumps, b) end
	end
	local out = run("wash", 8, function(i) upright(i) end, function(t, c)
		local s = c.sim.speed
		return if s < 50 then 1 elseif s > 54 then -0.3 else 0.12, 0
	end, function(t, c, rec, cf, v, p, r, u)
		local z = cf.Position.Z
		if z < START_Z - 118 and z > START_Z - 300 then
			common(t, c, rec, cf, v, p, r, u)
			local w = c.ch.AssemblyAngularVelocity
			rec.maxPitchRate = math.max(rec.maxPitchRate or 0, math.abs(w:Dot(cf.RightVector)))
			rec.vySq = (rec.vySq or 0) + v.Y * v.Y
			rec.n = (rec.n or 0) + 1
		end
	end)
	for _, b in bumps do b:Destroy() end
	return out
end


Bench.results = {}
Bench.fps = {}
Bench.HOLD = 1
Bench.tests = tests
function Bench.start(list, chassis, other, hold)
	Bench.versions = { chassis or Chassis, other }
	Bench.HOLD = hold or 1
	Bench.fps = {}
	build()
	Bench.results = {}
	Bench.running = true
	task.spawn(function()
		for _, n in list do tests[n]() end
		Bench.running = false
	end)
	return #cars .. " cars, " .. #list .. " tests"
end
function Bench.done() return not Bench.running end
function Bench.clear()
	local f = workspace:FindFirstChild("DriveBench")
	if f then f:Destroy() end
end
-- one line a car: the measures each test keeps
function Bench.report(B)
	B = B or Bench.results
	local f = function(x) return if x then string.format("%.1f", x) else "-" end
	local list = {}
	for _, c in cars do table.insert(list, c.name) end
	local lines = { "key | UNANCHOR vy pitch settle | LAUNCH pitch vy minUp spd | LOCK spd roll minUp air flip | KERB spd vy rise air minUp | DROP bounce rebound | FLIP rightAt finalUp | WASH vy rms pitchRate air" }
	for _, k in list do
		local u, l, lk, kb, d, fl, w = B.unanchor and B.unanchor[k], B.launch and B.launch[k], B.lock and B.lock[k], B.kerb and B.kerb[k], B.drop and B.drop[k], B.flip and B.flip[k], B.wash and B.wash[k]
		local row = { k }
		if u then table.insert(row, table.concat({ "|", f(math.max(u.maxVy, -u.minVy)), f(u.maxPitch), f(u.settle) }, " ")) end
		if l then table.insert(row, table.concat({ "|", f(l.maxPitch), f(l.maxVy), string.format("%.2f", l.minUp), f(l.speed) }, " ")) end
		if lk then table.insert(row, table.concat({ "|", f(lk.lockSpeed), f(lk.maxRoll), string.format("%.2f", lk.minUp), tostring(lk.air), tostring(lk.flipped) }, " ")) end
		if kb then table.insert(row, table.concat({ "|", f(kb.kerbSpeed), f(kb.maxVy), f(kb.maxRise), tostring(kb.air), string.format("%.2f", kb.minUp) }, " ")) end
		if d then table.insert(row, table.concat({ "|", tostring(d.bounces or 0), f(d.rebound) }, " ")) end
		if fl then table.insert(row, table.concat({ "|", f(fl.rightAt), string.format("%.2f", fl.finalUp or -9) }, " ")) end
		if w then table.insert(row, table.concat({ "|", f(math.max(w.maxVy, -w.minVy)), f(w.n and math.sqrt(w.vySq / w.n)), f(w.maxPitchRate), tostring(w.air) }, " ")) end
		table.insert(lines, table.concat(row, " "))
	end
	local rates = {}
	for name, fps in Bench.fps do table.insert(rates, string.format("%s %.0f", name, fps)) end
	table.insert(lines, "force updates a second: " .. table.concat(rates, ", "))
	return table.concat(lines, "\n")
end

return Bench

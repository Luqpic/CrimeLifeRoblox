-- Ported from Outbreak Tycoon (studio-mirror/ReplicatedStorage/Vehicles/Chassis.lua) on 2026-12-01 for CrimeLife's cars
-- (developer: "we can reuse the system from OBT"). Unchanged; CrimeLife's car rigs are built to this contract
-- (ReplicatedStorage.Vehicles.Cars, see VehicleService).
--[[
	Chassis: raycast suspension for one car (ReplicatedStorage.Vehicles.Chassis).

	The car is one rigid body: the `Chassis` part, with every body mesh welded to it as Massless, plus four Ballast
	parts at the wheel corners (unsprung mass: without them an empty car's roll inertia was so small that the
	spring/damper impulses overshot every frame and a parked car bounced itself into the air). Each wheel is an
	Attachment on `Chassis` (FL/FR/RL/RR) at its suspension mount; a ray from there finds the ground, and spring,
	damper, grip and drive forces are summed into the one VectorForce + Torque on `Chassis`. Wheels, arms and
	coilovers are visuals on Motor6Ds, posed from each ray (Transform is local, so nothing replicates).

	Tune is read from the car model's attributes (the showroom writes upgraded values onto a spawned clone):
	  Stiffness   spring rate, as car weight per wheel per stud of compression (static sag = 1 / Stiffness)
	  Damping     damping ratio (1 = critical)
	  RestLength  free suspension length, studs, mount to wheel centre
	  WheelRadius studs
	  Torque      drive acceleration at standstill, studs/s^2
	  TopSpeed    studs/s
	  SteerAngle  front wheel lock, degrees
	  Grip        tyre friction coefficient (lateral + longitudinal force cap = Grip x spring load)
	  DriveSplit  share of drive on the front axle (0 = RWD, 0.5 = AWD, 1 = FWD)

	Chassis.new(car) -> sim;  sim:step(dt, throttle, steer, handbrake, boost);  sim:pose(dt);  sim:probe();  sim:stop()
	Used by the driver's client (step + pose), the server (step while an empty car settles) and every other client
	(probe + pose, for cars it can see).
]]
local Chassis = {}
Chassis.__index = Chassis

Chassis.WHEELS = { "FL", "FR", "RL", "RR" }
Chassis.TUNE = "2026-11-11" -- (the community-feedback tune; _tools/vehicle_course_check.lua prints it)
local BRAKE = 70 -- studs/s^2
local REVERSE_SHARE = 0.35 -- reverse top speed and torque, as a share of forward
local STEER_RATE = 3.5 -- rad/s the steering moves toward its target
local BUMP = 0.5 -- studs of travel left when the bump stop starts
local WHEEL_RATIO = 3 -- steering-wheel turn per degree of front-wheel steer (30 deg lock = 90 deg at the wheel)
-- round 3 (developer: "more grounded, doesn't bounce too much or get bugged on terrain"); measured on terrain strips
-- a wheel contact's spring fades out as it steepens: full up to WALL_FULL (46 deg), none past WALL_NONE (76 deg) - a
-- cliff face is not ground. Round 8: this was a hard cut at 60 deg, and on jagged ground (rocks, edges) a contact
-- flicking either side of it switched that wheel's whole spring off and on frame to frame - an idle car on a bumpy
-- pad pumped itself 2.3 studs up (22.6 studs/s); faded, 0.16 studs and 5 studs/s.
local WALL_NONE, WALL_FULL = 0.25, 0.7 -- n . up
-- `freeRoll` (set on a sim by its owner, 2026-12-05 night: an NPC car knocked loose near a player): no hold-still at
-- rest and FREE_GRIP of the tyres' grip, so a car pushed into it shoves it and spins it instead of stopping dead (with the
-- hold-still a hit car froze in place and the player's car stuck against it, measured)
local FREE_GRIP = 0.45
local CLIMB = math.sin(math.rad(35)) -- the engine also beats gravity on slopes up to this (it stalled above ~13 deg)
-- (2026-11-11, picker: "a little slower on steep climbs") the hill assist gives back CLIMB_ASSIST of the slope's pull: a 40 deg
-- wall was climbed at 64 studs/s, nearly the flat's pace
local CLIMB_ASSIST = 0.8
local AIR_GRAVITY = 0.6 -- extra g while no wheel touches: shorter hops, quicker landings
local DOWNFORCE = 0.008 -- studs/s^2 per (studs/s)^2 of forward speed, pressing a grounded car on (2026-11-11: was 0.004)
-- (2026-11-11, community feedback: "the vehicle is very unstable, particularly at speed, with lag or on rocky or steep
-- slopes"; picker "Planted and stable": more downforce and anti-roll, smoothed over rocks, no flipping, a little slower on
-- steep climbs, smooth with lag; measured on _tools/vehicle_course_check.lua) full lock left / right at top speed rolled the
-- buggy over 7 times and flung it off the world (151 deg, 813 studs/s), a 40 deg ramp flipped it. Now:
--   the tyres' side force acts at the centre of mass's height: it turns the car, it can't lever it over
--   ROLL_LIMIT: past ROLL_FREE of roll from upright the body is pushed back, ROLL_PUSH x mass per radian beyond it (a side
--   slope or a normal lean is left alone; pulling toward the wheels' ground normals instead rocked it harder on rocks)
--   AIR_RIGHT (no wheel down, tilted past AIR_RIGHT_FROM) turns it gently upright, so a jump lands on its wheels
local ROLL_FREE, ROLL_PUSH = math.rad(35), 60
local AIR_RIGHT, AIR_RIGHT_FROM = 6, math.cos(math.rad(20)) -- x mass, per radian (sin) off
local TELEPORT = 4 -- studs a frame beyond its own velocity: the car was moved (Reset, Refresh, a pivot), not driven
-- round 4 (developer: bouncy "over small bumps at speed" and on "rocks and edges"; measured on a test course): the damper
-- is soft in compression and firm in rebound, as a real one, and gives way past KNEE studs/s (digressive) - a tyre meeting
-- a 1.5-stud edge read as ~50 studs/s of compression and the full linear damper (plus the bump stop's own damping, now
-- gone) threw the body 6.8 studs up. The ratio Damping still sets c; these shape it.
local BUMP_DAMP, REBOUND_DAMP = 0.6, 1.4 -- x c, compressing / extending
local KNEE, KNEE_SLOPE = 6, 0.15 -- studs/s of travel where the damper gives way, and its slope beyond
-- round 8 (developer: "too elastic ... bounce and fly when it's unattended"): the bump stop returns only STOP_RETURN of
-- its push while the suspension extends, so a hard landing's energy goes into it instead of back into the body - as a
-- pure spring (round 4 took its damping off) a 6-stud drop came back up at 95-102 % of the impact speed, bouncing
-- 5-10 times. Measured: 75 %, 3 bounces, still in 0.7 s; driving over bumps and the rock edge unchanged. (A heavier
-- feel through extra gravity with springs scaled to match was tried and rejected: it doubled the body's motion on
-- bumps and once went unstable.)
local STOP_RETURN = 0.25
-- (2026-11-07, developer: "very glitchy and bouncy to the point I can't drive and flies my car out", at the lab, the clip
-- at ~24 fps) a wheel's push is held for the whole frame, so a long frame over-pushes off a bump: the same drive out of the
-- garage over the dip at 80 studs/s threw the car up at 40-45 studs/s at 55-57 fps but 83-94 at 28-32 fps, 2-2.6 s in the
-- air, upside down. Past a CALM_DT frame the push beyond holding the corner up is scaled by the implicit (backward Euler)
-- factor of this frame against a CALM_DT one: 60 fps and faster unchanged, the ride height unchanged
local CALM_DT = 1 / 60

local function attr(car, name, default)
	local v = car:GetAttribute(name)
	return if v == nil then default else v
end

function Chassis.new(car)
	local root = car:WaitForChild("Chassis")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { car }
	params.RespectCanCollide = true
	local self = setmetatable({
		car = car,
		root = root,
		seat = car:FindFirstChild("DriveSeat"),
		force = root:WaitForChild("Force"),
		-- the steering wheel turns about its column (attributes Pivot, Axis in chassis space) with the front wheels;
		-- the driver's hands hold grips on it (VehicleService adds the arm IK)
		steering = root:FindFirstChild("Steering"),
		torque = root:WaitForChild("Turn"),
		params = params,
		wheels = {},
		steerAngle = 0,
		speed = 0,
		grounded = 0,
		gear = 1,
		rpm = 0,
		drift = 0,
	}, Chassis)
	for _, n in Chassis.WHEELS do
		local a = root:WaitForChild(n)
		self.wheels[n] = {
			name = n,
			mount = a.Position,
			front = a:GetAttribute("Front"),
			side = a:GetAttribute("Side"),
			pivot = a:GetAttribute("Pivot"),
			coilTop = a:GetAttribute("CoilTop"),
			tyre = root:FindFirstChild(n .. "_Tyre"),
			rim = root:FindFirstChild(n .. "_Rim"),
			arm = root:FindFirstChild(n .. "_Arm"),
			coil = root:FindFirstChild(n .. "_Coil"),
			-- a wheel mesh's pose relative to its hub frame (axle = chassis X); attribute Offset on the Motor6D, else
			-- the Blender-built defaults (tyre as is, rim turned to face outward on the right)
			tyreOff = CFrame.identity,
			rimOff = if a:GetAttribute("Side") > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity,
			len = 0,
			spin = 0,
			hit = false,
		}
	end
	for _, w in self.wheels do
		if w.tyre then w.tyreOff = w.tyre:GetAttribute("Offset") or w.tyreOff end
		if w.rim then w.rimOff = w.rim:GetAttribute("Offset") or w.rimOff end
	end
	self:read()
	for _, w in self.wheels do
		w.len = self.rest
	end
	self.conn = car.AttributeChanged:Connect(function() self:read() end)
	return self
end

function Chassis:read()
	local c = self.car
	self.k = attr(c, "Stiffness", 1.5)
	self.zeta = attr(c, "Damping", 0.45)
	self.rest = attr(c, "RestLength", 2.2)
	self.radius = attr(c, "WheelRadius", 1.9)
	self.accel = attr(c, "Torque", 45)
	self.top = attr(c, "TopSpeed", 95)
	self.lock = math.rad(attr(c, "SteerAngle", 30))
	self.grip = attr(c, "Grip", 1.3)
	self.split = attr(c, "DriveSplit", 0.5)
	self.driftGrip = attr(c, "DriftGrip", 0.35)
	self.driftAngle = math.rad(attr(c, "DriftAngle", 35))
end

-- one wheel-sized sphere sweep per wheel (a ray under the hub only saw a ramp once the body had hit its edge); a ray
-- backs it up when the sphere already overlaps the ground at the mount (full compression). Fills w.newLen / w.result.
function Chassis:probe()
	local cf = self.root.CFrame
	local up = cf.UpVector
	local n = 0
	for _, w in self.wheels do
		local origin = cf:PointToWorldSpace(w.mount)
		local r, len
		for _ = 1, 3 do
			r = workspace:Spherecast(origin, self.radius, -up * self.rest, self.params)
			len = r and r.Distance
			if not r then
				r = workspace:Raycast(origin, -up * (self.rest + self.radius), self.params)
				len = r and math.max(r.Distance - self.radius, 0)
			end
			-- a wheel never stands on a character (one leaning on a parked car used to lift it): skip it, cast again
			local model = r and r.Instance:FindFirstAncestorOfClass("Model")
			if not (model and model:FindFirstChildOfClass("Humanoid")) then break end
			self.params:AddToFilter(model)
			r, len = nil, nil
		end
		w.weight = 1
		if r then
			w.weight = math.clamp((r.Normal:Dot(up) - WALL_NONE) / (WALL_FULL - WALL_NONE), 0, 1)
			if w.weight <= 0 then
				-- the sphere met a wall beside the wheel (within a wheel's radius of it: a narrow lane), not the road: the
				-- ground under the hub by a thin ray (2026-12-05 night, developer: the car "collided" in narrow areas
				-- before it touched; that wheel lost its spring and the corner sagged into the wall)
				r = workspace:Raycast(origin, -up * (self.rest + self.radius), self.params)
				len = r and math.max(r.Distance - self.radius, 0)
				w.weight = if r then math.clamp((r.Normal:Dot(up) - WALL_NONE) / (WALL_FULL - WALL_NONE), 0, 1) else 0
				if w.weight <= 0 then r, len = nil, nil end
			end
		end
		w.result = r
		w.hit = r ~= nil
		w.newLen = len or self.rest
		if r then n += 1 end
	end
	self.grounded = n
end

-- boost (round 2, turbo from the sprint bar): BOOST_ACCEL x acceleration and BOOST_TOP x top speed while held
local BOOST_ACCEL, BOOST_TOP = 1.8, 1.25

-- drift (CrimeLife 2026-12-04, developer: Criminal Life's driving, pickers "Handling feel" and "Space drift"): at speed
-- the handbrake no longer locks the rear wheels to a stop (measured: 70 studs/s to 0 in 1.2 s, the slide 18.5). The rear
-- tyres lose grip, the drive keeps pushing, the body swings toward the steer, and the grip comes back over DRIFT_OUT s
-- after letting go. Under DRIFT_MIN the handbrake still holds the car (parking, the settle after the driver leaves).
-- Per car (attributes, like the rest of the tune): DriftGrip (the rear tyres' grip share at full drift) and DriftAngle
-- (degrees the tail swings out past the way the car is moving, at full steer). The swing is a spring on the body's yaw
-- toward that angle (a yaw-rate target fought the tyres: they already turn the car faster than a drift should).
local DRIFT_MIN = 15 -- studs/s
local DRIFT_IN, DRIFT_OUT = 0.1, 0.35 -- s to slide out / to grip again
local HANDBRAKE_DRAG = 0.25 -- share of a rear lock while drifting off the throttle
local DRIFT_KP, DRIFT_KD = 45, 9 -- the swing's spring (1/s^2) and damping (1/s), x the body's yaw inertia
-- on the throttle a drift keeps its pace: this share of the tyres' pull against the car's motion is taken back (the
-- front tyres scrubbing sideways took 71 studs/s down to 19 in a 1.2 s drift)
local DRIFT_KEEP = 0.85
local DRIFT_STEER = math.rad(10) -- the front wheels point this far inside the motion at full steer while drifting
local DRIFT_LOCK = math.rad(55) -- the most they counter-steer

function Chassis:step(dt, throttle, steer, handbrake, boost)
	dt = math.clamp(dt, 1 / 240, 1 / 15)
	local root = self.root
	if root.Anchored then self:stop() return end -- (an anchored assembly's mass made the forces NaN)
	local cf = root.CFrame
	local up, fwd = cf.UpVector, cf.LookVector
	local vel, ang = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
	local com = root.AssemblyCenterOfMass
	local m = root.AssemblyMass
	local g = workspace.Gravity
	local share = m / 4
	local speedF = vel:Dot(fwd)
	self.speed = speedF
	-- moved rather than driven: no spring history (comparing against the old spot read as a 40 studs/s compression
	-- and launched the car - measured: a Reset onto a slope flipped it)
	local pos = root.Position
	if self.lastPos and (pos - self.lastPos).Magnitude > vel.Magnitude * dt + TELEPORT then self.primed = false end
	self.lastPos = pos

	-- steering eases toward its target; less lock at speed
	local fade = 1 - 0.65 * math.clamp((math.abs(speedF) - 20) / math.max(self.top - 20, 1), 0, 1)
	local target = -steer * self.lock * fade
	self.steerAngle += math.clamp(target - self.steerAngle, -STEER_RATE * dt, STEER_RATE * dt)

	-- drive acceleration (studs/s^2), forward or reverse; braking when throttle opposes motion
	local driving, braking = 0, false
	if throttle ~= 0 then
		if math.abs(speedF) < 2 or math.sign(throttle) == math.sign(speedF) then
			local boosting = boost and throttle > 0
			local top = if throttle > 0 then self.top * (if boosting then BOOST_TOP else 1) else self.top * REVERSE_SHARE
			local mul = if throttle > 0 then (if boosting then BOOST_ACCEL else 1) else REVERSE_SHARE
			driving = self.accel * mul * throttle * math.max(0, 1 - (math.abs(speedF) / top) ^ 2)
			-- hill assist: gravity's pull along the slope you are climbing, up to CLIMB (grip still caps it per wheel)
			local climb = math.clamp(fwd.Y * math.sign(throttle), 0, CLIMB)
			if math.abs(speedF) < top then driving += g * climb * CLIMB_ASSIST * math.sign(throttle) end
		else
			braking = true
		end
	end
	self.braking = braking
	self.reversing = throttle < 0 and speedF < 2
	local wantDrift = handbrake and math.abs(speedF) > DRIFT_MIN
	self.drift = math.clamp(self.drift + (if wantDrift then dt / DRIFT_IN else -dt / DRIFT_OUT), 0, 1)
	-- the way the car moves (about world up), and the front wheels' angle: while drifting forward they counter-steer by
	-- themselves, pointing along the motion plus DRIFT_STEER x steer (at full lock they kept swinging the tail round:
	-- 117 degrees against a 35 degree target)
	local flatV = Vector3.new(vel.X, 0, vel.Z)
	local motionYaw = math.atan2(-flatV.X, -flatV.Z)
	local bodyYaw = math.atan2(-fwd.X, -fwd.Z)
	local motionRate = if self.lastMotionYaw then math.atan2(math.sin(motionYaw - self.lastMotionYaw), math.cos(motionYaw - self.lastMotionYaw)) / dt else 0
	self.lastMotionYaw = if flatV.Magnitude > 5 then motionYaw else nil
	local drifting = self.drift > 0 and speedF > DRIFT_MIN
	local frontAngle = self.steerAngle
	if drifting then
		local rel = math.atan2(math.sin(motionYaw - bodyYaw), math.cos(motionYaw - bodyYaw))
		local counter = math.clamp(rel - steer * DRIFT_STEER, -DRIFT_LOCK, DRIFT_LOCK)
		frontAngle += (counter - frontAngle) * self.drift
	end
	self.wheelAngle = frontAngle

	self:probe()
	local frontShare = self.split / 2
	local rearShare = (1 - self.split) / 2
	local F, T = Vector3.zero, Vector3.zero
	local kw = self.k * m * g / 4 -- force per stud per wheel
	local c = 2 * self.zeta * math.sqrt(kw * share)
	for _, w in self.wheels do
		local r = w.result
		local len = w.newLen
		-- no history on the first frame (an assumed length here once launched a freshly seated car into a flip)
		local vComp = if self.primed then math.clamp((w.len - len) / dt, -40, 40) else 0
		w.len = len
		if r then
			local x = self.rest - len
			-- semi-implicit spring: the k*dt term keeps it stable at low frame rates
			local cd = c * (if vComp > 0 then BUMP_DAMP else REBOUND_DAMP)
			local av = math.abs(vComp)
			local fd = if av <= KNEE then cd * vComp else math.sign(vComp) * cd * (KNEE + KNEE_SLOPE * (av - KNEE))
			local fs = math.max(kw * x + kw * dt * vComp + fd, 0)
			-- bump stop: the last BUMP studs of travel stiffen sharply, so a hard landing or a ramp's foot can't
			-- bottom the suspension out and kick the body into a flip
			local into = BUMP - len
			local kAll = kw
			if into > 0 then
				fs += kw * 8 * into * (if vComp >= 0 then 1 else STOP_RETURN)
				kAll += kw * 8
			end
			local hold = share * g
			if dt > CALM_DT and fs > hold then
				fs = hold + (fs - hold) * (1 + (cd * CALM_DT + kAll * CALM_DT * CALM_DT) / share) / (1 + (cd * dt + kAll * dt * dt) / share)
			end
			local origin = cf:PointToWorldSpace(w.mount)
			local n = r.Normal
			-- along the ground normal: along the chassis' own up, a slight pitch became a steady horizontal push
			fs *= w.weight
			F += n * fs
			T += (origin - com):Cross(n * fs)

			local wf = if w.front then CFrame.fromAxisAngle(up, frontAngle):VectorToWorldSpace(fwd) else fwd
			wf = (wf - n * wf:Dot(n))
			if wf.Magnitude < 1e-3 then continue end
			wf = wf.Unit
			local wr = wf:Cross(n)
			local at = r.Position + up * (self.radius * 0.9) -- tyre forces act near the hub: less roll-over leverage
			local pv = vel + ang:Cross(at - com)
			local vLat, vLong = pv:Dot(wr), pv:Dot(wf)
			local gripMul = if self.freeRoll then FREE_GRIP elseif w.front then 1 else 1 - (1 - self.driftGrip) * self.drift
			local fLat = -vLat * share / dt * 0.8
			local fLong
			if self.freeRoll and driving == 0 then
				fLong = -vLong * share * 0.6 -- knocked loose: it rolls on, never held still (shoved by whoever pushes it)
			elseif handbrake and not w.front and driving <= 0 then
				fLong = -vLong * share / dt * (if math.abs(speedF) < DRIFT_MIN then 1 else HANDBRAKE_DRAG)
			elseif braking then
				fLong = -math.sign(vLong) * math.min(BRAKE * share, math.abs(vLong) * share / dt)
			elseif driving ~= 0 then
				fLong = driving * m * (if w.front then frontShare else rearShare)
			elseif math.abs(vLong) < 1.5 then
				fLong = -vLong * share / dt -- parked: hold still
			else
				fLong = -vLong * share * 0.6 -- rolling resistance + engine braking
			end
			local cap = self.grip * gripMul * fs
			local mag = math.sqrt(fLat * fLat + fLong * fLong)
			if mag > cap then
				fLat, fLong = fLat * cap / mag, fLong * cap / mag
			end
			local tf = wr * fLat + wf * fLong
			F += tf
			local lever = at - com
			T += (lever - up * lever:Dot(up)):Cross(wr * fLat) + lever:Cross(wf * fLong) -- (2026-11-11: side force at the CoM's height)
		end
	end
	-- the drift's swing: the body's heading is sprung toward the way it moves, turned DriftAngle x steer to the inside
	-- (the tail out); the damping is on the body's turn rate against the motion's
	if drifting and self.grounded >= 2 then
		local size = root.Size
		local inertia = m * (size.X * size.X + size.Z * size.Z) / 12
		-- half a stick's steer still slides (a thumbstick or a pad rarely sits at full lock): half the angle at a touch
		local swing = if steer == 0 then 0 else math.sign(steer) * self.driftAngle * (0.5 + 0.5 * math.abs(steer))
		local err = motionYaw - swing - bodyYaw
		err = math.atan2(math.sin(err), math.cos(err))
		local rate = ang:Dot(Vector3.yAxis) - motionRate
		T += Vector3.yAxis * (DRIFT_KP * err - DRIFT_KD * rate) * inertia * self.drift
	end
	if self.drift > 0 and driving > 0 then
		local flatVel = Vector3.new(vel.X, 0, vel.Z)
		if flatVel.Magnitude > 5 then
			local along = F:Dot(flatVel.Unit)
			if along < 0 then
				F -= flatVel.Unit * along * DRIFT_KEEP * self.drift
			end
		end
	end
	if self.grounded == 0 then
		F -= Vector3.yAxis * m * g * AIR_GRAVITY
	elseif self.grounded >= 2 then
		F -= up * m * DOWNFORCE * speedF * speedF
	end
	-- (2026-11-11) the roll limit; in the air, upright
	local rollSin = up:Cross(Vector3.yAxis):Dot(fwd) -- (signed: the roll that would bring it upright, about its nose)
	local roll = math.asin(math.clamp(rollSin, -1, 1))
	if up.Y < 0 then roll = math.sign(rollSin) * (math.pi - math.abs(roll)) end -- (past 90: on its way over)
	if math.abs(roll) > ROLL_FREE then T += fwd * math.sign(roll) * (math.abs(roll) - ROLL_FREE) * m * ROLL_PUSH end
	if self.grounded == 0 and up.Y < AIR_RIGHT_FROM then
		T += up:Cross(Vector3.yAxis) * m * AIR_RIGHT
	end
	-- pitch/roll damping (yaw untouched, so steering keeps its bite); stronger in the air to calm tumbling
	local tilt = ang - up * ang:Dot(up)
	T -= tilt * m * (if self.grounded < 2 then 30 else 12)
	-- for the client's tyre FX: how hard the car is sliding sideways / braking (studs/s)
	self.slip = math.abs(vel:Dot(cf.RightVector))
	self.hardBrake = (braking or handbrake) and math.abs(speedF) > 20
	self.primed = true
	self.force.Force = F
	self.torque.Torque = T

	-- virtual 5-speed automatic for sound and HUD
	local s = math.abs(speedF) / self.top * 5
	self.gear = if self.reversing and speedF < -0.5 then -1 else math.clamp(math.floor(s) + 1, 1, 5)
	self.rpm = math.clamp(0.25 + (s - math.floor(s)) * 0.75 + math.abs(throttle) * 0.1, 0.2, 1)
end

-- a visual's Motor6D holds its rest pose in C0 (so Edit and the server show the car assembled); Transform is the offset
local function place(motor, target)
	if motor then motor.Transform = motor.C0:Inverse() * target end
end

-- visuals: hub from each wheel's length, steer yaw on the front pair, spin from speed
function Chassis:pose(dt)
	self:poseSteering()
	local speedF = self.speed
	local wheelAngle = self.wheelAngle or self.steerAngle
	for _, w in self.wheels do
		local hub = w.mount - Vector3.yAxis * w.len
		w.spin = (w.spin - speedF / self.radius * dt) % (2 * math.pi)
		local yaw = if w.front then CFrame.Angles(0, wheelAngle, 0) else CFrame.identity
		local base = CFrame.new(hub) * yaw * CFrame.Angles(w.spin, 0, 0)
		place(w.tyre, base * w.tyreOff)
		place(w.rim, base * w.rimOff)
		if w.arm then
			local p = w.pivot
			local h = Vector3.new(hub.X - w.side * 0.55, hub.Y, hub.Z)
			local x = -(h - p).Unit
			place(w.arm, CFrame.fromMatrix((p + h) / 2, x, Vector3.zAxis:Cross(x)))
		end
		if w.coil then
			local p = w.pivot
			local b = p + (Vector3.new(hub.X, hub.Y, hub.Z) - p) * 0.75 + Vector3.yAxis * 0.15
			local t = w.coilTop
			local y = (t - b).Unit
			local half = w.coil.Part1.Size.Y / 2
			place(w.coil, CFrame.fromMatrix(t - y * half, y:Cross(Vector3.zAxis).Unit, y))
		end
	end
end

-- the steering wheel, from the same steerAngle as the front wheels
function Chassis:poseSteering()
	local m = self.steering
	if not m then return end
	local p, axis = m:GetAttribute("Pivot"), m:GetAttribute("Axis")
	if not (p and axis) then return end
	place(m, CFrame.new(p) * CFrame.fromAxisAngle(axis, self.steerAngle * WHEEL_RATIO) * CFrame.new(-p) * m.C0)
end

-- pose without a driver: lengths from fresh rays, speed from the body
function Chassis:observe(dt)
	self:probe()
	for _, w in self.wheels do
		w.len = w.newLen
	end
	self.speed = self.root.AssemblyLinearVelocity:Dot(self.root.CFrame.LookVector)
	local seat = self.seat
	if seat then
		local target = -seat.SteerFloat * self.lock
		self.steerAngle += math.clamp(target - self.steerAngle, -STEER_RATE * dt, STEER_RATE * dt)
	end
end

function Chassis:stop()
	self.primed = false
	self.force.Force = Vector3.zero
	self.torque.Torque = Vector3.zero
end

function Chassis:destroy()
	self:stop()
	if self.conn then self.conn:Disconnect() end
end

return Chassis

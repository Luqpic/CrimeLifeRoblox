--!strict
-- Combat.CameraFX: the one camera feedback controller (2026-12-17, the developer's brief "Combat Camera Feedback
-- Overhaul", 90 Reference/Original Prompts; picks "Punchy, aim stays easy", "Kick, then mostly recover", a CAMERA SHAKE
-- slider, melee hit-stop, FOV punches, damage screen effects). Client only: StarterPlayerScripts.CameraFXClient calls
-- start(). Every system asks here; nothing else writes the camera for feedback:
--   CameraFX.play(name, opts?)            a reaction from PRESETS. opts: scale, from (the world point it came from: kicks
--                                         away from it), side (1 / -1 mirrors yaw and roll: a swing's direction), models
--                                         (bodies a hit-stop freezes)
--   CameraFX.near(name, at, range, opts?) the same, (1 - d / range)^2 by distance from the camera, nothing past range
--   CameraFX.explosion(at, power?)        a blast: near, a kick and push away from it, an FOV punch and a hard shake;
--                                         out to 3 x its reach a low rumble; past that nothing
--   CameraFX.recoil(blaster, aiming)      a gun's shot, by its class and its own recoilMin / recoilMax (RECOIL)
--   CameraFX.reloadStep(name, blaster)    MagOut, MagIn, Charger: a small nudge of the head
--   CameraFX.hold(source, rot?, fov?)     a held lean (degrees pitch, yaw, roll), eased in; nil lets go
--   CameraFX.hitStop(seconds, models)     freezes the clips playing on these bodies (and a viewmodel) for a moment
--   CameraFX.shake(amount, time?)         the old UI.CameraShake call (cars, lifts): 0.2 a bump .. 1.5 a blast
--
-- How it layers (one pair of RenderStep binds; replaces UI.CameraShake's pair and Blaster.CameraRecoiler's bind):
--   Camera - 2  last frame's offset comes off again: Roblox's camera builds each frame from the current CFrame, so an
--               offset left on would add up and tip the view. Skipped when a scripted shot (a finisher's, the death
--               screen's, a dialogue's) has moved the camera since (shouldUndo).
--   Camera + 2  the recoil climb goes on for good (it is aim, and only a share of each kick), then two springs (fast:
--               recoil, swings, hits; heavy: blasts, landings, staggers), the held leans and the shakes (Perlin noise at
--               each one's frequency, faded in and out) are summed, soft-capped (MAX_ROT, MAX_POS, MAX_FOV) and scaled by
--               the player's CAMERA SHAKE slider (attribute CamShake, 0 to 1; the climb is never scaled).
--   Camera + 3  ViewModelController puts the gun on the moved camera, so the gun moves with the view.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraFX = {}

CameraFX.MAX_ROT = Vector3.new(4, 4, 5) -- degrees (pitch, yaw, roll): the most everything together may turn the view
CameraFX.MAX_POS = 0.35 -- studs
CameraFX.MAX_FOV = 8 -- degrees
CameraFX.CLIMB_RATE = 25 -- 1/s: how fast a shot's climb reaches the aim (63 % in 40 ms)
CameraFX.MAX_SHAKES = 12
CameraFX.BLAST_REACH = 170 -- studs for a power-1 blast; the rumble carries to 3 x (110 until the 2.5x blasts, 2026-12-21)
CameraFX.slider = 1 -- the player's CAMERA SHAKE (CamShake attribute)
CameraFX.lastSwingAt = -1 -- os.clock of your last melee swing (a block cue near you then is your swing bouncing off)

type Spring = { w: number, z: number, peak: number, r: Vector3, rv: Vector3, p: Vector3, pv: Vector3, f: number, fv: number }
type ShakeDef = { amp: number, freq: number, dur: number, fadeIn: number?, fadeOut: number?, axes: Vector3?, pos: number? }
type Shake = { a: Vector3, p: number, f: number, d: number, i: number, o: number, t0: number, s: number }
export type Preset = {
	kick: Vector3?, -- degrees (pitch up, yaw left, roll) peak on the fast spring
	heavy: Vector3?, -- the same on the heavy spring
	push: Vector3?, -- studs in camera space (x right, y up, z back) on the heavy spring
	fov: number?, -- degrees of FOV punch (+ widens) on the fast spring
	away: number?, -- degrees kicked away from opts.from (heavy spring)
	awayPush: number?, -- studs pushed away from opts.from
	shake: ShakeDef?,
	stop: number?, -- seconds of hit-stop on opts.models
	gap: number?, -- seconds: a repeat inside this is dropped (2026-12-17 evening: under fire the view never settled)
	group: string?, -- presets that share one gap
}
export type Opts = { scale: number?, from: Vector3?, side: number?, models: { Instance? }? }

-- The peak a unit velocity reaches on a spring (x'' = -w^2 x - 2 z w x'), so presets can be written as peaks.
local function unitPeak(w: number, z: number): number
	local wd = w * math.sqrt(1 - z * z)
	local t = math.atan2(wd, z * w) / wd -- (Luau's math.atan takes one argument)
	return math.exp(-z * w * t) * math.sin(wd * t) / wd
end

local function newSpring(w: number, z: number): Spring
	return { w = w, z = z, peak = unitPeak(w, z), r = Vector3.zero, rv = Vector3.zero, p = Vector3.zero, pv = Vector3.zero,
		f = 0, fv = 0 }
end

local springs: { [string]: Spring } = {
	fast = newSpring(30, 0.72), -- snaps back in ~0.15 s: recoil, swings, hits
	heavy = newSpring(16, 0.6), -- a weighty settle in ~0.35 s: blasts, landings, staggers, heavy guns
}
CameraFX._springs = springs
-- when each gapped preset (or its group) last played (os.clock)
local lastPlayed: { [string]: number } = {}
CameraFX._lastPlayed = lastPlayed

-- Presets (degrees, studs, seconds). Restraint first ("Punchy, aim stays easy"): gunfights get small fast kicks; the
-- big moves are blasts, heavy blows, finishers and staggers.
CameraFX.PRESETS = {
	-- your melee (MeleeController, BlasterController): a swing nudges the view along its path; a hit lands much harder
	swing = { kick = Vector3.new(-0.25, 0.7, 0.9) } :: Preset, -- opts.side mirrors it for the backhand
	swingDown = { kick = Vector3.new(-0.9, 0, 0) } :: Preset, -- the third step, overhead
	heavySwing = { heavy = Vector3.new(-1.3, 0.4, 1.1), push = Vector3.new(0, 0, -0.12), fov = 3 } :: Preset,
	meleeHit = { kick = Vector3.new(-0.5, 0, 0.5), fov = -1, shake = { amp = 0.35, freq = 20, dur = 0.16 }, stop = 0.045 }
		:: Preset,
	meleeHeavyHit = { kick = Vector3.new(-1.1, 0, 0.9), heavy = Vector3.new(-0.5, 0, 0), push = Vector3.new(0, 0, 0.08),
		fov = -2.6, shake = { amp = 0.9, freq = 15, dur = 0.32 }, stop = 0.08 } :: Preset,
	swingBlocked = { kick = Vector3.new(1.2, 0, -0.8), shake = { amp = 0.4, freq = 24, dur = 0.14 }, stop = 0.05 } :: Preset,
	-- your guard (the block / parry cue near you)
	block = { kick = Vector3.new(0.7, 0, 0.4), push = Vector3.new(0, 0, 0.07), shake = { amp = 0.25, freq = 22, dur = 0.12 } }
		:: Preset,
	parry = { kick = Vector3.new(0.35, 0, 0), fov = -1.8, shake = { amp = 0.2, freq = 30, dur = 0.1 }, stop = 0.06 } :: Preset,
	-- knocked off balance (a parry against you, a heavy blow, a blast or a car: your character ragdolls for a moment)
	stagger = { heavy = Vector3.new(1.4, 0, 2.6),
		shake = { amp = 0.8, freq = 5, dur = 0.7, fadeIn = 0.05, axes = Vector3.new(1, 0.8, 2) } } :: Preset,
	-- finishers (FinisherClient): yours by the blow, others' near you by distance
	finisher = { kick = Vector3.new(-0.8, 0, 0.6), fov = -1.5, shake = { amp = 0.8, freq = 16, dur = 0.3 }, stop = 0.05 }
		:: Preset,
	finisherHeavy = { kick = Vector3.new(-1.3, 0, 1), heavy = Vector3.new(-0.6, 0, 0), fov = -2.5,
		shake = { amp = 1.3, freq = 14, dur = 0.45 }, stop = 0.07 } :: Preset,
	finisherStomp = { heavy = Vector3.new(-2, 0, 0.8), push = Vector3.new(0, -0.15, 0), fov = -3,
		shake = { amp = 1.9, freq = 12, dur = 0.5 }, stop = 0.08 } :: Preset,
	finisherNear = { shake = { amp = 0.5, freq = 14, dur = 0.3 } } :: Preset,
	-- your rounds (BlasterController, GuiController): a body hit is a crisp tick, a headshot and a kill a punch-in
	-- (gaps, 2026-12-17 evening, fight lag: a full-auto burst pulsed the FOV every round; 30 attackers hit you about 6 times
	-- a second and their misses flinched you on top, so the view never settled. Incoming fire (a hit, a whiz, a round
	-- striking near) now moves the view at most once per 0.45 s, a near miss as a smooth nudge with no shake; a big hit
	-- kicks on its own, at most about once a second (quick hits added up made one every 0.4 s); every hit still reddens
	-- the screen edges)
	hitConfirm = { fov = -0.35, shake = { amp = 0.08, freq = 32, dur = 0.06 }, gap = 0.25 } :: Preset,
	headshot = { kick = Vector3.new(0.25, 0, 0), fov = -1.2, shake = { amp = 0.15, freq = 30, dur = 0.08 } } :: Preset,
	kill = { fov = -0.9, shake = { amp = 0.12, freq = 26, dur = 0.1 } } :: Preset,
	-- others' rounds near you (ShotReplication, impactEffect): a flinch away
	flinch = { away = 0.35, gap = 0.45, group = "incoming" } :: Preset,
	impactNear = { away = 0.2, gap = 0.45, group = "incoming" } :: Preset,
	-- you are hit (CameraFXClient, from the hit's direction: Humanoid attribute HitFrom)
	hurt = { away = 0.9, awayPush = 0.05, shake = { amp = 0.3, freq = 18, dur = 0.15 }, gap = 0.45, group = "incoming" }
		:: Preset,
	hurtHeavy = { away = 2.2, awayPush = 0.15, fov = -2, shake = { amp = 0.7, freq = 12, dur = 0.3 }, gap = 0.9 } :: Preset,
	-- blasts (CameraFX.explosion)
	blast = { away = 3, awayPush = 0.3, fov = 5, shake = { amp = 2.8, freq = 9, dur = 0.9, fadeIn = 0.015, pos = 0.12 } }
		:: Preset,
	blastFar = { shake = { amp = 0.35, freq = 4.5, dur = 0.9, fadeIn = 0.2 } } :: Preset,
	-- your feet (CameraFXClient)
	jump = { kick = Vector3.new(0.35, 0, 0) } :: Preset,
	land = { heavy = Vector3.new(-1.6, 0, 0), push = Vector3.new(0, -0.18, 0) } :: Preset,
	landHard = { heavy = Vector3.new(-2.4, 0, 0.6), push = Vector3.new(0, -0.3, 0), fov = -1.5,
		shake = { amp = 0.6, freq = 10, dur = 0.25 } } :: Preset,
	-- the world (CarCrashClient): a car crashing near you, something knocked down
	crashNear = { away = 0.6, shake = { amp = 0.9, freq = 11, dur = 0.4 } } :: Preset,
}

------------------------------------------------------------------------------------------------ guns
-- Per class: kick (x the gun's own recoil), roll (x the kick), push (studs back), fov (punch), climb (the share of a shot's
-- recoil that stays on the aim on a burst's first round; +0.025 a round after it, to +0.25), spring, fire (a small
-- shake per round while it fires). The classes come from the gun's Category, fire mode, damage and recoil: no new data.
CameraFX.RECOIL = {
	pistol = { kick = 1, roll = 0.5, push = 0.02, fov = 0, climb = 0.28, spring = "fast", fire = 0 },
	magnum = { kick = 1, roll = 0.9, push = 0.06, fov = 0.8, climb = 0.3, spring = "heavy", fire = 0 },
	machinePistol = { kick = 0.9, roll = 0.4, push = 0.01, fov = 0, climb = 0.3, spring = "fast", fire = 0.06 },
	smg = { kick = 0.9, roll = 0.3, push = 0.01, fov = 0, climb = 0.3, spring = "fast", fire = 0.05 },
	rifle = { kick = 1, roll = 0.3, push = 0.02, fov = 0, climb = 0.32, spring = "fast", fire = 0.07 },
	battle = { kick = 1, roll = 0.4, push = 0.04, fov = 0.4, climb = 0.32, spring = "heavy", fire = 0.1 },
	lmg = { kick = 0.9, roll = 0.3, push = 0.03, fov = 0, climb = 0.3, spring = "fast", fire = 0.12 },
	marksman = { kick = 1, roll = 0.35, push = 0.06, fov = 1, climb = 0.3, spring = "heavy", fire = 0 },
	shotgun = { kick = 0.9, roll = 0.6, push = 0.12, fov = 1.6, climb = 0.25, spring = "heavy", fire = 0 },
	launcher = { kick = 0.8, roll = 0.4, push = 0.25, fov = 3, climb = 0.2, spring = "heavy", fire = 0 },
}
CameraFX.RELOAD = { -- degrees on the heavy spring: the head goes with the hands
	MagOut = Vector3.new(-0.25, 0, 0.7),
	MagIn = Vector3.new(-0.55, 0, -0.35),
	Charger = Vector3.new(0.5, 0, -0.5),
}
CameraFX.RELOAD_WEIGHT = { pistol = 0.6, magnum = 0.7, machinePistol = 0.6, smg = 0.8, rifle = 1, battle = 1.2, lmg = 1.4,
	marksman = 1.1, shotgun = 1.1, launcher = 1.4 }

local function number(v: unknown, default: number): number
	return if type(v) == "number" and v == v then v else default
end
local function vec2(v: unknown): Vector2
	return if typeof(v) == "Vector2" then v else Vector2.zero
end

function CameraFX.classOf(blaster: Instance): string
	local category = blaster:GetAttribute("Category")
	local auto = blaster:GetAttribute("fireMode") ~= "Semi"
	local damage = number(blaster:GetAttribute("damage"), 10)
	local pitch = (vec2(blaster:GetAttribute("recoilMin")).Y + vec2(blaster:GetAttribute("recoilMax")).Y) / 2
	if category == "Shotgun" or number(blaster:GetAttribute("raysPerShot"), 1) > 1 then
		return "shotgun"
	elseif category == "Launcher" then
		return "launcher"
	elseif category == "Pistol" then
		return if auto then "machinePistol" elseif damage >= 33 or pitch >= 17 then "magnum" else "pistol"
	elseif not auto then
		return "marksman"
	elseif number(blaster:GetAttribute("magazineSize"), 30) >= 80 then
		return "lmg"
	elseif pitch >= 13 then
		return "battle"
	elseif damage <= 13 and number(blaster:GetAttribute("rateOfFire"), 600) >= 800 then
		return "smg"
	end
	return "rifle"
end

local function seedOf(name: string): number
	local h = 0
	for i = 1, #name do
		h = (h * 31 + string.byte(name, i)) % 9973
	end
	return h / 10 + 0.37
end

-- Perlin noise stretched to about -1..1 (math.noise is 0 on whole numbers: callers keep an offset)
local function n(seed: number, x: number): number
	return math.clamp(math.noise(seed, x) * 2.2, -1, 1)
end

-- Round `i` of a burst: Vector2(yaw, pitch) degrees, the old per-shot recoil (recoilMin..recoilMax / 10) walked by the
-- gun's own noise, so a burst sways the same way every time (learnable) and differs from gun to gun; the first rounds
-- go nearly straight up.
function CameraFX.pattern(blaster: Instance, i: number): Vector2
	local lo, hi = vec2(blaster:GetAttribute("recoilMin")), vec2(blaster:GetAttribute("recoilMax"))
	local seed = seedOf(blaster.Name)
	local pitch = (lo.Y + hi.Y) / 20 + (hi.Y - lo.Y) / 20 * n(seed, i * 0.61 + 0.13)
	local x = ((lo.X + hi.X) / 20 + (hi.X - lo.X) / 20 * n(seed + 7.3, i * 0.43 + 0.29)) * math.min(1, i / 3)
	return Vector2.new(-x, pitch) -- (the old recoiler turned by -x)
end

------------------------------------------------------------------------------------------------ the state
local shakes: { Shake } = {}
local holds: { [string]: { rot: Vector3, fov: number } } = {}
local holdRot, holdFov = Vector3.zero, 0
local climb = Vector2.zero -- degrees (yaw, pitch) still to put on the aim
local burst = { blaster = nil :: Instance?, index = 0, last = -1 }
local rng = Random.new()

local function impulse(s: Spring, peak: Vector3)
	s.rv += peak / s.peak
end
local function pushImpulse(s: Spring, peak: Vector3)
	s.pv += peak / s.peak
end
local function fovImpulse(s: Spring, peak: number)
	s.fv += peak / s.peak
end

local function addShake(def: ShakeDef, k: number)
	local axes = def.axes or Vector3.new(1, 1, 0.5)
	table.insert(shakes, {
		a = axes * def.amp * k,
		p = (def.pos or 0) * k,
		f = def.freq,
		d = def.dur,
		i = def.fadeIn or 0.01,
		o = def.fadeOut or def.dur * 0.7,
		t0 = os.clock(),
		s = rng:NextNumber() * 100 + 0.5,
	})
	if #shakes > CameraFX.MAX_SHAKES then
		table.remove(shakes, 1)
	end
end

local function mirror(v: Vector3, side: number): Vector3
	return Vector3.new(v.X, v.Y * side, v.Z * side)
end

-- A source at world point `from` seen from `camera`: (the turn away from it, as pitch / yaw / roll weights; the push away,
-- in camera space). In front: the head goes back (pitch up); from the right: it turns and tips left.
function CameraFX.away(camera: CFrame, from: Vector3): (Vector3, Vector3)
	local rel = camera:PointToObjectSpace(from)
	if rel.Magnitude < 1e-3 then
		return Vector3.new(1, 0, 0), Vector3.new(0, 0, 1)
	end
	local d = rel.Unit -- x right, y up, z back: in front is -z
	return Vector3.new(-d.Z * 0.9 - d.Y * 0.4, d.X, d.X * 0.8), -d
end

local function cameraCFrame(): CFrame
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame else CFrame.identity
end

------------------------------------------------------------------------------------------------ hit-stop
local frozen: { [AnimationTrack]: number } = {}
local frozenUntil = 0
local function thaw()
	if os.clock() < frozenUntil - 1e-3 then
		return
	end
	for track, speed in frozen do
		if track.Speed == 0 then
			track:AdjustSpeed(speed)
		end
	end
	table.clear(frozen)
end

function CameraFX.hitStop(seconds: number, models: { Instance? })
	if seconds <= 0 then
		return
	end
	for _, model in models do
		local animator = model and model:FindFirstChildWhichIsA("Animator", true)
		if animator then
			for _, track in (animator :: Animator):GetPlayingAnimationTracks() do
				if frozen[track] == nil and track.Speed ~= 0 then
					frozen[track] = track.Speed
					track:AdjustSpeed(0)
				end
			end
		end
	end
	frozenUntil = math.max(frozenUntil, os.clock() + seconds)
	task.delay(seconds, thaw)
end

------------------------------------------------------------------------------------------------ requests
function CameraFX.play(name: string, opts: Opts?)
	local p = CameraFX.PRESETS[name]
	if not p then
		return
	end
	local o: Opts = opts or {}
	local k = o.scale or 1
	if k <= 0 then
		return
	end
	if p.gap then
		local key, now = p.group or name, os.clock()
		if now - (lastPlayed[key] or -math.huge) < p.gap then
			return
		end
		lastPlayed[key] = now
	end
	local side = o.side or 1
	if p.kick then
		impulse(springs.fast, mirror(p.kick, side) * k)
	end
	if p.heavy then
		impulse(springs.heavy, mirror(p.heavy, side) * k)
	end
	if p.push then
		pushImpulse(springs.heavy, p.push * k)
	end
	if p.fov then
		fovImpulse(springs.fast, p.fov * k)
	end
	if o.from and (p.away or p.awayPush) then
		local turn, push = CameraFX.away(cameraCFrame(), o.from)
		if p.away then
			impulse(springs.heavy, turn * p.away * k)
		end
		if p.awayPush then
			pushImpulse(springs.heavy, push * p.awayPush * k)
		end
	end
	if p.shake then
		addShake(p.shake, k)
	end
	if p.stop and o.models then
		CameraFX.hitStop(p.stop * math.min(k, 1.5), o.models)
	end
end

function CameraFX.falloff(d: number, range: number): number
	return if d >= range then 0 else (1 - d / range) ^ 2
end

function CameraFX.near(name: string, at: Vector3, range: number, opts: Opts?)
	local k = CameraFX.falloff((cameraCFrame().Position - at).Magnitude, range)
	if k <= 0 then
		return
	end
	local o: Opts = table.clone(opts or {})
	o.scale = (o.scale or 1) * k
	o.from = o.from or at
	CameraFX.play(name, o)
end

function CameraFX.explosion(at: Vector3, power: number?)
	local pw = math.clamp(power or 1, 0.3, 2)
	local reach = CameraFX.BLAST_REACH * pw
	local d = (cameraCFrame().Position - at).Magnitude
	if d < reach then
		CameraFX.play("blast", { scale = math.max(CameraFX.falloff(d, reach), 0.06) * pw, from = at })
	elseif d < reach * 3 then
		CameraFX.play("blastFar", { scale = 1 - (d - reach) / (reach * 2) })
	end
end

function CameraFX.recoil(blaster: Instance, aiming: boolean?)
	local now = os.clock()
	local window = math.max(0.3, 2.5 * 60 / math.max(number(blaster:GetAttribute("rateOfFire"), 600), 1))
	if burst.blaster ~= blaster or now - burst.last > window then
		burst.index = 0
	end
	burst.blaster, burst.last = blaster, now
	burst.index += 1
	local i = burst.index
	local class = CameraFX.RECOIL[CameraFX.classOf(blaster)] or CameraFX.RECOIL.rifle
	local shot = CameraFX.pattern(blaster, i)
	local suppressed = blaster:GetAttribute("Suppressed") == true
	local k = class.kick * (if aiming then 0.75 else 1) * (if suppressed then 0.65 else 1)
	local s = springs[class.spring]
	local sign = if shot.X >= 0 then 1 else -1
	impulse(s, Vector3.new(shot.Y * k, shot.X * k, class.roll * shot.Y * k * sign * 0.6))
	if class.push > 0 then
		pushImpulse(s, Vector3.new(0, 0, class.push * k))
	end
	if class.fov > 0 and not suppressed then
		fovImpulse(springs.fast, class.fov * k)
	end
	if class.fire > 0 then
		addShake({ amp = class.fire * (1 + shot.Y), freq = 26, dur = 0.12, fadeIn = 0.001 }, k / class.kick) -- (steadier aimed)
	end
	climb += shot * (class.climb + math.min(i - 1, 10) * 0.025)
end

function CameraFX.reloadStep(name: string, blaster: Instance)
	local v = CameraFX.RELOAD[name]
	if v then
		impulse(springs.heavy, v * (CameraFX.RELOAD_WEIGHT[CameraFX.classOf(blaster)] or 1))
	end
end

function CameraFX.hold(source: string, rot: Vector3?, fov: number?)
	holds[source] = if rot or fov then { rot = rot or Vector3.zero, fov = fov or 0 } else nil
end

function CameraFX.shake(amount: number, time: number?)
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return
	end
	addShake({ amp = 1.1 * math.min(amount, 2), freq = 14, dur = time or 0.35, fadeIn = 0.005 }, 1)
end

-- Everything back to rest (a new body, a death): no shake, kick, lean, climb or frozen clip carries over.
function CameraFX.reset()
	for _, s in springs do
		s.r, s.rv, s.p, s.pv, s.f, s.fv = Vector3.zero, Vector3.zero, Vector3.zero, Vector3.zero, 0, 0
	end
	table.clear(shakes)
	table.clear(holds)
	holdRot, holdFov = Vector3.zero, 0
	climb = Vector2.zero
	burst.blaster, burst.index = nil, 0
	table.clear(lastPlayed)
	frozenUntil = 0
	thaw()
end

-- The climb still to put on the aim (tests).
function CameraFX.pendingClimb(): Vector2
	return climb
end

------------------------------------------------------------------------------------------------ the frame
local function stepSpring(s: Spring, dt: number)
	if s.rv.Magnitude < 1e-4 and s.r.Magnitude < 1e-4 and s.pv.Magnitude < 1e-5 and s.p.Magnitude < 1e-5
		and math.abs(s.fv) < 1e-4 and math.abs(s.f) < 1e-4 then
		s.r, s.rv, s.p, s.pv, s.f, s.fv = Vector3.zero, Vector3.zero, Vector3.zero, Vector3.zero, 0, 0
		return
	end
	-- the exact step of x'' = -w^2 x - 2 z w x' (underdamped): no substeps, the same at any frame rate, and a kick peaks
	-- exactly at its preset
	local a = s.z * s.w
	local wd = s.w * math.sqrt(1 - s.z * s.z)
	local e = math.exp(-a * dt)
	local co, si = e * math.cos(wd * dt), e * math.sin(wd * dt) / wd
	local w2 = s.w * s.w
	s.r, s.rv = s.r * co + (s.rv + s.r * a) * si, s.rv * co - (s.rv * a + s.r * w2) * si
	s.p, s.pv = s.p * co + (s.pv + s.p * a) * si, s.pv * co - (s.pv * a + s.p * w2) * si
	s.f, s.fv = s.f * co + (s.fv + s.f * a) * si, s.fv * co - (s.fv * a + s.f * w2) * si
end

local function envelope(age: number, sh: Shake): number
	if age >= sh.d then
		return 0
	end
	local e = if sh.i > 0 and age < sh.i then age / sh.i else 1
	local left = sh.d - age
	if left < sh.o then
		local k = left / sh.o
		e = math.min(e, k * k)
	end
	return e
end

local function soft(v: number, max: number): number
	return max * math.tanh(v / max)
end

-- One frame: advances everything by dt and returns the view offset and the FOV offset to apply (already capped and
-- scaled by the slider). Pure apart from the module's own state: the tests drive it without a camera.
function CameraFX.step(dt: number, now: number): (CFrame, number)
	dt = math.clamp(dt, 0, 0.1)
	stepSpring(springs.fast, dt)
	stepSpring(springs.heavy, dt)
	local hr, hf = Vector3.zero, 0
	for _, h in holds do
		hr += h.rot
		hf += h.fov
	end
	local e = 1 - math.exp(-8 * dt)
	holdRot = holdRot:Lerp(hr, e)
	holdFov += (hf - holdFov) * e
	local rot = springs.fast.r + springs.heavy.r + holdRot
	local pos = springs.fast.p + springs.heavy.p
	local fov = springs.fast.f + springs.heavy.f + holdFov
	local i = 1
	while i <= #shakes do
		local sh = shakes[i]
		local age = now - sh.t0
		if age >= sh.d then
			table.remove(shakes, i)
		else
			local env = envelope(age, sh)
			local x = age * sh.f + 0.31
			rot += Vector3.new(n(sh.s, x) * sh.a.X, n(sh.s + 17.1, x) * sh.a.Y, n(sh.s + 41.3, x) * sh.a.Z) * env
			if sh.p > 0 then
				pos += Vector3.new(n(sh.s + 61.7, x), n(sh.s + 83.9, x), 0) * sh.p * env
			end
			i += 1
		end
	end
	local s = math.clamp(CameraFX.slider, 0, 1)
	local max = CameraFX.MAX_ROT
	rot = Vector3.new(soft(rot.X, max.X), soft(rot.Y, max.Y), soft(rot.Z, max.Z)) * s
	if pos.Magnitude > 1e-6 then
		pos = pos.Unit * soft(pos.Magnitude, CameraFX.MAX_POS) * s
	end
	fov = soft(fov, CameraFX.MAX_FOV) * s
	return CFrame.new(pos) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z)), fov
end

-- Take last frame's offset off only if the camera is still where this left it (a scripted shot that set the camera
-- afterwards owns it now).
function CameraFX.shouldUndo(now: Vector3, left: Vector3?): boolean
	return left ~= nil and (now - left).Magnitude < 1e-3
end

local applied: CFrame? = nil
local leftAt: Vector3? = nil
local fovApplied, fovLeft = 0, nil :: number?

local function undo()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if applied then
		if CameraFX.shouldUndo(camera.CFrame.Position, leftAt) then
			camera.CFrame *= applied:Inverse()
		end
		applied, leftAt = nil, nil
	end
	if fovLeft then
		if math.abs(camera.FieldOfView - fovLeft) < 1e-3 then
			camera.FieldOfView -= fovApplied
		end
		fovLeft = nil
	end
end

local function apply(dt: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if climb.Magnitude > 1e-4 then
		local part = climb * (1 - math.exp(-CameraFX.CLIMB_RATE * dt))
		climb -= part
		camera.CFrame *= CFrame.Angles(math.rad(part.Y), math.rad(part.X), 0)
	end
	local offset, fov = CameraFX.step(dt, os.clock())
	if offset.Position.Magnitude > 1e-5 or offset.LookVector:Dot(Vector3.new(0, 0, -1)) < 1 - 1e-9
		or offset.RightVector:Dot(Vector3.xAxis) < 1 - 1e-9 then
		camera.CFrame *= offset
		applied, leftAt = offset, camera.CFrame.Position
	end
	if math.abs(fov) > 1e-3 then
		local before = camera.FieldOfView
		camera.FieldOfView = math.clamp(before + fov, 1, 120)
		fovApplied, fovLeft = camera.FieldOfView - before, camera.FieldOfView
	end
end

local started = false
function CameraFX.start()
	if started then
		return
	end
	started = true
	RunService:BindToRenderStep("CameraFXUndo", Enum.RenderPriority.Camera.Value - 2, undo)
	RunService:BindToRenderStep("CameraFX", Enum.RenderPriority.Camera.Value + 2, apply)
	local player = Players.LocalPlayer
	local function slider()
		CameraFX.slider = math.clamp(number(player:GetAttribute("CamShake"), 1), 0, 1)
	end
	player:GetAttributeChangedSignal("CamShake"):Connect(slider)
	slider()
end

return CameraFX

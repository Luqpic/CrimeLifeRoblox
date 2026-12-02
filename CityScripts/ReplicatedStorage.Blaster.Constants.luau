local Constants = {
	RAY_EXCLUDE_TAG = "RayExclude",
	NON_STATIC_TAG = "NonStatic",
	FIRE_MODE = {
		SEMI = "Semi",
		AUTO = "Auto",
		BURST = "Burst",
	},
	-- Rounds fired per trigger pull in BURST mode, at the weapon's own rateOfFire cyclic rate.
	BURST_ROUND_COUNT = 3,
	AMMO_ATTRIBUTE = "_ammo",
	RELOADING_ATTRIBUTE = "_reloading",
	DAMAGE_ATTRIBUTE = "damage",
	FIRE_MODE_ATTRIBUTE = "fireMode",
	MAGAZINE_SIZE_ATTRIBUTE = "magazineSize",
	RANGE_ATTRIBUTE = "range",
	RATE_OF_FIRE_ATTRIBUTE = "rateOfFire",
	RELOAD_TIME_ATTRIBUTE = "reloadTime",
	RAYS_PER_SHOT_ATTRIBUTE = "raysPerShot",
	RAY_RADIUS_ATTRIBUTE = "rayRadius",
	SPREAD_ATTRIBUTE = "spread",
	VIEW_MODEL_ATTRIBUTE = "viewModel",
	RECOIL_MIN_ATTRIBUTE = "recoilMin",
	RECOIL_MAX_ATTRIBUTE = "recoilMax",
	UNANCHORED_IMPULSE_FORCE_ATTRIBUTE = "unanchoredImpulseForce",

	-- Opt-in per-weapon attributes. Every one of these is absent on the existing weapons, and the
	-- code that reads them falls back to the previous hardcoded behaviour when they are unset, so
	-- adding them changes nothing for a weapon that does not declare them.

	-- true = the weapon never consumes ammo and never reloads (melee).
	INFINITE_AMMO_ATTRIBUTE = "infiniteAmmo",
	-- studs/s of push applied to a hit character. 0/unset = no knockback.
	-- Deliberately NOT scaled by range, unlike the unanchored-prop impulse.
	KNOCKBACK_FORCE_ATTRIBUTE = "knockbackForce",
	-- Opt-in: spend the whole knockbackForce on the shot that KILLS, and none on a shot the target
	-- survives. Set on the shotguns. Melee leaves it unset and keeps pushing on every swing.
	KNOCKBACK_ON_KILL_ATTRIBUTE = "knockbackOnKill",
	-- Opt-in bleed: a weapon declaring both keeps damaging what it cut after the swing lands.
	-- Set on the Knife. Every other weapon leaves them unset and behaves exactly as before.
	BLEED_DURATION_ATTRIBUTE = "bleedDuration",
	BLEED_DAMAGE_ATTRIBUTE = "bleedDamagePerSecond",
	-- true = a hit on a character plays the white melee pop instead of the guns' spark/circle impact.
	MELEE_HIT_EFFECT_ATTRIBUTE = "meleeHitEffect",
	-- Delay, in seconds, between initiating an attack and the hit actually resolving. 0/unset for
	-- every weapon except melee, which needs the hit to land when the swing animation visually shows
	-- contact rather than at the instant the swing starts. A bullet reads as instantaneous, so guns
	-- must leave this unset.
	SWING_DELAY_ATTRIBUTE = "swingDelay",

	-- Seconds a hit from this weapon locks the target's movement for, read by ShotResolver.
	-- Unset/0 for every weapon except ones that declare it (e.g. the Baton).
	STUN_DURATION_ATTRIBUTE = "stunDuration",
	-- Damage multiplier for a hit on the back of the upper torso from behind, read by ShotResolver.
	-- A weapon that declares it (the Knife) trades the headshot bonus for this one; unset everywhere else.
	BACKSTAB_MULTIPLIER_ATTRIBUTE = "backstabMultiplier",

	-- Explosive rounds (the RPG). Setting explosionRadius makes each ray an explosion where it lands,
	-- INSTEAD of a direct hit: everyone damageable within the radius takes `damage` at the centre falling
	-- linearly to explosionEdgeDamage x damage at the rim, survivors are shoved by explosionKnockback
	-- (studs/s), and the killed are flung at explosionFlingSpeed. Unset on every other weapon.
	EXPLOSION_RADIUS_ATTRIBUTE = "explosionRadius",
	EXPLOSION_EDGE_DAMAGE_ATTRIBUTE = "explosionEdgeDamage",
	EXPLOSION_KNOCKBACK_ATTRIBUTE = "explosionKnockback",
	EXPLOSION_FLING_SPEED_ATTRIBUTE = "explosionFlingSpeed",
	-- Name of a model in Blaster.Objects drawn flying to the impact instead of a laser tracer.
	PROJECTILE_ATTRIBUTE = "projectile",
	-- Studs/s for a projectile weapon's round. One value for BOTH the client's flying model and the
	-- server's explosion delay, so the blast lands the moment the rocket arrives.
	PROJECTILE_SPEED = 250,
	-- The explosive round's flash (ShotResolver.explode): Blaster.Objects.RPGBlast's emitter is switched on
	-- at RPG_BLAST_RATE particles/s for RPG_BLAST_EMIT_SECONDS, and the blast is removed after RPG_BLAST_LIFETIME s.
	RPG_BLAST_RATE = 60,
	RPG_BLAST_EMIT_SECONDS = 0.25,
	RPG_BLAST_LIFETIME = 2,
	-- On a weapon's mesh part: hidden while the weapon is empty (the RPG's loaded rocket).
	HIDE_WHEN_EMPTY_ATTRIBUTE = "HideWhenEmpty",
	-- true = shell-by-shell, interruptible reload. NOTE: this also changes what reloadTime means for
	-- that weapon, from "seconds for the whole magazine" to "seconds per shell".
	ISSHOTGUN_ATTRIBUTE = "isShotgun",

	KEYBOARD_RELOAD_KEY_CODE = Enum.KeyCode.R,
	GAMEPAD_RELOAD_KEY_CODE = Enum.KeyCode.ButtonX,
	KEYBOARD_TOGGLE_VIEW_KEY_CODE = Enum.KeyCode.V,
	GAMEPAD_TOGGLE_VIEW_KEY_CODE = Enum.KeyCode.DPadUp,
	-- Third person over the shoulder (2026-11-20, Blaster.Scripts.ShoulderCamera, ported from OBT's GunEngine.Camera):
	-- Z / R3 swap the shoulder; the camera sits SHOULDER_ZOOM studs back at SHOULDER_OFFSET (side, up) from the
	-- character, SHOULDER_AIM_OFFSET while aiming, SHOULDER_WALL_GAP off a wall; the upper body leans up to
	-- SHOULDER_MAX_PITCH_DEGREES with the aim, reported at most every AIM_PITCH_SEND_INTERVAL s and taken by the
	-- server at most every AIM_PITCH_MIN_INTERVAL s (ServerScriptService.Blaster.Scripts.AimPitch).
	KEYBOARD_SWAP_SHOULDER_KEY_CODE = Enum.KeyCode.Z,
	GAMEPAD_SWAP_SHOULDER_KEY_CODE = Enum.KeyCode.ButtonR3,
	SHOULDER_ZOOM = 9,
	SHOULDER_OFFSET = Vector3.new(1.75, 1.4, 0),
	SHOULDER_AIM_OFFSET = Vector3.new(1.1, 1.3, 0),
	SHOULDER_WALL_GAP = 0.5,
	SHOULDER_MAX_PITCH_DEGREES = 70,
	AIM_PITCH_SEND_INTERVAL = 0.1,
	AIM_PITCH_MIN_INTERVAL = 0.08,

	-- Pixel size under which a screen is considered 'small'. This is the same threshold used by the default touch UI.
	UI_SMALL_SCREEN_THRESHOLD = 500,
	-- Amount to scale the UI when on a small screen
	UI_SMALL_SCREEN_SCALE = 0.6,

	HITMARKER_SOUND_DELAY = 0.1,
	-- Radius of the third-person crosshair ray (BlasterController, thirdPersonAim): thin enough to land on what
	-- the crosshair covers, through the same filters as a shot (castRays).
	CROSSHAIR_RAY_RADIUS = 0.05,
	-- With nothing under the crosshair within range, thirdPersonAim aims at a point this far along the camera's
	-- look: only the direction counts.
	CROSSHAIR_FAR_DISTANCE = 1000,

	-- Server rate of fire (Blaster.validateFireInterval). A shot is refused when its claimed timestamp comes less
	-- than INTERVAL_TOLERANCE x 60 / rateOfFire after the last accepted one, or when it reaches the server more
	-- than ARRIVAL_SLACK seconds ahead of the pace accepted shots set on the server clock. The slack is sized for
	-- phones: a stall of about 0.25 s costs no honest shot. Idle banks no more than it, so after idling at most
	-- 1 + floor(ARRIVAL_SLACK / (INTERVAL_TOLERANCE x interval)) shots arrive at once (3 at 600 rpm, 6 at 1200).
	INTERVAL_TOLERANCE = 0.9,
	ARRIVAL_SLACK = 0.25,

	-- Combat feel (2026-12-02, the developer's Gemini brief; picks in the vault prompt "2026-12-02 Puzzle Death Slot
	-- Reels Fixed Overheads Combat Feedback"). Every tuning number of that pass lives here.
	-- The shoulder view's own field of view (the default is 70); the aim zoom eases from it to 50.
	SHOULDER_FOV = 72,
	-- Your own head accessories (hats, antlers) turn this see-through on your screen while aiming, or looking up past
	-- SEE_THROUGH_PITCH_FROM degrees (fully by SEE_THROUGH_PITCH_TO). Never removed; others always see them.
	SEE_THROUGH = 0.7,
	SEE_THROUGH_PITCH_FROM = 25,
	SEE_THROUGH_PITCH_TO = 40,
	-- Spread by stance (Blaster.Utility.stanceSpread, on the client and in ShotResolver): multipliers on `spread`.
	SPREAD_AIM = 0.6,
	SPREAD_CROUCH = 0.72,
	SPREAD_MOVE = 1.5, -- at SPREAD_MOVE_SPEED studs/s and faster, eased in from standing still
	SPREAD_MOVE_SPEED = 20,
	SPREAD_SPRINT = 1.8,
	SPREAD_AIR = 2.2,
	SPREAD_MIN = 0.35,
	-- The crosshair opens with the spread (its 50 px box times the multiplier), eased at this rate.
	RETICLE_BLOOM_SPEED = 12,
	-- Tracers: a thin streak TRACER_LENGTH studs long flying at LASER_BEAM_VISUAL_SPEED (was a beam 1 and 3 studs wide
	-- crawling from the muzzle at 200 studs/s).
	TRACER_LENGTH = 10,
	-- Gunshots: each one pitched within +-SHOT_PITCH_JITTER (playRandomSoundFromSource), so full auto never loops.
	SHOT_PITCH_JITTER = 0.06,
	-- Bullet holes on anchored world geometry (impactEffect): BULLET_HOLE_SIZE studs, at most BULLET_HOLE_MAX at once,
	-- each fading out over the last second of BULLET_HOLE_LIFETIME.
	BULLET_HOLE_IMAGE = "rbxassetid://126796234963380",
	BULLET_HOLE_SIZE = 0.45,
	BULLET_HOLE_LIFETIME = 8,
	BULLET_HOLE_MAX = 40,

	-- View model
	VIEW_MODEL_BIND_NAME = "BlasterViewModel",
	VIEW_MODEL_OFFSET = CFrame.new(0.9, -1.3, -1.3),
	VIEW_MODEL_BOBBING_SPEED = 0.4,
	VIEW_MODEL_BOBBING_AMOUNT = 0.05,
	VIEW_MODEL_BOBBING_TRANSITION_SPEED = 10,
	VIEW_MODEL_RELOAD_FADE_TIME = 0.1,
	-- Recoil
	RECOIL_BIND_NAME = "Recoiler",
	RECOIL_STOP_SPEED = 10,
	RECOIL_ZOOM_RETURN_SPEED = 20,
	-- VFX
	LASER_BEAM_VISUAL_SPEED = 900,
}

return Constants

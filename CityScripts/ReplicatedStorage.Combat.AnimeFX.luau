--!strict
-- Anime VFX (2026-12-08; developer: "For special character's particles, I don't like the roblox particles. Connect to
-- Blender, find references ... of explosion, particles, anime VFX ... use and adjust to your judgement in blender then
-- export it to roblox"). v2 (2026-12-21; developer: "I was thinking more of like anime VFX for our game so every
-- interaction feels chaotic and immersive. Create each individually vfx for each interaction"): the sheets are built in
-- Unreal 5.9 and filmed on black and on white (CrimeLifeRoblox/tools/vfx/niagara, the video DKJsMwCeQRM's pipeline):
-- three flat tones lit from one side, full light on the first frame then a cut, holes that eat in, an ink layer.
-- Plan: vault 90 Reference/Anime VFX Plan.
--
-- Two ways an effect reaches the screen:
--   Server: AnimeFX.at(position, recipe, colour?, size?, seconds?) drops a tagged marker; every client plays it
--           (StarterPlayerScripts.AnimeFXRunner). An aura (AnimeFX.aura) is an emitter the server makes.
--   Client: AnimeFX.burst(recipe, cframe, colour?, size?, opts?) plays it on this screen only (your muzzle, a hit you
--           see, a landing); AnimeFX.attach(recipe, parent, ...) plays on a part or attachment that moves (a muzzle).
-- A recipe is a list of layers. A layer is one ParticleEmitter (or a ring, a streak, a decal, a light), sized in
-- multiples of the effect's size (studs). Sheets named in AnimeFX.SHEETS; a sheet list ({"A","B","C"}) plays in a row.
-- Phones (the 2026-12-17 tier, PreferredInput Touch): counts x PHONE_COUNT, layers marked `rich` dropped.
local CollectionService = game:GetService("CollectionService")
local MeshFX = require(script.Parent:WaitForChild("MeshFX"))
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local AnimeFX = {}

AnimeFX.TAG = "AnimeFX"
AnimeFX.PHONE_COUNT = 0.5
AnimeFX.MAX_ALIVE = 40 -- client bursts alive at once; past it a burst plays only its first two layers
AnimeFX.FAR = 300 -- studs: a client burst farther from the camera than this is skipped

-- the uploaded sheets. The 2026-12-08 Blender set stays (fallback and the coin); the Unreal set was added 2026-12-21.
AnimeFX.SHEETS = {
	Explosion = "rbxassetid://115996111330046",
	Puff = "rbxassetid://124196932500389",
	Impact = "rbxassetid://74392210539059",
	Sparkle = "rbxassetid://133198506853370",
	Slash = "rbxassetid://92306815826282",
	Flame = "rbxassetid://135205324484782",
	Ring = "rbxassetid://88058171984902",
	-- a still image, not a sheet: the game's own coin, the one every robbed object bursts (CashBurstEmitter; layer still)
	Coin = "rbxassetid://134682502484497",
	-- the Unreal set (2026-12-21; tools/vfx/niagara, ids in sheets/roblox_ids.json): U<effect>, stills U<name>
	UAura = "rbxassetid://94149950560723",
	UBurst = "rbxassetid://82702249802663",
	UCoil = "rbxassetid://88950441729712",
	UColumn = "rbxassetid://140400050594359",
	UCross = "rbxassetid://137413291156714",
	UDust = "rbxassetid://99750197319003",
	UExplosion_1 = "rbxassetid://105220589334006",
	UExplosion_2 = "rbxassetid://76072852691604",
	UExplosion_3 = "rbxassetid://80352304783405",
	UFire = "rbxassetid://95066698154836",
	UFireTall = "rbxassetid://72267975143329",
	UGoreBurst = "rbxassetid://130872613513906",
	UGoreSpray = "rbxassetid://75615874585909",
	USmokeColumn = "rbxassetid://123468388217132",
	USprintWake = "rbxassetid://80199750886067",
	URollSwirl = "rbxassetid://119318175747859",
	UFocusLines = "rbxassetid://106444498606683", -- (2026-12-21 evening) manga focus lines, tintable, loops
	UGeyser = "rbxassetid://122224327995803", -- (2026-12-21 evening) a toon water column, baked colours, loops
	UGas = "rbxassetid://118586622214589",
	UHex = "rbxassetid://119053656143460",
	UHitBlood = "rbxassetid://99853013722312",
	UHitHead = "rbxassetid://94043838325606",
	UHitStar = "rbxassetid://95903737687995",
	ULightning = "rbxassetid://81778500317555",
	UMuzzle = "rbxassetid://70632515682431",
	UMuzzleRifle = "rbxassetid://100532421548744",
	UMuzzleShotgun = "rbxassetid://134734530164274",
	UPetals = "rbxassetid://133136017118339",
	UPow = "rbxassetid://115307836299399",
	URing = "rbxassetid://113761892443888",
	USlash = "rbxassetid://77099087677491",
	USmoke = "rbxassetid://124876481083251",
	USparkle = "rbxassetid://129247858926789",
	UCard = "rbxassetid://135092727482286",
	UCrack = "rbxassetid://129838073723076",
	UDebris = "rbxassetid://104276488019398",
	UGlyph = "rbxassetid://139367717044215",
	UInkX = "rbxassetid://71831868189753",
	UScorch = "rbxassetid://104056742311178",
	UShard = "rbxassetid://72506640332037",
	UShell = "rbxassetid://101559547115729",
	USpeck = "rbxassetid://105402158011133",
	USquare = "rbxassetid://133717485824639",
	UStreak = "rbxassetid://104498079425939",
	UTracer = "rbxassetid://127426748990536",
	UWind = "rbxassetid://81130780461567",
	UWindTrail = "rbxassetid://137178005087818", -- (2026-12-21 late) the sprint and roll wind-line Trail (wind_trail.py)
	-- (2026-12-21 night, the roll in three HD effects; tools/vfx/niagara/roll_trails.py, 256 x 1024 Trail textures)
	UStrandTrail = "rbxassetid://114889909046344", -- the hand and foot ribbons: five strands fanning apart
	UWindSweep = "rbxassetid://135288179468902", -- the swept wind arc: fine streaks, a bright outer rim
} :: { [string]: string }

-- (2026-12-21 late; developer: "VFX are not HD which I susoect taht you enlarge it ... fix this for all vfx ... especially
-- the large VFX"; picker "Big ones HD + 3D, small crisp") Roblox shows a texture at 1024 px at most (measured: a 4096
-- upload comes back 1024), so a 4x4 sheet's frame is 256 px however big it is drawn. A layer drawn HD_MIN studs or wider
-- plays these 512 px 2x2 sheets instead (every other frame, twice the sheets; a loop: 4 frames, one sheet), once every
-- one it needs is uploaded; until then it plays its 4x4 sheet. tools/vfx/niagara: pack.py --hd <effect>.
AnimeFX.HD_MIN = 12
AnimeFX.HD_SHEETS = { -- (uploaded 2026-12-21 late, each checked 1024 x 1024)
	UExplosionHD_1 = "rbxassetid://88522135024161",
	UExplosionHD_2 = "rbxassetid://118942669626538",
	UExplosionHD_3 = "rbxassetid://90436413556754",
	UExplosionHD_4 = "rbxassetid://80952195811345",
	UExplosionHD_5 = "rbxassetid://89694251808915",
	UExplosionHD_6 = "rbxassetid://86846021993399",
	USmokeColumnHD_1 = "rbxassetid://102705210057941",
	USmokeColumnHD_2 = "rbxassetid://107358854816232",
	UBurstHD_1 = "rbxassetid://104072161423178",
	UBurstHD_2 = "rbxassetid://137556634273532",
	UColumnHD_1 = "rbxassetid://82620863901284",
	UColumnHD_2 = "rbxassetid://81312862060596",
	URingHD_1 = "rbxassetid://124717318257960",
	URingHD_2 = "rbxassetid://134782002823487",
	UPowHD_1 = "rbxassetid://75744164249030",
	UPowHD_2 = "rbxassetid://104759927492967",
	USmokeHD_1 = "rbxassetid://97565204121909",
	USmokeHD_2 = "rbxassetid://76752380519345",
	UFireTallHD = "rbxassetid://109809488708609",
	UAuraHD = "rbxassetid://86033154871636",
	UFireHD = "rbxassetid://102174727502425",
	UGasHD = "rbxassetid://109199766032281",
	UFocusLinesHD = "rbxassetid://134981959912887",
} :: { [string]: string }
AnimeFX.HD = {
	UExplosion_1 = { "UExplosionHD_1", "UExplosionHD_2" },
	UExplosion_2 = { "UExplosionHD_3", "UExplosionHD_4" },
	UExplosion_3 = { "UExplosionHD_5", "UExplosionHD_6" },
	USmokeColumn = { "USmokeColumnHD_1", "USmokeColumnHD_2" },
	UBurst = { "UBurstHD_1", "UBurstHD_2" },
	UColumn = { "UColumnHD_1", "UColumnHD_2" },
	URing = { "URingHD_1", "URingHD_2" },
	UPow = { "UPowHD_1", "UPowHD_2" },
	USmoke = { "USmokeHD_1", "USmokeHD_2" },
	UFireTall = { "UFireTallHD" },
	UAura = { "UAuraHD" },
	UFire = { "UFireHD" },
	UGas = { "UGasHD" },
	UFocusLines = { "UFocusLinesHD" },
} :: { [string]: { string } }

export type Layer = {
	sheet: string | { string }, -- an AnimeFX.SHEETS name, or several played in a row (the 48-frame explosion)
	count: number, -- particles at once (a lasting cloud keeps about this many alive)
	size: number, -- times the effect's size
	life: number, -- s: the 16 frames play once over it
	speed: number?, -- studs/s out (times the effect's size / 6 when `scaled`)
	spread: number?, -- degrees round the emit direction
	rise: number?, -- studs/s² upward pull
	light: number?, -- LightEmission
	colour: Color3?, -- its own colour (else the effect's, else white)
	z: number?, -- ZOffset (drawn in front)
	still: boolean?, -- one image, not a 4x4 flipbook (fades out over its last fifth)
	delay: number?, -- s after the start
	grow: number?, -- its size at the end of its life, times the start
	drag: number?, -- Drag: the half-life of its speed, s
	spin: number?, -- RotSpeed between -spin and spin, degrees/s
	-- (v2, 2026-12-21)
	bright: number?, -- Brightness (default 1; hot cores 2 to 6 against the place's Bloom Threshold 1.15)
	ink: boolean?, -- add a black twin of this layer just behind it (the video's Ink layer)
	flat: boolean?, -- lies flat across the emit direction (VelocityPerpendicular): rings, ground waves
	streak: boolean?, -- stretched along its motion (VelocityParallel, Rotation -90): sparks, tongues
	rot: number?, -- fixed Rotation (degrees); default random
	dir: Enum.NormalId?, -- emit direction (default Top); a burst's CFrame turns it
	box: number?, -- emit from a disc this many times the size wide (spawn spread)
	rich: boolean?, -- dropped on phones
	lock: boolean?, -- LockedToPart (follows a moving parent: a muzzle, an aura)
	fade: boolean?, -- fade out over the last fifth even when a flipbook (smoke that should not cut)
	lightPart: { range: number, brightness: number, colour: Color3? }?, -- a PointLight flash, faded over `life`
	decal: string?, -- a ground decal (an AnimeFX.SHEETS still) laid under the effect for `life` s
	clear: number?, -- skipped nearer the camera than this many studs (smoke over your own first-person sights) ...
	cut: number?, -- ... or, with this, only its first frames (of 16) play there, over the same life
	unless: string?, -- play only while this sheet is NOT uploaded (the 2026-12-08 fallback under a v2 layer)
	-- (v3, 2026-12-21 later; developer: "I want a combination with the creator store packs"; picker "Store layers under
	-- ours"): a Creator Store group in ReplicatedStorage.VFX.Store (script-free emitter copies, AnimeFX_Test checks).
	-- Its emitters are cloned as they were authored, scaled by `size` (1 = as authored) and drawn under ours (z)
	store: string?,
	lift: number?, -- drawn this many times the effect's size above the point (a big blast sits on the ground, not in it)
	-- (2026-12-21 late) a 3D look from Combat.MeshFX (a MeshFX.STYLES name) at `size` x the effect's size; `life` is for
	-- the marker's lifetime only (the style times itself)
	mesh: string?,
}

local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(10, 9, 14)

local function C(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Looping sounds (2026-12-21 evening; developer: "Add Sounds to fire raging"): Creator Store audio, fetch Success in Play.
AnimeFX.SOUND = {
	FireBig = "rbxassetid://2787093357", -- "forest fire" (43.6 s): a car, a pump
	FireSmall = "rbxassetid://122433901600398", -- "Bash fire loop" (6.7 s): a molotov
	Water = "rbxassetid://9120552550", -- "Waterfall Steady Stream" (27 s): a hydrant geyser
}
-- Server or client: a looping sound on `parent` for `seconds` (nil: until stopped), faded in and out, heard 120 studs.
-- Returns the Sound (Stop it with AnimeFX.stopLoop).
function AnimeFX.loop(parent: Instance, name: string, volume: number, seconds: number?): Sound?
	local id = AnimeFX.SOUND[name]
	if not id then
		return nil
	end
	local snd = Instance.new("Sound")
	snd.Name = "AnimeFXLoop" .. name
	snd.SoundId = id
	snd.Looped = true
	snd.Volume = 0
	snd.RollOffMode = Enum.RollOffMode.InverseTapered
	snd.RollOffMinDistance, snd.RollOffMaxDistance = 12, 120
	local group = game:GetService("SoundService"):FindFirstChild("Main")
	group = group and group:FindFirstChild("Ambience")
	if group and group:IsA("SoundGroup") then
		snd.SoundGroup = group
	end
	snd.Parent = parent
	snd:Play()
	TweenService:Create(snd, TweenInfo.new(0.6), { Volume = volume }):Play()
	if seconds then
		task.delay(seconds, function()
			AnimeFX.stopLoop(snd)
		end)
	end
	return snd
end
function AnimeFX.stopLoop(snd: Sound?)
	if snd and snd.Parent then
		TweenService:Create(snd, TweenInfo.new(0.8), { Volume = 0 }):Play()
		Debris:AddItem(snd, 0.9)
	end
end

-- Every particle fades in and out (developer, 2026-12-21: "ensure all VFX and particles fade in and out. Keep it
-- optimised"). It replaces the video's "full light, then cut": a particle rises from clear over its first FADE_IN of
-- life and goes clear over the part after FADE_OUT, multiplied over the emitter's own transparency. Done once per emitter
-- (attribute SoftEdges); no per-frame cost. AnimeFX's own emitters get it at creation, the place's placed emitters were
-- swept in Edit, and AnimeFX.start softens any other emitter a script builds as it enters the workspace.
AnimeFX.FADE_IN = 0.08
AnimeFX.FADE_OUT = 0.75
-- (2026-12-22 evening; developer: "When i say teh explosion vfx, I also meant the 2d particles and smoke that you made,
-- fade that out as well") two reasons they never seemed to fade: a car's or a rocket's marker went after 3 or 2 s with
-- 6 s of smoke still on it (AnimeFX.play), and the smoke sheets break into hard crumbs long before the last quarter of
-- their life. Now a particle that lives LONG s or more fades over its second half, and a sheet that breaks up (WHOLE:
-- the share of its frames its art is still one cloud, and the share it is gone by, measured frame by frame) has gone
-- clear by the time it would; it plays gone / whole slower, so it is on screen as long as before.
AnimeFX.LONG, AnimeFX.FADE_OUT_LONG = 1, 0.45
AnimeFX.WHOLE = {
	USmoke = { 0.62, 0.81 }, USmokeColumn = { 0.8, 0.94 }, UExplosion = { 0.85, 0.98 }, UDust = { 0.66, 0.82 },
} :: { [string]: { number } }
local function wholeOf(sheetName: string): { number }?
	return AnimeFX.WHOLE[(string.gsub(string.gsub(sheetName, "HD", ""), "_%d+$", ""))] -- (UExplosionHD_3 -> UExplosion)
end
local function sampleSeq(seq: NumberSequence, t: number): number
	local kps = seq.Keypoints
	for i = 1, #kps - 1 do
		local a, b = kps[i], kps[i + 1]
		if t <= b.Time then
			local span = b.Time - a.Time
			return if span > 0 then a.Value + (b.Value - a.Value) * (t - a.Time) / span else b.Value
		end
	end
	return kps[#kps].Value
end
-- `from`: where the fade starts (default FADE_OUT); `clearAt`: where it is clear (default the end of its life)
function AnimeFX.soften(seq: NumberSequence, from: number?, clearAt: number?): NumberSequence
	local fin, fout, gone = AnimeFX.FADE_IN, from or AnimeFX.FADE_OUT, clearAt or 1
	local times = { 0, fin, fout, gone, 1 }
	local kps = seq.Keypoints
	local step = math.max(1, math.ceil(#kps / 13)) -- (a NumberSequence holds 20 keypoints at most)
	for i = 1, #kps, step do
		local t = kps[i].Time
		if t > 0 and t < 1 then
			table.insert(times, t)
		end
	end
	table.sort(times)
	local out, last = {}, -1
	for _, t in times do
		if t - last > 1e-3 then
			local env = if t < fin then t / fin elseif t >= gone then 0 elseif t > fout then (gone - t) / (gone - fout) else 1
			table.insert(out, NumberSequenceKeypoint.new(t, 1 - (1 - math.clamp(sampleSeq(seq, t), 0, 1)) * env))
			last = t
		end
	end
	return NumberSequence.new(out)
end
-- `long`: a long fade whatever its life (a layer's `fade`)
local wholeByTexture: { [string]: { number } }? = nil
function AnimeFX.softenEmitter(e: ParticleEmitter, long: boolean?)
	if e:GetAttribute("SoftEdges") then
		return
	end
	if not wholeByTexture then
		wholeByTexture = {}
		for name in AnimeFX.WHOLE do
			(wholeByTexture :: any)[AnimeFX.SHEETS[name] or name] = AnimeFX.WHOLE[name]
		end
	end
	local whole = if e.FlipbookMode == Enum.ParticleFlipbookMode.OneShot then (wholeByTexture :: any)[e.Texture] else nil
	local gone = if whole then whole[1] else 1
	local from = if long or e.Lifetime.Max >= AnimeFX.LONG then AnimeFX.FADE_OUT_LONG else AnimeFX.FADE_OUT
	e.Transparency = AnimeFX.soften(e.Transparency, from * gone, gone)
	e:SetAttribute("SoftEdges", true)
end

-- The recipes. Sizes are multiples of the effect's size (studs); a 1.0 layer at size 6 draws 6 studs wide.
AnimeFX.RECIPES = {} :: { [string]: { Layer } }
local R = AnimeFX.RECIPES

---------------------------------------------------------------------------------------------- 2026-12-08 recipes, kept (sizes doubled 2026-12-21 so they draw as before under v2's half-width Size rule)
-- a grenade, the RPG, a car going up (v2: the Unreal 48-frame explosion when it is uploaded, else these)
R.Blast = {
	{ sheet = "Impact", count = 1, size = 2.8, life = 0.3, light = 1, colour = C(255, 236, 190), z = 2, unless = "UExplosion_1" },
	{ sheet = "Explosion", count = 1, size = 2, life = 0.9, colour = WHITE, z = 1, unless = "UExplosion_1" },
	{ sheet = "Flame", count = 3, size = 1, life = 0.8, speed = 10, spread = 100, colour = C(255, 120, 40), unless = "UExplosion_1" },
	{ sheet = "Puff", count = 5, size = 0.9, life = 1.3, speed = 12, spread = 180, colour = C(85, 80, 78), unless = "UExplosion_1" },
}
-- (v2: each 2026-12-08 recipe now leads with the Unreal layers; its old layers play only while those are not uploaded,
-- so every caller -- crew abilities, signatures, throwables -- gets the anime look without a change at the call)
R.Hit = { -- a shove, an uppercut, a Dead Eye shot, Kiryu's throw
	{ sheet = "UPow", count = 1, size = 1.4, life = 0.26, bright = 1.6, z = 2 },
	{ sheet = "UStreak", still = true, count = 6, size = 0.2, life = 0.2, speed = 30, spread = 180, streak = true,
		bright = 3, z = 2.1, rich = true },
	{ sheet = "Impact", count = 1, size = 2, life = 0.3, light = 1, z = 2, unless = "UPow" },
}
R.Flash = { -- a flask or canister bursting, a power coming on
	{ sheet = "UBurst", count = 1, size = 1.6, life = 0.5, bright = 1.6, z = 2 },
	{ sheet = "UGas", count = 3, size = 1, life = 1.2, speed = 5, spread = 180, fade = true, delay = 0.15 },
	{ sheet = "Impact", count = 1, size = 2, life = 0.35, light = 1, z = 2, unless = "UBurst" },
	{ sheet = "Puff", count = 4, size = 1, life = 1.2, speed = 6, spread = 180, unless = "UBurst" },
}
R.Smoke = { -- smoke or gas (lasting with FXSeconds): CJ, Michael, Joker's laughing gas
	{ sheet = "UGas", count = 6, size = 1.8, life = 2, speed = 4, spread = 180, rise = 0.6, fade = true },
	{ sheet = "Puff", count = 6, size = 2, life = 1.6, speed = 4, spread = 180, rise = 1, unless = "UGas" },
}
R.Slash = { -- a dash strike (Tommy, Majima, Viper)
	{ sheet = "UWind", still = true, count = 2, size = 1.6, life = 0.25, z = 1.8 },
	{ store = "SlashBase", count = 0.8, size = 0.9, life = 0.5, z = 1, rich = true, delay = 0.05 },
	{ sheet = "USlash", count = 1, size = 1.8, life = 0.22, bright = 2, z = 2, delay = 0.04 },
	{ sheet = "UPow", count = 1, size = 1.1, life = 0.22, bright = 1.5, z = 2.1, delay = 0.07 },
	{ sheet = "Slash", count = 1, size = 2, life = 0.3, light = 1, z = 2, unless = "USlash" },
}
R.Sparkles = { -- a vanish, an offer, a recruit, a heal on one
	{ sheet = "URing", count = 1, size = 1.8, life = 0.45, light = 1, bright = 1.6 },
	{ sheet = "USparkle", count = 3, size = 0.8, life = 0.7, light = 1, speed = 6, spread = 180, z = 1 },
	{ sheet = "USquare", still = true, count = 12, size = 0.06, life = 0.7, speed = 7, spread = 180, rise = 3, light = 0.6,
		z = 1.1, rich = true },
	{ sheet = "Ring", count = 1, size = 2, life = 0.45, light = 1, unless = "URing" },
	{ sheet = "Sparkle", count = 6, size = 0.7, life = 0.7, speed = 6, spread = 180, light = 1, z = 1, unless = "URing" },
}
R.Heal = { -- a healer's pulse on a hurt crew member
	{ sheet = "UCross", count = 1, size = 1.2, life = 0.8, light = 0.6, bright = 1.5, z = 1 },
	{ store = "HealRing", count = 1, size = 0.5, life = 1, z = 0.5, rich = true },
	{ sheet = "URing", count = 1, size = 1.8, life = 0.6, flat = true, light = 0.8, bright = 1.4 },
	{ sheet = "USparkle", count = 3, size = 0.5, life = 0.9, light = 1, speed = 3, spread = 50, rise = 2, z = 1.1 },
	{ sheet = "Ring", count = 1, size = 2, life = 0.6, light = 1, unless = "UCross" },
	{ sheet = "Sparkle", count = 4, size = 0.6, life = 0.9, speed = 3, spread = 50, rise = 2, light = 1, z = 1, unless = "UCross" },
}
R.Slam = { -- Trevor's ground slam
	{ sheet = "UPow", count = 1, size = 1.2, life = 0.28, bright = 1.8, z = 2 },
	{ sheet = "URing", count = 1, size = 1.8, life = 0.4, flat = true, bright = 1.6, z = 0.5 },
	{ sheet = "UDebris", still = true, count = 7, size = 0.08, life = 0.8, speed = 30, spread = 45, rise = -60, spin = 500,
		colour = C(120, 110, 100) },
	{ sheet = "UCrack", still = true, count = 0, size = 0.9, life = 3, decal = "UCrack" },
	{ sheet = "Ring", count = 1, size = 2, life = 0.45, light = 1, unless = "UPow" },
	{ sheet = "Impact", count = 1, size = 1.4, life = 0.3, light = 1, z = 2, unless = "UPow" },
	{ sheet = "Puff", count = 6, size = 0.7, life = 1, speed = 12, spread = 80, colour = C(150, 130, 105), unless = "UPow" },
}
R.Bloom = { -- Poison Ivy's bloom
	{ sheet = "UPetals", count = 1, size = 1.2, life = 0.9, bright = 1.4, flat = true, z = 0.5 },
	{ sheet = "UPetals", count = 1, size = 0.8, life = 0.8, bright = 1.4, z = 1, delay = 0.1 },
	{ sheet = "UCross", count = 2, size = 0.3, life = 0.9, light = 0.6, speed = 6, spread = 70, z = 1.1 },
	{ sheet = "Ring", count = 1, size = 2, life = 0.7, light = 1, unless = "UPetals" },
	{ sheet = "Sparkle", count = 10, size = 0.24, life = 0.9, speed = 9, spread = 180, light = 1, z = 1, unless = "UPetals" },
	{ sheet = "Puff", count = 4, size = 0.5, life = 1.1, speed = 5, spread = 180, unless = "UPetals" },
}
R.Bank = {
	{ sheet = "UBurst", count = 1, size = 2.4, life = 0.35, bright = 1.8, colour = C(255, 215, 90), z = 3.2 },
	{ sheet = "UColumn", count = 1, size = 2.4, life = 0.9, light = 0.5, bright = 1.8, colour = C(255, 215, 90), z = 0.5 },
	{ sheet = "Impact", count = 1, size = 2.6, life = 0.3, light = 1, colour = C(255, 238, 170), z = 3, unless = "UBurst" },
	{ sheet = "Ring", count = 1, size = 2.8, life = 0.55, light = 1, colour = C(255, 200, 60), z = 2, delay = 0.04 },
	{ sheet = "Coin", still = true, count = 18, size = 0.3, life = 1.25, speed = 30, spread = 38, rise = -45, drag = 0.8,
		spin = 360, z = 1, delay = 0.06 },
	{ sheet = "Sparkle", count = 12, size = 0.6, life = 0.9, speed = 9, spread = 180, rise = 2, light = 1,
		colour = C(255, 226, 120), z = 2, delay = 0.15 },
}
R.Card = { -- Lupin's calling card: a smoke bomb, spinning cards, a glint
	{ sheet = "UGas", count = 5, size = 1, life = 1.4, speed = 5, spread = 180, fade = true },
	{ sheet = "UCard", still = true, count = 8, size = 0.12, life = 0.9, speed = 18, spread = 180, spin = 720, drag = 0.4, z = 1 },
	{ sheet = "USparkle", count = 2, size = 0.6, life = 0.5, light = 1, z = 1.2 },
	{ sheet = "Puff", count = 6, size = 1.2, life = 1.4, speed = 5, spread = 180, unless = "UGas" },
	{ sheet = "Sparkle", count = 5, size = 0.5, life = 0.7, speed = 6, spread = 180, light = 1, z = 1, unless = "UGas" },
}

---------------------------------------------------------------------------------------------- v2 recipes (Unreal sheets)
-- Names follow the plan's rows. Layers whose sheet is not uploaded are skipped, so a recipe never errors.
local FIRE = C(255, 150, 60)
local PURPLE = C(190, 80, 230)
local GOLDC = C(255, 205, 70)
local DUST = C(205, 185, 150)

-- G1-G3: muzzle flashes (client, on the muzzle; facing the camera, a random turn so shots never repeat)
local function muzzle(sheet: string, scale: number): { Layer }
	return {
		{ sheet = sheet, count = 1, size = 1.1 * scale, life = 0.09, bright = 2.2, z = 1, lock = true,
			clear = 7.5, cut = 4 }, -- (the sheets: a glare cut square at its edge, a star to frame 4, then rock-like smoke)
		{ sheet = "UStreak", still = true, count = 3, size = 0.18 * scale, life = 0.12, speed = 40, spread = 30, drag = 0.05,
			streak = true, bright = 3, colour = C(255, 210, 120), dir = Enum.NormalId.Front, z = 1.5, rich = true },
		{ sheet = "USmoke", count = 1, size = 0.7 * scale, life = 0.55, speed = 3, spread = 20, rise = 2,
			dir = Enum.NormalId.Front, colour = C(160, 155, 150), fade = true, delay = 0.03, clear = 7.5 },
	}
end
R.MuzzlePistol = muzzle("UMuzzle", 1)
R.MuzzleRifle = muzzle("UMuzzleRifle", 1.15)
R.MuzzleShotgun = muzzle("UMuzzleShotgun", 1.35)
-- G4: silenced: no flame, a pale ring of gas and a wisp
R.MuzzleSilenced = {
	{ sheet = "URing", count = 1, size = 0.5, life = 0.18, flat = true, dir = Enum.NormalId.Front, colour = C(220, 225, 235),
		lock = true },
	{ sheet = "USmoke", count = 1, size = 0.45, life = 0.45, speed = 2, dir = Enum.NormalId.Front, colour = C(190, 190, 195),
		fade = true, clear = 7.5 },
}
-- G6: a brass shell thrown right and down
R.Shell = {
	{ sheet = "UShell", still = true, count = 1, size = 0.12, life = 0.45, speed = 9, spread = 15, rise = -40, spin = 900,
		dir = Enum.NormalId.Right },
}
-- G7: a bullet into the world: the anime impact star with its ink, sparks, a puff of dust, chips of the surface
R.HitSurface = {
	{ sheet = "UHitStar", count = 1, size = 1, life = 0.24, bright = 2, z = 1.2 },
	{ store = "Shockwave", count = 1, size = 0.6, life = 0.45, z = 0.6, rich = true },
	{ sheet = "UStreak", still = true, count = 6, size = 0.16, life = 0.18, speed = 28, spread = 55, drag = 0.08,
		streak = true, bright = 4, colour = C(255, 220, 150), z = 1.4 },
	{ sheet = "USmoke", count = 2, size = 0.6, life = 0.6, speed = 4, spread = 40, rise = 2, colour = DUST, fade = true,
		delay = 0.03 },
	{ sheet = "UDebris", still = true, count = 3, size = 0.12, life = 0.5, speed = 14, spread = 50, rise = -40, spin = 500,
		rich = true },
}
-- G8: metal (cars, rails, signs): white-blue star, more sparks with gravity, no dust
R.HitMetal = {
	{ sheet = "UHitStar", count = 1, size = 1, life = 0.22, bright = 2.5, colour = C(215, 235, 255), z = 1.2 },
	{ sheet = "UStreak", still = true, count = 10, size = 0.16, life = 0.3, speed = 34, spread = 70, rise = -30,
		drag = 0.2, streak = true, bright = 5, colour = C(255, 230, 170), z = 1.4 },
}
-- G9: wood (splinters) and glass (shards with a glint)
R.HitWood = {
	{ sheet = "UHitStar", count = 1, size = 0.9, life = 0.22, bright = 1.5, colour = C(255, 235, 200), z = 1.2 },
	{ sheet = "UShard", still = true, count = 5, size = 0.12, life = 0.5, speed = 15, spread = 50, rise = -40, spin = 600,
		colour = C(150, 105, 60) },
	{ sheet = "USmoke", count = 1, size = 0.5, life = 0.5, speed = 3, colour = C(170, 140, 110), fade = true },
}
R.HitGlass = {
	{ sheet = "USparkle", count = 1, size = 0.8, life = 0.3, light = 1, bright = 2, colour = C(220, 240, 255), z = 1.2 },
	{ sheet = "UShard", still = true, count = 8, size = 0.1, life = 0.6, speed = 16, spread = 70, rise = -45, spin = 700,
		colour = C(200, 230, 255), light = 0.5 },
}
-- G10: a body hit (purple, the Gore rule); G11 a headshot, bigger with a ring
R.HitBody = {
	{ sheet = "UHitBlood", count = 1, size = 1, life = 0.26, z = 1.2 },
	{ sheet = "USpeck", still = true, count = 4, size = 0.07, life = 0.4, speed = 12, spread = 60, rise = -35,
		colour = PURPLE, rich = true },
}
R.HitHead = {
	{ sheet = "UHitHead", count = 1, size = 1.3, life = 0.32, z = 1.3 },
	{ sheet = "URing", count = 1, size = 1.2, life = 0.25, light = 1, bright = 2, colour = C(255, 220, 255), z = 1.4 },
	{ sheet = "USpeck", still = true, count = 7, size = 0.08, life = 0.5, speed = 16, spread = 80, rise = -35,
		colour = PURPLE },
}
-- G12: the kill mark, a brush-ink X over the body
R.KillPop = {
	{ sheet = "UInkX", still = true, count = 1, size = 1, life = 0.45, z = 3, rot = 0, grow = 1.15 },
	{ sheet = "UStreak", still = true, count = 3, size = 0.2, life = 0.2, speed = 25, spread = 180, streak = true, bright = 3,
		colour = C(255, 90, 90), z = 3.2 },
}
-- G14: RPG launch: a back-blast of flame and smoke behind the shooter
R.RocketLaunch = {
	{ sheet = "UMuzzleShotgun", count = 1, size = 1.6, life = 0.14, bright = 2, z = 1 },
	{ sheet = "USmoke", count = 4, size = 1.2, life = 1, speed = 10, spread = 35, drag = 0.25, rise = 2, colour = C(200, 195, 190),
		dir = Enum.NormalId.Back, fade = true },
}
-- G15 / T2 / V3 / W1: the 8-layer anime explosion (48 frames over three sheets), a shock ring, debris, embers, a scorch
-- (2026-12-22, picker "2x longer": the smoke, the column and the Store fire last twice as long and fade out; the fireball's
-- flipbook only a little longer, 1.9 to 2.3 s, or its frames would step; the 3D puffs: MeshFX.BLAST_TIME)
R.Explosion = { -- (2.5x on 2026-12-21 later, picker "About 2.5x"; a smoke column, Store fire and rings under ours)
	{ sheet = { "UExplosion_1", "UExplosion_2", "UExplosion_3" }, count = 1, size = 4, life = 2.3, bright = 1.6, z = 1, lift = 1.3 },
	{ sheet = "USmokeColumn", count = 1, size = 4.6, life = 5.6, delay = 0.3, z = 0.3, fade = true, lift = 1.9 },
	{ sheet = "URing", count = 1, size = 5.5, life = 0.45, flat = true, bright = 2, colour = C(255, 220, 160), z = 0.5 },
	{ store = "ExplosionBase", count = 3, size = 0.55, life = 6, z = -0.6, rich = true, lift = 0.6 },
	{ store = "GuardBreak", count = 0.6, size = 0.9, life = 0.6, z = -0.4, colour = C(255, 200, 140), rich = true },
	{ sheet = "UDebris", still = true, count = 12, size = 0.08, life = 1.4, speed = 80, spread = 70, rise = -60, drag = 0.6,
		spin = 400, colour = C(90, 80, 75), delay = 0.03 },
	{ sheet = "USpeck", still = true, count = 20, size = 0.04, life = 1.3, speed = 70, spread = 90, rise = -25, drag = 0.4,
		light = 1, bright = 4, colour = C(255, 170, 70), delay = 0.04, rich = true },
	{ sheet = "USmoke", count = 6, size = 1.6, life = 5.2, speed = 16, spread = 70, rise = 5, drag = 0.6,
		colour = C(110, 100, 95), fade = true, delay = 0.35, rich = true },
	{ sheet = "UScorch", still = true, count = 0, size = 2.6, life = 8, decal = "UScorch" },
	{ sheet = "UHitStar", count = 0, size = 1, life = 1.2, lightPart = { range = 90, brightness = 10, colour = C(255, 170, 90) } },
}
for _, layer in R.Explosion do -- (grenades, the RPG, cars, Tony's volley: every AnimeFX.at "Blast" gets the v2 explosion)
	table.insert(R.Blast, layer)
end
-- (2026-12-21 late; developer: "I am also expecting more variety of 3d explosion FX", three references; picker "Own look
-- per source") each source keeps the sheet explosion and adds its own 3D look (Combat.MeshFX): a grenade or a crew blast
-- the cartoon puff cluster, the RPG a tall dark smoke stack, a car puffs rolling out along the ground, a petrol pump the
-- biggest fireball (PumpBlow), a heist C4 the blue anime blast
table.insert(R.Blast, { mesh = "Grenade", count = 1, size = 2.2, life = 1.6 })
R.BlastRPG = table.clone(R.Explosion)
table.insert(R.BlastRPG, { mesh = "RPG", count = 1, size = 2, life = 2.3 })
R.BlastCar = table.clone(R.Explosion)
table.insert(R.BlastCar, { mesh = "Car", count = 1, size = 1.6, life = 1.8 })
local BLUE = C(120, 190, 255)
R.BlastC4 = {
	{ mesh = "C4", count = 1, size = 3, life = 1.8 },
	{ sheet = "USmokeColumn", count = 1, size = 4.2, life = 5.2, delay = 0.25, z = 0.3, fade = true, lift = 1.7,
		colour = C(120, 130, 170) },
	{ sheet = "URing", count = 1, size = 5, life = 0.45, flat = true, bright = 2, colour = BLUE, z = 0.5 },
	{ sheet = "UBurst", count = 1, size = 3, life = 0.4, bright = 2.2, colour = C(150, 210, 255), z = 1.2, lift = 0.5 },
	{ sheet = "UDebris", still = true, count = 12, size = 0.08, life = 1.4, speed = 80, spread = 70, rise = -60, drag = 0.6,
		spin = 400, colour = C(80, 80, 90), delay = 0.03 },
	{ sheet = "USpeck", still = true, count = 20, size = 0.04, life = 1.3, speed = 70, spread = 90, rise = -25, drag = 0.4,
		light = 1, bright = 4, colour = BLUE, delay = 0.04, rich = true },
	{ sheet = "UScorch", still = true, count = 0, size = 2.4, life = 8, decal = "UScorch" },
	{ sheet = "UHitStar", count = 0, size = 1, life = 0.8, lightPart = { range = 80, brightness = 10, colour = BLUE } },
}
-- T3: a molotov: a splash of fire tongues; the burn is AnimeFX.aura with the UFire loop
R.Molotov = { -- (2x on 2026-12-21 later; the burn itself is AnimeFX.aura with the tall fire loop)
	{ sheet = "UBurst", count = 1, size = 2.4, life = 0.55, bright = 1.5, colour = FIRE, z = 1, lift = 0.7 },
	{ sheet = "UFireTall", count = 4, size = 1.2, life = 0.8, speed = 10, spread = 70, z = 0.6, lift = 0.4 },
	{ store = "FireJet", count = 3, size = 1.2, life = 0.4, z = -0.4, rich = true },
	{ sheet = "UStreak", still = true, count = 12, size = 0.1, life = 0.45, speed = 40, spread = 80, rise = -30, streak = true,
		bright = 4, colour = C(255, 200, 120) },
	{ sheet = "UScorch", still = true, count = 0, size = 2, life = 8, decal = "UScorch" },
}
-- T4: a smoke screen (lasting with seconds)
R.SmokeScreen = { { sheet = "UGas", count = 7, size = 1, life = 2.2, speed = 3, spread = 180, rise = 0.5, fade = true } }
-- V1: tyre smoke puff; V2 engine smoke (dark) and fire (loop) are emitters CarHealth / VehicleFX keep
R.TyreSmoke = { { sheet = "USmoke", count = 1, size = 1, life = 1.1, speed = 2, spread = 40, rise = 1, fade = true } }
-- V4: a car crash: metal sparks, glass specks, a dust ring
R.CrashHit = {
	{ sheet = "UHitStar", count = 1, size = 1.2, life = 0.25, bright = 2.5, colour = C(230, 240, 255), z = 1 },
	{ sheet = "UStreak", still = true, count = 14, size = 0.14, life = 0.35, speed = 40, spread = 80, rise = -30,
		drag = 0.2, streak = true, bright = 5, colour = C(255, 225, 160), z = 1.2 },
	{ sheet = "UShard", still = true, count = 6, size = 0.07, life = 0.7, speed = 20, spread = 70, rise = -45, spin = 700,
		colour = C(200, 230, 255), rich = true },
}
-- W2: glass shatter
R.GlassShatter = R.HitGlass

-- M1-M3: swings (client, on the swinger); the arc is the weapon's colour if it has one
R.SwingArc = { { sheet = "USlash", count = 1, size = 1, life = 0.18, bright = 1.6, light = 0.3, z = 1, lock = true } }
R.HeavyArc = {
	{ sheet = "USlash", count = 1, size = 1.5, life = 0.24, bright = 2, light = 0.3, z = 1, lock = true },
	{ sheet = "UWind", still = true, count = 2, size = 1.2, life = 0.22, z = 0.8, grow = 1.3, lock = true },
}
R.Coil = { { sheet = "UCoil", count = 1, size = 1, life = 0.8, light = 0.6, bright = 1.5, z = 1, lock = true } }
-- M4 blade hit, M5 blunt hit, M6 heavy hit
R.SlashHit = {
	{ sheet = "USlash", count = 2, size = 1.1, life = 0.2, bright = 1.8, z = 1.3 },
	{ store = "SlashBase", count = 0.8, size = 0.8, life = 0.5, z = 0.7, rich = true },
	{ sheet = "UHitBlood", count = 1, size = 0.9, life = 0.26, z = 1.2, delay = 0.02 },
	{ sheet = "USpeck", still = true, count = 5, size = 0.07, life = 0.45, speed = 14, spread = 70, rise = -35, colour = PURPLE },
}
R.BluntHit = {
	{ sheet = "UPow", count = 1, size = 1.1, life = 0.24, bright = 1.6, z = 1.3 },
	{ store = "Punch", count = 0.6, size = 0.8, life = 0.5, z = 0.7, rich = true },
	{ sheet = "USmoke", count = 2, size = 0.5, life = 0.5, speed = 6, spread = 90, colour = DUST, fade = true, rich = true },
}
R.HeavyHit = {
	{ sheet = "UPow", count = 1, size = 1.7, life = 0.3, bright = 2, z = 1.3 },
	{ store = "HeavyPunch", count = 0.4, size = 1, life = 0.5, z = 0.7, rich = true },
	{ store = "CrushLines", count = 0.5, size = 0.7, life = 0.5, z = 0.6, rich = true },
	{ sheet = "URing", count = 1, size = 2.4, life = 0.35, flat = true, bright = 1.5, z = 0.8 },
	{ sheet = "UStreak", still = true, count = 8, size = 0.18, life = 0.22, speed = 35, spread = 180, streak = true,
		bright = 3, z = 1.4, rich = true },
	{ sheet = "UCrack", still = true, count = 0, size = 0.9, life = 3, decal = "UCrack" },
}
-- M7 block, M8 parry
R.Block = {
	{ sheet = "UHex", count = 1, size = 1, life = 0.26, light = 0.8, bright = 2, colour = C(170, 210, 255), z = 1.5 },
	{ store = "BlockBase", count = 0.6, size = 0.8, life = 1.2, z = 0.8, rich = true },
	{ sheet = "UStreak", still = true, count = 6, size = 0.12, life = 0.2, speed = 25, spread = 60, streak = true, bright = 4,
		colour = C(220, 235, 255), z = 1.6 },
}
R.Parry = {
	{ sheet = "UBurst", count = 1, size = 1.4, life = 0.3, bright = 2, colour = GOLDC, z = 1.5 },
	{ store = "ParryBurst", count = 1, size = 0.9, life = 0.45, z = 0.8, rich = true },
	{ store = "ParryBase", count = 0.6, size = 0.7, life = 1, z = 0.7, rich = true },
	{ sheet = "URing", count = 1, size = 2, life = 0.25, light = 1, bright = 2, colour = C(255, 235, 160), z = 1.6 },
	{ sheet = "USparkle", count = 1, size = 1, life = 0.4, light = 1, colour = C(255, 240, 190), z = 1.7 },
}
-- M9 stun stars, M11 sever
R.Stun = {
	{ sheet = "ULightning", count = 1, size = 1, life = 0.5, light = 1, bright = 2, colour = C(255, 240, 120), z = 1, lock = true },
	{ store = "Lightning", count = 1, size = 0.5, life = 1, colour = C(255, 235, 120), z = 0.8, rich = true },
	{ sheet = "USparkle", count = 2, size = 0.6, life = 0.7, light = 1, colour = C(255, 240, 150), speed = 2, spread = 180,
		z = 1.1 },
}
R.Sever = { -- a limb off
	{ sheet = "UHitBlood", count = 2, size = 1.2, life = 0.3, z = 1.2 },
	{ sheet = "USlash", count = 1, size = 1, life = 0.15, bright = 2.5, z = 1.4 },
	{ sheet = "USpeck", still = true, count = 10, size = 0.08, life = 0.6, speed = 18, spread = 80, rise = -40, colour = PURPLE },
}

-- Gore (developer: "give a VFX for ... gore system too"): the game's purple (Gore rule). Players with Gore off get the
-- AnimeFX.NO_GORE stand-in instead (or nothing), in AnimeFX.burst and AnimeFX.play alike.
R.GoreSpray = { -- a shot or slash wound spurting along the hit's direction (GoreClient)
	{ sheet = "UGoreSpray", count = 2, size = 1.2, life = 0.38, speed = 8, spread = 22, streak = true, drag = 0.15, z = 1 },
	{ sheet = "USpeck", still = true, count = 6, size = 0.06, life = 0.6, speed = 18, spread = 35, rise = -45,
		colour = PURPLE, rich = true },
}
R.Decap = { -- a head off (Injuries.sever "Neck")
	{ sheet = "UGoreBurst", count = 1, size = 2.2, life = 0.5, z = 1.2 },
	{ sheet = "UGoreSpray", count = 4, size = 1.6, life = 0.5, speed = 14, spread = 30, streak = true, drag = 0.2, z = 1.1 },
	{ sheet = "USlash", count = 1, size = 1.2, life = 0.15, bright = 2.5, z = 1.4 },
	{ sheet = "USpeck", still = true, count = 14, size = 0.08, life = 0.8, speed = 24, spread = 70, rise = -45, colour = PURPLE },
}
R.GoreBlast = { -- a body blown apart (an explosion's kill, a car's)
	{ sheet = "UGoreBurst", count = 2, size = 2.6, life = 0.55, z = 1.2 },
	{ sheet = "UGoreSpray", count = 5, size = 1.8, life = 0.55, speed = 18, spread = 70, streak = true, drag = 0.2, z = 1.1 },
}
R.HitNoGore = { { sheet = "UHitStar", count = 1, size = 0.9, life = 0.22, bright = 2, z = 1.2 } }
R.HitHeadNoGore = {
	{ sheet = "UHitStar", count = 1, size = 1.2, life = 0.26, bright = 2.2, z = 1.2 },
	{ sheet = "URing", count = 1, size = 1.2, life = 0.25, light = 1, bright = 2, z = 1.3 },
}
R.SlashNoGore = {
	{ sheet = "USlash", count = 2, size = 1.1, life = 0.2, bright = 1.8, z = 1.3 },
	{ sheet = "UPow", count = 1, size = 0.8, life = 0.22, bright = 1.4, z = 1.2 },
}

-- F: finishers (played at each move's blow)
R.GroundSlam = {
	{ sheet = "UPow", count = 1, size = 1.4, life = 0.28, bright = 1.8, z = 1 },
	{ store = "CrushLines", count = 0.6, size = 0.9, life = 0.5, z = 0.6, rich = true },
	{ store = "GuardBreak", count = 0.6, size = 0.6, life = 0.6, z = 0.5, rich = true },
	{ sheet = "UDebris", still = true, count = 7, size = 0.09, life = 0.8, speed = 30, spread = 45, rise = -60, spin = 500,
		colour = C(120, 110, 100) },
	{ sheet = "UCrack", still = true, count = 0, size = 1.1, life = 3, decal = "UCrack" },
}
R.Launch = {
	{ sheet = "UWind", still = true, count = 3, size = 1, life = 0.35, speed = 10, rise = 30, z = 1 },
}
R.ShockCone = {
	{ sheet = "UBurst", count = 1, size = 1.2, life = 0.3, bright = 1.6, z = 1 },
	{ sheet = "UWind", still = true, count = 3, size = 1, life = 0.3, speed = 18, spread = 15, dir = Enum.NormalId.Front, z = 1.1 },
}
R.Release = { -- the one inch punch: a tiny charge, then a ring ten times bigger
	{ sheet = "UCoil", count = 1, size = 0.4, life = 0.25, light = 1, bright = 2, z = 1 },
	{ sheet = "URing", count = 1, size = 3, life = 0.35, light = 1, bright = 2.5, z = 1.2, delay = 0.22 },
	{ sheet = "UPow", count = 1, size = 1.4, life = 0.25, bright = 2, z = 1.3, delay = 0.22 },
}
R.Busted = {
	{ sheet = "UGlyph", still = true, count = 1, size = 1, life = 0.6, z = 3, rot = 0, grow = 1.1, colour = C(120, 170, 255) },
	{ sheet = "USparkle", count = 2, size = 0.8, life = 0.5, light = 1, colour = C(255, 80, 90), z = 3.1 },
	{ sheet = "USparkle", count = 2, size = 0.8, life = 0.5, light = 1, colour = C(80, 140, 255), z = 3.1, delay = 0.15 },
}

-- C: crew abilities (tinted per character by FXColor)
R.Vanish = {
	{ sheet = "USquare", still = true, count = 22, size = 0.05, life = 0.8, speed = 6, spread = 180, rise = 3, light = 0.6,
		box = 0.6, z = 1 },
	{ sheet = "USmoke", count = 2, size = 0.8, life = 0.8, speed = 2, fade = true },
}
R.DashStrike = {
	{ sheet = "UWind", still = true, count = 2, size = 1.2, life = 0.25, z = 1 },
	{ store = "SlashBase", count = 0.8, size = 0.9, life = 0.5, z = 0.7, rich = true, delay = 0.05 },
	{ sheet = "USlash", count = 1, size = 1.2, life = 0.2, bright = 2, z = 1.2, delay = 0.05 },
	{ sheet = "UPow", count = 1, size = 0.9, life = 0.22, bright = 1.5, z = 1.3, delay = 0.08 },
}
R.ChemBlast = {
	{ sheet = "UBurst", count = 1, size = 1.4, life = 0.55, bright = 1.6, z = 1 },
	{ sheet = "UShard", still = true, count = 12, size = 0.08, life = 0.8, speed = 25, spread = 90, rise = -30, spin = 600,
		light = 0.6, z = 1.2 },
	{ sheet = "UGas", count = 3, size = 0.8, life = 1.4, speed = 4, spread = 180, fade = true, delay = 0.2, rich = true },
}
R.DeadEye = {
	{ sheet = "URing", count = 1, size = 1, life = 0.5, light = 1, bright = 2, z = 2, lock = true },
	{ sheet = "UGlyph", still = true, count = 1, size = 0.5, life = 0.5, z = 2.1, rot = 45 },
}
R.Offer = {
	{ sheet = "UPetals", count = 1, size = 1.2, life = 0.8, bright = 1.4, z = 1 },
	{ sheet = "USparkle", count = 3, size = 0.6, life = 0.7, light = 1, speed = 3, spread = 180, z = 1.1 },
}
R.CardBomb = {
	{ sheet = "UGas", count = 5, size = 0.9, life = 1.4, speed = 5, spread = 180, fade = true },
	{ sheet = "UCard", still = true, count = 8, size = 0.12, life = 0.9, speed = 18, spread = 180, spin = 720, drag = 0.4, z = 1 },
	{ sheet = "USparkle", count = 2, size = 0.6, life = 0.5, light = 1, z = 1.2 },
}
R.BloomRing = {
	{ sheet = "UPetals", count = 1, size = 1, life = 0.9, bright = 1.4, flat = true, z = 0.5 },
	{ sheet = "UCross", count = 2, size = 0.4, life = 0.9, light = 0.6, speed = 4, spread = 60, z = 1 },
}
R.HealPulse = {
	{ sheet = "UCross", count = 1, size = 0.8, life = 0.8, light = 0.6, bright = 1.4, z = 1 },
	{ store = "HealRing", count = 1, size = 0.5, life = 1, z = 0.5, rich = true },
	{ sheet = "USparkle", count = 2, size = 0.5, life = 0.8, light = 1, speed = 3, spread = 60, rise = 2, z = 1.1 },
}
R.Revive = {
	{ sheet = "UColumn", count = 1, size = 1.4, life = 0.9, light = 0.5, bright = 1.6, z = 1 },
	{ sheet = "UCross", count = 1, size = 0.7, life = 0.9, light = 0.6, z = 1.1, delay = 0.15 },
}
R.CameraJam = {
	{ sheet = "ULightning", count = 1, size = 0.8, life = 0.5, light = 1, bright = 2, colour = C(255, 80, 80), z = 1 },
	{ sheet = "USquare", still = true, count = 14, size = 0.04, life = 0.6, speed = 5, spread = 180, light = 0.8,
		colour = C(255, 90, 90), z = 1.1 },
}
R.DragonRise = { -- Kiryu's Heat starting: a blue dragon flare, lightning
	{ sheet = "UAura", count = 2, size = 2.4, life = 0.7, light = 0.4, bright = 2, z = 1 },
	{ sheet = "UBurst", count = 1, size = 1.6, life = 0.5, bright = 2, z = 1.2 },
	{ store = "Lightning", count = 1, size = 0.7, life = 1, z = 0.6, rich = true },
}
R.Taunt = { { sheet = "URing", count = 2, size = 1.6, life = 0.6, flat = true, light = 0.6, bright = 1.5, z = 0.5 } }
R.Decoy = {
	{ sheet = "URing", count = 3, size = 1.4, life = 0.7, light = 0.8, bright = 1.4, z = 1 },
}
R.Recruit = {
	{ sheet = "UColumn", count = 1, size = 1.8, life = 1, light = 0.5, bright = 1.8, z = 1 },
	{ sheet = "USparkle", count = 4, size = 0.6, life = 0.8, light = 1, speed = 5, spread = 180, rise = 3, z = 1.2 },
}
R.KO = {
	{ sheet = "UBurst", count = 1, size = 1, life = 0.4, bright = 1.6, z = 1 },
	{ sheet = "UInkX", still = true, count = 1, size = 0.8, life = 0.45, z = 1.2, rot = 0 },
}
R.Confetti = {
	{ sheet = "USquare", still = true, count = 30, size = 0.06, life = 1.6, speed = 30, spread = 35, rise = -25, drag = 0.6,
		spin = 600, light = 0.3, box = 0.4 },
	{ sheet = "UColumn", count = 1, size = 1.6, life = 0.9, light = 0.5, bright = 1.6, colour = GOLDC },
}

-- R: robbery and world
R.CashPop = {
	{ sheet = "USparkle", count = 1, size = 1, life = 0.3, light = 1, bright = 2, colour = C(255, 238, 170), z = 1.5 },
	{ sheet = "Coin", still = true, count = 8, size = 0.15, life = 0.9, speed = 18, spread = 40, rise = -40, drag = 0.8,
		spin = 360, z = 1 },
	{ sheet = "UGlyph", still = true, count = 1, size = 0.6, life = 0.5, rot = 0, colour = C(120, 255, 140), z = 2, grow = 1.2,
		rise = 6, speed = 1 },
}
R.VaultOpen = {
	{ sheet = "UColumn", count = 1, size = 1.6, life = 0.9, light = 0.6, bright = 2, colour = GOLDC, z = 1 },
	{ sheet = "USparkle", count = 3, size = 0.8, life = 0.7, light = 1, speed = 6, spread = 180, colour = C(255, 230, 150) },
}
R.AlarmPulse = { { sheet = "URing", count = 1, size = 2.2, life = 0.6, flat = true, light = 1, bright = 2, colour = C(255, 50, 60) } }
R.Solved = {
	{ sheet = "URing", count = 1, size = 1.2, life = 0.45, light = 1, bright = 2, colour = C(120, 255, 150), z = 1 },
	{ sheet = "USparkle", count = 2, size = 0.7, life = 0.5, light = 1, colour = C(160, 255, 180), z = 1.1 },
}
R.Jackpot = {
	{ sheet = "UColumn", count = 1, size = 1.8, life = 1, light = 0.5, bright = 2, colour = GOLDC },
	{ sheet = "Coin", still = true, count = 24, size = 0.15, life = 1.3, speed = 34, spread = 30, rise = -45, drag = 0.8,
		spin = 360 },
	{ sheet = "USparkle", count = 5, size = 0.6, life = 0.9, light = 1, speed = 8, spread = 180, colour = C(255, 230, 140) },
}
R.Glint = { { sheet = "USparkle", count = 2, size = 0.8, life = 0.5, light = 1, bright = 2, colour = C(255, 245, 210), z = 2 } }
R.TurfBurst = {
	{ sheet = "UColumn", count = 1, size = 1.6, life = 1, light = 0.5, bright = 1.8, z = 1 },
	{ sheet = "URing", count = 1, size = 2.4, life = 0.6, flat = true, light = 0.6, bright = 1.8, z = 0.5 },
	{ sheet = "UGlyph", still = true, count = 1, size = 0.8, life = 0.6, rot = 0, z = 2, grow = 1.15 },
}
R.PaintMist = { { sheet = "USmoke", count = 2, size = 0.6, life = 0.6, speed = 3, spread = 30, dir = Enum.NormalId.Front, fade = true } }
R.Splinters = {
	{ sheet = "USmoke", count = 2, size = 0.8, life = 0.6, speed = 4, spread = 90, colour = DUST, fade = true },
	{ sheet = "UShard", still = true, count = 6, size = 0.1, life = 0.6, speed = 18, spread = 70, rise = -40, spin = 600,
		colour = C(150, 105, 60) },
}

-- Robbery moments (developer: "VFx for robbery too"; the robbery's server code drops these markers)
R.RobberyStart = { -- the alarm goes: a red ring sweeps out, red-blue glints
	{ sheet = "URing", count = 2, size = 6, life = 0.8, flat = true, light = 1, bright = 2.4, colour = C(255, 50, 60) },
	{ sheet = "UBurst", count = 1, size = 1.2, life = 0.4, bright = 2, colour = C(255, 60, 70), z = 1 },
	{ sheet = "UBurst", count = 1, size = 1.2, life = 0.4, bright = 2, colour = C(70, 130, 255), z = 1, delay = 0.15 },
}
R.LaserZap = { -- a robber touching a laser
	{ sheet = "ULightning", count = 1, size = 1, life = 0.35, light = 1, bright = 3, colour = C(255, 60, 60), z = 1 },
	{ sheet = "UStreak", still = true, count = 8, size = 0.12, life = 0.25, speed = 25, spread = 180, streak = true, bright = 4,
		colour = C(255, 120, 120), z = 1.1 },
	{ store = "Lightning", count = 1, size = 0.4, life = 1, colour = C(255, 70, 70), z = 0.6, rich = true },
}
R.VaultDoor = { -- the bank vault door swinging open: gold light floods out, dust off the hinge, sparkles
	{ sheet = "UColumn", count = 1, size = 3, life = 1.6, light = 0.5, bright = 2.2, colour = GOLDC, z = 1 },
	{ sheet = "USparkle", count = 6, size = 1, life = 1.2, light = 1, speed = 6, spread = 180, colour = C(255, 230, 150), z = 1.2 },
	{ sheet = "Coin", still = true, count = 16, size = 0.1, life = 1.4, speed = 20, spread = 60, rise = -40, drag = 0.6, spin = 360 },
}
R.LootGrab = { -- a deposit box, a gold bar, a jewel lifted
	{ sheet = "USparkle", count = 2, size = 1, life = 0.5, light = 1, bright = 2.4, colour = C(255, 240, 190), z = 2 },
	{ sheet = "URing", count = 1, size = 1.6, life = 0.35, light = 1, bright = 2, colour = GOLDC, z = 1.8 },
	{ sheet = "Coin", still = true, count = 10, size = 0.12, life = 0.9, speed = 18, spread = 40, rise = -40, drag = 0.8, spin = 360 },
}
R.RipOut = { -- an ATM torn off the wall
	{ sheet = "UHitStar", count = 1, size = 1.6, life = 0.3, bright = 2.5, colour = C(230, 240, 255), z = 1 },
	{ sheet = "UStreak", still = true, count = 16, size = 0.14, life = 0.4, speed = 40, spread = 80, rise = -30, drag = 0.2,
		streak = true, bright = 5, colour = C(255, 225, 160), z = 1.2 },
	{ store = "CrushLines", count = 0.5, size = 0.7, life = 0.5, z = 0.5, rich = true },
}
R.DropLoot = { { sheet = "Coin", still = true, count = 5,
	size = 0.12, life = 0.7, speed = 10, spread = 50, rise = -40, spin = 360 } }
R.BagBanked = { -- the getaway: the haul banked (bigger than the 2026-12-16 Bank: a gold column and confetti too)
	{ sheet = "UColumn", count = 1, size = 3, life = 1.2, light = 0.5, bright = 2.4, colour = GOLDC, z = 0.5 },
	{ sheet = "USquare", still = true, count = 36, size = 0.05, life = 1.6, speed = 30, spread = 45, rise = -22, drag = 0.6,
		spin = 600, light = 0.3, colour = C(255, 215, 90), z = 1.2 },
}

-- P / W / L: moves, police, rewards
R.LandDust = {} -- (3D dust only: the table below)
R.LandHard = {
	{ sheet = "URing", count = 1, size = 2.2, life = 0.35, flat = true, bright = 1.2, colour = C(240, 230, 210) },
	{ sheet = "UCrack", still = true, count = 0, size = 0.8, life = 2.5, decal = "UCrack" },
}
-- Sprint and roll (developer, 2026-12-21: "Give a sprinting VFX, replace the trail. Same as rolling as well"): the wake is
-- a running emitter AnimeFX.start keeps on each sprinting player (SPRINT_*); a roll plays R.Roll on the body.
R.Roll = { -- the dust puff (2026-12-21: "No, add that puff back."); the three HD effects are AnimeFX.rollFX's. (The 4x4
	-- swirl sheets, wind puffs, back streaks and 3D crescents came off on 2026-12-21 night: "The rolling feels not hd".)
	{ sheet = "UDust", count = 1, size = 0.9, life = 0.5, colour = C(205, 185, 150), z = 0.5 },
}
R.RollRing = { -- the roll's ring burst at the feet (flat, 512 px rings), played by AnimeFX.rollFX with the risers
	{ sheet = "URing", count = 1, size = 2.6, life = 0.4, flat = true, bright = 1.8, light = 0.3 },
	{ sheet = "URing", count = 1, size = 1.5, life = 0.3, flat = true, bright = 1.4, light = 0.3, delay = 0.07 },
}
R.CrawlDown = { -- (2026-12-21 evening, "Add VFX during the transition to crawl") the body hits the floor: a pow, a dust wave,
	-- a flat ring, grit, dazed stars
	{ sheet = "UPow", count = 1, size = 1, life = 0.26, bright = 1.6, z = 1.2 },
	{ sheet = "URing", count = 1, size = 2.2, life = 0.4, flat = true, bright = 1.4, colour = C(240, 230, 210) },
	{ sheet = "UDebris", still = true, count = 6, size = 0.06, life = 0.6, speed = 16, spread = 60, rise = -50, spin = 500,
		colour = C(120, 110, 100), rich = true },
	{ sheet = "USparkle", count = 2, size = 0.5, life = 0.8, light = 1, speed = 3, spread = 180, rise = 2, colour = C(255, 240, 150),
		z = 1.3, delay = 0.15 },
}
R.Geyser = { -- (2026-12-21 evening; picker "Geyser 8 s, launches people") a hydrant bursting, lasting with FXSeconds: a
	-- column of toon water shot up (cel puffs tinted water, streaks, droplets), foam at its foot
	{ sheet = "USmoke", count = 12, size = 0.75, life = 0.9, speed = 52, spread = 6, rise = -48, drag = 0.15,
		colour = C(150, 215, 255), z = 1 },
	{ sheet = "UStreak", still = true, count = 14, size = 0.4, life = 0.6, speed = 64, spread = 5, rise = -50, streak = true,
		bright = 2, colour = C(215, 245, 255), z = 1.1 },
	{ sheet = "USpeck", still = true, count = 16, size = 0.05, life = 1.2, speed = 44, spread = 26, rise = -60,
		colour = C(150, 210, 255), rich = true },
	{ sheet = "USmoke", count = 5, size = 0.9, life = 0.7, speed = 5, spread = 80, colour = C(235, 248, 255), z = 0.6 },
	{ sheet = "URing", count = 2, size = 1.4, life = 0.5, flat = true, light = 0.6, bright = 1.4, colour = C(180, 230, 255) },
	-- (2026-12-21 late; developer: "I was expecting water vfx to be more like this" (a Blender toon-water splash): the 3D
	-- column, crowns, bell and running rings, Combat.MeshFX "Geyser", for the marker's FXSeconds)
	{ mesh = "Geyser", count = 1, size = 1, life = 0.5 },
}
R.PumpBlow = { -- a petrol pump going up: the explosion plus a fuel fireball tongue and burning fuel splashed round
	{ sheet = "UFireTall", count = 3, size = 1.4, life = 0.9, speed = 14, spread = 60, z = 0.8, lift = 0.4 },
	{ store = "ExplosionBase", count = 2, size = 0.5, life = 6, z = -0.6, rich = true, lift = 0.5 },
	{ mesh = "Pump", count = 1, size = 4, life = 2.4 }, -- (2026-12-21 late: the biggest fireball)
}
R.Firework = { -- the crate's festive bursts (tinted per burst)
	{ sheet = "UBurst", count = 1, size = 1.2, life = 0.45, bright = 2.2, light = 0.4, z = 1 },
	{ sheet = "UStreak", still = true, count = 16, size = 0.14, life = 0.55, speed = 34, spread = 180, drag = 0.4, rise = -12,
		streak = true, bright = 4, z = 1.1 },
	{ sheet = "USquare", still = true, count = 14, size = 0.05, life = 1.2, speed = 22, spread = 180, rise = -20, drag = 0.5,
		spin = 600, light = 0.3, z = 1.2, rich = true },
}
R.FinisherStart = { -- the finisher begins: the charge, a ring, wind, manga focus lines round it
	{ sheet = "UFocusLines", count = 2, size = 2.6, life = 0.55, light = 0.3, bright = 1.6, z = 0.4, lock = true },
	{ sheet = "UCoil", count = 1, size = 1.4, life = 0.5, light = 0.8, bright = 2, z = 1 },
	{ sheet = "URing", count = 1, size = 2.4, life = 0.4, light = 1, bright = 2, z = 1.1, delay = 0.25 },
	{ sheet = "UWind", still = true, count = 3, size = 1.4, life = 0.4, z = 0.9, grow = 1.4 },
}
R.FinisherKill = { -- the killing blow of every finisher: the biggest pow, a ring, a burst, Store shockwaves
	{ sheet = "UBurst", count = 1, size = 2, life = 0.5, bright = 2.2, z = 2 },
	{ sheet = "UPow", count = 1, size = 1.8, life = 0.32, bright = 2.2, z = 2.1 },
	{ sheet = "URing", count = 2, size = 3, life = 0.45, light = 1, bright = 2.4, z = 1.8 },
	{ store = "GuardBreak", count = 0.8, size = 1, life = 0.6, z = 1.2, rich = true },
	{ store = "CrushLines", count = 0.6, size = 0.9, life = 0.5, z = 1.1, rich = true },
	{ mesh = "Shock", count = 1, size = 1.6, life = 0.4 }, -- (2026-12-21 late: 3D spike lines and shock rings)
}
R.SlapPink = {
	{ sheet = "UPow", count = 1, size = 1.1, life = 0.26, bright = 1.8, colour = C(255, 150, 200), z = 1.3 },
	{ sheet = "URing", count = 1, size = 1.6, life = 0.35, light = 1, bright = 2, colour = C(255, 120, 190), z = 1.2 },
	{ sheet = "USparkle", count = 3, size = 0.5, life = 0.6, light = 1, speed = 6, spread = 180, colour = C(255, 190, 230), z = 1.4 },
}
R.DarkPow = {
	{ sheet = "UBurst", count = 1, size = 1.4, life = 0.45, bright = 1, colour = C(80, 50, 120), z = 1.2 },
	{ sheet = "UPow", count = 1, size = 1.3, life = 0.28, bright = 1.8, z = 1.3 },
	{ sheet = "UInkX", still = true, count = 1, size = 0.7, life = 0.4, z = 1.5, rot = 0 },
}
R.SpinRing = {
	{ sheet = "URollSwirl", count = 2, size = 2.6, life = 0.5, light = 0.4, bright = 1.8, spin = 400, z = 1 },
	{ sheet = "USlash", count = 2, size = 1.6, life = 0.22, bright = 2, z = 1.2 },
}
R.AuraFarm = {
	{ sheet = "UColumn", count = 1, size = 2.2, life = 1, light = 0.5, bright = 2.2, colour = C(255, 215, 90), z = 1 },
	{ sheet = "UAura", count = 2, size = 2, life = 0.7, light = 0.4, bright = 1.8, colour = C(255, 205, 80), z = 0.8 },
	{ sheet = "USparkle", count = 5, size = 0.6, life = 1, light = 1, speed = 6, spread = 180, rise = 4, colour = C(255, 235, 160), z = 1.3 },
}
R.CalledShot = {
	{ sheet = "UHitStar", count = 1, size = 1.4, life = 0.26, bright = 2.4, colour = C(255, 230, 200), z = 1.3 },
	{ sheet = "URing", count = 2, size = 2, life = 0.35, light = 1, bright = 2.4, colour = C(255, 80, 80), z = 1.2 },
}
R.SuperLanding = {
	{ sheet = "UPow", count = 1, size = 2, life = 0.3, bright = 2, z = 1.2 },
	{ sheet = "URing", count = 2, size = 4, life = 0.5, flat = true, bright = 2, z = 0.6 },
	{ store = "CrushLines", count = 0.8, size = 1.2, life = 0.5, z = 0.7, rich = true },
	{ sheet = "UCrack", still = true, count = 0, size = 1.6, life = 4, decal = "UCrack" },
}
-- Each finisher's own blows (picker "Each move its own effect"): `blows[i]` for the i-th blow (else `blow`), the last blow
-- also plays FinisherKill. Bloodless (the finishers' rule since 2026-12-08). FinisherClient reads this by the move's name.
AnimeFX.FINISHER = {
	["LIGHTS OUT"] = { blow = "DarkPow" },
	["CHARGED BACKHAND"] = { blows = { "Coil", "ShockCone" } },
	["CALLED SHOT"] = { blow = "CalledShot" },
	["SLAP OF SHAME"] = { blow = "SlapPink" },
	["TO THE MOON"] = { blow = "Launch" },
	["HEADBUTT x3"] = { blows = { "BluntHit", "BluntHit", "HeavyHit" } },
	["SPARTAN KICK"] = { blow = "ShockCone" },
	["ONE INCH PUNCH"] = { blow = "Release" },
	["FLICK OF DISRESPECT"] = { blow = "Glint" },
	["TIMBER!"] = { blows = { "Slash", "GroundSlam" } },
	["SLICE AND DICE"] = { blow = "Slash" },
	["SPIN TO WIN"] = { blow = "SpinRing" },
	["AURA FARM"] = { blow = "AuraFarm" },
	["STOMPED"] = { blow = "GroundSlam" },
	["HAMMER TIME"] = { blow = "GroundSlam" },
	["KNEE DROP"] = { blow = "GroundSlam" },
	["TAKE A SEAT"] = { blow = "GroundSlam" },
	["TAP DANCE"] = { blows = { "Skid", "Skid", "GroundSlam" } },
	["SUPERHERO LANDING"] = { blow = "SuperLanding" },
} :: { [string]: { blow: string?, blows: { string }? } }
R.SprintKick = { { sheet = "USmoke", count = 1, size = 0.5, life = 0.45, speed = 3, spread = 30, dir = Enum.NormalId.Back,
	colour = DUST, fade = true } }
R.Skid = { { sheet = "UDust", count = 1, size = 1.2, life = 0.5, colour = DUST } } -- (the roll's puff at the feet, asked back on 2026-12-21)
R.CrouchSkid = { -- (2026-12-21 late; picker "Crouch out of a sprint") dust and white streaks thrown back the way you came
	{ sheet = "USmoke", count = 3, size = 0.6, life = 0.5, speed = 9, spread = 25, dir = Enum.NormalId.Front, colour = DUST,
		fade = true },
	{ sheet = "UStreak", still = true, count = 7, size = 0.3, life = 0.3, speed = 26, spread = 10, dir = Enum.NormalId.Front,
		streak = true, bright = 2, z = 1 },
}
R.Spawn = {
	{ sheet = "UColumn", count = 1, size = 1.4, life = 0.8, light = 0.6, bright = 1.6, colour = C(230, 240, 255) },
	{ sheet = "URing", count = 1, size = 2, life = 0.5, flat = true, light = 0.6, bright = 1.4 },
}
R.DeathBurst = {
	{ sheet = "UBurst", count = 1, size = 1.2, life = 0.45, bright = 1.2, colour = C(150, 140, 170), z = 1 },
}
R.StarGain = {
	{ sheet = "UBurst", count = 1, size = 1, life = 0.35, bright = 1.8, colour = C(255, 70, 80), z = 2 },
	{ sheet = "UBurst", count = 1, size = 1, life = 0.35, bright = 1.8, colour = C(70, 130, 255), z = 2, delay = 0.12 },
}
R.Escaped = { { sheet = "USparkle", count = 3, size = 0.8, life = 0.6, light = 1, speed = 4, spread = 180, colour = C(140, 190, 255) } }
R.LevelUp = {
	{ sheet = "UColumn", count = 1, size = 1.8, life = 1.1, light = 0.5, bright = 2, colour = GOLDC, z = 1 },
	{ sheet = "URing", count = 1, size = 2.6, life = 0.55, flat = true, light = 0.6, bright = 2, colour = C(255, 225, 120) },
	{ sheet = "USparkle", count = 5, size = 0.5, life = 1, light = 1, speed = 6, spread = 180, rise = 4,
		colour = C(255, 240, 170), z = 1.2, delay = 0.1 },
	{ sheet = "UColumn", count = 0, size = 1, life = 0.8, lightPart = { range = 18, brightness = 4, colour = C(255, 210, 120) } },
}
R.Purchase = {
	{ sheet = "USparkle", count = 3, size = 0.7, life = 0.7, light = 1, speed = 5, spread = 180, colour = C(255, 235, 150), z = 1 },
	{ sheet = "URing", count = 1, size = 1.4, life = 0.4, light = 1, bright = 1.5, colour = GOLDC },
}
R.Forge = {
	{ sheet = "UStreak", still = true, count = 12, size = 0.12, life = 0.35, speed = 25, spread = 70, rise = -30, streak = true,
		bright = 4, colour = C(255, 190, 90) },
	{ sheet = "UHitStar", count = 1, size = 0.8, life = 0.2, bright = 2, colour = C(255, 220, 150) },
}
R.StarPop = { { sheet = "USparkle", count = 1, size = 0.9, life = 0.45, light = 1, bright = 2, colour = GOLDC, z = 2 } }
R.Equip = { { sheet = "USparkle", count = 1, size = 0.35, life = 0.25, light = 1, bright = 2, z = 2, lock = true } }
-- L3: the crate unboxing (picker "Charge, burst, beam"): the crate charges in the best roll's colour while it shakes,
-- bursts open in light, confetti and rings, a beam shoots up; a Legendary adds gold rain (CrateStage)
R.CrateCharge = {
	{ sheet = "UCoil", count = 2, size = 2.2, life = 0.6, light = 0.8, bright = 2, z = 1, lock = true },
	{ sheet = "ULightning", count = 1, size = 1.6, life = 0.6, light = 1, bright = 2.5, z = 1.1, delay = 0.5, lock = true },
	{ sheet = "UStreak", still = true, count = 10, size = 0.12, life = 0.4, speed = -18, spread = 180, streak = true, bright = 3,
		box = 1.2, z = 1.2 },
}
R.CrateBurst = {
	{ sheet = "UBurst", count = 1, size = 3.2, life = 0.6, bright = 2, z = 2 },
	{ sheet = "URing", count = 2, size = 4.2, life = 0.5, light = 1, bright = 2.2, z = 1.8 },
	{ store = "GuardBreak", count = 0.8, size = 1.2, life = 0.6, z = 1.2, rich = true },
	{ sheet = "USquare", still = true, count = 46, size = 0.05, life = 1.8, speed = 34, spread = 55, rise = -22, drag = 0.6,
		spin = 600, light = 0.3, box = 0.4, z = 1.5 },
	{ sheet = "USparkle", count = 5, size = 0.9, life = 0.9, light = 1, speed = 10, spread = 180, rise = 3, z = 2.1 },
	{ sheet = "UBurst", count = 0, size = 1, life = 0.8, lightPart = { range = 30, brightness = 8 } },
	{ mesh = "Shock", count = 1, size = 2.2, life = 0.4 }, -- (2026-12-21 late: 3D spike lines and shock rings)
}
R.CrateBeam = {
	{ sheet = "UColumn", count = 1, size = 3.4, life = 1.4, light = 0.5, bright = 2.4, z = 1 },
	{ sheet = "UColumn", count = 1, size = 2.2, life = 1.2, light = 0.8, bright = 3, colour = C(255, 255, 255), z = 1.1, delay = 0.1 },
}
R.GoldRain = {
	{ sheet = "Coin", still = true, count = 40, size = 0.12, life = 2, speed = 14, spread = 25, rise = -40, drag = 0.4,
		spin = 360, box = 1.5, dir = Enum.NormalId.Bottom },
	{ sheet = "USparkle", count = 6, size = 0.8, life = 1.2, light = 1, speed = 4, spread = 180, colour = C(255, 230, 140) },
}

-- L3: crate reveals by rarity
R.RevealCommon = { { sheet = "USmoke", count = 3, size = 0.8, life = 0.7, speed = 4, spread = 180, colour = C(200, 200, 205), fade = true } }
R.RevealRare = {
	{ sheet = "URing", count = 1, size = 2, life = 0.5, light = 1, bright = 2, colour = C(90, 160, 255) },
	{ sheet = "USparkle", count = 3, size = 0.6, life = 0.6, light = 1, speed = 5, spread = 180, colour = C(150, 200, 255) },
}
R.RevealEpic = {
	{ sheet = "ULightning", count = 2, size = 1.3, life = 0.6, light = 1, bright = 2.5, colour = C(200, 110, 255) },
	{ store = "Lightning", count = 1, size = 0.6, life = 1, colour = C(200, 120, 255), z = -0.4, rich = true },
	{ sheet = "UBurst", count = 1, size = 1.3, life = 0.5, bright = 1.6, colour = C(170, 80, 240) },
}
R.RevealLegendary = {
	{ sheet = "UColumn", count = 1, size = 2.2, life = 1.2, light = 0.5, bright = 2.2, colour = GOLDC },
	{ sheet = "USquare", still = true, count = 30, size = 0.06, life = 1.6, speed = 30, spread = 50, rise = -25, drag = 0.6,
		spin = 600, light = 0.3, colour = C(255, 215, 90) },
	{ sheet = "UBurst", count = 1, size = 1.6, life = 0.5, bright = 2, colour = C(255, 200, 80) },
}
-- (2026-12-22) an officer's flying tackle connecting, and one that only finds the road
R.Tackle = {
	{ sheet = "UPow", count = 1, size = 1.1, life = 0.26, bright = 1.6, z = 1.3 },
}
R.DiveDust = {} -- (3D dust only: the table below)

-- (2026-12-22; developer: "I really like the 3d cartoon-like vfx, find more situations around teh map that we can add more
-- of it"; picker: cars, weapons, robbery, movement and world) the 3D layer (Combat.MeshFX) each of these gets on top of
-- its sheets: { style, size x the effect's, life, colour?, delay? }. (Later that day) the 3D dust also took over from the
-- flat UDust sheet in every recipe but Roll and Skid (the roll's puff the developer asked back): that sheet was filmed too tight, its puffs leave the frame from the fifth
-- picture on, so every dust wave ended in a straight cut.
for name, layers in {
	CrashHit = { { "Crash", 0.9, 1.1 } },
	MuzzlePistol = { { "MuzzleSmoke", 0.8, 0.7 } },
	MuzzleRifle = { { "MuzzleSmoke", 0.8, 0.7 } },
	MuzzleShotgun = { { "ShotgunCone", 1.4, 0.8 } },
	HitSurface = { { "Chunks", 1.4, 0.8 } },
	HitWood = { { "Chunks", 1.4, 0.8, C(168, 120, 74) } },
	HitGlass = { { "Glass", 1.3, 0.8 } }, -- (R.GlassShatter is the same table)
	Hit = { { "Pow", 0.5, 0.6 } },
	BluntHit = { { "Pow", 0.6, 0.6 } },
	HeavyHit = { { "Pow", 0.7, 0.6 }, { "Dust", 0.9, 0.9 } },
	SlashHit = { { "Pow", 0.5, 0.6 } },
	SlashNoGore = { { "Pow", 0.5, 0.6 } },
	RipOut = { { "Rubble", 1.2, 1.3 }, { "Cash", 0.9, 1.6 } },
	BlastC4 = { { "Rubble", 1, 1.3, nil, 0.1 } },
	VaultDoor = { { "Dust", 1, 1 } },
	VaultOpen = { { "Rubble", 0.7, 1.3 }, { "Cash", 0.8, 1.6 } },
	CashPop = { { "Cash", 1, 1.6 } },
	Jackpot = { { "Cash", 1.1, 1.6 } },
	LandHard = { { "Dust", 1.5, 1 } },
	SuperLanding = { { "Dust", 1.4, 1 } },
	GroundSlam = { { "Dust", 1.2, 1 } },
	Slam = { { "Dust", 1, 1 } },
	Tackle = { { "Dust", 1, 1 }, { "Pow", 0.6, 0.6 } },
	DiveDust = { { "Dust", 1, 1 } },
	RocketLaunch = { { "Dust", 1.2, 1 } },
	Launch = { { "Dust", 1.2, 1 } },
	DropLoot = { { "Dust", 0.9, 0.9 } },
	LandDust = { { "Dust", 1, 0.9 } },
	CrawlDown = { { "Dust", 1.1, 1 } },
	CrouchSkid = { { "Dust", 0.9, 0.8 } },
	DeathBurst = { { "Dust", 1.1, 1 } },
} :: { [string]: { { any } } } do
	for _, l in layers do
		table.insert(R[name], { mesh = l[1], count = 1, size = l[2], life = l[3], colour = l[4], delay = l[5] })
	end
end

---------------------------------------------------------------------------------------------- helpers
local PHONE = false
if RunService:IsClient() then -- (the server never plays effects; PreferredInput is a client property)
	PHONE = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		PHONE = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end)
end

function AnimeFX.phone(): boolean
	return PHONE
end

-- A layer's sheets as a list (a string is one sheet)
local function sheets(layer: Layer): { string }
	local s = layer.sheet
	if typeof(s) == "table" then
		return s :: { string }
	end
	return { s :: string }
end

-- Is every sheet of the layer uploaded?
local function ready(layer: Layer): boolean
	for _, name in sheets(layer) do
		local id = AnimeFX.SHEETS[name]
		if not id or id == "" then
			return false
		end
	end
	return true
end

-- A layer drawn `drawn` studs wide: its 512 px sheets when it is big and they are all uploaded, else `list`
local function hdSheets(list: { string }, drawn: number): { string }
	if drawn < AnimeFX.HD_MIN then
		return list
	end
	local out = {}
	for _, name in list do
		local hd = AnimeFX.HD[name]
		if not hd then
			return list
		end
		for _, h in hd do
			if (AnimeFX.HD_SHEETS[h] or "") == "" then
				return list
			end
			table.insert(out, h)
		end
	end
	return out
end
AnimeFX.hdSheets = hdSheets

-- Sheets drawn standing on the ground (a column, a fire, smoke rising): always upright. Every unturned particle got a
-- random turn until 2026-12-21 late, so a smoke column or a fire could stand sideways or upside down.
AnimeFX.UPRIGHT = { UExplosion = true, USmokeColumn = true, UColumn = true, UFireTall = true, UFire = true, UAura = true,
	UGeyser = true, UDust = true } :: { [string]: boolean }
local function upright(sheetName: string): boolean
	local base = string.gsub(string.gsub(sheetName, "HD", ""), "_%d+$", "") -- (UExplosionHD_3 -> UExplosion)
	return AnimeFX.UPRIGHT[base] == true
end
AnimeFX.upright = upright

-- A layer whose sheets can hand over from one particle to the next unseen: one particle that stays put and does not grow
-- or spin (a sheet sequence is one emitter per sheet, so a moving, spreading, growing or spinning particle would jump)
local function steady(layer: Layer): boolean
	return layer.count <= 1 and (layer.speed or 0) == 0 and (layer.rise or 0) == 0 and not layer.box and not layer.grow
		and not layer.spin
end
AnimeFX.steady = steady

-- Sheet k of n in a row plays as one particle: one envelope over the whole row (in over FADE_IN, out by the time its art
-- breaks up, WHOLE), each sheet its own stretch of it. (Each sheet faded in and out on its own until 2026-12-21 late: the
-- 48-frame explosion pulsed twice.) Played only for a `steady` layer or a listed sequence.
local function sequenceFade(e: ParticleEmitter, layer: Layer, k: number, n: number, each: number)
	-- (and an exact life: the usual +-10 % left a blink or an overlap at each hand-over)
	e.Lifetime = NumberRange.new(if k < n then each * 1.02 else each)
	local whole = wholeOf(sheets(layer)[1])
	local gone = if whole then whole[1] else 1
	local from = gone * (if layer.fade or each * n >= AnimeFX.LONG then AnimeFX.FADE_OUT_LONG else AnimeFX.FADE_OUT)
	local times = { 0 }
	for _, at in { AnimeFX.FADE_IN, from, gone } do
		local t = at * n - (k - 1)
		if t > 0.01 and t < 0.99 then
			table.insert(times, t)
		end
	end
	table.insert(times, 1)
	local kps = {}
	for _, t in times do
		local at = (k - 1 + t) / n
		table.insert(kps, NumberSequenceKeypoint.new(t, 1 - math.clamp(math.min(at / AnimeFX.FADE_IN, (gone - at) / (gone - from)), 0, 1)))
	end
	e.Transparency = NumberSequence.new(kps)
	e:SetAttribute("SoftEdges", true)
end

-- How long a recipe's marker must live: its longest particle, plus a lasting cloud's `seconds`.
function AnimeFX.duration(recipe: string, seconds: number?): number
	local longest = 0
	for _, layer in AnimeFX.RECIPES[recipe] or {} do
		if layer.decal then
			continue
		end
		longest = math.max(longest, (layer.delay or 0) + layer.life * 1.1)
	end
	return longest + (seconds or 0)
end

-- One layer's emitter for one of its sheets (nil while the sheet isn't uploaded), not parented, not emitting.
-- `life` overrides the layer's life (a sheet of a sequence plays a third of it).
function AnimeFX.emitter(layer: Layer, colour: Color3?, size: number, sheetName: string?, life: number?): ParticleEmitter?
	local name = sheetName or sheets(layer)[1]
	local hd = AnimeFX.HD_SHEETS[name] ~= nil
	local texture = if hd then AnimeFX.HD_SHEETS[name] else AnimeFX.SHEETS[name]
	if not texture or texture == "" then
		return nil
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "AnimeFX" .. name
	e.Texture = texture
	local lifeS = life or layer.life
	if layer.still then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1),
		})
	else
		e.FlipbookLayout = if hd then Enum.ParticleFlipbookLayout.Grid2x2 else Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		e.Transparency = NumberSequence.new(0)
	end
	e.Color = ColorSequence.new(layer.colour or colour or WHITE)
	-- (Size is half the drawn width in Roblox; a 1.0 layer at size 6 draws 6 studs wide)
	local from = layer.size * size * 0.5
	e.Size = if layer.grow then NumberSequence.new(from, from * layer.grow) else NumberSequence.new(from)
	e.Drag = layer.drag or 0
	if layer.spin then
		e.RotSpeed = NumberRange.new(-math.abs(layer.spin), math.abs(layer.spin)) -- (a negative spin: the same range)
	end
	e.Lifetime = NumberRange.new(lifeS * 0.9, lifeS * 1.1)
	local sp = layer.speed or 0
	e.Speed = NumberRange.new(math.min(sp * 0.6, sp), math.max(sp * 0.6, sp)) -- (a negative speed flies inward: a reversed range is an error, and it stopped a crate roll for good, 2026-12-23)
	if sp == 0 and (layer.flat or layer.streak) then
		e.Speed = NumberRange.new(0.001) -- (a flat or streaked sprite needs a direction to show)
	end
	e.SpreadAngle = Vector2.new(layer.spread or 0, layer.spread or 0)
	e.EmissionDirection = layer.dir or Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, layer.rise or 0, 0)
	if layer.rot then
		e.Rotation = NumberRange.new(layer.rot)
	elseif layer.streak then
		e.Rotation = NumberRange.new(-90)
	elseif upright(name) and not layer.flat then
		e.Rotation = NumberRange.new(0)
	else
		e.Rotation = NumberRange.new(0, 360)
	end
	if layer.flat then
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	elseif layer.streak then
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	e.LightEmission = layer.light or 0
	e.Brightness = layer.bright or 1
	e.LightInfluence = 0 -- flat colours, the same by day and night
	e.ZOffset = layer.z or 0
	e.LockedToPart = layer.lock == true
	if layer.box then
		e.Shape = Enum.ParticleEmitterShape.Disc
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	end
	e.Rate = 0
	e.Enabled = false
	AnimeFX.softenEmitter(e, layer.fade)
	return e
end

-- The black twin of an emitter (the Ink layer): same sheet, size, life and motion, black, just behind.
local function inkTwin(e: ParticleEmitter): ParticleEmitter
	local k = e:Clone()
	k.Name = e.Name .. "Ink"
	k.Color = ColorSequence.new(INK)
	k.LightEmission = 0
	k.Brightness = 1
	k.ZOffset = e.ZOffset - 0.05
	local ks = {}
	for _, p in e.Size.Keypoints do
		table.insert(ks, NumberSequenceKeypoint.new(p.Time, p.Value * 1.08, p.Envelope))
	end
	k.Size = NumberSequence.new(ks)
	return k
end

-- A ground decal (a still sheet) laid flat under `at` for `seconds`, faded over its last 40 %.
local function groundDecal(sheetName: string, at: Vector3, width: number, seconds: number, colour: Color3?)
	local texture = AnimeFX.SHEETS[sheetName]
	if not texture or texture == "" then
		return
	end
	-- (2026-12-21 evening; developer: "When you explode a vehicle, the land marks on it would float midair, I want it to
	-- stick on the ground") the ray skips anything that can move or go: a car (and its wreck), a body, a loose part
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = {}
	local hit: RaycastResult? = nil
	local from = at + Vector3.new(0, 3, 0)
	for _ = 1, 6 do
		params.FilterDescendantsInstances = skip
		hit = Workspace:Raycast(from, Vector3.new(0, -40, 0), params)
		if not hit then
			return
		end
		local inst = hit.Instance
		local model = inst:FindFirstAncestorOfClass("Model")
		local moving = (inst:IsA("BasePart") and not inst.Anchored)
			or (model ~= nil and (model:FindFirstChildOfClass("Humanoid") ~= nil or model:GetAttribute("MaxHealth") ~= nil
				or model:GetAttribute("Wrecked") ~= nil or CollectionService:HasTag(model, "PlayerCar")))
		if not moving then
			break
		end
		table.insert(skip, model or inst)
		hit = nil
	end
	if not hit then
		return
	end
	local p = Instance.new("Part")
	p.Name = "AnimeFXDecal"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(width, 0.05, width)
	p.CFrame = CFrame.lookAlong(hit.Position + hit.Normal * 0.03, hit.Normal:Cross(Vector3.xAxis).Magnitude > 0.1
		and hit.Normal:Cross(Vector3.xAxis) or Vector3.zAxis, hit.Normal) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = texture
	if colour then
		d.Color3 = colour
	end
	d.Parent = p
	p.Parent = Workspace
	task.delay(seconds * 0.6, function()
		if p.Parent then
			TweenService:Create(d, TweenInfo.new(seconds * 0.4), { Transparency = 1 }):Play()
		end
	end)
	Debris:AddItem(p, seconds + 0.2)
end

-- A light flash: on, then faded to nothing over `life` while its range grows (roblox-vfx camera-world).
local function lightFlash(parent: Instance, spec: { range: number, brightness: number, colour: Color3? }, size: number,
	life: number)
	local l = Instance.new("PointLight")
	l.Range = spec.range * 0.6 * math.clamp(size / 10, 0.5, 2)
	l.Brightness = spec.brightness
	l.Color = spec.colour or WHITE
	l.Shadows = false
	l.Parent = parent
	TweenService:Create(l, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Brightness = 0, Range = spec.range * math.clamp(size / 10, 0.5, 2) }):Play()
	Debris:AddItem(l, life + 0.1)
end

-- A Creator Store group (ReplicatedStorage.VFX.Store.<name>) cloned onto `holder`: each emitter as authored, its sizes
-- times `layer.size * size / 6` (the groups were authored for a 6-stud hit), its count its EmitCount (or a burst of
-- its old Rate's tenth), ZOffset pushed under ours by `layer.z` (default -0.5). Tinted only when the layer has a colour.
local storeRoot: Instance? = nil
local function playStore(holder: Instance, layer: Layer, colour: Color3?, size: number): boolean
	if not storeRoot then
		local vfx = game:GetService("ReplicatedStorage"):FindFirstChild("VFX")
		storeRoot = vfx and vfx:FindFirstChild("Store")
	end
	local group = storeRoot and (storeRoot :: Instance):FindFirstChild(layer.store :: string)
	if not group then
		return false
	end
	local k = layer.size * size / 6
	local delay = layer.delay or 0
	local any = false
	for _, src in group:GetChildren() do
		if not src:IsA("ParticleEmitter") then
			continue
		end
		local e = src:Clone()
		local ks = {}
		for _, p in e.Size.Keypoints do
			table.insert(ks, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
		end
		e.Size = NumberSequence.new(ks)
		e.Speed = NumberRange.new(e.Speed.Min * math.sqrt(k), e.Speed.Max * math.sqrt(k))
		e.ZOffset += layer.z or -0.5
		e.LightInfluence = 0
		if layer.colour then
			e.Color = ColorSequence.new(layer.colour)
		end
		e.Enabled = false
		if e.Lifetime.Max >= AnimeFX.LONG then -- (the groups were softened in Edit, over their last quarter)
			e.Transparency = AnimeFX.soften(e.Transparency, AnimeFX.FADE_OUT_LONG)
			e:SetAttribute("SoftEdges", true)
		end
		AnimeFX.softenEmitter(e)
		e.Parent = holder
		local n = tonumber(src:GetAttribute("EmitCount")) or math.clamp(math.floor((tonumber(src:GetAttribute("SourceRate")) or 10) / 10), 1, 12)
		n = math.clamp(math.floor(n * (layer.count > 0 and layer.count or 1)), 1, 60)
		if PHONE then
			n = math.max(1, math.floor(n * AnimeFX.PHONE_COUNT))
		end
		local function fire()
			if e.Parent then
				e:Emit(n)
			end
		end
		if delay > 0 then task.delay(delay, fire) else fire() end
		Debris:AddItem(e, delay + e.Lifetime.Max + 0.2)
		any = true
	end
	return any
end

-- Plays every layer of `recipe` on `holder` (a part or an attachment). Returns how many layers played.
-- opts.seconds: keep emitting that long (a cloud); opts.age: already this old (a marker streamed in late).
local function playOn(holder: Instance, recipe: { Layer }, colour: Color3?, size: number, opts: { [string]: any }?): number
	local o = opts or {}
	local seconds = o.seconds or 0
	local age = o.age or 0
	local crowded = o.crowded == true
	local played = 0
	for i, layer in recipe do
		if crowded and i > 2 then
			break
		end
		if PHONE and layer.rich then
			continue
		end
		if layer.unless and (AnimeFX.SHEETS[layer.unless] or "") ~= "" then
			continue
		end
		local base = holder :: any
		local at: Vector3? = if holder:IsA("Attachment") then (holder :: Attachment).WorldPosition
			elseif holder:IsA("BasePart") then (holder :: BasePart).Position
			else nil
		local camera = Workspace.CurrentCamera
		local close = layer.clear ~= nil and at ~= nil and camera ~= nil and (camera.CFrame.Position - at).Magnitude < layer.clear
		if close and not layer.cut then
			continue
		end
		if layer.decal then
			if at then
				groundDecal(layer.decal, at, layer.size * size, layer.life, layer.colour)
			end
			continue
		end
		if layer.lightPart then
			lightFlash(holder, layer.lightPart, size, layer.life)
			continue
		end
		if layer.mesh then -- (2026-12-21 late) a 3D look, Combat.MeshFX
			if at then
				local follow = if o.keepHolder and holder:IsA("BasePart") then holder :: BasePart else nil
				local cf = if holder:IsA("BasePart") then (holder :: BasePart).CFrame
					elseif holder:IsA("Attachment") then (holder :: Attachment).WorldCFrame -- (a muzzle: down the barrel)
					else CFrame.new(at)
				local style, S, left = layer.mesh :: string, layer.size * size, math.max(0, seconds - age)
				local tint = layer.colour or colour
				-- (spawned: a shape's first build yields, and the other layers must not wait for it)
				task.delay(layer.delay or 0, MeshFX.play, style, cf, S, tint, left, follow)
				played += 1
			end
			continue
		end
		local where: Instance = holder
		if layer.lift and at then
			local lifted = Instance.new("Attachment")
			lifted.Name = "AnimeFXLift"
			if holder:IsA("Attachment") then
				lifted.Parent = (holder :: Attachment).Parent
			else
				lifted.Parent = holder
			end
			lifted.WorldPosition = at + Vector3.new(0, layer.lift * size, 0)
			Debris:AddItem(lifted, (layer.delay or 0) + layer.life * 1.2 + (o.seconds or 0) + 0.5)
			where = lifted
		end
		if layer.store then
			if playStore(where, layer, colour, size) then
				played += 1
			end
			continue
		end
		if not ready(layer) then
			continue
		end
		local count = layer.count
		if PHONE then
			count = math.max(1, math.floor(count * AnimeFX.PHONE_COUNT + 0.5))
		end
		local list = sheets(layer)
		if steady(layer) then
			local hdList = hdSheets(list, layer.size * size)
			if seconds == 0 or #hdList == #list then -- (a lasting cloud keeps one sheet)
				list = hdList
			end
		end
		local whole = if layer.still then nil else wholeOf(list[1])
		local each = layer.life * (if whole then whole[2] / whole[1] else 1) / #list -- (WHOLE: on screen as long as `life` drew it)
		if #list > 1 and not layer.rot and not layer.streak and not upright(list[1]) then -- (one turn for the row, not one per sheet)
			layer = table.clone(layer)
			layer.rot = math.random(0, 359)
		end
		if o.rot and not layer.streak then
			layer = table.clone(layer)
			layer.rot = o.rot
		end
		for k, sheetName in list do
			if whole and (k - 1) / #list > whole[1] - 0.04 then
				break -- (nothing of this sheet would show)
			end
			local e = AnimeFX.emitter(layer, colour, size, sheetName, each)
			if not e then
				continue
			end
			if #list > 1 and not layer.still then
				sequenceFade(e, layer, k, #list, each)
			end
			if close and layer.cut then
				-- (cleared, not faded: Roblox samples Transparency too coarsely for a step this short)
				local shown = layer.cut / 16
				e.Lifetime = NumberRange.new(each / shown)
				e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(shown * 0.4, 0),
					NumberSequenceKeypoint.new(1, 0) })
				task.delay((layer.delay or 0) + each, function()
					e:Clear()
				end)
			end
			local twin = if layer.ink then inkTwin(e) else nil
			e.Parent = where
			if twin then
				twin.Parent = where
			end
			local wait = (layer.delay or 0) + each * (k - 1)
			local function fire()
				if e.Parent then
					e:Emit(count)
				end
				if twin and twin.Parent then
					twin:Emit(count)
				end
			end
			if wait > 0 then
				task.delay(wait, fire)
			else
				fire()
			end
			if seconds > 0 and #list == 1 then
				e.Rate = count / layer.life
				e.Enabled = true
				task.delay(math.max(0, seconds - age), function()
					e.Enabled = false
				end)
			end
			if holder:IsA("Attachment") or o.keepHolder then
				Debris:AddItem(e, wait + each * 1.15 + seconds + 0.1)
				if twin then
					Debris:AddItem(twin, wait + each * 1.15 + seconds + 0.1)
				end
			end
		end
		played += 1
	end
	return played
end

---------------------------------------------------------------------------------------------- server
-- Server: a marker for `recipe` at `position`; the clients play it. Returns the marker (a sound can ride it).
function AnimeFX.at(position: Vector3, recipe: string, colour: Color3?, size: number?, seconds: number?): BasePart
	local part = Instance.new("Part")
	part.Name = "AnimeFX"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency, part.Size, part.Position = 1, Vector3.one, position
	part:SetAttribute("FX", recipe)
	part:SetAttribute("FXColor", colour)
	part:SetAttribute("FXSize", size or 6)
	part:SetAttribute("FXSeconds", seconds)
	part:SetAttribute("FXAt", Workspace:GetServerTimeNow())
	part:AddTag(AnimeFX.TAG)
	part.Parent = Workspace
	Debris:AddItem(part, AnimeFX.duration(recipe, seconds) + 0.5)
	return part
end

-- Server: a looping anime flame on `parent` (a torso, a molotov's mark) in `colour` for `seconds` (Trevor's rage,
-- Kiryu's Heat, a molotov's burn). The Unreal aura loop when uploaded, else the 2026-12-08 Flame sheet.
function AnimeFX.aura(parent: Instance, colour: Color3, seconds: number, size: number?, sheet: string?): ParticleEmitter?
	local name = sheet or "UAura"
	local loop = AnimeFX.SHEETS[name]
	if name == "UFire" and loop and loop ~= "" then
		colour = WHITE -- (the fire loop carries its own colours)
	end
	local water = name == "UGeyser" -- (water is not lit: its own baked colours, no glow)
	if water then
		colour = WHITE
	end
	local layer: Layer = if loop and loop ~= ""
		then { sheet = name, count = 0, size = 1, life = 0.55, speed = 1, rise = 4, light = if water then 0 else 0.4,
			bright = if water then 1 else 1.6 }
		else { sheet = "Flame", count = 0, size = 1, life = 0.6, speed = 2, rise = 6, light = 1 }
	local drawn = (size or 4) * (if loop and loop ~= "" then 2 else 1)
	local hd = if loop and loop ~= "" then hdSheets({ name }, drawn) else { layer.sheet :: string }
	local e = AnimeFX.emitter(layer, colour, drawn, if #hd == 1 then hd[1] else nil)
	if not e then
		return nil
	end
	if loop and loop ~= "" then
		e.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		e.LockedToPart = true
		-- (2026-12-21 late) a loop runs at FlipbookFramerate, which was left at 1 a second: each flame showed one frame
		-- for its whole 0.55 s. Now every particle plays its loop through once from a random frame (30 a second at most)
		e.FlipbookFramerate = NumberRange.new(math.min(30, (if e.FlipbookLayout == Enum.ParticleFlipbookLayout.Grid2x2 then 4 else 16)
			/ layer.life))
		e.FlipbookStartRandom = true
	end
	e.Rate = 12
	e.Enabled = true
	e.Parent = parent
	task.delay(seconds, function()
		e.Enabled = false
	end)
	Debris:AddItem(e, seconds + 1)
	return e
end

---------------------------------------------------------------------------------------------- client
local alive = 0

-- Gore off (the player's SETTINGS toggle, Combat.Gore.isOn): a gory recipe plays its clean stand-in, or nothing
AnimeFX.NO_GORE = {
	HitBody = "HitNoGore", HitHead = "HitHeadNoGore", SlashHit = "SlashNoGore", Sever = "", Decap = "", GoreSpray = "",
	GoreBlast = "", KillPop = "KillPop",
} :: { [string]: string }
local Gore: any = nil
local function goreSwap(recipe: string): string?
	local swap = AnimeFX.NO_GORE[recipe]
	if not swap or not RunService:IsClient() then
		return recipe
	end
	if not Gore then
		local ok, m = pcall(function()
			return require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("Gore"))
		end)
		Gore = if ok then m else false
	end
	if Gore and not Gore.isOn(game:GetService("Players").LocalPlayer) then
		return if swap == "" then nil else swap
	end
	return recipe
end

-- A recipe on a part of this screen's own, gone when its last particle is.
local function playHere(recipe: string, list: { Layer }, cframe: CFrame, colour: Color3?, size: number, o: { [string]: any }): number
	o.crowded = o.crowded or alive >= AnimeFX.MAX_ALIVE
	local part = Instance.new("Part")
	part.Name = "AnimeFXBurst"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency, part.Size, part.CFrame = 1, Vector3.one, cframe
	local played = playOn(part, list, colour, size, o)
	if played == 0 then
		part:Destroy()
		return 0
	end
	part.Parent = Workspace
	alive += 1
	task.delay(AnimeFX.duration(recipe, o.seconds) + 0.3, function()
		alive -= 1
		part:Destroy()
	end)
	return played
end

-- Client: play `recipe` at `cframe` on this screen only. opts: seconds (a cloud), crowded (only the first two layers).
-- Skipped past FAR studs from the camera; past MAX_ALIVE bursts only the first two layers play.
function AnimeFX.burst(recipe: string, cframe: CFrame, colour: Color3?, size: number?, opts: { [string]: any }?): number
	local name = goreSwap(recipe)
	if not name then
		return 0
	end
	recipe = name
	local list = AnimeFX.RECIPES[recipe]
	if not list or not RunService:IsClient() then
		return 0
	end
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - cframe.Position).Magnitude > AnimeFX.FAR then
		return 0
	end
	return playHere(recipe, list, cframe, colour, size or 6, table.clone(opts or {}))
end

-- Client: play `recipe` on a part or attachment that moves (a muzzle, a hand, a weapon). The emitters clean up.
function AnimeFX.attach(recipe: string, holder: Instance, colour: Color3?, size: number?, opts: { [string]: any }?): number
	local list = AnimeFX.RECIPES[recipe]
	if not list or not holder.Parent then
		return 0
	end
	local o = table.clone(opts or {})
	o.keepHolder = true
	return playOn(holder, list, colour, size or 6, o)
end

-- Client: play a marker's recipe on it (a burst older than 0.75 s, streamed in late, is skipped).
function AnimeFX.play(part: Instance): number
	if not part:IsA("BasePart") or not part:IsDescendantOf(Workspace) then
		return 0
	end
	local name = goreSwap(tostring(part:GetAttribute("FX")))
	local recipe = name and AnimeFX.RECIPES[name]
	if not recipe then
		return 0
	end
	local at = tonumber(part:GetAttribute("FXAt"))
	local seconds = tonumber(part:GetAttribute("FXSeconds")) or 0
	local age = if at then Workspace:GetServerTimeNow() - at else 0
	if age > seconds + 0.75 then
		return 0
	end
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - (part :: BasePart).Position).Magnitude > AnimeFX.FAR * 1.5 then
		return 0
	end
	local colour = part:GetAttribute("FXColor")
	local size = tonumber(part:GetAttribute("FXSize")) or 6
	local tint = if typeof(colour) == "Color3" then colour else nil
	if seconds == 0 then
		-- (not on the marker: a car's goes after 3 s, a rocket's after 2, and took 6 s of smoke with it in one frame)
		return playHere(name :: string, recipe, (part :: BasePart).CFrame, tint, size, { age = age })
	end
	return playOn(part, recipe, tint, size, { seconds = seconds, age = age })
end

-- Client: the sprint lines, the skid out of a sprint and the roll on every player near the camera (one 10 Hz check).
-- (2026-12-21 late; developer: "When i sprint, the lines need to be stright and not side ways unless the player is moving
-- side ways", "I don't see the vfx lines when the player swiftly crouches", "I don'T see any swirl roll"; pickers "White
-- wind lines", "Crouch out of a sprint") The lines are Trails from spots over the body on the HumanoidRootPart, which does
-- not bob or lean, so each line is the path the body actually took: straight running straight, sideways only when moving
-- sideways (the old torso wake was particles thrown from a swaying torso). The dust stays at the heels. The server's
-- IsSprinting and RollingUntil on the root drive them; a crouch is the root's IsCrouching (your own client) or the
-- character's Stealth (everyone's, from the server).
AnimeFX.SPRINT_RANGE = 160 -- studs from the camera
AnimeFX.SPRINT_MIN_SPEED = 18 -- studs/s across the ground
AnimeFX.SPRINT_LINES = 7 -- wind lines (phones: 4)
AnimeFX.LINE_LIFE = 0.26 -- s a line's point lives: about 8 studs of line at a sprint
AnimeFX.SKID_GRACE = 0.6 -- s: a crouch this soon after running fast is a skid out of the sprint
AnimeFX.SKID_TIME = 0.5 -- s the lines stay on through the skid
AnimeFX.ROLL_TIME = 0.75 -- s the hand and foot ribbons draw (RollAuthority: 0.62 s, a sprint roll 0.74 s)
-- The roll's three effects (2026-12-21 night; developer: "The rolling feels not hd, I want 3 effects for this. Something
-- similar like this video ... Basically same but replace dash animatuon with rolling"), the reference dash's three, all
-- drawn as Trails with 1024 px textures (crisp at any size): (1) strand ribbons from the hands and feet, (2) two wind
-- arcs swept round the body (a Trail between two radii on a turning part, flat to its plane), (3) a ring burst at the
-- feet with streaks rising from it. The dust puff stays (2026-12-21: "No, add that puff back.").
AnimeFX.RIBBON_LIFE = 0.42 -- s a ribbon point lives
AnimeFX.RIBBON_FADE = 0.4 -- s the roll's ribbons take to fade out at its end (2026-12-22)
AnimeFX.SWEEP = { inner = 2.4, outer = 4.6, degrees = 240, time = 0.32, life = 0.26 } -- the wind arcs (studs, s)
AnimeFX.RISERS = 10 -- streaks rising from the ring (phones: 6)
-- where the lines leave the body (root space, studs: x across, y up, z back), the first SPRINT_LINES of them. (2026-12-21
-- night; developer: "the lines start from the back of the torso"; picker "Out of the torso's back"): all inside the back
-- of the torso, shoulders to hips (R15 torso: 2 wide, y -1 to 1, back face at z 0.5), a little less deep higher up
-- where a running lean brings the back forward, so each line comes out of the back with no gap (they spread head to knees
-- and stood 0.3 to 0.5 back, a gap behind a leaning runner, until then)
local LINE_SPOTS = {
	Vector3.new(-0.6, 0.75, 0.3), Vector3.new(0.6, 0.55, 0.32), Vector3.new(-0.2, -0.3, 0.4), Vector3.new(0.4, 0.15, 0.36),
	Vector3.new(0.75, -0.7, 0.42), Vector3.new(-0.75, -0.55, 0.42), Vector3.new(0.05, 0.95, 0.28),
}
AnimeFX.LINE_SPOTS = LINE_SPOTS -- (where each line starts until the torso is found, and on a rig with none)
-- (2026-12-22; developer: "when he sprints, he slants his body forward so there is that diagonal space ... the white lines
-- emerge as if the torso is straight but in reality, it's slanted") each frame a line starts inside the back of the torso
-- as it really leans. Measured at a 38 studs/s sprint: the UpperTorso pitched 28 degrees forward, its centre 0.45 studs
-- ahead of the root and 0.3 down, so lines fixed to the root began up to 0.8 studs behind the back. The attachments stay on
-- the root and only their height and depth follow the torso, smoothed over LEAN_SMOOTH s: across stays put, so the lines
-- stay straight (the 2026-12-21 rule) and the stride's bob draws no waves.
-- On the UpperTorso (R6: Torso): x, y as fractions of its half width and half height, z of its half depth (+ is its back).
local LINE_BACK = {
	Vector3.new(-0.6, 0.8, 0.6), Vector3.new(0.6, 0.55, 0.6), Vector3.new(-0.2, -0.5, 0.7), Vector3.new(0.4, 0.05, 0.65),
	Vector3.new(0.75, -0.9, 0.7), Vector3.new(-0.75, -0.8, 0.7), Vector3.new(0.05, 0.92, 0.55),
}
AnimeFX.LINE_BACK = LINE_BACK
AnimeFX.LEAN_SMOOTH = 0.1 -- s
local LIMBS = { -- R15, then R6 (offset down the limb to the hand or foot)
	{ "LeftHand", 0 }, { "RightHand", 0 }, { "LeftFoot", 0 }, { "RightFoot", 0 },
	{ "Left Arm", -0.9 }, { "Right Arm", -0.9 }, { "Left Leg", -0.9 }, { "Right Leg", -0.9 },
}
type Mover = {
	root: BasePart,
	humanoid: Humanoid,
	lines: { Trail },
	dust: ParticleEmitter,
	limbs: { Trail }?,
	fastAt: number,
	skidUntil: number,
	on: boolean,
	torso: BasePart?,
	spots: { Vector3 }, -- each line's start now (root space), smoothed
	halves: { Vector3 }, -- half of each line's width, attachment 1 minus 0 over 2
	snap: boolean, -- the next follow jumps straight to the torso (a line just turned on)
}
local movers: { [Model]: Mover } = {}

-- (2026-12-22, developer: "Make the white lines trail fade out from both sprint and roll") a white line never vanishes at
-- once: lineOff lets it keep drawing while its whole length fades to nothing over `seconds`, then turns it off and clears it
-- (cleared, or what it drew in the fade would show again at full strength when its transparency comes back).
AnimeFX.LINE_FADE = 0.35 -- s a sprint line takes to fade out
local fading: { [Trail]: { base: NumberSequence, t0: number, time: number } } = {}
local function lineOn(t: Trail)
	local f = fading[t]
	if f then
		fading[t] = nil
		t.Transparency = f.base
	end
	t.Enabled = true
end
local function lineOff(t: Trail, seconds: number?)
	if fading[t] or not t.Enabled then
		return
	end
	fading[t] = { base = t.Transparency, t0 = os.clock(), time = seconds or AnimeFX.LINE_FADE }
end
local function stepFades()
	if next(fading) == nil then
		return
	end
	local now = os.clock()
	for t, f in fading do
		local k = (now - f.t0) / f.time
		if k >= 1 or not t.Parent then
			fading[t] = nil
			t.Enabled = false
			t:Clear()
			t.Transparency = f.base
		else
			local e = 1 - (1 - k) * (1 - k) -- (eases out: most of it goes early, the last wisps linger)
			local keys = {}
			for _, kp in f.base.Keypoints do
				table.insert(keys, NumberSequenceKeypoint.new(kp.Time, kp.Value + (1 - kp.Value) * e))
			end
			t.Transparency = NumberSequence.new(keys)
		end
	end
end

-- A white wind line: a Trail between two attachments `width` apart (its thickness), bright at its head, gone at its tail
local function windLine(parent: BasePart, at: Vector3, across: Vector3, width: number, life: number, opacity: number,
	opts: { tex: string?, flat: boolean? }?): Trail
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "WindLine0", "WindLine1"
	a0.Position, a1.Position = at - across * width / 2, at + across * width / 2
	a0.Parent, a1.Parent = parent, parent
	local t = Instance.new("Trail")
	t.Name = "WindLine"
	t.Attachment0, t.Attachment1 = a0, a1
	t.FaceCamera = not (opts and opts.flat)
	t.Lifetime = life
	t.MinLength = 0.05
	t.Color = ColorSequence.new(WHITE)
	local clear = 1 - opacity
	t.Transparency = NumberSequence.new({ -- (a soft head, then full, then gone: it fades in and out like every effect; the
		-- head firmer since 2026-12-21 night so a line starts at the body)
		NumberSequenceKeypoint.new(0, math.min(1, clear + 0.15)), NumberSequenceKeypoint.new(0.05, clear),
		NumberSequenceKeypoint.new(0.55, clear + (1 - clear) * 0.4), NumberSequenceKeypoint.new(1, 1),
	})
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) })
	t.LightEmission = 0.6
	t.Brightness = 2
	t.LightInfluence = 0
	local tex = if opts and opts.tex then AnimeFX.SHEETS[opts.tex] else AnimeFX.SHEETS.UWindTrail
	if tex and tex ~= "" then -- (the drawn line: a hot core with a soft wisp, two breaks; or the roll's own textures)
		t.Texture = tex
		t.TextureMode = Enum.TextureMode.Stretch
		t.WidthScale = NumberSequence.new(1)
	end
	t.Enabled = false
	t.Parent = parent
	return t
end
local function lineWidth(): number
	return if (AnimeFX.SHEETS.UWindTrail or "") ~= "" then 0.45 else 0.14
end

local function setLines(m: Mover, on: boolean)
	if m.on ~= on then
		m.on = on
		m.snap = on
		for _, t in m.lines do
			if on then
				lineOn(t)
			else
				lineOff(t)
			end
		end
	end
end

-- (2026-12-22) shared with VehicleFX: a nitro's wind streaks are the same white lines, fading out the same way
AnimeFX.windLine = windLine
AnimeFX.lineOn = lineOn
AnimeFX.lineOff = lineOff

-- Each frame: every shown line's start onto the back of its leaning torso (LINE_BACK)
local function followLines(dt: number)
	local a = 1 - math.exp(-dt / AnimeFX.LEAN_SMOOTH)
	for character, m in movers do
		local first = m.lines[1]
		if not (m.on or (first and fading[first])) then
			continue
		end
		local torso = m.torso
		if not (torso and torso.Parent) then
			torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
			m.torso = torso
			if not torso then
				continue
			end
		end
		local tcf, rcf, half = torso.CFrame, m.root.CFrame, torso.Size / 2
		for i, t in m.lines do
			local s = LINE_BACK[i]
			if not s then
				break
			end
			local rel = rcf:PointToObjectSpace(tcf:PointToWorldSpace(Vector3.new(s.X * half.X, s.Y * half.Y, s.Z * half.Z)))
			local want = Vector3.new(s.X * half.X, rel.Y, rel.Z)
			local cur = m.spots[i]
			cur = if m.snap or not cur then want else cur:Lerp(want, a)
			m.spots[i] = cur
			local h = m.halves[i]
			local a0, a1 = t.Attachment0, t.Attachment1
			if a0 and a1 and h then
				a0.Position, a1.Position = cur - h, cur + h
			end
		end
		m.snap = false
	end
end

-- The roll's hand and foot ribbons (built on the first roll seen)
-- (2) A wind arc: a flat Trail between two radii on an invisible part that follows the root and turns `degrees` about the
-- roll's axis (the body's right) in `time` s, easing out; `tilt` rolls the arc's plane about the way it goes.
local function sweepArc(root: BasePart, along: Vector3, tilt: number, delay: number)
	task.delay(delay, function()
		if not root.Parent then
			return
		end
		local S = AnimeFX.SWEEP
		local p = Instance.new("Part")
		p.Name = "AnimeFXSweep"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency, p.Size = 1, Vector3.one * 0.2
		local t = windLine(p, Vector3.new(0, (S.inner + S.outer) / 2, 0), Vector3.yAxis, S.outer - S.inner, S.life, 0.9,
			{ tex = "UWindSweep", flat = true })
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.55) })
		local frame = CFrame.lookAt(Vector3.zero, along) * CFrame.Angles(0, 0, math.rad(tilt))
		local function place(k: number)
			local e = math.sin(k * math.pi / 2) -- (a sine ease: about 20 degrees a frame at most, so the rim stays round;
			-- a cubic ease stepped 45 degrees in the first frames and drew a polygon)
			p.CFrame = CFrame.new(root.Position) * frame * CFrame.Angles(-math.rad(S.degrees * e), 0, 0)
		end
		place(0)
		p.Parent = Workspace
		t.Enabled = true
		local start = os.clock()
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local k = math.min(1, (os.clock() - start) / S.time)
			place(k)
			if k >= 1 then
				conn:Disconnect()
				lineOff(t, S.life) -- (fades where it stopped)
				Debris:AddItem(p, S.life + 0.15)
			end
		end)
	end)
end

-- (3) The ring burst at the feet: the flat rings (R.RollRing) and white streaks rising from a circle round the body
local function ringBurst(feet: Vector3)
	AnimeFX.burst("RollRing", CFrame.new(feet), nil, 6)
	local n = if PHONE then 6 else AnimeFX.RISERS
	local p = Instance.new("Part")
	p.Name = "AnimeFXRisers"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency, p.Size, p.CFrame = 1, Vector3.one * 0.2, CFrame.new(feet)
	local risers = {}
	for i = 1, n do
		local a = (i + math.random() * 0.4) / n * math.pi * 2
		local r = 2.6 + math.random() * 0.9
		local t = windLine(p, Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), Vector3.new(-math.sin(a), 0, math.cos(a)),
			0.22, 0.16, 0.9)
		table.insert(risers, { t = t, rise = 6 + math.random() * 4, wait = math.random() * 0.08 })
	end
	p.Parent = Workspace
	local start = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock() - start
		for _, r in risers do
			local k = math.clamp((now - r.wait) / 0.3, 0, 1)
			if k > 0 and k < 1 and not r.t.Enabled then
				r.t.Enabled = true
			end
			local y = r.rise * (1 - (1 - k) ^ 2)
			local a0, a1 = r.t.Attachment0 :: Attachment, r.t.Attachment1 :: Attachment
			a0.Position = Vector3.new(a0.Position.X, y, a0.Position.Z)
			a1.Position = Vector3.new(a1.Position.X, y, a1.Position.Z)
			if k >= 1 then
				lineOff(r.t, 0.2)
			end
		end
		if now > 0.45 then
			conn:Disconnect()
			Debris:AddItem(p, 0.45)
		end
	end)
end

-- The roll's three effects on `root` (the ribbons are the caller's: they live on the limbs)
function AnimeFX.rollFX(root: BasePart)
	local v = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local along = if v.Magnitude > 4 then v.Unit else root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if along.Magnitude < 0.1 then
		along = Vector3.zAxis
	end
	along = along.Unit
	sweepArc(root, along, 0, 0)
	if not PHONE then
		sweepArc(root, along, 50, 0.12)
	end
	ringBurst(root.Position - Vector3.new(0, 2.9, 0))
end

local function limbTrails(character: Model): { Trail }
	local out = {}
	for _, l in LIMBS do
		local part = character:FindFirstChild(l[1])
		if part and part:IsA("BasePart") then
			-- (2026-12-21 night) the reference's ribbons: five strands fanning out, 0.9 wide, about 12 studs long
			table.insert(out, windLine(part, Vector3.new(0, l[2], 0), Vector3.yAxis, 0.9, AnimeFX.RIBBON_LIFE, 0.95,
				{ tex = "UStrandTrail" }))
		end
	end
	return out
end

local function watchMover(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not (root and humanoid) or movers[character] then
		return
	end
	local heels = Instance.new("Attachment")
	heels.Name = "SprintFX"
	heels.Position = Vector3.new(0, -2.3, 0.9)
	local dust = AnimeFX.emitter({ sheet = "USmoke", count = 0, size = 1, life = 0.4, speed = 2.5, spread = 35, rise = 1.5,
		dir = Enum.NormalId.Back, colour = C(205, 185, 150), z = 0.3 }, nil, 1)
	if not dust then
		heels:Destroy()
		return
	end
	dust.Rate = if PHONE then 1.5 else 3
	dust.Parent = heels
	heels.Parent = root
	local lines = {}
	for i = 1, if PHONE then 4 else AnimeFX.SPRINT_LINES do
		local life = AnimeFX.LINE_LIFE * (0.8 + 0.4 * ((i * 37) % 10) / 10) -- (staggered lengths)
		table.insert(lines, windLine(root, LINE_SPOTS[i], Vector3.yAxis, lineWidth(), life, if i <= 2 then 0.85 else 0.65))
	end
	local halves = {}
	for i, t in lines do
		local a0, a1 = t.Attachment0 :: Attachment, t.Attachment1 :: Attachment
		halves[i] = (a1.Position - a0.Position) / 2
	end
	local m: Mover = { root = root, humanoid = humanoid, lines = lines, dust = dust, fastAt = 0, skidUntil = 0, on = false,
		spots = {}, halves = halves, snap = false }
	movers[character] = m
	local function near(): boolean
		local camera = Workspace.CurrentCamera
		return camera ~= nil and (camera.CFrame.Position - root.Position).Magnitude <= AnimeFX.SPRINT_RANGE
	end
	-- crouching out of a sprint: the lines hold on through the skid, dust and white streaks thrown back the way you came
	local function crouched()
		local now = os.clock()
		if now - m.fastAt > AnimeFX.SKID_GRACE or now < m.skidUntil + 0.5 or not near() then
			return
		end
		m.fastAt = 0 -- (your own crouch is seen twice: IsCrouching here, then Stealth from the server)
		m.skidUntil = now + AnimeFX.SKID_TIME
		setLines(m, true)
		local v = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		local back = if v.Magnitude > 2 then -v.Unit else -root.CFrame.LookVector
		local feet = root.Position - Vector3.new(0, 2.6, 0)
		AnimeFX.burst("CrouchSkid", CFrame.lookAt(feet, feet + back), nil, 3)
	end
	root:GetAttributeChangedSignal("IsCrouching"):Connect(function()
		if root:GetAttribute("IsCrouching") == true then
			crouched()
		end
	end)
	character:GetAttributeChangedSignal("Stealth"):Connect(function()
		if character:GetAttribute("Stealth") ~= nil then
			crouched()
		end
	end)
	-- a roll: every new stamp is a new roll (RollAuthority stamps the server's own os.clock, which no client can compare
	-- with; until 2026-12-21 late this checked it against GetServerTimeNow, so the roll never played)
	root:GetAttributeChangedSignal("RollingUntil"):Connect(function()
		if typeof(root:GetAttribute("RollingUntil")) ~= "number" or not near() then
			return
		end
		AnimeFX.attach("Roll", root, nil, 6)
		AnimeFX.rollFX(root)
		local limbs = m.limbs or limbTrails(character)
		m.limbs = limbs
		for _, t in limbs do
			lineOn(t)
		end
		task.delay(AnimeFX.ROLL_TIME, function()
			for _, t in limbs do
				lineOff(t, AnimeFX.RIBBON_FADE)
			end
		end)
	end)
	character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(Workspace) then
			movers[character] = nil
		end
	end)
end
local function stepMovers()
	local camera = Workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position
	local now = os.clock()
	for _, m in movers do
		local v = m.root.AssemblyLinearVelocity
		local fast = m.root:GetAttribute("IsSprinting") == true and m.humanoid.FloorMaterial ~= Enum.Material.Air
			and m.humanoid.Health > 0 and Vector3.new(v.X, 0, v.Z).Magnitude >= AnimeFX.SPRINT_MIN_SPEED
		if fast then
			m.fastAt = now
		end
		local near = eye ~= nil and (eye - m.root.Position).Magnitude <= AnimeFX.SPRINT_RANGE
		local running = fast and near
		setLines(m, running or now < m.skidUntil)
		if m.dust.Enabled ~= running then
			m.dust.Enabled = running
		end
	end
end

-- Client: air sucked into a point (2026-12-21 evening; developer, the crate: "it sucks so much air particles"): streaks and
-- specks born on a sphere of `radius` studs flying inward to `at` for `seconds`, with a glow that swells. Phones: half.
function AnimeFX.suck(at: Vector3, radius: number, colour: Color3?, seconds: number): ()
	local streak, speck = AnimeFX.SHEETS.UStreak, AnimeFX.SHEETS.USpeck
	if not (streak and speck) then
		return
	end
	local ball = Instance.new("Part")
	ball.Name = "AnimeFXSuck"
	ball.Shape = Enum.PartType.Ball
	ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
	ball.Transparency = 1
	ball.Size = Vector3.one * radius * 2
	ball.Position = at
	local function inward(texture: string, size: number, rate: number, bright: number): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Texture = texture
		e.Shape = Enum.ParticleEmitterShape.Sphere
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Rotation = NumberRange.new(-90)
		e.Speed = NumberRange.new(radius * 2.2, radius * 2.8) -- (it reaches the centre in about 0.4 s)
		e.Lifetime = NumberRange.new(0.36, 0.42)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(1, size) })
		e.Color = ColorSequence.new(colour or WHITE)
		e.LightEmission, e.Brightness, e.LightInfluence = 0.8, bright, 0
		e.Rate = if PHONE then rate * 0.5 else rate
		e.Parent = ball
		AnimeFX.softenEmitter(e)
		return e
	end
	inward(streak, radius * 0.16, 70, 3)
	inward(speck, radius * 0.03, 40, 4)
	ball.Parent = Workspace
	AnimeFX.burst("Coil", CFrame.new(at), colour, radius * 0.5)
	task.delay(seconds, function()
		for _, e in ball:GetChildren() do
			if e:IsA("ParticleEmitter") then
				e.Enabled = false
			end
		end
		Debris:AddItem(ball, 0.6)
	end)
end

-- Client: anime focus lines on the screen (2026-12-21 evening; developer, the crate: "anime lines in the background"):
-- thin white wedges from the edges toward a clear centre, a new set 24 times a second, for `seconds`. Behind the HUD.
function AnimeFX.focusLines(seconds: number, colour: Color3?, centre: Vector2?): ()
	local player = game:GetService("Players").LocalPlayer
	local gui = player and player:FindFirstChildOfClass("PlayerGui")
	local camera = Workspace.CurrentCamera
	if not (gui and camera) then
		return
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "AnimeFXFocusLines"
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = -10
	screen.ResetOnSpawn = false
	local lines: { Frame } = {}
	for i = 1, if PHONE then 26 else 40 do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = colour or WHITE
		f.Active = false
		f.Parent = screen
		lines[i] = f
	end
	screen.Parent = gui
	local started = os.clock()
	local acc = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - started
		if t >= seconds or not screen.Parent then
			conn:Disconnect()
			screen:Destroy()
			return
		end
		acc += dt
		if acc < 1 / 24 then
			return
		end
		acc = 0
		local size = camera.ViewportSize
		local c = centre or size / 2
		local reach = size.Magnitude * 0.6
		local inner = math.min(size.X, size.Y) * (0.32 + 0.06 * math.sin(t * 9))
		local fade = math.clamp(math.min(t / 0.12, (seconds - t) / 0.2), 0, 1)
		for _, f in lines do
			local a = math.random() * math.pi * 2
			local r0 = inner * (0.9 + 0.4 * math.random())
			local len = reach - r0
			local mid = r0 + len / 2
			f.Position = UDim2.fromOffset(c.X + math.cos(a) * mid, c.Y + math.sin(a) * mid)
			f.Size = UDim2.fromOffset(len, 1 + math.random() * 3)
			f.Rotation = math.deg(a)
			f.BackgroundTransparency = 1 - fade * (0.35 + 0.5 * math.random())
		end
	end)
end

-- Client: speed lines at the screen's edges while `on` (2026-12-22, nitro; picker "Cartoon jets + burst": "anime speed
-- lines on your own screen while boosting"). Thin white streaks born round an oval that keeps the middle (the car) clear,
-- each sliding out to the edge and thinning away; the whole overlay fades in over SPEED_IN s and out over SPEED_OUT s.
-- One overlay: calling it again only turns it towards on or off. Lighter than focusLines (the crate's, removed 2026-12-22).
AnimeFX.SPEED_IN, AnimeFX.SPEED_OUT = 0.15, 0.4
type SpeedLine = { f: Frame, a: number, t: number, life: number, w: number }
local speed: { screen: ScreenGui, lines: { SpeedLine }, level: number, on: boolean }? = nil
function AnimeFX.speedLines(on: boolean): ()
	if speed then
		speed.on = on
		return
	end
	local player = game:GetService("Players").LocalPlayer
	local gui = player and player:FindFirstChildOfClass("PlayerGui")
	local camera = Workspace.CurrentCamera
	if not (on and gui and camera) then
		return
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "AnimeFXSpeedLines"
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = -10
	screen.ResetOnSpawn = false
	local lines: { SpeedLine } = {}
	for _ = 1, if PHONE then 16 else 28 do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = WHITE
		f.BackgroundTransparency = 1
		f.Active = false
		f.Parent = screen
		table.insert(lines, { f = f, a = math.random() * math.pi * 2, t = math.random() * 0.3, life = 0.3, w = 1 })
	end
	screen.Parent = gui
	local state = { screen = screen, lines = lines, level = 0, on = true }
	speed = state
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function(dt)
		state.level = math.clamp(state.level + (if state.on then dt / AnimeFX.SPEED_IN else -dt / AnimeFX.SPEED_OUT), 0, 1)
		if (state.level <= 0 and not state.on) or not screen.Parent then
			conn:Disconnect()
			screen:Destroy()
			speed = nil
			return
		end
		local size = camera.ViewportSize
		local c = size / 2
		for _, l in lines do
			l.t += dt
			if l.t >= l.life then -- (a new streak somewhere else round the oval)
				l.t, l.life = 0, 0.22 + math.random() * 0.2
				l.a, l.w = math.random() * math.pi * 2, 1 + math.random() * 2.5
			end
			local k = l.t / l.life
			local dir = Vector2.new(math.cos(l.a), math.sin(l.a))
			local edge = (dir * size / 2).Magnitude -- (an oval the screen's shape)
			local r0 = edge * (0.62 + 0.55 * k) -- (born at 62 % of the way out, slides off the edge)
			local len = edge * (0.18 + 0.25 * k)
			local mid = c + dir * (r0 + len / 2)
			l.f.Position = UDim2.fromOffset(mid.X, mid.Y)
			l.f.Size = UDim2.fromOffset(len, l.w * (1 - k * 0.6))
			l.f.Rotation = math.deg(l.a)
			l.f.BackgroundTransparency = 1 - state.level * 0.7 * math.sin(k * math.pi)
		end
	end)
end

-- Client: an impact frame (the anime hit flash): the screen goes white, then inverted-dark for a frame each.
function AnimeFX.impactFrame(): ()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "AnimeFXImpactFrame"
	cc.Brightness, cc.Contrast, cc.Saturation = 0.6, 1.2, -1
	cc.Parent = game:GetService("Lighting")
	task.delay(0.05, function()
		cc.Brightness, cc.Contrast = -0.25, 2.4
	end)
	task.delay(0.1, function()
		cc:Destroy()
	end)
end

-- Client: play every marker as it arrives.
function AnimeFX.start()
	task.spawn(MeshFX.warm) -- (the 3D shapes, built once in the background)
	CollectionService:GetInstanceAddedSignal(AnimeFX.TAG):Connect(function(part)
		AnimeFX.play(part)
	end)
	-- every other emitter a script builds (or the server sends) fades in and out too, once, as it arrives
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ParticleEmitter") and not d:GetAttribute("SoftEdges") then
			AnimeFX.softenEmitter(d)
		end
	end)
	for _, d in Workspace:GetDescendants() do
		if d:IsA("ParticleEmitter") and not d:GetAttribute("SoftEdges") then
			AnimeFX.softenEmitter(d)
		end
	end
	-- the sprint lines, the skid and the roll on every player
	local Players = game:GetService("Players")
	local function onPlayer(plr: Player)
		plr.CharacterAdded:Connect(function(c)
			task.spawn(watchMover, c)
		end)
		if plr.Character then
			task.spawn(watchMover, plr.Character)
		end
	end
	for _, plr in Players:GetPlayers() do
		onPlayer(plr)
	end
	Players.PlayerAdded:Connect(onPlayer)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.1 then
			acc = 0
			stepMovers()
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		followLines(dt)
		stepFades()
	end)
end

return AnimeFX

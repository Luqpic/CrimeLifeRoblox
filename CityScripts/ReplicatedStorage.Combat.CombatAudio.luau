--!strict
-- Every combat sound this client plays, from one place (2026-12-17 later, the combat sound overhaul; developer: "I need
-- gore sounds to each type of hit and their injury sounds" and the pasted combat audio brief; pickers "Real recorded
-- voices", "Punchy, not gross", "Sliders on the player card"; then "You can also use sounds from creator store too if
-- there's better sounds").
--
-- The mix (static SoundGroups under SoundService.Main, built in Edit): Combat (the Combat slider; Glue compresses a big
-- fight, LowHealth muffles it under LOW_HEALTH) holds Outdoor (a short slap), Indoor (a room), Far (the air takes the
-- highs, a long tail), Impacts, Bodies, Voices. Ambience (its slider) ducks under Combat by a side chain; Interface (its
-- slider) carries the menu sounds and the hit marks. Each player's sliders are player attributes VolCombat, VolAmbience,
-- VolInterface (saved with the profile, Persistence.Scripts.GoreSetting).
--
-- The sets: Roblox's licensed Pro Sound Effects library (free in every experience; Art/Audio/store.py lists it, user
-- uploads are never used: most rip other games), each take measured in Studio with an AudioAnalyzer (length, peak, rms,
-- where its hit lands; `offset` skips a slow lead-in so the hit lands on the frame) and levelled to its set's `target`
-- rms. A few house sounds (UI.SoundIds: grunts, the thud, explosions, the heartbeat) keep their own volumes. Gore sets
-- (gore = true) are silent with Gore off (the GORE button).
--
-- Playback: a pool of Sounds (POOL_3D at points on Terrain attachments, POOL_2D on this screen), never a new instance per
-- play; a full pool takes over its oldest sound of no higher priority. Each set keeps a minimum gap between plays, so
-- full auto or eight shotgun pellets never stack into one blast, and never plays the same take twice running.
--
-- The server's cues (block, parry, explosions) come over Combat.Remotes.CombatCue (CombatAudio.cue, server side); hits
-- and gore come from NpcHitReact and GoreClient, shots from ShotReplication and the viewmodel, impacts and flybys from
-- Blaster.Utility.drawRayResults. Others' reloads are heard from their Tool's _reloading attribute (no remote).
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Gore = require(script.Parent:WaitForChild("Gore"))
local HouseSounds = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("SoundIds")) :: any

local CombatAudio = {}

------------------------------------------------------------------------------------------------ the sets
-- id (a Store asset id, or a house rbxassetid string), rms dB as measured (or volume as set), offset s (where its hit is)
export type Take = { id: number | string, rms: number?, volume: number?, offset: number? }
export type Set = {
	takes: { Take }, target: number, group: string, gore: boolean?, gap: number?, min: number?, max: number?,
	jitter: number?, priority: number?, cut: number?,
}
local function house(name: string, volume: number): Take
	return { id = HouseSounds[name] or "", volume = volume }
end

CombatAudio.SETS = {
	-- a round into a body: Pig Hit Meaty Impact (short, fleshy); a shotgun, a heavy round or a stagger: Body Hit Wet
	FleshBullet = { group = "Bodies", target = -20, gore = true, gap = 0.04, takes = {
		{ id = 9117359769, rms = -14.2 }, { id = 9117359778, rms = -14.5 }, { id = 9117359633, rms = -15.2 } } },
	FleshHeavy = { group = "Bodies", target = -18, gore = true, gap = 0.06, takes = {
		{ id = 9113520310, rms = -12.6 }, { id = 9113520076, rms = -13.1 } } },
	-- with Gore off a hit is the house thud (UI.SoundIds BodyHit, as before)
	Thud = { group = "Bodies", target = 0, gap = 0.04, takes = { house("BodyHit", 0.6) } },
	-- a blade's wet layer, well under the weapon's own Hit (picker "One clean weapon hit", 2026-12-03): no thump in it
	FleshSlash = { group = "Bodies", target = -26, gore = true, gap = 0.12, takes = {
		{ id = 9114483898, rms = -27.4, offset = 0.15 }, { id = 9114484243, rms = -26.9, offset = 0.1 } } },
	FleshStab = { group = "Bodies", target = -26, gore = true, gap = 0.12, takes = {
		{ id = 9114487369, rms = -24.7 }, { id = 9114486901, rms = -26.1, offset = 0.05 },
		{ id = 9114487171, rms = -26.2, offset = 0.05 } } },
	BoneCrack = { group = "Bodies", target = -20, gore = true, gap = 0.1, takes = {
		{ id = 9113542208, rms = -19.7, offset = 0.12 }, { id = 9113542363, rms = -18.6, offset = 0.12 },
		{ id = 9113542856, rms = -24.3, offset = 0.14 } } },
	-- a limb off: Squishy Bone Cracks (wet and a crack, short), a quick spurt after it
	Sever = { group = "Bodies", target = -18, gore = true, gap = 0.1, priority = 3, cut = 1.1, takes = {
		{ id = 9119560180, rms = -31.6, offset = 0.18 }, { id = 9119558965, rms = -30.8, offset = 0.66 } } },
	Spurt = { group = "Bodies", target = -27, gore = true, gap = 0.1, cut = 0.7, takes = {
		{ id = 9113464462, rms = -23.4 }, { id = 9113464550, rms = -25.1 } } },
	-- bullets on the world, by surface (CombatAudio.SURFACE); Wall Impact is a bullet into plaster, Bullet Impact into a wall
	Concrete = { group = "Impacts", target = -24, gap = 0.03, min = 4, max = 90, takes = {
		{ id = 9120483953, rms = -14.5 }, { id = 9113632114, rms = -14.9, offset = 0.04 },
		{ id = 9113632382, rms = -14.0, offset = 0.07 } } },
	Metal = { group = "Impacts", target = -24, gap = 0.03, min = 4, max = 110, takes = {
		{ id = 9119915230, rms = -15.9 }, { id = 9119915228, rms = -12.6 }, { id = 9116691709, rms = -19.9 } } },
	Wood = { group = "Impacts", target = -23, gap = 0.03, min = 4, max = 90, takes = {
		{ id = 9120962381, rms = -19.0 }, { id = 9120962638, rms = -19.1, offset = 0.1 },
		{ id = 9120962232, rms = -21.3, offset = 0.12 } } },
	Glass = { group = "Impacts", target = -23, gap = 0.05, min = 4, max = 100, takes = {
		{ id = 9113631735, rms = -17.4 }, { id = 9113631722, rms = -18.5, offset = 0.04 } } },
	Dirt = { group = "Impacts", target = -25, gap = 0.03, min = 4, max = 80, takes = {
		{ id = 9118598279, rms = -15.0 }, { id = 9118598288, rms = -14.9 }, { id = 9118597103, rms = -15.9 } } },
	Water = { group = "Impacts", target = 0, gap = 0.05, min = 4, max = 80, takes = { house("Splash", 0.3) } },
	Ricochet = { group = "Impacts", target = -26, gap = 0.25, min = 4, max = 120, takes = {
		{ id = 9118168320, rms = -15.8 }, { id = 9118168585, rms = -15.5 }, { id = 9118168291, rms = -17.3 } } },
	-- a round passing close by this camera (Bullet Whiz, Whoosh By)
	Flyby = { group = "Impacts", target = -20, gap = 0.12, min = 2, max = 30, priority = 2, takes = {
		{ id = 9113634361, rms = -20.1 }, { id = 9113634444, rms = -16.8, offset = 0.12 } } },
	-- voices (picker "Real recorded voices"): men's grunts are the house ones (as before); women's hurt and loss, a man's
	-- loss (Male Screams In Pain, cut short: "Punchy, not gross"), the choke on a decapitation, a downed body's breath
	GruntM = { group = "Voices", target = 0, gap = 0.15, min = 8, max = 120, takes = {
		house("Grunt1", 0.55), house("Grunt2", 0.55), house("Grunt3", 0.55), house("Grunt4", 0.55) } },
	HurtF = { group = "Voices", target = -21, gap = 0.15, min = 8, max = 120, takes = {
		{ id = 9114399467, rms = -20.9 }, { id = 9114399465, rms = -22.1 }, { id = 9114400180, rms = -22.4 } } },
	AgonyM = { group = "Voices", target = -19, gore = true, gap = 0.3, priority = 3, cut = 1.5, min = 8, max = 130, takes = {
		{ id = 9116454870, rms = -26.3, offset = 0.12 }, { id = 9116455270, rms = -23.4, offset = 0.82 } } },
	AgonyF = { group = "Voices", target = -19, gore = true, gap = 0.3, priority = 3, cut = 1.3, min = 8, max = 130, takes = {
		{ id = 9114399323, rms = -29.2 }, { id = 9114399356, rms = -27.1 } } },
	-- (2026-12-22; developer: "Add Hurt sounds for enemies for when they get hurt by us, use creator store sound for this.
	-- Different hits have different sounds"; picker "A voice per hit type") a voice per hit, men and women their own, every
	-- take Pro Sound Effects (Roblox's licensed library: Male Scream Short Yelling Bursts, Female Voices 2 Women Short
	-- Screams Yells), measured in Studio (AudioAnalyzer: active length, rms, brightness) and sorted by it: the short dark
	-- ones an "oof" for a punch or a bat, the short bright ones a cut-off yelp for a headshot, the mid ones a pained grunt
	-- for a round, the long bright ones a sharp cry for a blade, the long dark ones a yell for a blast or a fire.
	-- CombatAudio.HURT_VOICES maps a hit's kind to its pair; gore keeps its agony (AgonyM / AgonyF).
	OofM = { group = "Voices", target = -17, gap = 0.12, cut = 0.7, min = 8, max = 120, takes = {
		{ id = 9125651079, rms = -11.3, offset = 0.08 }, { id = 9125651364, rms = -21.6 }, { id = 9125653559, rms = -15.9 } } },
	OofF = { group = "Voices", target = -19, gap = 0.12, cut = 0.6, min = 8, max = 120, takes = {
		{ id = 9114400180, rms = -22.5 }, { id = 9114399356, rms = -24.2, offset = 0.05 } } },
	YelpM = { group = "Voices", target = -17, gap = 0.12, cut = 0.6, min = 8, max = 130, takes = {
		{ id = 9125652466, rms = -17.3, offset = 0.07 }, { id = 9125652443, rms = -11.4 }, { id = 9125652949, rms = -17.3 } } },
	YelpF = { group = "Voices", target = -19, gap = 0.12, cut = 0.5, min = 8, max = 130, takes = {
		{ id = 9114398795, rms = -24.3 }, { id = 9114399475, rms = -24.3 }, { id = 9114399009, rms = -23.0 } } },
	PainM = { group = "Voices", target = -18, gap = 0.12, cut = 0.9, min = 8, max = 120, takes = {
		{ id = 9125652963, rms = -25.1, offset = 0.08 }, { id = 9125652676, rms = -25.0, offset = 0.08 } } },
	PainF = { group = "Voices", target = -20, gap = 0.12, cut = 0.8, min = 8, max = 120, takes = {
		{ id = 9114399467, rms = -21.0 }, { id = 9114399465, rms = -22.1 }, { id = 9114400175, rms = -24.7 } } },
	CryM = { group = "Voices", target = -17, gap = 0.2, priority = 2, cut = 1.1, min = 8, max = 130, takes = {
		{ id = 9125652432, rms = -17.3, offset = 0.08 }, { id = 9125652683, rms = -24.7, offset = 0.08 } } },
	CryF = { group = "Voices", target = -19, gap = 0.2, priority = 2, cut = 1, min = 8, max = 130, takes = {
		{ id = 9114400051, rms = -22.7 }, { id = 9114399668, rms = -25.1 } } },
	YellM = { group = "Voices", target = -16, gap = 0.3, priority = 3, cut = 1.6, min = 10, max = 160, takes = {
		{ id = 9125651408, rms = -15.4, offset = 0.08 }, { id = 9125651083, rms = -17.0, offset = 0.08 },
		{ id = 9125653237, rms = -22.6, offset = 0.06 } } },
	YellF = { group = "Voices", target = -18, gap = 0.3, priority = 3, cut = 1.3, min = 10, max = 160, takes = {
		{ id = 9114398995, rms = -22.0 }, { id = 9114399323, rms = -28.3 } } },
	Gasp = { group = "Voices", target = -23, gore = true, gap = 0.3, priority = 3, cut = 0.8, min = 6, max = 80, takes = {
		{ id = 9125572448, rms = -11.5 }, { id = 9114029889, rms = -18.9 } } },
	Moan = { group = "Voices", target = -26, gap = 0.5, cut = 1.4, min = 6, max = 60, takes = {
		{ id = 9114029789, rms = -18.2 }, { id = 9114555078, rms = -17.0, offset = 0.35 },
		{ id = 9114554760, rms = -18.2, offset = 0.45 } } },
	-- melee defence: a blocked blow lands on the guard (Body Hits, leather), a parry rings (Shield Clang, Sword Impact)
	Block = { group = "Bodies", target = -18, gap = 0.08, min = 6, max = 100, takes = {
		{ id = 9113513576, rms = -19.8 }, { id = 9113513680, rms = -19.0 } } },
	Parry = { group = "Impacts", target = -15, gap = 0.08, min = 6, max = 140, priority = 3, takes = {
		{ id = 9119072660, rms = -11.1 }, { id = 9119747120, rms = -15.3 } } },
	-- explosions: the house boom near, Dirt Explosion's fallout under it, the far boom past EXPLOSION_FAR
	Boom = { group = "Impacts", target = 0, gap = 0.1, min = 20, max = 600, priority = 4, takes = { house("Explosion", 0.9) } },
	Debris = { group = "Impacts", target = -22, gap = 0.2, min = 10, max = 200, cut = 3, priority = 3, takes = {
		{ id = 9114086964, rms = -22.7 } } },
	BoomFar = { group = "Far", target = 0, gap = 0.1, min = 60, max = 3000, priority = 4, takes = { house("ExplosionFar", 1) } },
	-- this player: a hit taken (a muffled body hit on this screen), the kill under the hit mark, the heartbeat
	Hurt = { group = "Bodies", target = -21, gap = 0.12, takes = {
		{ id = 9113520310, rms = -12.6 }, { id = 9113520076, rms = -13.1 } } },
	KillThump = { group = "Interface", target = -22, gap = 0.1, takes = {
		{ id = 9113520310, rms = -12.6 }, { id = 9113520076, rms = -13.1 } } },
	-- The deep punch (2026-12-21 night; developer: "I need something more bassy and deep with thud sounds for gun system
	-- and hurting player"; picker "Deep punch"): a sub-bass thud UNDER every shot, every hit on a body and your own hit
	-- taken, the crack kept (Art/Audio/thuds.py: the sub-bass share of a pistol shot 0.01 to 0.36, a rifle's 0.06 to
	-- 0.50, the crack's energy unchanged)
	ShotThud = { group = "Outdoor", target = 0, gap = 0.05, jitter = 0.08, max = 140, takes = { house("ShotThud", 0.55) } },
	ShotThudHeavy = { group = "Outdoor", target = 0, gap = 0.08, jitter = 0.06, max = 200, takes = { house("ShotThudHeavy", 0.6) } },
	BodyThud = { group = "Bodies", target = 0, gap = 0.04, max = 90, takes = { house("BodyThud", 0.7) } },
	HurtThud = { group = "Bodies", target = 0, gap = 0.1, takes = { house("HurtThud", 0.9) } },
} :: { [string]: Set }

-- part materials to their bullet set (anything else is Concrete: the city is mostly plastic, concrete and brick)
CombatAudio.SURFACE = {
	[Enum.Material.Metal] = "Metal", [Enum.Material.DiamondPlate] = "Metal", [Enum.Material.CorrodedMetal] = "Metal",
	[Enum.Material.Foil] = "Metal",
	[Enum.Material.Wood] = "Wood", [Enum.Material.WoodPlanks] = "Wood",
	[Enum.Material.Glass] = "Glass", [Enum.Material.Ice] = "Glass", [Enum.Material.Glacier] = "Glass",
	[Enum.Material.Grass] = "Dirt", [Enum.Material.LeafyGrass] = "Dirt", [Enum.Material.Ground] = "Dirt",
	[Enum.Material.Sand] = "Dirt", [Enum.Material.Mud] = "Dirt", [Enum.Material.Snow] = "Dirt", [Enum.Material.Salt] = "Dirt",
	[Enum.Material.Fabric] = "Dirt", [Enum.Material.Water] = "Water",
} :: { [Enum.Material]: string }

CombatAudio.POOL_3D = 32
CombatAudio.POOL_2D = 12
CombatAudio.FAR = 90 -- studs: another's shot past this goes through the Far bus (the air takes its highs, a long tail)
CombatAudio.FAR_GAIN = 1.6 -- (the highs it loses, made up in level)
CombatAudio.EXPLOSION_FAR = 160
CombatAudio.SHOT_JITTER = 0.06 -- (as Blaster.Constants.SHOT_PITCH_JITTER)
CombatAudio.FLYBY_RADIUS = 7
CombatAudio.VOICES_AT_ONCE = 3
CombatAudio.VOICE_EVERY = 0.6 -- s between one body's voices (was 1.3 and a grunt on 45 % of hits until 2026-12-22: now
-- every hit is voiced, a body at most this often)
-- a hit's kind (Enemy.Scripts.HitReaction, over Enemy.NpcHit) -> its voice for a man, a woman (2026-12-22)
CombatAudio.HURT_VOICES = {
	blunt = { "OofM", "OofF" }, -- a punch, a bat, a car's knock
	shot = { "PainM", "PainF" },
	head = { "YelpM", "YelpF" }, -- a round to the head that leaves it alive
	blade = { "CryM", "CryF" },
	blast = { "YellM", "YellF" },
	fire = { "YellM", "YellF" },
}
CombatAudio.LOW_HEALTH = 0.25
CombatAudio.CUE_RANGE = 250

------------------------------------------------------------------------------------------------ the mix
local groups: { [string]: SoundGroup } = {}
local function group(name: string): SoundGroup?
	local g = groups[name]
	if g and g.Parent then
		return g
	end
	local main = SoundService:FindFirstChild("Main")
	local combat = main and main:FindFirstChild("Combat")
	local found = (combat and combat:FindFirstChild(name)) or (main and main:FindFirstChild(name))
	if found and found:IsA("SoundGroup") then
		groups[name] = found
		return found
	end
	return nil
end
CombatAudio.group = group

-- (a field: the server's tests switch it)
function CombatAudio.goreOn(): boolean
	local player = Players.LocalPlayer
	return player == nil or Gore.isOn(player)
end

------------------------------------------------------------------------------------------------ the pool
type Voice = { sound: Sound, at: Attachment?, started: number, priority: number, token: number }
local pool3d: { Voice } = {}
local pool2d: { Voice } = {}

local function newVoice(three: boolean): Voice
	local sound = Instance.new("Sound")
	sound.Name = "CombatAudio"
	local at: Attachment? = nil
	if three then
		local a = Instance.new("Attachment")
		a.Name = "CombatAudio"
		a.Parent = Workspace.Terrain
		sound.Parent = a
		at = a
	else
		sound.Parent = SoundService
	end
	return { sound = sound, at = at, started = -math.huge, priority = 0, token = 0 }
end

local function take(three: boolean, priority: number): Voice?
	local list = if three then pool3d else pool2d
	local now = os.clock()
	local oldest: Voice? = nil
	for _, v in list do
		if not v.sound.IsPlaying and now - v.started > 0.15 then -- (a moment to load before it counts as free)
			return v
		end
		if v.priority <= priority and (oldest == nil or v.started < oldest.started) then
			oldest = v
		end
	end
	if #list < (if three then CombatAudio.POOL_3D else CombatAudio.POOL_2D) then
		local v = newVoice(three)
		table.insert(list, v)
		return v
	end
	if oldest then
		oldest.sound:Stop()
	end
	return oldest
end

local function start(v: Voice, id: string, volume: number, pitch: number, soundGroup: SoundGroup?, at: Vector3?,
	min: number, max: number, offset: number, cut: number?, mode: Enum.RollOffMode?, priority: number): Sound
	local s = v.sound
	if s.SoundId ~= id then
		s.SoundId = id
	end
	s.Volume = volume
	s.PlaybackSpeed = pitch
	s.SoundGroup = soundGroup
	s.RollOffMode = mode or Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = min
	s.RollOffMaxDistance = max
	s.TimePosition = offset
	if at and v.at then
		v.at.WorldPosition = at
	end
	v.token += 1
	v.started = os.clock()
	v.priority = priority
	s:Play()
	if cut then
		local token = v.token
		task.delay(cut / math.max(pitch, 0.1), function()
			if v.token == token and s.IsPlaying then
				TweenService:Create(s, TweenInfo.new(0.12), { Volume = 0 }):Play()
				task.delay(0.13, function()
					if v.token == token then
						s:Stop()
					end
				end)
			end
		end)
	end
	return s
end

local rng = Random.new()
local lastAt: { [string]: number } = {}
local lastTake: { [string]: number } = {}

export type Opts = {
	volume: number?, pitch: number?, group: SoundGroup?, min: number?, max: number?, priority: number?,
	mode: Enum.RollOffMode?, force: boolean?,
}

local function level(t: Take, set: Set): number
	if t.volume then
		return t.volume
	end
	return math.clamp(10 ^ ((set.target - (t.rms or set.target)) / 20), 0.02, 8)
end

local function idOf(t: Take): string
	return if type(t.id) == "number" then "rbxassetid://" .. t.id else t.id :: string
end

-- Plays one take of set `name` at `at` (nil: on this screen). Nil when the set is gore with Gore off, inside its gap
-- (unless opts.force), or the pool is full of higher-priority sounds.
function CombatAudio.play(name: string, at: Vector3?, opts: Opts?): Sound?
	local set = CombatAudio.SETS[name]
	if not set or (set.gore and not CombatAudio.goreOn()) then
		return nil
	end
	local o = opts or {}
	local now = os.clock()
	if not o.force and now - (lastAt[name] or -math.huge) < (set.gap or 0.03) then
		return nil
	end
	lastAt[name] = now
	local n = #set.takes
	local i = rng:NextInteger(1, n)
	if n > 1 and i == lastTake[name] then
		i = i % n + 1
	end
	lastTake[name] = i
	local t = set.takes[i]
	local id = idOf(t)
	if id == "" then
		return nil
	end
	local priority = o.priority or set.priority or 1
	local v = take(at ~= nil, priority)
	if not v then
		return nil
	end
	local jitter = set.jitter or 0.06
	return start(v, id, level(t, set) * (o.volume or 1), (o.pitch or 1) * rng:NextNumber(1 - jitter, 1 + jitter),
		o.group or group(set.group), at, o.min or set.min or 6, o.max or set.max or 120, t.offset or 0, set.cut, o.mode,
		priority)
end

-- A weapon's own Sound (a Tool's Sounds: Shoot, Hit, MagOut...), copied into a pooled one.
function CombatAudio.template(template: Sound, at: Vector3?, soundGroup: SoundGroup?, opts: Opts?): Sound?
	local o = opts or {}
	local priority = o.priority or 2
	local v = take(at ~= nil, priority)
	if not v then
		return nil
	end
	return start(v, template.SoundId, template.Volume * (o.volume or 1), template.PlaybackSpeed * (o.pitch or 1),
		soundGroup, at, o.min or template.RollOffMinDistance, o.max or template.RollOffMaxDistance, 0, nil,
		o.mode or template.RollOffMode, priority)
end

-- A Sound, or one of a Folder's Sounds at random.
function CombatAudio.pick(source: Instance?): Sound?
	if not source then
		return nil
	end
	if source:IsA("Sound") then
		return source
	end
	local options = {}
	for _, child in source:GetChildren() do
		if child:IsA("Sound") then
			table.insert(options, child)
		end
	end
	return if #options > 0 then options[rng:NextInteger(1, #options)] else nil
end

local function camera(): Vector3
	local cam = Workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

local function positionOf(source: Instance): Vector3?
	if source:IsA("Attachment") then
		return source.WorldPosition
	elseif source:IsA("BasePart") then
		return source.Position
	elseif source:IsA("Model") then
		return source:GetPivot().Position
	end
	return nil
end

------------------------------------------------------------------------------------------------ indoors
-- Under a roof: a ray straight up meets a large part (or terrain) within 70 studs. Kept per 8-stud cell for 3 s.
local roofParams = RaycastParams.new()
roofParams.FilterType = Enum.RaycastFilterType.Exclude
roofParams.RespectCanCollide = true
roofParams.IgnoreWater = true
local roofCache: { [Vector3]: { t: number, inside: boolean } } = {}
local roofCount = 0
function CombatAudio.indoors(at: Vector3): boolean
	local key = Vector3.new(math.floor(at.X / 8), math.floor(at.Y / 8), math.floor(at.Z / 8))
	local now = os.clock()
	local cached = roofCache[key]
	if cached and now - cached.t < 3 then
		return cached.inside
	end
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	roofParams.FilterDescendantsInstances = if character then { character } else {}
	local hit = Workspace:Raycast(at + Vector3.new(0, 3, 0), Vector3.new(0, 70, 0), roofParams)
	local part = hit and hit.Instance
	local inside = part ~= nil
		and (part == Workspace.Terrain or (part:IsA("BasePart") and part.Size.X * part.Size.Z >= 60)) -- (a slab, not a lamp)
	if roofCount > 512 then
		table.clear(roofCache)
		roofCount = 0
	end
	if not cached then
		roofCount += 1
	end
	roofCache[key] = { t = now, inside = inside }
	return inside
end

------------------------------------------------------------------------------------------------ guns
-- A shot: yours on this screen (through Indoor or Outdoor by where your camera is), another's at its muzzle (Far past FAR,
-- else Indoor or Outdoor by where it was fired). A suppressed gun (attribute Suppressed) never booms far.
function CombatAudio.shot(shoot: Instance?, source: Instance?, weapon: Instance?, own: boolean)
	local template = CombatAudio.pick(shoot)
	if not template then
		return
	end
	local pitch = rng:NextNumber(1 - CombatAudio.SHOT_JITTER, 1 + CombatAudio.SHOT_JITTER)
	local at = if source then positionOf(source) else nil
	local suppressed = weapon ~= nil and weapon:GetAttribute("Suppressed") == true
	local category = weapon and weapon:GetAttribute("Category")
	local thud = if category == "Shotgun" or category == "Launcher" then "ShotThudHeavy" else "ShotThud"
	if own or not at then
		local room = group(if CombatAudio.indoors(camera()) then "Indoor" else "Outdoor")
		CombatAudio.template(template, nil, room, { pitch = pitch, priority = 3 })
		CombatAudio.play(thud, nil, { group = room, volume = if suppressed then 0.4 else 1, priority = 3 })
		return
	end
	if not suppressed and (at - camera()).Magnitude > CombatAudio.FAR then
		CombatAudio.template(template, at, group("Far"), { pitch = pitch * 0.97, volume = CombatAudio.FAR_GAIN })
	elseif suppressed then
		CombatAudio.template(template, at, group("Outdoor"), { pitch = pitch, mode = Enum.RollOffMode.InverseTapered,
			min = 6, max = 160 })
		CombatAudio.play(thud, at, { volume = 0.4, max = 60 })
	else
		local room = group(if CombatAudio.indoors(at) then "Indoor" else "Outdoor")
		CombatAudio.template(template, at, room, { pitch = pitch })
		CombatAudio.play(thud, at, { group = room })
	end
end

-- A round on the world: the set for what it hit (a part's material, or terrain's under the point); a melee weapon's
-- blow on a wall is quieter; now and then a round off metal or concrete whines away.
local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
function CombatAudio.surface(at: Vector3, normal: Vector3, hitPart: Instance?, weapon: Instance?)
	if (at - camera()).Magnitude > 140 then
		return
	end
	local material: Enum.Material? = nil
	if hitPart == Workspace.Terrain then
		terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
		local r = Workspace:Raycast(at + normal * 0.5, -normal * 2, terrainParams)
		material = r and r.Material
	elseif hitPart and hitPart:IsA("BasePart") then
		material = hitPart.Material
	end
	local name = (material and CombatAudio.SURFACE[material]) or "Concrete"
	local melee = weapon ~= nil and weapon:GetAttribute("meleeHitEffect") ~= nil
	CombatAudio.play(name, at, { volume = if melee then 0.6 else 1 })
	if not melee and (name == "Metal" or name == "Concrete") and rng:NextNumber() < 0.12 then
		CombatAudio.play("Ricochet", at + normal * 0.5)
	end
end

-- A player's body hit by a round (NPCs are NpcHitReact's: no doubling).
function CombatAudio.playerHit(at: Vector3, hitPart: Instance?, weapon: Instance?)
	if weapon and weapon:GetAttribute("meleeHitEffect") ~= nil then
		return -- (the weapon's own Hit)
	end
	local model = hitPart and hitPart:FindFirstAncestorOfClass("Model")
	if not (model and Players:GetPlayerFromCharacter(model)) or model == (Players.LocalPlayer and Players.LocalPlayer.Character) then
		return -- (an NPC, or you: your own hit is CombatAudio.hurt)
	end
	CombatAudio.play("BodyThud", at)
	if not CombatAudio.play("FleshBullet", at) then
		CombatAudio.play("Thud", at)
	end
end

-- A round passing within FLYBY_RADIUS of this camera, from a shooter further than 14 studs away: one whiz at its
-- closest point, louder the closer. Not melee or a flying round (the RPG), not a round that stopped before passing.
-- Returns that closest point (ShotReplication flinches the camera there: Combat.CameraFX "flinch").
function CombatAudio.flyby(origin: Vector3, rays: { any }, weapon: Instance?): Vector3?
	if weapon and (weapon:GetAttribute("meleeHitEffect") ~= nil or typeof(weapon:GetAttribute("projectile")) == "string") then
		return nil
	end
	local cam = camera()
	if (cam - origin).Magnitude < 14 then
		return nil
	end
	local best: Vector3? = nil
	local bestDistance = CombatAudio.FLYBY_RADIUS
	for _, ray in rays do
		local b = ray.position
		if typeof(b) ~= "Vector3" then
			continue
		end
		local ab = b - origin
		local length2 = ab:Dot(ab)
		if length2 < 1 then
			continue
		end
		local t = (cam - origin):Dot(ab) / length2
		if t <= 0 or t >= 0.98 then
			continue
		end
		local p = origin + ab * t
		local d = (p - cam).Magnitude
		if d < bestDistance then
			best, bestDistance = p, d
		end
	end
	if best then
		local suppressed = weapon ~= nil and weapon:GetAttribute("Suppressed") == true
		CombatAudio.play("Flyby", best, { volume = 1.2 - 0.7 * bestDistance / CombatAudio.FLYBY_RADIUS,
			pitch = if suppressed then 0.85 else 1 })
	end
	return best
end

------------------------------------------------------------------------------------------------ bodies and voices
local lastVoice: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local recent: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- hit lately: may moan when down

local function female(model: Model): boolean
	return model:GetAttribute("Voice") == "f"
end

local function voicesPlaying(): number
	local voices = group("Voices")
	local n = 0
	for _, v in pool3d do
		if v.sound.IsPlaying and v.sound.SoundGroup == voices then
			n += 1
		end
	end
	return n
end

-- One body's voice: at most VOICES_AT_ONCE at a time anywhere, one per VOICE_EVERY per body (unless urgent: a loss).
function CombatAudio.voice(model: Model, name: string, urgent: boolean?): Sound?
	local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
	if not (head and head:IsA("BasePart")) then
		return nil
	end
	local now = os.clock()
	if not urgent and (now - (lastVoice[model] or -math.huge) < CombatAudio.VOICE_EVERY or voicesPlaying() >= CombatAudio.VOICES_AT_ONCE) then
		return nil
	end
	local sound = CombatAudio.play(name, head.Position, { force = urgent, pitch = if female(model) and name == "Moan" then 1.15 else 1 })
	if sound then
		lastVoice[model] = now
	end
	return sound
end

-- A hurt NPC's voice for a hit of `kind` (HURT_VOICES; a blast is urgent: it is never skipped for the gap)
function CombatAudio.cry(model: Model, kind: string): Sound?
	local pair = CombatAudio.HURT_VOICES[kind] or CombatAudio.HURT_VOICES.shot
	return CombatAudio.voice(model, if female(model) then pair[2] else pair[1], kind == "blast")
end

-- An NPC hit (NpcHitReact: tier 0 flinch, 1 stagger, 2 knockdown): a round's flesh hit (the house thud with Gore off;
-- a melee blow's sound is its weapon's own Hit), and its voice for the hit's `kind` (2026-12-22: every hit; a grunt on
-- 45 % of them before).
function CombatAudio.body(model: Model, at: Vector3, tier: number, melee: boolean, kind: string?)
	recent[model] = os.clock()
	CombatAudio.play("BodyThud", at, { volume = (if melee then 0.8 else 1) + 0.2 * tier })
	if not melee then
		if not CombatAudio.play(if tier >= 1 then "FleshHeavy" else "FleshBullet", at, { volume = 1 + 0.15 * tier }) then
			if not CombatAudio.goreOn() then
				CombatAudio.play("Thud", at, { volume = 1 + 0.33 * tier })
			end
		end
	end
	CombatAudio.cry(model, kind or (if melee then "blunt" else "shot"))
end

-- The Gore remote, as GoreClient hears it (Gore on, within its range):
--   hit   sfx "stab" (the knife), "slash" (the machete), "chop" (the axe): the blade's wet layer; "blast": a heavy hit
--   sever the cut and a spurt; the neck: a crack and a choke; a living body screams
--   bone  a bone breaks (a blunt weapon)
function CombatAudio.gore(kind: string, at: Vector3, sfx: string?, model: Model?, joint: string?)
	if kind == "hit" then
		if sfx == "stab" then
			CombatAudio.play("FleshStab", at)
		elseif sfx == "slash" or sfx == "chop" then
			CombatAudio.play("FleshSlash", at, { pitch = if sfx == "chop" then 0.85 else 1 })
		elseif sfx == "blast" then
			CombatAudio.play("FleshHeavy", at)
		end
	elseif kind == "sever" then
		CombatAudio.play("Sever", at, { force = true, pitch = if joint == "Neck" then 0.85 else 1 })
		task.delay(0.06, function()
			CombatAudio.play("Spurt", at, { force = true })
		end)
		if joint == "Neck" then
			CombatAudio.play("BoneCrack", at, { force = true, pitch = 0.8 })
			if model then
				task.delay(0.1, function()
					CombatAudio.play("Gasp", at, { force = true, pitch = if female(model) then 1.2 else 1 })
				end)
			end
		elseif model then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				task.delay(0.08, function()
					CombatAudio.voice(model, if female(model) then "AgonyF" else "AgonyM", true)
				end)
			end
		end
	elseif kind == "bone" then
		CombatAudio.play("BoneCrack", at)
	end
end

------------------------------------------------------------------------------------------------ cues from the server
local cueRemote: UnreliableRemoteEvent? = nil
local function remote(): UnreliableRemoteEvent?
	if cueRemote then
		return cueRemote
	end
	local remotes = ReplicatedStorage:FindFirstChild("Combat") and ReplicatedStorage.Combat:FindFirstChild("Remotes")
	local found = remotes and remotes:FindFirstChild("CombatCue")
	cueRemote = if found and found:IsA("UnreliableRemoteEvent") then found else nil
	return cueRemote
end

-- (server) Tells each player within `range` (CUE_RANGE) of `at` to play cue `name`: "block", "parry", "explosion"
-- (extra: true when the weapon has its own boom, the RPG's Impact: only the fallout and the far boom then). The same cue
-- moves each camera (Combat.CameraFX through CameraFXClient, 2026-12-17): `power` scales a blast's reach (1: an RPG).
function CombatAudio.cue(name: string, at: Vector3, range: number?, extra: any?, power: number?)
	local r = remote()
	if not r then
		return
	end
	local reach = range or CombatAudio.CUE_RANGE
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - at).Magnitude <= reach then
			r:FireClient(player, name, at, extra, power)
		end
	end
end

function CombatAudio.explosion(at: Vector3, ownBoom: boolean?)
	local d = (at - camera()).Magnitude
	if d > CombatAudio.EXPLOSION_FAR then
		CombatAudio.play("BoomFar", at, { force = true, volume = math.clamp(1.6 - d / 1500, 0.4, 1.4) })
		return
	end
	if not ownBoom then
		CombatAudio.play("Boom", at, { force = true })
	end
	task.delay(0.08, function()
		CombatAudio.play("Debris", at, { force = true })
	end)
end

local function onCue(name: unknown, at: unknown, extra: unknown)
	if typeof(at) ~= "Vector3" then
		return
	end
	if name == "block" then
		CombatAudio.play("Block", at)
	elseif name == "parry" then
		CombatAudio.play("Parry", at)
	elseif name == "explosion" then
		CombatAudio.explosion(at, extra == true)
	end
end

------------------------------------------------------------------------------------------------ the client's own loops
-- Others' reloads (their Tool's _reloading, players' and NPCs'): MagOut, MagIn and Charger at the gun, over its reload
-- time, within RELOAD_RANGE; stopped if the reload is (the attribute goes false first). Yours plays off the viewmodel.
CombatAudio.RELOAD_RANGE = 70
local watched: { [Tool]: RBXScriptConnection } = setmetatable({}, { __mode = "k" }) :: any
local function reloadSounds(tool: Tool)
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	if tool.Parent == character or tool:GetAttribute("_reloading") ~= true then
		return
	end
	local handle = tool:FindFirstChild("Handle")
	local sounds = tool:FindFirstChild("Sounds")
	if not (handle and handle:IsA("BasePart") and sounds) or (handle.Position - camera()).Magnitude > CombatAudio.RELOAD_RANGE then
		return
	end
	local time = tool:GetAttribute("reloadTime")
	local reload = if type(time) == "number" then math.clamp(time, 0.4, 6) else 1.5
	local steps = { { "MagOut", 0.12 }, { "MagIn", 0.55 }, { "Charger", 0.82 } }
	if tool:GetAttribute("isShotgun") then
		steps = { { "MagIn", 0.3 }, { "MagIn", 0.65 }, { "Charger", 0.9 } }
	end
	for _, step in steps do
		task.delay(reload * step[2], function()
			local template = sounds:FindFirstChild(step[1])
			if tool:GetAttribute("_reloading") == true and template and template:IsA("Sound") and handle.Parent then
				CombatAudio.template(template, handle.Position, group("Outdoor"), { priority = 1, volume = 0.9,
					mode = Enum.RollOffMode.InverseTapered, min = 5, max = CombatAudio.RELOAD_RANGE })
			end
		end)
	end
end
local function watch(tool: Instance)
	if not tool:IsA("Tool") or watched[tool] then
		return
	end
	watched[tool] = tool:GetAttributeChangedSignal("_reloading"):Connect(function()
		reloadSounds(tool)
	end)
	tool.Destroying:Once(function()
		local c = watched[tool]
		if c then
			c:Disconnect()
			watched[tool] = nil
		end
	end)
end

-- This player: a hit taken (a muffled thump, harder for more), and under LOW_HEALTH the fight muffles (Combat.LowHealth)
-- and the heart beats until healed.
local heartbeat: Sound? = nil
local function lowHealth(on: boolean)
	local combat = group("Combat")
	local eq = combat and combat:FindFirstChild("LowHealth")
	if eq and eq:IsA("EqualizerSoundEffect") then
		eq.Enabled = on
	end
	if on and not heartbeat then
		local s = Instance.new("Sound")
		s.Name = "LowHealthHeart"
		s.SoundId = HouseSounds.Heartbeat or ""
		s.Volume = 0.5
		s.Looped = true
		s.SoundGroup = group("Interface")
		s.Parent = SoundService
		s:Play()
		heartbeat = s
	elseif not on and heartbeat then
		heartbeat:Destroy()
		heartbeat = nil
	end
end
CombatAudio.lowHealth = lowHealth

local function character(char: Model)
	local humanoid = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local last = humanoid.Health
	lowHealth(false)
	humanoid.HealthChanged:Connect(function(health)
		local drop = last - health
		last = health
		if drop >= 4 and health > 0 then
			CombatAudio.play("Hurt", nil, { volume = math.clamp(0.5 + drop / 40, 0.5, 1.3), pitch = 0.75 })
			CombatAudio.play("HurtThud", nil, { volume = math.clamp(0.6 + drop / 35, 0.6, 1.4) }) -- (the felt hit)
		end
		lowHealth(health > 0 and health / math.max(humanoid.MaxHealth, 1) < CombatAudio.LOW_HEALTH)
	end)
	humanoid.Died:Once(function()
		lowHealth(false)
	end)
end

-- Bodies hit lately that are down (Downed, Maimed, Crawling) and alive moan now and then, within 60 studs: one body
-- every MOAN_EVERY s at most (a QA pass found every 1.6 s near constant: "Punchy, not gross").
CombatAudio.MOAN_EVERY = NumberRange.new(5, 9)
local nextMoan: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local function moans()
	local cam = camera()
	local now = os.clock()
	for model, at in recent do
		if now - at > 40 or not model.Parent then
			recent[model] = nil
			continue
		end
		if nextMoan[model] == nil and (model:GetAttribute("Downed") or model:GetAttribute("Maimed") or model:GetAttribute("Crawling")) then
			nextMoan[model] = now + rng:NextNumber(2, 4) -- (the first a beat after the fall or the scream)
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and humanoid.Health > 0 and root and (root.Position - cam).Magnitude < 60
			and (model:GetAttribute("Downed") or model:GetAttribute("Maimed") or model:GetAttribute("Crawling"))
			and now >= (nextMoan[model] or now + 0.001) then
			recent[model] = now -- (still down: keep listening)
			if CombatAudio.voice(model, "Moan") then
				nextMoan[model] = now + rng:NextNumber(CombatAudio.MOAN_EVERY.Min, CombatAudio.MOAN_EVERY.Max)
			end
		end
	end
end

-- The sliders: player attributes VolCombat, VolAmbience, VolInterface (0..1) on the mix's groups.
CombatAudio.SLIDERS = { VolCombat = "Combat", VolAmbience = "Ambience", VolInterface = "Interface" }
function CombatAudio.applyVolumes(player: Player)
	for attribute, name in CombatAudio.SLIDERS do
		local g = group(name)
		local value = player:GetAttribute(attribute)
		if g then
			g.Volume = if type(value) == "number" then math.clamp(value, 0, 1) else 1
		end
	end
end

local started = false
function CombatAudio.start()
	if started or not RunService:IsClient() then
		return
	end
	started = true
	local r = remote()
	if r then
		r.OnClientEvent:Connect(onCue)
	end
	local player = Players.LocalPlayer
	CombatAudio.applyVolumes(player)
	for attribute in CombatAudio.SLIDERS do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			CombatAudio.applyVolumes(player)
		end)
	end
	if player.Character then
		task.spawn(character, player.Character)
	end
	player.CharacterAdded:Connect(character)
	for _, d in Workspace:GetDescendants() do
		if d:IsA("Tool") then
			watch(d)
		end
	end
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Tool") then
			watch(d)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1.6)
			moans()
		end
	end)
	-- the takes loaded once now, so the first hit is not late (as Sounds: PreloadAsync reads a bare id string as an image)
	task.spawn(function()
		local sounds, seen = {}, {}
		for _, set in CombatAudio.SETS do
			for _, t in set.takes do
				local id = idOf(t)
				if id ~= "" and not seen[id] then
					seen[id] = true
					local s = Instance.new("Sound")
					s.SoundId = id
					table.insert(sounds, s)
				end
			end
		end
		pcall(function()
			ContentProvider:PreloadAsync(sounds)
		end)
		for _, s in sounds do
			s:Destroy()
		end
	end)
end

return CombatAudio

--!strict
-- The finishers' moves (2026-12-08, developer: "Create 10 more finishers, I want a vareity of finishers and esnure all
-- finishers have their sound sync to teh aniamtion. Get creative with it, maybe someone willpost on tiktokt about it";
-- pickers: cinematic action, comedic meme, weapon-specific, unarmed brawl; bloodless; on every move the move's name
-- stamped on the screen, a ragdoll launch, and civilians filming it). No slow motion since 2026-12-09 (developer: "remove
-- teh slow mo last hit, just return back to teh normal speed"): every clip plays at speed 1 throughout. Shared: the server
-- (Enemy.Scripts.Finishers) picks a move and runs its timeline, each client (FinisherClient) plays its sounds, hit VFX and
-- stamp when ITS copy of the player's clip reaches the frame (a clip can start late on a screen that loads it).
-- Clips: Combat.Clips uses "Finish" .. n (the player) and "Finished" .. n (the enemy), made in Blender
-- (Blender/_skill/CrimeLife/Finishers/finish<n>.py, 30 fps; finish4-13 on 2026-12-08, remade 2026-12-09 through the
-- animate-roblox-characters skill: gaps 4, 5, 6, 9 and 10 widened so the arms clear the bodies; 13 has its hands at
-- its belt, not crossed). Frames here count from 0
-- (time = frame / FPS; a Blender frame is one more).
--   name     the stamp (no " - " in it: player text)
--   gap      studs between the two roots
--   impacts  each blow's frame: the hit VFX
--   length   the player's clip, in frames: the player is released at its end
--   launch   the frame the enemy goes limp, is pushed and dies (1-3: its clip's Kill, lying still on the ground)
--   unarmed  no weapon in the hand (the held tool goes away for the move)
--   weapons  only with one of these melee tools (ServerStorage.Weapons names); neither: any melee weapon
--   push     the launch, studs/s: back (away from the player), up, side (+: the player's right)
--   spin     rad/s about the player's right, up and back axes
--   cues     { frame, sound, volume, pitch, "player"? }: an asset id, or "hit" / "swing" (the weapon's own Hit... / Swing or
--            Shoot1 sound); at the enemy's head unless "player" (its root)
local FinisherMoves = {}

FinisherMoves.FPS = 30
FinisherMoves.WEAPON_WEIGHT = 2 -- a move made for the weapon in hand comes up this many times as often

export type Cue = { any }
export type Move = {
	name: string,
	gap: number,
	impacts: { number },
	length: number,
	launch: number,
	unarmed: boolean?,
	weapons: { string }?,
	push: Vector3?,
	spin: Vector3?,
	cues: { Cue },
}

FinisherMoves.MOVES = {
	{ -- 1
		name = "LIGHTS OUT", gap = 3.1, impacts = { 21 }, length = 70, launch = 65,
		cues = {
			{ 16, "swing", 0.8, 1, "player" },
			{ 21, "hit", 1.1, 1 },
			{ 21, "9125484526", 0.5, 1.2 },
		},
	},
	{ -- 2
		name = "CHARGED BACKHAND", gap = 3.3, impacts = { 12, 45 }, length = 82, launch = 75,
		cues = {
			{ 8, "swing", 0.7, 1.1, "player" },
			{ 12, "hit", 1, 1.05 },
			{ 41, "swing", 0.9, 0.9, "player" },
			{ 45, "hit", 1.2, 0.95 },
			{ 45, "9125484367", 0.6, 1 },
		},
	},
	{ -- 3
		name = "CALLED SHOT", gap = 3.3, impacts = { 23 }, length = 76, launch = 67,
		cues = {
			{ 18, "swing", 0.9, 0.95, "player" },
			{ 23, "hit", 1.1, 1 },
			{ 23, "9114627287", 0.8, 0.9 },
			{ 23, "9125484367", 0.5, 1 },
		},
	},
	{ -- 4
		name = "SLAP OF SHAME", gap = 2.9, impacts = { 11, 25, 51 }, length = 86, launch = 51, unarmed = true, push = Vector3.new(14, 18, -8), spin = Vector3.new(0, 14, 0),
		cues = {
			{ 8, "9126228631", 0.5, 1.3, "player" },
			{ 11, "9114771792", 1, 1 },
			{ 22, "9126228631", 0.5, 1.2, "player" },
			{ 25, "9114771792", 1, 1.1 },
			{ 48, "9126229255", 0.8, 0.9, "player" },
			{ 51, "9114771792", 1.3, 0.85 },
			{ 51, "9125484367", 0.7, 1 },
			{ 69, "9114771792", 0.45, 1.6, "player" },
			{ 77, "9114771792", 0.45, 1.55, "player" },
		},
	},
	{ -- 5
		name = "TO THE MOON", gap = 2.6, impacts = { 25 }, length = 72, launch = 25, unarmed = true, push = Vector3.new(3, 105, 0), spin = Vector3.new(3, 0, 0),
		cues = {
			{ 20, "9126229255", 0.8, 0.8, "player" },
			{ 25, "9113568908", 1.2, 0.9 },
			{ 25, "9125484367", 0.8, 0.9 },
			{ 26, "12222065", 0.7, 1 },
		},
	},
	{ -- 6
		name = "HEADBUTT x3", gap = 2.7, impacts = { 13, 27, 43 }, length = 78, launch = 43, unarmed = true, push = Vector3.new(34, 14, 0), spin = Vector3.new(-4, 0, 0),
		cues = {
			{ 13, "9113570289", 0.9, 0.85 },
			{ 27, "9113568426", 1, 0.8 },
			{ 40, "9126228631", 0.6, 0.9, "player" },
			{ 43, "9113576289", 1.2, 0.75 },
			{ 43, "9125484526", 0.6, 1 },
		},
	},
	{ -- 7
		name = "SPARTAN KICK", gap = 2.7, impacts = { 23 }, length = 74, launch = 23, unarmed = true, push = Vector3.new(75, 20, 0), spin = Vector3.new(2, 0, 0),
		cues = {
			{ 19, "9126229255", 0.9, 0.85, "player" },
			{ 23, "9113568908", 1.3, 0.8 },
			{ 23, "9125484367", 0.9, 0.85 },
			{ 48, "9126228631", 0.25, 1.5, "player" },
			{ 56, "9126228631", 0.25, 1.5, "player" },
		},
	},
	{ -- 8
		name = "ONE INCH PUNCH", gap = 2.8, impacts = { 29 }, length = 70, launch = 29, unarmed = true, push = Vector3.new(95, 12, 0),
		cues = {
			{ 26, "9126228631", 0.35, 1.4, "player" },
			{ 29, "9113576289", 1.2, 0.9 },
			{ 29, "9125484367", 1, 0.8 },
			{ 41, "9114771792", 0.4, 0.8, "player" },
		},
	},
	{ -- 9
		name = "FLICK OF DISRESPECT", gap = 2.9, impacts = { 23 }, length = 72, launch = 47, unarmed = true, push = Vector3.new(4, -12, 0),
		cues = {
			{ 23, "9114627278", 0.9, 1.4 },
			{ 23, "9125484526", 0.4, 1.3 },
			{ 29, "9126240449", 0.7, 1 },
			{ 45, "9126228631", 0.2, 1.6, "player" },
			{ 47, "9113481220", 1.2, 0.85 },
		},
	},
	{ -- 10
		name = "TIMBER!", gap = 3.0, impacts = { 17, 33 }, length = 84, launch = 61, weapons = { "Fire Axe" }, push = Vector3.new(0, -12, 0),
		cues = {
			{ 14, "swing", 0.8, 1, "player" },
			{ 17, "hit", 1.1, 0.95 },
			{ 30, "swing", 0.8, 1, "player" },
			{ 33, "hit", 1.2, 0.9 },
			{ 37, "9126240449", 0.8, 0.9 },
			{ 49, "9126240449", 0.9, 0.8 },
			{ 61, "9113481220", 1.3, 0.8 },
			{ 61, "9125484526", 0.6, 0.8 },
		},
	},
	{ -- 11
		name = "SLICE AND DICE", gap = 2.5, impacts = { 11, 17, 23, 30 }, length = 76, launch = 49, weapons = { "Machete", "Knife" }, push = Vector3.new(30, 22, 0), spin = Vector3.new(0, 10, 0),
		cues = {
			{ 10, "swing", 0.8, 1.1, "player" },
			{ 11, "9119749145", 0.7, 1.1 },
			{ 16, "swing", 0.8, 1.2, "player" },
			{ 17, "9119749145", 0.7, 1.2 },
			{ 22, "swing", 0.8, 1.1, "player" },
			{ 23, "9119749145", 0.7, 1.05 },
			{ 29, "swing", 0.9, 1, "player" },
			{ 30, "9119749145", 0.8, 1 },
			{ 40, "9126013644", 0.8, 1.1, "player" },
			{ 49, "9125484526", 0.7, 1 },
		},
	},
	{ -- 12
		name = "SPIN TO WIN", gap = 4, impacts = { 21 }, length = 78, launch = 21, weapons = { "Baseball Bat", "Crowbar", "Baton", "Fire Axe", "Machete" }, push = Vector3.new(32, 26, -26), spin = Vector3.new(0, 16, 0),
		cues = {
			{ 7, "9126229255", 0.6, 0.9, "player" },
			{ 13, "9126229255", 0.7, 1, "player" },
			{ 18, "9126229255", 0.8, 1.1, "player" },
			{ 21, "hit", 1.2, 1 },
			{ 21, "9114627287", 0.8, 0.85 },
			{ 21, "9125484367", 0.7, 1 },
		},
	},
	{ -- 13
		name = "AURA FARM", gap = 3.3, impacts = { 35 }, length = 80, launch = 55, unarmed = true, push = Vector3.new(4, -12, 0),
		cues = {
			{ 35, "9125484367", 1.2, 1 },
			{ 39, "9126240449", 0.6, 1.1 },
			{ 55, "9113481220", 1.2, 0.85 },
			{ 58, "9126228631", 0.25, 1.5, "player" },
			{ 62, "9126228631", 0.25, 1.5, "player" },
		},
	},
} :: { Move }

-- The stomp on a body crawling on the ground (2026-12-05 night): Combat.Clips Stomp. Remade 2026-12-09 (developer: "The
-- stomp animation felt slow, at least make the stomp strike fast"): the knee is up at frame 5 and the heel lands on frame
-- 7, 2 frames later (was 5 frames after the knee); 21 frames in all (was 29). (Blender frames 6, 8 and 22.)
FinisherMoves.STOMP = {
	name = "STOMPED", gap = 1.55, impacts = { 7 }, length = 21, launch = 7, unarmed = true,
	cues = {
		{ 5, "9126228631", 0.5, 1.1, "player" },
		{ 7, "9113568338", 1.1, 1 },
		{ 7, "9125484526", 0.5, 1.1 },
	},
} :: Move

-- On a body on the ground (crawling): the stomp and five more (2026-12-09, developer: "I want more crawling finishers,
-- add more"; picker: 5; Blender/_skill/CrimeLife/Civilians/ground_clips.py, the official animation route). A key here is
-- also its Combat.Clips use. gap: the player's root to the body's UpperTorso, where the blow lands (the clip's contact,
-- studs ahead of the root). Any one of them, never the same twice running (Enemy.Scripts.Finishers).
FinisherMoves.GROUND = {
	Stomp = FinisherMoves.STOMP,
	Ground1 = { -- both fists hammered down onto the back from a kneel
		name = "HAMMER TIME", gap = 1.5, impacts = { 21 }, length = 43, launch = 21, unarmed = true,
		cues = {
			{ 17, "9126229255", 0.8, 0.85, "player" },
			{ 21, "9113568338", 1.2, 0.9 },
			{ 21, "9125484367", 0.6, 1 },
		},
	},
	Ground2 = { -- the knee driven down onto the back, then a double biceps flex on it
		name = "KNEE DROP", gap = 1.35, impacts = { 8 }, length = 39, launch = 8, unarmed = true,
		cues = {
			{ 4, "9126228631", 0.5, 1.2, "player" },
			{ 8, "9113568338", 1.1, 0.95 },
			{ 8, "9125484526", 0.6, 1 },
		},
	},
	Ground3 = { -- a hop, sat on the back, a thumbs up to the camera, a hop off
		name = "TAKE A SEAT", gap = 1.3, impacts = { 14 }, length = 51, launch = 14, unarmed = true,
		cues = {
			{ 9, "9126228631", 0.35, 1.4, "player" },
			{ 14, "9113568338", 1, 0.8 },
			{ 40, "9126228631", 0.3, 1.5, "player" },
		},
	},
	Ground4 = { -- three quick stomps, right, left, right
		name = "TAP DANCE", gap = 1.55, impacts = { 6, 14, 23 }, length = 39, launch = 23, unarmed = true,
		cues = {
			{ 6, "9113568338", 0.7, 1.15 },
			{ 14, "9113568338", 0.8, 1.1 },
			{ 21, "9126228631", 0.5, 1.1, "player" },
			{ 23, "9113568338", 1.2, 0.95 },
			{ 23, "9125484526", 0.5, 1.1 },
		},
	},
	Ground5 = { -- a jump, down onto one knee with the fist on the back, held for the camera
		name = "SUPERHERO LANDING", gap = 1.5, impacts = { 20 }, length = 51, launch = 20, unarmed = true,
		cues = {
			{ 8, "9126229255", 0.7, 1.1, "player" },
			{ 20, "9113568338", 1.2, 0.85 },
			{ 20, "9125484367", 1, 0.8 },
		},
	},
} :: { [string]: Move }
FinisherMoves.GROUND_KEYS = { "Stomp", "Ground1", "Ground2", "Ground3", "Ground4", "Ground5" }

-- A move by its key: a number (MOVES) or a GROUND key.
function FinisherMoves.get(key: unknown): Move?
	if type(key) == "string" then
		return FinisherMoves.GROUND[key]
	end
	return if type(key) == "number" then FinisherMoves.MOVES[key] else nil
end

-- The Combat.Clips use of a move's player clip.
function FinisherMoves.use(key: unknown): string?
	if type(key) == "string" then
		return if FinisherMoves.GROUND[key] then key else nil
	end
	return if type(key) == "number" and FinisherMoves.MOVES[key] then "Finish" .. key else nil
end

-- Is it a move on a body on the ground?
function FinisherMoves.isGround(key: unknown): boolean
	return type(key) == "string" and FinisherMoves.GROUND[key] ~= nil
end

-- A ground move, never `last` (the player's previous one).
function FinisherMoves.pickGround(last: string?, random: Random): string
	local keys = FinisherMoves.GROUND_KEYS
	local skip = if last then table.find(keys, last) else nil
	local n = random:NextInteger(1, if skip then #keys - 1 else #keys)
	if skip and n >= skip then
		n += 1
	end
	return keys[n]
end

-- Real seconds from the start to `frame`.
function FinisherMoves.at(_move: Move, frame: number): number
	return frame / FinisherMoves.FPS
end

-- Real seconds to the end of the player's clip.
function FinisherMoves.duration(move: Move): number
	return FinisherMoves.at(move, move.length)
end

-- Can the move be done with `tool` (a melee tool's name, nil with none)?
function FinisherMoves.allowed(move: Move, tool: string?): boolean
	if move.unarmed then
		return true
	end
	if move.weapons then
		return tool ~= nil and table.find(move.weapons, tool) ~= nil
	end
	return tool ~= nil
end

-- A move for `tool`, never `last` (the player's previous one) when another fits; the weapon's own moves weighted up.
function FinisherMoves.pick(tool: string?, last: number?, random: Random): number?
	local pool, total = {}, 0
	for n, move in FinisherMoves.MOVES do
		if n ~= last and FinisherMoves.allowed(move, tool) then
			local weight = if move.weapons then FinisherMoves.WEAPON_WEIGHT else 1
			table.insert(pool, { n, weight })
			total += weight
		end
	end
	if #pool == 0 then
		return if last and FinisherMoves.allowed(FinisherMoves.MOVES[last], tool) then last else nil
	end
	local roll = random:NextNumber() * total
	for _, entry in pool do
		roll -= entry[2]
		if roll <= 0 then
			return entry[1]
		end
	end
	return pool[#pool][1]
end

return FinisherMoves

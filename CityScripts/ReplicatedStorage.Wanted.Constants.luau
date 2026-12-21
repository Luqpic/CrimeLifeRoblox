--!strict
-- Every number of the police and wanted design (spec section 5, 2026-11-17) lives here and nowhere else.
return {
	-- Heat and stars
	MAX_HEAT = 5,
	-- "heat becomes at least" this on the robbery's alarm; keys are the names the robbery paths announce.
	-- Realistic heat (2026-11-21, developer: "max stars ... from robbing small stores ... 2-3 stars depending on how
	-- much polices you kill, while bank should be 4-5"; picker "Alarm floor + kills"): stores 2, the Bank 4, and
	-- the most a wanted spell can reach is the biggest place robbed in it (HEAT_CAPS), STREET_HEAT_CAP without a
	-- robbery (picker "Biggest robbery sets cap"). Robbing every store still tops out at 3.
	-- The casino (2026-11-28, picker "Bank-like, longer"): the Bank's 4, police kills to 5.
	ALARM_LEVELS = { Gas2Go = 2, SlowFoods = 2, NewsStation = 2, Bank = 4, Casino = 4 },
	HEAT_CAPS = { Gas2Go = 3, SlowFoods = 3, NewsStation = 3, Bank = 5, Casino = 5 },
	STREET_HEAT_CAP = 3,
	-- A police kill: at least POLICE_KILL_FLOOR (a cop killed makes you wanted), else +POLICE_KILL_HEAT, so about
	-- four kills earn a robbery's last star. A hit that does not kill adds nothing (2026-11-21; it was +0.25).
	POLICE_KILL_HEAT = 0.25,
	POLICE_KILL_FLOOR = 1,
	PUBLIC_KILL_HEAT = 0.5, -- killing any NPC while a witness sees it
	PUBLIC_HURT_HEAT = 0.25, -- hurting a heist civilian while a witness sees it
	WITNESS_RANGE = 120,

	-- Being seen and the drain
	SEEN_RANGE = 150,
	DRAIN_INTERVAL = 8,
	-- Design section 9: after any rise in heat the unseen timer may not start for this long.
	SEARCH_SECONDS = 20,
	SEEN_CHECK_HZ = 2,
	-- A death with no damage the server saw in the last this-many seconds is a self-reset: the stars carry into
	-- the next character (developer decision, open items pass 2026-11-18). A death after damage clears them.
	RESET_DAMAGE_SECONDS = 5,

	-- Police dispatch
	POLICE_TEMPLATES = { Police = true, ["Armed Police"] = true }, -- victim attribute EnemyTemplate
	-- (2026-12-05 night, developer: "Armed police comes once you are in 4 stars or above"; picker "A mix from 4 stars":
	-- 3 stars was 4 police + 2 armed)
	SQUAD_BY_STARS = {
		[1] = { police = 2, armed = 0 },
		[2] = { police = 4, armed = 0 },
		[3] = { police = 6, armed = 0 },
		[4] = { police = 4, armed = 4 },
		[5] = { police = 4, armed = 6 },
	},
	ARMED_FROM_STARS = 4,
	ALARM_RING_MIN = 60,
	ALARM_RING_MAX = 120,
	TOPUP_RING_MIN = 90,
	TOPUP_RING_MAX = 160,
	TOPUP_INTERVAL = 5,
	POLICE_CAP = 24,
	-- Dispatcher (Task 2, the builder's numbers): a spawn point stands SPAWN_HEIGHT above road or footpath
	-- ground found within GROUND_PROBE studs below it; ring samples are cast down from SAMPLE_TOP_Y for
	-- SAMPLE_DEPTH studs, up to SPAWN_SAMPLES per officer; the cheap checks (box, ground, sight) are unbudgeted,
	-- the path checks share SPAWN_PATH_BUDGET per player per round (slow fill fix, 2026-11-17). The path check uses the AI's own agent (EnemyAI:_computePath).
	SPAWN_HEIGHT = 3,
	GROUND_PROBE = 5,
	SAMPLE_TOP_Y = 500,
	SAMPLE_DEPTH = 700,
	SIGHT_PROBE_HEIGHTS = { -2, 0, 2 }, -- officer's legs, root and head relative to its spawn point
	SIGHT_PROBE_SIDE = 1.5, -- and left and right of the root, across the line of view (a pole hides none of it)
	SEE_THROUGH_TRANSPARENCY = 0.3, -- a part at least this transparent (glass) does not hide an officer
	SIGHT_RECASTS = 8, -- see-through parts passed per sight ray at most
	-- Measured 2026-11-17: near SlowFoods about 1 in 20 ring samples passes every check, at the city spawn plaza
	-- 4 in 3,000 (the open road grid is in sight out to 320 studs); 3,000 cheap samples took 0.48 s spread over
	-- frames. 2,000 samples find a point there about 93 % of the time.
	SPAWN_SAMPLES = 2000,
	SPAWN_PATH_BUDGET = 20, -- ComputeAsync calls per player per round
	-- AgentRadius 1.5 (was 2, 2026-11-20), the same as EnemyAI's own paths: at 2 nothing inside SlowFoods was reachable
	-- (its double door has 4-stud leaves), so police were never sent in after a robber there.
	POLICE_AGENT = { AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true },
	-- An officer whose player is cleared, dead or gone and who sees no other wanted player walks this far away
	-- from the nearest player, and despawns once no player has line of sight to it, or after LEAVE_TIMEOUT.
	LEAVE_DISTANCE = 200,
	LEAVE_TIMEOUT = 60, -- review fix round 1: 30 s could remove an officer a player was looking at
	-- ...but never before LEAVE_MIN (2026-12-03, developer: "don't immediately remove the police when I am dead or busted
	-- menu, make them walk away so it looks realistic"): a dead player sees nobody, so they vanished at once.
	LEAVE_MIN = 10,
	DISPATCH_TICK = 1, -- orphans and leavers are handled every tick; top-ups every TOPUP_INTERVAL

	-- Heist police (2026-11-20, Heist.Services.HeistPolice): the waves and steering act once a HEIST_POLICE_TICK; an
	-- officer stands up within HEIST_POLICE_SCATTER studs (x and z) of its HeistPoliceSpawn marker. The wave numbers
	-- are each location's Config (HeistPolice, the Bank's HeistPoliceVault).
	HEIST_POLICE_TICK = 1,
	HEIST_POLICE_SCATTER = 1.5,

	-- Patrols (2026-11-20, Wanted.PolicePatrols; developer picker "6, also chase wanted"): PATROL_COUNT Police walk
	-- the city; one that dies is replaced PATROL_RESPAWN s later. Since 2026-11-21 (picker "Hug buildings, whole map")
	-- each stands up anywhere in the city beside a building, out of every player's sight, then walks legs to walkway
	-- points PATROL_LEG_MIN..MAX away (a new leg on arrival or after PATROL_LEG_TIMEOUT), however far the players are.
	-- A wanted player believed within PATROL_RESPOND draws them in.
	PATROL_COUNT = 6,
	PATROL_RESPAWN = 30,
	PATROL_TICK = 2,
	PATROL_LEG_MIN = 60,
	PATROL_LEG_MAX = 200,
	PATROL_LEG_TIMEOUT = 60,
	PATROL_RESPOND = 250,
	-- Patrol paths (2026-11-20 night): legs end beside buildings (a building part within PATROL_BUILDING_NEAR studs, none
	-- within PATROL_WALL_GAP; up to PATROL_LEG_SAMPLES tries a leg) and the open platforms ("OpenLot" modifiers) cost
	-- PATROL_OPEN_COST a stud. 12 studs and no gap before 2026-11-21 ("nearer to the colorful side buildings").
	PATROL_BUILDING_NEAR = 6,
	PATROL_WALL_GAP = 3,
	PATROL_LEG_SAMPLES = 300,
	PATROL_OPEN_COST = 25,
	-- Gang areas (2026-11-20 night): no patrol leg or patrol spawn within PATROL_GANG_GAP of a gang pad; "GangTurf"
	-- costs PATROL_GANG_COST a stud on their paths.
	PATROL_GANG_GAP = 200,
	PATROL_GANG_COST = 50,

	-- Security guards
	NEWSSTATION_GUARDS = 3,

	-- Arrests (2026-12-03, Wanted.Arrests and ArrestClient): the E prompt shows ARREST_PROMPT_AFTER s after the cuffs go
	-- on and waits ARREST_PROMPT_SECONDS; the cuffs puzzle runs ARREST_PUZZLE_SECONDS on the client. Route C clips
	-- (Blender, group 4998611): the officer putting the cuffs on, and the cuffed suspect (looped, ArrestClient).
	-- (2 until 2026-12-19: now after the cuffing scene, CUFF_SCENE_SECONDS, and a beat)
	ARREST_PROMPT_AFTER = 3.4,
	ARREST_PROMPT_SECONDS = 10,
	ARREST_PUZZLE_SECONDS = 9,
	-- the cuffs puzzle's pins rest this long under READY before its clock starts (2026-12-03 round 3)
	ARREST_PUZZLE_READY = 1,
	-- Busted (2026-12-03, developer: "don't make me die, just give the busted GUI and teleport me"): the BUSTED screen
	-- holds this long over the cuffed player, then a fresh body at the spawn under the black (Arrests, DeathScreen).
	BUSTED_HOLD = 5,
	CUFFING_ANIMATION = "rbxassetid://111557688699725", -- Player_CopCuff: a lean in, both hands at the wrists, a click
	CUFFED_ANIMATION = "rbxassetid://85175879336618", -- Player_Cuffed: hands behind the back, head down, glancing round
	-- The cuffing scene and the tackle (2026-12-19, developer: "a cutscene where when a police gets too close to you, they
	-- will grab ypur hands and put on a handcuffs, with a close up of your face and teh polce hbehind you, then tarsnition
	-- to teh arrested mode"; "police tackling a player down and arrest"; Blender/_skill/CrimeLife/Civilians/
	-- arrest_scene_clips.py). The officer stands CUFF_SCENE_GAP studs behind the suspect, both facing the same way, for
	-- CUFF_SCENE_SECONDS: the officer plays CuffGrabCop (in place of the old CopCuff), the suspect CuffGrabbed (ends on
	-- Cuffed's first frame) under ArrestClient's close-up, then the Cuffed loop.
	CUFF_SCENE_SECONDS = 3,
	CUFF_SCENE_GAP = 2.5,
	CUFF_SCENE_COP = "rbxassetid://130039269547106", -- Player_CuffGrabCop
	CUFF_SCENE_SUSPECT = "rbxassetid://97566144860732", -- Player_CuffGrabbed
	TACKLE_ANIMATION = "rbxassetid://122440873165030", -- Player_PoliceTackle: gather, dive, hands and knees, up
}

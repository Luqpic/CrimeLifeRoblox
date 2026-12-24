-- The persisted profile's shape. Data only: no behaviour, no ProfileStore, no services.
--
-- Lives in ReplicatedStorage rather than beside the gateway so the tests can read it without pulling
-- in the server's session machinery.
local Schema = {}

-- Bumped when a field's MEANING changes, which makes that change a migration rather than a silent
-- misreading of old data. Adding a field needs no bump: ProfileStore's Reconcile fills it from the
-- template.
Schema.VERSION = 3

Schema.template = {
	-- v3: back to one scalar for the whole player. v2's per-weapon map (`[weaponName] = number`) and
	-- its `spraypaintShared` grandfathering bucket are both retired -- see ProfileGateway.migrate for
	-- the v2 -> v3 step that sums every per-weapon balance plus the shared bucket into this figure, so
	-- nobody's total changes, only its shape.
	spraypaint = 0,
	skinsOwned = {},      -- [paletteKey] = true
	equippedSkin = {},    -- [weaponName] = paletteKey
	-- New-player starting balance. CashService.STARTING_CASH reads this value directly rather than holding its own copy,
	-- so the two cannot drift. 0 since the tycoon (2026-12-23, approved plan of 2026-12-22): the first dollars come from
	-- crushing scrap by hand. A debug/test amount belongs as a session-only override in CashService, never here.
	cash = 0,
	level = 1,
	xp = 0,
	-- Keyed by Stats.Constants' ATTRIBUTE names, not the faction names, so the saved table and
	-- KillStatsService's in-memory counts are the same shape with no translation between them.
	kills = {},           -- { CriminalKills = n, PoliceKills = n }
	weaponsOwned = {},    -- [weaponName] = true
	-- The upgrade LEVEL. The damage it implies is in DERIVED below and is recomputed on every grant.
	weaponUpgrades = {},  -- [weaponName] = level
	-- Sparse integer keys do not survive a real DataStore round trip as integers (JSON has no integer
	-- keys), so readers must accept string keys too. ProfileStore's Studio mock does NOT reproduce
	-- this, which is what makes it an invisible-in-testing failure.
	loadout = {},         -- [slotIndex] = weaponName
	quests = {},          -- [questId] = { state = string, progress = number }; read back through QuestConfig.restore
	questCompletions = {}, -- [questId] = number of times turned in
	-- Weapon gacha (2026-11-20): Premium keys, the pity counters, and the key PurchaseIds already granted.
	gachaKeys = 0,
	gachaSinceEpic = 0,
	gachaSinceLegendary = 0,
	gachaReceipts = {},
	-- Phase 1 (2026-11-30): free Standard rolls (the first-score reward) and the guided first robbery's step
	-- (0 not started, 1 to 4 the step, 5 done, -1 skipped, -2 a profile from before the guide).
	gachaFreeRolls = 0,
	gachaPaidRolls = 0, -- Standard weapon rolls paid for so far: each one makes the next a fifth dearer (Gacha.Config.rollPrice)
	firstScoreStep = 0,
	-- Crew B3 (2026-12-06): the roster ([characterKey] = { stars, level, xp }), the five slots (a key or "" each: a dense
	-- array, so it survives JSON), how many of the cash slots 4 and 5 are bought, and the recruit crate's own keys, pity,
	-- free rolls and handled key PurchaseIds.
	crewRoster = {},
	crewSlots = { "", "", "", "", "" },
	crewBought = 0,
	crewKeys = 0,
	crewSinceEpic = 0,
	crewSinceLegendary = 0,
	crewFreeRolls = 0, -- (1 until 2026-12-23: the first member is Ryder now, and the Bar Counter gives the free roll)
	crewPaidRolls = 0, -- Standard recruit rolls paid for so far: each one makes the next a fifth dearer (Crew.Config.recruitPrice)
	hintSeen = false, -- the one-time how-to-play card (2026-12-07, the quests gone; Crew.CrewServer)
	crewReceipts = {},
	-- Crew B5 (2026-12-06): the member in training ("" none) and when it is done (os.time()).
	crewTrainKey = "",
	crewTrainEnds = 0,
	-- The tycoon (2026-12-23, ServerScriptService.Tycoon.TycoonService): owned [id] = true, jobs [post id] = crew key,
	-- marks [name] = true (the opening), run = Go Biggers done, box = cash waiting in the cash box, left = os.time() of
	-- the last save (offline earnings), goods [id] = how many lie on the shelf.
	tycoon = { owned = {}, jobs = {}, marks = {}, goods = {}, run = 0, box = 0, left = 0 },
	-- The Gore setting (2026-12-17, picker "Setting, on by default"): true hides the purple blood, wounds and cut limbs
	-- on this player's screen (player attribute GoreOff; Persistence.Scripts.GoreSetting, GoreClient).
	goreOff = false,
	-- The volume sliders (2026-12-17 later, picker "Sliders on the player card"): 0..1 on the mix's Combat, Ambience and
	-- Interface groups (player attributes VolCombat, VolAmbience, VolInterface; Persistence.Scripts.GoreSetting).
	volCombat = 1,
	volAmbience = 1,
	volInterface = 1,
	-- The CAMERA SHAKE slider beside them (2026-12-17, Combat.CameraFX; player attribute CamShake): 0..1 on every camera kick.
	camShake = 1,
}

-- Values that are COMPUTED from something else and must never be written.
--
-- Each of these already has a single source: NextLevelXP from level, a Tool's SkinId from the player's
-- equipped-skin attribute, a weapon's damage from its upgrade level, the catalogue from ServerStorage
-- at server start, and lastLevel from the level seen at join. Persisting any of them means a stale
-- copy outliving its source and then contradicting it.
Schema.DERIVED = { "NextLevelXP", "SkinId", "damage", "catalogue", "lastLevel" }

return Schema

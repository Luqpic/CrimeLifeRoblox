--!strict
-- The casino heist (2026-11-28, developer request "Build robbery system for Casino"; picker answers in
-- CrimeLife Vault 80 Decisions/Robbery Decisions). Every casino number lives here, the shape of the other
-- locations' configs: BankInstance reads SessionDuration / CooldownDuration / DuffelCap, LocationServer reads
-- EscapeDistance / HeartbeatRate, GuardPost the Guard* fields, HeistPolice the plans, LaserHazard the Laser* fields,
-- BroadcastDesk (the computers' defended upload) BroadcastSeconds / BroadcastRange through UploadDesk below.
local Config = {}

-- Picker "Bank-like, longer": 12 minutes to rob, 40 minutes sealed (the Bank: 10 / 30).
Config.SessionDuration = 720
Config.CooldownDuration = 600 -- 10 minutes after the last robber left (2026-12-23); was 40
-- Picker "About 2x Bank": the bag holds 25,000 (the Bank's 15,000); the Jewel is a 15,000 heavy carry on top.
Config.DuffelCap = 25000
Config.EscapeDistance = 200
Config.AccrualPerSecond = 0
Config.HeartbeatRate = 10

-- Upstairs loot into the bag (TryAddDuffel). The casino's own six ATMs, robbed as at every store ("rob as usual");
-- it has no cash registers (2026-11-30: the added registers, counter and chip stacks were removed, reuse the world).
Config.ATMCount = 6
Config.ATMRobAmount = 3000
-- Slot machines (picker "Both kinds"): most marked machines Crack Open (a hold, like a register)...
Config.SlotCrackAmount = 1500
-- ...and the golden ones Rig Jackpot: stop three reels on the 7 (CasinoJackpot, server-timed).
Config.JackpotAmount = 4000
Config.JackpotReelPeriod = 1.2 -- seconds for a reel to show all REEL_SYMBOLS once
Config.JackpotWindow = 0.16 -- seconds either side of the 7's centre that count as a stop on it
Config.JackpotLatencyAllowance = 0.25 -- at most this much of the player's ping is forgiven
Config.JackpotLockSeconds = 12 -- a miss locks that machine for this long (and sounds its alarm)
Config.JackpotMissHeat = 0.5 -- the machine alarm on a miss
-- The vault cash below, beside the Jewel.
Config.VaultCashAmount = 4000

-- The Jewel (picker "About 2x Bank"): a heavy carry banked 200 studs out, like the Bank's gold bar.
Config.JewelValue = 15000
Config.JewelSpeedCap = 12

-- The door (picker "Hack 3 computers"): each computer is a word hack (MasterComputer) and then an upload held
-- like the broadcast desk (picker "Puzzle, then defend"): UploadSeconds counted while a robber stays within
-- UploadRange studs; pauses otherwise, never resets.
Config.ComputerCount = 3
Config.UploadSeconds = 15 -- 30 until 2026-12-18 (developer: "for casino's hack, reduce 30 seconds to 15 seconds")
Config.UploadRange = 12 -- 18 on 2026-12-02 only; back to 12 on 2026-12-02 (developer: "Make the radius smaller for the computer upload")
Config.DoorOpenSeconds = 1.6

-- The pit below (developer: "If you fall to the pit, you die"): anything under PitY inside the underground.
Config.PitY = -330
-- Picker "Drops at the pit edge": a robber who dies in the pit drops the bag at the last ground they stood on.

-- Security cameras (picker "Security cameras"): sweep SweepDegrees either side over SweepPeriod seconds; see
-- CameraRange studs inside a CameraHalfAngle cone. Crouched and hidden players are not seen (Stealth). A sighting
-- alerts every casino guard and adds CameraHeat, at most once a CameraCooldown per player. Hack a camera (hold)
-- to blind it for CameraBlindSeconds.
Config.CameraRange = 70
Config.CameraHalfAngle = 22
Config.CameraSweepDegrees = 40
Config.CameraSweepPeriod = 8
Config.CameraHeat = 0.5
Config.CameraCooldown = 6
Config.CameraBlindSeconds = 30
Config.CameraHackHold = 3

-- Hazards below (picker "Laser grids, Collapsing tiles, Moving platforms").
Config.LaserCycleTime = 3
Config.LaserDutyCycle = 0.55
Config.LaserFadeTime = 0.25
Config.LaserHazardThreshold = 0.2
Config.LaserDamageCooldown = 0.75
Config.LaserDamageFraction = 0.25
Config.TileCollapseDelay = 0.8
Config.TileRespawnSeconds = 4
Config.PlatformTravel = 4 -- studs either way of mid height (it bobs in a catwalk gap)
Config.PlatformSpeed = 7 -- studs a second

-- Guards (picker "Heavy"): always posted, fight once the robbery starts, or a wanted / provoking player. The
-- combat numbers are NewsStation's and the Bank's.
Config.GuardsAlwaysPosted = true
Config.GuardTemplates = table.freeze({ "Police" })
Config.GuardSpawnLift = 3.2
Config.GuardActivationRange = 60
Config.GuardSightRange = 120
Config.GuardFireInterval = 0.9
Config.GuardDamage = 6
Config.GuardRespawnSeconds = 60
Config.GuardProvokeSeconds = 30
Config.UpstairsGuards = 10
Config.UnderGuards = 4
-- Police into the casino from the robbery's start (as the Bank), and into the underground from the door's opening
-- (as the Bank's vault, HeistPolice's vault plan).
-- callCap (2026-12-03): the computers' called police (HackPolice) may take the plan up to 12 alive; its own waves stop at 8.
Config.HeistPolice = table.freeze({ template = "Police", first = 150, count = 3, every = 90, more = 2, cap = 8, callCap = 12 })
-- Police called as each computer's upload starts, in order (picker "Escalate 2, 3, then 4"), toward that computer.
Config.HackPolice = table.freeze({ 2, 3, 4 })
Config.HeistPoliceVault = table.freeze({ template = "Armed Police", first = 20, count = 3, every = 60, more = 2, cap = 6, patrolRadius = 12 })

Config.Debug = { FastLifecycle = false }
local FAST = { SessionDuration = 10, CooldownDuration = 20 }
function Config.effective(key: string): number
	if Config.Debug.FastLifecycle and FAST[key] then
		return FAST[key]
	end
	return (Config :: any)[key]
end

Config.Tags = table.freeze({
	CasinoZone = "CasinoZone",
	CasinoExitSpawn = "CasinoExitSpawn",
	CasinoATM = "CasinoATM",
	CasinoSlot = "CasinoSlot",
	CasinoJackpot = "CasinoJackpot",
	CasinoVaultCash = "CasinoVaultCash",
	CasinoComputer = "CasinoComputer",
	CasinoCamera = "CasinoCamera",
	CasinoGuardPost = "CasinoGuardPost",
	CasinoAccessBarrier = "CasinoAccessBarrier", -- (2026-12-02) the red entrance barrier while it cools down
	CasinoCashier = "CasinoCashier", -- (2026-12-03) the front desk's staff (NPCSpawner placeholders, NPCTemplate CasinoCashier)
	CasinoLaser = "CasinoLaser",
	CasinoTile = "CasinoTile",
	CasinoPlatform = "CasinoPlatform",
	-- GuardPost walks to cover where the place has it; the casino has none (guards hold their posts).
	HeistCoverPoint = nil,
})

return table.freeze(Config)

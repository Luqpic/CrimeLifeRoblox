--!strict
-- Crew roster and the recruit crate (crew phase B3, 2026-12-06). Every number here. The crate's prices, odds and pity
-- are the weapon crate's (ReplicatedStorage.Gacha.Config; developer picker 2026-12-06 "Same prices, own recruit keys");
-- its keys and pity counters are its own. Pure: no services, so Crew_Test drives it.
local Gacha = require(script.Parent.Parent:WaitForChild("Gacha"):WaitForChild("Config"))
local CityMap = require(script.Parent.Parent:WaitForChild("CityMap"):WaitForChild("Config"))

local Config = {}

export type Character = { key: string, name: string, rarity: string, role: string, plus: string, minus: string, ability: string? }
-- name: the player's own name for it (filtered; nil = the character's); orders, target: Config.ORDERS / TARGETS keys
-- (nil = the first); gear: a weapon the owner owns that fits Config.GEAR_RULE (nil = Config.defaultGear). B4 (2026-12-06).
export type Member = { stars: number, level: number, xp: number, name: string?, orders: string?, target: string?, gear: string? }

-- The 25 characters (Crew Roster Plan, first draft; their looks come in B6). `key` is the saved id: never rename one
-- players may own.
Config.CHARACTERS = {
	{ key = "Rookie", name = "Rookie", rarity = "Common", role = "All-rounder", plus = "Cheap to upgrade", minus = "Average at everything" },
	{ key = "Brick", name = "Brick", rarity = "Common", role = "Bruiser", plus = "High HP, melee", minus = "Slow, can't use guns", ability = "Shoves police back" },
	{ key = "Twitch", name = "Twitch", rarity = "Common", role = "Runner", plus = "Fast", minus = "Low HP" },
	{ key = "Penny", name = "Penny", rarity = "Common", role = "Register thief", plus = "Robs registers fast", minus = "Can't fight" },
	{ key = "LookoutLou", name = "Lookout Lou", rarity = "Common", role = "Lookout", plus = "Warns when police are near", minus = "Low damage" },
	{ key = "Sparky", name = "Sparky", rarity = "Common", role = "Shooter", plus = "Good accuracy", minus = "Slow to reload" },
	{ key = "Mumbles", name = "Mumbles", rarity = "Common", role = "Driver", plus = "Drives getaway cars", minus = "Weak on foot" },
	{ key = "Dozer", name = "Dozer", rarity = "Common", role = "Tank", plus = "Very high HP", minus = "Very slow, can't rob", ability = "Draws police fire" },
	{ key = "Glitch", name = "Glitch", rarity = "Rare", role = "Hacker", plus = "Hacks faster", minus = "Low HP, no melee", ability = "Blinds one camera" },
	{ key = "Knuckles", name = "Knuckles", rarity = "Rare", role = "Brawler", plus = "Strong melee combo", minus = "Can't use guns", ability = "Stuns on the third hit" },
	{ key = "Echo", name = "Echo", rarity = "Rare", role = "Distraction", plus = "Pulls police aggro", minus = "Low damage", ability = "Decoy noise" },
	{ key = "Patch", name = "Patch", rarity = "Rare", role = "Medic", plus = "Heals the crew slowly", minus = "Low damage", ability = "Revives a downed member once" },
	{ key = "Slick", name = "Slick", rarity = "Rare", role = "Safecracker", plus = "Opens safes faster", minus = "Slow" },
	{ key = "Vinnie", name = "Vinnie", rarity = "Rare", role = "Heavy shooter", plus = "High damage", minus = "Slow, loud" },
	{ key = "Whisper", name = "Whisper", rarity = "Rare", role = "Stealth", plus = "Quiet, unseen crouched", minus = "Low HP", ability = "Hidden from cameras" },
	{ key = "Ace", name = "Ace", rarity = "Rare", role = "Marksman", plus = "Long-range accuracy", minus = "Weak up close" },
	{ key = "Blaze", name = "Blaze", rarity = "Epic", role = "Demolition", plus = "Breaks doors faster", minus = "Hurts own crew up close", ability = "Smoke grenade" },
	{ key = "Viper", name = "Viper", rarity = "Epic", role = "Assassin", plus = "Bonus damage from behind", minus = "Low HP", ability = "Dash strike" },
	{ key = "Professor", name = "Professor", rarity = "Epic", role = "Mastermind", plus = "Shortens robbery puzzles", minus = "Can't fight", ability = "Shows the vault code" },
	{ key = "TankTina", name = "Tank Tina", rarity = "Epic", role = "Shield", plus = "Riot shield blocks shots", minus = "Slow, melee only", ability = "Covers you" },
	{ key = "Rocket", name = "Rocket", rarity = "Epic", role = "Getaway ace", plus = "Cars go faster", minus = "Weak on foot", ability = "Shakes off a pursuer" },
	{ key = "Ghost", name = "Ghost", rarity = "Epic", role = "Infiltrator", plus = "Opens the Bank vault faster", minus = "Fragile", ability = "Turns invisible briefly" },
	{ key = "TheBoss", name = "The Boss", rarity = "Legendary", role = "Leader", plus = "Buffs the crew's damage", minus = "Expensive to upgrade", ability = "Rally: heals and speeds the crew" },
	{ key = "Goldie", name = "Goldie", rarity = "Legendary", role = "Money maker", plus = "More cash from robberies", minus = "Takes a cut, weak", ability = "Doubles one ATM" },
	{ key = "Titan", name = "Titan", rarity = "Legendary", role = "Juggernaut", plus = "Huge HP and damage", minus = "Slowest, can't rob", ability = "Ground slam" },
} :: { Character }

-- The letters on a recruit's card until its portrait (B6): "Glitch" G, "Tank Tina" TT.
function Config.badge(name: string): string
	return (string.gsub(name, "(%a)%a*%s*", "%1"))
end

Config.byKey = {} :: { [string]: Character }
Config.byRarity = {} :: { [string]: { string } }
for _, character in Config.CHARACTERS do
	Config.byKey[character.key] = character
	Config.byRarity[character.rarity] = Config.byRarity[character.rarity] or {}
	table.insert(Config.byRarity[character.rarity], character.key)
end

-- Slots (developer pickers 2026-12-06): 1 from the guided first robbery, 2 and 3 by level, 4 and 5 for cash. Slots 1 to
-- 3 come out with you; 4 and 5 stay home.
Config.SLOTS = 5
Config.FOLLOWERS = 3
Config.SLOT_LEVEL = { [2] = 5, [3] = 15 } :: { [number]: number }
Config.SLOT_PRICE = { [4] = 15000, [5] = 50000 } :: { [number]: number }
Config.MAX_STARS = 5 -- a duplicate is a star (each a stat step from B5); past 5 it pays the weapon crate's duplicate cash

-- Recruit keys (developer products; ids filled once the products exist). Not the weapon crate's Premium keys.
Config.KEY_PRODUCTS = {
	{ key = "RecruitKey1", keys = 1, robux = 49, productId = 0 },
	{ key = "RecruitKey10", keys = 10, robux = 399, productId = 0 },
}

function Config.keyProductFor(productId: number): { key: string, keys: number, robux: number, productId: number }?
	for _, product in Config.KEY_PRODUCTS do
		if product.productId ~= 0 and product.productId == productId then
			return product
		end
	end
	return nil
end

function Config.keyProductByKey(key: string): { key: string, keys: number, robux: number, productId: number }?
	for _, product in Config.KEY_PRODUCTS do
		if product.key == key then
			return product
		end
	end
	return nil
end

-- Is `slot` open: 1 once the guided first robbery is over (banked, skipped, or a profile from before the guide), 2 and 3
-- at their level, 4 and 5 once bought (in order: `bought` is how many of them).
function Config.slotOpen(slot: number, level: number, firstScoreStep: number, bought: number): boolean
	if slot == 1 then
		return firstScoreStep >= CityMap.FIRST_SCORE.DONE or firstScoreStep < 0
	end
	local need = Config.SLOT_LEVEL[slot]
	if need then
		return level >= need
	end
	return Config.SLOT_PRICE[slot] ~= nil and slot - Config.FOLLOWERS <= bought
end

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }

-- Empty open slots take the best members in no slot (rarity, then stars, then key), so a new recruit or a newly opened
-- slot fills at once. `slots` holds a key or "" per slot. True when anything moved.
function Config.autofill(slots: { string }, roster: { [string]: Member }, open: (number) -> boolean): boolean
	local placed = {}
	for _, key in slots do
		placed[key] = true
	end
	local free = {}
	for key in roster do
		if not placed[key] and Config.byKey[key] then
			table.insert(free, key)
		end
	end
	table.sort(free, function(a, b)
		local ra, rb = RANK[Config.byKey[a].rarity], RANK[Config.byKey[b].rarity]
		if ra ~= rb then
			return ra > rb
		end
		if roster[a].stars ~= roster[b].stars then
			return roster[a].stars > roster[b].stars
		end
		return a < b
	end)
	local changed = false
	for slot = 1, Config.SLOTS do
		if #free == 0 then
			break
		end
		if slots[slot] == "" and open(slot) then
			slots[slot] = table.remove(free, 1) :: string
			changed = true
		end
	end
	return changed
end

-- A recruit of `key` into `roster`: new (1 star), a star up, or past MAX_STARS the duplicate cash. Returns the stars
-- after it, whether it was a duplicate, and the cash paid.
function Config.recruit(roster: { [string]: Member }, key: string): (number, boolean, number)
	local member = roster[key]
	if not member then
		roster[key] = { stars = 1, level = 1, xp = 0 }
		return 1, false, 0
	end
	if member.stars < Config.MAX_STARS then
		member.stars += 1
		return member.stars, true, 0
	end
	return member.stars, true, Gacha.DUPLICATE_CASH[Config.byKey[key].rarity] or 0
end

-- The crew menu (B4, developer pickers 2026-12-06). Orders: what a member in the city does ("rob with me" comes later);
-- slots 4 and 5 are always home (they guard the base). Targets: who it fights first.
Config.ORDERS = { "Follow", "Guard", "Hold", "StayOut" }
Config.ORDER_LABEL = { Follow = "FOLLOW ME", Guard = "GUARD BASE", Hold = "HOLD SPOT", StayOut = "STAY OUT" }
Config.TARGETS = { "Nearest", "Police", "Gangs", "Weakest", "Protect" }
Config.TARGET_LABEL = { Nearest = "NEAREST", Police = "POLICE", Gangs = "GANGS", Weakest = "WEAKEST", Protect = "PROTECT ME" }
-- Firing refunds cash by rarity, a quarter more for each star past the first (picker "Cash by rarity").
Config.FIRE_REFUND = { Common = 60, Rare = 150, Epic = 400, Legendary = 1000 } :: { [string]: number }
-- Restricted players (no paid random items) hire a chosen character for cash; a duplicate is a star, as from the crate.
Config.HIRE_PRICE = { Common = 1500, Rare = 4000, Epic = 12000, Legendary = 45000 } :: { [string]: number }
Config.NAME_MAX = 20
-- What a member may carry, from its trade-off ("can't use guns", "melee only", "no melee"): Melee or Guns; nil anything.
-- Melee-only members default to the Crowbar (every player's starting weapon, never sold); the rest to the template's
-- pistol (defaultGear nil). Found in the B4 test, 2026-12-06: the gear picker offered Knuckles guns.
Config.GEAR_RULE = { Brick = "Melee", Knuckles = "Melee", TankTina = "Melee", Glitch = "Guns" } :: { [string]: string }

function Config.defaultGear(key: string): string?
	return if Config.GEAR_RULE[key] == "Melee" then "Crowbar" else nil
end

-- May member `key` carry a weapon of `category` (a weapon Tool's or catalog entry's Category attribute)?
function Config.gearFits(key: string, category: string?): boolean
	local rule = Config.GEAR_RULE[key]
	return rule == nil or (rule == "Melee") == (category == "Melee")
end

-- The order a member in `slot` follows: slots past FOLLOWERS are home ("Guard").
function Config.orderOf(member: Member, slot: number): string
	if slot > Config.FOLLOWERS then
		return "Guard"
	end
	return if member.orders and Config.ORDER_LABEL[member.orders] then member.orders else "Follow"
end

function Config.refund(rarity: string, stars: number): number
	local base = Config.FIRE_REFUND[rarity] or 0
	return math.floor(base * (1 + 0.25 * (math.clamp(stars, 1, Config.MAX_STARS) - 1)))
end

-- Put `key` in `slot`; if it sat in another slot, the two swap places (so a swap never loses anyone).
function Config.swap(slots: { string }, slot: number, key: string)
	local from = table.find(slots, key)
	if from then
		slots[from] = slots[slot]
	end
	slots[slot] = key
end

-- A name a player typed, trimmed and squeezed: nil when empty or too long (before TextService filters it).
function Config.cleanName(text: unknown): string?
	if typeof(text) ~= "string" then
		return nil
	end
	local name = (string.gsub(text :: string, "%s+", " "))
	name = (string.gsub(name, "^ ", ""))
	name = (string.gsub(name, " $", ""))
	if name == "" or utf8.len(name) == nil or (utf8.len(name) :: number) > Config.NAME_MAX then
		return nil
	end
	return name
end

-- ===== Levels and training (B5, 2026-12-06) =====
-- Developer pickers 2026-12-06 night: training a level takes 2 min per level reached so far (level 1 to 2: 2 min, 19 to
-- 20: 38 min) and the member is away from the crew while it trains, one at a time; earlier: "timers plus play" (members
-- also level from kills and banked robberies), rushing by "cash by time left" (the Robux product waits on its creation).
Config.LEVEL_CAP = { Common = 20, Rare = 25, Epic = 30, Legendary = 40 } :: { [string]: number } -- (plan: rare stays worth it)
Config.XP_KILL = 10 -- a gang member or officer the member takes down
Config.XP_SCORE = 40 -- each member in a city slot when its owner banks a robbery
Config.TRAIN_SECONDS = 120 -- per level: training from level n takes n * 120 s
Config.TRAIN_COST = { Common = 150, Rare = 300, Epic = 600, Legendary = 1200 } :: { [string]: number } -- times the level
-- Trade-offs that are about cost: Rookie "Cheap to upgrade", The Boss "Expensive to upgrade".
Config.TRAIN_MULT = { Rookie = 0.5, TheBoss = 1.5 } :: { [string]: number }
Config.RUSH_PER_MINUTE = 60 -- cash to finish now, per minute left (rounded up)
-- Each level past the first and each star past the first add to health and damage (B6's traits multiply on top).
Config.STAT_PER_LEVEL = 0.03
Config.STAT_PER_STAR = 0.10

function Config.capOf(key: string): number
	return Config.LEVEL_CAP[Config.byKey[key].rarity]
end

function Config.xpToNext(level: number): number
	return 50 + 25 * level
end

-- Add `xp` to member `key`: levels up as it fills, stopping at its cap (xp 0 there). Returns the levels gained.
function Config.addXp(member: Member, key: string, xp: number): number
	local cap, gained = Config.capOf(key), 0
	if member.level >= cap then
		member.level, member.xp = cap, 0
		return 0
	end
	member.xp += math.max(0, xp)
	while member.level < cap and member.xp >= Config.xpToNext(member.level) do
		member.xp -= Config.xpToNext(member.level)
		member.level += 1
		gained += 1
	end
	if member.level >= cap then
		member.xp = 0
	end
	return gained
end

function Config.trainCost(key: string, level: number): number
	return math.floor(Config.TRAIN_COST[Config.byKey[key].rarity] * level * (Config.TRAIN_MULT[key] or 1))
end

function Config.trainSeconds(level: number): number
	return Config.TRAIN_SECONDS * level
end

function Config.rushCost(secondsLeft: number): number
	return math.ceil(math.max(0, secondsLeft) / 60) * Config.RUSH_PER_MINUTE
end

-- Health and damage multiplier from level and stars.
function Config.statMult(level: number, stars: number): number
	return 1 + Config.STAT_PER_LEVEL * (math.max(level, 1) - 1) + Config.STAT_PER_STAR * (math.clamp(stars, 1, Config.MAX_STARS) - 1)
end

return Config

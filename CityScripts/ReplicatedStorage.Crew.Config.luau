--!strict
-- Crew roster and the recruit crate (crew phase B3, 2026-12-06). Every number here. The crate's prices, odds and pity
-- are the weapon crate's (ReplicatedStorage.Gacha.Config; developer picker 2026-12-06 "Same prices, own recruit keys");
-- its keys and pity counters are its own. Pure: no services, so Crew_Test drives it.
local Gacha = require(script.Parent.Parent:WaitForChild("Gacha"):WaitForChild("Config"))

local Config = {}

export type Character = { key: string, name: string, rarity: string, role: string, plus: string, minus: string, ability: string? }
-- name: the player's own name for it (filtered; nil = the character's); orders, target: Config.ORDERS / TARGETS keys
-- (nil = the first); gear: a weapon the owner owns that fits Config.GEAR_RULE (nil = Config.defaultGear). B4 (2026-12-06).
export type Member = { stars: number, level: number, xp: number, name: string?, orders: string?, target: string?, gear: string? }

-- The 25 characters (Crew Roster Plan, first draft; their looks come in B6), then the 10 icons (2026-12-07): film and TV
-- criminals by look, under homage names (developer picker "Homage names": no real character names). `key` is the saved
-- id: never rename one players may own.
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
	-- the icons (2026-12-07); each reuses a built ability (Config.ABILITY_OF)
	{ key = "Jester", name = "Jester", rarity = "Legendary", role = "Agent of chaos", plus = "High damage", minus = "Low HP", ability = "Decoy pulls police away" },
	{ key = "Chemist", name = "The Chemist", rarity = "Legendary", role = "Chemist", plus = "Accurate shooter", minus = "Low HP", ability = "Smoke bomb" },
	{ key = "TheDon", name = "The Don", rarity = "Legendary", role = "Family boss", plus = "Buffs the crew's damage", minus = "Slow", ability = "Rally: heals and speeds the crew" },
	{ key = "BabaYaga", name = "Baba Yaga", rarity = "Legendary", role = "Hitman", plus = "Huge damage and accuracy", minus = "Low HP", ability = "Dash strike" },
	{ key = "BigTony", name = "Big Tony", rarity = "Legendary", role = "Heavy gunner", plus = "High HP and damage", minus = "Slow, loud", ability = "Draws police fire" },
	{ key = "Mayhem", name = "Mayhem", rarity = "Epic", role = "Brawler", plus = "Fast melee combo", minus = "Can't use guns", ability = "Stuns on the third hit" },
	{ key = "RazorTom", name = "Razor Tom", rarity = "Epic", role = "Bookmaker", plus = "More cash from robberies", minus = "Low damage", ability = "Doubles one ATM" },
	{ key = "RedMask", name = "Red Mask", rarity = "Epic", role = "Heist robber", plus = "Quiet, unseen crouched", minus = "Low HP", ability = "Hidden from cameras" },
	{ key = "Nitro", name = "Nitro", rarity = "Epic", role = "Getaway driver", plus = "Tough", minus = "Slow on foot", ability = "Shakes off a pursuer" },
	{ key = "Jackdaw", name = "Jackdaw", rarity = "Epic", role = "Pirate captain", plus = "Fast", minus = "Low damage", ability = "Turns invisible briefly" },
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

-- Is `slot` open: 1 always (B7, 2026-12-07: the quests and the first-score guide are gone, picker "Open from the
-- start + free recruit"), 2 and 3 at their level, 4 and 5 once bought (in order: `bought` is how many of them).
function Config.slotOpen(slot: number, level: number, bought: number): boolean
	if slot == 1 then
		return true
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
Config.GEAR_RULE = { Brick = "Melee", Knuckles = "Melee", TankTina = "Melee", Glitch = "Guns", Mayhem = "Melee" } :: { [string]: string }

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

-- ===== The characters: looks, traits and abilities (B6, 2026-12-06 night; the 10 icons 2026-12-07) =====
-- Looks: a classic shirt, pants, a hair and at most two accessories, all items the civilians' catalog outfits already
-- load (ServerScriptService.Civilians.AvatarPool: screened, kid-safe), recombined so no crew look is a civilian's
-- (Crew_Test checks it). skin: CivilianService's 0-based tone; width / height scale the body. Crew.CrewService puts
-- them on the Offender rig once per character.
-- The icons' items (2026-12-07) are Avatar Shop items picked by thumbnail and checked on the rig; h nil: bald.
export type Look = { s: number, p: number, h: number?, hat: number?, face: number?, neck: number?, back: number?,
	skin: number, width: number?, height: number? }
Config.LOOKS = {
	Rookie = { s = 15915039862, p = 129458426, h = 9243976603, hat = 12803855954, skin = 2 }, -- white tee, jeans, red cap
	Brick = { s = 12859984269, p = 12598481285, h = 4773873546, hat = 16150927739, skin = 7, width = 1.15 }, -- vest, cargos, beanie
	Twitch = { s = 17893223401, p = 17585422148, h = 9243995099, hat = 12920022570, skin = 0, width = 0.9 }, -- tracksuit, headphones
	Penny = { s = 6704178614, p = 14978311000, h = 5318404973, back = 12246126589, skin = 4 }, -- pink tracksuit, backpack
	LookoutLou = { s = 5901722218, p = 3940700599, h = 9244033194, hat = 14462497, face = 51245241, skin = 3 }, -- windbreaker, cap, shades
	Sparky = { s = 4400144263, p = 382538503, h = 9244014391, face = 4936055418, skin = 1 }, -- red windbreaker, retro shades
	Mumbles = { s = 8819330728, p = 13063157758, h = 6823338112, hat = 6810623653, skin = 6 }, -- jersey hoodie, backwards cap
	Dozer = { s = 9024906110, p = 6824930378, h = 11207845538, neck = 4369396289, skin = 8, width = 1.25, height = 1.08 },
	Glitch = { s = 96510469, p = 5727974213, h = 15089852977, hat = 6904816146, skin = 0 }, -- black hoodie, gamer headphones
	Knuckles = { s = 6726897383, p = 398635338, h = 7193452166, hat = 3210191970, skin = 5, width = 1.1 }, -- hoodie, black cap
	Echo = { s = 8897094086, p = 7704298975, h = 15728271241, hat = 8571437919, skin = 2 }, -- blue hoodie, headphones
	Patch = { s = 12542424922, p = 117436666145142, h = 13251126488, back = 8210597039, skin = 5 }, -- all white, a bag
	Slick = { s = 6570558718, p = 12735179868, h = 9244021842, neck = 5355321395, skin = 3 }, -- blazer, slacks, chain
	Vinnie = { s = 6688743465, p = 12380638156, h = 7193405096, hat = 5972859807, skin = 9, width = 1.12 }, -- puffer, beanie
	Whisper = { s = 4380261167, p = 91321960147976, h = 13856173456, neck = 7491833580, skin = 1, width = 0.92 }, -- all black
	Ace = { s = 92702770045569, p = 15990040030, h = 9174354743, face = 15028865476, skin = 6 }, -- zip-up, shades
	Blaze = { s = 1431276681, p = 5556878025, h = 6441570748, back = 9120660502, skin = 2 }, -- red flannel, big backpack
	Viper = { s = 6365455814, p = 13925546056, h = 6441556987, skin = 7, width = 0.95 }, -- black techwear
	Professor = { s = 6618059208, p = 17611613734, h = 7193419595, face = 4197739997, skin = 4 }, -- cardigan, reading glasses
	TankTina = { s = 6870740544, p = 9546752162, h = 13251161977, skin = 6, width = 1.2 }, -- puffer gilet
	Rocket = { s = 16861359268, p = 6549747367, h = 9244131570, hat = 6829037334, skin = 3 }, -- orange tracksuit, cap
	Ghost = { s = 1175311558, p = 470337900, h = 376526888, skin = 0, width = 0.92 }, -- all white
	TheBoss = { s = 7285439133, p = 6861834587, h = 9243992729, hat = 5102415222, skin = 5, height = 1.05 }, -- black suit, hat
	Goldie = { s = 1080387085, p = 93927860480576, h = 11597599236, neck = 4846578500, skin = 3 }, -- white blazer, pendant
	Titan = { s = 6279935515, p = 88290463293318, h = 12432342407, skin = 8, width = 1.3, height = 1.15 }, -- puffer, biggest
	Jester = { s = 121482281509706, p = 11394132756, h = 6995506044, face = 15230039096, skin = 0 }, -- purple suit, green hair, clown face
	Chemist = { s = 107010493778401, p = 9564266051, hat = 16125335835, face = 72464627038195, skin = 2 }, -- pork pie and shades, goatee
	TheDon = { s = 4057671967, p = 16839368361, h = 128977425250405, face = 130614891529816, skin = 3, height = 1.03 }, -- tux, rose
	BabaYaga = { s = 4850822395, p = 4128128295, h = 91885259763321, face = 4995497755, skin = 2 }, -- black suit, long hair, stubble
	BigTony = { s = 86077032689305, p = 4788264977, h = 93415801256469, skin = 4 }, -- white suit, red shirt
	Mayhem = { s = 6303229244, p = 6303247203, h = 72314113490658, skin = 0 }, -- red and black diamonds, pigtails
	RazorTom = { s = 13977457465, p = 13977371312, h = 6505853283, hat = 118338186275464, skin = 1 }, -- three-piece, flat cap
	RedMask = { s = 5162159542, p = 5167301634, hat = 111596370016845, skin = 3 }, -- red jumpsuit, painter's mask and hood
	Nitro = { s = 85182195583343, p = 10567403270, neck = 129055253489985, skin = 6, width = 1.2 }, -- white tank, cross chain
	Jackdaw = { s = 5992730458, p = 4901317948, h = 118017309853334, face = 121575537832873, skin = 3 }, -- pirate hat and dreads
} :: { [string]: Look }

-- Traits: each strength and trade-off that is a number, as multipliers (1 when absent) on top of level and stars;
-- noFight: never starts or answers a fight ("Can't fight"); taunt: police in TAUNT_RANGE shoot it before its owner.
export type Trait = { hp: number?, damage: number?, speed: number?, accuracy: number?, noFight: boolean?, taunt: boolean? }
Config.TRAITS = {
	Brick = { hp = 1.5, speed = 0.85 },
	Twitch = { hp = 0.7, speed = 1.3 },
	Penny = { noFight = true },
	LookoutLou = { damage = 0.7 },
	Sparky = { accuracy = 1.4, damage = 0.85 }, -- (slow to reload: less damage over a fight)
	Mumbles = { hp = 0.8, damage = 0.8 },
	Dozer = { hp = 2, speed = 0.75, taunt = true },
	Glitch = { hp = 0.75 },
	Knuckles = { damage = 1.2 },
	Echo = { damage = 0.7, taunt = true },
	Patch = { damage = 0.7 },
	Slick = { speed = 0.85 },
	Vinnie = { damage = 1.3, speed = 0.85 },
	Whisper = { hp = 0.75 },
	Ace = { accuracy = 1.6 },
	Viper = { hp = 0.7, damage = 1.25 }, -- (bonus from behind: more damage overall)
	Professor = { noFight = true },
	TankTina = { hp = 1.8, speed = 0.8 }, -- (the riot shield: more health until it has a model)
	Rocket = { hp = 0.8, damage = 0.8 },
	Ghost = { hp = 0.65 },
	TheBoss = { hp = 1.2 },
	Goldie = { hp = 0.7, damage = 0.7 },
	Titan = { hp = 2.5, damage = 1.5, speed = 0.7 },
	Jester = { hp = 0.8, damage = 1.35 },
	Chemist = { hp = 0.85, accuracy = 1.4 },
	TheDon = { hp = 1.2, speed = 0.85 },
	BabaYaga = { hp = 0.85, damage = 1.4, accuracy = 1.4 },
	BigTony = { hp = 1.7, damage = 1.3, speed = 0.85, taunt = true },
	Mayhem = { hp = 0.9, damage = 1.15, speed = 1.15 },
	RazorTom = { damage = 0.8 },
	RedMask = { hp = 0.8 },
	Nitro = { hp = 1.4, speed = 0.9 },
	Jackdaw = { damage = 0.8, speed = 1.15 },
} :: { [string]: Trait }

function Config.trait(key: string): Trait
	return Config.TRAITS[key] or {}
end

-- Abilities that need no new clip (developer picker 2026-12-06 night: "No new clips tonight"). The rest wait for clips
-- or for "rob with me"; the menu marks them SOON.
Config.PATCH_HEAL = 0.02 -- of max health, every PATCH_EVERY s, to each member within PATCH_RANGE of Patch
Config.PATCH_EVERY = 2
Config.PATCH_RANGE = 30
Config.PATCH_REVIVE = 15 -- s: a member downed while Patch is up is back this soon instead of BACK_AFTER, once a life
Config.BOSS_DAMAGE = 1.15 -- every other member's damage while The Boss is out (an open city slot, not training)
Config.RALLY_EVERY = 40 -- s between rallies, only while The Boss is fighting
Config.RALLY_RANGE = 40
Config.RALLY_HEAL = 0.3 -- of max health
Config.RALLY_SPEED = 1.25
Config.RALLY_SECONDS = 6
Config.LOU_RANGE = 120 -- studs from the owner; only while the owner is wanted
Config.LOU_COOLDOWN = 20
Config.GOLDIE_BONUS = 0.2 -- of each robbery the owner banks while Goldie is out
Config.TAUNT_RANGE = 60

-- ===== Crew against crew (B7, 2026-12-07; Crew.TurfService, Crew.ChallengeService, Crew.Rivals) =====
-- The gangs' turfs: the 400 x 400 GangTurf squares round each gang's pad (Workspace.PatrolKeepOut, set in Edit, also
-- what keeps police patrols out). `region` names the square, `name` is what the HUD and the map say.
Config.TURFS = {
	{ id = "Thug", region = "GangTurf_ThugSpawner", name = "THUGS" },
	{ id = "Offender", region = "GangTurf_OffenderSpawner", name = "OFFENDERS" },
	{ id = "Smuggler", region = "GangTurf_SmugglerSpawner", name = "SMUGGLERS" },
	{ id = "Disrupters", region = "GangTurf_DisruptersSpawner", name = "DISRUPTERS" },
	{ id = "Saboteur", region = "GangTurf_SaboteurSpawner", name = "SABOTEURS" },
	{ id = "Bandits", region = "GangTurf_BanditsSpawner", name = "BANDITS" },
} :: { { id: string, region: string, name: string } }
Config.TURF_TAKE_SECONDS = 8 -- your crew alone in it (no gang member, no rival side) this long takes it
Config.TURF_PAY_EVERY = 60 -- s between a held turf's payouts
Config.TURF_CASH = 150 -- a held turf pays this every TURF_PAY_EVERY
Config.TURF_TAKE_XP = 100 -- player XP for taking a turf
Config.TURF_HOLD_XP = 10 -- player XP each payout, a turf
Config.CHALLENGE_RANGE = 150 -- studs: how near the other player must be to challenge them
Config.CHALLENGE_ANSWER = 15 -- s to accept
Config.CHALLENGE_RADIUS = 80 -- studs: the ring's radius
Config.CHALLENGE_SECONDS = 120 -- a fight's longest
Config.CHALLENGE_LEAVE = 5 -- s outside the ring (plus CHALLENGE_LEAVE_PAD studs) before you forfeit
Config.CHALLENGE_LEAVE_PAD = 25
Config.CHALLENGE_TAKE = 0.1 -- of the loser's cash to the winner
Config.CHALLENGE_XP = 150 -- player XP for winning
Config.CHALLENGE_COOLDOWN = 10 -- s between one player's challenges
Config.GOLDIE_ATM_EVERY = 300 -- s: Goldie doubles one street ATM, then waits
-- every ability line is built (the clip ones in Crew.CrewAbilities, 2026-12-06); a new character's goes SOON until it is
Config.ABILITY_LIVE = {
	Patch = true, TheBoss = true, Dozer = true, Brick = true, Glitch = true, Knuckles = true, Echo = true, Whisper = true,
	Blaze = true, Viper = true, Professor = true, TankTina = true, Rocket = true, Ghost = true, Goldie = true, Titan = true,
	Jester = true, Chemist = true, TheDon = true, BabaYaga = true, BigTony = true, Mayhem = true, RazorTom = true,
	RedMask = true, Nitro = true, Jackdaw = true,
} :: { [string]: boolean }

-- The icons (2026-12-07, developer picker "reused abilities") run the ability of the character named here; every
-- ability check goes through Config.ability, so a key not listed is its own ability.
Config.ABILITY_OF = {
	Jester = "Echo", Chemist = "Blaze", TheDon = "TheBoss", BabaYaga = "Viper", BigTony = "Dozer", Mayhem = "Knuckles",
	RazorTom = "Goldie", RedMask = "Whisper", Nitro = "Rocket", Jackdaw = "Ghost",
} :: { [string]: string }

function Config.ability(key: string): string
	return Config.ABILITY_OF[key] or key
end

-- Health and damage multipliers of member `key`: level and stars, its trait, and The Boss's lift to the others.
function Config.memberStats(key: string, level: number, stars: number, bossOut: boolean?): (number, number)
	local base, trait = Config.statMult(level, stars), Config.trait(key)
	local boss = if bossOut and Config.ability(key) ~= "TheBoss" then Config.BOSS_DAMAGE else 1
	return base * (trait.hp or 1), base * (trait.damage or 1) * boss
end

return Config

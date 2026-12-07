--!strict
-- Crew roster and the recruit crate (crew phase B3, 2026-12-06). Every number here. The crate's prices, odds and pity
-- are the weapon crate's (ReplicatedStorage.Gacha.Config; developer picker 2026-12-06 "Same prices, own recruit keys");
-- its keys and pity counters are its own. Pure: no services, so Crew_Test drives it.
local Gacha = require(script.Parent.Parent:WaitForChild("Gacha"):WaitForChild("Config"))
local HeldProps = require(script.Parent.Parent:WaitForChild("HeldProps")) -- (holdProp only)

local Config = {}

export type Character = { key: string, name: string, rarity: string, role: string, plus: string, minus: string, ability: string? }
-- name: the player's own name for it (filtered; nil = the character's); orders, target: Config.ORDERS / TARGETS keys
-- (nil = the first); gear: a weapon the owner owns that fits Config.GEAR_RULE (nil = Config.defaultGear). B4 (2026-12-06).
export type Member = { stars: number, level: number, xp: number, name: string?, orders: string?, target: string?, gear: string? }

-- 35 iconic film, TV and game criminals (2026-12-07 night, developer: "switch all the crew into real tv show, movies and
-- game criminals ... our key selling point"; picker "For now we use real names, later we will change to Homage names").
-- `key` is the saved id and never changes: each slot of the first 25 (Crew Roster Plan) took a new character of its tier
-- whose role fits its ability, so a player who owned "Rookie" now owns Lamar. The names are only here.
-- (The 25 originals were Rookie, Brick, Twitch, Penny, Lookout Lou, Sparky, Mumbles, Dozer, Glitch, Knuckles, Echo, Patch,
-- Slick, Vinnie, Whisper, Ace, Blaze, Viper, Professor, Tank Tina, Rocket, Ghost, The Boss, Goldie, Titan.)
Config.CHARACTERS = {
	{ key = "Rookie", name = "Lamar", rarity = "Common", role = "All-rounder", plus = "Cheap to upgrade", minus = "Average at everything" },
	{ key = "Brick", name = "Denver", rarity = "Common", role = "Bruiser", plus = "High HP, melee", minus = "Slow, can't use guns", ability = "Shoves police back" },
	{ key = "Twitch", name = "Badger", rarity = "Common", role = "Runner", plus = "Fast", minus = "Low HP" },
	{ key = "Penny", name = "Harry", rarity = "Common", role = "Register thief", plus = "Robs registers fast", minus = "Can't fight" },
	{ key = "LookoutLou", name = "Skinny Pete", rarity = "Common", role = "Lookout", plus = "Warns when police are near", minus = "Low damage" },
	{ key = "Sparky", name = "Ryder", rarity = "Common", role = "Shooter", plus = "Good accuracy", minus = "Slow to reload" },
	{ key = "Mumbles", name = "Fredo", rarity = "Common", role = "Driver", plus = "Drives getaway cars", minus = "Weak on foot" },
	{ key = "Dozer", name = "Marv", rarity = "Common", role = "Tank", plus = "Very high HP", minus = "Very slow, can't rob", ability = "Draws police fire" },
	{ key = "Glitch", name = "Jesse Pinkman", rarity = "Rare", role = "Hacker", plus = "Hacks faster", minus = "Low HP, no melee", ability = "Blinds one camera" },
	{ key = "Knuckles", name = "Arthur Shelby", rarity = "Rare", role = "Brawler", plus = "Strong melee combo", minus = "Can't use guns", ability = "Stuns on the third hit" },
	{ key = "Echo", name = "Franklin", rarity = "Rare", role = "Distraction", plus = "Pulls police aggro", minus = "Low damage", ability = "Decoy noise" },
	{ key = "Patch", name = "Saul Goodman", rarity = "Rare", role = "Fixer", plus = "Heals the crew slowly", minus = "Low damage", ability = "Revives a downed member once" },
	{ key = "Slick", name = "Berlin", rarity = "Rare", role = "Safecracker", plus = "Opens safes faster", minus = "Slow" },
	{ key = "Vinnie", name = "Big Smoke", rarity = "Rare", role = "Heavy shooter", plus = "High damage", minus = "Slow, loud" },
	{ key = "Whisper", name = "Tokyo", rarity = "Rare", role = "Stealth", plus = "Quiet, unseen crouched", minus = "Low HP", ability = "Hidden from cameras" },
	{ key = "Ace", name = "Niko Bellic", rarity = "Rare", role = "Marksman", plus = "Long-range accuracy", minus = "Weak up close" },
	{ key = "Blaze", name = "Michael De Santa", rarity = "Epic", role = "Demolition", plus = "Breaks doors faster", minus = "Hurts own crew up close", ability = "Smoke grenade" },
	{ key = "Viper", name = "Tommy Vercetti", rarity = "Epic", role = "Assassin", plus = "Bonus damage from behind", minus = "Low HP", ability = "Dash strike" },
	{ key = "Professor", name = "The Professor", rarity = "Epic", role = "Mastermind", plus = "Shortens robbery puzzles", minus = "Can't fight", ability = "Shows the vault code" },
	{ key = "TankTina", name = "Tony Soprano", rarity = "Epic", role = "Enforcer", plus = "Takes the hits for you", minus = "Slow, melee only", ability = "Covers you" },
	{ key = "Rocket", name = "CJ", rarity = "Epic", role = "Getaway ace", plus = "Cars go faster", minus = "Weak on foot", ability = "Shakes off a pursuer" },
	{ key = "Ghost", name = "Gus Fring", rarity = "Epic", role = "Infiltrator", plus = "Opens the Bank vault faster", minus = "Fragile", ability = "Turns invisible briefly" },
	{ key = "TheBoss", name = "Arthur Morgan", rarity = "Legendary", role = "Outlaw", plus = "Buffs the crew's damage", minus = "Expensive to upgrade", ability = "Dead Eye: 4 marked shots that never miss" },
	{ key = "Goldie", name = "Agent 47", rarity = "Legendary", role = "Silent assassin", plus = "Deadly accurate", minus = "Fragile", ability = "Ghost: unseen by police and cameras" },
	{ key = "Titan", name = "Trevor Philips", rarity = "Legendary", role = "Juggernaut", plus = "Huge HP and damage", minus = "Slowest, can't rob", ability = "Rampage: double damage and knockback" },
	-- the icons (2026-12-07): the Legendaries have their own signature ability (2026-12-07 night, Crew.CrewAbilities),
	-- the Epics reuse a built one (Config.ABILITY_OF)
	{ key = "Jester", name = "Joker", rarity = "Legendary", role = "Agent of chaos", plus = "High damage", minus = "Low HP", ability = "Laughing gas: police can't shoot" },
	{ key = "Chemist", name = "Heisenberg", rarity = "Legendary", role = "Chemist", plus = "Accurate shooter", minus = "Low HP", ability = "Blue flask: a chemical blast" },
	{ key = "TheDon", name = "Don Corleone", rarity = "Legendary", role = "Family boss", plus = "Tough", minus = "Slow", ability = "The offer: a gang member fights for you" },
	{ key = "BabaYaga", name = "John Wick", rarity = "Legendary", role = "Hitman", plus = "Huge damage and accuracy", minus = "Low HP", ability = "Dash: takes down up to 3 enemies" },
	{ key = "BigTony", name = "Tony Montana", rarity = "Legendary", role = "Heavy gunner", plus = "High HP and damage, draws fire", minus = "Slow, loud", ability = "Little friend: a grenade volley" },
	{ key = "Mayhem", name = "Harley Quinn", rarity = "Epic", role = "Brawler", plus = "Fast melee combo", minus = "Can't use guns", ability = "Stuns on the third hit" },
	{ key = "RazorTom", name = "Thomas Shelby", rarity = "Epic", role = "Bookmaker", plus = "More cash from robberies", minus = "Low damage", ability = "Doubles one ATM" },
	{ key = "RedMask", name = "Danny Ocean", rarity = "Epic", role = "Heist planner", plus = "Quiet, unseen crouched", minus = "Low HP", ability = "Hidden from cameras" },
	{ key = "Nitro", name = "Dom Toretto", rarity = "Epic", role = "Getaway driver", plus = "Tough", minus = "Slow on foot", ability = "Shakes off a pursuer" },
	{ key = "Jackdaw", name = "Jack Sparrow", rarity = "Epic", role = "Pirate captain", plus = "Fast", minus = "Low damage", ability = "Turns invisible briefly" },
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
	-- the 25 slots' new characters (2026-12-07 night), Avatar Shop items by character name, picked by thumbnail
	Rookie = { s = 2617868625, p = 9963232056, h = 12094575759, skin = 9 }, -- Lamar: green tee and chain, short dreads
	Brick = { s = 5162159542, p = 5167301634, hat = 111596370016845, skin = 3, width = 1.15 }, -- Denver: red jumpsuit, Dali mask
	Twitch = { s = 6744196931, p = 3963288475, h = 111895842100871, hat = 18927174337, face = 96842327519524, skin = 1, width = 0.9 }, -- Badger: hoodie, beanie, beard
	Penny = { s = 98915710147508, p = 73991169510175, h = 17859879278, hat = 12051951936, skin = 3 }, -- Harry (Home Alone): coat, black beanie
	LookoutLou = { s = 16810345630, p = 5713111421, h = 107754740488210, hat = 137529656030702, skin = 1, width = 0.88, height = 1.05 }, -- Skinny Pete
	Sparky = { s = 5759897485, p = 5759899055, h = 17859879278, hat = 14462497, face = 107424871427411, skin = 8 }, -- Ryder: cap, aviators
	Mumbles = { s = 72724150220223, p = 14053149530, h = 75350603646027, face = 125296917511418, skin = 2 }, -- Fredo: three-piece, mustache
	Dozer = { s = 87402337782650, p = 129274802755040, h = 100199420486417, skin = 1, width = 0.95, height = 1.12 }, -- Marv (Home Alone), tall
	Glitch = { s = 17896540101, p = 14972878868, h = 118122971099393, hat = 17024190851, skin = 1 }, -- Jesse Pinkman: hoodie, beanie, baggy jeans (2026-12-08)
	Knuckles = { s = 12296027561, p = 12296034098, h = 135701758740514, face = 140354436749422, skin = 1, width = 1.1 }, -- Arthur Shelby
	Echo = { s = 132823581149380, p = 14294197470, h = 84738378822492, skin = 8 }, -- Franklin: green and white jacket
	Patch = { s = 10677768848, p = 10746933182, h = 96617176340254, skin = 2 }, -- Saul Goodman: grey suit, loud tie, comb-over
	Slick = { s = 6279905499, p = 5167301634, h = 72356233084125, face = 136781932550953, skin = 2 }, -- Berlin: jumpsuit and suit, goatee
	Vinnie = { s = 1730215555, p = 1730217669, h = 17859879278, hat = 114139072462798, face = 13423332579, skin = 9, width = 1.3 }, -- Big Smoke
	Whisper = { s = 5167303058, p = 5167301634, h = 77920227960052, skin = 2, width = 0.92 }, -- Tokyo: red jumpsuit, black bob
	Ace = { s = 1010617329, p = 12471995195, h = 105799680427835, face = 119093588856459, skin = 2 }, -- Niko Bellic: jacket, buzz cut
	Blaze = { s = 97714313687551, p = 70984957112543, h = 72356233084125, skin = 2 }, -- Michael De Santa: grey suit
	Viper = { s = 124132326974181, p = 5897767066, h = 71148076046937, skin = 3 }, -- Tommy Vercetti: Hawaiian shirt, jeans
	Professor = { s = 81582514521319, p = 14053149530, h = 88160915367872, hat = 106409413642590, face = 96842327519524, skin = 2 }, -- The Professor
	TankTina = { s = 13722434551, p = 15560900936, h = 118538226182844, skin = 3, width = 1.25 }, -- Tony Soprano: bowling shirt, balding
	Rocket = { s = 81477127861270, p = 8063129167, h = 17859879278, skin = 8 }, -- CJ: white ribbed tank, blue jeans (his San Andreas default, 2026-12-08)
	Ghost = { s = 10264752799, p = 14053149530, face = 107180219010431, skin = 7 }, -- Gus Fring: Pollos shirt and tie, glasses; bald
	TheBoss = { s = 13566061366, p = 13566086883, h = 100199420486417, hat = 86623491199468, face = 96842327519524, skin = 2 }, -- Arthur Morgan
	Goldie = { s = 6727323681, p = 6314331243, skin = 1, height = 1.04 }, -- Agent 47: black suit, red tie; bald
	Titan = { s = 102614192714452, p = 74120731315926, h = 118538226182844, face = 119093588856459, skin = 2, width = 1.1, height = 1.03 }, -- Trevor
	Jester = { s = 121482281509706, p = 11394132756, h = 6995506044, face = 15230039096, skin = 0 }, -- purple suit, green hair, clown face
	Chemist = { s = 107010493778401, p = 9564266051, hat = 16125335835, face = 72464627038195, skin = 2 }, -- pork pie and shades, goatee
	TheDon = { s = 4057671967, p = 16839368361, h = 128977425250405, face = 130614891529816, skin = 3, height = 1.03 }, -- tux, rose
	BabaYaga = { s = 4850822395, p = 4128128295, h = 91885259763321, face = 4995497755, skin = 2 }, -- black suit, long hair, stubble
	BigTony = { s = 86077032689305, p = 4788264977, h = 93415801256469, skin = 4 }, -- white suit, red shirt
	Mayhem = { s = 6303229244, p = 6303247203, h = 72314113490658, skin = 0 }, -- red and black diamonds, pigtails
	RazorTom = { s = 13977457465, p = 13977371312, hat = 118338186275464, skin = 1 }, -- three-piece, flat cap (no hair: the undercut hid the cap, 2026-12-08)
	RedMask = { s = 14777330407, p = 14053149530, h = 105799680427835, skin = 3 }, -- Danny Ocean: black suit, open collar
	Nitro = { s = 85182195583343, p = 10567403270, neck = 129055253489985, skin = 4, width = 1.2 }, -- white tank, cross chain (tan: 6 read orange on the bare arms, 2026-12-08)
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
	Goldie = { hp = 0.75, damage = 1.3, accuracy = 1.4 }, -- Agent 47 (2026-12-07 night)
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
Config.LOU_RANGE = 120 -- studs from the owner; only while the owner is wanted
Config.LOU_COOLDOWN = 20
Config.GOLDIE_BONUS = 0.2 -- of each robbery the owner banks while Thomas Shelby is out (Goldie's in B6)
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
Config.GOLDIE_ATM_EVERY = 300 -- s: Thomas Shelby doubles one street ATM, then waits
-- every ability line is built (the clip ones in Crew.CrewAbilities, 2026-12-06); a new character's goes SOON until it is
Config.ABILITY_LIVE = {
	Patch = true, TheBoss = true, Dozer = true, Brick = true, Glitch = true, Knuckles = true, Echo = true, Whisper = true,
	Blaze = true, Viper = true, Professor = true, TankTina = true, Rocket = true, Ghost = true, Goldie = true, Titan = true,
	Jester = true, Chemist = true, TheDon = true, BabaYaga = true, BigTony = true, Mayhem = true, RazorTom = true,
	RedMask = true, Nitro = true, Jackdaw = true,
} :: { [string]: boolean }

-- The Epic icons (2026-12-07, developer picker "reused abilities") run the ability of the character named here; every
-- ability check goes through Config.ability, so a key not listed is its own ability. The Legendaries are their own
-- since 2026-12-07 night, and Thomas Shelby runs his own money (Agent 47 took Goldie's slot).
Config.ABILITY_OF = {
	Mayhem = "Knuckles", RedMask = "Whisper", Nitro = "Rocket", Jackdaw = "Ghost",
} :: { [string]: string }

function Config.ability(key: string): string
	return Config.ABILITY_OF[key] or key
end

-- Each member's idle (2026-12-08, developer: "Add an animation for all idles of the crew"): an idle from Roblox's own
-- avatar animation packs (each pack's Idle holds two, 1 and 2; Roblox-made, so they play in any experience), matched to
-- the character. A calm member standing still puts its weapon away and plays it (CrewService `relax`); the crate reveal,
-- the crew menu line-up and the admin CREW viewer play it too (Config.idleAnimation).
Config.IDLE = {
	-- Legendary
	Jester = "10921071918", -- Cartoony 1: the Joker's springy showman
	Chemist = "10921117521", -- Knight 1: Heisenberg, upright and still
	TheDon = "10921101664", -- Elder 1: the old Don, hands behind
	BabaYaga = "10921155160", -- Ninja 1: John Wick, ready to fight
	BigTony = "10921288909", -- Superhero 1: Tony Montana's chest out
	Titan = "10921330408", -- Werewolf 1: Trevor, hunched and feral
	Goldie = "10921118894", -- Knight 2: Agent 47, composed
	TheBoss = "10921272275", -- Stylish 1: Arthur Morgan's easy weight shift
	-- Epic
	Mayhem = "10921054344", -- Bubbly 1: Harley Quinn
	RazorTom = "10921232093", -- Oldschool 2: Thomas Shelby, still
	Professor = "10921258489", -- Rthro 2: The Professor, thinking
	Nitro = "10921290167", -- Superhero 2: Dom Toretto, arms crossed
	Jackdaw = "750781874", -- Pirate 1: Jack Sparrow's sway
	Viper = "10921273958", -- Stylish 2: Tommy Vercetti
	Rocket = "10921259953", -- Rthro 1: CJ
	Blaze = "10921117521", -- Knight 1: Michael De Santa
	TankTina = "10921288909", -- Superhero 1: Tony Soprano, the boss's stance
	Ghost = "10921316709", -- Vampire 2: Gus Fring, composed
	RedMask = "10921259953", -- Rthro 1: Danny Ocean
	-- Rare
	Glitch = "10921072875", -- Cartoony 2: Jesse Pinkman, restless
	Patch = "10921258489", -- Rthro 2: Saul Goodman
	Echo = "10921259953", -- Rthro 1: Franklin
	Ace = "10921230744", -- Oldschool 1: Niko Bellic
	Whisper = "10921155867", -- Ninja 2: Tokyo
	Slick = "10921315373", -- Vampire 1: Berlin's flourish
	Knuckles = "10921333667", -- Werewolf 2: Arthur Shelby, the brawler
	Vinnie = "10921102574", -- Elder 2: Big Smoke
	-- Common
	Rookie = "10921072875", -- Cartoony 2: Lamar
	Brick = "10921288909", -- Superhero 1: Denver
	Twitch = "10921301576", -- Toy 1: Badger
	Penny = "10921232093", -- Oldschool 2: Harry
	LookoutLou = "10921302207", -- Toy 2: Skinny Pete
	Sparky = "10921273958", -- Stylish 2: Ryder
	Mumbles = "10921101664", -- Elder 1: Fredo
	Dozer = "10921290167", -- Superhero 2: Marv
} :: { [string]: string }

-- "rbxassetid://<id>" of member `key`'s idle, or nil (then the shared idle plays).
function Config.idleAnimation(key: string): string?
	local id = Config.IDLE[key]
	return if id then "rbxassetid://" .. id else nil
end

-- The prop idles (2026-12-08, developer picker "Crew idles (counting cash, coin flip, phone, cards, a flask for
-- Heisenberg)"): the member holds `prop` (ReplicatedStorage.HeldProps, built from parts) on `part`, `grip` from the hand to the prop's
-- pivot, and plays `clip` (an arm layer, looped; Route C, Blender crew_idle_clips.py) over its idle. `joint`: the prop
-- hangs on a Motor6D named after it that the clip keys (the coin's flight). Phone: the civilians' phone, read in both
-- hands (Combat.Clips DeviceBrowse; the civilians' phoneEar lifted this rig's hand over its head), the screen to the eyes.
local PHONE = { prop = "Phone", part = "RightHand", clip = "115684067438169",
	grip = CFrame.new(-0.551, -0.164, -0.099) * CFrame.fromEulerAnglesXYZ(2.1538, 0.5581, 2.0151) }
-- (grips measured 2026-12-08 on the clip in Studio: each prop upright on the fist at its hold frame; the flask halfway
-- between the lowered and the raised hand, 20 degrees off upright at either)
Config.PROP_IDLE = {
	BigTony = { prop = "Cash", part = "LeftHand", clip = "124016184747627",
		grip = CFrame.new(-0.092, 0.3, -0.671) * CFrame.fromEulerAnglesXYZ(-1.4044, 1.1082, 0.2823) },
	RazorTom = { prop = "Coin", part = "RightHand", clip = "84730596679991", joint = true,
		grip = CFrame.new(0.152, 0.063, -0.645) * CFrame.fromEulerAnglesXYZ(1.8454, -0.6438, -1.2816) },
	RedMask = { prop = "Cards", part = "LeftHand", clip = "91526035001411",
		grip = CFrame.new(-0.12, 0.292, -0.666) * CFrame.fromEulerAnglesXYZ(-1.4603, 1.0661, 0.3418) },
	Chemist = { prop = "Flask", part = "RightHand", clip = "100335728267416",
		grip = CFrame.new(0.642, 0.058, -1.316) * CFrame.fromEulerAnglesXYZ(-1.9825, -0.7737, -0.6435) },
	Professor = PHONE,
	Patch = PHONE,
} :: { [string]: { prop: string, part: string, grip: CFrame, clip: string, joint: boolean? } }

-- Puts member `key`'s idle prop in `model`'s hand and plays its clip (priority Action, faded in); returns both to undo,
-- or nil when it has none or the model lacks the hand or an Animator.
function Config.holdProp(model: Model, key: string): (Model?, AnimationTrack?)
	local spec = Config.PROP_IDLE[key]
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local prop = spec and animator and HeldProps.attach(model, spec.prop, spec.part, spec.grip, spec.joint)
	if not (spec and prop) then
		return nil, nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://" .. spec.clip
	local track = (animator :: Animator):LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	track:Play(0.3)
	return prop, track
end

-- Health and damage multipliers of member `key`: level and stars, its trait, and The Boss's lift to the others.
function Config.memberStats(key: string, level: number, stars: number, bossOut: boolean?): (number, number)
	local base, trait = Config.statMult(level, stars), Config.trait(key)
	local boss = if bossOut and Config.ability(key) ~= "TheBoss" then Config.BOSS_DAMAGE else 1
	return base * (trait.hp or 1), base * (trait.damage or 1) * boss
end

return Config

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
-- The hint names came on 2026-12-24 (developer: "The purpose of 1:1 looks was for my reference, you can change the crew's
-- name"; picker "Mix of both"): each hints at its character, who is named in Art/Crew/kit/specs.py only.
-- (The 25 originals were Rookie, Brick, Twitch, Penny, Lookout Lou, Sparky, Mumbles, Dozer, Glitch, Knuckles, Echo, Patch,
-- Slick, Vinnie, Whisper, Ace, Blaze, Viper, Professor, Tank Tina, Rocket, Ghost, The Boss, Goldie, Titan.)
Config.CHARACTERS = {
	{ key = "Rookie", name = "Lamont", rarity = "Common", role = "All-rounder", plus = "Cheap to upgrade", minus = "Average at everything" },
	{ key = "Brick", name = "Boulder", rarity = "Common", role = "Bruiser", plus = "High HP, melee", minus = "Slow, can't use guns", ability = "Shoves police back" },
	{ key = "Twitch", name = "Beaver", rarity = "Common", role = "Runner", plus = "Fast", minus = "Low HP" },
	{ key = "Penny", name = "Sticky Harry", rarity = "Common", role = "Register thief", plus = "Robs registers fast", minus = "Can't fight" },
	{ key = "LookoutLou", name = "Slim Pete", rarity = "Common", role = "Lookout", plus = "Warns when police are near", minus = "Low damage" },
	{ key = "Sparky", name = "Lil Rider", rarity = "Common", role = "Shooter", plus = "Good accuracy", minus = "Slow to reload" },
	-- (2026-12-18, developer: "We don't need crew drivers, change their traits to something else"; picker "Fit each one":
	-- Fredo the Bag man, CJ the Street soldier, Dom the Bodyguard; Badger's Runner a THIEF. Their keys stay.)
	{ key = "Mumbles", name = "Alfredo", rarity = "Common", role = "Bag man", plus = "Carries a bigger bag", minus = "Weak on foot" },
	{ key = "Dozer", name = "Crowbar Marvin", rarity = "Common", role = "Tank", plus = "Very high HP", minus = "Very slow, can't rob", ability = "Draws police fire" },
	{ key = "Glitch", name = "Cap'n Cook", rarity = "Rare", role = "Hacker", plus = "Hacks faster", minus = "Low HP, no melee", ability = "Blinds one camera" },
	{ key = "Knuckles", name = "Mad Arty", rarity = "Rare", role = "Brawler", plus = "Strong melee combo", minus = "Can't use guns", ability = "Stuns on the third hit" },
	{ key = "Echo", name = "Frankie C", rarity = "Rare", role = "Distraction", plus = "Pulls police aggro", minus = "Low damage", ability = "Decoy noise" },
	{ key = "Patch", name = "Sol Goodguy", rarity = "Rare", role = "Fixer", plus = "Heals the crew slowly", minus = "Low damage", ability = "Revives a downed member once" },
	{ key = "Slick", name = "Munich", rarity = "Rare", role = "Safecracker", plus = "Opens safes faster", minus = "Slow" },
	{ key = "Vinnie", name = "Number Nine", rarity = "Rare", role = "Heavy shooter", plus = "High damage", minus = "Slow, loud" },
	{ key = "Whisper", name = "Kyoto", rarity = "Rare", role = "Stealth", plus = "Quiet, unseen crouched", minus = "Low HP", ability = "Hidden from cameras" },
	{ key = "Ace", name = "Cousin Nikolai", rarity = "Rare", role = "Marksman", plus = "Long-range accuracy", minus = "Weak up close" },
	{ key = "Blaze", name = "Mikey Santos", rarity = "Epic", role = "Demolition", plus = "Breaks doors faster", minus = "Hurts own crew up close", ability = "Smoke grenade" },
	{ key = "Viper", name = "Tommy Vice", rarity = "Epic", role = "Assassin", plus = "Bonus damage from behind", minus = "Low HP", ability = "Dash strike" },
	{ key = "Professor", name = "The Tutor", rarity = "Epic", role = "Mastermind", plus = "Shortens robbery puzzles", minus = "Can't fight", ability = "Shows the vault code" },
	{ key = "TankTina", name = "Tony Alto", rarity = "Epic", role = "Enforcer", plus = "Takes the hits for you", minus = "Slow, melee only", ability = "Covers you" },
	{ key = "Rocket", name = "Carl J", rarity = "Epic", role = "Street soldier", plus = "Fast and accurate", minus = "Average health", ability = "Smoke grenade" },
	{ key = "Ghost", name = "Chicken Gus", rarity = "Epic", role = "Infiltrator", plus = "Opens the Bank vault faster", minus = "Fragile", ability = "Turns invisible briefly" },
	{ key = "TheBoss", name = "Outlaw Art", rarity = "Legendary", role = "Outlaw", plus = "Buffs the crew's damage", minus = "Expensive to upgrade", ability = "Dead Eye: 4 marked shots that never miss" },
	{ key = "Goldie", name = "Agent 48", rarity = "Legendary", role = "Silent assassin", plus = "Deadly accurate", minus = "Fragile", ability = "Ghost: unseen by police and cameras" },
	{ key = "Titan", name = "Uncle T", rarity = "Legendary", role = "Juggernaut", plus = "Huge HP and damage", minus = "Slowest, can't rob", ability = "Rampage: double damage and knockback" },
	-- the icons (2026-12-07): the Legendaries have their own signature ability (2026-12-07 night, Crew.CrewAbilities),
	-- the Epics reuse a built one (Config.ABILITY_OF)
	{ key = "Jester", name = "The Jester", rarity = "Legendary", role = "Agent of chaos", plus = "High damage", minus = "Low HP", ability = "Laughing gas: police can't shoot" },
	{ key = "Chemist", name = "Walt Blue", rarity = "Legendary", role = "Chemist", plus = "Accurate shooter", minus = "Low HP", ability = "Blue flask: a chemical blast" },
	{ key = "TheDon", name = "Don Vittorio", rarity = "Legendary", role = "Family boss", plus = "Tough", minus = "Slow", ability = "The offer: a gang member fights for you" },
	{ key = "BabaYaga", name = "Johnny Candle", rarity = "Legendary", role = "Hitman", plus = "Huge damage and accuracy", minus = "Low HP", ability = "Dash: takes down up to 3 enemies" },
	{ key = "BigTony", name = "Tony Havana", rarity = "Legendary", role = "Heavy gunner", plus = "High HP and damage, draws fire", minus = "Slow, loud", ability = "Little friend: a grenade volley" },
	{ key = "Mayhem", name = "Holly Quin", rarity = "Epic", role = "Brawler", plus = "Fast melee combo", minus = "Can't use guns", ability = "Stuns on the third hit" },
	{ key = "RazorTom", name = "Tommy Razor", rarity = "Epic", role = "Bookmaker", plus = "More cash from robberies", minus = "Low damage", ability = "Doubles one ATM" },
	{ key = "RedMask", name = "Danny Lake", rarity = "Epic", role = "Heist planner", plus = "Quiet, unseen crouched", minus = "Low HP", ability = "Hidden from cameras" },
	{ key = "Nitro", name = "Family Dom", rarity = "Epic", role = "Bodyguard", plus = "Tough, draws police fire", minus = "Slow on foot", ability = "Covers you" },
	{ key = "Jackdaw", name = "Captain Swallow", rarity = "Epic", role = "Pirate captain", plus = "Fast", minus = "Low damage", ability = "Turns invisible briefly" },
	-- ten more (2026-12-08, developer: "Add 10 more characters, we can have healers too"; pickers: Claude picks them with
	-- real names, 2 Common 3 Rare 3 Epic 2 Legendary, three healers (Config.HEALERS), the two Legendaries a signature with VFX)
	{ key = "Stitches", name = "Mombasa", rarity = "Common", role = "Medic", plus = "Heals the crew near her", minus = "Low damage" },
	{ key = "Grove", name = "Sugar", rarity = "Common", role = "Street boss", plus = "Tough", minus = "Slow" },
	{ key = "Tarot", name = "Aunt Pol", rarity = "Rare", role = "Healer", plus = "Heals the crew", minus = "Low HP", ability = "Revives a downed member fast" },
	{ key = "Cleaner", name = "Grandpa Mike", rarity = "Rare", role = "Cleaner", plus = "Long-range accuracy", minus = "Slow", ability = "Blinds one camera" },
	{ key = "Prowler", name = "Alley Cat", rarity = "Rare", role = "Cat burglar", plus = "Fast, quiet crouched", minus = "Low HP, can't use guns", ability = "Hidden from cameras" },
	{ key = "Thorn", name = "Toxic Fern", rarity = "Epic", role = "Healer", plus = "Heals the crew fast", minus = "Low HP", ability = "Bloom: heals the crew, roots enemies" },
	{ key = "MadDog", name = "Mad Dog Maji", rarity = "Epic", role = "Mad dog", plus = "Fast knife combo", minus = "Can't use guns", ability = "Dash strike" },
	{ key = "Tower", name = "Hans Tower", rarity = "Epic", role = "Heist leader", plus = "Accurate shooter", minus = "Low HP", ability = "Shows the vault code" },
	{ key = "Dragon", name = "Dragon Kaz", rarity = "Legendary", role = "Street dragon", plus = "Huge melee damage, tough", minus = "Can't use guns", ability = "Heat: a dragon aura, takes half damage, throws enemies" },
	{ key = "Phantom", name = "Lupo the 4th", rarity = "Legendary", role = "Gentleman thief", plus = "Fast and accurate", minus = "Low HP", ability = "Calling card: a smoke bomb dazes enemies, steals their cash" },
	-- thirty more (2026-12-23/24; developer: "Add 30 more characters"; pickers: games 8, villains and masks 7, TV and anime 6, film
	-- hitmen 9; "New abilities for Legendaries"): 7 Common 8 Rare 9 Epic 6 Legendary. The six Legendaries have their own new
	-- signature ability (Crew.CrewAbilities); the rest reuse a built one (Config.ABILITY_OF)
	{ key = "Twist", name = "Vince Vegas", rarity = "Common", role = "Hitman", plus = "Good accuracy", minus = "Average health" },
	{ key = "Milkshake", name = "Mia Shake", rarity = "Common", role = "Distraction", plus = "Pulls police aggro", minus = "Low HP", ability = "Decoy noise" },
	{ key = "Cabbie", name = "Cabbie Travis", rarity = "Common", role = "Shooter", plus = "Steady aim", minus = "Low HP" },
	{ key = "Relic", name = "Nate Mallard", rarity = "Common", role = "Bag man", plus = "Carries a bigger bag", minus = "Low damage" },
	{ key = "Dalmatia", name = "Cruel Ella", rarity = "Common", role = "Distraction", plus = "Pulls police aggro", minus = "Can't use guns", ability = "Decoy noise" },
	{ key = "Triangle", name = "Red Light", rarity = "Common", role = "Bodyguard", plus = "Tough", minus = "Slow", ability = "Draws police fire" },
	{ key = "Baker", name = "Alfie the Baker", rarity = "Common", role = "Bruiser", plus = "High HP", minus = "Slow", ability = "Shoves police back" },
	{ key = "Tahiti", name = "Mango Dutch", rarity = "Rare", role = "Gang leader", plus = "Tough", minus = "Slow", ability = "Decoy noise" },
	{ key = "Bullet", name = "Max Hurt", rarity = "Rare", role = "Shooter", plus = "High damage", minus = "Low HP", ability = "Dash strike" },
	{ key = "Umbrella", name = "The Puffin", rarity = "Rare", role = "Club owner", plus = "Tough", minus = "Slow", ability = "Smoke grenade" },
	{ key = "Coin", name = "Harvey Halves", rarity = "Rare", role = "Heavy shooter", plus = "High damage", minus = "Slow, loud" },
	{ key = "Globe", name = "Carmen San Jose", rarity = "Rare", role = "Cat burglar", plus = "Fast", minus = "Low HP", ability = "Turns invisible briefly" },
	{ key = "Whistler", name = "The Whistler", rarity = "Rare", role = "Stick-up man", plus = "High damage", minus = "Low HP", ability = "Decoy noise" },
	{ key = "Magnum", name = "Magnum Jig", rarity = "Rare", role = "Marksman", plus = "Long-range accuracy", minus = "Weak up close" },
	{ key = "Dakota", name = "Dakota Jones", rarity = "Rare", role = "Treasure hunter", plus = "Fast", minus = "Low damage", ability = "Shows the vault code" },
	{ key = "Preacher", name = "Preacher Jules", rarity = "Epic", role = "Enforcer", plus = "High damage", minus = "Slow", ability = "Covers you" },
	{ key = "Sapling", name = "Leo the Pro", rarity = "Epic", role = "Hitman", plus = "Long-range accuracy", minus = "Fragile", ability = "Turns invisible briefly" },
	{ key = "Soap", name = "Soapy Ty", rarity = "Epic", role = "Brawler", plus = "Strong melee combo, fast", minus = "Can't use guns", ability = "Stuns on the third hit" },
	{ key = "Clyde", name = "Jay Clyde", rarity = "Epic", role = "Street soldier", plus = "Tough and accurate", minus = "Average speed", ability = "Smoke grenade" },
	{ key = "Payday", name = "Austin", rarity = "Epic", role = "Medic", plus = "Heals the crew", minus = "Low damage", ability = "Revives a downed member fast" },
	{ key = "Raider", name = "Lady Craft", rarity = "Epic", role = "Treasure hunter", plus = "Fast, quiet crouched", minus = "Low HP", ability = "Hidden from cameras" },
	{ key = "Chrome", name = "Johnny Goldhand", rarity = "Epic", role = "Bruiser", plus = "Tough, high damage", minus = "Slow", ability = "Shoves police back" },
	{ key = "Enigma", name = "The Puzzler", rarity = "Epic", role = "Mastermind", plus = "Shortens robbery puzzles", minus = "Can't fight", ability = "Shows the vault code" },
	{ key = "Bebop", name = "Jazz Spike", rarity = "Epic", role = "Bounty hunter", plus = "Fast and accurate", minus = "Low HP", ability = "Dash strike" },
	{ key = "Katana", name = "The Fiancee", rarity = "Legendary", role = "Blade master", plus = "Huge melee damage, fast", minus = "Can't use guns", ability = "Whirlwind: cuts everyone round her" },
	{ key = "Chosen", name = "Mister Anders", rarity = "Legendary", role = "Bullet bender", plus = "Fast and accurate", minus = "Low HP", ability = "Bullet stop: shots hang in the air, then fly back" },
	{ key = "Fifth", name = "The Fifth", rarity = "Legendary", role = "Masked avenger", plus = "Fast knife combo", minus = "Can't use guns", ability = "Knife storm: blades at up to 5 enemies" },
	{ key = "Host", name = "The Host", rarity = "Legendary", role = "Game master", plus = "Tough and accurate", minus = "Slow", ability = "Red light: every enemy near freezes" },
	{ key = "Venom", name = "Big Pain", rarity = "Legendary", role = "Juggernaut", plus = "Huge HP and melee damage", minus = "Slow, can't use guns", ability = "Body throw: hurls one enemy at the rest" },
	{ key = "Bonnie", name = "Lucy Bonnie", rarity = "Legendary", role = "Stick-up queen", plus = "Fast, carries a bigger bag", minus = "Low HP", ability = "Hands up: enemies ahead stop fighting" },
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

-- The trade each character is good at (the tycoon, 2026-12-23; vault Crew Jobs): half again as good at a post of that
-- trade (ReplicatedStorage.Tycoon.Catalog).
Config.TRADES = {
	Sparky = "Scrap", Rookie = "Scrap", Brick = "Scrap", Dozer = "Scrap", TankTina = "Scrap", Titan = "Scrap",
	Stitches = "Paper", Penny = "Paper", Glitch = "Paper", Tarot = "Paper", Viper = "Paper", Professor = "Paper",
	RazorTom = "Paper", BigTony = "Paper",
	Echo = "Cars", Ace = "Cars", Rocket = "Cars", Nitro = "Cars",
	Slick = "Gold", RedMask = "Gold", Tower = "Gold", Jackdaw = "Gold", Chemist = "Gold", Phantom = "Gold",
	Mumbles = "Bar", Vinnie = "Bar", Knuckles = "Bar", Mayhem = "Bar", Thorn = "Bar",
	Twitch = "Runner", Whisper = "Runner", Prowler = "Runner", Blaze = "Runner", TheBoss = "Runner",
	Patch = "Fixer", Ghost = "Fixer", TheDon = "Fixer",
	LookoutLou = "Guard", Grove = "Guard", Cleaner = "Guard", MadDog = "Guard", Goldie = "Guard", BabaYaga = "Guard",
	Dragon = "Guard", Jester = "Guard",
	-- the thirty (2026-12-24)
	Triangle = "Scrap", Chrome = "Scrap", Venom = "Scrap", Soap = "Scrap",
	Enigma = "Paper", Host = "Paper", Preacher = "Paper", Coin = "Paper",
	Cabbie = "Cars", Clyde = "Cars", Bebop = "Cars", Bullet = "Cars",
	Relic = "Gold", Dakota = "Gold", Raider = "Gold", Globe = "Gold",
	Baker = "Bar", Umbrella = "Bar", Milkshake = "Bar", Twist = "Bar",
	Whistler = "Runner", Bonnie = "Runner", Katana = "Runner", Dalmatia = "Runner",
	Payday = "Fixer", Tahiti = "Fixer", Fifth = "Fixer",
	Sapling = "Guard", Magnum = "Guard", Chosen = "Guard",
} :: { [string]: string }

-- What the next `count` (1 or 10) Standard recruit rolls cost after `paid` of them: $300, a fifth more for each roll ever
-- paid for, ten together a tenth off, to the nearest $10 (2026-12-23: a flat $300 was under a minute of income by minute
-- 20). The weapon crate keeps its own prices.
Config.RECRUIT_GROWTH = 1.2
function Config.recruitPrice(paid: number, count: number): number
	local total = 0
	for i = 0, count - 1 do
		total += Gacha.ROLL_PRICE * Config.RECRUIT_GROWTH ^ (paid + i)
	end
	return math.round(total * (if count == 10 then 0.9 else 1) / 10) * 10
end

-- Where paid random rolls are not allowed a character is hired by name (HIRE_PRICE), and that climbs the same way.
function Config.hirePrice(rarity: string, paid: number): number
	return math.round(Config.HIRE_PRICE[rarity] * Config.RECRUIT_GROWTH ^ paid / 10) * 10
end

-- Empty open slots take the best members in no slot (rarity, then stars, then key), so a new recruit or a newly opened
-- slot fills at once. `slots` holds a key or "" per slot; `busy` members (at work in the tycoon) are not free. True when
-- anything moved.
function Config.autofill(slots: { string }, roster: { [string]: Member }, open: (number) -> boolean, busy: { [string]: boolean }?): boolean
	local placed = if busy then table.clone(busy) else {}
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
-- The menu's icon tiles (2026-12-08 evening, developer: "I'd prefer we have icons (note that down, I plan to add more
-- icons and revamp the existing ones)"; picker "Icon, tiny label"). ONE list: each button's picture (a UI.Icons name)
-- and its one-word label. To add or revamp an icon, upload it into UI.Icons and change the name here; nothing else.
-- Gear shows the member's weapon's own picture (UI.WeaponIconsDiagonal), "Weapons" when it has none.
Config.MENU = {
	Follow = { icon = "CrewFollow", word = "FOLLOW" },
	Guard = { icon = "Admin", word = "GUARD" },
	Hold = { icon = "CrewHold", word = "HOLD" },
	StayOut = { icon = "CrewPassive", word = "PASSIVE" },
	Nearest = { icon = "Aim", word = "NEAREST" },
	Police = { icon = "CrewPolice", word = "POLICE" },
	Gangs = { icon = "Skull", word = "GANGS" },
	Weakest = { icon = "CrewWeakest", word = "WEAKEST" },
	Protect = { icon = "CrewProtect", word = "PROTECT" },
	Rename = { icon = "Spray", word = "" },
	Gear = { icon = "Weapons", word = "GEAR" },
	Own = { icon = "CrewSignature", word = "SIGNATURE" }, -- a Legendary's own weapon, locked (picture: the weapon's, else this)
	Train = { icon = "LevelUp", word = "TRAIN" },
	Training = { icon = "Timer", word = "" }, -- (label: the time left)
	Swap = { icon = "Players", word = "SWAP" },
	Job = { icon = "Engine", word = "WORK" }, -- (2026-12-23: a post of the tycoon)
	Buy = { icon = "Cash", word = "BUY" },
	Recruit = { icon = "Crates", word = "RECRUIT" },
	Fire = { icon = "CrewFire", word = "FIRE" },
} :: { [string]: { icon: string, word: string } }
-- Firing refunds cash by rarity, a quarter more for each star past the first (picker "Cash by rarity").
Config.FIRE_REFUND = { Common = 60, Rare = 150, Epic = 400, Legendary = 1000 } :: { [string]: number }
-- Restricted players (no paid random items) hire a chosen character for cash; a duplicate is a star, as from the crate.
Config.HIRE_PRICE = { Common = 1500, Rare = 4000, Epic = 12000, Legendary = 45000 } :: { [string]: number }
Config.NAME_MAX = 20
-- What a member may carry, from its trade-off ("can't use guns", "melee only", "no melee"): Melee or Guns; nil anything.
-- Melee-only members default to the Crowbar (every player's starting weapon, never sold); the rest to the template's
-- pistol (defaultGear nil). Found in the B4 test, 2026-12-06: the gear picker offered Knuckles guns.
Config.GEAR_RULE = { Brick = "Melee", Knuckles = "Melee", TankTina = "Melee", Glitch = "Guns", Mayhem = "Melee",
	Prowler = "Melee", MadDog = "Melee", Dragon = "Melee", Dalmatia = "Melee", Soap = "Melee", Katana = "Melee",
	Fifth = "Melee", Venom = "Melee" } :: { [string]: string }

-- The Legendaries' own weapons (2026-12-08 evening, developer: "legendary characters have their own weapons, no need to
-- reuse a weapon from your loadout"; picker "Game guns, locked"): a fitting weapon the game already has, fixed to the
-- character: no gear picker, nothing to own. Kiryu's Fists are crew only (ServerStorage.CrewWeapons).
Config.OWN_WEAPON = {
	TheBoss = "Magnum Revolver", -- Arthur Morgan's Cattleman
	Goldie = "Silenced Pistol", -- Agent 47's Silverballer
	Titan = "Sawed-Off 870", -- Trevor
	Jester = "Glock 17", -- the Joker's bank-job Glock
	Chemist = "M249", -- Heisenberg's machine gun in the trunk
	TheDon = "Snub Revolver", -- the Corleone .38
	BabaYaga = "Competition Pistol", -- John Wick's race-gun Glock
	BigTony = "M16A1", -- "say hello to my little friend"
	Dragon = "Fists", -- Kiryu Kazuma
	Phantom = "Compact Pistol", -- Lupin's Walther
	Katana = "Machete",
	Chosen = "MP5",
	Fifth = "Knife",
	Host = "S&W 29",
	Venom = "Fists",
	Bonnie = "SIG M17",
} :: { [string]: string }

function Config.defaultGear(key: string): string?
	return Config.OWN_WEAPON[key] or if Config.GEAR_RULE[key] == "Melee" then "Crowbar" else nil
end

-- One member per weapon (2026-12-08 evening, developer: "a weapon can only be used by a single crew, not all crew at
-- once"): hands `weapon` to roster member `key`, taking it off any other member, who goes back to the default; returns
-- that other member's key, or nil.
function Config.giveGear(roster: { [string]: Member }, key: string, weapon: string): string?
	local from = nil
	for otherKey, other in roster do
		if otherKey ~= key and other.gear == weapon then
			other.gear = nil
			from = otherKey
		end
	end
	roster[key].gear = weapon
	return from
end

-- The same rule over a saved roster from before it: each weapon stays with its first carrier in slot order, then any.
function Config.oneEach(roster: { [string]: Member }, slots: { string })
	local carried, seen = {}, {}
	local function keep(key: string)
		local member = roster[key]
		if member and member.gear and not seen[key] then
			seen[key] = true
			if carried[member.gear] then
				member.gear = nil
			else
				carried[member.gear] = true
			end
		end
	end
	for _, key in slots do
		keep(key)
	end
	for key in roster do
		keep(key)
	end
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

-- Each member's look: ServerScriptService.Crew.Looks (generated, 2026-12-24), worn by Crew.CrewService `dress`.

-- Traits: each strength and trade-off that is a number, as multipliers (1 when absent) on top of level and stars;
-- noFight: never starts or answers a fight ("Can't fight"); taunt: police in TAUNT_RANGE shoot it before its owner.
-- rate: swings a second, on a melee weapon (2026-12-09, Kiryu: "since he is a melee, make him faster").
-- bag: its bag's share times this (Fredo the Bag man, 2026-12-18).
export type Trait = { hp: number?, damage: number?, speed: number?, accuracy: number?, rate: number?, noFight: boolean?,
	taunt: boolean?, noRob: boolean?, robSpeed: number?, bag: number? }
Config.TRAITS = {
	Brick = { hp = 1.5, speed = 0.85 },
	Twitch = { hp = 0.7, speed = 1.3 },
	Penny = { noFight = true, robSpeed = 2 }, -- (robs twice as fast, 2026-12-09 evening: Crew.CrewRobbery)
	LookoutLou = { damage = 0.7 },
	Sparky = { accuracy = 1.4, damage = 0.85 }, -- (slow to reload: less damage over a fight)
	Mumbles = { hp = 0.8, damage = 0.8, bag = 1.6 }, -- Fredo, the Bag man (40 % of the base bag; a Common's is 25 %)
	Dozer = { hp = 2, speed = 0.75, taunt = true, noRob = true },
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
	Rocket = { speed = 1.15, accuracy = 1.3 }, -- CJ, the Street soldier (was a driver's hp 0.8, damage 0.8)
	Ghost = { hp = 0.65 },
	TheBoss = { hp = 1.2 },
	Goldie = { hp = 0.75, damage = 1.3, accuracy = 1.4 }, -- Agent 47 (2026-12-07 night)
	Titan = { hp = 2.5, damage = 1.5, speed = 0.7, noRob = true },
	Jester = { hp = 0.8, damage = 1.35 },
	Chemist = { hp = 0.85, accuracy = 1.4 },
	TheDon = { hp = 1.2, speed = 0.85 },
	BabaYaga = { hp = 0.85, damage = 1.4, accuracy = 1.4 },
	BigTony = { hp = 1.7, damage = 1.3, speed = 0.85, taunt = true },
	Mayhem = { hp = 0.9, damage = 1.15, speed = 1.15 },
	RazorTom = { damage = 0.8 },
	RedMask = { hp = 0.8 },
	Nitro = { hp = 1.6, speed = 0.9, taunt = true }, -- Dom, the Bodyguard: police near you shoot him first
	Jackdaw = { damage = 0.8, speed = 1.15 },
	Stitches = { damage = 0.75 },
	Grove = { hp = 1.3, speed = 0.9 },
	Tarot = { hp = 0.8 },
	Cleaner = { accuracy = 1.5, speed = 0.85 },
	Prowler = { hp = 0.75, speed = 1.25 },
	Thorn = { hp = 0.75 },
	MadDog = { hp = 0.85, damage = 1.2, speed = 1.15 },
	Tower = { hp = 0.85, accuracy = 1.3 },
	Dragon = { hp = 1.5, damage = 1.5, speed = 1.3, rate = 1.6 }, -- (faster on foot and with his fists, 2026-12-09)
	Phantom = { hp = 0.85, accuracy = 1.4, speed = 1.15 },
	-- the thirty (2026-12-24)
	Twist = { accuracy = 1.3 },
	Milkshake = { hp = 0.8, taunt = true },
	Cabbie = { hp = 0.85, accuracy = 1.35 },
	Relic = { damage = 0.8, bag = 1.4 },
	Dalmatia = { taunt = true },
	Triangle = { hp = 1.6, speed = 0.85, taunt = true },
	Baker = { hp = 1.4, speed = 0.85 },
	Tahiti = { hp = 1.3, speed = 0.9 },
	Bullet = { hp = 0.8, damage = 1.25 },
	Umbrella = { hp = 1.3, speed = 0.85 },
	Coin = { damage = 1.3, speed = 0.85 },
	Globe = { hp = 0.75, speed = 1.25 },
	Whistler = { hp = 0.85, damage = 1.25 },
	Magnum = { accuracy = 1.6 },
	Dakota = { damage = 0.8, speed = 1.15 },
	Preacher = { damage = 1.3, speed = 0.9 },
	Sapling = { hp = 0.7, accuracy = 1.5 },
	Soap = { damage = 1.25, speed = 1.1 },
	Clyde = { hp = 1.2, accuracy = 1.25 },
	Payday = { damage = 0.75 },
	Raider = { hp = 0.8, speed = 1.2 },
	Chrome = { hp = 1.3, damage = 1.2, speed = 0.85 },
	Enigma = { noFight = true },
	Bebop = { hp = 0.8, accuracy = 1.25, speed = 1.15 },
	Katana = { damage = 1.5, speed = 1.25, rate = 1.4 },
	Chosen = { hp = 0.85, accuracy = 1.4, speed = 1.2 },
	Fifth = { damage = 1.4, speed = 1.2, rate = 1.5 },
	Host = { hp = 1.3, accuracy = 1.35, speed = 0.85 },
	Venom = { hp = 2.3, damage = 1.5, speed = 0.8, rate = 1.2 },
	Bonnie = { hp = 0.85, accuracy = 1.3, speed = 1.2, bag = 1.2 },
} :: { [string]: Trait }

function Config.trait(key: string): Trait
	return Config.TRAITS[key] or {}
end

-- Robbing with you (2026-12-09 evening, developer: "When you rob places, I wnat the crew to spread out and help you rob,
-- tehy can also carry duffel bag sizes for you too actually. (for crew that can rob)"; pickers "Rob + own duffel",
-- "By rarity"): every member but the noRob ones (Marv, Trevor: "can't rob") robs into its own bag, BAG_SHARE of its
-- owner's bag cap by rarity (Crew.CrewRobbery).
-- The limit (2026-12-17 night, developer: "set a limit to duffelbag size for crew, however you can upgrade their duffelsize
-- by gaempass"; picker "By rarity, x2 pass"): a share of the robbery's BASE bag (the owner's own Duffel X2 / X4 no
-- longer stretch it), doubled by the CREW DUFFELS X2 pass (BAG_PASS, Monetization.Constants).
Config.BAG_SHARE = { Common = 0.25, Rare = 0.35, Epic = 0.5, Legendary = 0.75 } :: { [string]: number }
Config.BAG_PASS = "CrewDuffelX2"
Config.BAG_PASS_MULT = 2

-- The crew bag pass's multiplier for `player` (its ownership attribute, published by Monetization's PassOwnership).
function Config.bagMult(player: Instance?): number
	local owned = player and player:GetAttribute("GamepassOwned_" .. Config.BAG_PASS) == true
	return if owned then Config.BAG_PASS_MULT else 1
end

function Config.canRob(key: string): boolean
	return Config.trait(key).noRob ~= true
end

function Config.bagShare(key: string): number
	local character = Config.byKey[key]
	local share = Config.BAG_SHARE[character and character.rarity or "Common"] or Config.BAG_SHARE.Common
	return share * (Config.trait(key).bag or 1)
end

-- Abilities that need no new clip (developer picker 2026-12-06 night: "No new clips tonight"). The rest wait for clips
-- or for "rob with me"; the menu marks them SOON.
-- The healers (B6 Patch; 2026-12-08 Nairobi, Polly Gray and Poison Ivy): each heals `heal` of max health every `every` s
-- to each member within `range` of it (itself too); with `revive`, a member downed while it is up is back in that many s
-- instead of BACK_AFTER, once each life of the healer (the fastest one up wins). Keyed by Config.ability.
export type Healer = { heal: number, every: number, range: number, revive: number? }
Config.HEALERS = {
	Patch = { heal = 0.02, every = 2, range = 30, revive = 15 }, -- Saul Goodman
	Stitches = { heal = 0.015, every = 2, range = 25 }, -- Nairobi (Common)
	Tarot = { heal = 0.02, every = 2, range = 35, revive = 8 }, -- Polly Gray (Rare): the fast revive
	Thorn = { heal = 0.03, every = 2, range = 35 }, -- Poison Ivy (Epic), and her Bloom (Crew.CrewAbilities)
	Payday = { heal = 0.025, every = 2, range = 35, revive = 10 }, -- (Epic, 2026-12-24)
} :: { [string]: Healer }
Config.BOSS_DAMAGE = 1.15 -- every other member's damage while The Boss is out (an open city slot, not training)
Config.LOU_RANGE = 120 -- studs from the owner; only while the owner is wanted
Config.LOU_COOLDOWN = 20
Config.GOLDIE_BONUS = 0.2 -- of each robbery the owner banks while Thomas Shelby is out (Goldie's in B6)
Config.TAUNT_RANGE = 60

-- ===== Crew against crew (B7, 2026-12-07; Crew.TurfService, Crew.ChallengeService, Crew.Rivals) =====
-- The gangs' turfs: the GangTurf boxes round each gang's pad (Workspace.PatrolKeepOut, set in Edit, also what keeps police
-- patrols out and what a gang stays inside, EnemySpawner leashBox). Since 2026-12-08 evening (developer: "the gradient
-- needs to stick within one box of area ... cannot cross the road, be in 2 different grounds") each is one city block:
-- one ground (a park's terrain or one BaseBrick), no road, 6 studs in from its edge, the pad moved inside (picker "Gangs
-- move in"). They were 400 x 400 squares across roads and plots. `region` names the box, `name` is what the HUD and the
-- map say.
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
Config.CHALLENGE_PAID_AGAIN = 600 -- s before the same two players' fights pay cash and XP again
Config.GOLDIE_ATM_EVERY = 300 -- s: Thomas Shelby doubles one street ATM, then waits
-- every ability line is built (the clip ones in Crew.CrewAbilities, 2026-12-06); a new character's goes SOON until it is
Config.ABILITY_LIVE = {
	Patch = true, TheBoss = true, Dozer = true, Brick = true, Glitch = true, Knuckles = true, Echo = true, Whisper = true,
	Blaze = true, Viper = true, Professor = true, TankTina = true, Rocket = true, Ghost = true, Goldie = true, Titan = true,
	Jester = true, Chemist = true, TheDon = true, BabaYaga = true, BigTony = true, Mayhem = true, RazorTom = true,
	RedMask = true, Nitro = true, Jackdaw = true,
	Tarot = true, Cleaner = true, Prowler = true, Thorn = true, MadDog = true, Tower = true, Dragon = true, Phantom = true,
	Milkshake = true, Dalmatia = true, Triangle = true, Baker = true, Tahiti = true, Bullet = true, Umbrella = true, Globe = true,
	Whistler = true, Dakota = true, Preacher = true, Sapling = true, Soap = true, Clyde = true, Payday = true, Raider = true,
	Chrome = true, Enigma = true, Bebop = true, Katana = true, Chosen = true, Fifth = true, Host = true, Venom = true, Bonnie = true,
} :: { [string]: boolean }

-- The Epic icons (2026-12-07, developer picker "reused abilities") run the ability of the character named here; every
-- ability check goes through Config.ability, so a key not listed is its own ability. The Legendaries are their own
-- since 2026-12-07 night, and Thomas Shelby runs his own money (Agent 47 took Goldie's slot).
Config.ABILITY_OF = {
	Mayhem = "Knuckles", RedMask = "Whisper", Jackdaw = "Ghost",
	-- (2026-12-18, the drivers gone: CJ throws Michael's smoke, Dom covers you as Tony Soprano does; the car shake-off went)
	Rocket = "Blaze", Nitro = "TankTina",
	-- the ten more (2026-12-08): Mike Ehrmantraut runs Gus's cameras, Catwoman the stealth, Majima the dash, Hans Gruber
	-- the vault code; Polly Gray's revive is a healer's (Config.HEALERS)
	Cleaner = "Glitch", Prowler = "Whisper", MadDog = "Viper", Tower = "Professor",
	-- the thirty (2026-12-24; Payday's revive is a healer's)
	Milkshake = "Echo", Dalmatia = "Echo", Tahiti = "Echo", Whistler = "Echo", Triangle = "Dozer", Baker = "Brick", Chrome = "Brick",
	Bullet = "Viper", Bebop = "Viper", Umbrella = "Blaze", Clyde = "Blaze", Globe = "Ghost", Sapling = "Ghost", Raider = "Whisper",
	Dakota = "Professor", Enigma = "Professor", Preacher = "TankTina", Soap = "Knuckles",
} :: { [string]: string }

function Config.ability(key: string): string
	return Config.ABILITY_OF[key] or key
end

-- Each member's moves (2026-12-08 r2, developer: "I'm not a big fan of the roblox animations, I want you to use the UGC
-- animations from the marketplace (roblox animations made by other people). Redo for all of them"; was Roblox's own
-- packs): { idle, walk, run } of one marketplace animation pack (R15 avatar animations by other creators: they play in
-- any experience) matched to the character, each checked on a line-up (upright, no broken limbs, nothing odd mid-stride).
-- A calm member standing still puts its weapon away and plays the idle (CrewService `relax`); EnemyAI walks and runs it
-- (AnimIdle, AnimWalk, AnimRun); the crate reveal, the crew menu line-up and the admin CREW viewer play the idle.
Config.MOTION = {
	-- Legendary
	TheBoss = { "135350743675170", "118774728064795", "88744490814780" }, -- Arthur Morgan - Cowboy Red Dead (AvatarVerse)
	Goldie = { "90920017167930", "122439328945106", "90462353358125" }, -- Secret Agent (Benere & Chenere's): Agent 47
	Titan = { "77243864551732", "119315057557580", "79394767934344" }, -- Crazy Killer (LOVE X TOPCAT): Trevor
	Jester = { "75639551099369", "128691897527140", "116021124229893" }, -- Joker DC (Jokun Emotes)
	Chemist = { "107524579959838", "127525381485968", "84082112809876" }, -- Villain Evil Devious Cunning: Heisenberg
	TheDon = { "74711895572854", "82834582307760", "88478327704464" }, -- Mafia Boss (Benere & Chenere's)
	BabaYaga = { "97894268017424", "76468148928010", "105100313999444" }, -- Mafia Hitman (Es and Et): John Wick
	BigTony = { "104745626041281", "82925984345517", "114802157196942" }, -- Gangster Animation Pack (Plushstop)
	-- Epic
	Blaze = { "128667162266929", "71715888050370", "125200286119976" }, -- Realistic Male 01 (MocapAnimations): Michael
	Viper = { "102847564144484", "82834582307760", "88478327704464" }, -- Mafia Gangster (Benere & Chenere's): Tommy
	Professor = { "91461695821822", "135604442889795", "81389320147567" }, -- Detective / Mafia (C4rpye's UGC)
	TankTina = { "102026176557207", "116909334178167", "102620444279785" }, -- Nonchalant Mafia Boss: Tony Soprano
	Rocket = { "90376430340765", "130339504106062", "111196712785020" }, -- Hood Animation Pack (Later Animation): CJ
	Ghost = { "80408629148441", "86487583715692", "89868705266478" }, -- formal elegant, hand behind (Ring & Stories): Gus
	Mayhem = { "94525761896434", "77317231197405", "81487113409309" }, -- Crazy Psycho Yandere (ODDSHACK): Harley Quinn
	RazorTom = { "78967508633582", "72412349646817", "128443291096024" }, -- Mafia Gentlemen (Benere & Chenere's): Shelby
	RedMask = { "111496495306456", "84164218578671", "111673355561095" }, -- Chill Casual Boy (55Epaa): Danny Ocean
	Nitro = { "124837298681300", "92292256587514", "114032421862095" }, -- Macho Man Animation Pack: Dom Toretto
	Jackdaw = { "80847627145566", "108720728534680", "88375964158407" }, -- Pirate Captain (Juno's): Jack Sparrow
	-- Rare
	Glitch = { "106185312673337", "89374309350091", "117411622009281" }, -- Chill Boy (Wonky Wardrobe): Jesse Pinkman
	Knuckles = { "117573788129745", "124531990122756", "87858017151514" }, -- Boxer Animation Pack (VM): Arthur Shelby
	Echo = { "78760690438707", "72313576555840", "135223651000017" }, -- Gangsta Swag Style (Motion Forge): Franklin
	Patch = { "134538921082307", "138750446163608", "81311490572258" }, -- Realistic Male 02 (MocapAnimations): Saul
	Slick = { "81029911389535", "85073483676508", "100401979101148" }, -- Agent 007 (Benere & Chenere's): Berlin
	Vinnie = { "117430030412336", "137897643923849", "87270574037545" }, -- Heavy Animation Pack (animatica): Big Smoke
	Whisper = { "95516227298535", "89162942305639", "122425131640709" }, -- Female Confident (MocapAnimations): Tokyo
	Ace = { "140611664923403", "90702338729644", "70762569300887" }, -- Soldier / Commander (C4rpye's): Niko Bellic
	-- Common
	Rookie = { "136231994650386", "120118501523444", "114132373610338" }, -- Swag Gangster (Anop): Lamar
	Brick = { "108743936839152", "84164218578671", "111673355561095" }, -- Street Fighter (55Epaa): Denver
	Twitch = { "84723446194963", "82287937825556", "74820813879924" }, -- Nervous (Juno's): Badger
	Penny = { "122097385843263", "113760072158746", "76917928086896" }, -- Spy Sneak (Kursed): Harry
	LookoutLou = { "99224923005620", "75575021263805", "123627005007510" }, -- Sleepy / Tired (C4rpye's): Skinny Pete
	-- Ryder (2026-12-11, developer: "Rework Ryder's idle animation"; pickers "New idle / walk / run for Ryder"): his own,
	-- Blender/_skill/CrimeLife/Civilians/ryder_clips.py (a beat-bounce idle, a bouncy strut, a leaned-in run; the feet
	-- travel at EnemyAI's 14.5 studs/s walk and the run's 19 x 1.3). Was the Hood Animation Pack (KYROMOVE):
	-- 92257718838462, 81479153432625, 127895163284884
	Sparky = { "135706227507070", "77393569313926", "133248838870714" },
	Mumbles = { "102108639085000", "113074961771435", "131373539770808" }, -- Realistic Male, Natural (Juno's): Fredo
	Dozer = { "96122614858245", "130885353839223", "115009773148655" }, -- Street Tough: Marv
	-- the ten more (2026-12-08), each benched upright with a real stride
	Dragon = { "72637588576645", "89912912778949", "74590235332332" }, -- Yakuza Leader (Es and Et): Kiryu
	Phantom = { "136988611787021", "128759975021208", "125474672797140" }, -- Thief Animation Pack (e.l.f. UP!): Lupin
	Thorn = { "129017683478996", "125071243271733", "107634592477222" }, -- Sassy Runway Strut (fabulista): Poison Ivy
	MadDog = { "72775618985646", "89872336775762", "114737181709285" }, -- Yakuza Animation Pack (animatica): Majima
	Tower = { "111650413923388", "101407656956287", "109724910939042" }, -- Professional Businessman (Juno's): Hans Gruber
	Tarot = { "126913815924154", "91334047685562", "82220227549066" }, -- Female Survivor (denys' emotes): Polly Gray
	Cleaner = { "91488699877958", "88733671900903", "129689885491504" }, -- Realistic Animation Pack (R15 Animation Packs): Mike
	Prowler = { "89228687472015", "85780500890659", "136698362963886" }, -- Sneaky Thief (Kursed): Catwoman
	Stitches = { "117625266069216", "103586565419968", "96036455205684" }, -- GTA V Female (Legendary Emotes): Nairobi
	-- Sweet (2026-12-08 night, developer: "sweet's animation is weird, find something else for him"; the Realistic Male
	-- walk floated him on his toes, both feet 0.5 to 1.3 studs up, and bobbed him): grounded and upright in all three.
	Grove = { "120200682930806", "84103049940688", "88888639001909" }, -- Gangster Animation Pack (NGC 1976): Sweet
	Twist = { "98978442232175", "140576130879528", "104558559081067" }, -- own set (Blender)
	Preacher = { "117405661442756", "122279314590095", "116854539533149" }, -- own set (Blender)
	Milkshake = { "138765455804499", "112381836204518", "136538319787857" }, -- own set (Blender)
	Katana = { "133589076722549", "136570895214006", "104391819923629" }, -- own set (Blender)
	Sapling = { "114283604627426", "102606529321559", "132375256740366" }, -- own set (Blender)
	Soap = { "90355955595702", "85089673042280", "80027256056007" }, -- own set (Blender)
	Cabbie = { "132803857394056", "100357308698698", "93310599184696" }, -- own set (Blender)
	Chosen = { "114661089668570", "118634374193352", "82251307104997" }, -- own set (Blender)
	Dakota = { "113341055252757", "125415668427295", "113525724515676" }, -- own set (Blender)
	Bonnie = { "137401846785191", "84838323403740", "90003651957685" }, -- own set (Blender)
	Clyde = { "121118501990515", "95471530049345", "124041973023946" }, -- own set (Blender)
	Payday = { "96134279055757", "134373562581712", "97437912023103" }, -- own set (Blender)
	Bullet = { "75308856767352", "74616552710425", "71024050603675" }, -- own set (Blender)
	Tahiti = { "121847120051375", "109878650463218", "128496870027129" }, -- own set (Blender)
	Relic = { "131210148037560", "113963832981652", "94683347267156" }, -- own set (Blender)
	Raider = { "118911586290261", "82374453187108", "128857430475090" }, -- own set (Blender)
	Chrome = { "97975099634561", "117615740327033", "128678912219994" }, -- own set (Blender)
	Enigma = { "78093502907223", "83923671788780", "84824741607936" }, -- own set (Blender)
	Umbrella = { "100089942561857", "131052042552818", "96468844563993" }, -- own set (Blender)
	Coin = { "110785900016610", "111808003173876", "122640018992255" }, -- own set (Blender)
	Venom = { "83981173990257", "105030578085902", "115307030813063" }, -- own set (Blender)
	Fifth = { "121260044551970", "110544724077308", "87083374612220" }, -- own set (Blender)
	Dalmatia = { "90751350260717", "81817379817414", "74537053797651" }, -- own set (Blender)
	Globe = { "76928751276333", "84459352849164", "91476216251644" }, -- own set (Blender)
	Host = { "122246537027568", "132052788540123", "116344379438368" }, -- own set (Blender)
	Triangle = { "113233501470586", "115872302857972", "123602219409690" }, -- own set (Blender)
	Whistler = { "123812918388035", "131765754274466", "92092773542693" }, -- own set (Blender)
	Baker = { "127850356980360", "140468010125830", "71852124591936" }, -- own set (Blender)
	Bebop = { "140727027391550", "87307853217081", "78172431305869" }, -- own set (Blender)
	Magnum = { "127381698441777", "89532182530631", "87657356688512" }, -- own set (Blender)
} :: { [string]: { string } }

-- Every member's jump (the take-off) and fall (the air loop) (2026-12-11, developer: "I didn't see Ryder's running and
-- jumping animation"; picker "Jump + fall for all crew"): EnemyAI's AnimJump and AnimFall. OBT's player jump and fall
-- (Blender/_enemies/ids.json Player_Jump, Player_Fall: the same group's uploads; full body, Movement priority, so the
-- weapon holds stay on top). "" would leave the pose it was in.
Config.JUMP = { jump = "91554855671102", fall = "72913075022443" }

-- Each member's calm walk (2026-12-19, developer: "Add aniamtion for each crew member for a passive mode where tehy
-- don't use guns"; pickers "Own calm walk for every member", "Mirror you + any threat"): its weapon away, in its
-- own manner (Blender/_skill/CrimeLife/Civilians/crew_walk_clips.py: a personality style each, the feet at EnemyAI's
-- 14.5 studs/s walk). EnemyAI's AnimWalkCalm, walked while CrewService holds the member passive.
Config.CALM_WALK = {
	TheBoss = "75272407594114", Goldie = "94426729249497", Titan = "88967664579007", Jester = "75152754862343",
	Chemist = "102455145379207", TheDon = "110054963957034", BabaYaga = "103246624801198", BigTony = "109142023806886",
	Blaze = "139398259553449", Viper = "110594937121497", Professor = "75944687818565", TankTina = "116735184393006",
	Rocket = "71117210955383", Ghost = "140685316643553", Mayhem = "91861762571554", RazorTom = "90024729188935",
	RedMask = "95013257556030", Nitro = "80490242470702", Jackdaw = "99410241065624", Glitch = "77752190064774",
	Knuckles = "123566562741127", Echo = "107869593877159", Patch = "82253574697227", Slick = "126985788158875",
	Vinnie = "72903235576614", Whisper = "99060121636267", Ace = "99939521535529", Rookie = "121828896859013",
	Brick = "110815336687968", Twitch = "131019723896995", Penny = "87367081199414", LookoutLou = "98988353891783",
	Sparky = "87382283553127", Mumbles = "95427820840483", Dozer = "133917924046029", Dragon = "93869299489767",
	Phantom = "118087108249991", Thorn = "110942755405610", MadDog = "78706249431895", Tower = "118971285806202",
	Tarot = "110281584511740", Cleaner = "102578437292591", Prowler = "122459542675061", Stitches = "139508810492777",
	Grove = "131231200996077",
	Twist = "111301264670481",
	Preacher = "77977167985587",
	Milkshake = "108664525969214",
	Katana = "140684032586215",
	Sapling = "106772591467922",
	Soap = "108923233270784",
	Cabbie = "114509612637525",
	Chosen = "76942762713041",
	Dakota = "124757607714119",
	Bonnie = "99974862174969",
	Clyde = "92125038143780",
	Payday = "127309298523357",
	Bullet = "136512922062325",
	Tahiti = "81857316733703",
	Relic = "101387010203292",
	Raider = "125168751671176",
	Chrome = "102352234960166",
	Enigma = "80321889212040",
	Umbrella = "133341562235378",
	Coin = "81336828148185",
	Venom = "137231471896462",
	Fifth = "74716384814142",
	Dalmatia = "85656300154889",
	Globe = "94994731552211",
	Host = "99194768079140",
	Triangle = "109951909195403",
	Whistler = "111907770331415",
	Baker = "109654467599557",
	Bebop = "122593338216378",
	Magnum = "115081093085780",
} :: { [string]: string }

-- "rbxassetid://<id>" of member `key`'s idle, or nil (then the shared idle plays).
function Config.idleAnimation(key: string): string?
	local motion = Config.MOTION[key]
	return if motion then "rbxassetid://" .. motion[1] else nil
end

-- Member `key`'s idle, walk and run ids (EnemyAI's AnimIdle, AnimWalk, AnimRun), or nil (the shared ones).
function Config.motion(key: string): (string?, string?, string?)
	local motion = Config.MOTION[key]
	if not motion then
		return nil, nil, nil
	end
	return motion[1], motion[2], motion[3]
end

-- The prop idles (2026-12-08, developer picker "Crew idles (counting cash, coin flip, phone, cards, a flask for
-- Heisenberg)"): the member holds `prop` (ReplicatedStorage.HeldProps, built from parts) on `part`, `grip` from the hand to the prop's
-- pivot, and plays `clip` (an arm layer, looped; Route C, Blender crew_idle_clips.py) over its idle. `joint`: the prop
-- hangs on a Motor6D named after it that the clip keys (the coin's flight). The phones (2026-12-08, developer: "For those
-- animation using phone, redo it. the legs are so weird and the hands orientation isn't correct"; picker "a UGC phone
-- pack") play full-body UGC idles (only while relaxed, standing): The Professor texts in both hands ("Phone Texting",
-- dvdko Animations, = Combat.Clips DeviceBrowse), Saul is on a call ("On the Phone", PointAnimations), the phone at the
-- cheek below the fist.
-- (grips redone 2026-12-08: each built in the body's frame at the clip's hold frame, read back in hand space, checked on
-- camera: the cash and the cards flat between the hands, the coin flat on the fist, the flask held at the neck)
Config.PROP_IDLE = {
	BigTony = { prop = "Cash", part = "LeftHand", clip = "124016184747627",
		grip = CFrame.new(0, -0.45, 0) * CFrame.fromEulerAnglesXYZ(1.9842, -0.055, 3.0168) },
	RazorTom = { prop = "Coin", part = "RightHand", clip = "84730596679991", joint = true,
		grip = CFrame.new(0.064, -0.273, -0.271) * CFrame.fromEulerAnglesXYZ(1.8454, -0.6438, -1.2815) },
	Coin = { prop = "Coin", part = "RightHand", clip = "84730596679991", joint = true, -- (the same flip, 2026-12-24)
		grip = CFrame.new(0.064, -0.273, -0.271) * CFrame.fromEulerAnglesXYZ(1.8454, -0.6438, -1.2815) },
	RedMask = { prop = "Cards", part = "LeftHand", clip = "91526035001411",
		grip = CFrame.new(0, -0.36, 0) * CFrame.fromEulerAnglesXYZ(1.9717, -0.0699, 2.9784) },
	Chemist = { prop = "Flask", part = "RightHand", clip = "100335728267416",
		grip = CFrame.new(0, -0.25, 0) * CFrame.fromEulerAnglesXYZ(1.0368, 0.4762, -2.1495) },
	Professor = { prop = "Phone", part = "RightHand", clip = "135965585030273",
		grip = CFrame.new(-0.161, -0.305, -0.043) * CFrame.fromEulerAnglesXYZ(-0.3728, 0.6248, -1.5516) },
	Patch = { prop = "Phone", part = "RightHand", clip = "93519552651482",
		grip = CFrame.new(-0.455, -0.106, 0.251) * CFrame.fromEulerAnglesXYZ(-1.5707, 0, -0.8135) },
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

-- ===== Kinds (2026-12-10, crew AI pass; developer: "labels of what kind of crew they are (fighter, healer, ect.)") =====
-- Each character's kind from its role (a healer by its heal: Config.HEALERS), on its plate and the HUD strip, and what
-- Crew.CrewTactics leans on: HACKER and THIEF help with heist puzzles, TANK and the strong FIGHTERs carry your load.
Config.CLASSES = {
	FIGHTER = { "Bruiser", "Shooter", "Brawler", "Heavy shooter", "Marksman", "Demolition", "Assassin", "Enforcer", "Outlaw",
		"Silent assassin", "Agent of chaos", "Hitman", "Heavy gunner", "Mad dog", "Street dragon", "Cleaner", "All-rounder",
		"Street soldier", "Bounty hunter", "Blade master", "Bullet bender", "Masked avenger" },
	TANK = { "Tank", "Juggernaut", "Bodyguard" },
	HEALER = { "Medic", "Healer" },
	HACKER = { "Hacker", "Mastermind", "Chemist" },
	THIEF = { "Register thief", "Safecracker", "Stealth", "Infiltrator", "Cat burglar", "Gentleman thief", "Heist planner",
		"Heist leader", "Runner", "Bag man", "Treasure hunter", "Stick-up man", "Stick-up queen" },
	SUPPORT = { "Lookout", "Distraction", "Fixer", "Family boss", "Bookmaker", "Pirate captain", "Street boss",
		"Gang leader", "Club owner", "Game master" },
}
Config.CLASS_COLORS = {
	FIGHTER = Color3.fromRGB(235, 90, 70), TANK = Color3.fromRGB(150, 160, 175), HEALER = Color3.fromRGB(120, 230, 120),
	HACKER = Color3.fromRGB(80, 200, 255), THIEF = Color3.fromRGB(255, 190, 46),
	SUPPORT = Color3.fromRGB(190, 140, 255),
}
Config.STRONG = { Tank = true, Juggernaut = true, Bruiser = true, ["Heavy shooter"] = true, ["Heavy gunner"] = true, Enforcer = true,
	Bodyguard = true }
local classOfRole: { [string]: string } = {}
for class, roles in Config.CLASSES do
	for _, role in roles do
		classOfRole[role] = class
	end
end
function Config.classOf(key: string): string
	if Config.HEALERS[Config.ability(key)] then
		return "HEALER"
	end
	local c = Config.byKey[key]
	return c and classOfRole[c.role] or "SUPPORT"
end
function Config.isStrong(key: string): boolean
	local c = Config.byKey[key]
	return c ~= nil and Config.STRONG[c.role] == true
end

return Config

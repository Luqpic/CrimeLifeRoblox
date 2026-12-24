--!strict
-- Weapon gacha (developer, 2026-11-20 evening): weapons come from crates instead of the buy button. Every number here.
-- Standard crates cost cash; Premium crates open with keys bought with Robux. Odds are shown on the crate page
-- before any roll (paid random items). A weapon's rarity is its Rarity attribute on the Tool in
-- ServerStorage.Weapons (set in Edit); without one it falls back to its price tag.
local Config = {}

-- What the next `count` (1 or 10) Standard rolls cost after `paid` of them: $300, a fifth more for each roll ever paid for,
-- ten together a tenth off (and at least one Rare or better), to the nearest $10. The recruit crate's since 2026-12-23
-- (Crew.Config.recruitPrice), the weapon crate's too since 2026-12-24 (developer: gun prices follow the tycoon's runs,
-- picker "Crate climbs too"): at a flat $300 a sure Legendary was half a minute of income late in run 1.
Config.ROLL_PRICE = 300
Config.ROLL_GROWTH = 1.2
function Config.rollPrice(paid: number, count: number): number
	local total = 0
	for i = 0, count - 1 do
		total += Config.ROLL_PRICE * Config.ROLL_GROWTH ^ (paid + i)
	end
	return math.round(total * (if count == 10 then 0.9 else 1) / 10) * 10
end

Config.ORDER = { "Common", "Rare", "Epic", "Legendary" }

Config.ODDS = {
	Standard = { Common = 0.60, Rare = 0.28, Epic = 0.10, Legendary = 0.02 },
	Premium = { Common = 0, Rare = 0.72, Epic = 0.22, Legendary = 0.06 },
}

-- Pity, shared by both crates: an Epic or better by roll PITY_EPIC since the last one, a Legendary by roll
-- PITY_LEGENDARY since the last one, at the latest.
Config.PITY_EPIC = 30
Config.PITY_LEGENDARY = 100

-- Cash for a weapon the player already owns.
Config.DUPLICATE_CASH = { Common = 60, Rare = 150, Epic = 400, Legendary = 1000 }

Config.COLORS = {
	Common = Color3.fromRGB(170, 176, 188),
	Rare = Color3.fromRGB(70, 150, 255),
	Epic = Color3.fromRGB(176, 92, 255),
	Legendary = Color3.fromRGB(255, 190, 60),
}

-- Premium keys (developer products; ids filled once the products exist). robux is the list price shown until the
-- live price is read from MarketplaceService.
Config.KEY_PRODUCTS = {
	{ key = "PremiumKey1", keys = 1, robux = 49, productId = 0 },
	{ key = "PremiumKey10", keys = 10, robux = 399, productId = 0 },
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

-- A price tag's rarity. The tags (the Tools' Price, paid only where paid crates are not allowed) follow the runs like the
-- cars' (2026-12-24): Common $1,000 to $2,250 early in run 1, Rare $28,500 to $42,000 late in it, Epic $450,000 to $570,000
-- in run 2, Legendary $4.2M to $5.2M in run 3.
function Config.rarityForPrice(price: unknown): string?
	if typeof(price) ~= "number" then
		return nil
	end
	if price <= 10000 then
		return "Common"
	elseif price <= 100000 then
		return "Rare"
	elseif price <= 1000000 then
		return "Epic"
	end
	return "Legendary"
end

-- A weapon Tool's (or catalog entry's) rarity, or nil when it is not in the crates (the Crowbar, a gamepass weapon).
function Config.rarityOf(item: Instance): string?
	if item:GetAttribute("Gamepass") ~= nil then
		return nil
	end
	local rarity = item:GetAttribute("Rarity")
	if typeof(rarity) == "string" and Config.COLORS[rarity] then
		return rarity
	end
	return Config.rarityForPrice(item:GetAttribute("Price"))
end

-- The odds as players read them: "Common 60%, Rare 28%, Epic 10%, Legendary 2%".
function Config.oddsText(crate: string): string
	local parts = {}
	for _, rarity in Config.ORDER do
		local chance = Config.ODDS[crate][rarity]
		if chance > 0 then
			table.insert(parts, string.format("%s %s%%", rarity, tostring(math.floor(chance * 1000 + 0.5) / 10)))
		end
	end
	return table.concat(parts, ", ")
end

return Config

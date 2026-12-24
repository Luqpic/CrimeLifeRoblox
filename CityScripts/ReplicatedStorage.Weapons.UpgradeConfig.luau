-- Shared definition of the damage-upgrade scheme AND the per-weapon ownership signal, required by
-- the server services and the client shop UI so neither the cost formula nor the attribute naming
-- can drift between them.
local UpgradeConfig = {}

-- What levels 1 to 10 cost, for any weapon; there is no level after the last (2026-12-24, developer: gun prices follow the
-- tycoon's runs, picker "10 levels, by run"). Each is about 2.5 times the one before: 1 to 6 are run 1 money, 7 to 9 run 2,
-- 10 run 3. Before, a level cost $50 more than the last without end: $41,000 made any gun +200 damage.
UpgradeConfig.COSTS = { 500, 1200, 3100, 7800, 20000, 49000, 120000, 310000, 760000, 1900000 }
UpgradeConfig.MAX_LEVEL = #UpgradeConfig.COSTS

-- Flat damage added per upgrade level (level 1 = +5, level 2 = +10, ...), not += level.
UpgradeConfig.DAMAGE_PER_LEVEL = 5

-- The damage `level` adds. Shared by both services that recompute a weapon's damage and by the shop's stat panel, so the
-- displayed bonus and the dealt damage cannot drift apart. A save from before the last level counts as the last.
function UpgradeConfig.bonus(level: number): number
	return math.clamp(level, 0, UpgradeConfig.MAX_LEVEL) * UpgradeConfig.DAMAGE_PER_LEVEL
end

-- What the level after `level` costs, nil at the last.
function UpgradeConfig.nextCost(level: number): number?
	return UpgradeConfig.COSTS[level + 1]
end

-- Roblox attribute names allow only letters, digits and underscores, and SetAttribute THROWS on
-- anything else -- so "Scar L", "AUG A-3", "Mateba 2006M" etc. would all error on purchase/upgrade
-- while simple names worked. Every illegal character is folded to an underscore. Shared by both
-- attribute families below so there is exactly one place that does this folding.
local function sanitize(weaponName: string): string
	return (string.gsub(weaponName, "[^%w_]", "_"))
end

local UPGRADE_PREFIX = "WeaponUpgrade_"
local OWNED_PREFIX = "WeaponOwned_"

function UpgradeConfig.attributeFor(weaponName: string): string
	return UPGRADE_PREFIX .. sanitize(weaponName)
end

-- Where a player's ownership of a weapon TYPE is replicated to their own client. Session-only, set
-- once on purchase, matching how the underlying ownership table itself is session-only (no
-- DataStore anywhere in this codebase yet).
function UpgradeConfig.ownedAttributeFor(weaponName: string): string
	return OWNED_PREFIX .. sanitize(weaponName)
end

-- Folding to underscores could in principle map two different weapon names onto one attribute
-- ("M-16" and "M 16" both become "M_16"), which would silently share state between them. Checked
-- once at start-up against the real weapon list. Two different prefixes can never collide with each
-- other, only within the same prefix, so this checks each family separately.
function UpgradeConfig.assertNoCollisions(weaponNames: { string })
	for _, prefixFn in { UpgradeConfig.attributeFor, UpgradeConfig.ownedAttributeFor } do
		local byAttribute: { [string]: string } = {}
		for _, name in weaponNames do
			local attribute = prefixFn(name)
			local previous = byAttribute[attribute]
			if previous then
				warn(
					`UpgradeConfig: "{previous}" and "{name}" both map to the attribute "{attribute}", so they `
						.. `would share state. Rename one of them.`
				)
			end
			byAttribute[attribute] = name
		end
	end
end

return UpgradeConfig

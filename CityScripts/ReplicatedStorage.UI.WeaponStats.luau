--!strict
-- A weapon's six stats as the shop draws them (UI.WeaponStreet's bars; out of the old UI.StatHex, 2026-12-23): name, icon,
-- colour, how full its bar is (0..1) and the value in words. Guns read damage, fire rate, magazine, range, reload,
-- accuracy; melee reads damage, speed, reach, knockback, bleed, stun (a melee weapon has no magazine or reload).
local WeaponStats = {}

export type Axis = { key: string, name: string, icon: string, color: Color3, ratio: number, text: string }

local function ratio(v: number, top: number): number
	return math.clamp(v / top, 0, 1)
end
local function num(v: any): number
	return if typeof(v) == "number" then v else 0
end
local function short(v: number): string
	return if v == math.floor(v) then tostring(v) else string.format("%.1f", v)
end
local RED, ORANGE, YELLOW = Color3.fromRGB(255, 82, 96), Color3.fromRGB(255, 160, 40), Color3.fromRGB(255, 212, 60)
local CYAN, LIME, VIOLET, PINK = Color3.fromRGB(70, 200, 255), Color3.fromRGB(150, 222, 60), Color3.fromRGB(170, 112, 255), Color3.fromRGB(255, 96, 176)

-- The six axes for a catalog entry (`bonus` = the upgrades' extra damage).
function WeaponStats.axesFor(entry: Instance, bonus: number): { Axis }
	local a = entry:GetAttributes()
	local damage = num(a.damage) + bonus
	if a.Category == "Melee" then
		local bleed = num(a.bleedDuration) * num(a.bleedDamagePerSecond)
		local stun = num(a.stunDuration)
		return {
			{ key = "damage", name = "DAMAGE", icon = "Skull", color = RED, ratio = ratio(damage, 60), text = short(damage) },
			{ key = "speed", name = "SPEED", icon = "SwingSpeed", color = ORANGE, ratio = ratio(num(a.rateOfFire), 120), text = short(num(a.rateOfFire)) },
			{ key = "reach", name = "REACH", icon = "Reach", color = YELLOW, ratio = ratio(num(a.range), 8), text = short(num(a.range)) },
			{ key = "knockback", name = "KNOCKBACK", icon = "Knockback", color = CYAN, ratio = ratio(num(a.knockbackForce), 140), text = short(num(a.knockbackForce)) },
			{ key = "bleed", name = "BLEED", icon = "Bleed", color = PINK, ratio = ratio(bleed, 20), text = short(bleed) },
			{ key = "stun", name = "STUN", icon = "Stun", color = VIOLET, ratio = ratio(stun, 1.5), text = if stun > 0 then short(stun) .. "s" else "0" },
		}
	end
	local pellets = if a.Category == "Shotgun" then math.max(num(a.raysPerShot), 1) else 1
	local reload = num(a.reloadTime)
	local accuracy = math.clamp(math.floor(100 - num(a.spread) * 7 + 0.5), 5, 99)
	return {
		{ key = "damage", name = "DAMAGE", icon = "Skull", color = RED, ratio = ratio(damage * pellets, 60), text = if pellets > 1 then `{short(damage)}x{pellets}` else short(damage) },
		{ key = "fireRate", name = "FIRE RATE", icon = "FireRate", color = ORANGE, ratio = ratio(num(a.rateOfFire), 1200), text = short(num(a.rateOfFire)) },
		{ key = "magazine", name = "MAGAZINE", icon = "Bullet", color = YELLOW, ratio = ratio(num(a.magazineSize), 50), text = short(num(a.magazineSize)) },
		{ key = "range", name = "RANGE", icon = "Range", color = CYAN, ratio = ratio(num(a.range), 1200), text = short(num(a.range)) },
		{ key = "reload", name = "RELOAD", icon = "Reload", color = LIME, ratio = 1 - ratio(reload, 4.5), text = short(reload) .. "s" },
		{ key = "accuracy", name = "ACCURACY", icon = "Aim", color = VIOLET, ratio = accuracy / 100, text = `{accuracy}%` },
	}
end

return WeaponStats

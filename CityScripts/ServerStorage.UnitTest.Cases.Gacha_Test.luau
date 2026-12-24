-- Weapon gacha (2026-11-20): ReplicatedStorage.Gacha.Draw and Config.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Draw = require(ReplicatedStorage.Gacha.Draw)
	local Config = require(ReplicatedStorage.Gacha.Config)
	local expect = t.expect
	local STANDARD, PREMIUM = Config.ODDS.Standard, Config.ODDS.Premium

	t.test("odds add up to 1 for both crates, and the page text shows them", function()
		for _, crate in { "Standard", "Premium" } do
			local sum = 0
			for _, chance in Config.ODDS[crate] do
				sum += chance
			end
			expect.near(sum, 1, 1e-9)
		end
		expect.equal(Config.oddsText("Standard"), "Common 60%, Rare 28%, Epic 10%, Legendary 2%")
		expect.equal(Config.oddsText("Premium"), "Rare 72%, Epic 22%, Legendary 6%")
	end)

	t.test("a uniform number picks by cumulative odds; the Premium crate never gives a Common", function()
		expect.equal(Draw.rarity(0.0, STANDARD, 0, 0, 30, 100), "Common")
		expect.equal(Draw.rarity(0.59, STANDARD, 0, 0, 30, 100), "Common")
		expect.equal(Draw.rarity(0.61, STANDARD, 0, 0, 30, 100), "Rare")
		expect.equal(Draw.rarity(0.89, STANDARD, 0, 0, 30, 100), "Epic")
		expect.equal(Draw.rarity(0.99, STANDARD, 0, 0, 30, 100), "Legendary")
		expect.equal(Draw.rarity(0.999999, STANDARD, 0, 0, 30, 100), "Legendary")
		expect.equal(Draw.rarity(0.0, PREMIUM, 0, 0, 30, 100), "Rare")
		expect.equal(Draw.rarity(0.95, PREMIUM, 0, 0, 30, 100), "Legendary")
	end)

	t.test("pity: the 30th roll without an Epic is at least Epic, the 100th without a Legendary is Legendary", function()
		expect.equal(Draw.rarity(0.0, STANDARD, 28, 28, 30, 100), "Common")
		expect.equal(Draw.rarity(0.0, STANDARD, 29, 29, 30, 100), "Epic")
		expect.equal(Draw.rarity(0.0, STANDARD, 5, 99, 30, 100), "Legendary")
		local a, b = Draw.advance("Epic", 12, 40)
		expect.equal(a, 0)
		expect.equal(b, 41)
		a, b = Draw.advance("Legendary", 12, 40)
		expect.equal(a + b, 0)
		a, b = Draw.advance("Common", 12, 40)
		expect.equal(a, 13)
		expect.equal(b, 41)
	end)

	t.test("ten rolls hold at least one Rare; 100 all-Common draws still reach Epics and a Legendary", function()
		local rarities = Draw.roll(10, STANDARD, 0, 0, function() return 0 end, 30, 100)
		expect.equal(#rarities, 10)
		expect.equal(rarities[10], "Rare")
		local got = {}
		local e, l = 0, 0
		rarities, e, l = Draw.roll(100, STANDARD, 0, 0, function() return 0 end, 30, 100)
		for _, rarity in rarities do
			got[rarity] = (got[rarity] or 0) + 1
		end
		expect.equal(rarities[30], "Epic")
		expect.equal(rarities[100], "Legendary")
		expect.equal(got.Legendary, 1)
		expect.equal(e + l, 0)
	end)

	t.test("a weapon's rarity: its attribute, else its price tag; none for a gamepass weapon", function()
		local tool = Instance.new("Tool")
		tool:SetAttribute("Price", 36000)
		expect.equal(Config.rarityOf(tool), "Rare")
		tool:SetAttribute("Rarity", "Legendary")
		expect.equal(Config.rarityOf(tool), "Legendary")
		tool:SetAttribute("Gamepass", "RPG")
		expect.equal(Config.rarityOf(tool), nil)
		expect.equal(Config.rarityForPrice(2250), "Common")
		expect.equal(Config.rarityForPrice(570000), "Epic")
		expect.equal(Config.rarityForPrice(4200000), "Legendary")
	end)

	t.test("every weapon's price tag is in the group of its rarity, so tags follow the runs", function()
		for _, tool in game:GetService("ServerStorage").Weapons:GetChildren() do
			local price = tool:IsA("Tool") and tool:GetAttribute("Price")
			if price then
				expect.equal(`{tool.Name} {Config.rarityForPrice(price)}`, `{tool.Name} {tool:GetAttribute("Rarity")}`)
			end
		end
	end)

	t.test("a weapon roll climbs a fifth each time, and rolling is never cheaper than what doubles pay back", function()
		expect.equal(Config.rollPrice(0, 1), 300)
		expect.equal(Config.rollPrice(1, 1), 360)
		expect.equal(Config.rollPrice(0, 10), 7010)
		expect.equal(Config.rollPrice(23, 1), 19870)
		for _, count in { 1, 10 } do
			local back = 0
			for rarity, chance in STANDARD do
				back += chance * Config.DUPLICATE_CASH[rarity]
			end
			expect.truthy(Config.rollPrice(0, count) > back * count)
		end
	end)

	t.test("weapon upgrades: ten levels, each dearer, none after the last, old higher saves count as the last", function()
		local Upgrades = require(ReplicatedStorage.Weapons.UpgradeConfig)
		expect.equal(Upgrades.MAX_LEVEL, 10)
		for level = 1, 9 do
			expect.truthy((Upgrades.nextCost(level) :: number) > (Upgrades.nextCost(level - 1) :: number) * 2)
		end
		expect.equal(Upgrades.nextCost(0), 500)
		expect.equal(Upgrades.nextCost(10), nil)
		expect.equal(Upgrades.bonus(3), 15)
		expect.equal(Upgrades.bonus(10), 50)
		expect.equal(Upgrades.bonus(40), 50)
	end)
end

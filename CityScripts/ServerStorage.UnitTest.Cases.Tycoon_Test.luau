-- The tycoon (2026-12-23): the plan's numbers, the template's contract and the checks behind every buy.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerScriptService = game:GetService("ServerScriptService")
	local ServerStorage = game:GetService("ServerStorage")
	local Catalog = require(ReplicatedStorage.Tycoon.Catalog)
	local Economy = require(ReplicatedStorage.Tycoon.Economy)
	local Opening = require(ReplicatedStorage.Tycoon.Opening)
	local CityConfig = require(ReplicatedStorage.CityMap.Config)
	local CrewConfig = require(ReplicatedStorage.Crew.Config)
	local PlotBuild = require(ServerScriptService.Tycoon.PlotBuild)
	local TycoonService = require(ServerScriptService.Tycoon.TycoonService)
	local expect = t.expect

	local function first(n)
		local set = {}
		for i = 1, n do set[Catalog.BUYS[i].id] = true end
		return set
	end

	t.test("the plan's corners land inside every plate", function()
		for _, name in CityConfig.PLOT_ORDER do
			local plate = workspace.Plots[name]
			for _, c in { { 0, 0 }, { 361, 0 }, { 0, 300 }, { 361, 300 } } do
				local p = plate.CFrame:PointToObjectSpace((PlotBuild.frame(name) * CFrame.new(c[1] - 180.5, 0, c[2] - 150)).Position)
				expect.truthy(math.abs(p.X) <= plate.Size.X / 2 + 0.6 and math.abs(p.Z) <= plate.Size.Z / 2 + 0.6)
			end
		end
	end)

	t.test("every buy has a model with a BuyPoint and a ghost; a post has its spot; every room and sheet is there", function()
		local template = ServerStorage.TycoonTemplate
		for _, buy in Catalog.BUYS do
			local model = template.Purchases[buy.id]
			expect.truthy(model:FindFirstChild("BuyPoint"))
			expect.truthy(ReplicatedStorage.TycoonGhosts:FindFirstChild(buy.id))
			expect.equal(model:FindFirstChild("Spot_1") ~= nil, buy.post == true)
		end
		for _, room in Catalog.ROOMS do
			if room ~= "Foundry" then
				expect.truthy(template.Rooms:FindFirstChild(room))
				expect.truthy(template.Sheets:FindFirstChild(room))
			end
		end
		for _, name in { "StartSpot", "LoadPoint", "CarDrop", "HeapPoint", "LaneGate" } do
			expect.truthy(template.Markers:FindFirstChild(name))
		end
	end)

	t.test("the template carries no script, everything is anchored", function()
		for _, d in ServerStorage.TycoonTemplate:GetDescendants() do
			expect.falsy(d:IsA("LuaSourceContainer"))
			if d:IsA("BasePart") then expect.truthy(d.Anchored) end
		end
	end)

	t.test("the 26 buys carry the approved prices", function()
		local prices = { 250, 300, 580, 900, 1300, 2100, 3000, 4000, 4700, 6700, 12000, 14000, 16000, 22000, 25000, 29000, 33000,
			37000, 43000, 56000, 65000, 77000, 92000, 99000, 110000, 130000 }
		expect.equal(#Catalog.BUYS, 26)
		for i, buy in Catalog.BUYS do expect.equal(buy.price, prices[i]) end
	end)

	t.test("income follows the pacing model", function()
		expect.near(Economy.income(first(1), {}, false), 4, 0.001)
		expect.near(Economy.income(first(1), { 1 }, false), 10, 0.001)
		expect.near(Economy.income(first(2), { 1 }, false), 16, 0.001)
		expect.near(Economy.income(first(12), { 1, 1, 1.25 }, false), 150.52, 0.01)
		expect.near(Economy.income(first(12), { 1, 1, 1.25 }, true), 451.56, 0.02)
		expect.equal(Economy.income({}, { 1 }, true), 0) -- no press, no income
		expect.near(Economy.income({}, { 1 }, false, 1), 20, 0.001) -- after a Go Bigger the name alone earns, twice as much
	end)

	t.test("quality: rarity, a tenth a star, half again at their trade", function()
		expect.near(Economy.quality("Common", 1), 1, 0.001)
		expect.near(Economy.quality("Common", 3), 1.2, 0.001)
		expect.near(Economy.quality("Legendary", 5), 2.4, 0.001)
		expect.near(Economy.quality("Rare", 1, true), 1.875, 0.001)
	end)

	t.test("heat: 240 s a load, kept up to 240, or 480 with shelves", function()
		expect.equal(Economy.heat(100, 0, false), 340)
		expect.equal(Economy.heat(100, 340, false), 340)
		expect.equal(Economy.heat(100, 340, true), 580)
	end)

	t.test("a haul pays at least two minutes of income; the city pays in seconds of it and never takes more than two minutes", function()
		-- half of $2,500 on the spot, at home the rest of two minutes of income; a small tycoon gets the other half
		expect.equal(Economy.stash(2500), 1250)
		expect.equal(Economy.haulRest(160, 2500), 19200 - 1250)
		expect.equal(Economy.haulRest(10, 2500), 1250)
		expect.equal(Economy.stash(101) + Economy.haulRest(0, 101), 101)
		expect.equal(Economy.city(10, 20, 250), 250)
		expect.equal(Economy.city(700, 20, 250), 14000)
		expect.equal(Economy.take(10, 90000), 1200)
		expect.equal(Economy.take(0, 90000), 100)
		expect.equal(Economy.take(1000, 500), 500)
	end)

	t.test("the cash box holds ten minutes, offline pays half for two hours", function()
		expect.equal(Economy.boxCap({}, 100), 60000)
		expect.equal(Economy.boxCap({ CashBox = true }, 100), 120000)
		expect.equal(Economy.offline(600, 100), 30000)
		expect.equal(Economy.offline(1e9, 100), 360000)
		expect.equal(Economy.offline(-5, 100), 0)
	end)

	t.test("one offer before the press, then the next three, then GO BIGGER; whole rooms afterwards", function()
		expect.equal(table.concat(Economy.offers({}), ","), "PowerPress")
		expect.equal(table.concat(Economy.offers(first(1)), ","), "Feeder1,Conveyor,Feeder2")
		expect.equal(#Economy.offers(first(25)), 1)
		expect.equal(table.concat(Economy.offers(first(26)), ","), "GoBigger")
		expect.equal(table.concat(Economy.offers({}, 1), ","), "room:Foundry,room:Bar,room:Warehouse")
		expect.equal(#Economy.offers(first(26), 1), 0)
		local ids, price = Economy.offer("room:Foundry", {}, 1)
		expect.equal(#ids, 14)
		expect.equal(price, 700)
		expect.equal((Economy.offer("room:Moon", {}, 1)), nil)
		expect.equal((Economy.offer("Nope", {}, 0)), nil)
	end)

	t.test("money reads short", function()
		expect.equal(Economy.short(580), "580")
		expect.equal(Economy.short(14000), "14,000")
		expect.equal(Economy.short(360000), "360K")
		expect.equal(Economy.short(1250000), "1.2M")
	end)

	t.test("a buy must be on offer, at home and affordable", function()
		local s = { owned = {}, run = 0 }
		expect.truthy(TycoonService._check(s, 250, true, "PowerPress"))
		expect.falsy(TycoonService._check(s, 249, true, "PowerPress"))
		expect.falsy(TycoonService._check(s, 250, false, "PowerPress"))
		expect.falsy(TycoonService._check(s, 1e9, true, "LootShelves")) -- not on offer yet
		expect.falsy(TycoonService._check(s, 1e9, true, "GoBigger"))
		for _, bad in { 5, {}, "", "Nope", "room:Bar" } do expect.falsy(TycoonService._check(s, 1e9, true, bad)) end
		s.owned.PowerPress = true
		expect.falsy(TycoonService._check(s, 1e9, true, "PowerPress")) -- owned
	end)

	t.test("a saved tycoon is cleaned on load", function()
		local s = TycoonService._restore({ owned = { PowerPress = true, Ghost = true }, jobs = { PowerPress = "Sparky", Ghost = "Ace" },
			marks = { scrap = true }, box = 0 / 0, run = -3 }, { Sparky = {} })
		expect.equal(s.owned.Ghost, nil)
		expect.equal(s.jobs.PowerPress, "Sparky")
		expect.equal(s.jobs.Ghost, nil)
		expect.equal(s.box, 0)
		expect.equal(s.run, 0)
		expect.equal(TycoonService.count(TycoonService._restore(nil, {}).owned), 0)
	end)

	t.test("empty posts take the best free member for them; one who walks with you leaves the post", function()
		local roster = { Sparky = { stars = 1 }, Ace = { stars = 1 }, Rookie = { stars = 1 } }
		local jobs = TycoonService._staff({ PowerPress = true, LoaderSpot = true }, { PowerPress = "Sparky" }, roster, { "Sparky", "", "", "", "" }, "")
		expect.equal(jobs.PowerPress, "Rookie") -- Lamar: scrap is his trade
		expect.equal(jobs.LoaderSpot, "Ace")
		jobs = TycoonService._staff({ PowerPress = true, LoaderSpot = true }, { LoaderSpot = "Rookie" }, roster, { "", "", "", "", "" }, "Sparky")
		expect.equal(jobs.LoaderSpot, "Rookie") -- stays where the player put them
		expect.equal(jobs.PowerPress, "Ace") -- Ryder is training
	end)

	t.test("a member at work does not fill a slot; the recruit price climbs a fifth a roll", function()
		local slots = { "", "", "", "", "" }
		CrewConfig.autofill(slots, { Sparky = { stars = 1 } }, function() return true end, { Sparky = true })
		expect.equal(slots[1], "")
		CrewConfig.autofill(slots, { Sparky = { stars = 1 } }, function() return true end)
		expect.equal(slots[1], "Sparky")
		expect.equal(CrewConfig.recruitPrice(0, 1), 300)
		expect.equal(CrewConfig.recruitPrice(1, 1), 360)
		expect.equal(CrewConfig.recruitPrice(5, 1), 750)
		expect.equal(CrewConfig.recruitPrice(0, 10), 7010)
	end)

	t.test("every character has a trade, every post a trade that somebody has", function()
		local have = {}
		for _, character in CrewConfig.CHARACTERS do
			expect.truthy(CrewConfig.TRADES[character.key])
			have[CrewConfig.TRADES[character.key]] = true
		end
		for _, id in Catalog.POSTS do expect.truthy(have[Catalog.byId[id].trade]) end
	end)

	t.test("the goal follows what was done, not the clock", function()
		expect.equal(Opening.goal({}, 0), "scrap")
		expect.equal(Opening.goal({ scrap = true }, 1), "buy")
		expect.equal(Opening.goal({ scrap = true }, 5), "ride")
		expect.equal(Opening.goal({ scrap = true, car = true }, 5), "buy")
		expect.equal(Opening.goal({ scrap = true, car = true }, 12), "robbery")
		expect.equal(Opening.goal({ scrap = true }, 12), "robbery") -- never went for the car: fine
		expect.equal(Opening.goal({ scrap = true, robbery = true }, 12), nil)
	end)

	t.test("one part at a time, two seconds apart; a car every 45 s, only the thief's own", function()
		local Scrap = require(ServerScriptService.Tycoon.ScrapService)
		expect.truthy(Scrap.canTear(10, -math.huge, false))
		expect.falsy(Scrap.canTear(10, 8.5, false))
		expect.falsy(Scrap.canTear(10, 0, true))
		local Haul = require(ServerScriptService.Tycoon.HaulService)
		expect.truthy(Haul.carCounts(7, 7, true, 100, -math.huge))
		expect.falsy(Haul.carCounts(8, 7, true, 100, 0)) -- somebody else's
		expect.falsy(Haul.carCounts(nil, 7, true, 100, 0)) -- never stolen
		expect.falsy(Haul.carCounts(7, 7, false, 100, 0)) -- not on the drop
		expect.falsy(Haul.carCounts(7, 7, true, 100, 60))
	end)

	t.test("one load makes one good, on the emptiest shelf, from the Radio Desk on", function()
		local Goods = require(ReplicatedStorage.Tycoon.Goods)
		local all = first(#Catalog.BUYS)
		expect.equal(Goods.next({}, {}, first(18)), nil) -- no Radio Desk yet
		expect.equal(Goods.next({}, {}, first(19)), "plate")
		expect.equal(Goods.next({ plate = 1 }, {}, first(19)), "round")
		expect.equal(Goods.next({ plate = 1, round = 1 }, {}, first(19)), "tip")
		expect.equal(Goods.next({ plate = 0, round = 1, tip = 1 }, { plate = 1 }, first(19)), "plate") -- (all ones: the order)
		expect.equal(Goods.next({ plate = 2, round = 2, tip = 2 }, {}, first(19)), nil)
		expect.equal(Goods.next({ plate = 2, round = 2, tip = 2 }, {}, all), "plate") -- the Second Shelves
		local goods, kit = { plate = 2, tip = 1 }, {}
		expect.equal(table.concat(Goods.pack(goods, kit), ","), "plate,tip")
		expect.equal(goods.plate, 1) expect.equal(goods.tip, 0) expect.equal(kit.plate, 1)
		expect.equal(#Goods.pack(goods, kit), 0) -- one of each at a time
		expect.equal(Goods.total(goods, kit).plate, 2)
		for _, good in Goods.LIST do
			expect.truthy(ReplicatedStorage.TycoonGhosts.Markers:FindFirstChild(good.shelf))
			expect.truthy(ReplicatedStorage.TycoonGoods:FindFirstChild(good.id))
			expect.truthy(Catalog.byId[good.needs])
		end
		-- a save: only goods that exist, never more than the shelf holds
		local state = TycoonService._restore({ owned = first(19), goods = { plate = 9, bomb = 3 } }, {})
		expect.equal(state.goods.plate, 2) expect.equal(state.goods.bomb, nil)
	end)

	t.test("a tip pays a quarter more, a runner's load is small", function()
		expect.equal(Economy.haulRest(0, 1000, 0.25), 750)
		expect.equal(Economy.haulRest(100, 1000, 0.25), 12000 + 3000 - 500)
		expect.equal(Economy.heat(1000, 0, false, 20), 1020)
		expect.equal(Economy.heat(1000, 1230, false, 20), 1240) -- never past the full four minutes
		expect.equal(Economy.heat(1000, 1230, true, 20), 1250)
	end)

	t.test("a plate takes damage first, a round picks a member up once", function()
		local PlayerRevive = require(ServerScriptService.Crew.PlayerRevive)
		local before = PlayerRevive.kit
		PlayerRevive.kit = function(_, dealt) return dealt / 2 end
		local model = Instance.new("Model")
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
		local left = PlayerRevive.absorb(humanoid, 40)
		PlayerRevive.kit = before
		model:Destroy()
		expect.equal(left, 20)
	end)

	t.test("the first recruit is any Common", function()
		local OpeningService = require(ServerScriptService.Tycoon.OpeningService)
		local seen, rng = {}, Random.new(3)
		for _ = 1, 300 do
			local key = OpeningService.rollMate(rng)
			expect.equal(CrewConfig.byKey[key].rarity, "Common")
			seen[key] = true
		end
		local count = 0
		for _ in seen do count += 1 end
		expect.truthy(count >= 8)
	end)

	t.test("every plot has a ride near its gate, and the template what the opening needs", function()
		for _, name in CityConfig.PLOT_ORDER do
			expect.truthy(CityConfig.RIDES[name])
		end
		local loose = 0
		for _, d in ServerStorage.TycoonTemplate.Wreck:GetChildren() do
			if d:GetAttribute("Loose") then loose += 1 end
		end
		expect.truthy(loose >= 5) -- the first $250
		expect.truthy(ReplicatedStorage.TycoonGhosts:FindFirstChild("Markers"))
	end)
end

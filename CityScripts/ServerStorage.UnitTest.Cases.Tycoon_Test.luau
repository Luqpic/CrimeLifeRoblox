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
		expect.equal(Economy.haulRest(160, 2500, 120), 19200 - 1250)
		expect.equal(Economy.haulRest(10, 2500, 120), 1250)
		expect.equal(Economy.stash(101) + Economy.haulRest(0, 101, 120), 101)
		expect.equal(Economy.city(10, 20, 250), 250)
		expect.equal(Economy.city(700, 20, 250), 14000)
		expect.equal(Economy.take(10, 90000), 1200)
		expect.equal(Economy.take(0, 90000), 100)
		expect.equal(Economy.take(1000, 500), 500)
	end)

	t.test("a haul's worth follows its loot, and splitting it into trips pays nothing extra", function()
		expect.equal(Economy.haulSeconds(2000), 120) -- one register: the two minutes
		expect.near(Economy.haulSeconds(100), 6, 0.001) -- a handful of notes is no haul
		expect.equal(Economy.haulSeconds(0), 0)
		expect.equal(Economy.haulSeconds(15000), 380) -- a full Bank bag
		expect.truthy(Economy.haulSeconds(25000) > Economy.haulSeconds(15000))
		local split, before = 0, 0
		for _, trip in { 500, 1500, 3000, 10000 } do
			split += Economy.haulSeconds(trip, before)
			before += trip
		end
		expect.near(split, Economy.haulSeconds(15000), 0.001)
		-- the count that makes it so: one robbery, one player; the place shut, it starts over
		local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents)
		local somebody = {}
		expect.equal(HeistEvents._count("UnitTestPlace", somebody, 500), 0)
		expect.equal(HeistEvents._count("UnitTestPlace", somebody, 700), 500)
		expect.equal(HeistEvents._count("UnitTestPlace", {}, 700), 0)
		HeistEvents.fresh("UnitTestPlace")
		expect.equal(HeistEvents._count("UnitTestPlace", somebody, 1), 0)
		HeistEvents.fresh("UnitTestPlace")
		-- a tip is on its own robbery's bag, not on everything that waits
		local Haul = require(ServerScriptService.Tycoon.HaulService)
		expect.equal(Haul.rest(0, { { amount = 1000, seconds = 60, tip = 0.25 }, { amount = 10000, seconds = 280, tip = 0 } }), 750 + 5000)
	end)

	t.test("cars cost one to two minutes of their run's income, the first two what they did", function()
		local cars = require(ReplicatedStorage.Vehicles.Catalog).CARS
		expect.equal(cars[1].price, 2500)
		expect.equal(cars[2].price, 6000)
		local income = { 888, 12600, 118000 } -- vault Tycoon Economy: the end of runs 1 to 3
		for i = 3, #cars do
			local at = income[if i <= 8 then 1 elseif i <= 12 then 2 else 3]
			expect.truthy(cars[i].price >= at * 55 and cars[i].price <= at * 125 and cars[i].price > cars[i - 1].price)
		end
	end)

	t.test("two friends who take turns losing are paid once in ten minutes, whoever wins", function()
		local pays = require(ServerScriptService.Crew.ChallengeService).pays
		expect.truthy(pays(-901, -902, 1000))
		expect.falsy(pays(-901, -902, 1015))
		expect.falsy(pays(-902, -901, 1599))
		expect.truthy(pays(-901, -903, 1015)) -- somebody else
		expect.truthy(pays(-902, -901, 1600))
	end)

	t.test("hiring by name climbs like the crate", function()
		expect.equal(CrewConfig.hirePrice("Common", 0), 1500)
		expect.equal(CrewConfig.hirePrice("Common", 1), 1800)
		expect.equal(CrewConfig.hirePrice("Legendary", 0), 45000)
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
		expect.equal(Opening.goal({}, 0), "roll") -- the free crate comes first (2026-12-24)
		expect.equal(Opening.goal({ crate = true }, 3), "roll") -- walked past it and built on: it still waits
		expect.equal(Opening.goal({ mate = true }, 0), "scrap")
		expect.equal(Opening.goal({ mate = true, scrap = true }, 1), "buy")
		expect.equal(Opening.goal({ mate = true, scrap = true }, 5), "ride")
		expect.equal(Opening.goal({ mate = true, scrap = true, car = true }, 5), "buy")
		expect.equal(Opening.goal({ mate = true, scrap = true, car = true }, 12), "robbery")
		expect.equal(Opening.goal({ mate = true, scrap = true }, 12), "robbery") -- never went for the car: fine
		expect.equal(Opening.goal({ mate = true, scrap = true, robbery = true }, 12), nil)
		expect.equal(Opening.goal({ mate = true, scrap = true }, 15), "robbery")
		expect.equal(Opening.goal({ mate = true, scrap = true }, 16), nil) -- never robbed: the shield does not last for ever
		expect.equal(Opening.goal({}, 16), nil)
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
		-- somebody's empty car on a drop goes after 15 s, also with other bases asking about it in between
		local car, mine, theirs = {}, {}, {}
		expect.falsy(Haul._blocks(car, mine, true, 0))
		expect.falsy(Haul._blocks(car, theirs, false, 0))
		expect.falsy(Haul._blocks(car, mine, true, 14))
		expect.falsy(Haul._blocks(car, theirs, false, 14))
		expect.truthy(Haul._blocks(car, mine, true, 15))
		expect.falsy(Haul._blocks(car, mine, false, 16)) -- driven off, back again: from the start
		expect.falsy(Haul._blocks(car, mine, true, 17))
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
		expect.equal(Goods.total(goods, kit, { plate = true }).plate, 1) -- a plate that took a hit is not saved whole
		for _, good in Goods.LIST do
			expect.truthy(ReplicatedStorage.TycoonGhosts.Markers:FindFirstChild(good.shelf))
			expect.truthy(ReplicatedStorage.TycoonGoods:FindFirstChild(good.id))
			expect.truthy(Catalog.byId[good.needs])
		end
		-- a save: only goods that exist, never more than the shelf holds
		local state = TycoonService._restore({ owned = first(19), goods = { plate = 9, bomb = 3 } }, {})
		expect.equal(state.goods.plate, 2) expect.equal(state.goods.bomb, nil)
		-- the Legendary's time goes on where it stopped; a save from before says nothing
		expect.equal(state.loan, nil)
		expect.equal(TycoonService._restore({ loan = 12.5 }, {}).loan, 12.5)
		expect.equal(TycoonService._restore({ loan = 0 / 0 }, {}).loan, 0)
	end)

	t.test("a tip pays a quarter more, a runner's load is small", function()
		expect.equal(Economy.haulRest(0, 1000, 120, 0.25), 750)
		expect.equal(Economy.haulRest(100, 1000, 120, 0.25), 12000 + 3000 - 500)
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

	t.test("the Legendary on loan is never one the player has already", function()
		local OpeningService = require(ServerScriptService.Tycoon.OpeningService)
		expect.equal(OpeningService.legendFor({}), "BabaYaga")
		local other = OpeningService.legendFor({ BabaYaga = {} })
		expect.truthy(other ~= "BabaYaga")
		expect.equal(CrewConfig.byKey[other].rarity, "Legendary")
		local all = {}
		for _, member in CrewConfig.CHARACTERS do all[member.key] = {} end
		expect.equal(OpeningService.legendFor(all), "BabaYaga")
	end)

	t.test("who worked where is kept through a Go Bigger, for posts that do not stand yet", function()
		local s = TycoonService._restore({ owned = { PowerPress = true }, run = 1,
			was = { PowerPress = "Ace", LoaderSpot = "Sparky", SorterSpot = "Gone", Ghost = "Sparky", Conveyor = "Sparky" } }, { Sparky = {}, Ace = {} })
		expect.equal(s.was.LoaderSpot, "Sparky")
		expect.equal(TycoonService.count(s.was :: any), 1) -- (stands already, not in the roster, no such post, nobody works there)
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

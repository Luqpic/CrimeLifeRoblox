-- The cheater (Studio only, never in the place): plays the tycoon's known loopholes against the live services and says what
-- each one got. Install like bench.luau, next to nothing else; it runs once and writes workspace attribute "Abuse".
-- A line that starts with BAD is a hole that opened again.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local C = require(SSS.PlayerData.CurrencyService)
local T = require(SSS.Tycoon.TycoonService)
local PB = require(SSS.Tycoon.PlotBuild)
local HE = require(SSS.Heist.Services.HeistEvents)
local Haul = require(SSS.Tycoon.HaulService)
local Goods = require(RS.Tycoon.Goods)
local Economy = require(RS.Tycoon.Economy)
local Rivals = require(RS.Crew.Rivals)
local carryState = require(RS.SharedSystems.CarryState)
local Gateway = require(SSS.Persistence.Scripts.ProfileGateway)

local player = Players:GetPlayers()[1]
local out = {}
local function check(name, ok, got)
	table.insert(out, `{if ok then "ok " else "BAD"} {name}: {got}`)
	workspace:SetAttribute("Abuse", "running\n" .. table.concat(out, "\n"))
end
local function root() return player.Character and player.Character:FindFirstChild("HumanoidRootPart") end
local function plan(x, y, z) return (T.plot(player):GetAttribute("Frame") * CFrame.new(x - 180.5, y, z - 150)).Position end
local function go(at) player.Character:PivotTo(CFrame.new(at + Vector3.new(0, 4, 0))) end
local function press() return PB.marker(T.plot(player), "LoadPoint").Position end
local function until_(sec, fn) local t0 = os.clock() repeat if fn() then return true end task.wait(0.1) until os.clock() - t0 > sec return false end
local function away() -- off the plot, far from everything: the middle of the road north of it
	local plate = workspace.Plots[player:GetAttribute("Plot")]
	go(plate.Position + Vector3.new(0, 6, plate.Size.Z / 2 + 60))
end
local function buyAll(n)
	go(press())
	until_(5, function() return T.isHome(player) end)
	for _ = 1, 60 do
		local st = T.state(player)
		if T.count(st.owned) >= n then break end
		local id = Economy.offers(st.owned, st.run)[1]
		local _, price = Economy.offer(id, st.owned, st.run)
		C:Earn(player.UserId, price)
		local ok, why = T.buy(player, id)
		if not ok then error(id .. " " .. why) end
		task.wait(0.05)
	end
end
-- what bringing these bags home put in the pocket, less the cash box
local function bankAt(place, amounts)
	local total = 0
	for _, amount in amounts do
		away()
		until_(5, function() return not T.isHome(player) end)
		HE.fire("banked", place, player, amount)
		until_(3, function() return Haul.pending(player) end)
		local box = player:GetAttribute("CashBox")
		local before = C:Get(player.UserId)
		go(press())
		until_(6, function() return not Haul.pending(player) end)
		total += C:Get(player.UserId) - before - box
	end
	return total
end

local steps = {
	split = function()
		buyAll(12)
		local income = T.income(player)
		-- one bag of $2,000 against the same bag in eight trips
		local one = bankAt("AbuseOne", { 2000 })
		local many = bankAt("AbuseMany", { 250, 250, 250, 250, 250, 250, 250, 250 })
		-- (each trip also earns a few seconds of ordinary, hot income: 8 trips, at most 4 s each at x3)
		local slack = income * 3 * 8 * 4
		check("a bag split into eight trips", many <= one + slack, `one ${one}, eight ${many}, ordinary income in that time up to ${math.floor(slack)}, was ${math.floor(8 * 120 * income)}`)
		HE.fresh("AbuseOne") HE.fresh("AbuseMany")
	end,
	xp = function()
		local function xp() return player:GetAttribute("Level") * 1e6 + player:GetAttribute("XP") end
		HE.fresh("Bank")
		local x0 = xp()
		HE.fire("banked", "Bank", player, 100) task.wait(0.3)
		local x1 = xp()
		for _ = 1, 6 do HE.fire("banked", "Bank", player, 100) end task.wait(0.3)
		local x2 = xp()
		HE.fresh("Bank")
		check("XP for banking the Bank seven times in one robbery", x1 > x0 and x2 == x1, `first +{x1 - x0}, the next six +{x2 - x1}`)
	end,
	arrest = function()
		away() until_(5, function() return not T.isHome(player) end)
		HE.fire("banked", "AbuseArrest", player, 9000) task.wait(0.3)
		local waited = Haul.pending(player)
		player:LoadCharacterAsync()
		until_(10, function() return root() ~= nil end) task.wait(1)
		local still = Haul.pending(player)
		go(press()) task.wait(1.5)
		check("arrested with a haul: a free ride home", waited and not still and not player:GetAttribute("HaulWaiting"), `waiting before {waited}, after {still}`)
	end,
	death = function()
		away() until_(5, function() return not T.isHome(player) end)
		HE.fire("banked", "AbuseDeath", player, 9000) task.wait(0.3)
		player.Character:FindFirstChildOfClass("Humanoid").Health = 0
		task.wait(0.5)
		check("killed with a haul", not Haul.pending(player), `pending {Haul.pending(player)}`)
		until_(20, function() return root() ~= nil and player.Character:FindFirstChildOfClass("Humanoid").Health > 0 end) task.wait(1.5)
	end,
	tip = function()
		-- the tip belongs to its own robbery, not to everything that waits
		local rest = Haul.rest(0, { { amount = 1000, seconds = 0, tip = 0.25 }, { amount = 10000, seconds = 0, tip = 0 } })
		check("a tip on a whole pile of loot", rest == 750 + 5000, `${rest}`)
	end,
	goods = function()
		buyAll(19)
		local st = T.state(player)
		st.goods, st.kit, st.opened = { plate = 1, round = 1, tip = 1 }, {}, {}
		local before = Goods.total(st.goods, st.kit, st.opened)
		for _ = 1, 4 do -- in and out over the line
			away() task.wait(1.8) go(press()) task.wait(1.8)
		end
		local after = Goods.total(st.goods, st.kit, st.opened)
		check("goods doubled by walking in and out", after.plate == before.plate and after.round == before.round and after.tip == before.tip, `plate {after.plate}, round {after.round}, tip {after.tip}`)
		away() until_(5, function() return (st.kit.plate or 0) > 0 end)
		-- a plate that took a hit, then leaving the game
		local soften = require(SSS.Tycoon.GoodsService).soften
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		local field = player.Character:FindFirstChildOfClass("ForceField") if field then field:Destroy() end
		local left = soften(hum, 20)
		task.wait(0.2)
		local saved
		Gateway.mirror(player, function(profile) saved = profile.Data.tycoon end)
		check("a used plate mended by leaving the game", left == 0 and saved and saved.goods.plate == 0, `took {20 - left}, saved plates {saved and saved.goods.plate}, rounds {saved and saved.goods.round}`)
		go(press()) task.wait(1.8)
		check("a used plate mended by going home", (st.goods.plate or 0) == 0, `on the shelf {st.goods.plate}`)
	end,
	bigger = function()
		if T.state(player).run > 0 then T.reset(player) task.wait(1) end -- (the crew steps went bigger already)
		buyAll(26)
		C:Earn(player.UserId, 400000)
		local ok = T.goBigger(player)
		C:Earn(player.UserId, 5000)
		local id = Economy.offers(T.state(player).owned, T.state(player).run)[1]
		local _, price = Economy.offer(id, {}, 1)
		C:Earn(player.UserId, price)
		local bought, why = T.buy(player, id) -- while it still burns
		task.wait(4)
		local plot = T.plot(player)
		local missing = {}
		for item in T.state(player).owned do
			if not (plot.Purchases and plot.Purchases:FindFirstChild(item)) then table.insert(missing, item) end
		end
		check("a room bought while the old base burns", ok and bought and #missing == 0, `{id} bought {bought} {why}, missing on the plot {#missing}`)
	end,
	bigger2 = function()
		local st = T.state(player)
		local run = st.run
		local ok = T.goBigger(player)
		check("Go Bigger twice", not ok and T.state(player).run == run, `run {run}`)
	end,
	plotless = function()
		local name = player:GetAttribute("Plot")
		local st = T.state(player)
		player:SetAttribute("Plot", nil)
		task.wait(0.3)
		local box0 = st.box
		local cash0 = C:Get(player.UserId)
		HE.fire("banked", "AbusePlotless", player, 3000)
		task.wait(2.2)
		check("nobody's plot: no shield, no box, nothing waiting", not player:GetAttribute("NewPlayer") and st.box == box0 and not Haul.pending(player), `new {player:GetAttribute("NewPlayer")}, box {st.box - box0}, cash {C:Get(player.UserId) - cash0}`)
		player:SetAttribute("Plot", name)
		task.wait(1)
		check("a plot that comes free later stands at once", T.plot(player) ~= nil and T.plot(player):GetAttribute("Owner") == player.UserId, tostring(T.plot(player)))
	end,
	blocked = function()
		local at = PB.marker(T.plot(player), "CarDrop")
		local car = RS.Vehicles.Cars.Hatch:Clone()
		car:SetAttribute("Owner", 1) -- somebody else
		for _, d in car:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true end end
		car:PivotTo(CFrame.new(at.Position + Vector3.new(0, 3, 0)))
		car.Parent = workspace.PlayerCars
		game:GetService("CollectionService"):AddTag(car, "PlayerCar")
		task.wait(8)
		local early = car.Parent ~= nil
		until_(14, function() return car.Parent == nil end)
		check("a car parked on somebody's drop for good", early and car.Parent == nil, `there after 8 s {early}, after 22 s {car.Parent ~= nil}`)
		if car.Parent then car:Destroy() end
	end,
	shield = function()
		local st = T.state(player)
		local crew = Instance.new("Model") crew:SetAttribute("CrewOwner", -77) crew:SetAttribute("Faction", "Crew")
		player:SetAttribute("NewPlayer", true)
		local shut = Rivals.shielded(player, crew) and Rivals.shielded(crew, player)
		player:SetAttribute("NewPlayer", nil)
		check("a shielded player's side in a fight with another's", shut and not Rivals.shielded(player, crew), tostring(shut))
	end,
	numbers = function()
		local cash = C:Get(player.UserId)
		for _, n in { 0 / 0, math.huge, -math.huge, -5, "5", {} } do pcall(T.pay, player, n) pcall(C.Spend, C, player.UserId, n) end
		local now = C:Get(player.UserId)
		check("broken numbers as money", now >= cash and now - cash < T.income(player) * 10 + 1, `${now - cash}`)
	end,
	guns = function() -- the weapon crate's climbing price; nothing in here yields, so the sums are exact
		local G = require(SSS.Gacha.GachaService)
		local Config = require(RS.Gacha.Config)
		local Hooks = require(SSS.Admin.Hooks)
		local cash = player.leaderstats.Cash
		local function paid() return Gateway.get(player).Data.gachaPaidRolls end
		local function gift(results) local sum = 0 for _, r in results do sum += r.cash end return sum end
		local n = paid()
		cash.Value = Config.rollPrice(n, 1) - 1
		local short = G.roll(player, 1, "Standard")
		check("a roll one dollar short", not short and paid() == n and cash.Value == Config.rollPrice(n, 1) - 1, `{short}`)
		cash.Value = Config.rollPrice(n, 10)
		local ok, results = G.roll(player, 10, "Standard")
		check("ten rolls take their price and make the next dearer", ok and cash.Value == gift(results) and paid() == n + 10
			and player:GetAttribute("GachaPrice") == Config.rollPrice(n + 10, 1), `left {cash.Value}, next {player:GetAttribute("GachaPrice")}`)
		n = paid()
		cash.Value = Config.rollPrice(n, 1)
		local yes = 0
		for _ = 1, 40 do if G.roll(player, 1, "Standard") then yes += 1 end end
		check("forty rolls in one frame with the cash for one", yes == 1 and cash.Value >= 0 and paid() == n + 1, `{yes} yes, {cash.Value} left`)
		n = paid()
		G.grantFreeRolls(player, 1)
		cash.Value = 0
		local free, got = G.roll(player, 1, "Standard")
		check("a free roll costs nothing and climbs nothing", free and paid() == n and cash.Value == gift(got), `paid {n} then {paid()}`)
		local give = Hooks.giveWeapon
		Hooks.giveWeapon = function() return false, "weapons not loaded yet" end
		cash.Value = Config.rollPrice(n, 1)
		G.roll(player, 1, "Standard")
		Hooks.giveWeapon = give
		check("a roll that gives nothing gives its price and its step back", cash.Value == Config.rollPrice(n, 1) and paid() == n, `{cash.Value}, paid {paid()}`)
	end,
	crew = function() -- who works stays at work, and the first roll is given once (2026-12-24)
		local R = require(SSS.Crew.RosterService)
		local function jobs() return T.state(player).jobs end
		local function slot1() return string.split(player:GetAttribute("CrewSlots"), ",")[1] end
		local function body(key)
			for _, m in workspace.Enemies:GetChildren() do
				if m:GetAttribute("CrewOwner") == player.UserId and m:GetAttribute("CrewKey") == key then return m end
			end
			return nil
		end
		local function alone() for key in table.clone(R.roster(player)) do R.manage(player, "fire", key) end end
		-- the free roll
		alone()
		T.reset(player)
		until_(3, function() return player:GetAttribute("CrewFreeRolls") >= 1 end)
		check("a new player's goal is the free crate", player:GetAttribute("TycoonGoal") == "roll" and player:GetAttribute("CrewFreeRolls") == 1, `{player:GetAttribute("TycoonGoal")}, {player:GetAttribute("CrewFreeRolls")} free`)
		local ok, got = R.roll(player, 1, "Standard")
		R.manage(player, "fire", ok and got[1].key)
		task.wait(2)
		check("roll the first one, fire them, hope for another free roll", ok and player:GetAttribute("CrewFreeRolls") == 0 and next(R.roster(player)) == nil, `{player:GetAttribute("CrewFreeRolls")} free, goal {player:GetAttribute("TycoonGoal")}`)
		R.holdBack(player, false)
		-- two at work, nobody along
		R.adminGive(player, "Ace")
		R.adminGive(player, "Sparky")
		buyAll(4)
		T.mark(player, "scrap")
		buyAll(5)
		T.assign(player, "PowerPress", "Ace")
		T.assign(player, "LoaderSpot", "Sparky")
		task.wait(2)
		local function working(what)
			local j = jobs()
			check(what, j.PowerPress == "Ace" and j.LoaderSpot == "Sparky" and slot1() == "" and not body("Ace") and not body("Sparky"),
				`press {j.PowerPress}, loader {j.LoaderSpot}, slot 1 "{slot1()}", out {body("Ace")} {body("Sparky")}`)
		end
		check("the ride takes nobody along by itself", player:GetAttribute("TycoonGoal") == "ride" and player:GetAttribute("CrewGuest") == nil, `{player:GetAttribute("TycoonGoal")}, guest {player:GetAttribute("CrewGuest")}`)
		working("put to work, they stay there")
		local st = T.state(player)
		st.loaded = false -- (a rejoin: the crew loads before the tycoon)
		R.refresh(player)
		st.loaded = true
		R.refresh(player)
		task.wait(1)
		working("after a rejoin they are still there")
		-- training
		C:Earn(player.UserId, 1e6)
		local trains, why = R.manage(player, "train", "Ace")
		task.wait(1)
		check("training does not put a worker beside the player", trains and slot1() == "", `{why}, slot 1 "{slot1()}"`)
		R.manage(player, "rush")
		task.wait(1.5)
		working("back from training, back at the post")
		-- the one on loan, and COME WITH ME beside them
		R.setGuest(player, "BabaYaga", 10)
		until_(4, function() return body("BabaYaga") end)
		T.bring(player, "PowerPress")
		until_(4, function() return body("Ace") end)
		check("COME WITH ME while a Legendary is on loan", body("Ace") and body("BabaYaga") and jobs().PowerPress ~= "Ace", `Ace {body("Ace")}, on loan {body("BabaYaga")}`)
		T.assign(player, "PowerPress", "Ace")
		R.setGuest(player, nil)
		task.wait(2)
		working("back to work, the loan over")
		-- Go Bigger
		buyAll(26)
		C:Earn(player.UserId, 400000)
		local before = table.clone(jobs())
		T.goBigger(player)
		task.wait(3.5)
		check("Go Bigger: the workers wait for their posts", slot1() == "" and next(jobs()) == nil, `slot 1 "{slot1()}"`)
		buyAll(8)
		task.wait(1)
		check("and take the same ones again", jobs().PowerPress == before.PowerPress and jobs().LoaderSpot == before.LoaderSpot, `press {jobs().PowerPress}, loader {jobs().LoaderSpot}`)
	end,
	mates = function() -- the crew beside the player: orders before registers, the bag on a new body, the pick-up (2026-12-24)
		local R = require(SSS.Crew.RosterService)
		local Crew = require(SSS.Crew.CrewService)
		local Robbery = require(SSS.Crew.CrewRobbery)
		local Tactics = require(SSS.Crew.CrewTactics)
		local Bags = require(SSS.Heist.Services.CrewBags)
		local Revive = require(SSS.Crew.PlayerRevive)
		for key in table.clone(R.roster(player)) do R.manage(player, "fire", key) end
		go(plan(252, 1, 7))
		R.adminGive(player, "Ace")
		for id, key in table.clone(T.state(player).jobs) do if key == "Ace" then T.bring(player, id) end end -- (an empty post took them)
		R.refresh(player)
		local function mate() local m = (Crew.crews[player] or {})[1] return m and m.ai and not m.ai.destroyed and m or nil end
		until_(6, mate)
		local m = mate()
		if not m then return check("a crew member beside the player", false, player:GetAttribute("CrewSlots")) end
		local function job() return { object = {}, phase = "rob", untilAt = os.clock() + 99 } end
		m.rob = job()
		Tactics.ordersOf(player).hold = root().Position
		check("HOLD goes before the register", Robbery.step(m, m.ai, os.clock()) == false and m.rob == nil, tostring(m.rob))
		Tactics.ordersOf(player).hold = nil
		m.rob = job()
		Tactics.ordersOf(player).regroupUntil = os.clock() + 5
		check("REGROUP goes before the register", Robbery.step(m, m.ai, os.clock()) == false and m.rob == nil, tostring(m.rob))
		Tactics.ordersOf(player).regroupUntil = nil
		-- a new weapon is a new body: the bag stays
		local bank = { GetState = function() return "Active" end, GetRunId = function() return 1 end, IsParticipant = function() return true end,
			GetDuffelCap = function() return 4000 end, GetBaseDuffelCap = function() return 1000 end }
		Bags.add(player, bank, 1, 300)
		local had, was = Bags.bag(player, 1), m.ai.character
		m.spawnedGear = "something else"
		R.refresh(player)
		until_(4, function() return mate() and mate().ai.character ~= was end)
		check("another weapon in the hand, the bag still on the back", had > 0 and mate() and mate().ai.character ~= was and Bags.bag(player, 1) == had, `{had} then {Bags.bag(player, 1)}`)
		Bags.take(player, 1)
		-- downed out in the street (the plot's shield lets nobody fall at home), the crew behind a wall
		away()
		until_(5, function() return not player.Character:FindFirstChildOfClass("ForceField") end)
		task.wait(0.5)
		m = mate()
		local here = root().Position
		local wall = Instance.new("Part")
		wall.Name, wall.Anchored, wall.Size = "AbuseWall", true, Vector3.new(44, 16, 2)
		wall.Position = here + Vector3.new(0, 2, 12)
		wall.Parent = workspace
		task.wait(1) -- (the paths know it)
		m.ai.character:PivotTo(CFrame.new(here + Vector3.new(0, 1, 24)))
		m.rob = job()
		local human = player.Character:FindFirstChildOfClass("Humanoid")
		human:TakeDamage(Revive.absorb(human, human.Health + 50))
		task.wait(0.3)
		local t0, down, widest = os.clock(), Revive.isDowned(player), 0
		until_(19, function()
			local a = mate()
			if a then widest = math.max(widest, math.abs(a.ai.rootPart.Position.X - here.X)) end
			return not Revive.isDowned(player)
		end)
		wall:Destroy()
		check("picked up from behind a wall, no register emptied on the way", down and human.Health > 1 and mate() and mate().rob == nil,
			`downed {down}, up after {math.floor((os.clock() - t0) * 10) / 10} s, health {math.floor(human.Health)}, went {math.floor(widest)} studs round`)
	end,
	abort = function() -- walked out of the first robbery, then died somewhere else: the opening goes on (2026-12-24)
		local function dieAndCome()
			player.Character:FindFirstChildOfClass("Humanoid").Health = 0
			task.wait(1)
			local goal = player:GetAttribute("TycoonGoal")
			until_(20, function() return root() ~= nil and player.Character:FindFirstChildOfClass("Humanoid").Health > 0 end)
			task.wait(1)
			return goal
		end
		T.reset(player)
		task.wait(0.5)
		for _, mark in { "crate", "mate", "scrap", "car" } do T.mark(player, mark) end
		buyAll(require(RS.Tycoon.Opening).ROBBERY_AT)
		local begun = until_(3, function() return player:GetAttribute("TycoonGoal") == "robbery" end)
		HE.fire("started", "Bank", player)
		player:SetAttribute("InHeist", "Bank")
		task.wait(1.5)
		player:SetAttribute("InHeist", nil)
		task.wait(1.5)
		local after = dieAndCome()
		check("walked out of the robbery, died in the street", begun and after == "robbery", `begun {begun}, goal {after}`)
	end,
}
workspace:SetAttribute("Abuse", "running")
for name in string.gmatch(workspace:GetAttribute("AbuseSteps") or "split xp arrest death tip goods bigger bigger2 plotless blocked shield numbers guns crew mates abort", "%S+") do
	local ok, err = pcall(steps[name])
	if not ok then check(name, false, "error " .. tostring(err)) end
end
workspace:SetAttribute("Abuse", "done\n" .. table.concat(out, "\n"))

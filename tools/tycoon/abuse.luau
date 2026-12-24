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
}
workspace:SetAttribute("Abuse", "running")
for name in string.gmatch(workspace:GetAttribute("AbuseSteps") or "split xp arrest death tip goods bigger bigger2 plotless blocked shield numbers guns", "%S+") do
	local ok, err = pcall(steps[name])
	if not ok then check(name, false, "error " .. tostring(err)) end
end
workspace:SetAttribute("Abuse", "done\n" .. table.concat(out, "\n"))

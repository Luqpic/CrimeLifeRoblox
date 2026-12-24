--!strict
-- The tycoon's one owner of state, money and saving (2026-12-23, vault 85 Tycoon Mechanism). Everything else asks it:
-- buying, income, the cash box, crew at their posts, heat from loot, the opening's marks, Go Bigger.
--
-- Money: leaderstats.Cash through CurrencyService only. At home the income goes straight to Cash; while the owner is away
-- it waits in the cash box (ten minutes of income, twenty with the bigger one; then it stops) and is paid the moment they
-- step on their plot. Offline: half the rate for up to two hours, paid the same way.
-- Replicated: the plot's attributes (PlotBuild) and on the player IncomePerSec, IncomeBase (without heat), TycoonRun,
-- TycoonCount, TycoonMarks, CashBox, CashBoxCap, AtHome.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Catalog = require(ReplicatedStorage.Tycoon.Catalog)
local CrewConfig = require(ReplicatedStorage.Crew.Config)
local Economy = require(ReplicatedStorage.Tycoon.Economy)
local Goods = require(ReplicatedStorage.Tycoon.Goods)
local CurrencyService = require(ServerScriptService.PlayerData.CurrencyService)
local PlotBuild = require(script.Parent.PlotBuild)
local ProfileGateway = require(ServerScriptService.Persistence.Scripts.ProfileGateway) :: any
local RosterService = require(ServerScriptService.Crew.RosterService)

local Remotes = ReplicatedStorage.Tycoon.Remotes

local TycoonService = {}

type Set = { [string]: boolean }
export type State = {
	owned: Set,
	jobs: { [string]: string },
	was: { [string]: string }, -- who worked where before a Go Bigger, until that post stands again
	marks: Set,
	goods: { [string]: number }, -- on the shelves (Tycoon.Goods)
	kit: { [string]: number }, -- out with the player; saved as if it lay on the shelves ...
	opened: { [string]: boolean }, -- ... but not what is used already (leaving the game must not mend a plate)
	loan: number?, -- s the opening's Legendary still walks along; nil: never came yet (OpeningService)
	run: number,
	box: number,
	offline: number, -- how much of the box was earned while they were gone
	hotUntil: number, -- workspace server time
	handUntil: number, -- os.clock(): the owner works a machine beside their crew until then
	fraction: number, -- the cents left over from the last second
	home: boolean,
	loaded: boolean, -- false until the save has arrived; nothing is saved before that
}

local states: { [Player]: State } = {}

local function signal(): (BindableEvent, RBXScriptSignal)
	local e = Instance.new("BindableEvent")
	return e, e.Event
end
local stand: (Player) -> ()
local boughtEvent, bought = signal()
local markedEvent, marked = signal()
local loadedEvent, loaded = signal()
local biggerEvent, wentBigger = signal()
TycoonService.bought = bought -- (player, id, count)
TycoonService.marked = marked -- (player, name)
TycoonService.loaded = loaded -- (player)
TycoonService.wentBigger = wentBigger -- (player, run)

local function blank(): State
	return { owned = {}, jobs = {}, was = {}, marks = {}, goods = {}, kit = {}, opened = {}, run = 0, box = 0, offline = 0, hotUntil = 0, handUntil = 0, fraction = 0,
		home = false, loaded = false }
end

local function count(set: Set): number
	local n = 0
	for _, has in set do
		n += if has then 1 else 0
	end
	return n
end
TycoonService.count = count

local function list(set: Set): string
	local names = {}
	for name, has in set do
		if has then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return table.concat(names, ",")
end

local function plotName(player: Player): string?
	local name = player:GetAttribute("Plot")
	return if typeof(name) == "string" then name else nil
end

function TycoonService.plot(player: Player): Model?
	local name = plotName(player)
	return name and PlotBuild.get(name)
end

function TycoonService.ownerOf(plot: Instance): Player?
	local id = plot:GetAttribute("Owner")
	return if typeof(id) == "number" then Players:GetPlayerByUserId(id) else nil
end

function TycoonService.state(player: Player): State?
	return states[player]
end

-- ===== Pure halves, tested alone =====

-- A save as it may be used: only ids that exist, only workers who are still in the roster and whose post stands.
function TycoonService._restore(saved: any, roster: { [string]: any }): State
	local state = blank()
	if typeof(saved) ~= "table" then
		return state
	end
	local function number(value: any, most: number): number
		local n = tonumber(value) or 0
		return if n == n then math.clamp(n, 0, most) else 0
	end
	for id, has in (if typeof(saved.owned) == "table" then saved.owned else {}) :: any do
		if has == true and Catalog.byId[id] then
			state.owned[id] = true
		end
	end
	for id, key in (if typeof(saved.jobs) == "table" then saved.jobs else {}) :: any do
		if state.owned[id] and Catalog.byId[id].post and typeof(key) == "string" and roster[key] then
			state.jobs[id] = key
		end
	end
	for id, key in (if typeof(saved.was) == "table" then saved.was else {}) :: any do
		if not state.owned[id] and Catalog.byId[id] and Catalog.byId[id].post and typeof(key) == "string" and roster[key] then
			state.was[id] = key
		end
	end
	for name, has in (if typeof(saved.marks) == "table" then saved.marks else {}) :: any do
		if has == true and typeof(name) == "string" and #name <= 20 then
			state.marks[name] = true
		end
	end
	for id, n in (if typeof(saved.goods) == "table" then saved.goods else {}) :: any do
		if Goods.byId[id] then
			state.goods[id] = math.floor(number(n, Goods.cap(state.owned)))
		end
	end
	state.run = math.floor(number(saved.run, 50))
	state.box = number(saved.box, 1e12)
	state.loan = if saved.loan ~= nil then number(saved.loan, 3600) else nil
	return state
end

-- May this be bought now? `home` = the buyer stands on their own plot.
function TycoonService._check(state: { owned: Set, run: number? }, cash: number, home: boolean, id: unknown): (boolean, string)
	if typeof(id) ~= "string" or not table.find(Economy.offers(state.owned, state.run), id) then
		return false, "Not for sale yet."
	end
	if not home then
		return false, "Buy it at your base."
	end
	local _, price = Economy.offer(id, state.owned, state.run)
	if cash < price then
		return false, "Not enough cash."
	end
	return true, ""
end

local function worth(roster: { [string]: any }, key: string, postId: string): number
	local character = CrewConfig.byKey[key]
	return Economy.quality(character.rarity, roster[key].stars, CrewConfig.TRADES[key] == Catalog.byId[postId].trade)
end

-- Who works where: a member who walks with the player or trains leaves their post, then every empty post takes the best
-- free member for it.
function TycoonService._staff(owned: Set, jobs: { [string]: string }, roster: { [string]: any }, slots: { string }, trainKey: string): { [string]: string }
	local out: { [string]: string } = {}
	local taken: { [string]: boolean } = { [trainKey] = true }
	for _, key in slots do
		taken[key] = true
	end
	for _, id in Catalog.POSTS do
		local key = jobs[id]
		if owned[id] and key and roster[key] and not taken[key] then
			out[id] = key
			taken[key] = true
		end
	end
	for _, id in Catalog.POSTS do
		if owned[id] and not out[id] then
			local best, bestWorth = nil :: string?, 0
			for key in roster do
				if not taken[key] and CrewConfig.byKey[key] then
					local w = worth(roster, key, id)
					if w > bestWorth or (w == bestWorth and best and key < best) then
						best, bestWorth = key, w
					end
				end
			end
			if best then
				out[id] = best
				taken[best] = true
			end
		end
	end
	return out
end

-- ===== Saving and publishing =====

local function save(player: Player, state: State)
	if not state.loaded then
		return
	end
	ProfileGateway.mirror(player, function(profile)
		profile.Data.tycoon = { owned = table.clone(state.owned), jobs = table.clone(state.jobs), was = table.clone(state.was), marks = table.clone(state.marks),
			goods = Goods.total(state.goods, state.kit, state.opened), run = state.run, box = math.floor(state.box),
			loan = state.loan and math.floor(state.loan), left = os.time() }
	end)
end
function TycoonService.save(player: Player)
	local state = states[player]
	if state then
		save(player, state)
	end
end

local function set(instance: Instance, name: string, value: any)
	if instance:GetAttribute(name) ~= value then
		instance:SetAttribute(name, value)
	end
end

local function qualities(player: Player, state: State): { number }
	local roster = RosterService.roster(player) or {}
	local out = {}
	for id, key in state.jobs do
		if state.owned[id] and roster[key] then
			table.insert(out, worth(roster, key, id))
		end
	end
	return out
end

-- Dollars a second without heat: what every "minutes of income" in the city is counted in.
function TycoonService.income(player: Player): number
	local state = states[player]
	return if state then Economy.income(state.owned, qualities(player, state), false, state.run) else 0
end

function TycoonService.isHot(player: Player): boolean
	local state = states[player]
	return state ~= nil and state.hotUntil > workspace:GetServerTimeNow()
end

local function publish(player: Player, state: State)
	local base = TycoonService.income(player)
	local now = base * (if TycoonService.isHot(player) then Economy.HOT else 1) * (if state.handUntil > os.clock() then Economy.HAND else 1)
	set(player, "IncomeBase", base)
	set(player, "IncomePerSec", now)
	set(player, "TycoonRun", state.run)
	set(player, "TycoonCount", count(state.owned))
	set(player, "TycoonMarks", list(state.marks))
	set(player, "CashBox", math.floor(state.box))
	set(player, "CashBoxCap", Economy.boxCap(state.owned, base))
	local plot = TycoonService.plot(player)
	if plot then
		local names = {}
		for _, buy in Catalog.BUYS do
			if state.owned[buy.id] then
				table.insert(names, buy.id)
			end
		end
		set(plot, "Owned", table.concat(names, ","))
		set(plot, "Jobs", HttpService:JSONEncode(state.jobs))
		set(plot, "Goods", HttpService:JSONEncode(state.goods))
		set(plot, "HotUntil", state.hotUntil)
		set(plot, "Run", state.run)
	end
end

function TycoonService.publish(player: Player)
	local state = states[player]
	if state then
		publish(player, state)
	end
end

RosterService.staff = function(player, roster, slots, trainKey)
	local state = states[player]
	if not (state and state.loaded) then
		return if typeof(player) == "Instance" then nil else {} -- (nil: ask again once the save is here)
	end
	-- (a post bought again goes to whoever had it before the Go Bigger)
	for id, key in state.was do
		if state.owned[id] or not roster[key] then
			state.was[id] = nil
			local busy = state.jobs[id] ~= nil
			for _, who in state.jobs do
				busy = busy or who == key
			end
			if not busy then
				state.jobs[id] = key
			end
		end
	end
	state.jobs = TycoonService._staff(state.owned, state.jobs, roster, slots, trainKey)
	-- who does not come along by themselves: at a post, waiting for theirs to stand again, or away training
	local atWork = { [trainKey] = true }
	for _, set in { state.jobs, state.was } do
		for _, key in set do
			atWork[key] = true
		end
	end
	task.defer(function()
		if states[player] == state then
			publish(player, state)
			save(player, state)
		end
	end)
	return atWork
end

-- Put `key` at post `id`: out of their slot or their old post; whoever stood there is free.
function TycoonService.assign(player: Player, id: unknown, key: unknown): (boolean, string)
	local state = states[player]
	if not (state and state.loaded) then
		return false, "Still loading. Try again in a moment."
	end
	local buy = typeof(id) == "string" and Catalog.byId[id]
	if not (buy and buy.post and state.owned[buy.id]) then
		return false, "Nobody works there."
	end
	if typeof(key) ~= "string" or not RosterService.release(player, key) then
		return false, "They can't work right now."
	end
	for post, who in state.jobs do
		if who == key then
			state.jobs[post] = nil
		end
	end
	state.jobs[buy.id] = key
	RosterService.refresh(player)
	return true, `{CrewConfig.byKey[key].name} works the {buy.label}.`
end

-- "Come with me": whoever works at post `id` walks with the player, in the first free place or in the last one, whose
-- member takes the post.
function TycoonService.bring(player: Player, id: unknown): (boolean, string)
	local state = states[player]
	local post = typeof(id) == "string" and id or ""
	local key = state and state.jobs[post]
	if not (state and key) then
		return false, "Nobody works there."
	end
	local slot, other = RosterService.place(player)
	if not slot then
		return false, "No place with you is open yet."
	end
	local spot = PlotBuild.spot(TycoonService.plot(player), post)
	if spot then
		RosterService.land(player, key, spot.Position) -- (they come from their machine)
	end
	local ok, why = RosterService.manage(player, "swap", slot, key)
	if not ok then
		return false, why
	end
	if other then
		TycoonService.assign(player, post, other)
	end
	return true, `{CrewConfig.byKey[key].name} walks with you.`
end

-- ===== Buying =====

local function characterRoot(player: Player): BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

function TycoonService.isHome(player: Player): boolean
	local name, root = plotName(player), characterRoot(player)
	return name ~= nil and root ~= nil and PlotBuild.contains(name, root.Position)
end

local buys = 0
-- Taking the cash and owning the thing happen without a yield between them: a second press finds it owned.
function TycoonService.buy(player: Player, id: unknown): (boolean, string)
	local state = states[player]
	local plot = TycoonService.plot(player)
	if not (state and state.loaded and plot) then
		return false, "Still loading. Try again in a moment."
	end
	local ok, why = TycoonService._check(state, CurrencyService:Get(player.UserId), TycoonService.isHome(player), id)
	if not ok then
		return false, why
	end
	if id == "GoBigger" then
		return TycoonService.goBigger(player)
	end
	local ids, price, label = Economy.offer(id :: string, state.owned, state.run)
	if not ids or not CurrencyService:Spend(player.UserId, price) then
		return false, "Not enough cash."
	end
	for _, item in ids do
		state.owned[item] = true
	end
	save(player, state)
	buys += 1
	plot:SetAttribute("LastBuy", `{table.concat(ids, ",")}|{buys}`) -- (TycoonFX: these drop in; what a save brings does not)
	for _, item in ids do
		PlotBuild.add(plot, item)
	end
	RosterService.refresh(player) -- (a new post may take somebody)
	publish(player, state)
	local total = count(state.owned)
	for _, item in ids do
		boughtEvent:Fire(player, item, total)
	end
	return true, label
end

-- Burn it for the insurance and come back larger: income twice as high for good, everything on the plot gone, cash gone.
-- Crew, cars, guns, skins, turfs and rank stay. One free recruit roll.
function TycoonService.goBigger(player: Player): (boolean, string)
	local state = states[player]
	local name = plotName(player)
	if not (state and name) or not table.find(Economy.offers(state.owned, state.run), "GoBigger") then
		return false, "Buy everything first."
	end
	if not CurrencyService:Spend(player.UserId, Catalog.GO_BIGGER) then
		return false, "Not enough cash."
	end
	CurrencyService:Spend(player.UserId, CurrencyService:Get(player.UserId))
	state.run += 1
	state.was = table.clone(state.jobs) -- (they wait for their post; they all came along and left the new ones empty)
	state.owned, state.jobs, state.goods, state.kit, state.opened = {}, {}, {}, {}, {}
	state.box, state.offline, state.hotUntil, state.fraction = 0, 0, 0, 0
	save(player, state)
	Remotes.Beat:FireAllClients("bigger", player.UserId, state.run)
	task.delay(2.2, function() -- (the fire is on the screen by then)
		if states[player] == state and player.Parent then
			PlotBuild.build(name, player)
			stand(player) -- (what was bought while it still burnt)
			RosterService.refresh(player)
			biggerEvent:Fire(player, state.run)
		end
	end)
	RosterService.grantFreeRolls(player, 1)
	publish(player, state)
	return true, "GO BIGGER"
end

-- ===== Loot, hands and marks =====

-- One load of loot in the machines: x3 for four minutes (`seconds`: a smaller one).
function TycoonService.addHeat(player: Player, seconds: number?)
	local state = states[player]
	if state then
		state.hotUntil = Economy.heat(workspace:GetServerTimeNow(), state.hotUntil, state.owned.LootShelves == true, seconds)
		publish(player, state)
	end
end

-- The player just worked a machine by hand: half as much again for a few seconds.
function TycoonService.hand(player: Player)
	local state = states[player]
	if state then
		state.handUntil = os.clock() + 6
		publish(player, state)
	end
end

-- True the first time.
function TycoonService.mark(player: Player, name: string): boolean
	local state = states[player]
	if not state or not state.loaded or state.marks[name] then
		return false
	end
	state.marks[name] = true
	save(player, state)
	publish(player, state)
	markedEvent:Fire(player, name)
	return true
end

function TycoonService.has(player: Player, name: string): boolean
	local state = states[player]
	return state ~= nil and state.marks[name] == true
end

function TycoonService.pay(player: Player, amount: number)
	CurrencyService:Earn(player.UserId, amount)
end

-- ===== Life of a plot =====

function stand(player: Player)
	local name, state = plotName(player), states[player]
	if not (name and state) then
		return
	end
	local plot = PlotBuild.get(name)
	if not plot or plot:GetAttribute("Owner") ~= player.UserId then
		plot = PlotBuild.build(name, player)
	end
	if state.loaded then
		for _, buy in Catalog.BUYS do
			if state.owned[buy.id] then
				PlotBuild.add(plot :: Model, buy.id)
			end
		end
		publish(player, state)
	end
end

ProfileGateway.registerHydrator(function(player: Player, profile)
	local data = profile.Data
	local state = TycoonService._restore(data.tycoon, if typeof(data.crewRoster) == "table" then data.crewRoster else {})
	state.loaded = true
	states[player] = state
	local left = typeof(data.tycoon) == "table" and tonumber(data.tycoon.left) or 0
	-- after every service has its part: the roster decides the workers, the workers the rate
	task.defer(function()
		if states[player] ~= state then
			return
		end
		RosterService.refresh(player)
		if left and left > 0 then
			state.offline = Economy.offline(os.time() - left, TycoonService.income(player))
			state.box += state.offline
		end
		stand(player)
		loadedEvent:Fire(player)
	end)
end)

local function onPlayer(player: Player)
	if not states[player] then
		states[player] = blank()
	end
	player:GetAttributeChangedSignal("Plot"):Connect(function()
		stand(player)
		-- a plot after their save arrived: they had joined with every plot taken, and one is free now
		local state = states[player]
		if state and state.loaded and plotName(player) then
			loadedEvent:Fire(player)
			Remotes.Beat:FireClient(player, "base")
		end
	end)
	stand(player)
end

Players.PlayerRemoving:Connect(function(player)
	local name = plotName(player)
	states[player] = nil
	-- (only while it is still theirs: PlotService may have handed the plate on already)
	local plot = name and PlotBuild.get(name)
	if name and plot and plot:GetAttribute("Owner") == player.UserId then
		PlotBuild.clear(name)
	end
end)

-- Everything gone, as for somebody who never played: the admin panel's resetTycoon.
function TycoonService.reset(player: Player)
	local name = plotName(player)
	local fresh = blank()
	fresh.loaded = true
	states[player] = fresh
	CurrencyService:Spend(player.UserId, CurrencyService:Get(player.UserId))
	save(player, fresh)
	if name then
		PlotBuild.build(name, player)
	end
	RosterService.refresh(player)
	publish(player, fresh)
	loadedEvent:Fire(player)
end

local function second(player: Player, state: State)
	local home = TycoonService.isHome(player)
	if characterRoot(player) then
		state.home = home
		set(player, "AtHome", home)
	end
	local base = TycoonService.income(player)
	local rate = base * (if TycoonService.isHot(player) then Economy.HOT else 1) * (if state.handUntil > os.clock() then Economy.HAND else 1)
	set(player, "IncomePerSec", rate)
	set(player, "IncomeBase", base)
	local whole = math.floor(rate + state.fraction)
	state.fraction = rate + state.fraction - whole
	if state.home then
		if state.box >= 1 then
			-- the box empties into the owner's pocket as they walk in
			local amount, offline = math.floor(state.box), state.offline
			state.box, state.offline = 0, 0
			TycoonService.pay(player, amount)
			if amount >= math.max(50, base * 5) then
				Remotes.Beat:FireClient(player, "box", amount, offline >= amount * 0.5)
			end
		end
		if whole > 0 then
			TycoonService.pay(player, whole)
		end
	else
		local cap = Economy.boxCap(state.owned, base)
		state.box = math.max(state.box, math.min(cap, state.box + whole)) -- (offline money may stand above the cap)
	end
	set(player, "CashBox", math.floor(state.box))
	set(player, "CashBoxCap", Economy.boxCap(state.owned, base))
end

function TycoonService.start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	task.spawn(function()
		local ticks = 0
		while true do
			task.wait(1)
			ticks += 1
			for player, state in states do
				if state.loaded and player.Parent and plotName(player) then
					second(player, state)
					if ticks % 5 == 0 then
						save(player, state)
					end
				end
			end
		end
	end)
end

return TycoonService

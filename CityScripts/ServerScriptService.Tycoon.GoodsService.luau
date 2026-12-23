--!strict
-- The goods on the shelves and in the pockets, and the runner (2026-12-23, ReplicatedStorage.Tycoon.Goods).
--   home with a load   one good on the emptiest shelf
--   off the plot       one of each comes along; back home whatever is unused lies on the shelf again (dying, leaving the
--                      game too: a kit is saved as part of the shelves, TycoonService)
--   plate              takes damage before the owner does      } PlayerRevive.kit, asked before every hit that counts
--   round              each of the crew gets up once by itself }
--   tip                one open robbery is marked and pays 25% more, once
-- The runner: whoever sits at the Radio Desk brings a small load every four minutes, every three with the van.
-- On the player: Kit ("plate,round,tip"), KitPlate (damage it still takes), TipPlace (a robbery's name).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CityConfig = require(ReplicatedStorage.CityMap.Config)
local Goods = require(ReplicatedStorage.Tycoon.Goods)
local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents)
local PlayerRevive = require(ServerScriptService.Crew.PlayerRevive)
local HaulService = require(script.Parent.HaulService)
local TycoonService = require(script.Parent.TycoonService)
local Remotes = ReplicatedStorage.Tycoon.Remotes

local GoodsService = {}
GoodsService.RUNNER_EVERY, GoodsService.RUNNER_VAN = 240, 180 -- s between two small loads
GoodsService.RUNNER_HEAT = 20 -- s of heat in one
GoodsService.SETTLE = 1 -- s over the line before it counts: nobody packs twice on the kerb

type Trip = {
	out: boolean, -- packed and away
	since: number?, -- os.clock() they crossed the line, until it counts
	plate: number, -- damage left in it
	shrugged: { [string]: boolean }, -- crew keys that got up on the round
	tip: string?, -- the marked robbery
	onTip: boolean, -- they are robbing it
	runner: number, -- s since the runner's last load
}
local trips: { [Player]: Trip } = {}
local rng = Random.new()

local function blank(): Trip
	return { out = false, since = nil, plate = 0, shrugged = {}, tip = nil, onTip = false, runner = 0 }
end

local function set(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function show(player: Player, trip: Trip, kit: { [string]: number })
	local names = {}
	for _, good in Goods.LIST do
		if (kit[good.id] or 0) > 0 then
			table.insert(names, good.id)
		end
	end
	set(player, "Kit", if #names > 0 then table.concat(names, ",") else nil)
	set(player, "KitPlate", if (kit.plate or 0) > 0 then trip.plate else nil)
	set(player, "TipPlace", if (kit.tip or 0) > 0 then trip.tip else nil)
end

-- An item is spent: out of the pocket for good.
local function spend(player: Player, id: string)
	local state, trip = TycoonService.state(player), trips[player]
	if state and trip and (state.kit[id] or 0) > 0 then
		state.kit[id], state.opened[id] = nil, nil
		show(player, trip, state.kit)
		TycoonService.save(player)
		Remotes.Beat:FireClient(player, "used", id)
	end
end

-- Used from now on: it does not lie on the shelf again, not even by leaving the game.
local function open(player: Player, state: TycoonService.State, id: string)
	if not state.opened[id] then
		state.opened[id] = true
		TycoonService.save(player)
	end
end

local function stateOf(place: string): string
	local states = ReplicatedStorage.HeistShared:FindFirstChild("LocationState")
	return tostring(states and states:GetAttribute(place .. "State") or "Idle") -- (nothing said yet: open)
end
local function openRobbery(): string?
	local open = {}
	for _, robbery in CityConfig.ROBBERIES do
		if stateOf(robbery.name) == "Idle" then
			table.insert(open, robbery.name)
		end
	end
	return if #open > 0 then open[rng:NextInteger(1, #open)] else nil
end

local function leave(player: Player, state: TycoonService.State, trip: Trip)
	trip.out = true
	table.clear(state.opened)
	local took = Goods.pack(state.goods, state.kit)
	if #took == 0 then
		return
	end
	trip.plate, trip.shrugged, trip.onTip = Goods.PLATE, {}, false
	trip.tip = if state.kit.tip then openRobbery() else nil
	show(player, trip, state.kit)
	TycoonService.publish(player)
	Remotes.Beat:FireClient(player, "kit", took, trip.tip)
end

-- Unused things lie on the shelf again; a plate that took a hit and a round somebody got up on are gone.
local function comeHome(player: Player, state: TycoonService.State, trip: Trip)
	trip.out = false
	for id, n in state.kit do
		if not state.opened[id] then
			state.goods[id] = (state.goods[id] or 0) + n
		end
	end
	table.clear(state.kit)
	table.clear(state.opened)
	trip.tip, trip.onTip = nil, false
	show(player, trip, state.kit)
	TycoonService.publish(player)
end

-- What is left of `dealt` after the kit (PlayerRevive.absorb asks first).
function GoodsService.soften(humanoid: Humanoid, dealt: number): number
	local character = humanoid.Parent
	if not character or dealt <= 0 or humanoid.Health <= 0 then
		return dealt
	end
	local player = Players:GetPlayerFromCharacter(character)
	if player then
		local state, trip = TycoonService.state(player), trips[player]
		if not (state and trip) or (state.kit.plate or 0) <= 0 or character:FindFirstChildOfClass("ForceField") then
			return dealt
		end
		local took = math.min(trip.plate, dealt)
		trip.plate -= took
		open(player, state, "plate")
		if trip.plate <= 0 then
			spend(player, "plate")
		else
			set(player, "KitPlate", trip.plate)
		end
		return dealt - took
	end
	local ownerId = character:GetAttribute("CrewOwner")
	local owner = if typeof(ownerId) == "number" then Players:GetPlayerByUserId(ownerId) else nil
	local state, trip = owner and TycoonService.state(owner), owner and trips[owner]
	local key = character:GetAttribute("CrewKey")
	if owner and state and trip and (state.kit.round or 0) > 0 and typeof(key) == "string" and dealt >= humanoid.Health and not trip.shrugged[key] then
		if next(trip.shrugged) == nil then
			Remotes.Beat:FireClient(owner, "used", "round")
			open(owner, state, "round")
		end
		trip.shrugged[key] = true
		humanoid.Health = math.max(humanoid.Health, humanoid.MaxHealth * 0.5)
		return 0
	end
	return dealt
end

local function make(player: Player)
	local state = TycoonService.state(player)
	local id = state and Goods.next(state.goods, state.kit, state.owned)
	if state and id then
		state.goods[id] = (state.goods[id] or 0) + 1
		TycoonService.publish(player)
		TycoonService.save(player)
		Remotes.Beat:FireClient(player, "good", id, TycoonService.mark(player, "good"))
	end
end

local function runner(player: Player, state: TycoonService.State, trip: Trip)
	local key = state.jobs.RadioDesk
	local plot = TycoonService.plot(player)
	if not (key and plot and state.owned.RadioDesk) then
		trip.runner = 0
		return
	end
	trip.runner += 0.5
	if trip.runner >= (if state.owned.RunnersVan then GoodsService.RUNNER_VAN else GoodsService.RUNNER_EVERY) then
		trip.runner = 0
		TycoonService.addHeat(player, GoodsService.RUNNER_HEAT)
		Remotes.Beat:FireAllClients("loot", plot.Name)
		if state.home then
			Remotes.Beat:FireClient(player, "say", key, "Small load in. It keeps the machines hot for a bit.")
		end
	end
end

local function step()
	for _, player in Players:GetPlayers() do
		local state = TycoonService.state(player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not (state and state.loaded and player:GetAttribute("Plot")) then
			continue
		end
		local trip = trips[player] or blank()
		trips[player] = trip
		runner(player, state, trip)
		if not root then
			continue
		end
		local away = not TycoonService.isHome(player)
		if away == trip.out then
			trip.since = nil
		else
			local since = trip.since or os.clock()
			trip.since = since
			if os.clock() - since >= GoodsService.SETTLE then
				trip.since = nil
				if away then
					leave(player, state, trip)
				else
					comeHome(player, state, trip)
				end
			end
		end
		-- the marked place closed before they got there, or nothing was open: another one
		if (state.kit.tip or 0) > 0 and not trip.onTip then
			local now = if trip.tip then stateOf(trip.tip) else "Sealed"
			if now == "Cooldown" or now == "Sealed" then
				trip.tip = openRobbery()
				show(player, trip, state.kit)
			end
		end
	end
end

function GoodsService.start()
	PlayerRevive.kit = GoodsService.soften
	HaulService.home:Connect(make)
	HaulService.tipFor = function(player: Player, location: string): number
		local trip = trips[player]
		if not (trip and trip.tip == location) then
			return 0
		end
		trip.tip, trip.onTip = nil, false
		spend(player, "tip")
		return Goods.TIP
	end
	local function forget(player: Player)
		trips[player] = nil
		for _, name in { "Kit", "KitPlate", "TipPlace" } do
			set(player, name, nil)
		end
	end
	TycoonService.loaded:Connect(forget)
	TycoonService.wentBigger:Connect(forget)
	Players.PlayerRemoving:Connect(function(player)
		trips[player] = nil
	end)
	HeistEvents.connect(function(kind: string, location: string, player: Player)
		local trip = trips[player]
		if trip and trip.tip == location and (kind == "started" or kind == "bag") then
			trip.onTip = true
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(step)
			if not ok then
				warn("[Tycoon] goods: " .. tostring(err))
			end
		end
	end)
end

return GoodsService

--!strict
-- Bringing it home (2026-12-23): a stolen car stopped on the drop is crushed for cash; a robbery paid half on the spot
-- (Heist.Services.Stash) and pays the rest, topped up to two minutes of the tycoon's income or more (Economy.haulSeconds),
-- once its robber stands at the press. Either way the machines run hot: x3 for four minutes. Dying or being arrested on the
-- way loses what was still to come. Somebody else's empty car does not block a drop for long.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Economy = require(ReplicatedStorage.Tycoon.Economy)
local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents)
local Vehicles = require(ReplicatedStorage.Vehicles.Catalog) :: any
local PlotBuild = require(script.Parent.PlotBuild)
local TycoonService = require(script.Parent.TycoonService)
local Remotes = ReplicatedStorage.Tycoon.Remotes

local HaulService = {}
HaulService.EVERY = 45 -- s between two cars
HaulService.CAR_SECONDS = 20 -- a car is worth this much income, never less than Economy.CAR_CASH
HaulService.CLEAR_AFTER = 15 -- s another player's empty car may stand on the drop

local homeEvent = Instance.new("BindableEvent")
HaulService.home = homeEvent.Event -- (player, "car" | "robbery")

type Bag = { amount: number, seconds: number, tip: number }
local pending: { [Player]: { Bag } } = {} -- robbed since the last time home (half of each bag is paid already)
local lastCar: { [Player]: number } = {}
local blocked: { [Instance]: { by: any, since: number } } = setmetatable({}, { __mode = "k" }) :: any

-- Set by GoodsService: the share a tip puts on top of a bag from `location`; asking spends it.
HaulService.tipFor = nil :: ((Player, string) -> number)?

function HaulService.pending(player: Player): boolean
	return pending[player] ~= nil
end

-- What waits at home for `bags`.
function HaulService.rest(incomePerSec: number, bags: { Bag }): number
	local total = 0
	for _, bag in bags do
		total += Economy.haulRest(incomePerSec, bag.amount, bag.seconds, bag.tip)
	end
	return total
end

local function lose(player: Player)
	local bags = pending[player]
	if bags then
		pending[player] = nil
		player:SetAttribute("HaulWaiting", nil)
		Remotes.Beat:FireClient(player, "lost", HaulService.rest(TycoonService.income(player), bags))
	end
end

function HaulService.carCounts(thief: number?, owner: number, onDrop: boolean, now: number, last: number): boolean
	return thief == owner and onDrop and now - last >= HaulService.EVERY
end

local function on(marker: BasePart?, at: Vector3, room: number): boolean
	if not marker then
		return false
	end
	local p = marker.CFrame:PointToObjectSpace(at)
	return math.abs(p.X) <= marker.Size.X / 2 + room and math.abs(p.Z) <= marker.Size.Z / 2 + room
end

local function crushCar(owner: Player, plot: Model, car: Model)
	lastCar[owner] = os.clock()
	for _, seat in car:GetDescendants() do
		if (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and seat.Occupant then
			seat.Occupant.Sit = false
			seat.Disabled = true
		end
	end
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	chassis.Anchored = true
	Remotes.Beat:FireAllClients("car", plot.Name, car) -- (each client keeps a copy for the crush)
	task.delay(0.35, function() -- (everybody out)
		car:Destroy()
	end)
	local cash = Economy.city(TycoonService.income(owner), HaulService.CAR_SECONDS, Economy.CAR_CASH)
	TycoonService.pay(owner, cash)
	TycoonService.addHeat(owner)
	Remotes.Beat:FireClient(owner, "haul", "car", cash)
	homeEvent:Fire(owner, "car")
end

-- Whether `car` has stood on `owner`'s drop long enough. Every owner asks about every car: only the one it blocks counts.
function HaulService._blocks(car: any, owner: any, standing: boolean, now: number): boolean
	local entry = blocked[car]
	if not standing then
		if entry and entry.by == owner then
			blocked[car] = nil
		end
		return false
	end
	if not entry or entry.by ~= owner then
		entry = { by = owner, since = now }
		blocked[car] = entry
	end
	return now - entry.since >= HaulService.CLEAR_AFTER
end

-- Parked on somebody's drop, nobody in it and not theirs: it goes back where it came from.
local function clearDrop(owner: Player, car: Instance, at: Vector3, dropAt: BasePart?)
	local driver = Vehicles.driverOf(car)
	local empty = driver ~= owner.UserId and on(dropAt, at, 8)
	for _, seat in if empty then car:GetChildren() else {} do
		if (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and (seat.Occupant or seat:GetAttribute("HopBy")) then
			empty = false
		end
	end
	if HaulService._blocks(car, owner, empty, os.clock()) then
		car:Destroy()
	end
end

local function step()
	for _, owner in Players:GetPlayers() do
		local plot = TycoonService.plot(owner)
		local root = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not (plot and root) then
			continue
		end
		local dropAt = PlotBuild.marker(plot, "CarDrop")
		for _, car in CollectionService:GetTagged("PlayerCar") do
			local thief = car:GetAttribute("Stolen")
			local chassis = car:FindFirstChild("Chassis")
			if chassis and chassis:IsA("BasePart") then
				clearDrop(owner, car, chassis.Position, dropAt)
			end
			if thief == owner.UserId and chassis and chassis:IsA("BasePart") and not car:GetAttribute("Wrecked")
				and chassis.AssemblyLinearVelocity.Magnitude < 4
				and HaulService.carCounts(thief, owner.UserId, on(dropAt, chassis.Position, 3), os.clock(), lastCar[owner] or -math.huge) then
				crushCar(owner, plot, car :: Model)
				break
			end
		end
		local bags = pending[owner]
		local press = PlotBuild.marker(plot, "LoadPoint")
		if bags and press and ((press.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude <= 26 then
			pending[owner] = nil
			owner:SetAttribute("HaulWaiting", nil)
			local more = HaulService.rest(TycoonService.income(owner), bags)
			if more > 0 then
				TycoonService.pay(owner, more)
			end
			TycoonService.addHeat(owner)
			Remotes.Beat:FireClient(owner, "haul", "robbery", more)
			Remotes.Beat:FireAllClients("loot", plot.Name)
			homeEvent:Fire(owner, "robbery")
		end
	end
end

function HaulService.start()
	HeistEvents.connect(function(kind, location, player, amount, before)
		-- (without a plot it was all paid on the spot)
		if (kind == "banked" or kind == "loot") and player:IsA("Player") and player:GetAttribute("Plot") then
			local dollars = math.max(0, math.floor(tonumber(amount) or 0))
			local bags = pending[player] or {}
			pending[player] = bags
			table.insert(bags, { amount = dollars, seconds = Economy.haulSeconds(dollars, before),
				tip = if HaulService.tipFor then HaulService.tipFor(player, location) else 0 })
			player:SetAttribute("HaulWaiting", true)
		end
	end)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Connect(function()
					lose(player)
				end)
			end
		end)
		-- a body taken away without dying (busted: Wanted.Arrests loads a new one at home) is no free ride home
		player.CharacterRemoving:Connect(function()
			lose(player)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		pending[player], lastCar[player] = nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local ok, err = pcall(step)
			if not ok then
				warn("[Tycoon] haul: " .. tostring(err))
			end
		end
	end)
end

return HaulService

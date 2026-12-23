--!strict
-- Bringing it home (2026-12-23): a stolen car stopped on the drop is crushed for cash; a robbery paid half on the spot
-- (Heist.Services.Stash) and pays the rest, topped up to two minutes of the tycoon's income, once its robber stands at the
-- press. Either way the machines run hot: x3 for four minutes. Dying on the way loses what was still to come.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Economy = require(ReplicatedStorage.Tycoon.Economy)
local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents)
local PlotBuild = require(script.Parent.PlotBuild)
local TycoonService = require(script.Parent.TycoonService)
local Remotes = ReplicatedStorage.Tycoon.Remotes

local HaulService = {}
HaulService.EVERY = 45 -- s between two cars
HaulService.CAR_SECONDS = 20 -- a car is worth this much income, never less than Economy.CAR_CASH

local homeEvent = Instance.new("BindableEvent")
HaulService.home = homeEvent.Event -- (player, "car" | "robbery")

local pending: { [Player]: number } = {} -- robbed since the last time home (the whole of it, half is paid already)
local tips: { [Player]: number } = {} -- the share on top of what waits (GoodsService)
local lastCar: { [Player]: number } = {}

function HaulService.pending(player: Player): number?
	return pending[player]
end

function HaulService.tip(player: Player, share: number)
	tips[player] = share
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
			if thief == owner.UserId and chassis and chassis:IsA("BasePart") and not car:GetAttribute("Wrecked")
				and chassis.AssemblyLinearVelocity.Magnitude < 4
				and HaulService.carCounts(thief, owner.UserId, on(dropAt, chassis.Position, 3), os.clock(), lastCar[owner] or -math.huge) then
				crushCar(owner, plot, car :: Model)
				break
			end
		end
		local banked = pending[owner]
		local press = PlotBuild.marker(plot, "LoadPoint")
		if banked and press and ((press.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude <= 26 then
			pending[owner] = nil
			owner:SetAttribute("HaulWaiting", nil)
			local more = Economy.haulRest(TycoonService.income(owner), banked, tips[owner])
			tips[owner] = nil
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
	HeistEvents.connect(function(kind, _, player, amount)
		if (kind == "banked" or kind == "loot") and player:IsA("Player") then
			pending[player] = (pending[player] or 0) + math.max(0, math.floor(tonumber(amount) or 0))
			player:SetAttribute("HaulWaiting", true)
		end
	end)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Connect(function()
					pending[player], tips[player] = nil, nil
					player:SetAttribute("HaulWaiting", nil)
				end)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		pending[player], tips[player], lastCar[player] = nil, nil, nil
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

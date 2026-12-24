--!strict
-- The guided opening (2026-12-23, vault First Ten Minutes): what happens around the buys. One goal at a time
-- (ReplicatedStorage.Tycoon.Opening), from what was done and never from a clock, so leaving and coming back resumes it.
--   the start   a free recruit crate in front of the player (developer, 2026-12-24: "better give the player to roll his crew
--               character in the beginning instead of automatically giving him a character without that roll"; picks: right
--               at the start, the crate's real odds). A cab brings whoever came out, they walk along
--   1st buy     and take the press (whoever is rolled after it goes straight there)
--   5th buy     a car waits down the street; stolen without a star, brought home it runs the machines hot. Nobody leaves
--               their post for it (2026-12-24: "the crew member doesn't stay in place when I ask him to work")
--   Bar Counter one free recruit roll
--   12th buy    SlowFoods with John Wick on loan, eight minutes at most in all, however often they leave and come back
--   robbery home the guest leaves, NewPlayer (the shield and the short HUD) ends; it ends at the 16th buy anyway
-- On the player: TycoonGoal ("roll" | "scrap" | "buy" | "ride" | "robbery" | nil), OpeningPoint (where the arrow points), NewPlayer.
local AnalyticsService = game:GetService("AnalyticsService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CityConfig = require(ReplicatedStorage.CityMap.Config)
local Opening = require(ReplicatedStorage.Tycoon.Opening)
local CrewConfig = require(ReplicatedStorage.Crew.Config) :: any
local RosterService = require(ServerScriptService.Crew.RosterService)
local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents)
local HaulService = require(script.Parent.HaulService)
local PlotBuild = require(script.Parent.PlotBuild)
local ScrapService = require(script.Parent.ScrapService)
local TycoonService = require(script.Parent.TycoonService)
local Remotes = ReplicatedStorage.Tycoon.Remotes

local OpeningService = {}
OpeningService.LEGEND = "BabaYaga"
OpeningService.LEGEND_LEVEL = 10
OpeningService.LEGEND_FOR = 480 -- s
local RIDE_CAR = "Coupe"

-- cab: os.clock() at which the first recruit was rolled, until the cab has dropped them off; sent: it is on its way
type Run = { goal: string?, car: Model?, loanUntil: number, robbing: boolean, resting: boolean?, cab: number?, sent: boolean? }
local runs: { [Player]: Run } = {}

local FUNNEL = { mate = 1, scrap = 2, press = 3, fifth = 4, car = 5, tenth = 6, robbery = 7 } :: { [string]: number }
local function funnel(player: Player, name: string)
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, FUNNEL[name], name)
		if name == "car" or name == "robbery" then -- (a skipped funnel step counts as done: these two are logged alone too)
			AnalyticsService:LogCustomEvent(player, "OpeningTrip", 1, { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = name })
		end
	end)
end

local function say(player: Player, key: string, text: string)
	Remotes.Beat:FireClient(player, "say", key, text)
end

local function countOf(player: Player): number
	local state = TycoonService.state(player)
	return if state then TycoonService.count(state.owned) else 0
end

-- The door of a robbery that is open now, SlowFoods first; nil when neither is.
local function robberyDoor(): Vector3?
	local states = ReplicatedStorage.HeistShared:FindFirstChild("LocationState")
	for i = 1, 2 do
		local r = CityConfig.ROBBERIES[i]
		local now = states and states:GetAttribute(r.name .. "State")
		if now ~= "Cooldown" and now ~= "Sealed" then
			local markers = workspace:FindFirstChild(r.markers)
			local door = markers and markers:FindFirstChild(r.door)
			if door and door:IsA("BasePart") then
				return door.Position
			end
		end
	end
	return nil
end

-- The Legendary on loan: John Wick, or another one for somebody who rolled him themselves.
function OpeningService.legendFor(roster: { [string]: any }): string
	if roster[OpeningService.LEGEND] then
		for _, member in CrewConfig.CHARACTERS do
			if member.rarity == "Legendary" and not roster[member.key] then
				return member.key
			end
		end
	end
	return OpeningService.LEGEND
end

-- Who walks with the player, the last place first.
local function walking(player: Player): string?
	local roster = RosterService.roster(player) or {}
	local slots = string.split(tostring(player:GetAttribute("CrewSlots") or ""), ",")
	for slot = CrewConfig.FOLLOWERS, 1, -1 do
		if slots[slot] and roster[slots[slot]] then
			return slots[slot]
		end
	end
	return nil
end

-- The one who speaks for the crew: whoever works the press, else who walks along, else anyone they have.
local function mateOf(player: Player): string?
	local state = TycoonService.state(player)
	return state and state.jobs.PowerPress or walking(player) or next(RosterService.roster(player) or {})
end

local function removeCar(run: Run)
	if run.car and run.car.Parent and not run.car:GetAttribute("Stolen") then
		run.car:Destroy()
	end
	run.car = nil
end

local function parkRide(player: Player, run: Run)
	local spot = CityConfig.RIDES[tostring(player:GetAttribute("Plot"))]
	local template = spot and ReplicatedStorage.Vehicles.Cars:FindFirstChild(RIDE_CAR)
	if not (spot and template) then
		return
	end
	local CarLook = require(ReplicatedStorage.Vehicles.CarLook) :: any
	local CarHealth = require(ServerScriptService.Vehicles.CarHealth) :: any
	local Placement = require(ReplicatedStorage.Vehicles.Placement) :: any
	local car = template:Clone() :: Model
	car.Name = "RideCar"
	CarLook.apply(car, RIDE_CAR, { paint = "Red" })
	car:SetAttribute("NoHeat", true)
	car:SetAttribute("ReservedFor", player.UserId)
	car:PivotTo(CFrame.new(spot.at + Vector3.new(0, 3, 0)) * CFrame.Angles(0, math.rad(spot.yaw), 0))
	car.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	car.Parent = workspace:FindFirstChild("Traffic") or workspace
	car:AddPersistentPlayer(player)
	Placement.setDown(car, spot.at.Y)
	Placement.park(car)
	CarHealth.setup(car)
	CollectionService:AddTag(car, "NpcCar")
	run.car = car
end

local function set(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function enter(player: Player, run: Run, goal: string?)
	local before = run.goal
	run.goal = goal
	player:SetAttribute("CrateFirst", if goal == "roll" then true else nil) -- (hides the scrap prompts beside the crate)
	if before == goal then
		return
	end
	if before == "ride" then
		removeCar(run)
	elseif before == "robbery" then
		RosterService.setGuest(player, nil)
	end
	set(player, "TycoonGoal", goal)
	if goal == "ride" then
		ScrapService.stripBare(TycoonService.plot(player))
		parkRide(player, run)
		local mate = mateOf(player)
		if mate then
			local atWork = mate ~= walking(player)
			say(player, mate, `This one's picked clean. There's a ride down the street. {if atWork then "I'll keep the machines going." else "I'm coming along."}`)
		end
	elseif goal == "robbery" then
		local state = TycoonService.state(player)
		local left = state and state.loan or OpeningService.LEGEND_FOR
		if left > 0 then
			local legend = OpeningService.legendFor(RosterService.roster(player) or {})
			run.loanUntil = os.clock() + left
			RosterService.setGuest(player, legend, OpeningService.LEGEND_LEVEL)
			say(player, legend, "SlowFoods. Now. I'll come along, once.")
		end
	end
end

local function update(player: Player)
	local state, run = TycoonService.state(player), runs[player]
	if state and run and state.loaded then
		-- (after the first Go Bigger nobody needs the opening again, and without a plot there is nothing to build on yet)
		local on = state.run == 0 and player:GetAttribute("Plot") ~= nil
		local goal = if on then Opening.goal(state.marks, countOf(player)) else nil
		set(player, "NewPlayer", if goal then true else nil)
		enter(player, run, goal)
	end
end

-- The goal "roll": one free recruit roll, given once and never again (fire them, and the next one costs like any other).
local function offerRoll(player: Player, run: Run)
	local roster = RosterService.roster(player)
	if run.goal ~= "roll" or not roster then
		return
	end
	local waits = (tonumber(player:GetAttribute("CrewFreeRolls")) or 0) >= 1
	if next(roster) or (not waits and TycoonService.has(player, "crate")) then
		TycoonService.mark(player, "mate") -- (a crew from before the tycoon, or the first one is fired already)
	elseif not waits and RosterService.grantFreeRolls(player, 1) then
		TycoonService.mark(player, "crate")
	end
end

-- The cab with the first recruit. The player's own screen calls it once the crates are closed (Remotes.Arrive), so nobody
-- misses it; CAB_LATEST s after the roll it comes anyway.
local CAB_LATEST = 90
local function sendCab(player: Player, run: Run)
	if not run.cab or run.sent then
		return
	end
	run.sent = true
	local state, plot = TycoonService.state(player), TycoonService.plot(player)
	local worker = state and state.jobs.PowerPress
	local key = worker or walking(player)
	if not (plot and key) then
		run.cab, run.sent = nil, nil
		RosterService.holdBack(player, false)
		return
	end
	Remotes.Beat:FireAllClients("mate", plot.Name, key, worker ~= nil)
	local drop = ((plot:GetAttribute("Frame") :: CFrame) * CFrame.new(Opening.DROP)).Position
	task.delay(Opening.cabSeconds(), function()
		if runs[player] ~= run or not run.sent then
			return
		end
		run.cab, run.sent = nil, nil
		RosterService.land(player, key, drop)
		RosterService.holdBack(player, false)
		Remotes.Beat:FireClient(player, "joined", key, worker ~= nil)
	end)
end

RosterService.rolled = function(player: Player)
	local run = runs[player]
	if run and run.goal == "roll" then
		run.cab, run.sent = os.clock(), nil
		RosterService.holdBack(player, true)
		TycoonService.mark(player, "mate")
		funnel(player, "mate")
		Remotes.Beat:FireClient(player, "rolled")
	end
end

local function point(player: Player, run: Run): Vector3?
	local plot = TycoonService.plot(player)
	if not plot then
		return nil
	end
	local function at(name: string): Vector3?
		local marker = PlotBuild.marker(plot, name)
		return marker and marker.Position
	end
	if run.goal == "scrap" then
		return if player:GetAttribute("CarryingScrap") then at("LoadPoint") else at("CarDrop")
	elseif run.goal == "ride" then
		-- in any stolen car, or once one is theirs: home
		for _, car in CollectionService:GetTagged("PlayerCar") do
			if car:GetAttribute("Stolen") == player.UserId and not car:GetAttribute("Wrecked") then
				return at("CarDrop")
			end
		end
		return if run.car and run.car.Parent then run.car:GetPivot().Position else nil
	elseif run.goal == "robbery" then
		return if HaulService.pending(player) then at("LoadPoint") else robberyDoor()
	end
	return nil
end

-- They fell in the robbery with nothing banked: the machines run hot anyway, and nothing waits on it.
local function onDied(player: Player)
	local run = runs[player]
	if run and run.goal == "robbery" and run.robbing and not HaulService.pending(player) then
		run.robbing = false
		TycoonService.addHeat(player)
		say(player, RosterService.guest(player) or OpeningService.LEGEND, "Rough one. The machines are hot, go again when you like.")
		TycoonService.mark(player, "robbery")
	end
end

local function onPlayer(player: Player)
	runs[player] = runs[player] or { goal = nil, car = nil, loanUntil = 0, robbing = false }
	local function watch(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				onDied(player)
			end)
		end
	end
	-- walked out of the robbery alive with nothing: falling over somewhere else later is not "in the robbery"
	player:GetAttributeChangedSignal("InHeist"):Connect(function()
		task.wait(1)
		local run = runs[player]
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if run and not player:GetAttribute("InHeist") and humanoid and humanoid.Health > 0 then
			run.robbing = false
		end
	end)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

function OpeningService.start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local run = runs[player]
		if run then
			removeCar(run)
			runs[player] = nil
		end
	end)

	TycoonService.loaded:Connect(function(player: Player)
		local run = runs[player]
		if not run then
			return
		end
		-- a reset starts it over; a save from the middle goes on where it was
		removeCar(run)
		RosterService.setGuest(player, nil)
		run.goal, run.robbing, run.cab, run.sent = nil, false, nil, nil
		RosterService.holdBack(player, false)
		player:SetAttribute("TycoonGoal", nil)
		local state = TycoonService.state(player)
		local plot = TycoonService.plot(player)
		if not plot then
			Remotes.Beat:FireClient(player, "full") -- (a server bigger than the city's plots)
		end
		if state and plot and state.run == 0 and countOf(player) < Opening.RIDE_AT then
			ScrapService.wreck(plot)
		end
		update(player)
		offerRoll(player, run)
	end)
	Remotes.Arrive.OnServerEvent:Connect(function(player: Player)
		local run = runs[player]
		if run then
			sendCab(player, run)
		end
	end)
	TycoonService.marked:Connect(function(player: Player, name: string)
		if FUNNEL[name] and name ~= "mate" then
			funnel(player, name)
		end
		update(player)
	end)
	TycoonService.bought:Connect(function(player: Player, id: string, count: number)
		local state = TycoonService.state(player)
		if not state or state.run > 0 then
			return
		end
		if id == "PowerPress" then
			funnel(player, "press")
			local key = not state.jobs.PowerPress and walking(player) -- (nobody was free: whoever walks along takes it)
			if key and TycoonService.assign(player, id, key) then
				say(player, key, "I got this one.")
			end
		elseif id == "BarCounter" then
			RosterService.grantFreeRolls(player, 1)
			Remotes.Beat:FireClient(player, "recruit")
		end
		if count == Opening.RIDE_AT then
			ScrapService.stripBare(TycoonService.plot(player)) -- (also when a car was stolen before: no "ride" goal then)
			funnel(player, "fifth")
		elseif count == 10 then
			funnel(player, "tenth")
		end
		update(player)
	end)
	ScrapService.crushed:Connect(function(player: Player, owner: Player)
		if player == owner then
			TycoonService.mark(player, "scrap")
		end
	end)
	HaulService.home:Connect(function(player: Player, kind: string)
		local run = runs[player]
		if not run then
			return
		end
		if kind == "car" then
			TycoonService.mark(player, "car")
			if run.goal == "robbery" and robberyDoor() == nil then
				TycoonService.mark(player, "robbery") -- (nothing was open: a car load is as good)
			end
		elseif kind == "robbery" then
			local guest = RosterService.guest(player)
			if guest then
				say(player, guest, "Call me when you can afford me.")
			end
			TycoonService.mark(player, "robbery")
		end
	end)
	HeistEvents.connect(function(kind: string, _: string, player: Player)
		local run = runs[player]
		if kind == "started" and run then
			run.robbing = true
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.5)
			for player, run in runs do
				offerRoll(player, run)
				if run.cab and os.clock() - run.cab > CAB_LATEST then
					sendCab(player, run)
				end
				if run.goal == "ride" and not run.resting and (not run.car or not run.car.Parent or run.car:GetAttribute("Wrecked")) then
					-- lost or wrecked: another one, unless they are in a stolen car already
					local has = false
					for _, car in CollectionService:GetTagged("PlayerCar") do
						has = has or (car:GetAttribute("Stolen") == player.UserId and not car:GetAttribute("Wrecked"))
					end
					if not has then
						run.resting = true
						task.delay(5, function()
							run.resting = nil
							if runs[player] == run and run.goal == "ride" and (not run.car or not run.car.Parent or run.car:GetAttribute("Wrecked")) then
								parkRide(player, run)
							end
						end)
					end
				elseif run.goal == "robbery" and RosterService.guest(player) then
					local state = TycoonService.state(player)
					if state then
						state.loan = math.max(0, run.loanUntil - os.clock()) -- (saved with the rest)
					end
					if os.clock() > run.loanUntil then
						say(player, RosterService.guest(player) :: string, "Time's up. Call me when you can afford me.")
						RosterService.setGuest(player, nil)
					end
				end
				set(player, "OpeningPoint", point(player, run))
			end
		end
	end)
end

return OpeningService

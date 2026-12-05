--!strict
-- The guided first robbery (Phase 1, 2026-11-30; pickers "SlowFoods", "Auto steps + route", "One free crate roll").
-- A new profile starts at step 1 and the steps move on from what the server sees: 1 near SlowFoods, 2 the robbery
-- started by them, 3 cash in their bag, 4 the bag banked. Then one free Standard crate roll (cash for the roll's price
-- where paid random items are restricted). Skippable. The step is player attribute FirstScoreStep (saved as
-- firstScoreStep); every step is an onboarding funnel step in Creator Hub analytics.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.CityMap.Config)
local MapMath = require(ReplicatedStorage.CityMap.MapMath)
local GachaConfig = require(ReplicatedStorage.Gacha.Config)
local ProfileGateway = require(ServerScriptService.Persistence.Scripts.ProfileGateway) :: any
local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents)
local GachaService = require(ServerScriptService.Gacha.GachaService) :: any
local currency = require(ServerScriptService.PlayerData.CurrencyService) :: any

local FS = Config.FIRST_SCORE
local ATTRIBUTE = "FirstScoreStep"

local function stepOf(player: Player): number
	return tonumber(player:GetAttribute(ATTRIBUTE)) or 0
end

local function funnel(player: Player, step: number)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return -- the persistence tests hydrate stand-ins; analytics takes real players only
	end
	local name = if step == FS.DONE then "Banked first haul" else FS.STEPS[step]
	pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
	end)
end

local function setStep(player: Player, step: number)
	if stepOf(player) == step then
		return
	end
	player:SetAttribute(ATTRIBUTE, step)
	ProfileGateway.mirror(player, function(profile)
		profile.Data.firstScoreStep = step
	end)
	if step >= 1 and step <= FS.DONE then
		funnel(player, step)
	end
end

local function reward(player: Player)
	-- a free roll for everyone (2026-12-02: a free roll is earned, never paid, so restricted players open it too), and a
	-- free recruit roll on top (crew B3, 2026-12-06 picker); banking also opens crew slot 1 (Crew.Config.slotOpen)
	local RosterService = require(ServerScriptService.Crew.RosterService) :: any
	for _, grant in { GachaService.grantFreeRolls, RosterService.grantFreeRolls } do
		if not grant(player, 1) then
			currency:Add(player.UserId, GachaConfig.ROLL_PRICE) -- no crate state yet: the roll's price instead
		end
	end
end

local function advance(player: Player, to: number)
	local step = stepOf(player)
	if step < 1 or step >= FS.DONE or to <= step then
		return
	end
	if to >= FS.DONE then
		setStep(player, FS.DONE)
		reward(player)
	else
		setStep(player, to)
	end
end

-- A profile from before the guide existed never gets it.
local function isNew(data: any): boolean
	return (tonumber(data.level) or 1) <= 1 and (tonumber(data.xp) or 0) <= 0
		and next(data.questCompletions or {}) == nil
end

ProfileGateway.registerHydrator(function(player: Player, profile: any)
	local data = profile.Data
	local saved = tonumber(data.firstScoreStep) or 0
	if saved == 0 then
		saved = if isNew(data) then 1 else FS.NOT_NEW
		data.firstScoreStep = saved
		if saved == 1 then
			funnel(player, 1)
		end
	end
	player:SetAttribute(ATTRIBUTE, saved)
end)

HeistEvents.connect(function(kind: string, location: string, player: Player, amount: number?)
	if location ~= FS.LOCATION then
		return
	end
	if kind == "started" then
		advance(player, 3)
	elseif kind == "bag" and (amount or 0) > 0 then
		advance(player, 4)
	elseif kind == "banked" then
		advance(player, FS.DONE)
	end
end)

local skipRemote = ReplicatedStorage.CityMap.Remotes.SkipFirstScore :: RemoteEvent
skipRemote.OnServerEvent:Connect(function(player: Player)
	local step = stepOf(player)
	if step >= 1 and step < FS.DONE then
		setStep(player, FS.SKIPPED)
	end
end)

-- Step 1 ends on arrival (horizontal distance from SlowFoods' badge anchor).
local markers = workspace:WaitForChild("SlowFoodsMarkers")
local anchor = markers:WaitForChild("StatusBillboardAnchor") :: BasePart
while true do
	task.wait(0.5)
	for _, player in Players:GetPlayers() do
		if stepOf(player) == 1 then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") and MapMath.flat(root.Position, anchor.Position) <= FS.ARRIVE then
				advance(player, 2)
			end
		end
	end
end

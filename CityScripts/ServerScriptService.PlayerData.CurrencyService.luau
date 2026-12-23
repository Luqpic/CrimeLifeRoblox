--!strict
-- CurrencyService (city bridge, phase 3): the Robbery place's CurrencyAdapter API, writing only
-- player.leaderstats.Cash, which the city's CashService owns and persists (its Value listener
-- mirrors into the profile). API and return values: CityMerge/phase3/currency-api.md.
-- Never creates leaderstats, never yields, never touches a DataStore.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Open items pass 2026-11-18: every caller is heist code, so the bound lives beside MaxBagGrant.
local MAX_CREDIT = require(ReplicatedStorage.HeistShared.Config).MaxCashCredit

local Economy = require(ReplicatedStorage.Tycoon.Economy)

local currency = {}

-- Test seam: CurrencyBridge_Test swaps this to resolve a stand-in player.
function currency._playerFor(userId: number): Instance?
	return Players:GetPlayerByUserId(userId)
end

local function cashValue(userId): IntValue?
	if type(userId) ~= "number" then return nil end
	local player = currency._playerFor(userId)
	local stats = player and player:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Cash")
	if cash and cash:IsA("IntValue") then return cash end
	return nil
end

local function isSaneAmount(amount): boolean
	if type(amount) ~= "number" then return false end
	if amount ~= amount then return false end -- NaN
	if amount == math.huge or amount == -math.huge then return false end
	return amount > 0 and amount <= MAX_CREDIT
end

function currency:Get(userId: number): number
	local cash = cashValue(userId)
	return cash and cash.Value or 0
end

-- The city loads the balance itself (CashService); Load only reads it.
function currency:Load(userId: number): number
	return self:Get(userId)
end

-- Fractional credits are floored, as in the Robbery adapter; a refused call (not a number, NaN, infinite, not
-- positive, or above HeistShared.Config.MaxCashCredit) returns the unchanged balance.
function currency:Add(userId: number, amount): number
	local cash = cashValue(userId)
	if not cash then return 0 end
	if not isSaneAmount(amount) then return cash.Value end
	cash.Value += math.floor(amount)
	return cash.Value
end

-- The tycoon's own income and hauls (2026-12-23): server sums, never a client's number, so they may pass the per-call
-- bound that guards the robberies' credits. Still refuses NaN, infinity and anything past EARN_MAX.
local EARN_MAX = 1e13
function currency:Earn(userId: number, amount: number): number
	local cash = cashValue(userId)
	if not cash then return 0 end
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount > EARN_MAX then return cash.Value end
	cash.Value += math.floor(amount)
	return cash.Value
end

-- City money (2026-12-23, vault How It All Connects): `seconds` of the player's own income (IncomeBase, set by the tycoon),
-- never under `least`, its old flat number. Pays it and returns what it paid.
local function incomeOf(userId: number): number
	local player = currency._playerFor(userId)
	return tonumber(player and player:GetAttribute("IncomeBase")) or 0
end
function currency:City(userId: number, seconds: number, least: number): number
	local amount = Economy.city(incomeOf(userId), seconds, least)
	self:Earn(userId, amount)
	return amount
end

-- The most anything may take from this player, or hand to them out of another's pocket: two minutes of their income.
function currency:Most(userId: number, amount: number): number
	return Economy.take(incomeOf(userId), amount)
end

-- Spends exactly `price`, or nothing. True when paid.
function currency:Spend(userId: number, price: number): boolean
	local cash = cashValue(userId)
	if not cash or type(price) ~= "number" or price ~= price or price < 0 or cash.Value < price then return false end
	cash.Value -= math.floor(price)
	return true
end

-- Takes up to `amount` (floored, never below zero) and returns what it took (crew challenges, 2026-12-07: the loser
-- pays the winner; Crew.ChallengeService).
function currency:Take(userId: number, amount): number
	local cash = cashValue(userId)
	if not cash or not isSaneAmount(amount) then return 0 end
	local taken = math.min(math.floor(amount), cash.Value)
	cash.Value -= taken
	return taken
end

-- Persistence belongs to CashService: nothing is ever pending here.
function currency:PendingCount(): number
	return 0
end

function currency:Save(_userId: number): boolean
	return true
end

function currency:FlushAll() end

function currency:Release(_userId: number) end

return currency

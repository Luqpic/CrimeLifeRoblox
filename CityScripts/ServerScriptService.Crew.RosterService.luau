--!strict
-- The crew roster and the recruit crate (crew phase B3, 2026-12-06). A roll is paid like a weapon roll (cash for the
-- Standard crate, recruit keys bought with Robux for the Premium one, a free roll first), drawn by Gacha.Draw with the
-- player's own recruit pity counters, and lands in the roster: a new member, or a star up (Crew.Config.recruit). New
-- members fill the open slots (Config.autofill); Crew.CrewService brings slots 1 to 3 out with the player.
--
-- Paid random items: the same rule as the weapon crate (GachaService.checkPolicy sets GachaAllowed); a restricted
-- player opens free rolls only. Saved in the profile (Schema crewRoster, crewSlots, crewBought, crewKeys,
-- crewSinceEpic, crewSinceLegendary, crewFreeRolls, crewReceipts).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Crew.Config)
local Gacha = require(ReplicatedStorage.Gacha.Config)
local Draw = require(ReplicatedStorage.Gacha.Draw)
local ProfileGateway = require(ServerScriptService.Persistence.Scripts.ProfileGateway) :: any

local RosterService = {}

local MAX_RECEIPTS = 100

type State = {
	roster: { [string]: Config.Member },
	slots: { string },
	bought: number,
	keys: number,
	sinceEpic: number,
	sinceLegendary: number,
	freeRolls: number,
}
local states: { [Player]: State } = {}
local busy: { [Player]: boolean } = {}
local random = Random.new()

local function emptySlots(): { string }
	local slots = {}
	for i = 1, Config.SLOTS do
		slots[i] = ""
	end
	return slots
end

local function open(player: Player, state: State): (number) -> boolean
	local level = tonumber(player:GetAttribute("Level")) or 1
	local step = tonumber(player:GetAttribute("FirstScoreStep")) or 0
	return function(slot: number): boolean
		return Config.slotOpen(slot, level, step, state.bought)
	end
end

-- What the crate page and (B4) the crew menu read: keys, pity, free rolls, and the slots as "key,key,,," with the
-- number open.
local function publish(player: Player, state: State)
	player:SetAttribute("CrewKeys", state.keys)
	player:SetAttribute("CrewSinceEpic", state.sinceEpic)
	player:SetAttribute("CrewSinceLegendary", state.sinceLegendary)
	player:SetAttribute("CrewFreeRolls", state.freeRolls)
	player:SetAttribute("CrewSlots", table.concat(state.slots, ","))
	local isOpen, count = open(player, state), 0
	for slot = 1, Config.SLOTS do
		count += if isOpen(slot) then 1 else 0
	end
	player:SetAttribute("CrewSlotsOpen", count)
end

local function mirror(player: Player, state: State)
	ProfileGateway.mirror(player, function(profile)
		local data = profile.Data
		data.crewRoster = state.roster
		data.crewSlots = state.slots
		data.crewBought = state.bought
		data.crewKeys = state.keys
		data.crewSinceEpic = state.sinceEpic
		data.crewSinceLegendary = state.sinceLegendary
		data.crewFreeRolls = state.freeRolls
	end)
end

-- Fill open slots from the roster; save and publish when anything moved (or `force`).
local function settle(player: Player, state: State, force: boolean?)
	if Config.autofill(state.slots, state.roster, open(player, state)) or force then
		mirror(player, state)
	end
	publish(player, state)
end

ProfileGateway.registerHydrator(function(player, profile)
	local data = profile.Data
	local roster = {}
	if typeof(data.crewRoster) == "table" then
		for key, member in data.crewRoster do
			if Config.byKey[key] and typeof(member) == "table" then
				roster[key] = {
					stars = math.clamp(math.floor(tonumber(member.stars) or 1), 1, Config.MAX_STARS),
					level = math.max(1, math.floor(tonumber(member.level) or 1)),
					xp = math.max(0, tonumber(member.xp) or 0),
				}
			end
		end
	end
	local slots = emptySlots()
	if typeof(data.crewSlots) == "table" then
		for i = 1, Config.SLOTS do
			local key = data.crewSlots[i] or data.crewSlots[tostring(i)] -- (JSON may hand integer keys back as strings)
			if typeof(key) == "string" and roster[key] and not table.find(slots, key) then
				slots[i] = key
			end
		end
	end
	local state = {
		roster = roster,
		slots = slots,
		bought = math.clamp(math.floor(tonumber(data.crewBought) or 0), 0, 2),
		keys = math.max(0, math.floor(tonumber(data.crewKeys) or 0)),
		sinceEpic = math.max(0, tonumber(data.crewSinceEpic) or 0),
		sinceLegendary = math.max(0, tonumber(data.crewSinceLegendary) or 0),
		freeRolls = math.max(0, math.floor(tonumber(data.crewFreeRolls) or 0)),
	}
	states[player] = state
	settle(player, state)
end)

-- A state before (or without) a loaded profile, like GachaService.ensure; the hydrator replaces it.
function RosterService.ensure(player: Player)
	if not states[player] then
		local state = { roster = {}, slots = emptySlots(), bought = 0, keys = 0, sinceEpic = 0, sinceLegendary = 0, freeRolls = 0 }
		states[player] = state
		publish(player, state)
	end
	-- a level up or the end of the guided first robbery can open a slot
	for _, attribute in { "Level", "FirstScoreStep" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			local state = states[player]
			if state then
				settle(player, state)
			end
		end)
	end
end

local function cashOf(player: Player): any
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	return if cash and cash:IsA("ValueBase") then cash else nil
end

-- `count` (1 or 10) recruit rolls of `crate` ("Standard" with cash, "Premium" with recruit keys). Returns ok and the
-- results ({ key, name, rarity, role, plus, minus, duplicate, stars, cash, slot }; slot 0: in the roster only) or ok
-- false and a message for the player.
function RosterService.roll(player: Player, count: unknown, crate: unknown): (boolean, any)
	if count ~= 1 and count ~= 10 then
		return false, "Invalid roll."
	end
	if crate ~= "Standard" and crate ~= "Premium" then
		return false, "Invalid crate."
	end
	local state = states[player]
	local cash = cashOf(player)
	if not (state and cash) then
		return false, "Still loading. Try again in a moment."
	end
	local rolls = count :: number
	local free = crate == "Standard" and rolls == 1 and state.freeRolls > 0
	if player:GetAttribute("GachaAllowed") ~= true and not free then
		return false, "Only free recruit rolls here."
	end
	if busy[player] then
		return false, "Opening a crate already."
	end
	if free then
		state.freeRolls -= 1
	elseif crate == "Standard" then
		local price = if rolls == 10 then Gacha.TEN_ROLL_PRICE else Gacha.ROLL_PRICE
		if cash.Value < price then
			return false, "Not enough cash."
		end
		cash.Value -= price
	else
		if state.keys < rolls then
			return false, "Not enough recruit keys."
		end
		state.keys -= rolls
	end
	busy[player] = true

	local rarities
	rarities, state.sinceEpic, state.sinceLegendary = Draw.roll(rolls, Gacha.ODDS[crate :: string], state.sinceEpic,
		state.sinceLegendary, function()
			return random:NextNumber()
		end, Gacha.PITY_EPIC, Gacha.PITY_LEGENDARY)

	local results = {}
	local paid = 0
	for _, rarity in rarities do
		local keys = Config.byRarity[rarity] or Config.byRarity.Common
		local key = keys[random:NextInteger(1, #keys)]
		local character = Config.byKey[key]
		local stars, duplicate, extra = Config.recruit(state.roster, key)
		paid += extra
		table.insert(results, {
			key = key,
			name = character.name,
			rarity = character.rarity,
			role = character.role,
			plus = character.plus,
			minus = character.minus,
			duplicate = duplicate,
			stars = stars,
			cash = extra,
		})
	end
	if paid > 0 then
		cash.Value += paid
	end
	settle(player, state, true)
	for _, result in results do
		result.slot = table.find(state.slots, result.key) or 0
	end
	busy[player] = nil
	return true, results
end

-- Buy slot 4 or 5 (in order) for cash. Returns ok and a message for the player.
function RosterService.buySlot(player: Player, slot: unknown): (boolean, string)
	local state = states[player]
	local cash = cashOf(player)
	if not (state and cash) then
		return false, "Still loading. Try again in a moment."
	end
	local n = if typeof(slot) == "number" then slot else 0
	local price = Config.SLOT_PRICE[n]
	if not price then
		return false, "Invalid slot."
	end
	if n - Config.FOLLOWERS ~= state.bought + 1 then
		return false, if n - Config.FOLLOWERS <= state.bought then "Already yours." else "Buy the slot before it first."
	end
	if cash.Value < price then
		return false, "Not enough cash."
	end
	cash.Value -= price
	state.bought += 1
	settle(player, state, true)
	return true, "Crew slot unlocked."
end

-- The keys of the members in slots 1 to Config.FOLLOWERS ("" for an empty or closed slot), for CrewService.
function RosterService.followers(player: Player): { string }
	local state = states[player]
	local out = {}
	local isOpen = state and open(player, state)
	for slot = 1, Config.FOLLOWERS do
		out[slot] = if state and isOpen and isOpen(slot) then state.slots[slot] else ""
	end
	return out
end

-- Free Standard recruit rolls (the first-score reward). False before the player's state exists.
function RosterService.grantFreeRolls(player: Player, count: number): boolean
	local state = states[player]
	if not state or typeof(count) ~= "number" or count ~= count or count < 1 or count > 10 then
		return false
	end
	state.freeRolls += math.floor(count)
	mirror(player, state)
	publish(player, state)
	return true
end

-- A recruit key purchase (MonetizationService's ProcessReceipt). True once granted, or already granted for this
-- PurchaseId; false while the player's data is not loaded (the receipt stays open and is retried).
function RosterService.grantKeys(player: Player, keys: number, purchaseId: string): boolean
	local state = states[player]
	local profile = ProfileGateway.get(player)
	if not (state and profile) then
		return false
	end
	local handled = profile.Data.crewReceipts
	if typeof(handled) ~= "table" then
		handled = {}
		profile.Data.crewReceipts = handled
	end
	if table.find(handled, purchaseId) then
		return true
	end
	state.keys += keys
	table.insert(handled, purchaseId)
	while #handled > MAX_RECEIPTS do
		table.remove(handled, 1)
	end
	mirror(player, state)
	publish(player, state)
	return true
end

-- Admin controls (crew B3; the weapon crate's own, Admin.Actions with `recruits = true`). `field` "freeRolls" or
-- "keys"; never below 0. Returns the new value, or nil before the player's state exists.
function RosterService.adminAdjust(player: Player, field: string, delta: number): number?
	local state = states[player]
	if not state or (field ~= "freeRolls" and field ~= "keys") then
		return nil
	end
	local s = state :: any
	s[field] = math.max(0, s[field] + math.floor(delta))
	mirror(player, state)
	publish(player, state)
	return s[field]
end

function RosterService.resetPity(player: Player): boolean
	local state = states[player]
	if not state then
		return false
	end
	state.sinceEpic, state.sinceLegendary = 0, 0
	mirror(player, state)
	publish(player, state)
	return true
end

function RosterService.forget(player: Player)
	states[player] = nil
	busy[player] = nil
end

Players.PlayerRemoving:Connect(RosterService.forget)

return RosterService

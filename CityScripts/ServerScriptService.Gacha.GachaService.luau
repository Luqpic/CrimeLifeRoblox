--!strict
-- Weapon gacha server (developer, 2026-11-20 evening). A roll is paid with cash (Standard crate) or Premium keys
-- (bought with Robux), drawn by ReplicatedStorage.Gacha.Draw with the player's pity counters, and granted through the
-- weapon shop's own grant (Admin.Hooks.giveWeapon: ownership, the first free slot, the profile); a weapon the player
-- already owns pays Config.DUPLICATE_CASH instead. Keys and pity counters live in the profile (Schema gachaKeys,
-- gachaSinceEpic, gachaSinceLegendary, gachaPaidRolls for the climbing price; gachaReceipts holds the handled key PurchaseIds).
--
-- Paid random items (Roblox policy): cash can be bought with Robux, so every roll counts. checkPolicy publishes
-- GachaAllowed on the player from PolicyService (a failed check counts as restricted); a restricted player opens only
-- free rolls (earned, never paid: the first-score reward) and buys weapons directly as before (WeaponShopService
-- refuses direct buys from everyone else). In Studio crates are always allowed (2026-12-02, developer picker "Studio
-- override + free rolls": the Studio session's policy answer turned restricted and hid the crates while testing). The
-- odds are on the crate page before any roll.
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Gacha.Config)
local Draw = require(ReplicatedStorage.Gacha.Draw)
local ProfileGateway = require(ServerScriptService.Persistence.Scripts.ProfileGateway) :: any

local GachaService = {}

local MAX_RECEIPTS = 100

-- forced: an admin's "force the next roll" (2026-12-01): the next roll's first result is this rarity or this weapon.
-- Kept in memory only (a rejoin drops it).
type State = { keys: number, sinceEpic: number, sinceLegendary: number, freeRolls: number, paidRolls: number, forced: { rarity: string?, weapon: string? }? }
local states: { [Player]: State } = {}
local busy: { [Player]: boolean } = {}
local random = Random.new()

-- Keys and the pity counters, for the crate page's KEYS pill and pity bars (2026-11-30).
local function publish(player: Player, state: State)
	player:SetAttribute("GachaKeys", state.keys)
	player:SetAttribute("GachaSinceEpic", state.sinceEpic)
	player:SetAttribute("GachaSinceLegendary", state.sinceLegendary)
	player:SetAttribute("GachaFreeRolls", state.freeRolls) -- the first-score reward (2026-11-30)
	player:SetAttribute("GachaPrice", Config.rollPrice(state.paidRolls, 1)) -- (2026-12-24: each paid roll makes the next dearer)
	player:SetAttribute("GachaPriceTen", Config.rollPrice(state.paidRolls, 10))
end

local function mirror(player: Player, state: State)
	ProfileGateway.mirror(player, function(profile)
		profile.Data.gachaKeys = state.keys
		profile.Data.gachaSinceEpic = state.sinceEpic
		profile.Data.gachaSinceLegendary = state.sinceLegendary
		profile.Data.gachaFreeRolls = state.freeRolls
		profile.Data.gachaPaidRolls = state.paidRolls
	end)
end

ProfileGateway.registerHydrator(function(player, profile)
	local data = profile.Data
	local state = {
		keys = tonumber(data.gachaKeys) or 0,
		sinceEpic = tonumber(data.gachaSinceEpic) or 0,
		sinceLegendary = tonumber(data.gachaSinceLegendary) or 0,
		freeRolls = math.max(0, math.floor(tonumber(data.gachaFreeRolls) or 0)),
		paidRolls = math.max(0, math.floor(tonumber(data.gachaPaidRolls) or 0)),
	}
	states[player] = state
	publish(player, state)
end)

-- Rarity -> weapon names, from the Tools in ServerStorage.Weapons (their Rarity attribute, set in Edit).
local function pool(): { [string]: { string } }
	local byRarity: { [string]: { string } } = {}
	for _, tool in ServerStorage.Weapons:GetChildren() do
		local rarity = tool:IsA("Tool") and Config.rarityOf(tool)
		if rarity then
			byRarity[rarity] = byRarity[rarity] or {}
			table.insert(byRarity[rarity], tool.Name)
		end
	end
	return byRarity
end

local function cashOf(player: Player): any
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	return if cash and cash:IsA("ValueBase") then cash else nil
end

-- A state before (or without) a loaded profile, so a player whose data failed to load can still roll; the hydrator
-- replaces it when the profile arrives (like every service's PlayerAdded default).
function GachaService.ensure(player: Player)
	if not states[player] then
		local state = { keys = 0, sinceEpic = 0, sinceLegendary = 0, freeRolls = 0, paidRolls = 0 }
		states[player] = state
		publish(player, state)
	end
end

function GachaService.checkPolicy(player: Player)
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	local allowed = RunService:IsStudio() or (ok and typeof(info) == "table" and info.ArePaidRandomItemsRestricted == false)
	if player.Parent == Players then
		player:SetAttribute("GachaAllowed", allowed)
	end
end

-- `count` (1 or 10) rolls of `crate` ("Standard" with cash, "Premium" with keys). Returns ok and the results
-- ({ weapon, rarity, duplicate, cash }) or ok false and a message for the player.
function GachaService.roll(player: Player, count: unknown, crate: unknown): (boolean, any)
	if count ~= 1 and count ~= 10 then
		return false, "Invalid roll."
	end
	if crate ~= "Standard" and crate ~= "Premium" then
		return false, "Invalid crate."
	end
	local state = states[player]
	local cash = cashOf(player)
	local giveWeapon = (require(ServerScriptService.Admin.Hooks) :: any).giveWeapon
	if not (state and cash and giveWeapon) then
		return false, "Still loading. Try again in a moment."
	end
	-- Restricted (paid random items): only a free roll, a single Standard one.
	if player:GetAttribute("GachaAllowed") ~= true and not (crate == "Standard" and count == 1 and state.freeRolls > 0) then
		return false, "Only free rolls here. Buy weapons in the weapon shop."
	end
	if busy[player] then
		return false, "Opening a crate already."
	end
	local rolls = count :: number
	local price = Config.rollPrice(state.paidRolls, rolls)
	-- A free roll (the first-score reward) pays for a single Standard roll before any cash does.
	local free = crate == "Standard" and rolls == 1 and state.freeRolls > 0
	if free then
		state.freeRolls -= 1
		price = 0
	elseif crate == "Standard" then
		if cash.Value < price then
			return false, "Not enough cash."
		end
		cash.Value -= price
		state.paidRolls += rolls
	else
		if state.keys < rolls then
			return false, "Not enough Premium keys."
		end
		state.keys -= rolls
	end
	busy[player] = true

	local rarities
	rarities, state.sinceEpic, state.sinceLegendary = Draw.roll(rolls, Config.ODDS[crate :: string], state.sinceEpic,
		state.sinceLegendary, function()
			return random:NextNumber()
		end, Config.PITY_EPIC, Config.PITY_LEGENDARY)

	local byRarity = pool()
	local results = {}
	local forced = state.forced
	state.forced = nil
	if forced then
		player:SetAttribute("GachaForced", nil)
	end
	for index, rarity in rarities do
		local weapon: string?
		if index == 1 and forced and forced.weapon then
			weapon = forced.weapon
			local tool = ServerStorage.Weapons:FindFirstChild(forced.weapon)
			rarity = (tool and Config.rarityOf(tool)) or rarity
		else
			if index == 1 and forced and forced.rarity then
				rarity = forced.rarity
			end
			local names = byRarity[rarity] or byRarity.Common or {}
			weapon = names[random:NextInteger(1, math.max(1, #names))]
		end
		local entry = { weapon = weapon, rarity = rarity, duplicate = false, cash = 0 }
		local ok, message = false, "no weapon"
		if weapon then
			ok, message = giveWeapon(player, weapon)
		end
		if not ok then
			-- A weapon already owned pays its duplicate cash; any other failure gives that roll's cost back.
			entry.duplicate = message == "already owned"
			entry.cash = if entry.duplicate then Config.DUPLICATE_CASH[rarity] else math.floor(price / rolls)
			if crate == "Premium" and not entry.duplicate then
				state.keys += 1
				entry.cash = 0
			elseif free and not entry.duplicate then
				state.freeRolls += 1 -- a failed free roll gives the free roll back, not cash
			elseif not entry.duplicate then
				state.paidRolls -= 1 -- its cost came back, so the next roll is no dearer for it
			end
			cash.Value += entry.cash
		end
		table.insert(results, entry)
	end
	mirror(player, state)
	publish(player, state)
	busy[player] = nil
	return true, results
end

-- Free Standard rolls (2026-11-30: the first-score reward). False before the player's state exists.
function GachaService.grantFreeRolls(player: Player, count: number): boolean
	local state = states[player]
	if not state or typeof(count) ~= "number" or count ~= count or count < 1 or count > 10 then
		return false
	end
	state.freeRolls += math.floor(count)
	mirror(player, state)
	publish(player, state)
	return true
end

-- A Premium key purchase (MonetizationService's ProcessReceipt). True once granted, or already granted for this
-- PurchaseId; false while the player's data is not loaded (the receipt stays open and is retried).
function GachaService.grantKeys(player: Player, keys: number, purchaseId: string): boolean
	local state = states[player]
	local profile = ProfileGateway.get(player)
	if not (state and profile) then
		return false
	end
	local handled = profile.Data.gachaReceipts
	if typeof(handled) ~= "table" then
		handled = {}
		profile.Data.gachaReceipts = handled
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

-- Admin controls (2026-12-01, developer: "Add rolls for admins to control"; picked give rolls and keys, force the next
-- roll, reset pity, server-wide free roll). Called only by Admin.Actions (role, validation, cooldown and log there).
-- `field` "freeRolls" or "keys"; never below 0. Returns the new value, or nil before the player's state exists.
function GachaService.adminAdjust(player: Player, field: string, delta: number): number?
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

-- The next roll's first result: a rarity (one of Config.ORDER) or a weapon name; nil clears it.
function GachaService.forceNext(player: Player, forced: { rarity: string?, weapon: string? }?): boolean
	local state = states[player]
	if not state then
		return false
	end
	state.forced = forced
	player:SetAttribute("GachaForced", if forced then (forced.weapon or forced.rarity) else nil)
	return true
end

function GachaService.resetPity(player: Player): boolean
	local state = states[player]
	if not state then
		return false
	end
	state.sinceEpic, state.sinceLegendary = 0, 0
	mirror(player, state)
	publish(player, state)
	return true
end

function GachaService.forget(player: Player)
	states[player] = nil
	busy[player] = nil
end

return GachaService

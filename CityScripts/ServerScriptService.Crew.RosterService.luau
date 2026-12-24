--!strict
-- The crew roster and the recruit crate (crew phase B3, 2026-12-06). A roll is paid like a weapon roll (cash for the
-- Standard crate, recruit keys bought with Robux for the Premium one, a free roll first), drawn by Gacha.Draw with the
-- player's own recruit pity counters, and lands in the roster: a new member, or a star up (Crew.Config.recruit). New
-- members fill the open slots (Config.autofill); Crew.CrewService brings slots 1 to 3 out with the player.
--
-- Paid random items: the same rule as the weapon crate (GachaService.checkPolicy sets GachaAllowed); a restricted
-- player opens free rolls only, and hires a chosen character for cash instead (B4).
--
-- The crew menu (B4, `manage`): swap a member into a slot, fire (cash back by rarity and stars), rename (TextService),
-- orders, first targets and gear (a weapon the owner owns, shared by type). Published for the menu as the player
-- attribute CrewRoster (JSON); Crew.CrewService reads `slotMember` for who comes out and how they act. Saved in the profile (Schema crewRoster, crewSlots, crewBought, crewKeys,
-- crewSinceEpic, crewSinceLegendary, crewFreeRolls, crewReceipts, crewTrainKey, crewTrainEnds).
--
-- Levels and training (B5): members gain XP from their own kills (Blaster.Events.Eliminated with a crew model as the
-- attacker) and from robberies their owner banks (HeistEvents "banked", members in city slots), and train a level for
-- cash on a timer that runs offline (one at a time, away from the crew meanwhile; `rush` finishes it for cash). Level
-- and stars scale health and damage (Config.statMult, applied by Crew.CrewService). News for the menu: the player
-- attribute CrewNews ("text|n"). `start` wires the timer loop and the XP sources (Crew.CrewServer calls it).
-- B6: traits into the slot's health and damage (Config.memberStats, The Boss lifts the others), the cash share (Goldie's
-- in B6, Thomas Shelby's since 2026-12-07 night).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local TextService = game:GetService("TextService")

local Config = require(ReplicatedStorage.Crew.Config)
local Gacha = require(ReplicatedStorage.Gacha.Config)
local Draw = require(ReplicatedStorage.Gacha.Draw)
local UpgradeConfig = require(ReplicatedStorage.Weapons.UpgradeConfig)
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
	paidRolls: number, -- Standard rolls paid for: the price of the next (Config.recruitPrice)
	trainKey: string, -- the member in training, "" none (B5)
	trainEnds: number, -- os.time() it is done
}
local states: { [Player]: State } = {}
local holds: { [Player]: { [string]: Vector3 } } = {} -- "Hold this spot": where, for this session only
local busy: { [Player]: boolean } = {}
local random = Random.new()

-- Set by ServerScriptService.Tycoon.TycoonService: puts free members at empty posts and returns everyone at work, who
-- then do not fill a slot; nil while the tycoon's save has not arrived.
RosterService.staff = nil :: ((Player, { [string]: Config.Member }, { string }, string) -> { [string]: boolean }?)?
-- Set by ServerScriptService.Tycoon.OpeningService: hears of a roll before anybody comes out.
RosterService.rolled = nil :: ((Player) -> ())?
-- A character on loan (the opening's first robbery): not in the roster, no XP, not saved.
local guests: { [Player]: { key: string, level: number } } = {}
-- (2026-12-24) nobody walks with the player yet: the opening's cab is still bringing the first one
local waiting: { [Player]: boolean } = {}
-- who comes out next stands here instead of behind the player: out of the cab, away from their post
local landing: { [Player]: { key: string, at: Vector3, by: number } } = {}

local function emptySlots(): { string }
	local slots = {}
	for i = 1, Config.SLOTS do
		slots[i] = ""
	end
	return slots
end

local function open(player: Player, state: State): (number) -> boolean
	local level = tonumber(player:GetAttribute("Level")) or 1
	return function(slot: number): boolean
		return Config.slotOpen(slot, level, state.bought)
	end
end

-- What the crate page and (B4) the crew menu read: keys, pity, free rolls, and the slots as "key,key,,," with the
-- number open.
local function publish(player: Player, state: State)
	player:SetAttribute("CrewKeys", state.keys)
	player:SetAttribute("CrewSinceEpic", state.sinceEpic)
	player:SetAttribute("CrewSinceLegendary", state.sinceLegendary)
	player:SetAttribute("CrewFreeRolls", state.freeRolls)
	player:SetAttribute("RecruitPrice", Config.recruitPrice(state.paidRolls, 1))
	player:SetAttribute("RecruitPriceTen", Config.recruitPrice(state.paidRolls, 10))
	player:SetAttribute("RecruitsPaid", state.paidRolls)
	player:SetAttribute("CrewSlots", table.concat(state.slots, ","))
	player:SetAttribute("CrewRoster", HttpService:JSONEncode(state.roster))
	player:SetAttribute("CrewBought", state.bought)
	player:SetAttribute("CrewTrainKey", state.trainKey)
	player:SetAttribute("CrewTrainEnds", state.trainEnds)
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
		data.crewPaidRolls = state.paidRolls
		data.crewTrainKey = state.trainKey
		data.crewTrainEnds = state.trainEnds
	end)
end

-- Fill open slots from the roster; save and publish when anything moved (or `force`).
local function settle(player: Player, state: State, force: boolean?)
	local staff = RosterService.staff
	local atWork = if staff then staff(player, state.roster, state.slots, state.trainKey) else nil
	-- (2026-12-24: the crew loads before the tycoon does, and whoever had a post was put in a slot meanwhile: every rejoin
	-- pulled the workers off their machines. The tycoon looks again as soon as it is there.)
	local early = staff ~= nil and atWork == nil
	if (not early and Config.autofill(state.slots, state.roster, open(player, state), atWork)) or force then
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
					-- (B4) a saved name passed the filter when it was set; "Hold" has no spot after a rejoin
					name = if typeof(member.name) == "string" and #member.name <= 80 then member.name else nil,
					orders = if Config.ORDER_LABEL[member.orders] and member.orders ~= "Hold" then member.orders else nil,
					target = if Config.TARGET_LABEL[member.target] then member.target else nil,
					gear = if typeof(member.gear) == "string" and #member.gear <= 40 then member.gear else nil,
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
	Config.oneEach(roster, slots) -- one member per weapon (2026-12-08 evening), for a save from before
	local state = {
		roster = roster,
		slots = slots,
		bought = math.clamp(math.floor(tonumber(data.crewBought) or 0), 0, 2),
		keys = math.max(0, math.floor(tonumber(data.crewKeys) or 0)),
		sinceEpic = math.max(0, tonumber(data.crewSinceEpic) or 0),
		sinceLegendary = math.max(0, tonumber(data.crewSinceLegendary) or 0),
		freeRolls = math.max(0, math.floor(tonumber(data.crewFreeRolls) or 0)),
		paidRolls = math.max(0, math.floor(tonumber(data.crewPaidRolls) or 0)),
		trainKey = if typeof(data.crewTrainKey) == "string" and roster[data.crewTrainKey] then data.crewTrainKey else "",
		trainEnds = tonumber(data.crewTrainEnds) or 0,
	}
	states[player] = state
	settle(player, state)
end)

-- A state before (or without) a loaded profile, like GachaService.ensure; the hydrator replaces it.
function RosterService.ensure(player: Player)
	if not states[player] then
		local state = { roster = {}, slots = emptySlots(), bought = 0, keys = 0, sinceEpic = 0, sinceLegendary = 0, freeRolls = 0,
			paidRolls = 0, trainKey = "", trainEnds = 0 }
		states[player] = state
		publish(player, state)
	end
	-- a level up can open a slot
	player:GetAttributeChangedSignal("Level"):Connect(function()
		local state = states[player]
		if state then
			settle(player, state)
		end
	end)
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
		local price = Config.recruitPrice(state.paidRolls, rolls)
		if cash.Value < price then
			return false, "Not enough cash."
		end
		cash.Value -= price
		state.paidRolls += rolls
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
	if RosterService.rolled then
		RosterService.rolled(player) -- (Tycoon.OpeningService: the first one comes by cab)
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

-- The admin panel's GIVE (CREW tab, 2026-12-07): `key` joins the roster the way a crate roll gives it (new, or one more
-- star), never cash past 5 stars. Returns its stars and whether it was owned already; nil while the roster loads.
function RosterService.adminGive(player: Player, key: string): (number?, boolean)
	local state = states[player]
	if not (state and Config.byKey[key]) then
		return nil, false
	end
	local stars, duplicate = Config.recruit(state.roster, key)
	settle(player, state, true)
	return stars, duplicate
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

-- ===== The crew menu (B4) =====

-- A weapon member `key` may carry: one the owner owns, a real Tool in ServerStorage.Weapons, not the RPG (its rockets
-- are a player's client script; an NPC has none), and of a kind its trade-off allows (Config.gearFits).
local function gearAllowed(player: Player, key: string, weapon: string): (boolean, string?)
	local tool = ServerStorage:FindFirstChild("Weapons") and ServerStorage.Weapons:FindFirstChild(weapon)
	if not (tool and tool:IsA("Tool") and weapon ~= "RPG" and player:GetAttribute(UpgradeConfig.ownedAttributeFor(weapon)) == true) then
		return false, "You don't own that weapon."
	end
	if not Config.gearFits(key, tool:GetAttribute("Category")) then
		local name = Config.byKey[key].name
		return false, if Config.GEAR_RULE[key] == "Melee" then `{name} can't use guns.` else `{name} can't use melee weapons.`
	end
	return true
end

local function filtered(player: Player, name: string): (string?, string?)
	local ok, result = pcall(function()
		local filter = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PublicChat)
		return filter:GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return nil, "Names can't be checked right now. Try again."
	end
	if result ~= name then
		return nil, "That name isn't allowed. Try another."
	end
	return result, nil
end

local ACTIONS: { [string]: (Player, State, any, any) -> (boolean, string) } = {}

-- Put roster member `key` in open slot `slot` (a member already slotted trades places).
function ACTIONS.swap(player, state, slot, key)
	if typeof(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > Config.SLOTS then
		return false, "Invalid slot."
	end
	if typeof(key) ~= "string" or not state.roster[key] then
		return false, "Not in your roster."
	end
	if not open(player, state)(slot) then
		return false, "That slot is still locked."
	end
	if state.slots[slot] == key then
		return true, "Already there."
	end
	Config.swap(state.slots, slot, key)
	return true, `{Config.byKey[key].name} is in slot {slot}.`
end

-- Fire `key`: out of the roster and its slot, cash back by rarity and stars (Config.refund).
function ACTIONS.fire(player, state, key)
	local member = typeof(key) == "string" and state.roster[key]
	local cash = cashOf(player)
	if not member or not cash then
		return false, "Not in your roster."
	end
	local refund = Config.refund(Config.byKey[key].rarity, member.stars)
	state.roster[key] = nil
	local slot = table.find(state.slots, key)
	if slot then
		state.slots[slot] = ""
	end
	if holds[player] then
		holds[player][key] = nil
	end
	if state.trainKey == key then
		state.trainKey, state.trainEnds = "", 0
	end
	cash.Value += refund
	return true, `{member.name or Config.byKey[key].name} left the crew. +{refund} cash`
end

local function showName(player: Player, key: string, name: string)
	for _, model in game:GetService("CollectionService"):GetTagged("CrewSide") do
		if model:GetAttribute("CrewOwner") == player.UserId and model:GetAttribute("CrewKey") == key then
			model:SetAttribute("CrewName", name)
		end
	end
end

function ACTIONS.rename(player, state, key, text)
	local member = typeof(key) == "string" and state.roster[key]
	if not member then
		return false, "Not in your roster."
	end
	if text == "" then
		member.name = nil -- back to the character's own name
		showName(player, key, Config.byKey[key].name)
		return true, "Name reset."
	end
	local name = Config.cleanName(text)
	if not name then
		return false, `A name is 1 to {Config.NAME_MAX} letters.`
	end
	local clean, problem = filtered(player, name)
	if not clean then
		return false, problem :: string
	end
	member.name = clean
	showName(player, key, clean)
	return true, `Renamed to {clean}.`
end

function ACTIONS.order(player, state, key, order)
	local member = typeof(key) == "string" and state.roster[key]
	if not member then
		return false, "Not in your roster."
	end
	if typeof(order) ~= "string" or not Config.ORDER_LABEL[order] then
		return false, "Invalid order."
	end
	local slot = table.find(state.slots, key)
	if slot and slot > Config.FOLLOWERS then
		return false, "Slots 4 and 5 stay home and guard the base."
	end
	if order == "Hold" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return false, "Stand where they should wait first."
		end
		holds[player] = holds[player] or {}
		holds[player][key] = root.Position
	end
	member.orders = if order == "Follow" then nil else order
	return true, Config.ORDER_LABEL[order]
end

function ACTIONS.target(player, state, key, target)
	local member = typeof(key) == "string" and state.roster[key]
	if not member then
		return false, "Not in your roster."
	end
	if typeof(target) ~= "string" or not Config.TARGET_LABEL[target] then
		return false, "Invalid target."
	end
	member.target = if target == "Nearest" then nil else target
	return true, Config.TARGET_LABEL[target] .. " FIRST"
end

-- One member per weapon (2026-12-08 evening, developer: "a weapon can only be used by a single crew, not all crew at once";
-- picker "Yes, you keep it": the owner's own hotbar is untouched): giving a weapon takes it off whoever had it, who goes
-- back to the default. A Legendary keeps its own (Config.OWN_WEAPON). "" = the default.
function ACTIONS.gear(player, state, key, weapon)
	local member = typeof(key) == "string" and state.roster[key]
	if not member then
		return false, "Not in your roster."
	end
	local own = Config.OWN_WEAPON[key]
	if own then
		return false, `{Config.byKey[key].name} only uses the {own}.`
	end
	if weapon == "" then
		member.gear = nil
		return true, `Back to the {Config.defaultGear(key) or "default pistol"}.`
	end
	if typeof(weapon) ~= "string" then
		return false, "You don't own that weapon."
	end
	local ok, why = gearAllowed(player, key, weapon)
	if not ok then
		return false, why
	end
	local from = Config.giveGear(state.roster, key, weapon)
	return true, if from then `Carries the {weapon}, taken from {state.roster[from].name or Config.byKey[from].name}.`
		else `Carries the {weapon}.`
end

-- Restricted players only: hire character `key` for cash (Config.HIRE_PRICE); owned already, a star up.
function ACTIONS.hire(player, state, key)
	if player:GetAttribute("GachaAllowed") == true then
		return false, "Recruit from the crate."
	end
	local character = typeof(key) == "string" and Config.byKey[key]
	local cash = cashOf(player)
	if not character or not cash then
		return false, "Invalid character."
	end
	local member = state.roster[key]
	if member and member.stars >= Config.MAX_STARS then
		return false, "Already at max stars."
	end
	local price = Config.hirePrice(character.rarity, state.paidRolls)
	if cash.Value < price then
		return false, "Not enough cash."
	end
	cash.Value -= price
	state.paidRolls += 1
	local stars, duplicate = Config.recruit(state.roster, key)
	return true, if duplicate then `{character.name} is now {stars} stars.` else `{character.name} joined the crew.`
end

-- ===== Levels and training (B5) =====

-- Lines from one frame go out together, one per line, from start()'s Heartbeat (B6: an attribute set twice in a frame
-- replicates only the last, so a Goldie share and a level from the same job would lose one; a flush on the caller's
-- thread dies with the caller's script).
local newsCount = 0
local newsPending: { [Player]: { string } } = {}
local goldieAtm: { [Player]: number } = {} -- os.clock() when Thomas Shelby can double an ATM again
local function news(player: Player, text: string)
	local lines = newsPending[player]
	if lines then
		table.insert(lines, text)
	else
		newsPending[player] = { text }
	end
end

RosterService.news = news -- (Crew.CrewService: Lookout Lou, and Crew.CrewAbilities' news)

local function nameOf(state: State, key: string): string
	local member = state.roster[key]
	return member and member.name or Config.byKey[key].name
end

local function clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- The member in training reaches its next level now. Returns the news line.
local function finishTraining(player: Player, state: State): string
	local key = state.trainKey
	local member = state.roster[key]
	state.trainKey, state.trainEnds = "", 0
	if not member then
		return "Training over."
	end
	member.level = math.min(member.level + 1, Config.capOf(key))
	if member.level >= Config.capOf(key) then
		member.xp = 0
	end
	local text = `{nameOf(state, key)} reached level {member.level}.`
	news(player, text)
	return text
end

-- `xp` to member `key` (a kill, a banked robbery): saved, and news on a level up.
local function gainXp(player: Player, state: State, key: string, xp: number)
	local member = state.roster[key]
	if not member then
		return
	end
	if Config.addXp(member, key, xp) > 0 then
		news(player, `{nameOf(state, key)} reached level {member.level}.`)
	end
	mirror(player, state)
	publish(player, state)
end

-- Train `key` one level: cash now (Config.trainCost), back after Config.trainSeconds; away from the crew meanwhile.
function ACTIONS.train(player, state, key)
	local member = typeof(key) == "string" and state.roster[key]
	if not member then
		return false, "Not in your roster."
	end
	if state.trainKey ~= "" then
		return false, if state.trainKey == key then "Already training." else `{nameOf(state, state.trainKey)} is training. One at a time.`
	end
	if member.level >= Config.capOf(key) then
		return false, "Already at max level."
	end
	local cash = cashOf(player)
	local price = Config.trainCost(key, member.level)
	if not cash or cash.Value < price then
		return false, "Not enough cash."
	end
	cash.Value -= price
	local seconds = Config.trainSeconds(member.level)
	state.trainKey, state.trainEnds = key, os.time() + seconds
	return true, `{nameOf(state, key)} is training: level {member.level + 1} in {clock(seconds)}.`
end

-- Finish the training now for cash by the time left (Config.rushCost).
function ACTIONS.rush(player, state)
	if state.trainKey == "" then
		return false, "No one is training."
	end
	local cash = cashOf(player)
	local price = Config.rushCost(state.trainEnds - os.time())
	if not cash or cash.Value < price then
		return false, "Not enough cash."
	end
	cash.Value -= price
	return true, finishTraining(player, state)
end

-- The crew menu's one remote (Crew.Remotes.Manage): `action` with its two arguments. Returns ok and a message.
function RosterService.manage(player: Player, action: unknown, a: unknown, b: unknown): (boolean, string)
	local state = states[player]
	local run = typeof(action) == "string" and ACTIONS[action]
	if not state or not run then
		return false, if state then "Invalid action." else "Still loading. Try again in a moment."
	end
	if busy[player] then
		return false, "One moment."
	end
	busy[player] = true
	local ok, okAction, message = pcall(run, player, state, a, b)
	busy[player] = nil
	if not ok then
		warn("[Crew] manage " .. tostring(action) .. ": " .. tostring(okAction))
		return false, "Something went wrong. Try again."
	end
	if okAction then
		settle(player, state, true)
	end
	return okAction, message
end

-- A member with `ability` (Config.ability: its own key, or the one an icon reuses) out in one of the owner's open city
-- slots (not away training), and its key; or nil (B6: The Boss; Thomas Shelby's money since 2026-12-07 night).
local function outInCity(player: Player, state: State, ability: string): (Config.Member?, string?)
	local isOpen = open(player, state)
	for slot = 1, Config.FOLLOWERS do
		local key = state.slots[slot]
		if key ~= "" and Config.ability(key) == ability and isOpen(slot) and key ~= state.trainKey and state.roster[key] then
			return state.roster[key], key
		end
	end
	return nil, nil
end

-- Where the one on loan walks: the first place none of the player's own crew has (they took slot 1, and whoever walked there
-- was gone until the loan ended, 2026-12-24); with all three taken, the third.
local function guestSlot(player: Player, state: State?): number
	local isOpen = state and open(player, state)
	for slot = 1, Config.FOLLOWERS do
		local key = state and state.slots[slot]
		if not (state and isOpen and isOpen(slot) and state.roster[key] and key ~= state.trainKey) then
			return slot
		end
	end
	return Config.FOLLOWERS
end

-- What Crew.CrewService needs about the member in `slot`, or nil (no member, a closed slot, or away training): its key,
-- order (Config.orderOf), first target, gear, name, hold spot, and health and damage multipliers (Config.memberStats).
export type SlotMember = { key: string, order: string, target: string, gear: string?, name: string, level: number,
	hold: Vector3?, health: number, damage: number, at: Vector3? }
function RosterService.slotMember(player: Player, slot: number): SlotMember?
	local state = states[player]
	local guest = guests[player]
	if guest and slot == guestSlot(player, state) then
		local health, damage = Config.memberStats(guest.key, guest.level, 1, false)
		return { key = guest.key, order = "Follow", target = "Nearest", gear = Config.defaultGear(guest.key),
			name = Config.byKey[guest.key].name, level = guest.level, hold = nil, health = health, damage = damage }
	end
	if not state or waiting[player] or not open(player, state)(slot) then
		return nil
	end
	local key = state.slots[slot]
	local member = state.roster[key]
	if not member or key == state.trainKey then
		return nil
	end
	local health, damage = Config.memberStats(key, member.level, member.stars, outInCity(player, state, "TheBoss") ~= nil)
	local order = Config.orderOf(member, slot)
	local hold = holds[player] and holds[player][key]
	local land = landing[player]
	if order == "Hold" and not hold then
		order = "Follow"
	end
	return {
		key = key,
		order = order,
		target = member.target or "Nearest",
		gear = if not Config.OWN_WEAPON[key] and member.gear and gearAllowed(player, key, member.gear) then member.gear
			else Config.defaultGear(key),
		name = nameOf(state, key),
		level = member.level, -- (its plate's chip: CrewService.showLevel)
		hold = hold,
		health = health,
		damage = damage,
		at = if land and land.key == key and os.clock() < land.by then land.at else nil,
	}
end

-- True keeps the player's own crew back (the cab with the first one is not there yet), false lets them out.
function RosterService.holdBack(player: Player, on: boolean)
	waiting[player] = if on then true else nil
end
-- When `key` comes out in the next seconds they stand at `at`, not behind the player.
function RosterService.land(player: Player, key: string, at: Vector3)
	landing[player] = { key = key, at = at, by = os.clock() + 4 }
end

-- `key` walks with the player for now, beside their own crew, at `level` and 1 star; nil sends them off.
function RosterService.setGuest(player: Player, key: string?, level: number?)
	guests[player] = if key and Config.byKey[key] then { key = key, level = level or 1 } else nil
	player:SetAttribute("CrewGuestLevel", if key then level or 1 else nil) -- (the strip's chip)
	player:SetAttribute("CrewGuest", if guests[player] then key else nil)
end
function RosterService.guest(player: Player): string?
	return guests[player] and guests[player].key
end

-- The roster as it is, for the tycoon (read only): { [key] = { stars, level, ... } }, or nil while it loads.
function RosterService.roster(player: Player): { [string]: Config.Member }?
	return states[player] and states[player].roster
end

-- The place with the player somebody can take: the first open empty one, else the last open one and who walks there.
function RosterService.place(player: Player): (number?, string?)
	local state = states[player]
	local isOpen = state and open(player, state)
	local last: number? = nil
	for slot = 1, Config.FOLLOWERS do
		if state and isOpen and isOpen(slot) then
			if state.slots[slot] == "" or not state.roster[state.slots[slot]] then
				return slot, nil
			end
			last = slot
		end
	end
	return last, if state and last then state.slots[last] else nil
end

-- Look at the posts again (a new one was bought, the tycoon loaded).
function RosterService.refresh(player: Player)
	local state = states[player]
	if state then
		settle(player, state)
	end
end

-- Take `key` out of its slot: they go to work. True when they are in the roster and not away training.
function RosterService.release(player: Player, key: string): boolean
	local state = states[player]
	if not state or not state.roster[key] or state.trainKey == key then
		return false
	end
	local slot = table.find(state.slots, key)
	if slot then
		state.slots[slot] = ""
	end
	return true
end

-- The training timer (once a second, offline time included) and the XP sources. Called once by Crew.CrewServer.
function RosterService.start()
	RunService.Heartbeat:Connect(function()
		if next(newsPending) then
			for player, lines in newsPending do
				newsCount += 1
				player:SetAttribute("CrewNews", `{table.concat(lines, "\n")}|{newsCount}`)
			end
			table.clear(newsPending)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.time()
			for player, state in states do
				if state.trainKey ~= "" and now >= state.trainEnds then
					finishTraining(player, state)
					settle(player, state, true)
				end
			end
		end
	end)
	-- a crew member's kill: Blaster.Events.Eliminated(attacker, humanoid, ...) with the member's model as the attacker
	local eliminated = ServerScriptService:FindFirstChild("Blaster") and ServerScriptService.Blaster:FindFirstChild("Events")
		and ServerScriptService.Blaster.Events:FindFirstChild("Eliminated")
	if eliminated and eliminated:IsA("BindableEvent") then
		eliminated.Event:Connect(function(attacker: any)
			if typeof(attacker) ~= "Instance" or not attacker:IsA("Model") then
				return
			end
			local key = attacker:GetAttribute("CrewKey")
			local owner = Players:GetPlayerByUserId(tonumber(attacker:GetAttribute("CrewOwner")) or 0)
			local state = owner and states[owner]
			if state and typeof(key) == "string" then
				gainXp(owner :: Player, state, key, Config.XP_KILL)
			end
		end)
	end
	-- a banked robbery: XP to each member in the owner's city slots (not one away training)
	local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents) :: any
	HeistEvents.connect(function(kind: string, _location: string, player: Player, amount: number?, before: number?)
		if kind == "atm" then -- Thomas Shelby: an ATM pays double while he is out, once per GOLDIE_ATM_EVERY
			local state, cash, paid = states[player], cashOf(player), math.floor(tonumber(amount) or 0)
			local goldie = state and select(2, outInCity(player, state, "RazorTom")) -- (its key: the name in the news)
			if state and goldie and cash and paid > 0 and os.clock() >= (goldieAtm[player] or 0) then
				goldieAtm[player] = os.clock() + Config.GOLDIE_ATM_EVERY
				cash.Value += paid
				news(player, `{nameOf(state, goldie)} doubled that ATM: {paid} more cash.`)
			end
			return
		end
		local state = kind == "banked" and states[player]
		if not state then
			return
		end
		-- Thomas Shelby (Goldie's in B6; Agent 47 took that slot, 2026-12-07 night): a share more of the job while he is out
		local cash = cashOf(player)
		local bonus = math.floor((tonumber(amount) or 0) * Config.GOLDIE_BONUS)
		local _, goldie = outInCity(player, state, "RazorTom")
		if cash and bonus > 0 and goldie then
			cash.Value += bonus
			news(player, `{nameOf(state, goldie)} got you {bonus} more cash from the job.`)
		end
		if (before or 0) > 0 then
			return -- (their XP comes once a robbery, not once a trip)
		end
		local isOpen = open(player, state)
		for slot = 1, Config.FOLLOWERS do
			local key = state.slots[slot]
			local member = state.roster[key]
			if member and isOpen(slot) and key ~= state.trainKey then
				if Config.addXp(member, key, Config.XP_SCORE) > 0 then
					news(player, `{nameOf(state, key)} reached level {member.level}.`)
				end
			end
		end
		mirror(player, state)
		publish(player, state)
	end)
end

function RosterService.forget(player: Player)
	states[player] = nil
	busy[player] = nil
	holds[player] = nil
	newsPending[player] = nil
	goldieAtm[player] = nil
	guests[player], waiting[player], landing[player] = nil, nil, nil
end

Players.PlayerRemoving:Connect(RosterService.forget)

return RosterService

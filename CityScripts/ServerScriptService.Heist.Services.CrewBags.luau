--!strict
-- Crew bags (2026-12-09 evening, developer: "When you rob places, I wnat the crew to spread out and help you rob, tehy can
-- also carry duffel bag sizes for you too actually"; pickers "Rob + own duffel", "By rarity"). The cash a player's crew
-- member robbed (Crew.CrewRobbery) lives here and only here, in server memory like the players' own bags
-- (BankInstance's duffels: no rejoin, crash or server-hop turns one into money). Each bag belongs to one run of one
-- robbery (its BankInstance and run id): it counts and banks only while that run is Active and its owner takes part.
-- The locations' getaways bank it with the owner's own bag (LocationServer, HeistServer: `total` in getDuffel,
-- `claim` in the payout), so a player whose own bag is empty still banks the crew's.
--   add(owner, bank, member, amount)   into member's bag (member: any key, its slot)
--   bag(owner, member, bank?) -> n     one member's bag (0 when stale, or of another bank)
--   total(owner, bank) -> n            all of owner's crew bags for bank's current run
--   claim(owner, bank) -> n            total, then emptied (the payout)
--   take(owner, member) -> (n, bank?)  one member's bag, emptied (it died: Crew.CrewRobbery drops it)
--   forget(owner)                      the owner left
--   register(bank, location)           a location server names its bank (LocationServer, HeistServer)
-- The owner's attributes CrewBag (the total of their live bags) and CrewBagAt (that run's location) are what HeistClient
-- shows (the CREW line on the bag row, the getaway widget with an empty own bag).
local CrewBags = {}

type Bag = { amount: number, bank: any, runId: number }
local bags: { [Player]: { [any]: Bag } } = {}
local names: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any

function CrewBags.register(bank: any, location: string)
	names[bank] = location
end

local function live(bag: Bag): boolean
	local bank = bag.bank
	return bank:GetState() == "Active" and bank:GetRunId() == bag.runId
end

local function publish(owner: Player)
	local sum, at = 0, nil
	for _, bag in bags[owner] or {} do
		if live(bag) and bag.bank:IsParticipant(owner) then
			sum += bag.amount
			at = names[bag.bank]
		end
	end
	owner:SetAttribute("CrewBag", if sum > 0 then math.floor(sum) else nil)
	owner:SetAttribute("CrewBagAt", if sum > 0 then at else nil)
end
CrewBags.publish = publish

function CrewBags.add(owner: Player, bank: any, member: any, amount: number)
	if type(amount) ~= "number" or amount <= 0 or amount ~= amount or amount == math.huge then
		return
	end
	local mine = bags[owner] or {}
	bags[owner] = mine
	local bag = mine[member]
	if not bag or bag.bank ~= bank or not live(bag) then
		bag = { amount = 0, bank = bank, runId = bank:GetRunId() }
		mine[member] = bag
	end
	bag.amount += amount
	publish(owner)
end

function CrewBags.bag(owner: Player, member: any, bank: any?): number
	local bag = bags[owner] and bags[owner][member]
	if not bag or not live(bag) or (bank ~= nil and bag.bank ~= bank) then
		return 0
	end
	return bag.amount
end

function CrewBags.total(owner: Player, bank: any): number
	local mine = bags[owner]
	if not mine or next(mine) == nil then
		return 0 -- (no crew bags: the bank is not asked, so a spec's stand-in bank needs nothing more)
	end
	if bank:GetState() ~= "Active" or not bank:IsParticipant(owner) then
		return 0
	end
	local sum = 0
	for _, bag in mine do
		if bag.bank == bank and live(bag) then
			sum += bag.amount
		end
	end
	return sum
end

function CrewBags.claim(owner: Player, bank: any): number
	local sum = CrewBags.total(owner, bank)
	if sum > 0 then
		for member, bag in bags[owner] do
			if bag.bank == bank then
				bags[owner][member] = nil
			end
		end
		publish(owner)
	end
	return sum
end

function CrewBags.take(owner: Player, member: any): (number, any?)
	local bag = bags[owner] and bags[owner][member]
	if not bag then
		return 0, nil
	end
	bags[owner][member] = nil
	publish(owner)
	return if live(bag) then bag.amount else 0, bag.bank
end

function CrewBags.forget(owner: Player)
	bags[owner] = nil
end

return CrewBags

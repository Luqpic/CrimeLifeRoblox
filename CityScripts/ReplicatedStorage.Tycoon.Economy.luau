--!strict
-- The tycoon's sums, all pure: income, workers, heat, the cash box, hauls, what is on offer and what it costs.
-- The model behind the numbers is tools/tycoon/pacing.py (vault: 85 Tycoon Mechanism/Tycoon Economy).
local Catalog = require(script.Parent.Catalog)

local Economy = {}

Economy.BASE = 10 -- dollars a second before any gain
Economy.HOT = 3 -- loot in the machines
Economy.HOT_SECONDS = 240 -- what one load gives
Economy.UNMANNED, Economy.BEST, Economy.OTHER = 0.4, 0.6, 0.2 -- nobody 40%, the best worker +60%, every other +20%
Economy.TRADE = 1.5 -- a worker at their own trade
Economy.HAND = 1.5 -- while the player works a machine beside them
Economy.REP = 2 -- income for each Go Bigger
Economy.PART_CASH = 50 -- a part crushed by hand
Economy.CAR_CASH = 1000 -- a stolen car brought home
Economy.HAUL_SECONDS = 120 -- a robbery brought home pays at least this much income ...
Economy.HAUL_FULL = 2000 -- ... from this much loot on (one register); less loot, less of it
Economy.HAUL_EXTRA = 20 -- s of income more for each $1,000 past that: the big places are worth their time
Economy.STASH = 0.5 -- of a robbery's cash paid on the spot, the rest at home
Economy.TURF_SECONDS = 4 -- a held turf pays this much income a minute
Economy.ATM_SECONDS = 20 -- a street ATM
Economy.SUPPLY_SECOND = 125 -- dollars of a stolen supply's price at the supplier that are worth one second
Economy.CASH_SECOND = 25 -- dollars of a gang member's old cash drop that are worth one second
Economy.BOX_SECONDS = 600 -- what the cash box holds
Economy.OFFLINE_RATE, Economy.OFFLINE_SECONDS = 0.5, 7200
Economy.REBUILD_SECONDS = 35 -- a room you had before a Go Bigger costs this much income
Economy.TAKE_SECONDS = 120 -- nothing in the city ever takes more of your cash than this much income

local RARITY = { Common = 1, Rare = 1.25, Epic = 1.6, Legendary = 2 } :: { [string]: number }

type Set = { [string]: boolean }

-- Two figures, the way prices read: 4,730 -> 4,700.
function Economy.nice(x: number): number
	if x <= 0 then
		return 0
	end
	local m = if x >= 10 then 10 ^ (#tostring(math.floor(x)) - 2) else 1
	return math.max(math.round(x / m), 1) * m
end

function Economy.quality(rarity: string, stars: number, atTrade: boolean?): number
	return ((RARITY[rarity] or 1) + 0.1 * (stars - 1)) * (if atTrade then Economy.TRADE else 1)
end

-- What `owned` gives before workers: 10 times every gain.
function Economy.base(owned: Set): number
	local total = Economy.BASE
	for id, has in owned do
		local buy = has and Catalog.byId[id]
		if buy then
			total *= 1 + buy.gain
		end
	end
	return total
end

function Economy.staff(qualities: { number }): number
	local best, sum = 0, 0
	for _, q in qualities do
		best = math.max(best, q)
		sum += q
	end
	return Economy.UNMANNED + Economy.BEST * best + Economy.OTHER * (sum - best)
end

-- Dollars a second. Nothing runs without a press in the first run; later runs have their name behind them.
function Economy.income(owned: Set, qualities: { number }, hot: boolean, run: number?): number
	local r = run or 0
	if r == 0 and not owned.PowerPress then
		return 0
	end
	return Economy.base(owned) * Economy.staff(qualities) * Economy.REP ^ r * (if hot then Economy.HOT else 1)
end

-- When the machines go cold after one more load (`seconds`: a runner's small one). Shelves let a second load wait its turn.
function Economy.heat(now: number, hotUntil: number, shelves: boolean, seconds: number?): number
	local cap = if shelves then Economy.HOT_SECONDS * 2 else Economy.HOT_SECONDS
	return math.min(math.max(hotUntil, now) + (seconds or Economy.HOT_SECONDS), now + cap)
end

-- What a robber gets on the spot (Heist.Services.Stash), and what waits at home (HaulService): the rest of it, or of
-- `seconds` of income when that is more; `tip` = the share a tipped robbery pays on top.
function Economy.stash(amount: number): number
	return math.ceil(amount * Economy.STASH)
end
-- The income a haul of `amount` is worth. Two bags out of one robbery are worth what one big bag is: the second counts from
-- where the first ended (`before`), so running home with every register pays nothing extra.
function Economy.haulSeconds(amount: number, before: number?): number
	local function worth(x: number): number
		return Economy.HAUL_SECONDS * math.min(1, x / Economy.HAUL_FULL) + Economy.HAUL_EXTRA * math.max(0, x - Economy.HAUL_FULL) / 1000
	end
	return worth((before or 0) + amount) - worth(before or 0)
end
function Economy.haulRest(incomePerSec: number, amount: number, seconds: number, tip: number?): number
	local whole = math.max(amount, math.floor(incomePerSec * seconds))
	return whole + math.floor(whole * (tip or 0)) - Economy.stash(amount)
end

-- The city pays in seconds of your own income, never less than its old number; and takes no more than two minutes of it.
function Economy.city(incomePerSec: number, seconds: number, least: number): number
	return math.max(least, math.floor(incomePerSec * seconds))
end
function Economy.take(incomePerSec: number, amount: number): number
	return math.min(amount, math.max(100, math.floor(incomePerSec * Economy.TAKE_SECONDS)))
end

function Economy.boxCap(owned: Set, incomePerSec: number): number
	return math.floor(incomePerSec * Economy.BOX_SECONDS * (if owned.CashBox then 2 else 1))
end

function Economy.offline(seconds: number, incomePerSec: number): number
	return math.floor(math.clamp(seconds, 0, Economy.OFFLINE_SECONDS) * incomePerSec * Economy.OFFLINE_RATE)
end

local function roomDone(owned: Set, room: string): boolean
	for _, buy in Catalog.inRoom[room] do
		if not owned[buy.id] then
			return false
		end
	end
	return true
end

-- What the player may buy now: one thing before the press, then the next three; after a Go Bigger whole rooms, one tap
-- each ("room:Bar"); "GoBigger" once everything stands and there is a next run to open.
function Economy.offers(owned: Set, run: number?): { string }
	local out = {}
	if (run or 0) == 0 then
		local most = if owned.PowerPress then 3 else 1
		for _, buy in Catalog.BUYS do
			if not owned[buy.id] then
				table.insert(out, buy.id)
				if #out == most then
					return out
				end
			end
		end
		if #out == 0 then
			table.insert(out, "GoBigger")
		end
		return out
	end
	for _, room in Catalog.ROOMS do
		if not roomDone(owned, room) then
			table.insert(out, "room:" .. room)
			if #out == 3 then
				break
			end
		end
	end
	return out
end

-- The ids an offer adds, its price and its name; nil for something that does not exist.
function Economy.offer(id: string, owned: Set, run: number?): ({ string }?, number, string)
	local buy = Catalog.byId[id]
	if buy then
		return { id }, buy.price, buy.label
	end
	if id == "GoBigger" then
		return {}, Catalog.GO_BIGGER, "GO BIGGER"
	end
	local room = string.match(id, "^room:(%a+)$")
	local list = room and Catalog.inRoom[room]
	if not list then
		return nil, 0, ""
	end
	local ids = {}
	for _, item in list do
		if not owned[item.id] then
			table.insert(ids, item.id)
		end
	end
	return ids, Economy.nice(Economy.REBUILD_SECONDS * Economy.base(owned) * Economy.REP ^ (run or 0)), room .. " back"
end

-- $1,234 / $12.3K / $1.2M for signs and lines that must stay short.
function Economy.short(amount: number): string
	local n = math.floor(amount)
	if n < 100000 then
		local s = tostring(n)
		repeat
			local count
			s, count = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
		until count == 0
		return s
	end
	for _, unit in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } :: { { any } } do
		if n >= unit[1] then
			return (string.gsub(string.format("%.1f", math.floor(n / unit[1] * 10) / 10), "%.0$", "")) .. unit[2]
		end
	end
	return tostring(n)
end

return Economy

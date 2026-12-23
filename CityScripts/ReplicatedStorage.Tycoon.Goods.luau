--!strict
-- What the rooms make for the city (2026-12-23, vault How It All Connects "One haul makes one good"): from the Radio Desk on
-- each load brought home leaves one good on the emptiest shelf; walking off the plot takes one of each along by itself.
-- Tycoon.GoodsService decides, TycoonGoods draws the shelves and the strip.
local Goods = {}

export type Good = { id: string, needs: string, shelf: string, name: string, line: string, chip: string, used: string, icon: string } -- chip, used: at most 18 letters (the strip)

Goods.START = "RadioDesk" -- nothing is made before this is owned
Goods.PLATE = 50 -- damage a plate takes
Goods.TIP = 0.25 -- what a tipped robbery pays on top
Goods.LIST = {
	{ id = "plate", needs = "PowerPress", shelf = "KitFoundry", name = "Armour Plate", line = "Takes the next 50 damage.", chip = "TAKES 50 DAMAGE", used = "BROKE", icon = "Armor" },
	{ id = "round", needs = "BarCounter", shelf = "KitBar", name = "House Round", line = "Each of your crew shrugs off one knock-down.", chip = "CREW GETS UP ONCE", used = "YOUR CREW GOT UP", icon = "Crew" },
	{ id = "tip", needs = "RadioDesk", shelf = "KitDispatch", name = "Tip", line = "One robbery pays 25% more.", chip = "WAITS FOR A JOB", used = "PAID 25% MORE", icon = "Map" },
} :: { Good }
Goods.byId = {} :: { [string]: Good }
for _, good in Goods.LIST do
	Goods.byId[good.id] = good
end

type Counts = { [string]: number }

function Goods.cap(owned: { [string]: boolean }): number
	return if owned.SecondShelves then 4 else 2
end

-- Shelf and pocket together: what is out in a kit keeps its place. `opened`: what in the kit is used already (a plate that
-- took a hit) and will not lie on a shelf again.
function Goods.total(goods: Counts, kit: Counts, opened: { [string]: boolean }?): Counts
	local out = {}
	for _, good in Goods.LIST do
		out[good.id] = (goods[good.id] or 0) + (if opened and opened[good.id] then 0 else kit[good.id] or 0)
	end
	return out
end

-- What the next load makes: the good there is least of, the list's order on a tie; nil when every shelf is full.
function Goods.next(goods: Counts, kit: Counts, owned: { [string]: boolean }): string?
	if not owned[Goods.START] then
		return nil
	end
	local total = Goods.total(goods, kit)
	local best: string?, least = nil, Goods.cap(owned)
	for _, good in Goods.LIST do
		if owned[good.needs] and total[good.id] < least then
			best, least = good.id, total[good.id]
		end
	end
	return best
end

-- One of each off the shelves, into the pockets; the ids taken.
function Goods.pack(goods: Counts, kit: Counts): { string }
	local took = {}
	for _, good in Goods.LIST do
		if (goods[good.id] or 0) > 0 and (kit[good.id] or 0) == 0 then
			goods[good.id] -= 1
			kit[good.id] = 1
			table.insert(took, good.id)
		end
	end
	return took
end

return Goods

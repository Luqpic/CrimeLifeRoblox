--!strict
-- The tycoon's buys in the order they are offered (run 1 "Corner Crew": 26 of them). Prices and gains come from
-- tools/tycoon/pacing.py; change them there first, then here. `post` = a crew member can work there; `trade` is the trade
-- that is half again as good at it (Crew.Config.TRADES). Each id is a Model in ServerStorage.TycoonTemplate.Purchases.
local Catalog = {}

export type Buy = { id: string, room: string, label: string, price: number, gain: number, post: boolean?, trade: string?, job: string? }

Catalog.BUYS = {
	{ id = "PowerPress", room = "Foundry", label = "Power Press", price = 250, gain = 0, post = true, trade = "Scrap", job = "Press" },
	{ id = "Feeder1", room = "Foundry", label = "Scrap Feeder 1", price = 300, gain = 0.60 },
	{ id = "Conveyor", room = "Foundry", label = "Conveyor", price = 580, gain = 0.40 },
	{ id = "Feeder2", room = "Foundry", label = "Scrap Feeder 2", price = 900, gain = 0.35 },
	{ id = "LoaderSpot", room = "Foundry", label = "Loader's Spot", price = 1300, gain = 0.15, post = true, trade = "Scrap", job = "Loader" },
	{ id = "Moulder", room = "Foundry", label = "Moulder", price = 2100, gain = 0.30 },
	{ id = "Feeder3", room = "Foundry", label = "Scrap Feeder 3", price = 3000, gain = 0.22 },
	{ id = "CashBox", room = "Foundry", label = "Bigger Cash Box", price = 4000, gain = 0.10 },
	{ id = "BarCounter", room = "Bar", label = "Bar Counter", price = 4700, gain = 0.12, post = true, trade = "Bar", job = "Bartender" },
	{ id = "Stools", room = "Bar", label = "Stools and Regulars", price = 6700, gain = 0.12 },
	{ id = "Feeder4", room = "Foundry", label = "Scrap Feeder 4", price = 12000, gain = 0.16 },
	{ id = "LootShelves", room = "Warehouse", label = "Loot Shelves", price = 14000, gain = 0.10 },
	{ id = "SorterSpot", room = "Foundry", label = "Sorter's Spot", price = 16000, gain = 0.08, post = true, trade = "Scrap", job = "Sorter" },
	{ id = "Feeder5", room = "Foundry", label = "Scrap Feeder 5", price = 22000, gain = 0.13 },
	{ id = "OrderBoard", room = "Reception", label = "Order Board", price = 25000, gain = 0.08 },
	{ id = "Jukebox", room = "Bar", label = "Jukebox", price = 29000, gain = 0.08 },
	{ id = "Feeder6", room = "Foundry", label = "Scrap Feeder 6", price = 33000, gain = 0.11 },
	{ id = "Forklift", room = "Warehouse", label = "Forklift", price = 37000, gain = 0.10 },
	{ id = "RadioDesk", room = "Dispatch", label = "Radio Desk", price = 43000, gain = 0.08, post = true, trade = "Runner", job = "Dispatcher" },
	{ id = "RunnersVan", room = "Dispatch", label = "Runner's Van", price = 56000, gain = 0.10 },
	{ id = "HydraulicPress", room = "Foundry", label = "Hydraulic Press", price = 65000, gain = 0.18 },
	{ id = "StageLights", room = "Bar", label = "Stage and Lights", price = 77000, gain = 0.08 },
	{ id = "SecondShelves", room = "Warehouse", label = "Second Shelves", price = 92000, gain = 0.08 },
	{ id = "SouthsideSign", room = "Reception", label = "Southside Sign", price = 99000, gain = 0.08 },
	{ id = "CityMapWall", room = "Dispatch", label = "City Map Wall", price = 110000, gain = 0.08 },
	{ id = "DoubleMoulder", room = "Foundry", label = "Double Moulder", price = 130000, gain = 0.15 },
} :: { Buy }

Catalog.GO_BIGGER = 360000 -- the price of the first Go Bigger
Catalog.RUNS = 1 -- runs with rooms to buy today; the next run's rooms wait for the builder

Catalog.byId = {} :: { [string]: Buy }
Catalog.ROOMS = {} :: { string } -- in the order their first buy comes
Catalog.inRoom = {} :: { [string]: { Buy } }
Catalog.POSTS = {} :: { string }
for _, buy in Catalog.BUYS do
	Catalog.byId[buy.id] = buy
	if not Catalog.inRoom[buy.room] then
		Catalog.inRoom[buy.room] = {}
		table.insert(Catalog.ROOMS, buy.room)
	end
	table.insert(Catalog.inRoom[buy.room], buy)
	if buy.post then
		table.insert(Catalog.POSTS, buy.id)
	end
end

return Catalog

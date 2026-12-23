--!strict
-- City map, plots, street ATMs and the first-score guide (Phase 1, 2026-11-30: [[2026-11-30 Phase 1 First Minute]]).
-- Tunables only; read by the server services in ServerScriptService.CityMap and by CityMapGui's controller.
local Config = {}

-- The square the map draws. World X runs left to right from X0, world Z top to bottom from Z0 (north, -Z, is up),
-- SPAN studs each way. Covers every road, building and plot of Workspace.Map (measured 2026-11-30).
Config.MAP = { X0 = -1480, Z0 = 700, SPAN = 3120 }

-- Plots are handed out nearest to the first robbery first (developer picker "Nearest to SlowFoods first").
Config.PLOT_ORDER = { "Plot3", "Plot1", "Plot2", "Plot4", "Plot5", "Plot6" }
-- The tycoon's compound on each plate (2026-12-23): degrees it is turned so its two gates meet the road. Plots 1 to 5 have
-- their road on the south side, Plot6 on the north (measured by rays).
Config.PLOT_FACING = { Plot1 = 0, Plot2 = 0, Plot3 = 0, Plot4 = 0, Plot5 = 0, Plot6 = 180 } :: { [string]: number }
-- The opening's first ride: a parked car about 230 studs of road from each gate (kerbside, on flat road, clear of parts;
-- measured along Traffic.RoadGraph 2026-12-23). The point on the road and the way it faces, in degrees.
Config.RIDES = {
	Plot1 = { at = Vector3.new(-93.5, 1, 1880.9), yaw = 90 }, Plot2 = { at = Vector3.new(-553.1, 1, 2251.9), yaw = -92 },
	Plot3 = { at = Vector3.new(-142.5, 1, 2229.9), yaw = 90 }, Plot4 = { at = Vector3.new(977.9, 1.06, 2912), yaw = 180 },
	Plot5 = { at = Vector3.new(535, 1.06, 3312.9), yaw = 90 }, Plot6 = { at = Vector3.new(331, 1.06, 3312.9), yaw = 90 },
} :: { [string]: { at: Vector3, yaw: number } }
Config.SPAWN_HEIGHT = 4 -- studs above the plate's top surface

-- The robberies the map shows: location name -> its markers folder (whose StatusBillboard carries the logo).
-- `door`: the marker outside the entrance (the seal's exit spawn) where routes end; the badge anchor floats above the
-- roof and the registers behind the counters have no walking path (measured 2026-11-30).
Config.ROBBERIES = {
	{ name = "SlowFoods", markers = "SlowFoodsMarkers", door = "SlowFoodsExitSpawn" },
	{ name = "Gas2Go", markers = "Gas2GoMarkers", door = "Gas2GoExitSpawn" },
	{ name = "Casino", markers = "CasinoMarkers", door = "CasinoExitSpawn" },
	{ name = "Bank", markers = "HeistMarkers", door = "ExitSpawn" },
	{ name = "NewsStation", markers = "NewsStationMarkers", door = "NewsStationExitSpawn" },
}

-- Street ATMs in Workspace.Map.Props (picker "Wire them, off the map"): hold to crack, cash straight in, 1 star.
Config.STREET_ATM = { CASH = 250, COOLDOWN = 300, HEAT = 1, REACH = 16 }

-- Routes: one request a second at most; arrival clears it; a waypoint every SPACING studs.
Config.ROUTE = { MIN_INTERVAL = 1, ARRIVE = 30, SPACING = 8 }

-- The guided first robbery (pickers "SlowFoods", "Auto steps + route", "One free crate roll").
Config.FIRST_SCORE = {
	LOCATION = "SlowFoods",
	ARRIVE = 110, -- horizontal studs from the location's anchor that count as arrived
	TITLE = "FIRST SCORE",
	STEPS = {
		"Head to SlowFoods",
		"Hold your Crowbar and start the robbery",
		"Fill your bag at the registers",
		"Get clear of the building to bank it",
	},
	DONE = 5,
	SKIPPED = -1,
	NOT_NEW = -2, -- a profile that already played before the guide existed
}

return Config

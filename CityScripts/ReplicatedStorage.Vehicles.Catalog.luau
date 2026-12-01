--!strict
-- Cars for sale, and what the garage can change on them (2026-12-01; developer: "I want to add cars ... you can buy
-- different cars and you can spawn where you want"; picked "Cash only" and OBT's full set: paint, rims, underglow,
-- upgrades). Shared by VehicleService (prices, checks) and VehicleClient (the garage). Every price is cash.
-- Bodies are the GlazzVex "Low Poly Cars Pack" (Creator Store 78100533916748), split into body and wheels, rigged
-- in ReplicatedStorage.Vehicles.Cars to OBT's Chassis contract. Paints are recoloured copies of each car's own
-- texture (Art/Cars/Paint, uploaded to the developer's account).

export type Car = {
	key: string,
	name: string,
	blurb: string,
	price: number,
	order: number,
	speed: number, -- TopSpeed, studs/s
	accel: number, -- Torque, studs/s^2
	grip: number,
	steer: number, -- degrees
	paints: { [string]: string },
}

local Catalog = {}

Catalog.PAINTS = { "Factory", "Red", "Black", "White", "Lime", "Gold", "Navy" }
Catalog.PAINT_COLOR = {
	Factory = Color3.fromRGB(150, 160, 190),
	Red = Color3.fromRGB(214, 52, 52),
	Black = Color3.fromRGB(30, 30, 36),
	White = Color3.fromRGB(235, 235, 240),
	Lime = Color3.fromRGB(150, 220, 40),
	Gold = Color3.fromRGB(230, 170, 40),
	Navy = Color3.fromRGB(40, 60, 150),
}
Catalog.PAINT_PRICE = 500 -- each paint other than Factory, once per car

-- Rims: the wheel of another car, fitted to this one. Free to swap once the car is owned.
Catalog.RIMS = { "Stock", "Mobster", "Wagon", "Hatch", "Cruiser", "Cab", "CrewVan" }
Catalog.RIM_PRICE = 750

Catalog.GLOWS = { "None", "Lime", "Cyan", "Pink", "Red", "Gold", "White" }
Catalog.GLOW_COLOR = {
	Lime = Color3.fromRGB(183, 240, 58),
	Cyan = Color3.fromRGB(60, 220, 255),
	Pink = Color3.fromRGB(255, 80, 200),
	Red = Color3.fromRGB(255, 60, 60),
	Gold = Color3.fromRGB(255, 200, 60),
	White = Color3.fromRGB(240, 240, 255),
}
Catalog.GLOW_PRICE = 1000

-- Upgrades: three levels each, bought in order. Each level adds a share of the car's own stat.
Catalog.UPGRADES = { "Engine", "Tyres", "Handling" }
Catalog.UPGRADE_LEVELS = 3
Catalog.UPGRADE_PRICE = { 1500, 3500, 7000 } -- level 1, 2, 3
Catalog.UPGRADE_STEP = { Engine = 0.08, Tyres = 0.1, Handling = 0.08 }

local CARS: { Car } = {
	{ key = "Hatch", name = "Getaway Hatch", blurb = "Small, quick and easy to hide.", price = 2500, order = 1,
		speed = 78, accel = 42, grip = 1.35, steer = 34,
		paints = { Red = "rbxassetid://83012656007161", Black = "rbxassetid://77791580687184", White = "rbxassetid://132503151800056", Lime = "rbxassetid://114637527854108", Gold = "rbxassetid://138093671158453", Navy = "rbxassetid://115297565690131" } },
	{ key = "Wagon", name = "Hauler Wagon", blurb = "Room in the back for the whole crew's loot.", price = 6000, order = 2,
		speed = 82, accel = 40, grip = 1.3, steer = 32,
		paints = { Red = "rbxassetid://86315955101197", Black = "rbxassetid://116939209820473", White = "rbxassetid://87898415446227", Lime = "rbxassetid://129664602389664", Gold = "rbxassetid://126495940397796", Navy = "rbxassetid://107704007515068" } },
	{ key = "Cruiser", name = "Cruiser", blurb = "A long sedan that eats the highway.", price = 12000, order = 3,
		speed = 92, accel = 44, grip = 1.3, steer = 30,
		paints = { Red = "rbxassetid://84607797554816", Black = "rbxassetid://91190771824976", White = "rbxassetid://108007019338345", Lime = "rbxassetid://74815871866062", Gold = "rbxassetid://128088455458454", Navy = "rbxassetid://127439232672327" } },
	{ key = "Cab", name = "City Cab", blurb = "Nobody looks twice at a cab.", price = 18000, order = 4,
		speed = 96, accel = 46, grip = 1.35, steer = 31,
		paints = { Red = "rbxassetid://86875719613131", Black = "rbxassetid://134652067189413", White = "rbxassetid://119345657967543", Lime = "rbxassetid://109501261846611", Gold = "rbxassetid://136131235472038", Navy = "rbxassetid://126111044662560" } },
	{ key = "CrewVan", name = "Crew Van", blurb = "Heavy, steady and built for big jobs.", price = 25000, order = 5,
		speed = 86, accel = 38, grip = 1.45, steer = 28,
		paints = { Red = "rbxassetid://102985829327627", Black = "rbxassetid://119920873212505", White = "rbxassetid://97181276617497", Lime = "rbxassetid://83857991626204", Gold = "rbxassetid://108147744495194", Navy = "rbxassetid://106574592487956" } },
	{ key = "Mobster", name = "Mobster Classic", blurb = "An old-school ride for a boss.", price = 40000, order = 6,
		speed = 104, accel = 50, grip = 1.4, steer = 32,
		paints = { Red = "rbxassetid://103832526926024", Black = "rbxassetid://117090763447600", White = "rbxassetid://91567129315159", Lime = "rbxassetid://105219920242580", Gold = "rbxassetid://118824726306880", Navy = "rbxassetid://101307439245163" } },
}
Catalog.CARS = CARS
Catalog.BY_KEY = {} :: { [string]: Car }
for _, car in CARS do
	Catalog.BY_KEY[car.key] = car
end

-- Point-to-spawn (developer: "put your cursor anywhere in the viewport, if it's green it can spawn, if it's red,
-- something is blocking them"; picked "Near you, one car"): within SPAWN_RANGE studs of you, on ground flat enough,
-- with nothing in the car's box; one car out at a time; SPAWN_COOLDOWN seconds between two spawns.
Catalog.SPAWN_RANGE = 150
Catalog.SPAWN_COOLDOWN = 8
Catalog.MIN_UP = 0.85 -- the ground's normal . up (about 32 degrees of slope at most)

-- Car health (2026-12-02; picked "Bullets + hard crashes"): every car spawns with CAR_HEALTH; at 0 it explodes and its
-- owner waits WRECK_WAIT seconds before the garage gives them a new one (ServerScriptService.Vehicles.CarHealth).
Catalog.CAR_HEALTH = 100
Catalog.WRECK_WAIT = 30

-- The tune a car drives with: its own stats raised by its upgrade levels.
function Catalog.tune(key: string, upgrades: { [string]: number }?): { [string]: number }
	local car = Catalog.BY_KEY[key]
	local u = upgrades or {}
	local engine = 1 + (u.Engine or 0) * Catalog.UPGRADE_STEP.Engine
	local tyres = 1 + (u.Tyres or 0) * Catalog.UPGRADE_STEP.Tyres
	local handling = 1 + (u.Handling or 0) * Catalog.UPGRADE_STEP.Handling
	return {
		TopSpeed = car.speed * engine,
		Torque = car.accel * engine,
		Grip = car.grip * tyres,
		SteerAngle = car.steer * handling,
		Damping = 0.5 * handling,
	}
end

return Catalog

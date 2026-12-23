--!strict
-- Cars for sale, and what the garage can change on them (2026-12-01; developer: "I want to add cars ... you can buy
-- different cars and you can spawn where you want"; picked "Cash only" and OBT's full set: paint, rims, underglow,
-- upgrades). Shared by VehicleService (prices, checks) and VehicleClient (the garage). Every price is cash.
-- Bodies (since 2026-12-10; developer: "creating car models ... Build a variety of cars including the police cars",
-- picker "Replace the pack, clean stylized") are built in Blender (Art/Cars/build_cars.py) and rigged in
-- ReplicatedStorage.Vehicles.Cars to OBT's Chassis contract (Art/Cars/rig_cars.luau). The six old keys kept their
-- names (saved cars stay owned). Every face sits on one flat cell of a shared palette image, so a paint is one image
-- for every car (PAINT_TEXTURE, Art/Cars/Palettes); each car's own colours are its attribute FactoryTexture.
-- Since 2026-12-10 night every body is traced from the developer's blueprint sheets and sculpted in Sculta
-- (Art/Cars/Blueprints/gen_car.py); five more garage cars came with them (Offroad, TowTruck, Ambulance, Limo, Armored;
-- picker "Garage + traffic").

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
}

local Catalog = {}

-- (2026-12-11, developer: "add animations for driving and such") The seated clips (Route C: Blender/_skill/CrimeLife/
-- Civilians/drive_clips.py, uploaded to the group): waist and neck layers over the seated pose; the driver's hands are
-- VehicleService's steering IK. VehicleClient plays your own, VehicleService a police or traffic driver's DriveIdle,
-- CrewService a crew passenger's RideIdle. (2026-12-11 later, developer: "Driving animation looks awkward, take inspo
-- from OBT's driving animation"; picker "The OBT way": the lean, look-back and boost layers went (ids in the batch
-- note), both hands stay on the wheel, and the hop in and climb out are OBT's: CarHop, CarSeat, CarExitR, CarExitL,
-- full-body one-shots for SeatHop / VehicleClient: OBT's own uploads, the same group's (Blender/_enemies/ids.json Player_Car*),
-- timed for OBT's HOP and EXIT, which SeatHop copies; "" would mean the old way in and out.)
-- (2026-12-22) the seated pose for everyone in a car: a player's own (Roblox's sit), hips on the seat. Crew, police and
-- traffic drivers sat in 2506281703, which leaves the hips at standing height: 0.81 studs too high, heads out of the roofs.
Catalog.SIT_ID = "rbxassetid://507768133"
Catalog.SEAT_CLIPS = {
	DriveIdle = "rbxassetid://131453923278332", -- loop: leaning back a touch, a breath and a glance
	DriveCrash = "rbxassetid://105104499893765", -- one-shot: thrown forward by a hard hit, rebound, settle
	RideIdle = "rbxassetid://80073422621565", -- loop: a passenger leaning back, looking out and around
	CarHop = "rbxassetid://104117151492407", -- one-shot: a crouch, the push and the tuck in the air (0.8 s: SeatHop.HOP; a seat with no door)
	CarSeat = "rbxassetid://87939094083864", -- one-shot: landing in the seat, the dip and one bounce, into the seated pose
	CarExitR = "rbxassetid://123396508213680", -- one-shot: the right hand on the frame, over the side to the right, the landing and up (32 frames)
	CarExitL = "rbxassetid://84970218261650", -- the same to the left
	-- the front doors (2026-12-19, Blender/_skill/CrimeLife/Civilians/door_clips.py; SeatHop's OPEN, SHUT_AT, PUSH):
	DoorOpenL = "rbxassetid://89448112553313", -- standing at the left door: the right hand pulls it open (0.8 s)
	DoorOpenR = "rbxassetid://87565087324721", -- the right door, the left hand
	DoorShutL = "rbxassetid://100407516033017", -- seated: the left arm out for the door, pulled shut (0.6 s)
	DoorShutR = "rbxassetid://139208940914738", -- the right arm
	DoorPushL = "rbxassetid://130648621939085", -- seated: a shove out on the left door (0.5 s)
	DoorPushR = "rbxassetid://91101006561275", -- the right door
	-- the realistic way in and out (2026-12-21 night, developer: "The animation to enter vehicle is not like OBT, I want
	-- a more realistic approach"; Civilians/car_entry_clips.py; the root's path and timings: Vehicles.CarEntry), the
	-- player's and the crew's alike; CarHop / CarSeat / CarExit stay for a seat with no door
	CarEnterL = "rbxassetid://114886192841775", -- at the open left door: the turn, the roof edge, the inner leg in, the duck, sat, the outer leg in (1.5 s)
	CarEnterR = "rbxassetid://139279852554610", -- the right door
	CarLeaveL = "rbxassetid://97959300850104", -- seated: the outer leg out, the roof edge, the push up and out, standing (1.2 s)
	CarLeaveR = "rbxassetid://135204119054794", -- the right door
	DoorCloseL = "rbxassetid://78589114504834", -- standing outside: the left hand swings the door shut (upper body, 0.7 s)
	DoorCloseR = "rbxassetid://74454044118266", -- the right hand
	-- under the roof and out of the window (2026-12-22, Civilians/driveby_clips.py; Vehicles.RiderFit, Vehicles.DriveBy)
	SeatSlouch = "rbxassetid://138282244703839", -- loop: low-rider, laid back 55 degrees; played at the weight the roof needs
	WindowSmashL = "rbxassetid://124370223372834", -- upper body: the left elbow through the window (0.8 s, lands at frame 11)
	WindowSmashR = "rbxassetid://94147235204993", -- the right elbow
	LeanOut = "rbxassetid://140266253620881", -- loop, legs: out to the waist, knees on the seat, shins folded back inside
	-- the carjack (picker "Traffic + police, +1 star"; ServerScriptService.Vehicles.Carjack)
	CarjackL = "rbxassetid://71114208055820", -- at the driver's door: the yank, the lunge, the heave, the throw (1.8 s)
	JackedL = "rbxassetid://106417655603369", -- the driver: grabbed, dragged out over the sill, on the back on the ground (1.8 s)
}

-- Who drives `car`: its owner, or the player who stole it (Carjack's attribute Thief), as a UserId.
function Catalog.driverOf(car: Instance): number?
	return car:GetAttribute("Owner") or car:GetAttribute("Thief")
end

-- All four hop clips uploaded: the hop in and climb out are on (SeatHop on the server, VehicleClient here).
function Catalog.hopReady(): boolean
	for _, name in { "CarHop", "CarSeat", "CarExitR", "CarExitL" } do
		if (Catalog.SEAT_CLIPS[name] or "") == "" then
			return false
		end
	end
	return true
end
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
-- the palette image of each paint (the same for every car)
Catalog.PAINT_TEXTURE = {
	Red = "rbxassetid://93789106793195",
	Black = "rbxassetid://113828480476929",
	White = "rbxassetid://121509302543458",
	Lime = "rbxassetid://81590092900812",
	Gold = "rbxassetid://115557212339509",
	Navy = "rbxassetid://112174244112857",
}

-- Rims: a style from the rim pack (ReplicatedStorage.Vehicles.Rims), fitted to the car's wheel; Stock is the car's own
-- (attribute RimStyle). Free to swap once owned.
Catalog.RIMS = { "Stock", "Classic", "Sport", "Deep", "Steel", "Turbine", "Mesh", "Offroad", "Gold" }
-- rims bought before 2026-12-10 were another car's wheels: kept as the nearest style
Catalog.RIM_RENAMED = { Mobster = "Deep", Wagon = "Offroad", Hatch = "Sport", Cruiser = "Classic", Cab = "Steel", CrewVan = "Mesh" }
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

-- Prices by run (2026-12-23, developer: "use your car prices"): the first two are a beginner's; every other one is one to two
-- minutes of the tycoon's income at the end of its run: to the Cab run 1, to the Mobster run 2, the last four run 3.
local CARS: { Car } = {
	{ key = "Hatch", name = "Getaway Hatch", blurb = "Small, quick and easy to hide.", price = 2500, order = 1,
		speed = 78, accel = 42, grip = 1.35, steer = 34 },
	{ key = "Wagon", name = "Hauler SUV", blurb = "Room in the back for the whole crew's loot.", price = 6000, order = 2,
		speed = 84, accel = 40, grip = 1.35, steer = 31 },
	{ key = "Pickup", name = "Ranch Pickup", blurb = "An open bed and big wheels for rough ground.", price = 55000, order = 3,
		speed = 82, accel = 40, grip = 1.4, steer = 30 },
	{ key = "Cruiser", name = "Cruiser", blurb = "A long sedan that eats the highway.", price = 65000, order = 4,
		speed = 92, accel = 44, grip = 1.3, steer = 30 },
	{ key = "Offroad", name = "Ridge Runner", blurb = "Big tyres, short nose, no road needed.", price = 75000, order = 5,
		speed = 88, accel = 46, grip = 1.6, steer = 33 },
	{ key = "BoxTruck", name = "Box Truck", blurb = "Slow, but nobody asks what is in the back.", price = 80000, order = 6,
		speed = 70, accel = 32, grip = 1.5, steer = 26 },
	{ key = "TowTruck", name = "Hook Tow Truck", blurb = "Everyone moves aside for the tow truck.", price = 90000, order = 7,
		speed = 76, accel = 36, grip = 1.5, steer = 26 },
	{ key = "Cab", name = "City Cab", blurb = "Nobody looks twice at a cab.", price = 100000, order = 8,
		speed = 94, accel = 46, grip = 1.35, steer = 31 },
	{ key = "Ambulance", name = "Rescue Ambulance", blurb = "Room for the whole crew and nobody stops it.", price = 750000, order = 9,
		speed = 86, accel = 40, grip = 1.45, steer = 28 },
	{ key = "CrewVan", name = "Crew Van", blurb = "Heavy, steady and built for big jobs.", price = 900000, order = 10,
		speed = 86, accel = 38, grip = 1.45, steer = 28 },
	{ key = "Coupe", name = "Street Coupe", blurb = "Low, light and loud.", price = 1200000, order = 11,
		speed = 108, accel = 54, grip = 1.45, steer = 33 },
	{ key = "Mobster", name = "Mobster Muscle", blurb = "Old-school muscle for a boss.", price = 1500000, order = 12,
		speed = 104, accel = 50, grip = 1.4, steer = 32 },
	-- the design review's luxury sedan (2026-12-11): wine red, a tall three-bar grille, silver trim
	{ key = "Luxury", name = "Executive Sedan", blurb = "Quiet, smooth and built for the boss's back seat.", price = 7000000, order = 13,
		speed = 100, accel = 46, grip = 1.4, steer = 30 },
	{ key = "Limo", name = "Stretch Limo", blurb = "Arrive like you own the city.", price = 9000000, order = 14,
		speed = 94, accel = 44, grip = 1.35, steer = 26 },
	{ key = "Armored", name = "Armoured Truck", blurb = "Takes two and a half times the damage before it goes.", price = 11000000, order = 15,
		speed = 74, accel = 34, grip = 1.6, steer = 25 },
	{ key = "Supercar", name = "Night Runner", blurb = "The fastest thing on four wheels in the city.", price = 14000000, order = 16,
		speed = 124, accel = 62, grip = 1.55, steer = 34 },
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
Catalog.OWNED_HEALTH = 3 -- x: a car from its owner's garage (2026-12-22 evening, developer: "Owned Vehciles are x3 more durable")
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

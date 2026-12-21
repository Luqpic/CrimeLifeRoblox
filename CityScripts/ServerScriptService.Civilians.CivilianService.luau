--!strict
-- Civilians (2026-12-03, developer: "I want to add civilians to teh game, these civilians will walk around the city,
-- usually by the roadside, or just at random locations. They would also go to the robbery landmarks to interact with
-- teh NPCs in the building there ..."; pickers: a stored pool of about 200 blocky avatars, about 20 near players,
-- police-style lines plus a short talk, reused clips plus new ones from the skill, all four crime ideas (witnesses call
-- the police, hold-ups, panic scatter, fear by reputation) and three city ideas (ambient life, landmark queues,
-- bystanders leave after)). Round 2 the same night (2026-12-03 Civilians Round 2 Weapons Cars): clips from the
-- skill and Roblox's own set, structured visits with seats and props, about 40 over the whole city, the grudge.
--
-- One brain for every civilian, on the server. A civilian is a model built from a look in AvatarPool (a screened
-- player's avatar in a classic shirt and pants, or a catalog outfit; the username is never shown, the head is the
-- classic one, the scale evened out), no two live ones in the same look or hair, each with its own full name and mood,
-- tagged Civilian, walking with the player's own idle, walk, run and jump clips; a quarter carry a suitcase. Each runs
-- one thread through modes:
--   normal   street legs along the footpaths (PolicePatrols.walkway), something to do where a leg ends (a look round, a
--            phone, a wave at a passing player), sometimes a chat with another civilian ("listen" is the other side),
--            sometimes a visit to an open robbery landmark, in at its door and through its steps (LANDMARKS: the queue
--            and paying at a counter, a chair (a meal with a tray at SlowFoods), the shelves, a look round with a chat
--            between visitors, the Casino's slot machines), with what it hands over (a tray, a bag), out at its door
--   talk     a player opened the E talk (CivilianClient): stands still facing them; walkers keep TALK_CLEAR off the pair
--   cower    their landmark is being robbed: hands up until it is over (braced against the counter when at one), then
--            "leave" (bystanders leave after)
--   duck     a gun on them from further off, or a melee weapon out within MELEE_SCARE_RANGE (meleeStep): hands up,
--            scared; flees once it is off them (no hold-up from there)
--   handsUp  a gun on them from close: hands up; held HOLDUP_SECONDS it is a hold-up, cash drops (CashService) and
--            once the gun is off them they phone the police
--   flee     gunfire, a kill, a feared player: runs away, scared, dropping what it held ("avoid" walks off quickly,
--            from a wanted player or one it holds a grudge against)
--   call     a witness of a player's crime: off a little way, then phones the police; CALL_TIME later that player's heat
--            rises, unless the caller was stopped first (killed or held up)
-- A fright makes it nervous (no talk with anyone) for a minute or two and holds a grudge against the player for good
-- (upset). About MAX_CIVILIANS live over the whole city, SPACING apart, at least NEAR_MIN round every player, each
-- appearing out of every player's sight on a footpath. Their lines go over their heads through PoliceRemotes.Callout
-- (PoliceClient's bubble); PoliceClient also reports a gun on them (AimedAt). CivilianRunner calls start().
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local AvatarPool = require(script.Parent.AvatarPool)
local FarSleep = require(ServerScriptService.Enemy.Scripts.FarSleep)
local DeathGrunt = require(ServerScriptService.Enemy.Scripts.DeathGrunt)
local PoliceBrain = require(ServerScriptService.Wanted.PoliceBrain)
local PolicePatrols = require(ServerScriptService.Wanted.PolicePatrols)
local Sight = require(ServerScriptService.Wanted.Sight)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController)
local locomotionAnimations = require(ReplicatedStorage.Movement.Scripts.locomotionAnimations) :: any
local HeldProps = require(ReplicatedStorage.HeldProps)

local CivilianService = {}

CivilianService.TAG = "Civilian"
-- The crowd (2026-12-03 round 2, developer: "they're all clustered in one area rather than across the map"; picked
-- "Whole city, ~40 spread"): MAX_CIVILIANS over the whole city, none spawned within SPACING studs of another, and at
-- least NEAR_MIN round every player (spawned SPAWN_MIN..SPAWN_MAX out, out of sight); further than ACTIVE from every
-- player a civilian only stands (no pathfinding: nobody is there to see it walk).
local MAX_CIVILIANS = 40
local NEAR = 230 -- studs: a civilian counts as round a player inside this
local NEAR_MIN = 10
local SPACING = 40
local ACTIVE = 260
local SPAWN_MIN, SPAWN_MAX, SPAWN_TRIES = 70, 220, 12
local WALK_SPEED, HURRY_SPEED, RUN_SPEED = 7, 11, 19
-- The grudge (developer: "You can't talk to a npc that was scared or hit by you for at least some time"; picked
-- "Remembers you until gone"): a civilian hurt, aimed at, shot near or frightened by a player never talks to that
-- player again and backs off when they come within BACK_RANGE; for NERVOUS_MIN..MAX s it talks to nobody.
local NERVOUS_MIN, NERVOUS_MAX, BACK_RANGE, BACK_AGAIN = 60, 120, 14, 4
local LEG_MIN, LEG_MAX = 30, 90
local IDLE_CHANCE = 0.25 -- of the street legs end in a stop with an emote; the rest walk straight on
local VISIT_RANGE, VISIT_CHANCE, CHAT_CHANCE = 320, 0.3, 0.15
local QUEUE_GAP = 3.2
local TALK_DISTANCE, TALK_LEAVE = 8, 18
local PANIC_RANGE = 80
local HOLDUP_RANGE, AIM_SCARE_RANGE, HOLDUP_SECONDS = 20, 60, 1.6
-- A melee weapon out within this many studs, in sight: hands up until it goes or they get away (2026-12-03, developer:
-- "holding a melee weapon around civilians also make them scared"; picker "Hands up, then back off"). No heat, no call.
local MELEE_SCARE_RANGE = 12
local CALL_RANGE, CALL_TIME, CALL_HEAT, CALL_COOLDOWN = 100, 6, 0.5, 25
local FEAR_STARS, FEAR_RANGE, DREAD_STARS, DREAD_RANGE, FEAR_AGAIN = 2, 22, 4, 45, 15
local WAVE_RANGE = 14
local CORPSE_TIME = 20
local SAY_RANGE, SAY_EVERY = 140, 3
local CASH_MIN, CASH_MAX = 15, 45
local WARM_TEMPLATES = 60 -- looks built ahead, one every WARM_EVERY s (more than MAX_CIVILIANS: no two alike)
local WARM_EVERY = 1
local GROUP = "Civilians"
-- Gunfire (2026-12-03, developer: "Make the civilians react to surrounding gunshots and also where the bullet hits";
-- picker "Flinch, duck, flee"): a shot within SHOT_NEAR studs makes calm civilians flinch and duck, then run from the
-- shooter; a bullet landing within IMPACT_RANGE studs makes them jump back from it with a scared line, then run.
local SHOT_NEAR, IMPACT_RANGE = 40, 8
-- No two in one spot (2026-12-03, developer: "I don't want civilians to collide with each other like this", a second one
-- inside a talking one at the Gas2Go counter): they still pass through each other on the move (no jams on a footpath),
-- but never stop within CROWD studs of another: free spots, a place in a line, and a step aside for two standing together.
local CROWD = 2.2
local agent = { AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4,
	Costs = { OpenLot = 3, GangTurf = 40 } }
-- a walk with no progress for STALL_SECONDS gives up; a shelf spot it was heading for rests SHELF_REST seconds
local STALL_SECONDS, SHELF_REST = 1.5, 120
-- Busy landmarks (2026-12-03, developer: "when you visit a landmark, there's already civilians inside of that place";
-- picker "2 to 4 per place"): an open landmark within ACTIVE studs of a player keeps SEED_MIN..SEED_MAX visitors
-- inside (drawn once per approach); one missing appears inside out of every player's sight, mid-visit, taking the city's
-- furthest unseen civilian's place when the crowd is full.
local SEED_MIN, SEED_MAX = 2, 4
-- Public tables (2026-12-03, developer: "Utilise civilians interactions in small areas like these too", the plaza's
-- tables under the string lights): the city's Table And Chairs sets outside the robbery places, sat at for a while
-- (SIT_CHANCE of the legs, one within SIT_RANGE); two at one table trade a few lines.
local PUBLIC = "Public"
local SIT_CHANCE, SIT_RANGE = 0.2, 100

-- Clip ids (2026-12-03 round 2, developer: "The NPC animations is off, instead of reusing from OBT, how about find from
-- creator store ... other animation like sitting or waiting/queuing, calling on phone and others, can use our skill").
-- The OBT NPC_ clips are gone (the "eating" one sat them on the floor beside the chairs). The Creator Store's animation
-- dummies held fights, dances and R6 clips; the one R15 everyday set ("R15 Roblox Animations") is Roblox's own
-- default Animate, whose ids play in any game: those are used as they are. The rest are the group's Route C clips
-- (animate-roblox-characters; GIFs in Blender/_skill/CrimeLife/Civilians/gif; ids in Blender/_enemies/ids.json).
CivilianService.CLIPS = {
	scared = "95444455430597",
	handsUp = "114053985703924",
	-- a call standing still (2026-12-08, developer: "For those animation using phone, redo it. the legs are so weird and
	-- the hands orientation isn't correct. Make a different pose"; picker "a UGC phone pack"): the idle of "On the Phone"
	-- (PointAnimations, a marketplace pack), our phone in the hand (PHONE_GRIP; play)
	phone = "93519552651482",
	-- Roblox's own (the default Animate's)
	wave = "507770239",
	point = "507770453",
	cheer = "507770677",
	laugh = "507770818",
	lookAround = "507766666",
	sit = "2506281703",
	-- Route C, round 2 (Blender/_skill/CrimeLife/Civilians/civ_clips.py; GIFs in Civilians/gif)
	wait = "136136651335781", -- a queue: weight shifting, a look along the line, a look at the watch
	talk = "120206816934674",
	pay = "77609993550387", -- a card tapped on the reader, twice
	browse = "85352700280223", -- reading a shelf, reaching up to one
	tray = "103694171041945", -- both arms only: forearms level under a tray (over the walk), Action2
	carry = "93241589040779", -- the right arm only: a bag or a suitcase by its handle (over the walk), Action2
	eat = "104741776523278", -- waist, neck and arms, seated at a table (over the sit), Action2
	-- filming a finisher on the phone (2026-12-08, Route C, Civilians/film_clips.py; MODES.film): both hands, chin
	-- height, landscape, a slow re-aim left and right (loop, full body)
	film = "137966278538313",
}
local CLIPS = CivilianService.CLIPS

-- Their walk (2026-12-08, developer: "I want you to use the UGC animations from the marketplace"; picker: "For Civilians,
-- I suggest just a random mixture (no fictional and weird UGC animations since they're just ordinary people)"): each
-- civilian draws one marketplace pack's { idle, walk, run }, everyday packs only (checked on a line-up; the "Realistic
-- Male" of Animations Bundles walked with its arms up at the shoulders and is out). The jump stays the shared one.
CivilianService.GAITS = {
	{ "128667162266929", "71715888050370", "125200286119976" }, -- Realistic Male 01 (MocapAnimations)
	{ "134538921082307", "138750446163608", "81311490572258" }, -- Realistic Male 02 (MocapAnimations)
	{ "102108639085000", "113074961771435", "131373539770808" }, -- Realistic Male, Natural (Juno's)
	{ "134153668148454", "118489787648873", "109492899924947" }, -- Casual Animation Pack (Juno's)
	{ "125515604067144", "131949077761147", "116150102695740" }, -- Casual Animation Pack (C4rpye's)
	{ "91488699877958", "88733671900903", "129689885491504" }, -- Realistic Animation Pack (R15 Animation Pack)
}
-- A phone carrier's: "On the Phone" (PointAnimations), the phone at the ear standing, walking and running. Its grip is
-- The Saul's (Crew.Config PROP_IDLE.Patch, same clip): the phone at the cheek below the fist.
CivilianService.PHONE_GAIT = { "93519552651482", "101571725364264", "111725151651609" }
local PHONE_GRIP = CFrame.new(-0.455, -0.106, 0.251) * CFrame.fromEulerAnglesXYZ(-1.5707, 0, -0.8135)
local ONE_SHOT = { wave = true, point = true, cheer = true, laugh = true }
local REACTION = { scared = true, handsUp = true, phone = true, film = true }
-- The phone held up to film (MODES.film): landscape across the front of both fists at chin height, its back (the
-- camera) to the action, the screen tilted up to the eyes. Built in the root's frame on CivFilm's pose (Player_CivFilm.rbxmx,
-- forward kinematics on the blocky rig: fists 1.6 studs out, meeting at the centre line, front faces at 2.05), then
-- read back in RightHand space; the phone's back is flush on the fists.
local FILM_GRIP = CFrame.new(0.03, -0.696, -0.376) * CFrame.fromEulerAnglesXYZ(1.1592, 0.1577, -0.4452)
local HOLD = { tray = true, carry = true, eat = true } -- a second layer over the activity (civ.hold)
local AMBIENT = { "lookAround", "wait", "phone", "point", "laugh", "lookAround", "wait" }

-- What a civilian carries (ServerStorage.CivilianProps.<name>: script-free models, pivot space X thin, Y up, Z along;
-- the Tray and the Bag are the geometry of Creator Store models 82490557002716 and 130031098634830 (their bundled
-- scripts and GUIs left out), the Suitcase is built from parts; the pivot goes to `part` * `grip` and the PrimaryPart is
-- welded there; developer: "give them props ... when the civilian orders and holds a tray of food, give him the tray of food.
-- Same goes for people who do shopping in the gas2go or carrying suitcases in bank or casino").
CivilianService.PROPS = {
	Tray = { part = "UpperTorso", grip = CFrame.new(0, 0.4, -1.39), clip = "tray" }, -- on the level forearms, clear of the chest
	Bag = { part = "RightHand", grip = CFrame.new(0, -0.95, 0), clip = "carry" },
	Suitcase = { part = "RightHand", grip = CFrame.new(0, -0.86, 0), clip = "carry" },
	-- the street's own (2026-12-05 night, developer: "Add more props to civilians, than just suitcases"; picker: phone
	-- and coffee, shopping bags, backpack and handbag, umbrella and newspaper). Phone and coffee are built from parts; the
	-- rest are Creator Store geometry (Source attribute on each template). `worn`: on the body, never dropped in a fright.
	-- held to the ear: its carrier walks on the phone (PHONE_GAIT; 2026-12-08, was an arm clip over the walk)
	Phone = { part = "RightHand", grip = PHONE_GRIP, gait = CivilianService.PHONE_GAIT },
	-- (2026-12-08, developer: "the items carried in hands, it's not placed properly at the right orientation of the
	-- hand"; checked on camera at the carry clip's hold frame) the cup upright in front of the knuckles (its model's axis
	-- is X, the lid at +X), the handbag's width along the stride (not into the leg), the paper folded at the side by its spine
	Coffee = { part = "RightHand", grip = CFrame.new(-0.033, -0.345, -0.522) * CFrame.fromEulerAnglesXYZ(-1.7098, -1.4487, -0.0515), clip = "carry" },
	HandbagBeige = { part = "RightHand", grip = CFrame.new(-0.095, -0.771, 0.067) * CFrame.fromEulerAnglesXYZ(1.4318, 1.4487, -1.5193), clip = "carry" },
	HandbagBlue = { part = "RightHand", grip = CFrame.new(-0.095, -0.771, 0.067) * CFrame.fromEulerAnglesXYZ(1.4318, 1.4487, -1.5193), clip = "carry" },
	Umbrella = { part = "RightHand", grip = CFrame.new(0, -1.18, 0), clip = "carry" },
	Newspaper = { part = "RightHand", grip = CFrame.new(-0.067, -0.544, 0.048) * CFrame.fromEulerAnglesXYZ(3.0538, 0.0063, -1.4489), clip = "carry" },
	Backpack = { accessory = true, worn = true }, -- an Accessory: on the BodyBackAttachment
}
-- What a civilian carries from the street, each with its share (about 6 in 10 carry something; the Bank and the Casino
-- still draw the suitcases, LANDMARKS)
CivilianService.CARRY = {
	{ "Suitcase", 0.1 }, { "Bag", 0.08 }, { "Phone", 0.1 }, { "Coffee", 0.08 }, { "Backpack", 0.1 },
	{ "HandbagBeige", 0.04 }, { "HandbagBlue", 0.04 }, { "Umbrella", 0.04 }, { "Newspaper", 0.05 },
}
local PROPS = CivilianService.PROPS

-- The robbery landmarks (developer: "when they are inside of the robbery buildings, they must follow the structure
-- movement inside of the buildings such as queuing, looking around, sitting a seat, conversing with each other"): the
-- entrance (its exit marker), staff to skip (the SlowFoods manager stands behind the counter), and the visit's steps:
--   queue    the line at a staff member's counter, then pay there (the staff answer); `take` is handed over
--   seat     a free chair (a Table And Chairs set, or a chair model in `chairs`); with a tray it is a meal
--   browse   the shelves: in front of a stocked shelf (`shelves`: its product models), else a spot inside facing the
--            nearest shelf or wall
--   look     a spot inside, looking round; another visitor idle there may come and chat
--   machine  a slot machine or an ATM (tags in `machines`), pressed for a while
CivilianService.LANDMARKS = {
	SlowFoods = { marker = { "SlowFoodsMarkers", "SlowFoodsExitSpawn" }, skip = { Manager = true },
		steps = { "queue", "seat" }, take = "Tray" },
	-- the lobby's waiting chairs first (2026-12-03, developer: "You can use the chairs here for teh civlians to sit")
	Bank = { marker = { "HeistMarkers", "ExitSpawn" }, skip = {}, chairs = "Chairs",
		steps = { "seat", "queue", "look?" }, suitcase = true },
	-- the aisles (2026-12-03, developer: "Make the civilians come to the shelf area in the gas2go more often"; then "have
	-- more NPCs go the shelves on the other side (near the storage room) ... scatter them around teh station", picker
	-- "All racks + pumps"): every rack, fridge and freezer the door reaches, and the pumps outside
	Gas2Go = { marker = { "Gas2GoMarkers", "Gas2GoExitSpawn" }, skip = {},
		racks = { folder = "BuildingGasStation", skip = { Locker = true, Computer = true } },
		pumps = { folder = "Gas Station (Outside)", size = Vector3.new(6.2, 6.8, 2) },
		steps = { "pump?", "browse", "browse", "browse?", "queue" }, take = "Bag" },
	NewsStation = { marker = { "NewsStationMarkers", "NewsStationExitSpawn" }, skip = {},
		steps = { "look", "seat?", "queue" } },
	-- the lounge couches (2026-12-03, developer: "I also want them chilling and sitting at these couches too while
	-- chatting"; picker "About half lounge"): "seat|machine" is one of the two
	Casino = { marker = { "CasinoMarkers", "CasinoExitSpawn" }, skip = {}, machines = { "CasinoSlot", "CasinoJackpot" },
		couches = { root = "Map.Robbery.CasinoMain", name = "Couch", staffTag = "CasinoCashier" },
		steps = { "seat|machine", "machine?", "look?" }, suitcase = true, noStaff = true },
}
local LANDMARKS = CivilianService.LANDMARKS

-- Lines, police style (a bubble for SAY_EVERY s at most per civilian). Player-facing: no " - " punctuation.
CivilianService.LINES = {
	street = { "Nice day out.", "Where did I park?", "I need a coffee.", "Late again...", "This city never sleeps.",
		"Is it going to rain?", "Ugh, my feet.", "Traffic was crazy today.", "I should call my mom.", "Smells like burgers." },
	greet = { "Hey there!", "Hi!", "Morning!", "Yo!", "Looking sharp!" },
	chatAsk = { "Did you see the news?", "How's work?", "Heard about the bank?", "You going tonight?", "Crazy week, right?" },
	chatAnswer = { "Don't even get me started.", "Ha, yeah.", "No way!", "Same old, same old.", "I heard that too." },
	SlowFoods = { "One burger, please.", "Extra fries!", "Can I get a shake?", "Number three, no pickles." },
	Bank = { "I'd like to make a deposit.", "Just checking my balance.", "Can I cash this check?", "Is my loan approved?" },
	Gas2Go = { "Pump four, please.", "And a pack of gum.", "Just the snacks today.", "Do you sell ice?" },
	NewsStation = { "Am I on TV?", "I have a story for you!", "Is this live?", "Can I say hi to my mom?" },
	Casino = { "Come on, lucky seven!", "Just one more spin.", "Jackpot, please!", "I can feel it this time.", "Ugh, so close!" },
	SlowFoodsSeat = { "Mmm, so good.", "These fries are perfect.", "Best burger in town.", "I needed this." },
	staffSlowFoods = { "Coming right up!", "Anything else?", "That's twelve bucks." },
	staffBank = { "One moment, please.", "Sign here.", "All done. Have a nice day." },
	staffGas2Go = { "That all?", "Have a good one.", "Cash or card?" },
	staffNewsStation = { "We're rolling!", "Look into the camera.", "Great, that's a wrap." },
	robbery = { "Please don't hurt me!", "I just came for lunch!", "Oh no, oh no...", "I have kids!", "Somebody help!" },
	after = { "Is it over?", "I'm getting out of here.", "Never coming back here.", "My heart's still racing." },
	panic = { "Run!", "Gunshots!", "Get down!", "Somebody help!", "Ahh!" },
	dodge = { "Whoa! That almost hit me!", "Ahh! Watch it!", "That was way too close!", "Hey! I'm walking here!" },
	aimed = { "Whoa, put that away!", "Don't shoot!", "Easy, easy!", "Please, no!" },
	melee = { "Whoa, easy with that!", "Put it down, please!", "Okay, okay, I'm going!", "Hey, back off!" },
	holdup = { "Don't shoot! Don't shoot!", "Okay, okay!", "Please, I have a family!" },
	robbed = { "Take it! Just take it!", "That's all I have!", "Here, here, take it!" },
	call = { "Police? Someone's shooting!", "Hello, 911? Send help!", "Police! There's a criminal here!", "Yes, hurry, please!" },
	called = { "They're on their way!", "The cops are coming!", "Police are coming for you!" },
	fear = { "That's the one from the news!", "Stay away from me!", "Don't look at them...", "Keep walking, keep walking." },
	hurt = { "Ow!", "What was that for?!", "Help!", "That stings!", "Stop shooting!", "My arm!", "Are you crazy?!",
		"Not cool!" },
	-- shot down and lying there (MODES.downed)
	beg = { "Please, I have a family!", "I didn't see anything, I swear!", "Okay, okay, you win!", "Not the face, please!",
		"Take my wallet, just stop!", "Everything hurts...", "I just wanted a burger...", "Somebody call an ambulance!",
		"I'll be good, I promise!", "Why me?!", "Is it over? Please say it's over." },
	down = { "Ow, my back...", "What just happened?!", "I'm okay. I think.", "Who drives like that?!", "That really hurt." },
	grudge = { "Stay away from me!", "Don't come any closer!", "Leave me alone!", "I know what you did!" },
	nervous = { "Not now, please.", "I just want to go home.", "Please, keep your distance.", "I'm still shaking..." },
	-- filming a finisher (MODES.film, 2026-12-08)
	film = { "This is going viral!", "Are you seeing this?!", "Bro WHAT", "I'm posting this!", "No way, no way!",
		"Chat, did you see that?!", "Somebody clip that!" },
}
local LINES = CivilianService.LINES

-- A civilian's full name (2026-12-03, developer: "Each civilian also has a name (only appear when you talk to them)"):
-- a first and a last name, never one a live civilian already has; shown only as the talk's name tag (the prompt
-- reads just "Talk").
-- First names by the look's style (AvatarPool outfits are "f" or "m", now and then a name that fits either; a stored
-- player's avatar always takes one that fits either).
CivilianService.FIRST = {
	f = { "Maya", "Nina", "Priya", "Lucia", "Zoe", "Hana", "Ivy", "Sofia", "Aisha", "Mei", "Grace", "Amara", "Rosa",
		"Yuki", "Layla", "Chloe", "Elena", "Nadia", "Freya", "Ingrid", "Clara", "Lena", "Sara", "Mira", "Rina", "Hazel",
		"Talia", "Esme", "Bianca", "June", "Nora", "Lila", "Ada", "Fatima", "Keiko", "Olga", "Daniela", "Imani" },
	m = { "Leo", "Omar", "Kenji", "Marco", "Eli", "Theo", "Ravi", "Ben", "Diego", "Noah", "Lucas", "Felix", "Hugo",
		"Isaac", "Mateo", "Tariq", "Owen", "Jonah", "Malik", "Arjun", "Kofi", "Dmitri", "Ethan", "Caleb", "Victor",
		"Andre", "Simon", "Raj", "Gus", "Pablo", "Idris", "Tomas", "Dante", "Ruben", "Jamal", "Hiro", "Sven", "Carlos" },
	n = { "Alex", "Sam", "Jordan", "Taylor", "Casey", "Riley", "Jamie", "Morgan", "Avery", "Quinn", "Wren", "Robin",
		"Charlie", "Remy", "Sasha", "Kai", "Rowan", "Jessie", "Drew", "Sky", "Ari", "Noor", "Eden", "Parker" },
}
CivilianService.LAST = { "Carter", "Nguyen", "Okafor", "Silva", "Kowalski", "Patel", "Haddad", "Moreno", "Kim",
	"Jensen", "Rossi", "Tanaka", "Murphy", "Ibrahim", "Novak", "Fischer", "Reyes", "Chen", "Walsh", "Mensah", "Ortiz",
	"Larsen", "Bianchi", "Sato", "Price", "Romero", "Hughes", "Abara", "Petrov", "Lopez", "Brooks", "Dubois", "Khan",
	"Ward", "Yamada", "Costa", "Bennett", "Varga", "Ali", "Hayes", "Lindqvist", "Morales", "Doyle", "Amari", "Weber",
	"Santos", "Fraser", "Castillo", "Park", "Quinn", "Mbeki", "Ferreira", "Holt", "Rahman", "Stone", "Vidal", "Grant",
	"Ito", "Mendes", "Byrne" }
-- How a civilian talks (CivilianClient picks its greeting and goodbye by it): set at spawn as the attribute CivMood.
CivilianService.MOODS = { "friendly", "grumpy", "shy", "chatty", "friendly", "chatty" }
-- The skin tones of a catalog outfit (AvatarPool.outfits[i].skin, 0-based).
local SKIN = { Color3.fromRGB(255, 224, 196), Color3.fromRGB(241, 194, 160), Color3.fromRGB(234, 184, 146),
	Color3.fromRGB(214, 161, 120), Color3.fromRGB(198, 140, 104), Color3.fromRGB(175, 118, 82),
	Color3.fromRGB(150, 98, 66), Color3.fromRGB(124, 80, 52), Color3.fromRGB(98, 62, 42), Color3.fromRGB(72, 46, 32) }

local SCARED_MODE = { cower = true, duck = true, handsUp = true, flee = true, call = true, down = true, downed = true,
	mugged = true }
local CALM_MODE = { normal = true, listen = true, leave = true, avoid = true }

------------------------------------------------------------------------------------------------ state
export type Queue = { key: string, loc: string, staff: Model, look: Vector3, spots: { Vector3 }, members: { any } }
CivilianService.civs = {} :: { any }
local civs = CivilianService.civs
local byModel: { [Instance]: any } = {}
local queues: { [string]: Queue } = {}
local folder: Folder? = nil
local Callout: RemoteEvent? = nil

local function pick<T>(list: { T }): T
	return list[math.random(#list)]
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid.RootPart
	end
	return nil
end

------------------------------------------------------------------------------------------------ queues
-- A queue is the spots in front of one staff member's counter (the first is the counter); members stand in order.
function CivilianService._joinQueue(q: Queue, civ: any): number?
	if #q.members >= #q.spots then
		return nil
	end
	table.insert(q.members, civ)
	civ.queue = q
	return #q.members
end

function CivilianService._leaveQueue(civ: any)
	local q = civ.queue
	if q then
		local i = table.find(q.members, civ)
		if i then
			table.remove(q.members, i)
		end
		civ.queue = nil
	end
end
local leaveQueue = CivilianService._leaveQueue

local standRay = RaycastParams.new()
standRay.FilterType = Enum.RaycastFilterType.Exclude
standRay.RespectCanCollide = true
local standBox = OverlapParams.new()
standBox.FilterType = Enum.RaycastFilterType.Exclude
standBox.RespectCanCollide = true

-- Somewhere a civilian can stand at (x, z) near `p`: a floor under it and room for a body, or nil.
local function standAt(p: Vector3, exclude: { Instance }): Vector3?
	standRay.FilterDescendantsInstances = exclude
	local hit = Workspace:Raycast(p + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), standRay)
	if not hit then
		return nil
	end
	local stand = hit.Position + Vector3.new(0, 3, 0)
	standBox.FilterDescendantsInstances = exclude
	if #Workspace:GetPartBoundsInBox(CFrame.new(stand + Vector3.new(0, 0.5, 0)), Vector3.new(2, 4, 2), standBox) > 0 then
		return nil
	end
	return stand
end

-- A walk from `from` to `to` on foot: a path that never rises more than CLIMB_MAX studs over both its ends. Walkers never
-- jump (walkTo), and the nav mesh plans jumps up onto the casino's couches and along the tops of its 11-stud divider walls
-- (measured 2026-12-03: the south lounges' paths ran 15 studs up; walk-ins climbed, stalled and never sat).
local CLIMB_MAX = 1.5
local reachPath: Path? = nil
local function reachable(from: Vector3, to: Vector3): boolean
	local path = reachPath or PathfindingService:CreatePath(agent)
	reachPath = path
	local ok = pcall(function()
		path:ComputeAsync(from, to)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		return false
	end
	local waypoints = path:GetWaypoints()
	local top = math.max(waypoints[1].Position.Y, waypoints[#waypoints].Position.Y) + CLIMB_MAX
	for _, wp in waypoints do
		if wp.Position.Y > top then
			return false
		end
	end
	return true
end
CivilianService._reachable = reachable

local function characters(): { Instance }
	local list: { Instance } = {}
	for _, name in { "Civilians", "Police", "Enemies" } do
		local f = Workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

-- Another living civilian (not `except`) standing within CROWD studs of `p`?
local function crowded(p: Vector3, except: any?): boolean
	for _, other in civs do
		if other ~= except and not other.dead and math.abs(other.root.Position.Y - p.Y) < 4
			and flat(other.root.Position - p).Magnitude < CROWD
		then
			return true
		end
	end
	return false
end
CivilianService._crowded = crowded

-- The queue at `staff`'s counter (built once per standing place): the first free spot 5 to 10 studs in front of them,
-- then up to two more behind it.
local function queueFor(loc: string, staff: Model): Queue?
	local root = staff:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local key = string.format("%s %d %d", loc, math.floor(root.Position.X), math.floor(root.Position.Z))
	local q = queues[key]
	if q then
		q.staff = staff
		return if #q.spots > 0 then q else nil
	end
	local look = flat(root.CFrame.LookVector)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
	local exclude = characters()
	table.insert(exclude, staff)
	local spots = {}
	for d = 5, 10 do
		local first = standAt(root.Position + look * d, exclude)
		if first then
			table.insert(spots, first)
			for k = 1, 2 do
				local next = standAt(first + look * QUEUE_GAP * k, exclude)
				if not next then
					break
				end
				table.insert(spots, next)
			end
			break
		end
	end
	q = { key = key, loc = loc, staff = staff, look = look, spots = spots, members = {} }
	queues[key] = q :: Queue
	return if #spots > 0 then q else nil
end

------------------------------------------------------------------------------------------------ landmarks
local function locationState(): Instance?
	local shared = ReplicatedStorage:FindFirstChild("HeistShared")
	return shared and shared:FindFirstChild("LocationState")
end

local function isOpen(loc: string): boolean
	local ls = locationState()
	local state = ls and ls:GetAttribute(loc .. "State")
	return state == nil or state == "Idle"
end

local function entranceOf(loc: string): Vector3?
	local lm = LANDMARKS[loc]
	local markers = Workspace:FindFirstChild(lm.marker[1])
	local part = markers and markers:FindFirstChild(lm.marker[2])
	return if part and part:IsA("BasePart") then part.Position else nil
end

local function staffOf(loc: string): { Model }
	local model = Workspace:FindFirstChild(loc)
	local list = {}
	if not model then
		return list
	end
	for _, m in CollectionService:GetTagged("Witness") do
		if m:IsA("Model") and m:IsDescendantOf(model) and not LANDMARKS[loc].skip[m.Name]
			and m:GetAttribute("WitnessRole") ~= "Guard"
		then
			local humanoid = m:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				table.insert(list, m)
			end
		end
	end
	return list
end

-- A queue with room at one of `loc`'s counters, or nil.
local function queueAt(loc: string): Queue?
	local options = {}
	for _, staff in staffOf(loc) do
		local q = queueFor(loc, staff)
		if q and #q.members < #q.spots then
			table.insert(options, q)
		end
	end
	return if #options > 0 then pick(options) else nil
end

-- The machines of `loc` (its `machines` tags within 150 studs of its entrance): { model, stand, look, taken }, built once.
local machineSpots: { [string]: { any } } = {}
local function machinesOf(loc: string): { any }
	local cached = machineSpots[loc]
	if cached then
		return cached
	end
	local list = {}
	local entrance = entranceOf(loc)
	for _, tag in LANDMARKS[loc].machines or {} do
		for _, m in CollectionService:GetTagged(tag) do
			local pivot = if m:IsA("Model") then m:GetPivot() elseif m:IsA("BasePart") then m.CFrame else nil
			if pivot and entrance and (pivot.Position - entrance).Magnitude < 150 then
				-- its front: the pivot's look side when there is floor and room there, else the back
				local exclude = characters()
				table.insert(exclude, m)
				for _, side in { 1, -1 } do
					local look = flat(pivot.LookVector) * side
					local stand = standAt(pivot.Position + look * 3.2, exclude)
					if stand then
						table.insert(list, { model = m, stand = stand, look = -look, taken = nil })
						break
					end
				end
			end
		end
	end
	machineSpots[loc] = list
	return list
end

local function freeMachine(loc: string): any?
	local free = {}
	for _, spot in machinesOf(loc) do
		if not spot.taken and spot.model.Parent then
			table.insert(free, spot)
		end
	end
	return if #free > 0 then pick(free) else nil
end

-- The chairs of `loc` a civilian can sit on: every Table And Chairs set (the biggest part is the table, the rest its
-- chairs, each facing it) and the chair models in its `chairs` model (each facing away from its highest part, the
-- back). { seat (an invisible Seat, CanTouch off: only CivilianService sits anyone on it), stand, table (where a tray
-- goes, or nil), taken }. Built once.
local seatSpots: { [string]: { any } } = {}
local seatFolder: Folder? = nil
local seatRay = RaycastParams.new()
seatRay.FilterType = Enum.RaycastFilterType.Include

local function makeSeat(loc: string, top: Vector3, facing: Vector3, chair: Instance, tablePart: BasePart?, offsets: { Vector3 }?, from: Vector3?): any?
	-- back and beside the chair: straight beside it the stand box meets the table's bounding box (5.3 wide), and the
	-- chair's own box is left out (2026-12-03, every SlowFoods chair was refused). `from`: the stand must be reachable on
	-- foot from there (the casino's couches)
	local exclude = characters()
	table.insert(exclude, chair)
	local right = facing:Cross(Vector3.yAxis)
	local stand = nil
	for _, offset in offsets or { right * 2.2 - facing * 1.6, -right * 2.2 - facing * 1.6, -facing * 2.6 } do
		local at = standAt(top + offset, exclude)
		if at and (not from or reachable(from, at)) then
			stand = at
			break
		end
	end
	if not stand then
		return nil
	end
	local seat = Instance.new("Seat")
	seat.Name = loc .. "Seat"
	seat.Size = Vector3.new(2, 0.2, 2)
	seat.Transparency = 1
	seat.Anchored = true
	seat.CanCollide, seat.CanTouch, seat.CanQuery = false, false, false
	seat.CFrame = CFrame.lookAt(top - Vector3.new(0, 0.1, 0), top - Vector3.new(0, 0.1, 0) + facing)
	seat.Parent = seatFolder
	local tableTop = nil
	if tablePart then
		seatRay.FilterDescendantsInstances = { tablePart }
		local probe = top + facing * 2.1
		local hit = Workspace:Raycast(Vector3.new(probe.X, tablePart.Position.Y + tablePart.Size.Y, probe.Z), Vector3.new(0, -tablePart.Size.Y * 2, 0), seatRay)
		tableTop = hit and hit.Position
	end
	return { seat = seat, stand = stand, table = tableTop, facing = facing, taken = nil, chair = chair, set = tablePart }
end

local function seatsOf(loc: string): { any }
	local cached = seatSpots[loc]
	if cached then
		return cached
	end
	local list = {}
	seatSpots[loc] = list
	local map = Workspace:FindFirstChild("Map")
	local model = if loc == PUBLIC then map else Workspace:FindFirstChild(loc)
	local robbery = if loc == PUBLIC and map then map:FindFirstChild("Robbery") else nil -- (the Casino's own)
	local function seatTop(chair: Instance, at: Vector3, height: number): Vector3?
		seatRay.FilterDescendantsInstances = { chair }
		local hit = Workspace:Raycast(at + Vector3.new(0, height, 0), Vector3.new(0, -height * 2, 0), seatRay)
		return hit and hit.Position
	end
	local lm = LANDMARKS[loc]
	-- Couches (the Casino's lounges): three seats along each, facing away from its back (its highest part); the couches
	-- round one table are one set, so two sitting there chat (seatedChat).
	local couches = lm and lm.couches
	local root: Instance? = if couches then Workspace else nil
	for name in string.gmatch(couches and couches.root or "", "[^%.]+") do
		root = root and root:FindFirstChild(name)
	end
	if root and seatFolder then
		-- not the staff's: the two couches behind the casino's front desk (its cashiers' spots, `staffTag`, 6 studs off)
		local staff = {}
		for _, mark in CollectionService:GetTagged(couches.staffTag or "") do
			if mark:IsA("BasePart") then
				table.insert(staff, mark.Position)
			elseif mark:IsA("Model") then
				table.insert(staff, mark:GetPivot().Position)
			end
		end
		local found = {}
		local entrance = entranceOf(loc)
		for _, couch in root:GetChildren() do
			if couch:IsA("Model") and couch.Name == couches.name then
				local cf, size = couch:GetBoundingBox()
				local staffs = false
				for _, at in staff do
					staffs = staffs or flat(at - cf.Position).Magnitude < 12
				end
				if not staffs then
					table.insert(found, { couch = couch, cf = cf, size = size, set = nil })
				end
			end
		end
		-- one set per lounge: a couch within 16 studs of another shares its set (spread until nothing changes)
		for i, c in found do
			c.set = i
		end
		local changed = true
		while changed do
			changed = false
			for _, a in found do
				for _, b in found do
					if a.set ~= b.set and flat(a.cf.Position - b.cf.Position).Magnitude < 16 then
						a.set, b.set = math.min(a.set, b.set), math.min(a.set, b.set)
						changed = true
					end
				end
			end
		end
		local sets = {}
		for _, c in found do
			sets[c.set] = sets[c.set] or {}
			local cf, size = c.cf, c.size
			local alongX = size.X > size.Z
			local along = flat(if alongX then cf.RightVector else cf.LookVector).Unit
			local facing = flat(if alongX then cf.LookVector else cf.RightVector).Unit
			local back: BasePart? = nil
			for _, part in c.couch:GetDescendants() do
				if part:IsA("BasePart") and (not back or part.Position.Y + part.Size.Y / 2 > back.Position.Y + back.Size.Y / 2) then
					back = part
				end
			end
			if back and flat(back.Position - cf.Position):Dot(facing) > 0 then
				facing = -facing
			end
			local half = math.max(size.X, size.Z) / 2
			local third = half * 2 / 3
			for _, t in { -third, 0, third } do
				local top = seatTop(c.couch, cf.Position + along * t + facing * 0.4, 6)
				-- stood at from outside: behind the couch, else beside its nearer end, never in front. Round the casino's
				-- tables the couches and the corner plant pots close the ring in front, and the nav mesh misses the pots'
				-- thin walls: every walk in stalled in a corner (measured 2026-12-03, 8 of 10 couch seats). The sit and the
				-- stand up are a short step over. Only a stand reachable on foot from the door (`reachable`): the two south
				-- lounges are walled in by the divider walls and couches (24 of the 36 seats, measured 2026-12-03).
				local nearEnd, farEnd = along * (half - t + 1.8), -along * (half + t + 1.8)
				if t < 0 then
					nearEnd, farEnd = farEnd, nearEnd
				end
				local spot = top and entrance and makeSeat(loc, top, facing, c.couch, nil, { -facing * 3.4, nearEnd, farEnd }, entrance)
				if spot then
					spot.set = sets[c.set]
					table.insert(list, spot)
				end
			end
		end
	end
	if not (model and seatFolder) then
		return list
	end
	for _, set in model:GetDescendants() do
		if set:IsA("Model") and string.lower(set.Name) == "table and chairs" and not (robbery and set:IsDescendantOf(robbery)) then
			local parts = {}
			for _, p in set:GetChildren() do
				if p:IsA("BasePart") then
					table.insert(parts, p)
				end
			end
			table.sort(parts, function(a, b)
				return a.Size.X * a.Size.Z > b.Size.X * b.Size.Z
			end)
			local tablePart = parts[1]
			for i = 2, #parts do
				local chair = parts[i]
				local to = flat(tablePart.Position - chair.Position)
				if to.Magnitude > 0.5 then
					local facing = to.Unit
					local top = seatTop(chair, chair.Position + facing * 0.35, chair.Size.Y)
					local spot = top and makeSeat(loc, top, facing, chair, tablePart)
					if spot then
						table.insert(list, spot)
					end
				end
			end
		end
	end
	local chairs = lm and lm.chairs and model:FindFirstChild(lm.chairs, true)
	if chairs then
		for _, chair in chairs:GetChildren() do
			if chair:IsA("Model") then
				local cf = chair:GetBoundingBox()
				local highest: BasePart? = nil
				for _, p in chair:GetDescendants() do
					if p:IsA("BasePart") and (not highest or p.Position.Y > highest.Position.Y) then
						highest = p
					end
				end
				local away = highest and flat(cf.Position - highest.Position)
				if away and away.Magnitude > 0.2 then
					local facing = away.Unit
					local top = seatTop(chair, cf.Position + facing * 0.3, 6)
					local spot = top and makeSeat(loc, top, facing, chair, nil)
					if spot then
						table.insert(list, spot)
					end
				end
			end
		end
	end
	return list
end

local function freeSeat(loc: string, near: Vector3): any?
	local best, bestD = nil, math.huge
	for _, spot in seatsOf(loc) do
		local d = (spot.stand - near).Magnitude + math.random() * 12 -- the nearest few, not always the same one
		if not spot.taken and os.clock() >= (spot.restUntil or 0) and d < bestD then
			best, bestD = spot, d
		end
	end
	return best
end

-- Places to stand at `loc`'s fixtures, facing each (one per side, and one every FIXTURE_STEP studs along a long one), the
-- ones a body fits at, the door reaches (a path from the entrance: not the locked storage room) and no staff stands by
-- (the counter). Built once per kind.
local FIXTURE_STEP = 5
local fixtureSpots: { [string]: { any } } = {}
local interiorOf: (string) -> Vector3?
local function spotsAt(key: string, loc: string, fixtures: { Model }, floorY: number): { any }
	local list = {}
	fixtureSpots[key] = list
	local entrance = entranceOf(loc)
	local staff = {}
	for _, member in staffOf(loc) do
		local root = member:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			table.insert(staff, root.Position)
		end
	end
	for _, m in fixtures do
		local cf, size = m:GetBoundingBox()
		local nearStaff = false
		for _, at in staff do
			local o = cf:PointToObjectSpace(at)
			local out = Vector3.new(math.max(math.abs(o.X) - size.X / 2, 0), 0, math.max(math.abs(o.Z) - size.Z / 2, 0))
			nearStaff = nearStaff or out.Magnitude < 5
		end
		local thinX = size.X < size.Z
		local across = flat(if thinX then cf.RightVector else cf.LookVector)
		local along = flat(if thinX then cf.LookVector else cf.RightVector)
		local long, thin = math.max(size.X, size.Z), math.min(size.X, size.Z)
		local offsets = { 0 }
		if long >= 2 * FIXTURE_STEP then
			offsets = {}
			for t = -long / 2 + FIXTURE_STEP / 2, long / 2 - FIXTURE_STEP / 2 + 0.01, FIXTURE_STEP do
				table.insert(offsets, t)
			end
		end
		if nearStaff or across.Magnitude < 0.1 then
			continue
		end
		for _, side in { 1, -1 } do
			for _, t in offsets do
				local front = Vector3.new(cf.X, floorY, cf.Z) + along.Unit * t
				local stand = standAt(front + across.Unit * side * (thin / 2 + 2.2), characters())
				local clear = stand ~= nil
				for _, other in list do
					if stand and flat(other.stand - stand).Magnitude < 2.5 then
						clear = false
					end
				end
				if stand and clear and entrance then
					clear = reachable(entrance, stand)
				end
				if stand and clear then
					table.insert(list, { stand = stand, look = Vector3.new(front.X, stand.Y, front.Z), taken = nil })
				end
			end
		end
	end
	return list
end

-- The racks of `loc` (its `racks`: the floor-standing furniture in that folder, 2.5 to 9.5 studs tall).
-- Not goods (2026-12-03): the staff room's couch behind the Gas2Go counter (Fabric) and the potted plants (Grass) stand
-- among the racks, all named Model; visitors browsed them
local NOT_RACK = { [Enum.Material.Fabric] = true, [Enum.Material.Grass] = true }
local function shelvesOf(loc: string): { any }
	local cached = fixtureSpots[loc .. "Racks"]
	if cached then
		return cached
	end
	local spec = LANDMARKS[loc].racks
	local model = Workspace:FindFirstChild(loc)
	local folder = spec and model and model:FindFirstChild(spec.folder, true)
	local center = interiorOf(loc)
	if not (folder and center) then
		return {} -- (not cached: the staff may not have spawned yet)
	end
	local fixtures = {}
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and not spec.skip[m.Name] then
			local _, size = m:GetBoundingBox()
			local furniture = false
			for _, d in m:GetDescendants() do
				furniture = furniture or (d:IsA("BasePart") and NOT_RACK[d.Material] == true)
			end
			if size.Y >= 2.5 and size.Y <= 9.5 and math.min(size.X, size.Z) >= 1.5 and not furniture then
				table.insert(fixtures, m)
			end
		end
	end
	return spotsAt(loc .. "Racks", loc, fixtures, center.Y)
end

-- The pumps of `loc` (its `pumps`: the models of that size in that folder), stood at on their outer side.
local function pumpsOf(loc: string): { any }
	local cached = fixtureSpots[loc .. "Pumps"]
	if cached then
		return cached
	end
	local spec = LANDMARKS[loc].pumps
	local model = Workspace:FindFirstChild(loc)
	local folder = spec and model and model:FindFirstChild(spec.folder, true)
	local entrance = entranceOf(loc)
	if not (folder and entrance) then
		return {}
	end
	local fixtures = {}
	for _, m in folder:GetChildren() do
		if m:IsA("Model") then
			local _, size = m:GetBoundingBox()
			local want = spec.size
			if math.abs(size.Y - want.Y) < 0.3 and math.abs(math.max(size.X, size.Z) - want.X) < 0.3
				and math.abs(math.min(size.X, size.Z) - want.Z) < 0.3
			then
				table.insert(fixtures, m)
			end
		end
	end
	return spotsAt(loc .. "Pumps", loc, fixtures, entrance.Y)
end

-- The free spot of `spots` furthest from every other civilian (beyond SPREAD studs all alike, a little random), or nil
-- (2026-12-03, developer: "they're all so clumped in one spot, scatter them around teh station").
local SPREAD = 20
local function spreadSpot(spots: { any }, civ: any): any?
	local best, bestScore = nil, -math.huge
	for _, spot in spots do
		if not spot.taken and os.clock() >= (spot.restUntil or 0) and not crowded(spot.stand, civ) then
			local near = SPREAD
			for _, other in civs do
				if other ~= civ and not other.dead then
					near = math.min(near, flat(other.root.Position - spot.stand).Magnitude)
				end
			end
			local score = near + math.random() * 6
			if score > bestScore then
				best, bestScore = spot, score
			end
		end
	end
	return best
end

-- Where `loc`'s inside is: in front of its counters (its staff), or among its machines.
function interiorOf(loc: string): Vector3?
	local sum, n = Vector3.zero, 0
	for _, staff in staffOf(loc) do
		local root = staff:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			sum += root.Position + flat(root.CFrame.LookVector) * 9
			n += 1
		end
	end
	if n == 0 then
		for _, spot in machinesOf(loc) do
			sum += spot.stand
			n += 1
		end
	end
	return if n > 0 then sum / n else nil
end

local roofRay = RaycastParams.new()
roofRay.FilterType = Enum.RaycastFilterType.Exclude
roofRay.RespectCanCollide = true

-- Is `p` inside landmark `loc`: a roof over it and its staff or machines near? (The landmark model's box is no use: it
-- also holds the lot outside, trees and parking, 177 by 233 studs at SlowFoods; the Casino's is under the Map.)
local function indoorsAt(loc: string, p: Vector3): boolean
	roofRay.FilterDescendantsInstances = characters()
	if not Workspace:Raycast(p, Vector3.new(0, 30, 0), roofRay) then
		return false
	end
	for _, staff in staffOf(loc) do
		local root = staff:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - p).Magnitude < 45 then
			return true
		end
	end
	for _, spot in machinesOf(loc) do
		if (spot.stand - p).Magnitude < 45 then
			return true
		end
	end
	return false
end

-- An open landmark near `civ` it can visit (room in a queue, or a free machine): its name, or nil. A suitcase
-- prefers the Bank and the Casino, the rest the others.
local function landmarkFor(civ: any): string?
	local options = {}
	for loc, lm in LANDMARKS do
		local entrance = entranceOf(loc)
		if entrance and isOpen(loc) and (entrance - civ.root.Position).Magnitude <= VISIT_RANGE
			and (if lm.noStaff then freeMachine(loc) ~= nil else queueAt(loc) ~= nil)
		then
			local weight = if (civ.propName == "Suitcase") == (lm.suitcase == true) then 3 else 1
			for _ = 1, weight do
				table.insert(options, loc)
			end
		end
	end
	return if #options > 0 then pick(options) else nil
end

------------------------------------------------------------------------------------------------ speech
local function sayText(model: Model, text: string, key: string)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (root and Callout) then
		return
	end
	for _, player in Players:GetPlayers() do
		local theirs = rootOf(player)
		if theirs and (theirs.Position - root.Position).Magnitude <= SAY_RANGE then
			(Callout :: RemoteEvent):FireClient(player, model, text, key)
		end
	end
end

CivilianService.sayText = sayText -- (Civilians.Muggings: the mugger's lines, as an officer's callouts)

local function say(civ: any, key: string, force: boolean?)
	local lines = LINES[key]
	local now = os.clock()
	if not lines or civ.dead or (not force and now - civ.lastSaid < SAY_EVERY) then
		return
	end
	civ.lastSaid = now
	-- the calls read yellow, like an officer's warning
	sayText(civ.model, pick(lines), if key == "call" or key == "called" then "warn" else "civ")
end

------------------------------------------------------------------------------------------------ animation
local function track(civ: any, key: string): AnimationTrack?
	local loaded = civ.tracks[key]
	if loaded then
		return loaded
	end
	local id = CLIPS[key]
	if not id then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://" .. id
	local ok, result = pcall(civ.animator.LoadAnimation, civ.animator, animation)
	animation:Destroy()
	if not ok then
		return nil
	end
	result.Priority = if REACTION[key] or HOLD[key] then Enum.AnimationPriority.Action2 else Enum.AnimationPriority.Action
	civ.tracks[key] = result
	return result
end

-- `ids` (a GAITS entry: idle, walk, run) as civ's locomotion, the old tracks gone; the next updateLocomotion plays it.
local function setGait(civ: any, ids: { string })
	for i, set in { "idle", "walk", "run" } do
		local old = civ.locoTracks[set]
		if old then
			old:Stop(0.2)
			task.delay(0.25, old.Destroy, old)
		end
		local animation = Instance.new("Animation")
		animation.AnimationId = "rbxassetid://" .. ids[i]
		local ok, t = pcall(civ.animator.LoadAnimation, civ.animator, animation)
		animation:Destroy()
		if ok then
			t.Priority = Enum.AnimationPriority.Core
			t.Looped = true
		end
		civ.locoTracks[set] = if ok then t else nil
	end
	civ.loco, civ.locoRate = nil, nil
end

-- The second layer (a HOLD clip over the activity: a tray, a bag, eating); nil stops it.
local function hold(civ: any, key: string?)
	local current = civ.hold
	if current and current.IsPlaying then
		current:Stop(0.25)
	end
	civ.hold = nil
	if not key or civ.dead then
		return
	end
	local t = track(civ, key)
	if t then
		t.Looped = true
		t:Play(0.25)
		civ.hold = t
	end
end

------------------------------------------------------------------------------------------------ props
local propsFolder: Instance? = nil

-- Hands `civ` the prop `name` (PROPS), welded where it is held, and plays its hold clip.
local function giveProp(civ: any, name: string)
	local spec = PROPS[name]
	local template = propsFolder and propsFolder:FindFirstChild(name)
	if spec and spec.accessory and template and template:IsA("Accessory") and not civ.dead then
		-- (not over a back accessory the avatar already wears: two backpacks)
		for _, a in civ.model:GetChildren() do
			local handle = a:IsA("Accessory") and a:FindFirstChild("Handle")
			if handle and handle:FindFirstChild("BodyBackAttachment") then
				return
			end
		end
		if civ.prop then
			civ.prop:Destroy()
		end
		local accessory = template:Clone()
		civ.humanoid:AddAccessory(accessory)
		for _, p in accessory:GetDescendants() do
			if p:IsA("BasePart") then
				p.CollisionGroup = GROUP
			end
		end
		civ.prop, civ.propName = accessory, name
		hold(civ, nil)
		return
	end
	local part = spec and spec.part and civ.model:FindFirstChild(spec.part) :: BasePart?
	if not (spec and template and part) or civ.dead then
		return
	end
	if civ.prop then
		civ.prop:Destroy()
	end
	local prop = (template :: Model):Clone()
	for _, p in prop:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.Massless = true
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.CollisionGroup = GROUP
		end
	end
	prop:PivotTo(part.CFrame * spec.grip)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part
	weld.Part1 = prop.PrimaryPart
	weld.Parent = prop
	prop.Parent = civ.model
	civ.prop, civ.propName = prop, name
	hold(civ, spec.clip)
	if spec.gait then
		setGait(civ, spec.gait)
	end
	if name == "Tray" then
		-- arm lengths differ per avatar: once the tray clip has faded in, lift or lower the tray so it rests on the
		-- hands (2026-12-03, the fixed grip sank 0.2 to 0.5 into them on real avatars)
		task.delay(0.6, function()
			local right, left = civ.model:FindFirstChild("RightHand"), civ.model:FindFirstChild("LeftHand")
			if civ.prop ~= prop or not prop.Parent or not (right and left and right:IsA("BasePart") and left:IsA("BasePart")) then
				return
			end
			local function top(p: BasePart): number
				local h, best = p.Size / 2, -math.huge
				for _, c in { Vector3.new(1, 1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(-1, 1, -1),
					Vector3.new(1, -1, 1), Vector3.new(-1, -1, 1), Vector3.new(1, -1, -1), Vector3.new(-1, -1, -1) } do
					best = math.max(best, p.CFrame:PointToWorldSpace(h * c).Y)
				end
				return best
			end
			local box, size = prop:GetBoundingBox()
			local lift = math.max(top(right), top(left)) - (box.Position.Y - size.Y / 2)
			if math.abs(lift) > 0.03 and math.abs(lift) < 1.5 then
				weld:Destroy()
				prop:PivotTo(prop:GetPivot() + Vector3.new(0, lift, 0))
				local again = Instance.new("WeldConstraint")
				again.Part0 = part
				again.Part1 = prop.PrimaryPart
				again.Parent = prop
			end
		end)
	end
end

-- Takes the prop away; `drop` lets it fall where they stand (frightened), gone a few seconds later.
local function dropProp(civ: any, drop: boolean?)
	local spec = civ.propName and PROPS[civ.propName]
	if drop and spec and spec.worn then
		return -- (worn on the body: stays on it in a fright and on the body after)
	end
	local prop = civ.prop
	civ.prop, civ.propName = nil, nil
	hold(civ, nil)
	if spec and spec.gait and civ.gait then
		setGait(civ, civ.gait) -- (off the phone: their own walk again)
	end
	if not prop then
		return
	end
	if drop and prop.Parent and folder then
		for _, d in prop:GetDescendants() do
			if d:IsA("WeldConstraint") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.CanCollide = true
			end
		end
		prop.Parent = folder
		task.delay(8, function()
			prop:Destroy()
		end)
	else
		prop:Destroy()
	end
end

-- Off the seat they sit on, standing beside it.
local function unsit(civ: any)
	local spot = civ.seatSpot
	if not spot then
		return
	end
	civ.seatSpot = nil
	if spot.taken == civ then
		spot.taken = nil
	end
	local weld = spot.seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	civ.humanoid.Sit = false
	if not civ.dead then
		civ.root.CFrame = CFrame.lookAt(spot.stand, spot.stand + spot.facing)
	end
end

-- Plays the activity `key` (looped unless it is an emote), stopping the one before; nil just stops.
local function play(civ: any, key: string?)
	civ.model:SetAttribute("Act", key) -- (its face smiles through a talk, a laugh, a wave: Crew.Faces)
	local current = civ.activity
	if current and current.IsPlaying then
		current:Stop(0.25)
	end
	civ.activity = nil
	if civ.callPhone then
		civ.callPhone:Destroy()
		civ.callPhone = nil
	end
	if not key or civ.dead then
		return
	end
	local t = track(civ, key)
	if t then
		t.Looped = not ONE_SHOT[key]
		t:Play(0.25)
		civ.activity = t
		if key == "phone" and not civ.prop then
			civ.callPhone = HeldProps.attach(civ.model, "Phone", "RightHand", PHONE_GRIP) -- (a carrier's is already there)
		end
	end
end

-- Locomotion from how fast each civilian really moves (EnemyAI's rule: the walk clip at speed / 14.5).
local RUN_FROM, RUN_UNTIL = 14, 12
local function updateLocomotion(civ: any)
	local speed = flat(civ.root.AssemblyLinearVelocity).Magnitude
	-- the run above RUN_FROM, the walk again below RUN_UNTIL: one line (it was 11, HURRY_SPEED) flipped the clip every
	-- step for a speed on it (2026-12-03, developer: "hard time switching between running and walking back and forth")
	local set = if speed < 0.6 then "idle"
		elseif speed > RUN_FROM or (civ.loco == "run" and speed > RUN_UNTIL) then "run"
		else "walk"
	if set ~= civ.loco then
		local old = civ.loco and civ.locoTracks[civ.loco]
		if old then
			old:Stop(0.2)
		end
		civ.loco, civ.locoRate = set, nil
		local new = civ.locoTracks[set]
		if new then
			new:Play(0.2)
		end
	end
	local rate = if set == "walk" then math.clamp(speed / 14.5, 0.35, 1.6) else 1
	local t = civ.locoTracks[set]
	if t and math.abs(rate - (civ.locoRate or -1)) > 0.05 then
		t:AdjustSpeed(rate)
		civ.locoRate = rate
	end
end

------------------------------------------------------------------------------------------------ modes
-- The talk prompt: only calm (normal, or already talking) and not nervous. A grudge hides it from that player alone
-- (CivilianClient reads the Grudge attribute; onTalking refuses it too).
local function refreshPrompt(civ: any)
	local calm = (civ.mode == "normal" or civ.mode == "talk") and os.clock() >= civ.nervousUntil
	civ.prompt.MaxActivationDistance = if calm then TALK_DISTANCE else 0
	civ.model:SetAttribute("Scared", SCARED_MODE[civ.mode] == true or os.clock() < civ.nervousUntil)
end

-- Frightened by `player` (nil: by an NPC): nervous with everyone for a while, and with that player for good.
local function upset(civ: any, player: Player?)
	if civ.dead then
		return
	end
	civ.nervousUntil = math.max(civ.nervousUntil, os.clock() + NERVOUS_MIN + math.random() * (NERVOUS_MAX - NERVOUS_MIN))
	if player and not civ.grudge[player] then
		civ.grudge[player] = true
		local ids = {}
		for p in civ.grudge do
			table.insert(ids, tostring(p.UserId))
		end
		civ.model:SetAttribute("Grudge", "," .. table.concat(ids, ",") .. ",")
	end
	refreshPrompt(civ)
end
CivilianService.upset = upset

local function setMode(civ: any, mode: string, data: any?)
	if civ.dead then
		return
	end
	FarSleep.wake(civ.root) -- (any change of mode: on its feet again, MODES.normal)
	-- down on the ground (MODES.down): a new fright waits until it is up again
	if civ.mode == "down" and mode ~= "down" and mode ~= "downed"
		and (civ.model:GetAttribute("IsRagdolled") or civ.model:GetAttribute("GettingUp")) then
		civ.data.next = { mode = mode, data = data or {} }
		return
	end
	leaveQueue(civ)
	-- a seated civilian talks from the seat (2026-12-03, developer: "If you talk to a customer that's sitting, they break
	-- off animation"): standing them up beside the chair under the talk camera broke the pose
	local keepSeat = mode == "talk" and civ.seatSpot ~= nil
	if not keepSeat then
		unsit(civ)
	end
	if civ.machine then
		civ.machine.taken = nil
		civ.machine = nil
	end
	if SCARED_MODE[mode] then
		dropProp(civ, true) -- a fright: whatever they held falls
	end
	civ.idleAt = nil
	civ.mode, civ.data = mode, data or {}
	civ.token += 1
	if not keepSeat then
		play(civ, nil) -- (a seated talk keeps the sit clip)
	end
	civ.humanoid:MoveTo(civ.root.Position)
	civ.model:SetAttribute("Calling", false)
	civ.model:SetAttribute("Mode", mode)
	refreshPrompt(civ)
end
CivilianService.setMode = setMode

local function still(civ: any, token: number): boolean
	return civ.token == token and not civ.dead and civ.model.Parent ~= nil
end

-- Waits `seconds`; false when the civilian was interrupted meanwhile.
local function pause(civ: any, token: number, seconds: number): boolean
	local untilTime = os.clock() + seconds
	while os.clock() < untilTime do
		if not still(civ, token) then
			return false
		end
		task.wait(0.15)
	end
	return still(civ, token)
end

local function face(civ: any, at: Vector3)
	local p = civ.root.Position
	local to = flat(at - p)
	if to.Magnitude > 0.1 and flat(civ.root.CFrame.LookVector):Dot(to.Unit) < 0.98 then
		civ.root.CFrame = CFrame.lookAt(p, p + to)
	end
end

-- A player's talk with a civilian keeps the footpath round it clear (2026-12-03, developer: "Civilians tried to crash on
-- us and walk to us while I am having a conversation with another civilian"): the spot between the pair, when it is
-- within TALK_CLEAR studs of `civ` and ahead of it on the way to `toward`.
local TALK_CLEAR = 10
local function talkInWay(civ: any, toward: Vector3): Vector3?
	local here = civ.root.Position
	for _, other in civs do
		if other ~= civ and other.mode == "talk" and not other.dead then
			local theirs = rootOf(other.data.player)
			local spot = if theirs then (other.root.Position + theirs.Position) / 2 else other.root.Position
			local to = flat(spot - here)
			if to.Magnitude < TALK_CLEAR and to:Dot(flat(toward - here)) > 0 then
				return spot
			end
		end
	end
	return nil
end
CivilianService._talkInWay = talkInWay

-- Walks a path to `goal` at `speed`; false when there is none, it got stuck or the civilian was interrupted. `onward`:
-- done 4 studs short of the goal while still walking, so the caller's next leg starts without a stop (2026-12-03).
-- A calm walker about to walk into a talk stops there and turns off (civ.avoidFrom: MODES.normal's next leg heads away).
local function walkTo(civ: any, token: number, goal: Vector3, speed: number, onward: boolean?): boolean
	civ.humanoid.WalkSpeed = speed
	local ok = pcall(function()
		civ.path:ComputeAsync(civ.root.Position, goal)
	end)
	if not still(civ, token) then
		return false
	end
	if not ok or civ.path.Status ~= Enum.PathStatus.Success then
		civ.fails += 1
		return false
	end
	local waypoints = civ.path:GetWaypoints()
	for i = 2, #waypoints do
		local wp = waypoints[i]
		-- a Jump waypoint is walked, never jumped: a walker steps up the city's 2-stud steps on its own, and a jump threw it
		-- back off them (the Bank's front steps, measured 2026-12-03: walking in 6.9 s with no stall, jumping 11.5 s with 3
		-- stalls; 13 walk-ins bounced at the bottom in 30 s and none sat down). An adopted worker does jump: its way out
		-- goes over the counter (Gas2Go's, 3 studs: one walked into it and stalled, measured 2026-12-05 evening).
		if civ.workLoc and wp.Action == Enum.PathWaypointAction.Jump then
			civ.humanoid.Jump = true
		end
		civ.humanoid:MoveTo(wp.Position)
		local started = os.clock()
		-- the next waypoint before this one is reached: at RUN_SPEED a 0.1 s look covered the 2.5 studs, so a runner stopped
		-- dead at every waypoint and its clips flipped run, idle, run (measured 2026-12-03, 19 -> 1 -> 19 studs/s)
		local near = if i < #waypoints then 2.5 + speed * 0.05 elseif onward then 4 else 1.5
		local poll = if speed > WALK_SPEED then 0.03 else 0.1
		local lastAt, lastMoved = civ.root.Position, started
		while flat(wp.Position - civ.root.Position).Magnitude > near do
			if not still(civ, token) then
				return false
			end
			-- stuck (the nav mesh's 4-stud voxels miss small parts a body can't pass, e.g. Gas2Go's freezer aisle): give up
			-- (STALL_SECONDS, or at once beside another civilian) before the next one stands inside them (measured 2026-12-03)
			if flat(civ.root.Position - lastAt).Magnitude > 0.5 then
				lastAt, lastMoved = civ.root.Position, os.clock()
			end
			local slow = os.clock() - lastMoved > 0.3 and flat(civ.root.AssemblyLinearVelocity).Magnitude < 1
			if os.clock() - lastMoved > STALL_SECONDS or (slow and crowded(civ.root.Position, civ)) then
				civ.fails += 1
				civ.humanoid:MoveTo(civ.root.Position)
				return false
			end
			if i == #waypoints and not onward and flat(wp.Position - civ.root.Position).Magnitude < 4
				and crowded(wp.Position, civ)
			then
				-- someone already stands on the goal (civilians pass through each other): stop short, never inside them
				-- (developer 2026-12-03: "I don't want civilians to collide with each other like this")
				civ.humanoid:MoveTo(civ.root.Position)
				break
			end
			if os.clock() - started > 5 then
				civ.fails += 1
				civ.humanoid:MoveTo(civ.root.Position)
				return false
			end
			if civ.mode == "normal" then
				local spot = talkInWay(civ, wp.Position)
				if spot then
					civ.avoidFrom = spot
					civ.humanoid:MoveTo(civ.root.Position)
					return false
				end
			end
			task.wait(poll)
		end
	end
	civ.fails = 0
	return true
end

-- A footpath point LEG_MIN..LEG_MAX studs from `from` (any walkway clear of the buildings); with `heading`, within 80
-- degrees of it (walking on, not turning back at every leg's end).
local function legFrom(from: Vector3, min: number?, max: number?, heading: Vector3?): Vector3?
	local lo, hi = min or LEG_MIN, max or LEG_MAX
	local ahead = if heading and Vector3.new(heading.X, 0, heading.Z).Magnitude > 0.1
		then math.atan2(heading.Z, heading.X)
		else nil
	return PolicePatrols.walkway(function()
		local angle = if ahead then ahead + (math.random() * 2 - 1) * math.rad(80) else math.random() * 2 * math.pi
		local d = lo + math.random() * (hi - lo)
		return from.X + math.cos(angle) * d, from.Z + math.sin(angle) * d
	end, true)
end

local function nearestPlayer(position: Vector3, range: number): (Player?, BasePart?)
	local best, bestRoot, bestD = nil, nil, range
	for _, player in Players:GetPlayers() do
		local theirs = rootOf(player)
		if theirs then
			local d = (theirs.Position - position).Magnitude
			if d <= bestD then
				best, bestRoot, bestD = player, theirs, d
			end
		end
	end
	return best, bestRoot
end

-- Something to do where a leg ends: wave at a player passing close (not one they are afraid of), or an AMBIENT clip.
local function idle(civ: any, token: number)
	local player, theirs = nearestPlayer(civ.root.Position, WAVE_RANGE)
	if player and theirs and not civ.grudge[player] and os.clock() >= civ.nervousUntil and math.random() < 0.5 then
		face(civ, theirs.Position)
		play(civ, "wave")
		say(civ, "greet")
		if not pause(civ, token, 2.5) then
			return
		end
	end
	local clip = pick(AMBIENT)
	if clip == "phone" and civ.prop and civ.propName ~= "Phone" then
		clip = "lookAround" -- (no call with a bag or a cup in that hand)
	end
	play(civ, clip)
	if math.random() < 0.3 then
		say(civ, if os.clock() < civ.nervousUntil then "nervous" else "street")
	end
	pause(civ, token, 3 + math.random() * 5)
	play(civ, nil)
end

local MODES: { [string]: (any, number) -> () } = {}

-- A chat: another calm civilian near stops ("listen"), this one walks up, they trade lines. Inside a landmark (`loc`)
-- only with a visitor standing idle there (civ.idleAt), who goes on out afterwards; outside only with one who is not.
local function chat(civ: any, token: number, loc: string?): boolean
	civ.idleAt = nil
	local partner = nil
	for _, other in civs do
		if other ~= civ and not other.dead and other.mode == "normal" and other.idleAt == loc
			and (other.root.Position - civ.root.Position).Magnitude < 30
		then
			partner = other
			break
		end
	end
	if not partner then
		return false
	end
	setMode(partner, "listen", { with = civ, untilTime = os.clock() + 25 })
	local function release()
		if partner.mode == "listen" and partner.data.with == civ then
			if loc then
				setMode(partner, "leave", { loc = loc, quiet = true })
			else
				setMode(partner, "normal")
			end
		end
	end
	local away = flat(civ.root.Position - partner.root.Position)
	local meet = partner.root.Position + (if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis) * 3.2
	if not walkTo(civ, token, meet, WALK_SPEED) then
		release()
		return true
	end
	face(civ, partner.root.Position)
	face(partner, civ.root.Position)
	for _ = 1, math.random(2, 3) do
		if partner.mode ~= "listen" then
			break
		end
		play(civ, "talk")
		play(partner, nil)
		say(civ, "chatAsk", true)
		if not pause(civ, token, 2.8) then
			release()
			return true
		end
		play(civ, nil)
		if partner.mode == "listen" then
			play(partner, pick({ "talk", "laugh", "talk" }))
			say(partner, "chatAnswer", true)
		end
		if not pause(civ, token, 2.8) then
			release()
			return true
		end
	end
	play(partner, nil)
	play(civ, "wave")
	release()
	pause(civ, token, 1.5)
	return true
end

-- A spot to stand at inside `loc` (round its counters or machines, under its roof, free of others), or nil.
local function insideSpot(loc: string): Vector3?
	local center = interiorOf(loc)
	if not center then
		return nil
	end
	local exclude = characters()
	for _ = 1, 14 do
		local angle, r = math.random() * 2 * math.pi, 3 + math.random() * 14
		local p = standAt(center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r), exclude)
		if p and indoorsAt(loc, p) and not crowded(p) then
			return p
		end
	end
	return nil
end

-- The steps of a visit (LANDMARKS steps): each returns false once the civilian was interrupted.
local STEPS: { [string]: (any, number, string) -> boolean } = {}

-- The line at a counter, then paying there (the staff answer); the landmark's `take` is handed over, and they step
-- aside so the next one comes up.
STEPS.queue = function(civ: any, token: number, loc: string): boolean
	local q = queueAt(loc)
	if not q then
		return true
	end
	-- walk up first and take a place on arrival: a place taken from across the city kept those already waiting behind
	-- an empty counter (measured 2026-12-03 at Gas2Go)
	if not walkTo(civ, token, q.spots[#q.spots], WALK_SPEED) or not CivilianService._joinQueue(q, civ) then
		return still(civ, token)
	end
	while true do
		local i = table.find(q.members, civ)
		if not i or not still(civ, token) then
			return still(civ, token)
		end
		local spot = q.spots[i]
		local away = flat(spot - civ.root.Position).Magnitude > 1.5
		if away and crowded(spot, civ) then
			-- someone stands in that place (a talk with a player, a passer-by): wait behind them, never step into them
			if not civ.activity then
				play(civ, "wait")
			end
			if not pause(civ, token, 1) then
				return false
			end
			continue
		end
		if away and not walkTo(civ, token, spot, WALK_SPEED) then
			leaveQueue(civ)
			return still(civ, token)
		end
		local staffRoot = q.staff:FindFirstChild("HumanoidRootPart") :: BasePart?
		if staffRoot then
			face(civ, staffRoot.Position)
		end
		if i == 1 then
			break
		end
		if not civ.activity then
			play(civ, "wait")
		end
		if not pause(civ, token, 1) then
			return false
		end
	end
	play(civ, "pay")
	say(civ, loc, true)
	local staff = q.staff
	task.delay(1.6, function()
		local humanoid = staff:FindFirstChildOfClass("Humanoid")
		if staff.Parent and humanoid and humanoid.Health > 0 and civ.mode == "normal" and not civ.dead then
			sayText(staff, pick(LINES["staff" .. loc]), "civ")
		end
	end)
	if not pause(civ, token, 5 + math.random() * 4) then
		return false
	end
	local take = LANDMARKS[loc].take
	if take then
		play(civ, "wait") -- the order comes a moment later
		if not pause(civ, token, 1 + math.random() * 2) then
			return false
		end
		giveProp(civ, take)
	end
	play(civ, nil)
	leaveQueue(civ)
	local aside = q.look:Cross(Vector3.yAxis) * (if math.random() < 0.5 then -1 else 1) * (4 + math.random() * 2)
	local out = standAt(q.spots[1] + q.look * 3 + aside, characters())
	if out then
		walkTo(civ, token, out, WALK_SPEED)
	end
	return still(civ, token)
end

-- Two at one table trade a few lines: the one who sat down last asks, a neighbour at the same table answers. False when
-- interrupted.
local function seatedChat(civ: any, token: number, spot: any): boolean
	if not spot.set or civ.seatChat or os.clock() < civ.nervousUntil then
		return true
	end
	local mate = nil
	for _, other in civs do
		if other ~= civ and not other.dead and not other.seatChat and other.seatSpot and other.seatSpot.set == spot.set
			and os.clock() >= other.nervousUntil
		then
			mate = other
			break
		end
	end
	if not mate then
		return true
	end
	civ.seatChat, mate.seatChat = true, true
	local ok = true
	for _ = 1, math.random(2, 3) do
		say(civ, "chatAsk", true)
		ok = pause(civ, token, 3)
		if ok and mate.seatSpot and mate.seatSpot.set == spot.set and not mate.dead then
			say(mate, "chatAnswer", true)
		end
		ok = ok and pause(civ, token, 3)
		if not ok then
			break
		end
	end
	civ.seatChat, mate.seatChat = nil, nil
	return ok
end

-- A free chair: sat on for a while; with a tray it goes on the table and they eat.
STEPS.seat = function(civ: any, token: number, loc: string): boolean
	local spot = freeSeat(loc, civ.root.Position)
	if not spot then
		return true
	end
	spot.taken = civ
	if not walkTo(civ, token, spot.stand, WALK_SPEED) then
		if spot.taken == civ then
			spot.taken = nil
		end
		if still(civ, token) then
			-- unreachable from here (a path that climbs the furniture, or someone in the way): the others skip it a while,
			-- as a rack spot
			spot.restUntil = os.clock() + SHELF_REST
		end
		return still(civ, token)
	end
	civ.seatSpot = spot
	play(civ, "sit")
	;(spot.seat :: Seat):Sit(civ.humanoid)
	local meal = civ.propName == "Tray" and spot.table ~= nil
	if meal then
		local prop = civ.prop
		for _, d in prop:GetDescendants() do
			if d:IsA("WeldConstraint") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		prop:PivotTo(CFrame.lookAt(spot.table, spot.table - spot.facing))
		hold(civ, "eat")
	end
	local ok = pause(civ, token, if meal then 10 + math.random() * 6 else 5 + math.random() * 5)
	if ok and meal then
		say(civ, "SlowFoodsSeat")
		ok = pause(civ, token, 8 + math.random() * 8)
	elseif ok then
		ok = seatedChat(civ, token, spot) and pause(civ, token, 4 + math.random() * 6)
	end
	if ok then
		if meal then
			dropProp(civ) -- the tray stays behind for the staff (cleared)
		end
		hold(civ, nil)
		play(civ, nil)
		unsit(civ)
	end
	return ok
end

-- The shelves: a spot inside, up to the nearest shelf or wall, a look at what is there.
local browseRay = RaycastParams.new()
browseRay.FilterType = Enum.RaycastFilterType.Exclude
browseRay.RespectCanCollide = true
-- At a fixture spot for `seconds` with `clip`, facing it. A walk that stalls rests the spot (a tight aisle).
local function useSpot(civ: any, token: number, spot: any, clip: string, seconds: number): boolean
	spot.taken = civ
	local ok = walkTo(civ, token, spot.stand, WALK_SPEED)
	if ok then
		face(civ, spot.look)
		play(civ, clip)
		ok = pause(civ, token, seconds)
		play(civ, nil)
	elseif still(civ, token) then
		spot.restUntil = os.clock() + SHELF_REST -- unreachable from here: others skip it a while
		ok = true
	end
	if spot.taken == civ then
		spot.taken = nil
	end
	return ok and still(civ, token)
end

-- A pump outside: waiting for the tank to fill.
STEPS.pump = function(civ: any, token: number, loc: string): boolean
	local spot = spreadSpot(pumpsOf(loc), civ)
	return if spot then useSpot(civ, token, spot, "wait", 8 + math.random() * 6) else true
end

STEPS.browse = function(civ: any, token: number, loc: string): boolean
	local spot = spreadSpot(shelvesOf(loc), civ)
	if spot then
		return useSpot(civ, token, spot, "browse", 5 + math.random() * 6)
	end
	local p = insideSpot(loc)
	if not p or not walkTo(civ, token, p, WALK_SPEED) then
		return still(civ, token)
	end
	browseRay.FilterDescendantsInstances = characters()
	local best, bestDir, bestD = nil, nil, 6
	for k = 0, 7 do
		local dir = CFrame.Angles(0, k * math.pi / 4, 0).LookVector
		local hit = Workspace:Raycast(civ.root.Position, dir * 6, browseRay)
		if hit and hit.Distance < bestD then
			best, bestDir, bestD = hit.Position, dir, hit.Distance
		end
	end
	if best and bestDir then
		local up = civ.root.Position + bestDir * (bestD - 2.2)
		if bestD > 2.6 and not crowded(up, civ) then
			civ.humanoid:MoveTo(up)
			if not pause(civ, token, 1) then
				return false
			end
		end
		face(civ, best)
	end
	play(civ, if best then "browse" else "lookAround")
	local ok = pause(civ, token, 5 + math.random() * 5)
	play(civ, nil)
	return ok
end

-- A spot inside, looking round; another visitor idle there may come and chat (or this one goes to them).
STEPS.look = function(civ: any, token: number, loc: string): boolean
	local p = insideSpot(loc)
	if not p or not walkTo(civ, token, p, WALK_SPEED) then
		return still(civ, token)
	end
	if math.random() < 0.45 and chat(civ, token, loc) then
		return still(civ, token)
	end
	civ.idleAt = loc
	play(civ, "lookAround")
	local ok = pause(civ, token, 5 + math.random() * 5)
	civ.idleAt = nil
	play(civ, nil)
	return ok
end

-- A slot machine (or an ATM): pressed a few times, a cheer now and then.
STEPS.machine = function(civ: any, token: number, loc: string): boolean
	local spot = freeMachine(loc)
	if not spot then
		return true
	end
	spot.taken = civ
	civ.machine = spot
	local ok = walkTo(civ, token, spot.stand, WALK_SPEED)
	if ok then
		face(civ, spot.stand + spot.look)
		for _ = 1, math.random(2, 4) do
			play(civ, "pay")
			if math.random() < 0.4 then
				say(civ, loc)
			end
			ok = pause(civ, token, 3.5 + math.random() * 2.5)
			if ok and math.random() < 0.3 then
				play(civ, pick({ "cheer", "laugh" }))
				ok = pause(civ, token, 2)
			end
			if not ok then
				break
			end
		end
	end
	if civ.machine == spot then
		spot.taken = nil
		civ.machine = nil
	end
	play(civ, nil)
	return ok and still(civ, token)
end

-- A public table near: sat at for a while (and a chat with a neighbour). False when none is free within SIT_RANGE.
local function sitOut(civ: any, token: number): boolean
	local spot = freeSeat(PUBLIC, civ.root.Position)
	if not spot or (spot.stand - civ.root.Position).Magnitude > SIT_RANGE then
		return false
	end
	STEPS.seat(civ, token, PUBLIC)
	return true
end

-- A visit: in at the door, the landmark's steps (a "?" step half the time), out at the door. False when no landmark
-- near is open with room. One seeded inside (civ.seedLoc) starts there, with no walk in. civ.visiting names the
-- landmark meanwhile (the seeding counts it).
local function visitSteps(civ: any, token: number, loc: string, inside: boolean)
	local entrance = entranceOf(loc)
	if entrance and not inside and not walkTo(civ, token, entrance, WALK_SPEED) then
		return
	end
	for _, step in LANDMARKS[loc].steps do
		local names, optional = string.match(step, "^([%a|]+)(%??)$")
		local name = names and pick(string.split(names, "|")) -- "a|b": one of them
		if name and STEPS[name] and (optional == "" or math.random() < 0.5) then
			if not STEPS[name](civ, token, loc) or not still(civ, token) then
				return
			end
		end
	end
	if entrance and still(civ, token) then
		walkTo(civ, token, entrance, WALK_SPEED)
	end
end
local function visit(civ: any, token: number): boolean
	local seeded = civ.seedLoc
	civ.seedLoc = nil
	local loc = seeded or landmarkFor(civ)
	if not loc then
		civ.visiting = nil
		return false
	end
	civ.visiting = loc
	visitSteps(civ, token, loc, seeded ~= nil)
	civ.visiting = nil
	civ.carryUntil = os.clock() + 30 -- a bag goes home with them (put away out of sight later)
	return true
end
CivilianService._visit = visit

MODES.normal = function(civ: any, token: number)
	local roots = PolicePatrols.playerRoots()
	local here = civ.root.Position
	local near = false
	for _, r in roots do
		if (r.Position - here).Magnitude < ACTIVE then
			near = true
			break
		end
	end
	-- a bag or a tray they still hold (a visit cut short, a bag taken home) goes once nobody sees it go
	if civ.prop and civ.propName ~= "Suitcase" and os.clock() > (civ.carryUntil or 0)
		and not PolicePatrols.seenByAny(here, roots)
	then
		dropProp(civ)
	end
	if not near then
		-- nobody near: it stands (no pathfinding) until someone comes; 30 studs further out it also leaves the physics step
		-- (2026-12-17 night, picker "Fewer NPCs far away": anchored, Enemy.Scripts.FarSleep; damage or a seat wakes it)
		if not civ.seatSpot and FarSleep.far(here, ACTIVE + 30) then
			FarSleep.sleep(civ.root, civ.humanoid)
			if FarSleep.asleep(civ.root) then
				updateLocomotion(civ) -- (stood still: the idle clip, not a walk in place; the loop skips sleepers)
			end
		end
		pause(civ, token, 3)
		return
	end
	FarSleep.wake(civ.root)
	if civ.seedLoc and visit(civ, token) then
		return
	end
	local roll = math.random()
	if roll < VISIT_CHANCE and visit(civ, token) then
		return
	end
	if roll < VISIT_CHANCE + CHAT_CHANCE and os.clock() >= civ.nervousUntil and chat(civ, token, nil) then
		return
	end
	if roll < VISIT_CHANCE + CHAT_CHANCE + SIT_CHANCE and sitOut(civ, token) then
		return
	end
	-- straight on along the footpaths (2026-12-03, developer: "I want them to move continuously, they only stop to
	-- emote"; measured 2.8 stops a minute, 3 s each): IDLE_CHANCE of the legs end in a stop with an emote, the rest
	-- run into the next leg, ahead of the last one
	local heading = if civ.avoidFrom then civ.root.Position - civ.avoidFrom else civ.root.CFrame.LookVector
	civ.avoidFrom = nil
	local goal = legFrom(civ.root.Position, nil, nil, heading)
		or legFrom(civ.root.Position)
	if not still(civ, token) then
		return
	end
	local stop = math.random() < IDLE_CHANCE
	if goal and walkTo(civ, token, goal, if os.clock() < civ.nervousUntil then HURRY_SPEED else WALK_SPEED, not stop) then
		if stop then
			idle(civ, token)
		end
	else
		pause(civ, token, 1 + math.random())
	end
end

MODES.listen = function(civ: any, token: number)
	while still(civ, token) and os.clock() < civ.data.untilTime do
		task.wait(0.2)
	end
end

MODES.talk = function(civ: any, token: number)
	local seated = civ.seatSpot ~= nil -- (kept sitting: the sit clip plays on, no turning on the seat)
	if not seated then
		play(civ, nil)
	end
	local player = civ.data.player
	while still(civ, token) and os.clock() < civ.data.untilTime do
		local theirs = rootOf(player)
		if not theirs or (theirs.Position - civ.root.Position).Magnitude > TALK_LEAVE then
			break
		end
		if not seated then
			face(civ, theirs.Position)
		end
		task.wait(0.3)
	end
end

MODES.cower = function(civ: any, token: number)
	-- hands up, the one surrender clip, at a counter too (2026-12-03, developer: "Make the civilians use the surrender
	-- aniamtion"; then "Let's just stick with one surrender animation, use the one you created via teh skill": the
	-- heist's braced desk clip is gone everywhere, staff included)
	play(civ, "handsUp")
	if math.random() < 0.6 then
		say(civ, "robbery", true)
	end
	while pause(civ, token, 5 + math.random() * 6) do
		if math.random() < 0.3 then
			say(civ, "robbery")
		end
	end
end

-- Away from `from` (data.from) at `speed`, a few directions tried; scared a moment after when `scared`.
local function runFrom(civ: any, token: number, speed: number, scared: boolean)
	local from: Vector3 = civ.data.from or civ.root.Position
	if civ.data.say then
		say(civ, civ.data.say, true)
	end
	local impact: Vector3? = civ.data.impact
	if impact then
		-- a bullet landed by them: a jump back from it first
		local back = flat(civ.root.Position - impact)
		if back.Magnitude < 0.1 then
			back = flat(civ.root.Position - from)
		end
		civ.humanoid.WalkSpeed = RUN_SPEED
		civ.humanoid.Jump = true
		if back.Magnitude > 0.1 then
			civ.humanoid:MoveTo(civ.root.Position + back.Unit * 6)
		end
		play(civ, "scared")
		if not pause(civ, token, 0.7) then
			return
		end
		play(civ, nil)
	elseif civ.data.flinch then
		-- a shot close by: a flinch and a duck, facing it, then away
		face(civ, from)
		play(civ, "scared")
		if not pause(civ, token, 0.5 + math.random() * 0.4) then
			return
		end
		play(civ, nil)
	end
	-- an adopted robbery worker runs out of its building first, then on away from where it was hit (adopt)
	local exit = civ.workExit
	if exit then
		civ.workExit = nil
		if (civ.root.Position - exit).Magnitude > 8 and not walkTo(civ, token, exit, speed) and not still(civ, token) then
			return
		end
	end
	local away = flat(civ.root.Position - from)
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
	for attempt = 0, 3 do
		local angle = (if attempt % 2 == 0 then 1 else -1) * math.ceil(attempt / 2) * 0.7
		local goal = civ.root.Position + CFrame.Angles(0, angle, 0):VectorToWorldSpace(away) * (35 + math.random() * 30)
		if walkTo(civ, token, goal, speed) or not still(civ, token) then
			break
		end
	end
	if scared and still(civ, token) then
		play(civ, "scared")
		pause(civ, token, 3 + math.random() * 3)
	end
end

MODES.flee = function(civ: any, token: number)
	runFrom(civ, token, RUN_SPEED, true)
end

MODES.avoid = function(civ: any, token: number)
	runFrom(civ, token, if civ.data.run then RUN_SPEED else HURRY_SPEED, false)
end

-- A gun on them: hands up while it stays on them (from close, `holdUp`: held HOLDUP_SECONDS it is a hold-up); off them
-- for 2.5 s, they move on.
local function heldAt(civ: any, token: number, holdUp: boolean): boolean
	play(civ, "handsUp")
	local data = civ.data
	while still(civ, token) do
		local now = os.clock()
		local theirs = rootOf(data.player)
		if theirs then
			face(civ, theirs.Position)
		end
		if holdUp and not civ.robbed and now - data.since >= HOLDUP_SECONDS then
			civ.robbed = true
			say(civ, "robbed", true)
			local drop = (require(ServerScriptService.Admin.Hooks) :: any).cashDrop
			if drop then
				drop(civ.root.Position + flat(civ.root.CFrame.LookVector) * 2, math.random(CASH_MIN, CASH_MAX))
			end
		end
		if now - data.last > 2.5 then
			return true
		end
		task.wait(0.2)
	end
	return false
end

MODES.duck = function(civ: any, token: number)
	if heldAt(civ, token, false) then
		local theirs = rootOf(civ.data.player)
		setMode(civ, "flee", { from = if theirs then theirs.Position else civ.root.Position })
	end
end

MODES.handsUp = function(civ: any, token: number)
	if heldAt(civ, token, true) then
		local player = civ.data.player
		if civ.robbed then
			setMode(civ, "call", { player = player })
		else
			local theirs = rootOf(player)
			setMode(civ, "flee", { from = if theirs then theirs.Position else civ.root.Position })
		end
	end
end

-- Mugged by a criminal (Civilians.Muggings, 2026-12-05, picker "Street muggings now and then"): hands up facing
-- data.mugger, pleading, until Muggings sets data.done: "comply" (the cash handed over, then away) or "run".
MODES.mugged = function(civ: any, token: number)
	local data = civ.data
	local mugger: Model? = data.mugger
	play(civ, "handsUp")
	say(civ, "holdup", true)
	local t0, lastBeg = os.clock(), os.clock()
	while still(civ, token) and not data.done and os.clock() - t0 < 12 do
		local theirs = mugger and mugger.PrimaryPart
		if theirs then
			face(civ, theirs.Position)
		end
		if os.clock() - lastBeg > 2.2 then
			lastBeg = os.clock()
			say(civ, "beg", true)
		end
		task.wait(0.2)
	end
	if not still(civ, token) then
		return
	end
	local from = if mugger and mugger.PrimaryPart then mugger.PrimaryPart.Position else civ.root.Position
	if data.done == "comply" then
		say(civ, "robbed", true)
		if not pause(civ, token, 1.1) then
			return
		end
		setMode(civ, "flee", { from = from })
	else
		setMode(civ, "flee", { from = from, say = "panic" })
	end
end

MODES.call = function(civ: any, token: number)
	-- a player's crime (data.player: heat), or a criminal's (data.mugger: data.onCalled sends the police there)
	local player: Player? = civ.data.player
	local theirs = if player then rootOf(player) else nil
	local mugger: Model? = civ.data.mugger
	local from = if theirs then theirs.Position
		elseif mugger and mugger.PrimaryPart then mugger.PrimaryPart.Position
		else civ.root.Position
	-- off a little way first, out of the line of fire
	local away = flat(civ.root.Position - from)
	if away.Magnitude > 0.1 and away.Magnitude < 40 then
		walkTo(civ, token, civ.root.Position + away.Unit * (18 + math.random() * 10), RUN_SPEED)
	end
	if not still(civ, token) then
		return
	end
	play(civ, "phone")
	civ.model:SetAttribute("Calling", true)
	say(civ, "call", true)
	if not pause(civ, token, CALL_TIME) then
		return
	end
	civ.model:SetAttribute("Calling", false)
	if player and player.Parent == Players then
		require(ServerScriptService.Wanted.WantedService).addHeat(player, CALL_HEAT, "witness call")
	end
	if civ.data.onCalled then
		pcall(civ.data.onCalled)
	end
	say(civ, "called", true)
	play(civ, "scared")
	if pause(civ, token, 2) then
		setMode(civ, "flee", { from = from })
	end
end

-- Knocked down (2026-12-04, developer: Criminal Life's ragdoll civilians; pickers "Thrown by cars", "Knocked down by
-- hits", "Stumble and fall", "Fall from heights"): the body is a ragdoll (RagdollController: a car's ram, a blast, a
-- melee hit, a trip while running, a hard landing) until it has come to rest and played its get-up clip; then the
-- mode it was going into when it fell (a hurt one runs from whoever did it), else it runs from where it fell.
local DOWN_MAX = 12 -- s at most, whatever happens to the body
local FALL_KNOCK = 10 -- studs of fall that land as a ragdoll
MODES.down = function(civ: any, token: number)
	local t0 = os.clock()
	while still(civ, token) and os.clock() - t0 < DOWN_MAX do
		if not civ.model:GetAttribute("IsRagdolled") and not civ.model:GetAttribute("GettingUp") then
			break
		end
		task.wait(0.15)
	end
	if not still(civ, token) then
		return
	end
	say(civ, "down", true)
	local nxt = civ.data.next
	if nxt and SCARED_MODE[nxt.mode] and nxt.mode ~= "down" then -- (a chat or a walk it was in is over: it runs)
		setMode(civ, nxt.mode, nxt.data)
	else
		setMode(civ, "flee", { from = civ.data.from or civ.root.Position })
	end
end

-- Downed and begging (2026-12-05, developer: their hits on civilians are "more responsive"; picker "Downed and
-- begging"): a player's hit that leaves a civilian at Downed.CIVILIAN_AT of its health or less drops it, begging, a line every
-- BEG_EVERY s and one at every hit (the Damaged handler). Since 2026-12-05 night (picker "Crawl away, then get up") it
-- crawls away on its belly (Enemy.Scripts.Downed: attribute Downed, the health bar over it from IndicatorClient, any hit
-- or a stomp finishes it); left alone it gets up and runs from whoever downed it. Once per civilian: a second time, it
-- just runs. (A body still a ragdoll from a fall or a throw crawls the moment it lands: Downed.)
local BEG_EVERY = 2.6
local Downed = require(ServerScriptService.Enemy.Scripts.Downed) :: any
MODES.downed = function(civ: any, token: number)
	local model = civ.model
	local up = false
	if not (still(civ, token) and Downed.start(model, civ.data.from, function()
		up = true
	end)) then
		up = true
	end
	local begAt = os.clock() + 0.6
	while still(civ, token) and not up do
		if os.clock() >= begAt then
			begAt = os.clock() + BEG_EVERY
			say(civ, "beg", true)
		end
		task.wait(0.15)
	end
	if not still(civ, token) then
		Downed.stop(model)
		return
	end
	setMode(civ, "flee", { from = civ.data.from or civ.root.Position, say = "hurt" })
end

-- Filming a finisher (2026-12-08, developer: "maybe someone will post on tiktok about it"; picker extra "Civilians film
-- it"; CivilianService.film): stopped, turned to it, the phone up in both hands (the film clip, FILM_GRIP) until
-- data.untilTime, a camera flash and a shutter now and then; then away from it (it was a killing).
local FILM_RANGE, FILM_MAX = 45, 4
local FILM_SHUTTER = HouseSounds.Shutter

local function filmFlash(civ: any)
	local phone = civ.callPhone :: Model?
	local part = phone and (phone.PrimaryPart or phone:FindFirstChildWhichIsA("BasePart"))
	if not part then
		return
	end
	local light = Instance.new("PointLight")
	light.Brightness = 8
	light.Range = 10
	light.Parent = part
	local shutter = Instance.new("Sound")
	shutter.SoundId = FILM_SHUTTER
	shutter.Volume = 0.3
	shutter.RollOffMinDistance = 6
	shutter.RollOffMaxDistance = 40
	shutter.Parent = part
	shutter:Play()
	task.delay(0.15, light.Destroy, light)
	task.delay(2, shutter.Destroy, shutter)
end

MODES.film = function(civ: any, token: number)
	local at: Vector3 = civ.data.at
	face(civ, at)
	play(civ, "film")
	civ.callPhone = HeldProps.attach(civ.model, "Phone", "RightHand", FILM_GRIP) -- (play's next clip clears it)
	say(civ, "film")
	while os.clock() < civ.data.untilTime do
		if not pause(civ, token, 0.5 + math.random() * 1.1) then
			return
		end
		filmFlash(civ)
	end
	setMode(civ, "flee", { from = at, say = if math.random() < 0.4 then "panic" else nil })
end

-- Calm civilians within FILM_RANGE in sight of `at` (FILM_MAX at most, the nearest first, hands free: no prop but a
-- backpack) stop and film what happens there for `seconds` (Enemy.Scripts.Finishers: a finisher, a stomp).
function CivilianService.film(at: Vector3, seconds: number)
	local near = {}
	for _, civ in civs do
		local head = civ.model:FindFirstChild("Head") :: BasePart?
		local d = (civ.root.Position - at).Magnitude
		if not civ.dead and head and d <= FILM_RANGE and CALM_MODE[civ.mode] and not civ.seatSpot
			and (civ.prop == nil or civ.propName == "Backpack") and Sight.inSight(head.Position, at, folder) == true
		then
			table.insert(near, { civ, d })
		end
	end
	table.sort(near, function(a, b)
		return a[2] < b[2]
	end)
	for i = 1, math.min(#near, FILM_MAX) do
		setMode(near[i][1], "film", { at = at, untilTime = os.clock() + seconds })
	end
end

MODES.leave = function(civ: any, token: number)
	local quiet = civ.data.quiet -- (a visitor done chatting inside, not a bystander of a robbery)
	local speed = if quiet then WALK_SPEED else HURRY_SPEED
	if not quiet then
		say(civ, "after", true)
	end
	local entrance = civ.data.loc and entranceOf(civ.data.loc)
	if entrance and not walkTo(civ, token, entrance, speed) then
		return
	end
	local goal = legFrom(civ.root.Position, 50, 100)
	if goal and still(civ, token) then
		walkTo(civ, token, goal, speed)
	end
end

local function live(civ: any)
	while not civ.dead and civ.model.Parent do
		local mode, token = civ.mode, civ.token
		local ok, err = pcall(MODES[mode] or MODES.normal, civ, token)
		if not ok then
			warn("[Civilians] " .. mode .. ": " .. tostring(err))
			task.wait(1)
		end
		if civ.token == token and civ.mode ~= "normal" and not civ.dead then
			setMode(civ, "normal") -- the mode ran its course
		end
		task.wait()
	end
end

------------------------------------------------------------------------------------------------ crimes and reactions
local lastCall: { [Player]: number } = {}

-- A crime by `player` (nil: an NPC's gunfire) at `at`: calm civilians within `range` scatter, and one in sight of it
-- within CALL_RANGE phones the police (one call a player per CALL_COOLDOWN s).
-- A gunshot passes `impacts` (where its bullets landed, maybe none): within SHOT_NEAR of it they flinch first, one within
-- IMPACT_RANGE of a landing jumps back from it, wherever the shooter is.
function CivilianService.crime(player: Player?, at: Vector3, range: number, impacts: { Vector3 }?, victim: any?)
	for _, civ in civs do
		if civ.dead then
			continue
		end
		local d = (civ.root.Position - at).Magnitude
		local hit = nil
		for _, p in impacts or {} do
			if (civ.root.Position - p).Magnitude <= IMPACT_RANGE then
				hit = p
				break
			end
		end
		if d <= range or hit then
			upset(civ, player)
			if CALM_MODE[civ.mode] or civ.mode == "talk" then
				setMode(civ, "flee", { from = at, impact = hit, flinch = impacts ~= nil and d <= SHOT_NEAR,
					say = if hit then "dodge" elseif math.random() < 0.35 then "panic" else nil })
			end
		end
	end
	if not player or os.clock() - (lastCall[player] or -math.huge) < CALL_COOLDOWN then
		return
	end
	local best, bestD = nil, CALL_RANGE
	for _, civ in civs do
		local head = civ.model:FindFirstChild("Head") :: BasePart?
		local d = (civ.root.Position - at).Magnitude
		-- (not one lying on the ground: a downed one stayed down begging, 2026-12-05, and was picked to phone)
		-- (nor the one just hit, `victim`: it runs; a hit cashier stood 9 s on the phone in front of its attacker, measured
		-- 2026-12-05 evening; nor one filming a finisher, MODES.film: the kill at the launch stole the phone from the
		-- clip, measured 2026-12-08)
		if not civ.dead and civ ~= victim and head and d <= bestD and civ.mode ~= "handsUp" and civ.mode ~= "cower" and civ.mode ~= "call"
			and civ.mode ~= "film" and civ.mode ~= "duck" and civ.mode ~= "down" and civ.mode ~= "downed" and Sight.inSight(head.Position, at, folder) == true
		then
			best, bestD = civ, d
		end
	end
	if best then
		lastCall[player] = os.clock()
		setMode(best, "call", { player = player })
	end
end

local function onAimed(player: Player, model: unknown)
	if typeof(model) ~= "Instance" then
		return
	end
	local civ = byModel[model]
	if not civ or civ.dead or civ.mode == "cower" or not PoliceBrain.hasGun(player) or not PoliceBrain.canSee(player, civ.model) then
		return
	end
	if civ.mode == "down" or civ.mode == "downed" then
		return -- on the ground: no hands up (a downed one keeps begging, MODES.downed)
	end
	local theirs = rootOf(player)
	if not theirs then
		return
	end
	local d = (theirs.Position - civ.root.Position).Magnitude
	local now = os.clock()
	if d <= AIM_SCARE_RANGE then
		upset(civ, player)
	end
	if d <= HOLDUP_RANGE then
		if civ.mode == "handsUp" and civ.data.player == player then
			civ.data.last = now
		else
			setMode(civ, "handsUp", { player = player, since = now, last = now })
			say(civ, "holdup", true)
		end
	elseif d <= AIM_SCARE_RANGE then
		if (civ.mode == "duck" or civ.mode == "handsUp") and civ.data.player == player then
			civ.data.last = now
		elseif civ.mode ~= "flee" and civ.mode ~= "call" then
			setMode(civ, "duck", { player = player, since = now, last = now })
			say(civ, "aimed", true)
		end
	end
end

-- Does a civilian in `mode`, `d` studs from a player with a melee weapon out, put its hands up? Not one already fleeing,
-- phoning the police, cowering in a robbery, in a talk with a player or lying on the ground (down, downed).
function CivilianService._scaredByMelee(mode: string, d: number): boolean
	return d <= MELEE_SCARE_RANGE and mode ~= "cower" and mode ~= "flee" and mode ~= "call" and mode ~= "talk"
		and mode ~= "down" and mode ~= "downed"
end

-- A melee weapon out near civilians (4 a second): those in sight within MELEE_SCARE_RANGE go to duck (hands up, facing
-- the player); put away or walked off for 2.5 s, they hurry away (heldAt, then flee). Server side: the tool in the
-- character is the truth, no client report needed.
local function meleeStep()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local theirs = rootOf(player)
		if theirs and PoliceBrain.hasMelee(player) then
			for _, civ in civs do
				if not civ.dead and civ.root then
					local d = (civ.root.Position - theirs.Position).Magnitude
					if CivilianService._scaredByMelee(civ.mode, d) and PoliceBrain.canSee(player, civ.model) then
						if (civ.mode == "duck" or civ.mode == "handsUp") and civ.data.player == player then
							civ.data.last = now
						else
							setMode(civ, "duck", { player = player, since = now, last = now })
							say(civ, "melee", true)
						end
					end
				end
			end
		end
	end
end

local function onTalking(player: Player, model: unknown, on: unknown)
	if typeof(model) ~= "Instance" or type(on) ~= "boolean" then
		return
	end
	local civ = byModel[model]
	if not civ or civ.dead then
		return
	end
	if on then
		local theirs = rootOf(player)
		if civ.grudge[player] or os.clock() < civ.nervousUntil then
			say(civ, if civ.grudge[player] then "grudge" else "nervous", true) -- (the client hides the prompt; a stale press)
			return
		end
		if (civ.mode == "normal" or civ.mode == "listen") and theirs and (theirs.Position - civ.root.Position).Magnitude <= TALK_LEAVE then
			setMode(civ, "talk", { player = player, untilTime = os.clock() + 60 })
		end
	elseif civ.mode == "talk" and civ.data.player == player then
		setMode(civ, "normal")
	end
end

-- Fear by reputation: a wanted player (FEAR_STARS) makes calm civilians close by walk off; a most wanted one
-- (DREAD_STARS) makes them run from further. And the grudge: a calm civilian backs off from a player it fears (or,
-- while nervous, from anyone) within BACK_RANGE. Also ends the nervous look once it is over.
local function fearStep(now: number)
	for _, player in Players:GetPlayers() do
		local stars = player:GetAttribute("WantedStars")
		local theirs = rootOf(player)
		if not theirs then
			continue
		end
		local wanted = typeof(stars) == "number" and stars >= FEAR_STARS
		local range = if wanted and stars >= DREAD_STARS then DREAD_RANGE elseif wanted then FEAR_RANGE else 0
		for _, civ in civs do
			if civ.dead or not CALM_MODE[civ.mode] or civ.mode == "avoid" then
				continue
			end
			local d = (civ.root.Position - theirs.Position).Magnitude
			if d <= range then
				-- a wanted player near: they run from them, every time, for as long as they stay near (2026-12-03,
				-- developer: "They need to only run from you"; they walked off at HURRY_SPEED, on the clip's walk and run
				-- line, and walked back between the 15 s fears); the line and the grudge once every FEAR_AGAIN s
				local again = now - (civ.fearedAt[player] or -math.huge) >= FEAR_AGAIN
				if again then
					civ.fearedAt[player] = now
					upset(civ, player)
				end
				setMode(civ, if stars >= DREAD_STARS then "flee" else "avoid",
					{ from = theirs.Position, say = if again then "fear" else nil, run = true })
			elseif d <= BACK_RANGE and (civ.grudge[player] or now < civ.nervousUntil)
				and now - (civ.backedAt or -math.huge) >= BACK_AGAIN and not civ.seatSpot
			then
				civ.backedAt = now
				setMode(civ, "avoid", { from = theirs.Position, say = if civ.grudge[player] then "grudge" else "nervous" })
			end
		end
	end
	for _, civ in civs do
		if not civ.dead and civ.model:GetAttribute("Scared") and not SCARED_MODE[civ.mode] and now >= civ.nervousUntil then
			refreshPrompt(civ)
		end
	end
end

-- Two civilians standing in one spot (a leg's end, a look round): the one free to move steps aside (CROWD).
local STEP_ASIDE = { normal = true, listen = true, leave = true, avoid = true }
local function separate()
	for i, a in civs do
		for j = i + 1, #civs do
			local b = civs[j]
			if a.dead or b.dead or math.abs(a.root.Position.Y - b.root.Position.Y) > 4 then
				continue
			end
			local apart = flat(a.root.Position - b.root.Position)
			if apart.Magnitude < CROWD * 0.75 and flat(a.root.AssemblyLinearVelocity).Magnitude < 0.6
				and flat(b.root.AssemblyLinearVelocity).Magnitude < 0.6
			then
				local function free(c: any): boolean
					return STEP_ASIDE[c.mode] == true and not c.seatSpot and not c.queue and not c.machine
				end
				local mover, other = if free(a) then a else b, if free(a) then b else a
				if free(mover) then
					local away = flat(mover.root.Position - other.root.Position)
					away = if away.Magnitude > 0.05 then away.Unit else Vector3.xAxis
					mover.humanoid:MoveTo(mover.root.Position + away * CROWD * 1.2)
				end
			end
		end
	end
end
CivilianService._separate = separate

-- A landmark's robbery: civilians inside get down, those outside near its door scatter; when it ends, they leave.
local function onLocationState(loc: string, state: unknown)
	local entrance = entranceOf(loc)
	if state == "Active" then
		for _, civ in civs do
			if civ.dead then
				continue
			end
			if indoorsAt(loc, civ.root.Position) then
				local desk = (civ.queue ~= nil and civ.queue.members[1] == civ) or civ.machine ~= nil
				setMode(civ, "cower", { loc = loc, desk = desk })
			elseif entrance and CALM_MODE[civ.mode] and (civ.root.Position - entrance).Magnitude < 70 then
				setMode(civ, "flee", { from = entrance, say = "panic" })
			end
		end
	elseif state ~= "Active" then
		for _, civ in civs do
			if civ.mode == "cower" and civ.data.loc == loc then
				setMode(civ, "leave", { loc = loc })
			end
		end
	end
end

------------------------------------------------------------------------------------------------ avatars
-- A built look: `key` names its pool entry, `hairs` the meshes of its hair (a style in another colour is the same
-- hair; no two live civilians share a look or a hair), `style` its outfit's "f" or "m" (nil: a stored player),
-- `usedAt` when it last walked out (the least recently seen look goes first).
type Look = { model: Model, key: string, hairs: { string }, style: string?, usedAt: number }
local templates: { Look } = {}

local ACCESSORY_SLOTS = { hat = "HatAccessory", face = "FaceAccessory", neck = "NeckAccessory", back = "BackAccessory",
	waist = "WaistAccessory" }

-- The HumanoidDescription of a pool entry: a stored player's look (a user id) or a catalog outfit (a classic shirt and
-- pants, a hair, its accessories, a skin tone; the default blocky body).
local function describe(entry: any): HumanoidDescription
	if type(entry) == "number" then
		return Players:GetHumanoidDescriptionFromUserIdAsync(entry)
	end
	local d = Instance.new("HumanoidDescription")
	d.Shirt, d.Pants, d.HairAccessory = entry.s, entry.p, tostring(entry.h)
	for key, prop in ACCESSORY_SLOTS do
		if entry[key] then
			(d :: any)[prop] = tostring(entry[key])
		end
	end
	local skin = SKIN[(entry.skin or 0) % #SKIN + 1]
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor =
		skin, skin, skin, skin, skin, skin
	return d
end

-- Animated faces (2026-12-08 evening, developer: "Give civilians animated faces too"; picker "Plus personalities"): each
-- civilian wears a marketplace dynamic head drawn at random, tinted by its skin (HeadColor); marked OwnFace, so NpcFaces
-- leaves it and Crew.Faces moves it (client). The heads (2026-12-08 night, developer, with a screenshot of the Marketplace
-- Heads category: "Get a variety of them from the head catalogs") everyday faces from many creators; since 2026-12-08
-- late Roblox's own (developer: "I prefer they use the ones under roblox, they're more expressive"), picked by thumbnail
-- and checked to load with FaceControls and take the tint; none is a crew member's (Crew_Test checks it). n fits anyone;
-- m and f are drawn for that outfit style now and then (HEAD_STYLED); a stored player (no style) gets n.
CivilianService.HEADS = {
	-- Dylan Default, Devon Default, Stevie Standard, Friendly Smile, Shiny Teeth, YAAAWWN, Braces, O_o, Mr. Chuckles,
	-- :], :P, Glee, Whistle, Err..., Concerned, Bored, Freckles, Thinking, Hmmm..., Uh Oh, Toothy Grin, Cheerful Grin,
	-- Awkward Grin, Heeeeeey..., Joyful Smile, Cheerful Hello, Alright, Joyous Surprise, Obvious Wink, Goofball
	n = {
		10687288296, 10723855306, 10638267973, 13692975981, 15554865353, 12946305202, 12945410659, 90451873203405,
		119735386706067, 12937095639, 15093427659, 15555890394, 12992668217, 11308884165, 106621308776559, 132669881188022,
		11244608373, 115319552103544, 117501539542427, 94018341473036, 92253557119526, 108997025427632, 136941665802161,
		13691995281, 12954264879, 71779342356507, 104719952469759, 13821486499, 128699516652713, 121111747672465 },
	-- Classic Male Face, Old Timer, Mysterious, Sir Rich McMoneyston, III, Sigmund, Daring Blonde Beard Face
	m = { 11180212350, 113124428065996, 82341909053958, 137223968501825, 107792872043245, 87840847758855 },
	-- Woman Face, Classic Female Face, Rosey Smile, Embarrassed, Freckled Cheeks
	f = { 10725626210, 11159990982, 118329081640597, 76072415400788, 125847656534235 },
}
CivilianService.HEAD_STYLED = { m = 0.3, f = 0.7 } -- the share drawn from a style's own list

function CivilianService.headFor(style: string?): number
	local own = style and CivilianService.HEADS[style]
	local pool = if own and math.random() < (CivilianService.HEAD_STYLED[style :: string] or 0) then own
		else CivilianService.HEADS.n
	return pool[math.random(#pool)]
end

-- The look of pool entry `entry` as a civilian body: a head for its style (headFor), no animation pack or emotes, the scale evened out
-- (a little height spread), the scripts out, no name or health bar over it. Returns the model and its hair meshes;
-- nil when it could not be built.
function CivilianService._build(entry: any): (Model?, { string }?)
	local ok, model = pcall(function()
		local d = describe(entry)
		d.Head = CivilianService.headFor(if type(entry) == "table" then entry.style else nil)
		for _, prop in { "IdleAnimation", "WalkAnimation", "RunAnimation", "JumpAnimation", "FallAnimation",
			"ClimbAnimation", "SwimAnimation", "MoodAnimation" } do
			(d :: any)[prop] = 0
		end
		pcall(d.SetEmotes, d, {})
		pcall(d.SetEquippedEmotes, d, {})
		d.HeightScale = 0.92 + math.random() * 0.12
		d.WidthScale, d.DepthScale, d.HeadScale = 1, 1, 1
		d.BodyTypeScale, d.ProportionScale = 0, 0
		return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy()
		end
	end
	model.Name = "Civilian"
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local head = model:FindFirstChild("Head")
	if not humanoid or not model:FindFirstChild("HumanoidRootPart") then
		model:Destroy()
		return nil
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.NameDisplayDistance = 0
	humanoid.DisplayName = " "
	if head and head:FindFirstChildOfClass("FaceControls") then
		head:SetAttribute("OwnFace", true) -- (an animated head: Crew.Faces; a head that failed to load keeps its face)
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local hairs = {}
	for _, accessory in model:GetChildren() do
		if accessory:IsA("Accessory") and accessory.AccessoryType == Enum.AccessoryType.Hair then
			local handle = accessory:FindFirstChild("Handle")
			local mesh = handle and (if handle:IsA("MeshPart") then handle.MeshId
				else (handle:FindFirstChildOfClass("SpecialMesh") or {} :: any).MeshId)
			table.insert(hairs, if type(mesh) == "string" and mesh ~= "" then mesh else accessory.Name)
		end
	end
	return model, hairs
end

-- Every pool entry with its key: the stored players ("u<id>") and the catalog outfits ("o<index>").
function CivilianService._entries(): { { key: string, entry: any } }
	local list = {}
	for _, id in AvatarPool.users do
		table.insert(list, { key = "u" .. id, entry = id })
	end
	for i, outfit in AvatarPool.outfits do
		table.insert(list, { key = "o" .. i, entry = outfit })
	end
	return list
end

-- Builds the looks in a shuffled order in the background: WARM_TEMPLATES of them, then one more now and then.
local function warm()
	local order = CivilianService._entries()
	for i = #order, 2, -1 do
		local j = math.random(i)
		order[i], order[j] = order[j], order[i]
	end
	for _, item in order do
		local model, hairs = CivilianService._build(item.entry)
		if model then
			local style = if type(item.entry) == "table" then item.entry.style else nil
			-- a woman's look hurts and dies in a woman's voice (2026-12-17 later, Combat.CombatAudio, DeathGrunt)
			model:SetAttribute("Voice", if style == "f" then "f" else nil)
			table.insert(templates, { model = model, key = item.key, hairs = hairs or {}, style = style, usedAt = -math.huge })
		end
		task.wait(if #templates < WARM_TEMPLATES then WARM_EVERY else 30)
	end
end

-- The look for a new civilian (2026-12-03, developer: "I don't like that I keep seeing repetitive civilians and they
-- looks similar (sahre teh same hair) ... each civilian being a unique individual"): none a live civilian wears, no
-- hair a live civilian has, the least recently seen first. nil when every built look is out (no clone, no double).
function CivilianService._pickLook(looks: { Look }, live: { any }): Look?
	local keys, hairs = {}, {}
	for _, civ in live do
		if civ.look then
			keys[civ.look.key] = true
			for _, hair in civ.look.hairs do
				hairs[hair] = true
			end
		end
	end
	local best: Look? = nil
	for _, look in looks do
		local free = not keys[look.key]
		for _, hair in look.hairs do
			free = free and not hairs[hair]
		end
		if free and (not best or look.usedAt < best.usedAt or (look.usedAt == best.usedAt and math.random() < 0.5)) then
			best = look
		end
	end
	return best
end

-- A full name that fits `style` ("f", "m", or nil for either) and no live civilian has.
function CivilianService._pickName(live: { any }, style: string?): string
	local taken = {}
	for _, civ in live do
		if civ.name then
			taken[civ.name] = true
		end
	end
	local firsts = CivilianService.FIRST
	local function one(): string
		local list = if (style == "f" or style == "m") and math.random() < 0.85 then firsts[style] else firsts.n
		return pick(list) .. " " .. pick(CivilianService.LAST)
	end
	for _ = 1, 50 do
		local name = one()
		if not taken[name] then
			return name
		end
	end
	return one()
end

------------------------------------------------------------------------------------------------ spawning
local function release(civ: any)
	leaveQueue(civ)
	unsit(civ)
	if civ.machine then
		civ.machine.taken = nil
		civ.machine = nil
	end
end

local function remove(civ: any)
	civ.dead = true
	civ.token += 1
	release(civ)
	local i = table.find(civs, civ)
	if i then
		table.remove(civs, i)
	end
	byModel[civ.model] = nil
	if not (civ.workLoc and civ.dead) then -- (an adopted worker's body is its post's to clear: adopt)
		civ.model:Destroy()
	end
end

-- `seedLoc`: a busy landmark's visitor, spawned inside it (its visit starts there).
-- A dressed body for a traffic car's driver (2026-12-04, TrafficService): a look no walker wears now when there is
-- one; no prompt, no brain, not counted among the civilians.
function CivilianService.driverModel(): Model?
	if #templates == 0 then
		return nil
	end
	local look = CivilianService._pickLook(templates, civs) or templates[math.random(#templates)]
	look.usedAt = os.clock()
	local model = look.model:Clone()
	model:SetAttribute("Look", table.find(templates, look)) -- (out of the car, spawnAt keeps the same person)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	return model
end

-- The brain's hold on a body already in the world (spawnAt's clone, or an adopted robbery worker): the tag, the talk
-- prompt, the ragdoll and fall hooks, the clips; not yet living (the caller starts `live`).
local function enlist(model: Model, humanoid: Humanoid, root: BasePart, look: any?, name: string, seedLoc: string?): any
	model:SetAttribute("CivName", name)
	model:SetAttribute("CivMood", pick(CivilianService.MOODS))
	CollectionService:AddTag(model, CivilianService.TAG)
	humanoid.WalkSpeed = WALK_SPEED
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = GROUP
		end
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TalkPrompt"
	prompt.ActionText = "Talk"
	prompt.ObjectText = "" -- the name shows only in the talk
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = TALK_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	RagdollController.bindCharacter(model)
	pcall(root.SetNetworkOwner, root, nil)

	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local civ = {
		model = model, humanoid = humanoid, root = root, animator = animator, prompt = prompt, look = look, name = name,
		path = PathfindingService:CreatePath(agent),
		mode = "normal", data = {}, token = 0, fails = 0, lastSaid = -math.huge, fearedAt = {},
		tracks = {}, locoTracks = {}, activity = nil, loco = nil, locoRate = nil, queue = nil, robbed = false, dead = false,
		grudge = {}, nervousUntil = 0, backedAt = nil, hold = nil, prop = nil, propName = nil, carryUntil = 0,
		seatSpot = nil, machine = nil, idleAt = nil, seedLoc = seedLoc, visiting = seedLoc, seatChat = nil,
	}
	civ.gait = CivilianService.GAITS[math.random(#CivilianService.GAITS)]
	setGait(civ, civ.gait)
	local jump = locomotionAnimations.get("jump")
	if jump then
		local t = animator:LoadAnimation(jump)
		t.Priority = Enum.AnimationPriority.Movement
		t.Looped = false
		civ.locoTracks.jump = t
	end
	humanoid.StateChanged:Connect(function(_, new)
		local jump = civ.locoTracks.jump
		if jump and new == Enum.HumanoidStateType.Jumping then
			jump:Play(0.1)
		elseif jump and (new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running) then
			jump:Stop(0.15)
		end
		-- a fall from a height (pushed off a ledge, out of a car): FALL_KNOCK studs or more and it lands as a ragdoll
		if new == Enum.HumanoidStateType.Freefall then
			civ.fallFrom = root.Position.Y
		elseif new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then
			local from = civ.fallFrom
			civ.fallFrom = nil
			if from and from - root.Position.Y >= FALL_KNOCK and not civ.dead then
				RagdollController.stagger(model, 0.8, { keepMomentum = true })
			end
		end
	end)
	-- any ragdoll it survives (a car, a blast, a hit, a trip, a fall) is the down mode until it is up again
	model:GetAttributeChangedSignal("IsRagdolled"):Connect(function()
		if model:GetAttribute("IsRagdolled") and not civ.dead and humanoid.Health > 0 and civ.mode ~= "down"
			and civ.mode ~= "downed" then
			local from = civ.data and civ.data.from
			setMode(civ, "down", { next = { mode = civ.mode, data = civ.data }, from = from })
		end
	end)
	humanoid.Died:Connect(function()
		if civ.dead then
			return
		end
		civ.dead = true
		civ.token += 1
		release(civ)
		dropProp(civ, true)
		for _, t in animator:GetPlayingAnimationTracks() do
			t:Stop(0)
		end
		model:SetAttribute("Scared", true)
		prompt:Destroy()
		DeathGrunt.play(model)
		task.delay(CORPSE_TIME, remove, civ)
	end)
	table.insert(civs, civ)
	byModel[model] = civ
	model:SetAttribute("Mode", "normal")
	return civ
end

-- `lookOf`: a driverModel to keep the look of (a driver out of their car: TrafficService's bail, Carjack).
function CivilianService.spawnAt(point: Vector3, seedLoc: string?, lookOf: Instance?): any?
	local kept = lookOf and templates[lookOf:GetAttribute("Look") :: any]
	local look = if folder then kept or CivilianService._pickLook(templates, civs) else nil
	if not look then
		return nil
	end
	look.usedAt = os.clock()
	local model = look.model:Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	humanoid.MaxHealth, humanoid.Health = 100, 100
	model:PivotTo(CFrame.new(point) * CFrame.Angles(0, math.random() * 2 * math.pi, 0))
	model.Parent = folder
	local civ = enlist(model, humanoid, root, look, CivilianService._pickName(civs, look.style), seedLoc)
	-- something to carry (CARRY: a suitcase prefers the Bank and the Casino), spawned out of sight: no pop
	local roll = math.random()
	for _, entry in CivilianService.CARRY do
		roll -= entry[2]
		if roll < 0 then
			giveProp(civ, entry[1])
			break
		end
	end
	task.spawn(live, civ)
	return civ
end

-- Robbery workers (2026-12-05 evening, developer: "Cashiers, bank clerks, manager and all the NPC workers for the
-- robbery places, add the same civilian mechanics for them (they get ragdoll when hit, try to flee, finisher on them,
-- etc.)"; picker "Full civilian set"): a player's first hit on one makes it a civilian from then on (tag Civilian and
-- this brain: the hit reactions and ragdolls, the crawl when low, the stomp and finishers, begging, the talk), and it
-- runs out of its building first (runFrom, civ.workExit). Its controller (NPCReactionAnimator, FleeingManager) stands
-- down on the attribute Adopted and its NPCSpawnManager puts a fresh worker at the post later; the robbery does not
-- need them. Killed, its body is left for that manager (the SlowFoods Manager's key stays on it through a robbery).
CivilianService.WORKERS = { BankClerk = "Bank", Cashier = "SlowFoods", SlowFoodsManager = "SlowFoods",
	Gas2GoCashier = "Gas2Go", NewsWorker = "NewsStation", CasinoCashier = "Casino" }

function CivilianService.adopt(model: Instance?): any?
	if not model then
		return nil
	end
	if byModel[model] then
		return byModel[model]
	end
	if not folder or not model:IsA("Model") or CollectionService:HasTag(model, CivilianService.TAG)
		or Players:GetPlayerFromCharacter(model) then
		return nil
	end
	local loc
	for tag, where in CivilianService.WORKERS do
		if CollectionService:HasTag(model, tag) then
			loc = where
			break
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not (loc and humanoid and root and root:IsA("BasePart")) or humanoid.Health <= 0 then
		return nil
	end
	model:SetAttribute("Adopted", true)
	CollectionService:RemoveTag(model, "Witness") -- (no longer staff: queues, interiors and crime witnesses skip it)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end
	local civ = enlist(model, humanoid, root, nil, CivilianService._pickName(civs, nil), nil)
	civ.workLoc, civ.workExit = loc, entranceOf(loc)
	task.spawn(live, civ)
	return civ
end

-- Could a player see a body standing at `point`? In their line of sight (PolicePatrols.seenByAny), closer than
-- SPAWN_MIN * 0.8, or not behind them (their character faces about where their camera looks).
function CivilianService._seen(point: Vector3, roots: { BasePart }): boolean
	for _, r in roots do
		local to = flat(point - r.Position)
		if to.Magnitude < SPAWN_MIN * 0.8 then
			return true
		end
		if flat(r.CFrame.LookVector):Dot(to.Unit) > -0.3 and PolicePatrols.seenByAny(point, { r }) then
			return true
		end
	end
	return false
end

-- The city's footpath extent (x, z), for spawns anywhere.
local cityLow: Vector3?, cityHigh: Vector3? = nil, nil
local function cityBounds(): (Vector3, Vector3)
	if not (cityLow and cityHigh) then
		local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, part in Workspace.Map.City.FootPaths:GetDescendants() do
			if part:IsA("BasePart") then
				low, high = low:Min(part.Position), high:Max(part.Position)
			end
		end
		cityLow, cityHigh = low, high
	end
	return cityLow :: Vector3, cityHigh :: Vector3
end

-- No living civilian within SPACING studs of (x, z)?
function CivilianService._spaced(x: number, z: number): boolean
	for _, civ in civs do
		if not civ.dead and Vector2.new(civ.root.Position.X - x, civ.root.Position.Z - z).Magnitude < SPACING then
			return false
		end
	end
	return true
end
local spaced = CivilianService._spaced

-- A footpath point for a new civilian: SPAWN_MIN..SPAWN_MAX from `around` (or anywhere in the city), SPACING from
-- every other civilian, out of every player's sight. nil when none was found this step.
local function spawnPoint(around: Vector3?, roots: { BasePart }): Vector3?
	local low, high = cityBounds()
	for _ = 1, SPAWN_TRIES do
		local point = PolicePatrols.walkway(function()
			for _ = 1, 25 do
				local x, z
				if around then
					local angle, d = math.random() * 2 * math.pi, SPAWN_MIN + math.random() * (SPAWN_MAX - SPAWN_MIN)
					x, z = around.X + math.cos(angle) * d, around.Z + math.sin(angle) * d
				else
					x, z = low.X + math.random() * (high.X - low.X), low.Z + math.random() * (high.Z - low.Z)
				end
				if spaced(x, z) then
					return x, z
				end
			end
			return around and around.X or low.X, around and around.Z or low.Z
		end, true)
		if point and spaced(point.X, point.Z) and not CivilianService._seen(point, roots) then
			return point
		end
	end
	return nil
end

-- Makes room in a full crowd: the city's furthest calm civilian over NEAR + 60 from every player goes. False if none.
local function removeFarthest(roots: { BasePart }): boolean
	local far, farD = nil, NEAR + 60
	for _, civ in civs do
		if civ.dead or not CALM_MODE[civ.mode] or civ.visiting then
			continue
		end
		local d = math.huge
		for _, r in roots do
			d = math.min(d, (r.Position - civ.root.Position).Magnitude)
		end
		if d > farD then
			far, farD = civ, d
		end
	end
	if far then
		remove(far)
	end
	return far ~= nil
end

-- Busy landmarks: one open landmark within ACTIVE of a player and short of its seedTarget gets a visitor inside (out of
-- sight). True when one was added.
local seedTarget: { [string]: number } = {}
local function seed(roots: { BasePart }): boolean
	for loc in LANDMARKS do
		local entrance = entranceOf(loc)
		local near = false
		if entrance and isOpen(loc) then
			for _, r in roots do
				if (r.Position - entrance).Magnitude < ACTIVE then
					near = true
					break
				end
			end
		end
		if not near then
			seedTarget[loc] = nil
			continue
		end
		local target = seedTarget[loc] or math.random(SEED_MIN, SEED_MAX)
		seedTarget[loc] = target
		local inside = 0
		for _, civ in civs do
			if not civ.dead and civ.visiting == loc then
				inside += 1
			end
		end
		if inside < target then
			local p = insideSpot(loc)
			if p and not CivilianService._seen(p, roots) and (#civs < MAX_CIVILIANS or removeFarthest(roots)) then
				if CivilianService.spawnAt(p, loc) then
					return true
				end
			end
		end
	end
	return false
end
CivilianService._seed = seed

-- One step of the crowd: the stuck and unseen go; a landmark near a player short of visitors gets one inside (seed); a
-- player with fewer than NEAR_MIN round them gets one (the city's furthest unseen civilian makes room when the crowd is
-- full); otherwise one more anywhere in the city.
local function populate()
	local roots = PolicePatrols.playerRoots()
	for i = #civs, 1, -1 do
		local civ = civs[i]
		if not civ.dead and civ.fails >= 3 and CALM_MODE[civ.mode] and not PolicePatrols.seenByAny(civ.root.Position, roots) then
			remove(civ)
		end
	end
	if #roots == 0 or #templates == 0 or seed(roots) then
		return
	end
	local target, fewest = nil, NEAR_MIN
	for _, r in roots do
		local count = 0
		for _, civ in civs do
			if (civ.root.Position - r.Position).Magnitude < NEAR then
				count += 1
			end
		end
		if count < fewest then
			target, fewest = r, count
		end
	end
	if target and #civs >= MAX_CIVILIANS then
		if not removeFarthest(roots) then
			return
		end
	elseif #civs >= MAX_CIVILIANS then
		return
	end
	local point = spawnPoint(if target then target.Position else nil, roots)
	if point then
		CivilianService.spawnAt(point)
	end
end

------------------------------------------------------------------------------------------------ start
function CivilianService.start()
	local f = Workspace:FindFirstChild("Civilians") or Instance.new("Folder")
	f.Name = "Civilians"
	f.Parent = Workspace
	folder = f :: Folder
	local seats = Instance.new("Folder")
	seats.Name = "CivilianSeats"
	seats.Parent = Workspace
	seatFolder = seats
	propsFolder = game:GetService("ServerStorage"):FindFirstChild("CivilianProps")
	if not PhysicsService:IsCollisionGroupRegistered(GROUP) then
		PhysicsService:RegisterCollisionGroup(GROUP)
	end
	PhysicsService:CollisionGroupSetCollidable(GROUP, GROUP, false) -- a crowd on a footpath does not jam
	for _, other in { RagdollController.CORPSE_GROUP, "Ragdoll" } do
		if PhysicsService:IsCollisionGroupRegistered(other) then
			PhysicsService:CollisionGroupSetCollidable(GROUP, other, false)
		end
	end

	local police = ReplicatedStorage:WaitForChild("PoliceRemotes")
	Callout = police:WaitForChild("Callout") :: RemoteEvent
	;(police:WaitForChild("AimedAt") :: RemoteEvent).OnServerEvent:Connect(onAimed)
	local remotes = ReplicatedStorage:FindFirstChild("CivilianRemotes") or Instance.new("Folder")
	remotes.Name = "CivilianRemotes"
	remotes.Parent = ReplicatedStorage
	local talking = remotes:FindFirstChild("Talking") or Instance.new("RemoteEvent")
	talking.Name = "Talking"
	talking.Parent = remotes
	;(talking :: RemoteEvent).OnServerEvent:Connect(onTalking)

	local events = ServerScriptService.Blaster.Events
	local shot = events:FindFirstChild("Shot")
	if shot then
		(shot :: BindableEvent).Event:Connect(function(shooter: unknown, origin: unknown, impacts: unknown)
			if typeof(origin) == "Vector3" then
				local player = if typeof(shooter) == "Instance" and shooter:IsA("Player") then shooter else nil
				local landed = {}
				if type(impacts) == "table" then
					for _, p in impacts :: { any } do
						if typeof(p) == "Vector3" then
							table.insert(landed, p)
						end
					end
				end
				CivilianService.crime(player, origin, PANIC_RANGE, landed)
			end
		end)
	end
	events.Damaged.Event:Connect(function(attacker: unknown, humanoid: unknown)
		if typeof(attacker) ~= "Instance" or not attacker:IsA("Player") or typeof(humanoid) ~= "Instance" then
			return
		end
		local civ = byModel[(humanoid :: Instance).Parent :: Instance] or CivilianService.adopt((humanoid :: Instance).Parent :: Instance)
		if civ and not civ.dead then
			local theirs = rootOf(attacker)
			local from = if theirs then theirs.Position else civ.root.Position
			upset(civ, attacker)
			local h = civ.humanoid :: Humanoid
			if civ.mode == "downed" then
				say(civ, "beg", true) -- (every hit on it: a plea)
			elseif Downed.willDown(civ.model) then -- (once a life: Downed marks WasDowned)
				say(civ, "hurt", true)
				setMode(civ, "downed", { from = from })
			else
				setMode(civ, "flee", { from = from, say = "hurt" })
			end
		end
		local theirs = rootOf(attacker)
		if theirs then
			CivilianService.crime(attacker, theirs.Position, 45, nil, civ)
		end
	end)
	-- hit by a criminal (Civilians.Muggings: a mugger shooting or hitting one that ran; Tagged carries NPC shooters,
	-- Damaged only players): down to the crawl when low, else away from them
	events.Tagged.Event:Connect(function(attacker: unknown, humanoid: unknown)
		if typeof(attacker) ~= "Instance" or not attacker:IsA("Model") or typeof(humanoid) ~= "Instance" then
			return
		end
		local civ = byModel[(humanoid :: Instance).Parent :: Instance]
		if not civ or civ.dead then
			return
		end
		local theirs = (attacker :: Model).PrimaryPart
		local from = if theirs then theirs.Position else civ.root.Position
		if civ.mode == "downed" then
			say(civ, "beg", true)
		elseif Downed.willDown(civ.model) then
			say(civ, "hurt", true)
			setMode(civ, "downed", { from = from })
		else
			setMode(civ, "flee", { from = from, say = "hurt" })
		end
	end)
	events.Eliminated.Event:Connect(function(attacker: unknown, humanoid: unknown)
		if typeof(attacker) == "Instance" and attacker:IsA("Player") and typeof(humanoid) == "Instance"
			and humanoid:IsA("Humanoid") and humanoid.RootPart
		then
			CivilianService.crime(attacker, humanoid.RootPart.Position, 70)
		end
	end)

	task.spawn(function()
		local ls = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("LocationState")
		ls.AttributeChanged:Connect(function(attribute)
			local loc = string.match(attribute, "^(.+)State$")
			if loc and LANDMARKS[loc] then
				onLocationState(loc, ls:GetAttribute(attribute))
			end
		end)
	end)

	task.spawn(warm)
	task.spawn(function()
		(require(script.Parent:WaitForChild("Muggings")) :: any).start(CivilianService)
	end)
	task.spawn(function()
		local acc, meleeAcc = 0, 0
		while true do
			local dt = task.wait(0.15)
			for _, civ in civs do
				if not civ.dead and not FarSleep.asleep(civ.root) then -- (asleep: anchored and standing, FarSleep)
					-- a weld (a prop in the hand, a seat) hands the body back to auto ownership, and a nearby player's client
					-- then ran it: the server's MoveTo stuttered at every waypoint and the jittery replicated speed flipped
					-- the walk and run clips (measured 2026-12-03: 24 of 40 client-owned, 19 -> 0 -> 19 studs/s)
					local ok, auto = pcall(civ.root.GetNetworkOwnershipAuto, civ.root)
					if ok and auto then
						pcall(civ.root.SetNetworkOwner, civ.root, nil)
					end
					updateLocomotion(civ)
				end
			end
			meleeAcc += dt
			if meleeAcc >= 0.25 then
				meleeAcc = 0
				meleeStep()
			end
			acc += dt
			if acc >= 1 then
				acc = 0
				fearStep(os.clock())
				separate()
				populate()
			end
		end
	end)
end

return CivilianService

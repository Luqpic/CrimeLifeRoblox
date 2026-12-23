--!strict
-- Character clips for combat and robbery (2026-11-20). All are group 4998611's Player_* clips from the Blender pipeline
-- (ids in Blender/_enemies/ids.json); they play on any R15 character or NPC. The Crime* clips are made
-- (Blender/_enemies/Player/Player_Crime*.rbxmx, uploaded 2026-11-20). Each use takes the first name in its list that has
-- an id.
local Clips = {}

Clips.ids = {
	Choked = "rbxassetid://84852849800147", -- hands at the throat, legs kicking (the takedown's victim)
	RepairKneel = "rbxassetid://121944371724979", -- down onto one knee, working at something in front
	RepairLoop = "rbxassetid://90730140087815", -- kneeling, working it in a loop
	-- a phone in both hands at the chest (2026-12-08: the UGC "Phone Texting" idle, dvdko Animations, bundle 63383364374504;
	-- the Route C clip it replaced bent the legs)
	DeviceBrowse = "rbxassetid://135965585030273",
	-- The Crime* set (Blender, uploaded 2026-11-20):
	CrimeRegister = "rbxassetid://86275032162106", -- grabbing cash from a drawer, hands in turn
	CrimeType = "rbxassetid://94136719654492", -- typing at a desk
	CrimePickUp = "rbxassetid://96438680246946", -- a squat and lift
	CrimeChoke = "rbxassetid://123284190249472", -- the takedown chokehold (1.6 s)
	CrimeStagger = "rbxassetid://119918548663254", -- an enemy's headshot stagger (0.5 s)
	-- Robbery interactions remade (2026-12-05, Route C, Blender/_skill/CrimeLife/Civilians/rob_clips.py; pickers "Pry it
	-- open, scoop cash", "Hack the keypad, grab cash"), uploaded as Player_Crime*:
	CrimeRegisterOpen = "rbxassetid://128067376296781", -- a hand slammed on the register, the drawer yanked open (0.8 s)
	CrimeRegisterLoop = "rbxassetid://101184137161568", -- scooping notes into the pockets, a glance over the shoulder (loop)
	CrimeATMHack = "rbxassetid://129665113168110", -- a device pushed into the card slot, a hand onto the keypad (0.8 s)
	CrimeATMLoop = "rbxassetid://126060298340458", -- fast taps, a look at the screen, the notes pulled from the cash slot (loop)
	-- (2026-12-11, Civilians/ryder_clips.py, uploaded as Player_CrimeCarry) the supply crate hugged at the chest between the
	-- forearms, a slow two-beat bob (loop, arms only)
	CrimeCarry = "rbxassetid://112042466464220",
	-- Each carried supply its own (2026-12-19, Civilians/carry_clips.py, uploaded as Player_Carry* / Player_PickUp*; picker
	-- "Own pick-up + own hold each"): the hold loops over the walk (arms and torso; the camera's the right arm only), the
	-- pick-up plays once as the Tool arrives and ends on the hold's pose. The Tool's attribute CarryClip names the pair.
	CarryBox = "rbxassetid://129816790142062", -- hugged at the chest, a light springy bob
	CarryBarrel = "rbxassetid://96460472389793", -- hugged upright, leaned back, the weight rocked
	CarryATM = "rbxassetid://132007898217272", -- hugged upright, straining, a heavy waddle
	CarryGoldBar = "rbxassetid://113888906025307", -- across both palms, looked down at, a slow bob
	CarryJewel = "rbxassetid://132168076821134", -- held close, hunched over it, glances over both shoulders
	CarryCamera = "rbxassetid://119736903082722", -- the tripod camera on the right shoulder
	PickUpBox = "rbxassetid://97388202437453", -- a squat, gripped by its sides, stood up with (1 s)
	PickUpBarrel = "rbxassetid://131874204855469", -- a deep squat round it, a strained lift (1.3 s)
	PickUpATM = "rbxassetid://100188873963720", -- yanked back off the wall, a stagger, steadied (1.5 s)
	PickUpCamera = "rbxassetid://126179589677738", -- lifted high, swung onto the shoulder (1.2 s)
	PickUpGoldBar = "rbxassetid://95325870430620", -- bent over the pile, a heave up (1.2 s)
	PickUpJewel = "rbxassetid://124188216935892", -- a careful reach and lift, drawn in, a look round (1.2 s)
	-- The finishers, round 3 (Blender, the animate-roblox-characters skill, uploaded 2026-12-02 night as Player_Crime*R3;
	-- real joint limits, no clipping between the two): the wounded enemy's loop and three paired moves (the player's swing,
	-- the enemy's fall; markers Impact / Impact1 / Impact2 and Kill, frames in Enemy.Scripts.Finishers.MOVES).
	-- Rollback (the afternoon's clips): Dazed 129139917730735, Finish1 122149489055396, Finished1 134744080532383,
	-- Finish2 111825125202596, Finished2 93965207021840, Finish3 101185573265287, Finished3 126376196149465.
	CrimeDazed = "rbxassetid://93592731753711", -- dazed: a stumbling half step, arms out, head shakes, a hand rubbing the temple (loop)
	CrimeFinish1 = "rbxassetid://119432888700836", -- a forehand sweep onto the left temple, the follow-through over the left shoulder
	CrimeFinished1 = "rbxassetid://108348440764575", -- spun to its right, falls face down
	CrimeFinish2 = "rbxassetid://90534474643583", -- a forehand, then a held, trembling, charged backhand onto the right temple
	CrimeFinished2 = "rbxassetid://73254531248627", -- staggers, then falls onto its back
	CrimeFinish3 = "rbxassetid://99266728375343", -- a one-handed called-shot home run, a high finish, feet planted
	CrimeFinished3 = "rbxassetid://117321896435983", -- launched back and spun, a step, onto its back
	-- Ten more (2026-12-08, Blender finish4-13.py, uploaded as Player_Crime*R3; names, frames, launches and sound cues in
	-- Combat.FinisherMoves): the enemy's clip ends where the ragdoll takes over (its Launch marker).
	CrimeFinish4 = "rbxassetid://101253904097460", -- SLAP OF SHAME: two slaps, a "one moment" wind-up, the big one, three claps
	CrimeFinished4 = "rbxassetid://132780299316159",
	CrimeFinish5 = "rbxassetid://119791226885188", -- TO THE MOON: a deep crouch, the uppercut, shading the eyes to watch it go
	CrimeFinished5 = "rbxassetid://117624252794436",
	CrimeFinish6 = "rbxassetid://98938467602776", -- HEADBUTT x3: by the collar, three headbutts, rubs its own forehead
	CrimeFinished6 = "rbxassetid://95007223317484",
	CrimeFinish7 = "rbxassetid://115815798568709", -- SPARTAN KICK: the knee chambered high, the sole to the chest, a shoulder brush
	CrimeFinished7 = "rbxassetid://91968100129096",
	CrimeFinish8 = "rbxassetid://73691496077968", -- ONE INCH PUNCH: the fist on the chest, a snap of the hips, a bow
	CrimeFinished8 = "rbxassetid://114027704763075",
	CrimeFinish9 = "rbxassetid://92912411405942", -- FLICK OF DISRESPECT: a flick to the forehead, it tips back like a plank
	CrimeFinished9 = "rbxassetid://80584299007028",
	CrimeFinish10 = "rbxassetid://76904177950806", -- TIMBER! (Fire Axe): two chops at the leg, it falls like a tree
	CrimeFinished10 = "rbxassetid://122855383163182",
	CrimeFinish11 = "rbxassetid://103627096261988", -- SLICE AND DICE (Machete, Knife): four slashes, the flick, the late fall
	CrimeFinished11 = "rbxassetid://100671312412829",
	CrimeFinish12 = "rbxassetid://126496565884468", -- SPIN TO WIN (bat-like weapons): a full pirouette into the home run
	CrimeFinished12 = "rbxassetid://139969722571313",
	CrimeFinish13 = "rbxassetid://122929546028554", -- AURA FARM: arms crossed, the stare; it faints. Never touched
	CrimeFinished13 = "rbxassetid://139831183038837",
	-- a bystander filming a finisher on the phone, both hands, chin height (2026-12-08, Route C, Civilians/film_clips.py)
	CivFilm = "rbxassetid://137966278538313",
	-- Civilians' own reactions (Route C, 2026-12-03, Blender/_skill/CrimeLife/Civilians/arrest_clips.py), upper body:
	CivHitBack = "rbxassetid://140167554675583", -- thrown back, arms up, recovering
	CivHitSpin = "rbxassetid://105498019780427", -- the shoulders spun away, an arm flung
	CivHitGut = "rbxassetid://86654085487809", -- doubled over, hands to the belly
	CivFlinchDuck = "rbxassetid://102169056844314", -- a duck behind raised hands
	CivFlinchTurn = "rbxassetid://83221896138120", -- a turn away behind a raised arm
	-- (2026-12-04, Blender/_skill/CrimeLife/Civilians/getup_clips.py) out of a ragdoll, ending on the idle's pose
	GetUpBack = "rbxassetid://77697685320693", -- on the back: sit-up on the hands, sit, roll forward, crouch, stand
	GetUpFront = "rbxassetid://111525987826309", -- face down: push-up, hands and knees, one knee, stand
	-- (2026-12-05 night, Blender/_skill/CrimeLife/Civilians/crawl_clips.py)
	CivCrawl = "rbxassetid://106404834402258", -- a wounded crawl on the belly, in place, 1.2 s loop (Enemy.Scripts.Downed)
	-- Injuries (2026-12-17, Blender/_skill/CrimeLife/Civilians/injury_clips.py, uploaded as Player_Inj*; played by
	-- Enemy.Scripts.Injuries and Downed). R = the right arm or leg is the hurt one, L its mirror.
	InjArmLossR = "rbxassetid://122753664056921", -- the arm comes off: a jolt, curled over it, a hand to the head, a glance back (1 s, upper body)
	InjArmLossL = "rbxassetid://95252065198985",
	InjMaimedRunR = "rbxassetid://130624099721063", -- running hunched over the hurt side, the free arm pumping, looking back (loop, upper body)
	InjMaimedRunL = "rbxassetid://89054682191775",
	InjLimpR = "rbxassetid://80693255032632", -- a limp on a shot leg: a short dip onto it, a long stance on the good one (loop, legs; 3.6 studs/s at rate 1)
	InjLimpL = "rbxassetid://110583155157419",
	InjDragCrawl = "rbxassetid://87950126357571", -- both legs gone: dragged face down by the arms, legs dead (loop, 1.5 s)
	InjArmlessWorm = "rbxassetid://72776880110435", -- both arms gone: knees drawn under, a push forward (loop, 1.3 s)
	InjBleedOut = "rbxassetid://93363354013781", -- from the crawl: a last weak reach, the head down on its cheek, a last breath (1.8 s)
	CivStomp = "rbxassetid://104787083803484", -- the stomp finisher, the player's side: the heel lands at 0.23 s (frame 7, 2026-12-09)
	-- the ground finishers (2026-12-09, Blender/_skill/CrimeLife/Civilians/ground_clips.py; Combat.FinisherMoves.GROUND)
	CivGround1 = "rbxassetid://92706324957092", -- HAMMER TIME: both fists down on the back at 0.7 s
	CivGround2 = "rbxassetid://95000561651071", -- KNEE DROP: the knee lands at 0.27 s, then a flex
	CivGround3 = "rbxassetid://121743019224815", -- TAKE A SEAT: sat on the back at 0.47 s, a thumbs up, a hop off
	CivGround4 = "rbxassetid://103167689317447", -- TAP DANCE: stomps at 0.2, 0.47 and 0.77 s
	CivGround5 = "rbxassetid://83393090096969", -- SUPERHERO LANDING: the fist on the back at 0.67 s
	-- crew abilities (2026-12-06, Blender/_skill/CrimeLife/Civilians/crew_clips.py; the right hand keeps the Tool)
	CrewShove = "rbxassetid://78638477937117", -- Brick: a two-handed shove, the push lands at 0.37 s (upper body)
	CrewUppercut = "rbxassetid://84649742417799", -- Knuckles: a left uppercut, the blow at 0.37 s (upper body)
	CrewWhistle = "rbxassetid://104425646871965", -- Echo: points off to the side, then waves overhead (upper body)
	CrewThrow = "rbxassetid://79885944182341", -- Blaze: a left overarm throw, released at 0.4 s (upper body)
	CrewDash = "rbxassetid://95193932749725", -- Viper: a low gather, a long left palm strike at 0.27 s (upper body)
	CrewSlam = "rbxassetid://105913049146035", -- Titan: fists overhead, a squat slam, impact at 0.43 s (full body)
	-- the six new Legendaries (2026-12-24, legend_clips.py)
	CrewSpin = "rbxassetid://80682942574784", -- Katana: one full whirl, the blade out from 0.27 to 0.9 s (full body)
	CrewStopBullets = "rbxassetid://135404519766673", -- Chosen: a sway aside, the palm up at 0.67 s, pushed out at 1.07 s (upper body)
	CrewKnives = "rbxassetid://131691132164781", -- Fifth: arms crossed, both flung open at 0.53 s (upper body)
	CrewRedLight = "rbxassetid://80171754527278", -- Host: a hand raised slowly, closed to a fist at 0.67 s (upper body)
	CrewBodyThrow = "rbxassetid://97756589049272", -- Venom: grabs at 0.3 s, overhead from 0.6 s, throws at 1.1 s (full body)
	CrewStickUp = "rbxassetid://121717808935472", -- Bonnie: the gun out at 0.3 s, the free hand waves theirs up (upper body)
	HandsUp = "rbxassetid://114053985703924", -- (the civilians' surrender, held: Bonnie's victims)
	-- the tycoon (2026-12-23, Blender/_skill/CrimeLife/Civilians/tycoon_clips.py; TycoonWorkers POST, ScrapService)
	TycoonPress = "rbxassetid://114520752410565", -- cranks a valve wheel, slams the big button, looks up at the ram (loop, 3 s)
	TycoonBar = "rbxassetid://91884969470127", -- the shaker shaken hard, a high pour, a flourish (loop, 3.2 s)
	TycoonSort = "rbxassetid://137143298775614", -- out of the middle tub, held up, tossed right, then left (loop, 3.2 s)
	TycoonRadio = "rbxassetid://80006587327687", -- talks into the mic, then leans in and turns the knob (loop, 4 s)
	TycoonLoad = "rbxassetid://84912806310784", -- a hugged crate: down, a shove, heaved up, swung to the side (loop, 2.7 s)
	TycoonRip = "rbxassetid://94412846637880", -- the player: two tugs, torn off backwards into CarryBox's hug at 0.65 s (upper body, 1 s)
	CrewBrace = "rbxassetid://101822189808139", -- Tank Tina: knees bent, the left forearm up as a shield (loop)
} :: { [string]: string }

Clips.uses = {
	Register = { "CrimeRegisterLoop", "CrimeRegister", "DeviceBrowse" }, -- registers, stealing supplies (held)
	RegisterOpen = { "CrimeRegisterOpen" }, -- first, the drawer pried open
	ATM = { "CrimeATMLoop", "CrimeRegister" }, -- ATMs: Rob ATM, Rip Out ATM (held)
	ATMOpen = { "CrimeATMHack" }, -- first, the device into the card slot
	Type = { "CrimeType", "DeviceBrowse" }, -- the computer hack, the safe keypad
	Hack = { "DeviceBrowse" }, -- a phone in both hands: the camera hack, reading the hacked code (2026-12-08, with HeldProps' Phone)
	PickUp = { "CrimePickUp", "RepairKneel" }, -- picking something up
	-- a carry prompt held (UI 2.2, 2026-12-20, picker "Crouch and reach"): down to the thing and both hands on it, then
	-- gripping and straining while the prompt fills; the kneel until CrimeReachDown / CrimeReachLoop are uploaded
	ReachDown = { "CrimeReachDown", "RepairKneel" },
	ReachLoop = { "CrimeReachLoop", "RepairLoop" },
	Carry = { "CrimeCarry" }, -- (2026-12-11) a supply held in both arms in front while carried (InteractionAnimations)
	-- (2026-12-19) a carry Tool's own pair, by its attribute CarryClip (InteractionAnimations.watchCarry; Carry above
	-- for a Tool without one)
	CarryBox = { "CarryBox" }, PickUpBox = { "PickUpBox" },
	CarryBarrel = { "CarryBarrel" }, PickUpBarrel = { "PickUpBarrel" },
	CarryATM = { "CarryATM" }, PickUpATM = { "PickUpATM" },
	CarryGoldBar = { "CarryGoldBar" }, PickUpGoldBar = { "PickUpGoldBar" },
	CarryJewel = { "CarryJewel" }, PickUpJewel = { "PickUpJewel" },
	CarryCamera = { "CarryCamera" }, PickUpCamera = { "PickUpCamera" },
	KneelDown = { "RepairKneel" }, -- safes, C4, lockpicks, deposit boxes: down first
	KneelLoop = { "RepairLoop" }, -- then this while it lasts
	Choker = { "CrimeChoke" }, -- the takedown, the player's side
	Choked = { "Choked" }, -- the takedown, the enemy's side
	Stagger = { "CrimeStagger" }, -- an enemy's headshot stagger
	Dazed = { "CrimeDazed" }, -- a wounded enemy waiting to be finished
	Finish1 = { "CrimeFinish1" }, -- the finishers, the player's side
	Finish2 = { "CrimeFinish2" },
	Finish3 = { "CrimeFinish3" },
	Finished1 = { "CrimeFinished1" }, -- and the enemy's
	Finished2 = { "CrimeFinished2" },
	Finished3 = { "CrimeFinished3" },
	Finish4 = { "CrimeFinish4" }, Finished4 = { "CrimeFinished4" }, -- (2026-12-08: Combat.FinisherMoves 4-13)
	Finish5 = { "CrimeFinish5" }, Finished5 = { "CrimeFinished5" },
	Finish6 = { "CrimeFinish6" }, Finished6 = { "CrimeFinished6" },
	Finish7 = { "CrimeFinish7" }, Finished7 = { "CrimeFinished7" },
	Finish8 = { "CrimeFinish8" }, Finished8 = { "CrimeFinished8" },
	Finish9 = { "CrimeFinish9" }, Finished9 = { "CrimeFinished9" },
	Finish10 = { "CrimeFinish10" }, Finished10 = { "CrimeFinished10" },
	Finish11 = { "CrimeFinish11" }, Finished11 = { "CrimeFinished11" },
	Finish12 = { "CrimeFinish12" }, Finished12 = { "CrimeFinished12" },
	Finish13 = { "CrimeFinish13" }, Finished13 = { "CrimeFinished13" },
	Film = { "CivFilm" }, -- a bystander filming a finisher (Civilians.CivilianService MODES.film)
	CivHit1 = { "CivHitBack" }, -- a civilian's hit (HitReaction picks one at random)
	CivHit2 = { "CivHitSpin" },
	CivHit3 = { "CivHitGut" },
	CivFlinch1 = { "CivFlinchDuck" }, -- and its flinch
	CivFlinch2 = { "CivFlinchTurn" },
	-- (2026-12-04) getting up from a ragdoll, any NPC (RagdollController): from the back, feet toward the root's front;
	-- from the belly, head toward the front
	GetUpBack = { "GetUpBack" },
	GetUpFront = { "GetUpFront" },
	Crawl = { "CivCrawl" }, -- (2026-12-05 night) downed and crawling away: civilians, police and gangs
	-- (2026-12-17) injuries: Downed's crawl for a body with no legs or no arms (attribute CrawlClip), the bleed-out at its
	-- end, the limb lost alive and the run after it, the limp (Enemy.Scripts.Injuries)
	DragCrawl = { "InjDragCrawl" },
	ArmlessWorm = { "InjArmlessWorm" },
	BleedOut = { "InjBleedOut" },
	ArmLossR = { "InjArmLossR" },
	ArmLossL = { "InjArmLossL" },
	MaimedRunR = { "InjMaimedRunR" },
	MaimedRunL = { "InjMaimedRunL" },
	LimpR = { "InjLimpR" },
	LimpL = { "InjLimpL" },
	Stomp = { "CivStomp" }, -- the stomp on someone on the ground (Enemy.Scripts.Finishers)
	Ground1 = { "CivGround1" }, -- (the ground finishers, Enemy.Scripts.Finishers)
	Ground2 = { "CivGround2" }, -- (the ground finishers, Enemy.Scripts.Finishers)
	Ground3 = { "CivGround3" }, -- (the ground finishers, Enemy.Scripts.Finishers)
	Ground4 = { "CivGround4" }, -- (the ground finishers, Enemy.Scripts.Finishers)
	Ground5 = { "CivGround5" }, -- (the ground finishers, Enemy.Scripts.Finishers)
	CrewShove = { "CrewShove" }, -- (crew, Crew.CrewAbilities)
	CrewUppercut = { "CrewUppercut" }, -- (crew, Crew.CrewAbilities)
	CrewWhistle = { "CrewWhistle" }, -- (crew, Crew.CrewAbilities)
	CrewThrow = { "CrewThrow" }, -- (crew, Crew.CrewAbilities)
	CrewDash = { "CrewDash" }, -- (crew, Crew.CrewAbilities)
	CrewSlam = { "CrewSlam" }, -- (crew, Crew.CrewAbilities)
	CrewBrace = { "CrewBrace" }, -- (crew, Crew.CrewAbilities)
	CrewSpin = { "CrewSpin" }, -- (crew, Crew.CrewAbilities)
	CrewStopBullets = { "CrewStopBullets" }, -- (crew, Crew.CrewAbilities)
	CrewKnives = { "CrewKnives" }, -- (crew, Crew.CrewAbilities)
	CrewRedLight = { "CrewRedLight" }, -- (crew, Crew.CrewAbilities)
	CrewBodyThrow = { "CrewBodyThrow" }, -- (crew, Crew.CrewAbilities)
	CrewStickUp = { "CrewStickUp" }, -- (crew, Crew.CrewAbilities)
	HandsUp = { "HandsUp" }, -- (crew, Crew.CrewAbilities)
}

-- The asset id for a use, or nil when none of its clips is uploaded yet.
function Clips.id(use: string): string?
	for _, name in Clips.uses[use] or {} do
		local id = Clips.ids[name]
		if id then
			return id
		end
	end
	return nil
end

-- A track for `use` on `animator` at Action4 (loaded through `cache`, one per use), or nil.
function Clips.track(animator: Animator, use: string, cache: { [string]: AnimationTrack }): AnimationTrack?
	local cached = cache[use]
	if cached then
		return cached
	end
	local id = Clips.id(use)
	if not id then
		return nil
	end
	local ok, track = pcall(function()
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		return animator:LoadAnimation(animation)
	end)
	if not ok or not track then
		return nil
	end
	track.Priority = Enum.AnimationPriority.Action4
	cache[use] = track
	return track
end

return Clips

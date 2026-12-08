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
	CivStomp = "rbxassetid://104787083803484", -- the stomp finisher, the player's side: the heel lands at 0.43 s
	-- crew abilities (2026-12-06, Blender/_skill/CrimeLife/Civilians/crew_clips.py; the right hand keeps the Tool)
	CrewShove = "rbxassetid://78638477937117", -- Brick: a two-handed shove, the push lands at 0.37 s (upper body)
	CrewUppercut = "rbxassetid://84649742417799", -- Knuckles: a left uppercut, the blow at 0.37 s (upper body)
	CrewWhistle = "rbxassetid://104425646871965", -- Echo: points off to the side, then waves overhead (upper body)
	CrewThrow = "rbxassetid://79885944182341", -- Blaze: a left overarm throw, released at 0.4 s (upper body)
	CrewDash = "rbxassetid://95193932749725", -- Viper: a low gather, a long left palm strike at 0.27 s (upper body)
	CrewSlam = "rbxassetid://105913049146035", -- Titan: fists overhead, a squat slam, impact at 0.43 s (full body)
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
	Stomp = { "CivStomp" }, -- the stomp on someone on the ground (Enemy.Scripts.Finishers)
	CrewShove = { "CrewShove" }, -- (crew, Crew.CrewAbilities)
	CrewUppercut = { "CrewUppercut" }, -- (crew, Crew.CrewAbilities)
	CrewWhistle = { "CrewWhistle" }, -- (crew, Crew.CrewAbilities)
	CrewThrow = { "CrewThrow" }, -- (crew, Crew.CrewAbilities)
	CrewDash = { "CrewDash" }, -- (crew, Crew.CrewAbilities)
	CrewSlam = { "CrewSlam" }, -- (crew, Crew.CrewAbilities)
	CrewBrace = { "CrewBrace" }, -- (crew, Crew.CrewAbilities)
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

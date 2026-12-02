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
	DeviceBrowse = "rbxassetid://115684067438169", -- a device held in front, scrolled
	-- The Crime* set (Blender, uploaded 2026-11-20):
	CrimeRegister = "rbxassetid://86275032162106", -- grabbing cash from a drawer, hands in turn
	CrimeType = "rbxassetid://94136719654492", -- typing at a desk
	CrimePickUp = "rbxassetid://96438680246946", -- a squat and lift
	CrimeChoke = "rbxassetid://123284190249472", -- the takedown chokehold (1.6 s)
	CrimeStagger = "rbxassetid://119918548663254", -- an enemy's headshot stagger (0.5 s)
	-- The finishers (Blender, uploaded 2026-12-02): the wounded enemy's loop and three paired moves (the player's swing,
	-- the enemy's fall; markers Impact / Impact1 / Impact2 and Kill, frames in Enemy.Scripts.Finishers.MOVES)
	CrimeDazed = "rbxassetid://129139917730735", -- dazed: hips swaying, head lolling, a hand rubbing the head (loop)
	CrimeFinish1 = "rbxassetid://122149489055396", -- the skull crack, over the left shoulder onto the top of the head
	CrimeFinished1 = "rbxassetid://134744080532383",
	CrimeFinish2 = "rbxassetid://111825125202596", -- a blow from the right, then a charged one on the other side
	CrimeFinished2 = "rbxassetid://93965207021840",
	CrimeFinish3 = "rbxassetid://101185573265287", -- the home run, feet planted
	CrimeFinished3 = "rbxassetid://126376196149465",
} :: { [string]: string }

Clips.uses = {
	Register = { "CrimeRegister", "DeviceBrowse" }, -- registers, ATMs, stealing supplies (held)
	Type = { "CrimeType", "DeviceBrowse" }, -- the computer hack, the safe keypad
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

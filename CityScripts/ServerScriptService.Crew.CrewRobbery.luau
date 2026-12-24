--!strict
-- The crew rob with you (2026-12-09 evening, developer: "When you rob places, I wnat the crew to spread out and help you
-- rob, tehy can also carry duffel bag sizes for you too actually. (for crew that can rob)"; pickers "Rob + own duffel"
-- and "By rarity").
-- While its owner takes part in an Active robbery (a RobbableObject's bank: SharedSystems.RobbableObject.live):
--   robbers   a following member that can rob (Crew.Config.canRob: all but Marv and Trevor) takes the nearest open
--             object within ROB_RANGE of its owner that no other member has claimed and that fits its bag, runs to
--             it, robs it for the prompt's hold time (Penny: Config trait robSpeed) with the player's own clip
--             (Combat.Clips Register / ATM) and puts the cash in its own bag (Heist.Services.CrewBags: the base bag
--             x Config.bagShare by rarity x the CREW DUFFELS X2 pass: capFor). It wears a duffel while the bag has cash (the players'
--             Heist.Services.DuffelBagAttachment). Nothing left that fits: it follows and fights as usual.
--   guards    a member that cannot rob holds an entrance (the location's *AccessBarrier parts within GUARD_LOOK of the
--             run's objects, one each in turn, GUARD_OUT studs outside), through CrewService's post (keepPost).
--   banking   the location's getaway banks the crew's bags with the owner's own (CrewBags in LocationServer,
--             HeistServer); a member that dies or is sent away drops its bag where it stood (Heist.Services.DuffelDrop:
--             anyone picks it up into their own bag), and the owner hears of it.
-- `step` drives the member while it robs (true: busy, CrewService's tick does nothing else); EnemyAI waits on
-- ai.moveLockUntil meanwhile, so a robber does not fight while it robs.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Clips = require(ReplicatedStorage.Combat.Clips)
local CrewConfig = require(ReplicatedStorage.Crew.Config)
local RobbableObject = require(ReplicatedStorage.SharedSystems.RobbableObject) :: any
local CrewBags = require(ServerScriptService.Heist.Services.CrewBags)
local DuffelDrop = require(ServerScriptService.Heist.Services.DuffelDrop) :: any
local DuffelBagAttachment = require(ServerScriptService.Heist.Services.DuffelBagAttachment) :: any
local CrewTactics = require(ServerScriptService.Crew.CrewTactics)

local CrewRobbery = {}
CrewRobbery.ROB_RANGE = 90 -- studs from its owner: the objects a member goes for
CrewRobbery.LEASH = 130 -- studs from its owner: further, it stops robbing and comes back
CrewRobbery.REACH = 4.5 -- studs (flat) from an object's prompt part: it robs from here
CrewRobbery.HOLD = 2.5 -- s, when an object's prompt has no hold
CrewRobbery.GUARD_LOOK = 160
CrewRobbery.GUARD_OUT = 7
CrewRobbery.TICK = 0.25 -- (CrewService.TICK)
CrewRobbery.ROB_ORDERS = { Follow = true, StayOut = true } -- (Guard and Hold members keep their posts)

local DUFFEL = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("DuffelBag")
local wearing = DuffelBagAttachment.new({ template = DUFFEL })
local holders: { [any]: { Character: Model? } } = setmetatable({}, { __mode = "k" }) :: any
local claimed: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local drops: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
type Run = { bank: any, open: { any }, at: number, centre: Vector3?, entrances: { Vector3 }? }
local runs: { [Player]: Run } = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- `owner`'s Active robbery: its bank and the objects open to them now (cached for a tick), or nil.
local function runOf(owner: Player, now: number): Run?
	local cached = runs[owner]
	if cached and now - cached.at < CrewRobbery.TICK * 0.8 then
		return if cached.bank then cached else nil
	end
	local bank, open = nil, {}
	for object in RobbableObject.live do
		local ok, inRun = pcall(function()
			return object.bank:GetState() == "Active" and object.bank:IsParticipant(owner)
		end)
		if ok and inRun then
			bank = bank or object.bank
			if object.bank == bank and object:IsOpenFor(owner) then
				table.insert(open, object)
			end
		end
	end
	local run: Run = { bank = bank, open = open, at = now }
	if cached and cached.bank == bank then
		run.entrances, run.centre = cached.entrances, cached.centre
	end
	runs[owner] = run
	return if bank then run else nil
end

-- The entrances of `run`'s location, outside, nearest first to the objects' middle.
local function entrances(run: Run): { Vector3 }
	if run.entrances then
		return run.entrances
	end
	local sum, n = Vector3.zero, 0
	for object in RobbableObject.live do
		if object.bank == run.bank then
			sum += object.part.Position
			n += 1
		end
	end
	local centre = if n > 0 then sum / n else Vector3.zero
	run.centre = centre
	local found = {}
	for _, tag in CollectionService:GetAllTags() do
		if string.sub(tag, -13) == "AccessBarrier" then
			for _, part in CollectionService:GetTagged(tag) do
				if part:IsA("BasePart") and (part.Position - centre).Magnitude <= CrewRobbery.GUARD_LOOK then
					local out = flat(part.Position - centre)
					out = if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis
					table.insert(found, { at = part.Position + out * CrewRobbery.GUARD_OUT, d = (part.Position - centre).Magnitude })
				end
			end
		end
	end
	table.sort(found, function(a, b)
		return a.d < b.d
	end)
	local spots = {}
	for _, f in found do
		table.insert(spots, f.at)
	end
	run.entrances = spots
	return spots
end

local function ownerRoot(owner: Player): BasePart?
	local character = owner.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then root else nil
end

-- Its duffel on its back while its bag has cash.
local function wear(member: any, ai: any, has: boolean)
	local holder = holders[member]
	if not holder or holder.Character ~= ai.character then
		holder = { Character = ai.character }
		holders[member] = holder
	end
	wearing:Sync(holder, has)
end

local function stop(member: any, ai: any?)
	local job = member.rob
	if not job then
		return
	end
	member.rob = nil
	if claimed[job.object] == member then
		claimed[job.object] = nil
	end
	if job.track then
		job.track:Stop(0.2)
	end
	if ai and not ai.destroyed then
		ai.moveLockUntil = 0
		ai:_releaseFacing()
	end
end
CrewRobbery.stop = stop -- (CrewService.besideOwner: a member put beside its owner drops its rob and its clip first)

-- What a member is robbing for (its own bag's room): the location's base bag x its rarity's share x the owner's CREW
-- DUFFELS X2 pass (2026-12-17 night, picker "By rarity, x2 pass"; the owner's own bag passes no longer count).
function CrewRobbery.capFor(member: any, bank: any): number
	return bank:GetBaseDuffelCap() * CrewConfig.bagShare(member.key) * CrewConfig.bagMult(member.owner)
end

-- An entrance to hold while its owner robs, for a member that cannot rob (CrewService's postOf), else nil.
CrewRobbery.GUARD_LEASH = 60
CrewRobbery.OWNER_SPARE = 10 -- studs: an object this near its owner is the owner's to rob
function CrewRobbery.post(member: any): Vector3?
	if CrewConfig.canRob(member.key) or not CrewRobbery.ROB_ORDERS[member.order] then
		return nil
	end
	local run = runOf(member.owner, os.clock())
	if not run then
		return nil
	end
	local spots = entrances(run)
	if #spots == 0 then
		return nil
	end
	local spot = spots[(member.index - 1) % #spots + 1]
	-- only while its owner is near it, on its floor (2026-12-10, developer: "I was robbing the bank and one of them
	-- totally disappeared despite me telling them to follow me": it held the bank's door while its owner took the vault
	-- teleporter); otherwise it follows
	local root = ownerRoot(member.owner)
	if not root or (root.Position - spot).Magnitude > CrewRobbery.GUARD_LEASH or math.abs(root.Position.Y - spot.Y) > 15 then
		return nil
	end
	return spot
end

-- Bag stakes (2026-12-17 night; picker "Bag stakes"): a dropped duffel within GRAB_RANGE of its owner (a player's or a
-- crew member's, Heist.Services.DuffelDrop.live), with room in this member's bag for it (only one robbery's cash in a
-- bag): the nearest robber runs over and takes what fits (DuffelDrop:TakeSome), so after a fight the winners collect
-- the losers' bags. True while busy with it.
CrewRobbery.GRAB_RANGE = 45

-- Never stuck walking (2026-12-17 night, Gas2Go playtest: a member walked into a wall toward a register for 60 s): a
-- walk to an object or a bag that gains less than 1.5 studs in WALK_STUCK s is given up, and that member skips it for
-- SKIP_FOR s (another member, or its owner, may still reach it).
CrewRobbery.WALK_STUCK = 4
CrewRobbery.SKIP_FOR = 20
local function skipped(member: any, thing: any, now: number): boolean
	return member.skip ~= nil and (member.skip[thing] or 0) > now
end
-- True while the walk still gets closer (`d`: studs to go).
local function progressing(member: any, job: any, d: number, now: number): boolean
	if not job.bestD or d < job.bestD - 1.5 then
		job.bestD, job.sinceAt = d, now
		return true
	end
	if now - job.sinceAt < CrewRobbery.WALK_STUCK then
		return true
	end
	member.skip = member.skip or setmetatable({}, { __mode = "k" })
	member.skip[job.object] = now + CrewRobbery.SKIP_FOR
	return false
end
CrewRobbery.progressing = progressing -- (CrewRobbery_Test)
local function grabStep(member: any, ai: any, owner: Player, root: BasePart, now: number): boolean
	local job = member.rob
	if job and job.phase ~= "grab" then
		return false
	end
	if not job then
		local mine = CrewBags.bag(owner, member.index)
		local best, bestDistance = nil, math.huge
		for bag, dropper in DuffelDrop.live do
			local holder = claimed[bag]
			local bank = dropper.instance
			if bag.Parent and not skipped(member, bag, now) and (holder == nil or holder == member or not holder.rob or holder.rob.object ~= bag)
				and (bag:GetPivot().Position - root.Position).Magnitude <= CrewRobbery.GRAB_RANGE
				and (mine == 0 or CrewBags.bag(owner, member.index, bank) > 0)
				and CrewRobbery.capFor(member, bank) - CrewBags.bag(owner, member.index, bank) >= 1
			then
				local d = (bag:GetPivot().Position - ai.rootPart.Position).Magnitude
				if d < bestDistance then
					best, bestDistance = bag, d
				end
			end
		end
		if not best then
			return false
		end
		claimed[best] = member
		job = { object = best, phase = "grab", dropper = DuffelDrop.live[best] }
		member.rob = job
	end
	local bag = job.object
	if not bag.Parent or DuffelDrop.live[bag] ~= job.dropper then
		stop(member, ai)
		return false
	end
	local at = bag:GetPivot().Position
	local togo = flat(at - ai.rootPart.Position).Magnitude
	if togo > CrewRobbery.REACH then
		if not progressing(member, job, togo, now) then
			stop(member, ai)
			return false
		end
		ai.moveLockUntil = now + CrewRobbery.TICK + 0.1
		ai:_releaseFacing()
		ai:_followPath(at, ai.config.chaseSpeed, now)
		ai:_updateLocomotionAnimation()
		return true
	end
	local bank = job.dropper.instance
	local taken = job.dropper:TakeSome(bag, owner, CrewRobbery.capFor(member, bank) - CrewBags.bag(owner, member.index, bank))
	stop(member, ai)
	if taken > 0 then
		CrewBags.add(owner, bank, member.index, taken)
		wear(member, ai, true)
		local Callouts = require(ServerScriptService.Enemy.Scripts.Callouts) :: any
		Callouts.say(ai.character, "Grab", 0.8)
	end
	return true
end

-- CrewService's tick, before anything else: rob for its owner (see the top). True while busy with it.
function CrewRobbery.step(member: any, ai: any, now: number): boolean
	local owner: Player = member.owner
	local run = runOf(owner, now)
	CrewBags.publish(owner)
	wear(member, ai, CrewBags.bag(owner, member.index) > 0)
	local root = ownerRoot(owner)
	-- (REGROUP and HOLD go before the registers: they said "regrouping" and robbed on, 2026-12-24)
	if not root or not CrewConfig.canRob(member.key) or not CrewRobbery.ROB_ORDERS[member.order]
		or CrewTactics.regrouping(owner) or CrewTactics.ordersOf(owner).hold
		or (ai.rootPart.Position - root.Position).Magnitude > CrewRobbery.LEASH
	then
		stop(member, ai)
		return false
	end
	-- Under fire, the fight comes first (2026-12-16, playtest: a member kept robbing registers for 10 s while a News
	-- Station guard shot its owner dead): while anyone near its owner hurt them or the crew, or was named by an ATTACK
	-- order (Crew.CrewTactics' threats), a robber drops its job and fights; it goes back to robbing once they're gone.
	if not ai.peaceful and CrewTactics.threats(owner, root.Position)[1] then
		stop(member, ai)
		return false
	end
	if grabStep(member, ai, owner, root, now) then
		return true
	end
	if not run then
		stop(member, ai)
		return false
	end
	local job = member.rob
	if job and job.phase == "rob" then
		if now < job.untilAt then
			ai.moveLockUntil = math.max(ai.moveLockUntil or 0, job.untilAt + 0.05)
			return true
		end
		local object = job.object
		stop(member, ai)
		local amount = object:CrewRob(owner)
		if amount then
			CrewBags.add(owner, run.bank, member.index, amount)
			wear(member, ai, true)
			local Callouts = require(ServerScriptService.Enemy.Scripts.Callouts) :: any
			Callouts.say(ai.character, "Rob", 0.5)
		end
		return true
	end
	local cap = CrewRobbery.capFor(member, run.bank)
	local have = CrewBags.bag(owner, member.index, run.bank)
	-- Its bag takes objects while it is below its cap, and the last take may top it over (2026-12-17 night playtest: a
	-- Common's 1,000 bag at SlowFoods fitted no 2,000 register, so the crew never robbed there; a dropped bag picked up by
	-- a player lands over a full bag the same way). Rarity still decides how many takes a member gets.
	if job and (not job.object:IsOpenFor(owner) or have >= cap) then
		stop(member, ai)
		job = nil
	end
	if not job then
		local best, bestDistance = nil, math.huge
		for _, object in run.open do
			local holder = claimed[object]
			if (holder == nil or holder == member or not holder.rob or holder.rob.object ~= object)
				and have < cap and not skipped(member, object, now)
				and (object.part.Position - root.Position).Magnitude <= CrewRobbery.ROB_RANGE
				-- never the one its owner stands at (2026-12-10, developer: "When I rob a register, I am stuck in a loop":
				-- a member robbed the register the owner was holding, its prompt went mid-hold and the owner's rob clip
				-- and movement lock never ended)
				and (object.part.Position - root.Position).Magnitude > CrewRobbery.OWNER_SPARE
			then
				local d = (object.part.Position - ai.rootPart.Position).Magnitude
				if d < bestDistance then
					best, bestDistance = object, d
				end
			end
		end
		if not best then
			return false -- nothing for it: it follows and fights
		end
		claimed[best] = member
		job = { object = best, phase = "walk" }
		member.rob = job
	end
	local target: Vector3 = job.object.part.Position
	local togo = flat(target - ai.rootPart.Position).Magnitude
	if togo > CrewRobbery.REACH then
		if job.phase == "walk" and not progressing(member, job, togo, now) then
			stop(member, ai)
			return false
		end
		ai.moveLockUntil = now + CrewRobbery.TICK + 0.1 -- (EnemyAI.think waits: this walk is the member's)
		ai:_releaseFacing()
		ai:_followPath(target, ai.config.chaseSpeed, now)
		ai:_updateLocomotionAnimation()
		return true
	end
	-- there: rob it for the prompt's hold time, with the player's own clip
	ai:_stopMoving()
	ai:_faceTowards(target)
	local prompt = job.object._prompt
	local hold = if prompt and prompt.HoldDuration > 0 then prompt.HoldDuration else CrewRobbery.HOLD
	hold /= (CrewConfig.trait(member.key).robSpeed or 1)
	job.phase = "rob"
	job.untilAt = now + hold
	ai.moveLockUntil = job.untilAt + 0.05
	local animator = ai.humanoid:FindFirstChildOfClass("Animator")
	if animator then
		member.robTracks = member.robTracks or {}
		if member.robTracksFor ~= ai.humanoid then
			member.robTracks, member.robTracksFor = {}, ai.humanoid
		end
		local atm = prompt and string.find(string.lower(prompt.ActionText), "atm", 1, true) ~= nil
		local track = Clips.track(animator, if atm then "ATM" else "Register", member.robTracks)
		if track then
			track.Priority = Enum.AnimationPriority.Action3
			track.Looped = true
			track:Play(0.15)
			job.track = track
		end
	end
	return true
end

-- A member that died or was sent away: its bag falls where it stood (anyone picks it up into their own bag).
function CrewRobbery.drop(member: any, at: Vector3?)
	stop(member, member.ai)
	local amount, bank = CrewBags.take(member.owner, member.index)
	if amount <= 0 or not bank or not at then
		return
	end
	local dropper = drops[bank]
	if not dropper then
		dropper = DuffelDrop.new({ instance = bank, template = DUFFEL, toast = function() end })
		drops[bank] = dropper
	end
	if dropper:Drop(member.owner, amount, at) then
		local RosterService = require(ServerScriptService.Crew.RosterService) :: any
		RosterService.news(member.owner, `{member.name} dropped a bag of {math.floor(amount)}. Pick it up within 2 minutes.`)
	end
end

function CrewRobbery.forget(owner: Player)
	runs[owner] = nil
	CrewBags.forget(owner)
end

return CrewRobbery

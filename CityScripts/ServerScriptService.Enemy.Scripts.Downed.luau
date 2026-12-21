--!strict
-- Downed (2026-12-05 night, developer: "Add crawl animation for enemies/police/civilians when they are crawling";
-- picker "Crawl away, then get up"): a body shot down to low health drops and crawls slowly away from whoever did it.
--   willDown(model)            would this hit's result put it down now? Civilians at CIVILIAN_AT of their health or
--                              less, police and gangs (ENEMY_TAG, not Wounded) at DOWN_AT; once a life (WasDowned),
--                              never a player, never one in a seat (a police car's gunner, a driver: no crawl in a car).
--                              HitReaction asks it so the downing hit throws no one down first.
--   start(model, from, onUp?)  the Combat.Clips Crawl loop over everything (Action4), the humanoid walking at
--                              CRAWL_SPEED away from `from`; health down to LAST_HEALTH, so any hit finishes it (through
--                              the shot's own damage: kill credit, XP and cash as any kill); police and gangs hold fire
--                              (StunnedUntil, which EnemyAI obeys; it leaves the walk speed of a Downed body alone).
--                              A body still down as a ragdoll (a car, a blast) crawls the moment it lands: attribute
--                              CrawlNext makes RagdollController recover it straight into the crawl's first pose
--                              (2026-12-05 late, developer: "they become low health and ragdoll, get back up, then get
--                              back down to crawl ... if they need to crawl already, they immediately enter crawl mode").
--                              Left alone CRAWL_TIME s it gets up (GetUpFront: getting up only to walk) and `onUp` runs.
--                              Attribute Downed on the model meanwhile (bars, EnemyAI); attribute Crawling only while
--                              the crawl plays (not landing, not getting up): the stomp takes those only (isCrawling).
--   hold(model)                the stomp: the crawl freezes in its pose, the body stays put (anchored) until it dies
--   stop(model)                ends it at once (killed, removed)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Clips = require(ReplicatedStorage.Combat.Clips)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController) :: any
local ENEMY_TAG = require(ReplicatedStorage.Enemy.Constants).ENEMY_TAG

local Downed = {}
Downed.DOWN_AT = 0.3
Downed.CIVILIAN_AT = 0.35
Downed.CRAWL_TIME = 8
Downed.CRAWL_SPEED = 2.6
Downed.LAST_HEALTH = 5
Downed.MAIMED_CRAWL = 0.55 -- the drag and the worm go this much of CRAWL_SPEED
Downed.ATTRIBUTE = "Downed"
local STEP = 0.25
local LAND_WAIT = 6 -- s at most a thrown body takes to land before it crawls

type State = { crawl: AnimationTrack?, walkSpeed: number, held: boolean?, speed: number? }
local states: { [Model]: State } = {}

function Downed.isDown(model: Instance): boolean
	return model:GetAttribute(Downed.ATTRIBUTE) == true
end

function Downed.isCrawling(model: Instance): boolean
	return model:GetAttribute("Crawling") == true
end

function Downed.willDown(model: Instance): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart or model:GetAttribute("WasDowned") or Downed.isDown(model)
		or model:GetAttribute("TakenDown") or Players:GetPlayerFromCharacter(model) then
		return false
	end
	if CollectionService:HasTag(model, "Civilian") then
		return humanoid.Health <= humanoid.MaxHealth * Downed.CIVILIAN_AT
	end
	if CollectionService:HasTag(model, ENEMY_TAG) then
		-- (never a player's crew member: its revive and defeat are Crew.CrewService's, 2026-12-09 afternoon)
		return not model:GetAttribute("Wounded") and model:GetAttribute("Faction") ~= "Crew"
			and humanoid.Health <= humanoid.MaxHealth * Downed.DOWN_AT
	end
	return false
end

local function finish(model: Model, state: State)
	if states[model] ~= state then
		return
	end
	states[model] = nil
	if state.crawl then
		state.crawl:Stop(0.2)
	end
	model:SetAttribute(Downed.ATTRIBUTE, nil)
	model:SetAttribute("Crawling", nil)
	model:SetAttribute("CrawlNext", nil)
end

function Downed.stop(model: Model)
	local state = states[model]
	if state then
		finish(model, state)
	end
end

function Downed.hold(model: Model)
	local state = states[model]
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not (state and humanoid and root) then
		return
	end
	state.held = true
	if state.crawl then
		state.crawl:AdjustSpeed(0)
	end
	humanoid.WalkSpeed = 0
	humanoid:MoveTo(root.Position)
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
end

-- A body already crawling that lost its second leg or both arms (Enemy.Scripts.Injuries sets CrawlClip): its crawl
-- turns into that clip, slower.
function Downed.restyle(model: Model)
	local state = states[model]
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local use = model:GetAttribute("CrawlClip")
	if not (state and state.crawl and animator and type(use) == "string") then
		return
	end
	local track = Clips.track(animator, use, RagdollController.clipCache(humanoid :: Humanoid))
	if not track or track == state.crawl then
		return
	end
	state.crawl:Stop(0.25)
	track.Priority = Enum.AnimationPriority.Action4
	track.Looped = true
	track:Play(0.25)
	state.crawl = track
	state.speed = Downed.CRAWL_SPEED * Downed.MAIMED_CRAWL
end

function Downed.start(model: Model, from: Vector3?, onUp: (() -> ())?): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not (humanoid and root and animator) or humanoid.Health <= 0 or states[model] or model:GetAttribute("TakenDown")
		or not Clips.id("Crawl") then
		return false
	end
	local state: State = { crawl = nil, walkSpeed = humanoid.WalkSpeed }
	states[model] = state
	model:SetAttribute(Downed.ATTRIBUTE, true)
	model:SetAttribute("WasDowned", true)
	pcall(function() -- (2026-12-21 evening; developer: "Add VFX during the transition to crawl") the body hits the floor
		require(ReplicatedStorage.Combat.AnimeFX).at(root.Position - Vector3.new(0, 2, 0), "CrawlDown", nil, 4)
	end)
	humanoid.Health = math.min(humanoid.Health, Downed.LAST_HEALTH)
	root:SetAttribute("StunnedUntil", math.max(root:GetAttribute("StunnedUntil") or 0, os.clock() + Downed.CRAWL_TIME + LAND_WAIT))
	humanoid.Died:Once(function()
		local s = states[model]
		if s then
			-- (a ground finisher lets it go itself at the end of its move: Enemy.Scripts.Finishers, 2026-12-09)
			if s.held and root.Parent and model:GetAttribute("TakenDown") ~= true then
				root.Anchored = false
			end
			finish(model, s)
		end
	end)
	task.spawn(function()
		-- (a frame first: the hit that downed it fires Damaged before it throws the body, ShotResolver.hurt)
		task.wait()
		-- still a ragdoll (thrown by a car, a blast, a fall): it crawls the moment it lands, no get-up first
		if model:GetAttribute("IsRagdolled") then
			model:SetAttribute("CrawlNext", true)
			local t0 = os.clock()
			while (model:GetAttribute("IsRagdolled") or model:GetAttribute("GettingUp")) and states[model] == state
				and humanoid.Health > 0 and os.clock() - t0 < LAND_WAIT do
				task.wait(0.1)
			end
			model:SetAttribute("CrawlNext", nil)
		end
		if states[model] ~= state or humanoid.Health <= 0 then
			return
		end
		-- (RagdollController's own track when it recovered it into the crawl: one track, already playing)
		-- No legs or no arms (Enemy.Scripts.Injuries' CrawlClip, 2026-12-17): DragCrawl or ArmlessWorm instead, slower; the
		-- recovery's own crawl hands over to it
		local cache = RagdollController.clipCache(humanoid)
		local use = model:GetAttribute("CrawlClip")
		local crawl = if type(use) == "string" then Clips.track(animator :: Animator, use, cache) else nil
		local speed = if crawl then Downed.CRAWL_SPEED * Downed.MAIMED_CRAWL else Downed.CRAWL_SPEED
		if crawl and cache.Crawl and cache.Crawl.IsPlaying then
			cache.Crawl:Stop(0.25)
		end
		crawl = crawl or Clips.track(animator :: Animator, "Crawl", cache)
		if not crawl then
			finish(model, state)
			return
		end
		state.crawl = crawl
		state.speed = speed
		crawl.Priority = Enum.AnimationPriority.Action4
		crawl.Looped = true
		if not crawl.IsPlaying then
			crawl:Play(0.2)
		end
		model:SetAttribute("Crawling", true)
		local away = if from then Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z) else -root.CFrame.LookVector
		away = if away.Magnitude > 0.1 then away.Unit else -root.CFrame.LookVector
		local t0 = os.clock()
		-- Maimed (a limb lost or a leg ruined, Enemy.Scripts.Injuries, 2026-12-17): never gets up; after CRAWL_TIME it
		-- lies where it got to, still struggling, until it bleeds out or is finished
		while states[model] == state and not state.held and humanoid.Parent and humanoid.Health > 0
			and (os.clock() - t0 < Downed.CRAWL_TIME or model:GetAttribute("Maimed")) do
			local resting = os.clock() - t0 >= Downed.CRAWL_TIME
			humanoid.WalkSpeed = if resting then 0 else state.speed or speed
			humanoid:MoveTo(if resting then root.Position else root.Position + away * 6)
			local moving = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude > 0.8
			;(state.crawl or crawl):AdjustSpeed(if moving then 1 else 0.35) -- (restyle may swap it)
			task.wait(STEP)
		end
		if states[model] ~= state or state.held then
			return -- killed, or held for a stomp
		end
		if not (humanoid.Parent and humanoid.Health > 0) then
			finish(model, state)
			return
		end
		-- up again (getting up is for walking on): the face-down get-up, standing still for it
		model:SetAttribute("Crawling", nil)
		humanoid:MoveTo(root.Position)
		humanoid.WalkSpeed = 0
		local getUp = Clips.track(animator :: Animator, "GetUpFront", RagdollController.clipCache(humanoid))
		if getUp then
			getUp.Priority = Enum.AnimationPriority.Action4
			getUp.Looped = false
			getUp:Play(0.2)
		end
		crawl:Stop(0.2)
		task.wait(if getUp and getUp.Length > 0 then getUp.Length else 1.4)
		if states[model] ~= state or state.held then
			return
		end
		finish(model, state)
		if humanoid.Parent and humanoid.Health > 0 then
			humanoid.WalkSpeed = state.walkSpeed
			root:SetAttribute("StunnedUntil", os.clock())
			if onUp then
				onUp()
			end
		end
	end)
	return true
end

-- Police and gangs (ENEMY_TAG): a player's hit that leaves one low goes down, once a life (willDown).
local started = false
function Downed.listen()
	if started then
		return
	end
	started = true
	ServerScriptService.Blaster.Events.Damaged.Event:Connect(function(attacker: unknown, humanoid: unknown)
		if typeof(attacker) ~= "Instance" or not attacker:IsA("Player") or typeof(humanoid) ~= "Instance"
			or not humanoid:IsA("Humanoid") then
			return
		end
		local model = humanoid.Parent
		if not (model and model:IsA("Model")) or not CollectionService:HasTag(model, ENEMY_TAG) or not Downed.willDown(model) then
			return
		end
		local theirs = attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		Downed.start(model, if theirs then theirs.Position else nil)
	end)
	-- An NPC's hit downs a gang member or an officer too (2026-12-09 afternoon, picker "Hit reactions between NPCs"; the
	-- crew finish them, Crew.CrewService): Blaster's Tagged carries every shooter (Damaged only players'). (willDown leaves
	-- the crew out.)
	ServerScriptService.Blaster.Events.Tagged.Event:Connect(function(attacker: unknown, humanoid: unknown)
		if typeof(attacker) ~= "Instance" or not attacker:IsA("Model") or typeof(humanoid) ~= "Instance"
			or not humanoid:IsA("Humanoid") then
			return
		end
		local model = humanoid.Parent
		if not (model and model:IsA("Model")) or not CollectionService:HasTag(model, ENEMY_TAG) or not Downed.willDown(model) then
			return
		end
		local theirs = attacker:FindFirstChild("HumanoidRootPart") :: BasePart?
		Downed.start(model, if theirs then theirs.Position else nil)
	end)
end

return Downed

--!strict
-- The police's shared brain (2026-12-02, developer: "the police AI is a bit stupid, they don't feel natural at all. It
-- doesn't feel chaotic when I rob ... have their own critical thinking skills, make random animations like calling for
-- backup where they would use their earpiece ... Often I would see them randomly facing walls, walk randomly, not target
-- me despite me shooting at them"; pickers: aimed-at police warn then turn hostile, backup brings real officers,
-- shouted lines, hit sparks and dust, more SFX). Built from the patterns studied that night: a light "mastermind" that
-- hands roles to the officers fighting the same suspect (Dishonored 2's guard mastermind, Left 4 Dead's director),
-- cover-to-cover flanking with suppressing fire (F.E.A.R., Killzone), a radio call for backup, callouts that say what
-- they do ("if the AI didn't say it, it didn't happen", Orkin), and memory of who attacked them.
--   PoliceBrain.isLaw(model)                 police (EnemyAI faction Police) or a heist guard (WitnessRole Guard)
--   PoliceBrain.say(ai, key)                 a shouted line over an officer's head (rate limited), with its sound
--   PoliceBrain.provoke(player, at, radius)  every officer near `at` turns on `player` for PROVOKE_SECONDS, even
--                                            without stars; the player's wanted level becomes at least 1 star
--   PoliceBrain.onOfficerShot(ai, player)    EnemyAI's onDamagedBy for police: callout, provoke the squad nearby
--   PoliceBrain.roleOf(ai)                   "Suppress" | "FlankLeft" | "FlankRight" | "Radio" | nil (EnemyAI reads it)
-- Aimed at (Remotes.AimedAt from PoliceClient): an officer or guard a player keeps a gun on warns ("Drop the weapon!")
-- and turns hostile after WARN_SECONDS (or a shot); lowering it in time calms them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage:WaitForChild("Wanted"):WaitForChild("Constants"))
local HeldProps = require(ReplicatedStorage:WaitForChild("HeldProps"))

local PoliceBrain = {}
PoliceBrain.PROVOKE_SECONDS = 45
PoliceBrain.ALERT_RADIUS = 90
PoliceBrain.RADIO_ANIMATION = "rbxassetid://139203812102567" -- generated 2026-12-02 (Studio animation generator)
PoliceBrain.RADIO_SECONDS = 2.6
local WARN_SECONDS = 2
local AIM_RANGE = 160
local BACKUP_EVERY = 25 -- s between radio calls for the same suspect
local BACKUP_COUNT = 2
local SAY_EVERY = 3.2 -- s between lines of one officer

local remotes = ReplicatedStorage:FindFirstChild("PoliceRemotes") or Instance.new("Folder")
remotes.Name = "PoliceRemotes"
remotes.Parent = ReplicatedStorage
local function remote(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r :: RemoteEvent
end
local Callout, AimedAt = remote("Callout"), remote("AimedAt")

local LINES: { [string]: { string } } = {
	spot = { "Freeze! Police!", "Police! Don't move!", "Hands where I can see them!" },
	shotsFired = { "Shots fired!", "Taking fire!", "Shots fired, engaging!" },
	flankLeft = { "Flanking left!", "Moving left, cover me!" },
	flankRight = { "Flanking right!", "Going around the right!" },
	suppress = { "Suppressing!", "Keep their head down!", "I've got eyes on them!" },
	reload = { "Reloading!", "Cover me, reloading!" },
	lost = { "Lost visual!", "Where'd they go?", "Searching the area!" },
	radio = { "Dispatch, requesting backup!", "Officers need assistance!", "Send backup, now!" },
	backup = { "Backup's here!", "We're here, where are they?" },
	officerDown = { "Officer down!", "We lost one, stay sharp!" },
	suspectDown = { "Suspect down.", "Target's down." },
	warn = { "Drop the weapon!", "Put the gun down, now!", "Lower your weapon!" },
	calm = { "Easy. Keep it down.", "Smart choice." },
	hurt = { "Agh!", "I'm hit!", "Ugh!" },
	search = { "Checking over here.", "They went this way.", "Spread out, find them!" },
	-- arrests (2026-12-03, Wanted.Arrests)
	cuffsOut = { "Stop right there!", "You're coming with me!", "Hold it, you're under arrest!" },
	arrest = { "You're under arrest!", "Hands behind your back!", "Don't resist!" },
	-- mocking a cuffed suspect (2026-12-05 evening, developer: "give a ragebait speech by the polices mocking you"; picker
	-- "Cheeky, kid-safe roasts": no swearing, no threats; Wanted.Arrests takes turns among the officers near)
	roast = { "Nice getaway, champ.", "Should've stayed in school.", "Even my grandma runs faster.",
		"That's it? That was your big plan?", "Smile for the mugshot!", "Ten out of ten for effort. Zero for skill.",
		"You call that a crime spree?", "I've seen toddlers hide better.", "Tell it to the judge, buddy.",
		"Did you really think you'd get away?", "Another one for the wall of shame.", "Comfy? Get used to it.",
		"Wow. Caught by the slowest cop in town.", "Next time, try a disguise.", "Your crew left you, huh?",
		"Hope the loot was worth it." },
	escaped = { "Hey! Get back here!", "They slipped the cuffs!", "Ugh, my head!" },
}
PoliceBrain.LINES = LINES

-- lazily: EnemyAI requires this module
local function EnemyAI(): any
	return require(ServerScriptService.Enemy.Scripts.EnemyAI)
end
local function Wanted(): any
	return require(ServerScriptService.Wanted.WantedService)
end

function PoliceBrain.isPolice(ai: any): boolean
	return ai ~= nil and ai.config ~= nil and ai.config.faction == "Police"
end

function PoliceBrain.isLaw(model: Instance?): boolean
	if not (model and model:IsA("Model")) then
		return false
	end
	if model:GetAttribute("WitnessRole") == "Guard" then
		return true
	end
	for _, ai in EnemyAI().getLive() do
		if ai.character == model then
			return PoliceBrain.isPolice(ai)
		end
	end
	return false
end

local lastSaid: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
-- A shouted line over `model`'s head for everyone within 140 studs (PoliceClient draws it, plays its sound).
function PoliceBrain.sayModel(model: Model, key: string, force: boolean?)
	local lines = LINES[key]
	if not lines or not model.Parent then
		return
	end
	local now = os.clock()
	if not force and now - (lastSaid[model] or -math.huge) < SAY_EVERY then
		return
	end
	lastSaid[model] = now
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local text = lines[math.random(#lines)]
	for _, player in Players:GetPlayers() do
		local their = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if their and (their.Position - root.Position).Magnitude <= 140 then
			Callout:FireClient(player, model, text, key)
		end
	end
end
function PoliceBrain.say(ai: any, key: string, force: boolean?)
	if ai and ai.character then
		PoliceBrain.sayModel(ai.character, key, force)
	end
end

-- at least one star: the floor only (hits on police add no heat since 2026-11-21; this keeps that, but a player who
-- shoots or holds a gun on the police is wanted)
local function atLeastOneStar(player: Player)
	local ok, Wnt = pcall(Wanted)
	if ok and Wnt.getHeat(player) < 1 then
		Wnt.addHeat(player, 1 - Wnt.getHeat(player), "threatened police")
	end
end
PoliceBrain.atLeastOneStar = atLeastOneStar

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function PoliceBrain.provoke(player: Player, at: Vector3, radius: number?)
	local r = radius or PoliceBrain.ALERT_RADIUS
	local root = rootOf(player)
	for _, ai in EnemyAI().getLive() do
		if PoliceBrain.isPolice(ai) and ai.rootPart and (ai.rootPart.Position - at).Magnitude <= r then
			ai:provoke(player, PoliceBrain.PROVOKE_SECONDS)
			if root and not ai.target then
				ai:investigate(root.Position)
			end
		end
	end
	atLeastOneStar(player)
end

function PoliceBrain.onOfficerShot(ai: any, player: Player)
	PoliceBrain.say(ai, if ai.humanoid and ai.humanoid.Health < ai.humanoid.MaxHealth * 0.5 then "hurt" else "shotsFired")
	if ai.rootPart then
		PoliceBrain.provoke(player, ai.rootPart.Position)
	end
end

------------------------------------------------------------------------------------------------ squad roles
-- Every SQUAD_EVERY s the officers fighting the same suspect get roles, nearest first: one holds and suppresses, the
-- next go round the left and the right (cover to cover, firing when they see them), and one (the farthest, when the
-- suspect has no call this BACKUP_EVERY s and there is room under the police cap) stops to radio for backup.
local roles: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any
local lastCall: { [Player]: number } = {}
function PoliceBrain.roleOf(ai: any): string?
	return roles[ai]
end

local function dispatcher(): any
	return require(ServerScriptService.Wanted.PoliceDispatcher)
end

-- Back alleys and yards the street navmesh doesn't reach (measured 2026-12-02 downtown: 0 of 24 street spots in
-- 25..160 studs had a path to the suspect, the officer in the alley had one): a spot 15..40 studs round the caller,
-- on its floor (no roofs), out of the suspect's sight, not in a plot, that the caller can walk to.
local function nearCaller(caller: Vector3, suspect: Player, budget): Vector3?
	local Disp = dispatcher()
	local params = require(ServerScriptService.Wanted.Sight).params()
	local character = suspect.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	for _ = 1, 30 do
		if budget.paths <= 0 then
			return nil
		end
		local a = math.random() * 2 * math.pi
		local r = 15 + math.random() * 25
		local hit = workspace:Raycast(caller + Vector3.new(math.cos(a) * r, 6, math.sin(a) * r), Vector3.new(0, -14, 0), params)
		if hit and hit.Normal.Y > 0.8 then
			local spot = hit.Position + Vector3.new(0, 3, 0)
			local why = Disp._cheapReason(spot, nil)
			if (why == nil or why == "ground" or why == "robbery") and not workspace:Raycast(spot, Vector3.new(0, 5, 0), params)
				and not (head and Disp._inSight(head.Position, spot)) then
				budget.paths -= 1
				if Disp._reaches(caller, spot) then
					return spot
				end
			end
		end
	end
	return nil
end

-- 1 or 2 officers stand up out of sight near the caller and come for the suspect (PoliceDispatcher.spawnBackup: outside
-- the squad, but they walk off with it once the suspect is no longer wanted).
-- Like any officer they engage wanted players only and cuff a 1 to 2 star suspect who never attacked them (2026-12-03:
-- they came provoked and accepting the suspect at any stars, so they shot at a suspect with no stars, the developer's
-- "Police still target me even when I have no stars", and never cuffed one).
local function callBackup(ai: any, suspect: Player)
	local caller = ai.rootPart :: BasePart?
	local target = rootOf(suspect)
	if not caller or not target then
		return
	end
	local Disp = dispatcher()
	local room = Disp.room and Disp.room() or 0
	local count = math.min(BACKUP_COUNT, room)
	-- By car (2026-12-22 evening: every street officer drives up, PoliceDispatcher's header). Only for a suspect deep in a
	-- building no path leads into (past the Bank's pit) do they still come in near the caller, as the robbery's waves do.
	local called = Disp.callPosition(suspect)
	if count > 0 and called and (called - target.Position).Magnitude < 1
		and Disp.sendBackup(if (suspect:GetAttribute("WantedStars") or 0) >= Constants.ARMED_FROM_STARS and math.random() < 0.5
			then "Armed Police" else "Police", count, suspect) then
		return
	end
	for _ = 1, count do
		-- the dispatcher's own finder: street ground, out of the suspect's sight, a path to them (in a ring round the
		-- caller, then round the suspect); then the caller's own floor (nearCaller)
		local okFind, spot = pcall(Disp._findSpawn, caller.Position, 25, 60, suspect, { paths = 5 })
		if not (okFind and spot) then
			okFind, spot = pcall(Disp._findSpawn, target.Position, 40, 80, suspect, { paths = 5 })
		end
		if not (okFind and spot) then
			okFind, spot = pcall(nearCaller, caller.Position, suspect, { paths = 6 })
		end
		if okFind and spot then
			-- (Armed Police only for a suspect at 4 stars or more, 2026-12-05 night: Wanted.Constants.ARMED_FROM_STARS)
			local stars = suspect:GetAttribute("WantedStars") or 0
			local template = if stars >= Constants.ARMED_FROM_STARS and math.random() < 0.5 then "Armed Police" else "Police"
			local okSpawn, model, newAi = pcall(Disp.spawnBackup, template, spot, suspect)
			if okSpawn and newAi then
				newAi:investigate(target.Position)
				task.delay(1, PoliceBrain.say, newAi, "backup", true)
				if model then
					model:SetAttribute("Backup", true) -- PoliceClient: a siren where they stand up
				end
			end
		end
	end
end

function PoliceBrain.startRadio(ai: any, suspect: Player)
	lastCall[suspect] = os.clock()
	ai.radioUntil = os.clock() + PoliceBrain.RADIO_SECONDS
	if ai.character then
		ai.character:SetAttribute("Radio", workspace:GetServerTimeNow()) -- PoliceClient: the squelch
	end
	ai:_stopFiring()
	ai:_stopMoving()
	-- The radio in the hand, the gun away for the call (2026-12-08, police props; EnemyAI.think keeps it away while
	-- radioUntil lasts, unless the cuffs are out). A template without Holster draws again here; one with it on its think.
	local radio = ai.character and HeldProps.attach(ai.character, "Radio")
	if not ai.cuffsOut then
		ai:setHolstered(true)
	end
	task.delay(PoliceBrain.RADIO_SECONDS, function()
		if radio then
			radio:Destroy()
		end
		if not ai.holsters and not ai.cuffsOut and ai.state ~= "Dead" then
			ai:setHolstered(false)
		end
	end)
	local animator = ai.humanoid and ai.humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local anim = Instance.new("Animation")
		anim.AnimationId = PoliceBrain.RADIO_ANIMATION
		local ok, track = pcall(animator.LoadAnimation, animator, anim)
		if ok and track then
			track.Priority = Enum.AnimationPriority.Action2
			track.Looped = false
			track:Play(0.15)
		end
	end
	PoliceBrain.say(ai, "radio", true)
	task.delay(PoliceBrain.RADIO_SECONDS, callBackup, ai, suspect)
end

local SQUAD_EVERY = 1
local squadAt = 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now < squadAt then
		return
	end
	squadAt = now + SQUAD_EVERY
	local okLive, live = pcall(function()
		return EnemyAI().getLive()
	end)
	if not okLive then
		return
	end
	local groups: { [Player]: { any } } = {}
	for _, ai in live do
		roles[ai] = nil
		local target = ai.target
		if PoliceBrain.isPolice(ai) and typeof(target) == "Instance" and target:IsA("Player")
			and (ai.state == "Attack" or ai.state == "Chase") then
			groups[target] = groups[target] or {}
			table.insert(groups[target], ai)
		end
	end
	for suspect, squad in groups do
		local root = rootOf(suspect)
		if not root then
			continue
		end
		table.sort(squad, function(a, b)
			return (a.rootPart.Position - root.Position).Magnitude < (b.rootPart.Position - root.Position).Magnitude
		end)
		for i, ai in squad do
			if ai.radioUntil and now < ai.radioUntil then
				roles[ai] = "Radio"
			elseif i == 1 then
				roles[ai] = "Suppress"
			else
				roles[ai] = if i % 2 == 0 then "FlankLeft" else "FlankRight"
			end
		end
		local room = dispatcher().room and dispatcher().room() or 0
		if room > 0 and now - (lastCall[suspect] or -math.huge) >= BACKUP_EVERY and #squad >= 1 then
			local caller = squad[#squad]
			if not (caller.radioUntil and now < caller.radioUntil) and caller.state ~= "Dead" then
				roles[caller] = "Radio"
				PoliceBrain.startRadio(caller, suspect)
			end
		end
	end
end)

------------------------------------------------------------------------------------------------ aimed at
-- [player][model] = { since, last, hostile }
local aims: { [Player]: { [Model]: { since: number, last: number, hostile: boolean } } } = {}
local function hasGun(player: Player): boolean
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool then
		return false
	end
	local BC = require(ReplicatedStorage.Blaster.Constants) :: any
	return tool:GetAttribute(BC.DAMAGE_ATTRIBUTE) ~= nil and not tool:GetAttribute(BC.MELEE_HIT_EFFECT_ATTRIBUTE)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
local function canSee(player: Player, model: Model): boolean
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	local theirs = model:FindFirstChild("Head") :: BasePart?
	if not (head and theirs) or (head.Position - theirs.Position).Magnitude > AIM_RANGE then
		return false
	end
	params.FilterDescendantsInstances = { player.Character :: Instance, model }
	return workspace:Raycast(head.Position, theirs.Position - head.Position, params) == nil
end
-- (Civilians.CivilianService reads a gun on a civilian the same way, 2026-12-03)
PoliceBrain.hasGun = hasGun
-- A melee weapon out (the Blaster's meleeHitEffect): civilians near it put their hands up (CivilianService, 2026-12-03).
function PoliceBrain.hasMelee(player: Player): boolean
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if not tool then
		return false
	end
	local BC = require(ReplicatedStorage.Blaster.Constants) :: any
	return tool:GetAttribute(BC.DAMAGE_ATTRIBUTE) ~= nil and tool:GetAttribute(BC.MELEE_HIT_EFFECT_ATTRIBUTE) ~= nil
end
PoliceBrain.canSee = canSee

local GuardPost = nil
local function guardProvoke(model: Model, player: Player)
	GuardPost = GuardPost or require(ServerScriptService.Heist.Components.GuardPost)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and GuardPost.provokeGuard then
		GuardPost.provokeGuard(humanoid, player)
	end
end

local function faceAndRaise(model: Model, player: Player)
	for _, ai in EnemyAI().getLive() do
		if ai.character == model then
			local root = rootOf(player)
			if root then
				ai:_faceTowards(root.Position)
			end
			return
		end
	end
end

local function turnHostile(player: Player, model: Model)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if model:GetAttribute("WitnessRole") == "Guard" then
		guardProvoke(model, player)
		atLeastOneStar(player)
	elseif root then
		PoliceBrain.provoke(player, root.Position)
	end
	PoliceBrain.sayModel(model, "spot", true)
end

AimedAt.OnServerEvent:Connect(function(player: Player, model: unknown)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or not PoliceBrain.isLaw(model) then
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or not hasGun(player) or not canSee(player, model) then
		return
	end
	local now = os.clock()
	local mine = aims[player] or {}
	aims[player] = mine
	local entry = mine[model]
	if not entry or now - entry.last > 1.2 then
		entry = { since = now, last = now, hostile = false }
		mine[model] = entry
		PoliceBrain.sayModel(model, "warn", true)
		faceAndRaise(model, player)
	end
	entry.last = now
	if not entry.hostile and now - entry.since >= WARN_SECONDS then
		entry.hostile = true
		turnHostile(player, model)
	end
end)

-- lowered in time: the officer calms down ("Easy")
task.spawn(function()
	while true do
		task.wait(0.5)
		local now = os.clock()
		for player, list in aims do
			if not player.Parent then
				aims[player] = nil
				continue
			end
			for model, entry in list do
				if now - entry.last > 1.2 then
					if not entry.hostile and model.Parent then
						PoliceBrain.sayModel(model, "calm", true)
					end
					list[model] = nil
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	aims[player] = nil
	lastCall[player] = nil
end)

return PoliceBrain

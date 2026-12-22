--!strict
-- Enemy hit reactions (combat, developer picker 2026-11-20): every player hit on an NPC flashes it red and pushes it a
-- little away from the shooter; a headshot staggers it (the StunnedUntil stun EnemyAI already obeys: no moving, no
-- firing); a shotgun blast within KNOCKDOWN_RANGE knocks it down (the Humanoid's own FallingDown state, which gets
-- back up by itself) and stuns it while it is down. Once per shot per enemy (ShotResolver), with cooldowns so a fast
-- gun cannot stun-lock. No animation clips: the engine's own states and a Highlight.
local Clips = require(game:GetService("ReplicatedStorage").Combat.Clips)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

-- What players near it see (2026-12-02, developer: "have them have impacts on hits just like OBT (the current one doesn't
-- feel that immersive)"; picker "Hit sparks and dust, no blood"): every hit is sent to the players within SEE_RANGE
-- (Enemy.NpcHit: model, the part hit, the shot's direction, tier 0 flinch / 1 stagger / 2 knockdown, the point, melee)
-- and each client kicks the body's joints by where it was hit (OBT's HitReact), with sparks, dust and a thud
-- (NpcHitReact); a melee hit (a weapon with the Blaster's meleeHitEffect, whose own Hit sound plays) gets no thud.
local SEE_RANGE = 150
local MELEE_HIT_EFFECT = require(game:GetService("ReplicatedStorage").Blaster.Constants).MELEE_HIT_EFFECT_ATTRIBUTE
local enemyFolder = game:GetService("ReplicatedStorage"):WaitForChild("Enemy")
local npcHit = enemyFolder:FindFirstChild("NpcHit") or Instance.new("RemoteEvent")
npcHit.Name = "NpcHit"
npcHit.Parent = enemyFolder
-- Joint springs (OBT's HitReact, moved to the server 2026-12-02: these rigs are server-owned physics, so a client's
-- pose offset never shows; the server's does, for everyone). A hit kicks damped springs by where the body was hit,
-- layered over its clip: the offsets go onto each AnimationConstraint's Transform every PreSimulation, after the
-- Animator wrote the pose.
--   Head    the head snaps away from the shot          an arm   that shoulder is flung back, the waist twists
--   torso   the waist jolts away, shoulders lag         a leg    that knee buckles, the waist folds toward it
local RunService = game:GetService("RunService")
local STIFF, DAMP = 170, 13 -- a little overshoot, settled in about 0.4 s
local KICK = { [0] = 1, [1] = 1.8, [2] = 2.6 }
local MAX_ANGLE = math.rad(55)
type Spring = { angle: Vector3, speed: Vector3 }
type Body = { joints: { [string]: AnimationConstraint }, springs: { [string]: Spring }, since: number }
local bodies: { [Model]: Body } = {}
local function kickJoint(body: Body, joint: string, v: Vector3)
	if not body.joints[joint] then
		return
	end
	local spring = body.springs[joint]
	if not spring then
		spring = { angle = Vector3.zero, speed = Vector3.zero }
		body.springs[joint] = spring
	end
	spring.speed += v
end
local function kickBody(character: Model, root: BasePart, partName: string, dir: Vector3, tier: number, scale: number)
	local body = bodies[character]
	if not body then
		local joints = {}
		for _, d in character:GetDescendants() do
			if d:IsA("AnimationConstraint") then
				joints[d.Name] = d
			end
		end
		body = { joints = joints, springs = {}, since = os.clock() }
		bodies[character] = body
	end
	local b = body :: Body
	b.since = os.clock()
	local d = root.CFrame:VectorToObjectSpace(dir) -- the shot's direction in the body's frame (front is -Z)
	local k = KICK[tier] * 9 * scale
	if partName == "Head" then
		kickJoint(b, "Neck", Vector3.new(d.Z, -d.X * 0.6, -d.X) * k * 1.3)
	elseif string.find(partName, "Arm") or string.find(partName, "Hand") then
		local left = string.find(partName, "Left") ~= nil
		kickJoint(b, if left then "LeftShoulder" else "RightShoulder", Vector3.new(d.Z * 1.5, 0, if left then 1.2 else -1.2) * k)
		kickJoint(b, "Waist", Vector3.new(0, if left then 0.6 else -0.6, 0) * k)
	elseif string.find(partName, "Leg") or string.find(partName, "Foot") then
		local left = string.find(partName, "Left") ~= nil
		kickJoint(b, if left then "LeftKnee" else "RightKnee", Vector3.new(-1.4, 0, 0) * k)
		kickJoint(b, "Waist", Vector3.new(0.4, 0, if left then 0.6 else -0.6) * k)
	else
		kickJoint(b, "Waist", Vector3.new(d.Z, 0, -d.X) * k)
		kickJoint(b, "LeftShoulder", Vector3.new(d.Z * 0.6, 0, 0.5) * k)
		kickJoint(b, "RightShoulder", Vector3.new(d.Z * 0.6, 0, -0.5) * k)
		kickJoint(b, "Neck", Vector3.new(d.Z * 0.4, 0, 0) * k)
	end
	if tier >= 1 then -- a stagger or a knockdown: the head goes back on top
		kickJoint(b, "Neck", Vector3.new(1.2, 0, 0) * k)
	end
end
RunService.PreSimulation:Connect(function(dt)
	local step = math.min(dt, 1 / 30)
	local now = os.clock()
	for character, body in bodies do
		if not character.Parent or now - body.since > 2 then
			bodies[character] = nil
			continue
		end
		-- (2026-12-17 night optimisation: a body leaves the loop once its springs have settled, about 0.4 s after the
		-- last kick, instead of being stepped for the full 2 s; a big fight had 0.2 s of every 20 s here)
		local moving = false
		for name, spring in body.springs do
			spring.speed += (-spring.angle * STIFF - spring.speed * DAMP) * step
			spring.angle += spring.speed * step
			if spring.angle.Magnitude > 0.002 or spring.speed.Magnitude > 0.02 then
				moving = true
			end
			local joint = body.joints[name]
			if joint and joint.Parent and joint.Enabled then
				local a = spring.angle
				joint.Transform = joint.Transform * CFrame.Angles(
					math.clamp(a.X, -MAX_ANGLE, MAX_ANGLE), math.clamp(a.Y, -MAX_ANGLE, MAX_ANGLE), math.clamp(a.Z, -MAX_ANGLE, MAX_ANGLE))
			end
		end
		if not moving then
			bodies[character] = nil
		end
	end
end)

local function tell(character: Model, part: Instance?, from: Vector3, tier: number, point: Vector3?, melee: boolean, scale: number,
	voice: string)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir = root.Position - from
	dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.zAxis
	local name = if part and part:IsA("BasePart") and part:IsDescendantOf(character) then part.Name else "UpperTorso"
	kickBody(character, root, name, dir, tier, scale)
	for _, player in Players:GetPlayers() do
		local theirs = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if theirs and (theirs.Position - root.Position).Magnitude <= SEE_RANGE then
			npcHit:FireClient(player, character, name, dir, tier, point or root.Position, melee, voice)
		end
	end
end

local HitReaction = {}

HitReaction.FLASH_SECONDS = 0.12
HitReaction.PUSH_SPEED = 6 -- studs a second added to the root, away from the shooter
HitReaction.STAGGER_SECONDS = 0.5
HitReaction.STAGGER_COOLDOWN = 1.5
HitReaction.KNOCKDOWN_RANGE = 8
HitReaction.KNOCKDOWN_SECONDS = 1.6
HitReaction.KNOCKDOWN_PUSH_SPEED = 22
HitReaction.KNOCKDOWN_COOLDOWN = 3

-- Pure: what a hit does. category is the weapon's Category attribute; distance in studs.
function HitReaction.kind(isHeadshot: boolean, category: unknown, distance: number): string
	if category == "Shotgun" and distance <= HitReaction.KNOCKDOWN_RANGE then
		return "knockdown"
	elseif isHeadshot then
		return "stagger"
	end
	return "flinch"
end

local lastStagger: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any
local staggerTracks: { [Humanoid]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any
local lastKnockdown: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any

local function flash(character: Model)
	local highlight = character:FindFirstChild("HitFlash") :: Highlight?
	if not highlight then
		local made = Instance.new("Highlight")
		made.Name = "HitFlash"
		made.FillColor = Color3.fromRGB(255, 60, 60)
		made.FillTransparency = 0.45
		made.OutlineTransparency = 1
		made.DepthMode = Enum.HighlightDepthMode.Occluded
		made.Parent = character
		highlight = made
	end
	local h = highlight :: Highlight
	h.Enabled = true
	local token = (h:GetAttribute("FlashToken") or 0) + 1
	h:SetAttribute("FlashToken", token)
	task.delay(HitReaction.FLASH_SECONDS, function()
		if h.Parent and h:GetAttribute("FlashToken") == token then
			h.Enabled = false
		end
	end)
end

local function push(root: BasePart, from: Vector3, speed: number)
	local away = root.Position - from
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude < 0.01 or root.Anchored then
		return
	end
	pcall(function()
		root:ApplyImpulse(away.Unit * speed * root.AssemblyMass)
	end)
end

-- The stagger clip (Combat.Clips "Stagger", 2026-11-20: a stun with nothing to see read as a freeze).
local function playStagger(humanoid: Humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local cache = staggerTracks[humanoid] or {}
	staggerTracks[humanoid] = cache
	local track = animator and Clips.track(animator, "Stagger", cache)
	if track then
		track.Looped = false
		track:Play(0.05)
	end
end

-- Civilians' own reactions (2026-12-03, developer: "Civilians also share teh same getting hit and flinch animation";
-- picker "Own set, several, random"): a civilian (tag Civilian) plays one of three hits (a stagger or a knockdown) or
-- one of two flinches at random, over the joint springs; never the enemies' stagger.
local CIV_HITS = { "CivHit1", "CivHit2", "CivHit3" }
local CIV_FLINCHES = { "CivFlinch1", "CivFlinch2" }
local civTracks: { [Humanoid]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any
local function playCivilian(humanoid: Humanoid, kind: string)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local cache = civTracks[humanoid] or {}
	civTracks[humanoid] = cache
	local list = if kind == "flinch" then CIV_FLINCHES else CIV_HITS
	local track = Clips.track(animator, list[math.random(#list)], cache)
	if track then
		track.Looped = false
		track:Play(0.05)
	end
end

-- Civilians fall as ragdolls (2026-12-04, developer: Criminal Life's ragdoll civilians; pickers "Knocked down by hits"
-- and "Stumble and fall"): a melee hit or a close shotgun blast knocks one down, thrown away from the attacker; a shot
-- while it runs trips it over its own momentum. Up again through RagdollController's get-up clip, while
-- CivilianService's down mode waits. True when it fell (no hit clip then).
local RagdollController = require(game:GetService("ReplicatedStorage").Modules.RagdollController)
local CIV_KNOCK_TIME, CIV_KNOCK_PUSH, CIV_KNOCK_UP = 1.2, 26, 10 -- s down at least, studs/s away, studs/s up
local CIV_STUMBLE_SPEED, CIV_STUMBLE_TIME = 12, 0.9 -- studs/s that counts as running, s down at least
-- More ragdoll-like (2026-12-05, developer, with picker "Every hit reacts": "Make them more ragdoll-like"): a
-- civilian's body takes CIV_KICK times the joint kick of an enemy's, and a headshot drops it as a ragdoll, knocked back.
local CIV_KICK = 1.6
local CIV_HEAD_TIME, CIV_HEAD_PUSH = 0.9, 14
local function civilianFall(character: Model, root: BasePart, from: Vector3, melee: boolean, kind: string): boolean
	local away = (root.Position - from) * Vector3.new(1, 0, 1)
	away = if away.Magnitude > 0.1 then away.Unit else -root.CFrame.LookVector
	local vel = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	if melee or kind == "knockdown" then
		return RagdollController.stagger(character, CIV_KNOCK_TIME, { push = away * CIV_KNOCK_PUSH + Vector3.new(0, CIV_KNOCK_UP, 0) })
	elseif kind == "stagger" then
		return RagdollController.stagger(character, CIV_HEAD_TIME, { push = away * CIV_HEAD_PUSH + Vector3.new(0, 6, 0) })
	elseif vel.Magnitude >= CIV_STUMBLE_SPEED then
		return RagdollController.stagger(character, CIV_STUMBLE_TIME, { keepMomentum = true, push = vel * 1.05 + Vector3.new(0, 6, 0) })
	end
	return false
end
HitReaction._civilianFall = civilianFall

-- One reaction of an NPC `humanoid` to a player's shot from `from` with `weapon`.
function HitReaction.react(humanoid: Humanoid, from: Vector3, weapon: Instance?, isHeadshot: boolean, part: Instance?, point: Vector3?)
	local character = humanoid.Parent
	local root = humanoid.RootPart
	if not (character and character:IsA("Model") and root) or humanoid.Health <= 0 then
		return
	end
	local now = os.clock()
	local kind = HitReaction.kind(isHeadshot, weapon and weapon:GetAttribute("Category"), (root.Position - from).Magnitude)
	flash(character)
	local melee = weapon ~= nil and weapon:GetAttribute(MELEE_HIT_EFFECT) ~= nil
	local civilian = CollectionService:HasTag(character, "Civilian")
	-- (2026-12-22) the hit's kind for its voice (Combat.CombatAudio.HURT_VOICES): a blade (it severs: Gore), a blunt blow,
	-- a round to the head, a round
	local voice = if melee then (if typeof(weapon and weapon:GetAttribute("SeversLimbs")) == "number" then "blade" else "blunt")
		elseif isHeadshot then "head" else "shot"
	tell(character, part, from, if kind == "knockdown" then 2 elseif kind == "stagger" then 1 else 0, point, melee,
		if civilian then CIV_KICK else 1, voice)
	-- the hit that puts it down (it crawls at once, Enemy.Scripts.Downed), or one on a body already crawling: no fall, no
	-- stagger, no push first (2026-12-05 late, developer: they "ragdoll, get back up, then get back down to crawl")
	local Downed = require(script.Parent:WaitForChild("Downed")) :: any
	if Downed.willDown(character) or Downed.isDown(character) then
		return
	end
	if civilian then
		if civilianFall(character, root, from, melee, kind) then
			return
		end
		playCivilian(humanoid, kind)
	end
	if kind == "knockdown" and now - (lastKnockdown[humanoid] or -math.huge) >= HitReaction.KNOCKDOWN_COOLDOWN then
		lastKnockdown[humanoid] = now
		root:SetAttribute("StunnedUntil", math.max(root:GetAttribute("StunnedUntil") or 0, now + HitReaction.KNOCKDOWN_SECONDS))
		humanoid:ChangeState(Enum.HumanoidStateType.FallingDown)
		push(root, from, HitReaction.KNOCKDOWN_PUSH_SPEED)
		return
	end
	if kind ~= "flinch" and now - (lastStagger[humanoid] or -math.huge) >= HitReaction.STAGGER_COOLDOWN then
		lastStagger[humanoid] = now
		root:SetAttribute("StunnedUntil", math.max(root:GetAttribute("StunnedUntil") or 0, now + HitReaction.STAGGER_SECONDS))
		if not civilian then
			playStagger(humanoid)
		end
	end
	push(root, from, HitReaction.PUSH_SPEED)
end

-- Dazed (2026-12-03, a suspect who broke free of the cuffs, Wanted.Arrests): the stun EnemyAI obeys for `seconds`,
-- with the stagger clip.
-- A hurt NPC's voice alone, for damage that is no hit (2026-12-22): "blast" (a grenade, the RPG, a car going up) or
-- "fire" (a molotov's flames); each screen in SEE_RANGE plays it (NpcHitReact: no sparks, no thud). Players never.
function HitReaction.cry(humanoid: Humanoid, kind: string)
	local character = humanoid.Parent
	local root = humanoid.RootPart
	if not (character and character:IsA("Model") and root) or humanoid.Health <= 0 or Players:GetPlayerFromCharacter(character) then
		return
	end
	for _, player in Players:GetPlayers() do
		local theirs = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if theirs and (theirs.Position - root.Position).Magnitude <= SEE_RANGE then
			npcHit:FireClient(player, character, "UpperTorso", Vector3.zAxis, 0, root.Position, false, kind)
		end
	end
end

function HitReaction.daze(humanoid: Humanoid, seconds: number)
	local root = humanoid.RootPart
	if not root or humanoid.Health <= 0 then
		return
	end
	root:SetAttribute("StunnedUntil", math.max(root:GetAttribute("StunnedUntil") or 0, os.clock() + seconds))
	playStagger(humanoid)
end

return HitReaction

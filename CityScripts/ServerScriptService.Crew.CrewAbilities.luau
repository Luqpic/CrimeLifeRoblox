--!strict
-- Crew abilities with their own clips, and the robbery ones (2026-12-06; developer: "Do the 13 clips"; pickers "Skill for
-- all that move" and "With you at a robbery"). Crew.CrewService's ability loop calls `step` each TICK per owner.
--   Brick      shoves the hostile it fights when in reach (CrewShove): knocked back, stunned
--   Knuckles   every third swing an uppercut (CrewUppercut): its target stunned
--   Echo       while you're wanted, a decoy (CrewWhistle): police on you nearby go and look off to his side
--   Blaze      in a fight, a smoke grenade at its target (CrewThrow): hostiles in the cloud stunned while it lasts
--   Viper      a dash strike (CrewDash) at a target in range: a big hit
--   Tank Tina  while you're wanted with police near: steps between you, a riot shield up (CrewBrace), draws their fire
--   (Rocket's police-car shake-off went 2026-12-18: no crew drivers; CJ throws Blaze's smoke, Config.ABILITY_OF)
--   Ghost      hurt below half: see-through and left alone a while (CrewHidden, EnemyAI:_hostileTo)
--   (Titan: Trevor's rampage, below)
--   Glitch     while you rob, the nearest casino or NewsStation camera goes blind (its BlindUntil)
--   Professor  robbing the NewsStation, or at the Bank vault: tells you the safe code (HeistEvents.codes)
--   Whisper    out within reach while you crouch: cameras don't see you (CameraHidden, Heist.Components.CasinoCamera)
-- The Legendaries' signature abilities (2026-12-07 night, developer: "Each legendary have their own special abilities
-- with VFX"), each its own key:
--   Jester     Joker: a canister lobbed at his target, laughing gas; everyone hostile in it is stunned (can't shoot)
--   Chemist    Heisenberg: a blue flask lobbed at his target, a chemical blast: damage and a stun round it
--   TheDon     Don Corleone: an offer; the nearest gang member fighting him joins the crew for OFFER_SECONDS
--   BabaYaga   John Wick: dashes from one to the next and downs up to WICK_TARGETS hostiles
--   BigTony    Tony Montana: a grenade-launcher volley at his target, blasts that hurt and push
--   Titan      Trevor Philips: a ground slam (CrewSlam), then a red rage: double damage, hostiles near him pushed off
--   Goldie     Agent 47: while you're wanted with police near, you and he go unseen by police and cameras a while
--              (the character's Ghosted attribute: Movement.Stealth.noticeRange gives 0, CameraHidden for cameras)
--   TheBoss    Arthur Morgan: Dead Eye; marks up to DEADEYE_MARKS hostiles in sight, then a shot at each that never misses
-- The ten more (2026-12-08): their Legendaries' signatures, and Poison Ivy's bloom (the healing itself is Config.HEALERS):
--   Dragon     Kiryu Kazuma: Heat; an uppercut on his target, then a blue dragon aura: double damage, half the damage
--              taken, hostiles near him thrown back and dazed each second
--   Phantom    Lupin III: a calling card; a smoke bomb at his feet dazes the hostiles round him, the gang members' cash
--              goes to you, he vanishes and strikes his target from the smoke
--   Thorn      Poison Ivy: a bloom when one of the crew near her is hurt or hostiles close in: the crew near her healed
--              at once, the hostiles round her rooted (dazed)
-- The thirty more (2026-12-24, picker "New abilities for Legendaries"): six new signatures:
--   Katana     The Fiancee: a whirlwind (CrewSpin); her blade cuts everyone round her three times, the last throws them off
--   Chosen     Mister Anders: a bullet stop (CrewStopBullets); for STOP_SECONDS shots hang in the air before him and none
--              hurts him, then they fly back, one at each hostile
--   Fifth      The Fifth: a knife storm (CrewKnives); a thrown blade at each of up to KNIFE_COUNT hostiles
--   Host       The Host: red light (CrewRedLight); every hostile near freezes mid-step
--   Venom      Big Pain: a body throw (CrewBodyThrow); one hostile over his head, then into the others
--   Bonnie     Lucy Bonnie: hands up (CrewStickUp); every hostile ahead puts its hands up and stops fighting
-- Thomas Shelby's double ATM and robbery share are Crew.RosterService's (StreetATMs fires HeistEvents "atm").
-- A stun is EnemyAI's own (the root's StunnedUntil, os.clock): no firing, no moving; the victim plays Dazed.
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AnimeFX = require(ReplicatedStorage.Combat.AnimeFX)
local Clips = require(ReplicatedStorage.Combat.Clips)
local CrewConfig = require(ReplicatedStorage.Crew.Config)
local DAMAGE_ATTRIBUTE = require(ReplicatedStorage.Blaster.Constants).DAMAGE_ATTRIBUTE

local CrewAbilities = {}

CrewAbilities.TUNING = {
	SHOVE_RANGE = 7, SHOVE_EVERY = 12, SHOVE_STUN = 1.5, SHOVE_PUSH = 8, SHOVE_AT = 0.37,
	UPPERCUT_HITS = 3, UPPERCUT_STUN = 2.5, UPPERCUT_RANGE = 7, UPPERCUT_AT = 0.37,
	DECOY_RANGE = 60, DECOY_EVERY = 25, DECOY_SECONDS = 4, DECOY_OFF = 25,
	SMOKE_RANGE = 40, SMOKE_EVERY = 30, SMOKE_RADIUS = 14, SMOKE_SECONDS = 8, SMOKE_AT = 0.4,
	DASH_MIN = 8, DASH_MAX = 25, DASH_EVERY = 15, DASH_MULT = 2.5,
	COVER_RANGE = 50, COVER_EVERY = 30, COVER_SECONDS = 6,
	GHOST_BELOW = 0.5, GHOST_EVERY = 30, GHOST_SECONDS = 5,
	SLAM_RANGE = 10, SLAM_EVERY = 20, SLAM_DAMAGE = 25, SLAM_STUN = 1.2, SLAM_PUSH = 6, SLAM_AT = 0.43,
	BLIND_RANGE = 70, BLIND_EVERY = 60, BLIND_SECONDS = 30,
	CODE_EVERY = 300, VAULT_RANGE = 50,
	WHISPER_RANGE = 15,
	ROB_MEMORY = 120, -- s after the last "started" or "bag" a player still counts as robbing there
	-- the Legendaries (2026-12-07 night)
	GAS_RANGE = 40, GAS_EVERY = 30, GAS_RADIUS = 14, GAS_SECONDS = 4,
	FLASK_RANGE = 40, FLASK_EVERY = 25, FLASK_RADIUS = 10, FLASK_DAMAGE = 40, FLASK_STUN = 1.5, FLASK_AT = 0.4,
	OFFER_RANGE = 40, OFFER_EVERY = 45, OFFER_SECONDS = 15,
	WICK_RANGE = 30, WICK_EVERY = 30, WICK_TARGETS = 3, WICK_GAP = 0.6,
	VOLLEY_RANGE = 60, VOLLEY_EVERY = 25, VOLLEY_SHOTS = 4, VOLLEY_GAP = 0.3, VOLLEY_RADIUS = 9, VOLLEY_DAMAGE = 30,
	VOLLEY_PUSH = 5,
	RAGE_EVERY = 35, RAGE_SECONDS = 8, RAGE_MULT = 2, RAGE_REACH = 8, RAGE_PUSH = 4,
	GHOST_RANGE = 80, GHOST47_EVERY = 60, GHOST47_SECONDS = 10,
	DEADEYE_RANGE = 70, DEADEYE_EVERY = 30, DEADEYE_MARKS = 4, DEADEYE_MULT = 3, DEADEYE_AIM = 1.2, DEADEYE_GAP = 0.25,
	-- the ten more (2026-12-08)
	HEAT_RANGE = 10, HEAT_EVERY = 35, HEAT_SECONDS = 8, HEAT_MULT = 2, HEAT_GUARD = 0.5, HEAT_OPENER = 3, HEAT_REACH = 7,
	HEAT_PUSH = 5, HEAT_STUN = 0.8,
	CARD_RANGE = 30, CARD_EVERY = 30, CARD_RADIUS = 14, CARD_STUN = 3, CARD_CASH = 25, CARD_MAX = 4, CARD_HIDE = 2,
	BLOOM_EVERY = 30, BLOOM_BELOW = 0.6, BLOOM_HEAL = 0.3, BLOOM_RADIUS = 14, BLOOM_ROOT = 3,
	-- the thirty more (2026-12-24); the _AT times are the clips'
	SPIN_RANGE = 9, SPIN_EVERY = 22, SPIN_RADIUS = 10, SPIN_AT = { 0.3, 0.55, 0.8 }, SPIN_MULT = 1, SPIN_PUSH = 6, SPIN_STUN = 1.2,
	STOP_RANGE = 50, STOP_EVERY = 32, STOP_AT = 0.65, STOP_SECONDS = 4, STOP_COUNT = 12, STOP_MULT = 3, STOP_TARGETS = 6,
	KNIFE_RANGE = 40, KNIFE_EVERY = 24, KNIFE_AT = 0.5, KNIFE_COUNT = 5, KNIFE_MULT = 2.5,
	LIGHT_RANGE = 35, LIGHT_EVERY = 32, LIGHT_AT = 0.67, LIGHT_SECONDS = 4,
	THROW_RANGE = 8, THROW_EVERY = 28, THROW_GRAB = 0.3, THROW_TOP = 0.6, THROW_AT = 1.1, THROW_SPEED = 55, THROW_DAMAGE = 0.5,
	THROW_RADIUS = 7, THROW_DOWN = 2.5,
	HANDS_RANGE = 28, HANDS_EVERY = 28, HANDS_AT = 0.33, HANDS_SECONDS = 4, HANDS_CONE = 0.35,
}
local T = CrewAbilities.TUNING
local CAMERA_TAGS = { "CasinoCamera", "NewsStationCamera" }
local SMOKE = Color3.fromRGB(190, 190, 195)
local GAS = Color3.fromRGB(120, 220, 90)
local METH_BLUE = Color3.fromRGB(60, 190, 255)
local RAGE_RED = Color3.fromRGB(255, 40, 30)
local GOLD = Color3.fromRGB(255, 200, 60)
local DRAGON_BLUE = Color3.fromRGB(70, 150, 255)
local IVY_GREEN = Color3.fromRGB(90, 210, 90)
local CARD_WHITE = Color3.fromRGB(245, 240, 255)
local BLADE_YELLOW = Color3.fromRGB(255, 215, 50)
local CODE_GREEN = Color3.fromRGB(80, 255, 130)
local MASK_WHITE = Color3.fromRGB(235, 235, 245)
local LIGHT_RED = Color3.fromRGB(255, 45, 80)
local PAIN_ORANGE = Color3.fromRGB(255, 130, 50)
local STICKUP_TEAL = Color3.fromRGB(60, 215, 205)
-- (all load in Studio, 2026-12-08)
local SOUND = {
	laugh = HouseSounds.Laugh, -- (was Creator Store "Evil Laugh")
	glass = HouseSounds.GlassBreak, -- (was Roblox library, Pro Sound Effects "Glass Break 1")
	boom = HouseSounds.Explosion, -- (was the heists' Explosion (HeistShared.Config))
	whoosh = HouseSounds.Whoosh, -- (was the cars' whoosh (Vehicles.VehicleFX))
	heart = HouseSounds.Heartbeat, -- (was Creator Store "Slow Heartbeat")
	ding = HouseSounds.LiftDing, -- (was the game's ding)
	clang = HouseSounds.MetalClang,
	buzzer = HouseSounds.Buzzer,
	slam = HouseSounds.BodyFall,
}

local robbing: { [Player]: { at: string, untilAt: number } } = {}

-- Knuckles: true on every UPPERCUT_HITS-th swing (pure, for the test).
function CrewAbilities.countSwing(member: any): boolean
	member.hits = (member.hits or 0) + 1
	if member.hits >= T.UPPERCUT_HITS then
		member.hits = 0
		return true
	end
	return false
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function play(member: any, ai: any, use: string): AnimationTrack?
	local animator = ai.humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	if member.tracksFor ~= ai.humanoid then -- a respawned member has a new humanoid
		member.tracks, member.tracksFor = {}, ai.humanoid
	end
	local track = Clips.track(animator, use, member.tracks)
	if track then
		track:Play(0.1)
	end
	return track
end

local function enemyOf(EnemyAI: any, model: any): any?
	if typeof(model) ~= "Instance" then
		return nil -- (a player target: crews never take one)
	end
	for e in EnemyAI._activeEnemies do
		if e.character == model and not e.destroyed then
			return e
		end
	end
	return nil
end

local function up(e: any): boolean
	return not e.destroyed and e.rootPart ~= nil and e.rootPart.Parent ~= nil and e.humanoid.Health > 0
end

-- Hostiles `ai` would fight, alive, within `range` of `at`.
local function hostiles(EnemyAI: any, ai: any, at: Vector3, range: number): { any }
	local out = {}
	for e in EnemyAI._activeEnemies do
		if e ~= ai and up(e) and ai:_hostileTo(e.character) and (e.rootPart.Position - at).Magnitude <= range then
			table.insert(out, e)
		end
	end
	return out
end

local function stun(e: any, seconds: number)
	local root = e.rootPart
	root:SetAttribute("StunnedUntil", math.max(tonumber(root:GetAttribute("StunnedUntil")) or 0, os.clock() + seconds))
	local animator = e.humanoid:FindFirstChildOfClass("Animator")
	if animator then
		e.crewTracks = e.crewTracks or {}
		local track = Clips.track(animator, "Dazed", e.crewTracks)
		if track then
			track:Play(0.1)
			task.delay(seconds, function()
				track:Stop(0.25)
			end)
		end
	end
end

-- Held still for `seconds`: no moving, no firing (StunnedUntil), its pose stopped mid-step; or playing `use` instead.
local function hold(e: any, seconds: number, use: string?)
	local root = e.rootPart
	root:SetAttribute("StunnedUntil", math.max(tonumber(root:GetAttribute("StunnedUntil")) or 0, os.clock() + seconds))
	local animator = e.humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	if use then
		e.crewTracks = e.crewTracks or {}
		local track = Clips.track(animator, use, e.crewTracks)
		if track then
			track.Looped = true
			track:Play(0.15)
			task.delay(seconds, function()
				track:Stop(0.25)
			end)
		end
		return
	end
	e:_stopFiring()
	e:_stopMoving()
	local paused = animator:GetPlayingAnimationTracks()
	for _, track in paused do
		track:AdjustSpeed(0)
	end
	task.delay(seconds, function()
		for _, track in paused do
			track:AdjustSpeed(1)
		end
	end)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- Pushed `dist` studs away from `from` over 0.18 s, stopping short of a wall. (Not by velocity: a standing humanoid
-- cancels it within a frame or two; the test saw 45 studs/s down to 4.)
local function knock(e: any, from: Vector3, dist: number)
	local root = e.rootPart
	local away = flat(root.Position - from)
	away = if away.Magnitude > 0.1 then away.Unit else -root.CFrame.LookVector
	rayParams.FilterDescendantsInstances = { e.character }
	local hit = Workspace:Raycast(root.Position, away * dist, rayParams)
	local go = if hit then math.max(0, hit.Distance - 1.5) else dist
	task.spawn(function()
		for _ = 1, 6 do
			if not root.Parent then
				return
			end
			e.character:PivotTo(e.character:GetPivot() + away * (go / 6))
			task.wait(0.03)
		end
	end)
end

local function damageOf(ai: any): number
	local weapon = ai.weapon
	return (weapon and tonumber(weapon:GetAttribute(DAMAGE_ATTRIBUTE))) or 10
end

-- A cloud of the anime puff (Combat.AnimeFX, 2026-12-08) at `at`, `size` studs, in `colour`; lasting `seconds` if
-- given. Returns its marker (a sound can ride it).
local function puff(at: Vector3, colour: Color3, size: number, seconds: number?): BasePart
	return AnimeFX.at(at, "Smoke", colour, size, seconds)
end

local function sound(parent: Instance, id: string, volume: number?)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.RollOffMaxDistance = id, volume or 0.8, 150
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 6)
end

-- An anime impact flash with a puff at `at`, `size` studs, in `colour` (a flask bursting, a power coming on).
local function flash(at: Vector3, colour: Color3, size: number)
	AnimeFX.at(at, "Flash", colour, size)
end

-- A thrown thing (the Joker's canister, Heisenberg's flask, Tony's grenades) on an arc from `from` to `to` over
-- `seconds`, then `land(to)`: Enemy.Scripts.Throwables' arc (shared with the gangs' grenades and molotovs since
-- 2026-12-09 afternoon).
local lob = require(ServerScriptService.Enemy.Scripts.Throwables).lob

-- Where a member's hand is (a lob's start).
local function hand(ai: any): Vector3
	local arm = ai.character:FindFirstChild("RightHand") :: BasePart?
	return if arm then arm.Position else ai.rootPart.Position + Vector3.new(0, 1.5, 0)
end

-- A blast at `at`: the anime explosion (Combat.AnimeFX Blast), the heists' boom, then `damage` and a push to the
-- hostiles of `ai` within `radius`. Each client's camera and the fallout come from the combat cue (2026-12-17,
-- Combat.CameraFX; was an unseen engine Explosion cueing the old shake); this boom is its own, so the cue plays none.
local function blast(EnemyAI: any, ai: any, at: Vector3, radius: number, damage: number, push: number)
	require(ReplicatedStorage.Combat.CombatAudio).cue("explosion", at, 2500, true, math.clamp(radius / 14, 0.6, 1.4))
	sound(AnimeFX.at(at, "Blast", nil, radius * 1.4), SOUND.boom, 0.7)
	require(ServerScriptService.Vehicles.WorldBlast).surroundings(at, radius, ai.character, { burn = 0.4 })
	for _, e in hostiles(EnemyAI, ai, at, radius) do
		e.humanoid:TakeDamage(damage)
		knock(e, at, push)
	end
end

-- A thin neon line from `from` to `to` that fades: a shot you can see.
local function tracer(from: Vector3, to: Vector3, colour: Color3)
	local line = Instance.new("Part")
	line.Anchored, line.CanCollide, line.CanQuery, line.CanTouch = true, false, false, false
	line.Material, line.Color = Enum.Material.Neon, colour
	line.Size = Vector3.new(0.15, 0.15, (to - from).Magnitude)
	line.CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to)
	line.Parent = Workspace
	TweenService:Create(line, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	Debris:AddItem(line, 0.35)
end

-- An outline on `model` for `seconds` (Dead Eye's marks, the Don's man, Trevor's rage).
local function outline(model: Instance, colour: Color3, fill: number, seconds: number): Highlight
	local mark = Instance.new("Highlight")
	mark.OutlineColor, mark.FillColor, mark.FillTransparency = colour, colour, fill
	mark.DepthMode = Enum.HighlightDepthMode.Occluded
	mark.Parent = model
	Debris:AddItem(mark, seconds)
	return mark
end

-- Blaze's cloud (and the Joker's gas): puffs and stuns hostiles (not crew, not heist guards) inside it each second
-- while it lasts. A stunned enemy neither moves nor fires (EnemyAI's StunnedUntil).
local function smoke(EnemyAI: any, at: Vector3, colour: Color3?, seconds: number?, radius: number?)
	local last, reach = seconds or T.SMOKE_SECONDS, radius or T.SMOKE_RADIUS
	puff(at, colour or SMOKE, 9, last)
	task.spawn(function()
		for _ = 1, last do
			for e in EnemyAI._activeEnemies do
				local body = e.character
				if up(e) and body:GetAttribute("Faction") ~= "Crew" and body:GetAttribute("WitnessRole") ~= "Guard"
					and (e.rootPart.Position - at).Magnitude <= reach
				then
					stun(e, 1.2)
				end
			end
			task.wait(1)
		end
	end)
end

-- Viper's dash: along the ground to 3 studs short of the target over 0.25 s, then the hit (`damage`, else his gun's
-- times DASH_MULT).
local function dash(ai: any, e: any, damage: number?)
	local root, goalRoot = ai.rootPart, e.rootPart
	local dir = flat(goalRoot.Position - root.Position).Unit
	local start = root.Position
	local goal = Vector3.new(goalRoot.Position.X, start.Y, goalRoot.Position.Z) - dir * 3
	ai:_stopMoving()
	ai.moveLockUntil = os.clock() + 0.6
	task.spawn(function()
		task.wait(0.12)
		for i = 1, 8 do
			if ai.destroyed then
				return
			end
			local p = start:Lerp(goal, i / 8)
			ai.character:PivotTo(CFrame.lookAt(p, p + dir))
			task.wait(0.03)
		end
		if up(e) then
			e.humanoid:TakeDamage(damage or damageOf(ai) * T.DASH_MULT)
			AnimeFX.at(goalRoot.Position, "Slash", nil, 7)
		end
	end)
end

-- `character` see-through (at least `amount`) for `seconds`, its plate hidden; then back as it was.
local function fade(character: Model, amount: number, seconds: number)
	local saved: { [Instance]: number } = {}
	for _, d in character:GetDescendants() do
		if (d:IsA("BasePart") or d:IsA("Decal")) and d.Name ~= "HumanoidRootPart" then
			saved[d] = (d :: any).Transparency
			;(d :: any).Transparency = math.max((d :: any).Transparency, amount)
		end
	end
	local plate = character:FindFirstChildWhichIsA("BillboardGui", true)
	if plate then
		plate.Enabled = false
	end
	task.delay(seconds, function()
		if not character.Parent then
			return
		end
		for d, t in saved do
			if d.Parent then
				(d :: any).Transparency = t
			end
		end
		if plate then
			plate.Enabled = true
		end
	end)
end

-- Ghost: see-through and out of every fight (CrewHidden) for `seconds`; the plate hides too.
local function vanish(EnemyAI: any, ai: any, seconds: number)
	local character = ai.character
	if ai.rootPart then -- (2026-12-21, Combat.AnimeFX v2: the body dissolves into squares)
		AnimeFX.at(ai.rootPart.Position, "Vanish", Color3.fromRGB(235, 240, 255), 6)
	end
	fade(character, 0.85, seconds)
	character:SetAttribute("CrewHidden", true)
	for e in EnemyAI._activeEnemies do
		if e.target == character then
			e.target = nil
		end
	end
	task.delay(seconds, function()
		if character.Parent then
			character:SetAttribute("CrewHidden", nil)
		end
	end)
end

-- The Don's offer: gang member `e` joins `owner`'s crew for OFFER_SECONDS (Faction Crew and CrewOwner, so EnemyAI's own
-- rules make it fight the crew's enemies and leave the owner and the crew alone), outlined gold; then it goes back.
local function offer(EnemyAI: any, owner: Player, e: any)
	local body = e.character
	local faction, crewOwner = body:GetAttribute("Faction"), body:GetAttribute("CrewOwner")
	local function letGo()
		e.target = nil
		for other in EnemyAI._activeEnemies do
			if other.target == body then
				other.target = nil
			end
		end
	end
	e:_stopFiring()
	body:SetAttribute("Faction", "Crew")
	body:SetAttribute("CrewOwner", owner.UserId)
	local wasTagged = game:GetService("CollectionService"):HasTag(body, "CrewSide")
	game:GetService("CollectionService"):AddTag(body, "CrewSide") -- (the owner's shots pass through it while it fights for them)
	letGo()
	outline(body, GOLD, 0.8, T.OFFER_SECONDS)
	if e.rootPart then -- (2026-12-21 later) the offer: gold petals round the new recruit
		AnimeFX.at(e.rootPart.Position, "Offer", GOLD, 6)
	end
	sound(e.rootPart, SOUND.ding)
	task.delay(T.OFFER_SECONDS, function()
		if body.Parent and not e.destroyed then
			body:SetAttribute("Faction", faction)
			body:SetAttribute("CrewOwner", crewOwner)
			if not wasTagged then
				game:GetService("CollectionService"):RemoveTag(body, "CrewSide")
			end
			letGo()
		end
	end)
end

-- A rage on `ai` for `seconds` (Trevor's, Kiryu's Heat): an outline and anime flames (AnimeFX.aura) in `colour`, its
-- weapon's damage times `mult`, and each second the hostiles within `reach` pushed `push` studs (and dazed `daze` s). The
-- weapon goes back to its own damage after, unless its gear changed meanwhile (CrewService set the new gun's).
local function rage(EnemyAI: any, ai: any, colour: Color3, seconds: number, mult: number, reach: number, push: number,
	daze: number?)
	local root = ai.rootPart
	outline(ai.character, colour, 0.55, seconds)
	AnimeFX.aura(ai.character:FindFirstChild("UpperTorso") or root, colour, seconds)
	local weapon = ai.weapon
	local before = weapon and tonumber(weapon:GetAttribute(DAMAGE_ATTRIBUTE))
	if before then
		weapon:SetAttribute(DAMAGE_ATTRIBUTE, before * mult)
	end
	for _ = 1, seconds do
		task.wait(1)
		if ai.destroyed then
			break
		end
		for _, e in hostiles(EnemyAI, ai, root.Position, reach) do
			knock(e, root.Position, push)
			if daze then
				stun(e, daze)
			end
		end
	end
	if before and weapon.Parent and weapon:GetAttribute(DAMAGE_ATTRIBUTE) == before * mult then
		weapon:SetAttribute(DAMAGE_ATTRIBUTE, before)
	end
end

-- Tank Tina's shield: a riot shield held in front of the chest while she braces.
local function shieldOn(ai: any): BasePart?
	local torso = ai.character:FindFirstChild("UpperTorso") :: BasePart?
	if not torso then
		return nil
	end
	local shield = Instance.new("Part")
	shield.Name = "CrewShield"
	shield.Size = Vector3.new(2.8, 4, 0.3)
	shield.Color = Color3.fromRGB(40, 50, 70)
	shield.Material = Enum.Material.SmoothPlastic
	shield.Transparency = 0.2
	shield.CanCollide, shield.CanTouch, shield.Massless = false, false, true
	shield.CFrame = torso.CFrame * CFrame.new(-0.2, 0.2, -1.5)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = torso, shield
	weld.Parent = shield
	shield.Parent = ai.character
	return shield
end

-- Venom's throw: `e` lifted from the grab to over his head, then thrown at the nearest other hostile (straight ahead
-- without one) as a limp body; where it lands, the hostiles near are knocked down with it.
local function bodyThrow(EnemyAI: any, ai: any, e: any)
	local root, body = ai.rootPart, e.rootPart
	local started = os.clock()
	hold(e, T.THROW_AT + 0.3)
	body.Anchored = true
	task.spawn(function()
		task.wait(T.THROW_GRAB)
		local from = body.CFrame
		while os.clock() - started < T.THROW_AT and up(e) and not ai.destroyed do
			local rise = math.clamp((os.clock() - started - T.THROW_GRAB) / (T.THROW_TOP - T.THROW_GRAB), 0, 1)
			local over = root.CFrame * CFrame.new(0, 4.6, -0.2) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(-90), 0, 0)
			e.character:PivotTo(from:Lerp(over, 1 - (1 - rise) ^ 2)) -- (on its back across his hands)
			task.wait()
		end
		if body.Parent then
			body.Anchored = false
			body:SetNetworkOwner(nil) -- (an unanchored body goes back to automatic ownership, 2026-12-17 trap)
		end
		if ai.destroyed or not up(e) then
			return
		end
		local at = nil
		for _, other in hostiles(EnemyAI, ai, root.Position, T.LIGHT_RANGE) do
			if other ~= e and (not at or (other.rootPart.Position - root.Position).Magnitude < (at - root.Position).Magnitude) then
				at = other.rootPart.Position
			end
		end
		local way = if at then flat(at - root.Position) else flat(root.CFrame.LookVector)
		way = if way.Magnitude > 0.1 then way.Unit else flat(root.CFrame.LookVector).Unit
		sound(root, SOUND.whoosh, 0.8)
		local RagdollController = require(ReplicatedStorage.Modules.RagdollController) :: any
		RagdollController.stagger(e.character, T.THROW_DOWN, { push = way * T.THROW_SPEED + Vector3.new(0, 8, 0) })
		local last = os.clock()
		repeat
			task.wait(0.05)
		until not body.Parent or os.clock() - last > 1.5 or (os.clock() - last > 0.25 and body.AssemblyLinearVelocity.Magnitude < 25)
		if not body.Parent then
			return
		end
		local spot = body.Position
		AnimeFX.at(spot - Vector3.new(0, 1, 0), "Slam", PAIN_ORANGE, T.THROW_RADIUS * 2)
		sound(body, SOUND.slam, 1)
		for _, other in hostiles(EnemyAI, ai, spot, T.THROW_RADIUS) do
			if other ~= e then
				other.humanoid:TakeDamage(damageOf(ai) * T.KNIFE_MULT)
				RagdollController.stagger(other.character, T.THROW_DOWN * 0.6, { push = way * 18 })
			end
		end
		if up(e) then
			e.humanoid:TakeDamage(e.humanoid.MaxHealth * T.THROW_DAMAGE)
		end
	end)
end

-- Chosen's stopped shots: STOP_COUNT rounds hanging in the air before his palm; returned, one flies at each of `targets()`.
local function stoppedShots(ai: any, seconds: number, targets: () -> { any })
	local root = ai.rootPart
	local rounds = {}
	for i = 1, T.STOP_COUNT do
		local round = Instance.new("Part")
		round.Name = "StoppedShot"
		round.Massless, round.CanCollide, round.CanQuery, round.CanTouch, round.CastShadow = true, false, false, false, false
		round.Material, round.Color, round.Size = Enum.Material.Neon, BLADE_YELLOW, Vector3.new(0.16, 0.16, 0.6)
		local spread = Vector3.new(math.random(-22, 22) / 10, math.random(-8, 22) / 10, -3.2 - math.random(0, 12) / 10)
		round.CFrame = root.CFrame * CFrame.new(spread)
		local weld = Instance.new("WeldConstraint") -- (they hang before him wherever he walks)
		weld.Part0, weld.Part1, weld.Parent = root, round, round
		round.Parent = Workspace
		rounds[i] = round
		Debris:AddItem(round, seconds + 2)
	end
	AnimeFX.at(rounds[1].Position, "Decoy", CODE_GREEN, 6)
	task.delay(seconds, function()
		local struck = targets()
		for i, round in rounds do
			local e = struck[(i - 1) % math.max(#struck, 1) + 1]
			round:ClearAllChildren() -- (off him first)
			round.Anchored = true
			local to = if e and up(e) then e.rootPart.Position else round.Position + root.CFrame.LookVector * 30
			TweenService:Create(round, TweenInfo.new(0.12), { CFrame = CFrame.lookAt(to, to * 2 - round.Position) }):Play()
			tracer(round.Position, to, CODE_GREEN)
			Debris:AddItem(round, 0.14)
		end
		for _, e in struck do
			if up(e) then
				e.humanoid:TakeDamage(damageOf(ai) * T.STOP_MULT)
				AnimeFX.at(e.rootPart.Position, "Hit", CODE_GREEN, 5)
			end
		end
	end)
end

local function nearestCamera(at: Vector3): Instance?
	local best, bestD = nil, T.BLIND_RANGE
	local now = Workspace:GetServerTimeNow()
	for _, tag in CAMERA_TAGS do
		for _, cam in CollectionService:GetTagged(tag) do
			if cam:IsA("PVInstance") and (tonumber(cam:GetAttribute("BlindUntil")) or 0) <= now then
				local d = ((cam :: PVInstance):GetPivot().Position - at).Magnitude
				if d <= bestD then
					best, bestD = cam, d
				end
			end
		end
	end
	return best
end

local function robbingAt(owner: Player): string?
	local r = robbing[owner]
	return if r and os.clock() < r.untilAt then r.at else nil
end

-- ctx: { alive(member) -> ai?, news(player, text), ownerParts(player) -> (root?, humanoid?), burst(ai, colour) }
function CrewAbilities.step(owner: Player, crew: { any }, now: number, ctx: any)
	local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI) :: any
	local ownerRoot = ctx.ownerParts(owner)
	local stars = tonumber(owner:GetAttribute("WantedStars")) or 0
	local hidden = false
	for _, member in crew do
		local ai = ctx.alive(member)
		if not ai then
			continue
		end
		member.cd = member.cd or {}
		local cd, key, root = member.cd, CrewConfig.ability(member.key), ai.rootPart -- (the icons run a built one, 2026-12-07)
		local ready = now >= (cd[key] or 0)
		local cdBefore = cd[key]
		local foe = ai.target and enemyOf(EnemyAI, ai.target)
		local foeDist = foe and (foe.rootPart.Position - root.Position).Magnitude or math.huge
		if key == "Brick" then
			if ready and foe and foeDist <= T.SHOVE_RANGE then
				cd[key] = now + T.SHOVE_EVERY
				play(member, ai, "CrewShove")
				task.delay(T.SHOVE_AT, function()
					if not ai.destroyed and up(foe) then
						knock(foe, root.Position, T.SHOVE_PUSH)
						stun(foe, T.SHOVE_STUN)
						AnimeFX.at(foe.rootPart.Position, "Hit", nil, 5)
					end
				end)
			end
		elseif key == "Knuckles" then
			if member.hookedAi ~= ai then -- count its swings (EnemyAI:_tryFire moves lastShotTime on a swing)
				member.hookedAi, member.hits = ai, 0
				ai._tryFire = function(self: any, t: number)
					local before = self.lastShotTime
					EnemyAI._tryFire(self, t)
					if self.lastShotTime ~= before then
						member.swung = (member.swung or 0) + 1
					end
				end
			end
			while (member.swung or 0) > 0 do
				member.swung -= 1
				if CrewAbilities.countSwing(member) and foe and foeDist <= T.UPPERCUT_RANGE then
					play(member, ai, "CrewUppercut")
					local target = foe
					task.delay(T.UPPERCUT_AT, function()
						if not ai.destroyed and up(target) then
							target.humanoid:TakeDamage(damageOf(ai))
							stun(target, T.UPPERCUT_STUN)
							AnimeFX.at(target.rootPart.Position + Vector3.new(0, 1, 0), "Hit", nil, 5)
						end
					end)
				end
			end
		elseif key == "Echo" then
			if ready and stars >= 1 and ownerRoot then
				local chasing = {}
				for e in EnemyAI._activeEnemies do
					if up(e) and e.target == owner and e.character:GetAttribute("Faction") == "Police"
						and (e.rootPart.Position - ownerRoot.Position).Magnitude <= T.DECOY_RANGE
					then
						table.insert(chasing, e)
					end
				end
				if #chasing > 0 then
					cd[key] = now + T.DECOY_EVERY
					play(member, ai, "CrewWhistle")
					local spot = root.Position - root.CFrame.RightVector * T.DECOY_OFF -- where he points (his left)
					AnimeFX.at(spot + Vector3.new(0, 2, 0), "Decoy", Color3.fromRGB(255, 220, 120), 6) -- (2026-12-21: the noise)
					for _, e in chasing do
						e:_stopFiring()
						e.target = nil
						e.humanoid:MoveTo(spot)
						e.moveLockUntil = os.clock() + T.DECOY_SECONDS
					end
					ctx.news(owner, `{member.name} pulled the police away!`)
				end
			end
		elseif key == "Blaze" then
			if ready and foe and foeDist <= T.SMOKE_RANGE then
				cd[key] = now + T.SMOKE_EVERY
				play(member, ai, "CrewThrow")
				local at = foe.rootPart.Position
				task.delay(T.SMOKE_AT, function()
					smoke(EnemyAI, at)
				end)
			end
		elseif key == "Viper" then
			local d = foe and flat(foe.rootPart.Position - root.Position).Magnitude or 0
			if ready and foe and d >= T.DASH_MIN and d <= T.DASH_MAX then
				rayParams.FilterDescendantsInstances = { ai.character, foe.character }
				if not Workspace:Raycast(root.Position, flat(foe.rootPart.Position - root.Position), rayParams) then
					cd[key] = now + T.DASH_EVERY
					play(member, ai, "CrewDash")
					dash(ai, foe)
				end
			end
		elseif key == "TankTina" then
			if ready and stars >= 1 and ownerRoot then
				local cop, copD = nil, T.COVER_RANGE
				for e in EnemyAI._activeEnemies do
					if up(e) and e.character:GetAttribute("Faction") == "Police" and e.character:GetAttribute("WitnessRole") ~= "Guard" then
						local dd = (e.rootPart.Position - ownerRoot.Position).Magnitude
						if dd <= copD then
							cop, copD = e, dd
						end
					end
				end
				if cop then
					cd[key] = now + T.COVER_EVERY
					local dir = flat(cop.rootPart.Position - ownerRoot.Position).Unit
					ai:_stopMoving()
					ai.humanoid:MoveTo(ownerRoot.Position + dir * 3.5)
					ai.moveLockUntil = os.clock() + T.COVER_SECONDS
					local track = play(member, ai, "CrewBrace")
					if track then
						track.Looped = true
					end
					local shield = shieldOn(ai)
					local character = ai.character
					local taunt = character:GetAttribute("Taunt")
					character:SetAttribute("Taunt", CrewConfig.TAUNT_RANGE)
					AnimeFX.at(root.Position - Vector3.new(0, 2, 0), "Taunt", RAGE_RED, 6) -- (2026-12-21 later)
					task.delay(T.COVER_SECONDS, function()
						if track then
							track:Stop(0.3)
						end
						if shield then
							shield:Destroy()
						end
						if character.Parent then
							character:SetAttribute("Taunt", taunt)
						end
					end)
					ctx.news(owner, `{member.name} covers you!`)
				end
			end
		elseif key == "Ghost" then
			if ready and ai.humanoid.Health < ai.humanoid.MaxHealth * T.GHOST_BELOW then
				cd[key] = now + T.GHOST_EVERY
				ctx.burst(ai, Color3.new(1, 1, 1))
				vanish(EnemyAI, ai, T.GHOST_SECONDS)
			end
		elseif key == "Titan" then -- Trevor's rampage: the slam, then the rage
			if ready and #hostiles(EnemyAI, ai, root.Position, T.SLAM_RANGE) > 0 then
				cd[key] = now + T.RAGE_EVERY
				play(member, ai, "CrewSlam")
				ctx.news(owner, `{member.name} goes on a rampage!`)
				task.delay(T.SLAM_AT, function()
					if ai.destroyed then
						return
					end
					AnimeFX.at(root.Position - Vector3.new(0, 2, 0), "Slam", RAGE_RED, T.SLAM_RANGE * 1.6)
					for _, e in hostiles(EnemyAI, ai, root.Position, T.SLAM_RANGE) do
						e.humanoid:TakeDamage(T.SLAM_DAMAGE)
						knock(e, root.Position, T.SLAM_PUSH)
						stun(e, T.SLAM_STUN)
					end
					rage(EnemyAI, ai, RAGE_RED, T.RAGE_SECONDS, T.RAGE_MULT, T.RAGE_REACH, T.RAGE_PUSH)
				end)
			end
		elseif key == "Jester" then -- the Joker's laughing gas
			if ready and foe and foeDist <= T.GAS_RANGE then
				cd[key] = now + T.GAS_EVERY
				play(member, ai, "CrewThrow")
				sound(root, SOUND.laugh)
				local at = foe.rootPart.Position
				task.delay(T.SMOKE_AT, function()
					if not ai.destroyed then
						lob(hand(ai), at, Color3.fromRGB(110, 40, 160), Enum.Material.Metal, 0.45, function(spot)
							flash(spot, GAS, 8)
							smoke(EnemyAI, spot, GAS, T.GAS_SECONDS, T.GAS_RADIUS)
						end)
					end
				end)
				ctx.news(owner, `{member.name}: where is the smile?`)
			end
		elseif key == "Chemist" then -- Heisenberg's blue flask
			if ready and foe and foeDist <= T.FLASK_RANGE then
				cd[key] = now + T.FLASK_EVERY
				play(member, ai, "CrewThrow")
				local at = foe.rootPart.Position
				task.delay(T.FLASK_AT, function()
					if ai.destroyed then
						return
					end
					lob(hand(ai), at, METH_BLUE, Enum.Material.Glass, 0.45, function(spot)
						flash(spot, METH_BLUE, T.FLASK_RADIUS * 1.6)
						local cloud = puff(spot, METH_BLUE, 6)
						sound(cloud, SOUND.glass)
						sound(cloud, SOUND.boom, 0.5)
						for _, e in hostiles(EnemyAI, ai, spot, T.FLASK_RADIUS) do
							e.humanoid:TakeDamage(T.FLASK_DAMAGE)
							stun(e, T.FLASK_STUN)
						end
					end)
				end)
				ctx.news(owner, `{member.name}: remember the name.`)
			end
		elseif key == "TheDon" then -- an offer he can't refuse
			if ready then
				local best, bestD = nil, T.OFFER_RANGE
				for e in EnemyAI._activeEnemies do
					local body = e.character
					if up(e) and body:GetAttribute("Faction") == "Criminal" and body:GetAttribute("WitnessRole") == nil
						and ai:_hostileTo(body)
					then
						local d = (e.rootPart.Position - root.Position).Magnitude
						if d <= bestD then
							best, bestD = e, d
						end
					end
				end
				if best then
					cd[key] = now + T.OFFER_EVERY
					ctx.burst(ai, GOLD)
					offer(EnemyAI, owner, best)
					ctx.news(owner, `{member.name} made him a very good offer.`)
				end
			end
		elseif key == "BabaYaga" then -- John Wick: dash after dash
			if ready and foe and foeDist <= T.WICK_RANGE then
				local near = hostiles(EnemyAI, ai, root.Position, T.WICK_RANGE)
				table.sort(near, function(a, b)
					return (a.rootPart.Position - root.Position).Magnitude < (b.rootPart.Position - root.Position).Magnitude
				end)
				cd[key] = now + T.WICK_EVERY
				local top = Instance.new("Attachment")
				top.Position = Vector3.new(0, 1, 0)
				local bottom = Instance.new("Attachment")
				bottom.Position = Vector3.new(0, -1, 0)
				local trail = Instance.new("Trail")
				trail.Attachment0, trail.Attachment1 = top, bottom
				trail.Color = ColorSequence.new(Color3.fromRGB(25, 25, 30))
				trail.Transparency = NumberSequence.new(0.2, 1)
				trail.Lifetime = 0.3
				top.Parent, bottom.Parent, trail.Parent = root, root, root
				local span = math.min(#near, T.WICK_TARGETS) * T.WICK_GAP + 0.5
				Debris:AddItem(top, span)
				Debris:AddItem(bottom, span)
				Debris:AddItem(trail, span)
				task.spawn(function()
					for i = 1, math.min(#near, T.WICK_TARGETS) do
						local e = near[i]
						if ai.destroyed then
							return
						end
						if up(e) then
							play(member, ai, "CrewDash")
							sound(root, SOUND.whoosh, 0.6)
							dash(ai, e, e.humanoid.MaxHealth) -- "downs": a hit worth all its health
							task.wait(T.WICK_GAP)
						end
					end
				end)
				ctx.news(owner, `{member.name} is back.`)
			end
		elseif key == "BigTony" then -- Tony Montana's grenade launcher
			if ready and foe and foeDist <= T.VOLLEY_RANGE then
				cd[key] = now + T.VOLLEY_EVERY
				local target = foe
				task.spawn(function()
					for _ = 1, T.VOLLEY_SHOTS do
						if ai.destroyed then
							return
						end
						local aim = if up(target) then target.rootPart.Position else nil
						if not aim then
							local next = hostiles(EnemyAI, ai, root.Position, T.VOLLEY_RANGE)[1]
							if not next then
								return
							end
							target, aim = next, next.rootPart.Position
						end
						ai:_faceTowards(aim)
						local spot = aim + Vector3.new(math.random(-30, 30) / 10, -1.5, math.random(-30, 30) / 10)
						lob(hand(ai), spot, Color3.fromRGB(60, 75, 45), Enum.Material.Metal, 0.5, function(at)
							blast(EnemyAI, ai, at, T.VOLLEY_RADIUS, T.VOLLEY_DAMAGE, T.VOLLEY_PUSH)
						end)
						task.wait(T.VOLLEY_GAP)
					end
				end)
				ctx.news(owner, `{member.name}: meet my loud friend!`)
			end
		elseif key == "Goldie" then -- Agent 47: a ghost, and so are you
			local character = owner.Character
			if ready and stars >= 1 and ownerRoot and character then
				local seen = false
				for e in EnemyAI._activeEnemies do
					if up(e) and e.character:GetAttribute("Faction") == "Police" and e.character:GetAttribute("WitnessRole") ~= "Guard"
						and (e.target == owner or (e.rootPart.Position - ownerRoot.Position).Magnitude <= T.GHOST_RANGE)
					then
						seen = true
						if e.target == owner then
							e:_stopFiring()
							e.target = nil
						end
					end
				end
				if seen then
					cd[key] = now + T.GHOST47_EVERY
					ctx.burst(ai, Color3.new(1, 1, 1))
					sound(root, SOUND.whoosh, 0.5)
					vanish(EnemyAI, ai, T.GHOST47_SECONDS)
					fade(character, 0.6, T.GHOST47_SECONDS)
					character:SetAttribute("Ghosted", true)
					task.delay(T.GHOST47_SECONDS, function()
						if character.Parent then
							character:SetAttribute("Ghosted", nil)
						end
					end)
					ctx.news(owner, `{member.name}: you're a ghost for {T.GHOST47_SECONDS} s.`)
				end
			end
		elseif key == "TheBoss" then -- Arthur Morgan's Dead Eye
			if ready and foe and foeDist <= T.DEADEYE_RANGE then
				local eye = root.Position + Vector3.new(0, 1.5, 0)
				local marks = {}
				for _, e in hostiles(EnemyAI, ai, root.Position, T.DEADEYE_RANGE) do
					rayParams.FilterDescendantsInstances = { ai.character, e.character }
					if #marks < T.DEADEYE_MARKS and not Workspace:Raycast(eye, e.rootPart.Position - eye, rayParams) then
						table.insert(marks, e)
					end
				end
				if #marks > 0 then
					cd[key] = now + T.DEADEYE_EVERY
					sound(root, SOUND.heart, 1)
					for _, e in marks do
						outline(e.character, RAGE_RED, 0.7, T.DEADEYE_AIM + #marks * T.DEADEYE_GAP + 0.3)
						if e.rootPart then -- (2026-12-21 later) the Dead Eye mark over each target
							AnimeFX.at(e.rootPart.Position + Vector3.new(0, 1.5, 0), "DeadEye", RAGE_RED, 4)
						end
					end
					ai:_stopMoving()
					ai.moveLockUntil = os.clock() + T.DEADEYE_AIM + #marks * T.DEADEYE_GAP
					local fireSound = ai.weapon and ai.weapon:FindFirstChildWhichIsA("Sound", true)
					task.delay(T.DEADEYE_AIM, function()
						for _, e in marks do
							if ai.destroyed then
								return
							end
							if up(e) then
								ai:_faceTowards(e.rootPart.Position)
								tracer(hand(ai), e.rootPart.Position, Color3.fromRGB(255, 90, 60))
								if fireSound then
									sound(root, (fireSound :: Sound).SoundId, 0.8)
								end
								e.humanoid:TakeDamage(damageOf(ai) * T.DEADEYE_MULT) -- every shot hits
								AnimeFX.at(e.rootPart.Position, "Hit", RAGE_RED, 4)
							end
							task.wait(T.DEADEYE_GAP)
						end
					end)
					ctx.news(owner, `{member.name}: Dead Eye.`)
				end
			end
		elseif key == "Dragon" then -- Kiryu Kazuma's Heat
			if ready and foe and foeDist <= T.HEAT_RANGE then
				cd[key] = now + T.HEAT_EVERY
				play(member, ai, "CrewUppercut")
				local target = foe
				task.delay(T.UPPERCUT_AT, function()
					if not ai.destroyed and up(target) then
						target.humanoid:TakeDamage(damageOf(ai) * T.HEAT_OPENER)
						AnimeFX.at(target.rootPart.Position + Vector3.new(0, 1, 0), "Hit", DRAGON_BLUE, 8)
						knock(target, root.Position, T.HEAT_PUSH)
						stun(target, T.HEAT_STUN * 2)
					end
				end)
				flash(root.Position, DRAGON_BLUE, 12)
				AnimeFX.at(root.Position, "DragonRise", DRAGON_BLUE, 6) -- (2026-12-21 later: the dragon flare)
				sound(root, SOUND.whoosh, 0.7)
				-- half of every hit while it lasts given back (HealthChanged fires again for the refund: equal, so passed)
				local humanoid = ai.humanoid
				local last = humanoid.Health
				local guard = humanoid.HealthChanged:Connect(function(health: number)
					if health < last and health > 0 then
						last = health + (last - health) * T.HEAT_GUARD
						humanoid.Health = last
					else
						last = health
					end
				end)
				task.spawn(function()
					rage(EnemyAI, ai, DRAGON_BLUE, T.HEAT_SECONDS, T.HEAT_MULT, T.HEAT_REACH,
						T.HEAT_PUSH, T.HEAT_STUN)
					guard:Disconnect()
				end)
				ctx.news(owner, `{member.name}: the dragon wakes.`)
			end
		elseif key == "Phantom" then -- Lupin III's calling card
			if ready and foe and foeDist <= T.CARD_RANGE then
				cd[key] = now + T.CARD_EVERY
				local at = root.Position
				AnimeFX.at(at, "Card", CARD_WHITE, 10)
				sound(root, SOUND.whoosh, 0.7)
				local stolen = 0
				for _, e in hostiles(EnemyAI, ai, at, T.CARD_RADIUS) do
					stun(e, T.CARD_STUN)
					if e.character:GetAttribute("Faction") == "Criminal" and stolen < T.CARD_CASH * T.CARD_MAX then
						stolen += T.CARD_CASH -- (a gang member's; police only dazed)
					end
				end
				local stats = owner:FindFirstChild("leaderstats")
				local cash = stats and stats:FindFirstChild("Cash")
				if stolen > 0 and cash and cash:IsA("ValueBase") then
					(cash :: any).Value += stolen
				end
				vanish(EnemyAI, ai, T.CARD_HIDE)
				local target = foe
				task.delay(T.CARD_HIDE * 0.6, function()
					if not ai.destroyed and up(target) then
						play(member, ai, "CrewDash")
						dash(ai, target)
					end
				end)
				ctx.news(owner, if stolen > 0 then `{member.name} left his calling card: {stolen} cash lifted.`
					else `{member.name} left his calling card.`)
			end
		elseif key == "Katana" then -- the whirlwind
			if ready and foe and foeDist <= T.SPIN_RANGE then
				cd[key] = now + T.SPIN_EVERY
				ai:_stopMoving()
				ai.moveLockUntil = os.clock() + 1.2
				play(member, ai, "CrewSpin")
				for i, at in T.SPIN_AT do
					task.delay(at, function()
						if ai.destroyed then
							return
						end
						sound(root, SOUND.whoosh, 0.7)
						AnimeFX.at(root.Position, "SpinRing", BLADE_YELLOW, T.SPIN_RADIUS)
						for _, e in hostiles(EnemyAI, ai, root.Position, T.SPIN_RADIUS) do
							e.humanoid:TakeDamage(damageOf(ai) * T.SPIN_MULT)
							AnimeFX.at(e.rootPart.Position, "Slash", BLADE_YELLOW, 6)
							if i == #T.SPIN_AT then
								knock(e, root.Position, T.SPIN_PUSH)
								stun(e, T.SPIN_STUN)
							end
						end
					end)
				end
				ctx.news(owner, `{member.name} crosses names off her list.`)
			end
		elseif key == "Chosen" then -- the bullet stop
			if ready and foe and foeDist <= T.STOP_RANGE then
				cd[key] = now + T.STOP_EVERY
				ai:_stopMoving()
				ai.moveLockUntil = os.clock() + 1.4
				ai:_faceTowards(foe.rootPart.Position)
				play(member, ai, "CrewStopBullets")
				local field = Instance.new("ForceField") -- (no shot hurts him while it lasts)
				field.Visible = false
				field.Parent = ai.character
				Debris:AddItem(field, T.STOP_AT + T.STOP_SECONDS)
				task.delay(T.STOP_AT, function()
					if ai.destroyed then
						return
					end
					sound(root, SOUND.heart, 1)
					outline(ai.character, CODE_GREEN, 0.75, T.STOP_SECONDS)
					stoppedShots(ai, T.STOP_SECONDS, function()
						if ai.destroyed then
							return {}
						end
						local out = hostiles(EnemyAI, ai, root.Position, T.STOP_RANGE)
						sound(root, SOUND.whoosh, 0.8)
						return table.move(out, 1, math.min(#out, T.STOP_TARGETS), 1, {})
					end)
				end)
				ctx.news(owner, `{member.name} stopped their shots.`)
			end
		elseif key == "Fifth" then -- the knife storm
			if ready and foe and foeDist <= T.KNIFE_RANGE then
				cd[key] = now + T.KNIFE_EVERY
				ai:_faceTowards(foe.rootPart.Position)
				play(member, ai, "CrewKnives")
				task.delay(T.KNIFE_AT, function()
					if ai.destroyed then
						return
					end
					local near = hostiles(EnemyAI, ai, root.Position, T.KNIFE_RANGE)
					table.sort(near, function(a, b)
						return (a.rootPart.Position - root.Position).Magnitude < (b.rootPart.Position - root.Position).Magnitude
					end)
					AnimeFX.at(root.Position, "SwingArc", MASK_WHITE, 9)
					sound(root, SOUND.whoosh, 0.9)
					for i = 1, math.min(#near, T.KNIFE_COUNT) do
						local e = near[i]
						local from, to = hand(ai), e.rootPart.Position
						tracer(from, to, MASK_WHITE)
						task.delay((to - from).Magnitude / 200, function()
							if up(e) and not ai.destroyed then
								e.humanoid:TakeDamage(damageOf(ai) * T.KNIFE_MULT)
								AnimeFX.at(e.rootPart.Position, "Slash", MASK_WHITE, 7)
								sound(e.rootPart, SOUND.clang, 0.4)
								stun(e, 0.8)
							end
						end)
					end
				end)
				ctx.news(owner, `{member.name}: remember this evening.`)
			end
		elseif key == "Host" then -- red light
			if ready and foe and foeDist <= T.LIGHT_RANGE then
				cd[key] = now + T.LIGHT_EVERY
				ai:_faceTowards(foe.rootPart.Position)
				play(member, ai, "CrewRedLight")
				task.delay(T.LIGHT_AT, function()
					if ai.destroyed then
						return
					end
					sound(root, SOUND.buzzer, 0.7)
					AnimeFX.at(root.Position - Vector3.new(0, 2, 0), "RobberyStart", LIGHT_RED, T.LIGHT_RANGE * 0.4)
					for _, e in hostiles(EnemyAI, ai, root.Position, T.LIGHT_RANGE) do
						hold(e, T.LIGHT_SECONDS)
						outline(e.character, LIGHT_RED, 0.5, T.LIGHT_SECONDS)
					end
				end)
				ctx.news(owner, `{member.name}: red light.`)
			end
		elseif key == "Venom" then -- the body throw
			if ready and foe and foeDist <= T.THROW_RANGE and not foe.rootPart.Anchored then
				cd[key] = now + T.THROW_EVERY
				ai:_stopMoving()
				ai.moveLockUntil = os.clock() + 1.5
				ai:_faceTowards(foe.rootPart.Position)
				play(member, ai, "CrewBodyThrow")
				bodyThrow(EnemyAI, ai, foe)
				ctx.news(owner, `{member.name} threw one of them.`)
			end
		elseif key == "Bonnie" then -- hands up
			if ready and foe and foeDist <= T.HANDS_RANGE then
				cd[key] = now + T.HANDS_EVERY
				ai:_faceTowards(foe.rootPart.Position)
				play(member, ai, "CrewStickUp")
				local ahead = flat(foe.rootPart.Position - root.Position)
				task.delay(T.HANDS_AT, function()
					if ai.destroyed then
						return
					end
					sound(root, SOUND.clang, 0.6)
					AnimeFX.at(root.Position + ahead.Unit * 3, "ShockCone", STICKUP_TEAL, 8)
					for _, e in hostiles(EnemyAI, ai, root.Position, T.HANDS_RANGE) do
						local way = flat(e.rootPart.Position - root.Position)
						if way.Magnitude < 4 or way.Unit:Dot(ahead.Unit) > T.HANDS_CONE then
							hold(e, T.HANDS_SECONDS, "HandsUp")
							AnimeFX.at(e.rootPart.Position + Vector3.new(0, 2.5, 0), "Stun", STICKUP_TEAL, 4)
						end
					end
				end)
				ctx.news(owner, `{member.name}: hands up, all of you!`)
			end
		elseif key == "Thorn" then -- Poison Ivy's bloom
			if ready then
				local healer = CrewConfig.HEALERS.Thorn
				local hurt = {}
				for _, other in crew do
					local otherAi = ctx.alive(other)
					if otherAi and (otherAi.rootPart.Position - root.Position).Magnitude <= healer.range then
						table.insert(hurt, otherAi)
					end
				end
				local low = false
				for _, otherAi in hurt do
					low = low or otherAi.humanoid.Health < otherAi.humanoid.MaxHealth * T.BLOOM_BELOW
				end
				local near = hostiles(EnemyAI, ai, root.Position, T.BLOOM_RADIUS)
				if low or #near > 0 then
					cd[key] = now + T.BLOOM_EVERY
					AnimeFX.at(root.Position - Vector3.new(0, 1, 0), "Bloom", IVY_GREEN, T.BLOOM_RADIUS * 2)
					for _, otherAi in hurt do
						local humanoid = otherAi.humanoid
						humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * T.BLOOM_HEAL)
						ctx.burst(otherAi, IVY_GREEN)
					end
					for _, e in near do
						stun(e, T.BLOOM_ROOT)
					end
					ctx.news(owner, `{member.name}: let it bloom.`)
				end
			end
		elseif key == "Glitch" then
			if ready and ownerRoot and robbingAt(owner) then
				local cam = nearestCamera(ownerRoot.Position)
				if cam then
					cd[key] = now + T.BLIND_EVERY
					cam:SetAttribute("BlindUntil", Workspace:GetServerTimeNow() + T.BLIND_SECONDS)
					AnimeFX.at(cam:GetPivot().Position, "CameraJam", nil, 4) -- (2026-12-21: static and a red X on the camera)
					ctx.news(owner, `{member.name} blinded a camera for {T.BLIND_SECONDS} s.`)
				end
			end
		elseif key == "Professor" then
			if ownerRoot then
				local at = if robbingAt(owner) == "NewsStation" then "NewsStation" else nil
				local vault = Workspace:FindFirstChild("BankVault")
				if not at and vault and vault:IsA("PVInstance")
					and (vault:GetPivot().Position - ownerRoot.Position).Magnitude <= T.VAULT_RANGE
				then
					at = "Bank"
				end
				local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents) :: any
				local getCode = at and HeistEvents.codes[at]
				if getCode and now >= (cd[at] or 0) then
					local ok, code = pcall(getCode)
					if ok and code then
						cd[at] = now + T.CODE_EVERY
						ctx.news(owner, `{member.name}: the safe code is {code}.`)
					end
				end
			end
		elseif key == "Whisper" then
			local character = owner.Character
			if ownerRoot and character and character:GetAttribute("Stealth") ~= nil
				and (root.Position - ownerRoot.Position).Magnitude <= T.WHISPER_RANGE
			then
				hidden = true
			end
		end
		if cd[key] ~= cdBefore and (cd[key] or 0) > now then -- it just used its ability: the grin (Crew.Faces, 2026-12-08)
			ai.character:SetAttribute("AbilityAt", Workspace:GetServerTimeNow())
			-- and when it is ready again, for the HUD strip (2026-12-10, StarterPlayerScripts.CrewStrip)
			ai.character:SetAttribute("AbilityReadyAt", Workspace:GetServerTimeNow() + (cd[key] - now))
		end
	end
	local character = owner.Character
	if character and character:GetAttribute("Ghosted") then -- Agent 47's ghost
		hidden = true
	end
	if owner:GetAttribute("CameraHidden") ~= (hidden or nil) then
		owner:SetAttribute("CameraHidden", hidden or nil)
	end
end

-- ===== Legendary signature hits (2026-12-09) =====
-- Developer: "for legendary characters, they have their own special damages for the weapons they use"; picker
-- "Signature effect each": every hit a Legendary lands pops a number in its colour for its owner; every SIG_EVERY-th
-- hit on one target is its signature: the label, a bonus on that hit, its themed VFX and its effect (stun: dazed;
-- push: thrown back; splash: the hostiles round the target hurt too). Bloodless, like all of CrimeLife's hits.
-- ShotResolver.hitHook calls signatureHit before the damage lands, so the bonus is in the hit (a kill is credited).
CrewAbilities.SIG_EVERY = 3
CrewAbilities.SIG_POP_GAP = 0.25 -- s: a plain hit pops at most this often per legend (Tony's bursts)
CrewAbilities.SIGNATURE = {
	TheBoss = { label = "DEAD EYE", colour = RAGE_RED, fx = "Hit", bonus = 0.6 }, -- Arthur Morgan's revolver
	Goldie = { label = "SILENT", colour = Color3.fromRGB(235, 235, 245), fx = "Slash", bonus = 1 }, -- Agent 47
	Titan = { label = "RAMPAGE", colour = Color3.fromRGB(255, 130, 30), fx = "Slam", bonus = 0.3, push = 6 }, -- Trevor
	Jester = { label = "HA HA HA", colour = GAS, fx = "Smoke", bonus = 0.2, stun = 1.5 }, -- the Joker's laughing gas
	Chemist = { label = "99.1%", colour = METH_BLUE, fx = "Flash", bonus = 0.5, stun = 1 }, -- Heisenberg's blue
	TheDon = { label = "AN OFFER", colour = GOLD, fx = "Sparkles", bonus = 0.4, stun = 0.8 }, -- Don Corleone
	BabaYaga = { label = "CANDLE OUT", colour = Color3.fromRGB(255, 215, 0), fx = "Hit", bonus = 1 }, -- John Wick
	BigTony = { label = "HELLO", colour = Color3.fromRGB(255, 90, 40), fx = "Blast", bonus = 0.3, splash = 8 }, -- Tony
	Dragon = { label = "DRAGON", colour = DRAGON_BLUE, fx = "Hit", bonus = 0.5, push = 5 }, -- Kiryu's fists
	Phantom = { label = "CALLING CARD", colour = CARD_WHITE, fx = "Card", bonus = 0.3, stun = 1 }, -- Lupin's Walther
	Katana = { label = "OFF THE LIST", colour = BLADE_YELLOW, fx = "Slash", bonus = 0.5 },
	Chosen = { label = "REWRITTEN", colour = CODE_GREEN, fx = "Flash", bonus = 0.4, stun = 0.8 },
	Fifth = { label = "CURTAIN", colour = MASK_WHITE, fx = "Slash", bonus = 0.7 },
	Host = { label = "ELIMINATED", colour = LIGHT_RED, fx = "Hit", bonus = 0.6 },
	Venom = { label = "BROKEN", colour = PAIN_ORANGE, fx = "Slam", bonus = 0.5, push = 6 },
	Bonnie = { label = "STICK UP", colour = STICKUP_TEAL, fx = "Hit", bonus = 0.4, stun = 0.8 },
} :: { [string]: { label: string, colour: Color3, fx: string, bonus: number, stun: number?, push: number?,
	splash: number? } }
local sigHits: { [Model]: { [Humanoid]: number } } = setmetatable({}, { __mode = "k" }) :: any
local sigPopAt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

-- The damage multiplier for a hit by `shooter` on `humanoid` (1 for anyone but a Legendary crew member), with its pop,
-- VFX and effect. `damage` is the hit before the bonus; `at` where it landed.
function CrewAbilities.signatureHit(shooter: Instance, humanoid: Humanoid, damage: number, at: Vector3): number
	if not shooter:IsA("Model") then
		return 1
	end
	local key = shooter:GetAttribute("CrewKey")
	local sig = typeof(key) == "string" and CrewAbilities.SIGNATURE[key]
	if not sig then
		return 1
	end
	local counts = sigHits[shooter] or setmetatable({}, { __mode = "k" }) :: any
	sigHits[shooter] = counts
	counts[humanoid] = (counts[humanoid] or 0) + 1
	local proc = counts[humanoid] % CrewAbilities.SIG_EVERY == 0
	local mult = if proc then 1 + sig.bonus else 1
	local owner = game:GetService("Players"):GetPlayerByUserId(tonumber(shooter:GetAttribute("CrewOwner")) or 0)
	local now = os.clock()
	if owner and (proc or now - (sigPopAt[shooter] or 0) >= CrewAbilities.SIG_POP_GAP) then
		sigPopAt[shooter] = now
		ReplicatedStorage.Blaster.Remotes.DamageIndicator:FireClient(owner, humanoid, math.round(damage * mult), proc,
			if proc then sig.label else nil, sig.colour)
	end
	if not proc then
		return mult
	end
	AnimeFX.at(at, sig.fx, sig.colour, if sig.fx == "Blast" then 9 else 6)
	local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI) :: any
	local victim = enemyOf(EnemyAI, humanoid.Parent)
	if victim and sig.stun then
		stun(victim, sig.stun)
	end
	if victim and sig.push then
		knock(victim, shooter:GetPivot().Position, sig.push)
	end
	local ai = sig.splash and enemyOf(EnemyAI, shooter)
	if ai then
		for _, e in hostiles(EnemyAI, ai, at, sig.splash :: number) do
			if e.humanoid ~= humanoid then
				e.humanoid:TakeDamage(damage * 0.4)
				knock(e, at, 3)
			end
		end
	end
	return mult
end

function CrewAbilities.start()
	local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
	ShotResolver.hitHook = CrewAbilities.signatureHit
	local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents) :: any
	HeistEvents.connect(function(kind: string, location: string, player: Player)
		if kind == "started" or kind == "bag" then
			robbing[player] = { at = location, untilAt = os.clock() + T.ROB_MEMORY }
		elseif kind == "banked" then
			robbing[player] = nil
		end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player: Player)
		robbing[player] = nil
	end)
end

return CrewAbilities

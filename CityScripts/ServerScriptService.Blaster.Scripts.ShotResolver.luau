-- The one place a shot is resolved on the server.
--
-- Everything that decides what a shot actually does lives here: deterministic spread-ray derivation
-- from an origin and a seed, the occlusion cast, target validation, headshot detection, damage
-- application, the Tagged/Eliminated events, the damage indicator, the physics impulse, and the
-- ReplicateShot broadcast.
--
-- Two callers share it:
--   * ServerScriptService.Blaster.Scripts.Blaster -- the Shoot RemoteEvent handler. It validates the
--     player, timing, ammo and state first (anti-cheat), then hands the shot over along with the
--     humanoids the client claims it hit.
--   * ServerScriptService.Enemy.Scripts.EnemyAI -- an AI enemy. It calls in directly, with no
--     RemoteEvent: there is no client to round-trip with and no latency to hide, so the server
--     resolves the shot synchronously from the enemy's real muzzle position.
--
-- The difference between the two is exactly one thing: whether the caller supplies client-claimed
-- hits (see `claimedTags`). Range, spread, damage, headshot multiplier, occlusion rules, ammo
-- accounting and replication are identical for both, which is the point -- rebalancing or fixing
-- any of it moves the player and the AI together.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Blaster.Constants)
local Combat = require(ReplicatedStorage.Enemy.Combat)
local ENEMY_TAG = require(ReplicatedStorage.Enemy.Constants).ENEMY_TAG
local HitReaction = require(game:GetService("ServerScriptService").Enemy.Scripts.HitReaction)
-- Wounds, limb hurt and cut limbs on NPCs (2026-12-17, realistic injuries): every ray's hit and every blast
local Injuries = require(game:GetService("ServerScriptService").Enemy.Scripts.Injuries)
local MeleeMoves = require(script.Parent.MeleeMoves)
local DriveByServer = require(game:GetService("ServerScriptService"):WaitForChild("Vehicles"):WaitForChild("DriveByServer"))
local WorldBlast = require(game:GetService("ServerScriptService").Vehicles:WaitForChild("WorldBlast"))
local CombatAudio = require(ReplicatedStorage.Combat.CombatAudio) -- (the clash and explosion cues, 2026-12-17 later)
local castRays = require(ReplicatedStorage.Blaster.Utility.castRays)
local canDamageHumanoid = require(ReplicatedStorage.Blaster.Utility.canDamageHumanoid)
local findOwningHumanoid = require(ReplicatedStorage.Blaster.Utility.findOwningHumanoid)
local getRayDirections = require(ReplicatedStorage.Blaster.Utility.getRayDirections)
local stanceSpread = require(ReplicatedStorage.Blaster.Utility.stanceSpread)
local validateTag = require(script.validateTag)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController)
-- Cars take gunfire (2026-12-02): a ray that ends on a car's body hurts the car (CarHealth requires this module lazily)
local CarHealth = require(ServerScriptService.Vehicles.CarHealth)
-- Described deaths (2026-12-03): each damage path notes what is about to hit a body, for the death screen
local DeathCause = require(ServerScriptService.Wanted.DeathCause)

local remotes = ReplicatedStorage.Blaster.Remotes
local replicateShotRemote = remotes.ReplicateShot
local damageIndicatorRemote = remotes.DamageIndicator

local events = ServerScriptService.Blaster.Events
local taggedEvent = events.Tagged
local eliminatedEvent = events.Eliminated
-- Damaged(attacker: Player, humanoid, amount): fired beside Tagged where a PLAYER's hit or blast applies
-- damage, never for an NPC shooter and never per bleed tick (the cut that started the bleed already
-- counted; a bleed kill still fires Eliminated). WantedService listens (police and wanted, 2026-11-17).
local damagedEvent = events.Damaged
-- Shot(shooter: Player | Model, origin: Vector3, impacts: { Vector3 }): every gunshot resolved (never a melee swing), with
-- where its rays ended. Civilians scatter from it, jump back from a landing by them, and one phones a player's shooting
-- in (Civilians.CivilianService, 2026-12-03).
local shotEvent = events:FindFirstChild("Shot") :: BindableEvent?

local DAMAGE_INDICATOR_WINDOW = 3
local HEADSHOT_DAMAGE_MULTIPLIER = 2
local HEADSHOT_PART_NAME = "Head"
-- A backstab is the attacker standing within this angle of directly behind the target.
local BACKSTAB_MAX_ANGLE = math.rad(60)
-- The hit point has to sit within the upper torso's HEIGHT (plus BACKSTAB_TOLERANCE) on its rear side.
-- Only height is limited, and tightly -- measured on every enemy template hit from behind: a head hit
-- lands at y 1.25 against the torso's 0.85 half-height, and one shared padding of the ray radius (0.75)
-- let it count. Depth and width are left open because the ray strikes whatever the target wears or
-- carries first, all of which belongs to the target: back gear up to 1.11 studs out (a Smuggler's duffel
-- bag, a Bandit's own Mossberg), and from 45 degrees behind, the back of the arm (6 of 9 templates).
-- "From behind" itself is the attacker-angle check below, not the hit point.
local BACKSTAB_TOLERANCE = 0.15
-- Spherecast radius for the line-of-sight check. Small but non-zero; a zero-radius spherecast is
-- not a meaningful query.
local LINE_OF_SIGHT_RADIUS = 0.1
-- How far past a blocking ally the line-of-sight query restarts. Wide enough to clear a torso in one
-- step so a tight crowd does not need many iterations.
local LINE_OF_SIGHT_ALLY_STEP = 2.5
-- Bounded so a pathological pile-up cannot spin: eight allies deep is already far more than a crowd
-- that can physically fit between a shooter and its target at melee range.
local LINE_OF_SIGHT_MAX_ALLY_SKIPS = 8
-- How long to wait for the ragdoll before giving up on a kill fling.
local FLING_RAGDOLL_WAIT = 0.5
-- Upward share of the fling, which turns a shove along the floor into an arc.
local FLING_UPWARD_RATIO = 0.35

-- Sends a corpse flying, for weapons that declare knockbackOnKill.
--
-- Two things make this different from the ordinary knockback above, and both were measured rather
-- than assumed:
--
-- 1. It has to WAIT for the ragdoll. RagdollController zeroes every part's velocity as it hands the
--    body to physics, and that happens a frame AFTER the humanoid dies -- so an impulse applied
--    inline, in the same call that dealt the fatal damage, is wiped before it moves anything.
--    Measured inline: 152.6 studs/s on the frame of the shot, 3.3 on the next, 1.76 studs travelled.
-- 2. It pushes EVERY part, not just the root. A ragdolled rig is fourteen separate assemblies held
--    by BallSocketConstraints; pushing the root alone leaves the other thirteen to drag it to a
--    halt. Measured: a 155 studs/s push on the root alone moved the body 1.95 studs.
--
-- With both, the response is steep -- 30 studs/s travels ~13 studs, 38 travels ~19, 45 travels ~24,
-- 100 travels ~108 -- so knockbackForce is a sensitive dial for these weapons, not a linear one.
-- Every killing shot knocks the body back from the part it hit (2026-11-20, developer: "if the enemy dies from a
-- headshot, their head gets first impact and the whole body knocks back"). Strength (2026-11-20 night, developer: "it
-- wasn't that noticeable ... Like OBT"; picker "OBT's numbers"): OBT's death fling, KILL_PUSH_MIN + KILL_PUSH_RANGE x
-- clamp(blow / MaxHealth x 2, 0, 1) studs/s, the blow being the health the target had when this shot first hit it (a
-- shotgun's whole volley counts, not only its last pellet): a finishing tap 20, a blow of half its health or more 80,
-- about 8 to 70 studs of travel (the table above). A weapon's killPush attribute wins.
local KILL_PUSH_MIN = 20
local KILL_PUSH_RANGE = 60
local HIT_PART_LEAD = 1.6 -- the hit part moves first at this share of the push, dragging the body after it
local BODY_SHARE = 1 -- the rest of the body: the full push, as OBT
local HIT_SPIN = 0.06 -- torso spin from an off-centre hit: rad/s per stud of lever per stud/s of push

local function killPushFor(weapon: Tool, blow: number, maxHealth: number): number
	local override = weapon:GetAttribute("killPush")
	if typeof(override) == "number" then
		return override
	end
	return KILL_PUSH_MIN + KILL_PUSH_RANGE * math.clamp(blow / math.max(maxHealth, 1) * 2, 0, 1)
end

-- The body part a hit belongs to: an accessory (hat, hair) counts as the part it is worn on.
local function bodyPartOf(hit: Instance?, character: Instance): BasePart?
	if not (hit and hit:IsA("BasePart") and hit:IsDescendantOf(character)) then
		return nil
	end
	if hit:FindFirstAncestorOfClass("Accessory") then
		local weld = hit:FindFirstChildWhichIsA("JointInstance")
		local other = weld and (if (weld :: any).Part0 == hit then (weld :: any).Part1 else (weld :: any).Part0)
		return if other and other:IsA("BasePart") then other else character:FindFirstChild("Head") :: BasePart?
	end
	return hit
end

local function flingRagdoll(taggedHumanoid: Humanoid, direction: Vector3, speed: number, hitPart: BasePart?, hitPosition: Vector3?)
	local character = taggedHumanoid.Parent
	if not character or not character:IsA("Model") then
		return
	end

	task.spawn(function()
		local deadline = os.clock() + FLING_RAGDOLL_WAIT
		while os.clock() < deadline and not RagdollController.isRagdolled(character) do
			RunService.Heartbeat:Wait()
		end
		-- One more frame, so the ragdoll's own zeroing pass is definitely behind us.
		RunService.Heartbeat:Wait()
		if not character.Parent then
			return
		end

		local velocity = direction * speed + Vector3.new(0, speed * FLING_UPWARD_RATIO, 0)
		-- a player's body is their own client's physics: it throws itself (RagdollController.push, 2026-12-17)
		if Players:GetPlayerFromCharacter(character) then
			RagdollController.push(character, velocity)
			return
		end
		for _, descendant in character:GetDescendants() do
			-- A carried weapon is welded to the hand and follows the arm on its own; pushing it
			-- separately only fights that weld.
			if descendant:IsA("BasePart") and not descendant:FindFirstAncestorOfClass("Tool")
				and not CollectionService:HasTag(descendant, "SeveredLimb") then -- (a cut limb keeps its own throw, Injuries)
				-- With a hit part, it leads and the body follows (each ragdoll part is its own assembly).
				descendant.AssemblyLinearVelocity = if not hitPart then velocity
					elseif descendant == hitPart then velocity * HIT_PART_LEAD
					else velocity * BODY_SHARE
			end
		end
		-- An off-centre hit turns the body: a head shot tips it backwards, a shoulder shot twists it.
		local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		if hitPart and hitPosition and torso and torso:IsA("BasePart") then
			torso.AssemblyAngularVelocity += (hitPosition - torso.Position):Cross(direction * speed) * HIT_SPIN
		end
	end)
end

-- A player's crew picks them up (2026-12-10, Crew.PlayerRevive): every hit's damage goes through its absorb first.
local reviveModule: any = nil
local function revive(): any
	if not reviveModule then
		reviveModule = require(game:GetService("ServerScriptService").Crew.PlayerRevive)
	end
	return reviveModule
end

local ShotResolver = {}
-- (shooter, humanoid, damage, at) -> the hit's damage multiplier, for an NPC shooter: Crew.CrewAbilities sets it
ShotResolver.hitHook = nil :: ((Instance, Humanoid, number, Vector3) -> number)?

-- The server's crouch (Movement.Scripts.Stealth), looked up once; nil where the place has no Stealth.
local stealthModule: any = nil
local function getStealth(): any
	if stealthModule == nil then
		local movement = game:GetService("ServerScriptService"):FindFirstChild("Movement")
		local found = movement and movement:FindFirstChild("Stealth", true)
		stealthModule = if found and found:IsA("ModuleScript") then require(found) else false
	end
	return stealthModule or nil
end

-- A shot to resolve.
--   shooter      the Player firing, or an enemy character Model. Decides team rules (an enemy has
--                no team and is hostile to every player) and whose character the rays ignore.
--   weapon       the Tool carrying the weapon config attributes (damage/spread/range/rayRadius/
--                raysPerShot/_ammo) and the Handle/Sounds/MuzzleAttachment used for replication.
--                An enemy carries a real clone of the player's Tool, so the config is the same one.
--   origin       muzzle/aim origin. Position is where rays start, LookVector is the aim direction.
--   seed         seed for the spread pattern. The player path passes the client's timestamp so the
--                server reproduces the client's spread exactly; the AI passes server time.
--   claimedTags  humanoids the client reported hitting, keyed by ray index as a string. Present
--                only on the player path. When nil, hits are resolved from the server's own cast.
export type ShotRequest = {
	shooter: Player | Model,
	weapon: Tool,
	origin: CFrame,
	seed: number,
	claimedTags: { [string]: Humanoid }?,
	-- Melee combos and heavy swings (combat depth, 2026-11-20): a player swing's multiplier, and a heavy staggers.
	damageMultiplier: number?,
	heavy: boolean?,
}

export type ShotHit = {
	humanoid: Humanoid,
	damage: number,
	isHeadshot: boolean,
}

export type ShotResult = {
	rayResults: { castRays.RayResult },
	hits: { ShotHit },
}

-- Whether an instance belongs to a character (anything with a Humanoid), alive or dead, including
-- anything a character is carrying. Used to keep the prop impulse away from bodies; see the note at
-- the impulse loop.
--
-- The whole ancestry is walked rather than stopping at the first Model ancestor. A weapon's visible
-- parts sit inside the Tool's own inner Model, so a first-Model-only test found no Humanoid there
-- and declared them props: a single shot into a corpse's gun then flung the body by the rigid grip
-- holding it, measured at 523 studs/s peak and the corpse thrown 627 studs. Only the Tool's Handle,
-- which happens to be a direct child of the Tool, was ever protected.
local function isCharacterPart(instance: Instance?): boolean
	local current: Instance? = instance
	while current do
		if current:IsA("Model") and current:FindFirstChildOfClass("Humanoid") then
			return true
		end
		current = current.Parent
	end
	return false
end

-- Accumulates damage a player deals to a given humanoid within a rolling window, so rapid multi-hits
-- (e.g. automatic weapons) combine into a single indicator instead of spamming the client.
local activeIndicators = {}

-- Whether a hit lands on the BACK of the target's upper torso with the attacker behind them.
--
-- Decided from geometry, not from the struck part's name: HumanoidRootPart is queryable and fills the
-- same box as the upper torso (1.0 vs 1.004 studs deep on these rigs), and anything worn on the back
-- can take the ray first. So the hit point has to fall in the upper torso's band on its rear side (+Z --
-- a part faces -Z; see the constants above for how far), and the attacker has to stand within
-- BACKSTAB_MAX_ANGLE of straight behind it on the ground plane.
local function isBackstab(humanoid: Humanoid, hitPosition: Vector3, attackerPosition: Vector3): boolean
	local character = humanoid.Parent
	local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	if not torso or not torso:IsA("BasePart") then
		return false
	end
	local hit = torso.CFrame:PointToObjectSpace(hitPosition)
	if math.abs(hit.Y) > torso.Size.Y / 2 + BACKSTAB_TOLERANCE then
		return false -- above or below the upper torso: the head, the hips
	end
	if hit.Z < 0 then
		return false -- front half
	end
	local toAttacker = torso.CFrame:PointToObjectSpace(attackerPosition) * Vector3.new(1, 0, 1)
	if toAttacker.Magnitude < 1e-3 then
		return false
	end
	return toAttacker.Unit.Z >= math.cos(BACKSTAB_MAX_ANGLE)
end

-- critLabel names a bonus hit ("Backstab!"); nil means a headshot when isHeadshot is set.
local function showDamageIndicator(attacker: Player, humanoid: Humanoid, damage: number, isHeadshot: boolean, critLabel: string?)
	local character = humanoid.Parent
	if not character then
		return
	end

	activeIndicators[attacker] = activeIndicators[attacker] or {}
	local playerIndicators = activeIndicators[attacker]
	local indicatorData = playerIndicators[humanoid]

	if indicatorData then
		indicatorData.totalDamage += damage
		-- A bonus hit keeps its label for the whole merged window. Otherwise the next plain hit in it --
		-- a Knife's bleed tick one second after a backstab -- relabels the running total as an ordinary
		-- number, and "Backstab! 60" read as "68" before the player could see it.
		if isHeadshot then
			indicatorData.isHeadshot, indicatorData.critLabel = true, critLabel
		end
		damageIndicatorRemote:FireClient(
			attacker,
			humanoid,
			indicatorData.totalDamage,
			indicatorData.isHeadshot,
			indicatorData.critLabel
		)

		if indicatorData.removeTask then
			task.cancel(indicatorData.removeTask)
		end
		indicatorData.removeTask = task.delay(DAMAGE_INDICATOR_WINDOW, function()
			playerIndicators[humanoid] = nil
		end)
	else
		damageIndicatorRemote:FireClient(attacker, humanoid, damage, isHeadshot, critLabel)

		playerIndicators[humanoid] = {
			totalDamage = damage,
			isHeadshot = isHeadshot,
			critLabel = critLabel,
			removeTask = task.delay(DAMAGE_INDICATOR_WINDOW, function()
				playerIndicators[humanoid] = nil
			end),
		}
	end
end

Players.PlayerRemoving:Connect(function(player: Player)
	activeIndicators[player] = nil
end)

-- ============================================================================
-- BLEED
-- ============================================================================
-- A weapon declaring bleedDuration keeps damaging what it cut after the swing has landed. The ticks
-- go through the same TakeDamage + Tagged/Eliminated path a direct hit uses, so a kill by bleeding
-- still pays cash, grants XP and counts toward a quest -- all three listen to Eliminated, and none
-- of them has to learn that bleeding exists.
-- Counted in TICKS, not against a deadline. Comparing os.clock() to an expiry loses the last tick:
-- task.wait overshoots slightly, so after five one-second waits the clock is already past a
-- five-second deadline and the fifth tick is rejected. Measured that way, a 5s bleed at 4/s dealt
-- 16 rather than 20. A count says what was intended -- five seconds of bleeding is five ticks.
local BLEED_TICK_INTERVAL = 1
local BLEED_EMITTER_NAME = "BleedingEffect"
local bloodTemplate = ReplicatedStorage.VFX:WaitForChild("BloodParticle")
local bleedTicksLeft: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any

-- Switches the wound off and clears it up. Separated because three paths end a bleed: it running
-- out, the target dying, and the target being gone entirely.
local function clearBleedEffect(taggedHumanoid: Humanoid)
	local character = taggedHumanoid.Parent
	if not character then
		return
	end
	for _, descendant in character:GetDescendants() do
		if descendant.Name == BLEED_EMITTER_NAME and descendant:IsA("ParticleEmitter") then
			descendant.Enabled = false
			-- Outlives its own last particles rather than cutting them mid-flight.
			Debris:AddItem(descendant, descendant.Lifetime.Max)
		end
	end
end

local function applyBleed(shooter: Player | Model, taggedHumanoid: Humanoid, duration: number, damagePerSecond: number, weapon: Tool)
	local alreadyBleeding = bleedTicksLeft[taggedHumanoid] ~= nil
	local expiry = os.clock() + duration
	bleedTicksLeft[taggedHumanoid] = math.max(1, math.round(duration / BLEED_TICK_INTERVAL))

	-- Mirrors StunnedUntil: a plain replicated signal, so anything that wants to SHOW bleeding can
	-- read it without this resolver knowing such a thing exists.
	local rootPart = taggedHumanoid.RootPart
	if rootPart then
		rootPart:SetAttribute("BleedingUntil", expiry)
	end

	-- The wound itself. Parented to the torso rather than the root part so it sits at chest height
	-- and follows the body through a ragdoll; parented on the SERVER so every client sees it
	-- bleeding, not just the one that landed the hit.
	local character = taggedHumanoid.Parent
	local bleedHost = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or rootPart)
	if bleedHost and bleedHost:IsA("BasePart") and not bleedHost:FindFirstChild(BLEED_EMITTER_NAME) then
		local emitter = bloodTemplate:Clone()
		emitter.Name = BLEED_EMITTER_NAME
		emitter.Enabled = true
		CollectionService:AddTag(emitter, "Gore") -- (purple since 2026-12-17; hidden with Gore off, GoreClient)
		emitter.Parent = bleedHost
	end

	-- A second cut refreshes the clock rather than starting a second loop. A melee swing resolves
	-- several rays against the same target, so without this one swing would start six loops and
	-- tick six times a second -- a stacking damage bug wearing a longer bleed's clothes.
	if alreadyBleeding then
		return
	end

	task.spawn(function()
		while true do
			task.wait(BLEED_TICK_INTERVAL)
			local ticksLeft = bleedTicksLeft[taggedHumanoid]
			if not ticksLeft or ticksLeft <= 0 then
				break
			end
			bleedTicksLeft[taggedHumanoid] = ticksLeft - 1
			if not taggedHumanoid.Parent or taggedHumanoid.Health <= 0 then
				break
			end

			DeathCause.note(taggedHumanoid, "bleed", shooter)
			taggedHumanoid:TakeDamage(revive().absorb(taggedHumanoid, damagePerSecond))
			taggedEvent:Fire(shooter, taggedHumanoid, damagePerSecond)
			-- Each tick shows the same floating number a direct hit does, so the player can see the
			-- bleed working rather than watching a health bar drop for no visible reason. Never a
			-- headshot: a bleed does not land anywhere in particular.
			if shooter:IsA("Player") then
				showDamageIndicator(shooter :: Player, taggedHumanoid, math.floor(damagePerSecond), false)
			end
			if taggedHumanoid.Health <= 0 then
				-- Weapon name threaded through so a kill-by-bleed still credits SpraypaintService's
				-- per-weapon balance -- the direct-hit site below fires the same fourth argument.
				eliminatedEvent:Fire(shooter, taggedHumanoid, damagePerSecond, weapon.Name)
				break
			end
		end

		bleedTicksLeft[taggedHumanoid] = nil
		clearBleedEffect(taggedHumanoid)
		local root = taggedHumanoid.RootPart
		if root then
			root:SetAttribute("BleedingUntil", nil)
		end
	end)
end

-- Is `targetHumanoid` visible from `fromPosition`, i.e. would a shot reach it?
--
-- Built on the same castRays occlusion query the resolver uses, and shared with the AI's detection
-- and attack gating so "can I see you" and "can I shoot you" cannot disagree. A wall counts as
-- blocking; an ally standing in front does not (see the loop below).
function ShotResolver.hasLineOfSight(shooter: Player | Model, fromPosition: Vector3, targetHumanoid: Humanoid): boolean
	local targetPart = targetHumanoid.RootPart
	if not targetPart then
		return false
	end

	local origin = fromPosition
	for _ = 1, LINE_OF_SIGHT_MAX_ALLY_SKIPS do
		local offset = targetPart.Position - origin
		local distance = offset.Magnitude
		if distance < 1e-3 then
			return true
		end

		local rayResult = castRays(shooter, origin, { offset }, LINE_OF_SIGHT_RADIUS, false)[1]
		if not rayResult then
			return false
		end
		if rayResult.taggedHumanoid == targetHumanoid then
			return true
		end
		-- The car the target rides is no cover (2026-12-02): its body takes the shot (CarHealth), so a driver is a
		-- target the police and gangs shoot at; a shot that reaches the car hurts it.
		local seat = targetHumanoid.SeatPart
		local ride = seat and seat.Parent
		if ride and rayResult.instance and rayResult.instance:IsDescendantOf(ride) and CarHealth.carOf(rayResult.instance) then
			return true
		end

		-- An ally in the way is not cover. castRays only excludes the shooter's OWN character, so a
		-- second enemy's body -- or the weapon it is carrying -- stopped this cast, and because an
		-- enemy cannot damage another enemy the hit came back with no taggedHumanoid, which read as
		-- "blocked". That is what froze a crowd: every enemy whose view was blocked by the one in
		-- front dropped out of Attack, and Chase could not restore it because they were already on
		-- top of the target with nowhere to path to. Measured with six thugs ringed at 3.2 studs,
		-- two of the six were blocked by another enemy's blaster geometry.
		--
		-- A wall has no humanoid anywhere above it, so real cover still blocks.
		if not findOwningHumanoid(rayResult.instance) then
			return false
		end

		-- Step past the ally and look again. If that step reaches the target, nothing but allies was
		-- ever in the way.
		local travelled = (rayResult.position - origin).Magnitude + LINE_OF_SIGHT_ALLY_STEP
		if travelled >= distance then
			return true
		end
		origin = origin + offset.Unit * travelled
	end

	return false
end

-- Seconds a survivor of an explosion is knocked down for. A standing humanoid cancels a velocity push
-- within a frame or two (see knockbackOnKill in applyDamage), so the heavy knockback is delivered the
-- way the Baton's stun is: the body drops, the push lands on the ragdoll, and it stands back up.
local EXPLOSION_STAGGER_TIME = 1.2

-- An explosive round going off at `position`. Everyone damageable in range takes damage by distance;
-- the killed are flung, survivors are knocked down and shoved. The shooter's own character is never
-- caught: canDamageHumanoid allows neutral players to damage each other, which would include oneself.
local function explode(shooter: Player | Model, weapon: Tool, position: Vector3, travel: Vector3)
	local radius = weapon:GetAttribute(Constants.EXPLOSION_RADIUS_ATTRIBUTE) :: number
	local damage = weapon:GetAttribute(Constants.DAMAGE_ATTRIBUTE) or 0
	local edgeDamage = weapon:GetAttribute(Constants.EXPLOSION_EDGE_DAMAGE_ATTRIBUTE) or 0.5
	local knockback = weapon:GetAttribute(Constants.EXPLOSION_KNOCKBACK_ATTRIBUTE) or 0
	local flingSpeed = weapon:GetAttribute(Constants.EXPLOSION_FLING_SPEED_ATTRIBUTE) or knockback
	local shooterIsPlayer = shooter:IsA("Player")
	local shooterCharacter = if shooterIsPlayer then (shooter :: Player).Character else shooter

	-- The look only: Blaster.Objects.RPGBlast, a Combat.AnimeFX marker each client plays as the anime Blast
	-- (2026-12-08; a server Emit() doesn't reach clients), not an engine Explosion, whose own bang cannot be
	-- turned off and played under the weapon's Impact sound below. Damage, knockback and credit are all done
	-- by hand further down, as before.
	local blastTemplate = ReplicatedStorage.Blaster.Objects:FindFirstChild("RPGBlast")
	if blastTemplate then
		local blast = blastTemplate:Clone()
		blast.Position = position
		blast:SetAttribute("FXAt", Workspace:GetServerTimeNow())
		blast:SetAttribute("FX", "BlastRPG") -- (2026-12-21 late, picker "Own look per source": a tall dark smoke stack)
		blast.Parent = Workspace
		Debris:AddItem(blast, Constants.RPG_BLAST_LIFETIME)
	end

	-- The weapon's own impact sound (Sounds.Impact), played where the round landed. Hosted on an
	-- Attachment in Terrain, which never moves or streams out, so it is heard in 3D by everyone in range.
	local sounds = weapon:FindFirstChild("Sounds")
	local impactSound = sounds and sounds:FindFirstChild("Impact")
	if impactSound and impactSound:IsA("Sound") then
		local point = Instance.new("Attachment")
		point.WorldPosition = position
		point.Parent = Workspace.Terrain
		local sound = impactSound:Clone()
		sound.Parent = point
		sound:Play()
		Debris:AddItem(point, math.max(sound.TimeLength, 1) + 1)
	end
	-- the fallout under it near, the far boom past CombatAudio.EXPLOSION_FAR (2026-12-17 later; its own Impact stays)
	CombatAudio.cue("explosion", position, 2500, impactSound ~= nil)

	local victims: { [Humanoid]: true } = {}
	local cars: { [Model]: true } = {}
	for _, part in Workspace:GetPartBoundsInRadius(position, radius) do
		local humanoid = findOwningHumanoid(part)
		local car = if humanoid then nil else CarHealth.carOf(part)
		if car then
			cars[car] = true
		elseif humanoid then
			if humanoid.Parent ~= shooterCharacter and canDamageHumanoid(shooter, humanoid) then
				victims[humanoid] = true
			end
		end
	end
	-- (2026-12-22) everything else round it: trees, lamps, loose props, bodies, windows, pumps, people set on fire
	WorldBlast.surroundings(position, radius, shooter, { push = math.max(knockback, 40), burn = 0.5 })

	-- A blast on a car (2026-12-02): CAR_BLAST x the weapon's damage at the centre, its edge share at the rim
	for car in cars do
		if CarHealth.mayHurt(shooter, car) then
			local falloff = math.clamp((car:GetPivot().Position - position).Magnitude / radius, 0, 1)
			CarHealth.hit(car, damage * CarHealth.CAR_BLAST * (1 - (1 - edgeDamage) * falloff), shooter)
		end
	end

	local flatTravel = travel * Vector3.new(1, 0, 1)
	local fallback = if flatTravel.Magnitude > 1e-3 then flatTravel.Unit else Vector3.new(0, 0, -1)
	for humanoid in victims do
		local root = humanoid.RootPart
		local character = humanoid.Parent
		if not root or not character then
			continue
		end
		-- Linear falloff from the centre to the rim, measured to the body's root.
		local offset = root.Position - position
		local falloff = math.clamp(offset.Magnitude / radius, 0, 1)
		local dealt = damage * (1 - (1 - edgeDamage) * falloff)
		DeathCause.note(humanoid, "blast", shooter, position) -- (from the blast's centre: the victim's screen points there)
		humanoid:TakeDamage(revive().absorb(humanoid, dealt))
		taggedEvent:Fire(shooter, humanoid, dealt)
		Injuries.blast(humanoid, position, radius, dealt, shooter) -- (NPCs only: wounds, torn limbs up close)
		if shooterIsPlayer then
			damagedEvent:Fire(shooter, humanoid, dealt)
		end
		if shooterIsPlayer then
			showDamageIndicator(shooter :: Player, humanoid, math.floor(dealt), false)
		end

		-- Blown outward along the ground from the blast; a hit square underfoot uses the rocket's own
		-- heading instead of an arbitrary one. flingRagdoll adds the upward share.
		local flat = offset * Vector3.new(1, 0, 1)
		local direction = if flat.Magnitude > 0.5 then flat.Unit else fallback
		if humanoid.Health <= 0 then
			flingRagdoll(humanoid, direction, flingSpeed)
			eliminatedEvent:Fire(shooter, humanoid, dealt, weapon.Name)
		elseif not humanoid.SeatPart then -- (seated: hurt, never thrown out of the seat; see hurt below)
			HitReaction.cry(humanoid, "blast") -- (an NPC's yell, 2026-12-22)
			RagdollController.stagger(character :: Model, EXPLOSION_STAGGER_TIME)
			flingRagdoll(humanoid, direction, knockback)
		end
	end
end

-- Damage from outside a shot (2026-12-02: a car running someone down, a car's explosion): the same TakeDamage and
-- Tagged / Damaged / Eliminated path and hit indicator a shot uses, so wanted stars, kill pay, quests and XP count it.
-- The body is thrown along `direction` at `push` studs/s (a survivor drops for EXPLOSION_STAGGER_TIME, as an RPG's
-- blast does). `attacker` may be nil (a car that crashed on its own): the damage lands, nobody is credited.
-- `lethal` kills outright, through a spawn shield too (everyone in an exploding car dies).
function ShotResolver.hurt(attacker: (Player | Model)?, humanoid: Humanoid, amount: number, direction: Vector3, push: number, cause: string, lethal: boolean?)
	if humanoid.Health <= 0 then
		return
	end
	-- (from back along the push: where the car or the blast came from)
	local root = humanoid.RootPart
	local from = if root and direction.Magnitude > 1e-3 then root.Position - direction.Unit * 5 else nil
	DeathCause.note(humanoid, if cause == "Car" then "ram" elseif cause ~= "CarExplosion" then "blast" elseif lethal then "wreck" else "carblast", attacker, from)
	-- a car's hit bruises the side it hit (Enemy.Scripts.Injuries, 2026-12-17 night; NPCs only)
	if cause == "Car" then
		Injuries.bump(humanoid, direction, amount, attacker)
	end
	local dealt = if lethal then humanoid.Health else amount
	if lethal then
		humanoid.Health = 0
	else
		humanoid:TakeDamage(revive().absorb(humanoid, dealt))
	end
	if attacker then
		taggedEvent:Fire(attacker, humanoid, dealt)
		if attacker:IsA("Player") then
			damagedEvent:Fire(attacker, humanoid, dealt)
			showDamageIndicator(attacker :: Player, humanoid, math.floor(dealt), false)
		end
	end
	if humanoid.Health <= 0 then
		flingRagdoll(humanoid, direction, push)
		if attacker then
			eliminatedEvent:Fire(attacker, humanoid, dealt, cause)
		end
	elseif humanoid.SeatPart then
		-- in a seat (2026-12-05 night, developer: a car exploding beside yours threw you out; "the player must stay in
		-- the car"): the damage lands, the body stays seated (the car takes the blast itself, CarHealth)
		return
	else
		local character = humanoid.Parent
		if character and character:IsA("Model") then
			RagdollController.stagger(character, EXPLOSION_STAGGER_TIME)
		end
		if cause ~= "Car" then -- (a car's knock has its own voice: CarCrashClient)
			HitReaction.cry(humanoid, "blast") -- (an NPC's yell, 2026-12-22)
		end
		flingRagdoll(humanoid, direction, push)
	end
end

function ShotResolver.resolveShot(request: ShotRequest): ShotResult
	local shooter = request.shooter
	local weapon = request.weapon
	local origin = request.origin
	local claimedTags = request.claimedTags
	local shooterIsPlayer = shooter:IsA("Player")

	local spread = weapon:GetAttribute(Constants.SPREAD_ATTRIBUTE)
	local raysPerShot = weapon:GetAttribute(Constants.RAYS_PER_SHOT_ATTRIBUTE)
	local range = weapon:GetAttribute(Constants.RANGE_ATTRIBUTE)
	local rayRadius = weapon:GetAttribute(Constants.RAY_RADIUS_ATTRIBUTE)
	local damage = weapon:GetAttribute(Constants.DAMAGE_ATTRIBUTE)
	local isMeleeHit = weapon:GetAttribute(Constants.MELEE_HIT_EFFECT_ATTRIBUTE)
	-- A melee weapon fans several rays across its swing arc so a hit does not require pixel-perfect
	-- aim. A swing must still land as ONE hit rather than one per ray that happens to connect:
	-- dividing here means a solidly centred swing (most or all rays connect) deals the weapon's full
	-- configured damage, a glancing swing deals proportionally less instead of nothing, and widening
	-- the ray count can never multiply damage past the configured value. Same idea as
	-- knockbackPerRay below. Guns and the shotgun leave the attribute unset, so damagePerRay ==
	-- damage for them and pellet damage still stacks, which is the shotgun's whole identity.
	local damagePerRay = if isMeleeHit then damage / math.max(raysPerShot, 1) else damage
	local knockbackForce = weapon:GetAttribute(Constants.KNOCKBACK_FORCE_ATTRIBUTE) or 0
	-- applyDamage runs once per ray, so a multi-pellet weapon would otherwise stack the push once
	-- per pellet (a full 8-pellet shotgun blast measured 337 studs/s instead of 55). Dividing by the
	-- pellet count makes knockbackForce the total for a shot that connects with everything, and a
	-- partial hit pushes proportionally less -- the same range falloff the pellet spread already
	-- gives the damage.
	local knockbackPerRay = knockbackForce / math.max(raysPerShot, 1)
	local knockbackOnKill = weapon:GetAttribute(Constants.KNOCKBACK_ON_KILL_ATTRIBUTE) == true
	local infiniteAmmo = weapon:GetAttribute(Constants.INFINITE_AMMO_ATTRIBUTE)
	local backstabMultiplier = weapon:GetAttribute(Constants.BACKSTAB_MULTIPLIER_ATTRIBUTE)
	-- An explosive weapon deals nothing on the ray itself: the ray only finds where the round lands, and
	-- the explosion there (below) does the damage -- so a direct hit is never counted twice.
	local explosionRadius = weapon:GetAttribute(Constants.EXPLOSION_RADIUS_ATTRIBUTE)

	-- Subtract ammo. Skipped for infinite-ammo weapons so the attribute doesn't drift steadily
	-- negative over a session.
	if not infiniteAmmo then
		local ammo = weapon:GetAttribute(Constants.AMMO_ATTRIBUTE)
		weapon:SetAttribute(Constants.AMMO_ATTRIBUTE, ammo - 1)
	end

	-- The seed drives the blaster's random spread. On the player path it is the timestamp the client
	-- sent, which lets us recalculate the client's spread accurately on the server relative to the
	-- look direction, rather than simply accepting a direction or directions from the client.
	-- 2026-12-02: a player's gun spreads by stance (Blaster.Utility.stanceSpread), from the server's own view of it: aim
	-- (character attribute Aiming, from the AimPitch remote), crouch (Stealth), speed, air and sprint. The client
	-- fires with the same multiplier from its view. Melee keeps its fan; NPCs keep their weapon's spread.
	if shooterIsPlayer and not isMeleeHit then
		local character = (shooter :: Player).Character
		local crouched = false
		local stealth = getStealth()
		if stealth then
			crouched = stealth.isCrouched(shooter :: Player)
		end
		spread *= stanceSpread.of(stanceSpread.read(character, character ~= nil and character:GetAttribute("Aiming") == true, crouched))
	end
	local spreadAngle = math.rad(spread)
	local rayDirections = getRayDirections(origin, raysPerShot, spreadAngle, request.seed)
	for index, direction in rayDirections do
		rayDirections[index] = direction * range
	end

	-- With client-claimed hits the cast is an occlusion check against static geometry and the claims
	-- are validated against it. Without them (an AI enemy -- nothing claimed anything) the cast IS
	-- the hit resolution: castRays already reports the humanoid each ray struck, and a nearer wall
	-- wins on its own.
	local resolveFromCast = claimedTags == nil
	local rayResults = castRays(shooter, origin.Position, rayDirections, rayRadius, not resolveFromCast)

	local hits: { ShotHit } = {}

	local reacted: { [Humanoid]: boolean } = {} -- hit reactions: once per shot per enemy
	local healthAtShot: { [Humanoid]: number } = {} -- the kill push's blow: health when this shot first hit
	local defended: { [Humanoid]: { factor: number, parried: boolean } } = {} -- block: once per swing per victim
	local staggered: { [Humanoid]: boolean } = {} -- heavy swing: once per swing per victim
	local function applyDamage(taggedHumanoid: Humanoid, rayResult: castRays.RayResult)
		if taggedHumanoid.Health <= 0 then
			return
		end

		-- Block and parry (combat depth, 2026-11-20): a melee hit from the front on a blocking player deals
		-- MeleeRules.BLOCK_FACTOR (and does not stun or bleed); one right after the block started is parried: nothing,
		-- and the attacker is stunned (Blaster.Scripts.MeleeMoves).
		local blockFactor = 1
		if isMeleeHit then
			local defence = defended[taggedHumanoid]
			if not defence then
				local factor, parried = MeleeMoves.defend(taggedHumanoid, origin.Position)
				defence = { factor = factor, parried = parried }
				defended[taggedHumanoid] = defence
				if parried then
					MeleeMoves.stunAttacker(shooter)
				end
				-- the clash, once a swing: a parry rings, a block lands on the guard (each near client plays it)
				local guard = taggedHumanoid.RootPart
				if guard and (parried or factor < 1) then
					CombatAudio.cue(if parried then "parry" else "block", guard.Position + Vector3.new(0, 1.5, 0))
				end
			end
			if defence.parried then
				return
			end
			blockFactor = defence.factor
		end

		-- Bonus hit. A weapon declaring backstabMultiplier (the Knife) gets that bonus INSTEAD of the
		-- headshot one; every other weapon keeps the headshot rule, where the server raycast's hit part
		-- tells us exactly what was struck. `isHeadshot` stays the name for "a bonus hit landed", since
		-- that is what the indicator and ShotHit consumers already read it as.
		local hitPart = rayResult.instance
		local isHeadshot, multiplier, critLabel
		if typeof(backstabMultiplier) == "number" then
			isHeadshot = isBackstab(taggedHumanoid, rayResult.position, origin.Position)
			multiplier, critLabel = backstabMultiplier, "Backstab!"
		else
			isHeadshot = hitPart ~= nil and hitPart.Name == HEADSHOT_PART_NAME
			multiplier = HEADSHOT_DAMAGE_MULTIPLIER
		end
		-- Melee combos and heavy swings (combat depth, 2026-11-20): the swing's multiplier, then a block's share.
		local appliedDamage = (isHeadshot and (damagePerRay * multiplier) or damagePerRay)
			* (request.damageMultiplier or 1)
			* blockFactor
		-- Readable gunfights (combat balance, 2026-11-20): an NPC's hit (gangs, police, guards) loses damage with range
		-- and a player's level armor takes its share (Enemy.Combat.npcDamage). Players' shots are unchanged (PvP too).
		if not shooterIsPlayer then
			local victim = Players:GetPlayerFromCharacter(taggedHumanoid.Parent)
			local level = victim and victim:GetAttribute("Level")
			appliedDamage = Combat.npcDamage(appliedDamage, (rayResult.position - origin.Position).Magnitude,
				if typeof(level) == "number" then level else nil)
			-- NPC on NPC (2026-12-09 afternoon, picker kill time "About 4 s"): crew, gangs and police hit each other harder
			-- (Combat.NPC_VS_NPC_DAMAGE; a player's crew member NPC_ON_CREW_DAMAGE); civilians and players as before.
			local body = taggedHumanoid.Parent
			if not victim and body and CollectionService:HasTag(body, ENEMY_TAG) then
				appliedDamage = Combat.npcOnNpc(appliedDamage, body:GetAttribute("Faction") == "Crew")
			end
		end

		-- A Legendary crew member's signature hit (2026-12-09, Crew.CrewAbilities.signatureHit sets the hook): its bonus,
		-- pop, VFX and effect.
		if not shooterIsPlayer and ShotResolver.hitHook then
			appliedDamage *= ShotResolver.hitHook(shooter, taggedHumanoid, appliedDamage, rayResult.position)
		end

		-- Apply damage and fire any relevant events. The attacker passed to Tagged/Eliminated is a
		-- Player or an enemy character Model -- listeners must not assume Player.
		healthAtShot[taggedHumanoid] = healthAtShot[taggedHumanoid] or taggedHumanoid.Health
		DeathCause.note(taggedHumanoid, if isMeleeHit then "melee" else "shot", shooter)
		taggedHumanoid:TakeDamage(revive().absorb(taggedHumanoid, appliedDamage))
		taggedEvent:Fire(shooter, taggedHumanoid, appliedDamage)
		-- the wound where this ray went in, the limb's hurt, a cut (Enemy.Scripts.Injuries; NPCs only, every ray)
		if not Players:GetPlayerFromCharacter(taggedHumanoid.Parent) then
			Injuries.hit(taggedHumanoid, origin.Position, rayResult.position, rayResult.instance, appliedDamage, weapon, shooter)
		end
		-- Enemy hit reactions (combat, 2026-11-20): a player's hit on an NPC flashes and pushes it, a headshot staggers
		-- it, a close shotgun blast knocks it down (HitReaction), once per shot per enemy. Since 2026-12-09 afternoon an
		-- NPC's hit does the same (picker "Hit reactions between NPCs": crew, gangs and police showed nothing when hit).
		if not reacted[taggedHumanoid] and not Players:GetPlayerFromCharacter(taggedHumanoid.Parent) then
			reacted[taggedHumanoid] = true
			HitReaction.react(taggedHumanoid, origin.Position, weapon, isHeadshot, rayResult.instance, rayResult.position)
		end
		if shooterIsPlayer then
			damagedEvent:Fire(shooter, taggedHumanoid, appliedDamage)
		end

		-- Knockback for weapons that declare it (shotgun, melee). Deliberately NOT the impulse
		-- formula used for unanchored props below: that one multiplies by the range-pre-scaled
		-- rayDirections and once flung a corpse at 584 studs/s. This uses the unit direction from
		-- the shooter to the actual hit point, so knockbackForce is a direct studs/s push that does
		-- not grow with the weapon's range. The small upward component makes it read as being
		-- knocked off balance rather than shoved along the floor.
		--
		-- A knockbackOnKill weapon spends the WHOLE force on the shot that kills and nothing on a shot
		-- the target survives. The two cases were never equivalent even before this: a living target's
		-- humanoid fights the push, so a non-lethal shotgun hit only ever produced a twitch, while the
		-- same impulse on a corpse -- whose velocity RagdollController has just zeroed, and whose
		-- humanoid has stopped resisting -- is the fling. This makes that split explicit rather than
		-- incidental, and pays the full force once instead of a per-pellet share, because only the one
		-- pellet that lands the kill gets here (the rest return at the Health <= 0 guard above).
		local killedByThisRay = taggedHumanoid.Health <= 0
		local appliedKnockback = if knockbackOnKill
			then (if killedByThisRay then knockbackForce else 0)
			else knockbackPerRay
		if killedByThisRay then
			-- Every killing shot (2026-11-20): from the exact part and point it hit, OBT-strong (killPushFor).
			local offset = rayResult.position - origin.Position
			local direction = if offset.Magnitude > 1e-3 then offset.Unit else origin.LookVector
			flingRagdoll(taggedHumanoid, direction, killPushFor(weapon, healthAtShot[taggedHumanoid], taggedHumanoid.MaxHealth), bodyPartOf(rayResult.instance, taggedHumanoid.Parent :: Instance), rayResult.position)
		elseif appliedKnockback > 0 then
			local rootPart = taggedHumanoid.RootPart
			if rootPart then
				local offset = rayResult.position - origin.Position
				local direction = if offset.Magnitude > 1e-3 then offset.Unit else origin.LookVector
				if knockbackOnKill then
					flingRagdoll(taggedHumanoid, direction, appliedKnockback)
				else
					rootPart.AssemblyLinearVelocity += direction * appliedKnockback
						+ Vector3.new(0, appliedKnockback * 0.25, 0)
				end
			end
		end

		-- Stun: stamped as a plain attribute on the target's RootPart rather than calling into
		-- SprintAuthority or EnemyAI directly -- those are separate systems owning player and enemy
		-- movement respectively, and neither should depend on this resolver or on each other. Each
		-- enforces the lockout independently by reading this same shared signal on its own next
		-- tick, the way IsSprinting/CanSprint already work. os.clock() matches the clock both of
		-- those systems already tick against.
		local stunDuration = weapon:GetAttribute(Constants.STUN_DURATION_ATTRIBUTE)
		if typeof(stunDuration) == "number" and stunDuration > 0 and blockFactor == 1 then
			local stunRootPart = taggedHumanoid.RootPart
			if stunRootPart then
				stunRootPart:SetAttribute("StunnedUntil", os.clock() + stunDuration)
			end

			-- The attribute above is the movement lockout; on its own it left the target standing
			-- rooted with its idle animation still playing, which read as a freeze rather than as
			-- having been hit. Dropping the body for the same window and standing it back up is the
			-- same lockout, made visible. The two share one duration deliberately, so the target is
			-- never back on its feet while still unable to move, or moving again while still limp.
			local stunCharacter = taggedHumanoid.Parent
			if stunCharacter and stunCharacter:IsA("Model") then
				RagdollController.stagger(stunCharacter, stunDuration)
			end
		end

		-- A heavy swing (combat depth, 2026-11-20) staggers what it hits, once per swing.
		if request.heavy and not staggered[taggedHumanoid] and taggedHumanoid.Health > 0 then
			staggered[taggedHumanoid] = true
			MeleeMoves.stagger(taggedHumanoid)
		end

		-- Bleed, for a weapon that declares one. Skipped on a target the swing already killed --
		-- there is nothing left to bleed, and starting a loop against a corpse would keep firing
		-- Tagged at whatever is left of it.
		local bleedDuration = weapon:GetAttribute(Constants.BLEED_DURATION_ATTRIBUTE)
		local bleedDamage = weapon:GetAttribute(Constants.BLEED_DAMAGE_ATTRIBUTE)
		if
			typeof(bleedDuration) == "number" and bleedDuration > 0
			and typeof(bleedDamage) == "number" and bleedDamage > 0
			and taggedHumanoid.Health > 0
			and blockFactor == 1
		then
			applyBleed(shooter, taggedHumanoid, bleedDuration, bleedDamage, weapon)
		end

		-- The hit indicator is a piece of player HUD; an enemy has no client to show it to.
		if shooterIsPlayer then
			showDamageIndicator(shooter :: Player, taggedHumanoid, math.floor(appliedDamage), isHeadshot, critLabel)
		end

		table.insert(hits, { humanoid = taggedHumanoid, damage = appliedDamage, isHeadshot = isHeadshot })

		if taggedHumanoid.Health <= 0 then
			-- Fourth argument: the weapon that made the kill, so SpraypaintService (and any future
			-- listener) can credit the specific weapon rather than a global balance. The four existing
			-- listeners that don't want it (CashService, LevelingService, QuestService, KillStatsService)
			-- simply ignore a trailing argument their handlers don't declare a parameter for.
			eliminatedEvent:Fire(shooter, taggedHumanoid, appliedDamage, weapon.Name)
		end
	end

	if resolveFromCast then
		for _, rayResult in rayResults do
			local taggedHumanoid = rayResult.taggedHumanoid
			if taggedHumanoid and not explosionRadius then
				applyDamage(taggedHumanoid, rayResult)
			end
		end
	else
		for indexString, taggedHumanoid in claimedTags do
			-- claimedTags contains a client-reported list of the humanoids hit by each of the rays that
			-- was fired. Strings are used for the indices since non-contiguous arrays do not get passed
			-- over the network correctly. (This may be non-contiguous in the case of firing a shotgun,
			-- where not all of the rays hit a target.) For each humanoid that the client reports it
			-- tagged, we validate against the ray that was recast on the server.
			local index = tonumber(indexString)
			if not index then
				continue
			end
			local rayResult = rayResults[index]
			if not rayResult then
				continue
			end
			local rayDirection = rayDirections[index]
			if not rayDirection then
				continue
			end

			-- Validate that the shooter is able to tag this humanoid based on the server raycast
			if not validateTag(shooter, taggedHumanoid, origin.Position, rayDirection, rayResult) then
				continue
			end

			rayResult.taggedHumanoid = taggedHumanoid

			-- Align the rayResult position to the tagged humanoid. This is necessary so that when we
			-- replicate this shot to the other clients they don't see lasers going through characters
			-- they should be hitting.
			local model = taggedHumanoid:FindFirstAncestorOfClass("Model")
			if model then
				local modelPosition = model:GetPivot().Position
				local distance = (modelPosition - origin.Position).Magnitude
				rayResult.position = origin.Position + rayDirection.Unit * distance
			end

			if not explosionRadius then
				applyDamage(taggedHumanoid, rayResult)
			end
		end
	end

	-- (2026-12-21 evening) a shot hydrant bursts into a geyser, a shot petrol pump blows up (Vehicles.WorldHazards)
	do
		local WorldHazards = require(ServerScriptService.Vehicles.WorldHazards) :: any
		for _, rayResult in rayResults do
			if rayResult.instance and not rayResult.taggedHumanoid then
				local pump = WorldHazards.pumpOf(rayResult.instance)
				if pump then
					task.spawn(WorldHazards.pump, pump, if shooterIsPlayer then shooter else nil)
				else
					local hydrant = WorldHazards.hydrantOf(rayResult.instance)
					if hydrant then
						task.spawn(WorldHazards.hydrant, hydrant)
					end
				end
			end
		end
	end

	-- A ray that ended on a car's body hurts the car (2026-12-02; an explosive round's blast does it below)
	if not explosionRadius then
		for _, rayResult in rayResults do
			local car = if rayResult.taggedHumanoid then nil else CarHealth.carOf(rayResult.instance)
			if car and CarHealth.mayHurt(shooter, car) then
				DriveByServer.shoot(rayResult.instance) -- (a round through a side window breaks it, 2026-12-22)
				local amount = damagePerRay * (request.damageMultiplier or 1)
				if not shooterIsPlayer then -- an NPC's shot loses damage with range, as on a player (Enemy.Combat)
					amount = Combat.npcDamage(amount, (rayResult.position - origin.Position).Magnitude, nil)
				end
				CarHealth.hit(car, amount, shooter)
			end
		end
	end

	-- Explosive rounds go off where each ray landed -- a validated character hit, a wall, the floor, or
	-- the end of the weapon's range if it hit nothing -- after the round's flight time, so the blast
	-- lands when the flying model every client draws (drawRayResults) arrives.
	if typeof(explosionRadius) == "number" and explosionRadius > 0 then
		for _, rayResult in rayResults do
			local travel = rayResult.position - origin.Position
			task.delay(travel.Magnitude / Constants.PROJECTILE_SPEED, explode, shooter, weapon, rayResult.position, travel)
		end
	end

	-- Apply physics impulse
	-- This is the most straightforward way to do this, although there will be some latency since the
	-- impulse is being applied on the server
	local force = weapon:GetAttribute(Constants.UNANCHORED_IMPULSE_FORCE_ATTRIBUTE)
	if force ~= 0 then
		for index, rayResult in rayResults do
			-- We don't want to apply impulses to characters.
			--
			-- Testing whether we tagged a humanoid is NOT sufficient for that: canDamageHumanoid
			-- returns false for a humanoid already at zero health, so taggedHumanoid is nil for any
			-- shot that lands on a corpse -- and the corpse was then treated as a loose prop. Since
			-- rayDirections are pre-scaled to the weapon's range, the impulse is range * force
			-- (1000 * 5 = 5000), which flung ragdolled bodies across the map: measured 584 studs/s
			-- on a corpse limb against 31 studs/s for a body that simply fell.
			--
			-- Asking whether the part belongs to a character covers the living, the dying and the dead.
			if rayResult.taggedHumanoid or isCharacterPart(rayResult.instance) then
				continue
			end

			if rayResult.instance and rayResult.instance:IsA("BasePart") and not rayResult.instance.Anchored then
				local direction = rayDirections[index]
				local impulse = direction * force
				rayResult.instance:ApplyImpulseAtPosition(impulse, rayResult.position)
			end
		end
	end

	if shotEvent and not isMeleeHit then
		-- where the bullets landed too (2026-12-03: civilians jump back from a bullet landing by them); a shotgun's first 8
		local impacts = {}
		for i, rayResult in rayResults do
			if i > 8 then
				break
			end
			table.insert(impacts, rayResult.position)
		end
		shotEvent:Fire(shooter, origin.Position, impacts)
	end

	-- Replicate the shot so every other client sees the muzzle flash, laser and impacts. A shooting
	-- player already drew it locally from its own prediction and is skipped; an enemy has no client
	-- of its own, so every player receives it.
	for _, otherPlayer in Players:GetPlayers() do
		if shooter == otherPlayer then
			continue
		end

		replicateShotRemote:FireClient(otherPlayer, weapon, origin.Position, rayResults)
	end

	return { rayResults = rayResults, hits = hits }
end

return ShotResolver

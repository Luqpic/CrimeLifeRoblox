--!strict
-- Throwables (2026-12-09 afternoon, developer: "find more ideas on how we can make teh ai combat feel more entertaining
-- to watch"; picker "Throwables": "Gang members sometimes throw a molotov or grenade at a group (uses our existing
-- fire/explosion effects, bloodless)").
-- A gang member (Faction Criminal) in a fight checks every CHECK_EVERY s (EnemyAI's Attack think calls `consider`): its
-- target RANGE_MIN to RANGE_MAX studs off with a clear arc, no throw of its own for COOLDOWN s and none from its gang
-- (its EnemyTemplate) for GANG_COOLDOWN s; GROUP_CHANCE when GROUP_SIZE or more of its hostiles stand within
-- GROUP_RADIUS of the target, LONE_CHANCE otherwise. It stops, says so (Callouts "Throw") and throws overarm (the
-- CrewThrow clip, released at RELEASE s) to where the target stands then: a ring on the ground there shows everyone
-- where it lands for the whole flight (FLIGHT s), red for a grenade, orange for a molotov.
--   grenade  FUSE s after it lands: the anime Blast (Combat.AnimeFX), the explosion cue (each client's boom and camera:
--            Combat.CombatAudio, Combat.CameraFX); everyone it may hurt (canDamageHumanoid) within GRENADE_RADIUS takes
--            GRENADE_DAMAGE, down to GRENADE_EDGE of it at the rim, and is thrown (Blaster ShotResolver.hurt: kill
--            credit, death cause "blast", the stagger).
--   molotov  a fire patch MOLOTOV_RADIUS studs for MOLOTOV_SECONDS (the Flame aura, a burst): MOLOTOV_DAMAGE every
--            MOLOTOV_TICK s to everyone it may hurt standing in it (no throw, no stagger: they walk out).
-- lob(from, to, colour, material, seconds, land, kind?) is the shared arc.
-- 2026-12-17 (developer: "improve the VFX for the projectile warning, the player should be flinged from the explosion
-- while ragdolled, use a low poly grenade or molotov from creator store"): the thrown thing is Combat.ThrowableModels'
-- Grenade (a Creator Store frag mesh, its hidden backdoor script removed) or Molotov (Studio's mesh generator, a burning
-- rag), tumbling (tag ThrownProjectile: ThrowableWarningClient gives it a trail, and the grenade a blinking light);
-- the grenade lies where it lands through its fuse. The warning is a marker (tag ThrowableWarning: Kind, Mode Incoming
-- or Burn, Radius and the server times Start, Impact, Blast, Until) each client draws: a spinning hazard ring, a fill
-- that reaches the rim at the blast, an icon over it pulsing faster as it nears (ThrowableWarningClient). A player in
-- the blast is thrown on their own screen (RagdollController.push).
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local AnimeFX = require(ReplicatedStorage.Combat.AnimeFX)
local CombatAudio = require(ReplicatedStorage.Combat.CombatAudio)
local Clips = require(ReplicatedStorage.Combat.Clips)
local canDamageHumanoid = require(ReplicatedStorage.Blaster.Utility.canDamageHumanoid)
local findOwningHumanoid = require(ReplicatedStorage.Blaster.Utility.findOwningHumanoid)

local Throwables = {}

Throwables.CHECK_EVERY = 2
Throwables.RANGE_MIN = 12
Throwables.RANGE_MAX = 55
Throwables.COOLDOWN = 14
Throwables.GANG_COOLDOWN = 5
Throwables.GROUP_RADIUS = 10
Throwables.GROUP_SIZE = 2
Throwables.GROUP_CHANCE = 0.45
Throwables.LONE_CHANCE = 0.2
Throwables.GRENADE_SHARE = 0.55
Throwables.RELEASE = 0.4
Throwables.FLIGHT = 0.8
Throwables.SCATTER = 2 -- studs: where it lands, at most this far from the aim point
Throwables.FUSE = 0.45
Throwables.GRENADE_RADIUS = 11
Throwables.GRENADE_DAMAGE = 35
Throwables.GRENADE_EDGE = 0.4
Throwables.GRENADE_PUSH = 40
-- the push's upward share (2026-12-17: flat, a player slid 17 studs along the floor and rose 0.4; now thrown up and out,
-- harder near the middle: GRENADE_PUSH at the centre down to GRENADE_EDGE_PUSH of it at the rim)
Throwables.GRENADE_LIFT = 0.9
Throwables.GRENADE_EDGE_PUSH = 0.6
Throwables.MOLOTOV_RADIUS = 7
Throwables.MOLOTOV_SECONDS = 4.5
Throwables.MOLOTOV_TICK = 0.5
Throwables.MOLOTOV_DAMAGE = 5
Throwables.MOLOTOV_CAR = 3 -- (2026-12-21 night) car health a tick for a car standing in the flames
local SOUND = {
	boom = HouseSounds.Explosion, -- (was the heists' Explosion (HeistShared.Config))
	glass = HouseSounds.GlassBreak, -- (was Roblox library, Pro Sound Effects "Glass Break 1" (as Crew.CrewAbilities))
	whoosh = HouseSounds.Whoosh, -- (was the cars' whoosh (Vehicles.VehicleFX))
}
local CollectionService = game:GetService("CollectionService")
Throwables.WARNING_TAG = "ThrowableWarning"
Throwables.PROJECTILE_TAG = "ThrownProjectile"
local MODELS = ReplicatedStorage.Combat:WaitForChild("ThrowableModels")

local random = Random.new()
local lastByGang: { [string]: number } = {}

-- Pure: how many of `points` stand within `radius` of `center` (flat).
function Throwables.countNear(points: { Vector3 }, center: Vector3, radius: number): number
	local n = 0
	for _, p in points do
		if Vector3.new(p.X - center.X, 0, p.Z - center.Z).Magnitude <= radius then
			n += 1
		end
	end
	return n
end

-- Pure: the chance of a throw with `group` hostiles round the target.
function Throwables.chance(group: number): number
	return if group >= Throwables.GROUP_SIZE then Throwables.GROUP_CHANCE else Throwables.LONE_CHANCE
end

-- Pure: which one, for a roll in [0, 1).
function Throwables.kindFor(roll: number): string
	return if roll < Throwables.GRENADE_SHARE then "Grenade" else "Molotov"
end

local function sound(parent: Instance, id: string, volume: number)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.RollOffMaxDistance = id, volume, 160
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 6)
end

-- An anchored, invisible point on the ground to hang a sound or a flame on.
local function marker(at: Vector3, seconds: number): BasePart
	local part = Instance.new("Part")
	part.Name = "ThrowableMark"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = at
	part.Parent = Workspace
	Debris:AddItem(part, seconds)
	return part
end

-- The arc (see the top): from `from` to `to` over `seconds`, then `land(to, part)`. With `kind`, the thing is that model
-- (tumbling, tagged ThrownProjectile) and `land` owns it (destroys it); without, a ball destroyed on landing.
function Throwables.lob(from: Vector3, to: Vector3, colour: Color3, material: Enum.Material, seconds: number,
	land: (Vector3, BasePart?) -> (), kind: string?)
	local template = kind and MODELS:FindFirstChild(kind)
	local part: BasePart
	if template and template:IsA("BasePart") then
		part = template:Clone()
		part:SetAttribute("Kind", kind)
		CollectionService:AddTag(part, Throwables.PROJECTILE_TAG)
	else
		local ball = Instance.new("Part")
		ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch = true, false, false, false
		ball.Shape, ball.Size, ball.Color, ball.Material = Enum.PartType.Ball, Vector3.one * 0.7, colour, material
		part = ball
	end
	-- (parented first: a welded child's weld takes its offset when it enters the world; moved before that, the
	-- molotov's rag stayed 2,000 studs behind at the template's spot)
	part.Parent = Workspace
	part.CFrame = CFrame.new(from)
	local height = math.max(3, (to - from).Magnitude * 0.25)
	local turn = CFrame.Angles(random:NextNumber(0.25, 0.4), random:NextNumber(-0.15, 0.15), 0) -- the tumble, a step
	task.spawn(function()
		local steps = math.max(4, math.floor(seconds / 0.03))
		local spin = CFrame.identity
		for i = 1, steps do
			local a = i / steps
			spin *= turn
			part.CFrame = CFrame.new(from:Lerp(to, a) + Vector3.new(0, height * 4 * a * (1 - a), 0)) * spin
			task.wait(0.03)
		end
		if template then
			land(to, part)
		else
			part:Destroy()
			land(to)
		end
	end)
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true

-- The ground under `at` (characters ignored), or nil.
local function groundAt(at: Vector3): Vector3?
	local ignore: { Instance } = {}
	for _, name in { "Enemies", "Police", "Civilians" } do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			table.insert(ignore, folder)
		end
	end
	for _, player in game:GetService("Players"):GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	groundParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), groundParams)
	return if hit then hit.Position else nil
end

-- The warning where it lands (see the top): `mode` Incoming (it lands in `impactIn` s, goes off in `blastIn`) or Burn
-- (the fire's patch for `seconds`). Each client draws it.
local function warning(at: Vector3, radius: number, kind: string, mode: string, impactIn: number, blastIn: number,
	seconds: number): BasePart
	local mark = Instance.new("Part")
	mark.Name = "ThrowableWarning"
	mark.Anchored, mark.CanCollide, mark.CanQuery, mark.CanTouch = true, false, false, false
	mark.Transparency = 1
	mark.Size = Vector3.one
	mark.Position = at
	local now = Workspace:GetServerTimeNow()
	mark:SetAttribute("Kind", kind)
	mark:SetAttribute("Mode", mode)
	mark:SetAttribute("Radius", radius)
	mark:SetAttribute("Start", now)
	mark:SetAttribute("Impact", now + impactIn)
	mark:SetAttribute("Blast", now + blastIn)
	mark:SetAttribute("Until", now + seconds)
	CollectionService:AddTag(mark, Throwables.WARNING_TAG)
	mark.Parent = Workspace -- (last: a client sees it whole)
	Debris:AddItem(mark, seconds + 0.5)
	return mark
end

-- Everyone `thrower` may hurt within `radius` of `at`: humanoid, flat distance.
local function victims(thrower: Model, at: Vector3, radius: number): { [Humanoid]: number }
	local out: { [Humanoid]: number } = {}
	for _, part in Workspace:GetPartBoundsInRadius(at, radius + 2) do
		local humanoid = findOwningHumanoid(part)
		local root = humanoid and humanoid.RootPart
		if humanoid and root and out[humanoid] == nil and humanoid.Parent ~= thrower and canDamageHumanoid(thrower, humanoid) then
			local off = root.Position - at
			local d = Vector3.new(off.X, 0, off.Z).Magnitude
			if d <= radius and math.abs(off.Y) < 8 then
				out[humanoid] = d
			end
		end
	end
	return out
end

local function grenade(thrower: Model, at: Vector3)
	AnimeFX.at(at, "Blast", nil, Throwables.GRENADE_RADIUS * 1.2)
	-- the boom on each client (2026-12-17 later, Combat.CombatAudio.explosion): near, the boom and its fallout; far, the far
	-- boom (was one server Sound heard 160 studs out). The same cue kicks each camera (Combat.CameraFX; it replaced an
	-- unseen engine Explosion that cued the old shake).
	CombatAudio.cue("explosion", at, 2500, nil, 0.9)
	local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
	for humanoid, d in victims(thrower, at, Throwables.GRENADE_RADIUS) do
		local falloff = math.clamp(d / Throwables.GRENADE_RADIUS, 0, 1)
		local dealt = Throwables.GRENADE_DAMAGE * (1 - (1 - Throwables.GRENADE_EDGE) * falloff)
		local root = humanoid.RootPart :: BasePart
		local away = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z)
		local flat = if away.Magnitude > 0.3 then away.Unit else Vector3.xAxis
		ShotResolver.hurt(thrower, humanoid, dealt, (flat + Vector3.new(0, Throwables.GRENADE_LIFT, 0)).Unit,
			Throwables.GRENADE_PUSH * (1 - (1 - Throwables.GRENADE_EDGE_PUSH) * falloff), "Grenade")
	end
	-- cars in the blast (2026-12-21 night; a grenade hurt only people): as an RPG's blast, CAR_BLAST x the damage
	local CarHealth = require(ServerScriptService.Vehicles.CarHealth) :: any
	CarHealth.near(at, Throwables.GRENADE_RADIUS + 2, thrower, Throwables.GRENADE_DAMAGE * CarHealth.CAR_BLAST,
		Throwables.GRENADE_EDGE)
end

local function molotov(thrower: Model, at: Vector3)
	local seconds = Throwables.MOLOTOV_SECONDS
	local mark = marker(at + Vector3.new(0, 0.5, 0), seconds + 1)
	sound(mark, SOUND.glass, 0.7)
	sound(mark, SOUND.whoosh, 0.6)
	AnimeFX.at(at, "Molotov", nil, Throwables.MOLOTOV_RADIUS * 1.2) -- (2026-12-21: the anime splash of fire)
	AnimeFX.aura(mark, Color3.fromRGB(255, 130, 40), seconds, Throwables.MOLOTOV_RADIUS * 1.8, "UFireTall") -- (2x, 2026-12-21)
	AnimeFX.loop(mark, "FireSmall", 0.9, seconds) -- (2026-12-21 evening: the fire's roar)
	warning(at, Throwables.MOLOTOV_RADIUS, "Molotov", "Burn", 0, 0, seconds)
	local events = ServerScriptService.Blaster.Events
	task.spawn(function()
		for tick = 1, math.floor(seconds / Throwables.MOLOTOV_TICK) do
			task.wait(Throwables.MOLOTOV_TICK)
			local CarHealth = require(ServerScriptService.Vehicles.CarHealth) :: any
			CarHealth.near(at, Throwables.MOLOTOV_RADIUS, thrower, Throwables.MOLOTOV_CAR, 1)
			for humanoid in victims(thrower, at, Throwables.MOLOTOV_RADIUS) do
				local amount = Throwables.MOLOTOV_DAMAGE
				humanoid:TakeDamage(amount)
				events.Tagged:Fire(thrower, humanoid, amount)
				if humanoid.Health <= 0 then
					events.Eliminated:Fire(thrower, humanoid, amount, "Molotov")
				elseif tick % 3 == 1 then
					-- an NPC in the flames yells, every third tick (2026-12-22)
					local HitReaction = require(ServerScriptService.Enemy.Scripts.HitReaction) :: any
					HitReaction.cry(humanoid, "fire")
				end
			end
		end
	end)
end

-- Throws one now from `ai` (an EnemyAI) at `target` (a position on the ground): `kind` "Grenade" or "Molotov".
function Throwables.throw(ai: any, target: Vector3, kind: string)
	local character: Model = ai.character
	local now = os.clock()
	ai.lastThrow = now
	lastByGang[tostring(character:GetAttribute("EnemyTemplate"))] = now
	ai.moveLockUntil = now + Throwables.RELEASE + 0.35
	ai:_stopMoving()
	ai:_faceTowards(target)
	local animator = ai.humanoid:FindFirstChildOfClass("Animator")
	if animator then
		ai.throwTracks = ai.throwTracks or {}
		local track = Clips.track(animator, "CrewThrow", ai.throwTracks)
		if track then
			track.Priority = Enum.AnimationPriority.Action3
			track:Play(0.08)
		end
	end
	local Callouts = require(script.Parent.Callouts) :: any
	Callouts.say(character, "Throw", 0.8)
	local offset = Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1)) * Throwables.SCATTER
	local land = groundAt(target + offset) or target
	local radius = if kind == "Grenade" then Throwables.GRENADE_RADIUS else Throwables.MOLOTOV_RADIUS
	task.delay(Throwables.RELEASE, function()
		if ai.destroyed or ai.humanoid.Health <= 0 then
			return
		end
		local hand = character:FindFirstChild("LeftHand") or character:FindFirstChild("RightHand")
		local from = if hand and hand:IsA("BasePart") then hand.Position else ai.rootPart.Position + Vector3.new(0, 1.5, 0)
		local wait = Throwables.FLIGHT + (if kind == "Grenade" then Throwables.FUSE else 0)
		warning(land, radius, kind, "Incoming", Throwables.FLIGHT, wait, wait + 0.15)
		Throwables.lob(from, land, if kind == "Grenade" then Color3.fromRGB(60, 75, 45) else Color3.fromRGB(150, 90, 40),
			if kind == "Grenade" then Enum.Material.Metal else Enum.Material.Glass, Throwables.FLIGHT, function(at, part)
				if kind == "Grenade" then
					-- it lies on its side where it landed, blinking (the client), until it goes off
					if part then
						part.CFrame = CFrame.new(at + Vector3.new(0, part.Size.X / 2, 0))
							* CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), math.rad(90))
					end
					task.wait(Throwables.FUSE)
					if part then
						part:Destroy()
					end
					grenade(character, at)
				else
					if part then
						part:Destroy() -- (the glass breaks: molotov's sound)
					end
					molotov(character, at)
				end
			end, kind)
	end)
end

-- EnemyAI's Attack think, a gang member: maybe throw at `targetRoot` (see the top). True when it threw.
function Throwables.consider(ai: any, targetRoot: BasePart, now: number): boolean
	local character: Model = ai.character
	if character:GetAttribute("Faction") ~= "Criminal" or now < (ai.throwCheckAt or 0) then
		return false
	end
	ai.throwCheckAt = now + Throwables.CHECK_EVERY * (0.8 + random:NextNumber() * 0.4)
	local gang = tostring(character:GetAttribute("EnemyTemplate"))
	if now - (ai.lastThrow or -math.huge) < Throwables.COOLDOWN or now - (lastByGang[gang] or -math.huge) < Throwables.GANG_COOLDOWN then
		return false
	end
	local here = ai.rootPart.Position
	local d = Vector3.new(targetRoot.Position.X - here.X, 0, targetRoot.Position.Z - here.Z).Magnitude
	if d < Throwables.RANGE_MIN or d > Throwables.RANGE_MAX then
		return false
	end
	local points = {}
	local EnemyAI = require(script.Parent.EnemyAI) :: any
	for _, e in EnemyAI.getLive() do
		if e ~= ai and e.rootPart and ai:_hostileTo(e.character) then
			table.insert(points, e.rootPart.Position)
		end
	end
	for _, player in game:GetService("Players"):GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(points, root.Position)
		end
	end
	local group = Throwables.countNear(points, targetRoot.Position, Throwables.GROUP_RADIUS)
	if random:NextNumber() >= Throwables.chance(group) then
		return false
	end
	Throwables.throw(ai, targetRoot.Position, Throwables.kindFor(random:NextNumber()))
	return true
end

return Throwables

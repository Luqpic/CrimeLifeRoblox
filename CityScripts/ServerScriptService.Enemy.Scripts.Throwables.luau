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
--   grenade  FUSE s after it lands: the anime Blast (Combat.AnimeFX), the heists' boom, an unseen engine Explosion
--            (CameraShakeClient's cue); everyone it may hurt (canDamageHumanoid) within GRENADE_RADIUS takes
--            GRENADE_DAMAGE, down to GRENADE_EDGE of it at the rim, and is thrown (Blaster ShotResolver.hurt: kill
--            credit, death cause "blast", the stagger).
--   molotov  a fire patch MOLOTOV_RADIUS studs for MOLOTOV_SECONDS (the Flame aura, a burst): MOLOTOV_DAMAGE every
--            MOLOTOV_TICK s to everyone it may hurt standing in it (no throw, no stagger: they walk out).
-- lob(from, to, colour, material, seconds, land) is the shared arc (Crew.CrewAbilities' flasks and grenades too).
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local AnimeFX = require(ReplicatedStorage.Combat.AnimeFX)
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
Throwables.MOLOTOV_RADIUS = 7
Throwables.MOLOTOV_SECONDS = 4.5
Throwables.MOLOTOV_TICK = 0.5
Throwables.MOLOTOV_DAMAGE = 5
local SOUND = {
	boom = HouseSounds.Explosion, -- (was the heists' Explosion (HeistShared.Config))
	glass = HouseSounds.GlassBreak, -- (was Roblox library, Pro Sound Effects "Glass Break 1" (as Crew.CrewAbilities))
	whoosh = HouseSounds.Whoosh, -- (was the cars' whoosh (Vehicles.VehicleFX))
}
local RING = { Grenade = Color3.fromRGB(255, 45, 45), Molotov = Color3.fromRGB(255, 140, 30) }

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

-- The arc (see the top): a ball from `from` to `to` over `seconds`, then `land(to)`.
function Throwables.lob(from: Vector3, to: Vector3, colour: Color3, material: Enum.Material, seconds: number, land: (Vector3) -> ())
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Shape, part.Size, part.Color, part.Material = Enum.PartType.Ball, Vector3.one * 0.7, colour, material
	part.Position = from
	part.Parent = Workspace
	local height = math.max(3, (to - from).Magnitude * 0.25)
	task.spawn(function()
		local steps = math.max(4, math.floor(seconds / 0.03))
		for i = 1, steps do
			local a = i / steps
			part.Position = from:Lerp(to, a) + Vector3.new(0, height * 4 * a * (1 - a), 0)
			task.wait(0.03)
		end
		part:Destroy()
		land(to)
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

-- The warning ring where it lands, for `seconds`.
local function ring(at: Vector3, radius: number, colour: Color3, seconds: number): BasePart
	local disc = Instance.new("Part")
	disc.Name = "ThrowableRing"
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch = true, false, false, false
	disc.Material = Enum.Material.Neon
	disc.Color = colour
	disc.Transparency = 0.6
	disc.CastShadow = false
	disc.Size = Vector3.new(0.12, radius * 2, radius * 2)
	disc.CFrame = CFrame.new(at + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Parent = Workspace
	Debris:AddItem(disc, seconds)
	return disc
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
	local boom = Instance.new("Explosion") -- (no physics: CameraShakeClient's cue)
	boom.Position, boom.BlastRadius, boom.BlastPressure, boom.DestroyJointRadiusPercent = at, Throwables.GRENADE_RADIUS, 0, 0
	boom.ExplosionType = Enum.ExplosionType.NoCraters
	boom.Visible = false
	boom.Parent = Workspace
	sound(AnimeFX.at(at, "Blast", nil, Throwables.GRENADE_RADIUS * 1.2), SOUND.boom, 0.8)
	local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
	for humanoid, d in victims(thrower, at, Throwables.GRENADE_RADIUS) do
		local falloff = math.clamp(d / Throwables.GRENADE_RADIUS, 0, 1)
		local dealt = Throwables.GRENADE_DAMAGE * (1 - (1 - Throwables.GRENADE_EDGE) * falloff)
		local root = humanoid.RootPart :: BasePart
		local away = Vector3.new(root.Position.X - at.X, 0, root.Position.Z - at.Z)
		ShotResolver.hurt(thrower, humanoid, dealt, if away.Magnitude > 0.3 then away.Unit else Vector3.xAxis,
			Throwables.GRENADE_PUSH, "Grenade")
	end
end

local function molotov(thrower: Model, at: Vector3)
	local seconds = Throwables.MOLOTOV_SECONDS
	local mark = marker(at + Vector3.new(0, 0.5, 0), seconds + 1)
	sound(mark, SOUND.glass, 0.7)
	sound(mark, SOUND.whoosh, 0.6)
	AnimeFX.at(at, "Blast", Color3.fromRGB(255, 120, 30), Throwables.MOLOTOV_RADIUS * 1.2)
	AnimeFX.aura(mark, Color3.fromRGB(255, 130, 40), seconds, Throwables.MOLOTOV_RADIUS * 0.9)
	ring(at, Throwables.MOLOTOV_RADIUS, RING.Molotov, seconds)
	local events = ServerScriptService.Blaster.Events
	task.spawn(function()
		for _ = 1, math.floor(seconds / Throwables.MOLOTOV_TICK) do
			task.wait(Throwables.MOLOTOV_TICK)
			for humanoid in victims(thrower, at, Throwables.MOLOTOV_RADIUS) do
				local amount = Throwables.MOLOTOV_DAMAGE
				humanoid:TakeDamage(amount)
				events.Tagged:Fire(thrower, humanoid, amount)
				if humanoid.Health <= 0 then
					events.Eliminated:Fire(thrower, humanoid, amount, "Molotov")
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
		ring(land, radius, RING[kind], wait)
		Throwables.lob(from, land, if kind == "Grenade" then Color3.fromRGB(60, 75, 45) else Color3.fromRGB(150, 90, 40),
			if kind == "Grenade" then Enum.Material.Metal else Enum.Material.Glass, Throwables.FLIGHT, function(at)
				if kind == "Grenade" then
					task.wait(Throwables.FUSE)
					grenade(character, at)
				else
					molotov(character, at)
				end
			end)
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

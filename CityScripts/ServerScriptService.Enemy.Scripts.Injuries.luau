-- Injuries (2026-12-17; developer: "Apply those realistic ragdoll engine to our NPCs (enemies, polices and civilians).
-- Limbs can also be cut with the right melee weapons, and you can see gunshot wounds on the people you shoot"; study:
-- Hyper Realistic Ragdoll's per-part damage; pickers in Combat.Gore's header). Every NPC hit lands here: per ray from
-- Blaster.ShotResolver (after its damage), from its blasts, and from the finishers. Players are never touched.
--   hit(humanoid, from, point, part, damage, weapon, attacker)   a wound where it went in (a hole, a blade's slash, a
--        blunt bruise; a shotgun up to SHOTGUN_WOUNDS), the clients' spurt and splat (Combat.Remotes.Gore), and the hurt
--        of the limb it hit: damage / MaxHealth x LIMB_SCALE, 1 = ruined. Total health is unchanged (picker).
--   A hurt leg limps (every walk speed the AI writes x the limp); a ruined or broken leg drops it to the crawl
--   (Enemy.Scripts.Downed) for good. A hurt arm spoils the aim (attribute AimPenalty, EnemyAI); a ruined or broken gun
--   arm drops the gun (Disarmed) and it runs (Fleeing), then collapses. Bats, crowbars and batons (BreaksBones) break
--   the bone: the elbow or knee joint lets go and the limb hangs. A heavy head hit dazes. Civilians and anyone running
--   hold the wound with a free hand (IKControl).
--   A blade (SeversLimbs: the cutting power) takes a limb off at the joint above the part it hit once that limb's hurt
--   reaches SEVER_AT / power, alive or dead; any killing blade blow may take it (chance = power); a shotgun kill within
--   POINT_BLANK tears it; a close blast tears one or two. A limb lost alive: a leg drops it to the crawl, an arm
--   disarms it and it runs; then it is Maimed (crawling, never up) and bleeds out after BLEED_OUT (the kill is the
--   attacker's). Never a crew member's limb while alive (its revive would bring it back short of one).
--   Healed back to full (a revive, a medic): the hurt, broken bones and wounds go.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Gore = require(ReplicatedStorage.Combat.Gore)
local AnimeFX = require(ReplicatedStorage.Combat.AnimeFX) -- (2026-12-21: the anime sever)
local Clips = require(ReplicatedStorage.Combat.Clips)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController) :: any
local Downed = require(script.Parent:WaitForChild("Downed")) :: any
local RunService = game:GetService("RunService")

-- The injury clips (2026-12-17, developer: "Add any injured animation to ensure the injury transition becomes seamless
-- and consider situations where you cut their hands that holds weapons or both legs where they can't walk";
-- Blender/_skill/CrimeLife/Civilians/injury_clips.py, Combat.Clips Inj*):
--   an arm off alive (or the gun arm broken): ArmLoss<side> (the jolt, curled over it, a hand to the head, a glance back)
--     straight into MaimedRun<side> (hunched over the hurt side, the free arm pumping) while it runs, RUN_SECONDS
--   a leg off or ruined: a real ragdoll fall (RagdollController.stagger) that Downed recovers straight into the crawl;
--     no legs: DragCrawl (dragged by the arms), no arms: ArmlessWorm (attribute CrawlClip, Downed plays it)
--   bleeding out while down: BleedOut from the crawl's pose, then the death
--   a hurt leg walking: Limp<side> over the legs (Action), at the body's speed / LIMP_CLIP_SPEED

local Injuries = {}
Injuries.LIMB_SCALE = 1.6
Injuries.LIMP_AT = 0.25
Injuries.LIMP_MAX = 0.55 -- share of the speed a ruined leg loses
Injuries.SEVER_AT = 0.6 -- a blade's cut, per joint: two machete chops on 100 health, one with the axe (0.75 until 2026-12-17 later)
Injuries.POINT_BLANK = 15 -- a shotgun kill this close tears something off (7 until 2026-12-17 later)
Injuries.MAX_WOUNDS = 10
Injuries.WOUND_GAP = 0.12
Injuries.SHOTGUN_WOUNDS = 3
Injuries.AIM_PENALTY = 2 -- aim error x (1 + this x the gun arm's hurt)
Injuries.HEAD_DAZE_AT = 0.6
Injuries.FLEE_TIME = 7
Injuries.FLEE_SPEED = 15
Injuries.BLEED_OUT = 25
Injuries.CLUTCH_SECONDS = 5
Injuries.CUT_GAP = 0.3
-- 2026-12-17 night (developer: "The limb system need to be more realistic ... decapitate the head by slicing off the
-- head or shotgun on the head ... when the body gets too much bullet at once, you can have a chance to shoot off the
-- limb"; pickers in Weapon and Combat Decisions):
Injuries.THROW_SPEED = 20 -- studs/s a cut limb leaves along the blow (a blast or shotgun: more)
Injuries.THROW_SPIN = 14 -- rad/s at most
Injuries.BURST_WINDOW = 0.8 -- s: gunfire on one limb within this counts as one burst
Injuries.BURST_SHARE = 1 / 5 -- of MaxHealth in one burst on one limb...
Injuries.BURST_CHANCE = 0.6 -- ...takes it off this often (alive or on the kill; the head on the kill only)
Injuries.SHOTGUN_BURST_SHARE = 1 / 3 -- (a blast is 8 pellets: its own, stricter line)
Injuries.SHOTGUN_BURST_CHANCE = 0.35
-- 2026-12-17 later (developer: "The gore system is not sensitive enough, I meant by the limbs doesn't come off easily, teh
-- decapitation is quite rare and you have to aim it precisely to get it"; picker "Generous"):
Injuries.SHOTGUN_HEAD_CHANCE = 0.9 -- a shotgun kill within POINT_BLANK whose pellets crossed the head
Injuries.SHOTGUN_LIMB_CHANCE = 0.8 -- ...else the joint nearest the blast
Injuries.HEAVY_GUN = 35 -- a gun's base damage from which a killing headshot may take the head (DMR, revolvers, heavy pistols)
Injuries.HEAVY_HEAD_CHANCE = 0.7
Injuries.BLAST_CUT_SHARE = 0.75 -- a blast kill within this share of its radius takes one or two limbs (0.5 until then)
Injuries.MAX_BRUISES = 8
Injuries.SEE_RANGE = 150
Injuries.RUN_SECONDS = 9
Injuries.SHOCK_SECONDS = 1 -- the arm-loss clip's length
Injuries.LIMP_CLIP_SPEED = 3.6 -- studs/s the limp's planted foot travels at rate 1
Injuries.LIMP_TICK = 0.15
-- A corpse is left alone (2026-12-19, developer: "Gore system still apply to corpse (can still shoot, hurt or decapitate
-- them)"): a body dead longer than KILL_GRACE (RagdollController stamps DiedAt with the Corpse tag) takes no wound, bruise
-- or cut. The killing blow itself, a shotgun's other pellets in the same instant and a car's blast on the riders it
-- killed all land inside it. Seen live: a rider shot dead in a seat was blown apart when the car went up later.
Injuries.KILL_GRACE = 0.3

local remotes = ReplicatedStorage.Combat.Remotes
local goreRemote = remotes:FindFirstChild("Gore") :: UnreliableRemoteEvent

-- the joint's child part (where both its AnimationConstraint and BallSocket sit), its parent part, and the parts below
local CHILD = { LeftShoulder = "LeftUpperArm", LeftElbow = "LeftLowerArm", LeftWrist = "LeftHand", LeftHip = "LeftUpperLeg",
	LeftKnee = "LeftLowerLeg", LeftAnkle = "LeftFoot", RightShoulder = "RightUpperArm", RightElbow = "RightLowerArm",
	RightWrist = "RightHand", RightHip = "RightUpperLeg", RightKnee = "RightLowerLeg", RightAnkle = "RightFoot", Neck = "Head" }
local PARENT = { LeftShoulder = "UpperTorso", LeftElbow = "LeftUpperArm", LeftWrist = "LeftLowerArm", LeftHip = "LowerTorso",
	LeftKnee = "LeftUpperLeg", LeftAnkle = "LeftLowerLeg", RightShoulder = "UpperTorso", RightElbow = "RightUpperArm",
	RightWrist = "RightLowerArm", RightHip = "LowerTorso", RightKnee = "RightUpperLeg", RightAnkle = "RightLowerLeg",
	Neck = "UpperTorso" }
local CHAIN = {
	LeftShoulder = { "LeftUpperArm", "LeftLowerArm", "LeftHand" }, LeftElbow = { "LeftLowerArm", "LeftHand" },
	LeftWrist = { "LeftHand" },
	RightShoulder = { "RightUpperArm", "RightLowerArm", "RightHand" }, RightElbow = { "RightLowerArm", "RightHand" },
	RightWrist = { "RightHand" },
	LeftHip = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" }, LeftKnee = { "LeftLowerLeg", "LeftFoot" }, LeftAnkle = { "LeftFoot" },
	RightHip = { "RightUpperLeg", "RightLowerLeg", "RightFoot" }, RightKnee = { "RightLowerLeg", "RightFoot" },
	RightAnkle = { "RightFoot" },
	Neck = { "Head" },
}
local LIMB_OF_JOINT = { LeftShoulder = "LeftArm", LeftElbow = "LeftArm", LeftWrist = "LeftArm", RightShoulder = "RightArm",
	RightElbow = "RightArm", RightWrist = "RightArm", LeftHip = "LeftLeg", LeftKnee = "LeftLeg", LeftAnkle = "LeftLeg",
	RightHip = "RightLeg", RightKnee = "RightLeg", RightAnkle = "RightLeg", Neck = "Head" }
local LIMBS = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }

type State = {
	hurt: { [string]: number }, wounds: { BasePart }, lastWound: number, burst: number,
	limp: number, base: number?, lastSet: number?, writing: boolean?,
	broken: { [string]: boolean }, attacker: Instance?, dazedAt: number, conns: { RBXScriptConnection }, cutAt: number,
	humanoid: Humanoid, tracks: { [string]: AnimationTrack }, run: AnimationTrack?, runUntil: number,
	fire: { [string]: { t: number, dmg: number, n: number, rolled: boolean } }, bruises: { BasePart },
	pellets: { t: number, parts: { [string]: boolean } }, cut: { [string]: number },
}
local states: { [Model]: State } = {}

local function isCrew(model: Model): boolean
	return model:GetAttribute("Faction") == "Crew"
end

local function isCivilian(model: Model): boolean
	return CollectionService:HasTag(model, "Civilian") or CollectionService:HasTag(model, "Witness")
end

local function aiFor(humanoid: Humanoid): any?
	local EnemyAI = require(script.Parent.EnemyAI) :: any -- (lazy: EnemyAI requires the ShotResolver that requires this)
	for _, ai in EnemyAI.getLive() do
		if ai.humanoid == humanoid then
			return ai
		end
	end
	return nil
end

-- the clients within SEE_RANGE: (kind, at, normal, dir, style, damage)
local function tell(at: Vector3, ...)
	if not goreRemote then
		return
	end
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - at).Magnitude <= Injuries.SEE_RANGE then
			goreRemote:FireClient(player, ...)
		end
	end
end

local function forget(model: Model)
	local s = states[model]
	if s then
		states[model] = nil
		for _, c in s.conns do
			c:Disconnect()
		end
	end
end

local function setLimp(humanoid: Humanoid, s: State)
	if s.base and humanoid.WalkSpeed > 0 then
		s.writing = true
		s.lastSet = s.base * s.limp
		humanoid.WalkSpeed = s.lastSet :: number
		s.writing = false
	end
end

local function stateOf(model: Model, humanoid: Humanoid): State
	local existing = states[model]
	if existing then
		return existing
	end
	local s: State = { hurt = {}, wounds = {}, lastWound = 0, burst = 0, limp = 1, broken = {}, dazedAt = 0, conns = {}, cutAt = 0,
		humanoid = humanoid, tracks = {}, runUntil = 0, fire = {}, bruises = {}, pellets = { t = 0, parts = {} }, cut = {} }
	states[model] = s
	s.base = humanoid.WalkSpeed
	-- the limp: every walk speed the AI (or anyone) writes comes out x the limp; the crawl keeps its own
	table.insert(s.conns, humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		local v = humanoid.WalkSpeed
		if s.writing or v == s.lastSet then
			return
		end
		s.base = v
		if s.limp < 1 and v > 0 and not Downed.isDown(model) then
			setLimp(humanoid, s)
		end
	end))
	table.insert(s.conns, humanoid.HealthChanged:Connect(function(health)
		if health >= humanoid.MaxHealth * 0.95 and next(s.hurt) then
			Injuries.heal(model)
		end
	end))
	table.insert(s.conns, model.AncestryChanged:Connect(function()
		if not model.Parent then
			forget(model)
		end
	end))
	return s
end

-- the body parts (the ray finds the skin, not a hat)
local function bodyParts(model: Model): { BasePart }
	local list = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and Gore.LIMB[child.Name] and child.CanQuery then
			table.insert(list, child)
		end
	end
	return list
end

-- Where the round went in: the body part, the point and the surface's normal (a ray from `from` through `point`
-- against the body alone; a player's claimed shot carries a point at the body's depth, not on its skin).
local function surfaceHit(model: Model, from: Vector3, point: Vector3, part: Instance?): (BasePart?, Vector3, Vector3)
	local dir = point - from
	if dir.Magnitude > 0.05 then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = bodyParts(model)
		local result = Workspace:Raycast(from, dir.Unit * (dir.Magnitude + 6), params)
		if result and result.Instance:IsA("BasePart") then
			return result.Instance, result.Position, result.Normal
		end
	end
	local fallback = if part and part:IsA("BasePart") and part.Parent == model and Gore.LIMB[part.Name] then part
		else model:FindFirstChild("UpperTorso") :: BasePart?
	if not fallback then
		return nil, point, Vector3.yAxis
	end
	local out = if dir.Magnitude > 0.05 then -dir.Unit else fallback.CFrame.LookVector
	return fallback, fallback.Position + out * math.min(fallback.Size.X, fallback.Size.Z) * 0.5, out
end

-- (outerHit, the wound on the first visible surface a round met, went 2026-12-18: hats, hair, beards and backpacks are
-- MeshParts with Box collision (a ponytail's box 1.5 x 3.1 x 2.3 studs), so the wound sat on an invisible box in the air;
-- developer: "Bullet shot decals float on face and body, I want it ON the surface of the body". Wounds go on the body.)

local function goreTag(instance: Instance)
	CollectionService:AddTag(instance, Gore.TAG)
end

local function cosmeticPart(name: string, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow, p.Anchored = false, false, false, true, false, false
	return p
end

local function weldTo(p: BasePart, host: BasePart)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = host, p
	weld.Parent = p
	p.Parent = host
end

local function dripper(host: BasePart, rate: number, seconds: number, speed: number?)
	local e = Instance.new("ParticleEmitter")
	e.Name = "GoreDrip"
	e.Texture = Gore.TEXTURE.Drop
	e.Color = ColorSequence.new(Gore.DROP, Gore.DARK)
	e.LightInfluence = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.09), NumberSequenceKeypoint.new(1, 0.06) })
	e.Lifetime = NumberRange.new(0.45, 0.8)
	e.Speed = NumberRange.new(speed or 0.4, (speed or 0.4) * 1.6)
	e.SpreadAngle = Vector2.new(if speed then 18 else 40, if speed then 18 else 40)
	e.EmissionDirection = if speed then Enum.NormalId.Right else Enum.NormalId.Front
	e.Acceleration = Vector3.new(0, -70, 0)
	e.Rate = rate
	e.Parent = host
	goreTag(e)
	task.delay(seconds, function()
		if e.Parent then
			e.Enabled = false
		end
	end)
	return e
end

-- Wounds and bruises lie ON the body (2026-12-18, developer: "Bullet shot decals float on face and body, I want it ON
-- the surface of the body"). Measured: hats, hair, beards and backpacks are MeshParts with Box collision (a ponytail's box
-- 1.5 x 3.1 x 2.3 studs), and the wound went on the first thing the round met, so it hung on an invisible box in the air;
-- a flat mark near an edge also stuck out past the body. Now a mark goes on the body part only, flush on the face it
-- hit and kept inside that face's edges (smaller on a face too narrow for it); on the round head (a mesh, not a box)
-- it is smaller and sits on the hit point. (A Texture painted on the part was tried first: on a MeshPart its tiles do
-- not follow the face's studs, three wounds on a torso drew one, half a stud off.)
local FACES = {
	Vector3.new(0, 0, -1), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 1, 0),
	Vector3.new(0, -1, 0),
}
Injuries.HEAD_MARK = 0.75 -- a mark on the head: this share of its size
local function boxLike(part: BasePart): boolean
	return not part:IsA("MeshPart") or (part :: MeshPart).CollisionFidelity == Enum.CollisionFidelity.Box
end

-- Where a mark `size` studs across sits on `part` for a hit at `at` with `normal`: its CFrame (facing out, top up) and
-- its size.
local function place(part: BasePart, at: Vector3, normal: Vector3, size: number): (CFrame, number)
	if not boxLike(part) then
		local s = size * Injuries.HEAD_MARK
		return CFrame.lookAt(at + normal * 0.015, at + normal * 2, Vector3.yAxis), s
	end
	local nLocal = part.CFrame:VectorToObjectSpace(normal)
	local face, best = FACES[1], -math.huge
	for _, f in FACES do
		local d = f:Dot(nLocal)
		if d > best then
			face, best = f, d
		end
	end
	local half = part.Size / 2
	local p = part.CFrame:PointToObjectSpace(at)
	-- the face's own extent on its two in-plane axes; the mark shrinks to fit a narrow face (a hand, a foot's top)
	local room = math.huge
	for _, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		if math.abs(axis:Dot(face)) < 0.5 then
			room = math.min(room, math.abs(axis:Dot(half)))
		end
	end
	local s = math.min(size, room * 2 * 0.95)
	local r = s / 2
	local function clampOn(v: number, h: number): number
		return math.clamp(v, -(h - r), h - r)
	end
	local onFace = Vector3.new(
		if math.abs(face.X) > 0.5 then face.X * half.X else clampOn(p.X, half.X),
		if math.abs(face.Y) > 0.5 then face.Y * half.Y else clampOn(p.Y, half.Y),
		if math.abs(face.Z) > 0.5 then face.Z * half.Z else clampOn(p.Z, half.Z))
	local world = part.CFrame:PointToWorldSpace(onFace)
	local out = part.CFrame:VectorToWorldSpace(face)
	local up = if math.abs(out.Y) > 0.9 then part.CFrame.LookVector else Vector3.yAxis
	return CFrame.lookAt(world + out * 0.012, world + out * 2, up), s
end
Injuries._place = place

local WOUND_SIZE = { shot = Vector3.new(0.55, 0.55, 0.05), slash = Vector3.new(1.15, 0.45, 0.05),
	bruise = Vector3.new(0.85, 0.85, 0.05), blast = Vector3.new(0.95, 0.95, 0.05) }

local function addWound(s: State, part: BasePart, at: Vector3, normal: Vector3, kind: string): BasePart
	local size = WOUND_SIZE[kind] or WOUND_SIZE.shot
	local cf, across = place(part, at, normal, math.max(size.X, size.Y))
	local k = across / math.max(size.X, size.Y)
	local p = cosmeticPart("Wound", Vector3.new(size.X * k, size.Y * k, 0.05))
	p.Transparency = 1
	-- the decal's top toward the sky, so its drips run down; a blade's slash lies at a slant (a slant shrinks it to fit)
	local roll = if kind == "slash" then math.rad(math.random(-50, 50)) else math.rad(math.random(-15, 15))
	p.CFrame = cf * CFrame.Angles(0, 0, roll)
	local decal = Instance.new("Decal")
	decal.Texture = if kind == "slash" then Gore.TEXTURE.Slash elseif kind == "bruise" then Gore.TEXTURE.Splat else Gore.TEXTURE.Wound
	decal.Color3 = if kind == "bruise" then Gore.BRUISE else Gore.COLOR
	decal.Transparency = if kind == "bruise" then 0.45 else 0
	decal.Face = Enum.NormalId.Front
	decal.Parent = p
	p:SetAttribute("Kind", kind)
	weldTo(p, part)
	goreTag(p)
	table.insert(s.wounds, p)
	if #s.wounds > Injuries.MAX_WOUNDS then
		local old = table.remove(s.wounds, 1)
		if old then
			old:Destroy()
		end
	end
	return p
end

-- How far `part`'s box reaches from its centre along `dir` (a unit vector): where a cap on that side sits.
local function reach(part: BasePart, dir: Vector3): number
	local d = part.CFrame:VectorToObjectSpace(dir)
	return math.abs(d.X) * part.Size.X / 2 + math.abs(d.Y) * part.Size.Y / 2 + math.abs(d.Z) * part.Size.Z / 2
end

-- A clean purple cap on a cut (stylised: no bone, no meat), on `host`'s surface toward the joint `at`, facing out
-- along the part's own axis (not the lost piece's, which a bent elbow points elsewhere); the body's side bleeds.
local function stump(host: BasePart, at: Vector3, width: number, limbSide: boolean)
	local outward = at - host.Position
	outward = if outward.Magnitude > 0.05 then outward.Unit else host.CFrame.UpVector
	at = host.Position + outward * reach(host, outward) * 0.95
	local d = math.clamp(width * 0.85, 0.35, 1.2)
	local cap = cosmeticPart("Stump", Vector3.new(0.1, d, d))
	cap.Shape = Enum.PartType.Cylinder
	cap.Color = Gore.DARK
	cap.Material = Enum.Material.SmoothPlastic
	local up = if math.abs(outward.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
	local side = outward:Cross(up).Unit
	cap.CFrame = CFrame.fromMatrix(at, outward, side)
	local face = Instance.new("Decal")
	face.Texture = Gore.TEXTURE.Stump
	face.Color3 = Gore.COLOR
	face.Face = Enum.NormalId.Right -- (the cylinder's round face along +X = outward)
	face.Parent = cap
	cap:SetAttribute("LimbSide", limbSide)
	weldTo(cap, host)
	goreTag(cap)
	CollectionService:AddTag(cap, Gore.STUMP_TAG)
	if not limbSide then
		-- a spurt, then a steady run, then drips
		local spurt = dripper(cap, 45, 1.6, 9)
		task.delay(1.7, function()
			if spurt.Parent then
				spurt.Rate, spurt.Enabled = 10, true
				spurt.Speed = NumberRange.new(2, 4)
				task.delay(6, function()
					if spurt.Parent then
						spurt.Rate = 3
						task.delay(10, function()
							if spurt.Parent then
								spurt.Enabled = false
							end
						end)
					end
				end)
			end
		end)
	else
		dripper(cap, 4, 4)
	end
end

-- Still joined at `jointName` (its child has the joint, its parent is no cut piece itself).
local function cuttable(model: Model, jointName: string): boolean
	local child = model:FindFirstChild(CHILD[jointName] or "")
	local parent = model:FindFirstChild(PARENT[jointName] or "")
	return child ~= nil and parent ~= nil and parent:IsA("BasePart") and not CollectionService:HasTag(parent, Gore.SEVERED_TAG)
		and (child:FindFirstChild(jointName) ~= nil or child:FindFirstChild(jointName .. "BallSocket") ~= nil)
end

-- The joint a blade, a shotgun or a blast cuts for a blow at `at` on `part` (2026-12-17 later, picker "Generous";
-- developer: "the limbs doesn't come off easily, teh decapitation is quite rare and you have to aim it precisely"). A limb
-- or the head: its own (Gore.CUT_JOINT). Most blows land on the torso, which has none: the upper torso's top half cuts at
-- the neck or a shoulder, whichever is nearer the blow; its lower half the shoulder on that side; the lower torso the hip
-- on that side. Only joints still on; nil when none is left there.
function Injuries.cutJoint(model: Model, part: BasePart, at: Vector3): string?
	local own = Gore.CUT_JOINT[part.Name]
	if own then
		return own
	end
	local here = part.CFrame:PointToObjectSpace(at)
	local candidates
	if part.Name == "UpperTorso" then
		candidates = if here.Y >= 0 then { "Neck", "LeftShoulder", "RightShoulder" }
			else { if here.X < 0 then "LeftShoulder" else "RightShoulder" }
	elseif part.Name == "LowerTorso" then
		candidates = { if here.X < 0 then "LeftHip" else "RightHip" }
	else
		return nil
	end
	local best, bestDistance = nil, math.huge
	for _, jointName in candidates do
		if cuttable(model, jointName) then
			local parent = model:FindFirstChild(PARENT[jointName]) :: BasePart
			local attachment = parent:FindFirstChild(jointName .. "RigAttachment") :: Attachment?
			local where = if attachment then attachment.WorldPosition else (model:FindFirstChild(CHILD[jointName]) :: BasePart).Position
			local distance = (where - at).Magnitude
			if distance < bestDistance then
				best, bestDistance = jointName, distance
			end
		end
	end
	return best
end

-- Cuts `model` at `jointName` (Combat.Gore.CUT_JOINT): the joint's AnimationConstraint and BallSocket go, the parts
-- below fall as one piece (bullets pass through it: CanQuery off), both sides get a cap. False when there is nothing to
-- cut there (gone already, or a joint above it went first). The piece is thrown along `push` at `speed` (THROW_SPEED)
-- with a spin (picker "Limbs fly with the blow"); GoreClient gives it a trail and a pool where it lands.
function Injuries.sever(model: Model, jointName: string, push: Vector3?, speed: number?): boolean
	-- a crew member's 3D clothes are one skinned mesh: with a limb's joint gone its sleeve would stay on the body and the
	-- arm fly off bare, so only the head comes off (2026-12-24)
	if jointName ~= "Neck" and model:FindFirstChild("Clothes3D") then
		return false
	end
	local child = model:FindFirstChild(CHILD[jointName] or "")
	local parent = model:FindFirstChild(PARENT[jointName] or "")
	-- (a cut piece is known by its SeveredLimb tag: CanQuery was the test until 2026-12-18, but a car's NPC driver has
	-- CanQuery off on every part, so nothing on it could be cut)
	if not (child and parent and child:IsA("BasePart") and parent:IsA("BasePart")) or CollectionService:HasTag(parent, Gore.SEVERED_TAG) then
		return false
	end
	local anim = child:FindFirstChild(jointName)
	local ball = child:FindFirstChild(jointName .. "BallSocket")
	if not (anim or ball) then
		return false
	end
	local attachment = parent:FindFirstChild(jointName .. "RigAttachment") :: Attachment?
	local at = if attachment then attachment.WorldPosition else child.Position
	-- (2026-12-21, Combat.AnimeFX v2) the anime sever every client sees: a purple arc spray, a white cut flash, droplets
	AnimeFX.at(at, if jointName == "Neck" then "Decap" else "Sever", nil, if jointName == "Neck" then 5 else 4)
	-- every piece below the cut remembers where it sat on `parent` (GoreClient puts it back there with Gore off)
	for _, name in CHAIN[jointName] do
		local piece = model:FindFirstChild(name)
		if piece and piece:IsA("BasePart") and piece:GetAttribute("CutFrom") == nil then -- (cut lower down already: keeps its own)
			piece:SetAttribute("CutFrom", parent.Name)
			piece:SetAttribute("CutOffset", parent.CFrame:ToObjectSpace(piece.CFrame))
		end
	end
	if anim then
		anim:Destroy()
	end
	if ball then
		ball:Destroy()
	end
	for _, name in CHAIN[jointName] do
		local piece = model:FindFirstChild(name)
		if piece and piece:IsA("BasePart") then
			piece.CanQuery, piece.CanTouch, piece.CanCollide, piece.Massless = false, false, true, false
			piece.CollisionGroup = "Ragdoll" -- (RagdollController's group: the floor, never other bodies)
			CollectionService:AddTag(piece, Gore.SEVERED_TAG)
		end
	end
	local outward = child.Position - at
	outward = if outward.Magnitude > 0.05 then outward.Unit else -parent.CFrame.UpVector
	local along = ((push or outward) + outward * 0.35).Unit
	local throw = along * (speed or Injuries.THROW_SPEED) + Vector3.new(0, 9, 0)
	local spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * Injuries.THROW_SPIN
	-- the cut splits the body in two assemblies and both fall back to automatic ownership: a near player's screen took
	-- them, where a body is in the Corpse group (CorpseClient: no collision with the floor), and they fell through the
	-- world (every cut body gone in 2 s, 2026-12-17 night). Server-owned again, now and once the split settles.
	local function pin()
		for _, d in model:GetChildren() do
			if d:IsA("BasePart") and not d.Anchored then
				pcall(d.SetNetworkOwner, d, nil)
			end
		end
	end
	pin()
	task.defer(pin)
	for _, name in CHAIN[jointName] do
		local piece = model:FindFirstChild(name)
		if piece and piece:IsA("BasePart") then
			piece.AssemblyLinearVelocity = throw
			piece.AssemblyAngularVelocity = spin
		end
	end
	local width = math.min(child.Size.X, child.Size.Z)
	stump(parent, at, width, false)
	stump(child, at, width, true)
	model:SetAttribute("LimbLost", true)
	model:SetAttribute("LimbLostAt", Workspace:GetServerTimeNow())
	model:SetAttribute("Lost" .. LIMB_OF_JOINT[jointName], true) -- (the crawl it can still do: crawlClip)
	tell(at, "sever", at, outward, push or outward, "sever", 0, jointName, model) -- (the joint and body: CombatAudio.gore)
	return true
end

-- A bruise (2026-12-17 night, picker "NPCs, kept with Gore off"): a coloured blotch on the skin where a strong blow
-- landed, sized and darkened by `strength` (0..1); not tagged Gore (it stays with Gore off), tagged Bruise; at most
-- MAX_BRUISES a body, the oldest goes; healed away with the rest.
local function bruise(s: State, part: BasePart, at: Vector3, normal: Vector3, strength: number)
	strength = math.clamp(strength, 0.2, 1)
	local cf, size = place(part, at, normal, 0.55 + 0.75 * strength)
	local p = cosmeticPart("Bruise", Vector3.new(size, size * (0.8 + math.random() * 0.2), 0.05))
	p.Transparency = 1
	p.CFrame = cf * CFrame.Angles(0, 0, math.random() * math.pi * 2)
	local decal = Instance.new("Decal")
	decal.Texture = Gore.TEXTURE.Bruise
	decal.Transparency = 0.45 - 0.35 * strength
	decal.Face = Enum.NormalId.Front
	decal.Parent = p
	weldTo(p, part)
	CollectionService:AddTag(p, Gore.BRUISE_TAG)
	table.insert(s.bruises, p)
	if #s.bruises > Injuries.MAX_BRUISES then
		local old = table.remove(s.bruises, 1)
		if old then
			old:Destroy()
		end
	end
	return p
end

-- A bone broken by a blunt weapon: the elbow or knee lets go (its BallSocket holds), so the limb hangs.
local function breakBone(model: Model, s: State, limb: string)
	local jointName = Gore.BREAK_JOINT[limb]
	local child = jointName and model:FindFirstChild(CHILD[jointName])
	local anim = child and child:FindFirstChild(jointName)
	if anim and anim:IsA("AnimationConstraint") and not s.broken[jointName] then
		s.broken[jointName] = true
		anim.Enabled = false
		model:SetAttribute("Broken" .. limb, true)
		local at = (child :: BasePart).Position -- (the crack, 2026-12-17 later: CombatAudio.gore "bone")
		tell(at, "bone", at, Vector3.yAxis, Vector3.yAxis, "bone", 0, nil, model)
	end
end

-- Holds the wound with the hand on the wound's own side (an IKControl on the humanoid) for `seconds`. Never across the
-- body: at R15 proportions any hand brought across the chest sinks the forearm into it (searched in Blender,
-- 2026-12-17), so a wound on an arm or the head is not held.
local function clutch(model: Model, humanoid: Humanoid, wound: BasePart, seconds: number)
	local host = wound.Parent :: Instance
	local limb = Gore.LIMB[host.Name]
	local side
	if limb == "LeftLeg" or limb == "RightLeg" then
		side = if limb == "LeftLeg" then "Left" else "Right"
	elseif limb == "Torso" and host:IsA("BasePart") then
		side = if host.CFrame:PointToObjectSpace(wound.Position).X < 0 then "Left" else "Right"
	else
		return
	end
	local upper = model:FindFirstChild(side .. "UpperArm")
	local lower = model:FindFirstChild(side .. "LowerArm")
	local hand = model:FindFirstChild(side .. "Hand")
	local shoulder = upper and upper:FindFirstChild(side .. "Shoulder")
	local elbow = lower and lower:FindFirstChild(side .. "Elbow")
	if not (hand and shoulder and elbow and (elbow :: AnimationConstraint).Enabled) then
		return -- that arm is cut or broken
	end
	local target = wound:FindFirstChild("Hold")
	if not target then
		target = Instance.new("Attachment")
		target.Name = "Hold"
		target.Parent = wound
	end
	local control = humanoid:FindFirstChild("ClutchIK") :: any
	if not control then
		control = Instance.new("IKControl")
	end
	control.Name = "ClutchIK"
	control.Type = Enum.IKControlType.Position
	control.ChainRoot = upper
	control.EndEffector = hand
	control.Target = target
	control.Weight = 0.85
	control.Enabled = true
	control.Parent = humanoid
	local token = (control:GetAttribute("Token") or 0) + 1
	control:SetAttribute("Token", token)
	task.delay(seconds, function()
		if control.Parent and control:GetAttribute("Token") == token then
			control.Enabled = false
		end
	end)
end

-- A clip from Combat.Clips on this body (one track per use, cached on its state).
local function clip(humanoid: Humanoid, s: State, use: string, looped: boolean, priority: Enum.AnimationPriority?): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local track = animator and Clips.track(animator, use, s.tracks)
	if track then
		track.Looped = looped
		track.Priority = priority or Enum.AnimationPriority.Action4
	end
	return track
end

-- Out of the fight for a run's clip: down, being finished, a ragdoll or dead.
local function grounded(model: Model, humanoid: Humanoid): boolean
	return humanoid.Health <= 0 or Downed.isDown(model) or model:GetAttribute("TakenDown") == true
		or RagdollController.isRagdolled(model)
end

-- The arm just lost (or the gun arm broken): the jolt, then the maimed run while it runs (the limp loop stops it).
local function shock(model: Model, humanoid: Humanoid, s: State, limb: string)
	if grounded(model, humanoid) then
		return -- (a standing body's clip, never over a crawl or a ragdoll)
	end
	local side = if limb == "LeftArm" then "L" else "R"
	local loss = clip(humanoid, s, "ArmLoss" .. side, false)
	local run = clip(humanoid, s, "MaimedRun" .. side, true)
	s.runUntil = os.clock() + Injuries.RUN_SECONDS
	if loss then
		loss:Play(0.05)
	end
	if run then
		task.delay(if loss and loss.Length > 0 then loss.Length - 0.12 else 0.9, function()
			if model.Parent and not grounded(model, humanoid) and os.clock() < s.runUntil then
				run:Play(0.15) -- (ArmLoss ends on its first pose)
				s.run = run
			end
		end)
	end
end

-- A real fall before the crawl: a ragdoll stagger that Downed recovers straight into the crawl's first pose.
local function fall(model: Model, from: Vector3?)
	if RagdollController.isRagdolled(model) or model:GetAttribute("GettingUp") then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local away = if from then (root.Position - from) * Vector3.new(1, 0, 1) else -root.CFrame.LookVector
	away = if away.Magnitude > 0.1 then away.Unit else -root.CFrame.LookVector
	root.Anchored = false -- (a civilian's root is held while it stands)
	RagdollController.stagger(model, 0.6, { keepMomentum = true, push = away * 7 + Vector3.new(0, 5, 0) })
end

-- Which crawl a Maimed body can do: none without legs (dragged by the arms), none without arms (the worm).
local function crawlClip(model: Model, s: State?): string?
	local function out(limb: string): boolean
		return model:GetAttribute("Lost" .. limb) == true or model:GetAttribute("Broken" .. limb) == true
			or (s ~= nil and (s.hurt[limb] or 0) >= 1)
	end
	if model:GetAttribute("LostLeftArm") and model:GetAttribute("LostRightArm") then
		return "ArmlessWorm"
	elseif out("LeftLeg") and out("RightLeg") then
		return "DragCrawl"
	end
	return nil
end

local function bleedOut(model: Model, humanoid: Humanoid)
	local s = states[model]
	if not model.Parent or humanoid.Health <= 0 or model:GetAttribute("TakenDown") then
		return
	end
	-- down and crawling: the last reach and the head on the floor, then the death
	local last = s and Downed.isDown(model) and clip(humanoid, s, "BleedOut", false)
	if last then
		Downed.hold(model)
		for _, track in humanoid:FindFirstChildOfClass("Animator"):GetPlayingAnimationTracks() do
			if track ~= last and track.Priority == Enum.AnimationPriority.Action4 then
				track:Stop(0.3)
			end
		end
		last:Play(0.3)
		task.wait(if last.Length > 0 then last.Length else 1.8)
		if not model.Parent or humanoid.Health <= 0 or model:GetAttribute("TakenDown") then
			return
		end
	elseif not Downed.isDown(model) then
		fall(model, nil)
	end
	local amount = humanoid.Health
	humanoid:TakeDamage(amount)
	local attacker = s and s.attacker
	if attacker and attacker.Parent then
		local events = ServerScriptService.Blaster.Events
		events.Tagged:Fire(attacker, humanoid, amount)
		events.Eliminated:Fire(attacker, humanoid, amount, "Bleed")
	end
end

-- Down for good: the crawl that never gets up (Downed keeps a Maimed body down), then it bleeds out.
local function collapse(model: Model, humanoid: Humanoid, from: Vector3?)
	if humanoid.Health <= 0 then
		return
	end
	if model:GetAttribute("Maimed") then
		-- down already: a second leg or both arms gone changes how it crawls
		local style = crawlClip(model, states[model])
		if style and style ~= model:GetAttribute("CrawlClip") then
			model:SetAttribute("CrawlClip", style)
			Downed.restyle(model)
		end
		return
	end
	model:SetAttribute("Maimed", true)
	model:SetAttribute("CrawlClip", crawlClip(model, states[model]))
	fall(model, from)
	Downed.start(model, from)
	local root = humanoid.RootPart
	if root then
		root:SetAttribute("StunnedUntil", os.clock() + Injuries.BLEED_OUT + 5)
	end
	task.delay(Injuries.BLEED_OUT, bleedOut, model, humanoid)
end

-- Runs (an AI fighter that lost its gun arm): away from `from` for FLEE_TIME, holding the wound, then collapses.
local function flee(model: Model, humanoid: Humanoid, from: Vector3?)
	local root = humanoid.RootPart
	if not root or model:GetAttribute("Fleeing") or model:GetAttribute("Maimed") then
		return
	end
	model:SetAttribute("Fleeing", true)
	root:SetAttribute("StunnedUntil", math.max(root:GetAttribute("StunnedUntil") or 0, os.clock() + Injuries.FLEE_TIME))
	task.spawn(function()
		local t0 = os.clock()
		while model.Parent and humanoid.Health > 0 and os.clock() - t0 < Injuries.FLEE_TIME and not Downed.isDown(model)
			and not model:GetAttribute("TakenDown") do
			local away = if from then Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z) else -root.CFrame.LookVector
			away = if away.Magnitude > 0.1 then away.Unit else -root.CFrame.LookVector
			humanoid.WalkSpeed = Injuries.FLEE_SPEED
			humanoid:MoveTo(root.Position + away * 12)
			task.wait(0.4)
		end
		model:SetAttribute("Fleeing", nil)
		if model.Parent and humanoid.Health > 0 and not Downed.isDown(model) and not model:GetAttribute("TakenDown") then
			collapse(model, humanoid, from)
		end
	end)
end

-- The gun leaves the hand (its grip weld goes; the Tool stays in the model, so the AI's reference holds), and the AI
-- may not fire again (EnemyAI's _fireOnce reads Disarmed). A cut-off gun hand keeps its gun: it falls with the arm.
local function disarm(model: Model)
	if model:GetAttribute("Disarmed") then
		return
	end
	model:SetAttribute("Disarmed", true)
	local hand = model:FindFirstChild("RightHand")
	if hand and CollectionService:HasTag(hand, Gore.SEVERED_TAG) then
		return
	end
	local grip = hand and hand:FindFirstChild("RightGrip")
	if grip then
		grip:Destroy()
	end
	local tool = model:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		-- (the handle alone colliding let a pistol drop through the floor: every visible part lands)
		for _, d in (tool :: Tool):GetDescendants() do
			if d:IsA("BasePart") then
				d.CollisionGroup = "Ragdoll"
				d.CanCollide = d == handle or d.Transparency < 1
			end
		end
		pcall(handle.SetNetworkOwner, handle, nil)
	end
end

-- After a limb is lost alive: a leg drops it for good; an arm disarms it and it runs (a civilian runs on its own).
local function afterLoss(model: Model, humanoid: Humanoid, limb: string, from: Vector3?)
	if humanoid.Health <= 0 then
		return
	end
	if limb == "LeftLeg" or limb == "RightLeg" or Downed.isDown(model) or model:GetAttribute("Maimed") then
		collapse(model, humanoid, from) -- (down already: it only changes how it crawls)
		return
	end
	local s = states[model]
	if s then
		shock(model, humanoid, s, limb)
	end
	if isCivilian(model) then
		task.delay(Injuries.BLEED_OUT, bleedOut, model, humanoid)
	else
		if limb == "RightArm" then
			disarm(model) -- (the gun hand: an off arm lost leaves the gun in hand, held while it runs)
		end
		if aiFor(humanoid) then
			flee(model, humanoid, from)
		else
			-- (a guard with no AI to run with drops after the jolt: its ragdoll would stop the clip at once)
			task.delay(Injuries.SHOCK_SECONDS, collapse, model, humanoid, from)
		end
	end
end

local function setAim(model: Model, s: State)
	local arm = math.max(s.hurt.RightArm or 0, (s.hurt.LeftArm or 0) * 0.5)
	model:SetAttribute("AimPenalty", if arm > 0.05 then 1 + Injuries.AIM_PENALTY * math.min(arm, 1) else nil)
end

-- What the limb's hurt does to a living body.
local function applyHurt(model: Model, humanoid: Humanoid, s: State, limb: string, blunt: boolean, from: Vector3?)
	local h = s.hurt[limb] or 0
	model:SetAttribute("Hurt" .. limb, math.round(math.min(h, 1) * 100) / 100)
	local crew = isCrew(model)
	local ruined = h >= 1 or (blunt and h >= 0.5)
	if limb == "LeftLeg" or limb == "RightLeg" then
		local worst = math.max(s.hurt.LeftLeg or 0, s.hurt.RightLeg or 0)
		s.limp = if worst >= Injuries.LIMP_AT then 1 - Injuries.LIMP_MAX * math.min(worst, 1) else 1
		setLimp(humanoid, s)
		if ruined and not crew then
			if blunt then
				breakBone(model, s, limb)
			end
			collapse(model, humanoid, from)
		end
	elseif limb == "LeftArm" or limb == "RightArm" then
		setAim(model, s)
		if ruined and not crew then
			if blunt then
				breakBone(model, s, limb)
			end
			if limb == "RightArm" and not isCivilian(model) and not model:GetAttribute("Disarmed") then
				disarm(model)
				shock(model, humanoid, s, limb)
				if aiFor(humanoid) then
					flee(model, humanoid, from)
				else
					task.delay(Injuries.SHOCK_SECONDS, collapse, model, humanoid, from)
				end
			end
		end
	elseif limb == "Head" and h >= Injuries.HEAD_DAZE_AT and os.clock() - s.dazedAt > 5 and not crew then
		s.dazedAt = os.clock()
		local HitReaction = require(script.Parent.HitReaction) :: any
		HitReaction.daze(humanoid, 1.5)
	end
end

local function npcBody(humanoid: Humanoid): Model?
	local model = humanoid.Parent
	if model and model:IsA("Model") and not Players:GetPlayerFromCharacter(model) and model:FindFirstChild("UpperTorso") then
		local diedAt = model:GetAttribute("DiedAt")
		if humanoid.Health <= 0 and typeof(diedAt) == "number" and workspace:GetServerTimeNow() - diedAt > Injuries.KILL_GRACE then
			return nil -- a corpse (KILL_GRACE)
		end
		return model
	end
	return nil
end

-- One ray's hit on an NPC (ShotResolver, after its damage). `from` is the shot's origin, `point` where the ray met the
-- body, `damage` what it dealt, `attacker` the Player or NPC model.
function Injuries.hit(humanoid: Humanoid, from: Vector3, point: Vector3, part: Instance?, damage: number, weapon: Instance?,
	attacker: Instance?)
	local model = npcBody(humanoid)
	if not model or model:GetAttribute("TakenDown") then
		return
	end
	local s = stateOf(model, humanoid)
	s.attacker = attacker or s.attacker
	local bodyPart, at, normal = surfaceHit(model, from, point, part)
	if not bodyPart then
		return
	end
	local limb = Gore.LIMB[bodyPart.Name]
	local category = weapon and weapon:GetAttribute("Category")
	local melee = weapon ~= nil and weapon:GetAttribute("meleeHitEffect") ~= nil
	local power = weapon and weapon:GetAttribute(Gore.SEVERS_ATTRIBUTE)
	local blunt = weapon ~= nil and weapon:GetAttribute(Gore.BREAKS_ATTRIBUTE) == true
	local kind = if typeof(power) == "number" then "slash" elseif melee then "bruise" else "shot"
	local dir = at - from
	dir = if dir.Magnitude > 0.01 then dir.Unit else -normal

	local now = os.clock()
	if now - s.lastWound >= Injuries.WOUND_GAP then
		s.burst = 0
	end
	if s.burst < (if category == "Shotgun" then Injuries.SHOTGUN_WOUNDS else 1) then
		s.burst += 1
		s.lastWound = now
		if kind == "bruise" then
			-- a blunt blow or a punch: a bruise on the skin, no blood (2026-12-17 night)
			bruise(s, bodyPart, at, normal, damage / 40)
		else
			local wound = addWound(s, bodyPart, at, normal, kind) -- (on the body, never a hat's box: see place)
			dripper(wound, 3, 6)
			-- (+ the sound's kind and the body, 2026-12-17 later: Combat.CombatAudio.gore; a blade by its power: the knife
			-- stabs, the machete slashes, the axe chops)
			local sfx = if kind == "slash" and typeof(power) == "number"
				then (if power < 0.8 then "stab" elseif power > 1.1 then "chop" else "slash") else kind
			tell(wound.Position, "hit", wound.Position, wound.CFrame.LookVector, dir, kind, damage, sfx, model) -- (on the clothes if any)
			if humanoid.Health > 0 and (isCivilian(model) or model:GetAttribute("Disarmed")) and os.clock() > s.runUntil then
				clutch(model, humanoid, wound, Injuries.CLUTCH_SECONDS)
			end
		end
	end

	local h = (s.hurt[limb] or 0) + damage / math.max(humanoid.MaxHealth, 1) * Injuries.LIMB_SCALE
	s.hurt[limb] = h
	-- one cut per swing or blast of pellets (an axe's rays took the elbow and then the shoulder in one swing)
	local fresh = now - s.cutAt > Injuries.CUT_GAP
	local dead = humanoid.Health <= 0
	-- the joint the limb hit has of its own (gunfire bursts), and the one a blade or shotgun cuts: a torso blow takes the
	-- nearest joint (Injuries.cutJoint, picker "Generous")
	local ownJoint = if fresh then Gore.CUT_JOINT[bodyPart.Name] else nil
	local joint = if fresh and (typeof(power) == "number" or category == "Shotgun") then Injuries.cutJoint(model, bodyPart, at)
		else ownJoint
	if ownJoint == "Neck" and not dead then
		ownJoint = nil -- (the head comes off on a killing blow only)
	end
	if joint == "Neck" and not dead then
		joint = nil
	end
	-- concentrated gunfire (picker "Concentrated fire"): BURST_SHARE of its health on one limb within BURST_WINDOW rolls
	-- BURST_CHANCE, once a burst (a shotgun's pellets by their own, stricter line); never a crew member's limb alive
	local burstCut = false
	if not melee and ownJoint then
		local f = s.fire[limb]
		if not f or now - f.t > Injuries.BURST_WINDOW then
			f = { t = now, dmg = 0, n = 0, rolled = false }
			s.fire[limb] = f
		end
		f.dmg += damage
		f.n += 1
		local share = if category == "Shotgun" then Injuries.SHOTGUN_BURST_SHARE else Injuries.BURST_SHARE
		-- (two rounds at least: "too much bullet at once"; one 22-damage pistol round met the fifth alone)
		if not f.rolled and f.n >= 2 and f.dmg >= humanoid.MaxHealth * share then
			f.rolled = true
			local chance = if category == "Shotgun" then Injuries.SHOTGUN_BURST_CHANCE else Injuries.BURST_CHANCE
			burstCut = math.random() < chance and (dead or not isCrew(model))
		end
	end
	local heavy = category == "Shotgun" or burstCut
	-- every part one blast's pellets hit (they land one by one and only the killing one gets here dead: a torso
	-- pellet killing a body shot in the face too took no head, 0 heads in 5 point-blank kills, 2026-12-17 night)
	if category == "Shotgun" then
		if now - s.pellets.t > Injuries.WOUND_GAP then
			s.pellets = { t = now, parts = {} }
		end
		s.pellets.parts[bodyPart.Name] = true
		-- a pellet whose line ran through the head counts for it even when the gun held at the face stopped it (an
		-- aiming gunman's pistol and hand took every pellet aimed at the face: no head ever came off)
		local head = model:FindFirstChild("Head")
		if head and head:IsA("BasePart") and head.CanQuery then
			local toHead = head.Position - from
			local along = toHead:Dot(dir)
			if along > 0 and (toHead - dir * along).Magnitude < head.Size.Y * 0.55 then
				s.pellets.parts.Head = true
			end
		end
	end
	if dead then
		-- the killing blow (picker "Generous"): a blade takes the joint nearest the blow (the head above the chest) as
		-- often as its power; a shotgun within POINT_BLANK the head its pellets crossed ("shotgun on the head") or the
		-- nearest joint; a burst the limb it hit; a heavy gun's headshot the head
		local cut = nil
		if fresh and typeof(power) == "number" then
			cut = if joint and math.random() < math.min(power, 1) then joint else nil
		elseif fresh and category == "Shotgun" and (at - from).Magnitude <= Injuries.POINT_BLANK then
			local target = if s.pellets.parts.Head and cuttable(model, "Neck") then "Neck" else joint
			local chance = if target == "Neck" then Injuries.SHOTGUN_HEAD_CHANCE else Injuries.SHOTGUN_LIMB_CHANCE
			cut = if target and math.random() < chance then target else nil
		elseif burstCut then
			cut = ownJoint
		elseif fresh and not melee and bodyPart.Name == "Head" then
			local base = weapon and weapon:GetAttribute("damage")
			if typeof(base) == "number" and base >= Injuries.HEAVY_GUN and math.random() < Injuries.HEAVY_HEAD_CHANCE then
				cut = "Neck"
			end
		end
		if cut and Injuries.sever(model, cut, dir, if heavy or cut == "Neck" then 32 else nil) then
			s.cutAt = now
		end
		return
	end
	-- alive: a blade's chops on one joint add up (its own limb's earlier hurt counts) and cut at SEVER_AT / power (two
	-- machete chops); a burst takes the limb it hit
	local aliveCut = nil
	if joint and typeof(power) == "number" and power > 0 and not isCrew(model) then
		local level = (s.cut[joint] or 0) + damage / math.max(humanoid.MaxHealth, 1) * Injuries.LIMB_SCALE
		s.cut[joint] = level
		if math.max(level, if LIMB_OF_JOINT[joint] == limb then h else 0) >= Injuries.SEVER_AT / power then
			aliveCut = joint
		end
	elseif burstCut then
		aliveCut = ownJoint
	end
	if aliveCut and Injuries.sever(model, aliveCut, dir, if heavy then 30 else nil) then
		s.cutAt = now
		s.cut[aliveCut] = nil
		afterLoss(model, humanoid, LIMB_OF_JOINT[aliveCut], from)
		return
	end
	applyHurt(model, humanoid, s, limb, blunt, from)
end

-- A blast (ShotResolver's explode, after its damage): a wound on the side facing it; a body killed within half the
-- radius loses one or two of the limbs nearest it.
function Injuries.blast(humanoid: Humanoid, center: Vector3, radius: number, damage: number, attacker: Instance?)
	local model = npcBody(humanoid)
	if not model then
		return
	end
	local s = stateOf(model, humanoid)
	s.attacker = attacker or s.attacker
	local parts = bodyParts(model)
	table.sort(parts, function(a, b)
		return (a.Position - center).Magnitude < (b.Position - center).Magnitude
	end)
	local nearest = parts[1]
	if not nearest then
		return
	end
	local toward = center - nearest.Position
	toward = if toward.Magnitude > 0.05 then toward.Unit else Vector3.yAxis
	local at = nearest.Position + toward * math.min(nearest.Size.X, nearest.Size.Z) * 0.5
	addWound(s, nearest, at, toward, "blast")
	tell(at, "hit", at, toward, -toward, "blast", damage, "blast", model)
	local limb = Gore.LIMB[nearest.Name]
	s.hurt[limb] = (s.hurt[limb] or 0) + damage / math.max(humanoid.MaxHealth, 1) * Injuries.LIMB_SCALE
	local root = humanoid.RootPart
	if humanoid.Health <= 0 then
		if root and (root.Position - center).Magnitude <= radius * Injuries.BLAST_CUT_SHARE then
			local cut, taken = 0, {}
			for _, part in parts do
				local joint = Gore.CUT_JOINT[part.Name]
				local which = joint and LIMB_OF_JOINT[joint]
				if which and not taken[which] and Injuries.sever(model, joint, -toward) then
					taken[which] = true
					cut += 1
					if cut >= 2 or math.random() < 0.5 then
						break
					end
				end
			end
		end
		return
	end
	applyHurt(model, humanoid, s, limb, false, center)
end

-- A car blowing up (2026-12-18, developer: "When npc dies in an exploding car, make their limbs all detached using our
-- gore system"; picker "In the car + its blast"): an NPC it killed loses both arms, both legs and the head, each piece
-- thrown out from the blast (Vehicles.CarHealth.explode, riders and bystanders). NPCs only, as every cut; a player with
-- Gore off sees the pieces held on the body (GoreClient). Returns how many came off.
Injuries.BLOW_APART = { "Neck", "LeftShoulder", "RightShoulder", "LeftHip", "RightHip" }
Injuries.BLOW_SPEED = 38 -- studs/s (a blade's cut: THROW_SPEED 20)
function Injuries.blowApart(humanoid: Humanoid, centre: Vector3): number
	local model = npcBody(humanoid)
	if not model or humanoid.Health > 0 then
		return 0
	end
	local cut = 0
	for _, jointName in Injuries.BLOW_APART do
		local child = model:FindFirstChild(CHILD[jointName] or "")
		local away = if child and child:IsA("BasePart") then child.Position - centre else Vector3.yAxis
		away = (if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis) + Vector3.new(0, 0.6, 0)
		if Injuries.sever(model, jointName, away.Unit, Injuries.BLOW_SPEED * (0.8 + math.random() * 0.4)) then
			cut += 1
		end
	end
	return cut
end

-- A finisher's killing blow (Enemy.Scripts.Finishers, just before its kill): blood and a wound where it lands; a
-- blade (`tool` with SeversLimbs) may take an arm or a leg; a stomp or a blunt move leaves a bruise.
function Injuries.finish(humanoid: Humanoid, tool: Instance?, attacker: Instance?, kind: string?)
	local model = npcBody(humanoid)
	local torso = model and model:FindFirstChild("UpperTorso") :: BasePart?
	if not (model and torso) then
		return
	end
	local s = stateOf(model, humanoid)
	s.attacker = attacker or s.attacker
	local power = tool and tool:GetAttribute(Gore.SEVERS_ATTRIBUTE)
	local front = torso.CFrame.LookVector
	local at = torso.Position + front * torso.Size.Z * 0.5
	if typeof(power) == "number" then
		addWound(s, torso, at, front, "slash")
		tell(at, "hit", at, front, -front, "slash", 40, if power < 0.8 then "stab" elseif power > 1.1 then "chop" else "slash", model)
		if math.random() < math.min(power, 1) then -- (x 0.85 until 2026-12-17 later, picker "Generous")
			-- (the kill follows at once, so the head may go: picker "slicing off the head", three times one limb's odds)
			local joints = { "Neck", "Neck", "Neck", "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow", "LeftKnee", "RightKnee" }
			Injuries.sever(model, joints[math.random(#joints)], front)
		end
	else
		-- a beating: a bruise on the chest and one on the face, a little spray (2026-12-17 night)
		bruise(s, torso, at, front, 1)
		local head = model:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			bruise(s, head, head.Position + head.CFrame.LookVector * head.Size.Z * 0.5, head.CFrame.LookVector, 0.8)
		end
		tell(at, "hit", at, front, -front, "blunt", 40)
	end
end

-- A car's hit (ShotResolver.hurt, cause Car; 2026-12-17 night): bruises on the side the car hit, by how hard.
function Injuries.bump(humanoid: Humanoid, direction: Vector3, amount: number, attacker: Instance?)
	local model = npcBody(humanoid)
	local root = humanoid.RootPart
	if not (model and root) or direction.Magnitude < 0.1 then
		return
	end
	local s = stateOf(model, humanoid)
	s.attacker = attacker or s.attacker
	local toward = -direction.Unit -- (the side facing the car)
	local parts = bodyParts(model)
	table.sort(parts, function(a, b)
		return (a.Position - root.Position):Dot(toward) > (b.Position - root.Position):Dot(toward)
	end)
	local strength = amount / math.max(humanoid.MaxHealth, 1) * 2
	for i = 1, math.min(3, #parts) do
		local p = parts[i]
		bruise(s, p, p.Position + toward * math.min(p.Size.X, p.Size.Z) * 0.5, toward, strength)
	end
end

-- Back to full health: the hurt, the limp, broken bones and the wounds go (a cut limb stays cut).
function Injuries.heal(model: Model)
	local s = states[model]
	if not s then
		return
	end
	s.hurt = {}
	s.cut = {}
	s.limp = 1
	for _, limb in LIMBS do
		model:SetAttribute("Hurt" .. limb, nil)
		model:SetAttribute("Broken" .. limb, nil)
	end
	model:SetAttribute("AimPenalty", nil)
	for jointName in s.broken do
		local child = model:FindFirstChild(CHILD[jointName])
		local anim = child and child:FindFirstChild(jointName)
		if anim and anim:IsA("AnimationConstraint") then
			anim.Enabled = true
		end
	end
	s.broken = {}
	for _, w in s.wounds do
		w:Destroy()
	end
	s.wounds = {}
	for _, b in s.bruises do
		b:Destroy()
	end
	s.bruises = {}
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid and s.base then
		s.writing = true
		humanoid.WalkSpeed = s.base
		s.writing = false
	end
end

-- The limp and the maimed run, every LIMP_TICK: a body with a hurt leg walking plays Limp<side> (Action, over the legs)
-- at its own speed; the run stops once it is down, taken down, a ragdoll, dead or past RUN_SECONDS.
local function tick()
	for model, s in states do
		local humanoid = s.humanoid
		local root = humanoid.RootPart
		if not root then
			continue
		end
		local down = grounded(model, humanoid)
		if s.run and s.run.IsPlaying and (down or os.clock() > s.runUntil) then
			s.run:Stop(0.3)
		end
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local side = if (s.hurt.LeftLeg or 0) > (s.hurt.RightLeg or 0) then "L" else "R"
		local want = s.limp < 1 and not down and humanoid.SeatPart == nil and speed > 1.5
		for _, sd in { "L", "R" } do
			local track = s.tracks["Limp" .. sd]
			if want and sd == side then
				track = track or clip(humanoid, s, "Limp" .. sd, true, Enum.AnimationPriority.Action)
				if track then
					if not track.IsPlaying then
						track:Play(0.25)
					end
					track:AdjustSpeed(math.clamp(speed / Injuries.LIMP_CLIP_SPEED, 0.6, 2.2))
				end
			elseif track and track.IsPlaying then
				track:Stop(0.25)
			end
		end
	end
end

if RunService:IsServer() then
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= Injuries.LIMP_TICK then
			acc = 0
			tick()
		end
	end)
end

-- test seams
Injuries._state = function(model: Model): State?
	return states[model]
end
Injuries._crawlClip = crawlClip

return Injuries

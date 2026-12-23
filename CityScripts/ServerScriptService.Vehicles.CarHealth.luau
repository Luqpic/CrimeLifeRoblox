--!strict
-- Car health (2026-12-02, developer: "the enemies can shoot your car which if it reaches 0 health, it can explode
-- killing the player inside. (create a health bar in side of the car HUD)"; picked "Bullets + hard crashes": gunfire
-- and big hits cost health, smoke when low, the explosion kills everyone inside, a new car from the garage after 30 s).
-- Every spawned car carries attributes Health / MaxHealth (Catalog.CAR_HEALTH). Gunfire on its body and an RPG's blast
-- (Blaster ShotResolver), a hard crash and every person or object it runs down (Vehicles.CarCrash) cost health. Under
-- SMOKE_AT it smokes, under FIRE_AT it burns; at 0 it explodes: everyone in it dies, people near it are hurt and thrown,
-- the car flies apart and fades, and its owner waits Catalog.WRECK_WAIT s for a new one (player attribute CarReadyAt,
-- server time; VehicleService refuses a spawn until then). A new car always comes with full health.
--   CarHealth.setup(car, times?)           at spawn; times: x its body's health (a player's own car: Catalog.OWNED_HEALTH)
--   CarHealth.hit(car, amount, attacker?)  attacker: the Player or NPC Model to credit for kills in the blast
--   CarHealth.carOf(part) -> Model?        the player car a part belongs to (a live one)
--   CarHealth.mayHurt(attacker, car)       NPCs any car but the one they ride (every car since 2026-12-21 night); a
--                                          player never the one they ride; their own car yes (since 2026-12-09 evening);
--                                          another player's only where PvP lets them hurt its owner
--   CarHealth.near(at, radius, attacker, amount, edge)  a blast on every car within radius (gang grenades, molotovs)
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")

local Catalog = require(ReplicatedStorage:WaitForChild("Vehicles"):WaitForChild("Catalog"))
local canDamageHumanoid = require(ReplicatedStorage.Blaster.Utility.canDamageHumanoid)
local WorldBlast = require(script.Parent:WaitForChild("WorldBlast"))

local CarHealth = {}
CarHealth.SMOKE_AT, CarHealth.FIRE_AT = 0.4, 0.2 -- of MaxHealth
CarHealth.CAR_BLAST = 1.5 -- an RPG's blast on a car: x its damage
local CREDIT_FOR = 15 -- s the last attacker is credited with the explosion's kills
-- people near the explosion (not in the car). 2026-12-02 (developer: "When the car blows up, it also blows up the
-- surroundings and the players around it (enemies will be flinged and damaged)"): a wider, harder blast that also knocks
-- the trees, lamps and props round it, hurts other cars and throws loose parts.
local BLAST_RADIUS, BLAST_DAMAGE, BLAST_PUSH = 22, 85, 95
local BURN_RADIUS, BURN_FOR = 4.5, 60 -- a burning hood: studs of flame, s it can set others alight
local BLAST_CARS = 45 -- other cars: health at the centre (falls off to the rim)
local RIDER_CORPSE = 6 -- s an NPC rider's body (lifted out of the wreck) stays
local WRECK_GROUP = "CarWreck"

if not workspace:IsCollisionGroupRegistered(WRECK_GROUP) then
	workspace:RegisterCollisionGroup(WRECK_GROUP)
end
task.defer(function() -- after the other scripts registered theirs: the pieces meet the ground (Default) only
	for _, group in workspace:GetRegisteredCollisionGroups() do
		if group.name ~= "Default" then
			workspace:CollisionGroupSetCollidable(WRECK_GROUP, group.name, false)
		end
	end
end)

local lastAttacker: { [Model]: { who: Instance, at: number } } = setmetatable({}, { __mode = "k" }) :: any

local function emitter(name: string, texture: string, colors: ColorSequence, size: NumberSequence, rate: number, life: NumberRange, speed: NumberRange, light: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = texture
	e.Color = colors
	e.Size = size
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Rate = rate
	e.Lifetime = life
	e.Speed = speed
	e.SpreadAngle = Vector2.new(18, 18)
	e.Acceleration = Vector3.new(0, 5, 0)
	e.LightEmission = light
	e.EmissionDirection = Enum.NormalId.Top
	e.Enabled = false
	return e
end

function CarHealth.setup(car: Model, times: number?)
	-- (BaseHealth: a tougher body's own, set by the rig: the armoured truck, the SWAT truck)
	local max = (car:GetAttribute("BaseHealth") or Catalog.CAR_HEALTH) * (times or 1)
	car:SetAttribute("MaxHealth", max)
	car:SetAttribute("Health", max)
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if not chassis then
		return
	end
	local _, size = car:GetBoundingBox()
	local at = Instance.new("Attachment")
	at.Name = "DamageFx"
	at.Position = Vector3.new(0, size.Y * 0.25, -size.Z * 0.3) -- the hood
	-- (2026-12-21, Combat.AnimeFX v2: the Unreal cel smoke and the looping toon fire; Roblox's own textures as fallback)
	local sheets = require(ReplicatedStorage.Combat.AnimeFX).SHEETS
	local smoke = emitter("Smoke", sheets.USmoke or "rbxasset://textures/particles/smoke_main.dds",
		ColorSequence.new(Color3.fromRGB(70, 70, 76), Color3.fromRGB(30, 30, 34)),
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) }),
		14, NumberRange.new(1.4, 2.4), NumberRange.new(3, 6), 0)
	local fire = emitter("Fire", sheets.UFireTall or sheets.UFire or "rbxasset://textures/particles/fire_main.dds",
		ColorSequence.new(Color3.fromRGB(255, 190, 60), Color3.fromRGB(230, 60, 20)),
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 0.4) }),
		40, NumberRange.new(0.35, 0.7), NumberRange.new(3, 6), 1)
	if sheets.USmoke then
		smoke.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		smoke.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		smoke.LightInfluence = 0.6
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0),
			NumberSequenceKeypoint.new(1, 1) })
		smoke.Rotation = NumberRange.new(0, 360)
	end
	if sheets.UFire then
		fire.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		fire.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		fire.Color = ColorSequence.new(Color3.new(1, 1, 1)) -- (the loop carries its own colours)
		fire.Transparency = NumberSequence.new(0)
		fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4.6), NumberSequenceKeypoint.new(1, 3.2) }) -- (2x, 2026-12-21)
		fire.Rate, fire.Lifetime, fire.LightEmission, fire.LightInfluence = 10, NumberRange.new(0.5, 0.7), 0.3, 0
		fire.FlipbookFramerate, fire.FlipbookStartRandom = NumberRange.new(26), true -- (the loop once per flame; it was 1 a second)
	end
	smoke.Parent = at
	fire.Parent = at
	at.Parent = chassis
end

function CarHealth.carOf(part: Instance?): Model?
	local car = part and part:FindFirstAncestorOfClass("Model")
	-- (2026-12-04) traffic and police cars too (tag NpcCar, TrafficService and PoliceCars)
	while car and not CollectionService:HasTag(car, "PlayerCar") and not CollectionService:HasTag(car, "NpcCar") do
		car = car:FindFirstAncestorOfClass("Model")
	end
	if car and not car:GetAttribute("Wrecked") then
		return car
	end
	return nil
end

-- A blast at `at` on every car within `radius` (to the car's nearest point, about): `amount` at the centre, `edge` of it
-- at the rim. Returns how many cars it hurt; `skip` is left out (a burning car's own fire, Vehicles.WorldBlast).
function CarHealth.near(at: Vector3, radius: number, attacker: Instance?, amount: number, edge: number, skip: Model?): number
	local seen: { [Model]: true } = {}
	local hurt = 0
	for _, part in workspace:GetPartBoundsInRadius(at, radius) do
		local car = CarHealth.carOf(part)
		if car and car ~= skip and not seen[car] then
			seen[car] = true
			if attacker == nil or CarHealth.mayHurt(attacker, car) then
				local d = (part.Position - at).Magnitude
				local falloff = math.clamp(d / radius, 0, 1)
				CarHealth.hit(car, amount * (1 - (1 - edge) * falloff), attacker)
				hurt += 1
			end
		end
	end
	return hurt
end

function CarHealth.mayHurt(attacker: any, car: Model): boolean
	if typeof(attacker) ~= "Instance" or car:GetAttribute("Wrecked") then
		return false
	end
	if not attacker:IsA("Player") then
		-- an NPC's gun or blast (police, gangs, guards, crew) hurts any car but the one it sits in (players' cars only until
		-- 2026-12-21 night; developer: "Grneades or shots from criminals doens7 Taffect vehicles which should")
		local npc = attacker:FindFirstChildOfClass("Humanoid")
		local seat = npc and npc.SeatPart
		if seat and seat:IsDescendantOf(car) then
			return false
		end
		local crewOwner = attacker:GetAttribute("CrewOwner") -- a crew member never hurts its own boss's car
		return crewOwner == nil or Catalog.driverOf(car) ~= crewOwner -- (a stolen one too: Carjack)
	end
	if car:GetAttribute("Owner") == nil then
		return true -- a traffic or police car: anyone's to shoot
	end
	local owner = Players:GetPlayerByUserId(car:GetAttribute("Owner") or 0)
	local own = attacker.Character and attacker.Character:FindFirstChildOfClass("Humanoid")
	local seat = own and own.SeatPart
	if seat and seat:IsDescendantOf(car) then
		return false -- someone in it (the driver too) shooting out of it
	end
	if owner == attacker then
		return true -- its owner's own shots and blasts (2026-12-09 evening, developer: "I want it to get hurt")
	end
	local ownerHumanoid = owner and owner.Character and owner.Character:FindFirstChildOfClass("Humanoid")
	return ownerHumanoid ~= nil and canDamageHumanoid(attacker, ownerHumanoid)
end

local function setFx(car: Model, health: number, max: number)
	local fx = car:FindFirstChild("DamageFx", true)
	if not fx then
		return
	end
	local smoke = fx:FindFirstChild("Smoke") :: ParticleEmitter?
	local fire = fx:FindFirstChild("Fire") :: ParticleEmitter?
	if smoke then
		smoke.Enabled = health <= max * CarHealth.SMOKE_AT
	end
	if fire then
		fire.Enabled = health <= max * CarHealth.FIRE_AT
		-- (2026-12-21 evening; developer: "Add Sounds to fire raging") the roar while it burns
		local roar = fx:FindFirstChild("AnimeFXLoopFireBig")
		if fire.Enabled and not roar then
			require(ReplicatedStorage.Combat.AnimeFX).loop(fx, "FireBig", 0.8)
			-- (2026-12-22, developer: fire "to effect people and objects around them and in contact too") whoever and
			-- whatever touches the burning hood catches fire, until it is out, gone or BURN_FOR s have passed
			local last = lastAttacker[car]
			local by: any = if last and last.who.Parent and os.clock() - last.at <= CREDIT_FOR then last.who else nil
			WorldBlast.fire(function(): Vector3?
				return if car.Parent and fire.Enabled and not car:GetAttribute("Wrecked") then (fx :: Attachment).WorldPosition else nil
			end, BURN_RADIUS, BURN_FOR, by, { damage = 3, car = 2, skip = car })
		elseif not fire.Enabled and roar then
			require(ReplicatedStorage.Combat.AnimeFX).stopLoop(roar :: Sound)
		end
	end
end

function CarHealth.hit(car: Model, amount: number, attacker: Instance?)
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 or not car.Parent or car:GetAttribute("Wrecked") then
		return
	end
	local max = car:GetAttribute("MaxHealth") or Catalog.CAR_HEALTH
	local health = math.max((car:GetAttribute("Health") or max) - amount, 0)
	car:SetAttribute("Health", health)
	if attacker then
		lastAttacker[car] = { who = attacker, at = os.clock() }
	end
	setFx(car, health, max)
	if health <= 0 then
		CarHealth.explode(car)
	end
end

-- Apart: no joints, no drive forces; each piece flies off and tumbles (meeting the ground only), fades and the car goes.
local function breakApart(car: Model, centre: Vector3)
	for _, d in car:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") or d:IsA("ProximityPrompt") then
			d:Destroy()
		end
	end
	local fade = TweenInfo.new(0.6)
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CollisionGroup = WRECK_GROUP
			p.CanCollide = p.Transparency < 1
			p.Massless = false
			local away = (p.Position - centre) * Vector3.new(1, 0, 1)
			away = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
			p.AssemblyLinearVelocity = away * (10 + math.random() * 16) + Vector3.yAxis * (24 + math.random() * 22)
			p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14
			pcall(p.SetNetworkOwner, p, nil)
			if p.Transparency < 1 then
				task.delay(2.8, function()
					if p.Parent then
						TweenService:Create(p, fade, { Transparency = 1 }):Play()
					end
				end)
			end
		elseif p:IsA("Decal") or p:IsA("Texture") then
			task.delay(2.8, function()
				if p.Parent then
					TweenService:Create(p, fade, { Transparency = 1 }):Play()
				end
			end)
		end
	end
	Debris:AddItem(car, 3.6)
end

local function boom(centre: Vector3)
	-- each client's camera kicks and its fallout plays from the combat cue (2026-12-17, Combat.CameraFX; it was an unseen
	-- engine Explosion only there to cue the old shake); the car's own boom is below, so the cue does not play one. The
	-- look is the anime Blast on the RPGBlast below (Combat.AnimeFX, 2026-12-08).
	require(ReplicatedStorage.Combat.CombatAudio).cue("explosion", centre, 2500, true, 1.3)
	local blast = ReplicatedStorage:FindFirstChild("Blaster") and ReplicatedStorage.Blaster.Objects:FindFirstChild("RPGBlast")
	if blast then
		local b = blast:Clone() :: BasePart
		b.Position = centre
		b:SetAttribute("FXAt", workspace:GetServerTimeNow())
		b:SetAttribute("FXSize", 22) -- a car: bigger than a rocket's
		b:SetAttribute("FX", "BlastCar") -- (2026-12-21 late, picker "Own look per source": puffs rolling along the ground)
		b.Parent = workspace
		Debris:AddItem(b, 3)
	end
	local template = ReplicatedStorage:FindFirstChild("HeistShared")
		and ReplicatedStorage.HeistShared:FindFirstChild("SoundTemplates")
		and ReplicatedStorage.HeistShared.SoundTemplates:FindFirstChild("ExplosionSound")
	if template and template:IsA("Sound") then
		local point = Instance.new("Attachment")
		point.WorldPosition = centre
		point.Parent = workspace.Terrain
		local s = template:Clone()
		s.Volume = 1.4
		s.RollOffMaxDistance = 400
		s.Parent = point
		s:Play()
		Debris:AddItem(point, 6)
	end
end

function CarHealth.explode(car: Model)
	if car:GetAttribute("Wrecked") then
		return
	end
	car:SetAttribute("Wrecked", true)
	car:SetAttribute("Health", 0)
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	local centre = if chassis then chassis.Position else car:GetPivot().Position
	local owner = Players:GetPlayerByUserId(car:GetAttribute("Owner") or 0)
	if owner then
		owner:SetAttribute("CarReadyAt", workspace:GetServerTimeNow() + Catalog.WRECK_WAIT)
	end
	local last = lastAttacker[car]
	local credit: Instance? = if last and os.clock() - last.at <= CREDIT_FOR and last.who.Parent then last.who else nil

	-- everyone in it: out of the seat, then dead
	local riders: { [Humanoid]: boolean } = {}
	for _, seat in car:GetDescendants() do
		if seat:IsA("Seat") or seat:IsA("VehicleSeat") then
			local occupant = (seat :: any).Occupant :: Humanoid?
			local weld = seat:FindFirstChild("SeatWeld")
			if weld then
				weld:Destroy()
			end
			if occupant then
				riders[occupant] = true
				occupant.Sit = false
				-- an NPC driver or officer sits inside the car's model: out of it first (2026-12-18), or breakApart below
				-- takes its joints with the car's and it goes with the wreck; its body goes RIDER_CORPSE s later
				local body = occupant.Parent
				if body and body:IsDescendantOf(car) and not Players:GetPlayerFromCharacter(body) then
					body.Parent = workspace
					Debris:AddItem(body, RIDER_CORPSE)
				end
			end
			(seat :: any).Disabled = true
		end
	end
	boom(centre)
	-- trees, lamps and props fall away, bushes burst, loose parts and bodies are thrown, windows break, pumps chain, and
	-- people close to it catch fire (before the hurting below: this throws only who was already dead)
	WorldBlast.surroundings(centre, BLAST_RADIUS, credit or owner, { burn = 0.5, skip = car })
	local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
	for humanoid in riders do
		local root = humanoid.RootPart
		local away = if root then (root.Position - centre) * Vector3.new(1, 0, 1) else Vector3.zero
		local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
		local victim = Players:GetPlayerFromCharacter(humanoid.Parent)
		ShotResolver.hurt(if credit and credit ~= victim then credit :: any else nil, humanoid, 0, dir, BLAST_PUSH, "CarExplosion", true)
	end
	-- people near it: hurt by distance and thrown, credited to whoever wrecked it (or its owner, whose crash it was)
	local blamed: any = credit or owner
	local near: { [Humanoid]: boolean } = {}
	for _, part in workspace:GetPartBoundsInRadius(centre, BLAST_RADIUS) do
		local model = part:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if humanoid and not riders[humanoid] and not near[humanoid] and humanoid.Health > 0 then
			near[humanoid] = true
			local root = humanoid.RootPart
			if root and (not blamed or blamed.Parent == nil or canDamageHumanoid(blamed, humanoid)) then
				local away = (root.Position - centre) * Vector3.new(1, 0, 1)
				local falloff = math.clamp(away.Magnitude / BLAST_RADIUS, 0, 1)
				local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
				ShotResolver.hurt(if blamed and blamed.Parent then blamed else nil, humanoid, BLAST_DAMAGE * (1 - 0.6 * falloff), dir, BLAST_PUSH * (1 - 0.5 * falloff), "CarExplosion")
			end
		end
	end
	-- (2026-12-18, developer: "When npc dies in an exploding car, make their limbs all detached using our gore system";
	-- picker "In the car + its blast") every NPC the blast killed comes apart: arms, legs and head (Injuries.blowApart)
	local Injuries = require(ServerScriptService.Enemy.Scripts.Injuries) :: any
	for _, set in { riders, near } do
		for humanoid in set do
			if humanoid.Parent and humanoid.Health <= 0 then
				Injuries.blowApart(humanoid, centre)
			end
		end
	end
	-- other cars are hurt (a chain can follow); the rest of the surroundings is WorldBlast's, above
	local hurtCars: { [Model]: boolean } = {}
	for _, part in workspace:GetPartBoundsInRadius(centre, BLAST_RADIUS) do
		local other = CarHealth.carOf(part)
		if other and other ~= car and not hurtCars[other] then
			hurtCars[other] = true
			local falloff = math.clamp((other:GetPivot().Position - centre).Magnitude / BLAST_RADIUS, 0, 1)
			task.delay(0.15, CarHealth.hit, other, BLAST_CARS * (1 - 0.6 * falloff), blamed)
		end
	end
	breakApart(car, centre)
	-- what is left burns where it stood while the pieces lie there
	WorldBlast.fire(centre - Vector3.yAxis, BURN_RADIUS + 2, 3, blamed, { damage = 3, car = 2 })
end

return CarHealth

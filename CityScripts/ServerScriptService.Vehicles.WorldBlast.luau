--!strict
-- What a blast or a fire does to everything round it (2026-12-22, developer: "Also I want the effects such as explosion,
-- fire and all that to effect people and objects around them and in contact too"). The damage of a blast stays with its
-- source (ShotResolver, CarHealth, Throwables, WorldHazards, CrewAbilities, C4Charge); each then calls surroundings():
--   surroundings(at, radius, by, opts?)   trees, lamps, benches and bins fall away, hydrants burst (Knockables); loose parts
--                                         and bodies on the ground are thrown; side windows of cars break; petrol pumps go
--                                         off in a chain; people within `burn` of the radius catch fire
--   people(at, radius, damage, edge, push, by)   hurt and thrown (a blast with no damage of its own: the C4)
--   fire(where, radius, seconds, by, opts?)      a fire on the ground (or moving: a function): whoever touches it is burnt
--                                         and catches fire; cars in it are hurt, trees, bushes and benches burn and fall,
--                                         a pump in it goes off
--   ignite(humanoid, by, seconds?)        on fire: a flame on the body, BURN_DAMAGE a tick; it jumps to people and bushes
--                                         they touch (once). Out by a roll, by water, or when it burns down.
--   douse(humanoid)
-- Who may be hurt is the game's rule (canDamageHumanoid) when someone caused it; a fire nobody caused burns anyone.
-- People sat in a car are safe from fire. Caps keep it light on phones: MAX_BODIES, MAX_PROPS, MAX_THROWN.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX")) :: any
local canDamageHumanoid = require(ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("Utility"):WaitForChild("canDamageHumanoid")) :: any
local findOwningHumanoid = require(ReplicatedStorage.Blaster.Utility:WaitForChild("findOwningHumanoid")) :: any
local Knockables = require(script.Parent:WaitForChild("Knockables"))

local WorldBlast = {}
WorldBlast.TICK = 0.5
WorldBlast.BURN_DAMAGE, WorldBlast.BURN_FOR = 3, 3 -- a tick; s on fire after leaving it
WorldBlast.TOUCH, WorldBlast.SPREAD = 3.4, 0.4 -- studs; the chance a tick
WorldBlast.PROP_BURN = 3.5 -- s a tree or bush burns before it falls
WorldBlast.MAX_BODIES, WorldBlast.MAX_PROPS, WorldBlast.MAX_THROWN = 14, 8, 40
local FLAME = Color3.fromRGB(255, 130, 40)
local CHAR = Color3.fromRGB(28, 24, 22)

type By = (Player | Model)?
type Burn = { by: By, stopAt: number, again: boolean, zoneAt: number, tick: number, fx: { Instance } }
local burning: { [Humanoid]: Burn } = {}
local props: { [Instance]: boolean } = {}
local propCount = 0

-- (lazily: these call back into here)
local function mod(...: string): any
	local at: Instance = ServerScriptService
	for _, name in { ... } do
		at = at:WaitForChild(name)
	end
	return require(at :: ModuleScript)
end

local function may(by: By, humanoid: Humanoid): boolean
	local model = humanoid.Parent
	if humanoid.Health <= 0 or not model or CollectionService:HasTag(model, "Invulnerable") or model:FindFirstChildOfClass("ForceField") then
		return false
	end
	if not by or by.Parent == nil then
		return true
	end
	return canDamageHumanoid(by, humanoid) or (by:IsA("Player") and model == by.Character)
end

-- Live people within `radius` of `at` (flat, 8 studs up or down): humanoid -> distance.
local function peopleIn(at: Vector3, radius: number): { [Humanoid]: number }
	local out: { [Humanoid]: number } = {}
	for _, part in Workspace:GetPartBoundsInRadius(at, radius + 2) do
		local humanoid = findOwningHumanoid(part)
		local root = humanoid and humanoid.RootPart
		if humanoid and root and not out[humanoid] and humanoid.Health > 0 then
			local off = root.Position - at
			local d = Vector3.new(off.X, 0, off.Z).Magnitude
			if d <= radius and math.abs(off.Y) < 8 then
				out[humanoid] = d
			end
		end
	end
	return out
end

local function scorch(humanoid: Humanoid, amount: number, by: By)
	mod("Wanted", "DeathCause").note(humanoid, "fire", by)
	humanoid:TakeDamage(mod("Crew", "PlayerRevive").absorb(humanoid, amount))
	if by and by.Parent then
		local events = ServerScriptService.Blaster.Events
		events.Tagged:Fire(by, humanoid, amount)
		if humanoid.Health <= 0 then
			events.Eliminated:Fire(by, humanoid, amount, "Fire")
		end
	end
end

---------------------------------------------------------------------------------------------- people on fire
function WorldBlast.douse(humanoid: Humanoid)
	local b = burning[humanoid]
	if not b then
		return
	end
	burning[humanoid] = nil
	for _, x in b.fx do
		if x:IsA("ParticleEmitter") then
			x.Enabled = false -- (its last flames burn down)
			Debris:AddItem(x, 1)
		elseif x:IsA("Sound") then
			AnimeFX.stopLoop(x)
		else
			x:Destroy()
		end
	end
	local model = humanoid.Parent
	if model then
		model:SetAttribute("OnFire", nil)
	end
end

local told: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local ticking = false
local function burnLoop()
	if ticking then
		return
	end
	ticking = true
	task.spawn(function()
		local NpcFire = mod("Enemy", "Scripts", "NpcFire")
		while next(burning) do
			task.wait(WorldBlast.TICK)
			for humanoid, b in table.clone(burning) do
				local root = humanoid.RootPart
				local now = os.clock()
				if not root or not humanoid.Parent or humanoid.Health <= 0 or now > b.stopAt or humanoid.SeatPart
					or humanoid:GetState() == Enum.HumanoidStateType.Swimming or NpcFire.isRolling(root) then
					WorldBlast.douse(humanoid)
					continue
				end
				b.tick += 1
				if now - b.zoneAt > WorldBlast.TICK * 1.5 then -- (standing in the fire, the fire's own damage)
					scorch(humanoid, WorldBlast.BURN_DAMAGE, b.by)
				end
				if b.tick % 3 == 1 then
					mod("Enemy", "Scripts", "HitReaction").cry(humanoid, "fire")
				end
				if b.again then
					for other in peopleIn(root.Position, WorldBlast.TOUCH) do
						if other ~= humanoid and not burning[other] and math.random() < WorldBlast.SPREAD then
							WorldBlast.ignite(other, b.by, WorldBlast.BURN_FOR, false)
						end
					end
					for _, obj in Knockables.within(root.Position, WorldBlast.TOUCH) do
						if math.random() < WorldBlast.SPREAD then
							WorldBlast.burnProp(obj, root.Position)
						end
					end
				end
			end
		end
		ticking = false
	end)
end

function WorldBlast.ignite(humanoid: Humanoid, by: By, seconds: number?, again: boolean?)
	local stopAt = os.clock() + (seconds or WorldBlast.BURN_FOR)
	local b = burning[humanoid]
	if b then
		b.stopAt = math.max(b.stopAt, stopAt)
		return
	end
	local model = humanoid.Parent
	local torso = model and (model:FindFirstChild("UpperTorso") or humanoid.RootPart)
	if not model or not torso or humanoid.SeatPart or not may(by, humanoid) then
		return
	end
	local n = 0
	for _ in burning do
		n += 1
	end
	if n >= WorldBlast.MAX_BODIES then
		return
	end
	local fx = {}
	table.insert(fx, AnimeFX.aura(torso, FLAME, 60, 3.2, "UFireTall")) -- (douse ends it)
	table.insert(fx, AnimeFX.loop(torso, "FireSmall", 0.5))
	model:SetAttribute("OnFire", true)
	burning[humanoid] = { by = by, stopAt = stopAt, again = again ~= false, zoneAt = 0, tick = 0, fx = fx }
	local player = Players:GetPlayerFromCharacter(model)
	if player and os.clock() - (told[player] or -math.huge) > 90 then
		told[player] = os.clock()
		ReplicatedStorage.Vehicles.Remotes.DriveBy:FireClient(player, "You're on fire. Roll or find water to put it out.", "FIRE")
	end
	burnLoop()
end

---------------------------------------------------------------------------------------------- props on fire
-- A tree, bush, bench or bin burns PROP_BURN s, turns to char and falls (Knockables brings it back whole). Not metal.
function WorldBlast.burnProp(obj: Instance, from: Vector3)
	local name = string.lower(obj.Name)
	if props[obj] or propCount >= WorldBlast.MAX_PROPS or Knockables.isDown(obj) or string.find(name, "hydrant")
		or (obj:GetAttribute("KnockKind") == "prop" and not string.find(name, "bench") and not string.find(name, "bin")) then
		return
	end
	props[obj] = true
	propCount += 1
	local cf, size = Knockables.boxOf(obj)
	local at = cf.Position - Vector3.new(0, math.max(size.Y / 2 - 2.5, 0), 0) -- (a tree: low on its trunk)
	local seconds = WorldBlast.PROP_BURN + 1.2
	local mark = AnimeFX.at(at, "Smoke", Color3.fromRGB(60, 55, 52), 3, seconds)
	AnimeFX.aura(mark, FLAME, seconds, math.clamp(math.max(size.X, size.Z), 4, 8), "UFireTall")
	AnimeFX.loop(mark, "FireSmall", 0.6, seconds)
	local was: { [BasePart]: Color3 } = {}
	local parts = obj:GetDescendants()
	table.insert(parts, obj)
	for _, p in parts do
		if p:IsA("BasePart") then
			was[p] = p.Color
			p.Color = p.Color:Lerp(CHAR, 0.8)
		end
	end
	task.delay(WorldBlast.PROP_BURN, function()
		propCount -= 1
		Knockables.down(obj, cf.Position - from)
		task.delay(Knockables.BACK, function()
			props[obj] = nil
			for p, c in was do
				if p.Parent then
					p.Color = c
				end
			end
		end)
	end)
end

---------------------------------------------------------------------------------------------- a fire
function WorldBlast.fire(where: Vector3 | () -> Vector3?, radius: number, seconds: number, by: By, opts: { damage: number?, car: number?, skip: Model? }?)
	local o = opts or {}
	task.spawn(function()
		local stop = os.clock() + seconds
		while os.clock() < stop do
			task.wait(WorldBlast.TICK)
			local at = if type(where) == "function" then where() else where
			if not at then
				return
			end
			for humanoid in peopleIn(at, radius) do
				if not humanoid.SeatPart and may(by, humanoid) then
					scorch(humanoid, o.damage or 5, by)
					if humanoid.Health > 0 then
						WorldBlast.ignite(humanoid, by)
						local b = burning[humanoid]
						if b then
							b.zoneAt = os.clock()
						end
					end
				end
			end
			if (o.car or 0) > 0 then
				mod("Vehicles", "CarHealth").near(at, radius, by, o.car, 1, o.skip)
			end
			for _, obj in Knockables.within(at, radius) do
				WorldBlast.burnProp(obj, at)
			end
			local WorldHazards = mod("Vehicles", "WorldHazards")
			for _, part in Workspace:GetPartBoundsInRadius(at, radius) do
				local pump = WorldHazards.pumpOf(part)
				if pump then
					WorldHazards.pump(pump, by)
					break
				end
			end
		end
	end)
end

---------------------------------------------------------------------------------------------- a blast
function WorldBlast.people(at: Vector3, radius: number, damage: number, edge: number, push: number, by: By)
	local ShotResolver = mod("Blaster", "Scripts", "ShotResolver")
	for humanoid, d in peopleIn(at, radius) do
		if may(by, humanoid) then
			local off = (humanoid.RootPart :: BasePart).Position - at
			local flat = if d > 0.3 then Vector3.new(off.X, 0, off.Z).Unit else Vector3.xAxis
			ShotResolver.hurt(by, humanoid, damage * (1 - (1 - edge) * d / radius), (flat + Vector3.new(0, 0.9, 0)).Unit, push, "Explosion")
		end
	end
end

function WorldBlast.surroundings(at: Vector3, radius: number, by: By, opts: { push: number?, burn: number?, skip: Instance? }?)
	local o = opts or {}
	local push = o.push or 60
	for _, obj in Knockables.within(at, radius) do
		Knockables.down(obj, Knockables.boxOf(obj).Position - at)
	end
	local CarHealth, WorldHazards = mod("Vehicles", "CarHealth"), mod("Vehicles", "WorldHazards")
	local seen: { [Instance]: boolean } = {}
	local thrown, chain = 0, 0
	for _, part in Workspace:GetPartBoundsInRadius(at, radius) do
		if o.skip and part:IsDescendantOf(o.skip) then
			continue
		end
		local away = part.Position - at
		local up = (if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis) + Vector3.yAxis * 0.6
		local character = part:FindFirstAncestorOfClass("Model")
		local humanoid = findOwningHumanoid(part) or (character and character:FindFirstChildOfClass("Humanoid"))
		if humanoid then
			-- a body on the ground is thrown again (the living are their blast's own to throw)
			if humanoid.Health <= 0 and not seen[humanoid] and not part.Anchored then
				seen[humanoid] = true
				part.AssemblyLinearVelocity += up * push * 0.5
			end
			continue
		end
		local car = CarHealth.carOf(part)
		if car then
			if not seen[car] then
				seen[car] = true
				if not car:GetAttribute("BaseHealth") then
					mod("Vehicles", "DriveByServer").breakAll(car)
				end
			end
			continue
		end
		local pump = WorldHazards.pumpOf(part)
		if pump then
			if not seen[pump] then
				seen[pump] = true
				chain += 1
				task.delay(0.15 + chain * 0.35, WorldHazards.pump, pump, by)
			end
		elseif not part.Anchored and thrown < WorldBlast.MAX_THROWN then
			thrown += 1
			pcall(part.ApplyImpulse, part, up * part.AssemblyMass * push)
		end
	end
	if (o.burn or 0) > 0 then
		for humanoid in peopleIn(at, radius * (o.burn :: number)) do
			WorldBlast.ignite(humanoid, by)
		end
	end
end

return WorldBlast

--!strict
-- Things in the world that burst (2026-12-21 evening; developer: "Add VFX for water coming out of the ground when you knock
-- or shoot over a fire hydrant, or an explosion when you shoot a petrol station"; pickers "Geyser 8 s, launches people"
-- and "Hurts + pump wrecked 60 s"):
--   WorldHazards.hydrant(obj)        a hydrant knocked by a car (Vehicles.Knockables.down) or shot (Blaster.ShotResolver):
--                                    a water geyser for GEYSER_SECONDS with its sound; anyone standing in it thrown up
--   WorldHazards.pump(model, by)     a petrol pump shot (tag PetrolPump, the six at Gas2Go): a grenade-sized blast (the
--                                    damage and fling Throwables' grenade does), the pump burns BURN_SECONDS with its
--                                    roar, then it can go again PUMP_REARM s after the blast
--   WorldHazards.hydrantOf(part) / pumpOf(part)   the hydrant or pump a hit part belongs to, or nil
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local AnimeFX = require(ReplicatedStorage.Combat.AnimeFX)

local WorldHazards = {}
WorldHazards.GEYSER_SECONDS = 8
WorldHazards.GEYSER_RADIUS = 4.5 -- studs round the hydrant
WorldHazards.GEYSER_LAUNCH = 70 -- studs/s up
WorldHazards.HYDRANT_REARM = 60 -- s before a shot hydrant can burst again
WorldHazards.PUMP_REARM = 60
WorldHazards.BURN_SECONDS = 14
WorldHazards.PUMP_RADIUS = 14
WorldHazards.PUMP_DAMAGE = 45
WorldHazards.PUMP_EDGE = 0.4
WorldHazards.PUMP_PUSH = 55

local busy: { [Instance]: number } = {}

function WorldHazards.hydrantOf(part: Instance?): Instance?
	local node = part
	for _ = 1, 4 do
		if not node then
			return nil
		end
		if CollectionService:HasTag(node, "CarKnock") and string.find(string.lower(node.Name), "hydrant") then
			return node
		end
		node = node.Parent
	end
	return nil
end

function WorldHazards.pumpOf(part: Instance?): Model?
	local node = part
	for _ = 1, 6 do
		if not node then
			return nil
		end
		if node:IsA("Model") and CollectionService:HasTag(node, "PetrolPump") then
			return node
		end
		node = node.Parent
	end
	return nil
end

local function baseOf(obj: Instance): Vector3
	local cf, size
	if obj:IsA("Model") then
		cf, size = obj:GetBoundingBox()
	else
		cf, size = (obj :: BasePart).CFrame, (obj :: BasePart).Size
	end
	return cf.Position - Vector3.new(0, size.Y / 2, 0)
end

function WorldHazards.hydrant(obj: Instance)
	local now = os.clock()
	if (busy[obj] or 0) > now then
		return
	end
	busy[obj] = now + WorldHazards.HYDRANT_REARM
	local base = baseOf(obj)
	local mark = AnimeFX.at(base, "Geyser", nil, 6, WorldHazards.GEYSER_SECONDS)
	AnimeFX.loop(mark, "Water", 0.8, WorldHazards.GEYSER_SECONDS)
	-- the water column itself is the marker's 3D toon water (2026-12-21 late, Combat.MeshFX "Geyser"; it was one stretched
	-- Unreal sprite, the developer: "I was expecting water vfx to be more like this")
	-- anyone in the column is thrown up (players on their own client, NPCs here), once a second each
	local RagdollController = require(ReplicatedStorage.Modules.RagdollController) :: any
	local thrown: { [Model]: number } = {}
	task.spawn(function()
		local stop = os.clock() + WorldHazards.GEYSER_SECONDS
		while os.clock() < stop do
			for _, part in Workspace:GetPartBoundsInRadius(base + Vector3.new(0, 4, 0), WorldHazards.GEYSER_RADIUS) do
				local model = part:FindFirstAncestorOfClass("Model")
				local humanoid = model and model:FindFirstChildOfClass("Humanoid")
				if model and humanoid and humanoid.Health > 0 and (thrown[model] or 0) < os.clock() and not humanoid.SeatPart then
					thrown[model] = os.clock() + 1
					(require(ServerScriptService.Vehicles.WorldBlast) :: any).douse(humanoid) -- (on fire: the water puts it out)
					local away = (model:GetPivot().Position - base) * Vector3.new(1, 0, 1)
					local side = if away.Magnitude > 0.1 then away.Unit * 10 else Vector3.zero
					RagdollController.stagger(model, 1.2, { push = side + Vector3.new(0, WorldHazards.GEYSER_LAUNCH, 0) })
				end
			end
			task.wait(0.2)
		end
	end)
end

function WorldHazards.pump(model: Model, by: Instance?)
	local now = os.clock()
	if (busy[model] or 0) > now then
		return
	end
	busy[model] = now + WorldHazards.PUMP_REARM
	local at = model:GetBoundingBox().Position
	-- the look: the 2.5x anime explosion, fuel fire, a fuel fire left burning with its roar
	AnimeFX.at(at, "Explosion", nil, WorldHazards.PUMP_RADIUS * 1.2) -- (not "Blast": PumpBlow carries its own 3D fireball)
	AnimeFX.at(at, "PumpBlow", nil, 8)
	local mark = AnimeFX.at(at - Vector3.new(0, 2, 0), "Smoke", Color3.fromRGB(60, 55, 52), 4, WorldHazards.BURN_SECONDS)
	AnimeFX.aura(mark, Color3.fromRGB(255, 140, 40), WorldHazards.BURN_SECONDS, 12, "UFireTall")
	AnimeFX.loop(mark, "FireBig", 1, WorldHazards.BURN_SECONDS)
	require(ReplicatedStorage.Combat.CombatAudio).cue("explosion", at, 2500, nil, 1.1)
	-- (2026-12-22) the surroundings: trees and props fall, windows break, the pumps beside it go off one after the other,
	-- people close to it catch fire; and what burns after sets alight whoever walks into it
	local WorldBlast = require(ServerScriptService.Vehicles.WorldBlast) :: any
	WorldBlast.surroundings(at, WorldHazards.PUMP_RADIUS, by, { burn = 0.5 })
	WorldBlast.fire(at, 7, WorldHazards.BURN_SECONDS, by, { damage = 4, car = 3 })
	-- the damage and fling: Throwables' grenade rule, scaled (the shooter is credited; a pump never hurts its shooter's crew)
	local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
	local canDamageHumanoid = require(ReplicatedStorage.Blaster.Utility.canDamageHumanoid)
	local findOwningHumanoid = require(ReplicatedStorage.Blaster.Utility.findOwningHumanoid)
	local shooter: any = if by and by:IsA("Player") then by else nil
	local seen: { [Humanoid]: boolean } = {}
	for _, part in Workspace:GetPartBoundsInRadius(at, WorldHazards.PUMP_RADIUS + 2) do
		local humanoid = findOwningHumanoid(part)
		local root = humanoid and humanoid.RootPart
		if humanoid and root and not seen[humanoid] and humanoid.Health > 0
			and (shooter == nil or canDamageHumanoid(shooter, humanoid) or humanoid.Parent == shooter.Character) then
			seen[humanoid] = true
			local off = root.Position - at
			local d = Vector3.new(off.X, 0, off.Z).Magnitude
			if d <= WorldHazards.PUMP_RADIUS then
				local falloff = d / WorldHazards.PUMP_RADIUS
				local dealt = WorldHazards.PUMP_DAMAGE * (1 - (1 - WorldHazards.PUMP_EDGE) * falloff)
				local flat = if d > 0.3 then Vector3.new(off.X, 0, off.Z).Unit else Vector3.xAxis
				ShotResolver.hurt(shooter, humanoid, dealt, (flat + Vector3.new(0, 0.9, 0)).Unit, WorldHazards.PUMP_PUSH, "Explosion")
			end
		end
	end
	-- cars near it take the blast too
	local CarHealth = require(ServerScriptService.Vehicles.CarHealth) :: any
	local cars: { [Model]: boolean } = {}
	for _, part in Workspace:GetPartBoundsInRadius(at, WorldHazards.PUMP_RADIUS) do
		local car = CarHealth.carOf(part)
		if car and not cars[car] then
			cars[car] = true
			pcall(CarHealth.hit, car, 120, shooter)
		end
	end
	-- the pump: dark and burnt until it rearms
	local was: { [BasePart]: Color3 } = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			was[p] = p.Color
			p.Color = p.Color:Lerp(Color3.fromRGB(25, 22, 20), 0.85)
		end
	end
	task.delay(WorldHazards.PUMP_REARM, function()
		for p, c in was do
			if p.Parent then
				p.Color = c
			end
		end
	end)
	local _ = Players
end

return WorldHazards

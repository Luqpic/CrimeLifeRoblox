local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Blaster.Constants)
local castRays = require(script.Parent.castRays)
local laserBeamEffect = require(script.Parent.Parent.Effects.laserBeamEffect)
local projectileEffect = require(script.Parent.Parent.Effects.projectileEffect)
local impactEffect = require(script.Parent.Parent.Effects.impactEffect)

-- `weapon` is threaded through purely so impactEffect can pick a per-weapon impact; it may be nil
-- when the shooter's tool is not streamed in on this client.
-- How far a tracer is drawn when the shot hit NOTHING.
--
-- A ray that misses still reports a position at the weapon's full range, and most guns here reach
-- 1000 studs. Drawing the tracer all the way there is what filled the sky: laserBeamEffect times its
-- travel at distance / LASER_BEAM_VISUAL_SPEED (200), so a missed shot painted a 1000-stud line that
-- crawled across the map for FIVE SECONDS. With a crowd of enemies missing -- which is most of their
-- shots, by design -- the streaks never cleared.
--
-- Only misses are shortened. A tracer that hit something still runs to the impact point, however far
-- that is, so a long connecting shot looks exactly as it did. Enemy aim is untouched: they miss just
-- as often, the miss simply stops being a permanent line in the sky.
local MISS_TRACER_LENGTH = 150

local function drawRayResults(weapon: Tool?, position: Vector3, rayResults: { castRays.RayResult })
	-- A melee swing fires several rays at one target, so its hit VFX and hit sound have to be capped
	-- at once per humanoid per swing -- otherwise a solid hit stacks half a dozen overlapping white
	-- pops and hit-sound instances. Damage is already bounded server-side by damagePerRay.
	local isMeleeHit = weapon and weapon:GetAttribute(Constants.MELEE_HIT_EFFECT_ATTRIBUTE)
	local impactedHumanoids = {}

	-- A weapon with a visible round (the RPG) flies that model to where each ray landed, and draws no
	-- tracer or impact of its own: the server's explosion is the impact, and it is timed to arrive with
	-- the model. A miss still flies the full range -- that is where the server detonates it.
	local projectile = weapon and weapon:GetAttribute(Constants.PROJECTILE_ATTRIBUTE)
	if typeof(projectile) == "string" then
		for _, rayResult in rayResults do
			projectileEffect(projectile, position, rayResult.position)
		end
		return
	end

	for _, rayResult in rayResults do
		-- The tracer still draws per ray: it is cosmetic, not a hit confirmation, and at melee range
		-- it is over in a few hundredths of a second.
		local tracerEnd = rayResult.position
		if not rayResult.instance then
			local offset = rayResult.position - position
			if offset.Magnitude > MISS_TRACER_LENGTH then
				tracerEnd = position + offset.Unit * MISS_TRACER_LENGTH
			end
		end
		laserBeamEffect(position, tracerEnd)

		if rayResult.instance then
			local taggedHumanoid = rayResult.taggedHumanoid
			if isMeleeHit and taggedHumanoid then
				if impactedHumanoids[taggedHumanoid] then
					continue
				end
				impactedHumanoids[taggedHumanoid] = true
			end

			impactEffect(weapon, rayResult.position, rayResult.normal, taggedHumanoid ~= nil, rayResult.instance)
		end
	end
end

return drawRayResults

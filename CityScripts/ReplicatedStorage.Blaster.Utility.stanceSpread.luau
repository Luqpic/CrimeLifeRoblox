--!strict
-- How wide a shot spreads for the shooter's stance (2026-12-02, the developer's combat brief: "tightest while crouching
-- + ADS, moderate in OTS ADS, wider while moving/strafing, and widest while airborne/sprinting"; "tightens weapon spread
-- by ~25-30%" crouched). A multiplier on the weapon's `spread` attribute, numbers in Blaster.Constants (SPREAD_*).
-- Both sides call it: BlasterController when it fires (and the crosshair opens by it), ShotResolver when it rebuilds a
-- player's rays from the shot's seed, each with its own view of the stance (the server's crouch is Stealth's, its aim the
-- character attribute Aiming), so the client and the server draw the same cone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Blaster.Constants)

export type Stance = { aiming: boolean, crouched: boolean, airborne: boolean, sprinting: boolean, speed: number }

local stanceSpread = {}

-- Pure.
function stanceSpread.of(s: Stance): number
	if s.airborne then
		return Constants.SPREAD_AIR
	end
	if s.sprinting then
		return Constants.SPREAD_SPRINT
	end
	local k = 1
	if s.aiming then
		k *= Constants.SPREAD_AIM
	end
	if s.crouched then
		k *= Constants.SPREAD_CROUCH
	end
	k *= 1 + (Constants.SPREAD_MOVE - 1) * math.clamp(s.speed / Constants.SPREAD_MOVE_SPEED, 0, 1)
	return math.max(k, Constants.SPREAD_MIN)
end

-- A character's stance; `aiming` and `crouched` come from the caller (each side knows them differently).
function stanceSpread.read(character: Model?, aiming: boolean, crouched: boolean): Stance
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local v = if root then root.AssemblyLinearVelocity else Vector3.zero
	return {
		aiming = aiming,
		crouched = crouched,
		airborne = humanoid ~= nil and humanoid.FloorMaterial == Enum.Material.Air and humanoid.SeatPart == nil, -- (a seat is not a jump)
		sprinting = root ~= nil and root:GetAttribute("IsSprinting") == true,
		speed = Vector3.new(v.X, 0, v.Z).Magnitude,
	}
end

return stanceSpread

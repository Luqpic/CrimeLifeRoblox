--!strict
-- Who may fight whom between players' sides (crew phase B7, 2026-12-07; picker "Rival crews and players"). A side is a
-- player and their crew (crew models carry CrewOwner, the player's UserId). Two sides are rivals only in the same turf
-- (the attribute Turf: on a Player for the player, on a crew model for that member; set by Crew.TurfService) or in a
-- crew challenge between them (the owner Player's attribute Challenge; Crew.ChallengeService). Everywhere else a crew
-- never hurts a player and nobody hurts a crew, as before B7. Shared: canDamageHumanoid (client and server) and EnemyAI
-- read it, so the rule cannot drift between them.
local Players = game:GetService("Players")

local Rivals = {}

type Side = Player | Model

-- The UserId a fighter belongs to: a player's own, or a crew member's owner's.
function Rivals.ownerOf(x: Side): number?
	if typeof(x) ~= "Instance" then
		return nil
	end
	if x:IsA("Player") then
		return x.UserId
	end
	local owner = x:GetAttribute("CrewOwner")
	return if typeof(owner) == "number" then owner else nil
end

local function playerOf(x: Side): Player?
	if x:IsA("Player") then
		return x
	end
	return Players:GetPlayerByUserId(Rivals.ownerOf(x) or 0)
end

-- The turf a fighter stands in (a crew member its own, a player theirs).
local function turfOf(x: Side): string?
	local turf = x:GetAttribute("Turf")
	return if typeof(turf) == "string" and turf ~= "" then turf else nil
end

local function challengeOf(x: Side): string?
	local player = playerOf(x)
	local id = player and player:GetAttribute("Challenge")
	return if typeof(id) == "string" and id ~= "" then id else nil
end

-- Whether a and b (each a Player or a crew model) are on rival sides that may fight now.
function Rivals.rivals(a: Side, b: Side): boolean
	local oa, ob = Rivals.ownerOf(a), Rivals.ownerOf(b)
	if not oa or not ob or oa == ob then
		return false
	end
	local ca = challengeOf(a)
	if ca and ca == challengeOf(b) then
		return true
	end
	local ta = turfOf(a)
	return ta ~= nil and ta == turfOf(b)
end

-- Posted heist guards (Heist.Components.GuardPost: WitnessRole "Guard") and a player's crew (2026-12-16, developer: "my
-- crew won't attack ready made polices that are in the new station place"; picker "When they fight you"). A crew may fight
-- a guard while its owner is in a heist (player attribute InHeist) or while that guard is the owner's foe: it targets or
-- was provoked by the owner, it hit the owner or a member, or the owner ordered ATTACK on it. The foe mark is the guard's
-- attribute Foe<UserId> (server time until), written by GuardPost and Crew.CrewTactics through markGuardFoe.
function Rivals.guardFoeKey(userId: number): string
	return "Foe" .. (string.gsub(tostring(userId), "-", "n")) -- (a Studio test player's id is negative)
end

-- Server: `guard` is `userId`'s foe for at least `seconds` more (written at most once a second while it holds).
function Rivals.markGuardFoe(guard: Instance, userId: number, seconds: number)
	local key = Rivals.guardFoeKey(userId)
	local untilAt = workspace:GetServerTimeNow() + seconds
	if (tonumber(guard:GetAttribute(key)) or 0) < untilAt - 1 then
		guard:SetAttribute(key, untilAt)
	end
end

-- Whether crew model `crew` may fight posted guard `guard` now (EnemyAI's targets, canDamageHumanoid's shots).
function Rivals.crewMayFightGuard(crew: Model, guard: Instance): boolean
	local owner = Players:GetPlayerByUserId(Rivals.ownerOf(crew) or 0)
	if not owner then
		return false
	end
	return owner:GetAttribute("InHeist") == true
		or (tonumber(guard:GetAttribute(Rivals.guardFoeKey(owner.UserId))) or 0) > workspace:GetServerTimeNow()
end

return Rivals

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

return Rivals

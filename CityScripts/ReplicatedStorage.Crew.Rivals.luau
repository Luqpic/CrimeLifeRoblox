--!strict
-- Who may fight whom between players' sides (crew phase B7, 2026-12-07; picker "Rival crews and players"). A side is a
-- player and their crew (crew models carry CrewOwner, the player's UserId). Two sides are rivals in the same turf
-- (the attribute Turf: on a Player for the player, on a crew model for that member; set by Crew.TurfService), in a
-- crew challenge between them (the owner Player's attribute Challenge; Crew.ChallengeService), or in a feud (since
-- 2026-12-17 night: one side hurt the other, Crew.FeudService). Otherwise a crew never hurts a player or a crew. Shared: canDamageHumanoid (client and server) and EnemyAI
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

-- Feuds (2026-12-17 night; developer: "sharpen the crew system. Especially what happens when a crew engages with another
-- crew"; picker "Feud on any hit"): whoever on one player's side (the player or a crew member) hurts another player's
-- side makes the two sides rivals for FEUD_FOR s, renewed by each hit (Crew.FeudService marks it). Kept on both players
-- as the attribute Feud<UserId> (server time until), so the client's canDamageHumanoid reads the same rule; one side
-- that is not a player in the server (a test rig's owner) is read from the other's attribute alone.
Rivals.FEUD_FOR = 30

function Rivals.feudKey(userId: number): string
	return "Feud" .. (string.gsub(tostring(userId), "-", "n"))
end

local function feudUntil(owner: number, other: number): number
	local player = Players:GetPlayerByUserId(owner)
	return if player then tonumber(player:GetAttribute(Rivals.feudKey(other))) or 0 else 0
end

-- Whether the sides of UserIds `a` and `b` are in a feud now.
function Rivals.feuding(a: number, b: number): boolean
	local now = workspace:GetServerTimeNow()
	return feudUntil(a, b) > now or feudUntil(b, a) > now
end

-- Server: the sides of `a` and `b` feud for at least `seconds` more (written at most twice a second while it holds).
function Rivals.markFeud(a: number, b: number, seconds: number)
	local untilAt = workspace:GetServerTimeNow() + seconds
	for _, pair in { { a, b }, { b, a } } do
		local player = Players:GetPlayerByUserId(pair[1])
		if player and feudUntil(pair[1], pair[2]) < untilAt - 0.5 then
			player:SetAttribute(Rivals.feudKey(pair[2]), untilAt)
		end
	end
end

-- Bases stay safe (picker "Feud on any hit"): a player shielded on a plot (CityMap.PlotService's PlotSafe) or a crew
-- member standing on one (its own PlotSafe, the same service) is nobody's rival.
local function safe(x: Side): boolean
	return x:GetAttribute("PlotSafe") == true
end

-- The tycoon's shield (2026-12-23): the side of a new player (attribute NewPlayer, Tycoon.OpeningService) and another
-- player's side leave each other alone, both ways, crews included. Police, gangs and guards are no player's side.
function Rivals.shielded(a: Side, b: Side): boolean
	local oa, ob = Rivals.ownerOf(a), Rivals.ownerOf(b)
	if not oa or not ob or oa == ob then
		return false
	end
	local pa, pb = playerOf(a), playerOf(b)
	return (pa ~= nil and pa:GetAttribute("NewPlayer") == true) or (pb ~= nil and pb:GetAttribute("NewPlayer") == true)
end

-- Whether a and b (each a Player or a crew model) are on rival sides that may fight now.
function Rivals.rivals(a: Side, b: Side): boolean
	local oa, ob = Rivals.ownerOf(a), Rivals.ownerOf(b)
	if not oa or not ob or oa == ob or safe(a) or safe(b) or Rivals.shielded(a, b) then
		return false
	end
	local ca = challengeOf(a)
	if ca and ca == challengeOf(b) then
		return true
	end
	local ta = turfOf(a)
	return (ta ~= nil and ta == turfOf(b)) or Rivals.feuding(oa, ob)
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

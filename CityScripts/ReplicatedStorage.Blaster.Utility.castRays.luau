local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Blaster.Constants)
local canDamageHumanoid = require(ReplicatedStorage.Blaster.Utility.canDamageHumanoid)
local findOwningHumanoid = require(ReplicatedStorage.Blaster.Utility.findOwningHumanoid)
local Rivals = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Rivals"))

-- One side's shots pass through that side (2026-12-18, developer: "my bullets would land on my crew which tends to block
-- the fight, make my bullets noclip to the crew"). A side is a player and their crew (Crew.Rivals.ownerOf): a player's
-- shot passes through their own crew members, a crew member's through its owner and the rest of that crew. Crew models
-- carry the tag CREW_TAG (Crew.CrewService.spawnMember, CrewAbilities' offer) and CrewOwner. Shared by the client's
-- tracer and crosshair, the server's ShotResolver and EnemyAI's line of sight, so they agree.
local CREW_TAG = "CrewSide"
local function addOwnSide(shooter: Player | Model, shooterCharacter: Instance?, exclude: { Instance })
	local ownerId = Rivals.ownerOf(shooter)
	if not ownerId then
		return -- a gang member, an officer, a guard: no side of their own
	end
	for _, member in CollectionService:GetTagged(CREW_TAG) do
		if member ~= shooterCharacter and member:GetAttribute("CrewOwner") == ownerId then
			table.insert(exclude, member)
		end
	end
	if not shooter:IsA("Player") then
		local owner = Players:GetPlayerByUserId(ownerId)
		if owner and owner.Character then
			table.insert(exclude, owner.Character)
		end
	end
end

export type RayResult = {
	taggedHumanoid: Humanoid?,
	position: Vector3,
	normal: Vector3,
	instance: Instance?,
}

-- Roblox refuses any single shapecast longer than this ('Attempt to shapecast with distance N. The
-- maximum distance is 1024.'), and it throws rather than clamping -- so a weapon whose range
-- exceeded it used to error on every shot and resolve zero hits.
-- 1023, not the engine's 1024 (2026-12-03): `unit * 1024` comes out a hair long in floats ("Attempt to shapecast with
-- distance 1024.000122", seen in the News Station's guard tick), so a full segment stays a stud short of the cap.
local MAX_SHAPECAST_DISTANCE = 1023

-- Spherecast of unlimited length: walks the ray in <=1024-stud segments and returns the first hit.
-- For the common case (every weapon at or under the cap) this is a single Spherecast, identical to
-- calling Workspace:Spherecast directly.
local function spherecast(position: Vector3, radius: number, direction: Vector3, params: RaycastParams): RaycastResult?
	local distance = direction.Magnitude
	if distance <= MAX_SHAPECAST_DISTANCE then
		return Workspace:Spherecast(position, radius, direction, params)
	end

	local unit = direction / distance
	local travelled = 0
	while travelled < distance do
		local segment = math.min(MAX_SHAPECAST_DISTANCE, distance - travelled)
		local result = Workspace:Spherecast(position + unit * travelled, radius, unit * segment, params)
		if result then
			return result
		end
		travelled += segment
	end

	return nil
end

-- Invisible logic volumes stop no shot (2026-11-20, developer: bullets would not go out through the open vault door;
-- the corridor's zone box, BankVaultZone3, begins exactly at the door). A part that is invisible (Transparency at
-- least GHOST_TRANSPARENCY), not collidable and nobody's body (zone boxes, prompt anchors, spawn pads: 302 in the city
-- on that day) is excluded and the cast runs again, at most GHOST_PASSES times. A character's invisible root still
-- counts (it belongs to a humanoid).
local GHOST_TRANSPARENCY = 0.95
local GHOST_PASSES = 8

local function isGhost(instance: Instance): boolean
	return instance:IsA("BasePart")
		and not instance.CanCollide
		and instance.Transparency >= GHOST_TRANSPARENCY
		and findOwningHumanoid(instance) == nil
end

local function solidcast(position: Vector3, radius: number, direction: Vector3, params: RaycastParams): RaycastResult?
	local result = spherecast(position, radius, direction, params)
	local passes = 0
	while result and passes < GHOST_PASSES and isGhost(result.Instance) do
		passes += 1
		params:AddToFilter(result.Instance)
		result = spherecast(position, radius, direction, params)
	end
	return result
end

-- `shooter` is either a Player (a player-held blaster) or a character Model (an AI enemy firing
-- through the shared shot resolver). Everything below is identical for both; only "which character
-- do we exclude" and "is there a team collision group" differ, and an enemy has no team by design.
local function castRays(
	shooter: Player | Model,
	position: Vector3,
	directions: { Vector3 },
	radius: number,
	staticOnly: boolean?
): { RayResult }
	local exclude = CollectionService:GetTagged(Constants.RAY_EXCLUDE_TAG)

	if staticOnly then
		local nonStatic = CollectionService:GetTagged(Constants.NON_STATIC_TAG)
		-- Append nonStatic to exclude
		table.move(nonStatic, 1, #nonStatic, #exclude + 1, exclude)
	end

	local isPlayer = shooter:IsA("Player")

	-- Always exclude the shooter's own character so nobody shoots themselves point blank
	local shooterCharacter = if isPlayer then (shooter :: Player).Character else shooter
	if shooterCharacter then
		table.insert(exclude, shooterCharacter)
	end
	addOwnSide(shooter, shooterCharacter, exclude)
	-- out of a car (2026-12-22, Vehicles.DriveBy): its own car and everyone riding in it stop no shot
	local own = shooterCharacter and shooterCharacter:FindFirstChildOfClass("Humanoid")
	local seat = own and own.SeatPart
	local car = seat and seat.Parent
	if car and car:FindFirstChild("Chassis") then
		table.insert(exclude, car)
		for _, other in car:GetChildren() do
			local rider = (other:IsA("Seat") or other:IsA("VehicleSeat")) and other.Occupant
			if rider and rider.Parent then
				table.insert(exclude, rider.Parent)
			end
		end
	end

	local collisionGroup = nil

	-- If the shooter is a player on a team, use that team's collision group to ensure the ray passes
	-- through characters and forcefields on that team.
	if isPlayer and (shooter :: Player).Team and not (shooter :: Player).Neutral then
		collisionGroup = (shooter :: Player).Team.Name
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	params.FilterDescendantsInstances = exclude
	if collisionGroup then
		params.CollisionGroup = collisionGroup
	end

	local rayResults = {}

	for _, direction in directions do
		-- In order to provide a simple form of bullet magnetism, we use spherecasts with a small radius instead of raycasts.
		-- This allows closely grazing shots to register as hits, making blasters feel a bit more accurate and improving the 'game feel'.
		local raycastResult = solidcast(position, radius, direction, params)
		local rayResult: RayResult = {
			position = position + direction,
			normal = direction.Unit,
		}

		if raycastResult then
			rayResult.position = raycastResult.Position
			rayResult.normal = raycastResult.Normal
			rayResult.instance = raycastResult.Instance

			-- Resolved by walking up rather than with a single Parent hop: a hit on a carried weapon
			-- belongs to whoever is holding it. See findOwningHumanoid for what the single hop cost.
			local humanoid = findOwningHumanoid(raycastResult.Instance)
			if humanoid and canDamageHumanoid(shooter, humanoid) then
				rayResult.taggedHumanoid = humanoid
			end
		end

		table.insert(rayResults, rayResult)
	end

	return rayResults
end

return castRays

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Blaster.Constants)
-- the impact sounds (2026-12-17 later): a round on the world by its surface, a round into a player, a melee weapon's own
-- Hit, all through Combat.CombatAudio (pooled, in the mix)
local CombatAudio = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CombatAudio"))
-- someone else's round striking within IMPACT_NEAR of you: a small flinch away from it, with its surface sound
-- (2026-12-17, Combat.CameraFX); your own rounds never do
local CameraFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CameraFX"))
local IMPACT_NEAR = 8
-- the anime hits (2026-12-21, Combat.AnimeFX v2: the Unreal sheets): a bullet into the world by its surface, a body,
-- a melee weapon's blade or blunt hit. Each falls back to the 2026-12-02 rigs below while its sheet is not uploaded.
local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
local METAL = {
	[Enum.Material.Metal] = true, [Enum.Material.DiamondPlate] = true, [Enum.Material.CorrodedMetal] = true,
	[Enum.Material.Foil] = true,
}
local WOOD = { [Enum.Material.Wood] = true, [Enum.Material.WoodPlanks] = true }
local GLASS = { [Enum.Material.Glass] = true, [Enum.Material.Ice] = true }
local BLUNT = { Baton = true, ["Baseball Bat"] = true, Crowbar = true }
local function surfaceRecipe(hitPart: Instance?): string
	if hitPart and hitPart:IsA("BasePart") then
		local m = hitPart.Material
		if METAL[m] or (hitPart:FindFirstAncestorOfClass("Model") and hitPart:FindFirstAncestorOfClass("Model"):HasTag("PlayerCar")) then
			return "HitMetal"
		elseif WOOD[m] then
			return "HitWood"
		elseif GLASS[m] or hitPart.Transparency > 0.3 then
			return "HitGlass"
		end
	end
	return "HitSurface"
end
-- the impact's size in studs: a round 2.2, a shotgun pellet smaller (it lands in a cluster)
local function hitSize(weapon: Tool?): number
	local rays = weapon and tonumber(weapon:GetAttribute("raysPerShot")) or 1
	return if rays > 1 then 1.5 else 2.2
end

local environmentImpactTemplate = ReplicatedStorage.Blaster.Objects.EnvironmentImpact
local characterImpactTemplate = ReplicatedStorage.Blaster.Objects.CharacterImpact
local meleeImpactTemplate = ReplicatedStorage.Blaster.Objects.MeleeImpact

local IMPACT_LIFETIME = 0.5
local DEFAULT_EMIT_COUNT = 10

-- Bullet holes (2026-12-02, combat brief: "bullet-hole decals on world geometry"): a drawn hole (tools/guikit/fx) on a
-- clear local part flush with what was hit, only on ANCHORED world parts (a hole would float off a car or a body), never
-- from melee. BULLET_HOLE_MAX at once (the oldest goes first, cheap on phones); each fades out over its last second.
local TweenService = game:GetService("TweenService")
local holes: { BasePart } = {}
local holeFolder: Folder? = nil
local function bulletHole(position: Vector3, normal: Vector3, hitPart: Instance?)
	if not (hitPart and hitPart:IsA("BasePart") and hitPart.Anchored and hitPart.Transparency < 0.5) then
		return
	end
	if hitPart:FindFirstAncestorOfClass("Model") and hitPart:FindFirstAncestorOfClass("Model"):FindFirstChildOfClass("Humanoid") then
		return
	end
	if not (holeFolder and holeFolder.Parent) then
		local folder = Instance.new("Folder")
		folder.Name = "BulletHoles"
		folder.Parent = Workspace
		holeFolder = folder
	end
	local size = Constants.BULLET_HOLE_SIZE
	local hole = Instance.new("Part")
	hole.Name = "BulletHole"
	hole.Anchored = true
	hole.CanCollide = false
	hole.CanQuery = false
	hole.CanTouch = false
	hole.CastShadow = false
	hole.Transparency = 1
	hole.Size = Vector3.new(size, size, 0.02)
	-- Front face (-Z, the look) out along the surface normal, turned at random so holes never repeat
	hole.CFrame = CFrame.lookAlong(position + normal * 0.012, normal) * CFrame.Angles(0, 0, math.random() * math.pi * 2)
	local decal = Instance.new("Decal")
	decal.Texture = Constants.BULLET_HOLE_IMAGE
	decal.Face = Enum.NormalId.Front
	decal.Parent = hole
	hole.Parent = holeFolder
	table.insert(holes, hole)
	while #holes > Constants.BULLET_HOLE_MAX do
		local oldest = table.remove(holes, 1)
		if oldest then
			oldest:Destroy()
		end
	end
	task.delay(Constants.BULLET_HOLE_LIFETIME - 1, function()
		if hole.Parent then
			TweenService:Create(decal, TweenInfo.new(1), { Transparency = 1 }):Play()
		end
	end)
	task.delay(Constants.BULLET_HOLE_LIFETIME, function()
		local i = table.find(holes, hole)
		if i then
			table.remove(holes, i)
		end
		hole:Destroy()
	end)
end

-- The melee impact is an authored rig of eight emitters whose particles live up to 1.4s -- an order
-- of magnitude more particle work than the two-emitter gun impacts, and it fires once per connected
-- swing per humanoid. Two bounds keep a brawl cheap. Neither applies to the gun impacts below.
local MELEE_MAX_DISTANCE = 250
local MELEE_MAX_CONCURRENT = 12

-- Read off the template once, so the per-hit path never has to measure the rig.
local meleeParticleLifetime = IMPACT_LIFETIME
for _, descendant in meleeImpactTemplate:GetDescendants() do
	if descendant:IsA("ParticleEmitter") then
		meleeParticleLifetime = math.max(meleeParticleLifetime, descendant.Lifetime.Max)
	end
end

local activeMeleeImpacts = 0

-- Gun impacts in a big fight (2026-12-17 evening, fight lag, "Lighter effects in big fights"): thirty attackers struck
-- about 27 times a second, each a cloned spark rig and a hole. Someone else's round past GUN_MAX_DISTANCE, or over
-- GUN_MAX_CONCURRENT effects alive at once, plays only its sound (and the near flinch); your own rounds always show.
local GUN_MAX_DISTANCE = 250
local GUN_MAX_CONCURRENT = 12
local activeGunImpacts = 0

-- `weapon` may be nil: ShotReplication calls through to drawRayResults even when the shooter's tool
-- is not streamed in on this client, so it must never be indexed unguarded.
-- `hitPart` (2026-12-02): what the ray hit, for the bullet hole's checks; nil from older callers.
local function impactEffect(weapon: Tool?, position: Vector3, normal: Vector3, isCharacter: boolean, hitPart: Instance?)
	-- A melee weapon landing on a character gets its own effect. Everything else -- including that
	-- same melee weapon hitting the environment -- falls through to the shared gun impacts below,
	-- unchanged.
	if isCharacter and weapon and weapon:GetAttribute(Constants.MELEE_HIT_EFFECT_ATTRIBUTE) then
		-- Past this range the rig covers a few pixels and the sound is beyond its rolloff, so
		-- nothing is built at all.
		local camera = Workspace.CurrentCamera
		if camera and (camera.CFrame.Position - position).Magnitude > MELEE_MAX_DISTANCE then
			return
		end

		local impact = meleeImpactTemplate:Clone()
		impact.CFrame = CFrame.lookAlong(position, normal)
		impact.Parent = Workspace
		local heavy = weapon:GetAttribute("_HeavyHit") == true
		local animeName = if heavy then "HeavyHit" elseif BLUNT[weapon.Name] then "BluntHit" else "SlashHit"
		local anime = if activeMeleeImpacts < MELEE_MAX_CONCURRENT
			then AnimeFX.burst(animeName, CFrame.lookAlong(position, normal), nil, if heavy then 5 else 4)
			else 0

		-- Over the cap the part is still built and still carries the hit sound; only the particles
		-- are dropped. A crowded fight degrades by losing visuals, never by losing hit feedback.
		local lifetime = IMPACT_LIFETIME
		if activeMeleeImpacts < MELEE_MAX_CONCURRENT and anime == 0 then
			activeMeleeImpacts += 1
			for _, descendant in impact:GetDescendants() do
				if descendant:IsA("ParticleEmitter") then
					-- EmitCount is an attribute on the template, so the burst is tuned in Studio.
					descendant:Emit(descendant:GetAttribute("EmitCount") or DEFAULT_EMIT_COUNT)
				end
			end
			lifetime = math.max(lifetime, meleeParticleLifetime)
			task.delay(meleeParticleLifetime, function()
				activeMeleeImpacts -= 1
			end)
		end

		-- The hit sound is played here rather than off an animation marker so it only fires on a
		-- swing that actually connects. It is parented to the impact part for positional audio, so
		-- the part has to outlive the clip.
		-- Hit is normally a single Sound. A weapon may instead supply a FOLDER of them, in which case
		-- one is picked per landed hit -- the Knife carries two so repeated stabs do not machine-gun
		-- the same clip. Every other weapon still has a plain Sound here and takes the first branch.
		local sounds = weapon:FindFirstChild("Sounds")
		local hitSound = CombatAudio.pick(sounds and sounds:FindFirstChild("Hit"))
		if hitSound then
			CombatAudio.template(hitSound, position, CombatAudio.group("Bodies"), { priority = 3 })
		end

		Debris:AddItem(impact, lifetime)
		return
	end

	local own = Players.LocalPlayer.Character
	local mine = weapon ~= nil and own ~= nil and weapon:IsDescendantOf(own)
	if isCharacter then
		CombatAudio.playerHit(position, hitPart, weapon)
	else
		CombatAudio.surface(position, normal, hitPart, weapon)
		if not mine then
			CameraFX.near("impactNear", position, IMPACT_NEAR)
		end
	end
	local camera = Workspace.CurrentCamera
	if not mine and (activeGunImpacts >= GUN_MAX_CONCURRENT
		or (camera ~= nil and (camera.CFrame.Position - position).Magnitude > GUN_MAX_DISTANCE)) then
		return
	end
	activeGunImpacts += 1

	-- the anime hit (falls through to the old rig when its sheet is not uploaded)
	local cf = CFrame.lookAlong(position, normal)
	local played = if isCharacter
		then AnimeFX.burst("HitBody", cf, nil, hitSize(weapon))
		else AnimeFX.burst(surfaceRecipe(hitPart), cf, nil, hitSize(weapon))
	if played > 0 then
		if not isCharacter and not (weapon and weapon:GetAttribute(Constants.MELEE_HIT_EFFECT_ATTRIBUTE)) then
			bulletHole(position, normal, hitPart)
		end
		task.delay(IMPACT_LIFETIME, function()
			activeGunImpacts -= 1
		end)
		return
	end

	local impact
	if isCharacter then
		impact = characterImpactTemplate:Clone()
		impact.CFrame = CFrame.lookAlong(position, normal)
		impact.Parent = Workspace

		-- sparks thrown back out of the hit toward the shooter (the template's cone, 2026-12-02)
		impact.SparkEmitter:Emit(14)
		impact.CircleEmitter:Emit(2)
	else
		impact = environmentImpactTemplate:Clone()
		impact.CFrame = CFrame.lookAlong(position, normal)
		impact.Parent = Workspace

		impact.SparkEmitter:Emit(10)
		impact.CircleEmitter:Emit(2)
		-- a puff of dust off the surface and a hole that stays a while (2026-12-02); a melee weapon leaves no hole
		local dust = impact:FindFirstChild("DustEmitter") :: ParticleEmitter?
		if dust then
			dust:Emit(5)
		end
		if not (weapon and weapon:GetAttribute(Constants.MELEE_HIT_EFFECT_ATTRIBUTE)) then
			bulletHole(position, normal, hitPart)
		end
	end

	-- the dust lives a little longer than the sparks
	task.delay(if isCharacter then IMPACT_LIFETIME else IMPACT_LIFETIME + 0.4, function()
		activeGunImpacts -= 1
		impact:Destroy()
	end)
end

return impactEffect

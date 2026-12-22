--!strict
-- The anime muzzle flash (2026-12-21, Combat.AnimeFX v2; developer: "every interaction feels chaotic and immersive"),
-- shared by your viewmodel (ViewModelController) and everyone else's guns (ShotReplication). The recipe by the gun:
-- a silenced one only a puff, a shotgun the wide flash, a rifle the long one, a pistol the short one; every shot also
-- throws a shell (pistols and rifles). Played on the muzzle attachment so it rides a moving gun. Returns the layers
-- played (0 while the sheets are not uploaded: the caller then emits the old FlashEmitter).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))

local muzzleFx = {}

local SILENCED = { ["MP5-SD"] = true, ["Silenced Pistol"] = true }

function muzzleFx.recipe(blaster: Instance?): string?
	if not blaster then
		return "MuzzlePistol"
	end
	if blaster:GetAttribute("meleeHitEffect") or blaster:GetAttribute("projectile") then
		return nil -- (melee: an empty muzzle; the RPG: RocketLaunch from projectileEffect)
	end
	if SILENCED[blaster.Name] then
		return "MuzzleSilenced"
	end
	local category = blaster:GetAttribute("Category")
	if category == "Shotgun" then
		return "MuzzleShotgun"
	elseif category == "AutoRifle" then
		return "MuzzleRifle"
	end
	return "MuzzlePistol"
end

-- The guns' MuzzleAttachments never face down the barrel (2026-12-22, measured on all 79: the barrel is their +Z, +X on
-- the PB, +X or -X on some viewmodels), so what a recipe throws to the Front went back at the shooter and the shells
-- left. A second attachment beside it, made once a gun, looks down the barrel: the level axis of the muzzle's own that
-- points most away from the gun's middle.
function muzzleFx.aimed(muzzle: Attachment): Attachment
	local host = muzzle.Parent :: Instance
	local made = host:FindFirstChild("MuzzleAimed")
	if made and made:IsA("Attachment") then
		return made
	end
	local gun = muzzle:FindFirstAncestorOfClass("Tool") or muzzle:FindFirstAncestorOfClass("Model") or host
	local sum, volume = Vector3.zero, 0
	for _, p in gun:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local v = p.Size.X * p.Size.Y * p.Size.Z
			sum += p.Position * v
			volume += v
		end
	end
	local out = if volume > 0 then muzzle.WorldCFrame:VectorToObjectSpace(muzzle.WorldPosition - sum / volume) else Vector3.zAxis
	local axis = if math.abs(out.X) > math.abs(out.Z) then Vector3.xAxis * math.sign(out.X)
		else Vector3.zAxis * (if out.Z < 0 then -1 else 1)
	local aim = Instance.new("Attachment")
	aim.Name = "MuzzleAimed"
	aim.CFrame = muzzle.CFrame * CFrame.lookAlong(Vector3.zero, axis)
	aim.Parent = host
	return aim
end

function muzzleFx.play(blaster: Instance?, muzzle: Instance?): number
	if not (muzzle and muzzle:IsA("Attachment") and muzzle.Parent) then
		return 0
	end
	local recipe = muzzleFx.recipe(blaster)
	if not recipe then
		return 0
	end
	local aim = muzzleFx.aimed(muzzle)
	local played = AnimeFX.attach(recipe, aim, nil, 1.6)
	if played > 0 and recipe ~= "MuzzleShotgun" and recipe ~= "MuzzleSilenced" then
		AnimeFX.attach("Shell", aim, nil, 1.6)
	end
	return played
end

return muzzleFx

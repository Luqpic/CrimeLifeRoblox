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

function muzzleFx.play(blaster: Instance?, muzzle: Instance?): number
	if not (muzzle and muzzle:IsA("Attachment")) then
		return 0
	end
	local recipe = muzzleFx.recipe(blaster)
	if not recipe then
		return 0
	end
	local played = AnimeFX.attach(recipe, muzzle, nil, 1.6)
	if played > 0 and recipe ~= "MuzzleShotgun" and recipe ~= "MuzzleSilenced" then
		AnimeFX.attach("Shell", muzzle, nil, 1.6)
	end
	return played
end

return muzzleFx

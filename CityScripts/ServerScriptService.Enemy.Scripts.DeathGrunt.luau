--!strict
-- A short grunt where a body drops (2026-12-03, developer: "There's a weird crash sound when you kill teh enemies, I
-- suggest just use a normal death sound"; picker "Short grunt"): one of three Pro Sound Effects death cries (Roblox's
-- licensed library), quiet, 3D at the body, a little pitch spread. Played on the server into the body's root, so
-- everyone near hears it once. EnemyAI plays it on every enemy and officer death.
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local Debris = game:GetService("Debris")

local IDS = { -- the death grunts in gang voices (VoiceStudio, the sound overhaul 2026-12-09; were Pro Sound Effects death cries)
	HouseSounds.Death1,
	HouseSounds.Death2,
	HouseSounds.Death3,
}
local VOLUME = 0.45
-- (2026-12-17 later) a woman's look (attribute Voice "f", CivilianService) cries out in a woman's voice: Pro Sound Effects
-- "Female Voices, Short Screams" (Combat.CombatAudio.SETS.HurtF), levelled; every death grunt is in the Voices group
-- (SoundService.Main.Combat.Voices: the Combat slider)
local CombatAudio = require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("CombatAudio"))
local FEMALE = CombatAudio.SETS.HurtF

local DeathGrunt = {}

function DeathGrunt.play(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "DeathGrunt"
	if character:GetAttribute("Voice") == "f" and FEMALE then
		local take = FEMALE.takes[math.random(#FEMALE.takes)]
		sound.SoundId = "rbxassetid://" .. tostring(take.id)
		sound.Volume = math.clamp(10 ^ ((FEMALE.target - (take.rms or FEMALE.target)) / 20), 0.05, 4)
	else
		sound.SoundId = IDS[math.random(#IDS)]
		sound.Volume = VOLUME
	end
	sound.SoundGroup = CombatAudio.group("Voices")
	sound.PlaybackSpeed = 0.94 + math.random() * 0.12
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 90
	sound.Parent = root
	sound:Play()
	Debris:AddItem(sound, 2)
end

return DeathGrunt

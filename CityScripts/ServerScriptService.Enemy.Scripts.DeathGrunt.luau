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

local DeathGrunt = {}

function DeathGrunt.play(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "DeathGrunt"
	sound.SoundId = IDS[math.random(#IDS)]
	sound.Volume = VOLUME
	sound.PlaybackSpeed = 0.94 + math.random() * 0.12
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 90
	sound.Parent = root
	sound:Play()
	Debris:AddItem(sound, 2)
end

return DeathGrunt

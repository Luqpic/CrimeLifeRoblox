local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Blaster.Constants)
local playSoundFromSource = require(script.Parent.playSoundFromSource)

local random = Random.new()

local function playRandomSoundFromSource(soundTemplates: Folder, source: Instance)
	local sounds = soundTemplates:GetChildren()
	local sound = sounds[random:NextInteger(1, #sounds)]
	-- each play pitched a little up or down (2026-12-02, combat brief: "so full-auto bursts don't sound like a robotic
	-- loop"): every gunshot, yours and the ones others fire (ShotReplication)
	local jitter = Constants.SHOT_PITCH_JITTER
	playSoundFromSource(sound, source, random:NextNumber(1 - jitter, 1 + jitter))
end

return playRandomSoundFromSource

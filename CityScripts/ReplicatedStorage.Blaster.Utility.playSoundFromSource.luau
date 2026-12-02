-- `pitch` (optional) multiplies the template's own PlaybackSpeed (2026-12-02: gunshots vary, playRandomSoundFromSource).
local function playSoundFromSource(soundTemplate: Sound, source: Instance, pitch: number?)
	local sound = soundTemplate:Clone()
	sound.PlaybackSpeed = soundTemplate.PlaybackSpeed * (pitch or 1)
	sound.Parent = source

	sound:Play()
	sound.Ended:Once(function()
		if sound:IsDescendantOf(game) then
			sound:Destroy()
		end
	end)
end

return playSoundFromSource

-- AimPitch (2026-11-20): a shoulder-camera player's aim pitch (Blaster.Scripts.ShoulderCamera reports it on the
-- RemoteEvent Blaster.Remotes.AimPitch: reliable, so the closing 0 is never lost; review I2), kept on their
-- character as attribute AimPitch so every other
-- client leans that upper body the same way (StarterPlayerScripts.AimPitchView). Only a finite number is taken,
-- clamped to +-SHOULDER_MAX_PITCH_DEGREES, at most one per AIM_PITCH_MIN_INTERVAL s; a 0 (the shoulder view ended) is
-- always taken so nobody is left tilted. Cosmetic only: nothing reads it for hits.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Blaster.Constants)
local shoulderMath = require(ReplicatedStorage.Blaster.Utility.shoulderMath)

local remote = ReplicatedStorage.Blaster.Remotes.AimPitch
local MAX_PITCH = math.rad(Constants.SHOULDER_MAX_PITCH_DEGREES)
local lastAt: { [Player]: number } = {}

local aimAt: { [Player]: number } = {}

remote.OnServerEvent:Connect(function(player: Player, value: any, aiming: any)
	local pitch = shoulderMath.acceptPitch(value, MAX_PITCH)
	local character = player.Character
	if pitch == nil or not character then
		return
	end
	-- 2026-12-01: aiming down the sights (a boolean only, a change at most ten times a second; ending the view always
	-- clears it) is attribute Aiming: every view leans that head toward the right shoulder (AimPitchView)
	local wants = if aiming == true then true else nil
	if character:GetAttribute("Aiming") ~= wants then
		local now = os.clock()
		if wants == nil or shoulderMath.due(aimAt[player], now, 0.1) then
			aimAt[player] = now
			character:SetAttribute("Aiming", wants)
		end
	end
	local now = os.clock()
	if pitch ~= 0 and not shoulderMath.due(lastAt[player], now, Constants.AIM_PITCH_MIN_INTERVAL) then
		return
	end
	lastAt[player] = now
	character:SetAttribute("AimPitch", math.round(pitch * 100) / 100)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	lastAt[player] = nil
	aimAt[player] = nil
end)

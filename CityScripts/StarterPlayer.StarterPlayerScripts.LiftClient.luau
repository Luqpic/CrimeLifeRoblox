-- A lift ride on this screen (ServerScriptService.Lifts.Lift, 2026-12-05, picker "Step-in lift cabs, both"): the
-- motor hum fading in and out, a jolt as it sets off and as it stops, and a light shake on the way. The doors, the
-- floor count and the ding play in the world (the server).
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local CameraShake = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CameraFX")) -- (2026-12-17: was UI.CameraShake)
local remote = ReplicatedStorage:WaitForChild("LiftRemotes"):WaitForChild("LiftRide") :: RemoteEvent

local HUM_ID = HouseSounds.LiftHum -- (was Creator Store "Dark Deception - Elevator Moving Loop")
local HUM_VOLUME = 0.45

local hum = Instance.new("Sound")
hum.Name = "LiftHum"
hum.SoundId = HUM_ID
hum.Looped = true
hum.Volume = 0
hum.Parent = SoundService

local riding = 0
remote.OnClientEvent:Connect(function(seconds: unknown)
	if type(seconds) ~= "number" or seconds <= 0 or seconds > 15 then
		return
	end
	riding += 1
	local mine = riding
	hum.Volume = 0
	hum:Play()
	TweenService:Create(hum, TweenInfo.new(0.4), { Volume = HUM_VOLUME }):Play()
	CameraShake.shake(0.5, 0.25) -- (it sets off)
	local t0 = os.clock()
	while os.clock() - t0 < seconds - 0.35 and riding == mine do
		CameraShake.shake(0.1, 0.35)
		task.wait(0.35)
	end
	if riding ~= mine then
		return
	end
	TweenService:Create(hum, TweenInfo.new(0.35), { Volume = 0 }):Play()
	task.wait(0.35)
	CameraShake.shake(0.6, 0.3) -- (it stops)
	if riding == mine then
		hum:Stop()
	end
end)

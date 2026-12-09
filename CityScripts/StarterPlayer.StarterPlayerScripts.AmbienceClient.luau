--!strict
-- The city's ambience (2026-12-09 evening, the sound overhaul; picker "City ambience"): quiet looping beds by where the
-- camera is, crossfaded. Outdoors the street (traffic, people), above the rooftops the distant city; inside the bank
-- lobby a quiet room, on the casino floor its crowd and slot machines, down in the vaults a muffled rumble. Beds from
-- earshot (Art/Audio/world.py, UI.SoundIds Amb*), 2D in SoundService under SoundGroup Main.Ambience (one place for a
-- volume slider). Zones are boxes copied from the heists' own zone parts (HeistZones.BankZone, CasinoZones.WingAZone and
-- WingBZone) and the vault shells (Map.UndergroundShells), measured in Edit; first match wins.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SoundIds = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("SoundIds"))

local ZONES: { { bed: string, center: Vector3, size: Vector3 } } = {
	{ bed = "AmbUnderpass", center = Vector3.new(1371, -100, 2435), size = Vector3.new(139, 128, 424) }, -- bank vaults
	{ bed = "AmbUnderpass", center = Vector3.new(-700, -300, 2790), size = Vector3.new(89, 96, 394) }, -- casino vault
	{ bed = "AmbBank", center = Vector3.new(1220, 20, 2323), size = Vector3.new(114, 30, 107) }, -- bank lobby
	{ bed = "AmbCasino", center = Vector3.new(-754, 38, 2765), size = Vector3.new(71, 74, 158) }, -- casino wing A
	{ bed = "AmbCasino", center = Vector3.new(-670, 38, 2849), size = Vector3.new(71, 74, 158) }, -- casino wing B
	{ bed = "AmbBank", center = Vector3.new(-594, 2606, 11), size = Vector3.new(40, 24, 40) }, -- the crew room
}
local BEDS = { AmbCity = 0.6, AmbCityFar = 0.55, AmbBank = 0.5, AmbCasino = 0.6, AmbUnderpass = 0.6 }
local HIGH = 90 -- above this (studs) outdoors: the distant city
local FADE = TweenInfo.new(1.6, Enum.EasingStyle.Sine)

local main = SoundService:FindFirstChild("Main") or Instance.new("SoundGroup")
main.Name = "Main"
main.Parent = SoundService
local group = main:FindFirstChild("Ambience") :: SoundGroup? or Instance.new("SoundGroup")
group.Name = "Ambience"
group.Parent = main

local sounds: { [string]: Sound } = {}
for bed in BEDS do
	local s = Instance.new("Sound")
	s.Name = bed
	s.SoundId = SoundIds[bed]
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = group
	s.Parent = SoundService
	sounds[bed] = s
end

local function bedAt(p: Vector3): string
	for _, z in ZONES do
		local d = (p - z.center):Abs()
		if d.X <= z.size.X / 2 and d.Y <= z.size.Y / 2 and d.Z <= z.size.Z / 2 then
			return z.bed
		end
	end
	return if p.Y > HIGH then "AmbCityFar" else "AmbCity"
end

local current: string? = nil
while true do
	local camera = workspace.CurrentCamera
	local bed = camera and bedAt(camera.CFrame.Position)
	if bed and bed ~= current then
		current = bed
		for name, s in sounds do
			local target = if name == bed then BEDS[name] else 0
			if target > 0 and not s.IsPlaying then
				s:Play()
			end
			local tween = TweenService:Create(s, FADE, { Volume = target })
			tween:Play()
			if target == 0 then
				tween.Completed:Once(function(state)
					if state == Enum.PlaybackState.Completed and current ~= name then
						s:Pause() -- (a silent bed costs nothing paused)
					end
				end)
			end
		end
	end
	task.wait(0.5)
end

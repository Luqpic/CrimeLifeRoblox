-- The Gore setting (2026-12-17, realistic injuries; picker "Setting, on by default"): the profile's goreOff becomes the
-- player attribute GoreOff at load (GoreClient reads it); the GORE button on your player card sends
-- Combat.Remotes.SetGore(off: boolean), checked and saved here.
-- The volume sliders beside it (2026-12-17 later, picker "Sliders on the player card"): Combat.Remotes.SetVolume(attribute,
-- value 0..1) for VolCombat, VolAmbience, VolInterface (Combat.CombatAudio.SLIDERS), saved as volCombat... in the profile;
-- since 2026-12-17 also CamShake, the CAMERA SHAKE slider (Combat.CameraFX), saved as camShake.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gore = require(ReplicatedStorage.Combat.Gore)
local ProfileGateway = require(script.Parent.ProfileGateway) :: any

local GAP = 0.5 -- s between two changes from one player
local last: { [Player]: number } = {}

-- attribute -> profile field
local VOLUMES = { VolCombat = "volCombat", VolAmbience = "volAmbience", VolInterface = "volInterface", CamShake = "camShake" }
local lastVolume: { [Player]: number } = {}

ProfileGateway.registerHydrator(function(player: Player, profile)
	player:SetAttribute(Gore.OFF_ATTRIBUTE, if profile.Data.goreOff == true then true else nil)
	for attribute, field in VOLUMES do
		local value = profile.Data[field]
		player:SetAttribute(attribute, if type(value) == "number" and value == value then math.clamp(value, 0, 1) else 1)
	end
end)

ReplicatedStorage.Combat.Remotes.SetVolume.OnServerEvent:Connect(function(player: Player, attribute: unknown, value: unknown)
	local field = type(attribute) == "string" and VOLUMES[attribute]
	if not field or type(value) ~= "number" or value ~= value then -- (value ~= value: NaN)
		return
	end
	local now = os.clock()
	if now - (lastVolume[player] or -math.huge) < 0.1 then
		return
	end
	lastVolume[player] = now
	local v = math.floor(math.clamp(value, 0, 1) * 100 + 0.5) / 100
	player:SetAttribute(attribute :: string, v)
	ProfileGateway.mirror(player, function(profile)
		profile.Data[field] = v
	end)
end)

ReplicatedStorage.Combat.Remotes.SetGore.OnServerEvent:Connect(function(player: Player, off: unknown)
	if typeof(off) ~= "boolean" then
		return
	end
	local now = os.clock()
	if now - (last[player] or -math.huge) < GAP then
		return
	end
	last[player] = now
	player:SetAttribute(Gore.OFF_ATTRIBUTE, if off then true else nil)
	ProfileGateway.mirror(player, function(profile)
		profile.Data.goreOff = off
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	last[player] = nil
	lastVolume[player] = nil
end)

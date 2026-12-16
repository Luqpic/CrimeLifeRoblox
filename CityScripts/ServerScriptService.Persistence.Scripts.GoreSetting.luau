-- The Gore setting (2026-12-17, realistic injuries; picker "Setting, on by default"): the profile's goreOff becomes the
-- player attribute GoreOff at load (GoreClient reads it); the GORE button on your player card sends
-- Combat.Remotes.SetGore(off: boolean), checked and saved here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Gore = require(ReplicatedStorage.Combat.Gore)
local ProfileGateway = require(script.Parent.ProfileGateway) :: any

local GAP = 0.5 -- s between two changes from one player
local last: { [Player]: number } = {}

ProfileGateway.registerHydrator(function(player: Player, profile)
	player:SetAttribute(Gore.OFF_ATTRIBUTE, if profile.Data.goreOff == true then true else nil)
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
end)

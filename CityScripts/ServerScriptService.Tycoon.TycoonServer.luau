--!strict
-- Starts the tycoon (2026-12-23): the service that owns it all, then what feeds it. Remotes (ReplicatedStorage.Tycoon.Remotes):
-- Buy (RemoteFunction: id -> ok, message), Job (RemoteFunction: post, crew key -> ok, message), Beat (RemoteEvent to
-- clients: something to show). Every wish is checked in TycoonService.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- the copy that shows the compound in Edit
local preview = workspace:FindFirstChild("TycoonEditPreview")
if preview then
	preview:Destroy()
end

local TycoonService = require(script.Parent.TycoonService)
local Remotes = ReplicatedStorage.Tycoon.Remotes

-- one wish at a time from each player, a tenth of a second apart
local last: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local function early(player: Player): boolean
	local now = os.clock()
	if now - (last[player] or 0) < 0.1 then
		return true
	end
	last[player] = now
	return false
end

Remotes.Buy.OnServerInvoke = function(player: Player, id: unknown)
	if early(player) then
		return false, ""
	end
	return TycoonService.buy(player, id)
end

Remotes.Job.OnServerInvoke = function(player: Player, post: unknown, key: unknown)
	if early(player) then
		return false, ""
	end
	return TycoonService.assign(player, post, key)
end

for _, name in { "ScrapService", "HaulService", "OpeningService", "GoodsService" } do
	local module = script.Parent:FindFirstChild(name)
	if module and module:IsA("ModuleScript") then
		(require(module) :: any).start()
	end
end
TycoonService.start()

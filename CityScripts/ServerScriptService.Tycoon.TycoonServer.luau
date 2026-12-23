--!strict
-- Starts the tycoon (2026-12-23): the service that owns it all, then what feeds it. Remotes (ReplicatedStorage.Tycoon.Remotes):
-- Buy (RemoteFunction: id -> ok, message), Job (RemoteFunction: post, crew key or "with" -> ok, message), Beat (RemoteEvent to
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
	if key == "with" then
		return TycoonService.bring(player, post)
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

-- Three regulars for every bar: civilians' looks, drawn by each client (TycoonWorkers)
task.spawn(function()
	local Civilians = require(game:GetService("ServerScriptService").Civilians.CivilianService) :: any
	local guests = Instance.new("Folder")
	guests.Name = "TycoonGuests"
	guests.Parent = ReplicatedStorage
	local looks = {} -- (three different people, unless the town has fewer looks: ten tries)
	for try = 1, 60 do
		if #guests:GetChildren() >= 3 then
			break
		end
		task.wait(4)
		local ok, model = pcall(Civilians.driverModel)
		local look = ok and model and model:GetAttribute("Look")
		if ok and model and (try > 10 or not looks[look]) then
			looks[look or 0] = true
			for _, d in model:GetDescendants() do
				if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("Sound") then
					d:Destroy()
				end
			end
			model.Name = "Guest" .. (#guests:GetChildren() + 1)
			model.Parent = guests
		end
	end
end)

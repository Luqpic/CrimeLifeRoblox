--!strict
-- The player's own tycoon as their screen sees it (2026-12-23), for the ghosts (TycoonClient) and the menus (TycoonMenus):
-- the plot, what is owned, who works where, and the one way to ask for a buy. The server decides (Tycoon.TycoonService).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Sounds"))
local Notifications = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController")) :: any
local Remotes = script.Parent:WaitForChild("Remotes")

local player = Players.LocalPlayer
local Shop = {}

function Shop.cash(): number
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Cash")
	return if value and value:IsA("ValueBase") then (value :: any).Value else 0
end

function Shop.run(): number
	return tonumber(player:GetAttribute("TycoonRun")) or 0
end

function Shop.plot(): Model?
	local name, tycoons = player:GetAttribute("Plot"), workspace:FindFirstChild("Tycoons")
	local plot = typeof(name) == "string" and tycoons and tycoons:FindFirstChild(name)
	return if plot and plot:IsA("Model") and plot:GetAttribute("Owner") == player.UserId then plot else nil
end

function Shop.owned(plot: Model?): { [string]: boolean }
	local set = {}
	for _, id in string.split(tostring(plot and plot:GetAttribute("Owned") or ""), ",") do
		if id ~= "" then
			set[id] = true
		end
	end
	return set
end

-- A JSON attribute of a plot (Jobs, Goods) as a table, to look at only: the same text gives the same table (decoding it
-- on every look was a fifth of all client script time, measured 2026-12-23).
local read: { [string]: { [string]: any } } = {}
local kept = 0
function Shop.read(plot: Instance?, name: string): { [string]: any }
	local text = tostring(plot and plot:GetAttribute(name) or "{}")
	if not read[text] then
		if kept >= 64 then
			table.clear(read)
			kept = 0
		end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, text)
		read[text] = table.freeze(if ok and type(data) == "table" then data else {})
		kept += 1
	end
	return read[text]
end

local buying = false
-- Asks the server for offer `id`; true when it is bought. What went wrong is said here.
function Shop.buy(id: string, price: number): boolean
	if buying then
		return false
	end
	if Shop.cash() < price then
		Sounds.denied():Play()
		Notifications.notEnoughCash(price - Shop.cash())
		return false
	end
	buying = true
	local ok, done, why = pcall(function()
		return Remotes.Buy:InvokeServer(id)
	end)
	buying = false
	if ok and done then
		Sounds.play("Buy")
		return true
	elseif ok and why ~= "" then
		Sounds.denied():Play()
		Notifications.error(tostring(why))
	end
	return false
end

return Shop

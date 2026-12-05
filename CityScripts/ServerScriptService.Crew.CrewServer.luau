-- Starts the crew (Crew.CrewService, 2026-12-06) and wires the recruit crate (B3) to ReplicatedStorage.Crew.Remotes:
-- Roll (RemoteFunction) returns { ok, results | message }; BuySlot (RemoteFunction) { ok, message }; BuyKeys
-- (RemoteEvent) prompts a recruit key product (granted in MonetizationService's ProcessReceipt).
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Crew.Config)
local RosterService = require(script.Parent.RosterService)
local safePlayerAdded = require(ReplicatedStorage.Utility.safePlayerAdded)

local remotes = ReplicatedStorage.Crew.Remotes

remotes.Roll.OnServerInvoke = function(player: Player, count: unknown, crate: unknown)
	local ok, result = RosterService.roll(player, count, crate)
	if ok then
		return { ok = true, results = result }
	end
	return { ok = false, message = result }
end

remotes.BuySlot.OnServerInvoke = function(player: Player, slot: unknown)
	local ok, message = RosterService.buySlot(player, slot)
	return { ok = ok, message = message }
end

remotes.BuyKeys.OnServerEvent:Connect(function(player: Player, key: unknown)
	local product = typeof(key) == "string" and Config.keyProductByKey(key)
	-- no Robux keys for a player who may not buy random items (they open free rolls only)
	if product and product.productId ~= 0 and player:GetAttribute("GachaAllowed") == true then
		MarketplaceService:PromptProductPurchase(player, product.productId)
	end
end)

safePlayerAdded(RosterService.ensure)

require(script.Parent.CrewService).start() -- (loops: last)

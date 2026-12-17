-- Starts the crew (Crew.CrewService, 2026-12-06) and wires the recruit crate (B3) to ReplicatedStorage.Crew.Remotes:
-- Roll (RemoteFunction) returns { ok, results | message }; BuySlot (RemoteFunction) { ok, message }; BuyKeys
-- (RemoteEvent) prompts a recruit key product (granted in MonetizationService's ProcessReceipt); Manage
-- (RemoteFunction, B4) runs the crew menu's actions.
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Crew.Config)
local ChallengeService = require(script.Parent.ChallengeService)
local ProfileGateway = require(game:GetService("ServerScriptService").Persistence.Scripts.ProfileGateway) :: any
local RosterService = require(script.Parent.RosterService)
local TurfService = require(script.Parent.TurfService)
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

-- The crew menu (B4): one RemoteFunction for its actions (RosterService.manage validates each), { ok, message }.
remotes.Manage.OnServerInvoke = function(player: Player, action: unknown, a: unknown, b: unknown)
	local ok, message = RosterService.manage(player, action, a, b)
	return { ok = ok, message = message }
end

remotes.BuyKeys.OnServerEvent:Connect(function(player: Player, key: unknown)
	local product = typeof(key) == "string" and Config.keyProductByKey(key)
	-- no Robux keys for a player who may not buy random items (they open free rolls only)
	if product and product.productId ~= 0 and player:GetAttribute("GachaAllowed") == true then
		MarketplaceService:PromptProductPurchase(player, product.productId)
	end
end)

-- Crew challenges (B7): ("send", userId) and ("answer", userId, accept); ChallengeService validates each.
remotes.Challenge.OnServerInvoke = function(player: Player, action: unknown, a: unknown, b: unknown)
	local ok, message
	if action == "send" then
		ok, message = ChallengeService.send(player, a)
	elseif action == "answer" then
		ok, message = ChallengeService.answer(player, a, b)
	else
		ok, message = false, "Bad request."
	end
	return { ok = ok, message = message }
end

-- The one-time how-to-play card (2026-12-07, the quests gone): shown while the profile's hintSeen is false (player
-- attribute ShowHint); its OK sends HintSeen.
ProfileGateway.registerHydrator(function(player: Player, profile)
	player:SetAttribute("ShowHint", if profile.Data.hintSeen == true then nil else true)
end)
remotes.HintSeen.OnServerEvent:Connect(function(player: Player)
	player:SetAttribute("ShowHint", nil)
	ProfileGateway.mirror(player, function(profile)
		profile.Data.hintSeen = true
	end)
end)

safePlayerAdded(RosterService.ensure)
RosterService.start() -- (B5: the training timer, crew XP from kills and banked robberies)

TurfService.start() -- (B7: the turfs' loop and payouts)
ChallengeService.start()
require(script.Parent.FeudService).start() -- (2026-12-17 night: feuds between two players' sides)
require(script.Parent.CrewService).start() -- (loops: last)

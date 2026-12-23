--!strict
-- Loot out of a robbery (2026-12-23, vault Tycoon Plan "Full pay at home, half pay for a quick stash"): clear of the place
-- the robber gets half at once; the other half, topped up to two minutes of their income, waits at their press
-- (Tycoon.HaulService, from the same HeistEvents). Somebody without a plot gets all of it here.
local Economy = require(game:GetService("ReplicatedStorage").Tycoon.Economy)

local Stash = {}

-- Pays through `currency` and returns the line for the toast.
function Stash.pay(currency: any, player: any, amount: number): string?
	local home = typeof(player) == "Instance" and player:GetAttribute("Plot") ~= nil
	local now = if home then Economy.stash(amount) else amount
	currency:Add(player.UserId, now)
	return if home then `{Economy.short(now)} cash now. Bring it home for the rest!` else nil
end

return Stash

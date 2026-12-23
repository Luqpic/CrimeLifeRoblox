-- Test bench for the tycoon in Play (Studio only, never in the place): install from a Server execute_luau with
--   local s = Instance.new("Script") s.Name = "TycoonBench" s.Source = <this file over http> s.Parent = game.ServerScriptService
-- then workspace:SetAttribute("Cmd", "buyall:5"), wait, read workspace:GetAttribute("Out"). A real Script, because a
-- require from execute_luau gets its own copy of every module (vault 40 Tools/Studio MCP Gotchas).
local C = require(game.ServerScriptService.PlayerData.CurrencyService)
local T = require(game.ServerScriptService.Tycoon.TycoonService)
local PB = require(game.ServerScriptService.Tycoon.PlotBuild)
local R = require(game.ServerScriptService.Crew.RosterService)
local HE = require(game.ServerScriptService.Heist.Services.HeistEvents)
local E = require(game.ReplicatedStorage.Tycoon.Economy)
local Catalog = require(game.ReplicatedStorage.Tycoon.Catalog)
local cmds
cmds = {
	earn = function(p, n) C:Earn(p.UserId, tonumber(n)) return "ok" end,
	broke = function(p) C:Spend(p.UserId, C:Get(p.UserId)) return "ok" end,
	buyall = function(p, n)
		for _ = 1, 40 do
			local st = T.state(p)
			if T.count(st.owned) >= tonumber(n) then break end
			local id = E.offers(st.owned, st.run)[1]
			local _, price = E.offer(id, st.owned, st.run)
			C:Earn(p.UserId, price)
			local ok, why = T.buy(p, id)
			if not ok then return id .. " " .. tostring(why) end
			task.wait(0.15)
		end
		return "count " .. T.count(T.state(p).owned)
	end,
	mark = function(p, n) T.mark(p, n) return "ok" end,
	heat = function(p) T.addHeat(p) return "ok" end,
	bank = function(p, n) HE.fire("banked", "SlowFoods", p, tonumber(n)) return "ok" end,
	loot = function(p, n) -- a robbery got away with: half now, the rest at home
		local line = require(game.ServerScriptService.Heist.Services.Stash).pay(C, p, tonumber(n))
		HE.fire("banked", "SlowFoods", p, tonumber(n))
		return line
	end,
	rob = function(p) HE.fire("started", "SlowFoods", p) return "ok" end,
	give = function(p, key) R.adminGive(p, key) return "ok" end,
	big = function(p) C:Earn(p.UserId, 400000) return tostring(T.goBigger(p)) end,
	reset = function(p) T.reset(p) return "ok" end,
	plot = function(p, name) -- a second full plot, to look at
		local plot = PB.build(name, p)
		for _, buy in Catalog.BUYS do PB.add(plot, buy.id) end
		return "built " .. name
	end,
}
workspace:GetAttributeChangedSignal("Cmd"):Connect(function()
	local cmd = workspace:GetAttribute("Cmd")
	if not cmd then return end
	local name, arg = string.match(cmd, "^(%a+):?(.*)$")
	local ok, res = pcall(cmds[name], game.Players:GetPlayers()[1], arg)
	workspace:SetAttribute("Out", tostring(ok) .. " " .. tostring(res))
	workspace:SetAttribute("Cmd", nil)
end)

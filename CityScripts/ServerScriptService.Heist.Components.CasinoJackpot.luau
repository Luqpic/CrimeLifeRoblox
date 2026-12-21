--!strict
-- CasinoJackpot (2026-11-28, developer picker "Both kinds": the golden machines are "Rig Jackpot", a reel-stop
-- minigame). Three reels spin through REEL_SYMBOLS; the player stops them one at a time and must stop each on the 7.
-- Server-authoritative: the server picks each reel's phase and the start time, sends them so the client can draw the
-- same spin, and judges every stop against its OWN clock (the client's stop sends no time, only "stop"); up to
-- config.JackpotLatencyAllowance seconds of the player's ping are forgiven. Three 7s put config.JackpotAmount in the
-- bag (one jackpot per machine a robbery). A miss ends the attempt, sounds the machine's alarm (onMiss: heat) and
-- locks the machine for config.JackpotLockSeconds.
--
-- deps = {bank, config, remotes = {Open, Stop, Result, Exit}, now?, ping?(player)->number,
--   measure?(player)->number?, isBlocked?(player)->boolean, onRefused?(player, reason), onMiss?(player, machine),
--   onWin?(player, machine), playSound?(part)}
local Players = game:GetService("Players")

local CasinoJackpot = {}
CasinoJackpot.__index = CasinoJackpot

CasinoJackpot.REEL_SYMBOLS = { "7", "BAR", "CHERRY", "BELL", "LEMON", "STAR", "GRAPE", "DIAMOND" }
local REACH = 10
local STOP_DEBOUNCE = 0.2

-- Pure: where reel `phase` is at time t, as a fraction of a turn in [0, 1). The 7 is centred on 0.
function CasinoJackpot.positionAt(t0: number, period: number, phase: number, t: number): number
	local p = ((t - t0) / period + phase) % 1
	return p
end

-- Pure: seconds between the reel's position at t and the 7's centre (the nearer way round).
function CasinoJackpot.offsetFromSeven(t0: number, period: number, phase: number, t: number): number
	local p = CasinoJackpot.positionAt(t0, period, phase, t)
	return math.min(p, 1 - p) * period
end

-- Pure: does a stop received at server time t land on the 7? latency (>= 0) is how far back the press may have been.
function CasinoJackpot.hitAt(t0: number, period: number, phase: number, window: number, t: number, latency: number): boolean
	if CasinoJackpot.offsetFromSeven(t0, period, phase, t) <= window then return true end
	if latency <= 0 then return false end
	-- the press happened somewhere in [t - latency, t]: a 7 centre inside that span, or within window of it, counts
	local steps = math.max(1, math.ceil(latency / (window * 0.5)))
	for i = 1, steps do
		local probe = t - latency * i / steps
		if CasinoJackpot.offsetFromSeven(t0, period, phase, probe) <= window then return true end
	end
	return false
end

local function findAttachPart(model: Model): BasePart
	local pivotPos = model:GetPivot().Position
	local best, bestDist = nil, math.huge
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local dist = (d.Position - pivotPos).Magnitude
			if dist < bestDist then best, bestDist = d, dist end
		end
	end
	assert(best, "CasinoJackpot requires a BasePart")
	return best
end

function CasinoJackpot.new(model: Model, deps)
	assert(model and model:IsA("Model"), "CasinoJackpot requires a Model")
	assert(deps and deps.bank and deps.config and deps.remotes, "CasinoJackpot requires bank, config and remotes")
	local part = findAttachPart(model)
	local highlight = model:FindFirstChildOfClass("Highlight")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RigJackpotPrompt"
	prompt.ActionText = "Rig Jackpot"
	prompt.ObjectText = "Golden Slot"
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Enabled = false
	prompt.Parent = part
	local self = setmetatable({
		model = model,
		part = part,
		prompt = prompt,
		highlight = highlight,
		bank = deps.bank,
		config = deps.config,
		remotes = deps.remotes,
		now = deps.now or function() return workspace:GetServerTimeNow() end,
		ping = deps.ping or function(player) return player:GetNetworkPing() end,
		measure = deps.measure or function(player)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			return root and (root.Position - part.Position).Magnitude or nil
		end,
		isBlocked = deps.isBlocked or function() return false end,
		onRefused = deps.onRefused or function() end,
		onMiss = deps.onMiss or function() end,
		onWin = deps.onWin or function() end,
		robbed = false,
		lockedUntil = 0,
		_attempt = nil :: any,
		_lastStop = {},
		_conns = {},
	}, CasinoJackpot)
	if highlight then highlight.Enabled = false end
	table.insert(self._conns, prompt.Triggered:Connect(function(player) self:TryStart(player) end))
	return self
end

function CasinoJackpot:_open(open: boolean)
	self.prompt.Enabled = open
	if self.highlight then self.highlight.Enabled = open end
end

function CasinoJackpot:IsBusyWith(player): boolean
	return self._attempt ~= nil and self._attempt.player == player
end

function CasinoJackpot:TryStart(player): (boolean, string?)
	if self.bank:GetState() ~= "Active" then return false, "inactive" end
	if self.robbed then return false, "robbed" end
	if self.now() < self.lockedUntil then return false, "locked" end
	if self._attempt then return false, "busy" end
	if not self.bank:IsParticipant(player) then self.onRefused(player, "not_participant") return false, "not_participant" end
	if self.isBlocked(player) then self.onRefused(player, "carrying_supplies") return false, "carrying_supplies" end
	local d = self.measure(player)
	if not d or d > REACH then return false, "too_far" end
	local rng = Random.new()
	local attempt = {
		player = player,
		t0 = self.now() + 0.6, -- a short beat before the reels start
		phases = { rng:NextNumber(), rng:NextNumber(), rng:NextNumber() },
		reel = 1,
	}
	self._attempt = attempt
	-- A death ends the attempt (2026-12-02, developer: "When you die with teh puzzle frames, they are still attached
	-- even after dyring"): the client closes its reels on "dead" and the machine opens again.
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Once(function()
			if self._attempt == attempt then
				self:_end("dead")
			end
		end)
	end
	self.prompt.Enabled = false
	self.remotes.Open:FireClient(player, {
		machine = self.model,
		t0 = attempt.t0,
		period = self.config.JackpotReelPeriod,
		phases = attempt.phases,
		window = self.config.JackpotWindow,
		symbols = CasinoJackpot.REEL_SYMBOLS,
	})
	return true
end

-- A stop request from the attempt's player (no payload: the server's clock judges it).
function CasinoJackpot:Stop(player): string?
	local a = self._attempt
	if not a or a.player ~= player then return nil end
	local t = self.now()
	local last = self._lastStop[player]
	if last and t - last < STOP_DEBOUNCE then return nil end
	self._lastStop[player] = t
	if self.bank:GetState() ~= "Active" then self:_end("closed") return "closed" end
	local d = self.measure(player)
	if not d or d > REACH then self:_end("walked_away") return "walked_away" end
	local latency = math.clamp(self.ping(player) or 0, 0, self.config.JackpotLatencyAllowance)
	local hit = CasinoJackpot.hitAt(a.t0, self.config.JackpotReelPeriod, a.phases[a.reel], self.config.JackpotWindow, t, latency)
	if not hit then
		self.lockedUntil = t + self.config.JackpotLockSeconds
		self.remotes.Result:FireClient(player, { reel = a.reel, outcome = "miss" })
		self._attempt = nil
		local ok, err = pcall(self.onMiss, player, self)
		if not ok then warn("[CasinoJackpot] onMiss failed: " .. tostring(err)) end
		task.delay(self.config.JackpotLockSeconds, function()
			if self.bank:GetState() == "Active" and not self.robbed and not self._attempt then self:_open(true) end
		end)
		self:_open(false)
		return "miss"
	end
	if a.reel < 3 then
		self.remotes.Result:FireClient(player, { reel = a.reel, outcome = "hit" })
		a.reel += 1
		return "hit"
	end
	-- three 7s
	self._attempt = nil
	local ok, reason = self.bank:TryAddDuffel(player, self.config.JackpotAmount)
	if not ok then
		self.remotes.Result:FireClient(player, { reel = 3, outcome = "full" })
		self.onRefused(player, reason)
		self:_open(true)
		return "full"
	end
	self.robbed = true
	self:_open(false)
	self.remotes.Result:FireClient(player, { reel = 3, outcome = "win", amount = self.config.JackpotAmount })
	pcall(function() -- (2026-12-21 later) the jackpot: a gold column, a coin fountain
		require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).at(self.part.Position + Vector3.new(0, 2, 0), "Jackpot", nil, 6)
	end)
	local wok, werr = pcall(self.onWin, player, self)
	if not wok then warn("[CasinoJackpot] onWin failed: " .. tostring(werr)) end
	return "win"
end

function CasinoJackpot:Exit(player)
	if self._attempt and self._attempt.player == player then self:_end("exit") end
end

function CasinoJackpot:_end(outcome: string)
	local a = self._attempt
	self._attempt = nil
	if a then self.remotes.Result:FireClient(a.player, { reel = a.reel, outcome = outcome }) end
	if self.bank:GetState() == "Active" and not self.robbed and self.now() >= self.lockedUntil then self:_open(true) end
end

function CasinoJackpot:OnSessionStart()
	self.robbed = false
	self.lockedUntil = 0
	self._attempt = nil
	table.clear(self._lastStop)
	self:_open(true)
end

function CasinoJackpot:Seal()
	if self._attempt then self:_end("closed") end
	self:_open(false)
end

function CasinoJackpot:Forget(player)
	self._lastStop[player] = nil
	if self._attempt and self._attempt.player == player then self._attempt = nil end
end

function CasinoJackpot:Destroy()
	for _, c in self._conns do c:Disconnect() end
	table.clear(self._conns)
	self.prompt:Destroy()
end

return CasinoJackpot

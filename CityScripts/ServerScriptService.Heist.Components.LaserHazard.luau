--!strict
local Players = game:GetService("Players")

local LaserHazard = {}
LaserHazard.__index = LaserHazard

-- Pure and time-derived. The pattern reads as random and uncorrelated between
-- lasers, but server and every client compute identical state from the same
-- clock — so there is nothing to replicate and nothing to drift.
function LaserHazard.isArmedAt(serverTime: number, cycleTime: number, dutyCycle: number, phaseSeed: number): boolean
	if cycleTime <= 0 then return true end
	local offset = (phaseSeed % 1) * cycleTime
	local phase = (serverTime + offset) % cycleTime
	return phase < (cycleTime * dutyCycle)
end

-- Telegraphed fade: 1 (dark) -> fades to 0 (solid) -> holds at 0 -> fades
-- back to 1, all within the on-window isArmedAt() above describes. Pure and
-- static for the same reason isArmedAt is: server and every client compute
-- the identical curve from the same clock, so nothing replicates and
-- nothing drifts. fadeTime is clamped to at most half the on-window so a
-- misconfigured long fade can never make the laser permanently dark.
function LaserHazard.transparencyAt(serverTime: number, cycleTime: number, dutyCycle: number, phaseSeed: number, fadeTime: number): number
	if cycleTime <= 0 then return 0 end
	local onWindow = cycleTime * dutyCycle
	local fade = math.max(0, math.min(fadeTime or 0, onWindow / 2))
	local offset = (phaseSeed % 1) * cycleTime
	local phase = (serverTime + offset) % cycleTime

	if phase >= onWindow then
		return 1 -- dark
	end
	if fade <= 0 then
		return 0 -- instant on/off, matches the old hard-toggle behaviour
	end
	if phase < fade then
		return 1 - (phase / fade) -- fading in: 1 -> 0
	end
	if phase < onWindow - fade then
		return 0 -- solid
	end
	return (phase - (onWindow - fade)) / fade -- fading out: 0 -> 1
end

-- Overlap query rather than .Touched: Touched drops contacts on fast-moving
-- characters, and a missed hit means walking through a live laser untouched.
-- Exposed as a public static (not local) so Gate's optional hazard
-- capability (spec addendum, 2026-08-30) can reuse the exact same
-- touch-detection code instead of duplicating it.
function LaserHazard.defaultQuery(part: BasePart)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { part }
	local found, seen = {}, {}
	for _, hit in ipairs(workspace:GetPartsInPart(part, params)) do
		local model = hit:FindFirstAncestorOfClass("Model")
		if model then
			local player = Players:GetPlayerFromCharacter(model)
			if player and not seen[player] then
				seen[player] = true
				table.insert(found, player)
			end
		end
	end
	return found
end

function LaserHazard.new(part: BasePart, deps)
	assert(part and part:IsA("BasePart"), "LaserHazard requires a BasePart")
	local config = deps.config
	local cycleTime = part:GetAttribute("CycleTime")
	local dutyCycle = part:GetAttribute("DutyCycle")
	local phaseSeed = part:GetAttribute("PhaseSeed")

	local self = setmetatable({
		part = part,
		config = config,
		bank = deps.bank,
		now = deps.now or function() return workspace:GetServerTimeNow() end,
		onContact = deps.onContact or function() end,
		queryTouching = deps.queryTouching or LaserHazard.defaultQuery,
		cycleTime = type(cycleTime) == "number" and cycleTime or config.LaserCycleTime,
		-- DutyCycle is a fraction of the cycle and only means something in
		-- [0,1]; Config has now drifted to an out-of-range value here twice.
		-- Clamp so a bad value degrades the on-window rather than breaking the
		-- armed/dark split entirely (>1 = never dark; <0 = never armed).
		dutyCycle = math.clamp(type(dutyCycle) == "number" and dutyCycle or config.LaserDutyCycle, 0, 1),
		phaseSeed = type(phaseSeed) == "number" and phaseSeed or 0,
		fadeTime = type(part:GetAttribute("FadeTime")) == "number" and part:GetAttribute("FadeTime") or config.LaserFadeTime,
		-- Transparency only ever ranges [0,1]. A misconfigured threshold at or
		-- above 1 would make `transparency <= threshold` true UNCONDITIONALLY —
		-- including the fully-dark (1.0) state used outside Active/while sealed —
		-- which defeats "inert outside a session" entirely: invisible lasers that
		-- still forfeit players during Idle or Cooldown. Clamp defensively so a
		-- bad Config value can never reach that state.
		hazardThreshold = math.clamp(config.LaserHazardThreshold or 0.2, 0, 0.9),
		_sealed = false,
		_light = part:FindFirstChildOfClass("PointLight"),
		_warned = false,
	}, LaserHazard)

	self.originalTransparency = part.Transparency
	return self
end

function LaserHazard:IsArmed(): boolean
	if self._sealed then return false end
	if self.bank:GetState() ~= "Active" then return false end
	return LaserHazard.isArmedAt(self.now(), self.cycleTime, self.dutyCycle, self.phaseSeed)
end

-- Hazardous only once the beam has faded in past the threshold, not during
-- the warning fade — visual and hazard state stay tightly coupled by both
-- reading the same transparency curve. Distinct from IsArmed(), which is
-- "within the on-window" regardless of fade progress.
function LaserHazard:IsLive(): boolean
	return self:_currentTransparency() <= self.hazardThreshold
end

function LaserHazard:_currentTransparency(): number
	if self._sealed then return 1 end
	if self.bank:GetState() ~= "Active" then return 1 end
	return LaserHazard.transparencyAt(self.now(), self.cycleTime, self.dutyCycle, self.phaseSeed, self.fadeTime)
end

function LaserHazard:_render(transparency: number)
	-- Server-owned visuals: continuous, driven by the same 20 Hz hazard sweep
	-- that already runs per laser — no client-side renderer, no RemoteEvent.
	self.part.Transparency = transparency
	if self._light then self._light.Enabled = transparency <= self.hazardThreshold end
end

function LaserHazard:Update()
	local transparency = self:_currentTransparency()
	self:_render(transparency)
	if transparency > self.hazardThreshold then return end

	local ok, occupants = pcall(self.queryTouching, self.part)
	if not ok then
		if not self._warned then
			self._warned = true
			warn(string.format("[LaserHazard] overlap query failed on %s: %s",
				self.part:GetFullName(), tostring(occupants)))
		end
		return
	end

	-- self passed as a second arg (spec addendum, 2026-09-17; regression
	-- found via user report): lets a shared onContact hook (e.g. HeistServer's
	-- applyLaserDamage) key its own post-hit cooldown per SOURCE, not just
	-- per player -- confirmed live that a single global per-player cooldown
	-- let a player walk untouched through a second, unrelated, clearly-live
	-- laser within the cooldown window of a first, different one. Existing
	-- callers that only declare onContact = function(player) ... end are
	-- unaffected -- Luau silently discards an extra argument a function
	-- doesn't declare.
	for _, player in ipairs(occupants) do
		local okContact, err = pcall(self.onContact, player, self)
		if not okContact then warn("[LaserHazard] onContact failed: " .. tostring(err)) end
	end
end

function LaserHazard:Seal()
	self._sealed = true
	self:_render(1)
end

function LaserHazard:Rearm()
	self._sealed = false
	self._warned = false
end

function LaserHazard:Destroy()
	self.part.Transparency = self.originalTransparency
end

return LaserHazard

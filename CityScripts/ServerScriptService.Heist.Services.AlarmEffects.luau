--!strict
local TweenService = game:GetService("TweenService")

local AlarmEffects = {}
AlarmEffects.__index = AlarmEffects

local DEFAULT_PERIOD = 0.4
local DEFAULT_TEMPLIGHT_TWEEN_DURATION = 0.75
local TEMPLIGHT_ALARM_COLOR = Color3.new(1, 0, 0)

-- Gas2Go's RobberyAlarmLights (spec addendum, 2026-09-14): a third light
-- style, distinct from both `lights` (instant Enabled/Material toggle) and
-- `templights` (one-shot fade to red on Start, back to cached default on
-- Stop). This one pulses continuously for the WHOLE active duration -- a
-- single repeating/reversing TweenService tween per light, all started in
-- the same synchronous loop so they stay phase-aligned for the entire
-- session, unlike the old per-fixture Flash.Script loops this replaces
-- (see the phaseAt comment above -- same desync problem, same fix).
local DEFAULT_PULSE_PHASE_DURATION = 0.2
local PULSE_ALARM_COLOR = Color3.new(1, 0, 0)

-- The deleted Flash.Script instances each ran their own loop, so the building
-- flickered out of step. Driving every light from one server-time phase keeps
-- them synchronised.
function AlarmEffects.phaseAt(serverTime: number, period: number): boolean
	if period <= 0 then return true end
	return (serverTime % period) < (period / 2)
end

-- The alarm SOUND (unlike every other pre-placed sound in this system) has
-- to be audible from two different, simultaneously-occupied locations (the
-- lobby and the vault) and has to fully disappear -- not just fall silent --
-- the instant the session ends. A single static instance can't do that, so
-- this is a deliberate, narrow exception to "never construct a Sound": the
-- template itself is still pre-placed and pre-configured in Studio, never
-- built with Instance.new -- only CLONED, once per host, per session (spec
-- addendum, 2026-08-28).
function AlarmEffects.new(deps)
	local self = setmetatable({
		config = deps.config,
		now = deps.now or function() return workspace:GetServerTimeNow() end,
		lights = deps.lights or {},
		soundTemplate = deps.soundTemplate,
		soundHosts = deps.soundHosts or {},
		period = deps.period or DEFAULT_PERIOD,
		-- Templight-style PointLights that fade to red on Start and fade back to
		-- their OWN cached original color on Stop (spec addendum, 2026-09-04) --
		-- distinct from `lights` above, which just flash Enabled/Material with
		-- no color change and no tween.
		templights = deps.templights or {},
		templightTweenInfo = deps.templightTweenInfo
			or TweenInfo.new(deps.templightTweenDuration or DEFAULT_TEMPLIGHT_TWEEN_DURATION,
				Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		-- Pulsing PointLights/SpotLights (Gas2Go's RobberyAlarmLights) -- smooth
		-- fade 0 -> peak -> 0, repeating, red, for the whole active duration.
		pulseLights = deps.pulseLights or {},
		pulsePhaseDuration = deps.pulsePhaseDuration or DEFAULT_PULSE_PHASE_DURATION,
		_running = false,
		_soundClones = {},
		_templightTweens = {},
		_pulseTweens = {},
	}, AlarmEffects)

	-- Cached ONCE per light, not assumed: if a DefaultColor attribute already
	-- exists (e.g. AlarmEffects rebuilt against the same live lights within one
	-- Studio session), it is trusted over the light's CURRENT color, which
	-- could by then already be mid-alarm red -- caching it again here would
	-- silently turn "red" into the new "default".
	for _, light in ipairs(self.templights) do
		if light:GetAttribute("DefaultColor") == nil then
			light:SetAttribute("DefaultColor", light.Color)
		end
	end

	-- Same caching reasoning as templights above, extended to Brightness too
	-- (pulseLights fade Brightness, not Color, while active) -- each light
	-- pulses up to its OWN authored peak brightness, never a single value
	-- hardcoded across every fixture.
	for _, light in ipairs(self.pulseLights) do
		if light:GetAttribute("DefaultColor") == nil then
			light:SetAttribute("DefaultColor", light.Color)
		end
		if light:GetAttribute("DefaultBrightness") == nil then
			light:SetAttribute("DefaultBrightness", light.Brightness)
		end
	end

	return self
end

function AlarmEffects:IsRunning(): boolean
	return self._running
end

function AlarmEffects:_tweenTemplights(target: Color3?)
	for _, light in ipairs(self.templights) do
		local existing = self._templightTweens[light]
		if existing then
			pcall(function() existing:Cancel() end)
			self._templightTweens[light] = nil
		end

		-- nil target means "revert" -- go back to THIS light's own cached
		-- color, never a single hardcoded "normal" value shared across all of
		-- them.
		local goal = target
		if goal == nil then
			local cached = light:GetAttribute("DefaultColor")
			goal = (typeof(cached) == "Color3") and cached or light.Color
		end

		local ok, tweenOrErr = pcall(function()
			local tween = TweenService:Create(light, self.templightTweenInfo, { Color = goal })
			tween:Play()
			return tween
		end)
		if ok then
			self._templightTweens[light] = tweenOrErr
		else
			warn("[AlarmEffects] failed to tween templight " .. light:GetFullName() .. ": " .. tostring(tweenOrErr))
		end
	end
end

-- Peak brightness is each light's OWN cached DefaultBrightness (never a
-- single hardcoded value across every fixture, same principle as
-- _tweenTemplights' color goal) -- Color snaps to red immediately (not
-- tweened -- only Brightness pulses) since red is the fixed peak color for
-- the entire active duration, not something that itself fades in/out.
function AlarmEffects:_startPulseLights()
	for _, light in ipairs(self.pulseLights) do
		local existing = self._pulseTweens[light]
		if existing then
			pcall(function() existing:Cancel() end)
			self._pulseTweens[light] = nil
		end

		local cachedPeak = light:GetAttribute("DefaultBrightness")
		local peak = (type(cachedPeak) == "number") and cachedPeak or light.Brightness

		local ok, tweenOrErr = pcall(function()
			light.Color = PULSE_ALARM_COLOR
			light.Brightness = 0
			local info = TweenInfo.new(self.pulsePhaseDuration, Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut, -1, true)
			local tween = TweenService:Create(light, info, { Brightness = peak })
			tween:Play()
			return tween
		end)
		if ok then
			self._pulseTweens[light] = tweenOrErr
		else
			warn("[AlarmEffects] failed to start pulse light " .. light:GetFullName() .. ": " .. tostring(tweenOrErr))
		end
	end
end

function AlarmEffects:_stopPulseLights()
	for _, light in ipairs(self.pulseLights) do
		local tween = self._pulseTweens[light]
		if tween then
			pcall(function() tween:Cancel() end)
			self._pulseTweens[light] = nil
		end
		local cachedColor = light:GetAttribute("DefaultColor")
		local cachedBrightness = light:GetAttribute("DefaultBrightness")
		local ok, err = pcall(function()
			if typeof(cachedColor) == "Color3" then light.Color = cachedColor end
			if type(cachedBrightness) == "number" then light.Brightness = cachedBrightness end
		end)
		if not ok then warn("[AlarmEffects] failed to restore pulse light " .. light:GetFullName() .. ": " .. tostring(err)) end
	end
end

function AlarmEffects:Start()
	if self._running then return end
	self._running = true
	self:_tweenTemplights(TEMPLIGHT_ALARM_COLOR)
	self:_startPulseLights()
	if not self.soundTemplate then return end
	for _, host in ipairs(self.soundHosts) do
		local ok, cloneOrErr = pcall(function()
			local clone = self.soundTemplate:Clone()
			clone.Parent = host
			clone:Play()
			return clone
		end)
		if ok then
			table.insert(self._soundClones, cloneOrErr)
		else
			warn("[AlarmEffects] failed to start alarm sound on " .. host:GetFullName() .. ": " .. tostring(cloneOrErr))
		end
	end
end

function AlarmEffects:Stop()
	if not self._running then return end
	self._running = false
	self:_tweenTemplights(nil)
	self:_stopPulseLights()
	for _, clone in ipairs(self._soundClones) do
		local ok, err = pcall(function()
			clone:Stop()
			clone:Destroy()
		end)
		if not ok then warn("[AlarmEffects] failed to tear down an alarm sound clone: " .. tostring(err)) end
	end
	self._soundClones = {}
	self:_apply(false)
end

function AlarmEffects:_apply(on: boolean)
	for _, light in ipairs(self.lights) do
		if light:IsA("Light") then
			light.Enabled = on
		elseif light:IsA("BasePart") then
			light.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
	end
end

function AlarmEffects:Update()
	if not self._running then
		self:_apply(false)
		return
	end
	self:_apply(AlarmEffects.phaseAt(self.now(), self.period))
end

function AlarmEffects:Destroy()
	self:Stop()
end

return AlarmEffects

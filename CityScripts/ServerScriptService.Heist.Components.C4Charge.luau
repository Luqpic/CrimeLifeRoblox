--!strict
local C4Charge = {}
C4Charge.__index = C4Charge

-- Pure so the security rules are unit-testable. Every condition is
-- re-checked here, server-side, on every trigger.
function C4Charge.validate(bank, distance: number, maxDistance: number, terminalsComplete: boolean, alreadyBreached: boolean, sequenceActive: boolean): (boolean, string?)
	if bank:GetState() ~= "Active" then return false, "inactive" end
	if alreadyBreached then return false, "already_breached" end
	if sequenceActive then return false, "countdown_active" end
	if not terminalsComplete then return false, "terminals_incomplete" end
	if type(distance) ~= "number" or distance > maxDistance then return false, "too_far" end
	return true
end

local function defaultMeasure(part: BasePart, player): number
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return math.huge end
	return (root.Position - part.Position).Magnitude
end

-- Absolute world orientation the C4 model clone must land at (spec
-- correction, 2026-08-29) -- NOT relative to the template's own stored
-- rotation or to c4PlaceHolder's own orientation, either of which could
-- otherwise throw this off.
local C4_ORIENTATION = CFrame.fromOrientation(0, 0, math.rad(90))

-- Safety-net cleanup for a per-tick sound clone, independent of its own
-- .Ended event (spec addendum, 2026-08-30): if the clip's asset never loads
-- (or anything else keeps .Ended from firing), this guarantees the clone is
-- destroyed and the anti-overlap guard released regardless. 1s comfortably
-- exceeds a per-second beep's real length.
local TICK_FALLBACK_TIMEOUT = 1

local function scaleNumberSequence(seq: NumberSequence, factor: number): NumberSequence
	local keypoints = {}
	for _, kp in ipairs(seq.Keypoints) do
		table.insert(keypoints, NumberSequenceKeypoint.new(kp.Time, kp.Value * factor, kp.Envelope * factor))
	end
	return NumberSequence.new(keypoints)
end

-- Scales the DETONATION CLONE only, never the shared ModelTemplates.
-- ExplosionEffect template (spec addendum, 2026-09-01) -- that template is a
-- real, possibly-shared VFX prop, so resizing it in place would resize it
-- everywhere else it's ever used, not just here. Walks every descendant
-- rather than assuming a fixed shape, so this keeps working if the template
-- is ever swapped for a Model with the emitter nested deeper.
local function scaleExplosionClone(effect: Instance, factor: number)
	for _, descendant in ipairs(effect:GetDescendants()) do
		if descendant:IsA("ParticleEmitter") then
			descendant.Size = scaleNumberSequence(descendant.Size, factor)
			descendant.Speed = NumberRange.new(descendant.Speed.Min * factor, descendant.Speed.Max * factor)
		elseif descendant:IsA("BasePart") then
			descendant.Size = descendant.Size * factor
		end
	end
	if effect:IsA("BasePart") then
		effect.Size = effect.Size * factor
	end
end

-- The whole C4/prompt sequence is clone-based (spec addendum, 2026-08-29),
-- consistent with the pattern already used for sounds: the C4 model, both
-- prompts, and the explosion effect are all pre-built templates
-- (deps.promptTemplates/modelTemplates/soundTemplates), never
-- Instance.new()'d. `part` is the fixed, always-empty c4PlaceHolder anchor
-- (tagged HeistC4Point) where the C4 model and explosion clones appear;
-- `deps.teleporterPart` is TeleporterBankA, where the two prompt clones are
-- parented in turn. Every clone this component ever creates is tracked in
-- self._clones by name, so teardown always destroys exactly what is
-- currently active instead of guessing via FindFirstChild.
function C4Charge.new(part: BasePart, deps)
	assert(part and part:IsA("BasePart"), "C4Charge requires a BasePart placeholder")
	assert(deps.teleporterPart, "C4Charge requires the A-teleporter's part to host its prompts")
	local attachTemplate = deps.promptTemplates and deps.promptTemplates.attach

	local self = setmetatable({
		part = part,
		teleporterPart = deps.teleporterPart,
		config = deps.config,
		bank = deps.bank,
		now = deps.now or function() return workspace:GetServerTimeNow() end,
		measure = deps.measure or defaultMeasure,
		onRefused = deps.onRefused or function() end,
		teleportAction = deps.teleportAction or function() return false, "not_wired" end,
		-- Fires in the SAME call as the explosion effect/sound (inside
		-- _detonate), so any world side-effect that must be perfectly synced to
		-- the explosion beat (e.g. blowing a gate apart) can hook in here
		-- without C4Charge needing to know what a "gate" is.
		onDetonate = deps.onDetonate or function() end,
		promptTemplates = deps.promptTemplates or {},
		modelTemplates = deps.modelTemplates or {},
		soundTemplates = deps.soundTemplates or {},
		duration = deps.config.C4CountdownDuration,
		explosionEffectDuration = deps.config.C4ExplosionEffectDuration,
		maxDistance = (attachTemplate and attachTemplate.MaxActivationDistance) or 12,
		_clones = {},
		_conn = nil,
		_goConn = nil,
		_countdownEndsAt = nil,
		_explosionEndsAt = nil,
		_tickClone = nil,
		_lastTickValue = nil,
	}, C4Charge)

	return self
end

-- Late-bound: the A-teleporter component is built in the same registry pass
-- as this one, so it cannot be a constructor dependency (construction order
-- across one tag sweep is unspecified). HeistServer wires this once, right
-- after binding.
function C4Charge:SetTeleportAction(fn)
	self.teleportAction = fn
end

function C4Charge:_isSequenceActive(): boolean
	return self._countdownEndsAt ~= nil or self._explosionEndsAt ~= nil
end

function C4Charge:_destroyClone(key: string)
	local clone = self._clones[key]
	if not clone then return end
	self._clones[key] = nil
	local ok, err = pcall(function() clone:Destroy() end)
	if not ok then warn("[C4Charge] failed to destroy " .. key .. " clone: " .. tostring(err)) end
end

function C4Charge:_cloneInto(key: string, template, parent: Instance, andPlay: boolean)
	if not template then
		warn("[C4Charge] no template configured for " .. key)
		return nil
	end
	local ok, cloneOrErr = pcall(function()
		local c = template:Clone()
		c.Parent = parent
		return c
	end)
	if not ok then
		warn("[C4Charge] failed to clone " .. key .. ": " .. tostring(cloneOrErr))
		return nil
	end
	self._clones[key] = cloneOrErr
	if andPlay then
		local playOk, playErr = pcall(function() cloneOrErr:Play() end)
		if not playOk then warn("[C4Charge] failed to play " .. key .. ": " .. tostring(playErr)) end
	end
	return cloneOrErr
end

function C4Charge:_showAttachPrompt()
	if self._clones.attachPrompt then return end
	local prompt = self:_cloneInto("attachPrompt", self.promptTemplates.attach, self.teleporterPart, false)
	if not prompt then return end
	prompt.Enabled = true
	self._conn = prompt.Triggered:Connect(function(player)
		self:PressAttach(player)
	end)
end

function C4Charge:PressAttach(player): (boolean, string?)
	if not self._clones.attachPrompt then return false, "no_prompt" end
	local distance = self.measure(self.teleporterPart, player)
	local ok, reason = C4Charge.validate(self.bank, distance, self.maxDistance,
		self.bank:AreTerminalsComplete(), self.bank:IsVaultBreached(), self:_isSequenceActive())
	if not ok then
		local rok, rerr = pcall(self.onRefused, player, reason)
		if not rok then warn("[C4Charge] onRefused failed: " .. tostring(rerr)) end
		return false, reason
	end

	-- One-time action: the prompt is destroyed immediately, so it cannot be
	-- triggered a second time -- the destruction IS the debounce.
	if self._conn then self._conn:Disconnect(); self._conn = nil end
	self:_destroyClone("attachPrompt")

	local model = self:_cloneInto("c4Model", self.modelTemplates.c4, self.part, false)
	if model and model:IsA("Model") and model.PrimaryPart then
		model:PivotTo(CFrame.new(self.part.Position) * C4_ORIENTATION)
	end
	self._countdownEndsAt = self.now() + self.duration
	return true
end

function C4Charge:_renderCountdown(secondsRemaining: number)
	local model = self._clones.c4Model
	local billboard = model and model:IsA("Model") and model.PrimaryPart
		and model.PrimaryPart:FindFirstChild("CountdownGui")
	local label = billboard and billboard:FindFirstChild("CountdownLabel")
	if billboard then billboard.Enabled = true end
	if label then label.Text = tostring(secondsRemaining) end

	self:_tick(secondsRemaining)
end

-- Clone-play-destroy per tick rather than one persistent looping sound
-- (spec addendum, 2026-08-30): fires once per displayed second (5,4,3,2,1),
-- synced exactly with the label change above. Replaces the single
-- continuous countdown sound entirely -- a repeating tick already reads as
-- "counting down" clearly, and layering both risked a muddy result.
function C4Charge:_tick(secondsRemaining: number)
	if self._lastTickValue == secondsRemaining then return end -- already ticked for this second
	if self._tickClone then return end -- previous tick clone still pending -- guard against overlap
	self._lastTickValue = secondsRemaining

	local template = self.soundTemplates.tick
	if not template then
		warn("[C4Charge] no tick sound template configured")
		return
	end
	local ok, clone = pcall(function()
		local c = template:Clone()
		c.Parent = self._clones.c4Model or self.part
		return c
	end)
	if not ok then
		warn("[C4Charge] failed to clone tick sound: " .. tostring(clone))
		return
	end

	self._tickClone = clone
	local cleaned = false
	local endedConn
	local function cleanup()
		if cleaned then return end
		cleaned = true
		if endedConn then endedConn:Disconnect() end
		if self._tickClone == clone then self._tickClone = nil end
		if clone.Parent then clone:Destroy() end
	end
	endedConn = clone.Ended:Connect(cleanup)
	task.delay(TICK_FALLBACK_TIMEOUT, cleanup)

	local playOk, playErr = pcall(function() clone:Play() end)
	if not playOk then
		warn("[C4Charge] failed to play tick sound: " .. tostring(playErr))
		cleanup()
	end
end

local C4_RADIUS, C4_DAMAGE = 12, 70 -- studs; at the centre, 30% of it at the rim
function C4Charge:_detonate()
	-- Cascades from destroying c4Model below anyway if still parented there,
	-- but cleared explicitly (rather than left to self-heal via the tick's
	-- own 1s fallback) so nothing looks like a pending tick after detonation.
	if self._tickClone then
		local clone = self._tickClone
		self._tickClone = nil
		pcall(function() clone:Destroy() end)
	end
	self:_destroyClone("c4Model")

	self:_cloneInto("explosionEffect", self.modelTemplates.explosion, self.part, false)
	-- (2026-12-21, Combat.AnimeFX v2) the anime blast every client sees, on top of the template's own effect
	pcall(function()
		require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).at(
			self.part.Position, "BlastC4", nil, 9) -- (2026-12-21 late, picker "Own look per source": the blue anime blast)
	end)
	local effect = self._clones.explosionEffect
	if effect then
		if effect:IsA("BasePart") then
			effect.CFrame = self.part.CFrame
		elseif effect:IsA("Model") then
			effect:PivotTo(self.part.CFrame)
		end
		local okScale, errScale = pcall(scaleExplosionClone, effect, self.config.C4ExplosionVisualScale)
		if not okScale then warn("[C4Charge] failed to scale explosion clone: " .. tostring(errScale)) end
	end
	self:_cloneInto("explosionSound", self.soundTemplates.explosion, self.part, true)

	-- (2026-12-22) it was only a look: whoever stood by it is hurt and thrown, and what is round it goes flying
	pcall(function()
		local WorldBlast = require(game:GetService("ServerScriptService").Vehicles.WorldBlast) :: any
		WorldBlast.surroundings(self.part.Position, C4_RADIUS, nil, { burn = 0.4 })
		WorldBlast.people(self.part.Position, C4_RADIUS, C4_DAMAGE, 0.3, 60, nil)
	end)

	local ok, err = pcall(self.onDetonate, self.part.Position)
	if not ok then warn("[C4Charge] onDetonate failed: " .. tostring(err)) end

	self._countdownEndsAt = nil
	self._explosionEndsAt = self.now() + self.explosionEffectDuration

	self.bank:SetVaultBreached()
	self:_showGoToVaultPrompt()
end

function C4Charge:_showGoToVaultPrompt()
	if self._clones.goToVaultPrompt then return end
	local prompt = self:_cloneInto("goToVaultPrompt", self.promptTemplates.goToVault, self.teleporterPart, false)
	if not prompt then return end
	prompt.Enabled = true
	-- Reusable for the rest of the session: unlike the attach prompt, this one
	-- is NOT destroyed on trigger, only at session end (Seal/Rearm).
	self._goConn = prompt.Triggered:Connect(function(player)
		self:PressGoToVault(player)
	end)
end

function C4Charge:PressGoToVault(player)
	return self.teleportAction(player)
end

-- Heartbeat-driven, matching every other timed thing in this system: an
-- absolute end timestamp checked each tick, never wait()/task.delay.
function C4Charge:Update()
	if self._explosionEndsAt then
		if self.now() >= self._explosionEndsAt then
			self:_destroyClone("explosionEffect")
			self:_destroyClone("explosionSound")
			self._explosionEndsAt = nil
		end
		return
	end

	if self._countdownEndsAt then
		local remaining = self._countdownEndsAt - self.now()
		if remaining > 0 then
			self:_renderCountdown(math.ceil(remaining))
			return
		end
		self:_detonate()
		return
	end

	-- The instant both terminals are complete, the Attach C4 prompt appears --
	-- no player search/pickup step. Guarded on _isSequenceActive() too, not
	-- just on the two tracked prompts: the window between destroying the
	-- attach prompt and the explosion actually setting VaultBreached has
	-- NEITHER prompt present, which would otherwise let this branch clone a
	-- second attach prompt mid-countdown.
	if not self._clones.attachPrompt and not self._clones.goToVaultPrompt
		and not self:_isSequenceActive()
		and not self.bank:IsVaultBreached() and self.bank:AreTerminalsComplete() then
		self:_showAttachPrompt()
	end
end

-- Session end: every clone this component has ever created is torn down,
-- however far the sequence got, restoring the exact step-1 state (no prompt
-- on the teleporter, c4PlaceHolder empty) for the next robbery. Deliberately
-- NOT on any individual player's death -- the sequence is session-level
-- progress, the same tier as terminals or guards; Seal firing only from
-- BankInstance's own session-end teardown is what gives it this property.
function C4Charge:Seal()
	if self._conn then self._conn:Disconnect(); self._conn = nil end
	if self._goConn then self._goConn:Disconnect(); self._goConn = nil end
	for _, key in ipairs({ "attachPrompt", "goToVaultPrompt", "c4Model", "explosionEffect", "explosionSound" }) do
		self:_destroyClone(key)
	end
	-- Not tracked in self._clones (it's created/destroyed many times per
	-- countdown, not once) -- cleaned up separately. Usually already gone via
	-- c4Model's cascade-destroy above (the tick is parented under it), but a
	-- template-missing fallback can leave it parented directly to the
	-- placeholder instead, so this stays as an explicit safety net.
	if self._tickClone then
		local clone = self._tickClone
		self._tickClone = nil
		pcall(function() clone:Destroy() end)
	end
	self._lastTickValue = nil
	self._countdownEndsAt = nil
	self._explosionEndsAt = nil
end

function C4Charge:Rearm()
	self:Seal()
end

function C4Charge:Destroy()
	self:Seal()
end

return C4Charge

--!strict
local TweenService = game:GetService("TweenService")

local VaultDoor = {}
VaultDoor.__index = VaultDoor

-- Two ProximityPrompts, one physical access point each (Handle from outside
-- in BankVaultZone, Button from inside the vault), driving ONE shared toggle
-- (spec addendum, 2026-09-12) -- confirmed over the earlier single-prompt
-- proposal: they are two ways of interacting with the same door, not two
-- separate doors, so both always show the same label and both disable
-- together the instant either one is triggered.
local ROLL_ACTION_TEXT = "Roll the Vault"
local CLOSE_ACTION_TEXT = "Close the Vault"
local OBJECT_TEXT = "Vault Door"
-- (2026-12-05 night, developer: "change teh open and close vault prompt from 15 secs to 5 seconds"; was 10)
local HOLD_DURATION = 5
-- Matches this system's other prompts (AttachC4Prompt/GoToVaultPrompt: 12).
local MAX_ACTIVATION_DISTANCE = 12
-- Root-caused live, 2026-09-12: comparing elapsed time against a step's
-- offset with a strict >= can miss a step by a hair when both are
-- irrational-in-binary decimals (e.g. elapsed computed as 1015.4 - 1008.7
-- lands a shade under 6.7, not exactly on it) -- this tolerance absorbs
-- that without meaningfully delaying anything real.
local STEP_EPSILON = 1e-6

-- Preserves the pre-built script's exact open/close mechanism -- every sound
-- cue, hinge spin and timing below is copied verbatim from it. Only the
-- SEQUENCING mechanism changes: from wait()-chained coroutines (which a bare
-- debounce flag cannot cleanly interrupt mid-flight) to the Update()-driven,
-- absolute-timestamp step queue every other timed sequence in this system
-- already uses (see C4Charge's own countdown) -- required to support
-- cancelling an in-flight animation on session reset, per the same
-- interrupt-on-session-end pattern already established for the C4 countdown.
local function tweenModel(model: Model, cframe: CFrame, time: number)
	local cframeValue = Instance.new("CFrameValue")
	cframeValue.Value = model:GetPrimaryPartCFrame()
	cframeValue:GetPropertyChangedSignal("Value"):Connect(function()
		model:SetPrimaryPartCFrame(cframeValue.Value)
	end)
	local info = TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	local tween = TweenService:Create(cframeValue, info, { Value = cframe })
	tween.Completed:Connect(function()
		cframeValue:Destroy()
	end)
	tween:Play()
	return tween
end

local SCAN_ACTION_TEXT = "Scan Fingerprint"
local SCAN_HOLD_DURATION = 0.4

local function makePrompt(part: BasePart)
	local existing = part:FindFirstChildOfClass("ProximityPrompt")
	if existing then existing:Destroy() end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "VaultDoorPrompt"
	prompt.ActionText = ROLL_ACTION_TEXT
	prompt.ObjectText = OBJECT_TEXT
	prompt.HoldDuration = HOLD_DURATION
	prompt.MaxActivationDistance = MAX_ACTIVATION_DISTANCE
	prompt.RequiresLineOfSight = true --I changed this purposely
	-- 2026-12-03: the face shows SCAN FINGERPRINT / CLOSE THE VAULT beside the key (UI.PromptUI), not a bare E.
	prompt:SetAttribute("PromptLabel", true)
	prompt.Parent = part
	return prompt
end

-- Each step's `offset` is the cumulative real-clock seconds since the
-- sequence started -- Update() below fires whichever steps its elapsed time
-- has now reached, in order. Built fresh per Toggle() call (not shared
-- tables) since `self._activeTween` closes over the specific tween each
-- open/close step created.
local function openSteps()
	return {
		{ offset = 0, run = function(self)
			self.alarmSpinner.HingeConstraint.AngularVelocity = 5
			self.alarmSpinner.Alarm:Play()
			self.alarmFlash.SpotLight.Enabled = true
			self.alarmFlash.Material = Enum.Material.Neon
			self.sounds.Lock:Play()
			self.handle.HingeConstraint.AngularVelocity = -30
		end },
		{ offset = 1.7, run = function(self)
			self.handle.HingeConstraint.AngularVelocity = 0
		end },
		{ offset = 2.5, run = function(self)
			self.sounds.Buzzer:Play()
		end },
		{ offset = 4.2, run = function(self)
			self.sounds.Open:Play()
			self._activeTween = tweenModel(self.doorModel, self.openCFrame, 4)
			pcall(function() -- (2026-12-21 later) gold light floods out of the vault, dust off the hinge
				require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).at(self.doorModel:GetPivot().Position, "VaultDoor", nil, 8)
			end)
		end },
		{ offset = 8.2, run = function(self)
			self.isOpen = true
			self:_onSequenceComplete()
		end },
	}
end

local function closeSteps()
	return {
		{ offset = 0, run = function(self)
			self.sounds.Open:Play()
			self._activeTween = tweenModel(self.doorModel, self.closedCFrame, 4)
		end },
		{ offset = 4, run = function(self)
			self.sounds.Lock:Play()
			self.handle.HingeConstraint.AngularVelocity = 30
		end },
		{ offset = 5.7, run = function(self)
			self.handle.HingeConstraint.AngularVelocity = 0
		end },
		{ offset = 6.7, run = function(self)
			self.alarmSpinner.HingeConstraint.AngularVelocity = 0
			self.alarmSpinner.Alarm:Stop()
			self.alarmFlash.SpotLight.Enabled = false
			self.alarmFlash.Material = Enum.Material.Plastic
			self.isOpen = false
			self:_onSequenceComplete()
		end },
	}
end

-- deps.bank: defensive re-check (spec addendum, 2026-09-12, matching this
-- project's "every condition is re-checked here, server-side, on every
-- trigger" convention already used by Terminal/C4Charge) -- physical access
-- already gates this in practice (the door sits deep past the whole
-- gauntlet, unreachable outside an Active session), but the check costs
-- nothing and adds the same defense-in-depth every other trigger in this
-- system has.
-- deps.now: injectable clock (matching every other timed component in this
-- system, e.g. C4Charge) -- defaults to the real server clock in production,
-- overridable in tests for fully deterministic step-timing assertions with
-- no real waits.
function VaultDoor.new(model: Instance, deps)
	deps = deps or {}
	local doorModel = model:FindFirstChild("Door")
	assert(doorModel and doorModel:IsA("Model"), "VaultDoor requires a Door model")
	local handle = doorModel:FindFirstChild("Handle")
	assert(handle and handle:IsA("BasePart"), "VaultDoor requires Door.Handle")
	local buttonModel = model:FindFirstChild("Button")
	assert(buttonModel, "VaultDoor requires a Button model")
	local button = buttonModel:FindFirstChild("Button")
	assert(button and button:IsA("BasePart"), "VaultDoor requires Button.Button")
	local sounds = doorModel:FindFirstChild("Noisey")
	assert(sounds, "VaultDoor requires Door.Noisey (Lock/Buzzer/Open sounds)")
	local alarmModel = model:FindFirstChild("VaultAlarm")
	assert(alarmModel, "VaultDoor requires a VaultAlarm model")
	local alarmSpinner = alarmModel:FindFirstChild("Spinnyspin")
	assert(alarmSpinner, "VaultDoor requires VaultAlarm.Spinnyspin")
	local alarmFlash = alarmModel:FindFirstChild("Flash")
	assert(alarmFlash, "VaultDoor requires VaultAlarm.Flash")
	local centerPart = doorModel:FindFirstChild("Center")
	assert(centerPart and centerPart:IsA("BasePart"), "VaultDoor requires Door.Center (closed-position reference)")
	local toGoPosPart = doorModel:FindFirstChild("ToGoPos")
	assert(toGoPosPart and toGoPosPart:IsA("BasePart"), "VaultDoor requires Door.ToGoPos (open-position reference)")

	local self = setmetatable({
		model = model,
		doorModel = doorModel,
		handle = handle,
		button = button,
		sounds = sounds,
		alarmSpinner = alarmSpinner,
		alarmFlash = alarmFlash,
		closedCFrame = centerPart.CFrame,
		openCFrame = toGoPosPart.CFrame,
		bank = deps.bank,
		now = deps.now or function() return workspace:GetServerTimeNow() end,
		fingerprint = deps.fingerprint,
		_scanned = false,
		isOpen = false,
		_steps = nil,
		_stepIndex = 1,
		_sequenceStartedAt = nil,
		_activeTween = nil,
	}, VaultDoor)

	-- Enforced defensively at construction (same pattern as CounterBarrier/
	-- AccessBarrier's own "pre-robbery default enforced here, not just
	-- assumed from however the parts were authored").
	doorModel:SetPrimaryPartCFrame(self.closedCFrame)

	self.handlePrompt = makePrompt(handle)
	self.buttonPrompt = makePrompt(button)
	self._handleConn = self.handlePrompt.Triggered:Connect(function(player)
		self:_onTriggered(player, handle)
	end)
	self._buttonConn = self.buttonPrompt.Triggered:Connect(function(player)
		self:_onTriggered(player, button)
	end)
	self:_updateLabels()

	return self
end

-- The fingerprint lock (2026-11-30, picker "Bank and casino, fixed"): with deps.fingerprint(player, part, done) the
-- shut door first asks for a fingerprint match (a short press opens the puzzle, HeistPuzzles "BankVault"); once a
-- robber matches it this robbery, done() unlocks it and rolls the door open at once (2026-12-03, developer: "Thsi bank
-- vault door doesn't work when I crack the code": after the match the door still wanted a silent 10 s hold of the same
-- E). Closing it again is the HOLD_DURATION hold as before. Toggle itself is unchanged (VaultDoorSpec drives it directly).
function VaultDoor:_locked(): boolean
	return self.fingerprint ~= nil and not self._scanned and not self.isOpen
end

function VaultDoor:_onTriggered(player, part: BasePart)
	if self:_locked() then
		if self.bank and self.bank:GetState() ~= "Active" then return end
		self.fingerprint(player, part, function()
			self._scanned = true
			self:_updateLabels()
			self:Toggle()
		end)
		return
	end
	self:Toggle()
end

function VaultDoor:_setPromptsEnabled(enabled: boolean)
	self.handlePrompt.Enabled = enabled
	self.buttonPrompt.Enabled = enabled
end

function VaultDoor:_updateLabels()
	local locked = self:_locked()
	local text = if locked then SCAN_ACTION_TEXT elseif self.isOpen then CLOSE_ACTION_TEXT else ROLL_ACTION_TEXT
	for _, prompt in { self.handlePrompt, self.buttonPrompt } do
		prompt.ActionText = text
		prompt.HoldDuration = if locked then SCAN_HOLD_DURATION else HOLD_DURATION
	end
end

function VaultDoor:_onSequenceComplete()
	self._steps = nil
	self._sequenceStartedAt = nil
	self._activeTween = nil
	self:_updateLabels()
	self:_setPromptsEnabled(true)
end

-- Shared toggle for both prompts (spec addendum, 2026-09-12): checks current
-- isOpen, plays the matching sequence, and disables BOTH prompts for the
-- whole animation -- the mutual-exclusion guard against one player holding
-- Handle's prompt while another triggers Button's mid-animation.
function VaultDoor:Toggle()
	if self.bank and self.bank:GetState() ~= "Active" then return end
	if self._steps then return end -- already mid-animation

	self._steps = self.isOpen and closeSteps() or openSteps()
	self._stepIndex = 1
	self._sequenceStartedAt = self.now()
	self:_setPromptsEnabled(false)
end

-- Heartbeat-driven, matching every other timed thing in this system (see
-- C4Charge): an absolute elapsed-time check each tick, never wait()/
-- task.delay -- fires every step whose offset has now been reached, in
-- order, so a slow/late tick still runs every step it should have.
function VaultDoor:Update()
	if not self._steps then return end
	local elapsed = self.now() - self._sequenceStartedAt
	-- `self._steps and` guards against the LAST step's own run() calling
	-- _onSequenceComplete() (nilling self._steps) from partway through this
	-- same loop -- without it, the condition re-evaluates #self._steps on a
	-- table that no longer exists the moment the loop tries to continue.
	while self._steps and self._stepIndex <= #self._steps and elapsed >= self._steps[self._stepIndex].offset - STEP_EPSILON do
		local step = self._steps[self._stepIndex]
		self._stepIndex += 1
		local ok, err = pcall(step.run, self)
		if not ok then warn("[VaultDoor] step failed: " .. tostring(err)) end
	end
end

-- Session-restart reset (spec addendum, 2026-09-12): forces the door closed
-- regardless of whatever state it was left in, cancelling any in-flight
-- animation rather than letting it finish -- same interrupt-on-session-end
-- pattern already established for the C4 countdown (C4Charge:Seal simply
-- discards its own in-flight countdown/explosion state the same way).
-- Snap, not tween: no player should still be present by the time this runs
-- (BankInstance:_seal ejects every remaining participant in the same call),
-- so this reads as an instant system reset, matching how barriers and NPCs
-- reset instantly rather than animating back.
function VaultDoor:_resetToClosed()
	self._steps = nil
	self._stepIndex = 1
	self._sequenceStartedAt = nil
	if self._activeTween then
		pcall(function() self._activeTween:Cancel() end)
		self._activeTween = nil
	end

	self.doorModel:SetPrimaryPartCFrame(self.closedCFrame)
	self.handle.HingeConstraint.AngularVelocity = 0
	self.alarmSpinner.HingeConstraint.AngularVelocity = 0
	self.alarmSpinner.Alarm:Stop()
	self.alarmFlash.SpotLight.Enabled = false
	self.alarmFlash.Material = Enum.Material.Plastic

	self.isOpen = false
	self._scanned = false
	self:_updateLabels()
	self:_setPromptsEnabled(true)
end

-- Stage 1: reset fires immediately at session end (matching CounterBarrier's
-- own Close() firing at Seal, not deferred to Rearm) -- this is also exactly
-- the "timer expiry" moment the mid-interaction edge case describes.
function VaultDoor:Seal()
	self:_resetToClosed()
end

-- Stage 2: idempotent re-reset for the next session (same defense-in-depth
-- as GuardPost calling _despawn() in both Seal and Rearm).
function VaultDoor:Rearm()
	self:_resetToClosed()
end

function VaultDoor:Destroy()
	if self._handleConn then self._handleConn:Disconnect() end
	if self._buttonConn then self._buttonConn:Disconnect() end
	if self._activeTween then pcall(function() self._activeTween:Cancel() end) end
end

return VaultDoor

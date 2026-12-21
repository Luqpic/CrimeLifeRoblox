--!strict
-- Owns the ONE shared per-session Safe code (spec addendum, 2026-09-16):
-- both physical Safe.Safe props validate a guess against this SAME code
-- (confirmed: one shared code, two independently-robbable safes) -- so the
-- code itself is cross-component state, unlike each Safe's own Robbed flag,
-- which stays private to that specific Safe instance. Built directly rather
-- than added to BankInstance (which has no generic "session data" slot and
-- reserves its own fields for state genuinely arbitrated by unrelated
-- components -- a display value two Safe instances merely READ doesn't meet
-- that bar), same reasoning already established for VaultDoor/
-- HighlightSequencer/DisplayLights.
local SafeCode = {}
SafeCode.__index = SafeCode

local BLANK_DISPLAY = "----"

-- deps = {display: TextLabel} -- Workspace.BankVault."Code Combination".
-- SurfaceGui.Code. Named "Code", not "Combination" (confirmed live in
-- Studio, despite the original spec's assumption).
function SafeCode.new(deps)
	local display = deps.display
	assert(display and display:IsA("TextLabel"), "SafeCode requires a TextLabel display")
	return setmetatable({
		display = display,
		_code = nil :: string?,
	}, SafeCode)
end

-- Fresh random 4-digit code every session (spec: math.random(0, 9999),
-- zero-padded to always display exactly 4 digits), generated and shown the
-- moment a session goes Active -- the same instant every other per-session
-- Safe/Gate/Terminal state resets, not before (a code visible during Idle
-- would be live throughout the whole pre-robbery period, unlike everything
-- else this system establishes fresh at start).
function SafeCode:OnSessionStart()
	self._code = string.format("%04d", math.random(0, 9999))
	self.display.Text = self._code
end

function SafeCode:GetCode(): string?
	return self._code
end

-- Session-restart reset (spec: blank once the code becomes stale) -- Rearm
-- timing, not Seal, matching DisplayLights' own precedent: the code stays
-- showing (now-irrelevant but harmless) through the whole Cooldown window,
-- same as every other per-session value in this system that survives Seal
-- and clears only at Rearm.
function SafeCode:Rearm()
	self._code = nil
	self.display.Text = BLANK_DISPLAY
end

return SafeCode

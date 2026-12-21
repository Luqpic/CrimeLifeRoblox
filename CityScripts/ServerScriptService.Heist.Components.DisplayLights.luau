--!strict
local DisplayLights = {}
DisplayLights.__index = DisplayLights

-- Instant snap, deliberately not a tween (spec addendum, 2026-09-15): the one
-- exception in this system's light/UI feedback that does not fade, unlike
-- Templight's color fade or Gas2Go's pulseLights.
local SUCCESS_COLOR = Color3.fromRGB(0, 255, 0)

-- Display1/Display2 disagree on the exact child name ("Display Light" with a
-- space vs "DisplayLight" without, confirmed live in Studio) -- tolerate both
-- rather than silently finding neither.
local function findLight(container: Instance, label: string): BasePart
	local part = container:FindFirstChild("Display Light") or container:FindFirstChild("DisplayLight")
	assert(part and part:IsA("BasePart"), "DisplayLights requires a Display Light/DisplayLight part under " .. label)
	return part
end

-- Cached per-light, same reasoning as AlarmEffects' templights: Display1 and
-- Display2 are two visibly different shades of neon red in Studio, so a
-- single hardcoded "default red" would restore the WRONG shade to whichever
-- one doesn't match it.
local function cacheDefault(light: BasePart)
	if light:GetAttribute("DefaultColor") == nil then
		light:SetAttribute("DefaultColor", light.Color)
	end
end

-- deps = {bank, display1, display2} -- display1/display2 are the Display1/
-- Display2 Models (DisplayLights' own children), not the light Parts
-- directly, so this does its own findLight lookup rather than requiring the
-- caller to know the inconsistent child name.
function DisplayLights.new(deps)
	local display1 = findLight(deps.display1, "Display1")
	local display2 = findLight(deps.display2, "Display2")
	cacheDefault(display1)
	cacheDefault(display2)

	return setmetatable({
		bank = deps.bank,
		lights = { [1] = display1, [2] = display2 },
	}, DisplayLights)
end

-- Wired off the SAME bank.TerminalsChanged event (id) already driving
-- HighlightSequencer/the LobbyBarrier -- the exact moment Terminal:Press()
-- calls bank:SetTerminal(id), not a separate/parallel trigger. Idempotent:
-- safe to call repeatedly for the same id (e.g. if TerminalsChanged fires
-- again for an unrelated reason).
function DisplayLights:OnTerminalPressed(id: number)
	local light = self.lights[id]
	if not light then return end
	light.Color = SUCCESS_COLOR
end

-- Session-restart reset (spec addendum, 2026-09-15), same Rearm timing as
-- Terminal/Gate -- fresh red exactly when the next robbery attempt becomes
-- available, not at the instant the timer expires.
function DisplayLights:Rearm()
	for _, light in pairs(self.lights) do
		local default = light:GetAttribute("DefaultColor")
		if typeof(default) == "Color3" then
			light.Color = default
		end
	end
end

function DisplayLights:Destroy() end

return DisplayLights

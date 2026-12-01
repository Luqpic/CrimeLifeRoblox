--!strict
-- One camera shake for the whole game (2026-12-02, developer: "your car will stop against that location and the camera
-- shakes (implement where else the camera shake should be)"). Client only.
--   CameraShake.shake(amount, time?)   amount ~0.2 (a bump) to ~1.5 (an explosion next to you); time in s (0.35 default).
-- Overlapping shakes keep the stronger one. The offset is taken off again before the camera scripts run (they read the
-- camera's own look), so a shake never drifts the view. Where it is used: car crashes, rams and knocks
-- (CarCrashClient), explosions near you and heavy hits on you (CameraShakeClient).
local RunService = game:GetService("RunService")

local CameraShake = {}

local amount, startedAt, length = 0, 0, 0.35
local applied: CFrame? = nil

local function left(): number
	return math.max(1 - (os.clock() - startedAt) / length, 0)
end

function CameraShake.shake(strength: number, time: number?)
	if type(strength) ~= "number" or strength ~= strength or strength <= 0 then
		return
	end
	local current = amount * left()
	if strength >= current then
		amount, startedAt, length = math.min(strength, 2), os.clock(), time or 0.35
	end
end

RunService:BindToRenderStep("CameraShakeUndo", Enum.RenderPriority.Camera.Value - 1, function()
	if applied then
		local camera = workspace.CurrentCamera
		camera.CFrame *= applied:Inverse()
		applied = nil
	end
end)
RunService:BindToRenderStep("CameraShake", Enum.RenderPriority.Camera.Value + 2, function()
	local l = left()
	if l <= 0 or amount <= 0 then
		return
	end
	local a = math.rad(2.2) * amount * l
	local offset = CFrame.Angles((math.random() - 0.5) * a, (math.random() - 0.5) * a, (math.random() - 0.5) * a * 0.6)
		+ Vector3.new((math.random() - 0.5) * 0.12 * amount * l, (math.random() - 0.5) * 0.12 * amount * l, 0)
	local camera = workspace.CurrentCamera
	camera.CFrame *= offset
	applied = offset
end)

return CameraShake

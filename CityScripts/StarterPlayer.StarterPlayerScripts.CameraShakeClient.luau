--!strict
-- Where else the camera shakes (2026-12-02, developer: "implement where else the camera shake should be"), through the
-- shared UI.CameraShake:
--   explosions   an engine Explosion (a car blowing up) or an RPG round's blast (the RPGBlast part) within FAR studs:
--                strongest next to you, fading with distance
--   heavy hits   this player losing HIT_MIN health or more in one go (a shotgun, a ram, a blast): a short jolt by how much
-- Car crashes, rams and knocks shake the riders in CarCrashClient.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraShake = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("CameraShake"))
local player = Players.LocalPlayer

local FAR = 90 -- studs: no shake beyond
local HIT_MIN = 15

local function blastAt(position: Vector3, power: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local d = (camera.CFrame.Position - position).Magnitude
	if d > FAR then
		return
	end
	local k = 1 - d / FAR
	CameraShake.shake(power * k * k + 0.1, 0.45 + 0.4 * k)
end

workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Explosion") then
		blastAt(d.Position, 1.6)
	elseif d.Name == "RPGBlast" and d:IsA("BasePart") then
		task.defer(function() -- (positioned just after it is parented)
			blastAt((d :: BasePart).Position, 1.2)
		end)
	end
end)

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local last = humanoid.Health
	humanoid.HealthChanged:Connect(function(health)
		local lost = last - health
		last = health
		if lost >= HIT_MIN and health > 0 then
			CameraShake.shake(math.clamp(lost / 60, 0.2, 0.8), 0.25)
		end
	end)
end
player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end

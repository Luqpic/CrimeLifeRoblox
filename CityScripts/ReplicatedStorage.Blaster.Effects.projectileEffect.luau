-- Flies a projectile model (Blaster.Objects.<name>) from the muzzle to the impact point, for a weapon
-- whose round is something you can see -- the RPG's rocket -- instead of a laser tracer. Cosmetic only:
-- the server resolves the hit, and its explosion is timed off the same Constants.PROJECTILE_SPEED, so
-- the blast replicates in as the model arrives.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Blaster.Constants)

local objects = ReplicatedStorage.Blaster.Objects

-- Exhaust smoke, built once per round rather than stored in the template so the template stays a plain
-- mesh a person can re-export.
local function addExhaust(round: Model)
	local exhaust = round:FindFirstChild("Exhaust", true)
	if not exhaust or not exhaust:IsA("Attachment") then
		return
	end
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(215, 215, 215), Color3.fromRGB(120, 120, 120))
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.4) })
	smoke.Lifetime = NumberRange.new(0.5, 0.9)
	smoke.Rate = 90
	smoke.Speed = NumberRange.new(1, 3)
	smoke.SpreadAngle = Vector2.new(12, 12)
	smoke.EmissionDirection = Enum.NormalId.Back
	smoke.LightInfluence = 1
	smoke.Parent = exhaust

	local flame = Instance.new("PointLight")
	flame.Color = Color3.fromRGB(255, 170, 80)
	flame.Range = 10
	flame.Brightness = 3
	flame.Parent = exhaust
end

local function projectileEffect(projectileName: string, startPosition: Vector3, endPosition: Vector3)
	local template = objects:FindFirstChild(projectileName)
	if not template or not template:IsA("Model") then
		return
	end
	local offset = endPosition - startPosition
	local distance = offset.Magnitude
	if distance < 1e-3 then
		return
	end

	local round = template:Clone()
	addExhaust(round)
	local heading = CFrame.lookAt(startPosition, endPosition)
	round:PivotTo(heading)
	round.Parent = Workspace

	local duration = distance / Constants.PROJECTILE_SPEED
	local elapsed = 0
	local connection
	connection = RunService.RenderStepped:Connect(function(dt)
		elapsed += dt
		local alpha = math.min(elapsed / duration, 1)
		round:PivotTo(heading + offset * alpha)
		if alpha >= 1 then
			connection:Disconnect()
			round:Destroy()
		end
	end)
end

return projectileEffect

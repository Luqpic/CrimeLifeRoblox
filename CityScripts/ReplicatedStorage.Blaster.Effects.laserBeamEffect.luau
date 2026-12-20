local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Blaster.Constants)

local laserBeamTemplate = ReplicatedStorage.Blaster.Objects.LaserBeam
-- the anime tracer (2026-12-21, Combat.AnimeFX v2): the beams draw the Unreal streak (a hot white core with a warm
-- edge) instead of the old soft line; a clone of the template carries it, so this runs once on this client
do
	local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
	local streak = AnimeFX.SHEETS.UTracer
	if streak and streak ~= "" then
		for _, beam in laserBeamTemplate:GetChildren() do
			if beam:IsA("Beam") then
				beam.Texture = streak
				beam.TextureMode = Enum.TextureMode.Stretch
				beam.TextureLength = 1
				beam.LightInfluence = 0
				beam.LightEmission = if beam.Name == "CoreBeam" then 0.6 else 1
				beam.Brightness = if beam.Name == "CoreBeam" then 3 else 1.5
				beam.Color = if beam.Name == "CoreBeam"
					then ColorSequence.new(Color3.fromRGB(255, 250, 235))
					else ColorSequence.new(Color3.fromRGB(255, 190, 90))
			end
		end
	end
end

-- A tracer (2026-12-02, combat brief: "Replace thick, lingering yellow beam tracers with fast, narrow ballistic streaks"):
-- a TRACER_LENGTH stud streak (the LaserBeam template's beams, now 0.1 and 0.3 studs wide) that flies from the muzzle
-- to the end point at LASER_BEAM_VISUAL_SPEED and is gone on arrival. It used to be a full-length beam whose tail
-- crawled after the shot at 200 studs/s.
local function laserBeamEffect(startPosition: Vector3, endPosition: Vector3)
	local distance = (startPosition - endPosition).Magnitude
	if distance < 0.05 then
		return
	end
	local length = math.min(Constants.TRACER_LENGTH, distance)
	local travel = distance - length
	local tweenTime = math.max(travel / Constants.LASER_BEAM_VISUAL_SPEED, 1 / 60)
	local tweenInfo = TweenInfo.new(tweenTime, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

	local laser = laserBeamTemplate:Clone()
	laser.CFrame = CFrame.lookAt(startPosition, endPosition)
	laser.StartAttachment.Position = Vector3.zero
	laser.EndAttachment.Position = Vector3.new(0, 0, -length)
	laser.Parent = Workspace

	-- the tail runs to `travel`, the head to the end point: the streak keeps its length all the way
	TweenService:Create(laser.EndAttachment, tweenInfo, { Position = Vector3.new(0, 0, -distance) }):Play()
	local tail = TweenService:Create(laser.StartAttachment, tweenInfo, { Position = Vector3.new(0, 0, -travel) })
	tail:Play()
	tail.Completed:Once(function()
		laser:Destroy()
	end)
end

return laserBeamEffect

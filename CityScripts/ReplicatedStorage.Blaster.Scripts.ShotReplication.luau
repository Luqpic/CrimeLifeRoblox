--!nocheck
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local drawRayResults = require(script.Parent.Parent.Utility.drawRayResults)
local castRays = require(script.Parent.Parent.Utility.castRays)
-- (the shot's sound through Combat.CombatAudio since 2026-12-17 later: the Far, Indoor or Outdoor bus by where it was
-- fired, pooled; and a whiz when a round passes close by this camera)
local CombatAudio = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CombatAudio"))
-- a round passing close flinches the camera at the whiz's point (2026-12-17, Combat.CameraFX)
local CameraFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CameraFX"))
-- the anime muzzle flash (2026-12-21, Combat.AnimeFX v2), with the old FlashEmitter while its sheet is not uploaded
local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
local Muzzle = require(script.Parent.Parent.Utility.muzzleFx)

local remotes = ReplicatedStorage.Blaster.Remotes
local replicateShotRemote = remotes.ReplicateShot

local function onReplicateShotEvent(blaster: Tool, position: Vector3, rayResults: { castRays.RayResult })
	-- Make sure that the blaster is currently streamed in
	if blaster and blaster:IsDescendantOf(game) then
		-- (2026-12-03) A far shooter's Tool can stream in before its parts: no Handle yet, so no sound from it. Indexing
		-- blaster.Handle errored on every shot an enemy fired at the edge of streaming.
		local handle = blaster:FindFirstChild("Handle")
		local sounds = blaster:FindFirstChild("Sounds")
		local muzzle = blaster:FindFirstChild("MuzzleAttachment", true)

		-- If the blaster has a MuzzleAttachment, we'll use that as the laser starting point, otherwise
		-- default to the blaster's pivot position.
		if muzzle then
			position = muzzle.WorldPosition

			-- Play VFX. A melee weapon's MuzzleAttachment is deliberately empty, so this has to be
			-- optional -- otherwise every observer's client errors when someone else swings it.
			if Muzzle.play(blaster, muzzle) == 0 then
				local flashEmitter = muzzle:FindFirstChild("FlashEmitter")
				if flashEmitter then
					flashEmitter:Emit(1)
				end
			end
		else
			position = blaster:GetPivot().Position
		end

		-- Play SFX
		local source = muzzle or handle
		if sounds and source then
			CombatAudio.shot(sounds:FindFirstChild("Shoot"), source, blaster, false)
		end
	end

	drawRayResults(blaster, position, rayResults)
	local whiz = CombatAudio.flyby(position, rayResults, if blaster and blaster:IsDescendantOf(game) then blaster else nil)
	if whiz then
		CameraFX.near("flinch", whiz, CombatAudio.FLYBY_RADIUS)
	end
end

replicateShotRemote.OnClientEvent:Connect(onReplicateShotEvent)

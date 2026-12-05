--!strict
-- BodyFacing (2026-12-05 evening, developer: "When I stomp and I have a weapon equiped, my character would follow the
-- camera, even when I am performing a stomp finisher. Please ensure this problem doesn't arise again"): the one answer
-- to "may the camera turn this character now?". The shoulder camera (a gun out) and shift lock turn the body to the
-- camera every frame; they ask `owned` first and leave the body (and the waist and neck) alone while something
-- scripted owns it:
--   MoveAction   a roll or ledge climb (Movement)
--   TakingDown   a finisher, takedown or stomp (Enemy.Scripts.Finishers)
--   BodyLocked   any other scripted hold: a robbery interaction (InteractionAnimations), and whatever comes next.
--                A new move that poses or faces the body sets this attribute on the character while it runs.
--   Cuffed       the player is in cuffs (Wanted.Arrests, a player attribute)
--   anchored     the root anchored (the server holds it in place: the same scripted holds, and any new one)
--   PlatformStand  ragdolled
local Players = game:GetService("Players")

local BodyFacing = {}

function BodyFacing.owned(character: Model?): boolean
	if not character then
		return true
	end
	if character:GetAttribute("MoveAction") ~= nil or character:GetAttribute("TakingDown") == true
		or character:GetAttribute("BodyLocked") == true then
		return true
	end
	local player = Players:GetPlayerFromCharacter(character)
	if player and player:GetAttribute("Cuffed") == true then
		return true
	end
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return (root ~= nil and root.Anchored) or (humanoid ~= nil and humanoid.PlatformStand)
end

return BodyFacing

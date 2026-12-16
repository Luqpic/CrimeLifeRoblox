--!strict
-- A throw for this player's own limp body (2026-12-17, developer: "the player should be flinged from the explosion while
-- ragdolled"): the server ragdolls a player but leaves the body to this client's physics (RagdollController keepOwner),
-- so its velocity writes never showed. RagdollController.push sends the velocity here (Combat.Remotes.RagdollPush): once
-- the server's ragdoll has reached this screen (IsRagdolled, half a second at most) and one frame more, every body part
-- (not a carried Tool's) takes it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Remotes"):WaitForChild("RagdollPush") :: RemoteEvent
local MAX_SPEED = 400

remote.OnClientEvent:Connect(function(velocity: unknown)
	if typeof(velocity) ~= "Vector3" or velocity.Magnitude > MAX_SPEED or velocity ~= velocity then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	local t0 = os.clock()
	while not character:GetAttribute("IsRagdolled") and os.clock() - t0 < 0.5 do
		RunService.Heartbeat:Wait()
	end
	RunService.Heartbeat:Wait()
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then
			part.AssemblyLinearVelocity = velocity
		end
	end
end)

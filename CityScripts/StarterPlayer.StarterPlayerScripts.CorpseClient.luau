--!strict
-- Bodies on the ground do not trip you (2026-12-03, developer: "During combat, I would suddenly jump high (or fling idk)
-- when I run top of their dead corpse"). RagdollController tags every dead body Corpse; on this screen its parts go into
-- the Corpse collision group, which does not collide with Players (characters) and, since 2026-12-19, does collide with
-- Default (the floor): a piece this screen happened to simulate fell through the world. The server moves the bodies and
-- keeps them in Ragdoll, so they lie on the floor as before: only your character (and the car you drive) pass through
-- them. Shots still hit them (queries ignore collision groups unless asked). A client-side CanCollide = false
-- did not hold: the Humanoid writes its torso's CanCollide back every step, without a changed signal (measured
-- 2026-12-03: arms off, UpperTorso and LowerTorso on again).
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RagdollController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("RagdollController"))
local TAG, GROUP = RagdollController.CORPSE_TAG, RagdollController.CORPSE_GROUP
local player = Players.LocalPlayer

local function ghost(part: Instance)
	if part:IsA("BasePart") then
		(part :: BasePart).CollisionGroup = GROUP
	end
end

local function onCorpse(body: Instance)
	if body == player.Character or not PhysicsService:IsCollisionGroupRegistered(GROUP) then
		return -- (the server registers it with the first ragdoll, before it tags one)
	end
	for _, d in body:GetDescendants() do
		ghost(d)
	end
	body.DescendantAdded:Connect(ghost)
end

for _, body in CollectionService:GetTagged(TAG) do
	onCorpse(body)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(onCorpse)

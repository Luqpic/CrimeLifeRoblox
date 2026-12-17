--!strict
-- Far sleep (2026-12-17 night, developer: "do heavy optimisation as I notice the game became laggier"; picker "Fewer NPCs
-- far away"): a calm NPC with no player within reach stands anchored, out of the physics step, and its owner skips its
-- thinking. Measured in a Play at the spawn: anchoring the 79 NPC roots further than 300 studs cut the server's physics
-- step from 4.85 to 2.81 ms. The owners decide when one is calm (EnemyAI: patrolling with no target; GuardPost: a
-- passive beat; CivilianService: nobody within ACTIVE) and call sleep / wake; anything that touches a sleeper (damage,
-- a seat) wakes it here at once, and unanchoring hands the body back to the server (it would go automatic).
local Players = game:GetService("Players")

local FarSleep = {}

FarSleep.SLEEP = 560 -- studs from the nearest player before a calm NPC sleeps (past StreamingTargetRadius 512)
FarSleep.WAKE = 520 -- and back within this it wakes
FarSleep.ATTRIBUTE = "FarAsleep" -- on the root while asleep (set only by this module)

local hooks: { [BasePart]: { RBXScriptConnection } } = {}

-- True when no living player's character is within `range` studs of `at`.
function FarSleep.far(at: Vector3, range: number): boolean
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - at).Magnitude < range then
			return false
		end
	end
	return true
end

function FarSleep.asleep(root: BasePart): boolean
	return root:GetAttribute(FarSleep.ATTRIBUTE) == true
end

function FarSleep.wake(root: BasePart)
	local list = hooks[root]
	hooks[root] = nil
	for _, connection in list or {} do
		connection:Disconnect()
	end
	if not FarSleep.asleep(root) then
		return
	end
	root:SetAttribute(FarSleep.ATTRIBUTE, nil)
	root.Anchored = false
	if root:IsDescendantOf(workspace) then
		pcall(root.SetNetworkOwner, root, nil)
	end
end

-- Anchors a calm, standing body (not one already anchored by its own design: a posted guard stays as it is).
-- Never one in the air (2026-12-17 night physics audit: a bandit put to sleep mid-fall hung anchored 1.4 studs over the
-- ground): falling, knocked down, ragdolled or dropping; its owner asks again next think, once it has landed.
local AIRBORNE = {
	[Enum.HumanoidStateType.Freefall] = true,
	[Enum.HumanoidStateType.FallingDown] = true,
	[Enum.HumanoidStateType.Ragdoll] = true,
	[Enum.HumanoidStateType.Physics] = true,
	[Enum.HumanoidStateType.Jumping] = true,
}
function FarSleep.airborne(root: BasePart, humanoid: Humanoid): boolean
	return AIRBORNE[humanoid:GetState()] == true or root.AssemblyLinearVelocity.Y < -4
end

function FarSleep.sleep(root: BasePart, humanoid: Humanoid)
	if root.Anchored or FarSleep.asleep(root) or humanoid.Health <= 0 or humanoid.SeatPart or FarSleep.airborne(root, humanoid) then
		return
	end
	humanoid:MoveTo(root.Position)
	root.AssemblyLinearVelocity = Vector3.zero
	root:SetAttribute(FarSleep.ATTRIBUTE, true)
	root.Anchored = true
	local function wake()
		FarSleep.wake(root)
	end
	hooks[root] = {
		humanoid.HealthChanged:Connect(wake),
		humanoid:GetPropertyChangedSignal("SeatPart"):Connect(wake),
		root.AncestryChanged:Connect(function()
			if not root:IsDescendantOf(workspace) then
				wake()
			end
		end),
	}
end

-- One step of the hysteresis: whether a calm body at `at` should be asleep now (asleep: until a player is within WAKE;
-- awake: once none is within SLEEP).
function FarSleep.want(at: Vector3, asleep: boolean): boolean
	return FarSleep.far(at, if asleep then FarSleep.WAKE else FarSleep.SLEEP)
end

return FarSleep

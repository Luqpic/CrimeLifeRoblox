-- Authored level-up burst, visible to every client -- Level already replicates to everyone (the
-- same trick the player card uses), so this needs no RemoteEvent: every client watches every
-- player's Level attribute and plays the rig locally. The server does no VFX work at all.
--
-- The rig is a ground ring of beams, lights and continuously-running emitters, so unlike the single
-- dormant emitter it replaces, it cannot be parked on the character for free -- its lights and
-- beams would render for the whole round. It is cloned on level-up instead, left to emit for
-- EmitSeconds, then switched off and destroyed once its last particle has expired.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local burstTemplate = ReplicatedStorage:WaitForChild("VFX"):WaitForChild("LevelUpBurst")

-- Both live as attributes on the template, so the rig is tuned in Studio rather than here.
local EMIT_SECONDS = burstTemplate:GetAttribute("EmitSeconds") or 1.5
local MAX_PARTICLE_LIFETIME = burstTemplate:GetAttribute("MaxParticleLifetime") or 3

-- The artist's orientation is the source of truth; only the position is chosen at runtime.
local TEMPLATE_ROTATION = burstTemplate.CFrame.Rotation

local trackedLevels: { [Player]: number } = {}

local function playBurst(character: Model)
	local rootPart = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not rootPart or not humanoid then
		return
	end

	-- The ring belongs on the ground. The root part sits at chest height, so drop by half its own
	-- height plus the hip height the humanoid floats at.
	local footY = rootPart.Position.Y - rootPart.Size.Y / 2 - humanoid.HipHeight
	-- the anime level up (2026-12-21, Combat.AnimeFX v2): a gold column, a ring, rising stars, a light; the authored
	-- LevelUpBurst below plays only while those sheets are not uploaded
	local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
	if AnimeFX.burst("LevelUp", CFrame.new(rootPart.Position.X, footY + 3, rootPart.Position.Z), nil, 8) > 0 then
		return
	end
	local burst = burstTemplate:Clone()
	burst.CFrame = CFrame.new(rootPart.Position.X, footY, rootPart.Position.Z) * TEMPLATE_ROTATION
	burst.Parent = Workspace

	-- Welded rather than anchored, so the ring follows a player who levels up mid-run. It is
	-- massless and non-colliding, so joining the character's assembly costs that assembly nothing.
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = burst
	weld.Part1 = rootPart
	weld.Parent = burst

	task.delay(EMIT_SECONDS, function()
		if not burst.Parent then
			return
		end
		for _, descendant in burst:GetDescendants() do
			if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") or descendant:IsA("Light") then
				descendant.Enabled = false
			end
		end
	end)

	-- Destroyed only once the last particle emitted at the cutoff has expired; destroying it at the
	-- cutoff would pop the tail of the burst out of existence.
	Debris:AddItem(burst, EMIT_SECONDS + MAX_PARTICLE_LIFETIME)
end

local function onLevelChanged(player: Player)
	local level = (player:GetAttribute("Level") :: number?) or 1
	local lastLevel = trackedLevels[player]

	if lastLevel and level > lastLevel then
		local character = player.Character
		if character then
			playBurst(character)
		end
	end

	trackedLevels[player] = level
end

local function onPlayerAdded(player: Player)
	trackedLevels[player] = (player:GetAttribute("Level") :: number?) or 1

	player:GetAttributeChangedSignal("Level"):Connect(function()
		onLevelChanged(player)
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

-- trackedLevels is keyed by Player, so without this the table holds a reference to every player who
-- has ever been in the server for the lifetime of the client.
Players.PlayerRemoving:Connect(function(player: Player)
	trackedLevels[player] = nil
end)

--!strict
-- The camera and the screen react to what happens to you (2026-12-17, the combat camera brief; replaces
-- CameraShakeClient). Every camera move goes through Combat.CameraFX, started here.
--   hits on you    Humanoid.HealthChanged (the signal CombatAudio's hurt sound plays on), from where the hit came from
--                  (Wanted.DeathCause notes it on your Humanoid: HitFrom, HitKind, HitAt): a kick away from it, harder for
--                  a big hit; red screen edges, that side strongest (the arrow pointing at it stays
--                  DamageDirectionIndicator's); a short blur on a very big hit (BIG_HIT of max health). A bleed tick only reddens the edges a little; a blast
--                  leaves the camera to its own cue (CameraFX.explosion).
--   low health     under CombatAudio.LOW_HEALTH the edges pulse slowly and the colour drains a little
--   staggered      your character ragdolled for a moment while alive (IsRagdolled: a parry, a heavy blow, a blast, a car):
--                  a slow, rolling wobble
--   cues           Combat.Remotes.CombatCue, the cue that plays the boom, the block and the parry: a blast by distance;
--                  a block or parry on your guard; your own swing bouncing off a guard
--   your feet      a jump, a landing by how fast you fell, a long fall slowly widening the view
-- The screen layer is one ScreenGui (DamageFX, behind the HUD, never takes input) updated only while something shows.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Combat = ReplicatedStorage:WaitForChild("Combat")
local AnimeFXv2 = require(Combat:WaitForChild("AnimeFX")) -- (2026-12-21: dust on landings, stars on a stagger, guard flashes)
local CameraFX = require(Combat:WaitForChild("CameraFX"))
local CombatAudio = require(Combat:WaitForChild("CombatAudio"))
local player = Players.LocalPlayer

CameraFX.start()

local HEAVY_HIT = 0.25 -- of max health in one hit: hurtHeavy
local BIG_HIT = 0.35 -- the blur
local HIT_FRESH = 1 -- s: a HitFrom older than this belongs to another hit
local NOTE_WAIT = 0.15 -- s a health drop waits for its note (it comes in the same frame)
local BLUR_GAP = 1.2 -- s between hit blurs (2026-12-17 evening: under heavy fire it pulsed on and off)
local BLAST_KINDS = { blast = true, carblast = true, wreck = true }

------------------------------------------------------------------------------------------------ the screen
local RED = Color3.fromRGB(190, 0, 10)
local gui = Instance.new("ScreenGui")
gui.Name = "DamageFX"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = -5
gui.Parent = player:WaitForChild("PlayerGui")

local edges: { [string]: Frame } = {}
local flash: { [string]: number } = { Left = 0, Right = 0, Top = 0, Bottom = 0 }
local function edge(name: string, size: UDim2, position: UDim2, anchor: Vector2, rotation: number)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = RED
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 1
	f.Size, f.Position, f.AnchorPoint = size, position, anchor
	local g = Instance.new("UIGradient")
	g.Rotation = rotation
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.55, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = f
	f.Parent = gui
	edges[name] = f
end
edge("Left", UDim2.fromScale(0.2, 1), UDim2.fromScale(0, 0), Vector2.zero, 0)
edge("Right", UDim2.fromScale(0.2, 1), UDim2.fromScale(1, 0), Vector2.new(1, 0), 180)
edge("Top", UDim2.fromScale(1, 0.24), UDim2.fromScale(0, 0), Vector2.zero, 90)
edge("Bottom", UDim2.fromScale(1, 0.24), UDim2.fromScale(0, 1), Vector2.new(0, 1), -90)

local low = 0 -- 0 above LOW_HEALTH, then 0.35 .. 1 as health runs out
local lowGrade = Instance.new("ColorCorrectionEffect")
lowGrade.Name = "CameraFXLowHealth"
lowGrade.Enabled = false
lowGrade.Parent = Lighting
local hitBlur = Instance.new("BlurEffect")
hitBlur.Name = "CameraFXHitBlur"
hitBlur.Size = 0
hitBlur.Enabled = false
hitBlur.Parent = Lighting

local updater: RBXScriptConnection? = nil
local function busy(): boolean
	if low > 0 then
		return true
	end
	for _, v in flash do
		if v > 0.002 then
			return true
		end
	end
	return false
end
local function update(dt: number)
	local now = os.clock()
	local pulse = if low > 0 then low * (0.3 + 0.16 * math.sin(now * math.pi * 2.2)) else 0
	for name, f in edges do
		flash[name] = math.max(0, flash[name] - dt * 1.6)
		f.BackgroundTransparency = 1 - math.clamp(math.max(flash[name], pulse), 0, 1)
	end
	if not busy() and updater then
		updater:Disconnect()
		updater = nil
		for _, f in edges do
			f.BackgroundTransparency = 1
		end
	end
end
local function wake()
	if not updater then
		updater = RunService.RenderStepped:Connect(update)
	end
end

local lastBlur = -math.huge
local function blur(strength: number)
	if os.clock() - lastBlur < BLUR_GAP then
		return
	end
	lastBlur = os.clock()
	hitBlur.Enabled = true
	hitBlur.Size = 6 + 8 * strength
	local tween = TweenService:Create(hitBlur, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = 0 })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			hitBlur.Enabled = false
		end
	end)
	tween:Play()
end

local function setLow(ratio: number, alive: boolean)
	local was = low
	low = if alive and ratio < CombatAudio.LOW_HEALTH then 0.35 + 0.65 * (1 - ratio / CombatAudio.LOW_HEALTH) else 0
	lowGrade.Enabled = low > 0
	lowGrade.Saturation = -0.4 * low
	if low > 0 and was == 0 then
		wake()
	end
end

------------------------------------------------------------------------------------------------ hits on you
local function hitInfo(humanoid: Humanoid): (Vector3?, string?)
	local at = humanoid:GetAttribute("HitAt")
	if type(at) ~= "number" or Workspace:GetServerTimeNow() - at > HIT_FRESH then
		return nil, nil
	end
	local from, kind = humanoid:GetAttribute("HitFrom"), humanoid:GetAttribute("HitKind")
	return (if typeof(from) == "Vector3" then from else nil), (if type(kind) == "string" then kind else nil)
end

local function hurt(humanoid: Humanoid, lost: number, from: Vector3?, kind: string?)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local share = lost / math.max(humanoid.MaxHealth, 1)
	-- the screen
	local level = math.clamp(0.3 + share * 2.4, 0.3, 0.95)
	if kind == "bleed" then
		level = math.min(level, 0.3)
	end
	local rel = if from then camera.CFrame:PointToObjectSpace(from) * Vector3.new(1, 0, 1) else Vector3.zero
	if rel.Magnitude > 1e-3 then
		local d = rel.Unit
		local toward = { Left = math.max(0, -d.X), Right = math.max(0, d.X), Top = math.max(0, -d.Z), Bottom = math.max(0, d.Z) }
		for name in flash do
			flash[name] = math.max(flash[name], level * (0.35 + 0.65 * toward[name]))
		end
	else
		for name in flash do
			flash[name] = math.max(flash[name], level * 0.7)
		end
	end
	if share >= BIG_HIT then
		blur(math.clamp((share - BIG_HIT) / 0.4, 0, 1))
	end
	wake()
	-- the camera (a bleed tick does not move it; a blast moved it by its own cue)
	if kind == "bleed" or (kind and BLAST_KINDS[kind]) then
		return
	end
	local source = from or (camera.CFrame.Position + camera.CFrame.LookVector * 5)
	if share >= HEAVY_HIT then
		CameraFX.play("hurtHeavy", { scale = math.clamp(share / 0.35, 0.8, 1.4), from = source })
	else
		CameraFX.play("hurt", { scale = math.clamp(share / 0.12, 0.5, 1.6), from = source })
	end
end

------------------------------------------------------------------------------------------------ your body
local bodyConnections: { RBXScriptConnection } = {}
local function unbind()
	for _, c in bodyConnections do
		c:Disconnect()
	end
	table.clear(bodyConnections)
end

local function bind(character: Model)
	unbind()
	CameraFX.reset()
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not (humanoid and root) or character.Parent == nil then
		return
	end
	-- (2026-12-21 later) a dust kick when you start sprinting, a skid of dust when you roll (removed for an hour and put
	-- back the same day, developer: "No, add that puff back"); the sprint wake and roll swirl are Combat.AnimeFX's own
	table.insert(bodyConnections, character:GetAttributeChangedSignal("IsSprinting"):Connect(function()
		if character:GetAttribute("IsSprinting") == true and humanoid.FloorMaterial ~= Enum.Material.Air then
			local feet = root.Position - Vector3.new(0, 2.8, 0)
			AnimeFXv2.burst("SprintKick", CFrame.lookAt(feet, feet - root.CFrame.LookVector), nil, 3)
		end
	end))
	table.insert(bodyConnections, root:GetAttributeChangedSignal("RollingUntil"):Connect(function()
		local feet = root.Position - Vector3.new(0, 2.8, 0)
		AnimeFXv2.burst("Skid", CFrame.new(feet), nil, 3)
	end))
	-- (2026-12-21, Combat.AnimeFX v2) the respawn: a white column and a ring at your feet
	task.delay(0.4, function()
		if root.Parent then
			AnimeFXv2.burst("Spawn", CFrame.new(root.Position - Vector3.new(0, 1.5, 0)), nil, 5)
		end
	end)
	local last = humanoid.Health
	setLow(last / math.max(humanoid.MaxHealth, 1), last > 0)
	-- The server notes a hit (HitAt...) just before the damage, but the health replicates first (measured: the same frame,
	-- 2 ms apart), so a drop with no new note waits for it; damage that never gets one goes on after NOTE_WAIT without
	-- a direction. A note already used is never reused for the next drop.
	local usedAt: unknown = humanoid:GetAttribute("HitAt")
	local pending: { lost: number }? = nil
	local function take(lost: number, noted: boolean)
		local from, kind = nil, nil
		if noted then
			from, kind = hitInfo(humanoid)
		end
		usedAt = humanoid:GetAttribute("HitAt")
		hurt(humanoid, lost, from, kind)
	end
	table.insert(bodyConnections, humanoid.HealthChanged:Connect(function(health)
		local lost = last - health
		last = health
		if lost > 0.5 then
			if humanoid:GetAttribute("HitAt") ~= usedAt and select(2, hitInfo(humanoid)) ~= nil then -- (a note always has a kind)
				take(lost, true)
			else
				local p = { lost = lost + (if pending then pending.lost else 0) }
				pending = p
				task.delay(NOTE_WAIT, function()
					if pending == p then
						pending = nil
						take(p.lost, false)
					end
				end)
			end
		end
		setLow(health / math.max(humanoid.MaxHealth, 1), health > 0)
	end))
	table.insert(bodyConnections, humanoid:GetAttributeChangedSignal("HitAt"):Connect(function()
		local p = pending
		if p then
			pending = nil
			take(p.lost, true)
		end
	end))
	table.insert(bodyConnections, humanoid.Died:Connect(function()
		CameraFX.reset()
		setLow(1, false)
	end))
	table.insert(bodyConnections, character:GetAttributeChangedSignal("IsRagdolled"):Connect(function()
		if character:GetAttribute("IsRagdolled") == true and humanoid.Health > 0 then
			CameraFX.play("stagger")
			AnimeFXv2.burst("Stun", CFrame.new(root.Position + Vector3.new(0, 2.6, 0)), nil, 3)
		end
	end))
	-- jumps, landings, long falls
	local falling: RBXScriptConnection? = nil
	local fastest, fallStart = 0, 0
	local function stopFall()
		if falling then
			falling:Disconnect()
			falling = nil
		end
		CameraFX.hold("fall")
	end
	table.insert(bodyConnections, humanoid.StateChanged:Connect(function(_, state)
		if state == Enum.HumanoidStateType.Freefall then
			fastest, fallStart = 0, os.clock()
			if not falling then
				falling = RunService.Heartbeat:Connect(function()
					fastest = math.max(fastest, -root.AssemblyLinearVelocity.Y)
					if os.clock() - fallStart > 0.6 and fastest > 70 then
						CameraFX.hold("fall", nil, math.clamp((fastest - 70) / 40, 0, 1) * 3)
					end
				end)
			end
			return
		end
		local speed = fastest
		stopFall()
		fastest = 0
		if state == Enum.HumanoidStateType.Jumping then
			CameraFX.play("jump")
		elseif state == Enum.HumanoidStateType.Landed and speed > 40 then
			CameraFX.play(if speed > 95 then "landHard" else "land", { scale = math.clamp((speed - 40) / 55, 0.15, 1.2) })
			-- (2026-12-21, Combat.AnimeFX v2) dust at the feet; a hard landing cracks the ground
			local feet = root.Position - Vector3.new(0, 2.8, 0)
			AnimeFXv2.burst(if speed > 95 then "LandHard" else "LandDust", CFrame.lookAt(feet, feet + Vector3.yAxis), nil,
				if speed > 95 then 7 else 4)
		end
	end))
	table.insert(bodyConnections, {
		Disconnect = stopFall,
	} :: any)
end

player.CharacterAdded:Connect(bind)
if player.Character then
	task.spawn(bind, player.Character)
end

------------------------------------------------------------------------------------------------ the shared cues
local cue = Combat:WaitForChild("Remotes"):WaitForChild("CombatCue") :: UnreliableRemoteEvent
cue.OnClientEvent:Connect(function(name: unknown, at: unknown, _extra: unknown, power: unknown)
	if typeof(at) ~= "Vector3" then
		return
	end
	if name == "explosion" then
		CameraFX.explosion(at, if type(power) == "number" then power else 1)
	elseif name == "block" or name == "parry" then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not (character and root) then
			return
		end
		local d = (root.Position - (at - Vector3.new(0, 1.5, 0))).Magnitude
		-- (2026-12-21) everyone near sees the guard take it: a hex shield for a block, a gold starburst for a parry
		AnimeFXv2.burst(if name == "parry" then "Parry" else "Block", CFrame.new(at), nil, if name == "parry" then 4 else 3.5)
		if d < 4.5 then
			CameraFX.play(name :: string, { models = { character } }) -- your guard took it
		elseif d < 10 and os.clock() - CameraFX.lastSwingAt < 0.7 then
			CameraFX.play("swingBlocked", { models = { character } }) -- your swing bounced off theirs
		end
	end
end)

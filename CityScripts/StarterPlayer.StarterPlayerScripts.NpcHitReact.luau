--!strict
-- NPC hits as each player sees and hears them (2026-12-02, developer: "have them have impacts on hits just like OBT";
-- picker "Hit sparks and dust, no blood" and "Add more SFX on top"). The body's kick (OBT's joint springs) runs on the
-- server, in Enemy.Scripts.HitReaction, which also sends each hit here (Enemy.NpcHit: model, part hit, shot direction,
-- tier 0 flinch / 1 stagger / 2 knockdown, point, melee): sparks and a puff of dust at the point (no blood), a body thud
-- and a grunt now and then, within RANGE of the camera. No thud on a melee hit (2026-12-03, developer: "There's liek this
-- loud shotgun like sound when I hit civilians"; picker "One clean weapon hit"): the weapon's own Hit sound is the
-- impact there (Blaster.Effects.impactEffect), and the thud 60 ms after it doubled it into a blast.
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NpcHit = ReplicatedStorage:WaitForChild("Enemy"):WaitForChild("NpcHit") :: RemoteEvent

local RANGE = 150
local SOUNDS = {
	thud = HouseSounds.BodyHit, -- (was Pro Sound Effects "Boxing Hits 9" (body impact))
	-- the grunts: four of the gang voices (VoiceStudio, the sound overhaul), one at random
	grunts = { HouseSounds.Grunt1, HouseSounds.Grunt2, HouseSounds.Grunt3, HouseSounds.Grunt4 },
}
local GRUNT_EVERY = 1.3

local lastGrunt: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

-- reused effect attachment (sparks + dust), as OBT's crash effects
local fx: Attachment? = nil
local function effects(): Attachment
	if fx and fx.Parent then
		return fx
	end
	local a = Instance.new("Attachment")
	a.Name = "NpcHitFx"
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 230, 150), Color3.fromRGB(255, 140, 40))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(0.12, 0.28)
	sparks.Speed = NumberRange.new(14, 30)
	sparks.SpreadAngle = Vector2.new(55, 55)
	sparks.Acceleration = Vector3.new(0, -40, 0)
	sparks.Drag = 3
	sparks.Enabled = false
	sparks.Parent = a
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "Dust"
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(200, 190, 175))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.2) })
	dust.Lifetime = NumberRange.new(0.35, 0.7)
	dust.Speed = NumberRange.new(1.5, 4)
	dust.SpreadAngle = Vector2.new(40, 40)
	dust.Enabled = false
	dust.Parent = a
	a.Parent = workspace.Terrain
	fx = a
	return a
end

local function sound(id: string, at: Vector3, volume: number)
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = 0.92 + math.random() * 0.16
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 120
	s.Parent = a
	s:Play()
	Debris:AddItem(a, 3)
end

NpcHit.OnClientEvent:Connect(function(model: Model, partName: string, dir: Vector3, tier: number, point: Vector3, melee: boolean?)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or typeof(dir) ~= "Vector3" then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local camera = workspace.CurrentCamera
	if not root or (camera.CFrame.Position - root.Position).Magnitude > RANGE then
		return
	end
	local t = if type(tier) == "number" then math.clamp(math.floor(tier), 0, 2) else 0
	local at = if typeof(point) == "Vector3" then point else root.Position

	-- sparks, dust, thud, a grunt now and then
	local a = effects()
	local away = -dir
	a.WorldCFrame = CFrame.lookAt(at, at + away) * CFrame.Angles(-math.pi / 2, 0, 0) -- emit back toward the shooter
	-- (half on a touch screen: 2026-12-17 night, picker "Lower effects on phones")
	local k = if game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch then 0.5 else 1
	;(a:FindFirstChild("Sparks") :: ParticleEmitter):Emit(math.ceil((6 + t * 5) * k))
	;(a:FindFirstChild("Dust") :: ParticleEmitter):Emit(math.ceil((3 + t * 2) * k))
	if melee ~= true then
		sound(SOUNDS.thud, at, 0.6 + 0.2 * t) -- (0.45 + 0.2 t until 2026-12-12: the thud now carries a punch layer, "a stronger feedback")
	end
	local now = os.clock()
	if (t >= 1 or math.random() < 0.45) and now - (lastGrunt[model] or -math.huge) >= GRUNT_EVERY then
		lastGrunt[model] = now
		sound(SOUNDS.grunts[math.random(4)], root.Position + Vector3.yAxis * 1.5, 0.55)
	end
end)

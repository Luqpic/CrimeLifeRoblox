--!strict
-- Finishers as this player sees them (2026-12-02, developer: "When you are about to finish the enemy, I suggest put a
-- overheadGUI on top of them that says finish them that hovers (use our design rules) ... put some dazed particles around
-- them" and "ensure to add the finishing hit VFX on top of the animation"; picker: seen by all). Server side:
-- ServerScriptService.Enemy.Scripts.Finishers.
--   overhead  every wounded enemy (Wounded, not TakenDown) within SHOW_RANGE: a red kit pill FINISH THEM 16 px over its
--             nameplate (the nameplate's own anchor, as the police callouts: Head, 2.1 studs up), bobbing, and three
--             stars circling its head
--   impact    Combat.Remotes.FinishFx("Impact", model, heavy, soundId, finisher): at the enemy's head a flash, sparks,
--             dust, a shockwave and the weapon's own hit sound, bigger on the last blow; the camera kicks for the
--             finisher and shakes by distance for anyone near
--   camera    FinishFx("Begin", model, seconds), to the finisher only: a side-on camera pushing in slowly with the
--             cinematic bars, every other GUI off the screen, then a glide back to the player's own view
--   blows     FinishFx("Blows", model, finisher, use, times, soundId) (2026-12-05 late, developer: "sounds doesn't sync
--             with finishers"): each blow (the impact above) plays when THIS screen's copy of the finisher's clip (the
--             Combat.Clips use, on his Animator) reaches its time; the clip can start late here (loading, the network),
--             so a timer from the server ran ahead of it. Without the clip in 1 s, by the clock. The finisher clips are
--             preloaded at join.
--   move      (2026-12-08, it replaced blows) FinishFx("Move", model, finisher, key, hitSound, swingSound): the move's
--             sound cues, blow VFX and, on the finisher's screen, its name stamp, each on its frame of this screen's
--             copy of the clip (Combat.FinisherMoves: thirteen moves and six on the ground)
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ENEMY_TAG = require(ReplicatedStorage:WaitForChild("Enemy"):WaitForChild("Constants")).ENEMY_TAG
local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
-- each blow moves the camera through Combat.CameraFX (2026-12-17; was UI.CameraShake): yours with a hit-stop on both
-- bodies, others' near you by distance
local CameraFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CameraFX"))
local CinematicBars = require(UI:WaitForChild("CinematicBars"))
local fxRemote = ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Remotes"):WaitForChild("FinishFx") :: RemoteEvent
local Clips = require(ReplicatedStorage.Combat:WaitForChild("Clips")) :: any
local FinisherMoves = require(ReplicatedStorage.Combat:WaitForChild("FinisherMoves")) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SHOW_RANGE = 60
local SHAKE_RANGE = 45
local STAR = Kit.PIECES.StarOn.id
local PARTICLES = "rbxasset://textures/particles/"

------------------------------------------------------------------------------------------------ overhead and stars
type Marks = { pill: BillboardGui, stars: BillboardGui, starImages: { ImageLabel } }
local marks: { [Model]: Marks } = {}

local function makeMarks(head: BasePart): Marks
	-- The pill: a 160 px gui centred on the nameplate's anchor (EnemyGUI: 170 x 40 px, so its top is 60 px down), the
	-- 36 px pill hovering between 6 and 12 px down: 12 to 18 px clear of the nameplate at any distance (the police
	-- callouts' layout).
	local pill = Instance.new("BillboardGui")
	pill.Name = "FinishThem"
	pill.Adornee = head
	pill.Size = UDim2.fromOffset(240, 160)
	pill.StudsOffsetWorldSpace = Vector3.new(0, 2.1, 0) -- (world space: straight above the head from any camera angle; a StudsOffset leans with the camera, 2026-12-10)
	pill.AlwaysOnTop = false -- (as the nameplate: an always-on-top billboard was never drawn in the screen captures)
	pill.MaxDistance = SHOW_RANGE
	pill.LightInfluence = 0
	pill.ResetOnSpawn = false
	pill:SetAttribute("OverheadGlued", true) -- grows and shrinks with the nameplate under it (OverheadFixedSize)
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.new(0.5, 0, 0, 30)
	holder.Size = UDim2.new(1, 0, 0, 48)
	holder.Parent = pill
	local label = Instance.new("TextLabel")
	label.Name = "Line"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, 36)
	label.BackgroundColor3 = Color3.fromRGB(170, 30, 40)
	label.Text = "FINISH THEM"
	label.TextSize = 20
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = holder
	local pad = Instance.new("UIPadding")
	pad.Name = "KitPad"
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
	pad.Parent = label
	-- the pop and the hover move the label inside the holder: the holder's own scale is the glue
	local pop = Instance.new("UIScale")
	pop.Name = "Pop"
	pop.Scale = 0.6
	pop.Parent = label
	pcall(Kit.skin, label, "PillRed", { always = true })
	pcall(Kit.text, label)
	pill.Parent = playerGui
	TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	-- the hover: 6 px up and back (the pill's centre between 24 and 30 px down)
	TweenService:Create(label, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		Position = UDim2.new(0.5, 0, 0.5, -6),
	}):Play()

	-- The stars: a ring around the crown, in studs (they shrink with distance like the head)
	local stars = Instance.new("BillboardGui")
	stars.Name = "DazedStars"
	stars.Adornee = head
	stars.Size = UDim2.fromScale(3, 1.2)
	stars.StudsOffsetWorldSpace = Vector3.new(0, 0.95, 0) -- (world space: straight above the head from any camera angle; a StudsOffset leans with the camera, 2026-12-10)
	stars.MaxDistance = SHOW_RANGE
	stars.LightInfluence = 0
	stars.ResetOnSpawn = false
	stars:SetAttribute("OverheadStuds", true) -- pictures only: the engine scales a stud size with the head
	local images = {}
	for i = 1, 3 do
		local star = Instance.new("ImageLabel")
		star.Name = "Star" .. i
		star.BackgroundTransparency = 1
		star.Image = STAR
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Size = UDim2.fromScale(0.16, 0.4)
		star.ScaleType = Enum.ScaleType.Fit
		star.Parent = stars
		table.insert(images, star)
	end
	stars.Parent = playerGui
	return { pill = pill, stars = stars, starImages = images }
end

local function dropMarks(model: Model)
	local m = marks[model]
	if m then
		marks[model] = nil
		m.pill:Destroy()
		m.stars:Destroy()
	end
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, m in marks do
		for i, star in m.starImages do
			local a = t * 3.4 + (i - 1) * 2 * math.pi / 3
			local front = math.sin(a) -- toward the camera: bigger and solid; behind: smaller and faded
			star.Position = UDim2.fromScale(0.5 + 0.36 * math.cos(a), 0.5 + 0.2 * front)
			star.Size = UDim2.fromScale(0.13 + 0.04 * front, 0.32 + 0.1 * front)
			star.ImageTransparency = 0.2 - 0.2 * front
			star.ZIndex = if front > 0 then 2 else 1
			star.Rotation = (t * 160 + i * 40) % 360
		end
	end
end)

task.spawn(function()
	while true do
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		local seen: { [Model]: boolean } = {}
		for _, model in CollectionService:GetTagged(ENEMY_TAG) do
			if model:IsA("Model") and model:GetAttribute("Wounded") == true and model:GetAttribute("TakenDown") ~= true
				and model:GetAttribute("Faction") ~= "Crew" then -- (no finisher mark over a player's crew, 2026-12-06)
				local head = model:FindFirstChild("Head") :: BasePart?
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				if head and humanoid and humanoid.Health > 0 and (head.Position - eye).Magnitude <= SHOW_RANGE then
					seen[model] = true
					if not marks[model] then
						marks[model] = makeMarks(head)
					end
				end
			end
		end
		for model in marks do
			if not seen[model] then
				dropMarks(model)
			end
		end
		task.wait(0.15)
	end
end)

------------------------------------------------------------------------------------------------ impact
local function burst(parent: Attachment, props: { [string]: any }, count: number)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	e:Emit(count)
end

local function sound(id: string, parent: Instance, volume: number, speed: number)
	if id == "" then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = 120
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 4)
end

-- (2026-12-21 evening; picker "Each move its own effect") the move's own blow recipe (Combat.AnimeFX.FINISHER by name) on
-- the i-th blow; the killing blow adds FinisherKill and an impact frame on the finisher's screen
local function moveFx(model: Model, moveName: string, i: number, last: boolean, finisher: Player?, onBack: boolean?)
	local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
	local spec = AnimeFX.FINISHER[moveName]
	local part = model:FindFirstChild(if onBack then "UpperTorso" else "Head") :: BasePart?
	local cam = workspace.CurrentCamera
	if not (spec and part and cam) then
		return
	end
	local face = CFrame.lookAt(part.Position, cam.CFrame.Position)
	local recipe = (spec.blows and spec.blows[i]) or spec.blow
	if recipe then
		AnimeFX.burst(recipe, face, nil, if last then 6 else 4.5)
	end
	if last then
		AnimeFX.burst("FinisherKill", face, nil, 6)
		if finisher == player then
			AnimeFX.impactFrame()
		end
	end
end

local function impact(model: Model, heavy: boolean, soundId: string, finisher: Player?, onBack: boolean?)
	-- (a stomp lands on the back: the torso; every other finisher's blows on the crown)
	local head = model:FindFirstChild(if onBack then "UpperTorso" else "Head") :: BasePart?
	if not head then
		return
	end
	local k = if heavy then 1.45 else 1
	local at = Instance.new("Attachment")
	at.Name = "FinishHit"
	at.Position = if onBack then Vector3.zero else Vector3.new(0, 0.45, 0)
	at.Parent = head
	-- the anime blow (2026-12-21, Combat.AnimeFX v2): a stomp slams the ground, a heavy blow is the big pow with a ring and
	-- a crack, a light one the pow; the 2026-12-02 bursts below play only while those sheets are not uploaded
	local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
	local animeName = if onBack then "GroundSlam" elseif heavy then "HeavyHit" else "BluntHit"
	local cam = workspace.CurrentCamera
	local face = if cam then CFrame.lookAt(at.WorldPosition, cam.CFrame.Position) else CFrame.new(at.WorldPosition)
	if AnimeFX.burst(animeName, face, nil, if heavy then 6 else 4.5) > 0 then
		Debris:AddItem(at, 2)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 225, 180)
		light.Brightness = 5 * k
		light.Range = 12 * k
		light.Parent = at
		TweenService:Create(light, TweenInfo.new(0.35), { Brightness = 0 }):Play()
		sound(soundId, head, if heavy then 1.2 else 1, if heavy then 0.95 else 1) -- (the same hit as the fallback's)
		return
	end
	burst(at, { -- the flash
		Texture = PARTICLES .. "explosion01_core_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 244, 220)),
		LightEmission = 1,
		Brightness = 3,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6 * k), NumberSequenceKeypoint.new(1, 3.2 * k) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.12),
		Speed = NumberRange.new(0),
	}, 1)
	burst(at, { -- the shockwave
		Texture = PARTICLES .. "explosion01_shockwave_main.dds",
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		LightEmission = 0.7,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 6.5 * k) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.3),
		Speed = NumberRange.new(0),
	}, 1)
	burst(at, { -- sparks: a quick upward spray off the crown that falls away (not a cloud hanging in the air)
		Texture = PARTICLES .. "sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 250, 235), Color3.fromRGB(255, 175, 70)),
		LightEmission = 1,
		Brightness = 2,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3 * k), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.12, 0.28),
		Speed = NumberRange.new(20, 36),
		SpreadAngle = Vector2.new(70, 70),
		Drag = 1.5,
		Acceleration = Vector3.new(0, -60, 0),
	}, math.floor(14 * k))
	burst(at, { -- dust
		Texture = PARTICLES .. "smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(160, 150, 135)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.4 * k) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 4,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60),
	}, math.floor(8 * k))
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 225, 180)
	light.Brightness = 5 * k
	light.Range = 10 * k
	light.Parent = at
	TweenService:Create(light, TweenInfo.new(0.22), { Brightness = 0 }):Play()
	-- the weapon's own hit, a touch louder on the last blow. (It was slowed and doubled an octave lower, which made the
	-- killing blow a crash; developer, 2026-12-03: "There's a weird crash sound when you kill teh enemies, I suggest just
	-- use a normal death sound". The body's death grunt is Enemy.Scripts.DeathGrunt.)
	sound(soundId, head, if heavy then 1.2 else 1, if heavy then 0.95 else 1)
	Debris:AddItem(at, 2)

	if finisher == player then
		-- (the stomp's heel: a hard kick, picker "Low at their face")
		CameraFX.play(if onBack then "finisherStomp" elseif heavy then "finisherHeavy" else "finisher",
			{ models = { model, player.Character } })
	else
		CameraFX.near("finisherNear", head.Position, SHAKE_RANGE, { scale = if heavy then 1.6 else 1 })
	end
end

------------------------------------------------------------------------------------------------ the name stamp
-- (2026-12-08, picker extra "Move name stamp"): the move's name slammed onto the finisher's own screen on the last blow,
-- tilted, a FINISHER tag over it, scaled to the screen (phones first: a third of the way down, clear of the thumbstick
-- and the buttons, the text bounded); then it fades. Its own ScreenGui, kept through the cinematic's hideOthers.
local STAMP_GUI = "FinisherStamp"
local STAMP_GOLD = Color3.fromRGB(255, 206, 64)

local function stampLabel(parent: Instance, text: string, y: number, height: number, color: Color3, max: number, stroke: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0, y)
	label.Size = UDim2.fromScale(1, height)
	label.FontFace = Font.new(Kit.FONT)
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = parent
	local bound = Instance.new("UITextSizeConstraint")
	bound.MaxTextSize = max
	bound.MinTextSize = Kit.MIN_TEXT
	bound.Parent = label
	local outline = Instance.new("UIStroke")
	outline.Color = Kit.OUTLINE
	outline.Thickness = stroke
	outline.LineJoinMode = Enum.LineJoinMode.Round
	outline.Parent = label
	return label
end

local function stamp(name: string)
	pcall(function()
		require(ReplicatedStorage.UI.Sounds).play("FinisherStamp") -- (house sound, 2026-12-09)
	end)
	local old = playerGui:FindFirstChild(STAMP_GUI)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = STAMP_GUI
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	local holder = Instance.new("Frame")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.3)
	holder.Size = UDim2.fromScale(0.86, 0.2)
	holder.BackgroundTransparency = 1
	holder.Rotation = -5
	holder.Parent = gui
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(760, 170)
	cap.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Scale = 1.8
	scale.Parent = holder
	local tag = stampLabel(holder, "FINISHER", 0, 0.28, STAMP_GOLD, 30, 2)
	local title = stampLabel(holder, name, 0.26, 0.74, Color3.new(1, 1, 1), 86, 4)
	gui.Parent = playerGui
	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.6, function()
		local fade = TweenInfo.new(0.35)
		for _, label in { tag, title } do
			TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
			TweenService:Create(label:FindFirstChildOfClass("UIStroke") :: UIStroke, fade, { Transparency = 1 }):Play()
		end
		TweenService:Create(scale, fade, { Scale = 0.9 }):Play()
		Debris:AddItem(gui, 0.4)
	end)
end

------------------------------------------------------------------------------------------------ camera
local CAMERA_STEP = "FinisherCamera"
local shot: { model: Model, started: number, length: number, side: number, reach: number, stomp: boolean?, dir: Vector3?,
	mid: Vector3? }? = nil

-- Nothing in the way of the camera, people included (a thug beside you filled half the shot): a 1.2 stud sphere swept
-- from the pair to the eye.
local function clear(from: Vector3, to: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	if player.Character then
		table.insert(ignore, player.Character)
	end
	if shot then
		table.insert(ignore, shot.model)
	end
	params.FilterDescendantsInstances = ignore
	return workspace:Spherecast(from, 1.2, to - from, params) == nil
end

-- The stomp (2026-12-05, developer: "more close up and the camera faces the face of the person getting stomped"; picker
-- "Low at their face"): on the ground in front of the face, a little to the side, looking along the body up at the
-- foot coming down, pushing in over the stomp.
local function stompGoal(s: { model: Model, started: number, length: number, side: number }, root: BasePart): CFrame?
	local head = s.model:FindFirstChild("Head") :: BasePart?
	local lower = s.model:FindFirstChild("LowerTorso") :: BasePart?
	if not (head and lower) then
		return nil
	end
	local along = Vector3.new(head.Position.X - lower.Position.X, 0, head.Position.Z - lower.Position.Z)
	if along.Magnitude < 0.2 then
		return nil
	end
	along = along.Unit
	local right = along:Cross(Vector3.yAxis) * s.side
	local t = math.clamp((os.clock() - s.started) / s.length, 0, 1)
	-- (just under the eyes, so the face shows, not the top of the head; never into the floor)
	local eye = head.Position + along * (2.9 - 1.0 * t) + right * 0.7 - Vector3.new(0, 0.2, 0)
	local floorParams = RaycastParams.new()
	floorParams.FilterType = Enum.RaycastFilterType.Exclude
	floorParams.FilterDescendantsInstances = { s.model, root.Parent :: Instance }
	local floor = workspace:Raycast(eye + Vector3.new(0, 2, 0), Vector3.new(0, -6, 0), floorParams)
	if floor and eye.Y < floor.Position.Y + 0.4 then
		eye = Vector3.new(eye.X, floor.Position.Y + 0.4, eye.Z)
	end
	return CFrame.lookAt(eye, head.Position:Lerp(root.Position + Vector3.new(0, 1, 0), 0.4))
end

-- Side on to the pair, a little behind the player, pushing in over the move. The line between the two and its middle are
-- the pair's marks when the move began (s.dir, s.mid; 2026-12-19, developer: "When I am in first person and do a
-- finisher, my player is facing teh camera"): the killing blow throws the body away and the middle ran after it, so
-- the camera swung round in front of the player (measured: facing it 0.29 to 0.99 from 2.6 to 4.5 s).
local function goal(): CFrame?
	local s = shot
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local enemyRoot = s and s.model.PrimaryPart
	if not (s and root and (enemyRoot or s.dir)) then
		return nil
	end
	if s.stomp then
		local g = stompGoal(s, root)
		if g then
			return g
		end
	end
	local dir, mid = s.dir, s.mid
	if not (dir and mid) then
		local flat = (enemyRoot :: BasePart).Position - root.Position
		flat = Vector3.new(flat.X, 0, flat.Z)
		if flat.Magnitude < 0.1 then
			return nil
		end
		dir, mid = flat.Unit, (root.Position + (enemyRoot :: BasePart).Position) / 2
	end
	local right = dir:Cross(Vector3.yAxis) * s.side
	local t = math.clamp((os.clock() - s.started) / s.length, 0, 1)
	local eye = mid + (right * (9.5 - 2 * t) - dir * 1.4) * s.reach + Vector3.new(0, 2.3 - 0.5 * t, 0)
	return CFrame.lookAt(eye, mid + Vector3.new(0, 1.2, 0))
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	local g = goal()
	if not (camera and g) then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = camera.CFrame:Lerp(g, 1 - math.exp(-7 * dt))
end

local function endShot(model: Model)
	if not shot or shot.model ~= model then
		return
	end
	shot = nil
	RunService:UnbindFromRenderStep(CAMERA_STEP)
	CinematicBars.set("Finisher", false)
	CinematicBars.hideOthers("Finisher", false)
	local camera = workspace.CurrentCamera
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if camera and head and root then
		local look = root.CFrame.LookVector
		local back = CFrame.lookAt(head.Position - look * 8 + Vector3.new(0, 2, 0), head.Position + look * 10)
		TweenService:Create(camera, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = back }):Play()
		task.wait(0.35)
	end
	if shot == nil and camera then
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

local function begin(model: Model, seconds: number, stomp: boolean?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local enemyRoot = model.PrimaryPart
	if not (root and enemyRoot) then
		return
	end
	do -- (2026-12-21 evening) the finisher starts: a charge and ring on you, focus lines round the screen
		local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
		AnimeFX.burst("FinisherStart", CFrame.new(root.Position), nil, 6)
		AnimeFX.focusLines(0.7, Color3.new(1, 1, 1))
	end
	-- the player's weapon side if the view is clear there, else the other side, else closer in
	local mid = (root.Position + enemyRoot.Position) / 2 + Vector3.new(0, 1.2, 0)
	local s: any = { model = model, started = os.clock(), length = seconds, side = 1, reach = 1 }
	shot = s
	local flat = (enemyRoot.Position - root.Position) * Vector3.new(1, 0, 1)
	if flat.Magnitude >= 0.1 then
		s.dir, s.mid = flat.Unit, (root.Position + enemyRoot.Position) / 2 -- (the marks: see goal)
	end
	for _, try in { { 1, 1 }, { -1, 1 }, { 1, 0.7 }, { -1, 0.7 }, { 1, 0.5 } } do
		s.side, s.reach = try[1], try[2]
		local g = goal()
		if g and clear(mid, g.Position) then
			break
		end
	end
	local camera = workspace.CurrentCamera
	if stomp then
		-- the face shot if the ground in front of the face is clear (either side), else the side shot above
		local head = model:FindFirstChild("Head") :: BasePart?
		s.stomp = true
		local ok = false
		for _, side in { 1, -1 } do
			s.side = side
			local g = stompGoal(s, root)
			if g and head and clear(head.Position, g.Position) then
				ok = true
				break
			end
		end
		s.stomp = ok
		local g = if ok then goal() else nil
		if camera and g then
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = g -- (a cut: a glide down to the floor read as the camera falling)
		end
	end
	CinematicBars.set("Finisher", true)
	CinematicBars.hideOthers("Finisher", true, { [STAMP_GUI] = true })
	RunService:BindToRenderStep(CAMERA_STEP, Enum.RenderPriority.Camera.Value + 1, step) -- (the shake adds on at +2)
	task.delay(seconds, endShot, model)
end

------------------------------------------------------------------------------------------------ the move, in sync
-- FinishFx("Move", model, finisher, key, hitSound, swingSound) (2026-12-08; "Blows" until then): every sound cue, blow
-- VFX and the stamp of the move (Combat.FinisherMoves; key: a move's number or a GROUND key) when THIS screen's copy of the
-- finisher's clip (on his Animator) reaches its frame. The clip can start late here (loading, the network): a timer from the server ran ahead of it (2026-12-05).
-- Without the clip in SEARCH s, by the clock (a sound then late by more than LATE s is skipped, not bunched up with
-- the next). "hit" and "swing" cues are the weapon's own sounds (a punch and a whoosh if it
-- has none).
local FALLBACK = { hit = HouseSounds.BodyHit, swing = HouseSounds.Whoosh }
local SEARCH, LATE = 0.3, 0.2

-- a cue's sound: a house sound by name (the finishers' own set since the sound overhaul, 2026-12-09: FinPunch1,
-- FinBoom1, ...), a bare asset number, or a full id
local function asset(id: string): string
	return (HouseSounds :: any)[id] or (if string.match(id, "^%d+$") then "rbxassetid://" .. id else id)
end

local function playMove(model: Model, finisher: Player?, key: any, hitId: string, swingId: string, actor: Model?)
	local move = FinisherMoves.get(key)
	local use = FinisherMoves.use(key)
	if not (move and use) then
		return
	end
	local id = Clips.id(use)
	local received = os.clock()
	-- (a crew member's finisher, 2026-12-09 afternoon: `actor` is its model, the clip is on its Animator)
	local character = (finisher and finisher.Character) or actor
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local track: AnimationTrack? = nil
	while not track and os.clock() - received < SEARCH do
		if animator and id then
			for _, t in animator:GetPlayingAnimationTracks() do
				-- (loaded only: a clip that never loads here sits at 0 s, and the clock takes over)
				if t.Animation and t.Animation.AnimationId == id and t.Length > 0 then
					track = t
					break
				end
			end
		end
		if not track then
			RunService.Heartbeat:Wait()
		end
	end
	local stomp = FinisherMoves.isGround(key) -- (on the back: the torso)
	local last = move.impacts[#move.impacts]
	local events: { { any } } = {}
	for _, cue in move.cues do
		table.insert(events, { cue[1], "cue", cue })
	end
	for i, frame in move.impacts do
		table.insert(events, { frame, "impact", i == #move.impacts, i })
	end
	if finisher == player then
		table.insert(events, { last, "stamp" })
	end
	table.sort(events, function(a, b)
		return a[1] < b[1]
	end)
	local tokens = { hit = if hitId ~= "" then hitId else FALLBACK.hit, swing = if swingId ~= "" then swingId else FALLBACK.swing }
	for _, event in events do
		local frame = event[1]
		local late = false
		if track then
			while track.IsPlaying and track.TimePosition * FinisherMoves.FPS < frame do
				RunService.Heartbeat:Wait()
			end
			if not track.IsPlaying then
				return -- (stopped early: the finisher died or left)
			end
		else
			local left = FinisherMoves.at(move, frame) - (os.clock() - received)
			if left > 0 then
				task.wait(left)
			end
			late = left < -LATE
		end
		if not model.Parent then
			return
		end
		if event[2] == "cue" then
			local cue = event[3]
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local at = if cue[5] == "player" and root then root
				else model:FindFirstChild(if stomp then "UpperTorso" else "Head") or model.PrimaryPart
			if at and not late then
				sound(asset(tokens[cue[2]] or cue[2]), at, cue[3], cue[4])
			end
		elseif event[2] == "impact" then
			impact(model, event[3], "", finisher, stomp)
			moveFx(model, move.name, event[4], event[3], finisher, stomp)
		else
			stamp(move.name)
		end
	end
end

-- the finisher clips and their sounds loaded before they are first needed (one loaded late started late on this screen)
task.spawn(function()
	local list: { any } = {}
	local uses = { "Crawl", "GetUpFront", table.unpack(FinisherMoves.GROUND_KEYS) }
	for n in FinisherMoves.MOVES do
		table.insert(uses, "Finish" .. n)
		table.insert(uses, "Finished" .. n)
	end
	for _, use in uses do
		local id = Clips.id(use)
		if id then
			local a = Instance.new("Animation")
			a.AnimationId = id
			table.insert(list, a)
		end
	end
	local seen = {}
	local moves = table.clone(FinisherMoves.MOVES)
	for _, move in FinisherMoves.GROUND do
		table.insert(moves, move)
	end
	for _, move in moves do
		for _, cue in move.cues do
			if not seen[cue[2]] and cue[2] ~= "hit" and cue[2] ~= "swing" then
				seen[cue[2]] = true
				local s = Instance.new("Sound") -- (as Sounds: a bare id string preloads as an image and fails)
				s.SoundId = asset(cue[2])
				table.insert(list, s)
			end
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end)

fxRemote.OnClientEvent:Connect(function(kind: unknown, model: unknown, a: unknown, b: unknown, c: unknown, d: unknown)
	if kind == "Reward" and type(a) == "number" and type(b) == "number" then
		-- the close kill's reward (2026-12-02): what came back, on a notification card (the body may be gone already)
		local parts = {}
		if a > 0 then
			table.insert(parts, string.format("+%d health", a))
		end
		if b > 0 then
			table.insert(parts, if b == 1 then "magazine refilled" else "magazines refilled")
		end
		if #parts > 0 then
			local Notifications = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController")) :: any
			Notifications.show(table.concat(parts, ", "), if c == "Takedown" then "TAKEDOWN" else "FINISHER")
		end
		return
	end
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	if kind == "Move" then
		local finisher = if typeof(a) == "Instance" and a:IsA("Player") then a else nil
		local actor = if typeof(a) == "Instance" and a:IsA("Model") then a else nil -- (a crew member, 2026-12-09)
		task.spawn(playMove, model, finisher, b, if type(c) == "string" then c else "", if type(d) == "string" then d else "", actor)
	elseif kind == "Impact" then
		impact(model, a == true, if type(b) == "string" then b else "", if typeof(c) == "Instance" and c:IsA("Player") then c else nil)
	elseif kind == "Begin" and type(a) == "number" and a > 0 and a < 10 then
		begin(model, a, FinisherMoves.isGround(b))
	end
end)

player.CharacterAdded:Connect(function()
	if shot then
		endShot(shot.model)
	end
end)

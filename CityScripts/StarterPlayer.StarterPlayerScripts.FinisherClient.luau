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
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ENEMY_TAG = require(ReplicatedStorage:WaitForChild("Enemy"):WaitForChild("Constants")).ENEMY_TAG
local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local CameraShake = require(UI:WaitForChild("CameraShake"))
local CinematicBars = require(UI:WaitForChild("CinematicBars"))
local fxRemote = ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Remotes"):WaitForChild("FinishFx") :: RemoteEvent
local Clips = require(ReplicatedStorage.Combat:WaitForChild("Clips")) :: any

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
	pill.StudsOffset = Vector3.new(0, 2.1, 0)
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
	stars.StudsOffset = Vector3.new(0, 0.95, 0)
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
		CameraShake.shake(if onBack then 1.8 elseif heavy then 1.2 else 0.75, if onBack then 0.5 elseif heavy then 0.45 else 0.3)
	else
		local camera = workspace.CurrentCamera
		local d = if camera then (camera.CFrame.Position - head.Position).Magnitude else math.huge
		if d < SHAKE_RANGE then
			CameraShake.shake((if heavy then 0.6 else 0.35) * (1 - d / SHAKE_RANGE) + 0.05, 0.3)
		end
	end
end

------------------------------------------------------------------------------------------------ camera
local CAMERA_STEP = "FinisherCamera"
local shot: { model: Model, started: number, length: number, side: number, reach: number, stomp: boolean? }? = nil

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

-- Side on to the pair, a little behind the player, pushing in over the move.
local function goal(): CFrame?
	local s = shot
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local enemyRoot = s and s.model.PrimaryPart
	if not (s and root and enemyRoot) then
		return nil
	end
	if s.stomp then
		local g = stompGoal(s, root)
		if g then
			return g
		end
	end
	local flat = enemyRoot.Position - root.Position
	flat = Vector3.new(flat.X, 0, flat.Z)
	if flat.Magnitude < 0.1 then
		return nil
	end
	local dir = flat.Unit
	local right = dir:Cross(Vector3.yAxis) * s.side
	local mid = (root.Position + enemyRoot.Position) / 2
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
	-- the player's weapon side if the view is clear there, else the other side, else closer in
	local mid = (root.Position + enemyRoot.Position) / 2 + Vector3.new(0, 1.2, 0)
	local s = { model = model, started = os.clock(), length = seconds, side = 1, reach = 1 }
	shot = s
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
	CinematicBars.hideOthers("Finisher", true)
	RunService:BindToRenderStep(CAMERA_STEP, Enum.RenderPriority.Camera.Value + 1, step) -- (the shake adds on at +2)
	task.delay(seconds, endShot, model)
end

------------------------------------------------------------------------------------------------ blows in sync
local function blows(model: Model, finisher: Player?, use: string, times: { number }, soundId: string)
	local id = Clips.id(use)
	local received = os.clock()
	local character = finisher and finisher.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local track: AnimationTrack? = nil
	while not track and os.clock() - received < 1 do
		if animator and id then
			for _, t in animator:GetPlayingAnimationTracks() do
				if t.Animation and t.Animation.AnimationId == id then
					track = t
					break
				end
			end
		end
		if not track then
			RunService.Heartbeat:Wait()
		end
	end
	for i, at in times do
		if track then
			while track.IsPlaying and track.TimePosition < at do
				RunService.Heartbeat:Wait()
			end
		else
			local left = at - (os.clock() - received)
			if left > 0 then
				task.wait(left)
			end
		end
		if model.Parent then
			impact(model, i == #times, soundId, finisher, use == "Stomp")
		end
	end
end

-- the finisher clips loaded before they are first needed (one loaded late started late on this screen)
task.spawn(function()
	local list = {}
	for _, use in { "Finish1", "Finish2", "Finish3", "Finished1", "Finished2", "Finished3", "Stomp", "Crawl", "GetUpFront" } do
		local id = Clips.id(use)
		if id then
			local a = Instance.new("Animation")
			a.AnimationId = id
			table.insert(list, a)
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
	if kind == "Blows" and type(b) == "string" and type(c) == "table" then
		local finisher = if typeof(a) == "Instance" and a:IsA("Player") then a else nil
		local times = {}
		for _, t in c :: { any } do
			if type(t) == "number" and t >= 0 and t < 10 then
				table.insert(times, t)
			end
		end
		task.spawn(blows, model, finisher, b, times, if type(d) == "string" then d else "")
	elseif kind == "Impact" then
		impact(model, a == true, if type(b) == "string" then b else "", if typeof(c) == "Instance" and c:IsA("Player") then c else nil)
	elseif kind == "Begin" and type(a) == "number" and a > 0 and a < 10 then
		begin(model, a, b == "Stomp")
	end
end)

player.CharacterAdded:Connect(function()
	if shot then
		endShot(shot.model)
	end
end)

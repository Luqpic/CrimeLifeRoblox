-- Plays only for the local player's own death. Sequence (2026-12-03, developer: "when you ragdoll, your screen camera
-- would slowly pan up like cinematic and your death screen GUI fades in then fades out in black"): the camera rises
-- slowly over the body (CAMERA PAN below), the blur and the banner fade in after GUI_DELAY, holding until shortly
-- before the respawn (with a live countdown), then the banner fades into a black screen that covers the actual
-- respawn moment, then the black fades back out. The banner word and the sentence say how you died (server
-- Wanted.DeathCause: player attributes DeathTitle, DeathLine, DeathAt).
-- The look (2026-12-05, developer: "the death screen is nicer" in Criminal Life; picker "Slanted ribbon, cause as
-- title"): a slanted red ribbon across the middle slides in with the cause as its big title ("SHOT BY THE POLICE"),
-- "BACK ON YOUR FEET IN 5" under it and a red cross badge on its left; the roast sits small below it; the world goes
-- dark and grey (a ColorCorrection, DeathGrade) over the body the camera rises above. All in GuiTemplates.DeathScreen
-- (TextContainer.Ribbon.Content: Badge, Title, Sub; Phrase), scale-sized with a height floor for phones.
-- BUSTED (2026-12-03, developer: "don't make me die, just give the busted GUI and teleport me"): the same sequence over
-- the living, cuffed body when the server sets BustedAt (with BustedLine), its fresh body at the spawn BUSTED_HOLD s
-- later (Wanted.Arrests) being the respawn the black covers. One sequence at a time.
--
-- Respawn detection: a plain counter, incremented once per real CharacterAdded, captured
-- SYNCHRONOUSLY inside the Died handler itself (not inside the task.spawn'd sequence) -- a fast
-- manual respawn (the in-game ESC menu's Respawn button fires far sooner than the ~3s automatic
-- timer) could otherwise increment the counter before the sequence read its own baseline,
-- permanently deferring "has this death's respawn happened yet" to the NEXT death instead of this
-- one.
--
-- The wait itself is a bounded poll, not an event Wait() -- a one-shot event fired before a
-- waiting thread arms itself is missed entirely, blocking forever. Polling with a hard deadline
-- (MAX_RESPAWN_WAIT) means this can never hang indefinitely no matter what else might be wrong.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Panels = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Panels"))
local WantedConstants = require(ReplicatedStorage:WaitForChild("Wanted"):WaitForChild("Constants"))
local Transitions = require(ReplicatedStorage.UI:WaitForChild("Transitions"))
local CinematicBars = require(ReplicatedStorage.UI:WaitForChild("CinematicBars"))

local GUI_DELAY = 0.8 -- the camera rises alone first
local FADE_IN_TIME = 0.8
local BLACK_FADE_TIME = 0.9
local BLACK_LEAD = 0.4 -- the black is full this long before the respawn (Players.RespawnTime after the death)
local CAUSE_WAIT = 1.5 -- the longest the banner waits for the server's cause before saying "YOU DIED"
local PAN_TIME, PAN_RISE, PAN_BACK = 6, 16, 6 -- the camera climbs PAN_RISE and backs off PAN_BACK in PAN_TIME
local PAN_BIND = "DeathCameraPan"
local DEATH_FAR_INTENSITY = 1
local DEATH_IN_FOCUS_RADIUS = 2
-- 2026-12-03 (developer: "When you run while dying, the death screen doesn't show teh blur"): the city's soft far blur
-- focuses at 80 studs (World Look and Lighting), so with only the far side turned up nothing nearer than about 78 studs
-- blurred. The death blur focuses on the lens instead.
local DEATH_FOCUS_DISTANCE = 0
local MAX_RESPAWN_WAIT = 10 -- hard upper bound; never block longer than this no matter what

local gui = Instance.new("ScreenGui")
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- Sibling: see UI Layout Traps; the template's TextContainer sits at its children's ZIndex so the order is the same in both modes
gui.Name = "DeathScreenGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10
gui.Parent = playerGui

local guiTemplates = ReplicatedStorage:WaitForChild("GuiTemplates")
local root = guiTemplates:WaitForChild("DeathScreen"):Clone()
root.Parent = gui

local blackOverlay = root:WaitForChild("BlackOverlay") :: Frame
local textContainer = root:WaitForChild("TextContainer") :: CanvasGroup
local phraseLabel = textContainer:WaitForChild("Phrase") :: TextLabel
local ribbon = textContainer:WaitForChild("Ribbon") :: Frame
local ribbonContent = ribbon:WaitForChild("Content")
local titleLabel = ribbonContent:WaitForChild("Title") :: TextLabel
local countdownLabel = ribbonContent:WaitForChild("Sub") :: TextLabel
local badge = ribbonContent:WaitForChild("Badge") :: Frame
local titlePop = titleLabel:WaitForChild("Pop") :: UIScale
local RIBBON_AT = ribbon.Position

textContainer.Visible = false

-- "Getaway Comic" (2026-12-23): the death screen is a comic page. The painted street (faint, so the camera's pan over
-- the body still reads through it), the paper border, the cause in ink on a burst with the skull (handcuffs when busted)
-- over it, the countdown on an ink chip. The sequence, timings and slides are unchanged.
local Kit = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Kit"))
local Icons = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Icons")) :: any
local TiltStage = require(ReplicatedStorage.UI:WaitForChild("TiltStage"))
local INK = Color3.fromRGB(11, 10, 23)
local STREET_FADE = 0.3 -- how much of the world shows through the painted street

local function image(parent: Instance, name: string, piece: string, z: number): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = name
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.Image = Kit.PIECES[piece].id
	i.ZIndex = z
	i.Parent = parent
	return i
end
local street = Instance.new("Frame")
street.Name = "Street"
street.BackgroundTransparency = 1
street.AnchorPoint = Vector2.new(0.5, 0.5)
street.Position = UDim2.fromScale(0.5, 0.5)
street.ZIndex = 0
street.Parent = textContainer
for i, half in { "StreetA", "StreetB" } do -- (two halves: one picture this wide is shrunk on upload)
	local h = image(street, half, half, 0)
	h.ImageTransparency = STREET_FADE
	h.Position = UDim2.fromScale((i - 1) / 2, 0)
	h.Size = UDim2.fromScale(0.5, 1)
end
local edges = image(textContainer, "PageFrame", "PageFrame", 1)
edges.ScaleType, edges.SliceCenter = Enum.ScaleType.Slice, Kit.PIECES.PageFrame.slice :: Rect

ribbon.BackgroundTransparency = 1
for _, c in ribbon:GetChildren() do
	if c:IsA("UIGradient") or c:IsA("UISizeConstraint") or c.Name == "TopLine" or c.Name == "BottomLine" then
		c:Destroy()
	end
end
ribbon.Rotation = 0
ribbon.Size = UDim2.fromScale(0.62, 0.34)
ribbon.AnchorPoint = Vector2.new(0.5, 0.5)
ribbon.Position = UDim2.fromScale(0.5, 0.4)
RIBBON_AT = ribbon.Position
local sign = Instance.new("Frame") -- the title's neon sign (dressFor lights it)
sign.Name = "Sign"
sign.BackgroundTransparency = 1
sign.AnchorPoint = Vector2.new(0.5, 0.5)
sign.Position = UDim2.fromScale(0.5, 0.49)
sign.Size = UDim2.fromScale(0.94, 0.5)
sign.ZIndex = 0
sign.Parent = ribbon
local sizeCap = Instance.new("UISizeConstraint")
sizeCap.MinSize = Vector2.new(340, 180)
sizeCap.MaxSize = Vector2.new(820, 330)
sizeCap.Parent = ribbon
local content = ribbonContent :: Frame
content.AnchorPoint = Vector2.new(0.5, 0.5)
content.Position = UDim2.fromScale(0.5, 0.5)
content.Size = UDim2.fromScale(1, 1)
for _, c in badge:GetChildren() do
	if c:IsA("GuiObject") or c:IsA("UIStroke") then
		c:Destroy()
	end
end
badge.BackgroundTransparency = 1
badge.AnchorPoint = Vector2.new(0.5, 0.5)
badge.Position = UDim2.fromScale(0.5, 0.1)
badge.Size = UDim2.fromScale(0.3, 0.34)
local badgeIcon = image(badge, "Icon", "LampGlow", 6)
badgeIcon.ScaleType = Enum.ScaleType.Fit
badgeIcon.Image = Icons.Skull
titleLabel.AnchorPoint = Vector2.new(0.5, 0.5)
titleLabel.Position = UDim2.fromScale(0.5, 0.49)
titleLabel.Size = UDim2.fromScale(0.6, 0.32)
countdownLabel.AnchorPoint = Vector2.new(0.5, 0.5)
countdownLabel.Position = UDim2.fromScale(0.5, 0.88)
countdownLabel.Size = UDim2.fromScale(0.46, 0.17)
local chip = image(content, "Chip", "ChipInk", 3)
chip.AnchorPoint, chip.Position = countdownLabel.AnchorPoint, countdownLabel.Position
chip.Size = UDim2.fromScale(0.52, 0.2)
chip.ScaleType, chip.SliceCenter = Enum.ScaleType.Slice, Kit.PIECES.ChipInk.slice :: Rect
chip.SliceScale = 0.2
titleLabel:SetAttribute("KitDisplay", true)
countdownLabel.TextColor3 = Color3.new(1, 1, 1)
phraseLabel.TextColor3 = Color3.new(1, 1, 1)
for _, l in { titleLabel, countdownLabel, phraseLabel } do
	local stroke = l:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke:Destroy()
	end
	Kit.text(l)
end
local function dressFor(title: string?)
	local busted = title == "BUSTED!"
	Kit.neon(sign, titleLabel, if busted then "Sky" else "Red", math.max(sign.AbsoluteSize.Y, 60) / 84, 1)
	badgeIcon.Image = if busted then (Icons.Handcuffs or Icons.Skull) else Icons.Skull
	local vp = (Workspace.CurrentCamera :: Camera).ViewportSize
	local width = math.max(vp.X, vp.Y * 16 / 9)
	street.Size = UDim2.fromOffset(width, width * 9 / 16)
	edges.SliceScale = TiltStage.unit(vp) / 4 -- (the kit's art is 4x)
end

-- the dark grey world under the ribbon
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "DeathGrade"
grade.Enabled = false
grade.Parent = Lighting
local GRADE_ON = { Saturation = -0.9, Brightness = -0.12, Contrast = 0.12 }
local GRADE_OFF = { Saturation = 0, Brightness = 0, Contrast = 0 }

local depthOfField = Lighting:WaitForChild("DepthOfField") :: DepthOfFieldEffect
local originalDoFEnabled = depthOfField.Enabled
local originalFarIntensity = depthOfField.FarIntensity
local originalInFocusRadius = depthOfField.InFocusRadius
local originalFocusDistance = depthOfField.FocusDistance

local respawnCount = 0

-- Every other GUI is hidden for the length of the death sequence, the same way a panel hides the
-- HUD behind it. Each one's Enabled state is recorded first, so restoring never switches on
-- something the game had deliberately switched off -- a panel left open when you died, or the
-- blaster GUIs while no weapon is equipped.
local previousEnabled: { [Instance]: boolean } = {}

-- PlayerGui attribute DeathScreenUp: true from the hiding until the restore. Code that changes what shows because you
-- died waits for it to clear (2026-12-01: an NPC talk closed at death came back on with the restore, the HUD left off).
local function setOtherGuisHidden(hidden: boolean)
	playerGui:SetAttribute("DeathScreenUp", if hidden then true else nil)
	if hidden then
		-- A puzzle or menu open at death closes through its own code first (it also tells the server), so it is
		-- recorded as off below and does not come back on at respawn (2026-12-02).
		Panels.closeCurrent()
		for _, child in playerGui:GetChildren() do
			-- `gui` is this script's own ScreenGui; hiding it would hide the death screen itself. The cinematic bars stay
			-- (2026-12-09, developer: "Make the transition from being handcuffed ot the busted screen smooth"): the cuffed
			-- view's bars vanished in one frame as BUSTED began; now they carry on and slide out with the cuffed view.
			if child:IsA("LayerCollector") and child ~= gui and child.Name ~= "CinematicBars" and previousEnabled[child] == nil then
				-- the logical state where UI.Transitions drives it: a GUI closed a moment ago is still on screen for its
				-- fade-out and must be recorded as off
				-- (one hideOthers holds off, the cuffed view, counts as on: it comes back after)
				previousEnabled[child] = (child.Enabled or CinematicBars.heldOff(child)) and Transitions.shown(child) ~= false
				child.Enabled = false
			end
		end
	else
		for instance, wasEnabled in previousEnabled do
			if instance.Parent then
				instance.Enabled = wasEnabled
			end
		end
		table.clear(previousEnabled)
	end
end

-- Overheads (2026-12-03, developer: "During the death screen, hide all teh overhead GUIs as well"): every BillboardGui in
-- the world goes off for the sequence (the ones in PlayerGui go with the GUIs above) and comes back as its owner last
-- wanted it; one switched on meanwhile is held off; one added meanwhile starts off. The robbery badges also read
-- CinematicBars.hiding(). The sweep runs one top-level child per frame (the map is about 16k instances).
local heldOverheads: { [BillboardGui]: { want: boolean, conn: RBXScriptConnection } } = {}
local overheadsHidden = false
local addedConn: RBXScriptConnection? = nil

local function holdOverhead(d: Instance)
	if not overheadsHidden or not d:IsA("BillboardGui") or heldOverheads[d] then
		return
	end
	local billboard = d :: BillboardGui
	local entry = { want = billboard.Enabled, conn = (nil :: any) :: RBXScriptConnection }
	heldOverheads[billboard] = entry
	billboard.Enabled = false
	entry.conn = billboard:GetPropertyChangedSignal("Enabled"):Connect(function()
		if billboard.Enabled and overheadsHidden then
			entry.want = true
			billboard.Enabled = false
		end
	end)
end

local function setOverheadsHidden(hidden: boolean)
	if hidden == overheadsHidden then
		return
	end
	overheadsHidden = hidden
	CinematicBars.hideOverheads("DeathScreen", hidden)
	if hidden then
		addedConn = Workspace.DescendantAdded:Connect(holdOverhead)
		task.spawn(function()
			for _, top in Workspace:GetChildren() do
				if not overheadsHidden then
					return
				end
				holdOverhead(top)
				for _, d in top:GetDescendants() do
					holdOverhead(d)
				end
				task.wait()
			end
		end)
	else
		if addedConn then
			addedConn:Disconnect()
			addedConn = nil
		end
		for billboard, entry in heldOverheads do
			entry.conn:Disconnect()
			if billboard.Parent then
				billboard.Enabled = entry.want
			end
		end
		table.clear(heldOverheads)
	end
end

-- CAMERA PAN: from where the camera was at the death, it climbs and backs away from the body on an eased curve,
-- always looking at it (the ragdoll moves, so the aim follows the body smoothly). Bound after the camera scripts.
-- Never through a wall or ceiling (2026-12-05 evening, developer: "ensure my camera doesn't go past the wall when I
-- am underground"): a sphere swept from just over the body to where the pan wants the camera stops it PAN_CLEAR in
-- front of the first solid thing. Only the anchored world stops it: a body (the officers ringing a busted player, one
-- 2 studs away held the camera inside the head, measured), a car or a loose prop is looked past.
local PAN_RADIUS, PAN_CLEAR = 0.7, 0.3
local panParams = RaycastParams.new()
panParams.FilterType = Enum.RaycastFilterType.Exclude
panParams.RespectCanCollide = true
local function panBlock(start: Vector3, reach: Vector3): RaycastResult?
	if reach.Magnitude > 1000 then
		reach = reach.Unit * 1000 -- (a cast longer than 1024 studs errors every frame)
	end
	for _ = 1, 4 do
		local hit = Workspace:Spherecast(start, PAN_RADIUS, reach, panParams)
		local root = hit and hit.Instance.AssemblyRootPart
		if not hit or (root and root.Anchored) then
			return hit
		end
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		panParams:AddToFilter(if model and model:FindFirstChildOfClass("Humanoid") then model else hit.Instance)
	end
	return nil
end
local function startPan(character: Model)
	local camera = Workspace.CurrentCamera
	local body = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
	if not (camera and body) then
		return
	end
	local from = camera.CFrame.Position
	-- a camera far from the body (it had not caught up after a teleport or a lift ride; 2026-12-16 Bank playtest: 1,454
	-- studs) starts the pan just behind and over the body instead
	if (from - body.Position).Magnitude > 80 then
		from = body.Position + Vector3.new(0, 4, 0) - camera.CFrame.LookVector * Vector3.new(1, 0, 1) * 8
	end
	local away = (from - body.Position) * Vector3.new(1, 0, 1)
	if away.Magnitude < 1 then
		away = -camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	end
	away = if away.Magnitude > 1e-3 then away.Unit else Vector3.zAxis
	local aim = body.Position
	local began = os.clock()
	local ignore: { Instance } = { character }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character)
		end
	end
	panParams.FilterDescendantsInstances = ignore
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep(PAN_BIND, Enum.RenderPriority.Camera.Value + 10, function(dt)
		local t = math.clamp((os.clock() - began) / PAN_TIME, 0, 1)
		local eased = TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		if body.Parent then
			aim = aim:Lerp(body.Position, 1 - math.exp(-6 * dt))
		end
		local at = from + Vector3.new(0, PAN_RISE * eased, 0) + away * (PAN_BACK * eased)
		local start = aim + Vector3.new(0, 1.2, 0)
		local reach = at - start
		if reach.Magnitude > 0.05 then
			local hit = panBlock(start, reach)
			if hit then
				at = start + reach.Unit * math.max(hit.Distance - PAN_CLEAR, 0.4)
			end
		end
		camera.CFrame = CFrame.lookAt(at, aim)
	end)
end

local function stopPan()
	RunService:UnbindFromRenderStep(PAN_BIND)
	local camera = Workspace.CurrentCamera
	if camera and camera.CameraType == Enum.CameraType.Scriptable then
		-- the follow camera takes its angle from where the pan left it (high, looking straight down): start it behind
		-- the new body at eye level instead
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local look = root.CFrame.LookVector
			camera.CFrame = CFrame.lookAt(root.Position - look * 12 + Vector3.new(0, 4, 0), root.Position + Vector3.new(0, 1.5, 0))
		end
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

-- The server's cause for this death: fresh means stamped during this life. Keyed to the spawn, not the death moment:
-- a busy server can deliver Died and the stamp seconds after the blow, and the last death is RespawnTime earlier.
local function causeOf(spawnedAtServer: number): (string?, string?)
	local at = player:GetAttribute("DeathAt")
	local title, line = player:GetAttribute("DeathTitle"), player:GetAttribute("DeathLine")
	if typeof(at) == "number" and at >= spawnedAtServer - 2 and type(title) == "string" and type(line) == "string" then
		return title, line
	end
	return nil, nil
end

-- One run: a death (textOf: the server's cause, waited for up to CAUSE_WAIT) or a bust (the text known at once).
type Run = { textOf: () -> (string?, string?), textWait: number, countdown: string }

local function runDeathSequence(respawnCountAtDeath: number, character: Model, diedAt: number, respawnAt: number, run: Run)
	startPan(character)
	setOtherGuisHidden(true)
	setOverheadsHidden(true)
	while (os.clock() < diedAt + GUI_DELAY or (not run.textOf() and os.clock() < diedAt + run.textWait))
		and respawnCount <= respawnCountAtDeath do
		task.wait()
	end
	if respawnCount > respawnCountAtDeath then
		return
	end
	local title, line = run.textOf()
	titleLabel.Text = title or "KNOCKED OUT"
	dressFor(title)
	-- the stinger (2026-12-09 evening, the sound pass: the house Busted or Wasted)
	pcall(function()
		require(game:GetService("ReplicatedStorage").UI.Sounds).play(if title == "BUSTED!" then "Busted" else "Wasted")
	end)
	phraseLabel.Text = line or "You died."
	countdownLabel.Text = `{run.countdown} {math.max(0, math.ceil(respawnAt - os.clock()))}`
	textContainer.Visible = true
	depthOfField.Enabled = true

	local fadeInTweenInfo = TweenInfo.new(FADE_IN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(textContainer, fadeInTweenInfo, { GroupTransparency = 0 }):Play()
	-- the ribbon slides in from the left, the title lands with a pop, the badge spins in
	ribbon.Position = RIBBON_AT - UDim2.fromScale(1.4, 0)
	TweenService:Create(ribbon, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = RIBBON_AT }):Play()
	titlePop.Scale = 1.5
	TweenService:Create(titlePop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.3), { Scale = 1 }):Play()
	badge.Rotation = -200
	TweenService:Create(badge, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.15), { Rotation = 0 }):Play()
	grade.Enabled = true
	TweenService:Create(grade, fadeInTweenInfo, GRADE_ON):Play()
	-- No scrim behind the plate. The Figma frame has one, but in game it dimmed the whole HUD --
	-- cash readout, hotbar, button column -- for the entire death sequence, which read as a fault
	-- rather than as atmosphere. blackOverlay is still used further down for the black curtain that
	-- covers the respawn instant; that is the only thing it does now.
	TweenService:Create(depthOfField, fadeInTweenInfo, {
		FarIntensity = DEATH_FAR_INTENSITY,
		InFocusRadius = DEATH_IN_FOCUS_RADIUS,
		FocusDistance = DEATH_FOCUS_DISTANCE,
	}):Play()

	-- The hold ends early if the respawn has ALREADY happened. The in-game ESC menu's Respawn
	-- button fires far sooner than the ~3s automatic timer, and this hold used to run its full
	-- fixed duration regardless -- leaving the player alive and controllable for ~2.2s with the
	-- phrase, countdown and blur still on screen. That fixed duration, not any miscount, is what
	-- the "text still up while alive" reports actually were; measured 2.13/2.17/2.19s before this
	-- guard versus ~0.4s on the automatic path.
	local holdDeadline = math.max(os.clock() + FADE_IN_TIME, respawnAt - BLACK_LEAD - BLACK_FADE_TIME)
	while os.clock() < holdDeadline and respawnCount <= respawnCountAtDeath do
		local remaining = math.max(0, math.ceil(respawnAt - os.clock()))
		countdownLabel.Text = `{run.countdown} {remaining}`
		task.wait(0.2)
	end

	-- Already respawned: there is no respawn moment left to hide, so skip the black curtain
	-- entirely and let the caller's guaranteed cleanup clear the overlay immediately.
	if respawnCount > respawnCountAtDeath then
		return
	end

	-- the banner fades out into the black
	local fadeOut = TweenInfo.new(BLACK_FADE_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(blackOverlay, fadeOut, { BackgroundTransparency = 0 }):Play()
	TweenService:Create(textContainer, fadeOut, { GroupTransparency = 1 }):Play()
	task.wait(BLACK_FADE_TIME)

	-- Bounded poll for the real respawn -- see the file header for why this is a poll with a
	-- deadline rather than a one-shot event wait.
	local respawnDeadline = os.clock() + MAX_RESPAWN_WAIT
	while respawnCount <= respawnCountAtDeath and os.clock() < respawnDeadline do
		task.wait(0.1)
	end
end

local running = false

local function playDeathSequence(respawnCountAtDeath: number, character: Model, diedAt: number, respawnAt: number, run: Run)
	if running then
		return -- killed under the BUSTED screen: that sequence already covers this respawn
	end
	running = true
	local ok, err = pcall(runDeathSequence, respawnCountAtDeath, character, diedAt, respawnAt, run)
	if not ok then
		warn("DeathScreen: sequence failed, forcing reset:", err)
	end

	-- Guaranteed, whether the sequence above completed normally, errored, or hit the timeout.
	stopPan()
	-- Visible = false on top of GroupTransparency = 1: fully removed from rendering between deaths,
	-- not just faded, so nothing can be left showing regardless of how it got here.
	textContainer.GroupTransparency = 1
	textContainer.Visible = false
	for key, value in GRADE_OFF do
		(grade :: any)[key] = value
	end
	grade.Enabled = false
	-- In the guaranteed-cleanup block, so the HUD comes back whether the sequence finished, errored
	-- or timed out. Leaving the player alive with no HUD would be far worse than the original bug.
	setOtherGuisHidden(false)
	setOverheadsHidden(false)
	depthOfField.FarIntensity = originalFarIntensity
	depthOfField.InFocusRadius = originalInFocusRadius
	depthOfField.FocusDistance = originalFocusDistance
	depthOfField.Enabled = originalDoFEnabled

	TweenService:Create(
		blackOverlay,
		TweenInfo.new(BLACK_FADE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ BackgroundTransparency = 1 }
	):Play()
	running = false
end

local function onCharacterAdded(character: Model)
	local spawnedAtServer = Workspace:GetServerTimeNow()
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Connect(function()
		-- Captured HERE, synchronously in the Died handler, not inside the task.spawn'd sequence.
		local respawnCountAtDeath = respawnCount
		local diedAt = os.clock()
		task.spawn(playDeathSequence, respawnCountAtDeath, character, diedAt, diedAt + Players.RespawnTime, {
			textOf = function()
				return causeOf(spawnedAtServer)
			end,
			textWait = CAUSE_WAIT,
			countdown = "BACK ON YOUR FEET IN",
		})
	end)
	respawnCount += 1
end

if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end
player.CharacterAdded:Connect(onCharacterAdded)

player:GetAttributeChangedSignal("BustedAt"):Connect(function()
	local at = player:GetAttribute("BustedAt")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if typeof(at) ~= "number" or not (character and humanoid) or humanoid.Health <= 0 then
		return
	end
	local left = WantedConstants.BUSTED_HOLD - (Workspace:GetServerTimeNow() - at)
	if left <= 0 then
		return -- a stale stamp (a late join or a replay)
	end
	local line = player:GetAttribute("BustedLine")
	local respawnCountAtBust = respawnCount
	local now = os.clock()
	task.spawn(playDeathSequence, respawnCountAtBust, character, now, now + left, {
		textOf = function()
			return "BUSTED!", if type(line) == "string" then line else "You got busted!"
		end,
		textWait = 0,
		countdown = "RELEASED IN",
	})
end)

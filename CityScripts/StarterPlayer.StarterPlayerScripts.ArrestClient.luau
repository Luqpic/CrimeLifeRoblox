--!strict
-- Cuffed (2026-12-03, Wanted.Arrests; developer: "you'll be in handcuffs pose, and then after 2 seconds, they'll be a GUI
-- prompt with an E at your character hands. Clicking it would trigger another puzzle"). While the player attribute
-- Cuffed is set the controls are off and the cuffed clip plays; ARREST_PROMPT_AFTER s after CuffedAt the E prompt
-- (StarterGui.ArrestPrompt, a BillboardGui on the right hand, shown by its Adornee so the death screen's restore never
-- brings it back) counts down ARREST_PROMPT_SECONDS. E, the gamepad's X or a tap on it opens the cuffs puzzle
-- (StarterGui.ArrestGui), a pin tumbler: four pins bob in their slots, each a little faster than the last; PICK (a tap,
-- E, Space, the gamepad's A) while the active pin's top is in the gold band sets it, and the pin glows gold exactly
-- then; a miss shakes the lock and costs MISS_COST s of the clock (2026-12-03 round 2, picker "A miss costs 1 s":
-- free misses let a mash of E win in about 2 s, measured). All four within ARREST_PUZZLE_SECONDS slips the cuffs; the clock running out is
-- BUSTED. The server decides both (remote PoliceRemotes.Arrest "pick" and "result"). Made fair 2026-12-03 (developer: "I
-- feel like the cuff minigame was undoable"; picker "Fix the pins"): the windows were 0.09 s for the first pin and 0.05 s
-- for the last, behind a 6 px line the tall pins covered half the time, and a miss dropped the last set pin; now they are
-- about 0.3 s down to 0.2 s, in a see-through 28 px band, with the glow. BustedAt (the server's BUSTED) closes both.
-- Round 3 (2026-12-03, developer: "when I try to click when teh moving box lands on my glowing line, it becomes red.
-- please provide instruction in the puzzle"; picker "Pins stop on the line"): the line sat where a bobbing pin moved
-- fastest, so a click made on seeing it arrive landed after it had passed. Now each pin rests low, rises, holds on the
-- gold line (glowing) for HOLDS[i] s and drops (pinTop); PICK sets it any time it glows (window about 0.85 s down to
-- 0.6 s). The how-to sits under the title (Hint), the pins wait READY s before the clock starts
-- (Constants.ARREST_PUZZLE_READY), and a click or tap counts when pressed, not on release (Activated fires on release).
-- The look (2026-12-09, developer: "Fix the handcuffed GUI puzzle look"): a real pin tumbler, each slot a brass key pin
-- under a steel driver pin and a coil spring (StarterGui.ArrestGui Slot<n>.Pin.Driver / Spring, the slot clipping
-- them), a thin gold shear line over a soft band where the gap between the two pins must sit, a gold Marker over the
-- active slot, and the how-to on two short lines. The panel pops in and shrinks away (FitScale) instead of cutting, so
-- a lost puzzle eases into the BUSTED screen (developer: "Make the transition from being handcuffed ot the busted
-- screen smooth"; DeathScreen keeps the cinematic bars through it).
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage:WaitForChild("Wanted"):WaitForChild("Constants"))
local Panels = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Panels"))
local CinematicBars = require(ReplicatedStorage.UI:WaitForChild("CinematicBars"))
local CameraAuthority = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CameraAuthority"))
local Arrest = ReplicatedStorage:WaitForChild("PoliceRemotes"):WaitForChild("Arrest") :: RemoteEvent

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("ArrestGui") :: ScreenGui
local prompt = playerGui:WaitForChild("ArrestPrompt") :: BillboardGui
local fit = gui:WaitForChild("Fit") :: Frame
local fitScale = fit:WaitForChild("FitScale") :: UIScale
local panel = fit:WaitForChild("Panel") :: Frame
local lock = panel:WaitForChild("Lock") :: Frame
local timerFill = panel:WaitForChild("Timer"):WaitForChild("Fill") :: Frame
local pickButton = panel:WaitForChild("Pick") :: TextButton
local keysLabel = panel:WaitForChild("Keys") :: TextLabel
local hintLabel = panel:WaitForChild("Hint") :: TextLabel
local readyLabel = lock:WaitForChild("Ready") :: TextLabel
local marker = lock:WaitForChild("Marker") :: Frame
local promptKey = prompt:WaitForChild("Key") :: TextButton
local promptFill = prompt:WaitForChild("Timer"):WaitForChild("Fill") :: Frame

local templates = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("SoundTemplates")
local hitSound = templates:WaitForChild("LockpickSuccessSound"):Clone()
hitSound.Parent = SoundService
local missSound = templates:WaitForChild("LockpickFailSound"):Clone()
missSound.Parent = SoundService

local PINS = 4
local SHEAR = 41 -- a pin's top (px in its slot) on the gold line, where it holds
local REST = 76 -- a pin top's resting place, low in the slot
local TOLERANCE = 6 -- px off the line that still sets the pin (the hold, plus the end of the rise and start of the drop)
local MISS_COST = 1 -- s off the puzzle clock per miss
local RISE, DROP, WAIT = 0.35, 0.3, 0.45 -- s up to the line, back down, resting low
local HOLDS = { 0.6, 0.5, 0.42, 0.35 } -- s each pin holds on the line, pin by pin
local READY_TIME = Constants.ARREST_PUZZLE_READY -- s the pins wait before the clock starts
local HOW_TO = "PICK when a pin glows on the gold line.\nSet all 4 in time. A miss costs 1 s."
local IDLE = Color3.fromRGB(205, 165, 90) -- brass
local READY = Color3.fromRGB(255, 200, 60) -- the active pin while a PICK would set it
local SET = Color3.fromRGB(120, 220, 80)
local MISS = Color3.fromRGB(235, 80, 70)
local PANEL_NAME = "ArrestPuzzle"
local PICK_ACTION, PROMPT_ACTION = "ArrestPick", "ArrestBreakFree"

local pins: { Frame } = {}
for i = 1, PINS do
	pins[i] = lock:WaitForChild("Slot" .. i):WaitForChild("Pin") :: Frame
end

local function controls(): any?
	local ok, module = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript) :: any
	end)
	return if ok then module:GetControls() else nil
end

local function device(): string
	local preferred = UserInputService.PreferredInput
	return if preferred == Enum.PreferredInput.Gamepad then "pad"
		elseif preferred == Enum.PreferredInput.Touch then "touch"
		else "keys"
end

------------------------------------------------------------------------------------------------ the puzzle
type Puzzle = {
	active: number,
	phases: { number },
	began: number,
	lastPress: number,
	missUntil: number,
	lost: number, -- s of the clock the misses cost
	done: boolean,
}
local puzzle: Puzzle? = nil

-- Where pin i's top is `t` s into the puzzle: resting low, rising (easing out), holding on the line, dropping (easing
-- in), resting again; `phases[i]` (0..1) staggers the pins.
local function pinTop(i: number, t: number, phases: { number }): number
	local hold = HOLDS[i]
	local cycle = RISE + hold + DROP + WAIT
	local u = ((t / cycle + phases[i]) % 1) * cycle
	local up -- 0 resting, 1 on the line
	if u < RISE then
		local k = u / RISE
		up = 1 - (1 - k) * (1 - k)
	elseif u < RISE + hold then
		up = 1
	elseif u < RISE + hold + DROP then
		local k = (u - RISE - hold) / DROP
		up = 1 - k * k
	else
		up = 0
	end
	return REST + (SHEAR - REST) * up
end

local function settable(top: number): boolean
	return math.abs(top - SHEAR) <= TOLERANCE
end

local fitTarget = 1
local popToken = 0
-- The panel grows in (open) or shrinks away and only then goes off (close): no cut either way.
local function pop(open: boolean)
	popToken += 1
	local token = popToken
	if open then
		fitScale.Scale = fitTarget * 0.6
		TweenService:Create(fitScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitTarget }):Play()
		return
	end
	local tween = TweenService:Create(fitScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 })
	tween:Play()
	tween.Completed:Once(function()
		if token == popToken then
			gui.Enabled = false
		end
	end)
end

local function markSlot(i: number)
	local slot = lock:FindFirstChild("Slot" .. i) :: Frame?
	marker.Visible = slot ~= nil
	if slot then
		marker.Position = UDim2.new(0, slot.Position.X.Offset + slot.Size.X.Offset / 2, 0, marker.Position.Y.Offset)
	end
end

local function closePuzzle()
	if not puzzle then
		return
	end
	puzzle = nil
	ContextActionService:UnbindAction(PICK_ACTION)
	RunService:UnbindFromRenderStep(PICK_ACTION)
	pop(false)
	Panels.closed(PANEL_NAME)
end

local function finish(won: boolean)
	local p = puzzle
	if not p or p.done then
		return
	end
	p.done = true
	Arrest:FireServer("result", won)
	if won then
		hitSound:Play()
	end
	task.delay(if won then 0.35 else 0, closePuzzle)
end

local function shake()
	local rest = UDim2.fromScale(0.5, 0.5)
	fit.Position = rest + UDim2.fromOffset(10, 0)
	TweenService:Create(fit, TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Position = rest }):Play()
end

local function press()
	local p = puzzle
	if not p or p.done then
		return
	end
	local now = os.clock()
	if now < p.began or now - p.lastPress < 0.12 then
		return -- READY, or mashing
	end
	p.lastPress = now
	local i = p.active
	local top = pinTop(i, now - p.began, p.phases)
	if settable(top) then
		pins[i].Position = UDim2.new(0.5, 0, 0, SHEAR)
		pins[i].BackgroundColor3 = SET
		hitSound:Play()
		p.active += 1
		markSlot(p.active)
		if p.active > PINS then
			finish(true)
		end
	else
		missSound:Play()
		shake()
		p.missUntil = now + 0.25 -- the render step shows the red, then the pin's own colour again
		p.lost += MISS_COST
	end
end

local function fitToScreen()
	local camera = Workspace.CurrentCamera
	local vp = if camera then camera.ViewportSize else Vector2.new(1000, 700)
	local w, h = gui:GetAttribute("DesignWidth") or 360, gui:GetAttribute("DesignHeight") or 410
	fitTarget = math.clamp(math.min(vp.X / (w + 40), vp.Y / (h + 40)), 0.5, 1.15)
end


local function openPuzzle()
	local phases = {}
	for i = 1, PINS do
		phases[i] = math.random()
		pins[i].BackgroundColor3 = IDLE
		pins[i].Position = UDim2.new(0.5, 0, 0, REST)
	end
	-- `began` is when the clock starts: the pins rest READY_TIME s first, with "READY" over the lock
	local p: Puzzle = { active = 1, phases = phases, began = os.clock() + READY_TIME, lastPress = 0, missUntil = 0, lost = 0, done = false }
	puzzle = p
	local kind = device()
	keysLabel.Text = if kind == "pad" then "PRESS A" elseif kind == "keys" then "PRESS E, SPACE OR CLICK PICK" else "TAP PICK"
	hintLabel.Text = HOW_TO
	readyLabel.Visible = true
	markSlot(1)
	fitToScreen()
	fit.Position = UDim2.fromScale(0.5, 0.5)
	Panels.opened(PANEL_NAME, closePuzzle)
	gui.Enabled = true
	pop(true)
	ContextActionService:BindActionAtPriority(PICK_ACTION, function(_, state)
		if state == Enum.UserInputState.Begin then
			press()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.E, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	RunService:BindToRenderStep(PICK_ACTION, Enum.RenderPriority.Last.Value, function()
		if puzzle ~= p or p.done then
			return
		end
		local now = os.clock()
		local t = now - p.began
		if t < 0 then
			return -- READY: the pins rest, the clock is full
		end
		readyLabel.Visible = false
		for i = p.active, PINS do
			local top = pinTop(i, t, p.phases)
			pins[i].Position = UDim2.new(0.5, 0, 0, top)
			pins[i].BackgroundColor3 = if i ~= p.active then IDLE
				elseif now < p.missUntil then MISS
				elseif settable(top) then READY
				else IDLE
		end
		local left = math.max(0, 1 - (t + p.lost) / Constants.ARREST_PUZZLE_SECONDS)
		timerFill.Size = UDim2.fromScale(left, 1)
		if left <= 0 then
			finish(false)
		end
	end)
end

-- A click or tap counts on the press (Activated waits for the release); a click on the lock counts too.
local function pressOn(guiObject: GuiObject)
	guiObject.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			press()
		end
	end)
end
pressOn(pickButton)
pressOn(lock)

------------------------------------------------------------------------------------------------ cuffed
local cuffedTrack: AnimationTrack? = nil
local promptToken = 0

local function hidePrompt()
	promptToken += 1
	prompt.Adornee = nil
	ContextActionService:UnbindAction(PROMPT_ACTION)
end

local function breakFree()
	if prompt.Adornee == nil then
		return
	end
	hidePrompt()
	Arrest:FireServer("pick")
	openPuzzle()
end
promptKey.Activated:Connect(breakFree)

local function showPrompt(cuffedAt: number)
	promptToken += 1
	local token = promptToken
	task.wait(math.max(0, cuffedAt + Constants.ARREST_PROMPT_AFTER - Workspace:GetServerTimeNow()))
	local hand = player.Character and player.Character:FindFirstChild("RightHand")
	if token ~= promptToken or not player:GetAttribute("Cuffed") or not hand then
		return
	end
	local kind = device()
	promptKey.Text = if kind == "pad" then "X" elseif kind == "touch" then "TAP" else "E"
	prompt.StudsOffset = Vector3.new(0, 1.5, 0)
	prompt.Adornee = hand
	ContextActionService:BindActionAtPriority(PROMPT_ACTION, function(_, state)
		if state == Enum.UserInputState.Begin then
			breakFree()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.E, Enum.KeyCode.ButtonX)
	local shownAt = os.clock()
	while token == promptToken do
		local left = 1 - (os.clock() - shownAt) / Constants.ARREST_PROMPT_SECONDS
		promptFill.Size = UDim2.fromScale(math.max(0, left), 1)
		if left <= 0 then
			hidePrompt() -- the server busts them
			break
		end
		task.wait()
	end
end

-- The cuffed view (2026-12-05 night, developer: "break out of any GUI or menu when you are in handcuffed mode" and
-- "hide all of your GUIs, zoom in teh camera slightly"; picker "Only the break-free puzzle"): any open menu or puzzle
-- closes (Panels), every other GUI is off (CinematicBars.hideOthers, ArrestGui kept; the E prompt is a billboard), the
-- view narrows to CUFFED_FOV and the camera glides in to CUFFED_ZOOM studs. All back when the cuffs come off, after the
-- BUSTED screen if one is up (it restores the HUD itself).
-- Since 2026-12-05 evening (developer: "add the cinematic borders and also ensure I only see the handcuffed prompt
-- because I got stuck when I had another prompt nearby"): the cinematic bars, the overheads off, and every
-- ProximityPrompt off on this screen (ProximityPromptService.Enabled: a prompt nearby took the E the break-free prompt,
-- a ContextActionService binding, was waiting for); all back with the rest.
local ProximityPromptService = game:GetService("ProximityPromptService")
local CUFFED_FOV, CUFFED_ZOOM = 56, 9
local viewToken = 0
local zoomBefore: number? = nil
local function cuffedView(on: boolean)
	viewToken += 1
	local token = viewToken
	local camera = Workspace.CurrentCamera
	if on then
		Panels.closeCurrent()
		CinematicBars.hideOthers("Cuffed", true, { ArrestGui = true })
		CinematicBars.set("Cuffed", true)
		CinematicBars.hideOverheads("Cuffed", true)
		ProximityPromptService.Enabled = false
		CameraAuthority.FieldOfView:Set("Cuffed", CUFFED_FOV)
		local zoom = (camera.CFrame.Position - camera.Focus.Position).Magnitude
		if zoom > CUFFED_ZOOM + 1 then
			zoomBefore = zoomBefore or zoom
			CameraAuthority.glideZoom(CUFFED_ZOOM)
		end
		return
	end
	task.spawn(function()
		while playerGui:GetAttribute("DeathScreenUp") and token == viewToken do
			task.wait(0.1)
		end
		if token ~= viewToken then
			return
		end
		CinematicBars.hideOthers("Cuffed", false)
		CinematicBars.set("Cuffed", false)
		CinematicBars.hideOverheads("Cuffed", false)
		ProximityPromptService.Enabled = true
		CameraAuthority.FieldOfView:Clear("Cuffed")
		if zoomBefore then
			CameraAuthority.glideZoom(zoomBefore)
			zoomBefore = nil
		end
	end)
end

-- The cuffing scene (2026-12-19, developer: "a cutscene where when a police gets too close to you, they will grab ypur
-- hands and put on a handcuffs, with a close up of your face and teh polce hbehind you, then tarsnition to teh arrested
-- mode"; picker "Every arrest, about 3 s"): for Constants.CUFF_SCENE_SECONDS from CuffedAt the body plays CuffGrabbed
-- (the officer, Wanted.Arrests, plays CuffGrabCop behind) and the camera holds a close shot of the face from the front
-- right, looking back past the head at the officer, pushing in; then the Cuffed loop (CuffGrabbed ends on its first
-- frame) and the cuffed view. The shot is Scriptable, so the body shows in first person too (CameraAuthority).
local RunService = game:GetService("RunService")
local SCENE_STEP = "CuffScene"
local sceneToken = 0
local function sceneShot(seconds: number)
	sceneToken += 1
	local token = sceneToken
	local camera = Workspace.CurrentCamera
	local t0 = os.clock()
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep(SCENE_STEP, Enum.RenderPriority.Camera.Value + 1, function()
		local character = player.Character
		local head = character and character:FindFirstChild("Head") :: BasePart?
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not (head and root) then
			return
		end
		local t = math.clamp((os.clock() - t0) / seconds, 0, 1)
		local ease = t * t * (3 - 2 * t)
		local look, right = root.CFrame.LookVector, root.CFrame.RightVector
		local face = head.Position + Vector3.new(0, 0.1, 0)
		local eye = face + look * (3.1 - 0.8 * ease) + right * (1.3 - 0.35 * ease) + Vector3.new(0, 0.3, 0)
		camera.CFrame = CFrame.lookAt(eye, face - look * 0.9) -- (between the face and the officer behind it)
	end)
	task.delay(seconds, function()
		if token ~= sceneToken then
			return
		end
		RunService:UnbindFromRenderStep(SCENE_STEP)
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end)
end
local function endScene()
	sceneToken += 1
	pcall(RunService.UnbindFromRenderStep, RunService, SCENE_STEP)
	local camera = Workspace.CurrentCamera
	if camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function setCuffed(on: boolean)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local control = controls()
	cuffedView(on)
	if on then
		if control then
			control:Disable()
		end
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		local cuffedAt = player:GetAttribute("CuffedAt")
		local left = if typeof(cuffedAt) == "number"
			then Constants.CUFF_SCENE_SECONDS - (Workspace:GetServerTimeNow() - cuffedAt) else 0
		local function loop()
			if animator and Constants.CUFFED_ANIMATION ~= "rbxassetid://0" and not cuffedTrack and player:GetAttribute("Cuffed") then
				local animation = Instance.new("Animation")
				animation.AnimationId = Constants.CUFFED_ANIMATION
				local track = animator:LoadAnimation(animation)
				track.Priority = Enum.AnimationPriority.Action3
				track.Looped = true
				track:Play(0.25)
				cuffedTrack = track
			end
		end
		if animator and left > 0.4 then
			local animation = Instance.new("Animation")
			animation.AnimationId = Constants.CUFF_SCENE_SUSPECT
			local scene = animator:LoadAnimation(animation)
			scene.Priority = Enum.AnimationPriority.Action4
			scene.Looped = false
			scene:Play(0.1)
			sceneShot(left)
			task.delay(left, function()
				loop()
				scene:Stop(0.25)
			end)
		else
			loop()
		end
		local at = player:GetAttribute("CuffedAt")
		task.spawn(showPrompt, if typeof(at) == "number" then at else Workspace:GetServerTimeNow())
	else
		hidePrompt()
		closePuzzle()
		endScene()
		if cuffedTrack then
			cuffedTrack:Stop(0.2)
			cuffedTrack = nil
		end
		if control then
			control:Enable()
		end
	end
end

player:GetAttributeChangedSignal("Cuffed"):Connect(function()
	setCuffed(player:GetAttribute("Cuffed") == true)
end)
player.CharacterAdded:Connect(function()
	cuffedTrack = nil -- the old body's track went with it
	if not player:GetAttribute("Cuffed") then
		hidePrompt()
		closePuzzle()
	end
end)
if player:GetAttribute("Cuffed") then
	task.spawn(setCuffed, true)
end
-- BUSTED: the prompt and the puzzle go at once (the cuffs stay on under the BUSTED screen, DeathScreen).
player:GetAttributeChangedSignal("BustedAt"):Connect(function()
	hidePrompt()
	closePuzzle()
	-- (2026-12-21, Combat.AnimeFX v2) the BUSTED pop: an ink burst with red and blue police glints over you
	local head = player.Character and player.Character:FindFirstChild("Head")
	if head and head:IsA("BasePart") and player:GetAttribute("BustedAt") then
		require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).burst("Busted",
			CFrame.new(head.Position + Vector3.new(0, 2, 0)), nil, 4)
	end
end)

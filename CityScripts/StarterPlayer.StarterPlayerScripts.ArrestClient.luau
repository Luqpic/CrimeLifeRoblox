--!strict
-- Cuffed (2026-12-03, Wanted.Arrests; developer: "you'll be in handcuffs pose, and then after 2 seconds, they'll be a GUI
-- prompt with an E at your character hands. Clicking it would trigger another puzzle"). While the player attribute
-- Cuffed is set the controls are off and the cuffed clip plays; ARREST_PROMPT_AFTER s after CuffedAt the E prompt
-- (StarterGui.ArrestPrompt, a BillboardGui on the right hand, shown by its Adornee so the death screen's restore never
-- brings it back) counts down ARREST_PROMPT_SECONDS. E, the gamepad's X or a tap on it opens the cuffs puzzle
-- (StarterGui.ArrestGui), a pin tumbler: four pins bob in their slots, each faster than the last; PICK (a tap, E, Space,
-- the gamepad's A) while the active pin's top is on the gold shear line sets it, a miss drops the last set pin. All four
-- within ARREST_PUZZLE_SECONDS slips the cuffs; the clock running out is BUSTED. The server decides both (remote
-- PoliceRemotes.Arrest "pick" and "result").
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
local promptKey = prompt:WaitForChild("Key") :: TextButton
local promptFill = prompt:WaitForChild("Timer"):WaitForChild("Fill") :: Frame

local templates = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("SoundTemplates")
local hitSound = templates:WaitForChild("LockpickSuccessSound"):Clone()
hitSound.Parent = SoundService
local missSound = templates:WaitForChild("LockpickFailSound"):Clone()
missSound.Parent = SoundService

local PINS = 4
local SHEAR = 41 -- a pin's top (px in its slot) on the gold line
local LOW, HIGH = 8, 76 -- a pin top's travel
local TOLERANCE = 9 -- px either side of the line that still sets the pin
local SPEEDS = { 0.9, 1.2, 1.5, 1.85 } -- bobs a second, pin by pin
local IDLE = Color3.fromRGB(200, 205, 220)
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
type Puzzle = { active: number, phases: { number }, began: number, lastPress: number, done: boolean }
local puzzle: Puzzle? = nil

local function pinTop(i: number, t: number, phases: { number }): number
	return LOW + (HIGH - LOW) * (0.5 + 0.5 * math.sin(2 * math.pi * SPEEDS[i] * t + phases[i]))
end

local function closePuzzle()
	if not puzzle then
		return
	end
	puzzle = nil
	ContextActionService:UnbindAction(PICK_ACTION)
	RunService:UnbindFromRenderStep(PICK_ACTION)
	gui.Enabled = false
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
	if now - p.lastPress < 0.12 then
		return -- no mashing
	end
	p.lastPress = now
	local i = p.active
	local top = pinTop(i, now - p.began, p.phases)
	if math.abs(top - SHEAR) <= TOLERANCE then
		pins[i].Position = UDim2.new(0.5, 0, 0, SHEAR)
		pins[i].BackgroundColor3 = SET
		hitSound:Play()
		p.active += 1
		if p.active > PINS then
			finish(true)
		end
	else
		missSound:Play()
		shake()
		local flash = pins[i]
		flash.BackgroundColor3 = MISS
		task.delay(0.25, function()
			if puzzle == p and p.active <= i then
				flash.BackgroundColor3 = IDLE
			end
		end)
		if i > 1 then -- the last set pin drops back
			p.active -= 1
			pins[i - 1].BackgroundColor3 = IDLE
		end
	end
end

local function fitToScreen()
	local camera = Workspace.CurrentCamera
	local vp = if camera then camera.ViewportSize else Vector2.new(1000, 700)
	local w, h = gui:GetAttribute("DesignWidth") or 360, gui:GetAttribute("DesignHeight") or 410
	fitScale.Scale = math.clamp(math.min(vp.X / (w + 40), vp.Y / (h + 40)), 0.5, 1.15)
end

local function openPuzzle()
	local phases = {}
	for i = 1, PINS do
		phases[i] = math.random() * 2 * math.pi
		pins[i].BackgroundColor3 = IDLE
	end
	local p: Puzzle = { active = 1, phases = phases, began = os.clock(), lastPress = 0, done = false }
	puzzle = p
	local kind = device()
	keysLabel.Text = if kind == "pad" then "Press A" elseif kind == "keys" then "Press E or Space" else "Tap PICK"
	fitToScreen()
	fit.Position = UDim2.fromScale(0.5, 0.5)
	Panels.opened(PANEL_NAME, closePuzzle)
	gui.Enabled = true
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
		local t = os.clock() - p.began
		for i = p.active, PINS do
			pins[i].Position = UDim2.new(0.5, 0, 0, pinTop(i, t, p.phases))
		end
		local left = math.max(0, 1 - t / Constants.ARREST_PUZZLE_SECONDS)
		timerFill.Size = UDim2.fromScale(left, 1)
		if left <= 0 then
			finish(false)
		end
	end)
end

pickButton.Activated:Connect(press)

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

local function setCuffed(on: boolean)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local control = controls()
	if on then
		if control then
			control:Disable()
		end
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if animator and Constants.CUFFED_ANIMATION ~= "rbxassetid://0" and not cuffedTrack then
			local animation = Instance.new("Animation")
			animation.AnimationId = Constants.CUFFED_ANIMATION
			local track = animator:LoadAnimation(animation)
			track.Priority = Enum.AnimationPriority.Action3
			track.Looped = true
			track:Play(0.2)
			cuffedTrack = track
		end
		local at = player:GetAttribute("CuffedAt")
		task.spawn(showPrompt, if typeof(at) == "number" then at else Workspace:GetServerTimeNow())
	else
		hidePrompt()
		closePuzzle()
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

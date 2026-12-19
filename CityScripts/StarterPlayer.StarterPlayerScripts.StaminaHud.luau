-- Stamina bar, anchored to the top-centre of the viewport.
--
-- The server owns stamina (see ServerScriptService.Movement.Scripts.SprintAuthority) and publishes
-- it as an attribute roughly ten times a second. Ten updates a second is far too coarse to drive a
-- bar directly, so this runs the SAME drain/regen maths locally every frame for instant, lag-free
-- feedback and treats each replicated value as ground truth: a small disagreement is eased away, a
-- large one is snapped. That is the same client-predicted / server-reconciled arrangement the
-- blaster uses for its raycasts.
--
-- Styling follows the blaster HUD (ReplicatedStorage.Blaster.Scripts.GuiController.BlasterGui):
-- half-transparent black plate, 4px corner radius, white fill, 20px screen padding.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.Movement.Constants)
-- Borrowed rather than duplicated: the small-screen scaling threshold is a game-wide HUD rule that
-- the blaster UI already defines (and takes from the default touch controls).
local BlasterConstants = require(ReplicatedStorage.Blaster.Constants)
local staminaStep = require(ReplicatedStorage.Movement.Scripts.staminaStep)
local disconnectAndClear = require(ReplicatedStorage.Utility.disconnectAndClear)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local fadeTweenInfo = TweenInfo.new(Constants.HUD_FADE_TWEEN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local colorTweenInfo = TweenInfo.new(Constants.HUD_FILL_TWEEN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- ============================================
-- GUI
-- ============================================
-- The visual shell is cloned from ReplicatedStorage.GuiTemplates.StaminaBar rather than built
-- here, so its colours/size/position can be edited directly in Studio's Explorer without touching
-- this script. Everything below still drives it through the same `bar`/`fill`/`uiScale` variables.
local gui = Instance.new("ScreenGui")
gui.Name = "StaminaGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local guiTemplates = ReplicatedStorage:WaitForChild("GuiTemplates")
local bar = guiTemplates:WaitForChild("StaminaBar"):Clone()
bar.Parent = gui

local fill = bar:WaitForChild("Fill")
local uiScale = bar:WaitForChild("UIScale")
-- A CanvasGroup composites its CHILDREN through GroupTransparency, but a UIStroke on the group
-- itself is drawn on the group's own border and is not part of that composite -- so fading the bar
-- out left its outline hanging on screen. It has to be faded explicitly, in step with the group.
local stroke = bar:FindFirstChildOfClass("UIStroke")
-- The template ships GroupTransparency = 1 (hidden) but the stroke at Transparency = 0, so without
-- this the outline is visible from spawn until the first sprint.
if stroke then
	stroke.Transparency = 1
end

gui.Parent = playerGui

-- UI 2.0 (2026-12-19, Claude Design board 03): the bar sits centred over the hotbar, shown only while it is used
-- (Constants.HUD_HIDE_WHEN_FULL), not at the top centre (the wanted stars and the robbery card live there now).
local HudLayout = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("HudLayout"))
local Panels = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Panels"))
local function placeBar()
	if Panels.hudAway() then
		return
	end
	HudLayout.place(bar, HudLayout.stamina())
end
HudLayout.changed:Connect(placeBar)
Panels.onChanged(function()
	task.delay(0.4, placeBar)
end)
task.defer(placeBar)

-- ============================================
-- STATE
-- ============================================
-- The locally predicted stamina. `serverStamina` is the last value the server published, used as
-- the reconciliation target.
local predicted = staminaStep.newState()
local serverStamina: number? = nil

local rootPart: BasePart? = nil
-- Rebound on every respawn, so this must not hold connections that outlive one character.
local characterConnections = {}

local visible = false
local lockedShown = false
local fadeTween: Tween? = nil
local strokeTween: Tween? = nil
local colorTween: Tween? = nil

local function setVisible(shouldShow: boolean)
	if shouldShow == visible then
		return
	end
	visible = shouldShow

	if fadeTween then
		fadeTween:Cancel()
	end
	local target = if shouldShow then 0 else 1
	fadeTween = TweenService:Create(bar, fadeTweenInfo, { GroupTransparency = target })
	fadeTween:Play()

	if strokeTween then
		strokeTween:Cancel()
	end
	if stroke then
		strokeTween = TweenService:Create(stroke, fadeTweenInfo, { Transparency = target })
		strokeTween:Play()
	end
end

-- Colour feedback for the lockout, so a player whose sprint stops responding can see why.
local function setLockedAppearance(locked: boolean)
	if locked == lockedShown then
		return
	end
	lockedShown = locked

	if colorTween then
		colorTween:Cancel()
	end
	local targetColor = if locked then Constants.HUD_LOCKED_COLOR else Constants.HUD_FILL_COLOR
	colorTween = TweenService:Create(fill, colorTweenInfo, { BackgroundColor3 = targetColor })
	colorTween:Play()
end

local function updateScale()
	local minScreenSize = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y)
	local isSmallScreen = minScreenSize < BlasterConstants.UI_SMALL_SCREEN_THRESHOLD
	uiScale.Scale = if isSmallScreen then BlasterConstants.UI_SMALL_SCREEN_SCALE else 1
end

-- ============================================
-- CHARACTER BINDING
-- ============================================
local function onServerStaminaChanged()
	if not rootPart then
		return
	end
	local value = rootPart:GetAttribute(Constants.STAMINA_ATTRIBUTE)
	if typeof(value) == "number" then
		serverStamina = value
	end
end

local function onServerCanSprintChanged()
	if not rootPart then
		return
	end
	-- Lockout is the server's call, so the prediction adopts it directly rather than inferring it.
	predicted.lockedOut = rootPart:GetAttribute(Constants.CAN_SPRINT_ATTRIBUTE) == false
end

local function onCharacterAdded(character: Model)
	disconnectAndClear(characterConnections)

	local newRootPart = character:WaitForChild("HumanoidRootPart", 10)
	if not newRootPart or not newRootPart:IsA("BasePart") then
		rootPart = nil
		return
	end
	rootPart = newRootPart

	predicted = staminaStep.newState()
	serverStamina = nil

	table.insert(
		characterConnections,
		newRootPart:GetAttributeChangedSignal(Constants.STAMINA_ATTRIBUTE):Connect(onServerStaminaChanged)
	)
	table.insert(
		characterConnections,
		newRootPart:GetAttributeChangedSignal(Constants.CAN_SPRINT_ATTRIBUTE):Connect(onServerCanSprintChanged)
	)

	onServerStaminaChanged()
	onServerCanSprintChanged()
end

if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end
player.CharacterAdded:Connect(onCharacterAdded)

-- ============================================
-- PREDICT / RECONCILE / RENDER
-- ============================================
local function onRenderStep(deltaTime: number)
	if not rootPart or not rootPart.Parent then
		setVisible(false)
		return
	end

	-- Sprint state comes from the shared IsSprinting attribute -- the same one source of truth the
	-- server drains against -- so the prediction cannot disagree with it about whether the player
	-- is sprinting.
	local wantsSprint = rootPart:GetAttribute(Constants.SPRINTING_ATTRIBUTE) == true
	local velocity = rootPart.AssemblyLinearVelocity
	local horizontalSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local isMovingFast = horizontalSpeed >= Constants.MIN_DRAIN_SPEED

	staminaStep.step(predicted, wantsSprint, isMovingFast, deltaTime)

	-- Reconcile against the server: snap on a big disagreement, ease away a small one so routine
	-- jitter never shows up as a visible jump in the bar.
	if serverStamina then
		local drift = serverStamina - predicted.stamina
		if math.abs(drift) > Constants.CLIENT_RECONCILE_TOLERANCE then
			predicted.stamina = serverStamina
		else
			predicted.stamina += drift * math.min(Constants.CLIENT_RECONCILE_SPEED * deltaTime, 1)
		end
	end

	local fraction = math.clamp(predicted.stamina / Constants.MAX_STAMINA, 0, 1)
	fill.Size = UDim2.fromScale(fraction, 1)

	setLockedAppearance(predicted.lockedOut)

	-- Default: the bar is only on screen while stamina matters. Set HUD_HIDE_WHEN_FULL to false in
	-- ReplicatedStorage.Movement.Constants for an always-visible bar; nothing else depends on this.
	local isFull = fraction >= 0.999
	setVisible(not Constants.HUD_HIDE_WHEN_FULL or predicted.lockedOut or not isFull)
end

gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
updateScale()

RunService.RenderStepped:Connect(onRenderStep)

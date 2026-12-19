--!strict
-- The custom ProximityPrompt face, shared by the "FPS System" and "Robbery System" places.
-- The EXECUTABLE CODE is identical in both copies -- keep it that way, so merging is a folder union.
--
-- Figma "05 · ProximityPrompt": a circular plate carrying just the key letter. Holding fills it
-- from the bottom like liquid rising. No action or object text.
--
-- WHY THERE ARE NO IMAGES HERE ANY MORE.
-- The plate and the liquid used to be two COINCIDENT rounded slices stacked on top of each other.
-- Both carried antialiased edges, so along their shared silhouette the liquid's alpha fell below 1
-- and the plate underneath showed through it -- a ~1px rim that tracked the fill exactly. Four
-- attempts only changed that rim's colour (dark plate, then the slate stroke, then dark plate
-- again); none could remove it, because stacking two soft-edged shapes ALWAYS bleeds the lower one
-- through the upper one's edge.
--
-- So nothing is stacked now. One CanvasGroup owns the silhouette: its UICorner rounds the group's
-- rendered output and its UIStroke draws the border. Inside sit two PLAIN rectangles -- a dark
-- backdrop and the rising fill -- which never touch the silhouette at all. One shape, one soft
-- edge, nothing underneath it. That also drops both uploaded slices and leaves 4 instances.

local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local Kit = require(script.Parent:WaitForChild("Kit"))

local PromptUI = {}

-- Kept only so a future caller can still find the art; nothing here draws them any more.
PromptUI.Assets = {}

local PLATE = 52
local BOX = 70 -- room for the kit halo (GLOW_SPREAD) inside the clipping group
-- Half the size on each axis makes the group a full circle. The liquid inside stays a plain
-- rectangle -- the group's corner is what gives it the curve, so the fill follows the circle for
-- free and there is still nothing stacked on the silhouette.
local CORNER = UDim.new(0.5, 0)

local ACCENT = Color3.fromRGB(255, 210, 46) -- UI 2.0: the yellow hold ring (board 03)
local BACKDROP = Color3.fromRGB(34, 53, 122) -- UI 2.0 (2026-12-19, board 03): midnight navy plate
local BORDER = Color3.fromRGB(10, 16, 48) -- UI 2.0 ink rim
-- Exactly what 45% accent over the backdrop used to composite to, so the filled look is unchanged.
local LIQUID = Color3.fromRGB(255, 178, 30) -- UI 2.0: the hold fills yellow (the main action)

local SHOW_TWEEN = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local HIDE_TWEEN = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local LIFT_TWEEN = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local SHOW_SCALE, HIDE_SCALE = 0.82, 0.88
-- The lift is a swell of the WHOLE prompt. The letter deliberately does not move with it: nudging
-- it inside a circle just pushes it off centre, which reads as a wobble rather than a lift.
local LIFT_SCALE = 1.07

-- A faint accent halo, the same "this is live" cue the world status billboards give a robbery
-- location. Drawn as a stroke on an empty, slightly larger circle: that hugs the disc exactly and
-- needs no radial-gradient image. It brightens with the lift so hovering or holding reads as the
-- prompt waking up.
local GLOW_SPREAD = 8
local GLOW_THICKNESS = 3
local GLOW_REST, GLOW_LIFTED = 0.82, 0.55

function PromptUI.keyText(prompt: ProximityPrompt): string
	local code = prompt.KeyboardKeyCode
	if code == Enum.KeyCode.Unknown then
		return "E"
	end
	local name = code.Name
	if #name > 3 then
		name = name:sub(1, 3)
	end
	return name:upper()
end

-- Builds the billboard for one prompt. Handle: show / hide / setProgress / setLifted / destroy.
function PromptUI.create(prompt: ProximityPrompt, parentGui: Instance)
	local adornee = prompt.Parent
	if not adornee or not (adornee:IsA("BasePart") or adornee:IsA("Attachment")) then
		return nil
	end

	-- 2026-12-01: a prompt marked PromptLabel shows its ActionText in a kit pill right of the disc (a car's Drive and
	-- Ride: "E" alone did not say what it does). The disc stays over the prompt's part either way.
	local labelText = if prompt:GetAttribute("PromptLabel") and prompt.ActionText ~= "" then string.upper(prompt.ActionText) else nil
	local labelW = if labelText then math.max(70, math.ceil(TextService:GetTextSize(labelText, 16, Enum.Font.FredokaOne, Vector2.new(400, 40)).X) + 30) else 0
	local W = BOX + labelW

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "PromptUI"
	billboard.Adornee = adornee
	billboard.Size = UDim2.fromOffset(W, BOX)
	billboard.SizeOffset = Vector2.new((W - BOX) / 2 / W, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.ResetOnSpawn = false
	-- BillboardGui gates input for its whole subtree and defaults to off, so the plate below would
	-- never see the cursor without this.
	billboard.Active = true
	billboard.MaxDistance = prompt.MaxActivationDistance + 10
	billboard.Parent = parentGui

	-- The group IS the plate: it owns the rounded silhouette, the border, and the fade.
	local root = Instance.new("CanvasGroup")
	root.Name = "Root"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	-- The group is BOX, not PLATE, so the halo has room inside it -- a CanvasGroup renders its
	-- children into a texture its own size and anything past that is cut off. (+ the label's width when labelled)
	root.Size = UDim2.fromOffset(W, BOX)
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.GroupTransparency = 1
	root.Parent = billboard

	local scale = Instance.new("UIScale")
	scale.Scale = SHOW_SCALE
	scale.Parent = root

	-- GUI revamp (2026-12-01): the prompt is drawn from the kit (UI.Kit), no shapes: a soft lime halo
	-- behind a RoundNavy disc, and the hold fills a RoundLime disc up from the bottom inside a clip.
	local glow = Instance.new("ImageLabel")
	glow.Name = "Glow"
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.new(0, BOX / 2, 0.5, 0)
	glow.Size = UDim2.fromOffset(PLATE + GLOW_SPREAD * 2, PLATE + GLOW_SPREAD * 2)
	glow.BackgroundTransparency = 1
	Kit.setImage(glow, "RoundLime")
	glow.ImageTransparency = GLOW_REST
	glow.Parent = root

	local disc = Instance.new("ImageLabel")
	disc.Name = "Disc"
	disc.AnchorPoint = Vector2.new(0.5, 0.5)
	disc.Position = UDim2.new(0, BOX / 2, 0.5, 0)
	disc.Size = UDim2.fromOffset(PLATE, PLATE)
	disc.ZIndex = 2
	disc.BackgroundTransparency = 1
	Kit.setImage(disc, "RoundNavy")
	disc.Parent = root

	-- The hold fill: a clip anchored at the disc's bottom grows upward; the lime disc inside it is
	-- pinned to the clip's bottom, so its lower part shows as the level rises.
	local fillClip = Instance.new("Frame")
	fillClip.Name = "Fill"
	fillClip.AnchorPoint = Vector2.new(0.5, 1)
	fillClip.Position = UDim2.new(0, BOX / 2, 0.5, PLATE / 2)
	fillClip.Size = UDim2.fromOffset(PLATE, 0)
	fillClip.BackgroundTransparency = 1
	fillClip.ClipsDescendants = true
	fillClip.ZIndex = 3
	fillClip.Parent = root
	local liquid = Instance.new("ImageLabel")
	liquid.Name = "Liquid"
	liquid.AnchorPoint = Vector2.new(0.5, 1)
	liquid.Position = UDim2.fromScale(0.5, 1)
	liquid.Size = UDim2.fromOffset(PLATE, PLATE)
	liquid.BackgroundTransparency = 1
	Kit.setImage(liquid, "RoundLime")
	liquid.ZIndex = 3
	liquid.Parent = fillClip

	local key = Instance.new("TextLabel")
	key.Name = "Key"
	key.AnchorPoint = Vector2.new(0.5, 0.5)
	key.Position = UDim2.new(0, BOX / 2, 0.5, 0)
	key.Size = UDim2.fromOffset(PLATE, PLATE)
	key.BackgroundTransparency = 1
	key.BorderSizePixel = 0
	key.Text = PromptUI.keyText(prompt)
	-- white with the kit's dark outline: readable on the navy disc and on the lime fill alike
	key.TextColor3 = Color3.new(1, 1, 1)
	key.TextScaled = true
	key.ZIndex = 4
	key.Parent = root
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, math.floor(PLATE * 0.20))
	pad.PaddingBottom = UDim.new(0, math.floor(PLATE * 0.20))
	pad.PaddingLeft = UDim.new(0, math.floor(PLATE * 0.16))
	pad.PaddingRight = UDim.new(0, math.floor(PLATE * 0.16))
	pad.Parent = key
	Kit.text(key)
	local keyStroke = key:FindFirstChild("KitStroke") :: UIStroke?
	if keyStroke then
		keyStroke.Thickness = 2.5
	end

	if labelText then
		local label = Instance.new("TextLabel")
		label.Name = "Action"
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.new(0, BOX - 8, 0.5, 0)
		label.Size = UDim2.fromOffset(labelW - 4, 32)
		label.BackgroundTransparency = 1
		label.Text = labelText
		label.TextSize = 16
		label.TextColor3 = Color3.new(1, 1, 1)
		label.ZIndex = 1
		label.Parent = root
		Kit.skin(label, "PillNavy", { always = true })
		Kit.text(label)
	end

	local handle = {}
	local fadeTween: Tween? = nil
	local lastHeight = -1
	local lifted = false

	local function fadeTo(alpha: number, info: TweenInfo): Tween
		if fadeTween then
			fadeTween:Cancel()
		end
		fadeTween = TweenService:Create(root, info, { GroupTransparency = alpha })
		;(fadeTween :: Tween):Play()
		return fadeTween :: Tween
	end

	-- Assigned straight rather than tweened: the caller feeds a fresh value every frame from the
	-- hold's elapsed time, so a tween would only fight it.
	function handle.setProgress(alpha: number)
		local p = math.clamp(alpha, 0, 1)
		if p == lastHeight then
			return
		end
		lastHeight = p
		fillClip.Size = UDim2.fromOffset(PLATE, math.floor(PLATE * p + 0.5))
	end

	-- Hover and hold share one visual state: the letter rises and the prompt swells a little.
	function handle.setLifted(on: boolean)
		if on == lifted then
			return
		end
		lifted = on
		TweenService:Create(scale, LIFT_TWEEN, { Scale = on and LIFT_SCALE or 1 }):Play()
		TweenService:Create(glow, LIFT_TWEEN, {
			ImageTransparency = on and GLOW_LIFTED or GLOW_REST,
		}):Play()
	end

	function handle.show()
		fadeTo(0, SHOW_TWEEN)
		TweenService:Create(scale, SHOW_TWEEN, { Scale = lifted and LIFT_SCALE or 1 }):Play()
	end

	-- Fades out and only then destroys, so a prompt leaving range animates away instead of popping.
	function handle.hide(onDone: (() -> ())?)
		local tween = fadeTo(1, HIDE_TWEEN)
		TweenService:Create(scale, HIDE_TWEEN, { Scale = HIDE_SCALE }):Play()
		tween.Completed:Connect(function()
			if onDone then
				onDone()
			end
		end)
	end

	function handle.destroy()
		if fadeTween then
			fadeTween:Cancel()
		end
		billboard:Destroy()
	end

	root.MouseEnter:Connect(function() handle.setLifted(true) end)
	root.MouseLeave:Connect(function() handle.setLifted(false) end)

	-- A tap holds the prompt (2026-12-01): a Custom style prompt has no touch target of its own, so on phones and
	-- tablets no prompt could be used. Touch only: on a PC the key does it, and a click there is the gun's.
	root.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.Touch or not prompt.ClickablePrompt then
			return
		end
		prompt:InputHoldBegin()
		local ended: RBXScriptConnection
		ended = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
				ended:Disconnect()
				prompt:InputHoldEnd()
			end
		end)
	end)

	handle.billboard = billboard
	handle.setProgress(0)
	return handle
end

PromptUI.BOX = BOX
PromptUI.PLATE = PLATE

return PromptUI

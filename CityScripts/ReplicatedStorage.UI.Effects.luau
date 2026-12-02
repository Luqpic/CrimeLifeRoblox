--!strict
-- Hover / press motion for GuiButtons, paired with UI.Sounds.
--
-- SHARED MODULE. This file is kept byte-identical in the "FPS System" and "Robbery System" places
-- and must stay that way: it is the convergence point for UI feel across both, so that merging them
-- is a folder union rather than a reconciliation. Change it in one place, copy it to the other.
--
-- The three styles below are the motions the two places had grown independently:
--   "rotate"  was FPS System's HoverAndClick -- a tilt, for buttons that sit in rows
--   "bounce"  was FPS System's HudButtonEffects / BounceOnClick -- a grow, for standalone icons
--   "tint"    darken in place, for artwork that must not move
-- The constants are copied from those originals, so a button that already had one of these motions
-- is visually unchanged by being routed through here.
--
-- `opts.visual` exists because many buttons are TRANSPARENT HIT TARGETS laid over artwork baked
-- into a panel image -- tweening the invisible button moves nothing a player can see, so the effect
-- has to be able to animate a DIFFERENT node than the one it listens on.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Sounds = require(ReplicatedStorage.UI.Sounds)

-- "rotate" -- from FPS System's HoverAndClick. A tilt rather than a grow, chosen there because a
-- 1.1x swing on a wide button visibly shoves its neighbour. Correct default for our dialog buttons,
-- which sit in rows (YES/NO, x2/x4).
local ROTATE = {
	hoverScale = 1.02, clickScale = 0.98, hoverRot = 4,
	tweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
}
-- "bounce" -- from FPS System's HudButtonEffects. Bigger grow plus an up/down/settle press. Suits
-- small standalone icon buttons with nothing beside them (our close X, the duffel "+").
local BOUNCE = {
	hoverScale = 1.1, bounceUp = -0.02, bounceDown = 0.02,
	tweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
}
-- "tint" -- darken in place, no motion. For a button that sits INSIDE a packed widget (the duffel
-- capacity "+"), where growing or tilting would collide with the fill bar beside it.
-- ImageColor3 MULTIPLIES, so a grey below 1.0 darkens the artwork's own colour without needing a
-- second asset -- which is exactly "a slightly darker shade of the original".
local TINT = {
	hover = Color3.new(0.80, 0.80, 0.80),
	press = Color3.new(0.64, 0.64, 0.64),
	rest  = Color3.new(1, 1, 1),
	tweenInfo = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
}

-- a wide button (over WIDE.ratio as wide as tall) pops through a UIScale instead of the tilt
local WIDE = { ratio = 1.8, hover = 1.04, press = 0.96 }
local function isWide(visual: GuiObject, base: UDim2): boolean
	local size = visual.AbsoluteSize
	if size.X > 0 and size.Y > 0 then
		return size.X / size.Y > WIDE.ratio
	end
	return base.X.Scale == 0 and base.Y.Scale == 0 and base.Y.Offset > 0 and base.X.Offset / base.Y.Offset > WIDE.ratio
end

local Effects = {}

local function scaled(base: UDim2, scale: number): UDim2
	return UDim2.new(
		base.X.Scale * scale, base.X.Offset * scale,
		base.Y.Scale * scale, base.Y.Offset * scale
	)
end

-- button: the node that receives input. visual: the node that actually moves (defaults to button).
-- style: "rotate" (default) or "bounce". sound: defaults true.
function Effects.bind(button: GuiButton, opts: { visual: GuiObject?, style: string?, sound: boolean? }?)
	opts = opts or {}
	local visual: GuiObject = (opts.visual :: GuiObject?) or button
	local style = opts.style or "rotate"

	-- Captured once, at bind time, so a click landing mid-hover-tween cannot bake the enlarged size
	-- in as the new resting size -- which is how this kind of effect usually ends up creeping.
	local baseSize = visual.Size
	local basePosition = visual.Position
	local baseRotation = visual.Rotation
	local isClicking = false

	-- Snap back to rest, cancelling anything in flight.
	--
	-- This exists because MouseLeave is NOT guaranteed. Focus mode disables the ambient HUD's
	-- ScreenGui the moment a modal opens, and a disabled ScreenGui never delivers MouseLeave -- so a
	-- button clicked while hovered (the duffel "+", which opens the upgrade dialog) would be left
	-- stranded in its hover state and still look pressed when the HUD came back. Anything that can
	-- hide a hovered button out from under it has to be able to reset it.
	local activeTween: Tween? = nil
	local hoverPop: UIScale? = nil
	local function play(tween: Tween)
		if activeTween then activeTween:Cancel() end
		activeTween = tween
		tween:Play()
	end
	local function resetToRest()
		if activeTween then
			activeTween:Cancel()
			activeTween = nil
		end
		-- Position only when a bounce was moving it (2026-12-01): a button its controller places after this bind (the
		-- ADMIN button, laid out by AdminPanelController) was sent back to its bind-time spot on every hide and show,
		-- which put ADMIN on top of the CAR button.
		if isClicking then
			visual.Position = basePosition
		end
		isClicking = false
		if hoverPop then
			hoverPop.Scale = 1
		end
		visual.Size = baseSize
		visual.Rotation = baseRotation
		if visual:IsA("ImageLabel") or visual:IsA("ImageButton") then
			visual.ImageColor3 = Color3.new(1, 1, 1)
		end
	end

	local screen = button:FindFirstAncestorWhichIsA("ScreenGui")
	if screen then
		screen:GetPropertyChangedSignal("Enabled"):Connect(function()
			if not screen.Enabled then resetToRest() end
		end)
	end
	-- Same hazard via the other route: a panel hidden by Visible rather than by its ScreenGui.
	button:GetPropertyChangedSignal("Visible"):Connect(function()
		if not button.Visible then resetToRest() end
	end)

	if style == "tint" then
		-- Guarded: a tint has nothing to drive on a node with no ImageColor3.
		if not visual:IsA("ImageLabel") and not visual:IsA("ImageButton") then
			warn("[UI.Effects] tint style needs an Image node, got " .. visual.ClassName .. " for " .. button.Name)
		else
			local function tintTo(color: Color3)
				return TweenService:Create(visual, TINT.tweenInfo, { ImageColor3 = color })
			end
			button.MouseEnter:Connect(function() play(tintTo(TINT.hover)) end)
			button.MouseLeave:Connect(function() play(tintTo(TINT.rest)) end)
			button.MouseButton1Down:Connect(function() play(tintTo(TINT.press)) end)
			button.MouseButton1Up:Connect(function() play(tintTo(TINT.hover)) end)
		end
	elseif style == "bounce" then
		local function sizeTween(scale: number): Tween
			return TweenService:Create(visual, BOUNCE.tweenInfo, { Size = scaled(baseSize, scale) })
		end
		local function positionTween(offset: number): Tween
			return TweenService:Create(visual, BOUNCE.tweenInfo, {
				Position = UDim2.new(basePosition.X.Scale, basePosition.X.Offset,
					basePosition.Y.Scale + offset, basePosition.Y.Offset),
			})
		end
		button.MouseEnter:Connect(function()
			if not isClicking then play(sizeTween(BOUNCE.hoverScale)) end
		end)
		button.MouseLeave:Connect(function()
			if not isClicking then play(sizeTween(1)) end
		end)
		button.MouseButton1Click:Connect(function()
			if not isClicking then
				basePosition = visual.Position -- (where its controller has it now, not where it was at bind)
			end
			isClicking = true
			local steps = { sizeTween(1), positionTween(BOUNCE.bounceUp),
			                positionTween(BOUNCE.bounceDown), positionTween(0) }
			steps[1]:Play()
			for i = 1, #steps - 1 do
				steps[i].Completed:Connect(function() steps[i + 1]:Play() end)
			end
			steps[#steps].Completed:Connect(function() isClicking = false end)
		end)
	elseif isWide(visual, baseSize) and not visual:FindFirstChildOfClass("UIScale") then
		-- 2026-12-01 (developer: "When I put my cursor on the crate green button, it shrinks horizontally"): a wide button
		-- pops evenly through its own UIScale, no tilt and no Size change (a wide chamfered skin tilted 4 degrees read as
		-- squeezed); square buttons keep the tilt below.
		local pop = Instance.new("UIScale")
		pop.Name = "HoverPop"
		pop.Parent = visual
		hoverPop = pop
		local function scaleTo(v: number): Tween
			return TweenService:Create(pop, ROTATE.tweenInfo, { Scale = v })
		end
		button.MouseEnter:Connect(function()
			play(scaleTo(WIDE.hover))
		end)
		button.MouseLeave:Connect(function()
			play(scaleTo(1))
		end)
		button.MouseButton1Click:Connect(function()
			local press = scaleTo(WIDE.press)
			play(press)
			press.Completed:Connect(function(state)
				if state == Enum.PlaybackState.Completed then
					play(scaleTo(1))
				end
			end)
		end)
	else
		local function makeTween(scale: number, rot: number): Tween
			return TweenService:Create(visual, ROTATE.tweenInfo,
				{ Size = scaled(baseSize, scale), Rotation = baseRotation + rot })
		end
		button.MouseEnter:Connect(function()
			play(makeTween(ROTATE.hoverScale, ROTATE.hoverRot))
		end)
		button.MouseLeave:Connect(function()
			play(makeTween(1, 0))
		end)
		button.MouseButton1Click:Connect(function()
			local press = makeTween(ROTATE.clickScale, -ROTATE.hoverRot)
			play(press)
			press.Completed:Connect(function(state)
				-- Only settle back if the press actually finished; a Cancel (from resetToRest)
				-- must not then start a settle tween on a button already snapped to rest.
				if state == Enum.PlaybackState.Completed then
					play(makeTween(1, 0))
				end
			end)
		end)
	end

	if opts.sound ~= false then
		Sounds.bind(button)
	end
	return button
end

-- The close "X" contract, shared by both places.
--
-- Everything that makes a close button a close button lives here -- which slice it draws, how big
-- it is, and how it moves -- because the alternative is what these two places already did: five
-- panels in one and four in the other, each with its own size, its own corner radius and its own
-- (or no) hover, all nominally "the X button". A panel that wants a close button asks for these
-- rather than choosing its own.
Effects.CLOSE_IMAGE = "rbxassetid://79437146374039"
Effects.CLOSE_SIZE = 36

-- A tab (2026-12-02, developer: "I want the tab to be connected to the inner frame so when it bounces back, you will see a
-- gap. Hence I suggest when you hover your mouse, it switches color (fades) and when you click, it switches color without
-- bouncing but the icon will bounce as usual"): the tab never moves or scales. Hovering fades the selected look (the kit's
-- TabOn) in over it; a click switches the look at once (its controller sets the state); its icon keeps IconFx's bounce.
local TAB_FADE = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
function Effects.bindTab(tab: GuiButton, selected: () -> boolean)
	local fade = tab:FindFirstChild("HoverFade") :: ImageLabel?
	if not fade then
		local n = Instance.new("ImageLabel")
		n.Name = "HoverFade"
		n.BackgroundTransparency = 1
		n.Size = UDim2.fromScale(1, 1)
		n.ImageTransparency = 1
		n.Active = false
		n.ZIndex = tab.ZIndex
		local Kit = require(script.Parent:WaitForChild("Kit"))
		Kit.setImage(n, "TabOn")
		n.Parent = tab
		fade = n
	end
	local glow = fade :: ImageLabel
	local function to(t: number)
		TweenService:Create(glow, TAB_FADE, { ImageTransparency = t }):Play()
	end
	tab.MouseEnter:Connect(function()
		if not selected() then
			to(0.45)
			Sounds.hover():Play()
		end
	end)
	tab.MouseLeave:Connect(function()
		to(1)
	end)
	tab.Activated:Connect(function()
		glow.ImageTransparency = 1
		Sounds.click():Play()
	end)
end

function Effects.bindClose(button: GuiButton): GuiButton
	return Effects.bind(button, { style = "bounce" })
end

-- From FPS System's StrokeHover: thicken an existing UIStroke on hover. Used for our native
-- (non-baked) elements that already carry a stroke, e.g. the word-scramble letter tiles.
function Effects.bindStrokeHover(button: GuiButton, stroke: UIStroke?)
	local target = stroke or button:FindFirstChildOfClass("UIStroke")
	if not target then
		return button
	end
	local base = target.Thickness
	local info = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	button.MouseEnter:Connect(function()
		Sounds.hover():Play()
		TweenService:Create(target, info, { Thickness = base + 2 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(target, info, { Thickness = base }):Play()
	end)
	return button
end

-- A card under the pointer (2026-12-02, developer: "I want that cursor white glow that happens in the crate menu to also
-- happen on the weapons menu, and the cards will also react to it similar to crates menu"; picker "Button glow on
-- hover"): a soft white glow fades up behind the card's art (1.6 times its size, centred on it; the whole card when it
-- has none), and the art lifts and tips (its UIScale "HoverScale" to 1.1 and 6 degrees), as the crate cards' chest
-- does. Shared by the crate and weapon cards. Touch has no hover: nothing changes there. A second call does nothing.
local CARD_HOVER = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
function Effects.bindCard(card: GuiObject, art: GuiObject?)
	if card:GetAttribute("CardHoverBound") then
		return card
	end
	card:SetAttribute("CardHoverBound", true)
	local Kit = require(script.Parent:WaitForChild("Kit")) :: any
	local glow = Instance.new("ImageLabel")
	glow.Name = "HoverGlow"
	glow.BackgroundTransparency = 1
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Image = Kit.PIECES.GlowSoft.id
	glow.ImageColor3 = Color3.new(1, 1, 1)
	glow.ImageTransparency = 1
	if art and art.Parent then
		-- behind the art, centred on it: its sibling, one layer under it
		local a, p, z = art.AnchorPoint, art.Position, art.Size
		glow.Position = UDim2.new(p.X.Scale + z.X.Scale * (0.5 - a.X), p.X.Offset + z.X.Offset * (0.5 - a.X),
			p.Y.Scale + z.Y.Scale * (0.5 - a.Y), p.Y.Offset + z.Y.Offset * (0.5 - a.Y))
		glow.Size = UDim2.new(z.X.Scale * 1.6, z.X.Offset * 1.6, z.Y.Scale * 1.6, z.Y.Offset * 1.6)
		glow.ZIndex = art.ZIndex - 1
		glow.Parent = art.Parent
	else
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.fromScale(1, 1)
		glow.ZIndex = 0 -- over the kit's skin (-1), under the card's art and text
		glow.Parent = card
	end
	local lift: UIScale? = nil
	local rest = 0
	if art then
		lift = art:FindFirstChild("HoverScale") :: UIScale?
		if not lift then
			local s = Instance.new("UIScale")
			s.Name = "HoverScale"
			s.Parent = art
			lift = s
		end
		rest = art.Rotation
	end
	card.MouseEnter:Connect(function()
		TweenService:Create(glow, CARD_HOVER, { ImageTransparency = 0.55 }):Play()
		if art and lift then
			TweenService:Create(lift, CARD_HOVER, { Scale = 1.1 }):Play()
			TweenService:Create(art, CARD_HOVER, { Rotation = rest - 6 }):Play()
		end
	end)
	card.MouseLeave:Connect(function()
		TweenService:Create(glow, CARD_HOVER, { ImageTransparency = 1 }):Play()
		if art and lift then
			TweenService:Create(lift, CARD_HOVER, { Scale = 1 }):Play()
			TweenService:Create(art, CARD_HOVER, { Rotation = rest }):Play()
		end
	end)
	return card
end

return Effects

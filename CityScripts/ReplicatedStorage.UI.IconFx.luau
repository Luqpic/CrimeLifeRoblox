--!strict
-- Icons that move (2026-12-01; developer: "make the icons interactive"; picked "Shared pop + themed flourish", "React to
-- changes", "Label on hover").
--   IconFx.place(parent, name, props?) -> ImageLabel: puts icon `name` (UI.Icons) in `parent` as child "Icon" (or
--     updates it) and marks it (attribute IconName) so the binder makes it move.
--   IconFx.bind(button, icon): hover lifts and tilts the icon, a press squashes it and it pops back, and each icon has
--     its own small move on hover and on a tap (FLOURISH below).
--   IconFx.react(icon): the status move (a value changed): coins flip, the star spins, the bag jiggles...
--   IconFx.label(button, text): a kit tooltip beside the button on hover or a long press (its own top layer, so the
--     minimap and cash display never cover it).
-- Every move is on the icon's own UIScale, Rotation and Position (from its rest pose), never the button's: layouts and
-- the button's own hover effects are left alone.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Icons = require(script.Parent:WaitForChild("Icons")) :: { [string]: string }
local Kit = require(script.Parent:WaitForChild("Kit"))

local IconFx = {}
IconFx.ICONS = Icons

type Rest = { position: UDim2, size: UDim2, rotation: number }
local rest: { [GuiObject]: Rest } = setmetatable({}, { __mode = "k" }) :: any
local running: { [GuiObject]: { Tween } } = setmetatable({}, { __mode = "k" }) :: any
local bound: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function restOf(icon: GuiObject): Rest
	local r = rest[icon]
	if not r then
		r = { position = icon.Position, size = icon.Size, rotation = icon.Rotation }
		rest[icon] = r
	end
	return r
end

local function scaleOf(icon: GuiObject): UIScale
	local s = icon:FindFirstChild("IconScale") :: UIScale?
	if not s then
		local n = Instance.new("UIScale")
		n.Name = "IconScale"
		n.Parent = icon
		s = n
	end
	return s :: UIScale
end

local function stop(icon: GuiObject)
	for _, t in running[icon] or {} do
		t:Cancel()
	end
	running[icon] = {}
end

-- A chain of tween steps on the icon: { time, props, style? }. Positions are offsets from rest; rotations are degrees
-- added to rest; `size` is { x, y } factors of the rest size (a flip squashes x); `scale` drives the UIScale.
type Step = { t: number, scale: number?, rot: number?, dx: number?, dy: number?, sx: number?, sy: number?, style: Enum.EasingStyle? }
local function play(icon: GuiObject, steps: { Step })
	stop(icon)
	local r = restOf(icon)
	local scale = scaleOf(icon)
	local list = running[icon]
	local i = 0
	local function nextStep()
		i += 1
		local s = steps[i]
		if not s or not icon.Parent then
			return
		end
		local info = TweenInfo.new(s.t, s.style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local goal: { [string]: any } = {
			Rotation = r.rotation + (s.rot or 0),
			Position = r.position + UDim2.fromOffset(s.dx or 0, s.dy or 0),
			Size = UDim2.new(r.size.X.Scale * (s.sx or 1), r.size.X.Offset * (s.sx or 1), r.size.Y.Scale * (s.sy or 1), r.size.Y.Offset * (s.sy or 1)),
		}
		local a = TweenService:Create(icon, info, goal)
		table.insert(list, a)
		if s.scale then
			local b = TweenService:Create(scale, info, { Scale = s.scale })
			table.insert(list, b)
			b:Play()
		end
		a.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				nextStep()
			end
		end)
		a:Play()
	end
	nextStep()
end

local BACK = Enum.EasingStyle.Back
-- Each icon's own move (developer picked "themed flourish"). Ends on rest (scale left to the caller's state).
local GROUPS: { [string]: string } = {
	Crates = "hop", CrateStandard = "hop", CratePremium = "hop", Supplier = "jiggle", Duffel = "jiggle",
	Weapons = "recoil", Pistol = "recoil", Rifle = "recoil", SMG = "recoil", Shotgun = "recoil", Sniper = "recoil", RPG = "recoil",
	Melee = "swing", Cash = "flip", PlayerCard = "flip", CashShop = "flutter", Quests = "unroll", Store = "roll",
	Admin = "bob", Crew = "bob", Vip = "bob", Handcuffs = "shake", Friends = "bob", Players = "bob", QuestGiver = "bob", Map = "unfold", Key = "turn",
	XP = "spin", LevelUp = "jump", Upgrade = "jump", Spray = "shake", Timer = "tick", Skull = "chatter",
	Check = "pop", EyeOpen = "blink", EyeClosed = "blink", Server = "shake", Settings = "spin",
	Burger = "hop", Fuel = "hop", Slots = "shake", Bank = "bob", News = "bob", Reload = "spin", Aim = "pop",
	Roll = "spin", Sprint = "roll", Crouch = "jiggle", Getaway = "roll", Garage = "roll", Bullet = "recoil",
	Wire = "shake", Keypad = "pop", Fingerprint = "pop", Lockpick = "turn", Hack = "shake", Safe = "turn",
}
local MOVES: { [string]: { Step } } = {
	hop = { { t = 0.1, dy = -9, rot = -6 }, { t = 0.12, dy = 0, rot = 6 }, { t = 0.18, dy = 0, rot = 0, style = BACK } },
	recoil = { { t = 0.05, dx = -6, rot = -16 }, { t = 0.25, dx = 0, rot = 0, style = BACK } },
	swing = { { t = 0.12, rot = -32 }, { t = 0.14, rot = 12 }, { t = 0.2, rot = 0, style = BACK } },
	flip = { { t = 0.1, sx = 0.05 }, { t = 0.1, sx = 1 }, { t = 0.1, sx = 0.05 }, { t = 0.12, sx = 1 } },
	flutter = { { t = 0.06, rot = -9 }, { t = 0.06, rot = 9 }, { t = 0.06, rot = -6 }, { t = 0.12, rot = 0 } },
	unroll = { { t = 0.12, rot = -12, sx = 1.12 }, { t = 0.12, rot = 10 }, { t = 0.16, rot = 0, sx = 1, style = BACK } },
	roll = { { t = 0.14, dx = 7, rot = 8 }, { t = 0.22, dx = 0, rot = 0, style = BACK } },
	bob = { { t = 0.12, dy = -7 }, { t = 0.22, dy = 0, style = BACK } },
	unfold = { { t = 0.1, sx = 0.6 }, { t = 0.18, sx = 1, style = BACK } },
	turn = { { t = 0.16, rot = 70 }, { t = 0.24, rot = 0, style = BACK } },
	spin = { { t = 0.35, rot = 360 }, { t = 0, rot = 0 } },
	jump = { { t = 0.12, dy = -11, scale = 1.25 }, { t = 0.22, dy = 0, style = BACK } },
	shake = { { t = 0.04, dx = -3 }, { t = 0.04, dx = 3 }, { t = 0.04, dx = -3 }, { t = 0.04, dx = 3 }, { t = 0.06, dx = 0 } },
	tick = { { t = 0.05, rot = -14 }, { t = 0.05, rot = 14 }, { t = 0.05, rot = -10 }, { t = 0.08, rot = 0 } },
	chatter = { { t = 0.05, rot = 10, dy = -2 }, { t = 0.05, rot = -10 }, { t = 0.05, rot = 8 }, { t = 0.08, rot = 0, dy = 0 } },
	jiggle = { { t = 0.08, sx = 1.15, sy = 0.88 }, { t = 0.08, sx = 0.9, sy = 1.1 }, { t = 0.16, sx = 1, sy = 1, style = BACK } },
	pop = { { t = 0.08, scale = 1.3 }, { t = 0.2, scale = 1, style = BACK } },
	blink = { { t = 0.07, sy = 0.1 }, { t = 0.12, sy = 1 } },
	wiggle = { { t = 0.06, rot = -8 }, { t = 0.06, rot = 8 }, { t = 0.1, rot = 0 } },
}

local function nameOf(icon: GuiObject): string
	return tostring(icon:GetAttribute("IconName") or "")
end

function IconFx.flourish(icon: GuiObject)
	play(icon, MOVES[GROUPS[nameOf(icon)] or "wiggle"])
end

-- The status move: the same flourish, a little bigger (a pop around it).
function IconFx.react(icon: GuiObject)
	local scale = scaleOf(icon)
	scale.Scale = 1.25
	TweenService:Create(scale, TweenInfo.new(0.3, BACK, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	IconFx.flourish(icon)
end

function IconFx.place(parent: Instance, name: string, props: { [string]: any }?): ImageLabel
	local icon = parent:FindFirstChild("Icon") :: ImageLabel?
	if not (icon and icon:IsA("ImageLabel")) then
		local n = Instance.new("ImageLabel")
		n.Name = "Icon"
		n.BackgroundTransparency = 1
		n.ScaleType = Enum.ScaleType.Fit
		n.AnchorPoint = Vector2.new(0.5, 0.5)
		n.Position = UDim2.fromScale(0.5, 0.5)
		n.Size = UDim2.fromScale(0.8, 0.8)
		n.Parent = parent
		icon = n
	end
	local i = icon :: ImageLabel
	i.Image = Icons[name] or ""
	i.ImageColor3 = Color3.new(1, 1, 1)
	i:SetAttribute("IconName", name)
	for k, v in props or {} do
		(i :: any)[k] = v
	end
	rest[i] = nil -- re-read the rest pose on the next move
	return i
end

-- Swap an icon to another name in place (the eye opening and shutting), with its move.
function IconFx.swap(icon: ImageLabel, name: string)
	if icon:GetAttribute("IconName") == name then
		return
	end
	icon.Image = Icons[name] or icon.Image
	icon:SetAttribute("IconName", name)
	IconFx.flourish(icon)
end

local HOVER = TweenInfo.new(0.18, BACK, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.ButtonA
end

function IconFx.bind(button: GuiButton, icon: GuiObject)
	if bound[icon] then
		return
	end
	bound[icon] = true
	local scale = scaleOf(icon)
	local hovering = false
	button.MouseEnter:Connect(function()
		hovering = true
		TweenService:Create(scale, HOVER, { Scale = 1.15 }):Play()
		IconFx.flourish(icon)
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		TweenService:Create(scale, HOVER, { Scale = 1 }):Play()
	end)
	button.InputBegan:Connect(function(input)
		if isPress(input) then
			TweenService:Create(scale, PRESS, { Scale = 0.82 }):Play()
		end
	end)
	button.InputEnded:Connect(function(input)
		if isPress(input) then
			local pop = TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.25 })
			pop.Completed:Once(function()
				TweenService:Create(scale, HOVER, { Scale = if hovering then 1.15 else 1 }):Play()
			end)
			pop:Play()
		end
	end)
	button.Activated:Connect(function()
		IconFx.flourish(icon)
	end)
end

-- An icon on no button (a title, a chip, a badge): hovering it plays its move.
function IconFx.hover(icon: GuiObject)
	if bound[icon] then
		return
	end
	bound[icon] = true
	icon.MouseEnter:Connect(function()
		IconFx.flourish(icon)
	end)
end

-- Tooltips live on one top layer so nothing on the HUD covers them.
local tipLayer: ScreenGui? = nil
local function layer(): ScreenGui?
	if tipLayer and tipLayer.Parent then
		return tipLayer
	end
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return nil
	end
	local g = Instance.new("ScreenGui")
	g.Name = "IconTips"
	g.DisplayOrder = 60
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.Parent = pg
	tipLayer = g
	return g
end

-- side "right" (default, the HUD column) or "above" (a row of tabs, where a label beside would cover the next tab).
function IconFx.label(button: GuiButton, text: string, side: string?)
	if bound[button] then
		return
	end
	bound[button] = true
	local tip: TextLabel? = nil
	local function show()
		local l = layer()
		-- (UI 2.2, 2026-12-20: a button whose word went onto its face drops its HoverLabel, and its tip goes with it; the
		-- developer: "Remove the" CREW pill beside the CREW tile)
		local asked = button:GetAttribute("HoverLabel")
		if not l or not button.Visible or typeof(asked) ~= "string" or asked == "" then
			return
		end
		if not tip then
			local t = Instance.new("TextLabel")
			t.Name = "Tip"
			t.BackgroundTransparency = 1
			t.AnchorPoint = if side == "above" then Vector2.new(0.5, 1) else Vector2.new(0, 0.5)
			t.AutomaticSize = Enum.AutomaticSize.X
			t.Size = UDim2.fromOffset(0, 30)
			t.Text = text
			t.TextSize = 16
			t.TextColor3 = Color3.new(1, 1, 1)
			t.ZIndex = 5
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
			pad.Parent = t
			local pop = Instance.new("UIScale")
			pop.Name = "Pop"
			pop.Parent = t
			t.Parent = l
			Kit.skin(t, "Tooltip", { always = true })
			Kit.text(t)
			tip = t
		end
		local t = tip :: TextLabel
		-- the button's HoverLabel is read each time, so a label that changes (a weapon's stat) stays current
		local live = button:GetAttribute("HoverLabel")
		t.Text = if typeof(live) == "string" and live ~= "" then live else text
		local p, s = button.AbsolutePosition, button.AbsoluteSize
		local inset = l.AbsolutePosition
		t.Position = if side == "above"
			then UDim2.fromOffset(p.X + s.X / 2 - inset.X, p.Y - 6 - inset.Y)
			else UDim2.fromOffset(p.X + s.X + 8 - inset.X, p.Y + s.Y / 2 - inset.Y)
		t.Visible = true
		local pop = t:FindFirstChild("Pop") :: UIScale
		pop.Scale = 0.7
		TweenService:Create(pop, HOVER, { Scale = 1 }):Play()
	end
	local function hide()
		if tip then
			tip.Visible = false
		end
	end
	button.MouseEnter:Connect(show)
	button.MouseLeave:Connect(hide)
	button.TouchLongPress:Connect(function(_, state)
		if state == Enum.UserInputState.Begin then
			show()
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			hide()
		end
	end)
	button:GetPropertyChangedSignal("Visible"):Connect(hide)
	button.Activated:Connect(hide)
	-- 2026-12-01: a button that slides out from under a still cursor gets no MouseLeave (the HUD going away for a
	-- panel left "ADMIN" over the crate panel): the tip goes once the cursor is no longer over the button
	button:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		if not tip or not tip.Visible then
			return
		end
		local m = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
		local p, sz = button.AbsolutePosition, button.AbsoluteSize
		if m.X < p.X or m.Y < p.Y or m.X > p.X + sz.X or m.Y > p.Y + sz.Y then
			hide()
		end
	end)
end

return IconFx

--!strict
-- Puzzle feedback (2026-12-01; developer: "rework them make them look more interactive", picked "Full juice").
-- Every heist puzzle button lifts on hover and squashes on press (KitSkinner binds them); the puzzle controllers
-- call burst() on a success (drawn kit sparks and a gold flash), fail() on a mistake (red flash on the device and a
-- shake) and pulse() on the last seconds of a timer. All motion is UIScale / ImageTransparency: layout never moves.

local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent:WaitForChild("Kit"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local PuzzleFx = {}

local HOVER, PRESS = 1.06, 0.92
local QUICK = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local bound: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Hover lift and press squash. A button that already owns a UIScale (UI.Effects, a pop) is left to it: two scales
-- on one element fight.
function PuzzleFx.bindButton(button: GuiButton)
	if bound[button] then
		return
	end
	bound[button] = true
	if button:FindFirstChildOfClass("UIScale") then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Name = "FxScale"
	scale.Parent = button
	local hovering = false
	local function to(v: number)
		TweenService:Create(scale, QUICK, { Scale = v }):Play()
	end
	button.MouseEnter:Connect(function()
		hovering = true
		to(HOVER)
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		to(1)
	end)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA then
			to(PRESS)
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA then
			to(if hovering then HOVER else 1)
		end
	end)
end

-- Effects draw on their own always-on top layer, not inside the puzzle: a solve closes the puzzle the same frame
-- its burst starts, and sparks inside a closing GUI would vanish with it. Returns `o`'s centre in that layer.
local fxLayer: ScreenGui? = nil
local function layerOf(o: GuiObject): (LayerCollector?, Vector2)
	if not fxLayer or not fxLayer.Parent then
		local player = game:GetService("Players").LocalPlayer
		local pg = player and player:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return nil, Vector2.zero
		end
		local layer = Instance.new("ScreenGui")
		layer.Name = "PuzzleFxLayer"
		layer.DisplayOrder = 100
		layer.ResetOnSpawn = false
		layer.Parent = pg
		fxLayer = layer
	end
	local layer = fxLayer :: ScreenGui
	return layer, o.AbsolutePosition + o.AbsoluteSize / 2 - layer.AbsolutePosition
end

local function spark(layer: LayerCollector, at: Vector2, size: number, rotation: number): ImageLabel
	local s = Instance.new("ImageLabel")
	s.Name = "FxSpark"
	s.BackgroundTransparency = 1
	Kit.setImage(s, "Spark")
	s.AnchorPoint = Vector2.new(0.5, 0.5)
	s.Position = UDim2.fromOffset(at.X, at.Y)
	s.Size = UDim2.fromOffset(size, size)
	s.Rotation = rotation
	s.ZIndex = 50
	s:SetAttribute("UITransitionIgnore", true)
	s.Parent = layer
	return s
end

-- Success: a gold star flash on `o` and sparks flying out of it. `strength` 0.5 for small wins (one wire), 1 for
-- the solve.
function PuzzleFx.burst(o: GuiObject, strength: number?)
	local k = strength or 1
	local layer, at = layerOf(o)
	if not layer then
		return
	end
	local flash = spark(layer, at, 20, 0)
	TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(180 * k, 180 * k),
		Rotation = 45,
		ImageTransparency = 1,
	}):Play()
	for i = 1, math.max(3, math.floor(8 * k)) do
		local a = (i / (8 * k)) * math.pi * 2 + math.random() * 0.6
		local dist = (70 + math.random() * 70) * k
		local s = spark(layer, at, (18 + math.random() * 16) * k, math.random(0, 90))
		TweenService:Create(s, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(at.X + math.cos(a) * dist, at.Y + math.sin(a) * dist),
			Rotation = s.Rotation + 120,
			ImageTransparency = 1,
		}):Play()
		task.delay(0.6, function()
			s:Destroy()
		end)
	end
	task.delay(0.5, function()
		flash:Destroy()
	end)
end

-- The picture that IS the device: its kit image (own or KitSkin).
local function picture(o: GuiObject): ImageLabel?
	if o:GetAttribute("KitOwnImage") and (o:IsA("ImageLabel") or o:IsA("ImageButton")) then
		return o :: any
	end
	return o:FindFirstChild("KitSkin") :: ImageLabel?
end

-- Mistake: the device flashes red and shakes. `silent` when the caller plays its own sound.
function PuzzleFx.fail(o: GuiObject, silent: boolean?)
	if not silent then
		Sounds.denied():Play()
	end
	local pic = picture(o)
	if pic and pic.ImageColor3 == Color3.new(1, 1, 1) then
		pic.ImageColor3 = Color3.fromRGB(255, 120, 120)
		TweenService:Create(pic, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			ImageColor3 = Color3.new(1, 1, 1),
		}):Play()
	end
	local rest = o.Position
	local tween = TweenService:Create(o, TweenInfo.new(0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 3, true), {
		Position = rest + UDim2.fromOffset(9, 0),
	})
	tween.Completed:Once(function()
		o.Position = rest
	end)
	tween:Play()
end

-- A quick swell, for a timer's last seconds.
function PuzzleFx.pulse(o: GuiObject)
	local scale = o:FindFirstChild("FxPulse") :: UIScale?
	if not scale then
		if o:FindFirstChildOfClass("UIScale") then
			return
		end
		local s = Instance.new("UIScale")
		s.Name = "FxPulse"
		s.Parent = o
		scale = s
	end
	local sc = scale :: UIScale
	sc.Scale = 1.15
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

return PuzzleFx

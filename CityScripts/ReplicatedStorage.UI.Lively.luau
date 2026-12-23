--!strict
-- A comic button answers the pointer (2026-12-23, developer: "ensure the buttons in the 3d GUI are responsive as well like
-- when I hover my mouse"): it lifts and tips under it, squashes when pressed and springs back, with the hover and click
-- sounds. Through a UIScale named "Hover", never Size: pages resize their buttons per state (UI.Effects.bind puts the first
-- size back). For buttons on UI.TiltStage pages and full screen comic menus; HUD and windows keep UI.Effects.
--   Lively.bind(button, { visual = button.Icon, grow = 1.07, tip = -2, over = function(on) end })
--   Lively.rest(root)   when a page leaves under the pointer (it gets no MouseLeave)
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Lively = {}

local HOVER = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local resting: { [Instance]: () -> () } = setmetatable({}, { __mode = "k" }) :: any

export type Options = { visual: GuiObject?, grow: number?, tip: number?, over: ((boolean) -> ())?, quiet: boolean? }

function Lively.bind(button: GuiButton, options: Options?)
	if resting[button] then
		return -- once per button (rows are rebuilt by some controllers)
	end
	local opts: Options = options or {}
	local visual, grow, tip, over = opts.visual or button, opts.grow or 1.06, opts.tip or -1.5, opts.over
	button.AutoButtonColor = false
	local size = visual:FindFirstChild("Hover") :: UIScale?
	if not size then
		local s = Instance.new("UIScale")
		s.Name = "Hover"
		s.Parent = visual
		size = s
	end
	local rest = visual.Rotation
	local hovered = false
	local function to(scale: number, turn: number, info: TweenInfo)
		TweenService:Create(size :: UIScale, info, { Scale = scale }):Play()
		TweenService:Create(visual, info, { Rotation = rest + turn }):Play()
	end
	local function settle()
		to(if hovered then grow else 1, if hovered then tip else 0, HOVER)
	end
	local function hover(on: boolean)
		if hovered == on then
			return
		end
		hovered = on
		settle()
		if over then
			over(on)
		end
	end
	button.MouseEnter:Connect(function()
		hover(true)
	end)
	button.MouseLeave:Connect(function()
		hover(false)
	end)
	button.SelectionGained:Connect(function() -- a gamepad's pick lifts it too
		hover(true)
	end)
	button.SelectionLost:Connect(function()
		hover(false)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.93, -tip * 0.5, PRESS)
	end)
	button.MouseButton1Up:Connect(settle)
	if not opts.quiet then
		Sounds.bind(button)
	end
	resting[button] = function()
		hover(false)
	end
end

function Lively.rest(root: Instance)
	for button, stop in resting do
		if button:IsDescendantOf(root) then
			stop()
		end
	end
end

-- A gamepad starts on the first button of `root`, `after` s from now: UI.Panels picks one as a window opens, tilted pages
-- come in later (2026-12-23, the store and the profile).
function Lively.padTo(root: Instance, after: number)
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then
		return
	end
	task.delay(after, function()
		local gui = root:FindFirstAncestorWhichIsA("LayerCollector")
		if gui and gui.Enabled then
			GuiService:Select(root)
		end
	end)
end

return Lively

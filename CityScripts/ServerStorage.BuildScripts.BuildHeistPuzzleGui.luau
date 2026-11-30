-- Re-runnable Edit build of StarterGui.HeistPuzzleGui (2026-11-30): the three new heist puzzles' screens, laid out
-- from the Claude Design canvas "Heist Puzzles" (https://claude.ai/artifact/178Qpkjek2JjXKxyx6tkcQ) in the city's
-- panel look (UITheme: panel, line, inset, lime accent, Montserrat Heavy titles, Roboto Condensed). Keeps the
-- HeistPuzzleController LocalScript. Every frame is hidden; the controller shows one at a time.
--   require(game.ServerStorage.BuildScripts.BuildHeistPuzzleGui)()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local UITheme = require(ReplicatedStorage.SharedSystems.UITheme)
local C, F = UITheme.Color, UITheme.Font
local SOFT = Color3.fromRGB(201, 206, 218) -- body text on the dark panel

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end
local function corner(parent: Instance, r: number, scale: number?)
	new("UICorner", { CornerRadius = UDim.new(scale or 0, r) }, parent)
end
local function stroke(parent: Instance, color: Color3, thickness: number)
	new("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end
local function text(parent: Instance, name: string, value: string, font: Font, size: number, color: Color3, props: { [string]: any }): TextLabel
	local label = new("TextLabel", {
		Name = name, Text = value, FontFace = font, TextSize = size, TextColor3 = color,
		BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	for k, v in props do
		(label :: any)[k] = v
	end
	return label
end

-- A panel: header (title, subtitle, pill, close), footer (hint, mistakes), and a body the caller fills.
local function panel(gui: ScreenGui, name: string, w: number, h: number, title: string, subtitle: string, hint: string, footerRight: number): Frame
	local frame = new("Frame", {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = C.panel, BorderSizePixel = 0, Visible = false,
	}, gui)
	corner(frame, 18)
	stroke(frame, C.line, 2)
	text(frame, "Title", title, F.Display, 22, C.accent, { Position = UDim2.fromOffset(24, 20), Size = UDim2.fromOffset(w - 230, 26) })
	text(frame, "Subtitle", subtitle, F.UI, 14, C.muted, { Position = UDim2.fromOffset(24, 48), Size = UDim2.fromOffset(w - 230, 18) })
	local pill = new("Frame", {
		Name = "Pill", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -72, 0, 22), Size = UDim2.fromOffset(124, 34),
		BackgroundColor3 = C.deep, BorderSizePixel = 0,
	}, frame)
	corner(pill, 1, 0.5)
	stroke(pill, C.line, 1.5)
	text(pill, "Label", "0:20", F.Display, 15, C.white, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
	local close = StarterGui.CrateGui.Panel.Select.Close:Clone()
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -24, 0, 21)
	close.Parent = frame
	text(frame, "Hint", hint, F.UI, 15, SOFT, {
		Position = UDim2.new(0, 24, 1, -46), Size = UDim2.new(1, -24 - footerRight, 0, 36), TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	local mistakes = new("Frame", {
		Name = "Mistakes", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24 - (footerRight - 160), 1, -20),
		Size = UDim2.fromOffset(136, 20), BackgroundTransparency = 1,
	}, frame)
	text(mistakes, "Label", "MISTAKES", F.UI, 13, C.muted, { Size = UDim2.fromOffset(70, 20) })
	for i = 1, 3 do
		local dot = new("Frame", {
			Name = "D" .. i, Position = UDim2.fromOffset(76 + (i - 1) * 20, 3), Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = C.danger, BackgroundTransparency = 1, BorderSizePixel = 0,
		}, mistakes)
		corner(dot, 1, 0.5)
		stroke(dot, C.line, 2)
	end
	return frame
end

local WIRE_COLORS = {
	Red = Color3.fromRGB(255, 90, 90),
	Blue = Color3.fromRGB(76, 141, 255),
	Yellow = Color3.fromRGB(255, 210, 63),
	Green = Color3.fromRGB(61, 220, 132),
	Purple = Color3.fromRGB(190, 120, 255),
}

return function()
	local old = StarterGui:FindFirstChild("HeistPuzzleGui")
	local controller = old and old:FindFirstChild("HeistPuzzleController")
	if controller then
		controller.Parent = nil
	end
	if old then
		old:Destroy()
	end
	local gui = new("ScreenGui", {
		Name = "HeistPuzzleGui", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 20,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Enabled = true,
	})

	-- Wire splice: 640 x 440. Body 592 x 290; up to 5 plugs on the left, 5 sockets on the right; wires drawn between.
	local wire = panel(gui, "WireSplice", 640, 440, "WIRE SPLICE", "Bank · Terminal 1", "Pick a wire, then the socket of the same colour.", 180)
	local wireBody = new("Frame", {
		Name = "Body", Position = UDim2.fromOffset(24, 84), Size = UDim2.fromOffset(592, 290),
		BackgroundColor3 = C.inset, BorderSizePixel = 0, ClipsDescendants = true,
	}, wire)
	corner(wireBody, 12)
	stroke(wireBody, C.line, 1)
	new("Folder", { Name = "Wires" }, wireBody)
	local live = new("Frame", { Name = "Live", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.white, BorderSizePixel = 0, Visible = false, ZIndex = 2 }, wireBody)
	corner(live, 5)
	local order = { "Red", "Blue", "Yellow", "Green", "Purple" }
	for i = 1, 5 do
		local y = 14 + (i - 1) * 54
		local plug = new("TextButton", {
			Name = "L" .. i, Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(96, 40), AutoButtonColor = false,
			BackgroundColor3 = WIRE_COLORS[order[i]], BorderSizePixel = 0, Text = string.upper(order[i]), FontFace = F.UI,
			TextSize = 14, TextColor3 = C.deep, ZIndex = 3,
		}, wireBody)
		corner(plug, 8)
		stroke(plug, C.white, 0)
		local socket = new("TextButton", {
			Name = "R" .. i, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, y), Size = UDim2.fromOffset(96, 40),
			AutoButtonColor = false, BackgroundColor3 = WIRE_COLORS[order[i]], BackgroundTransparency = 1, BorderSizePixel = 0,
			Text = string.upper(order[i]), FontFace = F.UI, TextSize = 14, TextColor3 = SOFT, ZIndex = 3,
		}, wireBody)
		corner(socket, 8)
		stroke(socket, WIRE_COLORS[order[i]], 3)
	end

	-- Pattern memory: 560 x 500. A status bar (WATCH / YOUR TURN and one segment a round), then a 3 x 3 keypad.
	local memory = panel(gui, "PatternMemory", 560, 500, "PATTERN MEMORY", "Bank · Terminal 2", "Watch the pads light up, then press them in the same order.", 180)
	local status = new("Frame", {
		Name = "Status", Position = UDim2.fromOffset(24, 84), Size = UDim2.fromOffset(512, 40),
		BackgroundColor3 = C.deep, BorderSizePixel = 0,
	}, memory)
	corner(status, 10)
	stroke(status, C.line, 1)
	text(status, "Label", "WATCH", F.Display, 15, C.accent, { Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(200, 40) })
	local progress = new("Frame", {
		Name = "Progress", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(170, 6),
		BackgroundTransparency = 1,
	}, status)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, progress)
	for i = 1, 6 do
		local seg = new("Frame", { Name = "S" .. i, LayoutOrder = i, Size = UDim2.fromOffset(22, 6), BackgroundColor3 = C.line, BorderSizePixel = 0 }, progress)
		corner(seg, 3)
	end
	local pads = new("Frame", { Name = "Pads", Position = UDim2.fromOffset(64, 136), Size = UDim2.fromOffset(432, 306), BackgroundTransparency = 1 }, memory)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(136, 94), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, pads)
	for i = 1, 9 do
		local pad = new("TextButton", {
			Name = "P" .. i, LayoutOrder = i, AutoButtonColor = false, BackgroundColor3 = C.raised, BorderSizePixel = 0,
			Text = tostring(i), FontFace = F.Display, TextSize = 22, TextColor3 = C.muted,
		}, pads)
		corner(pad, 14)
		stroke(pad, C.line, 2)
	end

	-- Fingerprint match: 760 x 480. The target print on the left; 8 pieces (4 x 2) on the right; CHECK at the bottom right.
	local finger = panel(gui, "Fingerprint", 760, 480, "FINGERPRINT MATCH", "Bank · Vault door", "Pick the 4 pieces that come from the target print, then CHECK.", 340)
	text(finger, "TargetLabel", "TARGET", F.UI, 13, C.muted, { Position = UDim2.fromOffset(24, 84), Size = UDim2.fromOffset(250, 18) })
	local targetBox = new("Frame", {
		Name = "Target", Position = UDim2.fromOffset(24, 108), Size = UDim2.fromOffset(250, 314),
		BackgroundColor3 = C.inset, BorderSizePixel = 0, ClipsDescendants = true,
	}, finger)
	corner(targetBox, 12)
	stroke(targetBox, C.line, 1)
	new("Frame", { Name = "Print", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(200, 240), BackgroundTransparency = 1 }, targetBox)
	text(finger, "PickLabel", "PICK THE 4 PIECES OF THE TARGET (0 / 4)", F.UI, 13, C.muted, { Position = UDim2.fromOffset(294, 84), Size = UDim2.fromOffset(442, 18) })
	local grid = new("Frame", { Name = "Pieces", Position = UDim2.fromOffset(294, 108), Size = UDim2.fromOffset(442, 266), BackgroundTransparency = 1 }, finger)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(103, 128), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i = 1, 8 do
		local piece = new("TextButton", {
			Name = "Piece" .. i, LayoutOrder = i, AutoButtonColor = false, BackgroundColor3 = C.inset, BorderSizePixel = 0,
			Text = "", ClipsDescendants = true,
		}, grid)
		corner(piece, 10)
		stroke(piece, C.line, 3)
		new("Frame", {
			Name = "View", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(96, 96),
			BackgroundTransparency = 1, ClipsDescendants = true,
		}, piece)
	end
	local check = new("TextButton", {
		Name = "Check", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -16), Size = UDim2.fromOffset(140, 44),
		AutoButtonColor = false, BackgroundColor3 = C.accent, BorderSizePixel = 0, Text = "CHECK", FontFace = F.Display, TextSize = 16,
		TextColor3 = C.deep,
	}, finger)
	corner(check, 12)

	if controller then
		controller.Parent = gui
	end
	gui.Parent = StarterGui
	return gui
end

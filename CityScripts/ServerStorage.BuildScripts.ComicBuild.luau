--!strict
-- Building blocks for a full screen comic menu, for the Edit builders (BuildCrateStreetGui and the other Build...Gui
-- modules): tilted pages, neon signs, ink words, chips and buttons, all in units (UI.TiltStage: 1180 x 600 fit any screen; at
-- 16:9 the screen is 1180 x 664). Pieces come from UI.Kit. Labels carry KitSkip: their letters are drawn here (Luckiest
-- Guy, ink outline), not restyled by the kit's text pass. Client scripts never require this: they read what was built.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Kit = require(ReplicatedStorage.UI.Kit)
local Icons = require(ReplicatedStorage.UI.Icons) :: { [string]: string }
local TiltStage = require(ReplicatedStorage.UI.TiltStage)

local C = {}

local INK = Color3.fromRGB(11, 10, 23)
local WHITE = Color3.new(1, 1, 1)
local YELLOW = Color3.fromRGB(255, 210, 46)
local FACE = Font.new(Kit.DISPLAY)
local MIDDLE = Vector2.new(0.5, 0.5)

function C.new(class: string, name: string, parent: Instance, props: { [string]: any }): any
	local o = Instance.new(class)
	o.Name = name
	if o:IsA("GuiObject") then
		o.BackgroundTransparency = 1
		o.BorderSizePixel = 0
	end
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end

-- x, y = the middle of the piece, in units from the parent's top left
function C.box(x: number, y: number, w: number, h: number): { [string]: any }
	return { AnchorPoint = MIDDLE, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }
end

function C.with(props: { [string]: any }, more: { [string]: any }): { [string]: any }
	local out = table.clone(props)
	for k, v in more do
		out[k] = v
	end
	return out
end

function C.paint(o: any, piece: string, weight: number?)
	local p = Kit.PIECES[piece]
	o.Image = p.id
	if p.slice then
		o.ScaleType = Enum.ScaleType.Slice
		o.SliceCenter = p.slice
		o:SetAttribute("Weight", weight or 1)
	else
		o.ScaleType = Enum.ScaleType.Fit
	end
	return o
end

function C.picture(name: string, parent: Instance, piece: string, at: { [string]: any }, z: number, weight: number?): ImageLabel
	return C.paint(C.new("ImageLabel", name, parent, C.with(at, { ZIndex = z })), piece, weight)
end

function C.icon(name: string, parent: Instance, image: string, at: { [string]: any }, z: number): ImageLabel
	return C.new("ImageLabel", name, parent, C.with(at, { ZIndex = z, Image = image, ScaleType = Enum.ScaleType.Fit }))
end

-- Is this spot bare paper? (a bar, a button or a coloured panel in between: no)
local function onPaper(parent: Instance): boolean
	local at: Instance? = parent
	while at and at:IsA("GuiObject") do
		if at:FindFirstChild("Paper") then
			return true
		end
		if at:IsA("ImageLabel") or at:IsA("ImageButton") or at.BackgroundTransparency < 1 or at:FindFirstChild("Panel") or at:FindFirstChild("Bar") then
			return false
		end
		at = at.Parent
	end
	return false
end

-- Luckiest Guy sits 0.14 of its size above the line's middle (Kit.INK): the padding brings the capitals back to the middle.
-- Words on a page's paper are plain ink, whatever is asked (2026-12-23, developer: "clean and not bloated ... easily
-- readable"): 16 to 1 against the paper, no outline; a badge or an icon beside them carries the colour.
function C.word(name: string, parent: Instance, text: string, size: number, at: { [string]: any }, z: number,
	color: Color3?, outline: number?, align: Enum.TextXAlignment?): TextLabel
	if onPaper(parent) then
		color, outline = INK, 0
	end
	local t = C.new("TextLabel", name, parent, C.with(at, {
		ZIndex = z, Text = text, TextSize = size, TextScaled = true, FontFace = FACE, TextColor3 = color or WHITE,
		TextXAlignment = align or Enum.TextXAlignment.Center,
	}))
	t:SetAttribute("KitSkip", true)
	C.new("UITextSizeConstraint", "Cap", t, { MaxTextSize = size, MinTextSize = 8 }):SetAttribute("Weight", size)
	local drop = math.round(Kit.INK * size)
	C.new("UIPadding", "Ink", t, { PaddingTop = UDim.new(0, drop), PaddingBottom = UDim.new(0, -drop) })
	local w = outline or 3
	if w > 0 then
		local s = C.new("UIStroke", "Outline", t, { Color = INK, Thickness = w, LineJoinMode = Enum.LineJoinMode.Round })
		s:SetAttribute("Weight", w)
	end
	return t
end

function C.button(name: string, parent: Instance, piece: string, at: { [string]: any }, z: number): ImageButton
	local b = C.new("ImageButton", name, parent, C.with(at, { ZIndex = z, AutoButtonColor = false }))
	return C.paint(b, piece)
end

function C.slot(gui: Instance, name: string, units: Vector2, anchor: Vector2, at: UDim2, z: number, more: { [string]: any }): Frame
	local s = C.new("Frame", name, gui, { AnchorPoint = anchor, ZIndex = z })
	s:SetAttribute("Units", units)
	s:SetAttribute("At", at)
	for k, v in more do
		s:SetAttribute(k, v)
	end
	C.new("UIScale", "Fit", s, {})
	local page = C.new("Frame", "Page", s, { AnchorPoint = MIDDLE, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(units.X, units.Y) })
	C.new("UIScale", "PageScale", page, {})
	return page
end

C.INK, C.WHITE, C.YELLOW = INK, WHITE, YELLOW

-- An empty ScreenGui of that name (the old one goes), `order` = DisplayOrder.
function C.screen(name: string, order: number): ScreenGui
	local old = StarterGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local gui = C.new("ScreenGui", name, StarterGui, {
		ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = order,
	})
	C.new("UIScale", "OptOut", gui, {}) -- UIScaleController leaves a GUI with its own scale alone
	return gui
end

-- The screen's name on a neon sign that hangs from the top of the screen by two chains, in the menu's own colour (a name of
-- Kit.NEON). Level, so it reads at once. Slot "Title"; `Under` = the chains' part, behind Roblox's own buttons.
function C.title(gui: Instance, text: string, colour: string)
	local title = C.slot(gui, "Title", Vector2.new(286, 164), Vector2.zero, UDim2.fromOffset(0, 0), 5,
		{ Under = 62, Low = 146, Tilt = Vector3.new(0, 6, 0), Lean = 3, From = Vector2.new(0, -240) })
	for _, x in { 62, 222 } do
		C.picture("Chain", title, "SignChain", C.box(x, 35, 16, 62), 1)
		C.picture("Chain", title, "SignChain", C.box(x, -25, 16, 62), 1) -- (phones hang it lower: more chain above)
		C.picture("Chain", title, "SignChain", C.box(x, -85, 16, 62), 1)
	end
	local sign = C.new("Frame", "Sign", title, C.with(C.box(142, 104, 236, 84), { ZIndex = 2 }))
	local word = C.word("Text", sign, text, 46, C.box(118, 42, 188, 56), 3, WHITE, 0)
	Kit.neon(sign, word, colour, 1, 1)
	sign.NeonSign:SetAttribute("Weight", 1)
	sign.NeonGlow:SetAttribute("Weight", 1)
	;(word :: any).Neon:SetAttribute("Weight", 2)
end

-- A word on a small yellow plate: FREE, BEST VALUE. x, y = its middle.
function C.tag(name: string, parent: Instance, text: string, x: number, y: number, w: number, z: number): ImageLabel
	local tag = C.picture(name, parent, "SignTag", C.box(x, y, w, 34), z, 0.55)
	C.word("Text", tag, text, 24, C.box(w / 2 - 1, 16, w - 16, 26), 1, INK, 0)
	return tag
end

-- Lamp light behind the one picked thing on a screen (never a second one). Named "Glow".
function C.glow(parent: Instance, x: number, y: number, w: number, h: number, z: number): ImageLabel
	return C.picture("Glow", parent, "LampGlow", C.with(C.box(x, y, w, h), { ScaleType = Enum.ScaleType.Stretch }), z)
end

-- A row of tabs right of the title (the shown one TabOn, the rest TabOff). Slot "Tabs"; each tab a button named as in the
-- list with a "Label". `width` = one tab's (158 for two; fewer units for more: the row has about 460 before the wallet).
function C.tabs(gui: Instance, names: { string }, width: number?): Frame
	local w = width or 158
	local tabs = C.slot(gui, "Tabs", Vector2.new(#names * (w + 5) + 10, 74), Vector2.zero, UDim2.fromOffset(318, 24), 4,
		{ TopBar = "Left", From = Vector2.new(0, -120) })
	for i, name in names do
		local tab = C.button(name, tabs, if i == 1 then "TabOn" else "TabOff", C.box(5 + w / 2 + (i - 1) * (w + 5), 36, w, 56), 1)
		C.word("Label", tab, string.upper(name), 25, C.box(w / 2, 26, w - 22, 38), 2)
	end
	return tabs
end

-- Ink chips (cash, keys...) and the X, top right. Slot "Wallet": a chip per { name, icon, width } with "Icon" and "Value",
-- then "Close". Cash is always { "Cash", Icons.Cash, 160 }.
function C.wallet(gui: Instance, chips: { { any } }): Frame
	local total = 112
	for _, chip in chips do
		total += chip[3] + 40
	end
	local wallet = C.slot(gui, "Wallet", Vector2.new(total, 104), Vector2.new(1, 0), UDim2.new(1, -8, 0, 6), 4, { TopBar = "Right", From = Vector2.new(0, -120) })
	local x = 20
	for _, chip in chips do
		local w = chip[3]
		local c = C.picture(chip[1], wallet, "ChipInk", C.box(x + w / 2, 52, w, 42), 1)
		C.icon("Icon", c, chip[2], C.box(14, 20, 50, 50), 3)
		C.word("Value", c, "0", 29, C.box(w / 2 + 17, 21, w - 50, 36), 2)
		x += w + 40
	end
	local close = C.new("ImageButton", "Close", wallet, C.with(C.box(total - 48, 52, 96, 96), { ZIndex = 2, AutoButtonColor = false }))
	C.picture("X", close, "CloseSquare", C.box(48, 48, 66, 68), 2)
	return wallet
end

-- A paper page leaning in a little from the left or the right edge. The paper's inner line
-- runs about 14 units inside the page's edge: content stays 20 or more inside. Default size 364 x 388 (the picture's).
function C.page(gui: Instance, name: string, side: string, size: Vector2?): Frame
	local u = size or Vector2.new(364, 388)
	local left = side == "Left"
	local page = C.slot(gui, name, u, Vector2.new(if left then 0 else 1, 0.5), UDim2.new(if left then 0 else 1, if left then 20 else -20, 0.5, 26), 2, {
		Tilt = if left then Vector3.new(0, 16, 1.5) else Vector3.new(0, -16, -1.5), Lean = 4,
		From = Vector2.new(if left then -620 else 620, 0),
	})
	C.picture("Paper", page, "Page", C.box(u.X / 2, u.Y / 2, u.X, u.Y), 1)
	return page
end

-- An ink bar across a page (2026-12-23, the store and the profile): its icon, a "Label" and, right, a "Value" (`color`).
-- `fill` = a kit Fill piece for a bar that fills up ("Room.Fill": set its Size's X scale). x = the page's middle.
function C.row(parent: Instance, name: string, x: number, y: number, icon: string, label: string, value: string?, color: Color3?, fill: string?): any
	local bar = C.picture(name, parent, "BarTrack", C.box(x, y, 318, 50), 1)
	local room = C.new("Frame", "Room", bar, { Position = UDim2.fromOffset(5, 4), Size = UDim2.new(1, -10, 1, -10), ZIndex = 1 })
	if fill then
		C.picture("Fill", room, fill, { Size = UDim2.fromScale(0.6, 1) }, 1)
	end
	C.icon("Icon", bar, icon, C.box(28, 24, 42, 42), 3)
	C.word("Label", bar, label, 28, if value then C.box(105, 25, 104, 36) else C.box(180, 25, 250, 36), 2, WHITE, 3.5, Enum.TextXAlignment.Left)
	if value then
		C.word("Value", bar, value, 30, C.box(230, 25, 156, 38), 2, color or WHITE, 3.5, Enum.TextXAlignment.Right)
	end
	return bar
end

-- Laid out for Edit's own viewport, so Edit shows it as a player finds it; switched off (its controller shows it).
function C.finish(gui: ScreenGui)
	local camera = workspace.CurrentCamera
	TiltStage.layout(gui, if camera then camera.ViewportSize else Vector2.new(1920, 1080))
	gui.Enabled = false
end

return C

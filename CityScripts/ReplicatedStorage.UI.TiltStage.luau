--!strict
-- Tilted pages (2026-12-23, "Getaway Comic", developer's pick "Tilt + 3D stage"): a menu's pages are real panels in front
-- of the camera that lean with the mouse. First user: the crate screen (Gacha.CrateStreet).
--
-- One layout, two looks. A ScreenGui holds SLOTS (empty Frames, attributes below); each slot holds one PAGE. On mouse and
-- keyboard a page with a `Tilt` moves into a SurfaceGui on an invisible part that covers its slot's rectangle; on touch
-- and gamepad it stays in its slot (the lighter version: a small Rotation, no lean, no parts). The page is the same
-- instance either way, so a controller keeps its references and never asks which look is on.
--
-- Slot attributes: Units (Vector2, the page's size), At (UDim2, offsets in units), TopBar ("Left" / "Right": clear of
-- Roblox's own buttons), Under (number: hangs below them in its corner instead, this many units of its top behind them;
-- smaller where they take a big part of the screen), Low (units: where
-- that hanging page ends), Clear (units of this page's top it may cover: on a short phone the page moves down for it), Tilt (Vector3, degrees: pitch, yaw, roll), Lean (degrees, 0 = still), From (Vector2, units: where it
-- comes in from), Flat (its scale when it lies flat), FlatTurn (degrees it lies turned then; default the Tilt's roll. A page with a
-- ScrollingFrame needs 0: Roblox clips nothing under a turned parent). A higher ZIndex hangs nearer the camera, so pages overlap in order. One unit =
-- min(width / 1180, height / 600) px. `Weight` is an image's or stroke's thickness, or a text cap's size, in units (a UIScale
-- scales the first two by itself, never the cap).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local TiltStage = {}
TiltStage.__index = TiltStage

local UNITS = Vector2.new(1180, 600)
local DISTANCE = 6 -- studs from the camera to the pages
local SHARP = 1.5 -- canvas pixels per screen pixel: a page seen at an angle stays crisp
local ART = 4 -- the kit's pictures are drawn at 4x
local TEXT_MAX = 100 -- px: Roblox draws no letter bigger, so a canvas grows only until its biggest word gets there
local SMALL = 0.62 -- an `Under` page's scale where Roblox's buttons are taller than 70 units (phones)
local STEP_NAME = "TiltStage"
local IN = TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local OUT = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local SWING = math.rad(55) -- a tilted page swings in like a door

export type Slot = {
	frame: GuiObject, page: GuiObject, fit: UIScale, scale: UIScale, units: Vector2, tilt: Vector3?, lean: number, from: Vector2, flat: number, flatTurn: number, near: number, biggest: number,
	shown: NumberValue, tween: Tween?, part: Part?, gui: SurfaceGui?, rel: CFrame,
}
export type View = typeof(setmetatable({} :: { gui: ScreenGui, slots: { [string]: Slot }, open: boolean, turn: number, fov: number }, TiltStage))

-- Pixels per unit on a screen of this size.
function TiltStage.unit(screen: Vector2): number
	return math.min(screen.X / UNITS.X, screen.Y / UNITS.Y)
end

local CORNERS = { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) }

-- Places a turned page over its slot: `centre` and `size` in px (from the screen's middle, y up), `focal` = px per stud at
-- one stud. The page's opposite edges average to the slot's width and height, each axis on its own: near the screen's side
-- a wide lens pulls things sideways, and the badges came out a third too wide. Returns its CFrame from the camera and its
-- size in studs.
function TiltStage.cover(centre: Vector2, size: Vector2, focal: number, turn: CFrame): (CFrame, Vector2)
	local x, y = centre.X * DISTANCE / focal, centre.Y * DISTANCE / focal
	local w, h = size.X * DISTANCE / focal, size.Y * DISTANCE / focal
	for _ = 1, 10 do
		local rel = CFrame.new(x, y, -DISTANCE) * turn
		local at = {}
		local lo, hi = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
		for i, c in CORNERS do
			local p = rel * Vector3.new(c.X * w / 2, c.Y * h / 2, 0)
			local q = Vector2.new(p.X, p.Y) * (focal / -p.Z)
			at[i] = q
			lo, hi = lo:Min(q), hi:Max(q)
		end
		w *= 2 * size.X / ((at[2] - at[1]).Magnitude + (at[4] - at[3]).Magnitude)
		h *= 2 * size.Y / ((at[3] - at[1]).Magnitude + (at[4] - at[2]).Magnitude)
		local off = centre - (lo + hi) / 2
		x += off.X * DISTANCE / focal
		y += off.Y * DISTANCE / focal
	end
	return CFrame.new(x, y, -DISTANCE) * turn, Vector2.new(w, h)
end

-- The room a ScreenGui has (a GUI that was never on has no size yet: the viewport stands in until it does).
function TiltStage.screen(gui: ScreenGui): Vector2
	local size, camera = gui.AbsoluteSize, workspace.CurrentCamera
	return if size.X > 1 or not camera then size else camera.ViewportSize
end

local function turnOf(tilt: Vector3): CFrame
	return CFrame.fromEulerAnglesYXZ(math.rad(tilt.X), math.rad(tilt.Y), math.rad(tilt.Z))
end

local function weigh(o: Instance, scale: number)
	local weight = o:GetAttribute("Weight")
	if typeof(weight) ~= "number" then
		return
	end
	if o:IsA("ImageLabel") or o:IsA("ImageButton") then
		o.SliceScale = weight / ART -- (a UIScale scales a slice by itself, like a stroke: measured 2026-12-24)
	elseif o:IsA("UIStroke") then
		o.Thickness = weight -- (the page's UIScale scales a stroke by itself, measured 2026-12-24: scaled here too, tilted pages had 1.4x heavy letters)
	elseif o:IsA("UITextSizeConstraint") then
		o.MaxTextSize = math.clamp(weight * scale, o.MinTextSize, TEXT_MAX)
	end
end

-- Lays the slots out flat for a screen of `screen` px (Edit calls this too, so Edit shows the screen).
function TiltStage.layout(gui: ScreenGui, screen: Vector2): number
	local k = TiltStage.unit(screen)
	-- what Roblox's own buttons take of this GUI's top row, left and right (a notch is already outside the GUI)
	local bar, x = GuiService.TopbarInset, gui.AbsolutePosition.X
	local left = if bar.Width > 0 then math.max(0, bar.Min.X - x) else 0
	local right = if bar.Width > 0 then math.max(0, x + screen.X - bar.Max.X) else 0
	local low, below = 0, {} :: { [GuiObject]: number }
	for _, slot in gui:GetChildren() do
		local units, at = slot:GetAttribute("Units"), slot:GetAttribute("At")
		if slot:IsA("GuiObject") and typeof(units) == "Vector2" and typeof(at) == "UDim2" then
			local side = slot:GetAttribute("TopBar")
			local under = tonumber(slot:GetAttribute("Under"))
			local s = if under and bar.Height > 70 * k then k * SMALL else k
			local px, py = at.X.Offset * k, at.Y.Offset * k
			if under then
				py = math.max(py, bar.Height - under * s)
				low = py + (tonumber(slot:GetAttribute("Low")) or 0) * s
			elseif side == "Left" and left > 0 then
				px = math.max(px, left + 8)
			elseif side == "Right" then
				px -= right
			end
			slot.Size = UDim2.fromOffset(units.X, units.Y)
			slot.Position = UDim2.new(at.X.Scale, px, at.Y.Scale, py)
			local clear = tonumber(slot:GetAttribute("Clear"))
			if clear then
				below[slot] = at.Y.Scale * screen.Y + py - slot.AnchorPoint.Y * units.Y * s + clear * s
			end
			local fit = slot:FindFirstChild("Fit")
			if fit and fit:IsA("UIScale") then
				fit.Scale = s
			end
			for _, d in slot:GetDescendants() do
				weigh(d, s)
			end
		end
	end
	for slot, line in below do
		slot.Position += UDim2.fromOffset(0, math.max(0, low - line))
	end
	return k
end

-- The mouse from the screen's middle, -1 to 1 each way, eased. The stage behind can follow it too (CrateStage).
local pointer = Vector2.zero
function TiltStage.pointer(): Vector2
	return pointer
end

function TiltStage.tilts(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end

function TiltStage.new(gui: ScreenGui): View
	local self = setmetatable({ gui = gui, slots = {} :: { [string]: Slot }, open = false, turn = 0, fov = 0 }, TiltStage)
	for _, frame in gui:GetChildren() do
		local units, page = frame:GetAttribute("Units"), frame:FindFirstChild("Page")
		if frame:IsA("GuiObject") and typeof(units) == "Vector2" and page and page:IsA("GuiObject") then
			local tilt, lean, from = frame:GetAttribute("Tilt"), frame:GetAttribute("Lean"), frame:GetAttribute("From")
			local flat = tonumber(frame:GetAttribute("Flat")) or 1
			local biggest = 1
			for _, d in page:GetDescendants() do
				if d:IsA("UITextSizeConstraint") then
					biggest = math.max(biggest, tonumber(d:GetAttribute("Weight")) or 1)
				end
			end
			local shown = Instance.new("NumberValue")
			self.slots[frame.Name] = {
				frame = frame, page = page, fit = frame:FindFirstChild("Fit") :: UIScale, scale = page:FindFirstChild("PageScale") :: UIScale,
				units = units, tilt = if typeof(tilt) == "Vector3" then tilt else nil, lean = tonumber(lean) or 0,
				from = if typeof(from) == "Vector2" then from else Vector2.zero, shown = shown, rel = CFrame.identity,
				flat = flat, flatTurn = tonumber(frame:GetAttribute("FlatTurn")) or (if typeof(tilt) == "Vector3" then tilt.Z else 0),
				near = 1 - 0.035 * frame.ZIndex, biggest = biggest,
			}
		end
	end
	-- a bar, card or letter added later takes its weight too
	gui.DescendantAdded:Connect(function(o)
		weigh(o, TiltStage.unit(TiltStage.screen(gui)))
	end)
	local function again()
		if self.open then
			self:place()
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(again)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(again)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(again)
	gui.Enabled = false
	return self
end

local function flatten(slot: Slot)
	slot.page.Parent = slot.frame
	slot.scale.Scale = slot.flat
	slot.page.Rotation = slot.flatTurn
	if slot.gui then
		slot.gui:Destroy()
		slot.gui = nil
	end
	if slot.part then
		slot.part:Destroy()
		slot.part = nil
	end
end

-- Puts every page where it belongs on this screen, in the look this input takes.
function TiltStage.place(self: View)
	local camera = workspace.CurrentCamera
	local tilts = TiltStage.tilts()
	for _, slot in self.slots do
		if not (tilts and slot.tilt) then
			flatten(slot)
		end
	end
	TiltStage.layout(self.gui, TiltStage.screen(self.gui))
	if not tilts or not camera then
		for _, slot in self.slots do
			for _, d in slot.page:GetDescendants() do
				weigh(d, slot.fit.Scale * slot.flat)
			end
		end
		self:pose()
		return
	end
	self.fov = camera.FieldOfView
	local vp = camera.ViewportSize
	local focal = vp.Y / 2 / math.tan(math.rad(camera.FieldOfView) / 2)
	local inset = GuiService:GetGuiInset()
	for name, slot in self.slots do
		if slot.tilt then
			local part = slot.part
			if not part then
				local p = Instance.new("Part")
				p.Name = "TiltPage" .. name
				p.Anchored, p.Transparency, p.CastShadow = true, 1, false
				p.CanCollide, p.CanTouch = false, false
				p.CanQuery = true -- the mouse finds a SurfaceGui by ray: without it no button on the page feels a hover or a click
				p.Parent = camera
				local g = Instance.new("SurfaceGui")
				g.Name = self.gui.Name .. name
				g.Face = Enum.NormalId.Back
				g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
				g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
				g.LightInfluence = 0
				g.AlwaysOnTop = false -- nothing stands nearer than the pages, and screen captures leave an on-top world GUI out
				g.ResetOnSpawn = false
				g.Adornee = p
				g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
				slot.part, slot.gui, part = p, g, p
			end
			local k = slot.fit.Scale
			local sharp = math.min(k * SHARP, TEXT_MAX / slot.biggest) -- canvas pixels per unit
			local size = slot.units * k
			local mid = slot.frame.AbsolutePosition + slot.frame.AbsoluteSize / 2 + inset - vp / 2
			local rel, studs = TiltStage.cover(Vector2.new(mid.X, -mid.Y), size, focal, turnOf(slot.tilt))
			studs *= slot.near -- nearer and smaller: the same picture, in front of the page below it
			slot.rel = CFrame.new(rel.Position * slot.near) * rel.Rotation
			;(part :: Part).Size = Vector3.new(studs.X, studs.Y, 0.05)
			;(slot.gui :: SurfaceGui).CanvasSize = slot.units * sharp
			slot.page.Parent = slot.gui
			slot.page.Rotation = 0
			slot.scale.Scale = sharp
			for _, d in slot.page:GetDescendants() do
				weigh(d, sharp)
			end
		end
	end
	self:pose()
end

-- Every page where its entrance and the mouse put it now.
function TiltStage.pose(self: View)
	local camera = workspace.CurrentCamera
	for _, slot in self.slots do
		local t = slot.shown.Value
		slot.page.Visible = t > 0.001
		if slot.part and camera then
			slot.page.Position = UDim2.fromScale(0.5, 0.5)
			local studs = slot.part.Size.X / slot.units.X -- per unit
			local away = CFrame.new(slot.from.X * (1 - t) * studs, -slot.from.Y * (1 - t) * studs, 0)
			local swing = CFrame.Angles(0, -math.sign(slot.from.X) * SWING * (1 - t), 0)
			local lean = CFrame.Angles(math.rad(-pointer.Y * slot.lean), math.rad(-pointer.X * slot.lean), 0)
			slot.part.CFrame = camera.CFrame * away * slot.rel * lean * swing
		else
			slot.page.Position = UDim2.new(0.5, slot.from.X * (1 - t), 0.5, slot.from.Y * (1 - t))
		end
	end
end

-- Where a page's button is on the screen (its middle, in viewport px): on a tilted page AbsolutePosition is the canvas's.
function TiltStage.at(self: View, o: GuiObject): Vector2
	local mid = o.AbsolutePosition + o.AbsoluteSize / 2
	local camera = workspace.CurrentCamera
	for _, slot in self.slots do
		if slot.gui and slot.part and camera and o:IsDescendantOf(slot.gui) then
			local on = mid / slot.gui.CanvasSize - Vector2.new(0.5, 0.5)
			local p = camera:WorldToViewportPoint(slot.part.CFrame * Vector3.new(on.X * slot.part.Size.X, -on.Y * slot.part.Size.Y, 0))
			return Vector2.new(p.X, p.Y)
		end
	end
	return mid + GuiService:GetGuiInset()
end

function TiltStage.step(self: View, dt: number)
	local goal = Vector2.zero
	local camera = workspace.CurrentCamera
	if camera and TiltStage.tilts() then
		local at = UserInputService:GetMouseLocation() / camera.ViewportSize * 2 - Vector2.one
		goal = Vector2.new(math.clamp(at.X, -1, 1), math.clamp(at.Y, -1, 1))
	end
	pointer = pointer:Lerp(goal, 1 - math.exp(-7 * dt))
	if camera and TiltStage.tilts() and math.abs(camera.FieldOfView - self.fov) > 0.02 then
		self:place() -- the lens is still moving (a cinema ending, MenuFovBlur): pages placed for the old one come out too big
	else
		self:pose()
	end
end

local function slide(slot: Slot, goal: number, info: TweenInfo)
	if slot.tween then
		slot.tween:Cancel()
	end
	local tween = TweenService:Create(slot.shown, info, { Value = goal })
	slot.tween = tween
	tween:Play()
end

-- Brings the pages in, one after the other in `order` (`gap` s apart).
function TiltStage.show(self: View, order: { string }, gap: number?)
	self.turn += 1
	local turn = self.turn
	if not self.open then
		self.open = true
		self.gui.Enabled = true
		for _, slot in self.slots do
			slot.shown.Value = 0
		end
		RunService:BindToRenderStep(STEP_NAME .. self.gui.Name, Enum.RenderPriority.Camera.Value + 25, function(dt)
			self:step(dt)
		end)
	end
	self:place()
	for i, name in order do
		task.delay((i - 1) * (gap or 0.07), function()
			if self.turn == turn and self.slots[name] then
				slide(self.slots[name], 1, IN)
			end
		end)
	end
end

-- Sends the pages away; the ScreenGui and the parts go once they are out.
function TiltStage.hide(self: View)
	if not self.open then
		return
	end
	self.turn += 1
	local turn = self.turn
	for _, slot in self.slots do
		slide(slot, 0, OUT)
	end
	task.delay(OUT.Time + 0.05, function()
		if self.turn ~= turn then
			return -- shown again meanwhile
		end
		self.open = false
		RunService:UnbindFromRenderStep(STEP_NAME .. self.gui.Name)
		for _, slot in self.slots do
			flatten(slot)
		end
		self.gui.Enabled = false
	end)
end

return TiltStage

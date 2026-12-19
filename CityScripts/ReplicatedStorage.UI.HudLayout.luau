--!strict
-- UI 2.0 HUD layout (2026-12-19 overhaul, Claude Design boards 03 "HUD, PC" and 04 "HUD, phones, tablets, console").
-- One owner for where each always-on HUD piece rests, so the pieces stop measuring each other:
--
--   top left      player plate: level badge + XP bar, cash chip under it (PC); MENU, badge, cash and XP in a row (touch)
--   under it      crew strip
--   left middle   the menu rail (PC, vertically centred: it never meets the weapon card)
--   top centre    wanted stars, the robbery card under them (the clock stays in the Roblox top bar row)
--   top right     minimap (every device; round on touch)
--   bottom centre hotbar, stamina above it while it is used
--   bottom left   weapon card (PC); touch shows the ammo pill by fire instead
--   bottom right  toasts (PC); touch moves them under the robbery card (the thumbs own the bottom right)
--
-- Slots are in AbsolutePosition space (what GuiObject.AbsolutePosition reports for every ScreenGui), inside the safe
-- area (the CoreUISafeInsets rect, measured from a hidden reference ScreenGui). HudLayout.place(obj, slot) converts a
-- slot into obj's Position whatever its ScreenGui's insets and UIScales are. HudLayout.changed fires when the device
-- or the viewport changes; each owner re-places its piece then (owners keep their own slides and pops, and skip while
-- UI.Panels has the HUD away).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HudLayout = {}

HudLayout.EDGE = 16 -- screen edge margin on PC
HudLayout.EDGE_TOUCH = 10 -- on touch, inside the safe area
HudLayout.GAP = 10
HudLayout.CELL = 76 -- a menu button at scale 1 (the 1080 px design canvas)

export type Slot = { x: number, y: number, anchor: Vector2 }

local function slot(x: number, y: number, ax: number, ay: number): Slot
	return { x = x, y = y, anchor = Vector2.new(ax, ay) }
end
HudLayout.slot = slot

-- Studio only: player attribute DebugTouchLayout = true shows the touch layout on a mouse, false the PC layout on a
-- touch emulator (for checking both in one Play).
function HudLayout.isTouch(): boolean
	local player = Players.LocalPlayer
	if RunService:IsStudio() and player ~= nil then
		local forced = player:GetAttribute("DebugTouchLayout")
		if forced ~= nil then
			return forced == true
		end
	end
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function HudLayout.isGamepad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- The HUD's scale on this screen: the 1080 px design canvas, floored so a 76 px button stays a 44 px touch target.
function HudLayout.scale(): number
	local camera = workspace.CurrentCamera
	local y = if camera then camera.ViewportSize.Y else 1080
	if y <= 1 then
		return 1
	end
	return math.clamp(y / 1080, 44 / 76, 1)
end

function HudLayout.edge(): number
	return if HudLayout.isTouch() then HudLayout.EDGE_TOUCH else HudLayout.EDGE
end

-- The safe rect (AbsolutePosition space) from a hidden CoreUISafeInsets ScreenGui.
local ref: ScreenGui? = nil
local function reference(): ScreenGui?
	if ref and ref.Parent then
		return ref
	end
	local player = Players.LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return nil
	end
	local g = playerGui:FindFirstChild("HudLayoutRef") :: ScreenGui?
	if not g then
		local n = Instance.new("ScreenGui")
		n.Name = "HudLayoutRef"
		n.ResetOnSpawn = false
		n.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
		n.Enabled = true -- (no children: draws nothing, but keeps a live AbsoluteSize)
		n.Parent = playerGui
		g = n
	end
	ref = g
	return g
end

function HudLayout.safe(): (Vector2, Vector2)
	local g = reference()
	if g and g.AbsoluteSize.X > 1 then
		return g.AbsolutePosition, g.AbsoluteSize
	end
	local camera = workspace.CurrentCamera
	return Vector2.zero, if camera then camera.ViewportSize else Vector2.new(1280, 720)
end

-- The product of the UIScales that act on obj's Position: its parent's chain up to the ScreenGui (its own UIScale
-- scales its size, not where it sits). Animating scales (pops, hovers) are left out.
local TRANSIENT = { Pop = true, HoverPop = true, FxScale = true, IconScale = true, TiltScale = true }
local function chainScale(node: Instance?): number
	local k = 1
	local n = node
	while n do
		local s = n:FindFirstChildOfClass("UIScale")
		if s and not TRANSIENT[s.Name] then
			k *= s.Scale
		end
		if n:IsA("LayerCollector") then
			break
		end
		n = n.Parent
	end
	return math.max(k, 0.05)
end
HudLayout.chainScale = chainScale

-- Set obj's AnchorPoint and Position so its anchor lands on the slot. Returns the Position (also when not applied,
-- for owners that tween to it).
function HudLayout.position(obj: GuiObject, s: Slot): UDim2
	local parent = obj.Parent
	if not (parent and parent:IsA("GuiBase2d")) then
		return obj.Position
	end
	local k = chainScale(parent)
	local origin = (parent :: GuiBase2d).AbsolutePosition
	return UDim2.fromOffset(math.round((s.x - origin.X) / k), math.round((s.y - origin.Y) / k))
end

function HudLayout.place(obj: GuiObject, s: Slot): UDim2
	obj.AnchorPoint = s.anchor
	local p = HudLayout.position(obj, s)
	obj.Position = p
	return p
end

------------------------------------------------------------------------------------------------ the slots
-- The player plate at the HUD scale k: the level badge (60 x 70), the XP bar from its middle right, the cash chip
-- under the bar. On touch one row beside MENU: badge, then the cash chip with the XP bar under it.
HudLayout.BADGE = Vector2.new(60, 70)
HudLayout.BAR = Vector2.new(300, 28)
HudLayout.CHIP = Vector2.new(236, 56)

export type Plate = { badge: Slot, bar: Slot, cash: Slot, badgeSize: Vector2, barSize: Vector2, bottom: number }

function HudLayout.plate(): Plate
	local o, _ = HudLayout.safe()
	local e = HudLayout.edge()
	local k = HudLayout.scale()
	if HudLayout.isTouch() then
		local menu = HudLayout.CELL * k
		local x, y = o.X + e + menu + 6, o.Y + e
		local badge = Vector2.new(40, 47)
		local chipH = HudLayout.CHIP.Y * k
		return {
			badge = slot(x, y - 1, 0, 0),
			cash = slot(x + badge.X + 4, y + 1, 0, 0),
			bar = slot(x + badge.X + 8, y + chipH + 4, 0, 0),
			badgeSize = badge,
			barSize = Vector2.new(HudLayout.CHIP.X * k - 8, 16),
			bottom = y + math.max(badge.Y, chipH + 20),
		}
	end
	local b = HudLayout.BADGE * k
	local bar = HudLayout.BAR * k
	local x, y = o.X + e, o.Y + e
	local barMid = y + b.Y * 0.42
	local cashTop = barMid + bar.Y / 2 + 6 * k
	return {
		badge = slot(x, y, 0, 0),
		bar = slot(x + b.X * 0.72, barMid, 0, 0.5),
		cash = slot(x + b.X + 6 * k, cashTop, 0, 0),
		badgeSize = b,
		barSize = bar,
		bottom = math.max(y + b.Y, cashTop + HudLayout.CHIP.Y * k),
	}
end

-- The crew strip under the plate.
function HudLayout.crew(): Slot
	local o, _ = HudLayout.safe()
	return slot(o.X + HudLayout.edge(), HudLayout.plate().bottom + 10, 0, 0)
end

-- Weapon card (PC): bottom left. Its on-screen height is cardHeight (the owner passes it for the rail's clearance).
function HudLayout.weaponCard(): Slot
	local o, size = HudLayout.safe()
	return slot(o.X + HudLayout.edge(), o.Y + size.Y - HudLayout.edge(), 0, 1)
end
HudLayout.CARD_HEIGHT = 92 -- the weapon card at scale 1 (Blaster.Scripts.GuiController scales it with the HUD)

-- The menu rail (PC): left edge, centred on the space between the plate (and crew strip) and the weapon card; a
-- second column when one does not fit (short windows). Slot i (1-based) of count, cells of CELL * scale.
function HudLayout.railSlot(i: number, count: number, crewBottom: number?): Slot
	local o, size = HudLayout.safe()
	local k = HudLayout.scale()
	local cell, gap = HudLayout.CELL * k, 10 * k
	local top = math.max(HudLayout.plate().bottom, crewBottom or 0) + 12 * k
	local bottom = o.Y + size.Y - HudLayout.edge() - HudLayout.CARD_HEIGHT * k - 12 * k
	local rows = math.max(1, math.floor((bottom - top + gap) / (cell + gap)))
	local columns = math.ceil(count / rows)
	local perColumn = math.ceil(count / columns)
	local total = perColumn * cell + (perColumn - 1) * gap
	local start = top + math.max(0, (bottom - top - total) / 2)
	local column, row = (i - 1) // perColumn, (i - 1) % perColumn
	return slot(o.X + HudLayout.edge() + column * (cell + gap), math.round(start + row * (cell + gap)), 0, 0)
end

-- Top centre: the wanted stars under the top bar row (the robbery card sits under them: HeistClient CARD_TOP).
function HudLayout.stars(): Slot
	local o, size = HudLayout.safe()
	return slot(o.X + size.X / 2, o.Y + HudLayout.edge() - 8, 0.5, 0)
end

-- Minimap: top right on every device.
function HudLayout.minimap(): Slot
	local o, size = HudLayout.safe()
	return slot(o.X + size.X - HudLayout.edge(), o.Y + HudLayout.edge(), 1, 0)
end

-- Stamina: centred over the hotbar (84 tall plus its 14 px margin, at the HUD scale).
function HudLayout.stamina(): Slot
	local o, size = HudLayout.safe()
	local k = HudLayout.scale()
	return slot(o.X + size.X / 2, o.Y + size.Y - (84 + 14 + 10) * k, 0.5, 1)
end

-- Toasts: bottom right on PC; on touch top right under the minimap (the thumbs own the bottom right).
HudLayout.MINIMAP_TOUCH = 110 -- the round minimap on touch (220 x CityMapController's MINI_TOUCH_SCALE 0.5)
function HudLayout.toasts(): Slot
	local o, size = HudLayout.safe()
	if HudLayout.isTouch() then
		return slot(o.X + size.X - HudLayout.edge(), o.Y + HudLayout.edge() + HudLayout.MINIMAP_TOUCH + 8, 1, 0)
	end
	return slot(o.X + size.X - HudLayout.edge(), o.Y + size.Y - HudLayout.edge(), 1, 1)
end

------------------------------------------------------------------------------------------------ change signal
-- Fires (deferred, at most once per frame) when the device, the viewport or the safe area changes.
local changedEvent = Instance.new("BindableEvent")
HudLayout.changed = changedEvent.Event
local pending = false
local function fire()
	if pending then
		return
	end
	pending = true
	task.defer(function()
		pending = false
		changedEvent:Fire()
	end)
end
HudLayout.refresh = fire

if RunService:IsRunning() and Players.LocalPlayer then
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fire)
	local cameraConn: RBXScriptConnection? = nil
	local function bindCamera()
		if cameraConn then
			cameraConn:Disconnect()
		end
		local camera = workspace.CurrentCamera
		cameraConn = if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(fire) else nil
		fire()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
	bindCamera()
	Players.LocalPlayer:GetAttributeChangedSignal("DebugTouchLayout"):Connect(fire)
	task.defer(function()
		local g = reference()
		if g then
			g:GetPropertyChangedSignal("AbsoluteSize"):Connect(fire)
			g:GetPropertyChangedSignal("AbsolutePosition"):Connect(fire)
		end
	end)
end

return HudLayout

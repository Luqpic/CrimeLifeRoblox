--!strict
-- The HUD layout: one owner of where each always-on HUD piece rests (UI 2.0, 2026-12-19; re-laid out for UI 2.1,
-- 2026-12-20, from the developer's reference image: see "the slots" below). Slots are in AbsolutePosition space inside
-- the safe area (a hidden CoreUISafeInsets probe, HudLayoutRef); HudLayout.place(obj, slot) turns a slot into obj's
-- Position whatever its ScreenGui's insets and UIScales. HudLayout.changed fires when the device, the viewport or the
-- safe area changes; each owner re-places its piece then (owners keep their own slides and pops, and skip while
-- UI.Panels has the HUD away).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HudLayout = {}

HudLayout.EDGE = 16 -- screen edge margin on PC
HudLayout.EDGE_TOUCH = 10 -- on touch, inside the safe area
HudLayout.GAP = 10
HudLayout.CELL = 76 -- the touch MENU button at scale 1 (the 1080 px design canvas)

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
-- UI 2.1 (2026-12-20, developer: "The layout is too cluttered, I thought about havig to utilise teh space like this",
-- with a reference image; picks in 90 Reference/Original Prompts/Tycoon/2026-12-20 Full Redesign Layout and Font Sync):
--   top centre    three big labelled buttons STORE, WEAPONS, CRATES; the wanted stars and the robbery card under them
--   top left      the featured-pass ticket, then a two-column grid of labelled tiles (PROFILE, CREW, GARAGE, MAP,
--                 SETTINGS, ADMIN), then the crew strip
--   top right     the minimap, a featured crate medallion under it
--   bottom left   the cash stack (level badge + XP bar, the cash chip with a + under it); the weapon card slides in above
--   bottom centre the hotbar, stamina over it while used
--   bottom right  owned-perk medallions, toasts stacking above them
-- Touch: MENU top left folds the tiles; the cash stack sits under MENU; the top buttons stay; no ticket and no perks
-- (the bottom corners belong to the thumbs); toasts under the crate medallion.
HudLayout.TOP = Vector2.new(240, 76) -- a top button at scale 1
HudLayout.TOP_GAP = 14
HudLayout.TILE = 96 -- a labelled tile
HudLayout.TILE_GAP = 10
HudLayout.TICKET = Vector2.new(280, 108) -- (the ticket art, 238 x 92)
HudLayout.BADGE = Vector2.new(60, 70)
HudLayout.BAR = Vector2.new(260, 26)
HudLayout.CHIP = Vector2.new(236, 56)
HudLayout.MEDAL = 64 -- a perk medallion
HudLayout.CRATE_MEDAL = 80
HudLayout.MINIMAP_PC = 0.85 -- the minimap's scale against the HUD's (a bit smaller than before)
HudLayout.MINIMAP_TOUCH = 110 -- the round minimap on touch (220 x 0.5)

local function k(): number
	return HudLayout.scale()
end

-- Top buttons: slot i (1..3), centred on the safe width (on touch 0.9 of the PC size, clear of MENU and the minimap).
function HudLayout.topScale(): number
	return k() * (if HudLayout.isTouch() then 0.9 else 1)
end
function HudLayout.topButton(i: number): Slot
	local o, size = HudLayout.safe()
	local s = HudLayout.topScale()
	local w, gap = HudLayout.TOP.X * s, HudLayout.TOP_GAP * s
	local total = 3 * w + 2 * gap
	local x = o.X + size.X / 2 - total / 2 + (i - 1) * (w + gap)
	return slot(math.round(x), o.Y + HudLayout.edge(), 0, 0)
end
function HudLayout.topBottom(): number
	local o, _ = HudLayout.safe()
	return o.Y + HudLayout.edge() + HudLayout.TOP.Y * HudLayout.topScale()
end

-- The wanted stars under the top buttons; the robbery card under them.
function HudLayout.stars(): Slot
	local o, size = HudLayout.safe()
	return slot(o.X + size.X / 2, HudLayout.topBottom() + 6, 0.5, 0)
end
function HudLayout.heistCard(): Slot
	local o, size = HudLayout.safe()
	return slot(o.X + size.X / 2, HudLayout.topBottom() + 6 + 42, 0.5, 0)
end

-- Top right: the minimap, the crate medallion under it.
function HudLayout.minimap(): Slot
	local o, size = HudLayout.safe()
	return slot(o.X + size.X - HudLayout.edge(), o.Y + HudLayout.edge(), 1, 0)
end
function HudLayout.minimapSide(): number
	return if HudLayout.isTouch() then HudLayout.MINIMAP_TOUCH else 220 * math.clamp(k() * HudLayout.MINIMAP_PC, 0.5, 1)
end
function HudLayout.crateMedal(): Slot
	local o, size = HudLayout.safe()
	local side = HudLayout.minimapSide()
	return slot(o.X + size.X - HudLayout.edge() - side / 2, o.Y + HudLayout.edge() + side + 8, 0.5, 0)
end
function HudLayout.crateMedalBottom(): number
	local s = HudLayout.crateMedal()
	return s.y + HudLayout.CRATE_MEDAL * k() + 22 * k()
end

-- Top left (PC): the featured-pass ticket, then the tile grid, then the crew strip.
function HudLayout.ticket(): Slot
	local o, _ = HudLayout.safe()
	return slot(o.X + HudLayout.edge(), o.Y + HudLayout.edge(), 0, 0)
end
local ticketShown = false
function HudLayout.setTicketShown(on: boolean)
	if ticketShown ~= on then
		ticketShown = on
		HudLayout.refresh()
	end
end
function HudLayout.gridTop(): number
	local o, _ = HudLayout.safe()
	local top = o.Y + HudLayout.edge()
	if ticketShown and not HudLayout.isTouch() then
		top += HudLayout.TICKET.Y * k() + 12 * k()
	end
	return top
end
function HudLayout.tileSlot(i: number): Slot
	local o, _ = HudLayout.safe()
	local s = k()
	local cell, gap = HudLayout.TILE * s, HudLayout.TILE_GAP * s
	local column, row = (i - 1) % 2, (i - 1) // 2
	return slot(o.X + HudLayout.edge() + column * (cell + gap), HudLayout.gridTop() + row * (cell + gap), 0, 0)
end
function HudLayout.gridBottom(count: number): number
	local s = k()
	local rows = math.ceil(count / 2)
	return HudLayout.gridTop() + rows * HudLayout.TILE * s + (rows - 1) * HudLayout.TILE_GAP * s
end

-- The cash stack. PC: bottom left, the badge and XP bar over the cash chip. Touch: under MENU.
export type Plate = { badge: Slot, bar: Slot, cash: Slot, badgeSize: Vector2, barSize: Vector2, top: number, bottom: number }
function HudLayout.plate(): Plate
	local o, size = HudLayout.safe()
	local e = HudLayout.edge()
	local s = k()
	if HudLayout.isTouch() then
		local x, y = o.X + e, o.Y + e + HudLayout.CELL * s + 6
		local badge = Vector2.new(40, 47)
		local chipH = HudLayout.CHIP.Y * s
		return {
			badge = slot(x, y, 0, 0),
			cash = slot(x + badge.X + 4, y + 1, 0, 0),
			bar = slot(x + badge.X + 8, y + chipH + 4, 0, 0),
			badgeSize = badge,
			barSize = Vector2.new(HudLayout.CHIP.X * s - 8, 16),
			top = y,
			bottom = y + math.max(badge.Y, chipH + 20),
		}
	end
	local chipH = HudLayout.CHIP.Y * s
	local b = HudLayout.BADGE * s
	local bar = HudLayout.BAR * s
	local bottom = o.Y + size.Y - e
	local cashTop = bottom - chipH
	local rowMid = cashTop - 6 * s - b.Y / 2
	return {
		badge = slot(o.X + e, rowMid - b.Y / 2, 0, 0),
		bar = slot(o.X + e + b.X * 0.72, rowMid, 0, 0.5),
		cash = slot(o.X + e, cashTop, 0, 0),
		badgeSize = b,
		barSize = bar,
		top = rowMid - b.Y / 2,
		bottom = bottom,
	}
end

-- The crew strip: PC under the tile grid; touch under the cash stack.
function HudLayout.crew(tileCount: number?): Slot
	local o, _ = HudLayout.safe()
	if HudLayout.isTouch() then
		return slot(o.X + HudLayout.edge(), HudLayout.plate().bottom + 8, 0, 0)
	end
	return slot(o.X + HudLayout.edge(), HudLayout.gridBottom(tileCount or 6) + 12 * k(), 0, 0)
end

-- Weapon card (PC): slides in just above the cash stack.
function HudLayout.weaponCard(): Slot
	local o, _ = HudLayout.safe()
	return slot(o.X + HudLayout.edge(), HudLayout.plate().top - 10, 0, 1)
end
HudLayout.CARD_HEIGHT = 92

-- Stamina: centred over the hotbar (84 tall plus its 14 px margin, at the HUD scale).
function HudLayout.stamina(): Slot
	local o, size = HudLayout.safe()
	local s = k()
	return slot(o.X + size.X / 2, o.Y + size.Y - (84 + 14 + 10) * s, 0.5, 1)
end

-- Owned perks (PC): bottom right, right to left.
function HudLayout.perk(i: number): Slot
	local o, size = HudLayout.safe()
	local s = k()
	local cell = HudLayout.MEDAL * s
	return slot(o.X + size.X - HudLayout.edge() - (i - 1) * (cell + 8 * s), o.Y + size.Y - HudLayout.edge() - 18 * s, 1, 1)
end
local perkCount = 0
function HudLayout.setPerkCount(n: number)
	if perkCount ~= n then
		perkCount = n
		HudLayout.refresh()
	end
end

-- Toasts: PC bottom right above the perks; touch under the crate medallion.
function HudLayout.toasts(): Slot
	local o, size = HudLayout.safe()
	if HudLayout.isTouch() then
		return slot(o.X + size.X - HudLayout.edge(), HudLayout.crateMedalBottom() + 6, 1, 0)
	end
	local lift = if perkCount > 0 then (HudLayout.MEDAL + 18 + 12) * k() else 0
	return slot(o.X + size.X - HudLayout.edge(), o.Y + size.Y - HudLayout.edge() - lift, 1, 1)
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

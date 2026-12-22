--!strict
-- The HUD layout: one owner of where each always-on HUD piece rests (UI 2.0, 2026-12-19; re-laid out for UI 2.1,
-- 2026-12-20, from the developer's reference image: see "the slots" below). Slots are in AbsolutePosition space inside
-- the safe area (a hidden CoreUISafeInsets probe, HudLayoutRef); HudLayout.place(obj, slot) turns a slot into obj's
-- Position whatever its ScreenGui's insets and UIScales (a slot above the safe area, in Roblox's top bar, has a negative y). HudLayout.changed fires when the device, the viewport or the
-- safe area changes; each owner re-places its piece then (owners keep their own slides and pops, and skip while
-- UI.Panels has the HUD away).

local GuiService = game:GetService("GuiService")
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
-- UI 2.2 (2026-12-20, developer: "Move teh three buttons store, weapons and create at tehs ame row as the roblox hud
-- icons", "Move the level GUI ... below the 3 buttons ... it should be a long bar", "move them at teh bottom corner, move
-- the money indicator right below the map"; picks in 90 Reference/Original Prompts/Tycoon/2026-12-20 UI 2.2 Polish Top
-- Bar Level Bar Heist Card):
--   top bar row   Roblox's icons, the day clock, then STORE, WEAPONS, CRATES (44 px like the icons, centred on the
--                 screen and pushed clear of the clock; icon + word, the word shrinks to fit)
--   top centre    the long level bar under the three buttons, the wanted stars under it, the robbery strip under them
--   top left      the featured-pass ticket, then the tile column (PROFILE, CREW, GARAGE, ADMIN)
--   top right     the minimap, the cash chip under it
--   bottom left   the crew strip (growing up from the corner); the weapon card slides in above it
--   bottom centre the hotbar, stamina over it while used
--   bottom right  owned-perk medallions, toasts stacking above them
-- Touch: MENU top left folds the tiles, the crew strip under it; no ticket and no perks (the bottom corners belong to
-- the thumbs); toasts under the cash chip.
HudLayout.TOP = Vector2.new(150, 44) -- a top button: Roblox's top bar icons are 44 px
HudLayout.TOP_GAP = 8
HudLayout.LEVEL_H = 28 -- the level bar's height at scale 1
HudLayout.TILE = 96 -- a labelled tile
HudLayout.TILE_GAP = 10
HudLayout.TICKET = Vector2.new(280, 108) -- (the ticket art, 238 x 92)
HudLayout.CHIP = Vector2.new(236, 56)
HudLayout.MEDAL = 64 -- a perk medallion
HudLayout.MINIMAP_PC = 0.85 -- the minimap's scale against the HUD's (a bit smaller than before)
HudLayout.MINIMAP_TOUCH = 110 -- the round minimap on touch (220 x 0.5)

local function k(): number
	return HudLayout.scale()
end

-- Roblox's top bar (GuiService.TopbarInset, screen space): its free span and the middle of its icons in AbsolutePosition
-- space (measured 2026-12-20: 44 px icons whose foot is 2 px above the bar's). No bar (hidden, VR): a row at the safe top.
local function barRow(): (number, number, number)
	local inset = GuiService.TopbarInset
	local o, size = HudLayout.safe()
	if inset.Height < HudLayout.TOP.Y then
		local e = HudLayout.edge()
		return o.X + e, o.X + size.X - e, o.Y + e + HudLayout.TOP.Y / 2
	end
	local guiTop = (GuiService:GetGuiInset()).Y
	return inset.Min.X, inset.Max.X, inset.Max.Y - guiTop - 2 - HudLayout.TOP.Y / 2
end
HudLayout.barRow = barRow

-- The day clock's right end in the bar (StarterGui.DayClock, first after Roblox's icons), or nil.
local function clockRight(): number?
	local player = Players.LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	local clock = playerGui and playerGui:FindFirstChild("DayClock")
	local pill = clock and clock:FindFirstChild("Pill")
	if clock and clock:IsA("LayerCollector") and clock.Enabled and pill and pill:IsA("GuiObject") and pill.Visible then
		return pill.AbsolutePosition.X + pill.AbsoluteSize.X
	end
	return nil
end

-- A HUD button by name, wherever it sits: "Custom Inventory" (where it is made) or TopBarGui (UI 2.2: HudTouchLayout
-- moves STORE, WEAPONS and CRATES there, so a WaitForChild on the inventory alone waits forever once they have moved).
-- Waits up to `timeout` s (default: for good).
function HudLayout.button(name: string, timeout: number?): GuiButton?
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local inventory = playerGui:WaitForChild("Custom Inventory", timeout)
	local started = os.clock()
	while true do
		local top = playerGui:FindFirstChild("TopBarGui")
		local b = (inventory and inventory:FindFirstChild(name)) or (top and top:FindFirstChild(name))
		if b and b:IsA("GuiButton") then
			return b
		end
		if timeout and os.clock() - started >= timeout then
			return nil
		end
		task.wait(0.1)
	end
end

-- The three top buttons: each one's size (screen px) and slots 1..3 (anchored at their middle left).
function HudLayout.topButtons(): (Vector2, { Slot })
	local left, right, cy = barRow()
	local clock = clockRight()
	if clock then
		left = math.max(left, clock)
	end
	local gap = HudLayout.TOP_GAP
	left += gap
	right -= gap
	local w = math.floor(math.min(HudLayout.TOP.X, (right - left - 2 * gap) / 3))
	local total = 3 * w + 2 * gap
	local o, size = HudLayout.safe()
	local x = math.max(left, math.min(o.X + size.X / 2 - total / 2, right - total))
	local slots = {}
	for i = 1, 3 do
		slots[i] = slot(math.round(x + (i - 1) * (w + gap)), math.round(cy), 0, 0.5)
	end
	return Vector2.new(w, HudLayout.TOP.Y), slots
end

-- The level bar: as long as the three buttons together, centred under them at the safe top.
function HudLayout.levelBar(): (Slot, Vector2)
	local size, slots = HudLayout.topButtons()
	local x0, x1 = slots[1].x, slots[3].x + size.X
	local o, _ = HudLayout.safe()
	local h = math.max(22, math.round(HudLayout.LEVEL_H * k()))
	return slot(math.round((x0 + x1) / 2), o.Y + 8, 0.5, 0), Vector2.new(x1 - x0, h)
end
local function levelBottom(): (number, number)
	local s, size = HudLayout.levelBar()
	return s.x, s.y + size.Y
end

-- The wanted stars under the level bar; the robbery strip under them.
function HudLayout.stars(): Slot
	local x, y = levelBottom()
	return slot(x, y + 6, 0.5, 0)
end
function HudLayout.heistCard(): Slot
	local x, y = levelBottom()
	return slot(x, y + 6 + 42, 0.5, 0)
end

-- Top right: the minimap, the cash chip under it.
function HudLayout.minimap(): Slot
	local o, size = HudLayout.safe()
	return slot(o.X + size.X - HudLayout.edge(), o.Y + HudLayout.edge(), 1, 0)
end
function HudLayout.minimapSide(): number
	return if HudLayout.isTouch() then HudLayout.MINIMAP_TOUCH else 220 * math.clamp(k() * HudLayout.MINIMAP_PC, 0.5, 1)
end
function HudLayout.cash(): Slot
	local o, size = HudLayout.safe()
	return slot(o.X + size.X - HudLayout.edge(), o.Y + HudLayout.edge() + HudLayout.minimapSide() + 8, 1, 0)
end

-- Top left (PC): the featured-pass ticket, then the tile grid.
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
-- (2026-12-22, declutter: one slim column of PROFILE, CREW, GARAGE, ADMIN; two columns on a window too short for it)
function HudLayout.tileSlot(i: number): Slot
	local o, size = HudLayout.safe()
	local s = k()
	local cell, gap = HudLayout.TILE * s, HudLayout.TILE_GAP * s
	local columns = if HudLayout.gridTop() - o.Y + 4 * (cell + gap) <= size.Y * 0.62 then 1 else 2
	local column, row = (i - 1) % columns, (i - 1) // columns
	return slot(o.X + HudLayout.edge() + column * (cell + gap), HudLayout.gridTop() + row * (cell + gap), 0, 0)
end

-- The crew strip: PC bottom left, growing up from the corner; touch under MENU.
function HudLayout.crew(): Slot
	local o, size = HudLayout.safe()
	local e = HudLayout.edge()
	if HudLayout.isTouch() then
		return slot(o.X + e, o.Y + e + HudLayout.CELL * k() + 8, 0, 0)
	end
	return slot(o.X + e, o.Y + size.Y - e, 0, 1)
end
-- CrewStrip reports its top while it shows (nil when empty), so the weapon card rests above it.
local crewTop: number? = nil
function HudLayout.setCrewTop(y: number?)
	if crewTop ~= y then
		crewTop = y
		HudLayout.refresh()
	end
end

-- Weapon card (PC): slides in above the crew strip (the corner when no crew is out).
function HudLayout.weaponCard(): Slot
	local o, size = HudLayout.safe()
	local e = HudLayout.edge()
	local bottom = if crewTop and not HudLayout.isTouch() then crewTop - 10 else o.Y + size.Y - e
	return slot(o.X + e, bottom, 0, 1)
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

-- Toasts: PC bottom right above the perks; touch under the cash chip.
function HudLayout.toasts(): Slot
	local o, size = HudLayout.safe()
	if HudLayout.isTouch() then
		local cash = HudLayout.cash()
		return slot(cash.x, cash.y + HudLayout.CHIP.Y * k() + 8, 1, 0)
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
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fire)
	task.defer(function()
		local g = reference()
		if g then
			g:GetPropertyChangedSignal("AbsoluteSize"):Connect(fire)
			g:GetPropertyChangedSignal("AbsolutePosition"):Connect(fire)
		end
	end)
end

return HudLayout

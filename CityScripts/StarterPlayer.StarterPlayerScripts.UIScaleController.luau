-- Keeps every absolutely-sized UI panel fitting on the screen it is actually being played on.
--
-- Why this exists: every panel in this game is authored in OFFSETS (WeaponaryShop is 920x580,
-- QuestLog 420x460, PlayerCard 320x560), and the controllers tween them in offsets too --
-- WeaponaryShopController tweens to UDim2.fromOffset(920, 580) on open. On a 375pt phone the shop
-- is 2.4x wider than the screen and Roblox will not scale it for you. Converting every panel and
-- every tween to Scale-based UDim2s would mean rewriting six controllers and every UIGridLayout
-- CellSize; one UIScale per ScreenGui achieves the same fit and leaves all of that code true.
--
-- Why one script instead of a bind() call in each controller: the rule is identical for all of
-- them, so putting it in each controller would be six copies of one policy that then drift. This
-- discovers panels itself, which also means a GUI added later is covered without being registered
-- anywhere.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = Workspace.CurrentCamera

-- Only manage things big enough to actually overflow a phone. Below this width a GuiObject is HUD
-- furniture -- the stamina bar, the reticle, the bottom-left button column -- and shrinking those is
-- the opposite of what mobile needs: a 76px button scaled to 0.4 is a 30px touch target, well under
-- the ~44px minimum a thumb can reliably hit. Panels shrink; controls do not.
local PANEL_MIN_WIDTH = 300

-- Never scale ABOVE 1: a 4K monitor should show a panel at its authored size, not a soft 2x
-- upscale of it.
local MAX_SCALE = 1
-- Below this a panel is unreadable whether it fits or not, so stop shrinking and let it clip. A
-- phone-specific layout is the real answer at that point, not more scaling.
local MIN_SCALE = 0.4
-- Breathing room so a fitted panel is not flush against the screen edge.
local MARGIN = 0.94

local managed: { [ScreenGui]: { scale: UIScale, width: number, height: number } } = {}

-- The panel a ScreenGui is built around: its widest offset-sized descendant. Offset is the right
-- test -- a Scale-sized child already tracks the viewport and needs no help.
local function findPanel(screenGui: ScreenGui): (number, number)
	local bestWidth, bestHeight = 0, 0
	for _, descendant in screenGui:GetDescendants() do
		if descendant:IsA("GuiObject") then
			local size = descendant.Size
			if size.X.Offset > bestWidth and size.X.Scale == 0 then
				bestWidth, bestHeight = size.X.Offset, size.Y.Offset
			end
		end
	end
	return bestWidth, bestHeight
end

-- UI 2.0 (2026-12-19): every window carries a title ribbon centred on its top edge (31 px above it at scale 1), so the
-- height to fit is the panel plus that overhang, and the room is the safe area (CoreUISafeInsets), not the whole
-- viewport (on a notched phone the Store's top sat 17 px above the screen).
local RIBBON_OVERHANG = 34 -- (UI 2.0 ribbons; kept for reference)
local HEADER_RISE = 52 -- UI 2.1: Kit.HEADER 64 less its 12 overlap
-- the room a panel has: its own ScreenGui's box (a CoreUISafeInsets gui reports the safe area; others the viewport)
local function roomOf(screenGui: ScreenGui?): Vector2
	if screenGui and screenGui.AbsoluteSize.X > 1 then
		return screenGui.AbsoluteSize
	end
	return camera.ViewportSize
end
local function computeScale(width: number, height: number, screenGui: ScreenGui?): number
	local viewport = roomOf(screenGui)
	if viewport.X <= 0 or viewport.Y <= 0 or width <= 0 then
		return 1
	end
	local fitX = (viewport.X * MARGIN) / width
	-- the window body fits the safe height; its ribbon may rise into the top bar row's empty middle (RIBBON_OVERHANG)
	-- (UI 2.1: most windows carry a header bar rising HEADER_RISE units above them; the pair is centred together)
	local fitY = if height > 0 then (viewport.Y * 0.96) / (height + HEADER_RISE) else math.huge
	return math.clamp(math.min(fitX, fitY, MAX_SCALE), MIN_SCALE, MAX_SCALE)
end

local function refreshAll()
	for screenGui, entry in managed do
		if screenGui.Parent then
			entry.scale.Scale = computeScale(entry.width, entry.height, screenGui)
		end
	end
end

local function manage(screenGui: ScreenGui)
	if managed[screenGui] then
		return
	end
	-- A GUI that already ships its own UIScale owns its own scaling policy -- BlasterGui and
	-- BlasterTouchGui both do, driven by Blaster.Constants.UI_SMALL_SCREEN_THRESHOLD. Taking those
	-- over would mean two systems writing one property, which is exactly the conflict
	-- CameraAuthority exists to prevent elsewhere in this game.
	-- (A ResponsiveScale already there is this script's own, carried in by an Edit copy of the GUI at the developer's
	-- viewport: adopt it, or the panel keeps an Edit-time scale on every screen. Found 2026-12-19: CrateGui at 0.923
	-- ran 1033 px wide on a 749 px phone.)
	local existing = screenGui:FindFirstChildOfClass("UIScale")
	if existing and existing.Name ~= "ResponsiveScale" then
		return
	end

	local width, height = findPanel(screenGui)
	if width < PANEL_MIN_WIDTH then
		return
	end

	local scale = existing or Instance.new("UIScale")
	scale.Name = "ResponsiveScale"
	scale.Scale = computeScale(width, height, screenGui)
	scale.Parent = screenGui

	managed[screenGui] = { scale = scale, width = width, height = height }
	-- the safe area can settle after the gui is parented (the top bar inset arrives a frame later)
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local entry = managed[screenGui]
		if entry then
			entry.scale.Scale = computeScale(entry.width, entry.height, screenGui)
		end
	end)

	screenGui.AncestryChanged:Connect(function()
		if not screenGui:IsDescendantOf(playerGui) then
			managed[screenGui] = nil
		end
	end)
end

-- Panels are often built a frame or more after their ScreenGui is parented (every controller here
-- creates the ScreenGui first, then clones its template into it), so measuring only on ChildAdded
-- would measure an empty GUI and skip it forever. Re-measuring on DescendantAdded catches the
-- template landing; the width check makes the re-measure cheap and idempotent.
local function watch(screenGui: ScreenGui)
	manage(screenGui)
	screenGui.DescendantAdded:Connect(function()
		manage(screenGui)
	end)
end

for _, child in playerGui:GetChildren() do
	if child:IsA("ScreenGui") then
		watch(child)
	end
end

playerGui.ChildAdded:Connect(function(child: Instance)
	if child:IsA("ScreenGui") then
		watch(child)
	end
end)

camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshAll)

--[[
	HudTouchLayout (client): where the HUD's buttons and the cash chip rest, from UI.HudLayout.

	UI 2.1 (2026-12-20, developer: "The layout is too cluttered, I thought about havig to utilise teh space like this", a
	reference image; picks in 90 Reference/Original Prompts/Tycoon/2026-12-20 Full Redesign Layout and Font Sync):
	  top bar      (UI 2.2) STORE (yellow), WEAPONS (sky), CRATES (grape) in Roblox's top bar row, after the day clock
	  left         a two-column grid of labelled tiles under the featured-pass ticket: PROFILE, CREW, GARAGE, MAP,
	               SETTINGS, then ADMIN for admins
	  top right    (UI 2.2) the cash chip under the minimap
	  Touch        (phones and tablets) the tiles fold into one MENU button top left: a tap opens them as a 4 x 2 grid on a
	               panel, each popping in a beat after the last; MENU, a tile, or a window opening folds it again. The top
	               buttons stay. 2026-12-01: developer, "I don't want to crowd teh screen ... mobile and tablet players".

	The buttons keep their own effects: HudButtonEffects' hover and press (on a UIScale, so the layout owns size and place),
	IconFx's moves, UI.Panels' HUD slide (MENU, the grid, the top buttons and the cash chip are top-level pieces of Custom
	Inventory, so they slide with the HUD). The SETTINGS and MAP tiles are made here (copies of the garage tile).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Panels = require(UI:WaitForChild("Panels"))
local Transitions = require(UI:WaitForChild("Transitions"))
local HudLayout = require(UI:WaitForChild("HudLayout"))
local Kit = require(UI:WaitForChild("Kit"))
local Icons = require(UI:WaitForChild("Icons")) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local inventory = playerGui:WaitForChild("Custom Inventory")

-- The three top buttons (picker "STORE, WEAPONS, CRATES"): button, piece, word, icon.
local TOP = {
	{ "gamepassButton", "TopGold", "STORE", "Store" },
	{ "weaponaryButton", "TopSky", "WEAPONS", "Weapons" },
	{ "cratesButton", "TopGrape", "CRATES", "Crates" },
}
-- The labelled tiles, left to right then down: button, word, icon (ADMIN is appended for admins).
local TILES = {
	{ "playerCardButton", "PROFILE", "PlayerCard" },
	{ "crewButton", "CREW", "Players" },
	{ "garageButton", "GARAGE", "Garage" },
	{ "mapButton", "MAP", "Map" },
	{ "settingsButton", "SETTINGS", "Settings" },
}
local GRID_GAP = 10

type Saved = { parent: Instance, order: number }
local saved: { [GuiObject]: Saved } = {}
local menuButton: GuiButton? = nil
local tray: Frame? = nil
local folded = true
local touchMode = false
local foldsOnTap = setmetatable({}, { __mode = "k" }) :: { [GuiButton]: boolean }
local POP_IN = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- Custom Inventory draws by Global ZIndex: the open tray (its panel and its tiles) sits TRAY_Z above the cash stack it covers
local TRAY_Z = 10
local function lift(root: GuiObject, by: number)
	root.ZIndex += by
	for _, d in root:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex += by
		end
	end
end

local function popOf(b: GuiObject): UIScale?
	local pop = b:FindFirstChild("Pop")
	if pop and pop:IsA("UIScale") then
		return pop
	end
	local made = Instance.new("UIScale")
	made.Name = "Pop"
	made.Parent = b
	return made
end

------------------------------------------------------------------------------------------------ the buttons' faces
-- A word on a button (its own "Word" TextLabel; the kit draws it in Luckiest Guy with the ink outline). A top button
-- has the word right of its icon; a tile has it in the darker band along its foot.
local function word(b: GuiObject, text: string, top: boolean)
	local w = b:FindFirstChild("Word") :: TextLabel?
	if not w then
		local n = Instance.new("TextLabel")
		n.Name = "Word"
		n.BackgroundTransparency = 1
		n.TextColor3 = Color3.new(1, 1, 1)
		n:SetAttribute("KitDisplay", true)
		n.Parent = b
		w = n
	end
	local label = w :: TextLabel
	label.Text = text
	label.ZIndex = b.ZIndex + 2
	if top then
		-- (UI 2.2: a 44 px top-bar button; the word fills what the icon leaves, on the face above the lip)
		label.AnchorPoint = Vector2.new(0, 0)
		label.Position = UDim2.new(0, 0, 0, 0)
		label.Size = UDim2.new(1, 0, 1, 0)
		label.TextSize = 22
	else
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = UDim2.new(0.5, 0, 1, -7)
		label.Size = UDim2.new(1, -6, 0.25, 0)
		label.TextSize = 18
	end
	Kit.text(label)
	local pad = label:FindFirstChildWhichIsA("UIPadding")
	if pad then
		-- top: the icon's column on the left, the face above the lip (the art's lower 0.13 is lip and shadow); tile: none
		pad.PaddingLeft = UDim.new(if top then 0.31 else 0, 0)
		pad.PaddingRight = UDim.new(if top then 0.06 else 0, 0)
		pad.PaddingTop = UDim.new(0, if top then 2 else 0)
		pad.PaddingBottom = UDim.new(0, if top then 8 else 0)
		Kit.ink(label)
	end
	-- (a tile word shrinks to fit: "SETTINGS" on a phone-sized tile)
	local fit = label:FindFirstChildWhichIsA("UITextSizeConstraint")
	if fit then
		fit.MinTextSize = 8
	end
	-- the old hidden word some tiles carried
	local old = b:FindFirstChild("Label")
	if old and old:IsA("GuiObject") then
		old.Visible = false
	end
end

local function face(b: GuiObject, piece: string, text: string, iconName: string, top: boolean)
	b:SetAttribute("KitPiece", piece)
	if b:IsA("ImageButton") or b:IsA("ImageLabel") then
		Kit.setImage(b :: any, piece)
		b:SetAttribute("KitOwnImage", true);
		(b :: ImageButton).ImageColor3 = Color3.new(1, 1, 1)
	end
	b.BackgroundTransparency = 1
	for _, c in b:GetChildren() do
		if c:IsA("UIStroke") then
			c.Enabled = false
		elseif c:IsA("UICorner") then
			c.CornerRadius = UDim.new()
		end
	end
	local icon = (b:FindFirstChild("icon") or b:FindFirstChild("Icon")) :: ImageLabel?
	if icon then
		icon.Image = Icons[iconName] or icon.Image
		icon:SetAttribute("IconName", iconName)
		icon.ScaleType = Enum.ScaleType.Fit
		icon.Visible = true
		if top then
			icon.AnchorPoint = Vector2.new(0, 0.5)
			icon.Position = UDim2.new(0.05, 0, 0.5, -3)
			icon.Size = UDim2.fromScale(0.24, 0.86)
		else
			icon.AnchorPoint = Vector2.new(0.5, 0)
			icon.Position = UDim2.new(0.5, 0, 0.07, 0)
			icon.Size = UDim2.fromScale(0.62, 0.56)
		end
		icon.ZIndex = b.ZIndex + 1
	end
	word(b, text, top)
	b:SetAttribute("HoverLabel", nil) -- (the word is on the button now)
end

-- The SETTINGS and MAP tiles: copies of the garage tile with their own icon and action.
local function madeTile(name: string, fire: string): GuiButton?
	local existing = inventory:FindFirstChild(name) or (tray and tray:FindFirstChild(name))
	if existing and existing:IsA("GuiButton") then
		return existing
	end
	local garage = inventory:FindFirstChild("garageButton") or (tray and tray:FindFirstChild("garageButton"))
	if not (garage and garage:IsA("GuiButton")) then
		return nil
	end
	local b = garage:Clone()
	b.Name = name
	for _, c in b:GetChildren() do
		if c:IsA("UIScale") then
			c:Destroy() -- (HudButtonEffects and the grid give it its own)
		end
	end
	b.Parent = inventory
	b.Activated:Connect(function()
		local event = UI:FindFirstChild(fire)
		if event and event:IsA("BindableEvent") then
			event:Fire()
		end
	end)
	return b
end

local function adminButton(): GuiObject?
	local adminGui = playerGui:FindFirstChild("AdminHudGui")
	local admin = (adminGui and adminGui:FindFirstChild("AdminButton")) or (tray and tray:FindFirstChild("AdminButton"))
	if admin and admin:IsA("GuiObject") and (admin.Visible or admin.Parent == tray) then
		return admin
	end
	return nil
end

local function tiles(): { GuiObject }
	madeTile("settingsButton", "OpenSettings")
	madeTile("mapButton", "OpenCityMap")
	local list = {}
	for _, spec in TILES do
		local b = inventory:FindFirstChild(spec[1]) or (tray and tray:FindFirstChild(spec[1]))
		if b and b:IsA("GuiObject") then
			face(b, "TileNavy", spec[2], spec[3], false)
			table.insert(list, b)
		end
	end
	local admin = adminButton()
	if admin then
		face(admin, "TileGold", "ADMIN", "Admin", false)
		table.insert(list, admin)
	end
	return list
end

------------------------------------------------------------------------------------------------ PC: the grid and the top
local function layoutGrid()
	for i, b in tiles() do
		local k = HudLayout.scale() / HudLayout.chainScale(b.Parent)
		b.Size = UDim2.fromOffset(math.round(HudLayout.TILE * k), math.round(HudLayout.TILE * k))
		HudLayout.place(b, HudLayout.tileSlot(i))
	end
end

-- UI 2.2 (2026-12-20): the three sit in Roblox's top bar row, after the day clock (UI.HudLayout.topButtons); their gui
-- ignores the top bar inset there, so they are placed in a gui of their own (TopBarGui) that keeps them clear of the
-- HUD's ClusterScale and slides with the HUD (UI.Panels HUD list).
local topGui: ScreenGui? = nil
local function topBar(): ScreenGui
	if topGui and topGui.Parent then
		return topGui
	end
	local g = playerGui:FindFirstChild("TopBarGui") :: ScreenGui?
	if not g then
		local n = Instance.new("ScreenGui")
		n.Name = "TopBarGui"
		n.ResetOnSpawn = false
		n.IgnoreGuiInset = true
		n.ScreenInsets = Enum.ScreenInsets.None
		n.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		n.DisplayOrder = 3
		n.Parent = playerGui
		g = n
	end
	topGui = g
	return g :: ScreenGui
end

local function layoutTop()
	local size, slots = HudLayout.topButtons()
	for i, spec in TOP do
		local b = inventory:FindFirstChild(spec[1]) or (topGui and topGui:FindFirstChild(spec[1]))
		if b and b:IsA("GuiObject") then
			if b.Parent ~= topBar() then
				b.Parent = topBar()
			end
			face(b, spec[2], spec[3], spec[4], true)
			b.Size = UDim2.fromOffset(size.X, size.Y)
			HudLayout.place(b, slots[i])
		end
	end
end

------------------------------------------------------------------------------------------------ touch: MENU + grid
local function setFolded(fold: boolean)
	folded = fold
	local t = tray
	if not t then
		return
	end
	if fold then
		if t.Visible then
			Transitions.pop(t, false, 0.12)
			task.delay(0.12, function()
				if folded and tray == t then
					t.Visible = false
				end
			end)
		end
		return
	end
	t.Visible = true
	Transitions.pop(t, true, 0.16)
	local i = 0
	for _, b in t:GetChildren() do
		local pop = b:IsA("GuiObject") and b.Visible and popOf(b)
		if pop then
			i += 1
			pop.Scale = 0.3
			task.delay(0.035 * i, function()
				TweenService:Create(pop, POP_IN, { Scale = 1 }):Play()
			end)
		end
	end
end

local function makeMenu(): (GuiButton, Frame)
	local garage = inventory:FindFirstChild("garageButton") or (tray and tray:FindFirstChild("garageButton"))
	local m: GuiButton
	if garage and garage:IsA("GuiButton") then
		m = garage:Clone()
		for _, d in m:GetDescendants() do
			if d:IsA("UIScale") then
				d:Destroy()
			end
		end
	else
		m = Instance.new("ImageButton")
	end
	m.Name = "MenuButton"
	m.Size = UDim2.fromOffset(HudLayout.CELL, HudLayout.CELL)
	m.Visible = true
	m.Parent = inventory
	face(m, "TileNavy", "MENU", "Settings", false)
	local icon = (m:FindFirstChild("icon") or m:FindFirstChild("Icon")) :: GuiObject?
	if icon then
		icon.Visible = false
	end
	local bars = Instance.new("Frame")
	bars.Name = "Bars"
	bars.BackgroundTransparency = 1
	bars.AnchorPoint = Vector2.new(0.5, 0)
	bars.Position = UDim2.new(0.5, 0, 0.16, 0)
	bars.Size = UDim2.fromScale(0.5, 0.4)
	bars.ZIndex = m.ZIndex + 2
	bars.Parent = m
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0.18, 0)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = bars
	for i = 1, 3 do
		local bar = Instance.new("Frame")
		bar.Name = "Bar" .. i
		bar.BackgroundColor3 = Color3.new(1, 1, 1)
		bar.Size = UDim2.fromScale(1, 0.21)
		bar.ZIndex = m.ZIndex + 2
		bar.Parent = bars
		Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
		local stroke = Instance.new("UIStroke")
		stroke.Color = Kit.OUTLINE
		stroke.Thickness = 2
		stroke.Parent = bar
	end
	m.Activated:Connect(function()
		setFolded(not folded)
	end)

	local t = Instance.new("Frame")
	t.Name = "MenuTray"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromOffset(HudLayout.TILE * 4 + GRID_GAP * 3 + 28, HudLayout.TILE * 2 + GRID_GAP + 28)
	t.Visible = false
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(HudLayout.TILE, HudLayout.TILE)
	grid.CellPadding = UDim2.fromOffset(GRID_GAP, GRID_GAP)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.Parent = t
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingTop = UDim.new(0, 14), UDim.new(0, 14)
	pad.Parent = t
	t.Parent = inventory
	Kit.skin(t, "Panel", { always = true, behind = true })
	t.ZIndex = TRAY_Z + 1
	local back = inventory:FindFirstChild("KitBack_MenuTray")
	if back and back:IsA("GuiObject") then
		back.ZIndex = TRAY_Z
	end
	return m, t
end

local function placeMenu()
	local m, t = menuButton, tray
	if not (m and t) then
		return
	end
	local o, _ = HudLayout.safe()
	local e = HudLayout.edge()
	HudLayout.place(m, HudLayout.slot(o.X + e, o.Y + e, 0, 0))
	local k = HudLayout.chainScale(inventory)
	HudLayout.place(t, HudLayout.slot(o.X + e, o.Y + e + HudLayout.CELL * k + 8, 0, 0))
end

local function enterTouch()
	if touchMode then
		placeMenu()
		return
	end
	touchMode = true
	local m, t = makeMenu()
	menuButton, tray = m, t
	for i, b in tiles() do
		if not saved[b] then
			saved[b] = { parent = b.Parent :: Instance, order = b.LayoutOrder }
		end
		b.LayoutOrder = i
		b.Parent = t
		lift(b, TRAY_Z)
		if b:IsA("GuiButton") and not foldsOnTap[b] then
			foldsOnTap[b] = true;
			(b :: GuiButton).Activated:Connect(function()
				if touchMode then
					setFolded(true)
				end
			end)
		end
	end
	folded = true
	placeMenu()
end

local function leaveTouch()
	if not touchMode then
		return
	end
	touchMode = false
	for b, s in saved do
		if b.Parent then
			lift(b, -TRAY_Z)
			b.Parent = s.parent
			b.LayoutOrder = s.order
		end
	end
	table.clear(saved)
	if menuButton then
		menuButton:Destroy()
		menuButton = nil
	end
	if tray then
		tray:Destroy()
		tray = nil
	end
end

------------------------------------------------------------------------------------------------ the cash chip
local function placeCash()
	local cash = inventory:FindFirstChild("cashDisplay") :: GuiObject?
	if not cash then
		return
	end
	-- the chip art is 236 x 56 at scale 1 (the HUD's ClusterScale scales it with the column): the coin on the left, the
	-- amount filling the rest, the CASH caption hidden (the coin says it). UI 2.2: under the minimap, top right.
	cash.Size = UDim2.fromOffset(HudLayout.CHIP.X, HudLayout.CHIP.Y)
	local icon = cash:FindFirstChild("icon") :: GuiObject?
	if icon then
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 12, 0.5, -2)
		icon.Size = UDim2.fromOffset(42, 42)
	end
	local amount = cash:FindFirstChild("amount") :: TextLabel?
	if amount then
		amount.AnchorPoint = Vector2.zero
		amount.Position = UDim2.fromOffset(58, 4)
		amount.Size = UDim2.new(1, -72, 1, -12)
		amount.TextSize = 30
	end
	local caption = cash:FindFirstChild("caption") :: GuiObject?
	if caption then
		caption.Visible = false
	end
	HudLayout.place(cash, HudLayout.cash())
end

local function apply()
	if Panels.hudAway() then
		return -- (UI.Panels has the HUD away: laid out again when it comes back)
	end
	layoutTop()
	if HudLayout.isTouch() then
		enterTouch()
	else
		leaveTouch()
		layoutGrid()
	end
	placeCash()
end

-- a window opening folds the menu; the layout follows the device and the screen as they change
Panels.onChanged(function(name: string?)
	if name ~= nil and touchMode then
		setFolded(true)
	end
	task.delay(0.4, apply) -- (after the HUD has come back)
end)
HudLayout.changed:Connect(apply)
local cluster = inventory:FindFirstChildOfClass("UIScale")
if cluster then
	cluster:GetPropertyChangedSignal("Scale"):Connect(function()
		task.defer(apply)
	end)
end
-- the ADMIN button arrives with AdminHudGui (only for admins) and shows for role holders
local function watchAdmin(adminGui: Instance)
	local b = adminGui:WaitForChild("AdminButton", 5)
	if b and b:IsA("GuiObject") then
		b:GetPropertyChangedSignal("Visible"):Connect(function()
			task.defer(function()
				leaveTouch()
				apply()
			end)
		end)
	end
	task.delay(0.5, function()
		leaveTouch()
		apply()
	end)
end
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "AdminHudGui" then
		watchAdmin(child)
	end
end)
if playerGui:FindFirstChild("AdminHudGui") then
	task.spawn(watchAdmin, playerGui.AdminHudGui)
end
-- the day clock arrives and sizes after this script: the buttons follow its right end
task.spawn(function()
	local clock = playerGui:WaitForChild("DayClock", 30)
	local pill = clock and clock:WaitForChild("Pill", 5)
	if pill and pill:IsA("GuiObject") then
		pill:GetPropertyChangedSignal("AbsoluteSize"):Connect(HudLayout.refresh)
		pill:GetPropertyChangedSignal("AbsolutePosition"):Connect(HudLayout.refresh)
		HudLayout.refresh()
	end
end)
task.delay(1, apply)

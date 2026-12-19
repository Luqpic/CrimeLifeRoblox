--[[
	HudTouchLayout (client): where the menu buttons and the player plate rest. Since the UI 2.0 overhaul (2026-12-19,
	Claude Design boards 03 and 04) it lays out every device from UI.HudLayout, not only touch:

	  PC and pad   the player plate top left (level badge + XP bar from LevelingHud, the cash chip under them) and the
	               menu rail down the left edge, centred between the plate and the weapon card, in the colour-job order:
	               STORE (yellow), WEAPONS, CRATES (grape), GARAGE, CREW, PROFILE, SETTINGS, then ADMIN for admins.
	               A short window wraps the rail into a second column.
	  Touch        (UserInputService.PreferredInput Touch: phones and tablets) the buttons fold into one MENU button at
	               the top left; a tap opens them as a 4 x 2 grid with labels, each popping in a beat after the last;
	               a tap on MENU, on a button, or a window opening folds it again. Badge, cash and XP sit beside MENU.
	               2026-12-01: developer, "I don't want to crowd teh screen with too much GUIs on viewport which makes
	               it hard for mobile and tablet players too".

	The buttons keep their own effects: HudButtonEffects' hover and bounce (a grid ignores Position, so the bounce is a
	size pulse there), IconFx's moves and labels, UI.Panels' HUD slide (MENU, the grid and the cash chip are top-level
	pieces of Custom Inventory, so they slide with the HUD).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Panels = require(UI:WaitForChild("Panels"))
local Transitions = require(UI:WaitForChild("Transitions"))
local HudLayout = require(UI:WaitForChild("HudLayout"))
local Kit = require(UI:WaitForChild("Kit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local inventory = playerGui:WaitForChild("Custom Inventory")

-- The rail and the grid, top to bottom (2026-12-19, board 03): the STORE first (yellow), crates (grape) high, the
-- settings gear last. The settings button is made here (SettingsController opens the window).
local ORDER = { "gamepassButton", "weaponaryButton", "cratesButton", "garageButton", "crewButton", "playerCardButton", "settingsButton" }
-- the word under each button in the touch grid (PC shows it as a hover label, IconFx)
local WORDS = {
	gamepassButton = "STORE", weaponaryButton = "WEAPONS", cratesButton = "CRATES", garageButton = "GARAGE",
	crewButton = "CREW", playerCardButton = "PROFILE", settingsButton = "SETTINGS", AdminButton = "ADMIN",
}
local CELL, GAP = HudLayout.CELL, 10
local GRID_GAP_X, GRID_GAP_Y = 52, 34 -- the touch grid: room for each word under its button

type Saved = { parent: Instance, size: UDim2, order: number }
local saved: { [GuiObject]: Saved } = {}
local menuButton: GuiButton? = nil
local tray: Frame? = nil
local folded = true
local touchMode = false
local foldsOnTap = setmetatable({}, { __mode = "k" }) :: { [GuiButton]: boolean }
local POP_IN = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function popOf(b: GuiObject): UIScale?
	local pop = b:FindFirstChild("Pop")
	if pop and pop:IsA("UIScale") then
		return pop
	end
	if b:FindFirstChildOfClass("UIScale") then
		return nil
	end
	local made = Instance.new("UIScale")
	made.Name = "Pop"
	made.Parent = b
	return made
end

-- The SETTINGS button: a copy of the garage button (the kit's square navy look) with the settings icon.
local function settingsButton(): GuiButton?
	local existing = inventory:FindFirstChild("settingsButton") or (tray and tray:FindFirstChild("settingsButton"))
	if existing and existing:IsA("GuiButton") then
		return existing
	end
	local garage = inventory:FindFirstChild("garageButton") or (tray and tray:FindFirstChild("garageButton"))
	if not (garage and garage:IsA("GuiButton")) then
		return nil
	end
	local b = garage:Clone()
	b.Name = "settingsButton"
	local icon = b:FindFirstChild("icon")
	if icon and icon:IsA("ImageLabel") then
		local Icons = require(UI:WaitForChild("Icons")) :: any
		icon.Image = Icons.Settings
		icon:SetAttribute("IconName", "Settings")
	end
	b:SetAttribute("HoverLabel", "SETTINGS")
	local word = b:FindFirstChild("Label")
	if word and word:IsA("TextLabel") then
		word.Text = "SETTINGS" -- (the garage copy's hidden word said CAR)
	end
	b.Parent = inventory
	b.Activated:Connect(function()
		local open = UI:FindFirstChild("OpenSettings")
		if open and open:IsA("BindableEvent") then
			open:Fire()
		end
	end)
	return b
end

local function buttons(): { GuiObject }
	settingsButton()
	local list = {}
	for _, name in ORDER do
		local b = inventory:FindFirstChild(name) or (tray and tray:FindFirstChild(name))
		if b and b:IsA("GuiObject") then
			table.insert(list, b)
		end
	end
	local adminGui = playerGui:FindFirstChild("AdminHudGui")
	local admin = (adminGui and adminGui:FindFirstChild("AdminButton")) or (tray and tray:FindFirstChild("AdminButton"))
	if admin and admin:IsA("GuiObject") and admin.Visible then
		table.insert(list, admin)
	end
	return list
end

------------------------------------------------------------------------------------------------ PC: the rail
local function crewBottom(): number?
	local strip = playerGui:FindFirstChild("CrewStripGui")
	local root = strip and strip:FindFirstChild("Strip")
	if root and root:IsA("GuiObject") and root.Visible and root.AbsoluteSize.Y > 1 then
		return root.AbsolutePosition.Y + root.AbsoluteSize.Y
	end
	return nil
end

local function layoutRail()
	local list = buttons()
	local under = crewBottom()
	for i, b in list do
		local s = HudLayout.railSlot(i, #list, under)
		-- the ADMIN button lives in its own ScreenGui (AdminHudGui, same scale as the column)
		b.Size = UDim2.fromOffset(CELL, CELL)
		HudLayout.place(b, s)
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

local function word(b: GuiObject, shown: boolean)
	local w = b:FindFirstChild("GridWord") :: TextLabel?
	if not shown then
		if w then
			w.Visible = false
		end
		return
	end
	if not w then
		local n = Instance.new("TextLabel")
		n.Name = "GridWord"
		n.BackgroundTransparency = 1
		n.AnchorPoint = Vector2.new(0.5, 0)
		n.Position = UDim2.new(0.5, 0, 1, 2)
		-- the word may run into the column gap (GRID_GAP_X); 14 px on screen, the readable floor
		n.Size = UDim2.new(1, GRID_GAP_X, 0, 26)
		n.TextSize = math.ceil(14 / HudLayout.chainScale(inventory))
		n.TextColor3 = Color3.new(1, 1, 1)
		n.Text = WORDS[b.Name] or ""
		n:SetAttribute("KitDisplay", true)
		n.ZIndex = b.ZIndex + 3
		n.Parent = b
		Kit.text(n)
		w = n
	end
	(w :: TextLabel).Visible = true
end

local function makeMenu(): (GuiButton, Frame)
	local garage = inventory:FindFirstChild("garageButton") or (tray and tray:FindFirstChild("garageButton"))
	-- MENU wears the column's look (a copy of the garage button) with three bars and the word MENU
	local m: GuiButton
	if garage and garage:IsA("GuiButton") then
		m = garage:Clone()
		for name in m:GetAttributes() do
			if name ~= "KitPiece" then
				m:SetAttribute(name, nil)
			end
		end
		for _, d in m:GetDescendants() do
			if d:IsA("ImageLabel") and d:GetAttribute("IconName") then
				d:Destroy()
			elseif d:IsA("TextLabel") or d:IsA("TextButton") then
				(d :: TextLabel).Text = "MENU"
				d.Visible = true
			end
		end
		if m:IsA("TextButton") then
			(m :: TextButton).Text = "MENU"
		end
	else
		local b = Instance.new("TextButton")
		b.Text = "MENU"
		b.TextSize = 18
		b.BackgroundColor3 = Color3.fromRGB(46, 58, 110)
		m = b
	end
	m.Name = "MenuButton"
	m.Size = UDim2.fromOffset(CELL, CELL)
	m.Visible = true
	m:SetAttribute("HoverLabel", nil)
	m.Parent = inventory
	m.Activated:Connect(function()
		setFolded(not folded)
	end)

	local t = Instance.new("Frame")
	t.Name = "MenuTray"
	t.BackgroundTransparency = 1
	-- four columns, two rows, a word under each button (in the gaps: the grid sizes the buttons square)
	t.Size = UDim2.fromOffset(CELL * 4 + GRID_GAP_X * 3 + 24, CELL * 2 + GRID_GAP_Y + 26 + 24)
	t.Visible = false
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(CELL, CELL)
	grid.CellPadding = UDim2.fromOffset(GRID_GAP_X, GRID_GAP_Y)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.Parent = t
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingTop = UDim.new(0, 12 + GRID_GAP_X / 2 - 8), UDim.new(0, 12)
	pad.Parent = t
	t.Parent = inventory
	-- the grid sits on a kit panel so the buttons read over a busy street
	Kit.skin(t, "Panel", { always = true, behind = true })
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
	HudLayout.place(t, HudLayout.slot(o.X + e, o.Y + e + CELL * k + 8, 0, 0))
end

local function enterTouch()
	if touchMode then
		placeMenu()
		return
	end
	touchMode = true
	local m, t = makeMenu()
	menuButton, tray = m, t
	for i, b in buttons() do
		if not saved[b] then
			saved[b] = { parent = b.Parent :: Instance, size = b.Size, order = b.LayoutOrder }
		end
		b.LayoutOrder = i
		b.Parent = t
		b.Size = UDim2.fromOffset(CELL, CELL)
		word(b, true)
		if b:IsA("GuiButton") and not foldsOnTap[b] then
			foldsOnTap[b] = true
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
			b.Parent = s.parent
			b.Size, b.LayoutOrder = s.size, s.order
			word(b, false)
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
	local plate = HudLayout.plate()
	-- the chip art is 236 x 56 at scale 1 (the HUD's ClusterScale scales it with the column): the coin on the left,
	-- the amount filling the rest, the CASH caption hidden (the coin says it; board 03)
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
	HudLayout.place(cash, plate.cash)
end

local function apply()
	if Panels.hudAway() then
		return -- (UI.Panels has the HUD away: laid out again when it comes back)
	end
	if HudLayout.isTouch() then
		enterTouch()
	else
		leaveTouch()
		layoutRail()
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
inventory:FindFirstChildOfClass("UIScale")
local cluster = inventory:FindFirstChildOfClass("UIScale")
if cluster then
	cluster:GetPropertyChangedSignal("Scale"):Connect(function()
		task.defer(apply)
	end)
end
-- the ADMIN button arrives with AdminHudGui (only for admins); the crew strip changes height as crew join
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "AdminHudGui" then
		task.delay(0.5, function()
			leaveTouch()
			apply()
		end)
	elseif child.Name == "CrewStripGui" then
		local strip = child:WaitForChild("Strip", 5)
		if strip and strip:IsA("GuiObject") then
			strip:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				task.defer(apply)
			end)
		end
	end
end)
local strip = playerGui:FindFirstChild("CrewStripGui")
local stripRoot = strip and strip:FindFirstChild("Strip")
if stripRoot and stripRoot:IsA("GuiObject") then
	stripRoot:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(apply)
	end)
end
task.delay(1, apply)

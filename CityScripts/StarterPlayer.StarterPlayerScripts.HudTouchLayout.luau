--[[
	HudTouchLayout (client; 2026-12-01, developer: "we are considering mobile players too. Ensure to scale for mobileplayers.
	I don't want to crowd teh screen with too much GUIs on viewport which makes it hard for mobile and tablet players too";
	pickers "Fold the button column", "Smaller minimap"). On a touch screen (UserInputService.PreferredInput Touch: phones
	and tablets):
	  - the HUD buttons (Custom Inventory's column and the ADMIN button) fold into one MENU button at the top left, under
	    the Roblox top bar and clear of the thumbstick; a tap opens them as a 2 x 4 grid under it, each popping in a beat
	    after the last; a tap on MENU, on a button, or a panel opening folds it again. The cash readout sits beside MENU.
	  - the minimap is CityMapController's (small and round on touch, a tap opens the city map).
	Mouse and pad keep the PC column: every button goes back to the parent, place and size it came from.
	The column's own effects keep working: HudButtonEffects' hover and bounce (a grid ignores Position, so the bounce is
	a size pulse only here), IconFx's moves and long-press labels, UI.Panels' HUD slide (MENU, the grid and the cash
	readout are top-level pieces of Custom Inventory).
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Panels = require(UI:WaitForChild("Panels"))
local Transitions = require(UI:WaitForChild("Transitions"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local inventory = playerGui:WaitForChild("Custom Inventory")

-- (the cash shop and gamepasses are one STORE since 2026-12-01: gamepassButton; cashShopButton is gone)
local ORDER = { "crewButton", "cratesButton", "garageButton", "weaponaryButton", "playerCardButton", "gamepassButton" } -- (the quests went 2026-12-07)
local CELL, GAP, EDGE = 76, 8, 12 -- the column's own button size; the gaps; from the safe top and left
local LEFT = 27 -- the column's own left edge

type Saved = { parent: Instance, position: UDim2, anchor: Vector2, size: UDim2, order: number }
local saved: { [GuiObject]: Saved } = {}
local menuButton: GuiButton? = nil
local tray: Frame? = nil
local cashSaved: Saved? = nil
local folded = true
local touchMode = false
local foldsOnTap = setmetatable({}, { __mode = "k" }) :: { [GuiButton]: boolean }
local POP_IN = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- A button's own pop scale (its "Pop" UIScale, as UI.Transitions uses; none when it carries another UIScale).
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

-- Studio only: player attribute DebugTouchLayout = true shows the touch layout on a mouse (for checking it in Play).
local IS_STUDIO = game:GetService("RunService"):IsStudio()
local function isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
		or (IS_STUDIO and player:GetAttribute("DebugTouchLayout") == true)
end

local function buttons(): { GuiObject }
	local list = {}
	for _, name in ORDER do
		local b = inventory:FindFirstChild(name) or (tray and tray:FindFirstChild(name))
		if b and b:IsA("GuiObject") then
			table.insert(list, b)
		end
	end
	local adminGui = playerGui:FindFirstChild("AdminHudGui")
	local admin = (adminGui and adminGui:FindFirstChild("AdminButton")) or (tray and tray:FindFirstChild("AdminButton"))
	if admin and admin:IsA("GuiObject") then
		table.insert(list, 1, admin)
	end
	return list
end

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
	-- the MENU button wears the column's own look (a copy of the CAR button: the kit's square navy button), with the
	-- word MENU where the car picture is (the button's hidden word label shown, its icon dropped)
	local m: GuiButton
	if garage and garage:IsA("GuiButton") then
		m = garage:Clone()
		for name in m:GetAttributes() do
			m:SetAttribute(name, nil)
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
	m.AnchorPoint = Vector2.zero
	m.Position = UDim2.fromOffset(LEFT, EDGE)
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
	t.AnchorPoint = Vector2.zero
	t.Position = UDim2.fromOffset(LEFT, EDGE + CELL + GAP)
	t.Size = UDim2.fromOffset(CELL * 2 + GAP, CELL * 4 + GAP * 3)
	t.Visible = false
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(CELL, CELL)
	grid.CellPadding = UDim2.fromOffset(GAP, GAP)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.Parent = t
	t.Parent = inventory
	return m, t
end

local function enterTouch()
	if touchMode then
		return
	end
	touchMode = true
	local m, t = makeMenu()
	menuButton, tray = m, t
	for i, b in buttons() do
		if not saved[b] then
			saved[b] = { parent = b.Parent :: Instance, position = b.Position, anchor = b.AnchorPoint, size = b.Size, order = b.LayoutOrder }
		end
		b.LayoutOrder = i
		b.Parent = t
		b.Size = UDim2.fromOffset(CELL, CELL)
		if b:IsA("GuiButton") and not foldsOnTap[b] then
			foldsOnTap[b] = true
			(b :: GuiButton).Activated:Connect(function()
				if touchMode then
					setFolded(true)
				end
			end)
		end
	end
	local cash = inventory:FindFirstChild("cashDisplay") :: GuiObject?
	if cash then
		cashSaved = cashSaved or { parent = inventory, position = cash.Position, anchor = cash.AnchorPoint, size = cash.Size, order = cash.LayoutOrder }
		cash.AnchorPoint = Vector2.zero
		cash.Position = UDim2.fromOffset(LEFT + CELL + GAP + 4, EDGE)
	end
	folded = true
end

local function leaveTouch()
	if not touchMode then
		return
	end
	touchMode = false
	for b, s in saved do
		if b.Parent then
			b.Parent = s.parent
			b.Position, b.AnchorPoint, b.Size, b.LayoutOrder = s.position, s.anchor, s.size, s.order
		end
	end
	table.clear(saved)
	local cash = inventory:FindFirstChild("cashDisplay") :: GuiObject?
	if cash and cashSaved then
		cash.Position, cash.AnchorPoint = cashSaved.position, cashSaved.anchor
	end
	if menuButton then
		menuButton:Destroy()
		menuButton = nil
	end
	if tray then
		tray:Destroy()
		tray = nil
	end
end

local function apply()
	if Panels.hudAway() then
		return -- (UI.Panels has the HUD away: re-laid out when it comes back)
	end
	if isTouch() then
		enterTouch()
	else
		leaveTouch()
	end
end

-- a panel opening folds the menu; the layout follows the device as it changes (a tablet with a keyboard, a pad)
Panels.onChanged(function(name: string?)
	if name ~= nil and touchMode then
		setFolded(true)
	end
	task.delay(0.4, apply) -- (after the HUD has come back)
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(apply)
player:GetAttributeChangedSignal("DebugTouchLayout"):Connect(apply)
-- the ADMIN button arrives with AdminHudGui (only for admins) and the garage button a moment after the column
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "AdminHudGui" and touchMode then
		task.delay(0.5, function()
			leaveTouch()
			apply()
		end)
	end
end)
task.delay(1, apply)

--!strict
-- The STORE panel (2026-12-01, developer: "combine the gamepass and cash shop GUI HUD, rework the frame on top of it.
-- Ensure they transition seamlessly between each other"; pickers "One STORE button", "Tabs in the header"). One panel
-- built from the cash shop's frame (GuiTemplates.CashShop: the ribbon, the balance, the close) with two pages under two
-- header tabs: CashPage (the cash tiers' grid) and PassPage (the gamepass grid taken from GuiTemplates.GamepassShop),
-- their tile templates beside them. Built here once for both uses, so the Edit copy is what Play shows:
--   StarterPlayerScripts.StoreController (run time) and the Edit preview (StarterGui.StoreGui, attribute EditPreview).
-- The look comes from UI.KitMap's StoreGui rules.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IconFx = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("IconFx"))

local StoreBuild = {}

StoreBuild.TABS = {
	{ key = "cash", name = "TabCash", text = "CASH", icon = "CashShop", page = "CashPage" },
	{ key = "passes", name = "TabPasses", text = "GAMEPASSES", icon = "Store", page = "PassPage" },
}
local TAB_TOP, TAB_H, TAB_W, TAB_GAP = 72, 50, 220, 10
local PAGE_TOP = TAB_TOP + TAB_H + 10
-- 2026-12-01 round 2 (developer: "Add inner frame inside of the store frame"; "Have some gap for the coming soon button
-- and the bottom of the card inside"): both pages sit in one inner frame (Inner, a kit Well) under the tabs, the grid
-- INNER_PAD inside it; the tiles are 222 x 188 with their button 14 px above the tile's bottom.
-- (round 3, developer: "Leave no gap between the inner frame and the tabs on top of it": the frame starts where the
-- tabs end, so the tabs stand on it)
local INNER_TOP, INNER_SIDE, INNER_BOTTOM, INNER_PAD = TAB_TOP + TAB_H, 20, 18, 14
local TILE_W, TILE_H, TILE_GAP = 222, 188, 12
local TILE_LAYOUT = {
	-- name = { x, y, w, h } in the tile (x nil: keep the template's own X)
	Plate = { 11, 12, 200, 70 },
	Amount = { nil, 86, nil, 28 },
	Caption = { nil, 112, nil, 16 },
	IconPlaceholder = { nil, 10, 70, 70 },
	PassName = { nil, 84, nil, 24 },
	Description = { nil, 106, nil, 18 },
	BuyButton = { 16, 136, 190, 38 },
}
local function layTile(tile: Instance)
	for name, box in TILE_LAYOUT do
		local o = tile:FindFirstChild(name)
		if o and o:IsA("GuiObject") then
			local x, y, w, h = box[1], box[2], box[3], box[4]
			o.Position = UDim2.new(o.Position.X.Scale, x or o.Position.X.Offset, 0, y)
			o.Size = UDim2.new(o.Size.X.Scale, w or o.Size.X.Offset, 0, h)
		end
	end
end

function StoreBuild.build(templates: Instance): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "StoreGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	-- Sibling (2026-12-01): children draw over their parent, so the inner frame sits under the pages by ZIndex alone
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local store = (templates:WaitForChild("CashShop") :: GuiObject):Clone()
	store.Name = "Store"
	store.Visible = false
	store.Parent = gui
	local passShop = (templates:WaitForChild("GamepassShop") :: GuiObject):Clone()

	local subtitle = store:FindFirstChild("Subtitle")
	if subtitle and subtitle:IsA("GuiObject") then
		subtitle.Visible = false -- the tabs take its line
	end
	local titleLabel = store:FindFirstChild("TitleLabel", true)
	if titleLabel and titleLabel:IsA("TextLabel") then
		titleLabel.Text = "STORE"
	end

	local cashPage = store:WaitForChild("Grid") :: GuiObject
	cashPage.Name = "CashPage"
	local passPage = passShop:WaitForChild("Grid") :: GuiObject
	passPage.Name = "PassPage"
	passPage.Parent = store
	local passTemplate = passShop:WaitForChild("PassTemplate")
	passTemplate.Parent = store
	passShop:Destroy()
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundTransparency = 1
	inner.Position = UDim2.fromOffset(INNER_SIDE, INNER_TOP)
	inner.Size = UDim2.new(1, -INNER_SIDE * 2, 1, -(INNER_TOP + INNER_BOTTOM))
	inner.ZIndex = 2
	inner.Parent = store
	for _, page in { cashPage, passPage } do
		page.Position = UDim2.fromOffset(INNER_SIDE + INNER_PAD, INNER_TOP + INNER_PAD)
		page.Size = UDim2.new(1, -(INNER_SIDE + INNER_PAD) * 2, 1, -(INNER_TOP + INNER_BOTTOM + INNER_PAD * 2))
		page.ZIndex = 3
	end
	-- two full rows of tiles on both pages; more passes scroll
	for _, page in { cashPage, passPage } do
		local layout = page:FindFirstChildOfClass("UIGridLayout")
		if layout then
			layout.CellSize = UDim2.fromOffset(TILE_W, TILE_H)
			layout.CellPadding = UDim2.fromOffset(TILE_GAP, TILE_GAP)
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		end
	end
	for _, name in { "TierTemplate", "PassTemplate" } do
		local t = store:FindFirstChild(name)
		if t and t:IsA("GuiObject") then
			t.Size = UDim2.fromOffset(TILE_W, TILE_H)
			layTile(t)
		end
	end
	passPage.Visible = false

	local tabs = Instance.new("Frame")
	tabs.Name = "Tabs"
	tabs.BackgroundTransparency = 1
	tabs.Position = UDim2.fromOffset(INNER_SIDE + 4, TAB_TOP)
	tabs.Size = UDim2.new(1, -48, 0, TAB_H)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.Padding = UDim.new(0, TAB_GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = tabs
	for i, spec in StoreBuild.TABS do
		local tab = Instance.new("TextButton")
		tab.Name = spec.name
		tab.LayoutOrder = i
		tab.Size = UDim2.fromOffset(TAB_W, TAB_H)
		tab.Text = ""
		tab.AutoButtonColor = false
		tab.BackgroundColor3 = Color3.fromRGB(46, 58, 110)
		-- the kit draws TabOn under 0.1 and TabOff above it (KitMap stateByTransparency)
		tab.BackgroundTransparency = if i == 1 then 0 else 0.5
		tab:SetAttribute("HoverLabel", nil)
		IconFx.place(tab, spec.icon, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 18, 0.5, -2),
			Size = UDim2.fromOffset(32, 32),
			ZIndex = 4,
		})
		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(56, 0)
		label.Size = UDim2.new(1, -66, 1, -4)
		label.Text = spec.text
		label.TextSize = 20
		label.TextColor3 = Color3.new(1, 1, 1)
		label.ZIndex = 4
		label.Parent = tab
		tab.Parent = tabs
	end
	tabs.Parent = store
	return gui
end

return StoreBuild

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
local INNER_TOP, INNER_SIDE, INNER_BOTTOM, INNER_PAD = TAB_TOP + TAB_H, 20, 26, 14 -- (2026-12-02: "Add some gap at the bottom")
local TILE_W, TILE_H, TILE_GAP = 222, 188, 12
local TILE_LAYOUT = {
	-- name = { x, y, w, h } in the tile (x nil: keep the template's own X)
	Plate = { 11, 12, 200, 70 },
	Amount = { nil, 90, nil, 38 }, -- (2026-12-22: the coin says cash, the CASH line under it is gone)
	-- a pass card reads like a cash card (2026-12-02, developer: "Make the cards the same format as the cash"): its icon
	-- in the same inner plate, the name where the amount is, its line under it
	PassName = { nil, 86, nil, 28 },
	Description = { nil, 114, nil, 18 },
	BuyButton = { 16, 136, 190, 38 },
}
-- Both pages one way (2026-12-02, developer: "In the gamepass section, the cards aren't centered like the cash, sync
-- their looks and the way you scroll and their frame"): each page is the same scrolling list filling the inner frame
-- (RIM inside its drawn edge, so a scrolled card is cut at the frame, not short of it), its cards INNER_PAD from that
-- edge and centred, the bar in the right padding (it never pushes them); a page that fits shows no bar.
local RIM, BAR = 4, 6
local function asScroller(page: GuiObject): ScrollingFrame
	local list: ScrollingFrame
	if page:IsA("ScrollingFrame") then
		list = page
	else
		list = Instance.new("ScrollingFrame")
		list.Name = page.Name
		list.Visible = page.Visible
		for _, child in page:GetChildren() do
			child.Parent = list
		end
		list.Parent = page.Parent
		page:Destroy()
	end
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(INNER_SIDE + RIM, INNER_TOP + RIM)
	list.Size = UDim2.new(1, -(INNER_SIDE + RIM) * 2, 1, -(INNER_TOP + INNER_BOTTOM + RIM * 2))
	list.ZIndex = 3
	list.ClipsDescendants = true
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = BAR
	list.VerticalScrollBarInset = Enum.ScrollBarInset.Always
	list.ScrollBarImageColor3 = Color3.fromRGB(150, 160, 210)
	list.ScrollBarImageTransparency = 0.2
	list.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	local pad = list:FindFirstChildOfClass("UIPadding") or Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, INNER_PAD - RIM)
	pad.PaddingRight = UDim.new(0, INNER_PAD - RIM - BAR) -- (with the bar's column: centred on the whole frame)
	pad.PaddingTop = UDim.new(0, INNER_PAD - RIM)
	pad.PaddingBottom = UDim.new(0, INNER_PAD - RIM)
	pad.Parent = list
	return list
end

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
	cashPage = asScroller(cashPage)
	passPage = asScroller(passPage)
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
	-- two full rows of tiles on both pages; more passes scroll
	for _, page in { cashPage, passPage } do
		local layout = page:FindFirstChildOfClass("UIGridLayout")
		if layout then
			layout.CellSize = UDim2.fromOffset(TILE_W, TILE_H)
			layout.CellPadding = UDim2.fromOffset(TILE_GAP, TILE_GAP)
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		end
	end
	-- the pass card gets the cash card's plate (a kit Well) with its icon in it; the round placeholder goes
	local passCard = store:FindFirstChild("PassTemplate")
	if passCard then
		local holder = passCard:FindFirstChild("IconPlaceholder")
		if holder and holder:IsA("GuiObject") then
			holder.Visible = false
		end
		local plate = passCard:FindFirstChild("Plate") or Instance.new("Frame")
		plate.Name = "Plate"
		;(plate :: Frame).BackgroundTransparency = 0 -- (as the cash card's: the kit draws its Well over a shown background)
		;(plate :: Frame).ZIndex = 3
		plate.Parent = passCard
		local icon = plate:FindFirstChild("Icon") or Instance.new("ImageLabel")
		icon.Name = "Icon"
		local img = icon :: ImageLabel
		img.BackgroundTransparency = 1
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromOffset(56, 56)
		img.ScaleType = Enum.ScaleType.Fit
		img.ZIndex = 4
		icon.Parent = plate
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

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

function StoreBuild.build(templates: Instance): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "StoreGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global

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
	for _, page in { cashPage, passPage } do
		page.Position = UDim2.fromOffset(24, PAGE_TOP)
		page.Size = UDim2.new(1, -48, 1, -(PAGE_TOP + 20))
	end
	-- two full rows of tiles under the tabs on both pages (a tile's own content ends at 194); more passes scroll
	for _, page in { cashPage, passPage } do
		local layout = page:FindFirstChildOfClass("UIGridLayout")
		if layout then
			layout.CellSize = UDim2.fromOffset(226, 196)
		end
	end
	for _, name in { "TierTemplate", "PassTemplate" } do
		local t = store:FindFirstChild(name)
		if t and t:IsA("GuiObject") then
			t.Size = UDim2.fromOffset(226, 196)
		end
	end
	passPage.Visible = false

	local tabs = Instance.new("Frame")
	tabs.Name = "Tabs"
	tabs.BackgroundTransparency = 1
	tabs.Position = UDim2.fromOffset(24, TAB_TOP)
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

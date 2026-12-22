-- The STORE (2026-12-01, developer: "combine the gamepass and cash shop GUI HUD, rework the frame on top of it. Ensure
-- they transition seamlessly between each other"; pickers "One STORE button", "Tabs in the header"). Replaces
-- CashShopController and GamepassShopController (their tiles, prices and purchase remotes, unchanged): one panel
-- (UI.StoreBuild) opened from the HUD column's STORE button (gamepassButton; the cashShopButton is gone), on the tab you
-- used last. A tab swap slides the old page out and the new one in with a fade (UI.Transitions.swap), as the weapon and
-- crate pages do; the ribbon, balance and close stay put.
--
-- No purchase logic lives here. A tile sends its KEY to the server, which owns the ids and the prompt
-- (MonetizationService). A tier or pass with no id configured renders disabled ("COMING SOON") and never fires.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Monetization.Constants)
local MenuFovBlur = require(ReplicatedStorage.Modules.MenuFovBlur)
local UI = ReplicatedStorage:WaitForChild("UI")
local Sounds = require(UI.Sounds)
local Effects = require(UI.Effects)
local Panels = require(UI:WaitForChild("Panels"))
local Kit = require(UI:WaitForChild("Kit"))
local Transitions = require(UI:WaitForChild("Transitions"))
local StoreBuild = require(UI:WaitForChild("StoreBuild"))
local CashIcon = require(UI:WaitForChild("CashIcon"))
local Icons = require(UI:WaitForChild("Icons"))
-- each pass's picture in its card's plate (2026-12-02: the cards read like the cash ones)
local PASS_ICONS = {
	DoubleCash = "Cash", DoubleXp = "XP", Vip = "Vip", ExtraSlot = "ExtraSlot", FastReload = "Reload",
	InfiniteSprint = "Stamina", RPG = "RPG", CrewDuffelX2 = "Duffel",
}

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local guiTemplates = ReplicatedStorage:WaitForChild("GuiTemplates")
local productRemote = ReplicatedStorage.Monetization.Remotes.PromptProductPurchase
local passRemote = ReplicatedStorage.Monetization.Remotes.PromptGamepassPurchase

local ACCENT = Color3.fromHex("FFD22E") -- UI 2.0: cash and the main action are yellow (was the lime #CBF23C)
local INSET = Color3.fromHex("12141A")
local DEEP = Color3.fromHex("0E1016")
local DISABLED_COLOR = Color3.fromHex("2A2F3C")
local DISABLED_TEXT = Color3.fromHex("DCE2F5") -- (2026-12-22: grey on the grey button could not be read)

local gui = StoreBuild.build(guiTemplates)
gui.Parent = playerGui
local store = gui:WaitForChild("Store") :: GuiObject
local pages = { cash = store:WaitForChild("CashPage") :: GuiObject, passes = store:WaitForChild("PassPage") :: GuiObject }
local tierTemplate = store:WaitForChild("TierTemplate")
local passTemplate = store:WaitForChild("PassTemplate")
local closeButton = store:WaitForChild("TitleBar"):WaitForChild("CloseButton")
local balanceAmount = store.TitleBar:WaitForChild("Balance"):WaitForChild("amount") :: TextLabel

local function withThousands(value: number): string
	local grouped = tostring(math.floor(value)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (grouped:gsub("^,", ""))
end

local function disable(button: TextButton)
	button.Text = "COMING SOON"
	button.BackgroundColor3 = DISABLED_COLOR
	button.TextColor3 = DISABLED_TEXT
	button.AutoButtonColor = false
	button.Active = false
	-- the kit's grey button (a lime or gold one read as buyable); after KitSkinner has skinned the new tile
	task.delay(0.3, function()
		if button:GetAttribute("KitPiece") then
			Kit.set(button, "ButtonGrey")
		end
	end)
end

local function buildCash()
	for order, tier in Constants.CashTiers do
		local tile = tierTemplate:Clone()
		tile.Name = tier.key
		tile.LayoutOrder = order
		tile.Visible = true
		tile.Parent = pages.cash
		tile.Amount.Text = withThousands(tier.amount)
		CashIcon.attach(tile.Amount) -- 2026-12-01: the cash icon on every cash amount
		tile.BestValue.Visible = tier.bestValue
		local stroke = tile:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if tier.bestValue then ACCENT else DISABLED_COLOR
			stroke.Thickness = if tier.bestValue then 2 else 1
		end
		local buy = tile.BuyButton :: TextButton
		if Constants.isConfigured(tier.productId) then
			buy.Text = `R$ {withThousands(tier.robux)}`
			Sounds.bind(buy)
			buy.MouseButton1Click:Connect(function()
				productRemote:FireServer(tier.key)
			end)
		else
			disable(buy)
		end
	end
end

local function buildPasses()
	for order, pass in Constants.Gamepasses do
		if pass.shop == false then
			continue -- sold elsewhere (the heist duffel passes: the duffel upgrade dialog)
		end
		local tile = passTemplate:Clone()
		tile.Name = pass.key
		tile.LayoutOrder = order
		tile.Visible = true
		tile.Parent = pages.passes
		tile.PassName.Text = pass.name
		tile.Description.Text = pass.description
		local plateIcon = tile:FindFirstChild("Plate") and tile.Plate:FindFirstChild("Icon")
		if plateIcon then
			plateIcon.Image = Icons[PASS_ICONS[pass.key] or "Store"] or ""
		end
		local buy = tile.BuyButton :: TextButton
		local owned = Constants.ownedAttributeFor(pass.key)
		local configured = Constants.isConfigured(pass.gamepassId)
		local function refresh()
			if not configured then
				disable(buy)
				return
			end
			local stroke = tile:FindFirstChildOfClass("UIStroke")
			local has = player:GetAttribute(owned) == true
			buy.Text = if has then "OWNED" else `R$ {withThousands(pass.robux)}`
			buy.BackgroundColor3 = if has then INSET else ACCENT
			buy.TextColor3 = if has then ACCENT else DEEP
			buy.AutoButtonColor = not has
			buy.Active = not has
			if stroke then
				stroke.Color = if has then ACCENT else DISABLED_COLOR
				stroke.Thickness = if has then 2 else 1
			end
		end
		refresh()
		player:GetAttributeChangedSignal(owned):Connect(refresh)
		Sounds.bind(buy)
		buy.MouseButton1Click:Connect(function()
			if buy.Active then
				passRemote:FireServer(pass.key)
			end
		end)
	end
end

local function bindBalance()
	local leaderstats = player:WaitForChild("leaderstats", 30)
	local cash = leaderstats and leaderstats:WaitForChild("Cash", 30)
	if not cash then
		return
	end
	balanceAmount.Text = withThousands(cash.Value)
	cash.Changed:Connect(function(value: number)
		balanceAmount.Text = withThousands(value)
	end)
end

-- tabs: the one shown is opaque (the kit draws TabOn), the other half clear (TabOff)
local current = "cash"
local tabButtons: { [string]: GuiButton } = {}
local function showTab(key: string, animate: boolean)
	for _, spec in StoreBuild.TABS do
		local tab = tabButtons[spec.key]
		if tab then
			tab.BackgroundTransparency = if spec.key == key then 0 else 0.5
		end
	end
	if key == current then
		return
	end
	if animate then
		require(ReplicatedStorage.UI.Sounds).play("Tab") -- (house sound, 2026-12-09)
	end
	local from, to = pages[current], pages[key]
	current = key
	if animate and store.Visible then
		Transitions.swap(from, to, if key == "passes" then 1 else -1)
	else
		from.Visible = false
		to.Visible = true
	end
end
for _, spec in StoreBuild.TABS do
	local tab = store.Tabs:WaitForChild(spec.name) :: GuiButton
	tabButtons[spec.key] = tab
	-- no bounce: the tab stands on the frame (2026-12-02); hover fades, a click switches at once
	Effects.bindTab(tab, function()
		return tab.BackgroundTransparency < 0.1
	end)
	tab.Activated:Connect(function()
		showTab(spec.key, true)
	end)
end

local isOpen = false
local function close()
	if not isOpen then
		return
	end
	isOpen = false
	store.Visible = false
	MenuFovBlur.close()
	Panels.closed("Store")
end

local function open()
	if isOpen then
		close()
		return
	end
	isOpen = true
	Panels.opened("Store", close) -- exclusive: closes any other panel and sends the HUD away
	store.Visible = true -- pop and fade: UiTransitionBinder binds Store
	MenuFovBlur.open()
end

Effects.bindClose(closeButton)
closeButton.MouseButton1Click:Connect(close)

-- (UI 2.2: found in the inventory or TopBarGui, HudLayout.button: it moves to the top bar row)
local storeButton = require(UI:WaitForChild("HudLayout")).button("gamepassButton") :: GuiButton
Sounds.bind(storeButton)
storeButton.Activated:Connect(open)

buildCash()
buildPasses()
showTab("cash", false)
bindBalance()

-- (2026-12-21 later) a bought pass or product: a gold sparkle and ring on you
local function purchaseSparkle(bought: any)
	if bought ~= true then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).burst("Purchase", CFrame.new(root.Position), nil, 6)
	end
end
local MarketplaceService = game:GetService("MarketplaceService")
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who, _passId, bought)
	if who == player then
		purchaseSparkle(bought)
	end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, _productId, bought)
	if userId == player.UserId then
		purchaseSparkle(bought)
	end
end)

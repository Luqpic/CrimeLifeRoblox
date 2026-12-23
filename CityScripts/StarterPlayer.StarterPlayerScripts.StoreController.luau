-- The STORE (2026-12-01, developer: "combine the gamepass and cash shop GUI HUD ... Ensure they transition seamlessly
-- between each other"). Since 2026-12-23 ("Getaway Comic") it is a place like the crate screen: an ink wipe takes you to
-- the painted street (UI.StreetStage) where the picked pack or pass stands in the lamp's light (UI.StoreGoods) between the
-- comic pages (UI.StoreStreet: what you get, BUY, the strip of cards; the tabs CASH and GAMEPASSES). It opens from the top
-- bar's STORE button (gamepassButton), on the tab and card you looked at last.
--
-- No purchase logic lives here. BUY sends the picked KEY to the server, which owns the ids and the prompt
-- (MonetizationService). A pack or pass with no id configured shows COMING SOON and never fires; a pass you own, OWNED.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Monetization.Constants)
local UI = ReplicatedStorage:WaitForChild("UI")
local InkWipe = require(UI:WaitForChild("InkWipe"))
local Panels = require(UI:WaitForChild("Panels"))
local Sounds = require(UI:WaitForChild("Sounds"))
local StoreGoods = require(UI:WaitForChild("StoreGoods"))
local StoreStreet = require(UI:WaitForChild("StoreStreet"))
local StreetStage = require(UI:WaitForChild("StreetStage"))

local player = Players.LocalPlayer
local street = player:WaitForChild("PlayerGui"):WaitForChild("StoreStreetGui") :: ScreenGui
local productRemote = ReplicatedStorage.Monetization.Remotes.PromptProductPurchase
local passRemote = ReplicatedStorage.Monetization.Remotes.PromptGamepassPurchase

local STAGE = { camera = CFrame.lookAt(Vector3.new(0, 5.7, 10.2), Vector3.new(0, 1.15, 0)), turn = true, lamp = 0.9 }

local isOpen = false
local tab = "Cash"
local cash = 0

local function idOf(item: any): number
	return item.productId or item.gamepassId
end

local function owns(item: any): boolean
	return item.gamepassId ~= nil and player:GetAttribute(Constants.ownedAttributeFor(item.key)) == true
end

-- what each tab shows: the best value pack, the first pass you can really buy
local picked: { [string]: any } = {}
for _, name in StoreStreet.TABS do
	local list = StoreStreet.list(name)
	picked[name] = list[1]
	for _, item in list do
		if item.bestValue or (item.gamepassId and Constants.isConfigured(item.gamepassId)) then
			picked[name] = item
			break
		end
	end
end

local function withThousands(value: number): string
	local grouped = tostring(math.floor(value)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (grouped:gsub("^,", ""))
end

local function refresh()
	local item = picked[tab]
	local mine = {}
	for _, pass in StoreStreet.list("Gamepasses") do
		mine[pass.key] = Constants.isConfigured(pass.gamepassId) and owns(pass)
	end
	StoreStreet.refresh({
		tab = tab,
		key = item.key,
		name = item.name or withThousands(item.amount),
		line = item.description,
		amount = item.amount,
		cash = cash,
		price = if Constants.isConfigured(idOf(item)) then `R$ {withThousands(item.robux)}` else nil,
		mine = mine,
	})
end

local function stand()
	local icon, color = StoreStreet.look(picked[tab].key)
	StreetStage.put(StoreGoods.make(picked[tab].key, { icon = icon, color = color }))
end

local function close()
	if not isOpen then
		return
	end
	isOpen = false
	StoreStreet.hide()
	InkWipe.play(function()
		if not isOpen then
			StreetStage.close("Store")
		end
	end)
	Panels.closed("Store")
end

local function open()
	if isOpen then
		close()
		return
	end
	isOpen = true
	Panels.opened("Store", close, street) -- exclusive: closes any other panel and sends the HUD away
	InkWipe.play(function()
		if not isOpen then
			return
		end
		StreetStage.open("Store", STAGE)
		stand()
		refresh()
		StoreStreet.show()
	end)
end

StoreStreet.bind(street, {
	tab = function(name)
		if name ~= tab then
			tab = name
			Sounds.play("Tab")
			stand()
			refresh()
		end
	end,
	pick = function(key)
		for _, item in StoreStreet.list(tab) do
			if item.key == key and item ~= picked[tab] then
				picked[tab] = item
				stand()
				refresh()
			end
		end
	end,
	buy = function()
		local item = picked[tab]
		if not Constants.isConfigured(idOf(item)) or owns(item) then
			return
		end
		(if item.amount then productRemote else passRemote):FireServer(item.key)
	end,
	close = close,
})

-- (UI 2.2: found in the inventory or TopBarGui, HudLayout.button: it moves to the top bar row)
local storeButton = require(UI:WaitForChild("HudLayout")).button("gamepassButton") :: GuiButton
Sounds.bind(storeButton)
storeButton.Activated:Connect(open)

player.AttributeChanged:Connect(function(name)
	if isOpen and name:match("^GamepassOwned_") then
		refresh()
	end
end)
task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats", 30)
	local value = leaderstats and leaderstats:WaitForChild("Cash", 30)
	if not value then
		return
	end
	local function read()
		cash = value.Value
		if isOpen then
			refresh()
		end
	end
	read()
	value.Changed:Connect(read)
end)

-- (2026-12-21 later) a bought pass or product: a gold sparkle and ring on you
local function purchaseSparkle(bought: any)
	if bought ~= true then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX")).burst("Purchase", CFrame.new(root.Position), nil, 6)
	end
end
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

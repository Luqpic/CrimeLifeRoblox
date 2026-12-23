--!strict
-- The STORE's pages (2026-12-23, "Getaway Comic"; StarterGui.StoreStreetGui, built by BuildScripts.BuildStoreStreetGui).
-- Shows what StoreController tells it and says what was pressed; it holds no prices, ids or ownership. One thing stands
-- on the street at a time (UI.StoreGoods on UI.StreetStage); the strip of cards along the bottom picks it, the left page
-- says what you get, the right page sells it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local COLORS = require(ReplicatedStorage:WaitForChild("Gacha"):WaitForChild("Config")).COLORS
local Constants = require(ReplicatedStorage:WaitForChild("Monetization"):WaitForChild("Constants")) :: any
local Icons = require(script.Parent:WaitForChild("Icons")) :: { [string]: string }
local Kit = require(script.Parent:WaitForChild("Kit"))
local Lively = require(script.Parent:WaitForChild("Lively"))
local TiltStage = require(script.Parent:WaitForChild("TiltStage"))

local StoreStreet = {}

export type State = {
	tab: string, key: string,
	name: string, -- on the left page and under the thing
	line: string?, -- a pass: what it does
	amount: number?, -- a cash pack
	cash: number,
	price: string?, -- "R$ 749"; nil: not on sale yet
	mine: { [string]: boolean }, -- the passes you own, by key
}
type Look = { icon: string, tag: string, color: Color3 }

StoreStreet.TABS = { "Cash", "Gamepasses" }
local RED, SKY, LIME = Color3.fromRGB(230, 60, 60), Color3.fromRGB(60, 165, 255), Color3.fromRGB(120, 200, 50)
-- each card's picture, short word and colour (the passes' icons as on the HUD's perks, HudFeatured)
local LOOKS: { [string]: Look } = {
	Cash5K = { icon = "Cash", tag = "5K", color = COLORS.Common },
	Cash25K = { icon = "Cash", tag = "25K", color = COLORS.Rare },
	Cash100K = { icon = "Duffel", tag = "100K", color = COLORS.Epic },
	Cash250K = { icon = "CashShop", tag = "250K", color = COLORS.Epic },
	Cash500K = { icon = "CashShop", tag = "500K", color = COLORS.Legendary },
	Cash1M = { icon = "Bank", tag = "1M", color = COLORS.Legendary },
	DoubleCash = { icon = "Cash", tag = "2X CASH", color = COLORS.Legendary },
	DoubleXp = { icon = "XP", tag = "2X XP", color = SKY },
	Vip = { icon = "Vip", tag = "VIP", color = COLORS.Epic },
	ExtraSlot = { icon = "ExtraSlot", tag = "SLOT", color = SKY },
	FastReload = { icon = "Reload", tag = "RELOAD", color = RED },
	InfiniteSprint = { icon = "Stamina", tag = "SPRINT", color = LIME },
	RPG = { icon = "RPG", tag = "RPG", color = RED },
	CrewDuffelX2 = { icon = "Duffel", tag = "DUFFEL", color = COLORS.Legendary },
}
local ORDER = { "Title", "Tabs", "Wallet", "Left", "Right", "Thing", "Cards" }
local STEP, ROOM = 112, 800 -- units from card to card, and at most from the first to the last
local PICKED = 1.2 -- the picked card's size
local ZOOM = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local view: any = nil
local pages: { [string]: any } = {}
local current: State? = nil

local function commas(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

-- What a tab sells, in the order of Monetization.Constants.
function StoreStreet.list(tab: string): { any }
	if tab == "Cash" then
		return Constants.CashTiers
	end
	local shown = {}
	for _, pass in Constants.Gamepasses do
		if pass.shop ~= false then -- (false: sold elsewhere, the heist's duffel dialog)
			table.insert(shown, pass)
		end
	end
	return shown
end

function StoreStreet.look(key: string): (string, Color3)
	local look = LOOKS[key]
	return Icons[if look then look.icon else "Store"], if look then look.color else SKY
end

local function paint(o: any, name: string)
	local piece = Kit.PIECES[name]
	o.Image = piece.id
	if piece.slice then
		o.SliceCenter = piece.slice
	end
end

-- A card for everything on sale, along the bottom: a new entry in Monetization.Constants gets its card by itself.
local function deal()
	local strip = pages.Cards
	for _, tab in StoreStreet.TABS do
		local list = StoreStreet.list(tab)
		local step = math.min(STEP, ROOM / math.max(#list - 1, 1))
		for i, item in list do
			local card = strip[tab]:FindFirstChild(item.key)
			if not card then
				card = strip.CardTemplate:Clone()
				card.Name = item.key
				card.Visible = true
				card.Parent = strip[tab]
			end
			card.Position = UDim2.new(0.5, (i - (#list + 1) / 2) * step, 0.5, 8)
			local icon, color = StoreStreet.look(item.key)
			card.Body.Art.Image = icon
			card.Body.Fill.ImageColor3 = color
			card.Body.Tag.Text = if LOOKS[item.key] then LOOKS[item.key].tag else item.name or item.key
			card.Body.Best.Visible = item.bestValue == true
		end
	end
end

local function refreshCards(state: State)
	local strip = pages.Cards
	for _, tab in StoreStreet.TABS do
		strip[tab].Visible = tab == state.tab
		for _, card in strip[tab]:GetChildren() do
			local on = tab == state.tab and card.Name == state.key
			card.ZIndex = if on then 5 else 3
			card.Body.Mine.Visible = state.mine[card.Name] == true
			local scale = if on then PICKED else 1
			if RunService:IsRunning() then
				TweenService:Create(card.Zoom, ZOOM, { Scale = scale }):Play()
			else
				card.Zoom.Scale = scale
			end
			if on then
				strip.Glow.Position = card.Position
			end
		end
	end
end

-- BUY and its price; OWNED; or COMING SOON (no id configured yet: it never asks).
local function refreshBuy(state: State)
	local buy = pages.Right.Buy
	local owned = state.mine[state.key] == true
	local sold = state.price ~= nil and not owned
	paint(buy, if sold then "ButtonRoll" elseif owned then "ButtonLime" else "ButtonGrey")
	buy.Label.Text = if sold then "BUY" elseif owned then "OWNED" else "COMING SOON"
	buy.Price.Text = state.price or ""
	buy.Price.Visible = sold
	buy.Label.Position = UDim2.fromOffset(161, if sold then 60 else 84)
	buy.Interactable, buy.Selectable = sold, sold
end

function StoreStreet.refresh(state: State)
	current = state
	pages.Wallet.Cash.Value.Text = commas(state.cash)
	for _, name in StoreStreet.TABS do
		paint(pages.Tabs[name], if state.tab == name then "TabOn" else "TabOff")
		pages.Tabs[name].ImageColor3 = Color3.new(1, 1, 1)
		pages.Left[name].Visible = state.tab == name
		pages.Right[name].Visible = state.tab == name
	end
	pages.Thing.Text.Text = if state.amount then "" else state.name -- (a pack's sum stands on the left page already)
	pages.Left.What.Icon.Image = StoreStreet.look(state.key)
	pages.Left.What.Title.Text = state.name
	pages.Left.Gamepasses.Line.Text = string.upper(state.line or "")
	if state.amount then
		local rows = pages.Right.Cash
		rows.After.Value.Text = commas(state.cash + state.amount)
	end
	local list, owned = StoreStreet.list("Gamepasses"), 0
	for _, pass in list do
		owned += if state.mine[pass.key] then 1 else 0
	end
	local passes = pages.Right.Gamepasses.Passes
	passes.Value.Text = `{owned}/{#list}`
	passes.Room.Fill.Size = UDim2.fromScale(owned / math.max(#list, 1), 1)
	passes.Room.Fill.Visible = owned > 0
	refreshBuy(state)
	refreshCards(state)
end

-- Edit shows the screen as a player finds it (BuildScripts.BuildStoreStreetGui).
function StoreStreet.preview(screen: ScreenGui, state: State)
	for _, slot in screen:GetChildren() do
		pages[slot.Name] = slot:FindFirstChild("Page")
	end
	deal()
	StoreStreet.refresh(state)
end

-- `on` = what a press does: tab(name), pick(key), buy(), close()
function StoreStreet.bind(screen: ScreenGui, on: { [string]: (any) -> () })
	for _, slot in screen:GetChildren() do
		pages[slot.Name] = slot:FindFirstChild("Page")
	end
	deal()
	view = TiltStage.new(screen)
	for _, name in StoreStreet.TABS do
		local tab = pages.Tabs[name]
		Lively.bind(tab, { grow = 1.05, over = function(over)
			-- the waiting tab lights up in the shown one's blue
			local lit = over and current ~= nil and current.tab ~= name
			tab.ImageColor3 = if lit then Color3.fromRGB(150, 190, 255) else Color3.new(1, 1, 1)
		end })
		tab.Activated:Connect(function()
			on.tab(name)
		end)
		for _, card in pages.Cards[name]:GetChildren() do
			Lively.bind(card, { visual = card.Body, grow = 1.1, tip = -3 })
			card.Activated:Connect(function()
				on.pick(card.Name)
			end)
		end
	end
	Lively.bind(pages.Right.Buy, { grow = 1.07, tip = -2 })
	pages.Right.Buy.Activated:Connect(function()
		on.buy(nil)
	end)
	Lively.bind(pages.Wallet.Close, { grow = 1.14, tip = 8 })
	pages.Wallet.Close.Activated:Connect(function()
		on.close(nil)
	end)
end

function StoreStreet.show()
	view:show(ORDER)
	Lively.padTo(if pages.Right.Buy.Interactable then pages.Right else pages.Cards, 0.9)
end

function StoreStreet.hide()
	view:hide()
	for _, page in pages do
		Lively.rest(page)
	end
end

return StoreStreet

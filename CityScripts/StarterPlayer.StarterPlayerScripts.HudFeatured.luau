--!strict
-- HUD pieces from the developer's layout reference (UI 2.1, 2026-12-20; picks in 90 Reference/Original Prompts/Tycoon/
-- 2026-12-20 Full Redesign Layout and Font Sync):
--   Ticket      top left: a featured gamepass that can really be bought (a real pass id, not owned, sold in the shop),
--               rotating every 8 s when there are several; hidden when none (picker "Featured pass, buyable ones only").
--               A tap prompts the purchase (Monetization.Remotes.PromptGamepassPurchase, as the STORE's tiles do).
--   Crates      top right under the minimap: a grape medallion; its tag reads FREE x<n>, KEYS <n> or CRATES; a tap opens
--               the crates (Gacha.OpenCrates) (picker "Minimap + crate button").
--   Perks       bottom right (PC and pad): a medallion for each perk you own (2X CASH, 2X XP, FAST RELOAD, INFINITE
--               SPRINT, EXTRA SLOT, CREW DUFFELS X2, VIP); toasts stack above them (picker "Owned boosts + toasts").
--               Phones leave that corner to the thumbs.
-- Places from UI.HudLayout; slides away with the HUD while a window is open (UI.Panels HUD list).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Icons = require(UI:WaitForChild("Icons")) :: any
local HudLayout = require(UI:WaitForChild("HudLayout"))
local Panels = require(UI:WaitForChild("Panels"))
local Effects = require(UI:WaitForChild("Effects"))
local Monetization = ReplicatedStorage:WaitForChild("Monetization")
local Constants = require(Monetization:WaitForChild("Constants")) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local PASS_ICONS = {
	DoubleCash = "Cash", DoubleXp = "XP", Vip = "Admin", ExtraSlot = "Slots", FastReload = "Reload",
	InfiniteSprint = "Sprint", RPG = "RPG", CrewDuffelX2 = "Duffel",
}
local PERKS = { -- owned perks shown bottom right, in this order (RPG is a weapon, not a perk)
	{ "DoubleCash", "2X CASH", "MedalGold" }, { "DoubleXp", "2X XP", "MedalSky" }, { "FastReload", "RELOAD", "MedalRed" },
	{ "InfiniteSprint", "SPRINT", "MedalLime" }, { "ExtraSlot", "SLOT", "MedalSky" }, { "CrewDuffelX2", "DUFFEL", "MedalGold" },
	{ "Vip", "VIP", "MedalGrape" },
}

local gui = Instance.new("ScreenGui")
gui.Name = "HudFeaturedGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.DisplayOrder = 1
local scale = Instance.new("UIScale")
scale.Name = "HudScale"
scale.Parent = gui

local function text(parent: Instance, name: string, value: string, size: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Text = value
	t.TextSize = size
	t.TextColor3 = Color3.new(1, 1, 1)
	t.ZIndex = 3
	t.Parent = parent
	return t
end

local function image(parent: Instance, name: string, id: string): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = name
	i.BackgroundTransparency = 1
	i.ScaleType = Enum.ScaleType.Fit
	i.Image = id
	i.ZIndex = 2
	i.Parent = parent
	return i
end

------------------------------------------------------------------------------------------------ the ticket
local ticket = Instance.new("ImageButton")
ticket.Name = "Ticket"
ticket.BackgroundTransparency = 1
ticket.AutoButtonColor = false
ticket.Size = UDim2.fromOffset(HudLayout.TICKET.X, HudLayout.TICKET.Y)
ticket.Visible = false
ticket.Parent = gui
Kit.setImage(ticket, "TicketGrape")
local ticketIcon = image(ticket, "Icon", "")
ticketIcon.AnchorPoint = Vector2.new(0.5, 0.5)
ticketIcon.Position = UDim2.new(0, 46, 0.5, -2)
ticketIcon.Size = UDim2.fromOffset(62, 62)
local ticketName = text(ticket, "PassName", "", 24)
ticketName.AnchorPoint = Vector2.new(0, 0)
ticketName.Position = UDim2.fromOffset(96, 12)
ticketName.Size = UDim2.new(1, -112, 0, 30)
ticketName:SetAttribute("KitKeepAlign", true)
ticketName.TextXAlignment = Enum.TextXAlignment.Left
local ticketLine = text(ticket, "Line", "", 15)
ticketLine.Position = UDim2.fromOffset(96, 42)
ticketLine.Size = UDim2.new(1, -112, 0, 34)
ticketLine.TextWrapped = true
ticketLine:SetAttribute("KitBody", true)
ticketLine:SetAttribute("KitKeepAlign", true)
ticketLine.TextXAlignment = Enum.TextXAlignment.Left
local ticketPrice = Instance.new("TextLabel")
ticketPrice.Name = "Price"
ticketPrice.BackgroundTransparency = 1
ticketPrice.AnchorPoint = Vector2.new(0, 1)
ticketPrice.Position = UDim2.new(0, 14, 1, 6)
ticketPrice.Size = UDim2.fromOffset(96, 34)
ticketPrice.TextSize = 18
ticketPrice.TextColor3 = Color3.new(1, 1, 1)
ticketPrice.ZIndex = 4
ticketPrice.Parent = ticket
Kit.skin(ticketPrice, "PillGold", { always = true })
for _, t in { ticketName, ticketLine } do
	Kit.text(t)
end

local passRemote = Monetization:WaitForChild("Remotes"):WaitForChild("PromptGamepassPurchase") :: RemoteEvent
local buyable: { any } = {}
local shownIndex = 0
local function refreshBuyable()
	buyable = {}
	for _, pass in Constants.Gamepasses do
		if pass.shop ~= false and Constants.isConfigured(pass.gamepassId)
			and player:GetAttribute(Constants.ownedAttributeFor(pass.key)) ~= true then
			table.insert(buyable, pass)
		end
	end
end
local function withThousands(n: number): string
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
local function showPass(i: number)
	local pass = buyable[i]
	if not pass then
		return
	end
	shownIndex = i
	ticketIcon.Image = Icons[PASS_ICONS[pass.key] or "Store"] or ""
	ticketName.Text = pass.name
	ticketLine.Text = pass.description .. "."
	ticketPrice.Text = "R$ " .. withThousands(pass.robux)
end
local function layoutTicket()
	local on = #buyable > 0 and not HudLayout.isTouch()
	ticket.Visible = on
	HudLayout.setTicketShown(on)
	if on then
		HudLayout.place(ticket, HudLayout.ticket())
	end
end
local function onPasses()
	refreshBuyable()
	if #buyable > 0 then
		showPass(math.clamp(shownIndex, 1, #buyable))
	end
	layoutTicket()
end
ticket.Activated:Connect(function()
	local pass = buyable[shownIndex]
	if pass then
		passRemote:FireServer(pass.key)
	end
end)
Effects.bind(ticket, { style = "bounce" })
task.spawn(function()
	while true do
		task.wait(8)
		if #buyable > 1 and ticket.Visible then
			showPass(shownIndex % #buyable + 1)
		end
	end
end)

------------------------------------------------------------------------------------------------ the crate medallion
local crate = Instance.new("ImageButton")
crate.Name = "Crates"
crate.BackgroundTransparency = 1
crate.AutoButtonColor = false
crate.Size = UDim2.fromOffset(HudLayout.CRATE_MEDAL, HudLayout.CRATE_MEDAL)
crate.Parent = gui
Kit.setImage(crate, "MedalGrape")
local crateIcon = image(crate, "Icon", Icons.Crates or "")
crateIcon.AnchorPoint = Vector2.new(0.5, 0.5)
crateIcon.Position = UDim2.fromScale(0.5, 0.46)
crateIcon.Size = UDim2.fromScale(0.62, 0.62)
crateIcon:SetAttribute("IconName", "Crates")
local crateTag = Instance.new("TextLabel")
crateTag.Name = "Tag"
crateTag.BackgroundTransparency = 1
crateTag.AnchorPoint = Vector2.new(0.5, 0.5)
crateTag.Position = UDim2.new(0.5, 0, 1, 2)
crateTag.Size = UDim2.fromOffset(104, 30)
crateTag.TextSize = 16
crateTag.TextColor3 = Color3.new(1, 1, 1)
crateTag.ZIndex = 4
crateTag.Parent = crate
Kit.skin(crateTag, "PillGrape", { always = true })
local function crateText()
	local free = tonumber(player:GetAttribute("GachaFreeRolls")) or 0
	local keys = tonumber(player:GetAttribute("GachaKeys")) or 0
	crateTag.Text = if free > 0 then `FREE x{free}` elseif keys > 0 then `KEYS {keys}` else "CRATES"
end
crateText()
player:GetAttributeChangedSignal("GachaFreeRolls"):Connect(crateText)
player:GetAttributeChangedSignal("GachaKeys"):Connect(crateText)
crate.Activated:Connect(function()
	local open = ReplicatedStorage:FindFirstChild("Gacha") and ReplicatedStorage.Gacha:FindFirstChild("OpenCrates")
	if open and open:IsA("BindableEvent") then
		open:Fire("Weapons")
	end
end)
Effects.bind(crate, { style = "bounce" })
-- a slow idle bob, so the featured crate reads as alive (paused while the HUD is away)
do
	local bob = Instance.new("UIScale")
	bob.Name = "Bob"
	bob.Parent = crateIcon
	TweenService:Create(bob, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.08 }):Play()
end

------------------------------------------------------------------------------------------------ the perks
local perkFrame = Instance.new("Frame")
perkFrame.Name = "Perks"
perkFrame.BackgroundTransparency = 1
perkFrame.Size = UDim2.fromOffset(1, 1)
perkFrame.Parent = gui
local medals: { [string]: ImageLabel } = {}
for _, spec in PERKS do
	local m = image(perkFrame, spec[1], "")
	Kit.setImage(m, spec[3])
	m.Size = UDim2.fromOffset(HudLayout.MEDAL, HudLayout.MEDAL)
	m.Visible = false
	local icon = image(m, "Icon", Icons[PASS_ICONS[spec[1]] or "Store"] or "")
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.46)
	icon.Size = UDim2.fromScale(0.58, 0.58)
	icon.ZIndex = 3
	local tag = text(m, "Tag", spec[2], 14)
	tag.AnchorPoint = Vector2.new(0.5, 0)
	tag.Position = UDim2.new(0.5, 0, 1, -6)
	tag.Size = UDim2.fromOffset(84, 20)
	tag.ZIndex = 4
	Kit.text(tag)
	medals[spec[1]] = m
end
local function layoutPerks()
	local shown = 0
	local touch = HudLayout.isTouch()
	for _, spec in PERKS do
		local m = medals[spec[1]]
		local owned = player:GetAttribute(Constants.ownedAttributeFor(spec[1])) == true
		m.Visible = owned and not touch
		if m.Visible then
			shown += 1
			HudLayout.place(m, HudLayout.perk(shown))
		end
	end
	HudLayout.setPerkCount(shown)
end

------------------------------------------------------------------------------------------------ layout
local function layout()
	if Panels.hudAway() then
		return
	end
	scale.Scale = HudLayout.scale()
	layoutTicket()
	crate.Size = UDim2.fromOffset(HudLayout.CRATE_MEDAL, HudLayout.CRATE_MEDAL)
	HudLayout.place(crate, HudLayout.crateMedal())
	layoutPerks()
end
for _, pass in Constants.Gamepasses do
	player:GetAttributeChangedSignal(Constants.ownedAttributeFor(pass.key)):Connect(function()
		onPasses()
		layoutPerks()
	end)
end
HudLayout.changed:Connect(layout)
Panels.onChanged(function()
	task.delay(0.4, layout)
end)

gui.Parent = playerGui
refreshBuyable()
if #buyable > 0 then
	showPass(1)
end
task.defer(layout)

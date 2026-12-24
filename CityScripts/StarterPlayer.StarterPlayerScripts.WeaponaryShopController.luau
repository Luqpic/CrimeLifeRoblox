-- The weapon shop. Since 2026-12-23 ("Getaway Comic", developer: "Apply what we did [the crate screen] but for all the other
-- GUIs") it is a place like the crates: an ink wipe takes you to the painted street (UI.StreetStage) where the chosen
-- weapon hangs in the lamp's light between comic pages (UI.WeaponStreet). It replaced a window with a detached skins card.
-- Opened by the top bar's WEAPONS and the B key; registered with UI.Panels (one menu at a time, the HUD hidden).
-- This is the flow: which weapon, category and page are on show, what may be pressed, and the remotes. The server decides
-- everything again (WeaponShopService, WeaponUpgradeService, CosmeticsService, SpraypaintService); checks here are feedback.
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = ReplicatedStorage:WaitForChild("UI")
local CashBurst = require(UI.CashBurst)
local Economy = require(ReplicatedStorage:WaitForChild("Tycoon"):WaitForChild("Economy"))
local GachaConfig = require(ReplicatedStorage:WaitForChild("Gacha"):WaitForChild("Config"))
local Icons = require(UI:WaitForChild("Icons")) :: any
local InkWipe = require(UI:WaitForChild("InkWipe"))
local MonetizationConstants = require(ReplicatedStorage.Monetization.Constants)
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
local Palettes = require(ReplicatedStorage.Cosmetics.Palettes)
local Panels = require(UI:WaitForChild("Panels"))
local SkinApplier = require(ReplicatedStorage.Cosmetics.SkinApplier)
local Sounds = require(UI:WaitForChild("Sounds"))
local SpraypaintConstants = require(ReplicatedStorage.Spraypaint.Constants)
local StreetStage = require(UI:WaitForChild("StreetStage"))
local UpgradeConfig = require(ReplicatedStorage.Weapons.UpgradeConfig)
local WeaponIcons = require(UI:WaitForChild("WeaponIconsDiagonal")) :: { [string]: string }
local WeaponPose = require(UI:WaitForChild("WeaponPose"))
local WeaponStats = require(UI:WaitForChild("WeaponStats"))
local WeaponStreet = require(UI:WaitForChild("WeaponStreet"))

local commas = WeaponStreet.commas
local player = Players.LocalPlayer
local street = player:WaitForChild("PlayerGui"):WaitForChild("WeaponStreetGui") :: ScreenGui
local catalog = ReplicatedStorage.Weapons:WaitForChild("Catalog")
local buyRequest = ReplicatedStorage.Weapons.Remotes.BuyRequest
local upgradeRequest = ReplicatedStorage.Weapons.Remotes.UpgradeRequest
local setLoadoutSlotRequest = ReplicatedStorage.Weapons.Remotes.SetLoadoutSlotRequest
local promptGamepass = ReplicatedStorage.Monetization.Remotes.PromptGamepassPurchase
local equipSkinRequest = ReplicatedStorage.Cosmetics.Remotes.EquipSkinRequest
local buySkinRequest = ReplicatedStorage.Spraypaint.Remotes.BuySkinRequest
local openCrates = ReplicatedStorage.Gacha:WaitForChild("OpenCrates")

local EYE = CFrame.lookAt(Vector3.new(0, 4.2, 9.8), Vector3.new(0, 2.6, 0))
local HANGS, ROOM = 4.1, Vector2.new(7, 4.6) -- studs: how high the weapon hangs, and the room it has across and up
local GUN_TILT, MELEE_TILT = math.rad(12), math.rad(-32) -- muzzle a little up; a blade leans
local WHITE, LIME, GOLD = Color3.new(1, 1, 1), Color3.fromRGB(183, 242, 74), Color3.fromRGB(255, 210, 46)
local GRAPE, GREY = Color3.fromRGB(196, 130, 255), Color3.fromRGB(170, 176, 188)
local KIND = { Melee = "MELEE", Pistol = "PISTOL", AutoRifle = "RIFLE", Shotgun = "SHOTGUN", Launcher = "LAUNCHER" }
local SPRAY_BURST = { image = SpraypaintConstants.ICON_ASSET_ID, size = 30 } -- a skin bought with Spraypaint is no cash spend

local isOpen = false
local generation = 0
local shown: string? = nil -- the weapon in the middle
local category = "Melee"
local tab = "Stats"
local picking = false -- waiting for the slot the shown weapon goes into
local trying: any = nil -- a skin the player has not got, shown on the weapon before buying it
local items: { WeaponStreet.Item } = {}

-- Set as BuyRequest goes out: the ownership that arrives next is this purchase (its sound, then the slot picker), never a
-- restored save or a crate's gift.
local bought: string? = nil
local boughtSkins: { [string]: boolean } = {}

-------------------------------------------------------------------------------------------------- what the player has
-- Weapon gacha (2026-11-20): unowned weapons come from the crates unless those are closed to this player (GachaAllowed
-- false: paid random items restricted), who still buys here.
local function gachaOn(): boolean
	return player:GetAttribute("GachaAllowed") ~= false
end

local function isOwned(name: string): boolean
	return player:GetAttribute(UpgradeConfig.ownedAttributeFor(name)) == true
end

local function levelOf(name: string): number
	return tonumber(player:GetAttribute(UpgradeConfig.attributeFor(name))) or 0
end

local function inSlot(i: number): string?
	local name = player:GetAttribute("LoadoutSlot" .. i)
	return if typeof(name) == "string" and name ~= "" then name else nil
end

local function slotOf(name: string): number?
	for i = 1, 4 do
		if inSlot(i) == name then
			return i
		end
	end
	return nil
end

-- The gamepass a weapon is unlocked by, or nil for a cash weapon.
local function gamepassFor(entry: Instance): MonetizationConstants.Gamepass?
	local key = entry:GetAttribute("Gamepass")
	for _, pass in MonetizationConstants.Gamepasses do
		if pass.key == key then
			return pass
		end
	end
	return nil
end

local function ownsPass(key: string): boolean
	return player:GetAttribute(MonetizationConstants.ownedAttributeFor(key)) == true
end

local function cashHeld(): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	return cash and cash.Value or 0
end

local function sprayHeld(): number
	return tonumber(player:GetAttribute(SpraypaintConstants.ATTRIBUTE)) or 0
end

-- Mirrors CosmeticsService.ownsPalette on the server. (No palette is Vip while that pass is on hold; kept so restoring it is
-- a data change.)
local function ownsPalette(palette): boolean
	if palette.source == "Vip" then
		return ownsPass("Vip")
	elseif palette.source == "Spraypaint" then
		return player:GetAttribute(SpraypaintConstants.ownedAttributeFor(palette.key)) == true
	end
	return true
end

-- (must match CosmeticsService.attributeFor on the server)
local function skinAttribute(name: string): string
	return "EquippedSkin_" .. (string.gsub(name, "[^%w_]", "_"))
end

-- The skin the shown weapon wears: stock for an unknown key or one no longer owned, as the server reads it.
local function wornKey(): string
	local key = shown and player:GetAttribute(skinAttribute(shown))
	local palette = if typeof(key) == "string" then Palettes.byKey(key) else nil
	return if palette and ownsPalette(palette) then palette.key else Palettes.DEFAULT_KEY
end

local function colored(text: string, color: Color3): string
	return `<font color="#{color:ToHex()}">{text}</font>`
end

-------------------------------------------------------------------------------------------------- what the pages show
local function itemOf(entry: Instance): WeaponStreet.Item
	local rarity, pass, price = GachaConfig.rarityOf(entry), gamepassFor(entry), entry:GetAttribute("Price")
	local item = {
		name = entry.Name,
		image = WeaponIcons[entry.Name] or entry:GetAttribute("iconId") or "",
		color = if pass then GRAPE else GachaConfig.COLORS[rarity or "Common"],
		state = "NOT FOR SALE", stateColor = GREY, coin = false,
		owned = isOwned(entry.Name) or (pass ~= nil and ownsPass(pass.key)), -- (a pass weapon is free to claim)
		slot = slotOf(entry.Name),
	}
	if item.owned then
		item.state, item.stateColor = "OWNED", LIME
	elseif pass then
		item.state, item.stateColor = "GAMEPASS", GRAPE
	elseif price and gachaOn() then
		item.state, item.stateColor = string.upper(rarity or "Common"), item.color
	elseif price then
		item.state, item.stateColor, item.coin = Economy.short(price), GOLD, true
	end
	return item
end

-- The weapons of the picked category, cheapest first.
local function listItems(): { WeaponStreet.Item }
	local entries = {}
	for _, entry in catalog:GetChildren() do
		local fits
		if category == "Gamepass" then
			fits = entry:GetAttribute("Gamepass") ~= nil -- whatever its own category (the RPG is a Launcher)
		elseif category == "Owned" then
			fits = isOwned(entry.Name)
		else
			fits = entry:GetAttribute("Category") == category
		end
		if fits then
			table.insert(entries, entry)
		end
	end
	table.sort(entries, function(a, b)
		local pa, pb = a:GetAttribute("Price") or 0, b:GetAttribute("Price") or 0
		return if pa == pb then a.Name < b.Name else pa < pb
	end)
	local list = {}
	for i, entry in entries do
		list[i] = itemOf(entry)
	end
	return list
end

-- The main button: the one thing to do with this weapon now.
local function actFor(entry: Instance): WeaponStreet.Act
	local pass, price = gamepassFor(entry), entry:GetAttribute("Price")
	if isOwned(entry.Name) then
		local cost = UpgradeConfig.nextCost(levelOf(entry.Name))
		if not cost then
			return { label = "MAX LEVEL", piece = "ButtonGrey" }
		end
		return { label = "UPGRADE", price = Economy.short(cost), icon = Icons.Cash, piece = "ButtonRoll" }
	elseif pass and ownsPass(pass.key) then
		return { label = "CLAIM", price = "FREE", piece = "ButtonRoll" }
	elseif pass then
		return { label = "GAMEPASS", price = "R$" .. pass.robux, piece = "ButtonGrape" }
	elseif price and gachaOn() then
		return { label = "CRATES", price = string.upper(GachaConfig.rarityOf(entry) or "Common"), icon = Icons.CrateStandard, piece = "ButtonRoll" }
	elseif price then
		return { label = "BUY", price = Economy.short(price), icon = Icons.Cash, piece = "ButtonRoll" }
	end
	return { label = "NOT FOR SALE", piece = "ButtonGrey" }
end

local function lineFor(entry: Instance): string
	local pass, rarity = gamepassFor(entry), GachaConfig.rarityOf(entry)
	local kind = KIND[entry:GetAttribute("Category")] or "WEAPON"
	local owned = isOwned(entry.Name)
	if pass and not owned then
		return colored(if ownsPass(pass.key) then `YOURS WITH THE {pass.name} PASS` else `NEEDS THE {pass.name} PASS`, GRAPE)
	end
	local what = if rarity then colored(`{string.upper(rarity)} {kind}`, GachaConfig.COLORS[rarity]) else kind
	return if owned then `{what}   LEVEL {levelOf(entry.Name)}` else what
end

local function skinAct(): WeaponStreet.Act
	if not trying then
		return { label = "WEARING IT", piece = "ButtonGrey" }
	elseif trying.source == "Vip" then
		return { label = "GET VIP", piece = "ButtonGrape" }
	end
	return { label = "BUY", price = commas(trying.price), icon = Icons.Spray, piece = "ButtonGold" }
end

local function refresh()
	local entry = shown and catalog:FindFirstChild(shown)
	if not (isOpen and entry) then
		return
	end
	items = listItems()
	local owned = isOwned(entry.Name)
	local bonus = UpgradeConfig.bonus(levelOf(entry.Name))
	local carried, locked = {}, {}
	for i = 1, 4 do
		local name = inSlot(i)
		local held = name and catalog:FindFirstChild(name)
		if held then
			local item = itemOf(held)
			carried[i] = { name = item.name, image = item.image, color = item.color }
		end
	end
	for _, palette in Palettes.list do
		if not ownsPalette(palette) then
			locked[palette.key] = if palette.price then commas(palette.price) else "VIP"
		end
	end
	local worn = wornKey()
	local equip = nil
	if owned then
		equip = if picking then { label = "CANCEL", piece = "ButtonRed" }
			elseif slotOf(entry.Name) then { label = "DEQUIP", piece = "ButtonNavy" }
			else { label = "EQUIP", piece = "ButtonLime" }
	end
	WeaponStreet.refresh({
		tab = tab, cash = cashHeld(), spray = sprayHeld(),
		category = category, items = items,
		name = string.upper(entry.Name), shown = entry.Name, line = lineFor(entry), note = entry:GetAttribute("Description") or "",
		axes = WeaponStats.axesFor(entry, bonus),
		gain = if owned and UpgradeConfig.nextCost(levelOf(entry.Name)) then {
			ratio = WeaponStats.axesFor(entry, bonus + UpgradeConfig.DAMAGE_PER_LEVEL)[1].ratio,
			text = "+" .. UpgradeConfig.DAMAGE_PER_LEVEL,
		} else nil,
		act = actFor(entry), equip = equip,
		slots = carried, picking = picking,
		skin = (trying or Palettes.byKey(worn)).name, skinAct = skinAct(),
		worn = worn, trying = trying and trying.key, locked = locked,
	})
end

-------------------------------------------------------------------------------------------------- the weapon in the middle
-- Dressed in the skin being tried, else in its own. Guarded: a failed skin costs a colour, never the shop.
local function dressModel(model: Instance?, key: string?)
	if model then
		local ok, err = pcall(SkinApplier.applyKey, model, key or (if trying then trying.key else wornKey()))
		if not ok then
			warn(`[Cosmetics] failed to dress {shown}: {err}`)
		end
	end
end

local function hang(entry: Instance)
	local blaster = entry:FindFirstChild("Blaster")
	if not blaster then
		StreetStage.put(nil)
		return
	end
	local model = blaster:Clone() :: Model
	local melee = entry:GetAttribute("Category") == "Melee"
	local long, mid = WeaponPose.lay(model, entry, true) -- side-on, muzzle to the right
	model:ScaleTo(model:GetScale() * math.min(ROOM.X / long, ROOM.Y / mid))
	local centre = model:GetBoundingBox().Position
	dressModel(model)
	StreetStage.put(model, {
		height = HANGS, sway = 0.22,
		pose = CFrame.Angles(0, 0, if melee then MELEE_TILT else GUN_TILT) * CFrame.new(-centre) * model:GetPivot(),
	})
end

-- Puts a weapon in the middle; `follow` turns the list to its category (a tap on a carried weapon, opening the shop).
local function choose(name: string, follow: boolean?)
	local entry = catalog:FindFirstChild(name)
	if not entry then
		return
	end
	if name ~= shown or not StreetStage.thing() then
		shown, trying = name, nil
		hang(entry)
	end
	picking = false
	if follow then
		category = if gamepassFor(entry) then "Gamepass" else entry:GetAttribute("Category")
	end
	refresh()
	if follow then
		for i, item in items do
			if item.name == name then
				WeaponStreet.scrollTo(i)
			end
		end
	end
end

-- Ends a skin that was only being tried.
local function stopTrying()
	if trying then
		trying = nil
		dressModel(StreetStage.thing())
	end
end

-------------------------------------------------------------------------------------------------- what a press does
-- Refuses what the player cannot pay for: the button flashes red with the denied tone.
local function deny()
	Sounds.denied():Play()
	WeaponStreet.deny(tab)
end

local function act()
	local entry = shown and catalog:FindFirstChild(shown)
	if not entry then
		return
	end
	local name, owned, pass = entry.Name, isOwned(entry.Name), gamepassFor(entry)
	if pass and not owned and not ownsPass(pass.key) then
		-- MonetizationService only prompts a pass whose id is configured, so the refusal is the feedback either way
		deny()
		NotificationController.error(`{name} comes with a gamepass.`, "GAMEPASS WEAPON")
		promptGamepass:FireServer(pass.key)
		return
	elseif not pass and not owned and entry:GetAttribute("Price") == nil then
		return -- not for sale
	elseif not pass and not owned and gachaOn() then
		openCrates:Fire()
		return
	end
	local cost = if owned then UpgradeConfig.nextCost(levelOf(name)) elseif pass then 0 else entry:GetAttribute("Price")
	if not cost then
		return -- at the last level
	end
	if cashHeld() < cost then
		deny()
		NotificationController.notEnoughCash(cost - cashHeld())
		return
	end
	if owned then
		upgradeRequest:FireServer(name) -- the pages repaint when the new level arrives, never before
	else
		bought = name
		buyRequest:FireServer(name)
	end
end

-- Equipping is always a choice of slot, even when one is free; a purchase goes straight to it.
local function equip()
	if not (shown and isOwned(shown)) then
		return
	end
	if picking then
		picking = false
	elseif slotOf(shown) then
		setLoadoutSlotRequest:FireServer(shown, nil)
	else
		picking = true
	end
	refresh()
end

local function slot(i: number)
	local held = inSlot(i)
	if picking and shown then
		Sounds.play("Equip")
		setLoadoutSlotRequest:FireServer(shown, i)
		picking = false
		refresh()
	elseif held then
		choose(held, true)
	end
end

-- A swatch you own goes on the weapon at once; one you do not is shown on it first, and the button under the swatches buys it
-- (so one stray press never spends).
local function skin(key: string)
	local palette = Palettes.byKey(key)
	if not (palette and shown) then
		return
	end
	if ownsPalette(palette) then
		trying = nil
		equipSkinRequest:FireServer(shown, key)
		dressModel(StreetStage.thing(), key) -- before the round trip, so the choice reads at once
	else
		trying = palette
		dressModel(StreetStage.thing())
	end
	refresh()
end

local function buySkin()
	if not (trying and shown) or boughtSkins[trying.key] then
		return
	elseif trying.source == "Vip" then
		promptGamepass:FireServer("Vip")
		return
	elseif sprayHeld() < trying.price then
		deny()
		NotificationController.error({ text = `You need {trying.price - sprayHeld()} more Spraypaint.`, icon = Icons.Spray }, "NOT ENOUGH SPRAYPAINT")
		return
	end
	local key = trying.key
	boughtSkins[key] = true -- one purchase per press
	task.delay(3, function()
		boughtSkins[key] = nil
	end)
	buySkinRequest:FireServer(key, shown)
end

-------------------------------------------------------------------------------------------------- open and close
local function close()
	if not isOpen then
		return
	end
	isOpen = false
	generation += 1
	picking, trying, bought = false, nil, nil
	WeaponStreet.hide()
	InkWipe.play(function()
		if not isOpen then
			StreetStage.close("Weapons")
		end
	end)
	Panels.closed("WeaponaryShop")
end

local function open()
	if isOpen then
		return
	end
	isOpen = true
	generation += 1
	local mine = generation
	tab = "Stats"
	Panels.opened("WeaponaryShop", close, street)
	InkWipe.play(function()
		if not isOpen or generation ~= mine then
			return
		end
		StreetStage.open("Weapons", { camera = EYE, turn = true, tilt = 0.5, lamp = 1.2, front = 0.4 })
		-- the weapon last looked at, else the first one you carry
		choose(shown or inSlot(1) or inSlot(2) or inSlot(3) or inSlot(4) or "Crowbar", true)
		WeaponStreet.show()
	end)
end

WeaponStreet.bind(street, {
	tab = function(name)
		tab, picking = name, false
		stopTrying()
		refresh()
	end,
	category = function(key)
		category = key
		items = listItems()
		local at = 1
		for i, item in items do
			if item.name == shown then
				at = i
			end
		end
		if items[at] then
			choose(items[at].name)
		end
		WeaponStreet.scrollTo(at)
	end,
	weapon = choose,
	act = act,
	equip = equip,
	slot = slot,
	skin = skin,
	skinAct = buySkin,
	close = close,
})

-- Ownership, levels, slots and skins all arrive as player attributes (they outlive a respawn, unlike the Backpack), so this
-- one listener keeps the open shop honest through every action.
player.AttributeChanged:Connect(function(name: string)
	if string.match(name, "^WeaponUpgrade_") then
		Sounds.play("Upgrade")
		pcall(function() -- (2026-12-21 later) forge sparks off your hands
			local hand = player.Character and (player.Character:FindFirstChild("RightHand") or player.Character:FindFirstChild("Right Arm"))
			if hand then
				require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX")).burst("Forge", CFrame.new(hand.Position), nil, 4)
			end
		end)
		if isOpen and shown and name == UpgradeConfig.attributeFor(shown) then
			CashBurst.burstFrom(WeaponStreet.spot("Stats"), UpgradeConfig.COSTS[levelOf(shown)])
		end
	elseif string.match(name, "^WeaponOwned_") then
		if bought and name == UpgradeConfig.ownedAttributeFor(bought) and isOwned(bought) then
			Sounds.play("Buy")
			local entry = catalog:FindFirstChild(bought)
			if isOpen and shown == bought then
				if entry and not gamepassFor(entry) then
					CashBurst.burstFrom(WeaponStreet.spot("Stats"), entry:GetAttribute("Price"))
				end
				picking = not slotOf(bought) -- straight to choosing its slot
			end
			bought = nil
		end
	elseif string.match(name, "^SkinOwned_") then
		for key in boughtSkins do
			if name == SpraypaintConstants.ownedAttributeFor(key) and player:GetAttribute(name) == true then
				boughtSkins[key] = nil
				Sounds.play("Buy")
				if isOpen and tab == "Skins" then
					CashBurst.burstFrom(WeaponStreet.spot("Skins"), Palettes.priceOf(key), SPRAY_BURST)
				end
			end
		end
	elseif shown and name == skinAttribute(shown) then
		if trying and wornKey() == trying.key then
			trying = nil -- bought, and the server put it on
		end
		if isOpen then
			dressModel(StreetStage.thing())
		end
	elseif not (string.match(name, "^LoadoutSlot") or string.match(name, "^GamepassOwned_")
		or name == SpraypaintConstants.ATTRIBUTE or name == "GachaAllowed") then
		return
	end
	refresh()
	local landed = isOpen and tonumber(string.match(name, "^LoadoutSlot(%d)"))
	if landed and inSlot(landed) then
		WeaponStreet.land(landed)
	end
end)

task.spawn(function()
	-- leaderstats and its Cash are made by whichever server service runs first
	local leaderstats = player:WaitForChild("leaderstats", 30)
	local cash = leaderstats and leaderstats:WaitForChild("Cash", 30)
	if cash then
		cash.Changed:Connect(function()
			if isOpen then
				WeaponStreet.wallet(cashHeld(), sprayHeld())
			end
		end)
	end
end)

-------------------------------------------------------------------------------------------------- the ways in
local function toggle()
	if isOpen then
		close()
	else
		open()
	end
end

-- (UI 2.2: found in the inventory or TopBarGui, HudLayout.button: it moves to the top bar row)
local weaponaryButton = require(UI:WaitForChild("HudLayout")).button("weaponaryButton") :: ImageButton
weaponaryButton.MouseButton1Click:Connect(toggle)

ContextActionService:BindAction("ToggleWeaponaryShop", function(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		toggle()
	end
end, false, Enum.KeyCode.B)

--!strict
-- Which kit piece goes on which element, per GUI (see UI.Kit). Paths are relative to the ScreenGui;
-- "*" matches one name. Every text inside a listed GUI is also styled (Fredoka One, outline, centred
-- both ways, padded), listed element or not. KitSkinner applies this in Play; the same pass is run in
-- Edit so Edit shows the look.
--
-- Pieces (UI 2.0, 2026-12-19): Panel, Card, Well, HudCard, Chip, Tooltip, Button{Gold,Lime,Red,Navy,Grey,Sky,Grape,White},
-- Pill{Gold,Lime,Red,Navy,Sky,Grape,White}, Square{Navy,Gold,Sky,Grape,Red,Lime}, Slot, SlotSelected, SlotWhite,
-- Round{Red,Lime,Navy,Sky,Gold}, Close, Tab{On,Off}, BarTrack, Fill{Gold,Lime,Red,Cyan,Grape,White}, ShieldBadge, Tag,
-- Plate, Ring{Open,Active,Sealed}, Star{On,Off}, Toggle{On,Off}, Knob, Ribbon{,Grape,Red,Sky,Lime}, Divider, Burst.
-- Colour jobs: yellow = cash and the main action, lime = confirm, red = danger and police, sky = info and navigation,
-- grape = premium (Robux) and rare.

local RunService = game:GetService("RunService")
local Kit = require(script.Parent.Kit)

local NO_TEXT = { noText = true }
-- a picture that replaces a clear-background label (the wanted stars): always shown
local PICTURE = { noText = true, always = true }
local BEHIND = { behind = true }

-- The piece follows the element's BackgroundTransparency as a STATE (shop tabs: 0 = selected).
local function stateByTransparency(on: string, off: string)
	local wired = setmetatable({}, { __mode = "k" }) :: any
	return {
		noFade = true,
		hook = function(o: GuiObject)
			local function sync()
				Kit.set(o, if o.BackgroundTransparency < 0.1 then on else off)
			end
			sync()
			if RunService:IsRunning() and not wired[o] then
				wired[o] = true
				o:GetPropertyChangedSignal("BackgroundTransparency"):Connect(sync)
			end
		end,
	}
end

-- The piece follows the element's own colour as a STATE: a bright background (lime ROUTE SET) is `on`.
local function stateByColor(on: string, off: string)
	local wired = setmetatable({}, { __mode = "k" }) :: any
	return {
		noFade = true,
		hook = function(o: GuiObject)
			local function sync()
				local c = o.BackgroundColor3
				Kit.set(o, if 0.299 * c.R + 0.587 * c.G + 0.114 * c.B > 0.5 then on else off)
			end
			sync()
			if RunService:IsRunning() and not wired[o] then
				wired[o] = true
				o:GetPropertyChangedSignal("BackgroundColor3"):Connect(sync)
			end
		end,
	}
end

-- The piece follows the element's outline as a STATE. Controllers mark selected / best value / owned /
-- claimable / filled with a bright accent outline (lime, gold) and the rest with a dark line. The outline itself
-- stays hidden (Kit hides rims); a visible, bright outline means `on`.
local function stateByRim(on: string, off: string)
	local wired = setmetatable({}, { __mode = "k" }) :: any
	return {
		hook = function(o: GuiObject)
			local rim = o:FindFirstChildWhichIsA("UIStroke")
			if not rim then
				return
			end
			local stroke = rim :: UIStroke
			local function sync()
				local c = stroke.Color
				local bright = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B > 0.5
				Kit.set(o, if bright and stroke.Transparency < 0.5 and stroke.Thickness > 0 then on else off)
				stroke.Enabled = false
			end
			sync()
			if RunService:IsRunning() and not wired[o] then
				wired[o] = true
				for _, prop in { "Transparency", "Thickness", "Enabled", "Color" } do
					stroke:GetPropertyChangedSignal(prop :: any):Connect(sync)
				end
			end
		end,
	}
end

-- A title on a Ribbon: the old UITheme banners had their title baked into the image.
local function ribbonTitle(text: string)
	return {
		hook = function(o: GuiObject)
			local t = o:FindFirstChild("KitTitle") :: TextLabel?
			if not t then
				local n = Instance.new("TextLabel")
				n.Name = "KitTitle"
				n.BackgroundTransparency = 1
				n.Size = UDim2.fromScale(1, 1)
				n.Parent = o
				t = n
			end
			-- UI 2.0 (2026-12-19, boards 05 and 06): the ribbon sits centred on its window's top edge
			local holder = o.Parent
			if holder and holder:IsA("GuiObject") and not o:GetAttribute("KitRibbonKeep") then
				o.AnchorPoint = Vector2.new(0.5, 0.5)
				o.Position = UDim2.new(0.5, 0, 0, 0)
				o.Size = UDim2.fromOffset(math.max(o.Size.X.Offset, 280), 62)
				o.ZIndex = math.max(o.ZIndex, 5)
			end
			local label = t :: TextLabel
			label.Text = text
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextSize = 28
			label.ZIndex = o.ZIndex + 2
			label:SetAttribute("KitDisplay", true)
			Kit.text(label)
			-- clear of the ribbon's folded ends
			local pad = label:FindFirstChildWhichIsA("UIPadding") :: UIPadding
			pad.PaddingLeft = UDim.new(0, 40)
			pad.PaddingRight = UDim.new(0, 40)
			pad.PaddingBottom = UDim.new(0, 8)
		end,
	}
end
-- UI 2.1 (2026-12-20): a window's header bar (UI.Kit.window). spec paths are relative to the window: close, hide,
-- raise, titleFrom (a TextLabel whose text the bar mirrors).
local function win(colour: string, title: string, iconName: string?, spec: { [string]: any }?)
	local sp = spec or {}
	return {
		hook = function(o: GuiObject)
			local function at(path: string): Instance?
				local n: Instance? = o
				for part in string.gmatch(path, "[^%.]+") do
					n = n and n:FindFirstChild(part)
				end
				return n
			end
			local titleArg: any = title
			if sp.titleFrom then
				local t = at(sp.titleFrom)
				if t and t:IsA("TextLabel") and t.Text ~= "" then
					titleArg = t
				end
			end
			local list = function(paths: { string }?): { any }
				local out = {}
				for _, p in paths or {} do
					local n = at(p)
					if n then
						table.insert(out, n)
					end
				end
				return out
			end
			local close = sp.close and at(sp.close)
			Kit.window(o, colour, titleArg, iconName, {
				mode = sp.mode, height = sp.height, width = sp.width, top = sp.top, overlap = sp.overlap,
				close = if close and close:IsA("GuiButton") then close else nil,
				hide = list(sp.hide), raise = list(sp.raise),
			})
		end,
	}
end

local TINT = { tint = true }
local TINT_STATE = { tint = true, noFade = true }
local STATE = { noFade = true }
local ALWAYS = { always = true }

-- opts merged left to right (a state hook plus tint plus always, for the puzzle lights and sockets)
local function with(...: { [string]: any }): { [string]: any }
	local out = {}
	for _, t in { ... } do
		for k, v in t do
			out[k] = v
		end
	end
	return out
end

-- Crate card backs flip by squashing across (CrateController.flip): the picture squashes with the card. Fit would
-- shrink it whole and show the face's art well around it mid-flip (seen on a x10 roll).
local CARD_BACK = with(PICTURE, {
	hook = function(o: GuiObject)
		local skin = o:FindFirstChild("KitSkin")
		if skin and skin:IsA("ImageLabel") then
			skin.ScaleType = Enum.ScaleType.Stretch
		end
	end,
})

return {
	["Custom Inventory"] = {
		{ "playerCardButton", "SquareNavy" },
		{ "weaponaryButton", "SquareNavy" },
		{ "questsButton", "SquareNavy" },
		{ "cashShopButton", "SquareNavy" },
		{ "gamepassButton", "SquareGold" }, -- UI 2.0: the STORE, yellow (cash and the main action)
		{ "cratesButton", "SquareGrape" }, -- UI 2.0: crates, grape (rare and premium)
		{ "garageButton", "SquareNavy" }, -- 2026-12-01: the garage (cars)
		{ "crewButton", "SquareNavy" }, -- crew B4 (2026-12-06): the crew menu
		{ "questsButton.Badge", "RoundRed" },
		{ "cashDisplay", "Chip" }, -- UI 2.0: resource chip
		{ "Inventory", "Panel" },
		{ "Inventory.SearchBox", "Well" },
	},
	AdminHudGui = {
		{ "AdminButton", "SquareGold" },
		{ "FlyUp", "PillNavy" },
		{ "FlyDown", "PillNavy" },
	},
	LevelingGui = {
		{ "LevelingBar", "BarTrack" },
		{ "LevelingBar.Fill", "FillCyan" },
		{ "LevelUpPopup", "HudCard" },
	},
	-- the day and night clock (UI 2.1, 2026-12-20, developer: "The day night cycle GUI wasn't changed"): a kit plate with
	-- the sun or moon and the time in Luckiest Guy (DayNight drives it)
	DayClock = {
		{ "Pill", "Chip", ALWAYS },
	},
	StaminaGui = {
		{ "StaminaBar", "BarTrack" },
		{ "StaminaBar.Fill", "FillLime" },
	},
	WantedHud = {
		{ "Meter", "Plate" },
		{ "Meter.*.Empty", "StarOff", PICTURE },
		{ "Meter.*.Clip.Fill", "StarOn", PICTURE },
	},
	QuestTracker = {
		{ "Quests.*", "HudCard" },
		{ "Quests.*.Skip", "PillNavy" },
	},
	NotificationGui = {
		{ "Container.*", "HudCard" },
		-- the gold "!" badge (GuiTemplates.Notification.AccentEdge, 2026-12-01); its mark fades with it, because the
		-- controller fades only the badge, the title and the message
		{ "Container.*.AccentEdge", "SquareGold", {
			hook = function(o: GuiObject)
				local mark = o:FindFirstChild("Mark") :: TextLabel?
				if not mark or not RunService:IsRunning() then
					return
				end
				local m = mark :: TextLabel
				local function sync()
					m.TextTransparency = o.BackgroundTransparency
				end
				o:GetPropertyChangedSignal("BackgroundTransparency"):Connect(sync)
				sync()
			end,
		} },
	},
	BlasterGui = {
		{ "Blaster", "Plate" },
	},
	CombatHint = {
		{ "Hint", "PillGold" },
	},
	MinimapGui = {
		-- (UI 2.0, 2026-12-19: 120 x 30; at 84 x 22 the words had no room beside the map icon under the minimap's scale)
		{ "Minimap.Hint", "PillNavy", { hook = function(o: GuiObject)
			o.Size = UDim2.fromOffset(120, 30)
			o.Position = UDim2.new(o.Position.X.Scale, o.Position.X.Offset, 1, -36)
			-- the minimap runs near 0.6 scale: Fredoka One, and only the lip's lift below, so 14 px fits the face
			o:SetAttribute("KitBodyText", true)
			local t = o:FindFirstChild("KitText")
			if t and t:IsA("TextLabel") then
				Kit.text(t)
				local pad = t:FindFirstChildWhichIsA("UIPadding")
				if pad then
					pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 0), UDim.new(0, 4)
					pad.PaddingLeft = UDim.new(0, 34) -- (2026-12-22: right of the map icon, not under it)
				end
			end
			local icon = o:FindFirstChild("Icon")
			if icon and icon:IsA("GuiObject") then
				icon.Position = UDim2.new(0, 10, 0.5, -2)
			end
		end } },
		-- UI 2.0 (2026-12-19): on the minimap a place is its logo only, in a round navy button (developer, 2026-11-30: "use
		-- the logos corresponding to teh overheadGUIs"); the words need more room than a 10 px pin has, the full map keeps them
		{ "Minimap.Art.Pins.TagPin", "RoundNavy", { noText = true, hook = function(o: GuiObject)
			local words = o:FindFirstChild("KitText")
			if words and words:IsA("GuiObject") then
				words.Visible = false
			end
			local pad = o:FindFirstChildWhichIsA("UIPadding")
			if pad then
				pad.PaddingLeft, pad.PaddingRight = UDim.new(), UDim.new()
			end
			o.Size = UDim2.fromOffset(30, 30)
			local icon = o:FindFirstChild("Icon")
			if icon and icon:IsA("GuiObject") then
				icon.AnchorPoint = Vector2.new(0.5, 0.5)
				icon.Position = UDim2.new(0.5, 0, 0.5, -1)
				icon.Size = UDim2.fromOffset(20, 20)
			end
		end } },
	},
	BlasterTouchGui = {
		{ "Buttons.AmmoPill", "PillNavy", ALWAYS }, -- (first match wins: the count is no round button)
		{ "Buttons.*", "RoundNavy" },
	},
	HeistHUD = {
		-- 2026-12-01: timer, bag and getaway are rows of one card (HeistCard, its image set by HeistClient)
		{ "DropSuppliesButton", "ButtonGold" },
		{ "Toast", "HudCard" },
		{ "HeistCard.*.BarTrack", "BarTrack" },
		{ "HeistCard.*.BarTrack.BarFill", "FillWhite", TINT },
		{ "HeistCard.*.UpgradeButton", "RoundLime" },
	},

	-- Panels: Panel body, round Close, Plate for money, Card rows, Well insets, gold/lime buttons.
	WeaponaryShopGui = {
		{ "WeaponaryShop", "Panel", win("Sky", "WEAPONS", "Weapons", { mode = "inset", height = 60, close = "TitleBar.CloseButton", hide = { "TitleBar.TitleLabel" }, raise = { "TitleBar" } }) },
		{ "WeaponaryShop.BannerPlate", "Ribbon", ribbonTitle("WEAPONS") },
		{ "WeaponaryShop.ShopArea.WeaponGrid.*", "Card", STATE },
		{ "WeaponaryShop.ShopArea.WeaponGrid.*.Icon", "Well", BEHIND },
		{ "WeaponaryShop.ShopArea.DetailPanel.ActionButton.Price", "Tag" },
		-- 2026-12-01 (developer: "fix the UI of the weapon info page, it looks awful. Just revamp it"): the model on a lit
		-- stage, dark chips (lime and blue on white had no contrast), each stat a label pill and a value plate over a full bar.
		{ "WeaponaryShop.ShopArea.DetailPanel.HeroStage.DragHint", "PillNavy" }, -- 2026-12-01: drag to rotate
		{ "WeaponaryShop.ShopArea.DetailPanel.HeroStage", "Well" },
		-- 2026-12-01 (developer: "rework it and make it look proper"): the stats in one titled card (StatsTitle above them)
		{ "WeaponaryShop.ShopArea.DetailPanel.StatsContainer", "Card", ALWAYS },
		-- (2026-12-01: the stat rows became the hexagon radar, UI.StatHex, which skins its own value tags)
		{ "WeaponaryShop.ShopArea.DetailPanel.LevelChip", "Plate" },
		{ "WeaponaryShop.TitleBar.CashChip", "Plate" },
		{ "WeaponaryShop.TitleBar.CloseButton", "CloseSquare" },
		{ "WeaponaryShop.InventoryColumn.Slots.*", "Card", stateByRim("SlotSelected", "Card") },
		-- 2026-12-01 (developer: "Utilise inner frames inside of GUIs"): the loadout and the weapon grid each sit in an
		-- inner frame drawn KitBackOutset px outside them (UI.Kit backSkin); it hides with the grid on the info page
		{ "WeaponaryShop.InventoryColumn.Slots", "Well" },
		{ "WeaponaryShop.ShopArea.WeaponGrid", "Well" },
		{ "WeaponaryShop.ShopArea.CategoryTabs.*", "TabOff", stateByTransparency("TabOn", "TabOff") },
		{ "WeaponaryShop.ShopArea.DetailPanel.BackButton", "PillNavy" },
		{ "WeaponaryShop.ShopArea.DetailPanel.ActionButton", "ButtonWhite", TINT },
		{ "WeaponaryShop.ShopArea.DetailPanel.EquipButton", "ButtonGold" },
		{ "WeaponaryShop.ShopArea.DetailPanel.CategoryChip", "PillNavy" },
		{ "WeaponaryShop.ShopArea.DetailPanel.SpraypaintChip", "Plate" },
	},
	-- crew B4 (2026-12-06): the crew menu (Claude Design board CrewPhone). Pills and slot cards: opaque = selected.
	CrewGui = {
		{ "Root.Count", "PillGold" },
		{ "Root.Recruit", "PillNavy" },
		-- UI 2.1 (2026-12-20): a centred grape header above the crew screen (the stage shows through the rest)
		{ "Root.Close", "CloseSquare", { hook = function(o: GuiObject)
			local root = o.Parent :: GuiObject
			Kit.window(root, "Grape", "CREW", "Crew", { width = 340, top = -70 })
		end } },
		{ "Root.Sheet", "Panel" },
		{ "Root.Sheet.Rename", "PillNavy" },
		{ "Root.Sheet.Orders.*", "PillNavy", with(stateByTransparency("PillGold", "PillNavy"), ALWAYS) },
		{ "Root.Sheet.Targets.*", "PillNavy", with(stateByTransparency("PillGold", "PillNavy"), ALWAYS) },
		{ "Root.Sheet.Gear", "ButtonNavy" },
		{ "Root.Sheet.Train", "ButtonLime" }, -- (B5)
		{ "Root.Sheet.Swap", "ButtonGold" },
		{ "Root.Sheet.Fire", "ButtonRed" },
		{ "Root.Cards.*", "Slot", with(stateByTransparency("SlotSelected", "Slot"), ALWAYS) },
		{ "Root.Picker", "Panel" },
		{ "Root.Picker.Back", "PillNavy" },
		{ "Root.Picker.Grid.*", "Slot", ALWAYS },
		{ "Root.Prompt", "Panel" },
		{ "Root.Prompt.Box", "Well" },
		{ "Root.Prompt.Ok", "ButtonLime" },
		{ "Root.Prompt.Cancel", "ButtonNavy" },
	},
	CrateGui = {
		{ "Panel", "Panel", win("Grape", "WEAPON CRATES", "Crates", { close = "Select.Close", titleFrom = "BannerPlate.KitTitle" }) },
		-- 2026-12-02 (developer: "The header is missing its golden banner like every other frame")
		{ "Panel.BannerPlate", "RibbonGrape", ribbonTitle("WEAPON CRATES") },
		{ "Panel.Select.Cash", "Plate" },
		{ "Panel.Select.Keys", "Plate" },
		{ "Panel.Select.Close", "CloseSquare" },
		-- crew B3 (2026-12-06): WEAPONS / RECRUITS, the Store's tabs (opaque = shown)
		{ "Panel.Select.Tabs.*", "TabOff", with(stateByTransparency("TabOn", "TabOff"), ALWAYS) },
		{ "Panel.Select.Standard", "Card" },
		{ "Panel.Select.Premium", "Card" },
		-- (2026-12-02: the crate's picture sits on the card's top left corner with no frame; the card preview's frame)
		{ "Panel.Select.*.Preview", "Well", ALWAYS },
		{ "Panel.Select.*.ButtonWell", "Well", ALWAYS }, -- (2026-12-02: the roll and buy buttons' inner frame)
		{ "Panel.Select.*.One", "ButtonLime" },
		{ "Panel.Select.*.Ten", "ButtonGold" },
		{ "Panel.Select.Pity", "Card" },
		{ "Panel.Select.*.Odds.*.Bar", "BarTrack" },
		{ "Panel.Select.*.Odds.*.Bar.Fill", "FillWhite", TINT },
		{ "Panel.Select.Pity.*.Bar", "BarTrack" },
		{ "Panel.Select.Pity.*.Bar.Fill", "FillWhite", TINT },
		{ "Panel.Select.*.Footer.Buy*", "ButtonNavy" },
		-- 2026-12-01 (developer: "the label of 'Ten rolls saves 300 cash', put on a blue badge with it so it stands out"):
		-- a bright blue pill (the white pill tinted by the label's own BackgroundColor3)
		{ "Panel.Select.Standard.Footer.Note", "PillWhite", with(TINT, ALWAYS) },
		{ "Panel.Rolling.Skip", "PillNavy" },
		{ "Panel.Reveal.Card", "Card" },
		{ "Panel.Reveal.Again", "ButtonLime" },
		{ "Panel.Reveal.Done", "ButtonNavy" },
		{ "Panel.TenReveal.RevealAll", "ButtonGold" },
		{ "Panel.TenReveal.Done", "ButtonNavy" },
		{ "CardTemplate", "Card" },
		-- reveal (2026-12-01 sweep): art wells, rarity bars and tags tinted by rarity. The glow and the rays stay as
		-- they are: soft gradient LIGHT, not UI chrome (as kit pieces they read as solid outlined beams and a star).
		-- Card backs are the drawn CardBack, the same card the ring spins, so a flip reads as that card turning over.
		{ "CardTemplate.Art", "Well" },
		{ "CardTemplate.Back", "CardBack", CARD_BACK },
		{ "CardTemplate.Bar", "FillWhite", TINT },
		{ "Panel.Reveal.Card.Art", "Well" },
		{ "Panel.Reveal.Card.Back", "CardBack", CARD_BACK },
		{ "Panel.Reveal.Card.Bar", "FillWhite", TINT },
		{ "Panel.Reveal.Card.Rarity", "PillWhite", TINT },
	},
	-- The garage (2026-12-01): the car stands in the middle on the 3D stage, the controls round it (category tabs left,
	-- the item strip along the bottom, the car's card and SPAWN right, from common garage-screen layouts).
	GarageGui = {
		-- 2026-12-01: the placing bar's own ROTATE and CANCEL (phones; right click turns the camera now)
		{ "PlaceHud.Rotate", "PillNavy" },
		{ "PlaceHud.Cancel", "ButtonRed" },
		-- UI 2.1 (2026-12-20): the full-screen garage takes a centred header bar at the top (its ribbon hidden)
		{ "Garage.BannerPlate", "Ribbon", { hook = function(o: GuiObject)
			local garage = o.Parent :: GuiObject
			Kit.window(garage, "Gold", "GARAGE", "Garage", { width = 420, top = 14 })
		end } },
		{ "Garage.TopBar.Cash", "Plate" },
		{ "Garage.TopBar.Close", "CloseSquare" },
		{ "Garage.Tabs.*", "TabOff", with(stateByTransparency("TabOn", "TabOff"), ALWAYS) },
		{ "Garage.Info", "Card" },
		{ "Garage.Info.Stats.*.Track", "BarTrack" },
		{ "Garage.Info.Stats.*.Track.Fill", "FillGold" },
		{ "Garage.Info.Action", "ButtonGold", stateByColor("ButtonGold", "ButtonGrey") },
		{ "Garage.Info.Spawn", "ButtonLime" },
		{ "Garage.Strip", "Panel" },
		{ "Templates.ItemCard", "Card", stateByRim("SlotSelected", "Card") },
		{ "Templates.ItemCard.Swatch", "FillWhite", TINT }, -- the paint or glow colour; dark under a car's picture
		{ "DriveHud", "Plate" },
		{ "DriveHud.Health.Track", "BarTrack" }, -- (2026-12-02) the car's health
		{ "DriveHud.Health.Track.Fill", "FillWhite", TINT },
		{ "PlaceHud", "Plate" },
	},
	CashShopGui = {
		{ "CashShop", "Panel" },
		{ "CashShop.BannerPlate", "Ribbon", ribbonTitle("CASH SHOP") },
		{ "CashShop.TitleBar.Balance", "Plate" },
		{ "CashShop.TitleBar.CloseButton", "CloseSquare" },
		{ "CashShop.*.*.Plate", "Well" },
		{ "CashShop.*.*.BuyButton", "ButtonGrape" },
		{ "CashShop.*.*.BestValue", "PillGold" },
		{ "CashShop.Grid.*", "Card", stateByRim("SlotSelected", "Card") },
		{ "CashShop.TierTemplate", "Card" },
		{ "CashShop.TierTemplate.Plate", "Well" },
		{ "CashShop.TierTemplate.BuyButton", "ButtonGrape" },
		{ "CashShop.TierTemplate.BestValue", "PillGold" },
	},
	-- 2026-12-01: the STORE (UI.StoreBuild): the cash shop's frame with the cash tiers and the passes as two pages under
	-- header tabs (the developer's "combine the gamepass and cash shop"). The two old GUIs' rules stay for their templates.
	StoreGui = {
		{ "Store", "Panel", win("Gold", "STORE", "Store", { mode = "inset", height = 64, close = "TitleBar.CloseButton", hide = { "TitleBar.TitleLabel" }, raise = { "TitleBar" } }) },
		{ "Store.BannerPlate", "Ribbon", ribbonTitle("STORE") },
		{ "Store.TitleBar.Balance", "Plate" },
		{ "Store.TitleBar.CloseButton", "CloseSquare" },
		{ "Store.Inner", "Well", ALWAYS }, -- 2026-12-01: the inner frame both pages sit in
		{ "Store.Tabs.*", "TabOff", with(stateByTransparency("TabOn", "TabOff"), ALWAYS) },
		{ "Store.CashPage.*", "Card", stateByRim("SlotSelected", "Card") },
		{ "Store.CashPage.*.Plate", "Well" },
		{ "Store.CashPage.*.BuyButton", "ButtonGrape" }, -- UI 2.0: Robux buttons are grape
		{ "Store.CashPage.*.BestValue", "PillGold" },
		{ "Store.TierTemplate", "Card" },
		{ "Store.TierTemplate.Plate", "Well" },
		{ "Store.TierTemplate.BuyButton", "ButtonGrape" },
		{ "Store.TierTemplate.BestValue", "PillGold" },
		{ "Store.PassPage.*", "Card", stateByRim("SlotSelected", "Card") },
		{ "Store.PassPage.*.BuyButton", "ButtonGrape" }, -- (2026-12-02: "sync their looks" with the cash cards)
		{ "Store.PassPage.*.Plate", "Well" },
		{ "Store.PassTemplate.Plate", "Well" },
		{ "Store.PassTemplate", "Card" },
		{ "Store.PassTemplate.BuyButton", "ButtonGrape" },
	},
	GamepassShopGui = {
		{ "GamepassShop", "Panel" },
		{ "GamepassShop.BannerPlate", "Ribbon", ribbonTitle("GAMEPASSES") },
		{ "GamepassShop.TitleBar.CloseButton", "CloseSquare" },
		{ "GamepassShop.Grid.*", "Card", stateByRim("SlotSelected", "Card") },
		{ "GamepassShop.Grid.*.BuyButton", "ButtonGrape" },
		{ "GamepassShop.PassTemplate", "Card" },
		{ "GamepassShop.PassTemplate.BuyButton", "ButtonGrape" },
	},
	QuestLogGui = {
		{ "QuestLog", "Panel" },
		{ "QuestLog.BannerPlate", "RibbonSky", ribbonTitle("QUESTS") },
		{ "QuestLog.TitleBar.CloseButton", "CloseSquare" },
		{ "QuestLog.QuestList", "Well" }, -- 2026-12-01: the list's inner frame (KitBackOutset)
		{ "QuestLog.QuestList.*", "Card", stateByRim("SlotSelected", "Card") },
		{ "QuestLog.QuestList.*.ProgressBar", "BarTrack" },
		{ "QuestLog.QuestList.*.Status", "PillWhite", TINT },
	},
	-- 2026-12-01 (developer: "Fix this UI, I don't want any traces of the old UI ... They don't even have an x button"):
	-- the gold ribbon replaces the old lime plate, the close is always drawn (a clear button's skin started hidden),
	-- the avatar sits in a well with the level shield, the rank in a pill, the cash in a well (first match wins).
	PlayerCardGui = {
		{ "PlayerCard", "Panel", win("Sky", "PROFILE", "PlayerCard", { close = "CloseButton" }) },
		{ "PlayerCard.BannerPlate", "RibbonSky", ribbonTitle("PROFILE") },
		{ "PlayerCard.CloseButton", "CloseSquare", ALWAYS },
		-- (2026-12-01: the avatar sits in its own gold hexagon frame, PlayerCard.AvatarFrame, not a Well)
		{ "PlayerCard.LevelBadge", "ShieldBadge" },
		{ "PlayerCard.RankLabel", "PillNavy", ALWAYS },
		{ "PlayerCard.StatsContainer", "Card" }, -- 2026-12-01: the stat rows' inner frame (KitBackOutset)
		{ "PlayerCard.StatsContainer.CashRow.Track", "Well" },
		{ "PlayerCard.StatsContainer.*.Track.Fill", "FillWhite", TINT },
		{ "PlayerCard.StatsContainer.*.Track", "BarTrack" },
		{ "PlayerCard.CombatRecord.Divider", "Divider" },
		{ "PlayerCard.CombatRecord.*Tile", "Card" },
	},
	SkinsCardGui = {
		{ "SkinsCard", "Panel" },
		{ "SkinsCard.ScrollWell", "Well" },
		{ "SkinsCard.ScrollWell.*", "SlotWhite", TINT_STATE },
		-- the lock drawn from two frames becomes the kit's drawn padlock
		{ "SkinsCard.ScrollWell.*.Lock", "PadlockBody", with(ALWAYS, {
			hook = function(o: GuiObject)
				for _, c in o:GetChildren() do
					if c:IsA("GuiObject") and c.Name ~= "KitSkin" then
						c.Visible = false
					end
				end
			end,
		}) },
	},
	AdminPanelGui = {
		{ "Panel", "Panel", win("Gold", "ADMIN", "Admin", { mode = "inset", height = 44, close = "Header.Close", hide = { "Header.Title" }, raise = { "Header" } }) },
		{ "Panel.Header.RoleChip", "PillGold" },
		{ "Panel.Header.Close", "CloseSquare" },
		{ "Panel.Rule", "Divider" },
		-- (2026-12-22: the open tab is the gold pill, like the crew orders; its green bar ran through the icon)
		{ "Panel.Rail.*", "PillNavy", with(stateByTransparency("PillGold", "PillNavy"), ALWAYS, { only = "TextButton" }) },
		{ "Templates.PlayerRow", "Card" },
		{ "Templates.ListButton", "PillNavy" },
		-- pages are built at run time at several depths: inputs are Wells, buttons are navy pills
		{ "Panel.Pages.*.Card.Chips.*", "Card", { only = "Frame" } },
		{ "Panel.Pages.HEISTS.Cards.*", "Card", { only = "Frame" } },
		{ "Panel.Pages.*.Card.WeaponList", "Well" },
		{ "Panel.Pages.SERVER.Stats", "Well" },
		{ "Panel.Pages.CRATES.Info", "Well" }, -- the CRATES tab (2026-12-01)
		{ "Panel.Pages.CRATES.ForceHolder.ForceList", "Well" },
		-- the CREW tab (2026-12-07): the 3D tiles (picked = SlotSelected, by BackgroundTransparency) and the viewer's well
		{ "Panel.Pages.CREW.Grid.*", "Card", with(stateByTransparency("SlotSelected", "Card"), ALWAYS) },
		{ "Templates.CrewTile", "Card", ALWAYS },
		{ "Panel.Pages.CREW.Viewer.Stage", "Well", ALWAYS },
		{ "Panel.Pages.*.*", "Well", { only = "TextBox" } },
		{ "Panel.Pages.*.*.*", "Well", { only = "TextBox" } },
		{ "Panel.Pages.*.*.*.*", "Well", { only = "TextBox" } },
		{ "Panel.Pages.*.*.*.*.*", "Well", { only = "TextBox" } },
		{ "Panel.Pages.*.*", "PillNavy", { only = "TextButton" } },
		{ "Panel.Pages.*.*.*", "PillNavy", { only = "TextButton" } },
		{ "Panel.Pages.*.*.*.*", "PillNavy", { only = "TextButton" } },
		{ "Panel.Pages.*.*.*.*.*", "PillNavy", { only = "TextButton" } },
	},
	CityMapGui = {
		{ "Panel", "Panel", win("Sky", "CITY MAP", "Map", { close = "Side.Close", hide = { "Side.Title" } }) },
		{ "Panel.MapFrame", "Well" },
		{ "Panel.Side.Close", "CloseSquare" },
		-- (UI 2.0, 2026-12-19: the map's small pin words stay in Fredoka One: Luckiest Guy runs too wide for a 10 px pin)
		{ "Templates.TagPin", "Tag", { hook = function(o: GuiObject)
			o:SetAttribute("KitBodyText", true)
			local t = o:FindFirstChild("KitText")
			if t and t:IsA("TextLabel") then
				Kit.text(t)
				-- the pin is 20 px tall: no top padding, the lip's lift only (Kit.liftText keeps bottom = top + lift)
				local pad = t:FindFirstChildWhichIsA("UIPadding")
				if pad then
					pad.PaddingTop = UDim.new(0, 0)
					pad.PaddingBottom = UDim.new(0, 2)
				end
			end
		end } },
		{ "Panel.Side.List.*", "Card", stateByRim("SlotSelected", "Card") },
		-- ROUTE keeps a lime colour either way; the set route is the filled one (clear background = not set)
		{ "Panel.Side.List.*.Route", "ButtonNavy", stateByTransparency("ButtonLime", "ButtonNavy") },
		-- (UI 2.0, 2026-12-19: a chip that leads with an icon keeps its words in Fredoka One: Luckiest Guy ran them under
		-- the icon at this width, "ILLEGAL SUPPLIER" on a 136 px chip)
		{ "Panel.Side.People.*", "PillNavy", { hook = function(o: GuiObject)
			o:SetAttribute("KitBodyText", true)
			local t = o:FindFirstChild("KitText")
			if t and t:IsA("TextLabel") then
				Kit.text(t)
				-- the words start right of the icon (it ends 44 units in) and shrink to fit the chip
				local pad = t:FindFirstChildWhichIsA("UIPadding")
				if pad then
					pad.PaddingLeft = UDim.new(0, 48)
					pad.PaddingRight = UDim.new(0, 10)
				end
			end
		end } },
		-- 2026-12-01 (developer: "Why is there open space here, Fill in the space", "Utilise inner frames"): the robbery
		-- rows and the people pills each sit in an inner frame that fills the column down to the legend
		{ "Panel.Side.RobberiesWell", "Well", ALWAYS },
		{ "Panel.Side.PeopleWell", "Well", ALWAYS },
	},

	-- Modals and puzzles
	-- Heist gadgets (2026-12-01, developer: puzzles "not made from shapes but rather drawn", picked "Heist gadgets"):
	-- devices on a screwed metal faceplate, LCD timers, LED lights, cables, key caps, a scanner glass.
	HeistPuzzleGui = {
		{ "WireSplice", "GadgetPlate", win("Red", "WIRE SPLICE", "Wire", { close = "Close", titleFrom = "Title", hide = { "Title", "TitleIcon" } }) },
		{ "PatternMemory", "GadgetPlate", win("Red", "PATTERN MEMORY", "Keypad", { close = "Close", titleFrom = "Title", hide = { "Title", "TitleIcon" } }) },
		{ "Fingerprint", "GadgetPlate", win("Red", "FINGERPRINT MATCH", "Fingerprint", { close = "Close", titleFrom = "Title", hide = { "Title", "TitleIcon" } }) },
		{ "*.Pill", "ScreenPlain" }, -- 2026-12-01: GadgetScreen's power light read as a stray dot on a small screen
		{ "*.Close", "CloseSquare" },
		-- a used mistake lights its LED red; unused ones stay dark
		{ "*.Mistakes.D*", "LedOff", with(stateByTransparency("LedWhite", "LedOff"), TINT, ALWAYS) },
		{ "WireSplice.Body", "Well" },
		-- 2026-12-01 round 2 (developer: "not made from shapes but rather drawn", "individual elements added on top of
		-- each other"): each wire is a drawn cable and plug tinted its colour; each socket a drawn port on a steel plate
		-- with its colour's name (child Name) on the plate. The wires laid between them are drawn cable (Wires.*).
		-- the dragged wire before the plugs' L* (2026-12-01: L* matched "Live" first and drew a plug squeezed into the wire)
		{ "WireSplice.Body.Live", "CableWhite", TINT },
		{ "WireSplice.Body.L*", "WireEnd", with(PICTURE, TINT) },
		{ "WireSplice.Body.R*", "Socket", PICTURE },
		{ "WireSplice.Body.Wires.*", "CableWhite", TINT },
		{ "PatternMemory.Status", "ScreenPlain" },
		{ "PatternMemory.Status.Progress.S*", "LedOff", with(stateByColor("LedWhite", "LedOff"), TINT, ALWAYS) },
		{ "PatternMemory.Pads.*", "KeyCapWhite", TINT_STATE },
		{ "Fingerprint.Target", "ScanPad" },
		{ "Fingerprint.Pieces.*", "Slot", stateByRim("SlotSelected", "Slot") },
		{ "Fingerprint.Check", "ButtonLime", stateByColor("ButtonLime", "ButtonGrey") },
	},
	-- (DeathScreenGui: its own slanted ribbon since 2026-12-05, built in GuiTemplates.DeathScreen; nothing to dress)
	HeistModals = {
		{ "SafeCodeEntry", "GadgetPlate", win("Red", "SAFE CODE", "Safe", { close = "CloseButton" }) },
		{ "SafeCodeEntry.Digit*", "ScreenPlain" },
		{ "SafeCodeEntry.Submit", "ButtonLime" },
		{ "SafeCodeEntry.CloseButton", "CloseSquare", ALWAYS }, -- 2026-12-01: the keypad had no close
	},
	-- 2026-12-01: redrawn in the kit (its words were baked into the old art): an X2 and an X4 card in an inner frame;
	-- HeistClient turns a tier's button grey (COMING SOON, OWNED) or gold (R$ price)
	DuffelUpgradeGui = {
		{ "DialogFrame", "Panel", with(ALWAYS, win("Gold", "UPGRADE YOUR BAG", "Duffel", { close = "ExitButton", titleFrom = "Title", hide = { "Title", "Chrome" } })) },
		{ "DialogFrame.Chrome", "Panel" },
		{ "DialogFrame.Inner", "Well", ALWAYS },
		{ "DialogFrame.Inner.*Card", "Card", ALWAYS },
		{ "DialogFrame.Inner.*Card.*Button", "ButtonGold", ALWAYS },
		{ "DialogFrame.ExitButton", "CloseSquare" },
	},
	LockpickGui = {
		{ "Track", "Card", with(ALWAYS, win("Red", "PICK THE LOCK", "Lockpick", { close = "ExitButton", titleFrom = "Title", hide = { "Title", "TitleIcon" } })) },
		{ "Track.Chrome", "GadgetPlate" },
		-- 2026-12-01 round 2: the lock is stacked drawn layers (Shackle, Padlock = PadlockBody2, Ring: LockDial2, Zone
		-- arcs, PickHand, Hub), set as their own images in the GUI; progress is a glass tube with the gold fill inside.
		{ "Track.ProgressBar", "GlassTube" },
		-- (2026-12-01: Track.ProgressBar.ProgressFill is a clip holding a capsule Liquid, no kit skin; see HeistClient applyProgress)
		{ "Track.ExitButton", "CloseSquare" },
	},
	HackCodeGui = {
		{ "DialogFrame", "Card", with(ALWAYS, win("Red", "ACCESS CODE", "Hack", { titleFrom = "Title", hide = { "Title", "TitleIcon" } })) },
		{ "DialogFrame.Chrome", "ScreenPlain" },
		{ "DialogFrame.Digit*", "Well" },
		{ "DialogFrame.CloseButton", "ButtonRed" },
	},
	-- NPC conversations (2026-12-01, picker "Chat thread"): the NPC's bubble beside their head, your replies on the right
	NpcChatBubble = {
		{ "Bubble", "HudCard" },
	},
	NpcChatGui = {
		{ "Replies.Reply*.Key", "PillGold" },
		{ "Replies.Reply*", "ButtonNavy" },
		{ "Replies.Leave", "PillNavy" },
	},
	WordScrambleGui = {
		{ "MainFrame", "Card", with(ALWAYS, win("Red", "MASTER COMPUTER", "Hack", { close = "ExitButton", titleFrom = "Title", hide = { "Title", "TitleIcon" } })) },
		{ "MainFrame.Chrome", "ScreenPlain" },
		{ "MainFrame.PuzzleContainer.GuessBox", "Well" },
		{ "MainFrame.PuzzleContainer.LetterRow.Letter*", "KeyCapWhite", TINT },
		{ "MainFrame.PuzzleContainer.SubmitButton", "ButtonLime" },
		{ "MainFrame.PuzzleContainer.RandomizeButton", "ButtonNavy" },
		{ "MainFrame.PuzzleContainer.HintButton", "ButtonGold" }, -- 2026-12-01: word hints
		{ "MainFrame.PuzzleContainer.PatternLabel", "Plate" },
		{ "MainFrame.ExitButton", "CloseSquare" },
	},
	-- 2026-12-02: the reels rebuilt (CasinoClient): tinted slots whose colour is the reel's state, numbered badges.
	CasinoJackpot = {
		{ "Fit.Panel", "Panel", win("Gold", "JACKPOT", "Slots", { close = "Close" }) },
		{ "Frame", "Panel", win("Gold", "RIG THE JACKPOT", "Slots", {}) },
		{ "Fit.Panel.Reels", "Well" },
		{ "Fit.Panel.Reels.Reel*", "SlotWhite", { tint = true } },
		{ "Fit.Panel.Reels.Badge", "RoundNavy" },
		{ "Fit.Panel.Prize", "PillNavy" },
		{ "Fit.Panel.Stop", "ButtonGold" },
		{ "Fit.Panel.Close", "CloseSquare" },
	},
	StealthVignette = {
		{ "EyeBar.Track", "BarTrack" },
		{ "EyeBar.Track.Fill", "FillRed" },
		{ "EyeBar.Eye", "RoundNavy", ALWAYS },
		{ "EyeBar.Eye.Pupil", "LedWhite", with(TINT, ALWAYS) },
	},
	TImeScripts = {
		{ "TimeSelection.BackGround", "Panel" },
		{ "TimeSelection.BackGround.Reset", "ButtonRed" },
		{ "TimeSelection.BackGround.*", "PillNavy", { only = "TextButton" } },
		{ "SunRays.ON", "PillLime" },
		{ "SunRays.OFF", "PillRed" },
	},
	QuestResponsesGui = {
		{ "dialogResponses.*", "PillNavy" },
		{ "dialogResponses.*.Num", "RoundLime" },
	},

	-- Arrests (2026-12-03, ArrestClient): the cuffs puzzle (a pin tumbler) and the E at the cuffed hands (a BillboardGui
	-- in PlayerGui)
	ArrestGui = {
		{ "Fit.Panel", "Panel", win("Red", "SLIP THE CUFFS", "Handcuffs", { mode = "inset", height = 54, titleFrom = "Title", hide = { "Title" } }) },
		{ "Fit.Panel.Lock", "Well" },
		{ "Fit.Panel.Lock.Slot*", "SlotWhite", { tint = true } },
		{ "Fit.Panel.Timer", "BarTrack" },
		{ "Fit.Panel.Timer.Fill", "FillLime" },
		{ "Fit.Panel.Pick", "ButtonLime" },
	},
	ArrestPrompt = {
		{ "Key", "RoundLime" },
		{ "Label", "PillNavy" },
		{ "Timer", "BarTrack" },
		{ "Timer.Fill", "FillGold" },
	},

	-- Overheads: BillboardGuis in the world, keyed "Billboard:<name>" (KitSkinner watches Workspace).
	-- Every text on every world BillboardGui is styled too; SurfaceGuis (signs, screens) are left as art.
	["Billboard:gui"] = { -- quest givers
		{ "name", "Plate" },
		{ "dialog", "PillGold" },
	},
	["Billboard:EnemyGUI"] = {
		-- UI 2.1 (2026-12-20, developer: "The fonts on the billboardGUI wasn't changed"): the name on a cherry tag (red =
		-- danger), centred over the bar, instead of loose words
		{ "GUI.Info.Name", "PillRed", { hook = function(o: GuiObject)
			o.AnchorPoint = Vector2.new(0.5, 0.5)
			o.Position = UDim2.fromScale(0.5, 0.5)
			o.Size = UDim2.fromScale(0.74, 1)
		end } },
		{ "GUI.HealthGUI", "BarTrack" },
		{ "GUI.HealthGUI.Healthbar.Fill", "FillRed" }, -- (Healthbar is its clipping holder since 2026-12-03)
	},
	["Billboard:CrewGUI"] = { -- a player's crew (Crew.CrewService, 2026-12-06): the enemy plate, its fill the fill's own green
		{ "GUI.HealthGUI", "BarTrack" },
		{ "GUI.HealthGUI.Healthbar.Fill", "FillWhite", TINT },
	},
	["Billboard:UploadBillboard"] = {
		{ "TextLabel", "Plate" },
	},
	-- the turf overheads (Crew.TurfLook, UI 2.2, 2026-12-20): the name on the plate the upload labels wear
	["Billboard:TurfBoard"] = {
		{ "Label", "Plate", ALWAYS },
	},
}

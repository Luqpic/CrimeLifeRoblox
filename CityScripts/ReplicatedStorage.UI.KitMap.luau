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
		{ "Minimap.Hint", "ChipInk", { -- (2026-12-23: flat ink chip, the pill shine read as a mark in "MAP M")
			hook = function(o: GuiObject)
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

	-- 2026-12-23 ("Getaway Comic"): the crate screen itself is CrateStreetGui (drawn by its own builder, no rules); this
	-- panel is a roll's result over the street: no window, only the prize's cards (their colour and rim are pictures of
	-- their own, Fill and Rim) and a burst with the page's name.
	CrateGui = {
		{ "Panel.Close", "CloseSquare" },
		{ "Panel.Reveal.Again", "ButtonGold" },
		{ "Panel.Reveal.Done", "ButtonNavy" },
		{ "Panel.TenReveal.RevealAll", "ButtonGold" },
		{ "Panel.TenReveal.Done", "ButtonNavy" },
		-- reveal (2026-12-01 sweep): art wells, rarity bars and tags tinted by rarity. The glow and the rays stay as
		-- they are: soft gradient LIGHT, not UI chrome (as kit pieces they read as solid outlined beams and a star).
		-- Card backs are the card the ring spins, so a flip reads as that card turning over.
		{ "CardTemplate.Back", "CardBack3", CARD_BACK },
		{ "Panel.Reveal.Card.Back", "CardBack3", CARD_BACK },
	},
	-- What the garage leaves in the city: the drive HUD, its touch buttons and the placing bar. (The garage itself is
	-- GarageStreetGui, a comic street of its own: BuildScripts.BuildGarageStreetGui, 2026-12-23.)
	GarageGui = {
		-- 2026-12-01: the placing bar's own ROTATE and CANCEL (phones; right click turns the camera now)
		{ "PlaceHud.*.Key", "KeyCapWhite" },
		{ "PlaceHud.Rotate", "ButtonSky" },
		{ "PlaceHud.Cancel", "ButtonRed" },
		{ "PlaceHud", "Plate" },
		{ "DriveHud", "Plate" },
		{ "DriveHud.*.Track", "BarTrack" }, -- the car's health (2026-12-02) and nitro
		{ "DriveHud.*.Track.Fill", "FillWhite", TINT },
		{ "DriveTouch.*", "RoundNavy" },
	},
	-- (The STORE and the PROFILE: built whole by BuildScripts.BuildStoreStreetGui / BuildProfileStreetGui since 2026-12-23.)
	QuestLogGui = {
		{ "QuestLog", "Panel" },
		{ "QuestLog.BannerPlate", "RibbonSky", ribbonTitle("QUESTS") },
		{ "QuestLog.TitleBar.CloseButton", "CloseSquare" },
		{ "QuestLog.QuestList", "Well" }, -- 2026-12-01: the list's inner frame (KitBackOutset)
		{ "QuestLog.QuestList.*", "Card", stateByRim("SlotSelected", "Card") },
		{ "QuestLog.QuestList.*.ProgressBar", "BarTrack" },
		{ "QuestLog.QuestList.*.Status", "PillWhite", TINT },
	},
	AdminPanelGui = {
		{ "Panel", "Paper", win("Gold", "ADMIN", "Admin", { mode = "inset", height = 44, close = "Header.Close", hide = { "Header.Title" }, raise = { "Header" } }) },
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
		{ "Panel", "Paper", win("Sky", "MAP", "Map", { close = "Side.Close", hide = { "Side.Title" } }) },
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
		{ "WireSplice", "Paper", win("Red", "WIRE SPLICE", "Wire", { close = "Close", titleFrom = "Title", hide = { "Title", "TitleIcon" } }) },
		{ "PatternMemory", "Paper", win("Red", "PATTERN MEMORY", "Keypad", { close = "Close", titleFrom = "Title", hide = { "Title", "TitleIcon" } }) },
		{ "Fingerprint", "Paper", win("Red", "FINGERPRINT MATCH", "Fingerprint", { close = "Close", titleFrom = "Title", hide = { "Title", "TitleIcon" } }) },
		{ "*.Pill", "ChipInk" }, -- 2026-12-23: an ink chip on the paper page, like the money chips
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
		{ "PatternMemory.Status", "Well" },
		{ "PatternMemory.Status.Progress.S*", "LedOff", with(stateByColor("LedWhite", "LedOff"), TINT, ALWAYS) },
		{ "PatternMemory.Pads.*", "KeyCapWhite", TINT_STATE },
		{ "Fingerprint.Target", "ScanPad" },
		{ "Fingerprint.Pieces.*", "Slot", stateByRim("SlotSelected", "Slot") },
		{ "Fingerprint.Check", "ButtonLime", stateByColor("ButtonLime", "ButtonGrey") },
	},
	-- (DeathScreenGui: its own slanted ribbon since 2026-12-05, built in GuiTemplates.DeathScreen; nothing to dress)
	HeistModals = {
		{ "SafeCodeEntry", "Paper", win("Red", "SAFE CODE", "Safe", { close = "CloseButton" }) },
		{ "SafeCodeEntry.Digit*", "Well" },
		{ "SafeCodeEntry.Submit", "ButtonLime" },
		{ "SafeCodeEntry.CloseButton", "CloseSquare", ALWAYS }, -- 2026-12-01: the keypad had no close
	},
	-- 2026-12-01: redrawn in the kit (its words were baked into the old art): an X2 and an X4 card in an inner frame;
	-- HeistClient turns a tier's button grey (COMING SOON, OWNED) or gold (R$ price)
	DuffelUpgradeGui = {
		{ "DialogFrame", "Paper", with(ALWAYS, win("Gold", "UPGRADE YOUR BAG", "Duffel", { close = "ExitButton", titleFrom = "Title", hide = { "Title", "Chrome" } })) },
		{ "DialogFrame.Chrome", "Panel" },
		{ "DialogFrame.Inner", "Well", ALWAYS },
		{ "DialogFrame.Inner.*Card", "Card", ALWAYS },
		{ "DialogFrame.Inner.*Card.*Button", "ButtonGold", ALWAYS },
		{ "DialogFrame.ExitButton", "CloseSquare" },
	},
	LockpickGui = {
		{ "Track", "Paper", with(ALWAYS, win("Red", "PICK THE LOCK", "Lockpick", { close = "ExitButton", titleFrom = "Title", hide = { "Title", "TitleIcon" } })) },
		-- 2026-12-01 round 2: the lock is stacked drawn layers (Shackle, Padlock = PadlockBody2, Ring: LockDial2, Zone
		-- arcs, PickHand, Hub), set as their own images in the GUI; progress is a glass tube with the gold fill inside.
		{ "Track.ProgressBar", "GlassTube" },
		-- (2026-12-01: Track.ProgressBar.ProgressFill is a clip holding a capsule Liquid, no kit skin; see HeistClient applyProgress)
		{ "Track.ExitButton", "CloseSquare" },
	},
	HackCodeGui = {
		{ "DialogFrame", "Paper", with(ALWAYS, win("Red", "ACCESS CODE", "Hack", { close = "ExitButton", titleFrom = "Title", hide = { "Title", "TitleIcon" } })) },
		{ "DialogFrame.Digit*", "Well" },
		{ "DialogFrame.CloseButton", "ButtonLime" },
		{ "DialogFrame.ExitButton", "CloseSquare" },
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
		{ "MainFrame", "Paper", with(ALWAYS, win("Red", "MASTER COMPUTER", "Hack", { close = "ExitButton", titleFrom = "Title", hide = { "Title", "TitleIcon" } })) },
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
		{ "Fit.Panel", "Paper", win("Gold", "JACKPOT", "Slots", { close = "Close", hide = { "Title" } }) },
		{ "Frame", "Paper", win("Gold", "JACKPOT", "Slots", {}) },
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
		{ "Fit.Panel", "Paper", win("Red", "SLIP THE CUFFS", "Handcuffs", { titleFrom = "Title", hide = { "Title" } }) },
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

--!strict
-- The crew menu (crew phase B4, 2026-12-06; Claude Design boards CrewMenu and CrewPhone). Behind it a police line-up
-- (Crew.CrewStage, 2026-12-06): your 5 slots, then every other character (the ones you don't own as silhouettes), one
-- at a time up close against a height chart; < >, a swipe, Q / E, the arrow keys or L1 / R1 walk the next one on, and
-- the one in front fills the sheet. The details sheet top right, the five slot cards along the bottom (1 to 3 come out with you, 4 and
-- 5 guard your base). Per member: rename, orders, who it fights first, gear (a weapon you own, shared by type), swap
-- from the roster, fire (hold; cash back). Slots: a locked one says how it opens; 4 and 5 are
-- bought here. RECRUIT opens the crate's RECRUITS tab; restricted players (GachaAllowed false) also hire a chosen
-- character for cash in the member picker. The server (Crew.RosterService.manage, remote Crew.Remotes.Manage) checks
-- and saves everything; this only shows what the player attributes say (CrewRoster JSON, CrewSlots, CrewBought,
-- CrewBack<slot>).
-- Phone first: laid out at the CrewPhone board's 844 x 390 and fitted by its own UIScale "Fit" (UIScaleController
-- leaves a GUI with its own UIScale alone), 36 to 48 px targets. Gamepad: the D-pad moves between buttons, B goes back
-- or closes, A held on FIRE fires. Opened by the HUD's CREW button (Custom Inventory.crewButton).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CrewConfig = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Config"))
local CrewStage = require(ReplicatedStorage.Crew:WaitForChild("CrewStage"))
local CrewPortrait = require(ReplicatedStorage.Crew:WaitForChild("Portrait"))
local Gacha = require(ReplicatedStorage:WaitForChild("Gacha"):WaitForChild("Config"))
local UI = ReplicatedStorage:WaitForChild("UI")
local Effects = require(UI:WaitForChild("Effects"))
local Panels = require(UI:WaitForChild("Panels"))
local Transitions = require(UI:WaitForChild("Transitions"))
local WeaponIcons = require(UI:WaitForChild("WeaponIconsDiagonal")) :: { [string]: string }
local Icons = require(UI:WaitForChild("Icons")) :: { [string]: string }
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
local UpgradeConfig = require(ReplicatedStorage:WaitForChild("Weapons"):WaitForChild("UpgradeConfig"))

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local manageRemote = ReplicatedStorage.Crew:WaitForChild("Remotes"):WaitForChild("Manage") :: RemoteFunction
local buySlotRemote = ReplicatedStorage.Crew.Remotes:WaitForChild("BuySlot") :: RemoteFunction

local gui = script.Parent :: ScreenGui
local fitScale = gui:WaitForChild("Fit") :: UIScale
local root = gui:WaitForChild("Root") :: Frame
local countLabel = root:WaitForChild("Count") :: TextLabel
local sheet = root:WaitForChild("Sheet") :: Frame
local cards = root:WaitForChild("Cards") :: Frame
local picker = root:WaitForChild("Picker") :: Frame
local grid = picker:WaitForChild("Grid") :: ScrollingFrame
local tileTemplate = picker:WaitForChild("TileTemplate") :: TextButton
local prompt = root:WaitForChild("Prompt") :: Frame
local box = prompt:WaitForChild("Box") :: TextBox
local fireButton = sheet:WaitForChild("Fire") :: TextButton
local fireFill = fireButton:WaitForChild("Fill") :: Frame
local s = sheet :: any

local DEFAULT_GEAR = "M1911" -- the Offender template's pistol (Crew.CrewService.TEMPLATE)

-- What member `key` carries with no gear chosen: the Crowbar for melee-only members, else the template's pistol.
local function defaultGear(key: string): string
	return CrewConfig.defaultGear(key) or DEFAULT_GEAR
end
local HOLD_TO_FIRE = 1.2
local HOME_WORDS = s.Home.Text -- (slots 4 and 5; somebody in no slot shows their post there)

-- An icon tile (2026-12-08 evening, picker "Icon, tiny label"): its picture and one-word label from CrewConfig.MENU, the
-- one list the developer swaps icons in; `word` and `picture` override them (a price, the member's own weapon). Kit draws it.
local function tile(button: TextButton, key: string, word: string?, picture: string?)
	local entry = CrewConfig.MENU[key]
	button.Text = word or entry.word
	button:SetAttribute("KitIcon", picture or Icons[entry.icon])
end

-- A name too long for its box ("Lookout Lou", a 20-letter rename) steps its TextSize down from the label's own size
-- until it fits, instead of wrapping out of the card (2026-12-07; TextScaled with a size cap ignored the menu's UIScale
-- and shrank every title).
local function fitText(label: TextLabel)
	local base = label:GetAttribute("BaseTextSize") or label.TextSize
	label:SetAttribute("BaseTextSize", base)
	label.TextSize = base
	while not label.TextFits and label.TextSize > 9 do
		label.TextSize -= 1
	end
end
local GREEN, ORANGE, GOLD, GREY = "#9BE15D", "#FF9F6B", "#FFD35A", "#5D6474"
local ORDER_STATUS = { Follow = "FOLLOWING YOU", Guard = "GUARDING BASE", Hold = "HOLDING A SPOT", StayOut = "STAYING OUT OF FIGHTS" }
local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }

local isOpen = false
local selected = 1
local pickerMode: string? = nil
local jobFor: string? = nil -- who the "job" picker is open for
local viewKey: string? = nil -- the character in front of the line-up when it is in no slot: the sheet shows it
local line: { CrewStage.Entry } = {} -- the line-up's order (CrewStage.order)

local function commas(n: number): string
	local str = tostring(math.floor(n))
	repeat
		local k
		str, k = string.gsub(str, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return str
end

local function hexOf(rarity: string): string
	local c = Gacha.COLORS[rarity]
	return if c then "#" .. c:ToHex() else "#FFFFFF"
end

-------------------------------------------------------------------------------------------------- what the server says
local function roster(): { [string]: any }
	local raw = player:GetAttribute("CrewRoster")
	if typeof(raw) ~= "string" then
		return {}
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and typeof(data) == "table" then data else {}
end

local function slots(): { string }
	local raw = player:GetAttribute("CrewSlots")
	local list = if typeof(raw) == "string" then string.split(raw, ",") else {}
	for i = 1, CrewConfig.SLOTS do
		list[i] = list[i] or ""
	end
	return list
end

local function bought(): number
	return tonumber(player:GetAttribute("CrewBought")) or 0
end

local function slotOpen(slot: number): boolean
	return CrewConfig.slotOpen(slot, tonumber(player:GetAttribute("Level")) or 1, bought())
end

-- Why a locked slot is locked, and its price when it can be bought now.
local function lockOf(slot: number): (string, number?)
	local level = CrewConfig.SLOT_LEVEL[slot]
	if level then
		return `Opens at level {level}.`, nil
	end
	local price = CrewConfig.SLOT_PRICE[slot] :: number
	if slot - CrewConfig.FOLLOWERS > bought() + 1 then
		return `Buy slot {slot - 1} first.`, nil
	end
	return `Stays home and guards your base. Buy it for ${commas(price)}.`, price
end

local function displayName(key: string, member: any): string
	local character = CrewConfig.byKey[key]
	return string.upper(if member and typeof(member.name) == "string" then member.name else character.name)
end

local function starsText(stars: number): string
	return `<font color="{GOLD}">{string.rep("★", stars)}</font><font color="{GREY}">{string.rep("★", CrewConfig.MAX_STARS - stars)}</font>`
end

-------------------------------------------------------------------------------------------------- server calls
local function report(ok: boolean, message: string?)
	if ok then
		NotificationController.show(message or "Done.", "CREW")
	elseif message == "Not enough cash." then
		NotificationController.notEnoughCash(nil)
	else
		NotificationController.error(message or "Try again.", "CREW")
	end
end

local QUIET = { order = true, target = true, rush = true } -- (the lit pill says it; a finished training's news says it)
local function manage(action: string, a: any, b: any): boolean
	local ok, result = pcall(manageRemote.InvokeServer, manageRemote, action, a, b)
	local reply = if ok and typeof(result) == "table" then result else { ok = false, message = "Try again in a moment." }
	if not (reply.ok and QUIET[action]) then
		report(reply.ok == true, reply.message)
	end
	return reply.ok == true
end

-------------------------------------------------------------------------------------------------- cards
local refreshAll: () -> ()

local function cardOf(slot: number): TextButton
	return cards:FindFirstChild("Slot" .. slot) :: TextButton
end

local function backIn(slot: number): number?
	local at = player:GetAttribute(`CrewBack{slot}`)
	if typeof(at) ~= "number" then
		return nil
	end
	local left = at - Workspace:GetServerTimeNow()
	return if left > 0 then left else nil
end

local function clock(seconds: number): string
	local secs = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", secs // 60, secs % 60)
end

-- The member away training and the seconds left (B5), or nil.
local function training(): (string?, number)
	local key = player:GetAttribute("CrewTrainKey")
	if typeof(key) ~= "string" or key == "" then
		return nil, 0
	end
	return key, math.max(0, (tonumber(player:GetAttribute("CrewTrainEnds")) or 0) - Workspace:GetServerTimeNow())
end

local function statusOf(slot: number, member: any, key: string): (string, string)
	local trainKey, trainLeft = training()
	if trainKey == key then
		return "TRAINING · " .. clock(trainLeft), GOLD
	end
	local left = backIn(slot)
	if left then
		local secs = math.ceil(left)
		return string.format("DOWN · BACK %d:%02d", secs // 60, secs % 60), ORANGE
	end
	if slot > CrewConfig.FOLLOWERS then
		return "AT HOME", GREEN
	end
	return ORDER_STATUS[CrewConfig.orderOf(member, slot)] or "FOLLOWING YOU", GREEN
end

-- A member's still 3D bust, round, in `holder` (2026-12-08, crew polish: the portraits came); `letters` show instead
-- while its look is missing or the spot is empty (nil key).
local function face(holder: GuiObject, letters: GuiObject, key: string?)
	local view = holder:FindFirstChild("Portrait")
	if view and view:GetAttribute("Key") == key then
		return
	end
	if view then
		view:Destroy()
	end
	local new = if key then CrewPortrait.fill(holder, key, false, 0.35) else nil
	if new then
		new:SetAttribute("Key", key)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = new
	end
	letters.Visible = new == nil
end

local function paintCard(slot: number, list: { string }, members: { [string]: any })
	local card = cardOf(slot)
	local c = card :: any
	local key = list[slot]
	local member = members[key]
	local character = CrewConfig.byKey[key]
	card.BackgroundTransparency = if slot == selected and not viewKey then 0 else 1
	c.Where.Text = if slot <= CrewConfig.FOLLOWERS then "CITY" else "HOME"
	c.Portrait.Lock.Visible = not slotOpen(slot) -- the padlock picture (2026-12-22; an emoji before)
	if slotOpen(slot) and member and character then
		c.Title.Text = displayName(key, member)
		c.Portrait.Letters.Text = CrewConfig.badge(character.name)
		c.Portrait.Letters.TextColor3 = Gacha.COLORS[character.rarity] or Color3.new(1, 1, 1)
		c.Portrait.Ring.Color = Gacha.COLORS[character.rarity] or Color3.new(1, 1, 1)
		face(c.Portrait, c.Portrait.Letters, key)
		local status, colour = statusOf(slot, member, key)
		c.Status.RichText = true
		c.Status.Text = `<font color="{colour}">{status}</font>`
	elseif slotOpen(slot) then
		c.Title.Text = `SLOT {slot}`
		c.Portrait.Letters.Text = "+"
		c.Portrait.Letters.TextColor3 = Color3.new(1, 1, 1)
		c.Portrait.Ring.Color = Color3.fromHex(GREY)
		face(c.Portrait, c.Portrait.Letters, nil)
		c.Status.Text = "EMPTY · TAP TO PICK"
	else
		local why, price = lockOf(slot)
		c.Title.Text = `SLOT {slot}`
		c.Portrait.Letters.Text = ""
		c.Portrait.Ring.Color = Color3.fromHex(GREY)
		face(c.Portrait, c.Portrait.Letters, nil)
		c.Status.RichText = true
		c.Status.Text = if price then `<font color="{GOLD}">BUY ${commas(price)}</font>`
			elseif CrewConfig.SLOT_LEVEL[slot] then `LEVEL {CrewConfig.SLOT_LEVEL[slot]}`
			else string.upper((string.gsub(why, "%.$", "")))
	end
	fitText(c.Title) -- (back to full size for "SLOT n" after a long name)
end

-------------------------------------------------------------------------------------------------- the sheet
local function setPills(row: Instance, on: string?)
	for _, b in row:GetChildren() do
		if b:IsA("TextButton") then
			b.BackgroundTransparency = if b.Name == on then 0 else 1
		end
	end
end

-- The member's duffel in a robbery (2026-12-17 night, picker "By rarity, x2 pass"): its share of the robbery's bag.
local function bagOf(key: string): string
	if not CrewConfig.canRob(key) then
		return ""
	end
	local mult = CrewConfig.bagMult(player)
	local share = math.floor(CrewConfig.bagShare(key) * mult * 100 + 0.5)
	return `\n<font color="#B8BECC">Carries {share}% of a duffel in a robbery{if mult > 1 then " (x2 pass)" else ""}</font>`
end

local function traitsOf(key: string): string
	local character = CrewConfig.byKey[key]
	return `<font color="{GREEN}">+ {character.plus}</font>    <font color="{ORANGE}">− {character.minus}</font>`
		.. (if character.ability then `\n<font color="{GOLD}">ABILITY: {character.ability}</font>`
			.. (if CrewConfig.ABILITY_LIVE[key] then "" else ` <font color="#B8BECC">· SOON</font>`) else "")
		.. bagOf(key)
end

local function infoOf(key: string, member: any): string
	local character = CrewConfig.byKey[key]
	local level, cap = member.level or 1, CrewConfig.capOf(key)
	return `<font color="{hexOf(character.rarity)}">{string.upper(character.rarity)}</font> · {string.upper(character.role)} · LV {level}/{cap}`
		.. (if level >= cap then " · MAX" else ` · {math.floor(member.xp or 0)}/{CrewConfig.xpToNext(level)} XP`)
end

-- Where a roster member in front of the line-up goes: the first open empty slot, else the selected open one, else the
-- first open one (a swap: who was there goes back to the roster).
-- The tycoon's posts (2026-12-23): { [post] = crew key } and which posts stand, from the player's plot.
local TycoonCatalog = require(ReplicatedStorage:WaitForChild("Tycoon"):WaitForChild("Catalog"))
local function posts(): ({ string }, { [string]: string })
	local plots = Workspace:FindFirstChild("Tycoons")
	local plot = plots and plots:FindFirstChild(tostring(player:GetAttribute("Plot")))
	local owned = plot and string.split(tostring(plot:GetAttribute("Owned") or ""), ",") or {}
	local out = {}
	for _, id in TycoonCatalog.POSTS do
		if table.find(owned, id) then
			table.insert(out, id)
		end
	end
	local ok, jobs = pcall(HttpService.JSONDecode, HttpService, tostring(plot and plot:GetAttribute("Jobs") or "{}"))
	return out, if ok and typeof(jobs) == "table" then jobs else {}
end
local function postOf(key: string): string?
	local _, jobs = posts()
	for id, who in jobs do
		if who == key and TycoonCatalog.byId[id] then
			return TycoonCatalog.byId[id].label
		end
	end
	return nil
end

local function targetSlot(list: { string }, members: { [string]: any }): number?
	for slot = 1, CrewConfig.SLOTS do
		if slotOpen(slot) and not members[list[slot]] then
			return slot
		end
	end
	if slotOpen(selected) then
		return selected
	end
	for slot = 1, CrewConfig.SLOTS do
		if slotOpen(slot) then
			return slot
		end
	end
	return nil
end

-- The sheet for a character tapped in the room that is in no slot: yours (put it in a slot), or not yet (a silhouette:
-- recruit it, or hire it for cash when the crate is not allowed).
local function paintView(key: string, list: { string }, members: { [string]: any })
	local character = CrewConfig.byKey[key]
	local member = members[key]
	for _, name in { "Rename", "Orders", "OrdersCaption", "Targets", "TargetsCaption", "Gear", "Train", "Fire", "Home" } do
		s[name].Visible = false
	end
	s.Stars.RichText = true
	if member then
		local slot = targetSlot(list, members)
		s.Title.Text = displayName(key, member)
		s.Stars.Text = starsText(member.stars or 1)
		s.Info.Text = infoOf(key, member)
		s.Traits.Text = traitsOf(key)
		tile(s.Swap, "Swap", if slot then `TO SLOT {slot}` else nil)
		s.Swap.Visible = slot ~= nil
		local at = postOf(key)
		s.Home.Text = if at then `WORKS AT YOUR BASE: {string.upper(at)}` else "NO JOB YET"
		s.Home.Visible = true
		tile(s.Gear, "Job")
		s.Gear.Visible = #(posts()) > 0
	else
		local restricted = player:GetAttribute("GachaAllowed") ~= true
		s.Title.Text = "???"
		s.Stars.Text = ""
		s.Info.Text = `<font color="{hexOf(character.rarity)}">{string.upper(character.rarity)}</font> · NOT IN YOUR CREW`
		s.Traits.Text = if restricted then "Hire them for cash to find out who it is."
			else "Recruit them from the crate to find out who it is."
		if restricted then
			tile(s.Swap, "Buy", `HIRE ${commas(CrewConfig.hirePrice(character.rarity, tonumber(player:GetAttribute("RecruitsPaid")) or 0))}`)
		else
			tile(s.Swap, "Recruit")
		end
		s.Swap.Visible = true
	end
end

local function paintSheet(list: { string }, members: { [string]: any })
	if viewKey and CrewConfig.byKey[viewKey] then
		paintView(viewKey, list, members)
		return
	end
	local key = list[selected]
	local member = members[key]
	local character = CrewConfig.byKey[key]
	local isOpenSlot = slotOpen(selected)
	local has = isOpenSlot and member ~= nil and character ~= nil
	local home = selected > CrewConfig.FOLLOWERS
	for _, name in { "Rename", "Orders", "OrdersCaption", "Targets", "TargetsCaption", "Gear", "Train", "Fire" } do
		s[name].Visible = has
	end
	s.Home.Text = HOME_WORDS
	s.Home.Visible = has and home
	s.Orders.Visible = has and not home
	s.OrdersCaption.Visible = has and not home
	s.Stars.RichText = true
	if has then
		s.Title.Text = displayName(key, member)
		s.Stars.Text = starsText(member.stars or 1)
		local level, cap = member.level or 1, CrewConfig.capOf(key)
		s.Info.Text = infoOf(key, member)
		local trainKey, trainLeft = training()
		if trainKey == key then
			tile(s.Train, "Training", clock(trainLeft))
		else
			tile(s.Train, "Train", if level >= cap then "MAX LEVEL" elseif trainKey then "BUSY"
				else `TRAIN ${commas(CrewConfig.trainCost(key, level))}`)
		end
		s.Traits.Text = traitsOf(key)
		setPills(s.Orders, CrewConfig.orderOf(member, selected))
		setPills(s.Targets, if CrewConfig.TARGET_LABEL[member.target] then member.target else "Nearest")
		-- the weapon's own picture; a Legendary's own weapon is locked (2026-12-08 evening, picker "Game guns, locked")
		local own = CrewConfig.OWN_WEAPON[key]
		local gear = own or if typeof(member.gear) == "string" then member.gear else defaultGear(key)
		tile(s.Gear, if own then "Own" else "Gear", nil, WeaponIcons[gear])
		tile(s.Swap, "Swap")
		s.Swap.Visible = true
		fireFill.Size = UDim2.fromScale(0, 1)
	elseif isOpenSlot then
		s.Title.Text = `SLOT {selected}`
		s.Stars.Text = ""
		s.Info.Text = "EMPTY"
		s.Traits.Text = if next(members) then "Pick a member from your roster." else "Recruit members from the crate: RECRUIT, top left."
		tile(s.Swap, "Swap", "PICK")
		s.Swap.Visible = next(members) ~= nil or player:GetAttribute("GachaAllowed") ~= true
	else
		local why, price = lockOf(selected)
		s.Title.Text = `SLOT {selected}`
		s.Stars.Text = ""
		s.Info.Text = "LOCKED"
		s.Traits.Text = why
		if price then
			tile(s.Swap, "Buy", `BUY ${commas(price)}`)
		else
			tile(s.Swap, "Swap")
		end
		s.Swap.Visible = price ~= nil
	end
end

local function paintCount(list: { string }, members: { [string]: any })
	local inSlots, openCount = 0, 0
	for slot = 1, CrewConfig.SLOTS do
		if slotOpen(slot) then
			openCount += 1
			inSlots += if members[list[slot]] then 1 else 0
		end
	end
	countLabel.Text = `CREW {inSlots} / {openCount}`
end

-------------------------------------------------------------------------------------------------- the picker
local function clearGrid()
	for _, child in grid:GetChildren() do
		if child:IsA("GuiButton") then
			child:Destroy()
		end
	end
end

-- `key`: a member's tile, its bust in the icon's spot (its letters while its look is missing).
local function addTile(order: number, name: string, sub: string, onPick: () -> (), letters: string?, colour: Color3?, icon: string?,
	key: string?): TextButton
	local tile = tileTemplate:Clone()
	local t = tile :: any
	tile.Name = "Tile" .. order
	tile.LayoutOrder = order
	tile.Visible = true
	t.Title.Text = name
	fitText(t.Title)
	t.Sub.Text = sub
	t.Letters.Text = letters or ""
	t.Letters.TextColor3 = colour or Color3.new(1, 1, 1)
	t.Icon.Image = icon or ""
	if key then
		face(t.Icon, t.Letters, key)
	end
	tile.Parent = grid
	Effects.bind(tile)
	tile.Activated:Connect(onPick)
	return tile
end

-- Where the one in the sheet stands in the line-up: a slot is its own number; another character, its place after them.
local function posOf(): number
	for i, entry in line do
		if (viewKey and entry.slot == nil and entry.key == viewKey) or (not viewKey and entry.slot == selected) then
			return i
		end
	end
	return 1
end

-- The line-up's arrows, hidden while the picker covers the line-up (2026-12-08: ">" showed on top of the picker).
local function paintArrows()
	local pos = posOf()
	;(root :: any).Prev.Visible = pos > 1 and not pickerMode
	;(root :: any).Next.Visible = pos < #line and not pickerMode
end

local function closePicker()
	pickerMode = nil
	paintArrows()
	picker.Visible = false
	sheet.Visible = true
	clearGrid()
end

local function openPicker(mode: string)
	local list, members = slots(), roster()
	clearGrid()
	pickerMode = mode
	paintArrows()
	local p = picker :: any
	local first: GuiObject? = nil
	if mode == "member" then
		p.Title.Text = `PICK FOR SLOT {selected}`
		local restricted = player:GetAttribute("GachaAllowed") ~= true
		p.Note.Text = if restricted then "Tap a member to put them here. HIRE adds one for cash."
			else "Tap a member to put them here. New members come from RECRUIT."
		local mine = list[selected]
		if members[mine] and #(posts()) > 0 then
			first = addTile(0, "SEND TO WORK", "PICK A JOB", function()
				jobFor = mine
				openPicker("job")
			end, nil, nil, Icons.Engine)
		end
		local keys = {}
		for key in members do
			if CrewConfig.byKey[key] and key ~= list[selected] then
				table.insert(keys, key)
			end
		end
		table.sort(keys, function(a, b)
			local ra, rb = RANK[CrewConfig.byKey[a].rarity], RANK[CrewConfig.byKey[b].rarity]
			if ra ~= rb then
				return ra > rb
			end
			return a < b
		end)
		for i, key in keys do
			local character = CrewConfig.byKey[key]
			local where = table.find(list, key)
			local tile = addTile(i, displayName(key, members[key]),
				starsText(members[key].stars or 1) .. (if where then `  SLOT {where}` elseif postOf(key) then "  AT WORK" else "  FREE"), function()
					if manage("swap", selected, key) then
						closePicker()
					end
				end, CrewConfig.badge(character.name), Gacha.COLORS[character.rarity], nil, key)
			first = first or tile
		end
		if restricted then
			for i, character in CrewConfig.CHARACTERS do
				local member = members[character.key]
				if not member or (member.stars or 1) < CrewConfig.MAX_STARS then
					local price = CrewConfig.hirePrice(character.rarity, tonumber(player:GetAttribute("RecruitsPaid")) or 0)
					local tile = addTile(100 + i, string.upper(character.name),
						`<font color="{GOLD}">{if member then "+1 ★" else "HIRE"} ${commas(price)}</font>`, function()
							manage("hire", character.key)
						end, CrewConfig.badge(character.name), Gacha.COLORS[character.rarity], nil, character.key)
					first = first or tile
				end
			end
		end
		if #keys == 0 and not restricted then
			p.Note.Text = "No one else in your roster yet. RECRUIT, top left, opens the recruit crate."
		end
	elseif mode == "job" and jobFor then
		local who = jobFor :: string
		local open, jobs = posts()
		p.Title.Text = `A JOB FOR {displayName(who, members[who])}`
		p.Note.Text = "Whoever works there now is free again. A job at their own trade counts half again as much."
		for i, id in open do
			local buy = TycoonCatalog.byId[id]
			local now = jobs[id]
			local words = if now == who then `<font color="{GREEN}">WORKS HERE</font>`
				elseif CrewConfig.TRADES[who] == buy.trade then `<font color="{GOLD}">THEIR TRADE</font>`
				elseif now and members[now] then displayName(now, members[now]) else "EMPTY"
			local tile = addTile(i, string.upper(buy.label), words, function()
				local ok, done, why = pcall(function()
					return ReplicatedStorage.Tycoon.Remotes.Job:InvokeServer(id, who)
				end)
				report(ok and done == true, if ok then why else nil)
				if ok and done then
					closePicker()
					refreshAll()
				end
			end, nil, nil, if now and members[now] then nil else Icons.Engine, if now and members[now] then now else nil)
			first = first or tile
		end
	elseif mode == "gear" then
		local key = list[selected]
		local member = members[key]
		local default = defaultGear(key)
		local carried = if member and typeof(member.gear) == "string" and member.gear ~= default then member.gear else ""
		p.Title.Text = `GEAR FOR {displayName(key, member)}`
		local rule = CrewConfig.GEAR_RULE[key]
		p.Note.Text = (if rule == "Melee" then "Melee weapons only: it can't use guns. "
			elseif rule == "Guns" then "Guns only: it can't use melee weapons. "
			else "Any weapon you own. ") .. "Several members can carry the same one."
		first = addTile(1, string.upper(default), if carried == "" then `<font color="{GREEN}">CARRIED</font>` else "DEFAULT",
			function()
				if manage("gear", key, "") then
					closePicker()
				end
			end, nil, nil, WeaponIcons[default])
		local catalog = ReplicatedStorage.Weapons:FindFirstChild("Catalog")
		local names = {}
		for _, entry in (if catalog then catalog:GetChildren() else {}) do
			if entry.Name ~= "RPG" and entry.Name ~= default and CrewConfig.gearFits(key, entry:GetAttribute("Category"))
				and player:GetAttribute(UpgradeConfig.ownedAttributeFor(entry.Name)) == true then
				table.insert(names, entry.Name)
			end
		end
		table.sort(names)
		for i, weapon in names do
			addTile(1 + i, string.upper(weapon), if weapon == carried then `<font color="{GREEN}">CARRIED</font>` else "OWNED", function()
				if manage("gear", key, weapon) then
					closePicker()
				end
			end, nil, nil, WeaponIcons[weapon])
		end
	end
	sheet.Visible = false
	picker.Visible = true
	if first and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = first
	end
end

-------------------------------------------------------------------------------------------------- refresh

refreshAll = function()
	if not isOpen then
		return
	end
	local list, members = slots(), roster()
	local at = viewKey and table.find(list, viewKey)
	if at and slotOpen(at) then -- (just put in a slot: it stands at its slot's number now)
		selected, viewKey = at, nil
	end
	for slot = 1, CrewConfig.SLOTS do
		paintCard(slot, list, members)
	end
	paintSheet(list, members)
	paintCount(list, members)
	line = CrewStage.order(list, members, slotOpen)
	CrewStage.paint(line)
	CrewStage.focus(posOf())
	paintArrows()
	if pickerMode == "member" then
		openPicker("member") -- (a hire changes the list)
	end
end

-------------------------------------------------------------------------------------------------- the room
-- The free part of the screen to frame the line-up in: below the count, left of the sheet (where it stands even while
-- the picker hides it: the camera stays put), above the cards. In the camera's pixels: a GUI position is measured below
-- the top bar (GetGuiInset), the camera's from the very top.
local function stageRect(): (Vector2, Vector2)
	local inset = GuiService:GetGuiInset()
	local top = countLabel.AbsolutePosition.Y + countLabel.AbsoluteSize.Y
	local right = sheet.AbsolutePosition.X
	return Vector2.new(cards.AbsolutePosition.X, top) + inset, Vector2.new(right, cards.AbsolutePosition.Y) + inset
end

-- Number `index` of the line-up to the front: its slot in the sheet, or the character (in no slot).
local function goTo(index: number)
	local entry = line[index]
	if not entry or pickerMode or prompt.Visible then
		return
	end
	if entry.slot then
		selected, viewKey = entry.slot, nil
	else
		viewKey = entry.key
	end
	refreshAll()
end

local function move(dir: number)
	goTo(math.clamp(posOf() + dir, 1, #line))
end

-- Q / E, the arrow keys, L1 / R1 on a pad: the one before or the next.
local function moveKey(_, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	if state ~= Enum.UserInputState.Begin or UserInputService:GetFocusedTextBox() then
		return Enum.ContextActionResult.Pass
	end
	local code = input.KeyCode
	move(if code == Enum.KeyCode.Q or code == Enum.KeyCode.Left or code == Enum.KeyCode.ButtonL1 then -1 else 1)
	return Enum.ContextActionResult.Sink
end

-------------------------------------------------------------------------------------------------- open / close
local function close()
	if not isOpen then
		return
	end
	isOpen = false
	viewKey = nil
	ContextActionService:UnbindAction("CrewMenuBack")
	ContextActionService:UnbindAction("CrewStageMove")
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	closePicker()
	prompt.Visible = false
	root.Visible = false
	Panels.closed("Crew")
	CrewStage.close()
end

local function back(_, state: Enum.UserInputState): Enum.ContextActionResult
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if prompt.Visible then
		prompt.Visible = false
	elseif pickerMode then
		closePicker()
	else
		close()
	end
	return Enum.ContextActionResult.Sink
end

local function open()
	if isOpen then
		return
	end
	isOpen = true
	Panels.opened("Crew", close)
	-- the first slot with a member, else slot 1
	local list, members = slots(), roster()
	selected = 1
	for slot = 1, CrewConfig.SLOTS do
		if slotOpen(slot) and members[list[slot]] then
			selected = slot
			break
		end
	end
	closePicker()
	prompt.Visible = false
	viewKey = nil
	CrewStage.open(stageRect, goTo, move) -- (before the refresh: it puts everyone on their spots)
	refreshAll()
	root.Visible = true -- pop and fade in: UI.Transitions (bound below)
	ContextActionService:BindActionAtPriority("CrewMenuBack", back, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	ContextActionService:BindActionAtPriority("CrewStageMove", moveKey, false, Enum.ContextActionPriority.High.Value,
		Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = cardOf(selected)
	end
end

-------------------------------------------------------------------------------------------------- wiring
local function bind(button: GuiButton, action: () -> ())
	Effects.bind(button)
	button.Activated:Connect(action)
end

for slot = 1, CrewConfig.SLOTS do
	bind(cardOf(slot), function()
		local wasSelected = selected == slot
		selected, viewKey = slot, nil
		closePicker()
		refreshAll()
		-- a second tap on an empty open slot picks for it
		if wasSelected and slotOpen(slot) and not roster()[slots()[slot]] then
			openPicker("member")
		end
	end)
end

for _, b in { s.Rename, s.Fire, s.Train, s.Gear, s.Swap } do
	tile(b, b.Name)
end
for _, row in { s.Orders, s.Targets } do
	for _, b in row:GetChildren() do
		if b:IsA("TextButton") and CrewConfig.MENU[b.Name] then
			tile(b, b.Name)
		end
	end
end
for _, b in s.Orders:GetChildren() do
	if b:IsA("TextButton") then
		bind(b, function()
			manage("order", slots()[selected], b.Name)
		end)
	end
end
for _, b in s.Targets:GetChildren() do
	if b:IsA("TextButton") then
		bind(b, function()
			manage("target", slots()[selected], b.Name)
		end)
	end
end

bind(s.Swap, function()
	local key = viewKey
	if key then -- a character tapped in the room
		local list, members = slots(), roster()
		if members[key] then
			local slot = targetSlot(list, members)
			if slot and manage("swap", slot, key) then
				selected, viewKey = slot, nil
				refreshAll()
			end
		elseif player:GetAttribute("GachaAllowed") ~= true then
			manage("hire", key)
		else
			close()
			ReplicatedStorage.Gacha:WaitForChild("OpenCrates"):Fire("Recruits")
		end
		return
	end
	if not slotOpen(selected) then
		local _, price = lockOf(selected)
		if price then
			local ok, result = pcall(buySlotRemote.InvokeServer, buySlotRemote, selected)
			local reply = if ok and typeof(result) == "table" then result else { ok = false, message = "Try again in a moment." }
			report(reply.ok == true, reply.message)
		end
		return
	end
	openPicker("member")
end)
bind(s.Gear, function()
	if viewKey then -- (at work or waiting for a job: this button is WORK)
		jobFor = viewKey
		openPicker("job")
		return
	end
	local key = slots()[selected]
	local own = key and CrewConfig.OWN_WEAPON[key]
	if own then
		report(false, `{displayName(key, roster()[key])} only uses the {own}.`) -- (now: show() waits for the menu to close)
		return
	end
	openPicker("gear")
end)
-- The prompt: a name to type (rename), or a yes to spend cash (train, rush: B5).
local p = prompt :: any
local RENAME_TITLE, RENAME_NOTE, RENAME_OK = p.Title.Text, p.Note.Text, p.Ok.Text
local promptMode = "rename"
local function paintPrompt()
	local key = slots()[selected]
	local member = roster()[key]
	local renaming = promptMode == "rename"
	box.Visible = renaming
	if p:FindFirstChild("KitBack_Box") then
		p.KitBack_Box.Visible = renaming
	end
	p.Note.Position = UDim2.fromOffset(16, if renaming then 102 else 50)
	p.Note.Size = UDim2.fromOffset(368, if renaming then 22 else 76)
	if renaming or not member then
		p.Title.Text, p.Note.Text, p.Ok.Text = RENAME_TITLE, RENAME_NOTE, RENAME_OK
		return
	end
	local level = member.level or 1
	if promptMode == "train" then
		p.Title.Text = `TRAIN {displayName(key, member)}?`
		p.Note.Text = `Level {level} to {level + 1}. Takes {clock(CrewConfig.trainSeconds(level))}, even while you're offline. Away from your crew until then.`
		p.Ok.Text = `TRAIN ${commas(CrewConfig.trainCost(key, level))}`
	else
		local _, left = training()
		p.Title.Text = `{displayName(key, member)} IS TRAINING`
		p.Note.Text = `Level {level + 1} in {clock(left)}. Finish the training now?`
		p.Ok.Text = `FINISH ${commas(CrewConfig.rushCost(left))}`
	end
end
local function openPrompt(mode: string)
	promptMode = mode
	paintPrompt()
	prompt.Visible = true
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = p.Ok
	elseif mode == "rename" then
		box:CaptureFocus()
	end
end

bind(s.Rename, function()
	local member = roster()[slots()[selected]]
	box.Text = if member and typeof(member.name) == "string" then member.name else ""
	openPrompt("rename")
end)

-- TRAIN: a confirm for a level (or, while this member trains, for finishing now); busy or maxed, the server says why.
bind(s.Train, function()
	local key = slots()[selected]
	local member = roster()[key]
	if not member then
		return
	end
	local trainKey = training()
	if trainKey == key then
		openPrompt("rush")
	elseif trainKey or (member.level or 1) >= CrewConfig.capOf(key) then
		manage("train", key)
	else
		openPrompt("train")
	end
end)

local function saveName()
	local key = slots()[selected]
	if manage("rename", key, box.Text) then
		prompt.Visible = false
	end
end
bind(p.Ok, function()
	if promptMode == "rename" then
		saveName()
	elseif manage(if promptMode == "train" then "train" else "rush", slots()[selected]) then
		prompt.Visible = false
	end
end)
bind((prompt :: any).Cancel, function()
	prompt.Visible = false
end)
box.FocusLost:Connect(function(enter)
	if enter and prompt.Visible and promptMode == "rename" then
		saveName()
	end
end)
bind((picker :: any).Back, closePicker)
bind((root :: any).Prev, function()
	move(-1)
end)
bind((root :: any).Next, function()
	move(1)
end)
bind((root :: any).Recruit, function()
	close()
	ReplicatedStorage.Gacha:WaitForChild("OpenCrates"):Fire("Recruits")
end)
Effects.bindClose((root :: any).Close)
;((root :: any).Close :: GuiButton).Activated:Connect(close)

local fireSelected: () -> ()
-- FIRE: held for HOLD_TO_FIRE (mouse, touch, or A on a pad); let go early and nothing happens.
local holdStart: number? = nil
local function startHold()
	if not holdStart then
		holdStart = os.clock()
	end
end
local function stopHold()
	if holdStart and os.clock() - holdStart < 0.3 then
		report(false, "Hold FIRE to let them go.")
	end
	holdStart = nil
	fireFill.Size = UDim2.fromScale(0, 1)
end
-- Fired (2026-12-08 evening, picker "Walks off sulking"): in the line-up the member waves you off and walks out
-- (CrewStage.dismiss, before the roster changes), and its slot card fades out and back in empty. Refused: it comes back.
function fireSelected()
	local slot = selected
	local key = slots()[slot]
	if not key then
		return
	end
	local walked = viewKey == nil and CrewStage.dismiss()
	local card = cardOf(slot)
	Transitions.fade(card, 1, 0.3)
	task.spawn(function()
		local ok = manage("fire", key)
		if not ok and walked then
			refreshAll()
		end
		Transitions.fade(card, 0, 0.3)
	end)
end

fireButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.ButtonA then
		startHold()
	end
end)
fireButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.ButtonA then
		stopHold()
	end
end)
fireButton.MouseLeave:Connect(stopHold)
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonA and GuiService.SelectedObject == fireButton then
		startHold()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonA then
		stopHold()
	end
end)

-- Fit: the 844 x 390 layout scaled to the screen below the top bar (UIScaleController skips a GUI with its own UIScale).
local function fit()
	local size = gui.AbsoluteSize
	if size.X > 0 and size.Y > 0 then
		fitScale.Scale = math.clamp(math.min(size.X / 860, size.Y / 400), 0.5, 1.6)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

-- The fire hold's fill, and the downed members' countdowns (once a second).
local lastTick = 0
RunService.RenderStepped:Connect(function()
	if not isOpen then
		return
	end
	if holdStart then
		local t = (os.clock() - holdStart) / HOLD_TO_FIRE
		fireFill.Size = UDim2.fromScale(math.min(t, 1), 1)
		if t >= 1 then
			stopHold()
			fireSelected()
		end
	end
	if os.clock() - lastTick >= 1 then
		lastTick = os.clock()
		local list, members = slots(), roster()
		local trainKey = training()
		for slot = 1, CrewConfig.SLOTS do
			if backIn(slot) or player:GetAttribute(`CrewBack{slot}`) ~= nil or (trainKey and list[slot] == trainKey) then
				paintCard(slot, list, members)
			end
		end
		if trainKey then
			paintSheet(list, members)
			if prompt.Visible and promptMode == "rush" then
				paintPrompt()
			end
		end
	end
end)

player.AttributeChanged:Connect(function(name)
	if isOpen and (string.sub(name, 1, 4) == "Crew" or name == "Level" or name == "GachaAllowed") then
		refreshAll()
	end
end)
player.CharacterRemoving:Connect(close)

-- Crew news (B5: a level from training, kills or a robbery), menu open or not.
player:GetAttributeChangedSignal("CrewNews"):Connect(function()
	local raw = player:GetAttribute("CrewNews")
	if typeof(raw) == "string" then
		for line in string.gmatch(string.match(raw, "^(.*)|%d+$") or raw, "[^\n]+") do -- (B6: one card a line)
			NotificationController.show(line, "CREW")
		end
	end
end)

-- Pop and fade, like every panel (UI.Transitions drives Root's Pop UIScale).
Transitions.bindFrame(root, { pop = root })

-- The CREW button in the HUD column (its hover and bounce come from HudButtonEffects).
task.spawn(function()
	local button = require(UI:WaitForChild("HudLayout")).button("crewButton")
	if button then
		button.Activated:Connect(function()
			if isOpen then
				close()
			else
				open()
			end
		end)
	end
end)

--!strict
-- The crew menu (crew phase B4, 2026-12-06). Since 2026-12-23 ("Getaway Comic") a place like the crate screen: an ink wipe
-- takes you to the painted street where your members stand in the lamp's light one at a time (Crew.CrewStage: your 5
-- slots, then the rest of your roster, then everyone you don't own as silhouettes) between comic pages (Crew.CrewStreet).
-- A swipe, Q / E, the arrow keys, L1 / R1, a row of the roster or a slot's card walk another one on; the
-- pages show the one in front.
-- Slots 1 to 3 come out with you, 4 and 5 guard your base; a locked one says how it opens; 4 and 5 are bought here. Per
-- member: rename, orders, who it fights first, gear (a weapon you own, one member each), work at the base, training, swap,
-- fire (hold; cash back). RECRUIT opens the crate's RECRUITS tab; restricted players (GachaAllowed false) also hire a
-- chosen character for cash. The server (Crew.RosterService.manage, remote Crew.Remotes.Manage) checks and saves
-- everything; this only shows what the player attributes say (CrewRoster JSON, CrewSlots, CrewBought, CrewBack<slot>).
-- Gamepad: the D-pad moves between buttons, B goes back or closes, A held on FIRE fires. Opened by the HUD's CREW button.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Crew = ReplicatedStorage:WaitForChild("Crew")
local CrewConfig = require(Crew:WaitForChild("Config"))
local CrewStage = require(Crew:WaitForChild("CrewStage"))
local CrewStreet = require(Crew:WaitForChild("CrewStreet"))
local Gacha = require(ReplicatedStorage:WaitForChild("Gacha"):WaitForChild("Config"))
local UI = ReplicatedStorage:WaitForChild("UI")
local InkWipe = require(UI:WaitForChild("InkWipe"))
local Kit = require(UI:WaitForChild("Kit"))
local Panels = require(UI:WaitForChild("Panels"))
local Transitions = require(UI:WaitForChild("Transitions"))
local WeaponIcons = require(UI:WaitForChild("WeaponIconsDiagonal")) :: { [string]: string }
local Icons = require(UI:WaitForChild("Icons")) :: { [string]: string }
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
local UpgradeConfig = require(ReplicatedStorage:WaitForChild("Weapons"):WaitForChild("UpgradeConfig"))
local TycoonCatalog = require(ReplicatedStorage:WaitForChild("Tycoon"):WaitForChild("Catalog"))

local player = Players.LocalPlayer
local manageRemote = Crew:WaitForChild("Remotes"):WaitForChild("Manage") :: RemoteFunction
local buySlotRemote = Crew.Remotes:WaitForChild("BuySlot") :: RemoteFunction
local street = script.Parent :: ScreenGui

local DEFAULT_GEAR = "M1911" -- the Offender template's pistol (Crew.CrewService.TEMPLATE)
local HOLD_TO_FIRE = 1.2
local LIME, ORANGE, GOLD, PALE = Color3.fromRGB(170, 235, 70), Color3.fromRGB(255, 159, 107), Color3.fromRGB(255, 210, 46), Color3.fromRGB(200, 205, 235)
local NIGHT = Color3.fromRGB(45, 48, 96) -- a card with nobody on it
local ORDER_STATUS = { Follow = "FOLLOWING YOU", Guard = "GUARDING BASE", Hold = "HOLDING A SPOT", StayOut = "STAYING OUT OF FIGHTS" }

local isOpen = false
local staged = false -- the street stands (the ink covered the screen): there is something to paint
local turn = 0 -- bumped by every open and close: an ink wipe that covers late knows it is not wanted
local tab = "Roster"
local selected = 1
local picking = false -- SWAP: the next member pressed in the roster takes the selected slot
local holdStart: number? = nil -- FIRE held down since
local viewKey: string? = nil -- the character in front when it is in no slot
local line: { CrewStage.Entry } = {} -- who stands at which number (CrewStage.order)
local asking = "" -- the open prompt: "rename", "train" or "rush"
local firing = false -- a fired member is walking off
local mainAction: () -> () = function() end

-- What member `key` carries with no gear chosen: the Crowbar for melee-only members, else the template's pistol.
local function defaultGear(key: string): string
	return CrewConfig.defaultGear(key) or DEFAULT_GEAR
end

local function commas(n: number): string
	local str = tostring(math.floor(n))
	repeat
		local k
		str, k = string.gsub(str, "^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return str
end

local function clock(seconds: number): string
	local secs = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", secs // 60, secs % 60)
end

local function colourOf(key: string): Color3
	return Gacha.COLORS[CrewConfig.byKey[key].rarity] or Color3.new(1, 1, 1)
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

-- Paid random rolls are closed to this player: characters are hired by name.
local function restricted(): boolean
	return player:GetAttribute("GachaAllowed") ~= true
end

local function hirePrice(key: string): number
	return CrewConfig.hirePrice(CrewConfig.byKey[key].rarity, tonumber(player:GetAttribute("RecruitsPaid")) or 0)
end

-- Why a locked slot is locked, and its price when it can be bought now.
local function lockOf(slot: number): (string, number?)
	local level = CrewConfig.SLOT_LEVEL[slot]
	if level then
		return `Opens at level {level}.`, nil
	end
	if slot - CrewConfig.FOLLOWERS > bought() + 1 then
		return `Buy slot {slot - 1} first.`, nil
	end
	return "Stays home and guards your base.", CrewConfig.SLOT_PRICE[slot] :: number
end

local function displayName(key: string, member: any): string
	return string.upper(if member and typeof(member.name) == "string" then member.name else CrewConfig.byKey[key].name)
end

local function backIn(slot: number): number?
	local at = player:GetAttribute(`CrewBack{slot}`)
	if typeof(at) ~= "number" then
		return nil
	end
	local left = at - Workspace:GetServerTimeNow()
	return if left > 0 then left else nil
end

-- The member away training and the seconds left (B5), or nil.
local function training(): (string?, number)
	local key = player:GetAttribute("CrewTrainKey")
	if typeof(key) ~= "string" or key == "" then
		return nil, 0
	end
	return key, math.max(0, (tonumber(player:GetAttribute("CrewTrainEnds")) or 0) - Workspace:GetServerTimeNow())
end

-- The tycoon's posts (2026-12-23): which stand, and { [post] = crew key }, from the player's plot.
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

-- Who works where: { [crew key] = the post's label }.
local function workers(): { [string]: string }
	local _, jobs = posts()
	local out = {}
	for id, who in jobs do
		if TycoonCatalog.byId[id] then
			out[who] = TycoonCatalog.byId[id].label
		end
	end
	return out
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

local QUIET = { order = true, target = true, rush = true } -- (the lit button says it; a finished training's news says it)
local function manage(action: string, a: any, b: any): boolean
	local ok, result = pcall(manageRemote.InvokeServer, manageRemote, action, a, b)
	local reply = if ok and typeof(result) == "table" then result else { ok = false, message = "Try again in a moment." }
	if not (reply.ok and QUIET[action]) then
		report(reply.ok == true, reply.message)
	end
	return reply.ok == true
end

-------------------------------------------------------------------------------------------------- who is in front
local refreshAll: () -> ()
local close: () -> ()

-- Where the one in front stands in the line: a slot is its own number; another character, its place after them.
local function posOf(): number
	for i, entry in line do
		if (viewKey and entry.slot == nil and entry.key == viewKey) or (not viewKey and entry.slot == selected) then
			return i
		end
	end
	return 1
end

-- Number `index` of the line to the front: its slot, or the character (in no slot).
local function goTo(index: number)
	local entry = line[index]
	if not entry or CrewStreet.asking() then
		return
	end
	picking = false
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

local function openCrate()
	close()
	ReplicatedStorage.Gacha:WaitForChild("OpenCrates"):Fire("Recruits")
end

-- Where a member in no slot goes: the first open empty slot, else the selected open one, else the first open one (a
-- swap: who was there goes back to the roster).
local function targetSlot(list: { string }, members: { [string]: any }): number
	for slot = 1, CrewConfig.SLOTS do
		if slotOpen(slot) and not members[list[slot]] then
			return slot
		end
	end
	return if slotOpen(selected) then selected else 1 -- (slot 1 is always open)
end

-- The member's duffel in a robbery (2026-12-17 night, picker "By rarity, x2 pass"): its share of the robbery's bag.
local function bagOf(key: string): string?
	return if CrewConfig.canRob(key) then `{math.floor(CrewConfig.bagShare(key) * CrewConfig.bagMult(player) * 100 + 0.5)}%` else nil
end

local function statusOf(slot: number, member: any, key: string): (string, Color3)
	local trainKey, trainLeft = training()
	if trainKey == key then
		return "TRAINING " .. clock(trainLeft), GOLD
	end
	local left = backIn(slot)
	if left then
		return "DOWN. BACK IN " .. clock(left), ORANGE
	end
	if slot > CrewConfig.FOLLOWERS then
		return "GUARDS YOUR BASE", LIME
	end
	return ORDER_STATUS[CrewConfig.orderOf(member, slot)] or ORDER_STATUS.Follow, LIME
end

-------------------------------------------------------------------------------------------------- the prompt
-- A name to type (rename), or a yes to spend cash (train, rush: B5).
local function ask(kind: string, open: boolean)
	local key = slots()[selected]
	local member = roster()[key]
	if not member then
		return
	end
	asking = kind
	local name, level = displayName(key, member), member.level or 1
	if kind == "rename" then
		CrewStreet.ask({ title = "NAME YOUR MEMBER", note = "Up to 20 letters. Empty: its own name.", ok = { label = "SAVE" },
			text = if typeof(member.name) == "string" then member.name else "", open = open })
	elseif kind == "train" then
		CrewStreet.ask({ title = `TRAIN {name}?`, open = open,
			note = `Level {level} to {level + 1}. Away from your crew for {clock(CrewConfig.trainSeconds(level))}, even while you're offline.`,
			ok = { label = "TRAIN", price = commas(CrewConfig.trainCost(key, level)) } })
	else
		local trainKey, left = training()
		if trainKey ~= key then
			CrewStreet.ask(nil) -- (it finished by itself)
			return
		end
		CrewStreet.ask({ title = `{name} IS TRAINING`, open = open, note = `Level {level + 1} in {clock(left)}. Finish the training now?`,
			ok = { label = "FINISH", price = commas(CrewConfig.rushCost(left)) } })
	end
end

-- TRAIN: a confirm for a level (or, while this member trains, for finishing now); busy or maxed, the server says why.
local function train()
	local key = slots()[selected]
	local member = roster()[key]
	if not member then
		return
	end
	local trainKey = training()
	if trainKey == key then
		ask("rush", true)
	elseif trainKey or (member.level or 1) >= CrewConfig.capOf(key) then
		manage("train", key)
	else
		ask("train", true)
	end
end

-------------------------------------------------------------------------------------------------- the pages
local function personOf(list: { string }, members: { [string]: any }): CrewStreet.Person
	local key = viewKey or (if slotOpen(selected) then list[selected] else "") :: string
	local character, member = CrewConfig.byKey[key], members[key]
	if character and member then
		local level, cap = member.level or 1, CrewConfig.capOf(key)
		local inSlot = viewKey == nil
		local status, tone, main
		if inSlot then
			status, tone = statusOf(selected, member, key)
			local trainKey, left = training()
			main = if trainKey == key then { label = "FINISH", price = commas(CrewConfig.rushCost(left)) }
				elseif level >= cap then { label = "MAX LEVEL", grey = true }
				elseif trainKey then { label = "BUSY", grey = true }
				else { label = "TRAIN", price = commas(CrewConfig.trainCost(key, level)) }
			mainAction = train
		else
			local at = workers()[key]
			status, tone = if at then `WORKS AT: {string.upper(at)}` else "NO JOB YET", PALE
			local slot = targetSlot(list, members)
			main = { label = `TO SLOT {slot}` }
			mainAction = function()
				if manage("swap", slot, key) then
					selected, viewKey = slot, nil
					refreshAll()
				end
			end
		end
		local need = CrewConfig.xpToNext(level)
		return {
			name = displayName(key, member), stars = member.stars or 1, status = status, tone = tone, rename = inSlot,
			rarity = character.rarity, title = string.upper(character.rarity), tint = colourOf(key), line = string.upper(character.role),
			bag = bagOf(key), level = `LV {level}/{cap}`, xp = if level >= cap then "MAX" else `{math.floor(member.xp or 0)}/{need} XP`,
			share = if level >= cap then 1 else math.clamp((member.xp or 0) / need, 0, 1),
			plus = character.plus, minus = character.minus,
			ability = if character.ability then character.ability .. (if CrewConfig.ABILITY_LIVE[key] then "" else " (soon)") else nil,
			main = main, swap = inSlot, fire = inSlot,
			star = if restricted() and (member.stars or 1) < CrewConfig.MAX_STARS then commas(hirePrice(key)) else nil,
		}
	elseif viewKey and character then -- nobody you know yet: a silhouette
		local hire = restricted()
		mainAction = if hire then function()
			manage("hire", key)
		end else openCrate
		return {
			name = if hire then string.upper(character.name) else "???", status = "NOT IN YOUR CREW", tone = PALE, rename = false,
			rarity = character.rarity, title = string.upper(character.rarity), tint = colourOf(key),
			line = if hire then string.upper(character.role) else "WHO IS IT?",
			note = if hire then "Hire them for cash and they join your crew." else "Recruit them from the crate to find out who it is.",
			main = if hire then { label = "HIRE", price = commas(hirePrice(key)) } else { label = "RECRUIT" }, swap = false, fire = false,
		}
	elseif slotOpen(selected) then
		mainAction = openCrate
		return {
			name = `SLOT {selected}`, status = "EMPTY", tone = PALE, rename = false, title = "NOBODY HERE", tint = GOLD,
			line = if selected > CrewConfig.FOLLOWERS then "GUARDS YOUR BASE" else "COMES OUT WITH YOU",
			note = if next(members) then "Pick a member from your roster, or recruit a new one."
				elseif restricted() then "Hire your first member: pick one on the left." else "Recruit your first member from the crate.",
			main = { label = "RECRUIT" }, swap = false, fire = false,
		}
	end
	local why, price = lockOf(selected)
	mainAction = function()
		if not price then
			report(false, why)
			return
		end
		local ok, result = pcall(buySlotRemote.InvokeServer, buySlotRemote, selected)
		local reply = if ok and typeof(result) == "table" then result else { ok = false, message = "Try again in a moment." }
		report(reply.ok == true, reply.message)
	end
	return {
		name = `SLOT {selected}`, status = "LOCKED", tone = ORANGE, rename = false, title = "LOCKED SLOT", tint = GOLD,
		line = if selected > CrewConfig.FOLLOWERS then "GUARDS YOUR BASE" else "COMES OUT WITH YOU", note = why,
		main = if price then { label = "BUY", price = commas(price) }
			elseif CrewConfig.SLOT_LEVEL[selected] then { label = `LEVEL {CrewConfig.SLOT_LEVEL[selected]}`, grey = true }
			else { label = "LOCKED", grey = true },
		swap = false, fire = false,
	}
end

local function slotCards(list: { string }, members: { [string]: any }): { CrewStreet.Slot }
	local cards = {}
	local trainKey, trainLeft = training()
	for slot = 1, CrewConfig.SLOTS do
		local key = list[slot]
		local member, on = members[key], slot == selected and viewKey == nil
		if slotOpen(slot) and member and CrewConfig.byKey[key] then
			local down = backIn(slot)
			cards[slot] = {
				key = key, letters = CrewConfig.badge(CrewConfig.byKey[key].name), color = colourOf(key), locked = false, on = on,
				tag = if trainKey == key then clock(trainLeft) elseif down then clock(down) else `LV {member.level or 1}`,
				icon = Icons[if trainKey == key then "Timer" elseif down then "Bleed"
					else CrewConfig.MENU[if slot > CrewConfig.FOLLOWERS then "Guard" else CrewConfig.orderOf(member, slot)].icon],
			}
		elseif slotOpen(slot) then
			cards[slot] = { letters = "+", color = NIGHT, tag = "EMPTY", locked = false, on = on }
		else
			local _, price = lockOf(slot)
			cards[slot] = { letters = "", color = NIGHT, locked = true, on = on, coin = price ~= nil,
				tag = if price then `{price // 1000}K` elseif CrewConfig.SLOT_LEVEL[slot] then `LV {CrewConfig.SLOT_LEVEL[slot]}` else "LOCKED" }
		end
	end
	return cards
end

-- The roster: your slots' members, the rest of yours, then everyone else. While picking, one of yours takes the slot.
local function rosterRows(list: { string }, members: { [string]: any }, pick: boolean): { CrewStreet.Row }
	local out = {}
	local jobs, trainKey, front, hire = workers(), (training()), posOf(), restricted()
	for i, entry in line do
		local key = entry.key
		if not key then
			continue
		end
		local character, member = CrewConfig.byKey[key], members[key]
		local row: CrewStreet.Row = { id = key, color = colourOf(key), on = i == front, title = "???", sub = string.upper(character.rarity),
			tone = colourOf(key), letters = "?", press = function()
				goTo(i)
			end }
		if member then
			row.title, row.key, row.letters = displayName(key, member), key, CrewConfig.badge(character.name)
			row.pic, row.sub, row.tone = Kit.PIECES.StarOn.id, `{member.stars or 1} {string.upper(character.role)}`, nil
			if trainKey == key then
				row.markIcon = Icons.Timer
			elseif entry.slot then
				row.mark = tostring(entry.slot)
			elseif jobs[key] then
				row.markIcon = Icons[CrewConfig.MENU.Job.icon]
			end
			if pick and entry.slot ~= selected then
				row.press = function()
					if manage("swap", selected, key) then
						picking, viewKey = false, nil
						refreshAll()
					end
				end
			end
		elseif hire then
			row.title, row.key = string.upper(character.name), key
			row.pic, row.sub, row.tone = Icons.Cash, commas(hirePrice(key)), GOLD
		end
		table.insert(out, row)
	end
	return out
end

-- The weapons you own that they may carry (one member each: a weapon another one has moves over).
local function gearRows(key: string, members: { [string]: any }): { CrewStreet.Row }
	local out: { CrewStreet.Row } = {}
	local function add(weapon: string, sub: string, carried: boolean, press: () -> ())
		table.insert(out, { id = "gear " .. weapon, title = string.upper(weapon), sub = if carried then "CARRIED" else sub,
			tone = if carried then LIME else PALE, art = WeaponIcons[weapon], color = Color3.fromRGB(120, 130, 175), on = carried, press = press })
	end
	local own = CrewConfig.OWN_WEAPON[key]
	if own then -- a Legendary's own weapon is locked (2026-12-08 evening, picker "Game guns, locked")
		add(own, "", true, function()
			report(false, `{displayName(key, members[key])} only uses the {own}.`)
		end)
		out[1].sub = "SIGNATURE"
		return out
	end
	local default = defaultGear(key)
	local gear = members[key].gear
	local carried = if typeof(gear) == "string" and gear ~= default then gear else default
	local holder: { [string]: string } = {}
	for other, member in members do
		if other ~= key and typeof(member.gear) == "string" and CrewConfig.byKey[other] then
			holder[member.gear] = displayName(other, member)
		end
	end
	add(default, "DEFAULT", carried == default, function()
		manage("gear", key, "")
	end)
	local catalog = ReplicatedStorage.Weapons:FindFirstChild("Catalog")
	local names = {}
	for _, entry in (if catalog then catalog:GetChildren() else {}) do
		if entry.Name ~= "RPG" and entry.Name ~= default and CrewConfig.gearFits(key, entry:GetAttribute("Category"))
			and player:GetAttribute(UpgradeConfig.ownedAttributeFor(entry.Name)) == true then
			table.insert(names, entry.Name)
		end
	end
	table.sort(names)
	for _, weapon in names do
		add(weapon, if holder[weapon] then `WITH {holder[weapon]}` else "OWNED", carried == weapon, function()
			manage("gear", key, weapon)
		end)
	end
	return out
end

-- The workplaces at your base and who works there (a job at their own trade counts half again as much).
local function workRows(key: string, members: { [string]: any }): { CrewStreet.Row }
	local out: { CrewStreet.Row } = {}
	local open, jobs = posts()
	for _, id in open do
		local buy, now = TycoonCatalog.byId[id], jobs[id]
		local there = now ~= nil and members[now] ~= nil and CrewConfig.byKey[now] ~= nil
		local trade = CrewConfig.TRADES[key] == buy.trade
		table.insert(out, {
			id = "work " .. id, title = string.upper(buy.label), on = now == key,
			sub = if now == key then "WORKS HERE" elseif trade then "THEIR TRADE, +50%" elseif there then displayName(now, members[now]) else "EMPTY",
			tone = if now == key then LIME elseif trade then GOLD else PALE,
			key = if there then now else nil, art = if there then nil else Icons[CrewConfig.MENU.Job.icon],
			color = if there then colourOf(now) else Color3.fromRGB(120, 130, 175),
			press = function()
				local ok, done, why = pcall(function()
					return ReplicatedStorage.Tycoon.Remotes.Job:InvokeServer(id, key)
				end)
				report(ok and done == true, if ok then why else nil)
				if ok and done then
					viewKey = key -- (at work they leave their place in the crew: the page stays with them)
					refreshAll()
				end
			end,
		})
	end
	return out
end

refreshAll = function()
	if not staged then
		return
	end
	local list, members = slots(), roster()
	local at = viewKey and table.find(list, viewKey)
	if at and slotOpen(at) then -- (just put in a slot: it stands at its slot's number now)
		selected, viewKey = at, nil
	end
	line = CrewStage.order(list, members, slotOpen)
	CrewStage.paint(line)
	CrewStage.focus(posOf())

	local key = viewKey or (if slotOpen(selected) then list[selected] else "") :: string
	local member = if CrewConfig.byKey[key] then members[key] else nil
	local empty = viewKey == nil and slotOpen(selected) and not member
	local pick = tab == "Roster" and next(members) ~= nil and (picking or empty)
	local head, note, rows, orders = "", nil :: string?, {}, nil
	if tab == "Roster" then
		local mine = 0
		for _ in members do
			mine += 1
		end
		head = if pick then `PICK FOR SLOT {selected}` else `RECRUITED {mine} / {#CrewConfig.CHARACTERS}`
		rows = rosterRows(list, members, pick)
	elseif not member then
		head = string.upper(tab)
		note = if viewKey then "They are not in your crew yet." elseif empty then `Nobody is in slot {selected} yet.` else `Slot {selected} is still locked.`
	elseif tab == "Work" then
		head, rows = "WORK AT YOUR BASE", workRows(key, members)
		if #rows == 0 then
			note = "No workplaces yet. Buy one at your base, like the Power Press."
		end
	elseif viewKey then
		head = string.upper(tab)
		note = `Put {displayName(key, member)} in a slot first.`
	elseif tab == "Gear" then
		local rule = CrewConfig.GEAR_RULE[key]
		head = if CrewConfig.OWN_WEAPON[key] then "THEIR OWN WEAPON" elseif rule == "Melee" then "MELEE ONLY" elseif rule == "Guns" then "GUNS ONLY" else "ANY WEAPON YOU OWN"
		rows = gearRows(key, members)
	else
		head = "ORDERS"
		orders = { home = selected > CrewConfig.FOLLOWERS, order = CrewConfig.orderOf(member, selected),
			target = if CrewConfig.TARGET_LABEL[member.target] then member.target else "Nearest" }
	end
	local stats = player:FindFirstChild("leaderstats")
	local cash = stats and stats:FindFirstChild("Cash")
	local pos = posOf()
	CrewStreet.refresh({
		tab = tab, cash = if cash and cash:IsA("ValueBase") then tonumber((cash :: any).Value) or 0 else 0,
		head = head, picking = pick, cancel = pick and picking, note = note, rows = rows, orders = orders,
		person = personOf(list, members), slots = slotCards(list, members),
		free = (tonumber(player:GetAttribute("CrewFreeRolls")) or 0) > 0,
	})
end

-------------------------------------------------------------------------------------------------- open / close
-- Q / E, the arrow keys, L1 / R1 on a pad: the one before or the next.
local function moveKey(_, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	if state ~= Enum.UserInputState.Begin or UserInputService:GetFocusedTextBox() then
		return Enum.ContextActionResult.Pass
	end
	local code = input.KeyCode
	move(if code == Enum.KeyCode.Q or code == Enum.KeyCode.Left or code == Enum.KeyCode.ButtonL1 then -1 else 1)
	return Enum.ContextActionResult.Sink
end

local function back(_, state: Enum.UserInputState): Enum.ContextActionResult
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if CrewStreet.asking() then
		CrewStreet.ask(nil)
	elseif picking then
		picking = false
		refreshAll()
	else
		close()
	end
	return Enum.ContextActionResult.Sink
end

close = function()
	if not isOpen then
		return
	end
	isOpen, staged = false, false
	turn += 1
	viewKey, picking = nil, false
	holdStart = nil -- (closed with FIRE held, by an arrest: the next opening fired them, 2026-12-24)
	ContextActionService:UnbindAction("CrewMenuBack")
	ContextActionService:UnbindAction("CrewStageMove")
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(street) then
		GuiService.SelectedObject = nil
	end
	CrewStreet.hide()
	InkWipe.play(function()
		if not isOpen then
			CrewStage.close()
		end
	end)
	Panels.closed("Crew")
end

local function open()
	if isOpen then
		return
	end
	isOpen = true
	turn += 1
	local mine = turn
	Panels.opened("Crew", close, street)
	-- the first slot with a member, else slot 1
	local list, members = slots(), roster()
	selected, viewKey, picking, tab = 1, nil, false, "Roster"
	for slot = 1, CrewConfig.SLOTS do
		if slotOpen(slot) and members[list[slot]] then
			selected = slot
			break
		end
	end
	InkWipe.play(function()
		if not isOpen or turn ~= mine then
			return
		end
		staged = true
		CrewStage.open(CrewStreet.room, goTo, move) -- (before the refresh: it puts the first one on the mark)
		refreshAll()
		CrewStreet.show(selected)
		ContextActionService:BindActionAtPriority("CrewMenuBack", back, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
		ContextActionService:BindActionAtPriority("CrewStageMove", moveKey, false, Enum.ContextActionPriority.High.Value,
			Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1)
	end)
end

-------------------------------------------------------------------------------------------------- wiring
-- FIRE: held for HOLD_TO_FIRE (mouse, touch, or A on a pad); let go early and nothing happens.
local function hold(on: boolean)
	if on then
		holdStart = holdStart or os.clock()
		return
	end
	if holdStart and os.clock() - holdStart < 0.3 then
		report(false, "Hold FIRE to let them go.") -- (now: show() waits for the menu to close)
	end
	holdStart = nil
	CrewStreet.holding(0)
end

-- Fired (2026-12-08 evening, picker "Walks off sulking"): the member waves you off and walks out (CrewStage.dismiss,
-- before the roster changes), and its slot card fades out and back in empty. Refused: it comes back.
local function fireSelected()
	local slot = selected
	local key = slots()[slot]
	if not key or key == "" or viewKey then
		return
	end
	firing = true
	local walked = CrewStage.dismiss()
	local card = CrewStreet.card(slot)
	Transitions.fade(card, 1, 0.3)
	task.spawn(function()
		local ok = manage("fire", key)
		firing = false
		if not ok and walked then
			refreshAll()
		end
		Transitions.fade(card, 0, 0.3)
	end)
end

CrewStreet.bind(street, {
	tab = function(name)
		tab, picking = name, false
		refreshAll()
	end,
	slot = function(slot)
		selected, viewKey, picking = slot, nil, false
		if slotOpen(slot) and not roster()[slots()[slot]] then
			tab = "Roster" -- (nobody there: the roster asks who)
		end
		refreshAll()
	end,
	recruit = openCrate,
	move = move,
	main = function()
		mainAction()
	end,
	star = function()
		manage("hire", viewKey or slots()[selected])
	end,
	swap = function()
		local count = 0
		for _ in roster() do
			count += 1
		end
		if count < 2 then
			report(false, "No one else in your roster yet. Recruit more first.")
			return
		end
		tab, picking = "Roster", true
		refreshAll()
	end,
	hold = hold,
	rename = function()
		ask("rename", true)
	end,
	order = function(name)
		manage("order", slots()[selected], name)
	end,
	target = function(name)
		manage("target", slots()[selected], name)
	end,
	cancel = function()
		picking = false
		refreshAll()
	end,
	ok = function(text)
		local key = slots()[selected]
		local done = if asking == "rename" then manage("rename", key, text) else manage(asking, key)
		if done then
			CrewStreet.ask(nil)
		end
	end,
	no = function()
		CrewStreet.ask(nil)
	end,
	close = function()
		close()
	end,
})

-- The fire hold's fill, and the countdowns (training, a downed member) once a second.
local lastTick = 0
RunService.RenderStepped:Connect(function()
	if not staged then
		return
	end
	if holdStart then
		local t = (os.clock() - holdStart) / HOLD_TO_FIRE
		CrewStreet.holding(math.min(t, 1))
		if t >= 1 then
			hold(false)
			fireSelected()
		end
	end
	if os.clock() - lastTick >= 1 and not firing then
		lastTick = os.clock()
		local counting = (training()) ~= nil
		for slot = 1, CrewConfig.SLOTS do
			counting = counting or player:GetAttribute(`CrewBack{slot}`) ~= nil
		end
		if counting then
			refreshAll()
			if CrewStreet.asking() and asking == "rush" then
				ask("rush", false)
			end
		end
	end
end)

player.AttributeChanged:Connect(function(name)
	if staged and (string.sub(name, 1, 4) == "Crew" or name == "Level" or name == "GachaAllowed" or name == "RecruitsPaid") then
		refreshAll()
	end
end)
task.spawn(function()
	local cash = player:WaitForChild("leaderstats"):WaitForChild("Cash") :: IntValue
	cash.Changed:Connect(function()
		if staged then
			refreshAll()
		end
	end)
end)
player.CharacterRemoving:Connect(close)

-- Crew news (B5: a level from training, kills or a robbery), menu open or not.
player:GetAttributeChangedSignal("CrewNews"):Connect(function()
	local raw = player:GetAttribute("CrewNews")
	if typeof(raw) == "string" then
		for text in string.gmatch(string.match(raw, "^(.*)|%d+$") or raw, "[^\n]+") do -- (B6: one card a line)
			NotificationController.show(text, "CREW")
		end
	end
end)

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

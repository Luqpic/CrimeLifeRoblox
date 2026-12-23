--!strict
-- Cars, the player's side (2026-12-01; developer: "you see your own customised car on a garage (use a placeholder for
-- now) ... you can buy different cars and you can spawn where you want (put your cursor anywhere in the viewport, if
-- it's green it can spawn, if it's red, something is blocking them)"; picked "Cash only", "Near you, one car", OBT's
-- full set).
--   Garage: the car on the painted street (Vehicles.GarageStage) between comic pages (Vehicles.GarageStreet): tabs CARS,
--     PAINT, RIMS, GLOW, UPGRADES, a strip of cards, the stats, SPAWN. Picking a card shows it on the car at once; the
--     server charges and saves (Vehicles.Remotes.Garage).
--   Spawning: a ghost of the car follows the pointer, green where it can park, red (with the reason) where not; a
--     click parks it there (the server re-checks with the same Vehicles.Placement test).
--   Driving: in your own car's DriveSeat, OBT's Chassis runs here on your client (you own the car's physics).
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Vehicles = ReplicatedStorage:WaitForChild("Vehicles")
local Catalog = require(Vehicles:WaitForChild("Catalog"))
local CarEntry = require(Vehicles:WaitForChild("CarEntry"))
local CarLook = require(Vehicles:WaitForChild("CarLook"))
local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX")) :: any
local Economy = require(ReplicatedStorage:WaitForChild("Tycoon"):WaitForChild("Economy"))
local Placement = require(Vehicles:WaitForChild("Placement"))
local Chassis = require(Vehicles:WaitForChild("Chassis"))
local UI = ReplicatedStorage:WaitForChild("UI")
local Panels = require(UI:WaitForChild("Panels"))
local Sounds = require(UI:WaitForChild("Sounds"))
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
local remote = Vehicles:WaitForChild("Remotes"):WaitForChild("Garage") :: RemoteFunction

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local gui = playerGui:WaitForChild("GarageGui") :: ScreenGui
local street = playerGui:WaitForChild("GarageStreetGui") :: ScreenGui
local driveHud = gui:WaitForChild("DriveHud") :: Frame
local placeHud = gui:WaitForChild("PlaceHud") :: Frame

local LIME, GOLD = Color3.fromRGB(183, 240, 58), Color3.fromRGB(255, 190, 46)

type CarMods = { paint: string, paints: { [string]: boolean }, rim: string, rims: { [string]: boolean }, glow: string, glows: { [string]: boolean }, up: { [string]: number } }
type State = { owned: { [string]: boolean }, selected: string?, mods: { [string]: CarMods } }

local function state(): State
	local raw = player:GetAttribute("Garage")
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(raw :: string)
	end)
	local s = if ok and typeof(decoded) == "table" then decoded else {}
	s.owned = s.owned or {}
	s.mods = s.mods or {}
	return s :: State
end

local function cash(): number
	local leaderstats = player:FindFirstChild("leaderstats")
	local c = leaderstats and leaderstats:FindFirstChild("Cash")
	return if c and c:IsA("ValueBase") then (c :: any).Value else 0
end

------------------------------------------------------------------------------------------------- the garage
-- (2026-12-23, "Getaway Comic") What the pages show and what a press does; the pages are Vehicles.GarageStreet, the car on
-- its street Vehicles.GarageStage. In and out through the ink wipe, like the crates.
local GarageStage = require(Vehicles:WaitForChild("GarageStage"))
local GarageStreet = require(Vehicles:WaitForChild("GarageStreet"))
local InkWipe = require(UI:WaitForChild("InkWipe"))
local Icons = require(UI:WaitForChild("Icons")) :: { [string]: string }
local CLASS = require(ReplicatedStorage:WaitForChild("Gacha"):WaitForChild("Config")).COLORS -- the crates' rarity colours

local isOpen = false
local visit = 0 -- bumped on every open: an older wipe does not open a garage left meanwhile
local tab = "CARS"
local viewKey: string? = nil -- the car on show
local preview: string? = nil -- an option picked on the strip (PAINT, RIMS, GLOW, UPGRADES)
local refresh: () -> ()

local OPTIONS: { [string]: any } = {
	PAINT = { kind = "paint", field = "paints", list = Catalog.PAINTS, price = Catalog.PAINT_PRICE, free = "Factory", words = "NEW PAINT" },
	RIMS = { kind = "rim", field = "rims", list = Catalog.RIMS, price = Catalog.RIM_PRICE, free = "Stock", words = "NEW RIMS" },
	GLOW = { kind = "glow", field = "glows", list = Catalog.GLOWS, price = Catalog.GLOW_PRICE, free = "None", words = "NEW UNDERGLOW" },
}

-- The car's look on show: its own, with the picked option on it. (An upgrade has no look: its gain shows on the stats.)
local function modsFor(s: State, key: string): any
	local m = s.mods[key]
	local view: any = {
		paint = if m then m.paint else "Factory",
		rim = if m then m.rim else "Stock",
		glow = if m then m.glow else "None",
		up = if m then m.up else {},
	}
	if preview and OPTIONS[tab] then
		view[OPTIONS[tab].kind] = preview
	end
	return view
end

local answeredAt = 0 -- when the server last answered
local function call(action: string, a: any?, b: any?): boolean
	local ok, reply = pcall(remote.InvokeServer, remote, action, a, b)
	if not ok or typeof(reply) ~= "table" then
		reply = { ok = false, message = "No answer from the server." }
	end
	answeredAt = os.clock()
	if not reply.ok then -- the red error card, bottom right; a success shows on the button, the card and the banner
		Sounds.denied():Play()
		if reply.message == "Not enough cash." then
			NotificationController.notEnoughCash()
		else
			NotificationController.error(reply.message or "Something went wrong. Try again.")
		end
	end
	return reply.ok
end

------------------------------------------------------------------------------------------------- celebrations
-- 2026-12-02 (developer: "Make the purchasing car or upgrade feel more rewarding, right now it just feels like clicking a
-- button. There needs to be a feedback"; picker "Big celebration"): a new car spins once under a camera dolly with a
-- flash of light, confetti, coin rain, a NEW CAR banner and the purchase fanfare; a new part or an upgrade flashes the
-- car in lime, bursts sparks at the stat bar and shows its banner with the level-up sound.
local UiParticles = require(UI:WaitForChild("UiParticles"))
local HouseSounds = require(UI:WaitForChild("SoundIds")) -- (house sounds, 2026-12-09)
local BlasterConstants = require(ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("Constants"))
local PURCHASE_SOUND, UPGRADE_SOUND = HouseSounds.Buy, HouseSounds.Upgrade

local function playSound(id: string, volume: number)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.Parent = workspace.CurrentCamera
	sound:Play()
	sound.Ended:Once(function()
		sound:Destroy()
	end)
end

local function carOnScreen(): Vector2
	local v = workspace.CurrentCamera.ViewportSize
	return Vector2.new(v.X * 0.5, v.Y * 0.45)
end

local function celebrateCar()
	playSound(PURCHASE_SOUND, 0.9)
	GarageStage.flash(GOLD)
	GarageStage.swoop()
	UiParticles.rarityBurst(carOnScreen(), 4, GOLD, 1.1)
	GarageStreet.banner("NEW CAR", "", GOLD) -- (its name stands under it)
end

local function celebrateUpgrade(statName: string?, title: string, subtitle: string)
	playSound(UPGRADE_SOUND, 0.85)
	GarageStage.flash(LIME)
	if statName then
		task.delay(0.25, function() -- after the bar's own fill tween
			if isOpen then
				UiParticles.burst(GarageStreet.statAt(statName), {
					pieces = { "Twinkle" },
					colors = { LIME, Color3.new(1, 1, 1) },
					count = 14,
					speed = { 80, 220 },
					size = { 14, 26 },
					life = { 0.4, 0.8 },
					drag = 2.5,
					spin = 180,
					shrink = true,
				})
			end
		end)
	end
	UiParticles.rarityBurst(carOnScreen(), 2, LIME, 0.8)
	GarageStreet.banner(title, subtitle, LIME)
end

------------------------------------------------------------------------------------------------- what the pages show
-- What the main button does now. `word` = only a state (EQUIPPED), nothing to press.
type Action = { label: string, price: number?, enabled: boolean, word: boolean?, run: (() -> ())? }
local currentAction: Action = { label = "", enabled = false }

local function actionFor(s: State, key: string): Action
	local car, m = Catalog.BY_KEY[key], s.mods[key] :: any
	if not s.owned[key] then
		return { label = "BUY", price = car.price, enabled = cash() >= car.price, run = function()
			if call("buy", key) then
				celebrateCar()
			end
		end }
	end
	local spec, option = OPTIONS[tab], preview
	if option and spec then
		if m and m[spec.kind] == option then
			return { label = "EQUIPPED", enabled = false, word = true }
		end
		if option == spec.free or (m and m[spec.field][option]) then
			return { label = "EQUIP", enabled = true, run = function()
				if call(spec.kind, key, option) then
					Sounds.play("Equip")
				end
			end }
		end
		return { label = "BUY", price = spec.price, enabled = cash() >= spec.price, run = function()
			if call(spec.kind, key, option) then
				celebrateUpgrade(nil, spec.words, string.upper(option))
			end
		end }
	elseif option then
		local level = (m and m.up[option]) or 0
		if level >= Catalog.UPGRADE_LEVELS then
			return { label = "MAXED", enabled = false, word = true }
		end
		local price = Catalog.UPGRADE_PRICE[level + 1]
		return { label = "UPGRADE", price = price, enabled = cash() >= price, run = function()
			if call("upgrade", key, option) then
				local row = ({ Engine = "SPEED", Tyres = "GRIP", Handling = "HANDLING" } :: any)[option]
				celebrateUpgrade(row, "UPGRADED", `{string.upper(option)}  LV {level + 1}`)
			end
		end }
	end
	if s.selected == key then
		return { label = "SELECTED", enabled = false, word = true }
	end
	return { label = "SELECT", enabled = true, run = function()
		if call("select", key) then
			Sounds.play("Equip")
		end
	end }
end

-- A car's colour, by price: a beginner's, run 1, run 2, run 3 (Catalog).
local function classOf(price: number): Color3
	return if price < 10000 then CLASS.Common elseif price <= 100000 then CLASS.Rare elseif price <= 1500000 then CLASS.Epic else CLASS.Legendary
end

-- A paint's card stands off from the car in that paint: lighter behind a dark one, darker behind a light one.
local function behind(paint: Color3): Color3
	local light = 0.299 * paint.R + 0.587 * paint.G + 0.114 * paint.B
	return if light > 0.6 then paint:Lerp(Color3.fromRGB(11, 10, 23), 0.45) else paint:Lerp(Color3.new(1, 1, 1), 0.5)
end

-- The strip's cards for the shown tab: what kind of list, the cards, the chosen one.
local function cardsFor(s: State, key: string): (string, { GarageStreet.Item }, string?)
	local m = s.mods[key] :: any
	local list: { GarageStreet.Item } = {}
	local money = cash()
	local function add(item: any, price: number?, word: string, lit: boolean)
		item.coin = price ~= nil
		item.note = if price then Economy.short(price) else word
		item.lit = if not price then lit elseif money < price then false else nil
		table.insert(list, item)
	end
	if tab == "CARS" then
		for _, car in Catalog.CARS do
			local mine = s.selected == car.key
			add({ id = car.key, car = car.key, mods = s.mods[car.key], color = classOf(car.price) },
				if s.owned[car.key] then nil else car.price, if mine then "SELECTED" else "OWNED", mine)
		end
		return "CARS", list, key
	elseif tab == "UPGRADES" then
		for _, stat in Catalog.UPGRADES do
			local level = (m and m.up[stat]) or 0
			local colors = { CLASS.Common, CLASS.Rare, CLASS.Epic, CLASS.Legendary }
			add({ id = stat, title = string.upper(stat), image = Icons[stat], level = `{level}/{Catalog.UPGRADE_LEVELS}`, color = colors[level + 1] or CLASS.Legendary },
				Catalog.UPGRADE_PRICE[level + 1], "MAXED", true)
		end
		return "UPGRADES", list, preview
	end
	local spec = OPTIONS[tab]
	local rims, template = Vehicles:FindFirstChild("Rims"), Vehicles.Cars:FindFirstChild(key)
	for _, option in spec.list do
		local item: any = { id = option, title = string.upper(option) }
		if tab == "RIMS" then
			-- the wheel itself, face on (2026-12-10, the rim pack; Stock = the car's own style)
			local style = if option == spec.free then template and template:GetAttribute("RimStyle") else option
			item.rim = rims and style and rims:FindFirstChild(style)
			item.color = if option == spec.free then CLASS.Common else CLASS.Rare
		else
			item.car = key
			item.mods = { paint = if m then m.paint else "Factory", rim = if m then m.rim else "Stock", glow = "None" }
			item.mods[spec.kind] = option
			item.color = if tab == "PAINT" then behind(Catalog.PAINT_COLOR[option]) else Catalog.GLOW_COLOR[option] or CLASS.Common
		end
		local on = m ~= nil and m[spec.kind] == option
		local yours = on or option == spec.free or (m and m[spec.field][option])
		add(item, if yours then nil else spec.price, if on then "EQUIPPED" else "OWNED", on)
	end
	return tab .. key, list, modsFor(s, key)[spec.kind]
end

local STATS = { SPEED = { "TopSpeed", 125, "%d" }, ACCEL = { "Torque", 60, "%d" }, GRIP = { "Grip", 1.9, "%.1f" }, HANDLING = { "SteerAngle", 40, "%d" } }

refresh = function()
	if not isOpen then
		return
	end
	local s = state()
	viewKey = viewKey or s.selected or Catalog.CARS[1].key
	local key = viewKey :: string
	local car = Catalog.BY_KEY[key]
	local mods = modsFor(s, key)
	local now, better = Catalog.tune(key, mods.up), nil :: { [string]: number }?
	if tab == "UPGRADES" and preview and (mods.up[preview] or 0) < Catalog.UPGRADE_LEVELS then
		local up = table.clone(mods.up)
		up[preview] = (up[preview] or 0) + 1
		better = Catalog.tune(key, up)
	end
	local stats = {}
	for name, spec in STATS do
		local field, full, form = spec[1] :: string, spec[2] :: number, spec[3] :: string
		local value = if form == "%d" then math.floor(now[field]) else now[field]
		local text = string.format(form, value)
		local gain = if better and better[field] > now[field] then better[field] else nil
		if gain then
			text ..= ` <font color="#B7F03A">+{string.format(form, if form == "%d" then math.floor(gain) - value else gain - value)}</font>`
		end
		stats[name] = { share = now[field] / full, gain = if gain then gain / full else nil, text = text }
	end
	local owned, parts = 0, 0
	for _, c in Catalog.CARS do
		owned += if s.owned[c.key] then 1 else 0
	end
	for _, stat in Catalog.UPGRADES do
		parts += mods.up[stat] or 0
	end
	currentAction = actionFor(s, key)
	local selected = s.selected
	GarageStreet.refresh({
		cash = cash(), tab = tab, tabs = s.owned[key] == true,
		name = string.upper(car.name), blurb = car.blurb, color = classOf(car.price):Lerp(Color3.fromRGB(11, 10, 23), 0.35),
		stats = stats,
		action = { label = currentAction.label, price = if currentAction.price then Economy.short(currentAction.price) else nil, enabled = currentAction.enabled, word = currentAction.word == true },
		-- SPAWN brings your selected car: named when another one is on show
		spawn = if not (selected and s.owned[selected]) then nil elseif selected == key then "" else string.upper(Catalog.BY_KEY[selected].name),
		cars = { owned, #Catalog.CARS }, parts = { parts, #Catalog.UPGRADES * Catalog.UPGRADE_LEVELS },
	})
	GarageStreet.items(cardsFor(s, key))
	GarageStage.show(key, mods)
end

-- `after` runs once the ink hides the screen and the camera is back in the city.
local function close(after: (() -> ())?)
	if not isOpen then
		return
	end
	isOpen = false
	preview = nil
	GarageStreet.hide()
	InkWipe.play(function()
		if isOpen then
			return
		end
		GarageStage.close()
		if after then
			after()
		end
	end)
	Panels.closed("Garage")
end

local function open()
	if isOpen then
		return
	end
	isOpen = true
	visit += 1
	local mine = visit
	Panels.opened("Garage", close, street)
	InkWipe.play(function()
		if not isOpen or visit ~= mine then
			return
		end
		GarageStage.open()
		refresh()
		GarageStreet.show()
	end)
end

local asking = false -- a press waits for the server
local function act()
	local action = currentAction
	if asking or action.word then
		return
	end
	if action.enabled and action.run then
		asking = true
		task.spawn(function()
			local ok, err = pcall(action.run :: () -> ())
			asking = false
			refresh()
			if not ok then
				warn(`Garage: {err}`)
			end
		end)
	else
		Sounds.denied():Play()
		NotificationController.notEnoughCash((action.price or 0) - cash())
	end
end

player:GetAttributeChangedSignal("Garage"):Connect(function()
	refresh()
end)
task.spawn(function() -- a tycoon earns while you look: the chip and what you can pay for follow
	local leaderstats = player:WaitForChild("leaderstats", 30)
	local value = leaderstats and leaderstats:WaitForChild("Cash", 30)
	if value and value:IsA("ValueBase") then
		(value :: any).Changed:Connect(function()
			refresh()
		end)
	end
end)

------------------------------------------------------------------------------------------------- spawning
local placing = false
local ghost: Model? = nil
local highlight: Highlight? = nil
local yawOffset = 0
local lastCheck: { ok: boolean, at: Vector3?, yaw: number, why: string? } = { ok = false, yaw = 0 }
local GREEN, RED = Color3.fromRGB(90, 255, 120), Color3.fromRGB(255, 70, 70)

local function ownCar(): Model?
	local cars = workspace:FindFirstChild("PlayerCars")
	if not cars then
		return nil
	end
	for _, c in cars:GetChildren() do
		if c:GetAttribute("Owner") == player.UserId then
			return c :: Model
		end
	end
	return nil
end

local function stopPlacing()
	placing = false
	placeHud.Visible = false
	RunService:UnbindFromRenderStep("CarPlacement")
	ContextActionService:UnbindAction("CarPlaceRotate")
	if ghost then
		ghost:Destroy()
	end
	ghost, highlight = nil, nil
end

local function placementStep()
	local s = state()
	local key = s.selected
	local rootPart = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (key and ghost and rootPart) then
		return
	end
	local camera = workspace.CurrentCamera
	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = { ghost :: Model }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	-- 2026-12-03: through what a car passes through too (the roads' invisible light slabs 12 studs up, tree canopies,
	-- zones): the cursor stopped on them and the ground test under that point found nothing
	params.RespectCanCollide = true
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	local look = camera.CFrame.LookVector
	local yaw = math.atan2(look.X, look.Z) + yawOffset
	if not hit then
		lastCheck = { ok = false, yaw = yaw, why = "Point at the ground" }
		(placeHud:FindFirstChild("Title") :: TextLabel).Text = "POINT AT THE GROUND";
		(placeHud:FindFirstChild("Title") :: TextLabel).TextColor3 = RED
		return
	end
	local ok, pivot, why = Placement.check(key, hit.Position, yaw, rootPart.Position, { ghost :: Model }, ownCar())
	if pivot then
		(ghost :: Model):PivotTo(pivot)
	end
	lastCheck = { ok = ok, at = hit.Position, yaw = yaw, why = why }
	if highlight then
		highlight.FillColor = if ok then GREEN else RED
		highlight.OutlineColor = if ok then GREEN else RED
	end
	local title = placeHud:FindFirstChild("Title") :: TextLabel
	title.Text = if ok then "CLICK TO PARK YOUR CAR" else string.upper(why or "Blocked")
	title.TextColor3 = if ok then LIME else RED
end

local function startPlacing()
	local s = state()
	local key = s.selected
	local template = key and Vehicles.Cars:FindFirstChild(key) :: Model?
	if not (key and template) then
		return
	end
	stopPlacing()
	placing = true
	yawOffset = 0
	local g = template:Clone()
	CarLook.apply(g, key, s.mods[key])
	for _, p in g:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p.CastShadow = false
			if p.Transparency < 1 then
				p.Transparency = 0.35
			end
		end
	end
	local h = Instance.new("Highlight")
	h.FillTransparency = 0.2 -- strong enough that green or red reads over any paint
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = g
	g.Name = "CarGhost"
	g.Parent = workspace.CurrentCamera
	ghost, highlight = g, h
	placeHud.Visible = true
	for _, name in { "Rotate", "Cancel" } do -- the keys R and Q on the buttons (a phone has none)
		(placeHud :: any)[name].Key.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	end
	RunService:BindToRenderStep("CarPlacement", Enum.RenderPriority.Last.Value, placementStep)
	ContextActionService:BindAction("CarPlaceRotate", function(_, inputState)
		if inputState == Enum.UserInputState.Begin then
			yawOffset += math.rad(45)
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.R)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if placing then
		-- 2026-12-01 (developer: "When I right click, while trying to spawn the car, it disappeared"): right mouse turns
		-- the camera as everywhere else; Q, the pad's B or the CANCEL button end placing
		if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB then
			stopPlacing()
			return
		end
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			placementStep()
			if lastCheck.ok and lastCheck.at then
				local at, yaw = lastCheck.at, lastCheck.yaw
				stopPlacing()
				task.spawn(function()
					local ok, reply = pcall(remote.InvokeServer, remote, "spawn", at, yaw)
					if not (ok and typeof(reply) == "table" and reply.ok) then
						Sounds.denied():Play()
						NotificationController.error(if ok and typeof(reply) == "table" and reply.message then reply.message else "Couldn't park it there.", "CAN'T PARK")
					else
						Sounds.click():Play()
					end
				end)
			else
				Sounds.denied():Play()
			end
		end
		return
	end
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.G then
		if isOpen then
			close()
		else
			open()
		end
	end
end)

GarageStreet.bind(street, {
	tab = function(name)
		if tab ~= name then
			tab, preview = name, nil
			refresh()
		end
	end,
	pick = function(id)
		if tab == "CARS" then
			viewKey = id
		else
			preview = id
		end
		refresh()
	end,
	act = act,
	spawn = function()
		-- (BUY turns into EQUIPPED and SPAWN grows under it: the second press of a double click does not leave the garage)
		if not asking and os.clock() - answeredAt > 0.6 then
			close(startPlacing)
		end
	end,
	close = function()
		close()
	end,
})

-- the placing bar's own buttons (2026-12-01): phones have no R or Q, and a mouse no longer cancels with right click
local rotateButton = placeHud:FindFirstChild("Rotate") :: GuiButton?
local cancelButton = placeHud:FindFirstChild("Cancel") :: GuiButton?
if rotateButton then
	Sounds.bind(rotateButton)
	rotateButton.Activated:Connect(function()
		if placing then
			yawOffset += math.rad(45)
		end
	end)
end
if cancelButton then
	Sounds.bind(cancelButton)
	cancelButton.Activated:Connect(function()
		if placing then
			stopPlacing()
		end
	end)
end

-- the HUD's GARAGE button (on touch it sits in the MENU tray)
task.spawn(function()
	local button = require(UI:WaitForChild("HudLayout")).button("garageButton") :: GuiButton
	button.Activated:Connect(function()
		if isOpen then
			close()
		else
			open()
		end
	end)
end)

------------------------------------------------------------------------------------------------- driving
-- (2026-12-04, developer: Criminal Life's driving; pickers "Handling feel", "Space drift, Shift boost, F out", "Nitro bar
-- that refills"). Keys, above every other binding while you sit in a car (Space no longer gets the driver out):
--   SPACE / pad X / DRIFT    the handbrake drift (Chassis: the rear lets go, the tail swings out, it counter-steers)
--   SHIFT / pad R1 / BOOST   boost while the nitro lasts: NITRO_MAX s of it, full again NITRO_REFILL s after
--   F / pad B / OUT          out of any car seat (the jump button on phones still works too)
--   H / pad DPadUp           horn (VehicleService plays it on the car for everyone)
--   S / pad L2               brake, then reverse (the VehicleSeat's throttle)
--   X / pad Y / RESET        (2026-12-11) back on its wheels where it stands, or where it last drove upright
--                            (VehicleService's reset: a fade out and in, 4 s apart)
local VehicleFX = require(Vehicles:WaitForChild("VehicleFX"))
local CarState = Vehicles:WaitForChild("Remotes"):WaitForChild("CarState") :: RemoteEvent
local driving: { car: Model, sim: any, seat: VehicleSeat }? = nil
local drift, boostHeld, boosting, sentBoost = false, false, false, false
local NITRO_MAX, NITRO_REFILL, NITRO_RESTART = 4, 8, 0.5 -- s of boost; s to refill from empty; s it needs after running dry
local nitro, nitroDry = NITRO_MAX, false
local fovBase: number? = nil
local PRIORITY = Enum.ContextActionPriority.High.Value

local function seatedHumanoid(): Humanoid?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Parent
	return if car and car:IsA("Model") and car:FindFirstChild("Chassis") then humanoid else nil
end
local function getOut()
	local humanoid = seatedHumanoid()
	if not humanoid then
		return
	end
	if Catalog.hopReady() then -- (2026-12-11: the climb out over the side, SeatHop; see "hop in, climb out")
		local exit = Vehicles:WaitForChild("Remotes"):WaitForChild("Exit") :: RemoteEvent
		exit:FireServer()
		return
	end
	humanoid.Sit = false
	humanoid.Jump = true
end
ContextActionService:BindActionAtPriority("CarDrift", function(_, inputState)
	if not driving then
		drift = false
		-- a passenger's jump (SPACE, ButtonX) climbs out too, as F does
		if inputState == Enum.UserInputState.Begin and seatedHumanoid() and Catalog.hopReady() then
			getOut()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end
	drift = inputState == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Sink
end, false, PRIORITY, Enum.KeyCode.Space, Enum.KeyCode.ButtonX)
ContextActionService:BindActionAtPriority("CarBoost", function(_, inputState)
	if not driving then
		boostHeld = false
		return Enum.ContextActionResult.Pass
	end
	boostHeld = inputState == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Sink
end, false, PRIORITY, Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonR1)
ContextActionService:BindActionAtPriority("CarOut", function(_, inputState)
	if not seatedHumanoid() then
		return Enum.ContextActionResult.Pass
	end
	if inputState == Enum.UserInputState.Begin then
		getOut()
	end
	return Enum.ContextActionResult.Sink
end, false, PRIORITY, Enum.KeyCode.F, Enum.KeyCode.ButtonB)
ContextActionService:BindActionAtPriority("CarHorn", function(_, inputState)
	if not driving then
		return Enum.ContextActionResult.Pass
	end
	if inputState == Enum.UserInputState.Begin or inputState == Enum.UserInputState.End then
		CarState:FireServer("horn", inputState == Enum.UserInputState.Begin)
	end
	return Enum.ContextActionResult.Sink
end, false, PRIORITY, Enum.KeyCode.H, Enum.KeyCode.DPadUp)
local function resetCar()
	if driving then
		CarState:FireServer("reset", true)
	end
end
ContextActionService:BindActionAtPriority("CarReset", function(_, inputState)
	if not driving then
		return Enum.ContextActionResult.Pass
	end
	if inputState == Enum.UserInputState.Begin then
		resetCar()
	end
	return Enum.ContextActionResult.Sink
end, false, PRIORITY, Enum.KeyCode.X, Enum.KeyCode.ButtonY)

-- Phones and tablets: GarageGui.DriveTouch (BOOST and DRIFT held, OUT tapped), shown while you sit in a car; the
-- drive HUD moves to the top, left of the wanted stars, and drops the key hint.
local driveTouch = gui:WaitForChild("DriveTouch") :: Frame
local function holdButton(button: GuiButton, set: (boolean) -> ())
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			set(true)
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			set(false)
		end
	end)
end
holdButton(driveTouch:WaitForChild("Drift") :: GuiButton, function(on)
	drift = on and driving ~= nil
end)
holdButton(driveTouch:WaitForChild("Boost") :: GuiButton, function(on)
	boostHeld = on and driving ~= nil
end);
(driveTouch:WaitForChild("Out") :: GuiButton).Activated:Connect(getOut);
(driveTouch:WaitForChild("Reset") :: GuiButton).Activated:Connect(resetCar)
local HUD_PC = { anchor = driveHud.AnchorPoint, position = driveHud.Position, size = driveHud.Size }
-- Centre from the screen's bottom right corner and size, at full size (UI_SMALL_SCREEN_SCALE on a phone, as the gun's
-- buttons: TouchInputController.IN_CAR, which these fit round). The corner is the fire button's (2026-12-22: BOOST and
-- RESET covered it). OUT and RESET, seldom pressed, sit between the drive HUD and the minimap.
local HELD = { Boost = { Vector2.new(-247, -80), 117 }, Drift = { Vector2.new(-237, -200), 103 } }
local function placeTouch()
	local small = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) < BlasterConstants.UI_SMALL_SCREEN_THRESHOLD
	local k = if small then BlasterConstants.UI_SMALL_SCREEN_SCALE else 1
	driveTouch.AnchorPoint, driveTouch.Position, driveTouch.Size = Vector2.zero, UDim2.new(), UDim2.fromScale(1, 1)
	for name, at in HELD do
		local button = driveTouch:WaitForChild(name) :: GuiObject
		button.Position, button.Size = UDim2.new(1, at[1].X * k, 1, at[1].Y * k), UDim2.fromOffset(at[2] * k, at[2] * k)
	end
	for i, name in { "Out", "Reset" } do
		local button = driveTouch:WaitForChild(name) :: GuiObject
		button.Position, button.Size = UDim2.new(0.5, 181, 0, 34 + (i - 1) * 54), UDim2.fromOffset(50, 50)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeTouch)
placeTouch()
local kept: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function layoutTouch()
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local seated = seatedHumanoid() ~= nil
	driveTouch.Visible = touch and seated;
	-- no jump and no roll in a car (their buttons are under the fire button), and the drive HUD is where the XP bar is
	local touchFrame = playerGui:FindFirstChild("TouchGui") and playerGui.TouchGui:FindFirstChild("TouchControlFrame")
	for _, other in {
		touchFrame and touchFrame:FindFirstChild("JumpButton") or false,
		next(ContextActionService:GetBoundActionInfo("MovementRoll")) and ContextActionService:GetButton("MovementRoll") or false,
		playerGui:FindFirstChild("LevelingGui") and playerGui.LevelingGui:FindFirstChild("LevelingBar") or false,
	} do
		if other then
			local button = other :: GuiObject
			button.Visible = not (touch and seated)
			if not kept[button] then -- (Roblox shows JUMP again whenever jumping is allowed again: standing up from a crouch)
				kept[button] = true
				button:GetPropertyChangedSignal("Visible"):Connect(function()
					if button.Visible and driveTouch.Visible then
						button.Visible = false
					end
				end)
			end
		end
	end
	(driveTouch:WaitForChild("Boost") :: GuiObject).Visible = driving ~= nil;
	(driveTouch:WaitForChild("Drift") :: GuiObject).Visible = driving ~= nil;
	(driveTouch:WaitForChild("Reset") :: GuiObject).Visible = driving ~= nil;
	(driveHud:WaitForChild("Hint") :: GuiObject).Visible = not touch
	driveHud.AnchorPoint = if touch then Vector2.new(1, 0) else HUD_PC.anchor
	driveHud.Position = if touch then UDim2.new(0.5, 150, 0, 6) else HUD_PC.position
	driveHud.Size = if touch then UDim2.fromOffset(220, 98) else HUD_PC.size -- (wider on PC for the key hint, 2026-12-22)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layoutTouch)

-- Car health (2026-12-02, developer: "create a health bar in side of the car HUD"): the DriveHud's bar follows the
-- car's Health / MaxHealth (ServerScriptService.Vehicles.CarHealth): lime, gold under 60 %, red under 30 %, and the
-- row pops on each hit.
local RED = Color3.fromRGB(240, 70, 60)
local healthRow = driveHud:WaitForChild("Health") :: Frame
local healthFill = healthRow:WaitForChild("Track"):WaitForChild("Fill") :: Frame
local healthValue = healthRow:WaitForChild("Value") :: TextLabel
local healthPop = healthRow:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
healthPop.Parent = healthRow
local healthConn: RBXScriptConnection? = nil
local function showHealth(car: Model?)
	if healthConn then
		healthConn:Disconnect()
		healthConn = nil
	end
	if not car then
		return
	end
	local shown = -1
	local function update()
		local max = car:GetAttribute("MaxHealth") or Catalog.CAR_HEALTH
		local health = math.clamp(car:GetAttribute("Health") or max, 0, max)
		local share = health / math.max(max, 1)
		TweenService:Create(healthFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(share, 1) }):Play()
		healthFill.BackgroundColor3 = if share > 0.6 then LIME elseif share > 0.3 then GOLD else RED
		healthValue.Text = tostring(math.ceil(health))
		if shown >= 0 and health < shown then
			healthPop.Scale = 1.12
			TweenService:Create(healthPop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
		shown = health
	end
	healthConn = car:GetAttributeChangedSignal("Health"):Connect(update)
	update()
end

-- the nitro row: the bar empties while boosting and refills off it; blue, grey while it has run dry
local nitroRow = driveHud:WaitForChild("Nitro") :: Frame
local nitroFill = nitroRow:WaitForChild("Track"):WaitForChild("Fill") :: Frame
local nitroValue = nitroRow:WaitForChild("Value") :: TextLabel
local NITRO_BLUE, NITRO_DRY = Color3.fromRGB(70, 170, 255), Color3.fromRGB(120, 130, 150)

local function stopDriving()
	local d = driving
	driving = nil
	driveHud.Visible = false
	showHealth(nil)
	drift, boostHeld, boosting = false, false, false
	if sentBoost then
		sentBoost = false
		CarState:FireServer("boost", false)
		AnimeFX.speedLines(false)
	end
	if fovBase then
		TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.4), { FieldOfView = fovBase }):Play()
		fovBase = nil
	end
	layoutTouch()
	if not d then
		return
	end
	if d.car:GetAttribute("Wrecked") then -- blown up (CarHealth): nothing left to hold up
		d.sim:destroy()
		return
	end
	-- keep holding it until the server parks it (an unanchored car with no spring forces would drop on its belly)
	task.spawn(function()
		local t = 0
		local chassis = d.car:FindFirstChild("Chassis") :: BasePart?
		while chassis and chassis.Parent and not chassis.Anchored and t < 8 and not driving do
			local dt = RunService.Heartbeat:Wait()
			t += dt
			d.sim:step(dt, 0, 0, true, false)
		end
		d.sim:destroy()
	end)
end

-- (2026-12-05) Through people while it moves, solid to them when slow: the switch CarCrash.fastGroup makes on the
-- server, made here at once on the car you drive (your machine simulates it).
-- (2026-12-11: never solid round a person inside it, Placement.carGroup, the server's rule too)
local function fastGroup(chassis: BasePart)
	local want = Placement.carGroup(chassis, os.clock())
	if chassis.CollisionGroup ~= want then
		chassis.CollisionGroup = want
	end
end

local stepLoose: ((dt: number) -> ())? = nil
-- (2026-12-11) before the physics step, as OBT's driver does: on Heartbeat (after it) the seat's input of this frame
-- reached the car a frame late
RunService.PreSimulation:Connect(function(dt)
	if stepLoose then
		stepLoose(dt)
	end
	local d = driving
	if not d then
		return
	end
	if not d.car.Parent or d.seat.Occupant == nil then
		stopDriving()
		return
	end
	local chassis = d.car:FindFirstChild("Chassis") :: BasePart?
	if chassis then
		fastGroup(chassis)
	end
	local throttle = d.seat.ThrottleFloat
	if nitro <= 0 then
		nitroDry = true
	elseif nitroDry and nitro >= NITRO_RESTART then
		nitroDry = false
	end
	boosting = boostHeld and throttle > 0 and not nitroDry
	nitro = math.clamp(nitro + (if boosting then -dt else dt * NITRO_MAX / NITRO_REFILL), 0, NITRO_MAX)
	d.sim:step(dt, throttle, d.seat.SteerFloat, drift, boosting)
	if boosting ~= sentBoost then
		sentBoost = boosting
		CarState:FireServer("boost", boosting)
		AnimeFX.speedLines(boosting) -- (2026-12-22, picker "Cartoon jets + burst": speed lines on your own screen)
	end
end)

-- Every car near the camera (yours, other players', the police's): engine, tyre and boost effects (VehicleFX), and the
-- wheels posed from fresh rays for the ones someone else drives (they stood still on other screens before).
local VIEW = 150
local PROBE_EVERY = 1 / 20
local CAR_TAGS = { "PlayerCar", "NpcCar" }
type Watched = { fx: any, sim: any, probeT: number, parked: boolean?, stepped: boolean? }
local watched: { [Model]: Watched } = {}
-- (2026-12-05) An NPC car knocked loose near you is simulated on your machine (CarDriver.handTo, attribute PhysicsBy):
-- its suspension is stepped here, as the server does for one nobody drives near, so it rolls on its wheels instead of
-- dropping on its belly. From the hit on (CarCrashClient lets its movers go here at once): waiting for the server's
-- Loose left it on its belly for a second and its springs then threw it 6 studs up (measured).
stepLoose = function(dt: number)
	for car, w in watched do
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		local align = chassis and chassis:FindFirstChild("DriveAlign") :: AlignPosition?
		w.stepped = chassis ~= nil and not chassis.Anchored and car:GetAttribute("PhysicsBy") == player.UserId
			and (car:GetAttribute("Loose") == true or (align ~= nil and not align.Enabled)) and not car:GetAttribute("Wrecked")
		if w.stepped then
			w.sim.freeRoll = true -- (rolls and slides when pushed: Chassis)
			w.sim:step(dt, 0, 0, false, false)
		end
	end
end
local scanT = 0
-- (2026-12-11) the driver's hands on the wheel (VehicleService's SteerLeft / SteerRight IKControls), on for the cars this
-- screen watches and off for the rest, and off while the driver holds a Tool (both on while reversing too, since the
-- look-back went: "The OBT way", 2026-12-11 later)
local function handsOn(car: Model, on: boolean)
	local seat = car:FindFirstChild("DriveSeat") :: VehicleSeat?
	local humanoid = seat and seat.Occupant
	if not humanoid then
		return
	end
	local character = humanoid.Parent
	-- (2026-12-19) and off while the driver's door is open: the arm reaches out for it (VehicleClient front doors)
	-- (2026-12-22) with a gun out at the wheel the right hand steers alone, the left one holds it (DriveByClient)
	local gun = character ~= nil and character:GetAttribute("CarGun") == true
	local free = on and character ~= nil and (gun or character:FindFirstChildOfClass("Tool") == nil) and not car:GetAttribute("DoorL")
	for _, n in { "SteerLeft", "SteerRight" } do
		local ik = humanoid:FindFirstChild(n) :: IKControl?
		local want = free and not (gun and n == "SteerLeft")
		if ik and ik.Enabled ~= want then
			ik.Enabled = want
		end
	end
end
local function unwatch(car: Model)
	local w = watched[car]
	watched[car] = nil
	if w then
		w.fx:destroy()
		w.sim:destroy()
	end
	handsOn(car, false)
end
local function scan()
	local at = workspace.CurrentCamera.CFrame.Position
	local near: { [Model]: boolean } = {}
	for _, tag in CAR_TAGS do
		for _, car in CollectionService:GetTagged(tag) do
			local chassis = car:IsA("Model") and car:FindFirstChild("Chassis")
			if chassis and chassis:IsA("BasePart") and car:IsDescendantOf(workspace) and not car:GetAttribute("Wrecked")
				and (chassis.Position - at).Magnitude < VIEW then
				near[car] = true
			end
		end
	end
	for car in watched do
		if not near[car] then
			unwatch(car)
		end
	end
	for car in near do
		local chassis = car:FindFirstChild("Chassis")
		if not watched[car] and chassis and chassis:FindFirstChild("Force") and chassis:FindFirstChild("Turn") then
			local ok, fx, sim = pcall(function()
				return VehicleFX.new(car), Chassis.new(car)
			end)
			if ok then
				watched[car] = { fx = fx, sim = sim, probeT = 0 }
			end
		end
	end
	for car in watched do
		handsOn(car, true)
	end
end

-- (2026-12-11) The reset's fade (VehicleService: attribute Fading while it goes, FadeInAt, server time, as it comes
-- back): every part of the car turns see-through over FADE s and back.
local FADE = 0.35
local function fade(car: Model, w: any)
	local alpha = 0
	if car:GetAttribute("Fading") then
		w.fadeFrom = w.fadeFrom or os.clock()
		alpha = math.clamp((os.clock() - w.fadeFrom) / FADE, 0, 1)
	else
		w.fadeFrom = nil
		local back = car:GetAttribute("FadeInAt")
		if typeof(back) == "number" then
			alpha = 1 - math.clamp((workspace:GetServerTimeNow() - back) / FADE, 0, 1)
		end
	end
	if alpha == (w.alpha or 0) then
		return
	end
	w.alpha = alpha
	w.fadeParts = w.fadeParts or (function()
		local list = {}
		for _, p in car:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(list, p)
			end
		end
		return list
	end)()
	for _, p in w.fadeParts do
		p.LocalTransparencyModifier = alpha
	end
end

local poseDriver: (dt: number, d: any) -> () -- (the seated clips' weights, below)
RunService.RenderStepped:Connect(function(dt)
	local d = driving
	if d then
		d.sim:pose(dt)
		poseDriver(dt, d);
		(driveHud:FindFirstChild("Speed") :: TextLabel).Text = tostring(math.floor(math.abs(d.sim.speed or 0)))
		nitroFill.Size = UDim2.fromScale(nitro / NITRO_MAX, 1)
		nitroFill.BackgroundColor3 = if nitroDry then NITRO_DRY else NITRO_BLUE
		nitroValue.Text = string.format("%.1f", nitro)
		-- speed feel: a wider view with speed and boost
		local camera = workspace.CurrentCamera
		fovBase = fovBase or camera.FieldOfView
		local frac = math.clamp(math.abs(d.sim.speed or 0) / math.max(d.sim.top or 80, 1), 0, 1)
		local fov = (fovBase :: number) + frac * 10 + (if boosting then 8 else 0)
		camera.FieldOfView += (fov - camera.FieldOfView) * math.min(dt * 5, 1)
	end
	scanT -= dt
	if scanT <= 0 then
		scanT = 0.25
		scan()
	end
	for car, w in watched do
		if not car.Parent or car:GetAttribute("Wrecked") then
			unwatch(car)
			continue
		end
		local chassis = car:FindFirstChild("Chassis") :: BasePart?
		if not chassis then
			continue
		end
		fade(car, w)
		if d and d.car == car then
			local sim = d.sim
			w.fx:update({
				slip = sim.slip or 0, hardBrake = sim.hardBrake, boost = boosting, speed = math.abs(sim.speed or 0), rpm = sim.rpm,
				driven = true, grounded = (sim.grounded or 0) >= 2,
			})
			continue
		end
		-- a parked car is anchored and still: its wheels posed and its effects off once, then skipped
		if chassis.Anchored then
			if car:GetAttribute("Siren") then
				w.fx:update({ slip = 0, speed = 0, driven = false }) -- (a parked police car keeps flashing)
			end
			if not w.parked then
				w.parked = true
				w.sim:observe(PROBE_EVERY)
				w.sim:pose(0)
				w.fx:update({ slip = 0, speed = 0, driven = false })
			end
			continue
		end
		w.parked = false
		w.probeT -= dt
		if w.probeT <= 0 and not w.stepped then
			w.probeT = PROBE_EVERY
			w.sim:observe(PROBE_EVERY)
		end
		w.sim:pose(dt)
		local v = chassis.AssemblyLinearVelocity
		local speed = math.abs(w.sim.speed or 0)
		local s = speed / math.max(w.sim.top or 80, 1) * 5
		local seat = car:FindFirstChild("DriveSeat") :: VehicleSeat?
		w.fx:update({
			slip = math.abs(v:Dot(chassis.CFrame.RightVector)),
			boost = car:GetAttribute("Boost") == true,
			speed = speed,
			rpm = 0.25 + (s - math.floor(s)) * 0.75,
			driven = (seat ~= nil and seat.Occupant ~= nil) or car:GetAttribute("Driven") == true,
			grounded = (w.sim.grounded or 0) >= 2,
		})
	end
end)

------------------------------------------------------------------------------------------------- getting in
-- (2026-12-01, developer: "there's no prompt to get in and drive") The seat prompts VehicleService puts on every car:
-- Drive shows to the car's owner only, Ride to everyone else; a taken seat's prompt hides, and all of them hide while
-- you sit anywhere. (The server checks every press: this only keeps the screen honest.)
local carsFolder = workspace:WaitForChild("PlayerCars")
local seatPromptList: { [ProximityPrompt]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function refreshPrompt(prompt: ProximityPrompt)
	local seat = prompt.Parent
	local car = seat and seat.Parent
	if not (car and seat and seat:IsA("BasePart")) then
		return
	end
	local mine = Catalog.driverOf(car) == player.UserId -- (or stolen: Carjack)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seated = humanoid ~= nil and humanoid.SeatPart ~= nil
	prompt.Enabled = (prompt:GetAttribute("Drive") == true) == mine and not seated and (seat :: any).Occupant == nil
		and seat:GetAttribute("HopBy") == nil -- (2026-12-11: someone hopping in, SeatHop)
end
-- The carjack's Steal prompt on a traffic or police car's driver seat (2026-12-21 night, ServerScriptService.Vehicles.
-- Carjack): shown while the server keeps it Open (the car near standing still) and you are on foot.
local jackPromptList: { [ProximityPrompt]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function refreshJackPrompt(prompt: ProximityPrompt)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	prompt.Enabled = prompt:GetAttribute("Open") == true and humanoid ~= nil and humanoid.SeatPart == nil
end
local function trackJackPrompt(d: Instance)
	if d:IsA("ProximityPrompt") and d.Name == "CarjackPrompt" and not jackPromptList[d] then
		jackPromptList[d] = true
		d:GetAttributeChangedSignal("Open"):Connect(function()
			refreshJackPrompt(d)
		end)
		refreshJackPrompt(d)
	end
end
for _, name in { "Traffic", "PoliceCars" } do
	task.spawn(function()
		local f = workspace:WaitForChild(name, 30)
		if f then
			for _, d in f:GetDescendants() do
				trackJackPrompt(d)
			end
			f.DescendantAdded:Connect(trackJackPrompt)
		end
	end)
end
local function refreshSeatPrompts()
	for prompt in seatPromptList do
		if prompt.Parent then
			refreshPrompt(prompt)
		end
	end
	for prompt in jackPromptList do
		if prompt.Parent then
			refreshJackPrompt(prompt)
		end
	end
end
local function trackPrompt(d: Instance)
	if d:IsA("ProximityPrompt") and d.Name == "SeatPrompt" and not seatPromptList[d] then
		seatPromptList[d] = true
		local seat = d.Parent
		if seat and seat:IsA("BasePart") then
			seat:GetPropertyChangedSignal("Occupant"):Connect(function()
				refreshPrompt(d)
			end)
			seat:GetAttributeChangedSignal("HopBy"):Connect(function()
				refreshPrompt(d)
			end)
		end
		refreshPrompt(d)
	end
end
for _, d in carsFolder:GetDescendants() do
	trackPrompt(d)
end
carsFolder.DescendantAdded:Connect(trackPrompt)

------------------------------------------------------------------------------------------------- hop in, climb out
-- (2026-12-11, developer: "Driving animation looks awkward, take inspo from OBT's driving animation"; picker "The OBT
-- way"; after OBT's VehicleClient hopCarry / exitCarry) ServerScriptService.Vehicles.SeatHop fires HopIn(character, seat,
-- t) and HopOut(character, chassis, rel, t) to everyone; your own character is carried here along an arc (you own its
-- physics, so everyone sees it), playing CarHop (crouch, push, tuck) then CarSeat (the dip and one bounce), or CarExitR /
-- CarExitL (the near hand on the frame, over the side, the landing and up). Each holds its last frame until the next
-- starts: never the rest pose in the air (OBT's rule). The server sits you at t, and on the way out places you only if
-- you were never carried. Nothing here until Catalog.hopReady().
-- Through a door (2026-12-21 night, the realistic way; HopIn / HopOut carry the door's side): CarEnter<side> while carried
-- along Vehicles.CarEntry's path from the door onto the seat (it ends seated: no CarSeat), and CarLeave<side> from the
-- seat out to standing beside the door, facing along the car.
local HOP_UP, HOP_DIP, CROUCH = 4, 0.4, 0.1 -- studs over the higher end; studs into the seat; s on the ground first
local GRIP, LAND = 5 / 30, 19 / 30 -- the way out: the seated grip until GRIP s, over the side until LAND s
local hopTracks: { [Animator]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any
local function hopClip(humanoid: Humanoid, name: string): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local id = Catalog.SEAT_CLIPS[name]
	if not animator or not id or id == "" or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local set = hopTracks[animator] or {}
	hopTracks[animator] = set
	if not set[name] then
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(animator.LoadAnimation, animator, animation)
		if not ok then
			return nil
		end
		track.Looped, track.Priority = false, Enum.AnimationPriority.Action2
		set[name] = track
	end
	return set[name]
end
-- loaded as the character spawns: the first hop of a session played half its arc in the rest pose otherwise (OBT)
local function preloadHop(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid and humanoid:WaitForChild("Animator", 10) then
		for _, name in { "CarHop", "CarSeat", "CarExitR", "CarExitL", "DoorOpenL", "DoorOpenR", "DoorShutL", "DoorShutR",
			"DoorPushL", "DoorPushR", "CarEnterL", "CarEnterR", "CarLeaveL", "CarLeaveR", "DoorCloseL", "DoorCloseR",
			"CarjackL" } do
			hopClip(humanoid, name)
		end
	end
end
player.CharacterAdded:Connect(preloadHop)
if player.Character then
	task.spawn(preloadHop, player.Character)
end
local function holdEnd(track: AnimationTrack)
	task.spawn(function()
		while track.IsPlaying and track.TimePosition < track.Length - 0.04 do
			RunService.Heartbeat:Wait()
		end
		if track.IsPlaying then
			track:AdjustSpeed(0)
		end
	end)
end
local function ease(a: number): number
	return a * a * (3 - 2 * a)
end
local function arc(from: Vector3, to: Vector3, a: number, up: number): Vector3 -- a parabola, `up` over the higher end
	local h = math.max(from.Y, to.Y) + up - (from.Y + to.Y) / 2
	return from:Lerp(to, a) + Vector3.new(0, 4 * h * a * (1 - a), 0)
end
local function carry(root: BasePart, cf: CFrame)
	root.CFrame = cf
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
end

local jackHold = 0 -- os.clock() until which a carjack holds you at the door (DoorBeat "jack"); the way in ends it
local function hopCarry(character: Model, seat: BasePart, t: number, side: string?)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end
	jackHold = 0
	-- through a door: CarEnter, which ends seated; with none the hop, then CarSeat
	local enter = if side then hopClip(humanoid, "CarEnter" .. string.sub(side, -1)) else nil
	local hop = enter or hopClip(humanoid, "CarHop")
	local sit = if enter then nil else hopClip(humanoid, "CarSeat")
	for _, n in { "DoorOpenL", "DoorOpenR", "CarjackL" } do -- (a door just opened: its clip gives way, 2026-12-19)
		local open = hopClip(humanoid, n)
		if open and open.IsPlaying then
			open:Stop(0.08)
		end
	end
	if hop then
		hop:Play(0.08)
		holdEnd(hop)
	end
	local from = root.CFrame
	local chassis = seat.Parent and seat.Parent:FindFirstChild("Chassis") :: BasePart?
	local fromRel = if chassis then chassis.CFrame:ToObjectSpace(from) else nil -- (a car still rolling carries it on)
	local t0 = os.clock()
	humanoid.PlatformStand = true
	while character.Parent and seat.Parent and humanoid.Health > 0 and not humanoid.SeatPart do
		local e = os.clock() - t0
		if e > t + 0.6 then
			break -- (held on the seat for the server at most 0.6 s)
		end
		if enter then
			carry(root, CarEntry.enter(if chassis and fromRel then chassis.CFrame * fromRel else from, seat, e))
		else
			local a = math.clamp((e - CROUCH) / (t - CROUCH), 0, 1)
			local goal = seat.CFrame * CFrame.new(0, 3 - HOP_DIP, 0)
			carry(root, CFrame.new(arc(from.Position, goal.Position, a, HOP_UP)) * from.Rotation:Lerp(goal.Rotation, ease(a)))
		end
		RunService.Heartbeat:Wait()
	end
	humanoid.PlatformStand = false
	if enter then
		-- seated: CarEnter's last frame is the seated pose; it gives way to the seat's own clips
		task.delay(0.1, function()
			enter:Stop(0.3)
		end)
	elseif humanoid.SeatPart == seat and sit then
		sit:Play(0.06)
		if hop then
			hop:Stop(0.06)
		end
		task.delay(if sit.Length > 0 then sit.Length - 0.05 else 0.55, function()
			sit:Stop(0.3) -- (into the seated pose and DriveIdle)
		end)
	elseif hop then
		hop:Stop(0.2)
	end
end

local function exitCarry(character: Model, from: CFrame, out: CFrame, t: number, side: string?)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return
	end
	local right = (out.Position - from.Position):Dot(from.RightVector) > 0
	-- through a door: CarLeave (stood beside it facing along the car); with none the climb over the side
	local leave = if side then hopClip(humanoid, "CarLeave" .. string.sub(side, -1)) else nil
	local track = leave or hopClip(humanoid, if right then "CarExitR" else "CarExitL")
	if not track then
		return
	end
	local landAt = if leave then CarEntry.LEAVE - 0.3 else LAND -- (CarLeave stands up by its frame 28)
	-- standing on the ground there (never on a car): the floor under the spot plus the hip height
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, carsFolder }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(out.Position + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), params)
	local land = if hit then out - out.Position + hit.Position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
		else out + Vector3.new(0, 3, 0)
	track:Play(0.1)
	local t0 = os.clock()
	humanoid.PlatformStand = true
	while character.Parent and humanoid.Health > 0 and not humanoid.SeatPart do
		local e = os.clock() - t0
		if e >= landAt then
			break
		end
		if leave then
			carry(root, CarEntry.leave(from, land, e))
		else
			local a = math.clamp((e - GRIP) / (LAND - GRIP), 0, 1)
			carry(root, CFrame.new(arc(from.Position, land.Position, a, 2)) * from.Rotation:Lerp(land.Rotation, ease(a)))
		end
		RunService.Heartbeat:Wait()
	end
	if character.Parent and not humanoid.SeatPart then
		carry(root, land)
	end
	humanoid.PlatformStand = false
	-- landed: the clip stands up into the idle, unless you move off at once (then your walk or run takes over)
	local endAt = os.clock() + math.max(0, t - landAt - 0.15)
	while track.IsPlaying and os.clock() < endAt and humanoid.MoveDirection.Magnitude < 0.1 and character.Parent do
		RunService.Heartbeat:Wait()
	end
	if track.IsPlaying then
		track:Stop(if humanoid.MoveDirection.Magnitude >= 0.1 then 0.15 else 0.2)
	end
end

task.spawn(function()
	local seatRemotes = Vehicles:WaitForChild("Remotes")
	local hopIn = seatRemotes:WaitForChild("HopIn") :: RemoteEvent
	local hopOut = seatRemotes:WaitForChild("HopOut") :: RemoteEvent
	hopIn.OnClientEvent:Connect(function(character, seat, t, side)
		if character == player.Character and typeof(seat) == "Instance" and seat:IsA("BasePart") and type(t) == "number" then
			task.spawn(hopCarry, character, seat, t, if type(side) == "string" then side else nil)
		end
	end)
	hopOut.OnClientEvent:Connect(function(character, chassis, rel, t, side, seat)
		if character ~= player.Character or typeof(chassis) ~= "Instance" or not chassis:IsA("BasePart")
			or typeof(rel) ~= "CFrame" or type(t) ~= "number" then
			return
		end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			-- through a door, from seated in the seat (the server let go of it first: the root had dropped into it)
			local door = type(side) == "string" and typeof(seat) == "Instance" and seat:IsA("BasePart")
			local from = if door then CarEntry.seated(seat) else root.CFrame
			task.spawn(exitCarry, character, from, chassis.CFrame * rel, t, if door then side else nil)
		end
	end)
end)

------------------------------------------------------------------------------------------------- front doors
-- (2026-12-19, developer: "Add aniamtion to open doors and get in and get out from teh vehicles"; picker "Cut real
-- front doors that swing") The cars' DoorL / DoorR hang on Motor6D DoorHinge<side> (Art/Cars/add_doors.luau): every
-- screen swings the doors of the cars it watches toward the car's attribute Door<side> (true open), DOOR_OPEN degrees
-- outward over DOOR_SWING s. SeatHop's DoorBeat to the rider: "open" (stood at the door facing it, DoorOpen<side>, then
-- SeatHop's hop), "shut" and "push" (seated: DoorShut / DoorPush<side> over the seat, the wheel hands let go).
local DOOR_OPEN, DOOR_SWING = 65, 0.35
local doorAngle: { [Motor6D]: number } = setmetatable({}, { __mode = "k" }) :: any
RunService.PreRender:Connect(function(dt)
	for car in watched do
		for _, side in { "L", "R", "RearL", "RearR" } do -- (the rear doors: 2026-12-21 night)
			local door = car:FindFirstChild("Door" .. side)
			local motor = door and door:FindFirstChild("DoorHinge" .. side)
			if motor and motor:IsA("Motor6D") then
				local goal = if car:GetAttribute("Door" .. side) then 1 else 0
				local a = doorAngle[motor] or 0
				if a ~= goal then
					a = if goal > a then math.min(goal, a + dt / DOOR_SWING) else math.max(goal, a - dt / DOOR_SWING)
					doorAngle[motor] = a
					local s = if string.sub(side, -1) == "L" then -1 else 1
					motor.Transform = CFrame.Angles(0, math.rad(s * DOOR_OPEN * ease(a)), 0)
					if side == "L" and (a == 0 or a == 1) then
						handsOn(car, true) -- (the wheel hands back, or off, as the driver's door settles)
					end
				end
			end
		end
	end
end)

task.spawn(function()
	local doorBeat = Vehicles:WaitForChild("Remotes"):WaitForChild("DoorBeat") :: RemoteEvent
	doorBeat.OnClientEvent:Connect(function(kind, car, side, rel)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not (character and humanoid and root and typeof(car) == "Instance" and typeof(side) == "string"
			and (side == "L" or side == "R" or side == "RearL" or side == "RearR")) then
			return
		end
		-- (a rear door's clips are its side's: it opens the same way. 2026-12-21 night: "close", stood outside after
		-- CarLeave, DoorClose swings it shut; "jack", Carjack's pull of the driver from the driver's door, stood as "open")
		local name = (({ open = "DoorOpen", shut = "DoorShut", close = "DoorClose", jack = "Carjack" } :: any)[kind] or "DoorPush")
			.. string.sub(side, -1)
		local clip = hopClip(humanoid, name)
		if clip then
			clip.Priority = Enum.AnimationPriority.Action4 -- (over the seated clips; the hop's own are Action2)
		end
		if kind == "close" then
			-- only still beside the door, on foot (walked off or back in: nothing to reach for)
			local door = car:FindFirstChild("Door" .. side)
			if clip and not humanoid.SeatPart and door and door:IsA("BasePart") and (door.Position - root.Position).Magnitude < 7 then
				clip:Play(0.1)
			end
			return
		end
		if kind == "open" or kind == "jack" then
			if clip then
				clip:Play(0.1) -- (with the step to the door, so it ends as SeatHop's hop starts; ends on the rest pose)
			end
			local chassis = car:FindFirstChild("Chassis")
			if typeof(rel) == "CFrame" and chassis and chassis:IsA("BasePart") then
				-- stood at the door, on the ground there (the climb out's landing rule)
				local spot = chassis.CFrame * rel
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { character, carsFolder, car } -- (the car: a traffic one is elsewhere)
				params.RespectCanCollide = true
				local hit = workspace:Raycast(spot.Position + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), params)
				local look = (spot.LookVector * Vector3.new(1, 0, 1)).Unit
				local at = if hit then hit.Position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
					else Vector3.new(spot.X, root.Position.Y, spot.Z)
				local from = root.CFrame
				local goal = CFrame.lookAt(at, at + look)
				local t0 = os.clock()
				while os.clock() - t0 < 0.15 and character.Parent do
					carry(root, from:Lerp(goal, ease((os.clock() - t0) / 0.15)))
					RunService.Heartbeat:Wait()
				end
				carry(root, goal)
				if kind == "jack" then
					-- held at the door through the pull, SeatHop's way in next (carried, not anchored: an anchored root
					-- stops replicating, and other screens saw you frozen at the door well into the way in)
					jackHold = os.clock() + CarEntry.JACK + 0.5
					humanoid.PlatformStand = true
					while os.clock() < jackHold and character.Parent and not humanoid.SeatPart do
						carry(root, goal)
						RunService.Heartbeat:Wait()
					end
					if jackHold > 0 then -- (ran out with no way in: back on your feet)
						humanoid.PlatformStand = false
					end
				end
			end
		elseif clip then
			for _, n in { "SteerLeft", "SteerRight" } do -- (the arm reaches for the door: off the wheel meanwhile)
				local ik = humanoid:FindFirstChild(n) :: IKControl?
				if ik then
					ik.Enabled = false
				end
			end
			clip:Play(0.1)
		end
	end)
end)

-- Seated clips (2026-12-11, developer: "add animations for driving and such"; Vehicles.Catalog.SEAT_CLIPS, waist and
-- neck layers over the seated pose, your own character's, so they show on every screen). Driving: DriveIdle, calm, both
-- hands on the wheel (handsOn), and DriveCrash once when the car loses CRASH_DROP studs/s within CRASH_IN s (CarCrash's
-- crash rule). A passenger: RideIdle. (The lean, look-back and boost layers went the same day, developer: "Driving
-- animation looks awkward, take inspo from OBT's driving animation", picker "The OBT way".)
local CRASH_DROP, CRASH_IN = 25, 0.15
local seatTracks: { [string]: AnimationTrack }? = nil
local speedLog: { { t: number, v: number } } = {}
local crashAt = 0
local function stopSeatClips()
	if seatTracks then
		for _, track in seatTracks do
			track:Stop(0.25)
		end
	end
	seatTracks = nil
	table.clear(speedLog)
end
local function playSeatClips(humanoid: Humanoid, driver: boolean)
	stopSeatClips()
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	local tracks: { [string]: AnimationTrack } = {}
	local function load(name: string, priority: Enum.AnimationPriority, looped: boolean): AnimationTrack
		local anim = Instance.new("Animation")
		anim.AnimationId = Catalog.SEAT_CLIPS[name]
		local track = animator:LoadAnimation(anim)
		track.Priority = priority
		track.Looped = looped
		tracks[name] = track
		return track
	end
	if driver then
		load("DriveIdle", Enum.AnimationPriority.Action, true):Play(0.3)
		load("DriveCrash", Enum.AnimationPriority.Action4, false)
	else
		load("RideIdle", Enum.AnimationPriority.Action, true):Play(0.4)
	end
	seatTracks = tracks
end
local speedLinesAt: number? = nil
-- each frame while you drive: the crash
poseDriver = function(_dt: number, d: any)
	local tracks = seatTracks
	if not (tracks and tracks.DriveCrash) then
		return
	end
	local sim = d.sim
	-- the crash: a hard drop in speed within CRASH_IN s
	local now = os.clock()
	local speed = math.abs(sim.speed or 0)
	if speed > 90 and now - (speedLinesAt or 0) > 0.35 then -- (2026-12-21 later) wind lines past the car at speed
		speedLinesAt = now
		local cam = workspace.CurrentCamera
		if cam then
			require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).burst("Launch", cam.CFrame * CFrame.new(math.random(-6, 6), math.random(-2, 3), -14) * CFrame.Angles(math.rad(90), 0, 0),
				nil, 3)
		end
	end
	table.insert(speedLog, { t = now, v = speed })
	while #speedLog > 1 and now - speedLog[1].t > CRASH_IN do
		table.remove(speedLog, 1)
	end
	if speedLog[1].v - speed > CRASH_DROP and now - crashAt > 1 then
		crashAt = now
		tracks.DriveCrash:Play(0.05)
	end
end

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(refreshSeatPrompts)
	refreshSeatPrompts()
	layoutTouch() -- (died in the car: the jump button back)
	humanoid.Seated:Connect(function(active, seat)
		if active and seat and seat:IsA("VehicleSeat") and seat.Name == "DriveSeat" then
			local car = seat.Parent :: Model
			if Catalog.driverOf(car) ~= player.UserId then -- (their own, or one they stole: Carjack)
				return
			end
			if driving and driving.car == car then
				return
			end
			driving = { car = car, sim = Chassis.new(car), seat = seat }
			drift, boostHeld, boosting = false, false, false
			nitro, nitroDry = NITRO_MAX, false
			driveHud.Visible = true
			showHealth(car)
			stopPlacing()
			layoutTouch()
			playSeatClips(humanoid, true)
		elseif active then
			layoutTouch() -- a passenger: OUT only
			local car = seat and seat.Parent
			if car and car:FindFirstChild("Chassis") then
				playSeatClips(humanoid, false)
			end
		else
			stopDriving()
			stopSeatClips()
		end
	end)
end
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	task.spawn(watchCharacter, player.Character)
end


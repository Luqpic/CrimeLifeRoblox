-- One full-screen panel at a time, and the HUD out of the way while one is up.
--
-- The five panels (Weaponary, PlayerCard, QuestLog, CashShop, GamepassShop) each own their own
-- ScreenGui and their own open/close pair, and none of them knew about the others -- so all five
-- could be on screen at once, stacked. They cannot simply be hidden from outside either: PlayerCard
-- CREATES its card on open and DESTROYS it on close, while the shops toggle a frame, so there is no
-- single property to force. Each panel therefore hands this module its own close function and this
-- module calls it -- the panel still closes itself, through its own code path, with its own state
-- left consistent.
--
-- Lives in ReplicatedStorage.UI rather than ReplicatedStorage.Modules because that folder carries a
-- restricted Capabilities property and a script cannot be parented into it.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Transitions = require(script.Parent:WaitForChild("Transitions"))

local player = Players.LocalPlayer

-- The HUD is away for as long as any panel is open, so a panel is never read against a live HUD behind it.
-- 2026-12-01 (developer: "The map is the only to slide when I open a new frame, I want all the GUIs to be synchronised
-- when fade out and fade in"): every HUD piece leaves and comes back TOGETHER, in one motion owned here. Five scripts
-- used to hide their own piece (column slide, ScreenGui fade, minimap fade, tracker and stars cut at once). Each piece
-- (a top-level GuiObject of these ScreenGuis) slides past its nearest screen edge while it fades, then returns the
-- same way; one in the middle (the reticle) only fades. Pieces keep their Visible (their controllers own it) and take
-- no input while away (Interactable).
local HUD: { [string]: { except: { [string]: boolean }? } } = {
	["Custom Inventory"] = { except = { Inventory = true } }, -- button column, cash readout, hotbar (not the backpack panel)
	LevelingGui = { except = { LevelUpPopup = true } },
	StaminaGui = {},
	WantedHud = {},
	QuestTracker = {},
	MinimapGui = {},
	AdminHudGui = {},
	BlasterGui = {},
	ReticleGui = {},
	BlasterTouchGui = {},
	HeistHUD = { except = { Toast = true } },
	StealthVignette = { except = { Vignette = true } },
	-- the turf card, a challenge invite and the first-join how-to card (2026-12-08: the card says "Hire a crew: CREW, top
	-- left", and was left sticking out behind the crew menu that button opens)
	CrewFightGui = {},
	CrewStripGui = {}, -- (the crew strip, 2026-12-10, developer: "Hide teh Crew HUD when you are in otehr menus")
	HudFeaturedGui = {}, -- (UI 2.1, 2026-12-20: the featured-pass ticket and the owned perks)
	TycoonKitGui = {}, -- (2026-12-23: what comes along when you leave the base, TycoonGoods)
	TycoonHudGui = {}, -- (2026-12-23: the tycoon's NEXT card, TycoonClient)
	DayClock = {}, -- (2026-12-23: it covered the crate screen's title; a menu shows no clock)
	GarageGui = {}, -- (2026-12-23: the drive HUD, its touch buttons and the placing bar lay over an open menu)
	ContextActionGui = {}, -- (2026-12-24: Roblox's own touch buttons, the dodge roll: it lay over every menu on a phone)
	TopBarGui = {}, -- (UI 2.2, 2026-12-20: STORE, WEAPONS, CRATES in Roblox's top bar row, HudTouchLayout)
}
local HUD_OUT = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local HUD_IN = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local HUD_GAP = 16

local Panels = {}

local closers: { [string]: () -> () } = {}
local listeners: { (string?) -> () } = {}
local openName: string? = nil

-- Anything that has to stand down while a panel is up subscribes here. Currently the view-card
-- proximity prompts: leaving them live behind an open card meant the prompt sat on screen, and
-- pressing E re-opened the card you were already reading.
function Panels.onChanged(callback: (string?) -> ())
	table.insert(listeners, callback)
	callback(openName) -- fire immediately so a late subscriber starts in the right state
end

local function notify()
	for _, callback in listeners do
		local ok, err = pcall(callback, openName)
		if not ok then
			warn(`Panels: listener failed: {err}`)
		end
	end
end
-- Where each piece rests and where it goes while away. Kept until its return finishes, so a panel opening mid-return
-- sends it from where it is to the same `away`, never re-reading a half-way spot as its rest.
type Piece = { rest: UDim2, away: UDim2 }
local pieces: { [GuiObject]: Piece } = setmetatable({}, { __mode = "k" }) :: any
local hudAway = false -- from the start of a hide until the end of the return
local hudGeneration = 0

local function piecesOf(gui: Instance): { GuiObject }
	local list = {}
	local spec = HUD[gui.Name]
	if spec and gui:IsA("LayerCollector") then
		for _, child in gui:GetChildren() do
			if child:IsA("GuiObject") and not (spec.except and spec.except[child.Name]) then
				table.insert(list, child)
			end
		end
	end
	return list
end

-- Every HUD ScreenGui, duplicates included (2026-12-01): each weapon in the backpack has its own ReticleGui and
-- BlasterGui, and looking them up by name found only the first. A weapon that arrived while a panel was open (bought in
-- the shop, won from a crate) went away and never came back: the crosshair and ammo card were gone for it.
local function hudPieces(): { GuiObject }
	local list = {}
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		for _, gui in playerGui:GetChildren() do
			if HUD[gui.Name] then
				for _, piece in piecesOf(gui) do
					table.insert(list, piece)
				end
			end
		end
	end
	return list
end

-- UIScales on the way up scale Position offsets: a slide of N screen pixels is N / scale in offset.
local function scaleOf(o: GuiObject): number
	local k = 1
	local node: Instance? = o
	while node and not node:IsA("LayerCollector") do
		local s = node:FindFirstChildOfClass("UIScale")
		if s then
			k *= s.Scale
		end
		node = node.Parent
	end
	local gui = o:FindFirstAncestorWhichIsA("LayerCollector")
	local s = gui and gui:FindFirstChildOfClass("UIScale")
	if s then
		k *= s.Scale
	end
	return math.max(k, 0.05)
end

-- Past the nearest screen edge by the piece's own size and a gap. A piece in the middle third only fades.
local function awayOffset(o: GuiObject): UDim2
	local camera = workspace.CurrentCamera
	local vp = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	local c = p + s / 2
	local options = {
		{ near = c.X, move = Vector2.new(-(p.X + s.X + HUD_GAP), 0) },
		{ near = vp.X - c.X, move = Vector2.new(vp.X - p.X + HUD_GAP, 0) },
		{ near = c.Y, move = Vector2.new(0, -(p.Y + s.Y + HUD_GAP)) },
		{ near = vp.Y - c.Y, move = Vector2.new(0, vp.Y - p.Y + HUD_GAP) },
	}
	local best = options[1]
	for _, option in options do
		if option.near < best.near then
			best = option
		end
	end
	if best.near > math.min(vp.X, vp.Y) / 3 then
		return UDim2.new()
	end
	local k = scaleOf(o)
	return UDim2.fromOffset(best.move.X / k, best.move.Y / k)
end

local function sendAway(o: GuiObject, instant: boolean)
	local piece = pieces[o]
	if not piece then
		piece = { rest = o.Position, away = o.Position + awayOffset(o) }
		pieces[o] = piece
	end
	Transitions.refresh(o)
	o.Interactable = false
	if instant then
		o.Position = piece.away
		Transitions.set(o, 1)
	else
		TweenService:Create(o, HUD_OUT, { Position = piece.away }):Play()
		Transitions.fade(o, 1, HUD_OUT.Time)
	end
end

local function setHudHidden(hidden: boolean)
	hudGeneration += 1
	local generation = hudGeneration
	if hidden then
		hudAway = true
		for _, o in hudPieces() do
			sendAway(o, false)
		end
		return
	end
	-- everything that went away comes back, whatever GUI it is in now
	local moves: { Tween } = {}
	for o, piece in pieces do
		if o.Parent then
			local move = TweenService:Create(o, HUD_IN, { Position = piece.rest })
			move:Play()
			table.insert(moves, move)
			Transitions.fade(o, 0, HUD_IN.Time)
			o.Interactable = true
		end
	end
	task.delay(HUD_IN.Time, function()
		-- (2026-12-24: a slow frame leaves the pieces on their way after the time is over; where they are then is no rest)
		for _, move in moves do
			while generation == hudGeneration and (move.PlaybackState == Enum.PlaybackState.Playing or move.PlaybackState == Enum.PlaybackState.Begin) do
				task.wait()
			end
		end
		if generation == hudGeneration then
			table.clear(pieces)
			hudAway = false
		end
	end)
end

-- A HUD GUI made while the HUD is away (a weapon equipped with a panel open) joins it away.
task.spawn(function()
	local playerGui = player:WaitForChild("PlayerGui")
	playerGui.ChildAdded:Connect(function(gui)
		if HUD[gui.Name] then
			task.defer(function()
				if hudAway and openName then
					for _, o in piecesOf(gui) do
						sendAway(o, true)
					end
				end
			end)
		end
	end)
end)

-- True while the HUD is away or on its way back: a controller that places its own piece (the minimap follows the cash
-- display) leaves its Position alone then, or it would fight the slide.
function Panels.hudAway(): boolean
	return hudAway
end

-- Called by a panel as it opens. Closes whichever other panel is up and hides the HUD.
-- A full menu puts your weapon away and stops you walking and jumping while it is open (2026-12-02, developer: "If a
-- player is on a menu, he dequips a weapon automatically and can't move"; picker "Every full menu"). Not the puzzles
-- (their interaction already holds you, and some need the tool in hand) nor an NPC talk (DialogModule holds you).
-- Seated (driving or riding) changes nothing: the car keeps going under the map.
local MENUS = {
	Store = true, WeaponaryShop = true, Crates = true, Garage = true, PlayerCard = true, QuestLog = true,
	CityMap = true, DuffelUpgrade = true, Admin = true, AdminPanel = true,
	Crew = true, -- (a full screen since 2026-12-23)
}
local controls: any = nil
local function getControls(): any
	if controls == nil then
		local ok, module = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: any):GetControls()
		end)
		controls = if ok then module else false
	end
	return controls
end
local held = false
local function holdPlayer(on: boolean)
	if on == held then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if on and humanoid and humanoid.SeatPart then
		return
	end
	held = on
	local c = getControls()
	if on then
		if humanoid then
			humanoid:UnequipTools()
		end
		if c then
			c:Disable()
		end
	elseif c then
		c:Enable()
	end
end
player.CharacterAdded:Connect(function()
	held = false -- a new body starts free; the controls come back with it
end)

-- A free, shown cursor while any panel is open, over an equipped gun's centre lock (2026-12-16, developer: "ensure the
-- cursor is always a free cursor when there's a frame GUI on the screen while you are equiping a weapon so your screen is
-- not stuck on your camera"): CameraAuthority's top "Panel" claims. Every frame GUI opens through here.
local CameraAuthority = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("CameraAuthority"))
local function freeCursor(on: boolean)
	if on then
		CameraAuthority.MouseBehavior:Set("Panel", Enum.MouseBehavior.Default)
		CameraAuthority.MouseIconEnabled:Set("Panel", true)
	else
		CameraAuthority.MouseBehavior:Clear("Panel")
		CameraAuthority.MouseIconEnabled:Clear("Panel")
	end
end
local modals: { [string]: true } = {}
local function syncCursor()
	freeCursor(openName ~= nil or next(modals) ~= nil)
end

-- A small card with buttons that is not a full panel (the crew challenge invite, the how-to card): the cursor is free
-- while it shows and the HUD stays (2026-12-16 Bank playtest: the how-to card popped up at a robbery's start with the
-- cursor locked to the gun). Call it with the card's visibility each time that changes; cheap when unchanged.
function Panels.modal(name: string, on: boolean)
	if (modals[name] == true) == on then
		return
	end
	modals[name] = if on then true else nil
	syncCursor()
end

-- Gamepad (UI 2.0 overhaul, 2026-12-19, board 04 "Console"): a window opens with its first button selected inside a
-- yellow selection ring, and B closes it (its own close path, like the X). The window is found by its ScreenGui
-- (WINDOW_GUIS); a window can also pass its root to Panels.opened. Mouse and touch see no change.
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local WINDOW_GUIS = {
	Store = "StoreStreetGui", WeaponaryShop = "WeaponStreetGui", Crates = "CrateGui", Garage = "GarageStreetGui",
	PlayerCard = "ProfileStreetGui", CityMap = "CityMapGui", Crew = "CrewStreetGui", Settings = "SettingsGui",
	AdminPanel = "AdminPanelGui", Admin = "AdminPanelGui", DuffelUpgrade = "DuffelUpgradeGui", Lockpick = "LockpickGui",
	HackCode = "HackCodeGui", WordScramble = "WordScrambleGui", SafeCode = "HeistModals", CasinoJackpot = "CasinoJackpot",
	Dialogue = "NpcChatGui",
}
local roots: { [string]: Instance } = {}
local ring: Frame? = nil
local function selectionRing(): Frame
	if ring then
		return ring
	end
	local f = Instance.new("Frame")
	f.Name = "PadSelection"
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 12, 1, 12)
	f.Position = UDim2.fromOffset(-6, -6)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 210, 46) -- UI 2.0 yellow: the main action
	stroke.Thickness = 4
	stroke.Parent = f
	ring = f
	return f
end
local function padSelect(name: string)
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		playerGui.SelectionImageObject = selectionRing()
	end
	-- after the window's pop-in (0.22 s): its buttons are visible and placed
	task.delay(0.3, function()
		if openName ~= name then
			return
		end
		local root = roots[name] or (playerGui and WINDOW_GUIS[name] and playerGui:FindFirstChild(WINDOW_GUIS[name]))
		local current = GuiService.SelectedObject
		if root and not (current and current:IsDescendantOf(root)) then
			pcall(GuiService.Select, GuiService, root)
		end
	end)
end
local function bindBack(on: boolean)
	if on then
		ContextActionService:BindActionAtPriority("PanelsBack", function(_, state)
			if state ~= Enum.UserInputState.Begin or openName == nil then
				return Enum.ContextActionResult.Pass
			end
			Panels.closeCurrent()
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	else
		ContextActionService:UnbindAction("PanelsBack")
		local selected = GuiService.SelectedObject
		if selected and not selected:FindFirstAncestorOfClass("ScreenGui") then
			GuiService.SelectedObject = nil
		elseif selected then
			-- a selection left inside a closed window would steer the pad into nothing
			local gui = selected:FindFirstAncestorOfClass("ScreenGui")
			if gui and HUD[gui.Name] == nil then
				GuiService.SelectedObject = nil
			end
		end
	end
end

function Panels.opened(name: string, close: () -> (), root: Instance?)
	closers[name] = close
	if root then
		roots[name] = root
	end

	local previous = openName
	if previous and previous ~= name then
		-- Cleared BEFORE calling, so the close function's own Panels.closed() call sees no open panel
		-- and cannot recurse back into here or restore the HUD we are about to keep hidden.
		openName = nil
		local closePrevious = closers[previous]
		if closePrevious then
			local ok, err = pcall(closePrevious)
			if not ok then
				warn(`Panels: closing {previous} failed: {err}`)
			end
		end
	end

	if previous ~= name then
		require(script.Parent:WaitForChild("Sounds")).play("Open") -- (house sound, 2026-12-09)
	end
	openName = name
	setHudHidden(true)
	holdPlayer(MENUS[name] == true)
	syncCursor()
	bindBack(true)
	padSelect(name)
	notify()
end

-- Called by a panel as it closes. Only the panel currently holding the slot restores the HUD, so a
-- close triggered by another panel opening cannot un-hide it.
function Panels.closed(name: string)
	if openName ~= name then
		return
	end
	openName = nil
	require(script.Parent:WaitForChild("Sounds")).play("Close") -- (house sound, 2026-12-09)
	setHudHidden(false)
	holdPlayer(false)
	syncCursor()
	bindBack(false)
	notify()
end

function Panels.current(): string?
	return openName
end

-- Closes the open panel through its own close function (2026-12-02, developer: "When you die with teh puzzle frames,
-- they are still attached even after dyring"). DeathScreen calls this before it records which GUIs were on, so a
-- puzzle or menu open at death is recorded as off and is not switched back on at respawn.
function Panels.closeCurrent()
	local name = openName
	if not name then
		return
	end
	local close = closers[name]
	if close then
		local ok, err = pcall(close)
		if not ok then
			warn(`Panels: closing {name} failed: {err}`)
		end
	end
	if openName == name then
		Panels.closed(name)
	end
end

return Panels

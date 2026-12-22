--!strict
-- CrimeLife GUI kit (2026-11-30 revamp, see vault 20 Systems/HUD and UI Shell).
-- Every frame, button, bar and badge is skinned from ONE image set (dark navy and gold, Art/GUIKit,
-- uploaded to the developer's account). Text is Fredoka One with a dark outline, centred both ways,
-- with padding: developer rules "center the text vertically and horizontally on each GUI" and
-- "Ensure there's a padding for each text in the frame and HUD GUI".
--
-- Kit.apply(root, rules) is idempotent. It runs in Edit (so Edit shows the look: Edit is the truth)
-- and again in Play from KitSkinner, where a second pass only wires the live followers.
--
-- How a piece lands on an element (Kit.skin):
--   * Image(Label|Button) with no picture of its own -> the kit image IS its picture (cheapest).
--   * Anything else -> a "KitSkin" ImageLabel child at ZIndex -1. The element's own background and
--     text are hidden by a fully transparent UIGradient ("KitHide"), which hides only the element
--     itself, never its children. Its BackgroundTransparency keeps moving under controller fades and
--     the skin follows it, so no controller has to know about the kit.
--   * An element that runs a UIListLayout / UIGridLayout cannot take a child skin (the layout would
--     place it like an item), so its skin is a SIBLING "KitBack_<name>" that follows its box.
--   * Its text is redrawn by a "KitText" child label that mirrors Text / colour / transparency.

local RunService = game:GetService("RunService")

local Kit = {}

Kit.OUTLINE = Color3.fromRGB(10, 16, 48) -- UI 2.0 ink #0A1030
Kit.FONT = "rbxasset://fonts/families/FredokaOne.json"
-- UI 2.0 (2026-12-19, developer's pick "Luckiest Guy + Fredoka One"): chunky caps on everything you press or read as a
-- title (buttons, pills, tabs, tags, ribbons, window titles); Fredoka One stays on numbers and body text.
Kit.DISPLAY = "rbxasset://fonts/families/LuckiestGuy.json"
Kit.SLICE_SCALE = 0.25 -- slices are drawn at 4x
Kit.PAD_X = 8
Kit.PAD_Y = 4
-- No kit text smaller than this (2026-12-01, developer: "make the text bigger on the small text, I notice you make
-- almost many text small which becomes hard to read. This applies to all small text"): 14 px, the readable floor on a
-- phone. A label whose box is shorter than that keeps its text centred and drops its top and bottom padding.
Kit.MIN_TEXT = 14
Kit.MIN_FIT = 9 -- UI 2.1: a fitted word that runs out of room shrinks to this before it may clip (2026-12-20 sweep)
Kit.STROKE = 2

-- name = { id, w, h (1x size), slice = 9-slice centre at 4x, nil = fixed picture drawn with Fit }
Kit.PIECES = {
	-- UI 2.0 "Midnight Candy" (2026-12-19 overhaul) + UI 2.1 (2026-12-20 full redesign: windows with a header band, header
	-- bars, top buttons, labelled tiles, ticket, medallions, chevrons, square close), tools/guikit/ui2.py -> out2,
	-- ids in out2/roblox_ids.json.
	Panel = { id = "rbxassetid://77893441133704", w = 92, h = 94, slice = Rect.new(120, 120, 248, 246) },
	Card = { id = "rbxassetid://72703701651182", w = 60, h = 58, slice = Rect.new(80, 80, 160, 144) },
	Well = { id = "rbxassetid://129063959399959", w = 48, h = 48, slice = Rect.new(64, 64, 128, 128) },
	HudCard = { id = "rbxassetid://138724873764619", w = 92, h = 79, slice = Rect.new(96, 96, 272, 220) },
	Chip = { id = "rbxassetid://133614614367238", w = 140, h = 47, slice = Rect.new(120, 80, 440, 100) },
	ButtonGold = { id = "rbxassetid://109610194353366", w = 160, h = 56, slice = Rect.new(120, 100, 520, 110) },
	ButtonLime = { id = "rbxassetid://115510838377133", w = 160, h = 56, slice = Rect.new(120, 100, 520, 110) },
	ButtonRed = { id = "rbxassetid://112057646439149", w = 160, h = 56, slice = Rect.new(120, 100, 520, 110) },
	ButtonNavy = { id = "rbxassetid://117074709944054", w = 160, h = 56, slice = Rect.new(120, 100, 520, 110) },
	ButtonGrey = { id = "rbxassetid://93185466632463", w = 160, h = 56, slice = Rect.new(120, 100, 520, 110) },
	ButtonSky = { id = "rbxassetid://102883940408210", w = 160, h = 56, slice = Rect.new(120, 100, 520, 110) },
	ButtonGrape = { id = "rbxassetid://136830348821590", w = 160, h = 56, slice = Rect.new(120, 100, 520, 110) },
	ButtonWhite = { id = "rbxassetid://96757681335792", w = 160, h = 56, slice = Rect.new(120, 100, 520, 110) },
	PillGold = { id = "rbxassetid://87735829225824", w = 120, h = 48, slice = Rect.new(104, 80, 376, 94) },
	PillLime = { id = "rbxassetid://93780395663522", w = 120, h = 48, slice = Rect.new(104, 80, 376, 94) },
	PillRed = { id = "rbxassetid://112996545393836", w = 120, h = 48, slice = Rect.new(104, 80, 376, 94) },
	PillNavy = { id = "rbxassetid://95467495323314", w = 120, h = 48, slice = Rect.new(104, 80, 376, 94) },
	PillSky = { id = "rbxassetid://126204171349334", w = 120, h = 48, slice = Rect.new(104, 80, 376, 94) },
	PillGrape = { id = "rbxassetid://128341359279720", w = 120, h = 48, slice = Rect.new(104, 80, 376, 94) },
	PillWhite = { id = "rbxassetid://110560769737412", w = 120, h = 48, slice = Rect.new(104, 80, 376, 94) },
	SquareNavy = { id = "rbxassetid://79161532158359", w = 76, h = 78, slice = Rect.new(104, 104, 200, 198) },
	SquareGold = { id = "rbxassetid://74126272960348", w = 76, h = 78, slice = Rect.new(104, 104, 200, 198) },
	SquareSky = { id = "rbxassetid://103612279507505", w = 76, h = 78, slice = Rect.new(104, 104, 200, 198) },
	SquareGrape = { id = "rbxassetid://103586095928033", w = 76, h = 78, slice = Rect.new(104, 104, 200, 198) },
	SquareRed = { id = "rbxassetid://91625510103650", w = 76, h = 78, slice = Rect.new(104, 104, 200, 198) },
	SquareLime = { id = "rbxassetid://137541025779825", w = 76, h = 78, slice = Rect.new(104, 104, 200, 198) },
	Slot = { id = "rbxassetid://113468953672946", w = 64, h = 66, slice = Rect.new(80, 80, 176, 174) },
	SlotSelected = { id = "rbxassetid://80561952409007", w = 64, h = 66, slice = Rect.new(80, 80, 176, 174) },
	SlotWhite = { id = "rbxassetid://103431036970294", w = 64, h = 66, slice = Rect.new(80, 80, 176, 174) },
	RoundRed = { id = "rbxassetid://85549062713174", w = 48, h = 52, slice = nil },
	RoundLime = { id = "rbxassetid://122455477631372", w = 48, h = 52, slice = nil },
	RoundNavy = { id = "rbxassetid://134844244392747", w = 48, h = 52, slice = nil },
	RoundSky = { id = "rbxassetid://128212738465159", w = 48, h = 52, slice = nil },
	RoundGold = { id = "rbxassetid://101857880811456", w = 48, h = 52, slice = nil },
	Close = { id = "rbxassetid://128424827853396", w = 48, h = 52, slice = nil },
	TabOn = { id = "rbxassetid://110858429156737", w = 128, h = 46, slice = Rect.new(96, 80, 416, 152) },
	TabOff = { id = "rbxassetid://137112228866945", w = 128, h = 46, slice = Rect.new(96, 80, 416, 152) },
	BarTrack = { id = "rbxassetid://93535135552157", w = 192, h = 24, slice = Rect.new(56, 44, 712, 48) },
	FillGold = { id = "rbxassetid://110127337900201", w = 188, h = 20, slice = Rect.new(48, 36, 704, 40) },
	FillLime = { id = "rbxassetid://99662270134794", w = 188, h = 20, slice = Rect.new(48, 36, 704, 40) },
	FillRed = { id = "rbxassetid://82960473046436", w = 188, h = 20, slice = Rect.new(48, 36, 704, 40) },
	FillCyan = { id = "rbxassetid://116293792635063", w = 188, h = 20, slice = Rect.new(48, 36, 704, 40) },
	FillGrape = { id = "rbxassetid://110823995545058", w = 188, h = 20, slice = Rect.new(48, 36, 704, 40) },
	FillWhite = { id = "rbxassetid://87891675006558", w = 188, h = 20, slice = Rect.new(48, 36, 704, 40) },
	ShieldBadge = { id = "rbxassetid://95495866258348", w = 47, h = 60, slice = nil },
	Tag = { id = "rbxassetid://112870574279033", w = 120, h = 28, slice = Rect.new(72, 48, 408, 56) },
	Plate = { id = "rbxassetid://120147948237097", w = 120, h = 36, slice = Rect.new(88, 68, 392, 72) },
	RingOpen = { id = "rbxassetid://102478801905668", w = 52, h = 56, slice = nil },
	RingActive = { id = "rbxassetid://76510480956351", w = 52, h = 56, slice = nil },
	RingSealed = { id = "rbxassetid://131044708061959", w = 52, h = 56, slice = nil },
	StarOn = { id = "rbxassetid://79540129906277", w = 36, h = 34, slice = nil },
	StarOff = { id = "rbxassetid://129517540116448", w = 36, h = 34, slice = nil },
	Tooltip = { id = "rbxassetid://98799721972192", w = 96, h = 72, slice = Rect.new(80, 80, 304, 208) },
	ToggleOn = { id = "rbxassetid://95490055545901", w = 88, h = 44, slice = nil },
	ToggleOff = { id = "rbxassetid://93117014632386", w = 88, h = 44, slice = nil },
	Knob = { id = "rbxassetid://91847976151332", w = 36, h = 40, slice = nil },
	Ribbon = { id = "rbxassetid://99735594174164", w = 255, h = 54, slice = Rect.new(248, 96, 772, 102) },
	RibbonGrape = { id = "rbxassetid://93295017359870", w = 255, h = 54, slice = Rect.new(248, 96, 773, 102) },
	RibbonRed = { id = "rbxassetid://98845231278196", w = 255, h = 54, slice = Rect.new(248, 96, 772, 102) },
	RibbonSky = { id = "rbxassetid://118538897792666", w = 255, h = 54, slice = Rect.new(248, 96, 772, 102) },
	RibbonLime = { id = "rbxassetid://130179608576704", w = 255, h = 54, slice = Rect.new(248, 96, 772, 102) },
	Divider = { id = "rbxassetid://124237335762001", w = 209, h = 9, slice = Rect.new(80, 8, 756, 28) },
	Burst = { id = "rbxassetid://136545217211013", w = 239, h = 239, slice = nil },
	HeaderGold = { id = "rbxassetid://140331432711620", w = 228, h = 64, slice = Rect.new(120, 104, 792, 136) },
	HeaderSky = { id = "rbxassetid://75761393171045", w = 228, h = 64, slice = Rect.new(120, 104, 792, 136) },
	HeaderGrape = { id = "rbxassetid://102971681187451", w = 228, h = 64, slice = Rect.new(120, 104, 792, 136) },
	HeaderRed = { id = "rbxassetid://134945565115486", w = 228, h = 64, slice = Rect.new(120, 104, 792, 136) },
	HeaderLime = { id = "rbxassetid://132164983007102", w = 228, h = 64, slice = Rect.new(120, 104, 792, 136) },
	HeaderNavy = { id = "rbxassetid://92412943712961", w = 228, h = 64, slice = Rect.new(120, 104, 792, 136) },
	CloseSquare = { id = "rbxassetid://109843146228523", w = 50, h = 54, slice = nil },
	TopGold = { id = "rbxassetid://125054858043738", w = 218, h = 72, slice = Rect.new(136, 112, 738, 158) },
	TopSky = { id = "rbxassetid://87081317647718", w = 218, h = 72, slice = Rect.new(136, 112, 738, 158) },
	TopGrape = { id = "rbxassetid://134630397166393", w = 218, h = 72, slice = Rect.new(136, 112, 738, 158) },
	TopLime = { id = "rbxassetid://129765257196956", w = 218, h = 72, slice = Rect.new(136, 112, 738, 158) },
	TopRed = { id = "rbxassetid://71470496101384", w = 218, h = 72, slice = Rect.new(136, 112, 738, 158) },
	TileNavy = { id = "rbxassetid://140612043278893", w = 84, h = 88, slice = Rect.new(104, 96, 232, 214) },
	TileGold = { id = "rbxassetid://92165250403892", w = 84, h = 88, slice = Rect.new(104, 96, 232, 214) },
	TileSky = { id = "rbxassetid://79805785518018", w = 84, h = 88, slice = Rect.new(104, 96, 232, 214) },
	TileGrape = { id = "rbxassetid://79294287502121", w = 84, h = 88, slice = Rect.new(104, 96, 232, 214) },
	TileRed = { id = "rbxassetid://123050056719926", w = 84, h = 88, slice = Rect.new(104, 96, 232, 214) },
	TileLime = { id = "rbxassetid://97852780228241", w = 84, h = 88, slice = Rect.new(104, 96, 232, 214) },
	TicketGold = { id = "rbxassetid://88029512281967", w = 238, h = 92, slice = nil },
	TicketGrape = { id = "rbxassetid://121330538281344", w = 238, h = 92, slice = nil },
	MedalGrape = { id = "rbxassetid://111525134185834", w = 76, h = 79, slice = nil },
	MedalGold = { id = "rbxassetid://100820382489083", w = 76, h = 79, slice = nil },
	MedalSky = { id = "rbxassetid://89863327092764", w = 76, h = 79, slice = nil },
	MedalRed = { id = "rbxassetid://87246785377444", w = 76, h = 79, slice = nil },
	MedalLime = { id = "rbxassetid://139103878064318", w = 76, h = 79, slice = nil },
	PlusSquare = { id = "rbxassetid://128849781799665", w = 40, h = 44, slice = nil },
	ChevronGold = { id = "rbxassetid://90651569933783", w = 200, h = 62, slice = nil },
	ChevronRed = { id = "rbxassetid://129430856125192", w = 200, h = 62, slice = nil },
	ChevronSky = { id = "rbxassetid://114117591857825", w = 200, h = 62, slice = nil },
	ChevronGrape = { id = "rbxassetid://107519673634191", w = 200, h = 62, slice = nil },
	ChevronLime = { id = "rbxassetid://94860295894036", w = 200, h = 62, slice = nil },
	ChevronNavy = { id = "rbxassetid://78826883795151", w = 200, h = 62, slice = nil },
	WindowBody = { id = "rbxassetid://120939905289422", w = 92, h = 94, slice = Rect.new(120, 120, 248, 246) },
	WindowGold = { id = "rbxassetid://85622979055749", w = 200, h = 205, slice = Rect.new(144, 336, 656, 660) },
	WindowSky = { id = "rbxassetid://80543529065593", w = 200, h = 205, slice = Rect.new(144, 336, 656, 660) },
	WindowGrape = { id = "rbxassetid://78236602089462", w = 200, h = 205, slice = Rect.new(144, 336, 656, 660) },
	WindowRed = { id = "rbxassetid://98160289278758", w = 200, h = 205, slice = Rect.new(144, 336, 656, 660) },
	WindowLime = { id = "rbxassetid://105365611357032", w = 200, h = 205, slice = Rect.new(144, 336, 656, 660) },
	WindowNavy = { id = "rbxassetid://92059023612922", w = 200, h = 205, slice = Rect.new(144, 336, 656, 660) },
	-- Heist gadgets (2026-12-01, Art/GUIKit/Gadgets, tools/guikit/gadgets.py): the puzzles as drawn devices
	CableWhite = { id = "rbxassetid://119946209625677", w = 120, h = 18, slice = Rect.new(48, 32, 432, 40) },
	GadgetPlate = { id = "rbxassetid://130816190095391", w = 120, h = 121, slice = Rect.new(120, 120, 360, 348) },
	GadgetScreen = { id = "rbxassetid://108335438477444", w = 120, h = 103, slice = Rect.new(96, 96, 384, 292) },
	KeyCapWhite = { id = "rbxassetid://108078102169822", w = 76, h = 79, slice = Rect.new(88, 80, 216, 196) },
	LedOff = { id = "rbxassetid://120632320934287", w = 24, h = 24, slice = nil },
	LedWhite = { id = "rbxassetid://84213678867469", w = 24, h = 24, slice = nil },
	LockDial = { id = "rbxassetid://125173333391873", w = 196, h = 199, slice = nil },
	LockPick = { id = "rbxassetid://72728331120683", w = 16, h = 49, slice = nil },
	PadlockBody = { id = "rbxassetid://96289281965513", w = 220, h = 220, slice = nil }, -- UI.Icons Locked (2026-12-22; was 84246357779126, 220 x 255)
	PlugWhite = { id = "rbxassetid://116246346473064", w = 44, h = 47, slice = nil },
	PrintWhorl = { id = "rbxassetid://134083550765949", w = 98, h = 109, slice = nil },
	ScanPad = { id = "rbxassetid://127519565105158", w = 200, h = 253, slice = nil },
	Spark = { id = "rbxassetid://81637203458372", w = 124, h = 124, slice = nil },
	-- Gacha VFX (2026-12-01, Art/GUIKit/FX, tools/guikit/fx.py): card back and drawn particles (white = tinted)
	CardBack = { id = "rbxassetid://121733326809493", w = 156, h = 199, slice = nil },
	Coin = { id = "rbxassetid://134651078202994", w = 44, h = 44, slice = nil },
	Confetti1 = { id = "rbxassetid://73168118216973", w = 24, h = 12, slice = nil },
	Confetti2 = { id = "rbxassetid://125277839775099", w = 32, h = 28, slice = nil },
	Confetti3 = { id = "rbxassetid://86113422604970", w = 26, h = 24, slice = nil },
	GlowSoft = { id = "rbxassetid://113944231882191", w = 127, h = 127, slice = nil },
	Shockwave = { id = "rbxassetid://108770446744613", w = 128, h = 128, slice = nil },
	Twinkle = { id = "rbxassetid://126936553432919", w = 60, h = 60, slice = nil },
	-- Puzzles round 2 (2026-12-01, Art/GUIKit/Puzzles, tools/guikit/puzzles.py): separate drawn layers exported at their
	-- full canvas (never trimmed). LockDial2, the ZoneArcs and PickHand share one 240 box, centre on centre.
	LockDial2 = { id = "rbxassetid://84612818483072", w = 240, h = 240, slice = nil },
	ZoneArc60 = { id = "rbxassetid://111486618728163", w = 240, h = 240, slice = nil },
	ZoneArc45 = { id = "rbxassetid://101688195425286", w = 240, h = 240, slice = nil },
	ZoneArc32 = { id = "rbxassetid://130837826661035", w = 240, h = 240, slice = nil },
	ZoneArc22 = { id = "rbxassetid://140414995137615", w = 240, h = 240, slice = nil },
	PickHand = { id = "rbxassetid://131733745161529", w = 240, h = 240, slice = nil },
	DialHub = { id = "rbxassetid://122668022544116", w = 72, h = 72, slice = nil },
	Shackle = { id = "rbxassetid://116076500511202", w = 194, h = 184, slice = nil },
	PadlockBody2 = { id = "rbxassetid://116982894357774", w = 324, h = 260, slice = nil },
	GlassTube = { id = "rbxassetid://100490190803510", w = 72, h = 264, slice = Rect.new(136, 152, 152, 904) },
	ScreenPlain = { id = "rbxassetid://87632452766991", w = 144, h = 124, slice = Rect.new(144, 144, 432, 328) },
	WireEnd = { id = "rbxassetid://89934259004173", w = 194, h = 76, slice = nil },
	Socket = { id = "rbxassetid://119931972543867", w = 224, h = 76, slice = nil },
} :: { [string]: { id: string, w: number, h: number, slice: Rect? } }

local IS_PLAY = RunService:IsRunning()
local wired: { [Instance]: { [string]: boolean } } = setmetatable({}, { __mode = "k" }) :: any

-- true the first time (inst, what) is wired in this session; Play only (Edit has no live signals)
local function once(inst: Instance, what: string): boolean
	if not IS_PLAY then
		return false
	end
	local t = wired[inst]
	if not t then
		t = {}
		wired[inst] = t
	end
	if t[what] then
		return false
	end
	t[what] = true
	return true
end

-- UI 2.0 (2026-12-19): the retired limes (the theme accent #CBF23C and the old kit lime #B7F03A, set by controllers at
-- run time) follow the new colour jobs: a number in them is money, so cash yellow #FFD22E; a word takes the new lime
-- #A4EC3C (confirm, success, open).
local OLD_LIMES = { Color3.fromRGB(203, 242, 60), Color3.fromRGB(183, 240, 58) }
local CASH = Color3.fromRGB(255, 210, 46)
local LIME = Color3.fromRGB(164, 236, 60)
local function retheme(c: Color3, text: string?): Color3
	for _, old in OLD_LIMES do
		if math.abs(c.R - old.R) + math.abs(c.G - old.G) + math.abs(c.B - old.B) < 0.03 then
			return if text and string.find(text, "%d") then CASH else LIME
		end
	end
	return c
end
Kit.retheme = retheme

local function dark(c: Color3): boolean
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B < 0.35
end

-- A coloured piece (gold, lime, red): text on it is white, like the reference sheet. The old accent text read as
-- lime on gold (crate REVEAL ALL and x10, the ADMIN button), 2026-12-01.
local function onColour(piece: any): boolean
	local p = tostring(piece or "")
	return p:find("Gold") ~= nil or p:find("Lime") ~= nil or p:find("Red") ~= nil or p:find("Sky") ~= nil
		or p:find("Grape") ~= nil or p == "Ribbon" or p == "TabOn"
end

-- One font rule for every text in the game (developer, 2026-12-20: "fonts aren't sync ... Check every single GUI across
-- teh explorer itself"; picker "Luckiest Guy everywhere but sentences"): every word, name, number, price, label, timer,
-- button and title in Luckiest Guy; Fredoka One only for a full sentence (descriptions, tips, dialogue, credits), so long
-- lines stay readable on a phone. A sentence is mixed case with five words or more, or three or more ending in . ! ?,
-- or three or more past 32 letters (a word = two letters or more, so "T _ _ F T" and "1,840 / 3,000 XP" are labels).
-- Text in capitals is a label unless it runs past 40 letters. Overrides: KitDisplay (always Luckiest Guy), KitBody (always
-- Fredoka One). Typing boxes keep Fredoka One.
local function isSentence(text: string): boolean
	local plain = string.gsub(text, "<[^>]->", "")
	if not string.find(plain, "%l") then
		return #plain > 40
	end
	local words = 0
	for token in string.gmatch(plain, "%S+") do
		if string.find(token, "%a%a") then
			words += 1
		end
	end
	if words >= 5 then
		return true
	end
	if words >= 3 and (string.find(plain, "[%.%?!]%s*$") or #plain > 32) then
		return true
	end
	return false
end
Kit.isSentence = isSentence
local function isDisplay(label: Instance): boolean
	if label:GetAttribute("KitBody") or label:IsA("TextBox") then
		return false
	end
	if label:GetAttribute("KitDisplay") then
		return true
	end
	return not isSentence((label :: TextLabel).Text)
end

-- Scales that animate (pops, hovers, tilts, icon moves): not part of an element's resting size.
-- Glue (2026-12-02): a world overhead glued to its character (OverheadFixedSize) scales with distance as one piece, so its
-- rims must scale with it rather than keep a fixed screen weight.
local TRANSIENT_SCALES = { Pop = true, HoverPop = true, TiltScale = true, HoverScale = true, FxScale = true, PopScale = true, IconScale = true, Glue = true }

-- The UIScales between `node` and its ScreenGui (the ScreenGui's own included): offsets under them are multiplied by
-- their product, so a size measured in screen pixels has to be divided by it before it is written back as an offset.
-- restOnly leaves out the animating ones (the resting size).
local function scaleAbove(node: Instance, restOnly: boolean?): number
	local k = 1
	local n: Instance? = node
	while n do
		local s = n:FindFirstChildOfClass("UIScale")
		if s and not (restOnly and TRANSIENT_SCALES[s.Name]) then
			k *= s.Scale
		end
		if n:IsA("LayerCollector") then
			break
		end
		n = n.Parent
	end
	return math.max(k, 0.05)
end

-- The HUD column's scale on this screen (StarterPlayerScripts.HudClusterScale uses it): the 1080 px design canvas,
-- floored where the 76 px buttons would drop under a 44 px touch target. Edit reads its own viewport too: the Edit
-- copies carry Play's scales (2026-12-01, developer: "the icons looks big in my viewport but small in the test play").
function Kit.hudScale(): number
	local camera = workspace.CurrentCamera
	if not camera or camera.ViewportSize.Y <= 0 then
		return 1
	end
	return math.clamp(camera.ViewportSize.Y / 1080, 44 / 76, 1)
end

-- Rim weight (2026-12-01, developer: "The button inside the frame doesn't have the outline that the HUD buttons have,
-- I want them to have the same thickness ... PLEASE DO FOR ALL GUIs"). Every sliced piece draws its outline at the HUD
-- buttons' weight on screen (the art's 20 px at 4x times SLICE_SCALE times the HUD's scale), whatever UIScale its own
-- GUI runs at. Only a box too small for the piece's corners gets a thinner rim (crate odds bars). Measured on the
-- resting size: a pop or hover scale cancels out (the old fit read AbsoluteSize mid pop-in and kept a thin rim).
-- A 3D SurfaceGui keeps the design weight. In Play the fit follows the box and the screen.
local fitted: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any
-- A piece on a world board (BillboardGui) is fitted again at most REFIT_EVERY s apart (2026-12-17 night optimisation:
-- OverheadFixedSize rescales every overhead each frame as the camera moves, and each rescale refitted every piece on
-- it, though an even rescale leaves the fit as it was); a piece on the screen still follows at once.
local REFIT_EVERY = 0.3
local refitDue: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local refitLoop = false
local function fitSlice(img: ImageLabel | ImageButton, name: string)
	local p = Kit.PIECES[name]
	if not p or not p.slice then
		return
	end
	local lc = img:FindFirstAncestorWhichIsA("LayerCollector")
	local hud = if lc and lc:IsA("ScreenGui") then Kit.hudScale() else 1
	local k = Kit.SLICE_SCALE * hud / scaleAbove(img, true)
	if string.sub(name, 1, 6) == "Window" or string.sub(name, 1, 6) == "Header" then
		-- (UI 2.1: a window's header bar is part of the window, Kit.HEADER units tall in its own units, so it scales with
		-- the window rather than keeping the HUD's on-screen weight)
		k = Kit.SLICE_SCALE
	end
	local size = img.AbsoluteSize
	if size.X > 0 and size.Y > 0 then
		local full = scaleAbove(img)
		local cornersX = p.slice.Min.X + (p.w * 4 - p.slice.Max.X)
		local cornersY = p.slice.Min.Y + (p.h * 4 - p.slice.Max.Y)
		k = math.min(k, size.X / full / cornersX, size.Y / full / cornersY)
	end
	if math.abs(img.SliceScale - k) > 0.0005 then
		img.SliceScale = k
	end
	if IS_PLAY and fitted[img] == nil then
		local world = lc ~= nil and lc:IsA("BillboardGui")
		img:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local current = fitted[img]
			if not current then
				return
			elseif not world then
				fitSlice(img, current)
				return
			end
			refitDue[img] = true
			if not refitLoop then
				refitLoop = true
				task.delay(REFIT_EVERY, function()
					refitLoop = false
					local batch = refitDue
					refitDue = setmetatable({}, { __mode = "k" }) :: any
					for due in batch do
						local n = fitted[due]
						if n and due.Parent then
							fitSlice(due :: any, n)
						end
					end
				end)
			end
		end)
	end
	fitted[img] = name
end
if IS_PLAY then
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			for img, name in fitted do
				fitSlice(img :: any, name)
			end
		end)
	end
end

local function isText(o: Instance): boolean
	return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
end

-- In a ZIndexBehavior.Global GUI a child is NOT drawn above its parent by default (measured: with
-- everything at ZIndex 1, three of six HUD column icons drew under the kit image). There the skin
-- sits at the element's own ZIndex and everything inside the element is lifted above it.
local function isGlobal(o: Instance): boolean
	local lc = o:FindFirstAncestorWhichIsA("LayerCollector")
	return lc ~= nil and lc.ZIndexBehavior == Enum.ZIndexBehavior.Global
end

local function liftContents(o: GuiObject, above: number)
	for _, d in o:GetDescendants() do
		if d:IsA("GuiObject") and d.Name ~= "KitSkin" and d.ZIndex < above then
			d.ZIndex = above
		end
	end
end

local function hasLayout(o: Instance): boolean
	return o:FindFirstChildWhichIsA("UIListLayout") ~= nil or o:FindFirstChildWhichIsA("UIGridLayout") ~= nil
		or o:FindFirstChildWhichIsA("UIPageLayout") ~= nil or o:FindFirstChildWhichIsA("UITableLayout") ~= nil
end

function Kit.setImage(img: ImageLabel | ImageButton, name: string)
	local p = Kit.PIECES[name]
	assert(p, "unknown kit piece " .. name)
	img.Image = p.id
	if p.slice then
		img.ScaleType = Enum.ScaleType.Slice
		img.SliceCenter = p.slice
		fitSlice(img, name)
	else
		img.ScaleType = Enum.ScaleType.Fit
		fitted[img] = nil
	end
end

-- The element's own rim would draw around the skin, so it goes: every UIStroke on a frame (a frame's
-- Contextual stroke is its border too), only Border strokes on a text element (its Contextual one is
-- the text outline). Kept (disabled) because some controllers fade it, and a skin on a frame with no
-- background follows THAT fade.
local function hideRim(o: Instance)
	local text = isText(o)
	for _, s in o:GetChildren() do
		if s:IsA("UIStroke") and s.Name ~= "KitStroke" and (not text or s.ApplyStrokeMode == Enum.ApplyStrokeMode.Border) then
			s.Enabled = false
		end
	end
end

-- A UICorner on a 9-sliced image rounds EVERY slice (measured: a 3x3 grid of blobs), so an element
-- whose own picture is the kit image loses its corner radius. Kept at 0 rather than destroyed.
local function flattenCorners(o: Instance)
	for _, c in o:GetChildren() do
		if c:IsA("UICorner") then
			c.CornerRadius = UDim.new(0, 0)
		end
	end
end

local function hideOwn(o: GuiObject)
	if o:IsA("CanvasGroup") then
		-- A UIGradient on a CanvasGroup would hide the whole group, children included, so its own
		-- background is held clear instead (a fade restoring it is undone in the same frame). The
		-- group fades its skin through GroupTransparency.
		local stale = o:FindFirstChild("KitHide")
		if stale then
			stale:Destroy() -- left from when this element was a Frame (the map frames became CanvasGroups)
		end
		o.BackgroundTransparency = 1
		if once(o, "clear") then
			o:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
				if o.BackgroundTransparency < 1 then
					o.BackgroundTransparency = 1
				end
			end)
		end
		return
	end
	for _, g in o:GetChildren() do
		if g:IsA("UIGradient") and g.Name ~= "KitHide" then
			g.Enabled = false
		end
	end
	local hide = o:FindFirstChild("KitHide") :: UIGradient?
	if not hide then
		local g = Instance.new("UIGradient")
		g.Name = "KitHide"
		g.Transparency = NumberSequence.new(1)
		g.Parent = o
	end
end

local function padOf(o: Instance): (UDim, UDim, UDim, UDim)
	local p = o:FindFirstChildWhichIsA("UIPadding")
	if not p then
		return UDim.new(), UDim.new(), UDim.new(), UDim.new()
	end
	return p.PaddingLeft, p.PaddingRight, p.PaddingTop, p.PaddingBottom
end

-- A child sized 1,1 lands in the PADDED box; undo the element's own padding so the skin and the
-- text box cover the whole element.
local function fill(child: GuiObject, o: Instance)
	local l, r, t, b = padOf(o)
	child.AnchorPoint = Vector2.zero
	child.Position = UDim2.new(-l.Scale, -l.Offset, -t.Scale, -t.Offset)
	child.Size = UDim2.new(1 + l.Scale + r.Scale, l.Offset + r.Offset, 1 + t.Scale + b.Scale, t.Offset + b.Offset)
end

-- Fade source for a skin: the element's background, and its rim too when it had no background
-- (popups that fade only their UIStroke). The resting value is the LOWEST transparency seen so far.
-- Until the source has ever been below 1 the skin is left fully visible: an element skinned with a
-- clear background on purpose must never vanish, and a card a controller builds at 1 and fades in
-- shows its skin at once, then fades out with the card.
local function followFade(o: GuiObject, skin: ImageLabel)
	if o:IsA("CanvasGroup") then
		return
	end
	local rest = math.min(o:GetAttribute("KitRestBT") :: number? or 1, o.BackgroundTransparency)
	local function sync()
		local bt = o.BackgroundTransparency
		rest = math.min(rest, bt)
		if rest < 0.99 then
			skin.ImageTransparency = math.clamp((bt - rest) / (1 - rest), 0, 1)
		end
	end
	o:GetPropertyChangedSignal("BackgroundTransparency"):Connect(sync)
	local rim = o:FindFirstChildWhichIsA("UIStroke")
	if rest >= 0.99 and rim and rim.Name ~= "KitStroke" then
		-- no background of its own: the rim is the fade source
		local restRim = math.min(o:GetAttribute("KitRestRim") :: number? or 1, rim.Transparency)
		local function syncRim()
			restRim = math.min(restRim, rim.Transparency)
			if restRim < 0.99 then
				skin.ImageTransparency = math.clamp((rim.Transparency - restRim) / (1 - restRim), 0, 1)
			end
		end
		rim:GetPropertyChangedSignal("Transparency"):Connect(syncRim)
		syncRim()
		return
	end
	sync()
end

local function styleStroke(label: TextLabel | TextButton | TextBox)
	local s = label:FindFirstChild("KitStroke") :: UIStroke?
	if not s then
		-- reuse the label's own text outline (controllers address it by name, e.g. toolName.UIStroke)
		for _, c in label:GetChildren() do
			if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
				s = c
				break
			end
		end
	end
	if not s then
		local n = Instance.new("UIStroke")
		n.Name = "KitStroke"
		n.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		n.LineJoinMode = Enum.LineJoinMode.Round
		n.Parent = label
		s = n
	end
	local stroke = s :: UIStroke
	stroke.Color = Kit.OUTLINE
	stroke.Thickness = Kit.STROKE
	stroke.Transparency = label.TextTransparency
end

local function pad(label: Instance)
	local had = label:FindFirstChildWhichIsA("UIPadding")
	if had then
		-- (a kit pad carried by a template that was re-sized since: a box too short for its text and padding drops the
		-- vertical padding, so a 18 px slot number is never squeezed into 10)
		if had.Name == "KitPad" and label:IsA("GuiObject") and (label :: GuiObject).Size.Y.Scale == 0
			and (label :: GuiObject).Size.Y.Offset < Kit.MIN_TEXT + Kit.PAD_Y * 2 then
			had.PaddingTop, had.PaddingBottom = UDim.new(), UDim.new()
		end
		return
	end
	local p = Instance.new("UIPadding")
	p.Name = "KitPad"
	-- (UI 2.0, 2026-12-19: a label narrower than 30 px, a slot number or a map letter, gets no side padding: 8 px a side
	-- left the hotbar's 20 px number box 4 px of room)
	local narrow = label:IsA("GuiObject") and (label :: GuiObject).Size.X.Scale == 0 and (label :: GuiObject).Size.X.Offset < 30
	p.PaddingLeft = UDim.new(0, if narrow then 0 else Kit.PAD_X)
	p.PaddingRight = UDim.new(0, if narrow then 0 else Kit.PAD_X)
	-- a box too short for the text and its padding keeps the text centred instead of squeezing it
	local tall = not label:IsA("GuiObject") or (label :: GuiObject).Size.Y.Scale > 0
		or (label :: GuiObject).Size.Y.Offset >= Kit.MIN_TEXT + Kit.PAD_Y * 2
	p.PaddingTop = UDim.new(0, if tall then Kit.PAD_Y else 0)
	p.PaddingBottom = UDim.new(0, if tall then Kit.PAD_Y else 0)
	p.Parent = label
end

-- Display words never clip (UI 2.0): Luckiest Guy runs wider than Fredoka One, so a display label scales its text down
-- to its box, from its own size to the 14 px floor (a UITextSizeConstraint caps TextScaled at the designed size).
function Kit.fitText(label: TextLabel | TextButton | TextBox)
	if label:IsA("TextBox") then
		return
	end
	-- one size constraint per label: reuse one the label already carries (mirrorText makes one for TextScaled text)
	local c = label:FindFirstChildWhichIsA("UITextSizeConstraint")
	if not c then
		local n = Instance.new("UITextSizeConstraint")
		n.Name = "KitFit"
		n.MaxTextSize = math.max(label.TextSize, Kit.MIN_TEXT)
		n.Parent = label
		c = n
	elseif c.Name == "KitFit" then
		c.MaxTextSize = math.max(label.TextSize, Kit.MIN_TEXT)
	end
	local fit = c :: UITextSizeConstraint
	fit.MinTextSize = math.min(Kit.MIN_FIT, fit.MaxTextSize)
	label:SetAttribute("KitFitOn", true) -- (the mirror's sync keeps TextScaled on from this, whatever its constraint is named)
	label.TextScaled = true
end

-- Fredoka One (or the display face), dark outline, centred both ways, padded. Keeps the label's weight and size.
-- The face a label should wear under the rule above.
function Kit.faceFor(label: TextLabel | TextButton | TextBox): Font
	return if isDisplay(label) then Font.new(Kit.DISPLAY) else Font.new(Kit.FONT)
end

-- Fonts only (world signs and screens, whose layout and colours are part of the art): the rule's face, kept when a
-- script or the text changes later.
function Kit.font(label: TextLabel | TextButton | TextBox)
	if label:GetAttribute("KitSkip") then
		return
	end
	local function sync()
		local want = Kit.faceFor(label)
		if label.FontFace.Family ~= want.Family then
			label.FontFace = want
		end
	end
	sync()
	if once(label, "font") then
		label:GetPropertyChangedSignal("FontFace"):Connect(sync)
		label:GetPropertyChangedSignal("Text"):Connect(sync)
	end
end

-- Luckiest Guy draws its capitals 0.14 of the text size above the middle of the line (measured 2026-12-20 in Studio at
-- 100 px: the H's middle 14 px over the box's; Fredoka One sits within 1 px). So every display label looked high on its
-- button or header (developer, 2026-12-20: "The labels for each button or header, they are not vertically aligned in teh
-- center"). Kit.ink moves the text down by that much through its UIPadding (top + d, bottom - d: the box keeps its
-- height, so scaled text keeps its size). The shift is remembered in the attribute KitInk (d, the top and the bottom it
-- left), so a later write by anyone (a script zeroing the padding) is read as the new base and shifted again.
Kit.INK = 0.14
local function inkBase(label: Instance, p: UIPadding): (number, number)
	local st = label:GetAttribute("KitInk")
	local top, bottom = p.PaddingTop.Offset, p.PaddingBottom.Offset
	if typeof(st) == "Vector3" and top == st.Y and bottom == st.Z then
		return top - st.X, bottom + st.X
	end
	return top, bottom
end
function Kit.ink(label: TextLabel | TextButton | TextBox)
	local p = label:FindFirstChildWhichIsA("UIPadding")
	if not p or label:IsA("TextBox") then
		return
	end
	local top, bottom = inkBase(label, p)
	local d = 0
	if label.FontFace.Family == Kit.DISPLAY then
		local fit = label:FindFirstChildWhichIsA("UITextSizeConstraint")
		local cap = if label.TextScaled and fit then fit.MaxTextSize else label.TextSize
		local size = if label.TextBounds.Y > 0 then math.min(label.TextBounds.Y, cap) else cap
		d = math.round(Kit.INK * size)
	end
	if p.PaddingTop.Offset ~= top + d or p.PaddingBottom.Offset ~= bottom - d then
		p.PaddingTop = UDim.new(p.PaddingTop.Scale, top + d)
		p.PaddingBottom = UDim.new(p.PaddingBottom.Scale, bottom - d)
	end
	label:SetAttribute("KitInk", Vector3.new(d, top + d, bottom - d))
end
local function watchInk(label: TextLabel | TextButton | TextBox)
	if not once(label, "ink") then
		return
	end
	local queued = false
	local function later()
		if not queued then
			queued = true
			task.defer(function()
				queued = false
				if label.Parent then
					Kit.ink(label)
				end
			end)
		end
	end
	label:GetPropertyChangedSignal("TextBounds"):Connect(later)
	label:GetPropertyChangedSignal("FontFace"):Connect(later)
	local p = label:FindFirstChildWhichIsA("UIPadding")
	if p then
		p:GetPropertyChangedSignal("PaddingTop"):Connect(later)
		p:GetPropertyChangedSignal("PaddingBottom"):Connect(later)
	end
end

function Kit.text(label: TextLabel | TextButton | TextBox)
	if label:GetAttribute("KitSkip") then
		return
	end
	local display = isDisplay(label)
	label.FontFace = if display then Font.new(Kit.DISPLAY) else Font.new(Kit.FONT, label.FontFace.Weight, label.FontFace.Style)
	if not label.TextScaled and label.TextSize < Kit.MIN_TEXT then
		label.TextSize = Kit.MIN_TEXT
	end
	if display then
		Kit.fitText(label)
	end
	if once(label, "font") then
		-- the rule holds when a controller sets its own font later or the words change from a name to a sentence
		local function follow()
			local isWord = isDisplay(label)
			local want = if isWord then Font.new(Kit.DISPLAY) else Font.new(Kit.FONT)
			if label.FontFace.Family ~= want.Family then
				label.FontFace = want
			end
			if isWord and not label:IsA("TextBox") and label:GetAttribute("KitFitOn") ~= true then
				Kit.fitText(label)
			end
		end
		label:GetPropertyChangedSignal("FontFace"):Connect(follow)
		label:GetPropertyChangedSignal("Text"):Connect(follow)
	end
	-- KitKeepAlign: a caption or value that lines up with its row (heist card: caption left, value right; 2026-12-01)
	if not label:GetAttribute("KitKeepAlign") then
		label.TextXAlignment = Enum.TextXAlignment.Center
	end
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextStrokeTransparency = 1
	label.TextColor3 = retheme(label.TextColor3, label.Text)
	if label.Name ~= "KitText" and once(label, "retheme") then
		-- a controller that colours the label later (prices, states) still lands on the new jobs
		label:GetPropertyChangedSignal("TextColor3"):Connect(function()
			local c = retheme(label.TextColor3, label.Text)
			if c ~= label.TextColor3 then
				label.TextColor3 = c
			end
		end)
	end
	local holder = label.Parent
	if label.Name ~= "KitText" and holder and onColour(holder:GetAttribute("KitPiece")) and not dark(label.TextColor3) then
		label.TextColor3 = Color3.new(1, 1, 1)
	end
	styleStroke(label)
	if dark(label.TextColor3) then
		-- dark text under a dark outline is a blur: dark labels keep a clean edge
		((label:FindFirstChild("KitStroke") or label:FindFirstChildWhichIsA("UIStroke")) :: UIStroke).Thickness = 0
	end
	pad(label)
	Kit.ink(label)
	watchInk(label)
	Kit.liftChild(label)
	local stroke = label:FindFirstChild("KitStroke") :: UIStroke?
	if stroke and once(label, "stroke") then
		label:GetPropertyChangedSignal("TextTransparency"):Connect(function()
			(stroke :: UIStroke).Transparency = label.TextTransparency
		end)
	end
end

-- Text on the face, not the box (2026-12-02, developer: "Align the text vertically center on the box/pills"). Buttons,
-- pills and tags carry a darker lip under their face, so the face's middle sits above the box's: by LIP_SHIFT art pixels
-- (measured on the 4x art: outline 20 to 24 rows above the face, lip, outline and shadow 48 to 52 below) times the
-- piece's SliceScale, which the kit fits per box (corners keep one size). The mirrored text gets twice that as extra
-- bottom padding, so its middle moves up onto the face; re-done when the piece or its slice scale changes.
local LIP_SHIFT = { Button = 19, Pill = 17, Tag = 6, Tab = 8 } -- UI 2.0 art (2026-12-19): (below - above) / 2 in 4x rows
local function lipShift(piece: any): number?
	if typeof(piece) ~= "string" then
		return nil
	end
	for prefix, shift in LIP_SHIFT do
		if string.sub(piece, 1, #prefix) == prefix then
			return shift
		end
	end
	return nil
end
local function liftText(o: GuiObject, label: TextLabel)
	local padding = label:FindFirstChildWhichIsA("UIPadding")
	local skin = if o:GetAttribute("KitOwnImage") then o else o:FindFirstChild("KitSkin")
	if not padding or not (skin and (skin:IsA("ImageLabel") or skin:IsA("ImageButton"))) or o:GetAttribute("KitIcon") then
		return -- (an icon tile places its own label: iconTile)
	end
	local shift = lipShift(o:GetAttribute("KitPiece"))
	local top = inkBase(label, padding)
	local extra = if shift then math.floor(2 * shift * (skin :: ImageLabel).SliceScale + 0.5) else 0
	-- (2026-12-22: a tag or pill too short for its text, the padding and the lip keeps the lip's room only: a crate's
	-- "28%" had 9 px of a 22 px tag and was cut)
	if o.Size.Y.Scale == 0 and o.Size.Y.Offset < Kit.MIN_TEXT + Kit.PAD_Y * 2 + extra then
		top = 0
	end
	padding.PaddingTop = UDim.new(0, top)
	padding.PaddingBottom = UDim.new(0, top + extra)
	Kit.ink(label)
end

-- A word in its own label that fills a lipped piece (HINT, CLOSE, BEST VALUE, a rarity tag) is lifted onto the face like
-- the piece's own text (2026-12-22, developer: "the text not being aligned vertically"): it sat 2 to 3 px low.
function Kit.liftChild(label: TextLabel | TextButton | TextBox)
	local o = label.Parent
	if not label:IsA("TextLabel") or label.Name == "KitText" or not (o and o:IsA("GuiObject")) or label.Size ~= UDim2.fromScale(1, 1)
		or label.Position ~= UDim2.new() or not lipShift(o:GetAttribute("KitPiece")) then
		return
	end
	liftText(o, label)
	if once(label, "lift") then
		local function again()
			liftText(o, label)
		end
		o:GetAttributeChangedSignal("KitPiece"):Connect(again)
		local skin = if o:GetAttribute("KitOwnImage") then o else o:FindFirstChild("KitSkin")
		if skin then
			skin:GetPropertyChangedSignal("SliceScale" :: any):Connect(again)
		end
	end
end

-- Icon tiles (2026-12-08 evening, developer: "It looks very cluttered. I'd prefer we have icons"): an element with a
-- KitIcon attribute (an image id) draws that picture on its face and its text as a one-word label under it; with no
-- text the picture fills the face. A controller swaps the picture by setting the attribute.
local function iconTile(o: GuiObject, label: TextLabel)
	local id = o:GetAttribute("KitIcon")
	local icon = o:FindFirstChild("KitIcon") :: ImageLabel?
	if typeof(id) ~= "string" or id == "" then
		if icon then
			icon:Destroy()
			fill(label, o)
		end
		return
	end
	if not icon then
		local n = Instance.new("ImageLabel")
		n.Name = "KitIcon"
		n.BackgroundTransparency = 1
		n.Active = false
		n.ScaleType = Enum.ScaleType.Fit
		n.AnchorPoint = Vector2.new(0.5, 0)
		n.Parent = o
		icon = n
	end
	local picture = icon :: ImageLabel
	picture.Image = id
	picture.ZIndex = label.ZIndex
	local worded = o.Text ~= ""
	picture.Position = UDim2.fromScale(0.5, if worded then 0.08 else 0.1)
	picture.Size = UDim2.fromScale(0.86, if worded then 0.5 else 0.66)
	if worded then
		label.AnchorPoint = Vector2.zero
		label.Position = UDim2.fromScale(0, 0.54)
		label.Size = UDim2.fromScale(1, 0.32)
		local padding = label:FindFirstChildWhichIsA("UIPadding")
		if padding then
			padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 1), UDim.new(0, 1)
			padding.PaddingTop, padding.PaddingBottom = UDim.new(), UDim.new()
			Kit.ink(label)
		end
	end
end

-- Redraw a skinned element's own text above its skin.
local function mirrorText(o: TextLabel | TextButton)
	local m = o:FindFirstChild("KitText") :: TextLabel?
	if not m then
		local n = Instance.new("TextLabel")
		n.Name = "KitText"
		n.BackgroundTransparency = 1
		n.Active = false
		n.Parent = o
		m = n
	end
	local label = m :: TextLabel
	label.ZIndex = if isGlobal(o) then o.ZIndex + 2 else 2
	fill(label, o)
	local function sync()
		label.Text = o.Text
		label.RichText = o.RichText
		-- kit buttons carry white text with the dark outline, like the reference sheet (on a coloured piece, all text)
		label.TextColor3 = if dark(o.TextColor3) or onColour(o:GetAttribute("KitPiece")) then Color3.new(1, 1, 1) else retheme(o.TextColor3, o.Text)
		label.TextSize = o.TextSize
		local fit = label:FindFirstChildWhichIsA("UITextSizeConstraint")
		local fitting = label:GetAttribute("KitFitOn") == true
		label.TextScaled = o.TextScaled or fitting
		if fit and fitting and not o.TextScaled then
			fit.MaxTextSize = math.max(o.TextSize, Kit.MIN_TEXT)
		end
		label.TextWrapped = o.TextWrapped
		label.TextTransparency = o.TextTransparency
		label.Visible = o.Text ~= ""
	end
	sync()
	if o.TextScaled and not label:FindFirstChildWhichIsA("UITextSizeConstraint") then
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = math.max(o.TextSize, 14)
		c.Parent = label
	end
	Kit.text(label)
	liftText(o, label)
	iconTile(o, label)
	if once(o, "mirror") then
		local function tile()
			iconTile(o, label)
		end
		o:GetPropertyChangedSignal("Text"):Connect(tile)
		o:GetAttributeChangedSignal("KitIcon"):Connect(tile)
		for _, prop in { "Text", "RichText", "TextColor3", "TextSize", "TextScaled", "TextWrapped", "TextTransparency" } do
			o:GetPropertyChangedSignal(prop :: any):Connect(sync)
		end
		o:GetAttributeChangedSignal("KitPiece"):Connect(sync) -- a state swap (Kit.set) changes the piece under it
		o:GetAttributeChangedSignal("KitPiece"):Connect(function()
			liftText(o, label)
		end)
		local skin = o:FindFirstChild("KitSkin")
		if skin and (skin:IsA("ImageLabel") or skin:IsA("ImageButton")) then
			skin:GetPropertyChangedSignal("SliceScale"):Connect(function()
				liftText(o, label)
			end)
		end
	end
end

-- Sibling skin for an element that runs a layout: follows its box and visibility.
local SCROLL_RIM = 5 -- px: a scrolling list's drawn rim, outside its box

local function backSkin(o: GuiObject, name: string): ImageLabel?
	local parent = o.Parent
	if not parent or not parent:IsA("GuiBase2d") or hasLayout(parent) then
		return nil
	end
	local key = "KitBack_" .. o.Name
	local back = parent:FindFirstChild(key) :: ImageLabel?
	if not back then
		local n = Instance.new("ImageLabel")
		n.Name = key
		n.BackgroundTransparency = 1
		n.Active = false
		n.Parent = parent
		back = n
	end
	local skin = back :: ImageLabel
	if isGlobal(o) then
		-- Global: a sibling one below could tie with the panel's own skin and vanish behind it, so the back shares the
		-- element's level. A tie in Global draws the LATER one in the tree on top: the element is moved after its back
		-- once, so its items (cards made at run time included) draw over the frame (2026-12-01: the weapon grid's frame
		-- covered the cards when the contents were lifted instead; run time cards keep their template's level).
		skin.ZIndex = o.ZIndex
		if (back :: Instance):GetAttribute("KitOrdered") == nil then
			(back :: Instance):SetAttribute("KitOrdered", true)
			o.Parent = nil
			o.Parent = parent
		end
	else
		skin.ZIndex = o.ZIndex - 1
	end
	Kit.setImage(skin, name)
	-- A scrolling list cuts its items at its own box: the drawn rim sits just outside that box, so the cut is the frame's
	-- inner edge (2026-12-01, developer: "The bottom skin palette isn't cleanly cut by the inner frame": the tiles ran
	-- over the rim before the cut).
	-- KitBackOutset (attribute, px): an inner frame drawn this far outside its list, so the items keep a margin from
	-- the frame's rim (2026-12-01, "Utilise inner frames inside of GUIs": the weapon grid, loadout, quest list, stats)
	local outset = o:GetAttribute("KitBackOutset")
	local grow = if typeof(outset) == "number" then outset elseif o:IsA("ScrollingFrame") then SCROLL_RIM else 0
	local function sync()
		-- 2026-12-01: in screen pixels over the UIScales above (the skins card's well came out a size smaller than
		-- the well under its ResponsiveScale, so the tiles stuck out of the inner frame)
		local pa = (parent :: GuiBase2d).AbsolutePosition
		local k = scaleAbove(parent)
		skin.AnchorPoint = Vector2.zero
		skin.Position = UDim2.fromOffset((o.AbsolutePosition.X - pa.X) / k - grow, (o.AbsolutePosition.Y - pa.Y) / k - grow)
		skin.Size = UDim2.fromOffset(o.AbsoluteSize.X / k + grow * 2, o.AbsoluteSize.Y / k + grow * 2)
		skin.Visible = o.Visible
	end
	if IS_PLAY then
		if once(o, "back") then
			o:GetPropertyChangedSignal("AbsolutePosition"):Connect(sync)
			o:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
			o:GetPropertyChangedSignal("Visible"):Connect(sync)
			sync()
		end
	else
		-- Edit: mirror the element's own layout so it scales with the viewport
		local k = scaleAbove(parent)
		skin.AnchorPoint = o.AnchorPoint
		skin.Position = o.Position + UDim2.fromOffset(grow * (o.AnchorPoint.X * 2 - 1), grow * (o.AnchorPoint.Y * 2 - 1))
		skin.Size = UDim2.fromOffset(o.AbsoluteSize.X / k + grow * 2, o.AbsoluteSize.Y / k + grow * 2)
		skin.Visible = o.Visible
	end
	return skin
end

-- noText: the element's text is replaced by the picture (a "★" label becomes a star image).
-- tint: the piece (use a *White one) takes the element's own BackgroundColor3 and follows it, for
--   colours that carry meaning (wire colours, memory pads lighting up, rarity, active tab).
-- hook(o): runs after skinning (Edit and Play) to wire states such as Slot -> SlotSelected.
-- noFade: the element's BackgroundTransparency means STATE, not a fade (shop tabs: 0 selected, 0.3
--   not), so the skin stays opaque and a hook swaps the piece instead.
-- always: an element skinned with a clear background on purpose (no rim either) shows its skin at
--   once; without it such an element is treated as a popup waiting to fade in.
-- behind: the element's own picture is CONTENT (a weapon icon on a dark tile): the skin goes behind
--   it as a sibling and the picture stays.
-- only: the rule matches elements of this class only ("TextBox", "TextButton", "Frame").
export type Opts = { noText: boolean?, tint: boolean?, noFade: boolean?, always: boolean?, behind: boolean?, only: string?, hook: ((GuiObject) -> ())? }

local function followTint(o: GuiObject, img: ImageLabel | ImageButton)
	img.ImageColor3 = o.BackgroundColor3
	if once(img, "tint") then
		o:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
			img.ImageColor3 = o.BackgroundColor3
		end)
	end
end

-- Put kit piece `name` on element `o`. Safe to call again. Returns true when the element's text is
-- now drawn by the kit (mirrored or replaced), so the caller does not restyle it.
function Kit.skin(o: GuiObject, name: string, opts: Opts?): boolean
	local options = opts or {}
	-- carried so a clone of this element can be re-skinned the same way (see applyOne)
	o:SetAttribute("KitNoText", if options.noText then true else nil)
	o:SetAttribute("KitTint", if options.tint then true else nil)
	o:SetAttribute("KitNoFade", if options.noFade then true else nil)
	o:SetAttribute("KitBehind", if options.behind then true else nil)
	if o:GetAttribute("KitRestBT") == nil then
		o:SetAttribute("KitRestBT", o.BackgroundTransparency)
		local rim = o:FindFirstChildWhichIsA("UIStroke")
		if rim then
			o:SetAttribute("KitRestRim", rim.Transparency)
		end
	end
	o:SetAttribute("KitPiece", name)
	hideRim(o)

	if (o:IsA("ImageLabel") or o:IsA("ImageButton")) and (o.Image == "" or o:GetAttribute("KitOwnImage")) then
		Kit.setImage(o :: any, name)
		o:SetAttribute("KitOwnImage", true)
		o.BackgroundTransparency = 1
		flattenCorners(o)
		if isGlobal(o) then
			liftContents(o, o.ZIndex + 1)
		end
		if options.tint then
			followTint(o, o :: any)
		else
			(o :: ImageLabel).ImageColor3 = Color3.new(1, 1, 1) -- an earlier tinted rule must not linger
		end
		if options.hook then
			options.hook(o)
		end
		return false
	end

	if hasLayout(o) or o:IsA("TextBox") or options.behind then
		-- a layout would place a child skin like an item, and a child skin would cover a TextBox's typed
		-- text: clear only the background, keep the text, skin from behind as a sibling
		o.BackgroundTransparency = 1
		local back = backSkin(o, name)
		if back and options.tint then
			followTint(o, back)
		elseif back then
			back.ImageColor3 = Color3.new(1, 1, 1)
		end
		if options.hook then
			options.hook(o)
		end
		return false
	end

	local skin = o:FindFirstChild("KitSkin") :: ImageLabel?
	if not skin then
		local n = Instance.new("ImageLabel")
		n.Name = "KitSkin"
		n.BackgroundTransparency = 1
		n.Active = false
		n.ZIndex = -1
		n.Parent = o
		skin = n
	end
	local s = skin :: ImageLabel
	Kit.setImage(s, name)
	fill(s, o)
	hideOwn(o)
	if isGlobal(o) then
		s.ZIndex = o.ZIndex
		liftContents(o, o.ZIndex + 1)
	else
		s.ZIndex = -1
	end
	if options.always then
		o:SetAttribute("KitAlways", true)
	end
	-- Built fully clear (no background, no visible rim): it is a popup waiting to fade in, so its skin
	-- starts hidden too, in Edit as in Play. KitAlways (rule option `always`) keeps it visible.
	local rim = o:FindFirstChildWhichIsA("UIStroke")
	local rimClear = rim == nil or rim.Name == "KitStroke" or (o:GetAttribute("KitRestRim") :: number? or rim.Transparency) >= 0.99
	-- an image element whose own picture was its look (UITheme close buttons, chrome) is not a popup
	local ownPicture = (o:IsA("ImageLabel") or o:IsA("ImageButton")) and (o :: ImageLabel).Image ~= ""
		and (o :: ImageLabel).ImageTransparency < 0.99
	if not o:GetAttribute("KitAlways") and not ownPicture and (o:GetAttribute("KitRestBT") :: number) >= 0.99 and rimClear and not o:IsA("CanvasGroup") then
		s.ImageTransparency = 1
	elseif not IS_PLAY then
		-- Edit only: in Play a skin at 1 may be a hidden panel mid-fade (Transitions owns it)
		s.ImageTransparency = 0
	end
	if options.tint then
		followTint(o, s)
	else
		s.ImageColor3 = Color3.new(1, 1, 1)
	end
	if not options.noFade and once(s, "fade") then
		followFade(o, s)
	end
	local drawn = false
	if isText(o) and not o:IsA("TextBox") then
		drawn = true
		if not options.noText then
			mirrorText(o :: any)
		end
	end
	if options.hook then
		options.hook(o)
	end
	return drawn
end

-- Swap the piece on an already skinned element (hover, selected, open/sealed...).
function Kit.set(o: GuiObject, name: string)
	if o:GetAttribute("KitOwnImage") then
		Kit.setImage(o :: any, name)
	else
		local s = o:FindFirstChild("KitSkin")
		if s then
			Kit.setImage(s :: ImageLabel, name)
		end
	end
	o:SetAttribute("KitPiece", name)
end

-- UI 2.1 window header (2026-12-20, developer: "complete redesign from all of it", with a reference whose windows carry
-- a full-width coloured header bar: the window's icon, its title on the left, a square red close on the right). One
-- header bar (Header<Colour>, gold-rimmed, colour by job) per window:
--   mode "above" (default): the bar sits on the window's top edge, overlapping it by 12 units; nothing inside moves.
--   mode "inset": the bar takes the window's own top row (a title bar of that height), whose chips stay on it.
-- The old ribbon and title are hidden (a TextLabel title is mirrored, so a controller that renames the window still
-- works); the close button keeps its place in the tree (controllers hold it by path), only its spot and art change.
Kit.HEADER = 64
Kit.HEADER_OVERLAP = 12
export type WindowOpts = {
	mode: string?,
	overlap: number?,
	height: number?,
	width: number?,
	top: number?,
	close: GuiButton?,
	hide: { Instance }?,
	raise: { GuiObject }?,
}
local function placeOnHeader(o: GuiObject, frame: GuiObject, header: GuiObject, xFromRight: number)
	-- the header's right end, in o's parent's units (uniform scales cancel out)
	local parent = o.Parent
	if not (parent and parent:IsA("GuiBase2d")) or header.AbsoluteSize.X <= 0 then
		return false
	end
	local k = scaleAbove(frame, false)
	local ha, pa = header.AbsolutePosition, (parent :: GuiBase2d).AbsolutePosition
	local hs = header.AbsoluteSize
	o.AnchorPoint = Vector2.new(1, 0.5)
	o.Position = UDim2.fromOffset(math.round((ha.X + hs.X - pa.X) / k - xFromRight), math.round((ha.Y + hs.Y / 2 - pa.Y) / k - 3))
	return true
end
function Kit.window(frame: GuiObject, colour: string, title: string | TextLabel, iconName: string?, opts: WindowOpts?)
	local options = opts or {}
	local mode = options.mode or "above"
	local height = options.height or Kit.HEADER
	local global = isGlobal(frame)
	local header = frame:FindFirstChild("KitHeader") :: ImageLabel?
	if not header then
		local n = Instance.new("ImageLabel")
		n.Name = "KitHeader"
		n.BackgroundTransparency = 1
		n.Active = false
		n.Parent = frame
		header = n
	end
	local bar = header :: ImageLabel
	if mode == "inset" then
		bar.AnchorPoint = Vector2.zero
		bar.Position = UDim2.new()
	else
		bar.AnchorPoint = Vector2.new(0, 1)
		bar.Position = UDim2.fromOffset(0, options.overlap or Kit.HEADER_OVERLAP)
	end
	bar.Size = UDim2.new(1, 0, 0, height)
	if options.width then
		bar.AnchorPoint = Vector2.new(0.5, 0)
		bar.Position = UDim2.new(0.5, 0, 0, options.top or 14)
		bar.Size = UDim2.fromOffset(options.width, height)
	end
	bar.ZIndex = if global then frame.ZIndex + 20 else 40
	frame:SetAttribute("KitHeaderMode", mode)
	frame:SetAttribute("KitHeaderHeight", height)
	if mode == "above" and not options.width and frame.AnchorPoint.Y == 0.5 and frame:GetAttribute("KitHeaderShift") == nil then
		-- the bar rises (height - overlap) above the window: centre bar and window together (once: the attribute rides
		-- into Play with the Edit copy). UIScaleController fits the window with the bar's rise included.
		local rise = height - Kit.HEADER_OVERLAP
		frame.Position += UDim2.fromOffset(0, math.round(rise / 2))
		frame:SetAttribute("KitHeaderShift", math.round(rise / 2))
	end
	Kit.setImage(bar, "Header" .. colour)
	local z = if global then bar.ZIndex + 1 else 1
	-- icon and title live on the bar
	local icon = bar:FindFirstChild("Icon") :: ImageLabel?
	if iconName then
		if not icon then
			local n = Instance.new("ImageLabel")
			n.Name = "Icon"
			n.BackgroundTransparency = 1
			n.ScaleType = Enum.ScaleType.Fit
			n.Active = false
			n.Parent = bar
			icon = n
		end
		local i = icon :: ImageLabel
		local Icons = require(script.Parent:WaitForChild("Icons")) :: any
		i.Image = Icons[iconName] or ""
		i:SetAttribute("IconName", iconName)
		i.AnchorPoint = Vector2.new(0, 0.5)
		i.Position = UDim2.new(0, 14, 0.5, -3)
		i.Size = UDim2.fromOffset(math.round(height * 0.72), math.round(height * 0.72))
		i.ZIndex = z
	elseif icon then
		icon:Destroy()
	end
	local t = bar:FindFirstChild("Title") :: TextLabel?
	if not t then
		local n = Instance.new("TextLabel")
		n.Name = "Title"
		n.BackgroundTransparency = 1
		n.TextColor3 = Color3.new(1, 1, 1)
		n:SetAttribute("KitDisplay", true)
		n:SetAttribute("KitKeepAlign", true)
		n.TextXAlignment = Enum.TextXAlignment.Left
		n.Parent = bar
		t = n
	end
	local label = t :: TextLabel
	local x0 = if iconName then math.round(height * 0.72) + 24 else 22
	label.AnchorPoint = Vector2.new(0, 0.5)
	label.Position = UDim2.new(0, x0, 0.5, -3)
	label.Size = UDim2.new(1, -x0 - 76, 0, math.round(height * 0.66))
	label.TextSize = math.round(height * 0.48)
	label.ZIndex = z
	if typeof(title) == "string" then
		label.Text = title
	else
		local source = title :: TextLabel
		label.Text = string.upper(source.Text)
		source.Visible = false
		if once(source, "headerTitle") then
			source:GetPropertyChangedSignal("Text"):Connect(function()
				label.Text = string.upper(source.Text)
			end)
		end
	end
	Kit.text(label)
	local pad = label:FindFirstChildWhichIsA("UIPadding")
	if pad then
		pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(), UDim.new(), UDim.new(), UDim.new()
		Kit.ink(label)
	end
	for _, h in options.hide or {} do
		if h:IsA("GuiObject") then
			h.Visible = false
		end
	end
	-- a subtree that carries chips or the close: above the bar (Sibling: the branch's own ZIndex; Global: every
	-- element in it moves up by the same step, so their order among themselves holds)
	for _, r in options.raise or {} do
		if global then
			local delta = bar.ZIndex + 1 - r.ZIndex
			if delta > 0 then
				r.ZIndex += delta
				for _, d in r:GetDescendants() do
					if d:IsA("GuiObject") then
						d.ZIndex += delta
					end
				end
			end
		else
			r.ZIndex = bar.ZIndex + 1
		end
		if mode == "inset" then
			r.BackgroundTransparency = 1
		end
	end
	-- the old ribbon: hidden; its title (a controller may set it, the crates do) is mirrored onto the bar
	local banner = frame:FindFirstChild("BannerPlate")
	if banner and banner:IsA("GuiObject") then
		banner.Visible = false
		local function follow(kt: Instance)
			if kt.Name == "KitTitle" and kt:IsA("TextLabel") then
				label.Text = string.upper(kt.Text)
				if once(kt, "headerFollow") then
					kt:GetPropertyChangedSignal("Text"):Connect(function()
						label.Text = string.upper(kt.Text)
					end)
				end
			end
		end
		local kt = banner:FindFirstChild("KitTitle")
		if kt then
			follow(kt)
		end
		if once(banner, "headerBanner") then
			banner.ChildAdded:Connect(follow)
		end
	end
	local close = options.close
	if close then
		close.Size = UDim2.fromOffset(math.round(height * 0.74), math.round(height * 0.74))
		if close:IsA("ImageButton") then
			Kit.setImage(close :: ImageButton, "CloseSquare")
			close:SetAttribute("KitOwnImage", true)
			close:SetAttribute("KitPiece", "CloseSquare")
			close.BackgroundTransparency = 1
			for _, c in close:GetChildren() do
				-- (the old skin's pieces; KitHide would keep the new image invisible)
				if c.Name == "KitSkin" or c.Name == "KitText" or c.Name == "KitHide" then
					c:Destroy()
				end
			end
		else
			Kit.skin(close, "CloseSquare", { always = true, noText = true })
		end
		if global then
			close.ZIndex = math.max(close.ZIndex, bar.ZIndex + 2)
		else
			-- the close's branch under the frame rises over the bar
			local n: Instance? = close
			while n and n.Parent ~= frame do
				n = n.Parent
			end
			if n and n ~= close and n:IsA("GuiObject") then
				n.ZIndex = math.max(n.ZIndex, bar.ZIndex + 1)
			elseif n == close then
				close.ZIndex = bar.ZIndex + 1
			end
		end
		local function place()
			placeOnHeader(close :: GuiButton, frame, bar, 12)
		end
		place()
		if once(close, "headerPlace") then
			bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
			bar:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
		end
	end
	return bar
end

-- rules: { { "path.with.*", "Piece", opts? } }. "*" matches one name. Text everywhere is styled.
export type Rule = { any }

local function relPath(o: Instance, root: Instance): string
	local parts = {}
	local n: Instance? = o
	while n and n ~= root do
		table.insert(parts, 1, n.Name)
		n = n.Parent
	end
	return table.concat(parts, ".")
end

-- one path segment against one glob segment ("*" any, "L*" prefix, "*Duffel" suffix)
local function segMatch(name: string, glob: string): boolean
	if glob == "*" or glob == name then
		return true
	end
	if not glob:find("*", 1, true) then
		return false
	end
	local pat = "^" .. glob:gsub("[%^%$%(%)%%%.%[%]%+%-%?]", "%%%0"):gsub("%*", ".*") .. "$"
	return name:match(pat) ~= nil
end

local function matches(path: string, pattern: string): boolean
	local a, b = string.split(path, "."), string.split(pattern, ".")
	if #a ~= #b then
		return false
	end
	for i = 1, #a do
		if not segMatch(a[i], b[i]) then
			return false
		end
	end
	return true
end

local function isKitPart(o: Instance): boolean
	local n = o.Name
	return n == "KitSkin" or n == "KitText" or n:sub(1, 8) == "KitBack_"
end

-- One element: its rule (if any) and its text style.
function Kit.applyOne(o: Instance, root: Instance, rules: { Rule }?)
	if not o:IsA("GuiObject") or isKitPart(o) then
		return
	end
	if o:FindFirstAncestorWhichIsA("LuaSourceContainer") and not root:IsA("LuaSourceContainer") then
		-- templates inside scripts: their clones are skinned when they land in the tree
		return
	end
	local drawn = false
	local matched = false
	if rules then
		local path = relPath(o, root)
		for _, rule in rules do
			-- rule option `only = "TextBox"` limits a glob to one class (admin pages mix inputs and buttons)
			local only = rule[3] and rule[3].only
			if (only == nil or o:IsA(only)) and matches(path, rule[1]) then
				drawn = Kit.skin(o, rule[2], rule[3])
				matched = true
				break
			end
		end
	end
	local carried = o:GetAttribute("KitPiece") :: string?
	if not matched and carried and Kit.PIECES[carried] then
		-- a clone of a skinned template (list rows, shop cards) keeps its skin and is re-wired here
		drawn = Kit.skin(o, carried, {
			noText = o:GetAttribute("KitNoText") == true,
			tint = o:GetAttribute("KitTint") == true,
			noFade = o:GetAttribute("KitNoFade") == true,
			behind = o:GetAttribute("KitBehind") == true,
		})
	end
	if isText(o) and not drawn then
		Kit.text(o :: any)
	elseif isText(o) then
		Kit.font(o :: any) -- (its words are drawn by the KitText mirror; its own face still follows the rule)
	end
end

function Kit.apply(root: Instance, rules: { Rule }?)
	for _, o in root:GetDescendants() do
		Kit.applyOne(o, root, rules)
	end
end

return Kit

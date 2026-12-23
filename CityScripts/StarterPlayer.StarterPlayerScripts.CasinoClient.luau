--!strict
-- The casino's client side (2026-11-28): the security cameras' sweep drawn locally from their attributes (nothing
-- replicates per frame; CasinoCamera.yawAt is the same formula), the golden slots' reel minigame (the server judges
-- every stop on its own clock; this only draws the reels and sends "stop"), and the lift's fade to black.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("CasinoShared")
local remotes = shared:WaitForChild("Remotes")

---------------------------------------------------------------- cameras
-- 2026-11-30: the cameras are a Creator Store model; Head is a model that turns about its pivot (the Spin joint),
-- its glass Lens dims and its Cone light goes out while the camera is blinded.
local cams = {} -- [model] = {head, lens, cone, pivot, lensOn}
local function track(model: Instance)
	if not model:IsA("Model") then return end
	task.spawn(function()
		local head = model:WaitForChild("Head", 10) :: Model
		if not head then return end
		local lens = head:FindFirstChild("Lens", true) :: BasePart?
		cams[model] = { head = head, lens = lens, cone = head:FindFirstChild("Cone", true),
			pivot = CFrame.new(head:GetPivot().Position), lensOn = lens and (lens:GetAttribute("OnColor") or lens.Color) }
	end)
end
for _, m in CollectionService:GetTagged("CasinoCamera") do track(m) end
CollectionService:GetInstanceAddedSignal("CasinoCamera"):Connect(track)
CollectionService:GetInstanceRemovedSignal("CasinoCamera"):Connect(function(m) cams[m] = nil end)
local OFF = Color3.fromRGB(40, 40, 40)
RunService.RenderStepped:Connect(function()
	local t = workspace:GetServerTimeNow()
	for model, c in cams do
		if not model.Parent or not c.head.Parent then cams[model] = nil continue end
		local base = model:GetAttribute("BaseYaw") or 0
		local sweep = model:GetAttribute("SweepDegrees") or 40
		local period = model:GetAttribute("SweepPeriod") or 8
		local pitch = model:GetAttribute("Pitch") or -25
		local blind = (model:GetAttribute("BlindUntil") or 0) > t
		local yaw = blind and base or base + sweep * math.sin(2 * math.pi * t / period)
		local rot = CFrame.fromOrientation(math.rad(blind and -60 or pitch), math.rad(yaw), 0)
		c.head:PivotTo(c.pivot * rot)
		if c.lens then c.lens.Color = blind and OFF or c.lensOn end
		if c.cone then c.cone.Enabled = not blind end
	end
end)

---------------------------------------------------------------- lift fade
local fadeGui = Instance.new("ScreenGui")
fadeGui.Name = "CasinoFade" fadeGui.IgnoreGuiInset = true fadeGui.DisplayOrder = 50 fadeGui.ResetOnSpawn = false
local fade = Instance.new("Frame")
fade.Size = UDim2.fromScale(1, 1) fade.BackgroundColor3 = Color3.new(0, 0, 0) fade.BackgroundTransparency = 1 fade.BorderSizePixel = 0
fade.Parent = fadeGui
-- 2026-12-23 (comic look): the lift's blackout is ink with the comic page's frame round it
fade.BackgroundColor3 = Color3.fromRGB(11, 10, 23)
local edge = Instance.new("ImageLabel")
edge.Size = UDim2.fromScale(1, 1) edge.BackgroundTransparency = 1 edge.ImageTransparency = 1
require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("Kit")).setImage(edge, "PageFrame")
edge.Parent = fade
fade:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function() edge.ImageTransparency = fade.BackgroundTransparency end)
fadeGui.Parent = player:WaitForChild("PlayerGui")
remotes:WaitForChild("LiftFade").OnClientEvent:Connect(function(seconds: number)
	seconds = math.clamp(tonumber(seconds) or 0.35, 0.1, 1)
	TweenService:Create(fade, TweenInfo.new(seconds), { BackgroundTransparency = 0 }):Play()
	task.delay(seconds + 0.5, function()
		TweenService:Create(fade, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	end)
end)

---------------------------------------------------------------- jackpot reels
-- 2026-12-02 (developer: "improve the slot machine UI, instead of words, use icons and numbers, make them all tween like
-- an actual rolling then just sudden changes"; design board "Casino Slot Reels"). Each reel is ONE strip of pictures
-- that scrolls on the server's clock (the formula the server judges stops with), so it rolls instead of jumping symbol
-- to symbol, and symbols fall downward like a real reel; the 7 is a number. A stop eases the strip onto the payline with
-- a small overshoot: a hit lands on the 7 (green), a miss on the nearest symbol (red, shake). Kit pieces come from
-- KitMap.CasinoJackpot; UiButtonEffects makes it a modal like the other puzzles (pop, fade, blur, HUD away) and it is a
-- UI.Panels panel, so dying or opening another panel closes it (and tells the server).
local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local Panels = require(UI:WaitForChild("Panels"))
local PuzzleFx = require(UI:WaitForChild("PuzzleFx"))
local UiParticles = require(UI:WaitForChild("UiParticles"))
local CashIcon = require(UI:WaitForChild("CashIcon"))
local Effects = require(UI:WaitForChild("Effects"))
local Sounds = require(UI:WaitForChild("Sounds"))
local Config = require(shared:WaitForChild("Config"))

-- The symbol pictures: the developer's Google Flow symbols (2026-12-03, transparent, 256 px; they replaced the
-- tools/guikit/slots stand-ins). The 7 has no picture: it is drawn as a number.
local SYMBOL_IMAGES: { [string]: string } = {
	BAR = "rbxassetid://97292584909248",
	CHERRY = "rbxassetid://134002458853282",
	BELL = "rbxassetid://133149359125640",
	LEMON = "rbxassetid://80413336462869",
	STAR = "rbxassetid://109811298705594",
	GRAPE = "rbxassetid://103341595573452",
	DIAMOND = "rbxassetid://81192081407455",
}
local CELL = 62 -- px per symbol; the window shows three (above, payline, below)
local WINDOW_W = 112
local PANEL_W, PANEL_H = 560, 420
local SETTLE_TIME = 0.42
local STATE_COLOR = {
	roll = Color3.fromRGB(64, 74, 120),
	active = Color3.fromRGB(255, 200, 61),
	hit = Color3.fromRGB(76, 217, 100),
	miss = Color3.fromRGB(255, 75, 75),
}
local RED7 = Color3.fromRGB(232, 38, 58)
local HINT = "Stop each reel on the 7"

local function label(name: string, text: string, size: number, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.FontFace = Font.new(Kit.FONT)
	l.Text = text
	l.TextSize = size
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Parent = parent
	return l
end

local gui = Instance.new("ScreenGui")
gui.Name = "CasinoJackpot"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Enabled = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
-- The screen fit lives on a clear holder so the panel itself is free for UI.Transitions' pop (a frame that already
-- owns a UIScale only fades).
local fitBox = Instance.new("Frame")
fitBox.Name = "Fit"
fitBox.AnchorPoint = Vector2.new(0.5, 0.5)
fitBox.Position = UDim2.fromScale(0.5, 0.5)
fitBox.Size = UDim2.fromOffset(PANEL_W, PANEL_H)
fitBox.BackgroundTransparency = 1
fitBox.Parent = gui
local scale = Instance.new("UIScale")
scale.Name = "FitScale"
scale.Parent = fitBox
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromScale(1, 1)
panel.BackgroundColor3 = Color3.fromRGB(26, 33, 66)
panel.Parent = fitBox

local title = label("Title", "RIG THE JACKPOT", 30, panel)
title.TextColor3 = Color3.fromRGB(255, 200, 61)
title.Position = UDim2.fromOffset(0, 14)
title.Size = UDim2.new(1, 0, 0, 38)
local hint = label("Hint", HINT, 18, panel)
hint.Position = UDim2.fromOffset(0, 54)
hint.Size = UDim2.new(1, 0, 0, 26)

local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -14, 0, 14)
close.Size = UDim2.fromOffset(44, 44)
close.Text = ""
close.BackgroundColor3 = Color3.fromRGB(255, 75, 75)
close.Parent = panel

-- The reels sit in a dark well; each reel is a tinted slot (its colour is its state) around a cream window that
-- clips the rolling strip.
local reelsWell = Instance.new("Frame")
reelsWell.Name = "Reels"
reelsWell.AnchorPoint = Vector2.new(0.5, 0)
reelsWell.Position = UDim2.new(0.5, 0, 0, 90)
reelsWell.Size = UDim2.fromOffset(3 * (WINDOW_W + 16) + 2 * 14 + 40, CELL * 3 + 16 + 46)
reelsWell.BackgroundColor3 = Color3.fromRGB(13, 18, 48)
reelsWell.Parent = panel

type Reel = { frame: Frame, window: Frame, strip: Frame?, badge: TextLabel, settle: any?, c: number }
local reels: { Reel } = {}
for i = 1, 3 do
	local frame = Instance.new("Frame")
	frame.Name = "Reel" .. i
	frame.Position = UDim2.fromOffset(20 + (i - 1) * (WINDOW_W + 16 + 14), 8)
	frame.Size = UDim2.fromOffset(WINDOW_W + 16, CELL * 3 + 16)
	frame.BackgroundColor3 = STATE_COLOR.roll
	frame.Parent = reelsWell
	local window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromOffset(WINDOW_W, CELL * 3)
	window.BackgroundColor3 = Color3.fromRGB(245, 238, 220)
	window.ClipsDescendants = true
	window.ZIndex = 2
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = window
	-- the payline: a soft gold band behind the middle symbol
	local payline = Instance.new("Frame")
	payline.Name = "Payline"
	payline.AnchorPoint = Vector2.new(0, 0.5)
	payline.Position = UDim2.fromScale(0, 0.5)
	payline.Size = UDim2.new(1, 0, 0, CELL)
	payline.BackgroundColor3 = Color3.fromRGB(255, 214, 110)
	payline.BackgroundTransparency = 0.55
	payline.BorderSizePixel = 0
	payline.ZIndex = 2
	payline.Parent = window
	window.Parent = frame
	local badge = label("Badge", tostring(i), 18, reelsWell)
	badge.AnchorPoint = Vector2.new(0.5, 0)
	badge.Position = UDim2.fromOffset(frame.Position.X.Offset + (WINDOW_W + 16) / 2, CELL * 3 + 16 + 14)
	badge.Size = UDim2.fromOffset(34, 34)
	badge.BackgroundColor3 = Color3.fromRGB(42, 50, 102)
	badge.BackgroundTransparency = 0
	reels[i] = { frame = frame, window = window, strip = nil, badge = badge, settle = nil, c = 0 }
end

-- The prize, the STOP button and the key hint along the bottom.
local prize = label("Prize", "4,000", 22, panel)
prize.AnchorPoint = Vector2.new(0, 1)
prize.Position = UDim2.new(0, 34, 1, -26)
prize.Size = UDim2.fromOffset(150, 46)
prize.TextColor3 = Color3.fromRGB(255, 210, 46)
prize.BackgroundColor3 = Color3.fromRGB(13, 18, 48)
prize.BackgroundTransparency = 0
local stopButton = Instance.new("TextButton")
stopButton.Name = "Stop"
stopButton.AnchorPoint = Vector2.new(0.5, 1)
stopButton.Position = UDim2.new(0.5, 30, 1, -22)
stopButton.Size = UDim2.fromOffset(200, 56)
stopButton.FontFace = Font.new(Kit.FONT)
stopButton.TextSize = 26
stopButton.TextColor3 = Color3.new(1, 1, 1)
stopButton.Text = "STOP"
stopButton.BackgroundColor3 = Color3.fromRGB(255, 200, 61)
stopButton.Parent = panel
local keys = label("Keys", "SPACE / E", 14, panel)
keys.AnchorPoint = Vector2.new(1, 1)
keys.Position = UDim2.new(1, -24, 1, -36)
keys.Size = UDim2.fromOffset(100, 26)
keys.TextColor3 = Color3.new(1, 1, 1)
gui.Parent = player.PlayerGui
CashIcon.attach(prize)
Effects.bindClose(close)

local function showKeys()
	local input = UserInputService.PreferredInput
	keys.Visible = input ~= Enum.PreferredInput.Touch
	keys.Text = if input == Enum.PreferredInput.Gamepad then "A" else "SPACE / E"
end
showKeys()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showKeys)

local current = nil :: any -- {t0, period, phases, symbols, reel, stopped = {[i] = true}, waiting}
local builtFor = ""

local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1000, 700)
	scale.Scale = math.clamp(math.min(vp.X / (PANEL_W + 60), vp.Y / (PANEL_H + 60)), 0.55, 1.15)
end

-- One strip per reel: cells j = -1 .. n + 1, cell j shows symbol (n - j) % n, so a growing position scrolls the
-- symbols DOWN and cells 0 and n (both the 7) make the wrap seamless.
local function buildStrips(symbols: { string })
	local key = table.concat(symbols, ",")
	if key == builtFor then
		return
	end
	builtFor = key
	local n = #symbols
	for _, r in reels do
		if r.strip then
			r.strip:Destroy()
		end
		local strip = Instance.new("Frame")
		strip.Name = "Strip"
		strip.BackgroundTransparency = 1
		strip.Size = UDim2.fromOffset(WINDOW_W, CELL * (n + 3))
		strip.ZIndex = 3
		for j = -1, n + 1 do
			local sym = symbols[((n - j) % n) + 1]
			local y = (j + 1) * CELL
			if sym == "7" then
				local seven = label("Seven", "7", 54, strip)
				seven.TextColor3 = RED7
				seven.Position = UDim2.fromOffset(0, y)
				seven.Size = UDim2.fromOffset(WINDOW_W, CELL)
				seven.ZIndex = 4
			else
				local pic = Instance.new("ImageLabel")
				pic.Name = sym
				pic.BackgroundTransparency = 1
				pic.Image = SYMBOL_IMAGES[sym] or ""
				pic.ScaleType = Enum.ScaleType.Fit
				pic.AnchorPoint = Vector2.new(0.5, 0.5)
				pic.Position = UDim2.fromOffset(WINDOW_W / 2, y + CELL / 2)
				pic.Size = UDim2.fromOffset(CELL - 10, CELL - 10)
				pic.ZIndex = 4
				pic.Parent = strip
			end
		end
		strip.Parent = r.window
		r.strip = strip
	end
end

-- Draw reel r at position c (symbols from the 7, growing as it turns; any real number).
local function place(r: Reel, c: number, n: number)
	r.c = c
	local j = (n - (c % n)) % n
	if r.strip then
		r.strip.Position = UDim2.fromOffset(0, -j * CELL)
	end
end

local function setState(i: number, state: string)
	local r = reels[i]
	r.frame.BackgroundColor3 = STATE_COLOR[state]
	Kit.set(r.badge, if state == "hit" then "RoundLime" elseif state == "miss" then "RoundRed" else "RoundNavy")
end

local function closeGui(delaySeconds: number?)
	local mine = current
	task.delay(delaySeconds or 0, function()
		if current == mine then
			current = nil
			gui.Enabled = false
			Panels.closed("CasinoJackpot")
		end
	end)
end
local function exit()
	if current then
		remotes.JackpotExit:FireServer()
		current = nil
		gui.Enabled = false
		Panels.closed("CasinoJackpot")
	end
end
local function sendStop()
	if current and current.reel <= 3 and not current.waiting then
		current.waiting = true
		remotes.JackpotStop:FireServer()
	end
end
stopButton.Activated:Connect(sendStop)
close.Activated:Connect(exit)
UserInputService.InputBegan:Connect(function(input, processed)
	if not gui.Enabled or processed then return end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonA then
		sendStop()
	elseif input.KeyCode == Enum.KeyCode.ButtonB then
		exit()
	end
end)

remotes.JackpotOpen.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" or type(payload.symbols) ~= "table" or #payload.symbols < 2 then return end
	current = { t0 = payload.t0, period = payload.period, phases = payload.phases, symbols = payload.symbols, reel = 1, stopped = {}, waiting = false }
	buildStrips(payload.symbols)
	for i, r in reels do
		r.settle = nil
		place(r, 0, #payload.symbols)
		setState(i, if i == 1 then "active" else "roll")
	end
	hint.Text = HINT
	hint.TextColor3 = Color3.new(1, 1, 1)
	prize.Text = string.format("%d,%03d", Config.JackpotAmount // 1000, Config.JackpotAmount % 1000)
	stopButton.Text = "STOP"
	fit()
	Panels.opened("CasinoJackpot", exit)
	gui.Enabled = true
end)

-- Ease reel i from where it is drawn to `target` (Back out: it runs a touch past the payline and settles back).
local function settle(i: number, target: number)
	local r = reels[i]
	r.settle = { from = r.c, to = target, start = os.clock() }
end

remotes.JackpotResult.OnClientEvent:Connect(function(result)
	if not current or type(result) ~= "table" then return end
	current.waiting = false
	local i = result.reel
	local outcome = result.outcome
	local n = #current.symbols
	local r = reels[i]
	if (outcome == "hit" or outcome == "win") and r then
		current.stopped[i] = true
		-- the nearest 7 (position a multiple of n)
		settle(i, math.floor(r.c / n + 0.5) * n)
		setState(i, "hit")
		PuzzleFx.burst(r.frame, 0.5)
		Sounds.click():Play()
		current.reel = i + 1
		if outcome == "win" then
			-- 2026-12-23: the machine's own neon lights up over the page
			local lit = Instance.new("Frame")
			lit.Name = "Win"
			lit.BackgroundTransparency = 1
			lit.AnchorPoint, lit.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.45)
			lit.Size = UDim2.fromOffset(PANEL_W - 40, 112)
			lit.ZIndex = 30
			local words = label("Words", "JACKPOT!", 56, lit)
			words.FontFace = Font.new(Kit.DISPLAY)
			words:SetAttribute("KitSkip", true)
			words.Size, words.Position = UDim2.fromScale(1, 1), UDim2.fromOffset(0, math.round(56 * Kit.INK / 2))
			Kit.neon(lit, words, "Gold", 112 / 84, 31)
			local pop = Instance.new("UIScale")
			pop.Scale = 0.3
			pop.Parent = lit
			lit.Parent = panel
			TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			task.delay(2.2, lit.Destroy, lit)
			for k = 1, 3 do reels[k].frame.BackgroundColor3 = STATE_COLOR.active end
			hint.Text = string.format("JACKPOT! +%s in the bag", prize.Text)
			hint.TextColor3 = Color3.fromRGB(255, 200, 61)
			stopButton.Text = "JACKPOT"
			PuzzleFx.burst(panel, 1)
			UiParticles.burst(UiParticles.centreOf(reelsWell), {
				pieces = { "Coin" }, colors = { Color3.new(1, 1, 1) }, count = 22, speed = { 260, 560 }, angle = { 200, 340 },
				size = { 22, 34 }, life = { 0.9, 1.4 }, gravity = 900, spin = 360, spread = 40,
			})
			closeGui(1.8)
		else
			setState(i + 1, "active")
			hint.Text = if i == 1 then "Nice. Two more 7s." else "One more 7!"
			hint.TextColor3 = Color3.fromRGB(255, 210, 46)
		end
	elseif outcome == "miss" and r then
		current.stopped[i] = true
		settle(i, math.floor(r.c + 0.5)) -- the nearest symbol
		setState(i, "miss")
		PuzzleFx.fail(r.frame)
		hint.Text = "Missed. The machine's alarm is ringing."
		hint.TextColor3 = Color3.fromRGB(255, 138, 138)
		stopButton.Text = "MISSED"
		current.reel = 4
		closeGui(1.5)
	elseif outcome == "full" then
		hint.Text = "Your bag is full."
		hint.TextColor3 = Color3.fromRGB(255, 138, 138)
		closeGui(1.4)
	else
		closeGui(0) -- closed, walked away, exit, dead
	end
end)

RunService.RenderStepped:Connect(function()
	if not current then return end
	local t = workspace:GetServerTimeNow()
	local n = #current.symbols
	for i, r in reels do
		if r.settle then
			local a = math.clamp((os.clock() - r.settle.start) / SETTLE_TIME, 0, 1)
			local k = TweenService:GetValue(a, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			place(r, r.settle.from + (r.settle.to - r.settle.from) * k, n)
			if a >= 1 then r.settle = nil end
		elseif not current.stopped[i] then
			-- the server's own formula: position p in [0, 1) of a turn, the 7 centred on p = 0
			local p = if t < current.t0 then 0 else ((t - current.t0) / current.period + current.phases[i]) % 1
			place(r, p * n, n)
		end
	end
end)

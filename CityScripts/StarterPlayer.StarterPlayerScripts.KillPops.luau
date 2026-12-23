--!strict
-- Kill rewards that pop (2026-12-05, developer: Criminal Life's kills feel rewarding; picker "Kill rewards pop": +XP
-- floats, cash bills burst, DOUBLE / TRIPLE KILL streaks, run-overs too).
--   +XP     Blaster.Remotes.KillConfirmed (LevelingService: name, xp, where the body was): "+5 XP" floats up off it
--   cash    Blaster.Remotes.CashBurst (CashService: a civilian's bills, where, their values): "$8" labels burst out
--   streak  kills STREAK_GAP s apart or closer count up: from the second, a banner at the top middle, "x2 DOUBLE KILL",
--           "x3 TRIPLE KILL", "x4 QUAD KILL", then "RAMPAGE"; it pops in, holds and fades
-- The kill's own ding and the reward card stay GuiController's and SpraypaintHud's. Offset-sized billboards and a
-- scale-sized banner held to the top middle, clear of the wanted stars and the touch controls on phones. Player text
-- never uses " - ".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local remotes = ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("Remotes")
local KillConfirmed = remotes:WaitForChild("KillConfirmed") :: RemoteEvent
local CashBurst = remotes:WaitForChild("CashBurst") :: RemoteEvent
local player = Players.LocalPlayer

local FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
local XP_COLOR = Color3.fromHex("61f0ee") -- the HUD XP bar's fill
local CASH_COLOR = Color3.fromHex("7ee36b")
local STREAK_PINK = "#ff4fa3"
local STREAK_GAP = 4 -- s
local STREAK_NAMES = { [2] = "DOUBLE KILL", [3] = "TRIPLE KILL", [4] = "QUAD KILL" }

-- A text that rises from `at` and fades: an invisible anchor part's billboard (the body may already be gone).
local function float(at: Vector3, text: string, color: Color3, size: Vector2, drift: Vector3, life: number)
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.1
	anchor.CFrame = CFrame.new(at)
	anchor.Parent = workspace.CurrentCamera
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(size.X, size.Y)
	board.AlwaysOnTop = true
	board.StudsOffset = Vector3.zero
	board.Parent = anchor
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = FONT
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0
	label.Parent = board
	local pop = Instance.new("UIScale")
	pop.Scale = 0.4
	pop.Parent = label
	TweenService:Create(pop, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(board, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = drift }):Play()
	TweenService:Create(label, TweenInfo.new(life * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, life * 0.6),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(life, function()
		anchor:Destroy()
	end)
end

------------------------------------------------------------------------------------------------ the streak banner
local gui = Instance.new("ScreenGui")
gui.Name = "KillPops"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")
local banner = Instance.new("TextLabel")
banner.Name = "Streak"
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.fromScale(0.5, 0.24)
banner.Size = UDim2.fromScale(0.6, 0.09)
banner.BackgroundTransparency = 1
banner.FontFace = FONT
banner.RichText = true
banner.TextScaled = true
banner.TextColor3 = Color3.new(1, 1, 1)
banner.TextStrokeColor3 = Color3.new(0, 0, 0)
banner.TextStrokeTransparency = 0
banner.TextTransparency = 1
banner.TextStrokeTransparency = 1
banner.Rotation = -4
banner.Parent = gui
local bannerSize = Instance.new("UISizeConstraint")
bannerSize.MaxSize = Vector2.new(560, 72)
bannerSize.Parent = banner
local bannerText = Instance.new("UITextSizeConstraint")
bannerText.MinTextSize, bannerText.MaxTextSize = 18, 52
bannerText.Parent = banner
local bannerPop = Instance.new("UIScale")
bannerPop.Parent = banner
local shownToken = 0

local function showStreak(n: number)
	banner.Text = string.format('<font color="%s">x%d</font> %s', STREAK_PINK, n, STREAK_NAMES[n] or "RAMPAGE")
	shownToken += 1
	local token = shownToken
	banner.TextTransparency, banner.TextStrokeTransparency = 0, 0
	bannerPop.Scale = 1.7
	TweenService:Create(bannerPop, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.6, function()
		if token == shownToken then
			TweenService:Create(banner, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local streak, lastKill = 0, -math.huge
KillConfirmed.OnClientEvent:Connect(function(_name: unknown, xp: unknown, at: unknown)
	local now = os.clock()
	streak = if now - lastKill <= STREAK_GAP then streak + 1 else 1
	lastKill = now
	if streak >= 2 then
		showStreak(streak)
	end
	if typeof(at) == "Vector3" and type(xp) == "number" and xp > 0 then
		float(at + Vector3.new(0, 3, 0), "+" .. math.floor(xp) .. " XP", XP_COLOR, Vector2.new(150, 44), Vector3.new(0, 3.5, 0), 1.3)
	end
end)

CashBurst.OnClientEvent:Connect(function(at: unknown, values: unknown)
	if typeof(at) ~= "Vector3" or type(values) ~= "table" then
		return
	end
	for i, v in values :: { any } do
		if type(v) == "number" and i <= 6 then
			local a = math.random() * math.pi * 2
			local out = Vector3.new(math.cos(a) * 2.5, 2 + math.random() * 1.5, math.sin(a) * 2.5)
			float(at + Vector3.new(0, 1, 0), `+{math.floor(v)} CASH`, CASH_COLOR, Vector2.new(110, 38), out, 1.1)
		end
	end
end)

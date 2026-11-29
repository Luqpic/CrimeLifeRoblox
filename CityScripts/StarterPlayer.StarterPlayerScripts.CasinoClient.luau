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
fadeGui.Parent = player:WaitForChild("PlayerGui")
remotes:WaitForChild("LiftFade").OnClientEvent:Connect(function(seconds: number)
	seconds = math.clamp(tonumber(seconds) or 0.35, 0.1, 1)
	TweenService:Create(fade, TweenInfo.new(seconds), { BackgroundTransparency = 0 }):Play()
	task.delay(seconds + 0.5, function()
		TweenService:Create(fade, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	end)
end)

---------------------------------------------------------------- jackpot reels
local gui = Instance.new("ScreenGui")
gui.Name = "CasinoJackpot" gui.ResetOnSpawn = false gui.DisplayOrder = 20 gui.Enabled = false
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5) panel.Position = UDim2.fromScale(0.5, 0.55) panel.Size = UDim2.fromOffset(440, 250)
panel.BackgroundColor3 = Color3.fromRGB(20, 14, 30) panel.BorderSizePixel = 0
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local stroke = Instance.new("UIStroke", panel) stroke.Color = Color3.fromRGB(255, 196, 40) stroke.Thickness = 3
local scale = Instance.new("UIScale", panel)
panel.Parent = gui
local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1 title.Position = UDim2.fromOffset(0, 10) title.Size = UDim2.new(1, 0, 0, 30)
title.Font = Enum.Font.GothamBlack title.TextSize = 24 title.TextColor3 = Color3.fromRGB(255, 196, 40) title.Text = "RIG THE JACKPOT"
title.Parent = panel
local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1 hint.Position = UDim2.fromOffset(0, 40) hint.Size = UDim2.new(1, 0, 0, 20)
hint.Font = Enum.Font.GothamMedium hint.TextSize = 15 hint.TextColor3 = Color3.fromRGB(220, 210, 240) hint.Text = "Stop each reel on the 7"
hint.Parent = panel
local reels = {}
for i = 1, 3 do
	local box = Instance.new("Frame")
	box.Position = UDim2.fromOffset(40 + (i - 1) * 125, 72) box.Size = UDim2.fromOffset(110, 90)
	box.BackgroundColor3 = Color3.fromRGB(245, 240, 230) box.BorderSizePixel = 0 box.ClipsDescendants = true
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	local bs = Instance.new("UIStroke", box) bs.Thickness = 3 bs.Color = Color3.fromRGB(90, 80, 110)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1 label.Size = UDim2.fromScale(1, 1) label.Font = Enum.Font.GothamBlack label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(30, 20, 40) label.Text = "7" label.Parent = box
	box.Parent = panel
	reels[i] = { box = box, label = label, stroke = bs }
end
local stopButton = Instance.new("TextButton")
stopButton.AnchorPoint = Vector2.new(0.5, 0) stopButton.Position = UDim2.new(0.5, 0, 0, 178) stopButton.Size = UDim2.fromOffset(200, 50)
stopButton.BackgroundColor3 = Color3.fromRGB(255, 196, 40) stopButton.Font = Enum.Font.GothamBlack stopButton.TextSize = 24
stopButton.TextColor3 = Color3.fromRGB(30, 20, 40) stopButton.Text = "STOP" stopButton.AutoButtonColor = true
Instance.new("UICorner", stopButton).CornerRadius = UDim.new(0, 10)
stopButton.Parent = panel
local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0) close.Position = UDim2.new(1, -8, 0, 8) close.Size = UDim2.fromOffset(34, 34)
close.BackgroundColor3 = Color3.fromRGB(60, 40, 80) close.Font = Enum.Font.GothamBlack close.TextSize = 18 close.TextColor3 = Color3.new(1, 1, 1) close.Text = "X"
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)
close.Parent = panel
gui.Parent = player.PlayerGui

local current = nil :: any -- {t0, period, phases, symbols, reel, stopped = {[i] = symbol}}
local GREEN, GREY, RED2 = Color3.fromRGB(60, 220, 120), Color3.fromRGB(90, 80, 110), Color3.fromRGB(255, 60, 80)
local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1000, 700)
	scale.Scale = math.clamp(math.min(vp.X / 520, vp.Y / 380), 0.6, 1.2)
end
local function closeGui(delaySeconds: number?)
	local mine = current
	task.delay(delaySeconds or 0, function()
		if current == mine then current = nil gui.Enabled = false end
	end)
end
local function sendStop()
	if current and current.reel <= 3 and not current.waiting then
		current.waiting = true
		remotes.JackpotStop:FireServer()
	end
end
stopButton.Activated:Connect(sendStop)
close.Activated:Connect(function()
	if current then remotes.JackpotExit:FireServer() current = nil gui.Enabled = false end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not gui.Enabled or processed then return end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonA then sendStop() end
end)
remotes.JackpotOpen.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then return end
	current = { t0 = payload.t0, period = payload.period, phases = payload.phases, symbols = payload.symbols, reel = 1, stopped = {}, waiting = false }
	for i, r in reels do r.stroke.Color = GREY r.label.TextColor3 = Color3.fromRGB(30, 20, 40) end
	hint.Text = "Stop each reel on the 7"
	fit()
	gui.Enabled = true
end)
remotes.JackpotResult.OnClientEvent:Connect(function(result)
	if not current or type(result) ~= "table" then return end
	current.waiting = false
	local i = result.reel
	local outcome = result.outcome
	if outcome == "hit" or outcome == "win" then
		current.stopped[i] = "7"
		reels[i].stroke.Color = GREEN
		current.reel = i + 1
		if outcome == "win" then hint.Text = string.format("JACKPOT! +%d in the bag", result.amount or 0) closeGui(1.6) end
	elseif outcome == "miss" then
		local r = reels[i]
		current.stopped[i] = r.label.Text
		r.stroke.Color = RED2
		hint.Text = "Missed. The machine's alarm is ringing."
		current.reel = 4
		closeGui(1.4)
	elseif outcome == "full" then
		hint.Text = "Your bag is full."
		closeGui(1.4)
	else
		closeGui(0)
	end
end)
RunService.RenderStepped:Connect(function()
	if not current then return end
	local t = workspace:GetServerTimeNow()
	local n = #current.symbols
	for i, r in reels do
		if current.stopped[i] then
			r.label.Text = current.stopped[i]
		elseif t < current.t0 then
			r.label.Text = "7"
		else
			local p = ((t - current.t0) / current.period + current.phases[i]) % 1
			-- the 7 is centred on p = 0: slot k covers [(k - 0.5) / n, (k + 0.5) / n)
			local k = math.floor(p * n + 0.5) % n
			r.label.Text = current.symbols[k + 1]
			r.label.TextColor3 = (k == 0) and Color3.fromRGB(220, 30, 50) or Color3.fromRGB(30, 20, 40)
		end
	end
end)

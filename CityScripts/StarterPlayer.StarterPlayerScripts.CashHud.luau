-- Drives the cash readout that sits beside the bottom-left button column.
--
-- The readout FRAME lives inside the Custom Inventory ScreenGui rather than in a ScreenGui of its
-- own, so that one UIScale governs the whole bottom-left cluster; two ScreenGuis would scale
-- independently and the readout would drift away from the buttons on resize. This script therefore
-- reaches into that GUI instead of building its own, which also means it must tolerate the GUI not
-- having replicated yet.
--
-- Cash is leaderstats.Cash (an IntValue written by CashService), NOT a player attribute -- unlike
-- Level/XP. Reading the same IntValue the shop already spends from is what keeps the readout and
-- the purchase path from ever disagreeing.
--
-- UI 2.0 (2026-12-19, Claude Design board 01 "Motion, one clock"): a change counts up (or down) to the new figure in
-- 0.6 s and the amount pops (1.15, Back out); a gain flashes the cash yellow brighter, a spend flashes cherry. The
-- coin's own reaction stays IconFx's (IconStatus "cash"). The first reading is shown at once.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local inventoryGui = playerGui:WaitForChild("Custom Inventory")
local cashDisplay = inventoryGui:WaitForChild("cashDisplay")
local amountLabel = cashDisplay:WaitForChild("amount") :: TextLabel

local COUNT_TIME = 0.6
local CASH = Color3.fromRGB(255, 210, 46)
local GAIN = Color3.fromRGB(255, 245, 160)
local SPEND = Color3.fromRGB(255, 79, 107)

-- 1234567 -> "1,234,567". Roblox has no locale formatter, and the raw figure is unreadable past
-- four digits once the cash shop can sell a million at a time.
local function withThousands(value: number): string
	local text = tostring(math.floor(value + 0.5))
	local grouped = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	-- The gsub leaves a leading comma whenever the digit count is an exact multiple of three.
	return (grouped:gsub("^,", ""))
end

-- the number the label shows while counting (a NumberValue so a tween drives it)
local shown = Instance.new("NumberValue")
shown.Changed:Connect(function(v: number)
	amountLabel.Text = withThousands(v)
end)
local pop = amountLabel:FindFirstChild("CountPop") :: UIScale?
if not pop then
	local s = Instance.new("UIScale")
	s.Name = "CountPop"
	s.Parent = amountLabel
	pop = s
end
local countTween: Tween? = nil
local lastValue = 0

local function countTo(value: number)
	if countTween then
		countTween:Cancel()
	end
	local gain = value >= shown.Value
	countTween = TweenService:Create(shown, TweenInfo.new(COUNT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = value })
	;(countTween :: Tween):Play()
	-- (2026-12-23) the tycoon pays every second: that only counts up; the pop and the flash are for real gains
	local steady = (tonumber(player:GetAttribute("IncomePerSec")) or 0) * 2
	if gain and value - lastValue <= steady then
		lastValue = value
		return
	end
	lastValue = value
	local p = pop :: UIScale
	p.Scale = 1.15
	TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	amountLabel.TextColor3 = if gain then GAIN else SPEND
	TweenService:Create(amountLabel, TweenInfo.new(COUNT_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextColor3 = CASH }):Play()
end

local connection: RBXScriptConnection? = nil

local function bindTo(cash: IntValue)
	if connection then
		connection:Disconnect()
	end
	shown.Value = cash.Value
	lastValue = cash.Value
	amountLabel.Text = withThousands(cash.Value)
	connection = cash.Changed:Connect(function(newValue: number)
		countTo(newValue)
	end)
end

-- leaderstats is created by whichever of CashService/LevelingService runs first, and Cash is added
-- to it separately, so neither the folder nor the value can be assumed present at join.
local function watch()
	local leaderstats = player:WaitForChild("leaderstats", 30)
	if not leaderstats then
		warn("CashHud: leaderstats never appeared; the cash readout will stay at 0")
		return
	end
	local cash = leaderstats:FindFirstChild("Cash")
	if cash then
		bindTo(cash)
	end
	-- Rebind rather than ignore: CashService recreates nothing today, but a future respawn path that
	-- replaced the IntValue would otherwise freeze this readout at a stale figure.
	leaderstats.ChildAdded:Connect(function(child: Instance)
		if child.Name == "Cash" and child:IsA("IntValue") then
			bindTo(child)
		end
	end)
end

watch()

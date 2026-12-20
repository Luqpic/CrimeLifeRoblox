-- One hover/click effect for all five HUD buttons.
--
-- These used to carry per-button LocalScripts that had drifted apart: weaponary and quests had
-- BounceOnClick, three had ClickSound, and cashShop/gamepass had neither -- so the column behaved
-- three different ways depending on which button you pressed. They cannot be levelled up by adding
-- more copies either, because the Custom Inventory ScreenGui carries a restricted Capabilities
-- property and a script cannot be parented into it. Driving all five from here instead is the only
-- arrangement that can keep them identical, and it is the same reason UI.Sounds exists.
--
-- The motion is the one the original BounceOnClick used (from UltimateUIPack), reproduced exactly so
-- the two buttons that already had it are unchanged: scale to 1.1 on hover, and a small up/down/
-- settle bounce on click.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Sounds = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Sounds"))
local Panels = require(ReplicatedStorage.UI:WaitForChild("Panels"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local HudLayout = require(ReplicatedStorage.UI:WaitForChild("HudLayout"))

local BUTTONS = {
	"crewButton", -- crew B4 (2026-12-06): the crew menu (CrewGui.CrewController opens it)
	"cratesButton", -- 2026-11-30: the crate screen in one tap (CrateController opens it)
	"garageButton", -- 2026-12-01: the garage (VehicleClient opens it)
	"weaponaryButton",
	"playerCardButton",
	"cashShopButton",
	"gamepassButton",
	"settingsButton", -- UI 2.0 (2026-12-19): the gear (HudTouchLayout makes it)
	"mapButton", -- UI 2.1 (2026-12-20): the MAP tile (HudTouchLayout makes it)
}

local HOVER_SCALE = 1.08
local TWEEN_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local PRESS_INFO = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RELEASE_INFO = TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

-- UI 2.1 (2026-12-20): hover and the click bounce run on the button's own "HoverPop" UIScale, never its Size or Position:
-- UI.HudLayout lays the buttons out (and re-lays them on every resize and device change), so a tween on Size or
-- Position would fight the layout and snap a button back to where it sat at bind time.
local function bind(button: GuiButton)
	local pop = button:FindFirstChild("HoverPop") :: UIScale?
	if not pop then
		local s = Instance.new("UIScale")
		s.Name = "HoverPop"
		s.Parent = button
		pop = s
	end
	local scale = pop :: UIScale
	local hovering = false
	button.MouseEnter:Connect(function()
		hovering = true
		TweenService:Create(scale, TWEEN_INFO, { Scale = HOVER_SCALE }):Play()
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		TweenService:Create(scale, TWEEN_INFO, { Scale = 1 }):Play()
	end)
	button.Activated:Connect(function()
		local press = TweenService:Create(scale, PRESS_INFO, { Scale = 0.9 })
		press.Completed:Once(function()
			if Panels.hudAway() then
				scale.Scale = 1
				return
			end
			TweenService:Create(scale, RELEASE_INFO, { Scale = if hovering then HOVER_SCALE else 1 }):Play()
		end)
		press:Play()
	end)

	-- Hover + click audio, the same pair every other button in the game uses.
	Sounds.bind(button)
end

for _, name in BUTTONS do
	task.spawn(function()
		local button = HudLayout.button(name, 10) -- (UI 2.2: the top three sit in TopBarGui)
		if button and button:IsA("GuiButton") then
			bind(button)
		end
	end)
end


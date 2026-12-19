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
local inventoryGui = playerGui:WaitForChild("Custom Inventory")

local BUTTONS = {
	"crewButton", -- crew B4 (2026-12-06): the crew menu (CrewGui.CrewController opens it)
	"cratesButton", -- 2026-11-30: the crate screen in one tap (CrateController opens it)
	"garageButton", -- 2026-12-01: the garage (VehicleClient opens it)
	"weaponaryButton",
	"playerCardButton",
	"cashShopButton",
	"gamepassButton",
	"settingsButton", -- UI 2.0 (2026-12-19): the gear (HudTouchLayout makes it)
}

local HOVER_SCALE = 1.1
local BOUNCE_UP = -0.02
local BOUNCE_DOWN = 0.02
local TWEEN_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

-- The HUD's slide out while a panel is up is UI.Panels' since 2026-12-01 (the whole HUD in one motion); a bounce still
-- running when the HUD leaves stops, so the slide owns the position.

local function bind(button: GuiButton)
	-- Captured once, at bind time, so a click landing mid-hover-tween cannot bake the enlarged size
	-- in as the new resting size -- which is how this kind of effect usually ends up creeping.
	local baseSize = button.Size
	local basePosition = button.Position
	local isClicking = false

	local function sizeTween(scale: number): Tween
		return TweenService:Create(button, TWEEN_INFO, {
			Size = UDim2.new(
				baseSize.X.Scale * scale,
				baseSize.X.Offset * scale,
				baseSize.Y.Scale * scale,
				baseSize.Y.Offset * scale
			),
		})
	end

	local function positionTween(offset: number): Tween
		return TweenService:Create(button, TWEEN_INFO, {
			Position = UDim2.new(
				basePosition.X.Scale,
				basePosition.X.Offset,
				basePosition.Y.Scale + offset,
				basePosition.Y.Offset
			),
		})
	end

	button.MouseEnter:Connect(function()
		if not isClicking then
			sizeTween(HOVER_SCALE):Play()
		end
	end)

	button.MouseLeave:Connect(function()
		if not isClicking then
			sizeTween(1):Play()
		end
	end)

	button.MouseButton1Click:Connect(function()
		if not isClicking then
			-- UI 2.0 (2026-12-19): HudTouchLayout lays the rail out from UI.HudLayout after this binds, so the bounce
			-- returns to where the button rests now, not where it was at bind time
			basePosition = button.Position
		end
		isClicking = true
		local steps = { sizeTween(1), positionTween(BOUNCE_UP), positionTween(BOUNCE_DOWN), positionTween(0) }
		steps[1]:Play()
		for i = 1, #steps - 1 do
			steps[i].Completed:Connect(function()
				if Panels.hudAway() then
					isClicking = false -- the HUD is sliding out: the slide owns the position now
					return
				end
				steps[i + 1]:Play()
			end)
		end
		steps[#steps].Completed:Connect(function()
			isClicking = false
		end)
	end)

	-- Hover + click audio, the same pair every other button in the game uses.
	Sounds.bind(button)
end

for _, name in BUTTONS do
	local button = inventoryGui:WaitForChild(name, 10)
	if button and button:IsA("GuiButton") then
		bind(button)
	end
end


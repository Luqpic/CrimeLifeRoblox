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
	"cratesButton", -- 2026-11-30: the crate screen in one tap (CrateController opens it)
	"weaponaryButton",
	"playerCardButton",
	"questsButton",
	"cashShopButton",
	"gamepassButton",
}

local HOVER_SCALE = 1.1
local BOUNCE_UP = -0.02
local BOUNCE_DOWN = 0.02
local TWEEN_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

-- The HUD slides out while a panel is up (2026-11-30, developer: "I need teh transition between each GUI to be have
-- like a interactive transition, not just a sudden cut"; picker "Pop and fade": "HUD buttons slide out to the screen
-- edge and back"): the column buttons and the cash readout to the left, the hotbar down, over the same 0.22 s the
-- ScreenGui fades out in UI.Transitions, and back when the last panel closes. This script already owns the buttons'
-- motion (hover, click bounce), so the slide lives here too; a bounce still running when the HUD leaves stops.
local SLIDE_INFO = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SLIDE_GAP = 8
local hidden = false
local sliders: { { gui: GuiObject, rest: UDim2, away: UDim2 } } = {}

local function addSlider(gui: GuiObject, rest: UDim2, away: UDim2)
	table.insert(sliders, { gui = gui, rest = rest, away = away })
	if hidden then
		gui.Position = away
	end
end

-- Off the left edge: the element's left offset plus its width plus a gap.
local function leftAway(gui: GuiObject, rest: UDim2): UDim2
	return rest + UDim2.fromOffset(-(rest.X.Offset + gui.Size.X.Offset + SLIDE_GAP), 0)
end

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
		isClicking = true
		local steps = { sizeTween(1), positionTween(BOUNCE_UP), positionTween(BOUNCE_DOWN), positionTween(0) }
		steps[1]:Play()
		for i = 1, #steps - 1 do
			steps[i].Completed:Connect(function()
				if hidden then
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

	addSlider(button, basePosition, leftAway(button, basePosition))
end

for _, name in BUTTONS do
	local button = inventoryGui:WaitForChild(name, 10)
	if button and button:IsA("GuiButton") then
		bind(button)
	end
end

local cash = inventoryGui:FindFirstChild("cashDisplay")
if cash and cash:IsA("GuiObject") then
	addSlider(cash, cash.Position, leftAway(cash, cash.Position))
end
local hotBar = inventoryGui:FindFirstChild("hotBar")
if hotBar and hotBar:IsA("GuiObject") then
	local rest = hotBar.Position
	addSlider(hotBar, rest, rest + UDim2.fromOffset(0, -rest.Y.Offset + hotBar.Size.Y.Offset + SLIDE_GAP))
end

Panels.onChanged(function(name: string?)
	local hide = name ~= nil
	if hide == hidden then
		return
	end
	hidden = hide
	for _, slider in sliders do
		TweenService:Create(slider.gui, SLIDE_INFO, { Position = if hide then slider.away else slider.rest }):Play()
	end
end)

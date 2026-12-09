--// Stroke Scale On Hover, adapted from UltimateUIPack. Same effect as the weapon card template --
--// duplicated per-instance deliberately, matching how this asset pack's own effects are always
--// self-contained per object rather than shared through a module.
--//
--// The stroke is a separate visual layer from BackgroundColor3, so it does not interfere with the
--// EQUIP/DEQUIP colour swap refreshDetailStats performs on this button.
local btn = script.Parent
local stroke = btn.UIStroke
local TS = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

-- One shared UIHoverSound in SoundService, created by whichever hover effect runs first -- see the
-- note in WeaponaryShopController. Cheaper than a Sound per button, and identical across them all.
local HOVER_SOUND_ID = "rbxassetid://131276273839718"
local hoverSound = SoundService:FindFirstChild("UIHoverSound")
if not hoverSound then
	hoverSound = Instance.new("Sound")
	hoverSound.Name = "UIHoverSound"
	hoverSound.SoundId = HOVER_SOUND_ID
	hoverSound.Volume = 0.5
	hoverSound.Parent = SoundService
end

local origThick = stroke.Thickness
local hoverThick = origThick + 2
local tInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

local function makeTween(thick)
	return TS:Create(stroke, tInfo, { Thickness = thick })
end

btn.MouseEnter:Connect(function()
	hoverSound:Play()
	makeTween(hoverThick):Play()
end)

btn.MouseLeave:Connect(function()
	makeTween(origThick):Play()
end)

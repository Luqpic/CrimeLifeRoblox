--// Stroke Scale On Hover, adapted from UltimateUIPack. Note this is the pack's "Stroke Scale On
--// Hover" effect, NOT its "Stroke Visible On Hover" -- the latter is misnamed in the pack and is
--// actually a continuous shine sweep that never reads hover state at all.
--//
--// Lives on the template, so every card buildGrid() clones gets its own independent copy, the same
--// way every other per-card visual works.
local btn = script.Parent
local stroke = btn.UIStroke
local TS = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

-- One shared UIHoverSound in SoundService, created by whichever hover effect runs first -- see the
-- note in WeaponaryShopController. This matters most here: the grid clones this script per card, so
-- a Sound per instance would mean dozens of identical Sounds competing in SoundService.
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

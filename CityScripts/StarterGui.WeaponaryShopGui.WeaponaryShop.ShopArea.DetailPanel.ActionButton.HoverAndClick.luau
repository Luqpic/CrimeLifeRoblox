--// Hover And Click, adapted from UltimateUIPack. Touches only Size, so it does not contend with
--// refreshDetailStats setting Text and BackgroundColor3 on this same button on every state change
--// (BUY vs UPGRADE) -- those are independent properties.
local btn = script.Parent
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

-- Rotate rather than grow, following UltimateUIPack's "Rotate Hover". The old effect went to 1.1x
-- on hover and 0.9x on click, which on a 200px button is a 20px swing -- big enough to visibly
-- shove the EQUIP button beside it. The tilt carries the same feedback without moving anything.
local origSize = btn.Size
local hoverScl = 1.02
local clickScl = 0.98
local hoverRot = 4
local tInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

local function makeTween(scl, rot)
	local newSize = UDim2.new(
		origSize.X.Scale * scl,
		origSize.X.Offset * scl,
		origSize.Y.Scale * scl,
		origSize.Y.Offset * scl
	)
	return TS:Create(btn, tInfo, { Size = newSize, Rotation = rot })
end

btn.MouseEnter:Connect(function()
	hoverSound:Play()
	makeTween(hoverScl, hoverRot):Play()
end)

btn.MouseLeave:Connect(function()
	makeTween(1, 0):Play()
end)

btn.MouseButton1Click:Connect(function()
	local press = makeTween(clickScl, -hoverRot)
	local reset = makeTween(1, 0)
	press:Play()
	press.Completed:Connect(function()
		reset:Play()
	end)
end)

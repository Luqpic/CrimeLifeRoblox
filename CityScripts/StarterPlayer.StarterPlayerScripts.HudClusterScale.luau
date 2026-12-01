-- Scales the bottom-left button cluster, cash readout and hotbar with the viewport.
--
-- The cluster is authored against the Figma HUD's 1080px-tall canvas: 76px buttons there are 7.0%
-- of screen height. Rendered at a fixed 76px they measured 10.6% of a 719px viewport -- visibly
-- oversized, which is the bug this fixes. Dropping to a smaller fixed number would only move the
-- problem to a different resolution, so the size tracks the viewport instead.
--
-- UIScaleController deliberately ignores this ScreenGui (its largest panel is under that script's
-- 300px threshold), precisely so controls are never shrunk into un-tappable targets by the panel
-- policy. This script is the one owner of the cluster's scale.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- the formula lives in UI.Kit (Kit.hudScale) since 2026-12-01: every kit rim is drawn at the HUD buttons' weight
local Kit = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Kit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = Workspace.CurrentCamera

-- The canvas the HUD was designed against is 1080 px tall with 76 px buttons. Roblox's own guidance puts a
-- comfortable touch target near 44px; below that the buttons stop being reliably hittable on a phone, so the
-- scale floors there (44 / 76) rather than tracking the viewport all the way down (Kit.hudScale).

local inventoryGui = playerGui:WaitForChild("Custom Inventory")

local scale = inventoryGui:FindFirstChildOfClass("UIScale")
if not scale then
	scale = Instance.new("UIScale")
	scale.Name = "ClusterScale"
	scale.Parent = inventoryGui
end

local function update()
	local viewport = camera.ViewportSize
	if viewport.Y <= 0 then
		return
	end
	scale.Scale = Kit.hudScale()
end

update()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)

-- The GUI is ResetOnSpawn, so PlayerGui destroys and re-copies it on every respawn, taking the
-- UIScale with it. Re-attach rather than leaving the cluster unscaled after the first death.
playerGui.ChildAdded:Connect(function(child: Instance)
	if child.Name ~= "Custom Inventory" then
		return
	end
	inventoryGui = child
	scale = child:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "ClusterScale"
		scale.Parent = child
	end
	update()
end)

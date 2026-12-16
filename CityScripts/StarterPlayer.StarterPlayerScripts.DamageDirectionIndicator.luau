-- Screen-edge arrow pointing toward whatever just damaged you, fading out after a moment. Cloned
-- per-hit from ReplicatedStorage.GuiTemplates.DamageArrow instead of built with Instance.new.
--
-- BEARING MATH. Both the camera's look direction and the direction to the attacker are flattened
-- onto the horizontal plane, then atan2(cross.Y, dot) gives a signed angle where 0 is dead ahead,
-- positive is clockwise (right) and +/-180 is directly behind. The cross product must be
-- toAttacker:Cross(lookVector), in that order. Checked by hand rather than from memory: with the
-- Roblox default forward look (0,0,-1), camera-right is look x up = (1,0,0); an attacker at
-- (1,0,0) then gives cross = A x L = (0,1,0), so cross.Y = +1 and dot = 0, so angle = +90 deg.
-- Positive therefore means "to the right". Reversing the operands mirrors every indicator.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = Workspace.CurrentCamera

local damageDirectionRemote = ReplicatedStorage:WaitForChild("Blaster")
	:WaitForChild("Remotes")
	:WaitForChild("DamageDirection")
local damageArrowTemplate = ReplicatedStorage:WaitForChild("GuiTemplates"):WaitForChild("DamageArrow")

local RADIUS = 150 -- pixels from screen centre
local HOLD_TIME = 0.15
local FADE_TIME = 1.2

local screenGui = Instance.new("ScreenGui")
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- Sibling: see UI Layout Traps, "ZIndexBehavior is a global on the ScreenGui"
screenGui.Name = "DamageDirectionIndicator"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = playerGui

-- (2026-12-17 night optimisation: a hit from the side an arrow already points to, within SAME_SIDE, shows that arrow
-- again from the start instead of a new one; at most MAX_ARROWS. Under fire from a crowd every bullet cloned an arrow,
-- and each new arrow was restyled by KitSkinner.)
local SAME_SIDE = math.rad(20)
local MAX_ARROWS = 8
type Arrow = { gui: TextLabel, angle: number, token: number, tween: Tween? }
local arrows: { Arrow } = {}

local function fade(a: Arrow)
	a.token += 1
	local token = a.token
	if a.tween then
		a.tween:Cancel()
	end
	a.gui.TextTransparency = 0
	task.wait(HOLD_TIME)
	if a.token ~= token or not a.gui.Parent then
		return
	end
	local tween = TweenService:Create(a.gui, TweenInfo.new(FADE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1 })
	a.tween = tween
	tween:Play()
	tween.Completed:Wait()
	if a.token ~= token then
		return
	end
	local i = table.find(arrows, a)
	if i then
		table.remove(arrows, i)
	end
	a.gui:Destroy()
end

local function showIndicator(attackerPosition: Vector3)
	local cameraPosition = camera.CFrame.Position
	local toAttacker = attackerPosition - cameraPosition
	toAttacker = Vector3.new(toAttacker.X, 0, toAttacker.Z)
	if toAttacker.Magnitude < 1e-3 then
		return -- attacker is directly above or below; no meaningful bearing
	end
	toAttacker = toAttacker.Unit

	local lookVector = camera.CFrame.LookVector
	lookVector = Vector3.new(lookVector.X, 0, lookVector.Z)
	if lookVector.Magnitude < 1e-3 then
		return -- camera is pointing straight up or down
	end
	lookVector = lookVector.Unit

	local dot = math.clamp(lookVector:Dot(toAttacker), -1, 1)
	local cross = toAttacker:Cross(lookVector) -- order matters, see the note above
	local angle = math.atan2(cross.Y, dot) -- 0 ahead, +90 right, -90 left, 180 behind

	local arrow: Arrow? = nil
	for _, a in arrows do
		if math.abs(math.atan2(math.sin(angle - a.angle), math.cos(angle - a.angle))) < SAME_SIDE then
			arrow = a
			break
		end
	end
	if not arrow then
		if #arrows >= MAX_ARROWS then
			return
		end
		local gui = damageArrowTemplate:Clone()
		gui.Parent = screenGui
		arrow = { gui = gui, angle = angle, token = 0, tween = nil }
		table.insert(arrows, arrow :: Arrow)
	end
	local a = arrow :: Arrow
	a.angle = angle
	a.gui.Rotation = math.deg(angle)
	-- Screen Y grows downward, hence the negated cosine: angle 0 puts it above centre.
	a.gui.Position = UDim2.new(
		0.5, math.sin(angle) * RADIUS,
		0.5, -math.cos(angle) * RADIUS
	)
	fade(a)
end

-- Each hit gets its own arrow on its own thread, so hits from several directions in quick
-- succession show several arrows at once instead of one replacing another.
damageDirectionRemote.OnClientEvent:Connect(function(attackerPosition: Vector3)
	task.spawn(showIndicator, attackerPosition)
end)

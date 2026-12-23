--!strict
-- The comic's scene change (2026-12-23): a slanted slab of ink with a yellow edge sweeps across the screen; `covered` runs
-- while it hides everything, so a screen never cuts from one place to another. Shared by every menu that has a stage.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local InkWipe = {}

local COVER = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local CLEAR = TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local HOLD = 0.06 -- the stage builds behind the ink
local gui: ScreenGui? = nil
local slab: Frame? = nil
local turn = 0
local waiting: { () -> () } = {} -- work for when the ink covers everything

local function build(): Frame
	local g = Instance.new("ScreenGui")
	g.Name = "InkWipe"
	g.ResetOnSpawn = false
	g.ScreenInsets = Enum.ScreenInsets.None
	g.DisplayOrder = 150 -- over the menus, under the notifications (200)
	local own = Instance.new("UIScale")
	own.Name = "OptOut" -- UIScaleController leaves it alone
	own.Parent = g
	local ink = Instance.new("Frame")
	ink.Name = "Ink"
	ink.AnchorPoint = Vector2.new(0.5, 0.5)
	ink.Size = UDim2.fromScale(1.7, 1.8)
	ink.Rotation = 12
	ink.BorderSizePixel = 0
	ink.BackgroundColor3 = Color3.fromRGB(11, 10, 23)
	ink.Active = true -- no press lands on what is behind it
	ink.Parent = g
	for i, x in { 0, 1 } do
		local edge = Instance.new("Frame")
		edge.Name = "Edge" .. i
		edge.AnchorPoint = Vector2.new(0.5, 0)
		edge.Position = UDim2.fromScale(x, 0)
		edge.Size = UDim2.fromScale(0.02, 1)
		edge.BorderSizePixel = 0
		edge.BackgroundColor3 = Color3.fromRGB(255, 210, 46)
		edge.Parent = ink
	end
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui, slab = g, ink
	return ink
end

function InkWipe.play(covered: () -> ())
	turn += 1
	local mine = turn
	local ink = slab or build()
	;(gui :: ScreenGui).Enabled = true
	if #waiting == 0 then
		ink.Position = UDim2.fromScale(-1.1, 0.5)
	end
	table.insert(waiting, covered)
	local over = TweenService:Create(ink, COVER, { Position = UDim2.fromScale(0.5, 0.5) })
	over.Completed:Once(function()
		if turn ~= mine then
			return -- a newer wipe took over: it does this one's work too, in order (one menu opening another showed the city
			-- between them); each caller checks for itself
		end
		local now = waiting
		waiting = {}
		for _, work in now do
			work()
		end
		task.wait(HOLD)
		if turn ~= mine then
			return
		end
		local away = TweenService:Create(ink, CLEAR, { Position = UDim2.fromScale(2.1, 0.5) })
		away.Completed:Once(function()
			if turn == mine then
				(gui :: ScreenGui).Enabled = false
			end
		end)
		away:Play()
	end)
	over:Play()
end

return InkWipe

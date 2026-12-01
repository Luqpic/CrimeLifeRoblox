--!strict
-- Letterbox bars for a cinematic moment (2026-12-01, developer: NPC talks "hide other GUIs and add cinematic bars";
-- "Add cinematic bars when you are rolling"). Client only. Each user holds the bars under its own name; they slide in
-- while anyone holds them and out when the last lets go, so two moments overlapping never cut them.
--   CinematicBars.set("NpcTalk", true) ... CinematicBars.set("NpcTalk", false)
--   CinematicBars.bottom() -> the bottom bar, for a SKIP or a caption inside it
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CinematicBars = {}

CinematicBars.HEIGHT = 0.11 -- of the screen, each bar
CinematicBars.DISPLAY_ORDER = 6 -- over the HUD, under the conversation replies (7) and every panel
local INFO = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

local gui: ScreenGui? = nil
local holders: { [string]: boolean } = {}

local function ensure(): ScreenGui
	if gui and gui.Parent then
		return gui
	end
	local g = Instance.new("ScreenGui")
	g.Name = "CinematicBars"
	g.DisplayOrder = CinematicBars.DISPLAY_ORDER
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None
	g.ResetOnSpawn = false
	g.Enabled = false
	for _, edge in { "Top", "Bottom" } do
		local bar = Instance.new("Frame")
		bar.Name = edge
		bar.BorderSizePixel = 0
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.AnchorPoint = Vector2.new(0, if edge == "Top" then 1 else 0)
		bar.Position = UDim2.fromScale(0, if edge == "Top" then 0 else 1)
		bar.Size = UDim2.fromScale(1, CinematicBars.HEIGHT)
		bar.Parent = g
	end
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = g
	return g
end

function CinematicBars.set(owner: string, on: boolean)
	holders[owner] = if on then true else nil
	local show = next(holders) ~= nil
	local g = ensure()
	if show then
		g.Enabled = true
	end
	local h = CinematicBars.HEIGHT
	TweenService:Create(g:FindFirstChild("Top") :: Frame, INFO, { Position = UDim2.fromScale(0, if show then h else 0) }):Play()
	local t = TweenService:Create(g:FindFirstChild("Bottom") :: Frame, INFO, { Position = UDim2.fromScale(0, if show then 1 - h else 1) })
	t:Play()
	if not show then
		t.Completed:Once(function()
			if next(holders) == nil then
				g.Enabled = false
			end
		end)
	end
end

function CinematicBars.shown(): boolean
	return next(holders) ~= nil
end

function CinematicBars.bottom(): Frame
	return ensure():FindFirstChild("Bottom") :: Frame
end

return CinematicBars

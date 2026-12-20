--!strict
-- Letterbox bars for a cinematic moment (2026-12-01, developer: NPC talks "hide other GUIs and add cinematic bars";
-- "Add cinematic bars when you are rolling"). Client only. Each user holds the bars under its own name; they slide in
-- while anyone holds them and out when the last lets go, so two moments overlapping never cut them.
--   CinematicBars.set("NpcTalk", true) ... CinematicBars.set("NpcTalk", false)
--   CinematicBars.bottom() -> the bottom bar, for a SKIP or a caption inside it
--   CinematicBars.hideOthers("NpcTalk", true, keep?) ... (.., false): every other GUI off the screen meanwhile
--   CinematicBars.hideOverheads("Death", true) ... (.., false): only the world badges off (they read hiding())
--   CinematicBars.hiding() -> whether one holds either now
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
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

-- Everything else steps off the screen while a moment holds it (the NPC talk's, 2026-12-01, developer: "hide other GUIs
-- and add cinematic bars"; shared with the finisher camera 2026-12-02): every ScreenGui still showing but the bars, the
-- notifications and the holder's own `keep`, Roblox's chat, player list, emotes and health, and the phone's thumbstick
-- and jump. Exactly those come back when the last holder lets go.
-- DeathScreenGui (2026-12-20, developer: "Busted have no GUI"): a bust comes while the cuffed view holds every other GUI
-- off, so the BUSTED banner played inside a switched-off ScreenGui; the death screen is never one of the "others".
local KEEP = { CinematicBars = true, NotificationGui = true, DeathScreenGui = true }
local CORE_TYPES = { Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Health }
local hiders: { [string]: boolean } = {}
local hidden: { guis: { ScreenGui }, core: { [Enum.CoreGuiType]: boolean }, touch: boolean } = { guis = {}, core = {}, touch = true }

function CinematicBars.hideOthers(owner: string, on: boolean, keep: { [string]: boolean }?)
	local was = next(hiders) ~= nil
	hiders[owner] = if on then true else nil
	local now = next(hiders) ~= nil
	if now == was then
		return
	end
	if now then
		for _, g in Players.LocalPlayer:WaitForChild("PlayerGui"):GetChildren() do
			if g:IsA("ScreenGui") and g.Enabled and not KEEP[g.Name] and not (keep and keep[g.Name]) then
				g.Enabled = false
				table.insert(hidden.guis, g)
			end
		end
		for _, t in CORE_TYPES do
			hidden.core[t] = StarterGui:GetCoreGuiEnabled(t)
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, false)
		end
		hidden.touch = GuiService.TouchControlsEnabled
		GuiService.TouchControlsEnabled = false
	else
		for _, g in hidden.guis do
			if g.Parent then
				g.Enabled = true
			end
		end
		table.clear(hidden.guis)
		for t, shown in hidden.core do
			pcall(StarterGui.SetCoreGuiEnabled, StarterGui, t, shown)
		end
		table.clear(hidden.core)
		GuiService.TouchControlsEnabled = hidden.touch
	end
end

-- Is `g` off only because a holder of hideOthers turned it off? (2026-12-05 night: the death screen records it as on, so
-- a BUSTED screen over the cuffed view does not leave the HUD off for good.)
function CinematicBars.heldOff(g: Instance): boolean
	return table.find(hidden.guis, g :: any) ~= nil
end

-- World badges only, nothing else hidden (the death screen, 2026-12-03, developer: "During the death screen, hide all
-- teh overhead GUIs as well").
local overheadHiders: { [string]: boolean } = {}
function CinematicBars.hideOverheads(owner: string, on: boolean)
	overheadHiders[owner] = if on then true else nil
end

-- True while a moment holds hideOthers or hideOverheads. World badges read it (HeistClient's robbery overheads,
-- 2026-12-03, developer: "Hide the landmarks overheadGUIs when in dialog mode").
function CinematicBars.hiding(): boolean
	return next(hiders) ~= nil or next(overheadHiders) ~= nil
end

return CinematicBars

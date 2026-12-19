--!strict
-- GUI revamp (2026-11-30): applies the kit (ReplicatedStorage.UI.Kit, rules in UI.KitMap) to every
-- GUI in PlayerGui as it appears, and to every element a controller adds later (notification cards,
-- quest rows, hotbar slots, shop cards). Edit already carries the look (the same pass is run there),
-- so for those GUIs this pass only wires the live followers (fades, tints, mirrored text).
-- Every text in every GUI is styled, mapped or not: the developer's rule is one look everywhere.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(ReplicatedStorage.UI.Kit)
local KitMap = require(ReplicatedStorage.UI.KitMap) :: { [string]: { Kit.Rule } }
local PuzzleFx = require(ReplicatedStorage.UI.PuzzleFx)

-- Puzzle GUIs: every button gets PuzzleFx's hover lift and press squash (developer picked "Full juice").
local PUZZLES = {
	HeistPuzzleGui = true,
	LockpickGui = true,
	HeistModals = true,
	HackCodeGui = true,
	WordScrambleGui = true,
	CasinoJackpot = true,
}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

-- GUIs that are not ours to restyle
local EXCLUDE = {
	Freecam = true,
	BubbleChat = true,
	LoadingScreen = true, -- (UI 2.0: ReplicatedFirst draws it before the kit exists, in its own finished look)
	HudLayoutRef = true, -- (UI.HudLayout's empty safe-area probe)
}

local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function watch(gui: Instance)
	-- a Folder of ScreenGuis (TImeScripts) is skinned as one tree, its rules keyed by the folder's name
	if not (gui:IsA("LayerCollector") or gui:IsA("Folder")) or EXCLUDE[gui.Name] or watched[gui] then
		return
	end
	watched[gui] = true
	local rules = KitMap[gui.Name]
	Kit.apply(gui, rules)
	local puzzle = PUZZLES[gui.Name] == true
	if puzzle then
		for _, d in gui:GetDescendants() do
			if d:IsA("GuiButton") then
				PuzzleFx.bindButton(d)
			end
		end
	end
	gui.DescendantAdded:Connect(function(d)
		-- deferred: the controller that added it finishes setting it up (text, colours, children) first
		task.defer(function()
			if d.Parent and d:IsDescendantOf(gui) then
				Kit.applyOne(d, gui, rules)
				if puzzle and d:IsA("GuiButton") then
					PuzzleFx.bindButton(d)
				end
			end
		end)
	end)
end

for _, gui in playerGui:GetChildren() do
	task.spawn(watch, gui)
end
playerGui.ChildAdded:Connect(function(gui)
	task.defer(watch, gui)
end)

-- Overheads: world BillboardGuis (robbery badges, quest givers, enemy bars, casino uploads), rules
-- under "Billboard:<name>". Only BillboardGuis: SurfaceGuis are signs and screens, part of the art.
local watchedBoards: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function watchBoard(board: Instance)
	if not board:IsA("BillboardGui") or watchedBoards[board] then
		return
	end
	watchedBoards[board] = true
	local rules = KitMap["Billboard:" .. board.Name]
	Kit.apply(board, rules)
	board.DescendantAdded:Connect(function(d)
		task.defer(function()
			if d.Parent and d:IsDescendantOf(board) then
				Kit.applyOne(d, board, rules)
			end
		end)
	end)
end

-- Signs and screens (UI 2.0, 2026-12-20, developer: "Check every single GUI across teh explorer itself"; picker "Every GUI,
-- signs included"): a world SurfaceGui keeps its art, layout and colours; its words take the one font rule (Kit.font).
local watchedSigns: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function isText(d: Instance): boolean
	return d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")
end
local function watchSign(sign: Instance)
	if watchedSigns[sign] then
		return
	end
	watchedSigns[sign] = true
	for _, d in sign:GetDescendants() do
		if isText(d) then
			Kit.font(d :: any)
		end
	end
	sign.DescendantAdded:Connect(function(d)
		if isText(d) then
			task.defer(Kit.font, d :: any)
		end
	end)
end
for _, d in workspace:GetDescendants() do
	if d:IsA("BillboardGui") then
		task.spawn(watchBoard, d)
	elseif d:IsA("SurfaceGui") then
		task.spawn(watchSign, d)
	end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("BillboardGui") then
		-- deferred so the board's own children are in when it is skinned
		task.defer(watchBoard, d)
	elseif d:IsA("SurfaceGui") then
		task.defer(watchSign, d)
	end
end)

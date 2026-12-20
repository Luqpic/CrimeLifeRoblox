-- The Edit copies of run-time GUIs (StarterGui children with the attribute EditPreview, built by
-- ServerStorage.BuildScripts.BuildEditPreviews; 2026-11-30, picker "Edit matches Play") are previews for the Studio
-- viewport, not the GUIs players get: their scripts build the real ones. At server start, before any PlayerGui is
-- filled, they move to ServerStorage.EditPreviews (as Admin.AdminService does with the admin GUIs); a copy that still
-- reaches a PlayerGui is removed at once.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local StarterGui = game:GetService("StarterGui")

-- UI 2.2 (2026-12-20, developer: "Ensure to sync the designs from teh test play into teh edit mode studio"): the Edit
-- viewport has no Roblox top bar, so a GUI inside the top-bar inset draws 58 px higher in Edit than in Play. Edit's HUD
-- GUIs carry an Edit-only UIPadding "TopbarEditInset" (58 px top) that lines them up with Play; it goes here, at
-- server start, before any PlayerGui is filled.
for _, gui in StarterGui:GetChildren() do
	local inset = gui:FindFirstChild("TopbarEditInset")
	if inset and inset:IsA("UIPadding") then
		inset:Destroy()
	end
end

local folder = ServerStorage:FindFirstChild("EditPreviews") or Instance.new("Folder")
folder.Name = "EditPreviews"
folder.Parent = ServerStorage
for _, gui in StarterGui:GetChildren() do
	if gui:GetAttribute("EditPreview") then
		gui.Parent = folder
	end
end

local function guard(player: Player)
	local playerGui = player:WaitForChild("PlayerGui", 30)
	if not playerGui then
		return
	end
	local function check(child: Instance)
		if child:GetAttribute("EditPreview") then
			child:Destroy()
		end
	end
	for _, child in playerGui:GetChildren() do
		check(child)
	end
	playerGui.ChildAdded:Connect(check)
end
Players.PlayerAdded:Connect(guard)
for _, player in Players:GetPlayers() do
	task.spawn(guard, player)
end

--!strict
-- The gang turfs' look for this player (Crew.TurfLook, 2026-12-08): built for each ReplicatedStorage.Crew.Turfs entry,
-- repainted when its holder changes, its wall and motes drawn within TurfLook.SHOW_WITHIN of the camera.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local TurfLook = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("TurfLook"))

local player = Players.LocalPlayer
local turfs = ReplicatedStorage.Crew:WaitForChild("Turfs")
local folder = Instance.new("Folder")
folder.Name = "TurfLooks"
folder.Parent = Workspace

local looks: { TurfLook.Look } = {}
local function add(info: Instance)
	local look = TurfLook.build(info, folder)
	if not look then
		return
	end
	local function paint()
		look.paint(tonumber(info:GetAttribute("OwnerId")) or 0, tostring(info:GetAttribute("OwnerName") or ""), player.UserId)
	end
	paint()
	info:GetAttributeChangedSignal("OwnerId"):Connect(paint)
	info:GetAttributeChangedSignal("OwnerName"):Connect(paint)
	table.insert(looks, look)
end
for _, info in turfs:GetChildren() do
	add(info)
end
turfs.ChildAdded:Connect(add)

while true do
	local camera = Workspace.CurrentCamera
	if camera then
		local at = camera.CFrame.Position
		for _, look in looks do
			look.setShown(look.distance(at) <= TurfLook.SHOW_WITHIN)
		end
	end
	task.wait(0.5)
end

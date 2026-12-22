-- A row of all 20 cars, every seat filled with a copy of the player's own avatar, on a platform at y 900 above the camera
-- home (2026-12-22, "do their heads petrude out?"). Run in Play on the Server; workspace.HeadStage. Anchored cars.
local plr = game:GetService("Players"):GetPlayers()[1]
local cars = game.ReplicatedStorage.Vehicles.Cars
local O = Vector3.new(-250, 900, 1950)
local old = workspace:FindFirstChild("HeadStage")
if old then
	old:Destroy()
end
local stage = Instance.new("Folder")
stage.Name = "HeadStage"
stage.Parent = workspace
local floor = Instance.new("Part")
floor.Anchored, floor.Size, floor.Position = true, Vector3.new(420, 1, 160), O - Vector3.new(0, 0.5, 0)
floor.Color, floor.Parent = Color3.fromRGB(120, 120, 125), stage
plr.Character:PivotTo(CFrame.new(O + Vector3.new(0, 4, 60)))
plr.Character.Archivable = true
local tpl = plr.Character:Clone()
for _, d in tpl:GetDescendants() do
	if d:IsA("LuaSourceContainer") or d:IsA("Tool") then
		d:Destroy()
	end
end
local names = {}
for _, c in cars:GetChildren() do
	table.insert(names, c.Name)
end
table.sort(names)
local Catalog = require(game.ReplicatedStorage.Vehicles.Catalog)
for i, n in names do
	local car = cars[n]:Clone()
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	car:PivotTo(CFrame.new(O + Vector3.new(((i - 1) % 10 - 4.5) * 20, 6, math.floor((i - 1) / 10) * 45 - 40)))
	car.Parent = stage
	game:GetService("CollectionService"):AddTag(car, "NpcCar") -- (the live seat hooks: hands, RiderFit)
	for _, sn in { "DriveSeat", "Passenger1", "Passenger2", "Passenger3" } do
		local s = car:FindFirstChild(sn)
		if s then
			local p = tpl:Clone()
			p.Name = sn .. "Rider"
			for _, d in p:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored, d.CanCollide, d.Massless = false, false, true
				end
			end
			p:PivotTo(s.CFrame + Vector3.new(0, 2, 0))
			p.Parent = car
			local h = p:FindFirstChildOfClass("Humanoid")
			h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			s:Sit(h)
			local an = h:FindFirstChildOfClass("Animator")
			for k, id in { Catalog.SIT_ID or "rbxassetid://2506281703", if sn == "DriveSeat" then Catalog.SEAT_CLIPS.DriveIdle else Catalog.SEAT_CLIPS.RideIdle } do
				local a = Instance.new("Animation")
				a.AnimationId = id
				local t = an:LoadAnimation(a)
				t.Looped, t.Priority = true, if k == 1 then Enum.AnimationPriority.Action else Enum.AnimationPriority.Action2
				t:Play()
			end
		end
	end
	task.wait()
end
tpl:Destroy()
return #names

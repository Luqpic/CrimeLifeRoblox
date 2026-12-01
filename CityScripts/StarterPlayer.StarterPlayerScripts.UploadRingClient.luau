--!strict
-- The casino computers' upload rings (2026-12-02, developer: "form a glowing circle around it and make it green when the
-- player is in it and make it red when the player isn't in it"). CasinoServer shows a ring (tag UploadRing, attribute
-- Live) while a computer uploads; here it turns green while this player is within its Range of its Center (the desk's
-- own measure) and red otherwise, with a soft pulse so it reads as live. Local colour only: each player sees their own.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local GREEN, RED = Color3.fromRGB(110, 255, 90), Color3.fromRGB(255, 70, 70)

local rings: { [Instance]: boolean } = {}
for _, ring in CollectionService:GetTagged("UploadRing") do
	rings[ring] = true
end
CollectionService:GetInstanceAddedSignal("UploadRing"):Connect(function(ring)
	rings[ring] = true
end)
CollectionService:GetInstanceRemovedSignal("UploadRing"):Connect(function(ring)
	rings[ring] = nil
end)

local shown: { [Instance]: Color3 } = setmetatable({}, { __mode = "k" }) :: any
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	acc = 0
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pulse = 0.5 + 0.5 * math.sin(os.clock() * 4)
	for ring in rings do
		if not ring.Parent or not ring:GetAttribute("Live") then
			continue
		end
		local center = ring:GetAttribute("Center")
		local range = ring:GetAttribute("Range")
		local inside = root ~= nil and typeof(center) == "Vector3" and type(range) == "number"
			and (root.Position - center).Magnitude <= range
		local color = if inside then GREEN else RED
		for _, part in ring:GetChildren() do
			if part:IsA("BasePart") then
				if shown[ring] ~= color then
					part.Color = color
				end
				if part.Name == "Segment" then
					part.Transparency = 0.1 + 0.25 * pulse
				end
			end
		end
		shown[ring] = color
	end
end)

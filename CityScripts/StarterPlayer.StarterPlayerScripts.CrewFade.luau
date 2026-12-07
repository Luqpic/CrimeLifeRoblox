--!strict
-- CrewFade (2026-12-08, crew polish): your crew stands in rows behind you (Crew.CrewService.formationSpot), right where
-- the camera looks from, so a standing crew hid your own character and its name plates covered the middle of the screen.
-- A member that covers you on screen (its box over an eighth of yours, nearer the camera) fades, for you only
-- (LocalTransparencyModifier), and its plate goes with it; both come back as it steps out of the way. Other players'
-- crews and every other NPC are untouched.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local FADED = 0.7 -- its transparency while in the way
local COVER = 0.12 -- how much of your on-screen box a member must cover to fade (a crew standing behind you covered
-- 24 % of it, half your body, at the default camera)
local SPEED = 10 -- the fade's ease, per second
local SCAN = 0.5 -- s between looks for your crew (members come and go, props and guns come and go)

type Member = { root: BasePart, looks: { Instance }, plate: Instance?, plateWas: boolean?, alpha: number }
local members: { [Model]: Member } = {}

local function apply(m: Member, alpha: number)
	m.alpha = alpha
	for _, look in m.looks do
		(look :: any).LocalTransparencyModifier = alpha
	end
	local plate = m.plate
	if plate and plate:IsA("BillboardGui") then
		if alpha >= 0.3 and m.plateWas == nil then
			m.plateWas = plate.Enabled
			plate.Enabled = false
		elseif alpha < 0.3 and m.plateWas ~= nil then
			plate.Enabled = m.plateWas
			m.plateWas = nil
		end
	end
end

-- The on-screen box of a body from its feet to the top of its head, `half` studs either side; nil when behind the camera.
local function box(camera: Camera, root: Vector3, top: Vector3, half: number): (Vector2?, Vector2?, number)
	local side = camera.CFrame.RightVector * half
	local low, high, depth = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge), math.huge
	for _, p in { root + side, root - side, top + side, top - side } do
		local v = camera:WorldToViewportPoint(p)
		if v.Z <= 0 then
			return nil, nil, 0
		end
		low, high, depth = low:Min(Vector2.new(v.X, v.Y)), high:Max(Vector2.new(v.X, v.Y)), math.min(depth, v.Z)
	end
	return low, high, depth
end

local function scan()
	local enemies = Workspace:FindFirstChild("Enemies")
	local seen: { [Model]: boolean } = {}
	for _, model in if enemies then enemies:GetChildren() else {} do
		local root = model:FindFirstChild("HumanoidRootPart")
		if model:IsA("Model") and model:GetAttribute("CrewOwner") == player.UserId and root and root:IsA("BasePart") then
			seen[model] = true
			local looks = {}
			for _, d in model:GetDescendants() do
				if (d:IsA("BasePart") and d ~= root) or d:IsA("Decal") then
					table.insert(looks, d)
				end
			end
			local head = model:FindFirstChild("Head")
			local m = members[model] or { root = root, looks = looks, alpha = 0 }
			m.root, m.looks, m.plate = root, looks, head and head:FindFirstChild("CrewGUI")
			members[model] = m
			if m.alpha > 0 then
				apply(m, m.alpha) -- (a prop or gun that came out since)
			end
		end
	end
	for model in members do
		if not seen[model] then
			members[model] = nil
		end
	end
end

local nextScan = 0
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if now >= nextScan then
		nextScan = now + SCAN
		scan()
	end
	if not next(members) then
		return
	end
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local own = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if not (head and head:IsA("BasePart") and own and own:IsA("BasePart") and camera) then
		return
	end
	local down, up = Vector3.new(0, 3, 0), Vector3.new(0, 0.6, 0)
	local youLow, youHigh, youDepth = box(camera, own.Position - down, head.Position + up, 1)
	local area = if youLow and youHigh then (youHigh.X - youLow.X) * (youHigh.Y - youLow.Y) else 0
	for _, m in members do
		local target = 0
		if youLow and youHigh and area > 1 then
			local low, high, depth = box(camera, m.root.Position - down, m.root.Position + Vector3.new(0, 2.2, 0), 1.4)
			if low and high and depth < youDepth - 0.5 then
				local w = math.min(high.X, youHigh.X) - math.max(low.X, youLow.X)
				local h = math.min(high.Y, youHigh.Y) - math.max(low.Y, youLow.Y)
				if w > 0 and h > 0 and w * h >= area * COVER then
					target = FADED
				end
			end
		end
		if m.alpha ~= target then
			local alpha = m.alpha + (target - m.alpha) * math.min(1, dt * SPEED)
			apply(m, if math.abs(target - alpha) < 0.01 then target else alpha)
		end
	end
end)

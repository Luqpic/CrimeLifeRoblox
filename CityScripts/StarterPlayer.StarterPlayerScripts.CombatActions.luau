-- Wounded finishers and stealth takedowns (combat, 2026-11-20), the client side: shows "E  FINISH" or "E  TAKEDOWN"
-- (StarterGui.CombatHint) when one is possible and sends it on E, gamepad X or a tap on the hint
-- (ReplicatedStorage.Combat.Remotes.Finish). The server (Enemy.Scripts.Finishers) checks everything again.
-- "E  STOMP" (2026-12-05 night): anyone crawling within FINISH_RANGE (police, gangs and civilians: attribute Crawling,
-- set by Enemy.Scripts.Downed while the crawl plays), the nearest first. Only while crawling (2026-12-05 late, developer: "You can only stomp them only
-- when they are in crawl mode"): a body knocked down but not downed gets up and is not offered.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local ENEMY_TAG = require(ReplicatedStorage.Enemy.Constants).ENEMY_TAG
local finishRemote = ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Remotes"):WaitForChild("Finish")
local player = Players.LocalPlayer
local hint = player:WaitForChild("PlayerGui"):WaitForChild("CombatHint"):WaitForChild("Hint") :: TextButton

local FINISH_RANGE = 8
local TAKEDOWN_RANGE = 5
local BEHIND_DOT = -0.5

local current: Model? = nil
local currentKind: string? = nil

-- The nearest enemy to finish (wounded, close) or to take down (crouched, behind one that has not noticed you).
local function pick(): (Model?, string?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or character:GetAttribute("TakingDown") == true then -- (mid finisher or chokehold: nothing to offer)
		return nil, nil
	end
	local crouched = root:GetAttribute("IsCrouching") == true
	local best, bestKind, bestDistance = nil, nil, math.huge
	-- (2026-12-17 night optimisation: the distance first, then the lookups; every tagged body in the city was looked into
	-- ten times a second)
	local here = root.Position
	for _, tag in { ENEMY_TAG, "Civilian" } do
		for _, model in CollectionService:GetTagged(tag) do
			local body = model:IsA("Model") and model.PrimaryPart
			if not body or (here - body.Position).Magnitude > FINISH_RANGE then
				continue
			end
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if body and humanoid and humanoid.Health > 0 and model:GetAttribute("TakenDown") ~= true
				and model:GetAttribute("Crawling") == true and model:GetAttribute("Faction") ~= "Crew" then
				local distance = (root.Position - body.Position).Magnitude
				if distance <= FINISH_RANGE and distance < bestDistance then
					best, bestKind, bestDistance = model, "Stomp", distance
				end
			end
		end
	end
	if best then
		return best, bestKind
	end
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		local enemyRoot = model:IsA("Model") and model.PrimaryPart
		if not enemyRoot or (here - enemyRoot.Position).Magnitude > FINISH_RANGE then -- (FINISH_RANGE > TAKEDOWN_RANGE)
			continue
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		-- (never a player's crew: Crew.CrewService, 2026-12-06)
		if enemyRoot and humanoid and humanoid.Health > 0 and model:GetAttribute("Faction") ~= "Crew" then
			local offset = root.Position - enemyRoot.Position
			local distance = offset.Magnitude
			if distance < bestDistance then
				if model:GetAttribute("Wounded") == true and model:GetAttribute("TakenDown") ~= true and distance <= FINISH_RANGE then
					best, bestKind, bestDistance = model, "Finish", distance
				elseif crouched and (model:GetAttribute("Aware") ~= true or model:GetAttribute("AIState") == "Search") and distance <= TAKEDOWN_RANGE then
					local look = Vector3.new(enemyRoot.CFrame.LookVector.X, 0, enemyRoot.CFrame.LookVector.Z)
					local flat = Vector3.new(offset.X, 0, offset.Z)
					if look.Magnitude > 0.01 and flat.Magnitude > 0.01 and look.Unit:Dot(flat.Unit) <= BEHIND_DOT then
						best, bestKind, bestDistance = model, "Takedown", distance
					end
				end
			end
		end
	end
	return best, bestKind
end

-- Finish: the hint and E / pad X / a tap on it. Takedown (developer picker 2026-11-20, "Prompt + chokehold"): a
-- ProximityPrompt on the enemy's back, made here so only this player sees it (E / pad X / tap).
local function act()
	if current and (currentKind == "Finish" or currentKind == "Stomp") then
		finishRemote:FireServer(current, currentKind)
	end
end

local takedownPrompt = Instance.new("ProximityPrompt")
takedownPrompt.Name = "TakedownPrompt"
takedownPrompt.ActionText = "Takedown"
takedownPrompt.ObjectText = "Silent"
takedownPrompt.KeyboardKeyCode = Enum.KeyCode.E
takedownPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
takedownPrompt.HoldDuration = 0
takedownPrompt.MaxActivationDistance = TAKEDOWN_RANGE + 1
takedownPrompt.RequiresLineOfSight = false
takedownPrompt.Triggered:Connect(function()
	if current and currentKind == "Takedown" then
		finishRemote:FireServer(current, "Takedown")
	end
end)

task.spawn(function()
	while true do
		current, currentKind = pick()
		hint.Visible = currentKind == "Finish" or currentKind == "Stomp"
		local back = if currentKind == "Takedown" and current then current.PrimaryPart else nil
		if takedownPrompt.Parent ~= back then
			takedownPrompt.Parent = back
		end
		if currentKind == "Finish" or currentKind == "Stomp" then
			local word = if currentKind == "Stomp" then "STOMP" else "FINISH"
			hint.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then word else "E  " .. word
		end
		task.wait(0.1)
	end
end)

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		act()
	end
end)
hint.Activated:Connect(act)

-- Crouch stealth (developer, 2026-11-20): a soft dark edge round the screen while the server reports the character
-- Hidden (attribute Stealth, written by ServerScriptService.Movement.Scripts.Stealth). The edges are four black
-- frames with gradients under Vignette in this ScreenGui; this script fades their BackgroundTransparency between 1
-- (off) and SHOWN. To look at it in Edit, set the four edges' BackgroundTransparency to 0.1. (Plain frames, not a
-- CanvasGroup: a CanvasGroup's children did not draw in the Studio capture.)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local edges = script.Parent:WaitForChild("Vignette"):GetChildren()
local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SHOWN = 0.1 -- each edge's BackgroundTransparency while hidden

local function show(hidden: boolean)
	for _, edge in edges do
		if edge:IsA("GuiObject") then
			TweenService:Create(edge, FADE, { BackgroundTransparency = if hidden then SHOWN else 1 }):Play()
		end
	end
end

local connection: RBXScriptConnection? = nil
local function watch(character: Model)
	if connection then
		connection:Disconnect()
	end
	show(character:GetAttribute("Stealth") == "Hidden")
	connection = character:GetAttributeChangedSignal("Stealth"):Connect(function()
		show(character:GetAttribute("Stealth") == "Hidden")
	end)
end

local player = Players.LocalPlayer
player.CharacterAdded:Connect(watch)
if player.Character then
	watch(player.Character)
end

-- The eye bar (2026-11-21, developer: "Add an eye level bar that shows your sneak visibility on top of the faint
-- vignette"; picker "Above crosshair, crouched"). EyeBar (built in Edit above the crosshair, hidden) shows while
-- crouched. It fills as the nearest enemy, cop or guard (tag Enemy) that faces you with a clear line nears your notice
-- range (the character's StealthRange, from the server's Stealth): empty at NOTICE_FROM times the range, full at it.
-- White, amber from AMBER, red inside the range (it notices you). Worked out every STEP seconds.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ENEMY_TAG = require(game:GetService("ReplicatedStorage"):WaitForChild("Enemy"):WaitForChild("Constants")).ENEMY_TAG

local eyeBar = script.Parent:WaitForChild("EyeBar")
local eye = eyeBar:WaitForChild("Eye")
local eyeStroke = eye:WaitForChild("UIStroke")
local pupil = eye:WaitForChild("Pupil")
local fill = eyeBar:WaitForChild("Track"):WaitForChild("Fill")
-- 2026-12-01 (GUI icons): the drawn eye (EyeIcon, UI.Icons) replaces the round Eye (hidden in Edit, still coloured
-- here). It is shut while nobody is close to noticing you and opens, with its blink, from AMBER (UI.IconFx.swap).
local IconFx = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("IconFx"))
local eyeIcon = eyeBar:WaitForChild("EyeIcon")
local eyeOpen = false
local NOTICE_FROM, AMBER, STEP = 2, 0.5, 0.1
local WHITE, AMBER_COLOR, RED = Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 213, 74), Color3.fromRGB(255, 75, 75)
local FILL = TweenInfo.new(STEP, Enum.EasingStyle.Linear)
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.RespectCanCollide = true -- zone boxes and other ghost parts hide nobody

-- 0 (nobody near noticing) .. 1 (inside the notice range of an enemy facing you with a clear line).
local function visibility(character: Model, range: number): number
	local head = character:FindFirstChild("Head") :: BasePart?
	if not head then
		return 0
	end
	local best = 0
	for _, model in CollectionService:GetTagged(ENEMY_TAG) do
		local enemyHead = model:FindFirstChild("Head") :: BasePart?
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		-- (a player's crew notices nobody: Crew.CrewService, 2026-12-06)
		if enemyHead and humanoid and humanoid.Health > 0 and model:GetAttribute("Faction") ~= "Crew" then
			local offset = head.Position - enemyHead.Position
			local distance = offset.Magnitude
			if distance > 0.01 and distance < range * NOTICE_FROM then
				local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
				local look = (root or enemyHead).CFrame.LookVector
				-- Facing you: an enemy does not notice a crouched player behind it (EnemyAI).
				if look:Dot(offset.Unit) >= 0 then
					sight.FilterDescendantsInstances = { character, model }
					if not workspace:Raycast(enemyHead.Position, offset, sight) then
						best = math.max(best, math.clamp((range * NOTICE_FROM - distance) / (range * (NOTICE_FROM - 1)), 0, 1))
					end
				end
			end
		end
	end
	return best
end

local since = 0
RunService.Heartbeat:Connect(function(dt)
	since += dt
	if since < STEP then
		return
	end
	since = 0
	local character = player.Character
	local range = character and character:GetAttribute("StealthRange")
	local crouched = character ~= nil and character:GetAttribute("Stealth") ~= nil and typeof(range) == "number"
	eyeBar.Visible = crouched
	if not crouched then
		fill.Size = UDim2.fromScale(0, 1)
		return
	end
	local seen = visibility(character :: Model, range :: number)
	local color = if seen >= 1 then RED elseif seen >= AMBER then AMBER_COLOR else WHITE
	TweenService:Create(fill, FILL, { Size = UDim2.fromScale(seen, 1) }):Play()
	fill.BackgroundColor3, eyeStroke.Color, pupil.BackgroundColor3 = color, color, color
	if (seen >= AMBER) ~= eyeOpen then
		eyeOpen = seen >= AMBER
		IconFx.swap(eyeIcon, if eyeOpen then "EyeOpen" else "EyeClosed")
	end
end)

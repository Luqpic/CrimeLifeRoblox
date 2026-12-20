--!strict
-- The police as this player sees and hears them (2026-12-02; pickers: shouted lines, backup brings real officers, more
-- SFX, aimed-at police warn then turn hostile). Server side: ServerScriptService.Wanted.PoliceBrain.
--   callouts   PoliceRemotes.Callout(model, text, key): a kit bubble over the officer's head for CALLOUT_TIME, one per
--              officer (a new line replaces it), glued to the head (smaller from afar, UI 2.2); radio lines carry a squelch
--   radio      an officer's Radio attribute (the earpiece clip): a squelch where it stands
--   backup     an officer standing up with attribute Backup: a short siren there
--   aiming     with a gun out, the crosshair on police or a guard within AIM_RANGE reports it (AimedAt, 4 a second);
--              the server warns, then turns them hostile after about 2 s
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("PoliceRemotes")
local Callout = remotes:WaitForChild("Callout") :: RemoteEvent
local AimedAt = remotes:WaitForChild("AimedAt") :: RemoteEvent
local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))

local CALLOUT_TIME = 2.4
local AIM_RANGE = 160
local SOUNDS = {
	squelch = HouseSounds.Squelch, -- (was Pro Sound Effects "Radio Static 5")
	siren = HouseSounds.SirenShort, -- (was Creator Store "single police siren short")
}
local RADIO_KEYS = { radio = true, backup = true, officerDown = true, lost = true }

local function sound(id: string, parent: Instance, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = 160
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 6)
end

------------------------------------------------------------------------------------------------ callouts
local bubbles: { [Instance]: BillboardGui } = setmetatable({}, { __mode = "k" }) :: any
local function bubble(model: Model, text: string, key: string)
	local head = model:FindFirstChild("Head") :: BasePart?
	-- (2026-12-02) a dazed or finished officer says nothing: FINISH THEM holds the spot over its nameplate
	if not head or model:GetAttribute("Wounded") == true or model:GetAttribute("TakenDown") == true then
		return
	end
	local old = bubbles[model]
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "PoliceCallout"
	gui.Adornee = head
	-- Same anchor as the officer's nameplate (EnemyGUI: Head, 2.1 studs up, 170 x 40 px). The gui is 140 px tall
	-- and centred there, the line sits in its top 44 px: always 16 px above the nameplate, at any distance.
	-- UI 2.2 (2026-12-20, developer: "conversation between npc gui is too big from afar and their fonts are inconsistent
	-- and they are too above teh npc"): glued to the head like the nameplates (OverheadFixedSize: shrinks with distance,
	-- stops past 60 studs), one face for every line (KitDisplay: Luckiest Guy, chats included), 1.4 studs up, so the line
	-- sits just over the nameplate.
	gui.Size = UDim2.fromOffset(240, 96)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.4, 0) -- (world space: straight above the head from any camera angle; a StudsOffset leans with the camera, 2026-12-10)
	gui:SetAttribute("OverheadGlued", true)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 60
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.new(0.5, 0, 0, 22)
	holder.Size = UDim2.new(1, 0, 0, 44)
	holder.Parent = gui
	local pop = Instance.new("UIScale")
	pop.Name = "Pop" -- (on the line, not the holder: the holder carries the distance Glue, and two scales on one fight)
	pop.Scale = 0.6
	local label = Instance.new("TextLabel")
	label.Name = "Line"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, 34)
	-- (gang and crew lines since 2026-12-09 afternoon, Enemy.Scripts.Callouts: a red plate and a green one)
	local side = string.sub(key, 1, 4)
	label.BackgroundColor3 = if RADIO_KEYS[key] then Color3.fromRGB(30, 60, 120)
		elseif side == "gang" then Color3.fromRGB(120, 28, 34)
		elseif side == "crew" then Color3.fromRGB(34, 105, 52)
		else Color3.fromRGB(26, 32, 70)
	label.Text = text
	label:SetAttribute("KitDisplay", true)
	label.TextSize = 17
	label.TextColor3 = if key == "warn" or key == "spot" then Color3.fromRGB(255, 220, 90) else Color3.new(1, 1, 1)
	label.Parent = holder
	pop.Parent = label
	local pad = Instance.new("UIPadding")
	pad.Name = "KitPad"
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	pad.Parent = label
	pcall(Kit.skin, label, "Plate", { always = true, tint = side == "gang" or side == "crew" })
	pcall(Kit.text, label)
	gui.Parent = player:WaitForChild("PlayerGui")
	bubbles[model] = gui
	TweenService:Create(pop, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(CALLOUT_TIME, function()
		if bubbles[model] == gui then
			TweenService:Create(pop, TweenInfo.new(0.15), { Scale = 0.01 }):Play()
			task.wait(0.16)
			gui:Destroy()
			bubbles[model] = nil
		elseif gui.Parent then
			gui:Destroy()
		end
	end)
	if RADIO_KEYS[key] then
		sound(SOUNDS.squelch, head, 0.45)
	end
end
Callout.OnClientEvent:Connect(function(model: Instance, text: string, key: string)
	if typeof(model) == "Instance" and model:IsA("Model") and type(text) == "string" then
		bubble(model, text, if type(key) == "string" then key else "")
	end
end)

------------------------------------------------------------------------------------------------ radio and backup
local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function watchOfficer(model: Instance)
	if watched[model] or not model:IsA("Model") then
		return
	end
	watched[model] = true
	model:GetAttributeChangedSignal("Radio"):Connect(function()
		local head = model:FindFirstChild("Head")
		if head then
			sound(SOUNDS.squelch, head, 0.35)
		end
	end)
	if model:GetAttribute("Backup") then
		local root = model:FindFirstChild("HumanoidRootPart")
		if root then
			sound(SOUNDS.siren, root, 0.6)
		end
	end
	model:GetAttributeChangedSignal("Backup"):Connect(function()
		local root = model:FindFirstChild("HumanoidRootPart")
		if root and model:GetAttribute("Backup") then
			sound(SOUNDS.siren, root, 0.6)
		end
	end)
end
local function watchFolder(folder: Instance)
	for _, m in folder:GetChildren() do
		watchOfficer(m)
	end
	folder.ChildAdded:Connect(watchOfficer)
end
task.spawn(function()
	local police = workspace:WaitForChild("Police", 60)
	if police then
		watchFolder(police)
	end
end)
-- loose officers (heist police, backup) may stand up elsewhere: any model that gets a Radio or Backup attribute later
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Model") and d:FindFirstChildOfClass("Humanoid") and (d:GetAttribute("EnemyTemplate") == "Police" or d:GetAttribute("EnemyTemplate") == "Armed Police") then
		watchOfficer(d)
	end
end)

------------------------------------------------------------------------------------------------ aimed at
local BC = require(ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("Constants")) :: any
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
local function gunOut(): boolean
	local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute(BC.DAMAGE_ATTRIBUTE) ~= nil and not tool:GetAttribute(BC.MELEE_HIT_EFFECT_ATTRIBUTE)
end
-- (2026-12-03) civilians too: CivilianService ducks them, or holds them up from close
local CollectionService = game:GetService("CollectionService")
local function lawModel(hit: Instance): Model?
	local model = hit:FindFirstAncestorOfClass("Model")
	while model and not model:FindFirstChildOfClass("Humanoid") do
		model = model:FindFirstAncestorOfClass("Model")
	end
	if not model then
		return nil
	end
	local template = model:GetAttribute("EnemyTemplate")
	if template == "Police" or template == "Armed Police" or model:GetAttribute("WitnessRole") == "Guard"
		or CollectionService:HasTag(model, "Civilian")
	then
		return model
	end
	return nil
end
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.25 then
		return
	end
	acc = 0
	if not gunOut() then
		return
	end
	local camera = workspace.CurrentCamera
	local size = camera.ViewportSize
	local ray = camera:ViewportPointToRay(size.X / 2, size.Y / 2)
	aimParams.FilterDescendantsInstances = { player.Character :: Instance }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * (AIM_RANGE + 20), aimParams)
	local model = hit and lawModel(hit.Instance)
	if model then
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			AimedAt:FireServer(model)
		end
	end
end)

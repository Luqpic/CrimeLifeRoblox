-- DialogModule: NPC conversations (quest givers, the Illegal Supplier). Same API as the third-party engine it replaces
-- (new, dialogs, addDialog, triggerDialog, hideGui, nextOption, responded, active), so QuestDialogueController and
-- SupplierDialogueController are unchanged.
--
-- 2026-12-01 (developer: "For the NPC interactives, slide the camera behind the player and the npc's head looks at the
-- player (only if the player is in front of the npc), the player cannot interact with the npc from behind"; "Revamp the
-- overhead GUI for the npc ... on the side like a side chat GUI but overhead for them, then your cursor becomes free
-- (because your camera will be locked on to the NPC from behind your character) and select the choices, also please ensure
-- the overhead gui of the text of the NPC doesn't scale as I go further or nearer"; picker "Chat thread"):
--   * the NPC's line types into a chat bubble beside their head (StarterGui.NpcChatBubble, a BillboardGui sized in
--     pixels, so it never grows or shrinks with distance), its tail on the head;
--   * your replies are reply bubbles on the right of the screen (StarterGui.NpcChatGui), popping in one after another:
--     click, tap, or the number keys; LEAVE (or Q, or the pad's B) ends it;
--   * the camera slides behind your shoulder onto the NPC, your character turns to face them and stands still, the cursor
--     is free, the HUD steps away (UI.Panels "Dialogue");
--   * an NPC's head follows you while you are in front of it and close; from behind its prompt does not show at all.
-- The NPC's overhead name plate (Head.gui: name and arrow) stays as it was and hides while you talk.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")

local UI = ReplicatedStorage:WaitForChild("UI")
local Panels = require(UI:WaitForChild("Panels"))
local Transitions = require(UI:WaitForChild("Transitions"))
local Kit = require(UI:WaitForChild("Kit"))

local DialogModule = {}
DialogModule.__index = DialogModule

local FOV_SOURCE = "Dialogue"
local TALKING_FOV = 62
local TICK_SOUND = script.sounds.tick
local END_TICK_SOUND = script.sounds.tick2
local TYPE_STEP = 0.02
local FRONT_DOT = 0.15 -- in front: within about 80 degrees of where the NPC faces
local LOOK_RANGE = 16 -- studs: an NPC tracks you inside this
local TALK_RANGE = 14 -- studs: a conversation ends if you are somehow pushed past this
local CAMERA_SPEED = 7 -- the camera's glide (exponential, per second)
local REPLY_W, REPLY_H = 360, 52
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five,
	Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }


------------------------------------------------------------------------------------------------ the GUIs
-- Built here for both uses: run in Edit to make the StarterGui copies (Edit shows what Play shows), and at run time only
-- if a copy is missing.
local function make(class: string, props: { [string]: any }): any
	local o = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	if props.Parent then
		o.Parent = props.Parent
	end
	return o
end

function DialogModule.build(parent: Instance)
	local bubbleGui = parent:FindFirstChild("NpcChatBubble")
	if not bubbleGui then
		bubbleGui = make("BillboardGui", {
			Name = "NpcChatBubble",
			ResetOnSpawn = false,
			AlwaysOnTop = true,
			LightInfluence = 0,
			Size = UDim2.fromOffset(380, 190),
			-- beside the head on the NPC's LEFT (2026-12-01, developer: "Make the dialog question from the NPC on the left
			-- side of the screen"), a little above it; in pixels
			SizeOffset = Vector2.new(-0.62, 0.12),
			MaxDistance = 200,
			Enabled = false,
			Parent = parent,
		})
		local tail = make("Frame", {
			Name = "Tail",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -18, 0.5, 6), -- points right, at the head
			Size = UDim2.fromOffset(22, 22),
			Rotation = 45,
			BackgroundColor3 = Color3.fromRGB(32, 40, 78),
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = bubbleGui,
		})
		make("UIStroke", { Color = Kit.OUTLINE, Thickness = 3, Parent = tail })
		local bubble = make("Frame", {
			Name = "Bubble",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -22, 0.5, 0),
			Size = UDim2.new(1, -22, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.fromRGB(32, 40, 78),
			ZIndex = 2,
			Parent = bubbleGui,
		})
		make("UIScale", { Name = "Pop", Parent = bubble })
		make("UIPadding", {
			PaddingTop = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 14),
			PaddingLeft = UDim.new(0, 16),
			PaddingRight = UDim.new(0, 16),
			Parent = bubble,
		})
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
			Parent = bubble,
		})
		make("TextLabel", {
			Name = "NameTag",
			LayoutOrder = 1,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 22),
			Text = "Illegal Supplier",
			TextSize = 16,
			TextColor3 = Color3.fromRGB(255, 190, 46),
			ZIndex = 3,
			Parent = bubble,
		})
		make("TextLabel", {
			Name = "Line",
			LayoutOrder = 2,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = "You holding? I move supplies, no questions, cash on the spot.",
			TextSize = 20,
			TextWrapped = true,
			RichText = true,
			TextColor3 = Color3.new(1, 1, 1),
			ZIndex = 3,
			Parent = bubble,
		})
	end

	local chatGui = parent:FindFirstChild("NpcChatGui")
	if not chatGui then
		chatGui = make("ScreenGui", {
			Name = "NpcChatGui",
			ResetOnSpawn = false,
			DisplayOrder = 7, -- over the cinematic bars (UI.CinematicBars, 6)
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
			Enabled = false,
			Parent = parent,
		})
		local replies = make("Frame", {
			Name = "Replies",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -28, 0.6, 0),
			Size = UDim2.fromOffset(REPLY_W, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = chatGui,
		})
		make("UIScale", { Name = "FitScale", Parent = replies })
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
			Parent = replies,
		})
		-- (no "YOUR REPLY" label: 2026-12-01, developer: "remove the label 'Your reply'")
		for i = 1, 9 do
			local b = make("TextButton", {
				Name = "Reply" .. i,
				LayoutOrder = i,
				Size = UDim2.fromOffset(REPLY_W, REPLY_H),
				Text = "",
				BackgroundColor3 = Color3.fromRGB(46, 58, 110),
				AutoButtonColor = false,
				Visible = i <= 3,
				ZIndex = 2,
				Parent = replies,
			})
			make("TextLabel", {
				Name = "Label",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(48, 0),
				Size = UDim2.new(1, -60, 1, -4),
				Text = if i == 1 then "Yeah, take them off my hands." elseif i == 2 then "Where do I even find supplies?" else "Not today.",
				TextSize = 18,
				TextWrapped = true,
				TextColor3 = Color3.new(1, 1, 1),
				ZIndex = 3,
				Parent = b,
			})
			make("TextLabel", {
				Name = "Key",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 12, 0.5, -2),
				Size = UDim2.fromOffset(30, 28),
				Text = tostring(i),
				TextSize = 16,
				TextColor3 = Color3.new(1, 1, 1),
				BackgroundColor3 = Color3.fromRGB(255, 190, 46),
				ZIndex = 3,
				Parent = b,
			})
		end
		make("TextButton", {
			Name = "Leave",
			LayoutOrder = 20,
			Size = UDim2.fromOffset(130, 36),
			Text = "LEAVE  Q",
			TextSize = 15,
			TextColor3 = Color3.new(1, 1, 1),
			BackgroundColor3 = Color3.fromRGB(46, 58, 110),
			AutoButtonColor = false,
			ZIndex = 2,
			Parent = replies,
		})
	end
	return bubbleGui, chatGui
end

-- Edit builds the copies and leaves; only a running client goes on.
if not RunService:IsRunning() or not RunService:IsClient() then
	return DialogModule
end
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local CameraAuthority = require(ReplicatedStorage.Modules.CameraAuthority) -- (client only: it does not load in Edit)

local bubbleGui = playerGui:WaitForChild("NpcChatBubble", 10)
local chatGui = playerGui:WaitForChild("NpcChatGui", 10)
if not (bubbleGui and chatGui) then
	bubbleGui, chatGui = DialogModule.build(playerGui)
end
local bubble = (bubbleGui :: any).Bubble :: Frame
local bubbleNameTag = bubble:WaitForChild("NameTag") :: TextLabel
local bubbleLine = bubble:WaitForChild("Line") :: TextLabel
local bubblePop = bubble:WaitForChild("Pop") :: UIScale
local replies = (chatGui :: any).Replies :: Frame
local repliesFit = replies:WaitForChild("FitScale") :: UIScale
local leaveButton = replies:WaitForChild("Leave") :: TextButton
local CinematicBars = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("CinematicBars"))
do -- a copy saved before 2026-12-01 still has the "YOUR REPLY" label
	local oldTag = replies:FindFirstChild("YouTag")
	if oldTag then
		oldTag:Destroy()
	end
end

local function replyButton(i: number): TextButton
	return replies:FindFirstChild("Reply" .. i) :: TextButton
end

-- Replies fit phones: never taller than half the screen, never wider than 40 % of it.
local function fitReplies()
	local camera = workspace.CurrentCamera
	local vp = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	repliesFit.Scale = math.clamp(math.min(vp.X * 0.4 / REPLY_W, vp.Y * 0.62 / (REPLY_H * 4 + 120)), 0.6, 1)
end

------------------------------------------------------------------------------------------------ state
local registry: { [ProximityPrompt]: any } = {}
local npcs: { any } = {}
local current: any = nil -- the conversation open now (one at a time)

local function rootOf(model: Instance?): BasePart?
	return model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function playerRoot(): BasePart?
	return rootOf(player.Character)
end

-- the player stands in front of this NPC
local function inFront(self): boolean
	local npcRoot, myRoot = rootOf(self.npc), playerRoot()
	if not (npcRoot and myRoot) then
		return false
	end
	local to = myRoot.Position - npcRoot.Position
	to = Vector3.new(to.X, 0, to.Z)
	if to.Magnitude < 0.5 then
		return true
	end
	local look = npcRoot.CFrame.LookVector
	look = Vector3.new(look.X, 0, look.Z)
	return look.Magnitude > 0.01 and look.Unit:Dot(to.Unit) > FRONT_DOT
end

------------------------------------------------------------------------------------------------ prompts: never from behind
-- Every NPC prompt (tag NPCprompt) shows only while no conversation is open, and a registered NPC's only while you are in
-- front of it. Checked a few times a second.
-- (2026-12-17 night optimisation: a prompt further than its own reach is left as it is; it cannot show from there, and
-- it is checked again as you come near)
local function promptAt(prompt: ProximityPrompt): Vector3?
	local holder = prompt.Parent
	if holder and holder:IsA("Attachment") then
		return holder.WorldPosition
	elseif holder and holder:IsA("BasePart") then
		return holder.Position
	elseif holder and holder:IsA("Model") then
		return holder:GetPivot().Position
	end
	return nil
end

local function refreshPrompts()
	local seen: { [ProximityPrompt]: boolean } = {}
	local me = playerRoot()
	local mine = me and me.Position
	local function check(prompt: ProximityPrompt)
		if seen[prompt] then
			return
		end
		seen[prompt] = true
		local at = mine and promptAt(prompt)
		if at and (at - mine).Magnitude > prompt.MaxActivationDistance + 8 then
			return
		end
		local self = registry[prompt]
		-- `blocked`: the owner turned this NPC's talk off (a civilian holding a grudge against you)
		local want = current == nil and (self == nil or (not self.blocked and inFront(self)))
		if prompt.Enabled ~= want then
			prompt.Enabled = want
		end
	end
	for _, prompt in CollectionService:GetTagged("NPCprompt") do
		if prompt:IsA("ProximityPrompt") then
			check(prompt)
		end
	end
	for prompt in registry do
		if prompt.Parent then
			check(prompt)
		end
	end
end
task.spawn(function()
	while true do
		refreshPrompts()
		task.wait(0.15)
	end
end)

------------------------------------------------------------------------------------------------ heads follow you
-- The neck through ShoulderCamera.joint (it poses a Motor6D's C0 or, on the newer rigs these NPCs use, an
-- AnimationConstraint's Attachment0), found again when the NPC streams in.
local ShoulderCamera = require(ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("Scripts"):WaitForChild("ShoulderCamera"))

-- (2026-12-17 night optimisation: every registered NPC in the city was looked up each frame; now only those near enough
-- to look at you, or with the head still turned, picked NEAR_EVERY s apart with NEAR_MARGIN studs to spare)
local NEAR_EVERY, NEAR_MARGIN = 0.25, 12
local nearNpcs: { any } = {}
local nearAt = 0
RunService.RenderStepped:Connect(function(dt: number)
	local myChar = player.Character
	local myHead = myChar and myChar:FindFirstChild("Head") :: BasePart?
	local a = 1 - math.exp(-8 * dt)
	local now = os.clock()
	if now >= nearAt then
		nearAt = now + NEAR_EVERY
		table.clear(nearNpcs)
		for _, self in npcs do
			if self.npc.Parent then
				local head = self.headPart
				if not (head and head.Parent == self.npc) then
					head = self.npc:FindFirstChild("Head") :: BasePart?
					self.headPart = head
				end
				if self.posed or (myHead and head and (myHead.Position - head.Position).Magnitude < LOOK_RANGE + NEAR_MARGIN) then
					table.insert(nearNpcs, self)
				end
			end
		end
	end
	for _, self in nearNpcs do
		if not self.npc.Parent then
			continue
		end
		if not (self.neck and self.neck.alive()) then
			self.neck = ShoulderCamera.joint(self.npc, "Head", "Neck")
			self.yaw, self.pitch = 0, 0
		end
		local neck = self.neck
		local torso = self.npc:FindFirstChild("UpperTorso") or self.npc:FindFirstChild("Torso")
		if not (neck and torso and torso:IsA("BasePart")) then
			continue
		end
		local yaw, pitch = 0, 0
		local npcHead = self.npc:FindFirstChild("Head") :: BasePart?
		if myHead and npcHead and inFront(self) and (myHead.Position - npcHead.Position).Magnitude < LOOK_RANGE then
			local d = (torso :: BasePart).CFrame:VectorToObjectSpace((myHead.Position - npcHead.Position).Unit)
			yaw = math.clamp(math.atan2(-d.X, -d.Z), -1.1, 1.1)
			pitch = math.clamp(math.asin(math.clamp(d.Y, -1, 1)), -0.45, 0.45)
		end
		self.yaw += (yaw - self.yaw) * a
		self.pitch += (pitch - self.pitch) * a
		if math.abs(self.yaw) > 0.001 or math.abs(self.pitch) > 0.001 or self.posed then
			neck.set(neck.rest * CFrame.Angles(0, self.yaw, 0) * CFrame.Angles(self.pitch, 0, 0))
			self.posed = math.abs(self.yaw) > 0.001 or math.abs(self.pitch) > 0.001
		end
	end
end)

------------------------------------------------------------------------------------------------ the camera and you
local controls: any = nil
local function setControls(on: boolean)
	if not controls then
		local ok, module = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
		end)
		controls = if ok then module else false
	end
	if controls then
		if on then
			controls:Enable()
		else
			controls:Disable()
		end
	end
end

local CAMERA_STEP = "NpcTalkCamera"
local cameraGoal: CFrame? = nil
local function talkCamera(dt: number)
	local self = current
	local camera = workspace.CurrentCamera
	if not (self and camera) then
		return
	end
	local myRoot, npcHead = playerRoot(), self.npc:FindFirstChild("Head") :: BasePart?
	if not (myRoot and npcHead) then
		return
	end
	local flat = npcHead.Position - myRoot.Position
	flat = Vector3.new(flat.X, 0, flat.Z)
	if flat.Magnitude < 0.1 then
		return
	end
	local dir = flat.Unit
	local right = dir:Cross(Vector3.yAxis)
	-- over the left shoulder, close behind your head: your head and shoulder at the right edge of the frame (your replies
	-- beside it), the NPC a little right of centre with room for its bubble on its left (2026-12-01), never hidden
	local myHead = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	local headPos = if myHead then myHead.Position else myRoot.Position + Vector3.new(0, 1.5, 0)
	local eye = headPos - dir * 3.2 - right * 2.4 + Vector3.new(0, 0.5, 0)
	local target = npcHead.Position - right * 0.2 - Vector3.new(0, 0.4, 0)
	cameraGoal = CFrame.lookAt(eye, target)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = camera.CFrame:Lerp(cameraGoal :: CFrame, 1 - math.exp(-CAMERA_SPEED * dt))
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default -- the cursor is free to pick a reply
	UserInputService.MouseIconEnabled = true
	-- you turn to face the NPC
	local face = CFrame.lookAt(myRoot.Position, myRoot.Position + dir)
	myRoot.CFrame = myRoot.CFrame:Lerp(face, 1 - math.exp(-10 * dt))
	-- your body shows in the shot (2026-12-03, developer: "if you are in first person and you talk, your character
	-- becomes invisible"): CameraAuthority shows it in every Scriptable shot since 2026-12-09
end

-- Everything else steps off the screen while you talk (2026-12-01, developer: "hide other GUIs and add cinematic bars"):
-- the HUD leaves through Panels ("Dialogue"); every other ScreenGui still showing, Roblox's own chat, player list and
-- emotes, and the phone's thumbstick and jump go too, and exactly those come back. Taken after the weapon is put
-- away, so a weapon's crosshair and ammo card are already off and never come back without it.
local KEEP_SHOWN = { NpcChatGui = true } -- (with the bars and the notifications, which CinematicBars always keeps)

-- Every crew steps out of the shot too (2026-12-18, developer: "Hide my crew whenever I am in a dialogue menu"; picker
-- "Every crew + strip"): on your screen only, each crew model (tag CrewSide: yours and other players') fades out, its
-- parts, faces and paint (LocalTransparencyModifier), its plate and effects off, its outline skipped (attribute
-- TalkHidden, CharacterOutlines); exactly those come back. One that arrives mid-talk hides too. The crew strip is a
-- ScreenGui, so hideOthers below already takes it.
local CREW_TAG = "CrewSide"
local crewHidden: { [Instance]: string } = {}
local crewAdded: RBXScriptConnection? = nil
local function hideCrew(model: Instance)
	if not model:IsA("Model") then
		return
	end
	model:SetAttribute("TalkHidden", true)
	crewHidden[model] = "Model"
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			crewHidden[d] = "Local"
			d.LocalTransparencyModifier = 1
		elseif (d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("Highlight") or d:IsA("ParticleEmitter")
			or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light")) and (d :: any).Enabled then
			crewHidden[d] = "Enabled";
			(d :: any).Enabled = false
		end
	end
end
local function hideCrews(on: boolean)
	local CollectionService = game:GetService("CollectionService")
	if on then
		for _, model in CollectionService:GetTagged(CREW_TAG) do
			hideCrew(model)
		end
		if not crewAdded then
			crewAdded = CollectionService:GetInstanceAddedSignal(CREW_TAG):Connect(function(model)
				task.defer(hideCrew, model) -- (its parts are in by the next step)
			end)
		end
		return
	end
	if crewAdded then
		crewAdded:Disconnect()
		crewAdded = nil
	end
	for d, how in crewHidden do
		if d.Parent then
			if how == "Model" then
				d:SetAttribute("TalkHidden", nil)
			elseif how == "Local" then
				(d :: any).LocalTransparencyModifier = 0
			else
				(d :: any).Enabled = true
			end
		end
	end
	table.clear(crewHidden)
end

local function hideOthers(on: boolean)
	CinematicBars.hideOthers("NpcTalk", on, KEEP_SHOWN)
	hideCrews(on)
end

local function beginTalk(self)
	if current == self then
		return
	end
	current = self
	refreshPrompts()
	Panels.opened("Dialogue", function()
		self:hideGui()
	end)
	setControls(false)
	DialogModule._bindLeave(true)
	-- a weapon goes away while you talk (no gun in their face; the crosshair and first person step aside)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:UnequipTools()
	end
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
	CameraAuthority.FieldOfView:Set(FOV_SOURCE, TALKING_FOV)
	RunService:BindToRenderStep(CAMERA_STEP, Enum.RenderPriority.Camera.Value + 50, talkCamera)
	hideOthers(true)
	CinematicBars.set("NpcTalk", true)
	fitReplies()
	chatGui.Enabled = true
	-- the bubble never wider than 45 % of the screen (phones), at the same pixel size near or far
	local viewport = if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
	bubbleGui.Size = UDim2.fromOffset(math.min(380, math.floor(viewport.X * 0.45)), 190)
	bubbleGui.Adornee = self.npc:FindFirstChild("Head")
	bubbleNameTag.Text = string.upper(self.npcName)
	bubbleGui.Enabled = true
	bubblePop.Scale = 0.6
	TweenService:Create(bubblePop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- the overhead name plate steps aside while you talk
	local plate = self.npcGui
	if plate then
		plate.Enabled = false
	end
end

-- instant: no glide back (a death: the body is gone or new). 2026-12-01: dying mid-talk left the replies, the bubble and
-- the hidden HUD up for good while the bars had gone; the hand-back now never waits on the glide's Completed (a fixed
-- wait instead) and a death ends the talk at once.
local function endTalk(self, instant: boolean?)
	if current ~= self then
		return
	end
	-- 2026-12-03 (developer: "when I talk to teh illegal suplier during the dialog mode, I died while carrying the item,
	-- this caused a broken GUI glitch"): the death screen puts back at respawn every GUI that was on when you died, so a
	-- talk closed while it was up (the sale's late answer, any hideGui) came back as its LEAVE button over the new life.
	-- Every close waits for the death screen to finish, then closes at once.
	if playerGui:GetAttribute("DeathScreenUp") then
		if not self._closeAfterDeath then
			self._closeAfterDeath = true
			task.spawn(function()
				local since = os.clock()
				while playerGui:GetAttribute("DeathScreenUp") and os.clock() - since < 30 do
					task.wait(0.2)
				end
				self._closeAfterDeath = nil
				endTalk(self, true)
			end)
		end
		return
	end
	current = nil
	RunService:UnbindFromRenderStep(CAMERA_STEP)
	CameraAuthority.FieldOfView:Clear(FOV_SOURCE)
	CinematicBars.set("NpcTalk", false) -- the bars leave with the camera's glide back
	-- hand the camera back from where it is: a short glide to your own view first, never a cut
	local camera = workspace.CurrentCamera
	local myChar = player.Character
	local head = myChar and myChar:FindFirstChild("Head") :: BasePart?
	local myRoot = playerRoot()
	if camera and head and myRoot and not instant then
		local look = myRoot.CFrame.LookVector
		local goal = CFrame.lookAt(head.Position - look * 4 + Vector3.new(0, 1, 0), head.Position + look * 10)
		local glide = TweenService:Create(camera, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = goal })
		glide:Play()
		task.wait(0.3)
	end
	if current == nil and camera then
		camera.CameraType = Enum.CameraType.Custom
		local humanoid = myChar and myChar:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
	if current == nil then
		setControls(true)
		DialogModule._bindLeave(false)
		chatGui.Enabled = false
		bubbleGui.Enabled = false
		bubbleGui.Adornee = nil
		hideOthers(false)
		Panels.closed("Dialogue")
	end
	local plate = self.npcGui
	if plate then
		plate.Enabled = true
	end
	refreshPrompts()
	self.fireEnded:Fire()
end

------------------------------------------------------------------------------------------------ replies
local replyConnections: { RBXScriptConnection } = {}
-- The number keys are the hotbar's too: while replies are up they are bound above it and sunk (2026-12-01: pressing 1
-- equipped the first weapon instead of answering).
local KEY_ACTION = "NpcTalkReplyKeys"
local KEY_PRIORITY = Enum.ContextActionPriority.High.Value + 100

local function clearReplies()
	ContextActionService:UnbindAction(KEY_ACTION)
	for _, c in replyConnections do
		c:Disconnect()
	end
	table.clear(replyConnections)
	for i = 1, 9 do
		replyButton(i).Visible = false
	end
end

local isTouch = function(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function showReplies(self, dialogNum: number, list: { string })
	clearReplies()
	local chosen = false
	local function choose(i: number)
		if chosen or not self.active then
			return
		end
		chosen = true
		self.active = false
		TICK_SOUND:Play()
		local picked = replyButton(i)
		-- the picked reply pops, the rest fade
		for j = 1, #list do
			local b = replyButton(j)
			if b ~= picked then
				Transitions.fade(b, 1, 0.15)
			end
		end
		Transitions.pop(picked, true, 0.18)
		task.delay(0.22, function()
			clearReplies()
		end)
		self.fireResponded:Fire(i, dialogNum)
	end
	for i, text in list do
		local b = replyButton(i)
		if not b then
			break
		end
		local label = b:FindFirstChild("Label") :: TextLabel?
		if label then
			label.Text = string.upper(text)
			local kt = label:FindFirstChild("KitText")
			if kt and kt:IsA("TextLabel") then
				kt.Text = string.upper(text)
			end
		end
		local key = b:FindFirstChild("Key")
		if key and key:IsA("GuiObject") then
			key.Visible = not isTouch()
		end
		Transitions.set(b, 0)
		b.Visible = true
		Transitions.pop(b, true, 0.2)
		if b:GetAttribute("KitPiece") then
			Kit.set(b, "ButtonNavy")
		end
		table.insert(replyConnections, b.MouseEnter:Connect(function()
			if b:GetAttribute("KitPiece") then
				Kit.set(b, "ButtonLime")
			end
			END_TICK_SOUND:Play()
		end))
		table.insert(replyConnections, b.MouseLeave:Connect(function()
			if b:GetAttribute("KitPiece") then
				Kit.set(b, "ButtonNavy")
			end
		end))
		table.insert(replyConnections, b.Activated:Connect(function()
			choose(i)
		end))
		END_TICK_SOUND:Play()
		task.wait(0.08)
	end
	ContextActionService:BindActionAtPriority(KEY_ACTION, function(_, state, input)
		if state == Enum.UserInputState.Begin then
			local n = table.find(KEYS, input.KeyCode)
			if n and n <= #list then
				choose(n)
			end
		end
		return Enum.ContextActionResult.Sink
	end, false, KEY_PRIORITY, table.unpack(KEYS))
end

-- LEAVE: the button, Q or the pad's B, any time in a conversation
local function leave()
	if current then
		current:hideGui()
	end
end
leaveButton.Activated:Connect(leave)
local LEAVE_ACTION = "NpcTalkLeave"
function DialogModule._bindLeave(on: boolean)
	if on then
		ContextActionService:BindActionAtPriority(LEAVE_ACTION, function(_, state)
			if state == Enum.UserInputState.Begin then
				leave()
			end
			return Enum.ContextActionResult.Sink
		end, false, KEY_PRIORITY, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
	else
		ContextActionService:UnbindAction(LEAVE_ACTION)
	end
end
local function leaveLabel()
	leaveButton.Text = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then "LEAVE  Q" else "LEAVE"
	local kt = leaveButton:FindFirstChild("KitText")
	if kt and kt:IsA("TextLabel") then
		kt.Text = leaveButton.Text
	end
end
leaveLabel()
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(leaveLabel)

-- dying mid-conversation ends it at once (the controllers close their own objects too)
local function endOnDeath()
	CameraAuthority.FieldOfView:Clear(FOV_SOURCE)
	if current then
		local self = current
		self.active = false
		clearReplies()
		task.spawn(function()
			-- the death screen raises DeathScreenUp from its own Died handler; endTalk then waits for it to finish
			-- (2026-12-01: closed under it, the replies and bars came back with the restore and the HUD stayed off)
			task.wait(0.1)
			endTalk(self, true)
		end)
	end
end
local function watchDeath(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(endOnDeath)
	end
end
player.CharacterAdded:Connect(function(character)
	endOnDeath()
	watchDeath(character)
end)
if player.Character then
	task.spawn(watchDeath, player.Character)
end

------------------------------------------------------------------------------------------------ typing
local typingToken = 0
-- 2026-12-02 (developer: "You can speed up dialogue by clicking anywhere in the screen"; picker "Only on the bubble"): a
-- click or tap on the speech bubble finishes the line being typed; clicks anywhere else do nothing.
local hurry = false
bubble.Active = true
bubble.InputBegan:Connect(function(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
		hurry = true
	end
end)
local function typeLine(text: string)
	typingToken += 1
	hurry = false
	local mine = typingToken
	local plain = text:gsub("%b<>", "")
	bubbleLine.Text = text
	bubbleLine.MaxVisibleGraphemes = 0
	local kt = bubbleLine:FindFirstChild("KitText")
	if kt and kt:IsA("TextLabel") then
		kt.Text = text
		kt.MaxVisibleGraphemes = 0
	end
	for i = 1, utf8.len(plain) or #plain do
		if typingToken ~= mine then
			return false
		end
		if hurry then
			break -- the rest at once (below)
		end
		bubbleLine.MaxVisibleGraphemes = i
		if kt and kt:IsA("TextLabel") then
			kt.MaxVisibleGraphemes = i
		end
		if i % 2 == 0 then
			TICK_SOUND:Play()
		end
		task.wait(TYPE_STEP)
	end
	bubbleLine.MaxVisibleGraphemes = -1
	if kt and kt:IsA("TextLabel") then
		kt.MaxVisibleGraphemes = -1
	end
	return typingToken == mine
end

------------------------------------------------------------------------------------------------ the object
function DialogModule.new(npcName, npc, prompt, animation)
	local self = setmetatable({}, DialogModule)
	self.npcName = npcName
	self.npc = npc
	self.dialogs = {}
	self.responses = {}
	self.dialogOption = 1
	self.active = false
	self.talking = false
	self.prompt = prompt
	self.npcGui = nil
	task.spawn(function()
		local head = npc:WaitForChild("Head", 60)
		local plate = head and head:WaitForChild("gui", 10)
		if plate then
			self.npcGui = plate
			local dialogPlate = plate:FindFirstChild("dialog")
			if dialogPlate and dialogPlate:IsA("GuiObject") then
				dialogPlate.Visible = false -- the old in-world plate: the chat bubble replaced it
			end
		end
	end)
	self.neck = nil -- (ShoulderCamera.joint, found in the head loop)
	self.yaw, self.pitch, self.posed = 0, 0, false

	local eventSignal = Instance.new("BindableEvent")
	self.responded = eventSignal.Event
	self.fireResponded = eventSignal
	-- ended: fires each time a conversation with this NPC closes (a reply, LEAVE, a death, walking off), 2026-12-03
	local endedSignal = Instance.new("BindableEvent")
	self.ended = endedSignal.Event
	self.fireEnded = endedSignal

	if animation ~= nil then
		local newAnimation = Instance.new("Animation")
		newAnimation.AnimationId = animation
		local humanoid = npc:WaitForChild("Humanoid")
		local animator = humanoid:FindFirstChildOfClass("Animator") or humanoid
		animator:LoadAnimation(newAnimation):Play()
	end

	registry[prompt] = self
	table.insert(npcs, self)
	self.connections = {}
	return self
end

function DialogModule:addDialog(dialogText, responseOptions)
	table.insert(self.dialogs, { text = dialogText, responses = responseOptions })
end

function DialogModule:sortDialogs(sortFunc)
	table.sort(self.dialogs, sortFunc or function(a, b)
		return a.text < b.text
	end)
end

function DialogModule:triggerDialog(triggeringPlayer, questionNumber)
	if #self.dialogs == 0 then
		warn("No dialogs available for NPC: " .. self.npcName)
		return
	end
	if current ~= nil and current ~= self then
		return -- one conversation at a time
	end
	if current == nil and not inFront(self) then
		return -- never from behind (the prompt is hidden there too)
	end
	-- never from afar or dead (2026-12-01: a late reply from the server reopened a talk after a death, from the spawn:
	-- in front of an NPC is a half of the map, so the front check alone let it through)
	local myRoot, npcRoot = playerRoot(), rootOf(self.npc)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if current == nil and (not (myRoot and npcRoot) or (myRoot.Position - npcRoot.Position).Magnitude > TALK_RANGE
		or not humanoid or humanoid.Health <= 0) then
		return
	end
	local dialogNum = questionNumber or self.dialogOption
	local dialog = self.dialogs[dialogNum]
	beginTalk(self)
	clearReplies()
	task.spawn(function()
		self.talking = true
		local finished = typeLine(dialog.text)
		self.talking = false
		if not finished or current ~= self then
			return
		end
		self.active = true
		showReplies(self, dialogNum, dialog.responses)
		-- a safety net: pushed away (a car, an explosion) ends it
		while self.active and current == self do
			local myRoot, npcRoot = playerRoot(), rootOf(self.npc)
			if not (myRoot and npcRoot) or (myRoot.Position - npcRoot.Position).Magnitude > TALK_RANGE then
				self:hideGui()
				break
			end
			task.wait(0.2)
		end
	end)
end

-- Ends the conversation, typing `exitQuip` first when there is one (held 2 s). notActuallyAnExitQuip keeps it open.
function DialogModule:hideGui(exitQuip, notActuallyAnExitQuip)
	self.active = false
	clearReplies()
	if exitQuip and current == self then
		task.spawn(function()
			self.talking = true
			local finished = typeLine(exitQuip)
			self.talking = false
			if notActuallyAnExitQuip or not finished then
				return
			end
			task.wait(2)
			if current == self and bubbleLine.Text == exitQuip then
				endTalk(self)
			end
		end)
		return
	end
	typingToken += 1
	if not notActuallyAnExitQuip then
		task.spawn(endTalk, self)
	end
end

-- An NPC that comes and goes (street civilians, 2026-12-03): its talk closes and it is forgotten.
function DialogModule:destroy()
	if current == self then
		endTalk(self, true)
	end
	registry[self.prompt] = nil
	local i = table.find(npcs, self)
	if i then
		table.remove(npcs, i)
	end
	self.fireResponded:Destroy()
	self.fireEnded:Destroy()
end

function DialogModule:nextOption()
	self.dialogOption += 1
	if #self.dialogs < self.dialogOption then
		warn("No next dialog option for, " .. self.npcName)
		self.dialogOption -= 1
	end
	return self.dialogOption
end

return DialogModule

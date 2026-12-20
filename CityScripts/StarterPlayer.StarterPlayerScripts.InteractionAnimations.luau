-- Robbery interaction animations (developer 2026-11-20: "Add animations for robbing the cash register, using teh safe,
-- hacking teh computer so otehr players can see you interact with them"; picker "Every interaction"). A clip plays on
-- the local character, whose Animator replicates it to everyone, while a robbery prompt is held and while its minigame
-- is open. Which clip, by the prompt's ActionText; the ids come from ReplicatedStorage.Combat.Clips (one not uploaded
-- yet plays nothing).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Clips = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Clips"))
local player = Players.LocalPlayer

-- While held (ActionText, lower case, contains the pattern): Register = prying the drawer open, then scooping; ATM = a
-- device into the card slot, then hacking the keypad and pulling the cash (2026-12-05, developer: "Remake the robbing
-- cash register animation, atm gets their own animation"); Kneel = down on a knee, then working; Hack = a phone read in
-- both hands. Then what the hand holds (ReplicatedStorage.HeldProps, put there by the server so everyone sees it; 2026-12-08,
-- developer: "Add props to animation such as cash to robbing registers, id cards to atms"): in the first part, in the
-- loop. Slot machines (Crack Open) are pried and scooped like a register (2026-12-08).
-- Reach (UI 2.2, 2026-12-20, developer: "ad a new animation for the part where you prompt to carry supplies"; picker
-- "Crouch and reach"): bent down, both hands gripping the thing while a carry prompt fills; the pick-up plays after.
local HOLDS = {
	{ "rob register", "Register", nil, "Cash" }, { "rob atm", "ATM", "IdCard", "Cash" }, { "rip out", "ATM" },
	{ "rob thing", "Register", nil, "Cash" }, { "crack open", "Register", nil, "Cash" }, { "steal supplies", "Reach" },
	{ "grab gold", "Reach" }, { "crack safe", "Kneel" }, { "attach c4", "Kneel", "C4", "C4" }, { "pick lock", "Kneel" }, { "deposit", "Kneel" },
	{ "hack camera", "Hack", nil, "Phone" },
}
-- Once triggered: a one-shot. (2026-12-19: a carried supply plays its own pick-up as its Tool arrives, watchCarry below;
-- only the dropped bag keeps the generic one)
local TRIGGERED = { { "pick up bag", "PickUp" } }
-- While open (ScreenGui.Enabled): the kind and the prop. The code from the hacked computer is read off a phone.
local MINIGAMES = { LockpickGui = { "Kneel" }, HackCodeGui = { "Hack", "Phone" }, WordScrambleGui = { "Type" } }
-- The action lock (developer 2026-11-20: "tween them into the place and fixate their character in that spot"; picker
-- "Locked until it ends"): the character eases to STAND_MIN..STAND_MAX studs from the object, facing it, over
-- TWEEN_SECONDS, and the movement controls are off until the hold ends or the minigame closes.
local STAND_MIN, STAND_MAX, TWEEN_SECONDS = 2.2, 3.2, 0.25

local cache: { [string]: AnimationTrack } = {}
local animator: Animator? = nil
local current: string? = nil
local playing: { AnimationTrack } = {}
local holding: ProximityPrompt? = nil
local generation = 0

local function getAnimator(): Animator?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local found = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if found ~= animator then
		animator = found
		cache = {}
	end
	return found
end

-- The kind, then the props of its first part and its loop.
local function kindOf(prompt: ProximityPrompt, list): (string?, string?, string?)
	local text = string.lower(prompt.ActionText)
	for _, entry in list do
		if string.find(text, entry[1], 1, true) then
			return entry[2], entry[3], entry[4]
		end
	end
	return nil
end

-- The prop in the hand, or none: asked of the server only when it changes.
local request = ReplicatedStorage:WaitForChild("HeldProps"):WaitForChild("Request") :: RemoteEvent
local held: string? = nil
local function hold(name: string?)
	if name ~= held then
		held = name
		request:FireServer(name)
	end
end

local controls: any = nil
local function getControls(): any
	if controls == nil then
		local ok, module = pcall(function()
			return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: any)
		end)
		controls = if ok and module then module:GetControls() else false
	end
	return controls or nil
end

local locked = false
-- (BodyLocked: the shoulder camera and shift lock leave the body facing the object while it is set, ReplicatedStorage
-- .Modules.BodyFacing; 2026-12-05 evening, a gun out turned the body back to the camera)
local function unlock()
	if locked then
		locked = false
		local c = getControls()
		if c then
			c:Enable()
		end
		if player.Character then
			player.Character:SetAttribute("BodyLocked", nil)
		end
	end
end

-- Lock the controls; with a prompt, ease into place in front of its object, facing it.
local function lock(prompt: ProximityPrompt?)
	if not locked then
		locked = true
		local c = getControls()
		if c then
			c:Disable()
		end
		if player.Character then
			player.Character:SetAttribute("BodyLocked", true)
		end
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local holder = prompt and prompt.Parent
	local target = if holder and holder:IsA("Attachment") then holder.WorldPosition
		elseif holder and holder:IsA("BasePart") then holder.Position
		else nil
	if not (root and target) then
		return
	end
	local flat = Vector3.new(root.Position.X - target.X, 0, root.Position.Z - target.Z)
	if flat.Magnitude < 0.1 then
		return
	end
	local spot = Vector3.new(target.X, root.Position.Y, target.Z) + flat.Unit * math.clamp(flat.Magnitude, STAND_MIN, STAND_MAX)
	local goal = CFrame.lookAt(spot, Vector3.new(target.X, spot.Y, target.Z))
	local start = root.CFrame
	local began = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		local alpha = math.min(1, (os.clock() - began) / TWEEN_SECONDS)
		if not locked or not root.Parent then
			connection:Disconnect()
			return
		end
		root.CFrame = start:Lerp(goal, TweenService:GetValue(alpha, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
		root.AssemblyLinearVelocity = Vector3.zero
		if alpha >= 1 then
			connection:Disconnect()
		end
	end)
end

local function stop()
	unlock()
	hold(nil)
	generation += 1
	for _, track in playing do
		track:Stop(0.2)
	end
	table.clear(playing)
	current = nil
end

local function loop(use: string): AnimationTrack?
	local a = getAnimator()
	local track = a and Clips.track(a, use, cache)
	if track then
		track.Looped = true
		track:Play(0.15)
		table.insert(playing, track)
	end
	return track
end

-- A kind with a first part: that once, then its loop.
local INTRO = {
	Kneel = { "KneelDown", "KneelLoop" },
	Register = { "RegisterOpen", "Register" },
	ATM = { "ATMOpen", "ATM" },
	Reach = { "ReachDown", "ReachLoop" },
}

local function start(kind: string, introProp: string?, loopProp: string?)
	if current == kind then
		return
	end
	stop()
	current = kind
	local intro = INTRO[kind]
	if not intro then
		hold(loopProp)
		loop(kind)
		return
	end
	local a = getAnimator()
	local down = a and Clips.track(a, intro[1], cache)
	if not down then
		hold(loopProp)
		loop(intro[2])
		return
	end
	hold(introProp)
	down.Looped = false
	down:Play(0.15)
	table.insert(playing, down)
	local mine = generation
	task.delay(math.max(0.2, (if down.Length > 0 then down.Length else 0.7) - 0.1), function()
		if generation == mine then
			hold(loopProp)
			loop(intro[2])
		end
	end)
end

local function minigameOpen(): boolean
	local gui = player:FindFirstChildOfClass("PlayerGui")
	for name in MINIGAMES do
		local screen = gui and gui:FindFirstChild(name)
		if screen and screen:IsA("ScreenGui") and screen.Enabled then
			return true
		end
	end
	return false
end

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	local kind, introProp, loopProp = kindOf(prompt, HOLDS)
	if kind then
		holding = prompt
		start(kind, introProp, loopProp)
		lock(prompt)
		-- a prompt removed or hidden mid-hold (a crew member robbed it, the robbery ended) never sends HoldEnded: the
		-- clip and the lock end here too (2026-12-10, developer: "When I rob a register, I am stuck in a loop")
		local function gone()
			if holding == prompt then
				holding = nil
				if not minigameOpen() then
					stop()
				end
			end
		end
		prompt.Destroying:Once(gone)
		prompt.AncestryChanged:Once(function(_, parent)
			if not parent then
				gone()
			end
		end)
	end
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	if prompt == holding then
		task.delay(0.1, function() -- (a completed hold hides the prompt too: Triggered stops it first)
			if holding == prompt then
				holding = nil
				if not minigameOpen() then
					stop()
				end
			end
		end)
	end
end)

ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	if prompt == holding then
		holding = nil
		if not minigameOpen() then
			stop()
		end
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local kind = kindOf(prompt, TRIGGERED)
	if kind then
		stop()
		local a = getAnimator()
		local track = a and Clips.track(a, kind, cache)
		if track then
			track.Looped = false
			track:Play(0.1)
		end
	end
end)

-- Minigames keep their clip going while open.
local playerGui = player:WaitForChild("PlayerGui")
for name, spec in MINIGAMES do
	local kind, prop = spec[1], spec[2]
	task.spawn(function()
		local screen = playerGui:WaitForChild(name, 30)
		if not (screen and screen:IsA("ScreenGui")) then
			return
		end
		screen:GetPropertyChangedSignal("Enabled"):Connect(function()
			if screen.Enabled then
				start(kind, nil, prop)
				lock(nil)
			elseif current == kind and not holding then
				stop()
			end
		end)
	end)
end

player.CharacterAdded:Connect(function()
	stop()
	held = nil -- (the old character's prop went with it)
	holding = nil
end)

-- Carrying supplies (2026-12-11, developer: "Add a carry objects animation (for carrying illegal supplies)"): while the
-- character holds a Tool marked IsSupplyCarryTool (CarryState's food box, barrel, ATM, camera, gold bar, jewel), a hold
-- clip keeps it in front at Action (arms and torso: the walk and run keep the legs). Each supply its own (2026-12-19,
-- developer: "Create animation for when a player tries to carry each supplying objects"; picker "Own pick-up + own hold
-- each"): the Tool's attribute CarryClip ("Box", "Barrel", "ATM", "GoldBar", "Jewel", "Camera") picks Carry<that>,
-- and PickUp<that> plays once over it at Action4 as the Tool arrives, ending on the hold's pose. The Tool's Grip puts
-- the item between both hands in that hold. A Tool without one keeps the generic Carry.
local carryTrack: AnimationTrack? = nil
local pickTrack: AnimationTrack? = nil
local function watchCarry(character: Model)
	local function refresh()
		local tool = character:FindFirstChildOfClass("Tool")
		local carrying = tool ~= nil and tool:GetAttribute("IsSupplyCarryTool") == true
		if carrying and not (carryTrack and carryTrack.IsPlaying) then
			local a = getAnimator()
			local own = tool and tool:GetAttribute("CarryClip")
			local hold = if type(own) == "string" and Clips.id("Carry" .. own) then "Carry" .. own else "Carry"
			carryTrack = a and Clips.track(a, hold, cache)
			if carryTrack then
				carryTrack.Priority = Enum.AnimationPriority.Action
				carryTrack.Looped = true
				carryTrack:Play(0.25)
			end
			pickTrack = if a and type(own) == "string" then Clips.track(a, "PickUp" .. own, cache) else nil
			if pickTrack then
				pickTrack.Priority = Enum.AnimationPriority.Action4
				pickTrack.Looped = false
				-- (Movement's legs layer, IdleLegs etc., plays at Action4 under any held Tool: equal weights halved the squat,
				-- the hands 0.5 short of the item. Same-priority tracks blend by weight: 50 to about 1 is the pick-up's.)
				pickTrack:Play(0.1, 50)
			end
		elseif not carrying and carryTrack then
			carryTrack:Stop(0.25)
			carryTrack = nil
			if pickTrack and pickTrack.IsPlaying then
				pickTrack:Stop(0.2) -- (dropped mid-lift)
			end
			pickTrack = nil
		end
	end
	character.ChildAdded:Connect(refresh)
	character.ChildRemoved:Connect(refresh)
	refresh()
end
player.CharacterAdded:Connect(watchCarry)
if player.Character then
	task.spawn(watchCarry, player.Character)
end

--[[
	BackHolsterClient (client; 2026-12-01, developer: "Reuse the aiming animation, putting weapon at the back (use first
	slot) and equip/dequip animation from OBT with sounds"; pickers "Slot 1 on the back", "Other slots from the hip", "Use
	the group clips"). Ported from OBT's BackHolsterClient (studio-mirror/StarterPlayer/StarterPlayerScripts, 2026-11-21 to
	11-25). The server's BackHolster keeps loadout slot 1's weapon on the back (model BackWeapon, weld BackWeld,
	attributes Tool / RestC0). For every character on this client:
	  - slot 1 drawn (its Tool into the character): the weapon slides from the back into the hand from the moment the hand
	    reaches the back (GRAB) to the end of the clip (DRAW_END), by its RightGrip's C0, set here each frame (a weld's C0
	    does not replicate from a client: each client places everyone's); put away: the back copy slides from the hand onto
	    the back (BackWeld's C0) in PUT_END s;
	  - any other weapon (a Weapons.Catalog entry): put away, a look-only copy rides the right hand down to the hip and is
	    gone as the hand pushes in (POCKET_IN s); drawn, the hand glides up from the hip.
	  - sounds (every character, 3D at the right hand): OBT's equip sound for the weapon's kind on a draw (Equip.Pistol,
	    Rifle, Shotgun, Blade...), the same a little softer and lower on a put-away. The first-person viewmodel no longer
	    plays its own equip sound (ViewModelController), so a draw is heard once.
	Your own character plays OBT's reach clips (Player_Draw / Player_Holster for the back, Player_DrawHip /
	Player_HolsterHip for the hip). They belong to the SolarArc Studios group, so they play in the group's cloud place; in
	an unpublished file they fail to load and the slide and sounds still run.
	2026-12-02 (sprint and weapon animations remake): a gun whose Category has a row in Blaster.CategoryClips draws with
	its own clips instead (EquipBack, EquipHip, at 1x, played to their end: they finish in the category's Hold), the back
	slide timed to them (BackGrab / BackDrawn), and on a hip draw the Tool hidden on every screen until HipGrab (the hand
	reaches the holster first).
]]
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local CategoryClips = require(ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("CategoryClips"))
local function clipsOf(tool: Tool)
	return CategoryClips[tool:GetAttribute("Category")]
end
local DRAW, HOLSTER = HouseSounds.Equip, HouseSounds.GetUp
local DRAW_HIP, HOLSTER_HIP = HouseSounds.Equip, HouseSounds.Crouch
-- (was OBT's timings: the hip clips fade out before their last key, so the arm eases into the hold or the idle)
local POCKET_IN = 0.38
local STOP_AT = { drawHip = 0.3, holsterHip = 0.5 }
local FADE_OUT = { drawHip = 0.15, holsterHip = 0.22 }
local FADE_IN = { drawHip = 0, holsterHip = 0.15 }
-- the back draw plays DRAW_SPEED x: the hand at the back GRAB s in, in front DRAW_END s in (the clip's 0.18 / 0.55 s)
local DRAW_SPEED = 1.6
local GRAB, DRAW_END, PUT_END = 0.18 / DRAW_SPEED, 0.55 / DRAW_SPEED, 0.25

-- OBT's equip sounds (SFX Equip.<kind>, Roblox's Pro Sound Effects library)
local SOUNDS = {
	Blade = { id = 9119742466, volume = 0.6 },
	Blunt = { id = 9125681561, volume = 1 },
	Pistol = { id = 9117396530, volume = 0.7 },
	Revolver = { id = 9117396716, volume = 0.7 },
	Rifle = { id = 9116357348, volume = 0.6 },
	Bolt = { id = 9116357383, volume = 0.6 },
	Heavy = { id = 9116357621, volume = 0.5 },
	Shotgun = { id = 9119116176, volume = 0.8 },
	Break = { id = 9119116960, volume = 0.8 },
	Launcher = { id = 9116902919, volume = 0.4 },
}
local BLADES = { Knife = true, Machete = true, ["Fire Axe"] = true }
local REVOLVERS = { ["Mateba 2006M"] = true, ["S&W 29"] = true, ["Snub Revolver"] = true, ["Magnum Revolver"] = true }
local BOLTS = { ["Classic Rifle"] = true, DMR = true, ["M14 EBR"] = true, ["HK G3"] = true, ["Battle Rifle"] = true }
local BREAKS = { ["Double Barrel"] = true, ["Sawed-Off 870"] = true }

local catalog = ReplicatedStorage:WaitForChild("Weapons"):WaitForChild("Catalog", 30)
local function entryOf(tool: Tool): Instance?
	return catalog and catalog:FindFirstChild(tool.Name)
end
local function kindOf(tool: Tool): string?
	local entry = entryOf(tool)
	if not entry then
		return nil
	end
	local category, name = entry:GetAttribute("Category"), tool.Name
	if category == "Melee" then
		return if BLADES[name] then "Blade" else "Blunt"
	elseif category == "Pistol" then
		return if REVOLVERS[name] then "Revolver" else "Pistol"
	elseif category == "AutoRifle" then
		return if name == "M249" then "Heavy" elseif BOLTS[name] then "Bolt" else "Rifle"
	elseif category == "Shotgun" then
		return if BREAKS[name] then "Break" else "Shotgun"
	elseif category == "Launcher" then
		return "Launcher"
	end
	return "Pistol"
end

local function playSound(c: Model, tool: Tool, putAway: boolean)
	local kind = kindOf(tool)
	local spec = kind and SOUNDS[kind]
	local at = c:FindFirstChild("RightHand") or c:FindFirstChild("HumanoidRootPart")
	if not (spec and at) then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "HolsterSound"
	sound.SoundId = "rbxassetid://" .. spec.id
	sound.Volume = spec.volume * (if putAway then 0.55 else 1)
	sound.PlaybackSpeed = if putAway then 0.92 else 1
	sound.RollOffMaxDistance = 60
	sound.Parent = at
	sound:Play()
	task.delay(3, function()
		sound:Destroy()
	end)
end

local function smooth(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

local tracks = setmetatable({}, { __mode = "k" }) :: { [Animator]: { [string]: AnimationTrack } }
local fading = setmetatable({}, { __mode = "k" }) :: { [AnimationTrack]: {} }
local function clip(character: Model, which: string?, id: string?)
	if character ~= player.Character then
		return
	end
	local hum = character:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	if which == nil and tracks[animator] then
		return
	end
	local t = tracks[animator]
	if not t then
		t = {}
		local wanted = { draw = DRAW, holster = HOLSTER, drawHip = DRAW_HIP, holsterHip = HOLSTER_HIP }
		for _, row in CategoryClips do -- the category draws, keyed "draw@<id>" / "drawHip@<id>"
			if row.EquipBack then
				wanted["draw@" .. row.EquipBack] = row.EquipBack
			end
			if row.EquipHip then
				wanted["drawHip@" .. row.EquipHip] = row.EquipHip
			end
		end
		for key, clipId in wanted do
			local a = Instance.new("Animation")
			a.AnimationId = clipId
			local ok, track = pcall(animator.LoadAnimation, animator, a)
			if ok and track then
				track.Priority, track.Looped = Enum.AnimationPriority.Action4, false
				t[key] = track
			end
		end
		tracks[animator] = t
	end
	if which == nil then -- (loaded as the character spawns: a first draw found its clip still loading)
		local list = {}
		for _, tr in t do
			table.insert(list, tr.Animation)
		end
		for _, row in CategoryClips do -- and the category clips CharacterAnimationController loads at the equip
			for _, field in { "Hold", "Aim", "Fire", "FirePump", "Reload", "SprintArmed" } do
				if type(row[field]) == "string" then
					local a = Instance.new("Animation")
					a.AnimationId = row[field]
					table.insert(list, a)
				end
			end
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
		return
	end
	local key = if id then which .. "@" .. id else which
	for k, tr in t do
		if k ~= key and tr.IsPlaying then
			tr:Stop(0.05)
		end
	end
	local tr = t[key]
	if not tr then
		return
	end
	pcall(function()
		if id then -- a category draw: 1x to its end (it lands in the category's Hold)
			tr:Play(0.05, 1, 1)
		else
			tr:Play(FADE_IN[which] or 0.08, 1, if which == "draw" then DRAW_SPEED else 1)
		end
	end)
	if STOP_AT[which] and not id then
		local token = {}
		fading[tr] = token
		task.delay(STOP_AT[which], function()
			if fading[tr] == token and tr.IsPlaying then
				tr:Stop(FADE_OUT[which])
			end
		end)
	end
end

local busy = setmetatable({}, { __mode = "k" }) :: { [Model]: RBXScriptConnection }
local function stopSlide(c: Model)
	if busy[c] then
		busy[c]:Disconnect()
		busy[c] = nil
	end
end

local function backOf(c: Model, tool: Tool): Model?
	local m = c:FindFirstChild("BackWeapon")
	return if m and m:GetAttribute("Tool") == tool.Name then m :: Model else nil
end

-- The back copy as the hand says: hidden while its weapon is in the hand, else shown (on this screen, at once).
local function setCopy(m: Instance, shown: boolean)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = if shown then 0 else 1
		end
	end
end
local function sync(c: Model)
	local m = c:FindFirstChild("BackWeapon")
	if not m then
		return
	end
	local name, inHand = m:GetAttribute("Tool"), false
	for _, t in c:GetChildren() do
		if t:IsA("Tool") and t.Name == name then
			inHand = true
		end
	end
	setCopy(m, not inHand)
end

local function draw(c: Model, tool: Tool)
	local m = backOf(c, tool)
	if not m then
		return
	end
	local row = clipsOf(tool)
	local grabAt, drawEnd = if row then row.BackGrab else GRAB, if row then row.BackDrawn else DRAW_END
	clip(c, "draw", row and row.EquipBack)
	local hand, torso = c:FindFirstChild("RightHand") :: BasePart?, c:FindFirstChild("UpperTorso") :: BasePart?
	local grip = hand and hand:WaitForChild("RightGrip", 0.5)
	local rest = m:GetAttribute("RestC0")
	if not (grip and grip:IsA("Weld") and hand and torso and typeof(rest) == "CFrame" and tool.Parent == c) then
		sync(c)
		return
	end
	stopSlide(c)
	local c0, c1, t0 = grip.C0, grip.C1, os.clock()
	local synced = false
	local function place()
		local k = os.clock() - t0
		if not (grip.Parent and tool.Parent == c and hand.Parent and torso.Parent) or k >= drawEnd then
			if grip.Parent then
				grip.C0 = c0
			end
			sync(c)
			stopSlide(c)
			return
		end
		if k >= grabAt and not synced then
			synced = true
			sync(c) -- (the hand has it: the copy leaves the back)
		end
		local onBack = torso.CFrame * rest
		local inHand = hand.CFrame * c0 * c1:Inverse()
		local want = onBack:Lerp(inHand, smooth((k - grabAt) / (drawEnd - grabAt)))
		grip.C0 = hand.CFrame:Inverse() * want * c1
	end
	busy[c] = RunService.PreRender:Connect(place)
	place()
end

local function putAway(c: Model, tool: Tool)
	local m = backOf(c, tool)
	if not m then
		return
	end
	setCopy(m, true) -- (at once: it slides from the hand to the back below)
	local hum = c:FindFirstChildOfClass("Humanoid")
	if not (hum and hum.Health > 0) then
		return
	end
	clip(c, "holster")
	local hand, torso = c:FindFirstChild("RightHand") :: BasePart?, c:FindFirstChild("UpperTorso") :: BasePart?
	local att = hand and hand:FindFirstChild("RightGripAttachment") :: Attachment?
	local root = m.PrimaryPart
	local weld = root and root:FindFirstChild("BackWeld") :: Weld?
	local rest = m:GetAttribute("RestC0")
	if not (hand and att and torso and weld and typeof(rest) == "CFrame") then
		return
	end
	stopSlide(c)
	local grip, t0 = tool.Grip, os.clock()
	busy[c] = RunService.PreRender:Connect(function()
		local k = os.clock() - t0
		if not (weld.Parent and hand.Parent and torso.Parent) or k >= PUT_END then
			if weld.Parent then
				weld.C0 = rest
			end
			stopSlide(c)
			return
		end
		local inHand = hand.CFrame * att.CFrame * grip:Inverse()
		local want = inHand:Lerp(torso.CFrame * rest, smooth(k / PUT_END))
		weld.C0 = torso.CFrame:Inverse() * want
	end)
end

-- the hip ------------------------------------------------------------------------------------------------------------
local DROP = { "LuaSourceContainer", "Sound", "ParticleEmitter", "Light", "Beam", "Trail", "Fire", "Smoke", "Sparkles",
	"BillboardGui", "ProximityPrompt", "ClickDetector", "Highlight" }
local pocketing = setmetatable({}, { __mode = "k" }) :: { [Model]: Model }
local function dropPocket(c: Model)
	if pocketing[c] then
		pocketing[c]:Destroy()
		pocketing[c] = nil
	end
end

-- The copy is taken the moment the Tool leaves the hand (ChildRemoved): its parts still sit as they did in the hand. A
-- step later the server's last word on the tool's parts can land out of step, Body and blade a few studs off the Handle
-- (measured 2026-12-03 after a quick draw and put-away while walking: Body (-1.6, -5.1, -3.1) from the Handle, 0.45 up
-- and 2 back in the hand), and a copy made then rode the hand with the bat hanging in the air (developer, 2026-12-03).
local function copyOf(tool: Tool): Instance?
	local was = tool.Archivable
	tool.Archivable = true
	local ok, copy = pcall(tool.Clone, tool)
	tool.Archivable = was
	return if ok then copy else nil
end

local function pocketIn(c: Model, tool: Tool, copy: Instance)
	local hum = c:FindFirstChildOfClass("Humanoid")
	local hand = c:FindFirstChild("RightHand")
	local att = hand and hand:FindFirstChild("RightGripAttachment") :: Attachment?
	if not (hum and hum.Health > 0 and hand and att) then
		copy:Destroy()
		return
	end
	for _, d in copy:GetDescendants() do
		for _, class in DROP do
			if d:IsA(class) then
				d:Destroy()
				break
			end
		end
	end
	local model, root = Instance.new("Model"), nil
	model.Name = "PocketWeapon"
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.Massless = false, false, false, false, true
			d.LocalTransparencyModifier = 0
			if d.Name == "Handle" and d.Parent == copy then
				root = d
			end
		end
	end
	if not root then
		copy:Destroy()
		return
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") and d ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = root, d, d
		end
	end
	for _, d in copy:GetChildren() do
		d.Parent = model
	end
	copy:Destroy()
	model.PrimaryPart = root
	model:PivotTo((hand :: BasePart).CFrame * att.CFrame * tool.Grip:Inverse())
	local weld = Instance.new("Weld")
	weld.Name, weld.Part0, weld.Part1, weld.C0, weld.C1 = "PocketGrip", hand, root, att.CFrame, tool.Grip
	weld.Parent = root
	dropPocket(c)
	model.Parent = c
	pocketing[c] = model
	task.delay(POCKET_IN, function()
		if pocketing[c] == model then
			dropPocket(c)
		elseif model.Parent then
			model:Destroy()
		end
	end)
end

-- A category hip draw: the Tool unseen (this screen only: a client-side Transparency does not replicate) until the hand
-- reaches the holster; each part gets back what it had unless something else changed it meanwhile. (Not
-- LocalTransparencyModifier: Roblox's camera transparency rewrites it on a newly added tool's parts at once.)
local function hideUntilGrab(c: Model, tool: Tool, seconds: number)
	local was = {}
	for _, d in tool:GetDescendants() do
		if (d:IsA("BasePart") or d:IsA("Decal")) and d.Transparency < 1 then
			was[d] = d.Transparency
			d.Transparency = 1
		end
	end
	task.delay(seconds, function()
		for d, v in was do
			if d.Parent and d.Transparency == 1 then
				d.Transparency = v
			end
		end
	end)
end

local function watch(c: Model)
	if c == player.Character then
		task.spawn(function()
			c:WaitForChild("Humanoid", 10)
			task.wait(1)
			clip(c, nil)
		end)
	end
	sync(c)
	c.ChildAdded:Connect(function(x)
		if x.Name == "BackWeapon" then
			sync(c) -- (built or rebuilt while its weapon is in hand: hidden at once)
			return
		end
		if not x:IsA("Tool") or not entryOf(x) then
			return
		end
		dropPocket(c) -- (a straight switch: the hand goes for the new one)
		playSound(c, x, false)
		if backOf(c, x) then
			task.spawn(draw, c, x)
		else
			local row = clipsOf(x)
			if row and row.HipGrab then
				hideUntilGrab(c, x, row.HipGrab)
			end
			if c == player.Character then
				clip(c, "drawHip", row and row.EquipHip)
			end
		end
	end)
	c.ChildRemoved:Connect(function(x)
		if not x:IsA("Tool") or not entryOf(x) then
			return
		end
		local hum = c:FindFirstChildOfClass("Humanoid")
		if not (hum and hum.Health > 0) then
			return
		end
		if backOf(c, x) then
			playSound(c, x, true)
			putAway(c, x)
			return
		end
		local copy = copyOf(x) -- (now, while its parts are as they were in the hand)
		task.defer(function() -- (a switch adds the next tool in the same step: no copy and no put-away sound then)
			if c:FindFirstChildOfClass("Tool") then
				if copy then
					copy:Destroy()
				end
				return
			end
			playSound(c, x, true)
			if copy then
				pocketIn(c, x, copy)
			end
			if c == player.Character then
				clip(c, "holsterHip")
			end
		end)
	end)
end

local function watchPlayer(p: Player)
	p.CharacterAdded:Connect(watch)
	if p.Character then
		watch(p.Character)
	end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in Players:GetPlayers() do
	watchPlayer(p)
end

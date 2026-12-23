--!strict
-- The crew on the street behind the crew menu (2026-12-06, a police line-up room; developer: "showing one by one ... like a
-- bunch of criminals lining up", "the camera focuses on one character then when you click next, the character walks to the
-- side until cannot be seen, and the next character walks and comes in", "up close"; pickers: everyone, with the ones you
-- don't own as dark silhouettes, your 5 slots first). Since 2026-12-23 ("Getaway Comic") the place is the painted comic
-- street every full screen menu shares (UI.StreetSet), the member standing in its lamp's light. Client only;
-- StarterGui.CrewStreetGui.CrewController drives it.
-- `order` decides who stands at which number (your 5 slots, the rest of yours, then everyone else, each by rarity). The
-- camera keeps its own CFrame each frame, so a camera shake never reaches it, and leans a little with the mouse. On a move
-- the one in front walks off to one side until out of sight and the next walks in from the other side, turns to the camera
-- and shows off once: its ability clip, or a wave. Only those two exist: local clones of ReplicatedStorage.CrewLooks
-- (Crew.CrewService), owned ones dressed, the rest black with a "?" in their rarity's colour.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Clips = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Clips"))
local CrewConfig = require(script.Parent:WaitForChild("Config"))
local Gacha = require(ReplicatedStorage:WaitForChild("Gacha"):WaitForChild("Config"))
local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local StreetSet = require(UI:WaitForChild("StreetSet"))
local TiltStage = require(UI:WaitForChild("TiltStage"))
local locomotionAnimations = require(ReplicatedStorage:WaitForChild("Movement"):WaitForChild("Scripts"):WaitForChild("locomotionAnimations")) :: any

local CrewStage = {}

local CENTER = CFrame.new(0, 3800, 0) -- the mark, facing the camera; high above the city, clear of the other stages
local FOV = 40 -- flatter than the play camera
local PITCH = math.rad(9) -- the camera's tilt down: enough to see the light on the ground round their feet
local BOX_CENTER, BOX_HALF = 3.1, Vector2.new(2.2, 3.25) -- framed: feet to above a tall head (Titan, 7 studs)
local SHADOW_WIDTH = 9 -- studs across of the halftone shadow under them
local PAPER = Color3.fromRGB(244, 238, 226) -- the line round a member: paper, ink is lost on dark clothes at night
local SETTLE = 0.4 -- s after opening in which the camera jumps to its place (the pages are still being laid out)
local WALK = 16 -- studs a second
local WALK_CLIP_SPEED = 14.5 -- the walk clip's own pace (EnemyAI's rule)
local ENTER_AFTER = 0.22 -- s after the one in front starts off that the next starts in
local TURN = 0.22 -- s to turn to the camera on the mark
local OFF = 1.8 -- studs past the screen's edge (half a body and a little) before one counts as gone
local SHADOW = Color3.fromRGB(16, 16, 20)
local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }
local SHOW = { Brick = "CrewShove", Knuckles = "CrewUppercut", Echo = "CrewWhistle", Blaze = "CrewThrow",
	Viper = "CrewDash", Titan = "CrewSlam", TankTina = "CrewBrace",
	Katana = "CrewSpin", Chosen = "CrewStopBullets", Fifth = "CrewKnives", Host = "CrewRedLight", Venom = "CrewBodyThrow", Bonnie = "CrewStickUp" } -- (Combat.Clips uses)
local WAVE, CHEER = "rbxassetid://507770239", "rbxassetid://507770677" -- Roblox's emotes, for the rest
local WAVE_OFF = 0.9 -- s a fired member waves you off before it turns and goes (dismiss)
local SULK = 0.45 -- its pace, of WALK

local ORDER: { [string]: number } = {}
for i, character in CrewConfig.CHARACTERS do
	ORDER[character.key] = i
end

-- One place in the line: a slot (slot set; key its member or nil; locked when the slot is shut) or a character not in
-- a slot (key set; locked when not owned).
export type Entry = { slot: number?, key: string?, locked: boolean }
-- x: studs to the screen's right of the mark; goal: where it walks to; wait: s before it starts; leaving: gone at goal.
type Actor = { model: Model, id: string, key: string, locked: boolean, lift: CFrame, animator: Animator?,
	tracks: { [string]: AnimationTrack }, x: number, goal: number, wait: number, leaving: boolean, turn: number,
	face: number, pace: number?, heading: number? }

local isOpen = false
local set: any = nil -- the painted street (UI.StreetSet)
local openedAt = 0
local folder: Folder? = nil
local front: Actor? = nil -- on the mark, or walking to it
local gone: { Actor } = {} -- walking off
local focusIndex = 0
local line: { Entry } = {}
local rectOf: (() -> (Vector2, Vector2))? = nil
local onPick: ((number) -> ())? = nil
local onSwipe: ((number) -> ())? = nil
local connections: { RBXScriptConnection } = {}
local savedFov = 70
local camCF: CFrame? = nil
local edges = { left = -6, right = 6 } -- studs from the mark to just out of sight on each side (from the camera)
local pressAt: Vector2? = nil
local pressLast: Vector2? = nil -- where the press is now (a mouse button's own position can stay where it went down)
local pressTime = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

-- Who stands at which number: the 5 slots first (their member, or nobody), then every character not in a slot, yours
-- first, by rarity (Legendary first), then roster order. Pure (Crew_Test).
function CrewStage.order(list: { string }, members: { [string]: any }, slotOpen: (number) -> boolean): { Entry }
	local result: { Entry } = {}
	local slotted: { [string]: boolean } = {}
	for slot = 1, CrewConfig.SLOTS do
		local key = list[slot]
		local open = slotOpen(slot)
		local has = open and members[key] ~= nil and CrewConfig.byKey[key] ~= nil
		if has then
			slotted[key] = true
		end
		table.insert(result, { slot = slot, key = if has then key else nil, locked = not open })
	end
	local rest = {}
	for _, character in CrewConfig.CHARACTERS do
		if not slotted[character.key] then
			table.insert(rest, character)
		end
	end
	table.sort(rest, function(a, b)
		local ownA, ownB = members[a.key] ~= nil, members[b.key] ~= nil
		if ownA ~= ownB then
			return ownA -- (yours first, 2026-12-23: the roster page reads in this order)
		end
		if a.rarity ~= b.rarity then
			return (RANK[a.rarity] or 0) > (RANK[b.rarity] or 0)
		end
		return ORDER[a.key] < ORDER[b.key]
	end)
	for _, character in rest do
		table.insert(result, { key = character.key, locked = members[character.key] == nil })
	end
	return result
end

-- The camera that shows a box of half size `half` (x across, y up, in the view's axes) around `center`, looking along
-- `look`, centred in the screen rectangle rectMin..rectMax (pixels) of a viewport `view` with a vertical field of view
-- `fov` (degrees), as large as fits. The rectangle need not be the middle of the screen: the camera slides sideways
-- instead of turning. Pure (Crew_Test).
function CrewStage.frame(center: Vector3, half: Vector2, look: Vector3, rectMin: Vector2, rectMax: Vector2, view: Vector2,
	fov: number): CFrame
	local f = (view.Y / 2) / math.tan(math.rad(fov) / 2) -- pixels per stud at one stud away
	local size = rectMax - rectMin
	local d = math.max(half.X * f / math.max(size.X / 2, 1), half.Y * f / math.max(size.Y / 2, 1))
	local c = (rectMin + rectMax) / 2 - view / 2
	local back = -look.Unit
	local right = Vector3.yAxis:Cross(back).Unit
	local up = back:Cross(right)
	return CFrame.fromMatrix(center - right * (c.X * d / f) + up * (c.Y * d / f) + back * d, right, up, back)
end

local function idOf(entry: Entry?): string?
	local key = entry and entry.key
	if not key then
		return nil
	end
	return key .. (if (entry :: Entry).slot == nil and (entry :: Entry).locked then "?" else "")
end

local function silhouette(model: Model, rarity: string)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color = SHADOW
			d.Material = Enum.Material.SmoothPlastic
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		elseif d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("BodyColors") then
			d:Destroy()
		end
	end
	-- a big "?" on the chest in the rarity's colour: a clear plaque welded to the torso (a BillboardGui there did not draw)
	local torso = model:FindFirstChild("UpperTorso")
	if not (torso and torso:IsA("BasePart")) then
		return
	end
	local plaque = Instance.new("Part")
	plaque.Name = "Locked"
	plaque.Size = Vector3.new(1.5, 1.5, 0.05)
	plaque.Transparency = 1
	plaque.CanCollide, plaque.CanQuery, plaque.CanTouch, plaque.Massless = false, false, false, true
	plaque.CFrame = torso.CFrame * CFrame.new(0, 0, -(torso.Size.Z / 2 + 0.4)) -- (clear of a coat, 2026-12-24)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = torso, plaque
	weld.Parent = plaque
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.Parent = plaque
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = "?"
	label.TextScaled = true
	label.FontFace = Font.new(Kit.DISPLAY)
	label.TextColor3 = Gacha.COLORS[rarity] or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Parent = gui
	plaque.Parent = model
end

local function load(actor: Actor, id: string, priority: Enum.AnimationPriority, looped: boolean): AnimationTrack?
	local animator = actor.animator
	if not animator then
		return nil
	end
	local track = actor.tracks[id]
	if not track then
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, result = pcall(animator.LoadAnimation, animator, animation)
		if not ok then
			return nil
		end
		track = result
		actor.tracks[id] = track
	end
	local t = track :: AnimationTrack
	t.Priority, t.Looped = priority, looped
	return t
end

-- Where an actor stands: x studs to the screen's right of the mark, turned `face` radians from facing the camera.
local function place(actor: Actor)
	actor.model:PivotTo(CENTER * CFrame.new(-actor.x, 0, 0) * CFrame.Angles(0, actor.face, 0) * actor.lift)
end

local function showOff(actor: Actor)
	if actor.locked or not actor.animator then
		return
	end
	local use = SHOW[actor.key]
	local track = if use then Clips.track(actor.animator, use, actor.tracks)
		else load(actor, if (ORDER[actor.key] or 0) % 2 == 0 then WAVE else CHEER, Enum.AnimationPriority.Action4, false)
	if track then
		track.Looped = false
		track:Play(0.15)
	end
end

-- its own walk (Crew.Config.MOTION, 2026-12-08 r2), else the shared one
local function walkTrack(actor: Actor): AnimationTrack?
	local _, own = CrewConfig.motion(actor.key)
	local shared = locomotionAnimations.get("walk")
	local id = if own then "rbxassetid://" .. own else shared and shared.AnimationId
	return id and load(actor, id, Enum.AnimationPriority.Movement, true)
end

local function newActor(key: string, locked: boolean): Actor?
	local looks = ReplicatedStorage:FindFirstChild("CrewLooks")
	local look = looks and looks:FindFirstChild("Crew_" .. key)
	if not (look and look:IsA("Model")) then
		return nil -- (still loading: it comes when it arrives, CrewLooks.ChildAdded)
	end
	local model = look:Clone()
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and root:IsA("BasePart")) then
		model:Destroy()
		return nil
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false -- (anchored: no falling, no getting up)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
			d.CanCollide, d.CanTouch, d.CanQuery = false, false, true
		end
	end
	if locked then
		silhouette(model, CrewConfig.byKey[key].rarity)
	end
	StreetSet.ink(model).OutlineColor = if locked then Gacha.COLORS[CrewConfig.byKey[key].rarity] or PAPER else PAPER
	local lift = CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(model:GetPivot())
	local actor: Actor = { model = model, id = key .. (if locked then "?" else ""), key = key, locked = locked, lift = lift,
		animator = nil, tracks = {}, x = 0, goal = 0, wait = 0, leaving = false, turn = 0, face = 0 }
	model.Name = "Suspect"
	model.Parent = folder
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		;(animator :: Animator).Parent = humanoid
	end
	actor.animator = animator
	-- its own idle (Crew.Config.MOTION, a marketplace pack, 2026-12-08); the shared idle only for a character without one
	local own = CrewConfig.idleAnimation(key)
	local shared = locomotionAnimations.get("idle")
	local idle = own or (shared and shared.AnimationId)
	local t = idle and load(actor, idle, Enum.AnimationPriority.Core, true)
	if t then
		t:Play(0)
	end
	if not locked then
		CrewConfig.holdProp(model, key) -- its idle prop (cash, coin, cards, flask, phone), if it has one
	end
	return actor
end

-- Starts `actor` walking from x to `goal` (after `wait` s); `leaving` ones go when they get there.
local function walk(actor: Actor, from: number, goal: number, wait: number, leaving: boolean)
	actor.x, actor.goal, actor.wait, actor.leaving, actor.turn = from, goal, wait, leaving, 0
	actor.face = if goal > from then math.rad(90) else math.rad(-90) -- (to the screen's right: its left turned to us)
	place(actor)
end

-- The one standing at the mark, at once (no walk): on opening, after a hire turns a silhouette into a member, and to
-- finish a walk-on that a quick second press cut short.
local function stand(actor: Actor)
	actor.x, actor.goal, actor.wait, actor.leaving, actor.turn, actor.face = 0, 0, 0, false, 0, 0
	local w = walkTrack(actor)
	if w and w.IsPlaying then
		w:Stop(0.1)
	end
	place(actor)
end

-- How far the mark is from just out of the screen on each side, at its depth, plus OFF.
local function measure()
	local camera = Workspace.CurrentCamera
	local y = camera.ViewportSize.Y / 2
	local function at(x: number): number
		local ray = camera:ViewportPointToRay(x, y)
		local n = CENTER.LookVector
		local t = (CENTER.Position - ray.Origin):Dot(n) / ray.Direction:Dot(n)
		return -CENTER:PointToObjectSpace(ray.Origin + ray.Direction * t).X -- (+ = the screen's right)
	end
	edges.left, edges.right = at(0) - OFF, at(camera.ViewportSize.X) + OFF
end

-- Number `index` to the front. A step along the line walks the one in front off and the next one on (moving right
-- along the line: off to the left, on from the right; back: the other way); the same character (only its number
-- changed) stays; a different look at the same number (a hire) swaps at once.
function CrewStage.focus(index: number)
	local want = line[index]
	local wantId = idOf(want)
	local current = front
	if current and current.id == wantId then
		focusIndex = index
		return
	end
	if index == focusIndex or not current and focusIndex == 0 then -- (in place, or opening)
		if current then
			current.model:Destroy()
		end
		front = if want and want.key then newActor(want.key, (want.slot == nil and want.locked)) else nil
		if front then
			stand(front)
			showOff(front)
		end
		focusIndex = index
		return
	end
	local forward = index > focusIndex
	focusIndex = index
	measure()
	-- a press while the last change is still walking: the walkers jump to where they were going
	for _, actor in gone do
		actor.model:Destroy()
	end
	table.clear(gone)
	if current then
		stand(current)
		walk(current, 0, if forward then edges.left else edges.right, 0, true)
		table.insert(gone, current)
	end
	front = if want and want.key then newActor(want.key, (want.slot == nil and want.locked)) else nil
	if front then
		walk(front, if forward then edges.right else edges.left, 0, if current then ENTER_AFTER else 0, false)
	end
end

local function stepActor(actor: Actor, dt: number): boolean -- false: gone
	if actor.wait > 0 then
		actor.wait -= dt
		return true
	end
	local w = walkTrack(actor)
	if actor.x ~= actor.goal then
		if actor.heading then -- (a fired one: it faced you while it waved; now it turns and goes)
			actor.face, actor.heading = actor.heading :: number, nil
			local wave = actor.tracks[WAVE]
			if wave then
				wave:Stop(0.3)
			end
		end
		local speed = WALK * (actor.pace or 1)
		if w and not w.IsPlaying then
			w:Play(0.1)
			w:AdjustSpeed(speed / WALK_CLIP_SPEED)
		end
		local d = actor.goal - actor.x
		actor.x = if math.abs(d) <= speed * dt then actor.goal else actor.x + math.sign(d) * speed * dt
		if actor.x == actor.goal then
			if actor.leaving then
				actor.model:Destroy()
				return false
			end
			if w then
				w:Stop(0.15)
			end
			actor.turn = TURN
		end
		place(actor)
	elseif actor.turn > 0 then -- on the mark: turn to the camera, then show off
		local from = actor.face
		actor.turn = math.max(actor.turn - dt, 0)
		actor.face = from * (actor.turn / (actor.turn + dt))
		if actor.turn == 0 then
			actor.face = 0
			showOff(actor)
		end
		place(actor)
	end
	return true
end

local function step(dt: number)
	local camera = Workspace.CurrentCamera
	if not (set and rectOf and camera) then
		return
	end
	local rectMin, rectMax = rectOf()
	local look = (CENTER * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(-PITCH, 0, 0)).LookVector
	local goal = CrewStage.frame(CENTER.Position + Vector3.new(0, BOX_CENTER, 0), BOX_HALF, look, rectMin, rectMax,
		camera.ViewportSize, FOV)
	-- its own CFrame each frame, never the camera's: a shake added to the camera by Combat.CameraFX does not carry over
	camCF = if camCF and os.clock() - openedAt > SETTLE then (camCF :: CFrame):Lerp(goal, 1 - math.exp(-10 * dt)) else goal
	local p = TiltStage.pointer() * Vector2.new(0.7, 0.3) -- the mouse moves the eye a little round them
	local cf = camCF :: CFrame * CFrame.new(p.X, -p.Y, 0) * CFrame.Angles(p.Y / 20, p.X / 20, 0)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV
	camera.CFrame = cf
	set:follow(cf)
	for i = #gone, 1, -1 do
		if not stepActor(gone[i], dt) then
			table.remove(gone, i)
		end
	end
	if front then
		stepActor(front, dt)
	end
end

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- `at` in the scene's space: x to the screen's right, z toward the camera.
local function light(kind: string, name: string, at: Vector3, props: { [string]: any })
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency, part.Size = 1, Vector3.one
	part.CFrame = CENTER * CFrame.Angles(0, math.pi, 0) * CFrame.new(at)
	local l: any = Instance.new(kind :: any)
	for k, v in props do
		l[k] = v
	end
	l.Parent = part
	part.Parent = folder
end

-- Opens the line-up at number `index` of `entries`: `rect()` gives the free screen rectangle (camera pixels) to frame
-- the one in front into, `picked(index)` hears a tap on them, `swiped(1 | -1)` a swipe to the next or the one before.
function CrewStage.open(rect: () -> (Vector2, Vector2), picked: (number) -> (), swiped: (number) -> ())
	if isOpen then
		return
	end
	isOpen, openedAt, rectOf, onPick, onSwipe = true, os.clock(), rect, picked, swiped
	focusIndex, camCF, front = 0, nil, nil
	local f = Instance.new("Folder")
	f.Name = "CrewStageActors"
	f.Parent = Workspace
	folder = f
	set = StreetSet.new(f, CENTER * CFrame.Angles(0, math.pi, 0), { shadow = SHADOW_WIDTH, place = "Crew" })
	light("SpotLight", "Lamp", Vector3.new(0, 17, 5), { Face = Enum.NormalId.Bottom, Angle = 60, Range = 30, Brightness = 0.9, Color = Color3.fromRGB(255, 236, 200), Shadows = true })
	light("PointLight", "Front", Vector3.new(-5, 6, 11), { Range = 26, Brightness = 0.25, Color = Color3.fromRGB(255, 238, 214) })
	for i, x in { -9, 9 } do
		light("PointLight", "Rim" .. i, Vector3.new(x, 6, -6), { Range = 18, Brightness = 2.4, Color = Color3.fromRGB(80, 120, 255) })
	end
	local camera = Workspace.CurrentCamera
	savedFov = if camera then camera.FieldOfView else 70
	RunService:BindToRenderStep("CrewStageCamera", Enum.RenderPriority.Camera.Value + 10, step)
	step(0) -- (the camera there now, so the edges below are right)
	measure()
	table.insert(connections, (camera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(function()
		task.defer(measure)
	end))
	table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and isPress(input) then
			pressAt, pressTime = Vector2.new(input.Position.X, input.Position.Y), os.clock()
			pressLast = pressAt
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		local kind = input.UserInputType
		if pressAt and (kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch) then
			pressLast = Vector2.new(input.Position.X, input.Position.Y)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		local from = pressAt
		if not (from and isPress(input)) then
			return
		end
		pressAt = nil
		local last = pressLast or Vector2.new(input.Position.X, input.Position.Y)
		local move = last - from
		local held = os.clock() - pressTime
		if move.Magnitude < 12 and held < 0.5 and front and folder and onPick then
			-- a tap on the one in front plays its show again
			local ray = (Workspace.CurrentCamera :: Camera):ScreenPointToRay(last.X, last.Y)
			rayParams.FilterDescendantsInstances = { folder }
			if Workspace:Raycast(ray.Origin, ray.Direction * 200, rayParams) then
				onPick(focusIndex)
				showOff(front :: Actor)
			end
		elseif math.abs(move.X) > 50 and math.abs(move.X) > math.abs(move.Y) * 1.5 and held < 0.8 and onSwipe then
			onSwipe(if move.X < 0 then 1 else -1) -- a swipe left brings the next one in from the right
		end
	end))
	-- a look that was still loading on the server arrives: put it on the mark
	local function watch(looks: Instance)
		table.insert(connections, looks.ChildAdded:Connect(function()
			if not front and line[focusIndex] then
				local index = focusIndex
				focusIndex = -1
				CrewStage.focus(index)
				focusIndex = index
			end
		end))
	end
	local looks = ReplicatedStorage:FindFirstChild("CrewLooks")
	if looks then
		watch(looks)
	else
		table.insert(connections, ReplicatedStorage.ChildAdded:Connect(function(child)
			if child.Name == "CrewLooks" then
				watch(child)
			end
		end))
	end
end

-- Fired (2026-12-08 evening, developer: "when you fire them, make an animation for it, not just disappear"; picker
-- "Walks off sulking"): the one in front waves you off (Roblox's wave, quick), turns and trudges out of sight at SULK
-- pace, head down. Call before the roster changes (the refresh then finds nobody at the mark and leaves the walker be).
-- False: nobody to fire on the mark.
function CrewStage.dismiss(): boolean
	local actor = front
	if not (isOpen and actor) or actor.locked then
		return false
	end
	front = nil
	measure()
	stand(actor)
	local wave = load(actor, WAVE, Enum.AnimationPriority.Action4, false)
	if wave then
		wave:Play(0.1)
		wave:AdjustSpeed(1.6)
	end
	walk(actor, 0, edges.left, WAVE_OFF, true)
	actor.heading, actor.face, actor.pace = actor.face, 0, SULK
	local neck = actor.model:FindFirstChild("Neck", true)
	if neck and neck:IsA("Motor6D") then
		neck.C0 *= CFrame.Angles(math.rad(-22), 0, 0)
	end
	place(actor)
	table.insert(gone, actor)
	return true
end

-- The line-up's order (from `order`); call before `focus`.
function CrewStage.paint(entries: { Entry })
	line = entries
end

function CrewStage.close()
	if not isOpen then
		return
	end
	isOpen = false
	RunService:UnbindFromRenderStep("CrewStageCamera")
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(gone)
	front, set, rectOf, onPick, onSwipe, pressAt, focusIndex, camCF = nil, nil, nil, nil, nil, nil, 0, nil
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = savedFov
		camera.CameraType = Enum.CameraType.Custom
	end
end

return CrewStage

--!strict
-- A full screen comic menu's 3D scene (2026-12-23, "Getaway Comic"): the painted street (UI.StreetSet) with one real 3D
-- thing standing in the lamp's light between the tilted pages (UI.TiltStage), for menus with no 3D stage of their own (the
-- weapon shop, the store, the profile). The crates (Gacha.CrateStage), garage and crew keep theirs and use StreetSet.
--   StreetStage.open("Weapons", { camera = CFrame.lookAt(eye, at) })   the camera, in the scene's space (the thing at 0, 0, 0)
--   StreetStage.put(model, { height = 2.6, pose = CFrame.Angles(...), sway = 0.22, ink = true })   swaps the thing: it drops in
--   StreetStage.spin(radians)   the player's own turn (UI.DragSpin or a pad stick)
--   StreetStage.close("Weapons")
-- A person (2026-12-23, the profile): StreetStage.put(StreetStage.person(player), { alive = idleAnimationId, line = paper, drop
-- = false }): only the root is anchored, the clip loops, the feet stand on the ground. `front` in open = a brighter front
-- light (dark clothes vanish on the night street), `lamp` = the lamp over it (1.6; a gun hangs nearer to it and washes out); `turn` = a drag beside the pages turns the thing (UI.DragSpin), `tilt` = how far it may tip too (radians; a weapon).
-- `put` takes a model that is yours to give away (a clone): it is anchored, moved and destroyed with the scene. `size` scales
-- it to that many studs across its longest side; `height` lifts it off the ground (a gun hangs, a person stands).
-- Client only; one scene at a time (opening another owner's closes the first).
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local DragSpin = require(script.Parent:WaitForChild("DragSpin"))
local StreetSet = require(script.Parent:WaitForChild("StreetSet"))
local TiltStage = require(script.Parent:WaitForChild("TiltStage"))

local StreetStage = {}

local ORIGIN = CFrame.new(0, 3200, 0) -- high above the city (the crates' stage is at 2600)
local BLOCK = "StreetStageBlock"
local LAND = TweenInfo.new(0.5, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
local VIEW = CFrame.lookAt(Vector3.new(0, 5.7, 9.8), Vector3.new(0, 1.6, 0))

export type Open = { camera: CFrame?, shadow: number?, front: number?, lamp: number?, turn: boolean?, tilt: number? }
export type Put = { pose: CFrame?, height: number?, size: number?, sway: number?, ink: boolean?, drop: boolean?, alive: string?, line: Color3? }

local owner: string? = nil
local folder: Folder? = nil
local set: any = nil
local view = VIEW
local thing: Model? = nil
local how: Put = {}
local turned = 0
local drag: DragSpin.DragSpin? = nil
local fall: NumberValue? = nil

local function light(kind: string, name: string, at: Vector3, props: { [string]: any })
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.Transparency, p.CastShadow = true, 1, false
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Size = Vector3.one
	p.CFrame = ORIGIN * CFrame.new(at)
	local l: any = Instance.new(kind :: any)
	for k, v in props do
		l[k] = v
	end
	l.Parent = p
	p.Parent = folder
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local p = TiltStage.pointer() * Vector2.new(0.9, 0.4) -- the mouse moves the eye a little round the thing
	local cf = ORIGIN * view * CFrame.new(p.X, -p.Y, 0) * CFrame.Angles(p.Y / 12.5, p.X / 12.5, 0)
	camera.CFrame = cf
	if thing then
		local up = (how.height or 0) + (if fall then (1 - fall.Value) * 7 else 0)
		local sway = math.sin(os.clock() * 0.9) * (how.sway or 0.2)
		local yaw, pitch = 0, 0
		if drag then
			yaw, pitch = drag:step(dt)
			sway *= math.clamp((drag:idle() - 1) / 1.5, 0, 1) -- still under the finger, swaying again a moment after
		end
		thing:PivotTo(ORIGIN * CFrame.new(0, up, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, turned + sway + yaw, 0) * (how.pose or CFrame.identity))
	end
	set:follow(cf)
end

function StreetStage.open(who: string, options: Open?)
	local opts: Open = options or {}
	if folder and owner ~= who then
		StreetStage.close(owner :: string)
	end
	view = opts.camera or VIEW
	if folder then
		return
	end
	owner = who
	turned = 0
	local f = Instance.new("Folder")
	f.Name = "StreetStage"
	f.Parent = workspace
	folder = f
	set = StreetSet.new(f, ORIGIN, { shadow = opts.shadow, place = who })
	light("SpotLight", "Lamp", Vector3.new(0, 19, 6), { Face = Enum.NormalId.Bottom, Angle = 55, Range = 34, Brightness = opts.lamp or 1.6, Color = Color3.fromRGB(255, 236, 200), Shadows = true })
	light("PointLight", "Front", Vector3.new(-5, 6, 11), { Range = 30, Brightness = opts.front or 0.35, Color = Color3.fromRGB(255, 226, 170) })
	for i, x in { -14, 14 } do
		light("PointLight", "Rim" .. i, Vector3.new(x, 8, -10), { Range = 24, Brightness = 0.8, Color = Color3.fromRGB(80, 120, 255) }) -- (2.2 turned green cash pastel)
	end
	drag = if opts.turn then DragSpin.new(nil, { pitch = opts.tilt }) else nil
	RunService:BindToRenderStep("StreetStageCamera", Enum.RenderPriority.Camera.Value + 20, step)
	-- the body stays put while the menu is up (the camera is far away from it)
	ContextActionService:BindActionAtPriority(BLOCK, function()
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward,
		Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)
end

-- `who` as they look in the city now, without tool, name plate and prompts, for `put` with `alive`. Nil while they have no
-- body on this client (dead, or streamed out).
function StreetStage.person(who: Player): Model?
	local character = who.Character
	if not (character and character:FindFirstChildOfClass("Humanoid") and character:FindFirstChild("HumanoidRootPart")) then
		return nil
	end
	local was = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = was
	for _, d in copy:GetDescendants() do
		if d:IsA("Tool") or d:IsA("LayerCollector") or d:IsA("ProximityPrompt") or d:IsA("ForceField") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0 -- (first person hides your own body)
		end
	end
	return copy
end

function StreetStage.put(model: Model?, options: Put?)
	if thing then
		thing:Destroy()
		thing = nil
	end
	local home = folder
	if not (model and home) then
		return
	end
	local opts: Put = if options then table.clone(options) else {}
	local human = if opts.alive then model:FindFirstChildOfClass("Humanoid") else nil
	local root = human and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if human and root then
		human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		human.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		human.EvaluateStateMachine = false -- (anchored: no falling, no getting up)
		model.PrimaryPart = root -- its pivot must not move with the clip (a head does)
		opts.height = opts.height or human.HipHeight + root.Size.Y / 2
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = root == nil or d == root
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		elseif d:IsA("LuaSourceContainer") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	if opts.size then
		local _, box = model:GetBoundingBox()
		model:ScaleTo(model:GetScale() * opts.size / math.max(box.X, box.Y, box.Z, 0.01))
	end
	if opts.ink ~= false then
		local ink = StreetSet.ink(model)
		ink.OutlineColor = opts.line or ink.OutlineColor
	end
	how, turned = opts, 0
	if drag then
		drag:reset()
	end
	if fall then
		fall:Destroy()
		fall = nil
	end
	if opts.drop ~= false then
		local f = Instance.new("NumberValue")
		fall = f
		TweenService:Create(f, LAND, { Value = 1 }):Play()
	end
	model.Parent = home
	thing = model
	if human and root then
		local animator = human:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = human
		local clip = Instance.new("Animation")
		clip.AnimationId = opts.alive :: string
		local ok, track = pcall(animator.LoadAnimation, animator, clip)
		if ok and track then
			track.Looped = true
			track:Play(0)
		end
	end
end

-- The player's own turn of the thing (added to its sway).
function StreetStage.spin(radians: number)
	turned += radians
end

-- Being dragged right now (a menu's DRAG TO TURN hint goes with the first one).
function StreetStage.held(): boolean
	return drag ~= nil and drag.dragging
end

function StreetStage.thing(): Model?
	return thing
end

function StreetStage.active(): string?
	return owner
end

-- Back to the city: camera, controls, the scene gone.
function StreetStage.close(who: string)
	if owner ~= who or not folder then
		return
	end
	RunService:UnbindFromRenderStep("StreetStageCamera")
	ContextActionService:UnbindAction(BLOCK)
	folder:Destroy()
	if drag then
		drag:destroy()
		drag = nil
	end
	owner, folder, set, thing, fall = nil, nil, nil, nil, nil
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

return StreetStage

--!strict
-- The garage's 3D scene (2026-12-23, "Getaway Comic"; until then a navy room inside VehicleClient): the car on show stands in
-- the lamp's light on the painted street (UI.StreetSet), between the garage's pages (Vehicles.GarageStreet).
--   open(), close()         built on open, gone on close; the camera is scripted in between
--   show(key, mods)         the car in `mods` (what the menu is showing, bought or not); another car drops in from above
--   flash(color), swoop()   a purchase: the car lights up; one full extra turn while the camera dollies in
-- Drag any free spot of the screen to turn the car (UI.DragSpin); its slow show turn comes back 2 s later. Client only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = ReplicatedStorage:WaitForChild("UI")
local CarLook = require(script.Parent:WaitForChild("CarLook"))
local Catalog = require(script.Parent:WaitForChild("Catalog"))
local DragSpin = require(UI:WaitForChild("DragSpin"))
local Kit = require(UI:WaitForChild("Kit"))
local StreetSet = require(UI:WaitForChild("StreetSet"))
local TiltStage = require(UI:WaitForChild("TiltStage"))

local GarageStage = {}

local ORIGIN = CFrame.new(600, 2600, 0) -- high above the city, clear of the crates' stage (0, 2600, 0)
local FOV = 70
local RISE = math.rad(17) -- how steeply the camera looks down on the car
-- the room the pages leave (GarageStreet, units): both pages' width; from the screen's bottom to the middle of the car's
-- ground (over its name and the cards); the title and the tabs at the top
local PAGES, FOOT, TOP = 704, 296, 84
local START = math.rad(215) -- three quarters, its front to the camera
local TURN = -0.35 -- radians a second; this way round its front stays in view first
local LAND = TweenInfo.new(0.55, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
local STEP_NAME = "GarageCamera"

local folder: Folder? = nil
local set: any = nil
local glow: Part? = nil
local car: Model? = nil
local ink: Highlight? = nil
local home = CFrame.identity -- the car's pivot with its wheels on y = 0
local reach, tall = 9, 7 -- the car's half diagonal on the ground, and its height
local away: number? = nil -- the camera's distance now (eased from car to car)
local fall: NumberValue? = nil -- 0 = above the street, 1 = landed
local shakeUntil = 0
local drag: any = nil
-- the drag's yaw the car has already taken: a drag turns it BETWEEN frames (input events), so each frame adds what changed
-- since the last frame. (2026-12-01, developer: "When I drag the cars, it has a strong delay")
local taken = 0
local turn = START
local extra, dolly = 0, 0 -- a purchase's extra turn (radians) and camera dolly (FOV degrees in)

local function light(kind: string, at: Vector3, props: { [string]: any })
	local p = Instance.new("Part")
	p.Name = kind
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

-- Where the camera stands on this screen: far enough that the car fits between the pages at any turn and under the tabs.
local function eye(dt: number): (CFrame, number)
	local vp = workspace.CurrentCamera.ViewportSize
	local units = vp / TiltStage.unit(vp)
	local slope = math.tan(math.rad(FOV) / 2)
	local wide = math.max(0.2, (units.X - PAGES) / units.X * slope * vp.X / vp.Y)
	local high = (units.Y - FOOT - TOP) / units.Y * 2 * slope
	local goal = math.max(reach * math.sqrt(1 + 1 / (wide * wide)), (tall + 2) / high)
	local d = if away then away + (goal - away) * (1 - math.exp(-7 * dt)) else goal
	away = d
	local up = math.atan((FOOT / units.Y * 2 - 1) * slope)
	return CFrame.new(0, math.sin(RISE) * d, math.cos(RISE) * d) * CFrame.Angles(-RISE - up, 0, 0), d
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = FOV - dolly
	drag:step(dt)
	turn += drag.yaw - taken
	taken = drag.yaw
	if drag:idle() > 2 then
		turn += dt * TURN
	end
	local view, d = eye(dt)
	local p = TiltStage.pointer() * Vector2.new(1.4, 0.6) -- the mouse moves the eye a little round the car
	local cf = ORIGIN * view * CFrame.new(p.X, -p.Y, 0) * CFrame.Angles(p.Y / d, p.X / d, 0)
	local shake = shakeUntil - os.clock()
	if shake > 0 then
		cf *= CFrame.Angles((math.random() - 0.5) * 0.06 * shake, (math.random() - 0.5) * 0.06 * shake, 0)
	end
	camera.CFrame = cf
	if car then
		local pose = ORIGIN * CFrame.Angles(0, turn + extra, 0)
		car:PivotTo(pose * CFrame.new(0, if fall then (1 - fall.Value) * 10 else 0, 0) * home)
		local ground = folder and folder:FindFirstChild("Ground") :: BasePart?
		if ground and glow then -- the shadow and the underglow's pool lie along the car
			ground.CFrame = pose * CFrame.new(0, -0.03, 0)
			glow.CFrame = pose * CFrame.new(0, 0.02, 0)
		end
	end
	set.away = d + reach + 3 -- the painted street always stands behind the car
	set:follow(cf)
end

function GarageStage.open()
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "GarageStage"
	f.Parent = workspace
	folder = f
	-- (the set's dark box reaches 41 studs toward the camera: a long car on a narrow screen needs more)
	set = StreetSet.new(f, ORIGIN * CFrame.new(0, 0, 12), { spot = Vector3.new(0, 0, -12), shadow = 20, place = "Garage" })
	light("SpotLight", Vector3.new(0, 26, 9), { Face = Enum.NormalId.Bottom, Angle = 80, Range = 46, Brightness = 1, Color = Color3.fromRGB(255, 242, 220), Shadows = true })
	light("PointLight", Vector3.new(-9, 9, 19), { Range = 46, Brightness = 0.15, Color = Color3.fromRGB(255, 240, 220) }) -- the paint reads true (brighter, the street's grading burns it out)
	for _, x in { -20, 20 } do
		light("PointLight", Vector3.new(x, 10, -14), { Range = 34, Brightness = 0.6, Color = Color3.fromRGB(80, 120, 255) }) -- (2.4 turned a teal car cyan)
	end
	local pool = (f:FindFirstChild("Ground") :: Part):Clone() -- the underglow on the ground: no real floor to light here
	pool.Name = "Glow"
	local picture = pool:FindFirstChild("Dark", true) :: ImageLabel
	picture.Image = Kit.PIECES.GlowSoft.id
	pool.Parent = f
	glow = pool
	away, turn, taken = nil, START, 0
	drag = DragSpin.new(nil, { speed = 0.01 })
	RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value + 10, step)
end

function GarageStage.show(key: string, mods: any)
	local template = (script.Parent:FindFirstChild("Cars") :: Instance):FindFirstChild(key) :: Model?
	local ground = folder and folder:FindFirstChild("Ground") :: BasePart?
	if not (template and ground and glow) then
		return
	end
	if car and car:GetAttribute("CarKey") ~= key then
		car:Destroy()
		car = nil
	end
	if not car then
		local _, size = template:GetBoundingBox()
		reach, tall = math.max(9, Vector2.new(size.X, size.Z).Magnitude / 2), size.Y -- (the smallest cars look small)
		home = template:GetPivot()
		ground.Size = Vector3.new(size.X * 2.2, 0.05, size.Z * 1.5)
		glow.Size = Vector3.new(size.X * 2, 0.05, size.Z * 1.35)
		local c = template:Clone()
		for _, p in c:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			end
		end
		ink = StreetSet.ink(c)
		c.Parent = folder
		car = c
		if fall then
			fall:Destroy()
		end
		local f = Instance.new("NumberValue")
		fall = f
		TweenService:Create(f, LAND, { Value = 1 }):Play()
		task.delay(0.2, function() -- the first touch of the ground
			if fall == f then
				shakeUntil = os.clock() + 0.2
			end
		end)
	end
	CarLook.apply(car :: Model, key, mods)
	local color = Catalog.GLOW_COLOR[mods.glow]
	local picture = glow:FindFirstChild("Dark", true) :: ImageLabel
	picture.Visible = color ~= nil
	picture.ImageColor3 = color or Color3.new(1, 1, 1)
end

function GarageStage.flash(color: Color3)
	local line, body = ink, car and (car.PrimaryPart or car:FindFirstChildWhichIsA("BasePart", true))
	if not (line and body) then
		return
	end
	local info = TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	line.FillColor, line.OutlineColor, line.FillTransparency = color, color, 0.2
	TweenService:Create(line, info, { FillTransparency = 1, OutlineColor = StreetSet.INK }):Play()
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, 24, 6
	l.Parent = body
	TweenService:Create(l, info, { Brightness = 0 }):Play()
	task.delay(1, function()
		l:Destroy()
	end)
end

function GarageStage.swoop()
	local v = Instance.new("NumberValue")
	v.Changed:Connect(function(x: number)
		extra = x * math.pi * 2
		dolly = math.sin(x * math.pi) * 14
	end)
	local t = TweenService:Create(v, TweenInfo.new(1.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Value = 1 })
	t.Completed:Once(function()
		extra, dolly = 0, 0
		v:Destroy()
	end)
	t:Play()
end

-- Back to the city: camera and scene.
function GarageStage.close()
	if not folder then
		return
	end
	RunService:UnbindFromRenderStep(STEP_NAME)
	drag:destroy()
	folder:Destroy()
	folder, set, glow, car, ink, fall, drag = nil, nil, nil, nil, nil, nil, nil
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

return GarageStage

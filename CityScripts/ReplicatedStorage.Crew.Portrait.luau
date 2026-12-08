--!strict
-- A crew character on screen (2026-12-08, crew polish; developer: "Polish up the crew module", picker "Crate reveal (the 3D
-- character's pose and idle, tier light and sound)"): its look (ReplicatedStorage.CrewLooks, built by Crew.CrewService at
-- server start), a copy for a viewport or a stage, a camera on it, and its own idle and idle prop (Config.idleAnimation,
-- Config.holdProp). The admin CREW tab, the recruit crate (the stage's cards and hero, the reveal cards) use it. Client
-- side: every copy is local.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent:WaitForChild("Config"))
local Faces = require(script.Parent:WaitForChild("Faces"))

local Portrait = {}

function Portrait.look(key: string): Model?
	local looks = ReplicatedStorage:FindFirstChild("CrewLooks")
	local look = looks and looks:FindFirstChild("Crew_" .. key)
	return if look and look:IsA("Model") then look else nil
end

-- A copy of member `key`, feet on the origin and facing -Z once pivoted to the returned CFrame. No name or health bar,
-- no state machine; `animated` keeps only the root anchored so an Animator can pose the rest. Nil while its look is
-- missing.
function Portrait.copy(key: string, animated: boolean): (Model?, CFrame)
	local look = Portrait.look(key)
	local model = look and look:Clone()
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not (model and humanoid and root and root:IsA("BasePart")) then
		if model then
			model:Destroy()
		end
		return nil, CFrame.identity
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root or not animated
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	return model, CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(model:GetPivot())
end

-- A viewport's camera on `model` from -Z: the whole body, or a head-and-chest portrait (`bust`).
function Portrait.aim(view: ViewportFrame, model: Model, bust: boolean)
	local cam = view.CurrentCamera or Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = view
	view.CurrentCamera = cam
	local box, size = model:GetBoundingBox()
	local top = box.Position.Y + size.Y / 2
	-- (the whole body sits a little high, so a line under its feet stays clear)
	local focusY = if bust then top - size.Y * 0.27 else box.Position.Y - size.Y * 0.08
	local half = if bust then size.Y * 0.3 else size.Y * 0.62
	local distance = half / math.tan(math.rad(cam.FieldOfView / 2))
	cam.CFrame = CFrame.lookAt(Vector3.new(0, focusY, -distance), Vector3.new(0, focusY, 0))
end

-- Member `key`'s own idle on an animated copy, and its idle prop with the prop's clip when it has one.
function Portrait.animate(model: Model, key: string)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local id = Config.idleAnimation(key)
	if id then
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(animator.LoadAnimation, animator, animation)
		if ok and track then
			track.Priority = Enum.AnimationPriority.Core
			track.Looped = true
			track:Play(0)
		end
	end
	Config.holdProp(model, key)
	Faces.pose(model, "smile") -- glad to join (the crate reveal, 2026-12-08)
end

-- A ViewportFrame ("Portrait") filling `holder` with member `key`: animated (in a WorldModel, the whole body, its idle
-- and prop) or still (a bust), turned `turn` radians toward the viewer's left. Nil while its look is missing.
function Portrait.fill(holder: GuiObject, key: string, animated: boolean, turn: number?): ViewportFrame?
	local model, lift = Portrait.copy(key, animated)
	if not model then
		return nil
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "Portrait"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.ZIndex = holder.ZIndex + 1
	view.Ambient = Color3.fromRGB(190, 190, 200)
	view.LightColor = Color3.fromRGB(255, 250, 240)
	view.LightDirection = Vector3.new(0.4, -0.7, 1) -- from the viewer's upper left, onto the face
	local parent: Instance = view
	if animated then
		local world = Instance.new("WorldModel")
		world.Parent = view
		parent = world
	end
	model:PivotTo(CFrame.Angles(0, turn or 0, 0) * lift)
	model.Parent = parent
	Portrait.aim(view, model, not animated)
	if animated then
		Portrait.animate(model, key)
	end
	view.Parent = holder
	return view
end

return Portrait

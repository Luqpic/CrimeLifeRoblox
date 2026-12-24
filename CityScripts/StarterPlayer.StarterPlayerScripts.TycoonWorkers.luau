--!strict
-- The people of the tycoons, drawn on each screen (2026-12-23): the crew at their posts (the plot's Jobs), a dark "?" where
-- nobody stands, three regulars on the stools, and the first recruit arriving by cab. Whoever is put to work walks to the
-- post from where they were last seen (2026-12-24). All copies are local and
-- never collide: the server only knows who works where. The nearest SHOWN, none beyond RANGE.
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Kit = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Kit"))
local Panels = require(ReplicatedStorage.UI:WaitForChild("Panels"))
local SoundIds = require(ReplicatedStorage.UI:WaitForChild("SoundIds")) :: any
local Clips = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("Clips")) :: any
local Crew = ReplicatedStorage:WaitForChild("Crew")
local CrewConfig = require(Crew:WaitForChild("Config")) :: any
local Portrait = require(Crew:WaitForChild("Portrait"))
local Catalog = require(ReplicatedStorage:WaitForChild("Tycoon"):WaitForChild("Catalog"))
local Opening = require(ReplicatedStorage.Tycoon:WaitForChild("Opening"))
local Shop = require(ReplicatedStorage.Tycoon:WaitForChild("Shop"))
local Remotes = ReplicatedStorage.Tycoon:WaitForChild("Remotes")
local Vehicles = ReplicatedStorage:WaitForChild("Vehicles")
local CarCatalog = require(Vehicles:WaitForChild("Catalog")) :: any
local CarLook = require(Vehicles:WaitForChild("CarLook")) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local tycoons = workspace:WaitForChild("Tycoons")

local SHOWN, RANGE = 12, 130 -- people at once; studs from the camera
-- what each post does over the member's own idle (clips made for these very tables), and the step (right, ahead) from the
-- marker that puts what they reach for under their hands
local POST = {
	PowerPress = { clip = "TycoonPress", right = 0, ahead = -0.5 },
	LoaderSpot = { clip = "TycoonLoad", right = 0, ahead = -0.3 },
	BarCounter = { clip = "TycoonBar", right = 0, ahead = 0 },
	SorterSpot = { clip = "TycoonSort", right = 0, ahead = 1.6 },
	RadioDesk = { clip = "TycoonRadio", right = 0.45, ahead = 1.4 },
} :: { [string]: { clip: string, right: number, ahead: number } }

local folder = Instance.new("Folder")
folder.Name = "TycoonPeople"
folder.Parent = workspace

type Actor = { key: string, owner: number, model: Model, tag: BillboardGui?, at: Vector3, tick: (() -> ())? }
local actors: { [string]: Actor } = {} -- "<plot>/<post>"
local arriving: { [string]: boolean } = {} -- plots whose first recruit is on the way
-- "<owner>/<key>": where a crew member was seen last, walking with their owner or at a post
local seen: { [string]: { at: Vector3, t: number } } = {}

local function load(model: Model, id: string, priority: Enum.AnimationPriority): AnimationTrack?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local ok, track = pcall(animator.LoadAnimation, animator, animation)
	if ok and track then
		track.Priority = priority
		track.Looped = true
		return track
	end
	return nil
end

-- A copy with only its root anchored, ready for clips; feet at the returned CFrame's origin.
local function person(source: Model): (Model?, CFrame)
	local model = source:Clone()
	local humanoid, root = model:FindFirstChildOfClass("Humanoid"), model:FindFirstChild("HumanoidRootPart")
	if not (humanoid and root and root:IsA("BasePart")) then
		model:Destroy()
		return nil, CFrame.identity
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false
	model:SetAttribute("Faction", nil) -- (CharacterOutlines reads it: a crew look says Criminal, a red outline)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	return model, CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(model:GetPivot())
end

-- On a seat whose top is at `top` (the seat's own rotation).
local function seated(model: Model, top: CFrame)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	model:PivotTo(top * CFrame.new(0, 1.5, 0) * root.CFrame:ToObjectSpace(model:GetPivot()))
end

local function plate(model: Model, words: string, height: number, reach: number, color: Color3): BillboardGui?
	local head = model:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return nil
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "WorkerPlate"
	gui.Adornee = head
	gui.Size = UDim2.fromOffset(340, 36)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui:SetAttribute("OverheadGlued", true)
	gui.MaxDistance = reach
	gui.AlwaysOnTop = true -- (else the machine beside them cuts it)
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.Name = "Words"
	label.AnchorPoint, label.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.fromOffset(0, 30)
	label.BackgroundColor3 = color
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextSize = 16
	label.TextWrapped = false
	label.Text = words
	label:SetAttribute("KitDisplay", true)
	local pad = Instance.new("UIPadding")
	pad.Name = "KitPad"
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	pad.Parent = label
	label.Parent = gui
	pcall(Kit.skin, label, "Plate", { always = true, tint = true })
	pcall(Kit.text, label)
	gui.Parent = playerGui
	return gui
end

local function remove(id: string)
	local actor = actors[id]
	if actor then
		actors[id] = nil
		if actor.tag then
			actor.tag:Destroy()
		end
		actor.model:Destroy()
	end
end

local SHADE = Color3.fromRGB(16, 22, 44)
local function silhouette(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color = SHADE
			d.Material = Enum.Material.SmoothPlastic
			d.CastShadow = false
			if d.Transparency < 1 then
				d.Transparency = 0.35
			end
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		elseif d:IsA("Decal") or d:IsA("SurfaceAppearance") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("WrapLayer") or d:IsA("BodyColors") then
			d:Destroy()
		end
	end
end

local function crateFor(model: Model)
	local chest = model:FindFirstChild("UpperTorso")
	if chest and chest:IsA("BasePart") then
		local box = Instance.new("Part")
		box.Name = "Crate"
		box.Size = Vector3.new(1.9, 1.3, 1.3)
		box.Color, box.Material = Color3.fromRGB(150, 98, 58), Enum.Material.WoodPlanks
		box.CanCollide, box.CanQuery, box.CanTouch, box.Massless = false, false, false, true
		box.CFrame = chest.CFrame * CFrame.new(0, -0.1, -(chest.Size.Z / 2 + 0.85))
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = chest, box, box
		box.Parent = model
	end
end

-- What they hold: the shaker and a glass, the radio's mic, the thing being sorted.
local function held(model: Model, hand: string, name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): BasePart?
	local palm = model:FindFirstChild(hand)
	if not (palm and palm:IsA("BasePart")) then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size, p.Color, p.Material = size, color, material
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CFrame = palm.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = palm, p, p
	p.Parent = model
	return p
end
-- The props of a post; a function to call each frame when one comes and goes with the clip.
local function dressPost(model: Model, post: string, work: AnimationTrack?): (() -> ())?
	local flat = CFrame.Angles(0, 0, math.rad(90)) -- a cylinder's length along the forearm
	if post == "LoaderSpot" then
		crateFor(model)
	elseif post == "BarCounter" then
		held(model, "RightHand", "Shaker", Vector3.new(1, 0.52, 0.52), CFrame.new(0, -0.62, 0) * flat, Color3.fromRGB(206, 212, 222), Enum.Material.Metal, Enum.PartType.Cylinder)
	elseif post == "RadioDesk" then
		held(model, "RightHand", "Mic", Vector3.new(0.4, 0.62, 0.34), CFrame.new(0, -0.42, -0.1), Color3.fromRGB(34, 38, 52), Enum.Material.SmoothPlastic)
	elseif post == "SorterSpot" and work then
		local right = held(model, "RightHand", "Loot", Vector3.new(0.75, 0.3, 0.42), CFrame.new(0, -0.32, 0), Color3.fromRGB(255, 200, 60), Enum.Material.Metal)
		local left = held(model, "LeftHand", "Loot", Vector3.new(0.46, 0.46, 0.46), CFrame.new(0, -0.34, 0), Color3.fromRGB(196, 44, 62), Enum.Material.SmoothPlastic)
		-- picked up at frame 6 of its half, let go at 33 (a half is 48 frames, the right hand first)
		return function()
			local f = work.TimePosition * 30
			if right then
				right.Transparency = if f > 6 and f < 33 then 0 else 1
			end
			if left then
				left.Transparency = if f > 54 and f < 81 then 0 else 1
			end
		end
	end
	return nil
end

-- How they walk: their own calm walk, a little faster than it was made for.
local function strideOf(model: Model, key: string): AnimationTrack?
	local _, walkId, _ = CrewConfig.motion(key)
	return load(model, "rbxassetid://" .. tostring(CrewConfig.CALM_WALK[key] or walkId), Enum.AnimationPriority.Movement)
end

-- `model` along `points` (feet) at `pace` studs a second; false when it was taken away on the way.
local function walkAlong(model: Model, lift: CFrame, points: { Vector3 }, pace: number): boolean
	local facing: CFrame? = nil
	for i = 1, #points - 1 do
		local from, to = points[i], points[i + 1]
		local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
		if flat.Magnitude < 0.05 then
			continue
		end
		local seconds = (to - from).Magnitude / pace
		local new = CFrame.lookAlong(Vector3.zero, flat.Unit)
		local old = facing or new
		facing = new
		local t0 = os.clock()
		while true do
			if not model.Parent then
				return false
			end
			local t = math.min((os.clock() - t0) / seconds, 1)
			model:PivotTo(CFrame.new(from:Lerp(to, t)) * old:Lerp(new, math.min(t * seconds / 0.2, 1)).Rotation * lift)
			if t >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
	end
	return true
end

-- The way round the machines to a post, feet on the ground; nil: too near, too far, or no way there.
local function wayTo(from: Vector3, to: Vector3): { Vector3 }?
	local d = (from - to).Magnitude
	if d < 5 or d > 160 then
		return nil
	end
	local path = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 8 })
	local ok = pcall(path.ComputeAsync, path, from, to)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		return nil
	end
	-- (a path's points hover about a stud over the floor)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { folder, workspace:FindFirstChild("Enemies") or folder }
	local points = {}
	for _, point in path:GetWaypoints() do
		local floor = workspace:Raycast(point.Position + Vector3.new(0, 0.5, 0), Vector3.new(0, -4, 0), params)
		table.insert(points, if floor then floor.Position else point.Position)
	end
	table.insert(points, to)
	return points
end

type Wish = { id: string, key: string, post: string, cf: CFrame, d: number, owner: number }

local function stand(wish: Wish): Actor?
	if wish.key == "guest" then
		local guests = ReplicatedStorage:FindFirstChild("TycoonGuests")
		local source = guests and guests:FindFirstChild("Guest" .. string.sub(wish.post, -1))
		if not (source and source:IsA("Model")) then
			return nil
		end
		local model = person(source)
		if not model then
			return nil
		end
		model.Parent = folder
		seated(model, wish.cf * CFrame.new(0, 2.6, 0)) -- (the stool's top over the marker)
		local sit, look = load(model, CarCatalog.SIT_ID, Enum.AnimationPriority.Idle), load(model, CarCatalog.SEAT_CLIPS.RideIdle, Enum.AnimationPriority.Movement)
		if sit then
			sit:Play(0)
		end
		if look then
			look:Play(0)
			look.TimePosition = math.random() * 3
		end
		return { key = wish.key, owner = wish.owner, model = model, at = wish.cf.Position }
	end
	local empty = wish.key == "?"
	local look = Portrait.look(if empty then "Rookie" else wish.key)
	if not look then
		return nil
	end
	local model, lift = person(look)
	if not model then
		return nil
	end
	if empty then
		silhouette(model)
	else
		model:SetAttribute("Faction", "Crew")
		model:SetAttribute("CrewOwner", wish.owner)
	end
	local place = POST[wish.post]
	local feet = wish.cf * CFrame.new(place.right, -0.5, -place.ahead)
	local last = seen[wish.owner .. "/" .. wish.key]
	local from = last and os.clock() - last.t < 2.5 and last.at
	model:PivotTo(if from then CFrame.new(from) * feet.Rotation else feet * lift)
	model.Parent = folder
	local idle = CrewConfig.idleAnimation(if empty then "Rookie" else wish.key)
	local rest = idle and load(model, idle, Enum.AnimationPriority.Idle)
	if rest then
		rest:Play(0)
	end
	local buy = Catalog.byId[wish.post]
	local actor: Actor = { key = wish.key, owner = wish.owner, model = model, at = wish.cf.Position }
	if empty then
		actor.tag = plate(model, `? {string.upper(buy.job or "WORKER")} NEEDED`, 1.6, 32, Color3.fromRGB(90, 60, 20))
	else
		local function begin()
			local work = load(model, Clips.ids[place.clip], Enum.AnimationPriority.Action)
			if work then
				work:Play(0.2)
			end
			actor.tick = dressPost(model, wish.post, work)
		end
		if from then
			task.spawn(function()
				local points = wayTo(from, feet.Position)
				if points and model.Parent then
					local walk = strideOf(model, wish.key)
					if walk then
						walk:Play(0.15)
						walk:AdjustSpeed(1.25)
					end
					local length = 0
					for i = 2, #points do
						length += (points[i] - points[i - 1]).Magnitude
					end
					walkAlong(model, lift, points, math.max(14, length / 5)) -- (five seconds at most: the machine runs already)
					if walk then
						walk:Stop(0.2)
					end
				end
				if model.Parent then
					model:PivotTo(feet * lift)
					begin()
				end
			end)
		else
			begin()
		end
		actor.tag = plate(model, `{string.upper(CrewConfig.byKey[wish.key].name)}  {string.upper(buy.job or "")}`, 1.6, 32, Color3.fromRGB(26, 32, 70))
	end
	return actor
end
RunService.Heartbeat:Connect(function()
	for _, actor in actors do
		if actor.tick then
			actor.tick()
		end
	end
end)

local function refresh()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	local now = os.clock()
	for _, body in (workspace:FindFirstChild("Enemies") or folder):GetChildren() do
		local owner, key = body:GetAttribute("CrewOwner"), body:GetAttribute("CrewKey")
		if owner and key and body:IsA("Model") then
			seen[owner .. "/" .. key] = { at = body:GetPivot().Position, t = now }
		end
	end
	for _, actor in actors do
		if actor.key ~= "?" and actor.key ~= "guest" and actor.model.Parent then
			seen[actor.owner .. "/" .. actor.key] = { at = actor.model:GetPivot().Position, t = now }
		end
	end
	local wishes: { Wish } = {}
	for _, plot in tycoons:GetChildren() do
		local purchases = plot:FindFirstChild("Purchases")
		if not purchases then
			continue
		end
		local jobs = Shop.read(plot, "Jobs")
		local function want(post: string, spotName: string, key: string)
			local spot = (purchases :: Instance):FindFirstChild(if key == "guest" then "Stools" else post)
			local at = spot and spot:FindFirstChild(spotName)
			if at and at:IsA("BasePart") then
				local d = (at.Position - eye).Magnitude
				if d <= RANGE then
					table.insert(wishes, { id = plot.Name .. "/" .. post, key = key, post = post, cf = at.CFrame, d = d, owner = tonumber(plot:GetAttribute("Owner")) or 0 })
				end
			end
		end
		for _, post in Catalog.POSTS do
			local key = jobs[post]
			if type(key) ~= "string" or not CrewConfig.byKey[key] then
				key = "?"
			end
			-- (still in the cab: the press waits without a "?")
			if post == "PowerPress" and arriving[plot.Name] then
				continue
			end
			want(post, "Spot_1", key)
		end
		for i = 1, 3 do
			want("Guest_" .. i, "Guest_" .. i, "guest")
		end
	end
	table.sort(wishes, function(a, b) return a.d < b.d end)
	local keep: { [string]: Wish } = {}
	for i = 1, math.min(#wishes, SHOWN) do
		keep[wishes[i].id] = wishes[i]
	end
	for id, actor in actors do
		local wish = keep[id]
		-- (moved: whoever was put down while the bought machine was still dropping in stood 7 studs up for good)
		if not wish or wish.key ~= actor.key or not actor.model.Parent or (wish.cf.Position - actor.at).Magnitude > 0.05 then
			remove(id)
		end
	end
	local made = 0
	for id, wish in keep do
		if not actors[id] and made < 2 then -- (two a round: a whole crew never lands on one frame)
			made += 1
			actors[id] = stand(wish) :: Actor
		end
	end
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local ok, err = pcall(refresh)
		if not ok then
			warn("[Tycoon] people: " .. tostring(err))
		end
	end
end)

-- ===== The first recruit's entrance =====
local function smooth(t: number): number
	return t * t * (3 - 2 * t)
end
-- the cab's way in: down the lane, a round corner, to its stop; s from 0 to 1
local function lanePath(gate: Vector3, turn: Vector3, stop: Vector3): ((number) -> CFrame, number)
	local before = turn + (gate - turn).Unit * 16
	local straight, bend = (before - gate).Magnitude, 26
	local whole = straight + bend
	return function(s: number): CFrame
		local function at(d: number): Vector3
			if d <= straight then
				return gate:Lerp(before, d / straight)
			end
			local t = math.min((d - straight) / bend, 1)
			return before:Lerp(turn, t):Lerp(turn:Lerp(stop, t), t)
		end
		local d = s * whole
		local here, ahead = at(d), at(math.min(d + 1, whole))
		local dir = if (ahead - here).Magnitude > 0.05 then ahead - here else stop - turn
		return CFrame.lookAlong(here, dir.Unit)
	end, whole
end

-- `atPress`: they go straight to work, else they wait by the car until their own body takes over (CrewService puts it there).
local function entrance(plot: Instance, key: string, atPress: boolean)
	local frame = plot:GetAttribute("Frame")
	local markers = ReplicatedStorage.TycoonGhosts:FindFirstChild("Markers")
	local cab = Vehicles.Cars:FindFirstChild("Cab")
	local mateLook = Portrait.look(key)
	local camera = workspace.CurrentCamera
	if not (typeof(frame) == "CFrame" and markers and cab and mateLook and camera) then
		return
	end
	local function spot(name: string): Vector3
		local m = markers:FindFirstChild(name) :: BasePart
		return (frame * m.CFrame).Position - Vector3.new(0, 0.5, 0)
	end
	local gate, turn, stop = spot("LaneGate"), spot("LaneTurn"), spot("CarStop")
	if (camera.CFrame.Position - stop).Magnitude > 400 then
		return
	end
	local car = cab:Clone() :: Model
	pcall(CarLook.apply, car, "Cab", {})
	local parts: { BasePart }, rel: { CFrame } = {}, {}
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local wheels: { [BasePart]: boolean } = {}
	local seats: { [string]: CFrame } = {}
	for _, d in car:GetDescendants() do
		if d:IsA("Seat") or d:IsA("VehicleSeat") then
			seats[d.Name] = chassis.CFrame:ToObjectSpace(d.CFrame) * CFrame.new(0, d.Size.Y / 2, 0)
			d.Disabled = true
		end
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			table.insert(parts, d)
			table.insert(rel, chassis.CFrame:ToObjectSpace(d.CFrame))
			if string.find(d.Name, "_Wheel") then
				wheels[d] = true
			end
		elseif d:IsA("LuaSourceContainer") or d:IsA("ProximityPrompt") then
			d:Destroy()
		end
	end
	local box, size = car:GetBoundingBox()
	local height = chassis.Position.Y - (box.Position.Y - size.Y / 2)
	local guests = ReplicatedStorage:FindFirstChild("TycoonGuests")
	local driverLook = guests and guests:FindFirstChildOfClass("Model") or Portrait.look("LookoutLou")
	local driver = if driverLook then person(driverLook :: Model) else nil
	local mate = person(mateLook)
	if not mate then
		return
	end
	local riders = { { model = mate, seat = seats.Passenger2 }, { model = driver, seat = seats.DriveSeat } }
	car.Parent = folder
	for _, r in riders do
		if r.model then
			(r.model :: Model).Parent = folder
			for i, id in { CarCatalog.SIT_ID, CarCatalog.SEAT_CLIPS.RideIdle } do
				local track = load(r.model :: Model, id, if i == 1 then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Movement)
				if track then
					track:Play(0)
				end
			end
		end
	end
	local engine = Instance.new("Sound")
	engine.SoundId = SoundIds.EngineLoop
	engine.Looped, engine.Volume, engine.RollOffMaxDistance = true, 0.5, 180
	engine.Parent = chassis
	engine:Play()

	local path, whole = lanePath(gate, turn, stop)
	local radius = 1.55
	local out = false
	local goal = table.create(#parts)
	local function drive(s: number)
		local cf = path(s) * CFrame.new(0, height, 0)
		local roll = CFrame.Angles(-(s * whole) / radius, 0, 0)
		for i, r in rel do
			goal[i] = if wheels[parts[i]] then cf * CFrame.new(r.Position) * roll * r.Rotation else cf * r
		end
		workspace:BulkMoveTo(parts, goal, Enum.BulkMoveMode.FireCFrameChanged)
		for i, r in riders do
			if r.model and r.seat and not (i == 1 and out) then
				seated(r.model :: Model, cf * r.seat)
			end
		end
	end
	local function run(seconds: number, ease: (number) -> number)
		local t0 = os.clock()
		while true do
			local t = math.min((os.clock() - t0) / seconds, 1)
			drive(ease(t))
			engine.PlaybackSpeed = 0.8 + 0.7 * (1 - t)
			if t >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
	end
	run(Opening.DRIVE_IN, function(t) return 1 - (1 - t) ^ 1.7 end)

	-- out of the back left door, round the wreck, to the press
	out = true
	for _, track in (mate:FindFirstChildOfClass("Humanoid") :: any).Animator:GetPlayingAnimationTracks() do
		track:Stop(0.2)
	end
	local walk = strideOf(mate, key)
	local idle = CrewConfig.idleAnimation(key)
	local rest = idle and load(mate, idle, Enum.AnimationPriority.Idle)
	if rest then
		rest:Play(0.2)
	end
	if walk then
		walk:Play(0.15)
		walk:AdjustSpeed(1.35)
	end
	local lift
	do
		local humanoid, root = mate:FindFirstChildOfClass("Humanoid") :: Humanoid, mate:FindFirstChild("HumanoidRootPart") :: BasePart
		lift = CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0) * root.CFrame:ToObjectSpace(mate:GetPivot())
	end
	local function plan(x: number, z: number): Vector3
		return (frame * CFrame.new(x - 180.5, 0.3, z - 150)).Position
	end
	local route = { (frame * CFrame.new(Opening.OUT)).Position, (frame * CFrame.new(Opening.DROP)).Position }
	if atPress then
		table.insert(route, plan(247, 34))
		table.insert(route, plan(243.5, 43))
	end
	task.spawn(function()
		task.wait(0.7)
		run(4.2, function(t) return 1 - smooth(t) end)
		engine:Stop()
		car:Destroy()
		if driver then
			driver:Destroy()
		end
	end)
	walkAlong(mate, lift, route, Opening.PACE)
	if not atPress then
		if walk then
			walk:Stop(0.2)
		end
		local owner, by = plot:GetAttribute("Owner"), os.clock() + 4
		local function here(): boolean
			for _, body in (workspace:FindFirstChild("Enemies") or folder):GetChildren() do
				if body:GetAttribute("CrewKey") == key and body:GetAttribute("CrewOwner") == owner and body:FindFirstChild("Head") then
					return true
				end
			end
			return false
		end
		while not here() and os.clock() < by do
			task.wait()
		end
		mate:Destroy()
		return
	end
	arriving[plot.Name] = nil
	refresh()
	mate:Destroy()
	local actor = actors[plot.Name .. "/PowerPress"]
	if actor then
		local line = plate(actor.model, "I got this one.", 3.4, 80, Color3.fromRGB(34, 105, 52))
		task.delay(3, function()
			if line then
				line:Destroy()
			end
		end)
	end
end
Remotes.Beat.OnClientEvent:Connect(function(kind: string, name: string, key: string, atPress: boolean)
	if kind == "rolled" then
		-- the first recruit came out of the crate: the cab may come once the player is back in the street to see it
		local plot = Shop.plot()
		if plot then
			arriving[plot.Name] = true
		end
		while Panels.current() == "Crates" do
			task.wait(0.1)
		end
		task.wait(0.9) -- (the ink wipe)
		Remotes:WaitForChild("Arrive"):FireServer()
	elseif kind == "mate" then
		local plot = tycoons:FindFirstChild(name)
		if plot then
			arriving[name] = true
			local ok, err = pcall(entrance, plot, key, atPress)
			arriving[name] = nil
			if not ok then
				warn("[Tycoon] entrance: " .. tostring(err))
			end
		end
	end
end)

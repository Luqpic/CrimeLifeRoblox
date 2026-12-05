--!strict
-- CarDriver (2026-12-04, developer: Criminal Life's car system; pickers "NPC traffic", "Police car chases"): moves one
-- car rig (ReplicatedStorage.Vehicles.Cars) along a path on the server, for TrafficService and PoliceCars.
--   moving   the car is unanchored and server-owned; an AlignPosition and an AlignOrientation on its Chassis' Root
--            pull it to a point that slides along the path at `speed` (every client sees it move smoothly, as any
--            replicated physics; no suspension to step: a few property writes a frame per car). Clients pose its
--            wheels and play its engine (VehicleClient: tag NpcCar, attribute Driven).
--   ahead    `blocked(range)`: what stands in a box in front of the car (a person, a player, a car), checked by the
--            caller a few times a second
--   loose    hit by a car (a player's or another NPC's) at KNOCK studs/s or more, read off the engine's collision
--            summaries of the Chassis, or held more than LOOSE studs to the side of (or above) its point for LOOSE_FOR
--            s: the movers let go and it is plain physics from then on (`loose`; the caller decides what follows).
--            (Guessing hits from the car's own motion failed both ways: the pull's lag and the path's small kinks
--            read as knocks with nothing near, and the stiff pull swallowed a real side ram.)
-- The path is a growing list of points: `extend(points)` adds a leg; the driver keeps `s`, the distance along it.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local CarDriver = {}
CarDriver.__index = CarDriver

-- One simulation per crash (2026-12-05, developer: our car "bugs alot especially when hitting civilians and cars";
-- measured: a player's car at 72 studs/s into a stopped NPC car stopped dead in 0.2 s and the NPC car never moved: the
-- player's client simulates its car, the server the NPC car, so to the client it was a wall). An NPC car near a player
-- who drives is handed to that player's client (`handTo`, attribute PhysicsBy = their UserId): both cars are simulated
-- in one place and push each other. That client reports its hits (Remotes.CarHit), checked here: the NPC car is
-- knocked loose, loses health by the closing speed, and every other client sees the crash (CarFx "crash").
CarDriver.byCar = setmetatable({}, { __mode = "k" }) :: { [Model]: any }
local HAND_RANGE = 45 -- studs from a driven player car
local HIT_DAMAGE_FROM, HIT_DAMAGE_RATE = 15, 0.8 -- car health = (closing speed - FROM) x RATE
local HIT_KNOCK = 20 -- studs/s of closing speed that knock an NPC car loose (as KNOCK below)
-- the reporter's own car, when it was the one that hit (2026-12-05 night, developer: "You can hurt other cars but not
-- your car"; picker "Half of it"): this share of what the NPC car lost. CarCrash's crash check skips a car hit within
-- the last CAR_HIT_QUIET s (attribute CarHitAt), so the same hit is never paid twice.
local OWN_SHARE = 0.5
local function remoteNamed(name: string): RemoteEvent
	local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Vehicles"):WaitForChild("Remotes")
	local r = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r :: RemoteEvent
end

-- The car `player` drives (their own or any car with them at the wheel), or nil.
local function drivenBy(player: Player): Model?
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Name == "DriveSeat" and seat.Parent
	return if car and car:IsA("Model") and car:FindFirstChild("Chassis") then car else nil
end

-- The player driving nearest `at` within HAND_RANGE, or nil.
function CarDriver.nearestDriver(at: Vector3): Player?
	local best, bestD = nil, HAND_RANGE
	for _, p in Players:GetPlayers() do
		local car = drivenBy(p)
		if car then
			local d = (car:GetPivot().Position - at).Magnitude
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	return best
end

local started = false
function CarDriver.start(CarHealth: any)
	if started then
		return
	end
	started = true
	local hit, fx = remoteNamed("CarHit"), remoteNamed("CarFx")
	local budget: { [Player]: { n: number, t: number } } = {}
	hit.OnServerEvent:Connect(function(player: Player, car: unknown, closing: unknown, point: unknown)
		if typeof(car) ~= "Instance" or not car:IsA("Model") or not CollectionService:HasTag(car, "NpcCar")
			or typeof(closing) ~= "number" or closing ~= closing or closing < 0 or closing > 300 or typeof(point) ~= "Vector3" then
			return
		end
		local now = os.clock()
		local b = budget[player]
		if not b or now - b.t > 1 then
			b = { n = 0, t = now }
			budget[player] = b
		end
		b.n += 1
		if b.n > 10 then
			return
		end
		-- the reporter drives a car near it, or it is a loose car their client runs (a pile-up)
		local mine = drivenBy(player)
		local near = mine and (mine:GetPivot().Position - car:GetPivot().Position).Magnitude < 40
		if not near and car:GetAttribute("PhysicsBy") ~= player.UserId then
			return
		end
		local d = CarDriver.byCar[car]
		if d and not d.loose and not d.hardy and closing >= HIT_KNOCK then
			d:letGo()
		end
		if closing >= HIT_KNOCK and CarHealth then
			local amount = (closing - HIT_DAMAGE_FROM) * HIT_DAMAGE_RATE
			CarHealth.hit(car, amount, nil)
			-- (the reporter's car hit it when the point is at its body: not a pile-up of a loose car it runs)
			local chassis = mine and mine:FindFirstChild("Chassis") :: BasePart?
			if mine and chassis and (chassis.Position - point).Magnitude <= chassis.Size.Magnitude / 2 + 4 then
				mine:SetAttribute("CarHitAt", os.clock())
				CarHealth.hit(mine, amount * OWN_SHARE, nil)
			end
		end
		local strength = math.clamp(closing / 70, 0.15, 1)
		for _, p in Players:GetPlayers() do
			if p ~= player then
				fx:FireClient(p, "crash", point, strength, car)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		budget[p] = nil
	end)
end

-- Whose machine simulates this car: a player's (nearest driver within HAND_RANGE) or the server's.
function CarDriver.handTo(self: Driver, player: Player?)
	if self.handed == player then
		return
	end
	local chassis = self.chassis
	if not chassis.Parent or chassis.Anchored then
		return
	end
	local ok = pcall(chassis.SetNetworkOwner, chassis, player)
	if ok then
		self.handed = player
		self.car:SetAttribute("PhysicsBy", if player then player.UserId else nil)
	end
end

local LOOSE = 12 -- studs to the side of / above the pulled point that mean it was pushed off
local LOOSE_FOR = 0.5 -- s it has to stay that far
-- riding up onto something (2026-12-05, developer: "The police cars would sometimes stack on top of each other";
-- measured: a chasing car pulled into a pile of parked ones sat 5 studs up on their roofs, under LOOSE): this far above
-- its pulled point for LIFT_FOR s and it lets go (the caller slides a car off another, `onTopOf`)
local LIFT, LIFT_FOR = 2.5, 0.3
local KNOCK = 20 -- studs/s of closing speed in a hit by another car
-- a server hitch must not drag the pulled point ahead of the car (one long frame read as a knock: all seven cars of
-- a test went loose together)
local MAX_DT = 1 / 30
local FORCE_G = 4 -- the movers' strength, in the car's weight
local MAX_PULL = 110 -- studs/s the mover may drive the car at, whatever it meets
local LOOK_BACK, LOOK_AHEAD = 3, 7 -- studs either side of the car the heading is read over (smooth at path corners)

export type Driver = typeof(setmetatable({} :: {
	car: Model, chassis: BasePart, ride: number, pts: { Vector3 }, cum: { number }, s: number, speed: number,
	loose: boolean, offAt: number?, align: AlignPosition, turn: AlignOrientation, overlap: OverlapParams,
	lateral: number, hitConn: RBXScriptConnection?, hardy: boolean?, handed: Player?,
}, CarDriver))

-- Height of the Chassis' Root above the ground under the car, read off the rig parked on y = 0.
local rideOf: { [string]: number } = {}
local function ride(template: Model): number
	local cached = rideOf[template.Name]
	if cached then
		return cached
	end
	local cf, size = template:GetBoundingBox()
	local bottom = cf.Position.Y - size.Y / 2
	local root = (template:FindFirstChild("Chassis") :: BasePart):FindFirstChild("Root") :: Attachment
	local h = root.WorldPosition.Y - bottom
	rideOf[template.Name] = h
	return h
end

-- A driver for `car` (a clone of `template`, already in the workspace), placed at the start of `pts`.
function CarDriver.new(car: Model, template: Model, pts: { Vector3 }): Driver
	local chassis = car:FindFirstChild("Chassis") :: BasePart
	local root = chassis:FindFirstChild("Root") :: Attachment
	-- VehicleService's Car group; moving, CarCrash switches its Chassis to CarFast: it drives through the people it
	-- meets and the ram throws them
	for _, d in car:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Car"
		end
	end
	local mass = chassis.AssemblyMass
	local align = Instance.new("AlignPosition")
	align.Name = "DriveAlign"
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = root
	align.ApplyAtCenterOfMass = true
	align.MaxForce = mass * workspace.Gravity * FORCE_G
	align.Responsiveness = 120
	-- (a pull into something that will not give - a player's car, another pulled car - flung cars at 143 to 225 studs/s)
	align.MaxVelocity = MAX_PULL
	align.Parent = chassis
	local turn = Instance.new("AlignOrientation")
	turn.Name = "DriveTurn"
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = root
	turn.MaxTorque = mass * 4000
	turn.Responsiveness = 25
	turn.MaxAngularVelocity = 6
	turn.Parent = chassis
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { car, workspace:FindFirstChild("Map") or car, workspace.Terrain }
	local self = setmetatable({
		car = car, chassis = chassis, ride = ride(template), pts = {}, cum = {}, s = 0, speed = 0, loose = false,
		offAt = nil, liftAt = nil :: number?, align = align, turn = turn, overlap = overlap, lateral = 0,
	}, CarDriver)
	self:extend(pts)
	CarDriver.byCar[car] = self
	self.hitConn = chassis:BindToCollisionSummaries(function(summaries: { any })
		if self.loose then
			return
		end
		for _, hit in summaries do
			local other = hit.Part1 :: BasePart?
			local model = other and other:FindFirstAncestorOfClass("Model")
			while model and not CollectionService:HasTag(model, "PlayerCar") and not CollectionService:HasTag(model, "NpcCar") do
				model = model:FindFirstAncestorOfClass("Model")
			end
			-- (a police car rams players' cars and shoves traffic on purpose: no hit lets it go, only a push off its line)
			local ignored = self.hardy == true
			if model and model ~= car and not ignored and math.abs((hit.RelativeVelocity :: Vector3):Dot(hit.Normal :: Vector3)) >= KNOCK then
				self:letGo()
				return
			end
		end
	end)
	local at, dir = self:sample(0)
	local cf = CFrame.lookAt(at + Vector3.new(0, self.ride, 0), at + Vector3.new(0, self.ride, 0) + dir)
	car:PivotTo(cf * root.CFrame:Inverse() * chassis.CFrame:ToObjectSpace(car:GetPivot()))
	chassis.Anchored = false
	pcall(chassis.SetNetworkOwner, chassis, nil)
	self:aim(cf)
	return self
end

-- Adds points to the end of the path.
function CarDriver.extend(self: Driver, points: { Vector3 })
	for _, p in points do
		local n = #self.pts
		if n > 0 and (p - self.pts[n]).Magnitude < 0.5 then
			continue
		end
		table.insert(self.pts, p)
		table.insert(self.cum, if n == 0 then 0 else self.cum[n] + (p - self.pts[n]).Magnitude)
	end
end

-- Studs of path left ahead of the car.
function CarDriver.left(self: Driver): number
	return (self.cum[#self.cum] or 0) - self.s
end

-- A new path from where the car is being pulled now (a chase re-planned).
function CarDriver.setPath(self: Driver, points: { Vector3 })
	local here = self.align.Position - Vector3.new(0, self.ride, 0)
	self.pts, self.cum, self.s = {}, {}, 0
	self:extend({ here })
	self:extend(points)
end

-- Drops passed points (keeps the arrays short on a long drive).
function CarDriver.trim(self: Driver)
	local cut = 0
	for i = 2, #self.cum do
		if self.cum[i] < self.s - 20 then
			cut = i - 1
		else
			break
		end
	end
	if cut > 0 then
		local shift = self.cum[cut + 1]
		for _ = 1, cut do
			table.remove(self.pts, 1)
			table.remove(self.cum, 1)
		end
		for i = 1, #self.cum do
			self.cum[i] -= shift
		end
		self.s -= shift
	end
end

-- The point `s` studs along the path and the way it heads there.
function CarDriver.sample(self: Driver, s: number): (Vector3, Vector3)
	local pts, cum = self.pts, self.cum
	local n = #pts
	if n == 0 then
		return self.chassis.Position, self.chassis.CFrame.LookVector
	end
	if n == 1 or s <= 0 then
		local dir = if n > 1 then (pts[2] - pts[1]).Unit else self.chassis.CFrame.LookVector
		return pts[1], dir
	end
	for i = 2, n do
		if s <= cum[i] or i == n then
			local seg = cum[i] - cum[i - 1]
			local t = if seg > 1e-3 then math.clamp((s - cum[i - 1]) / seg, 0, 1) else 1
			return pts[i - 1]:Lerp(pts[i], t), (pts[i] - pts[i - 1]).Unit
		end
	end
	return pts[n], (pts[n] - pts[n - 1]).Unit
end

function CarDriver.aim(self: Driver, cf: CFrame)
	self.align.Position = cf.Position
	self.turn.CFrame = cf
end

-- One frame: the pulled point moves `speed` x dt along the path (`lateral` studs to its right: an overtake).
-- Returns false once the car is loose.
function CarDriver.step(self: Driver, dt: number): boolean
	if self.loose then
		return false
	end
	local chassis = self.chassis
	if not chassis.Parent then
		self.loose = true
		return false
	end
	self.s = math.min(self.s + self.speed * math.min(dt, MAX_DT), (self.cum[#self.cum] or 0))
	local at = self:sample(self.s)
	local back = self:sample(self.s - LOOK_BACK)
	local front = self:sample(self.s + LOOK_AHEAD)
	local dir = front - back
	if dir.Magnitude < 0.1 then
		dir = chassis.CFrame.LookVector
	end
	dir = dir.Unit
	local right = dir:Cross(Vector3.yAxis)
	if right.Magnitude > 1e-3 then
		at += right.Unit * self.lateral
	end
	local pos = at + Vector3.new(0, self.ride, 0)
	self:aim(CFrame.lookAt(pos, pos + dir))
	local root = (chassis:FindFirstChild("Root") :: Attachment).WorldPosition
	local off = root - pos
	if off.Y > LIFT then
		local now = os.clock()
		self.liftAt = self.liftAt or now
		if now - (self.liftAt :: number) > LIFT_FOR then
			self:letGo()
			return false
		end
	else
		self.liftAt = nil
	end
	off -= dir * off:Dot(dir) -- (lag along the path is the pull's, not a knock)
	if off.Magnitude > LOOSE then
		local now = os.clock()
		self.offAt = self.offAt or now
		if now - (self.offAt :: number) > LOOSE_FOR then
			self:letGo()
			return false
		end
	else
		self.offAt = nil
	end
	return true
end

-- The car `car` rests on (another car tagged NpcCar or PlayerCar under its Chassis), or nil.
local belowParams = RaycastParams.new()
belowParams.FilterType = Enum.RaycastFilterType.Exclude
function CarDriver.onTopOf(car: Model): Model?
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if not chassis then
		return nil
	end
	belowParams.FilterDescendantsInstances = { car }
	local hit = workspace:Raycast(chassis.Position, Vector3.new(0, -7, 0), belowParams)
	local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	while model and not CollectionService:HasTag(model, "NpcCar") and not CollectionService:HasTag(model, "PlayerCar") do
		model = model:FindFirstAncestorOfClass("Model")
	end
	return if model and model ~= car then model else nil
end

-- Knocked loose (or wrecked): plain physics from now on.
function CarDriver.letGo(self: Driver)
	self.loose = true
	self.align.Enabled = false
	self.turn.Enabled = false
	self.car:SetAttribute("Loose", true)
	self.car:SetAttribute("Driven", nil)
end

-- What stands in the box `range` studs ahead of the car, `width` wide (default the car's own): "player" (a player
-- or a player's car), "car", "person" (any other character), or nil. Also the model it found.
function CarDriver.blocked(self: Driver, range: number, width: number?, side: number?): (string?, Instance?)
	local cf = self.chassis.CFrame
	local size = self.chassis.Size
	local w = width or size.X
	local centre = cf * CFrame.new((side or 0), 0.5, -(size.Z / 2 + range / 2))
	local found: string?, model: Instance? = nil, nil
	for _, part in workspace:GetPartBoundsInBox(centre, Vector3.new(w, 5, range), self.overlap) do
		local m = part:FindFirstAncestorOfClass("Model")
		while m and m.Parent ~= workspace and not m:FindFirstChildOfClass("Humanoid") and not CollectionService:HasTag(m, "PlayerCar") and not CollectionService:HasTag(m, "NpcCar") do
			m = m:FindFirstAncestorOfClass("Model")
		end
		if not m then
			continue
		end
		if CollectionService:HasTag(m, "PlayerCar") or Players:GetPlayerFromCharacter(m) then
			return "player", m
		elseif CollectionService:HasTag(m, "NpcCar") then
			found, model = "car", m
		elseif m:FindFirstChildOfClass("Humanoid") and not found then
			local h = m:FindFirstChildOfClass("Humanoid") :: Humanoid
			if h.Health > 0 and not h.SeatPart then
				found, model = "person", m
			end
		end
	end
	return found, model
end

function CarDriver.destroy(self: Driver)
	if self.hitConn then
		self.hitConn:Disconnect()
	end
	self.align:Destroy()
	self.turn:Destroy()
end

return CarDriver

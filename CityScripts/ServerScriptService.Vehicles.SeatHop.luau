--!strict
-- SeatHop (2026-12-11, developer: "Driving animation looks awkward, take inspo from OBT's driving animation"; picker "The
-- OBT way"): the hop into a car seat and the climb out over the side, after OBT's SeatHop. The rider's client carries
-- the body and plays the clips (Vehicles.Catalog.SEAT_CLIPS CarHop, CarSeat, CarExitR, CarExitL: VehicleClient); the
-- server holds the seat (attribute HopBy) and sits them at HOP s whatever their client did, and on the way out puts
-- them beside the car at EXIT s if their client never carried them. Meanwhile the rider passes through the car (group
-- CarRider: Players' pairs, but off with Car and CarFast). Without all four clips: straight in, and out by a jump, as
-- before (VehicleClient fires Exit only when they are ready).
--   SeatHop.ready()                      all four clips have ids
--   SeatHop.hopIn(player, seat)          the hop in (VehicleService's Drive / Ride prompts, after their checks)
--   Remotes.Exit (client -> server)      the climb out of the seat you sit in
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Vehicles = ReplicatedStorage:WaitForChild("Vehicles")
local Catalog = require(Vehicles:WaitForChild("Catalog"))

local SeatHop = {}
SeatHop.HOP = 0.8 -- s: CarHop's crouch (0.1) and air (0.7)
SeatHop.EXIT = 32 / 30 -- s: CarExit's grip, over the side, landed and standing up
local RIDER = "CarRider"
local SIDE_GAP = 2.5 -- studs from the Chassis' side to where the rider lands

local remotes = Vehicles:WaitForChild("Remotes")
local function remote(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r :: RemoteEvent
end
local HopIn, HopOut, Exit = remote("HopIn"), remote("HopOut"), remote("Exit")

SeatHop.ready = Catalog.hopReady

-- The rider through every car for `t` s: its parts in CarRider (Players' pairs, set each time: groups made later, such
-- as Ragdoll, are covered), then back to the group each had.
local function ghost(character: Model, t: number)
	if not PhysicsService:IsCollisionGroupRegistered(RIDER) then
		PhysicsService:RegisterCollisionGroup(RIDER)
	end
	for _, g in PhysicsService:GetRegisteredCollisionGroups() do
		if g.name ~= RIDER then
			local on = g.name ~= "Car" and g.name ~= "CarFast" and PhysicsService:CollisionGroupsAreCollidable("Players", g.name)
			PhysicsService:CollisionGroupSetCollidable(RIDER, g.name, on)
		end
	end
	local was: { [BasePart]: string } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") and d.CollisionGroup ~= RIDER then
			was[d] = d.CollisionGroup
			d.CollisionGroup = RIDER
		end
	end
	task.delay(t, function()
		for part, g in was do
			if part.Parent and part.CollisionGroup == RIDER then
				part.CollisionGroup = g
			end
		end
	end)
end

function SeatHop.hopIn(player: Player, seat: Seat | VehicleSeat)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (character and humanoid) or humanoid.Health <= 0 or humanoid.SeatPart or seat.Occupant or seat:GetAttribute("HopBy") then
		return
	end
	if not SeatHop.ready() then
		seat:Sit(humanoid)
		return
	end
	seat:SetAttribute("HopBy", player.UserId)
	ghost(character, SeatHop.HOP + 0.3)
	HopIn:FireAllClients(character, seat, SeatHop.HOP)
	task.delay(SeatHop.HOP, function()
		seat:SetAttribute("HopBy", nil)
		if humanoid.Parent and humanoid.Health > 0 and not humanoid.SeatPart and not seat.Occupant and seat:IsDescendantOf(workspace) then
			seat:Sit(humanoid)
		end
	end)
end

-- Out of the seat you sit in, onto the ground on the seat's own side of the car, facing away from it.
function SeatHop.exit(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Parent
	local chassis = car and car:FindFirstChild("Chassis")
	if not (character and humanoid and seat and chassis and chassis:IsA("BasePart")) or not SeatHop.ready() then
		return
	end
	ghost(character, SeatHop.EXIT + 0.2)
	local weld = seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	humanoid.Sit = false
	local rel = chassis.CFrame:PointToObjectSpace(seat.Position)
	local side = if rel.X < 0 then -1 else 1
	local spot = chassis.CFrame * Vector3.new(side * (chassis.Size.X / 2 + SIDE_GAP), 0, rel.Z)
	local away = chassis.CFrame.RightVector * side * Vector3.new(1, 0, 1)
	if away.Magnitude < 0.1 then -- (a car on its side)
		away = Vector3.new(side, 0, 0)
	end
	-- (the spot goes as the car's own, chassis space: a car still rolling carries it on, OBT 2026-11-04)
	local outRel = chassis.CFrame:ToObjectSpace(CFrame.lookAt(spot, spot + away))
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local start = root and root.Position
	HopOut:FireAllClients(character, chassis, outRel, SeatHop.EXIT)
	task.delay(SeatHop.EXIT, function()
		-- placed only if their client never carried them (a body sprinting off is left alone)
		if root and root.Parent and start and chassis.Parent and not humanoid.SeatPart and (root.Position - start).Magnitude < 2 then
			character:PivotTo(chassis.CFrame * outRel + Vector3.new(0, 3, 0))
		end
	end)
end
Exit.OnServerEvent:Connect(SeatHop.exit)

return SeatHop

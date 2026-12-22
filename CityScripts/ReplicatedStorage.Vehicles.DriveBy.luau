--!strict
-- Shooting out of a car (2026-12-22, developer: "I also want this feature where you can use firearm (no melee) by breaking
-- the window and lean you rcharacter from teh side and shoot, (same for your crew too)"; pickers "Driver one-handed, riders
-- all", "Pull gun smashes, aim leans", "On their own in a fight"). The rules and the pose, shared by every side of it:
--   ServerScriptService.Vehicles.DriveByServer   takes the gun out, breaks the window, checks, seats the body for hits;
--                                                 the crew's and the police gunner's lean
--   StarterPlayerScripts.DriveByClient            draws every leaning body on this screen; your own aim, trigger and keys
-- A seat's window is baked on the rig (Art/Cars/bake_windows.luau), in seat space:
--   Window     the door it is on (L, R, RearL, RearR), or Body: a rear quarter pane of a two-door body. None: no shooting.
--   WindowAt   how far out the sill is, how high, how far along; WindowTop how far out the roof's edge is, and how high
-- On a character: tag and attribute CarGun while a gun is out in a car, attribute LeanAim (yaw, pitch in seat space) while
-- they are out of the window. On a car: attribute Broken<key> for each broken window.
local DriveBy = {}
DriveBy.TAG = "CarGun"
DriveBy.LEAN_TIME = 0.32 -- s from the seat to out of the window
DriveBy.HOLD = 0.7 -- s still out after the last shot
DriveBy.SMASH_AT = 11 / 30 -- s into WindowSmash<side>: the elbow lands
DriveBy.ARC, DriveBy.DRIVER_ARC = math.rad(118), math.rad(105) -- either way from straight out of the window
local TURN = math.rad(58) -- of that, what the whole body turns; the waist does the rest
local TILT = math.rad(18)
local UP = 1.74 -- a seated root over the seat (CarEntry.SEAT_UP)

function DriveBy.sideOf(seat: BasePart): number
	local chassis = seat.Parent and seat.Parent:FindFirstChild("Chassis")
	return if chassis and chassis:IsA("BasePart") and chassis.CFrame:PointToObjectSpace(seat.Position).X < 0 then -1 else 1
end

-- The car seat a body sits in, or nil (a bench, a chair).
function DriveBy.seatOf(humanoid: Humanoid?): BasePart?
	local seat = humanoid and humanoid.SeatPart
	local car = seat and seat.Parent
	return if car and car:FindFirstChild("Chassis") and car:FindFirstChild("DriveSeat") then seat :: BasePart else nil
end

function DriveBy.isDriver(seat: BasePart): boolean
	return seat.Name == "DriveSeat"
end

-- The attribute a seat's window sets on its car when it breaks; nil without a window.
function DriveBy.key(seat: BasePart): string?
	local window = seat:GetAttribute("Window")
	if type(window) ~= "string" then
		return nil
	end
	return "Broken" .. (if window == "Body" then "Body" .. (if DriveBy.sideOf(seat) < 0 then "L" else "R") else window)
end

function DriveBy.isMelee(tool: Instance): boolean
	return tool:GetAttribute("meleeHitEffect") ~= nil or tool:GetAttribute("Category") == "Melee"
end
function DriveBy.isGun(tool: Instance): boolean
	return tool:GetAttribute("rateOfFire") ~= nil and not DriveBy.isMelee(tool)
end
-- Fired with one hand at the wheel: every pistol, and the small SMGs (Tool attribute OneHanded).
function DriveBy.oneHanded(tool: Instance): boolean
	return tool:GetAttribute("Category") == "Pistol" or tool:GetAttribute("OneHanded") == true
end

-- May this tool come out in this seat, and if not, why (shown to the player).
function DriveBy.mayUse(tool: Instance, seat: BasePart): (boolean, string?)
	if DriveBy.isMelee(tool) then
		return false, "No melee in a car. Pull a gun."
	elseif not DriveBy.isGun(tool) then
		return true -- (food, a carried item: not a weapon)
	elseif not DriveBy.key(seat) then
		return false, "No window to shoot from in this seat."
	elseif DriveBy.isDriver(seat) and not DriveBy.oneHanded(tool) then
		return false, "One hand on the wheel. Use a pistol or a small SMG."
	end
	return true
end

local function wrap(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

-- A world direction as (yaw, pitch) in the seat's space; yaw 0 along the car, left positive.
function DriveBy.aimOf(seat: BasePart, direction: Vector3): Vector2
	local d = seat.CFrame:VectorToObjectSpace(direction).Unit
	return Vector2.new(math.atan2(-d.X, -d.Z), math.asin(math.clamp(d.Y, -1, 1)))
end
function DriveBy.direction(seat: BasePart, aim: Vector2): Vector3
	return seat.CFrame:VectorToWorldSpace((CFrame.Angles(0, aim.X, 0) * CFrame.Angles(aim.Y, 0, 0)).LookVector)
end

-- How far round from straight out of the window (radians, signed) an aim is.
local function off(seat: BasePart, yaw: number): number
	return wrap(yaw + DriveBy.sideOf(seat) * math.pi / 2)
end
function DriveBy.inArc(seat: BasePart, aim: Vector2, slack: number?): boolean
	return math.abs(off(seat, aim.X)) <= (if DriveBy.isDriver(seat) then DriveBy.DRIVER_ARC else DriveBy.ARC) + (slack or 0)
end
-- The aim, held inside the window's arc.
function DriveBy.clampAim(seat: BasePart, aim: Vector2): Vector2
	local arc = if DriveBy.isDriver(seat) then DriveBy.DRIVER_ARC else DriveBy.ARC
	local straight = -DriveBy.sideOf(seat) * math.pi / 2
	return Vector2.new(wrap(straight + math.clamp(off(seat, aim.X), -arc, arc)), math.clamp(aim.Y, -1.2, 1.2))
end

-- Where a rider's root is (seat space) out of the window: knelt on the seat, hips over the sill, turned toward the aim.
-- The driver's body stays put and only the arm goes out: an IKControl is dropped for a frame whenever a joint of its body
-- is moved, and the gun flickered (developer, 2026-12-22: "The guns were moving like it's glitching").
function DriveBy.rootAt(seat: BasePart, aim: Vector2): CFrame
	local side = DriveBy.sideOf(seat)
	local at = seat:GetAttribute("WindowAt") :: Vector3? or Vector3.new(1.7, 2.2, 0)
	local top = seat:GetAttribute("WindowTop") :: Vector3? or Vector3.new(0.8, 3.8, 0)
	local straight = -side * math.pi / 2
	local yaw = straight + math.clamp(off(seat, aim.X), -TURN, TURN)
	return CFrame.new(side * math.max(at.X - 0.1, top.X + 0.5), at.Y + 0.95, at.Z) * CFrame.Angles(0, 0, -side * TILT)
		* CFrame.Angles(0, yaw, 0)
end

-- The driver's gun hand (seat space): the arm out past the door toward the aim, over the sill. Always stretched: near the
-- shoulder the arm solver has two elbows to pick from, and jumped between them.
function DriveBy.driverHand(seat: BasePart, aim: Vector2): Vector3
	local side = DriveBy.sideOf(seat)
	local at = seat:GetAttribute("WindowAt") :: Vector3? or Vector3.new(1.7, 2.2, 0)
	local shoulder = Vector3.new(side * 1.3, UP + 0.75, -0.07)
	local reach = 1.42 -- (the arm out straight, to the middle of the hand)
	local d = (CFrame.Angles(0, aim.X, 0) * CFrame.Angles(aim.Y, 0, 0)).LookVector
	local across = math.clamp(d.X * side * reach, math.min(at.X + 0.45 - 1.3, reach * 0.8), reach)
	local along = math.sqrt(math.max(reach * reach - across * across, 0)) * math.sign(d.Z) * math.min(1, math.abs(d.Z) * 1.6)
	return Vector3.new(shoulder.X + side * across, math.max(shoulder.Y + d.Y, at.Y + 0.4), shoulder.Z + along)
end

-- The driver's eye out of the window in first person (seat space).
function DriveBy.driverEye(seat: BasePart): Vector3
	local at = seat:GetAttribute("WindowAt") :: Vector3? or Vector3.new(1.7, 2.2, 0)
	local top = seat:GetAttribute("WindowTop") :: Vector3? or Vector3.new(0.8, 3.8, 0)
	return Vector3.new(DriveBy.sideOf(seat) * (at.X + 0.1), at.Y + math.max((top.Y - at.Y) * 0.55, 0.6), -0.1)
end

-- Your own side of it, filled in by DriveByClient (the gun code asks through here):
DriveBy.raise = nil :: (() -> boolean)? -- the trigger in a car: leans out, waits until out; false: not to be fired
DriveBy.ready = nil :: (() -> boolean)? -- out, and the aim inside the arc
DriveBy.shot = nil :: (() -> ())? -- a shot left: stay out a little longer

return DriveBy

--!strict
-- CarEntry (2026-12-21 night, developer: "The animation to enter vehicle is not like OBT, I want a more realistic approach
-- to this. Apply the same for crew (shared animation)" and "Add animation where we can steal cars by pulling out the
-- driver"): the timings of the clips for the realistic way in and out through a door (Vehicles.Catalog.SEAT_CLIPS
-- CarEnter<side>, CarLeave<side>, DoorClose<side>, CarjackL, JackedL; Blender/_skill/CrimeLife/Civilians/
-- car_entry_clips.py) and the path the root follows meanwhile, the clips' own: the player's client carries its body
-- with it (VehicleClient), the server a crew member's (CrewService) and a pulled-out driver's (Carjack).
local CarEntry = {}

CarEntry.ENTER = 45 / 30 -- s: CarEnter (the turn, the inner leg in, the duck, sat down, the outer leg in)
CarEntry.LEAVE = 36 / 30 -- s: CarLeave (the outer leg out, the push up and out, standing)
CarEntry.CLOSE_AT = 12 / 30 -- s into DoorClose: the door swings shut
CarEntry.JACK = 54 / 30 -- s: CarjackL (the yank, the lunge, the heave, the throw, recovered)
CarEntry.JACK_OPEN = 9 / 30 -- s into CarjackL: the door flies open
CarEntry.JACK_GRAB, CarEntry.JACK_LAND = 18 / 30, 44 / 30 -- s: JackedL's driver leaves the seat ... is on the ground
CarEntry.SEAT_UP = 1.74 -- studs from a seat's centre up to a seated root (measured in Play, 2026-12-21)

local TURN = { 1 / 30, 10 / 30 } -- the way in: the turn from facing the car to facing along it
local IN = { 6 / 30, 38 / 30 } -- in from the door onto the seat
local OUT = { 8 / 30, 28 / 30 } -- the way out: up off the seat and out to standing
local DRAG = { CarEntry.JACK_GRAB, CarEntry.JACK_LAND } -- the pulled-out driver: from the seat to the ground

local function span(e: number, w: { number }): number
	local a = math.clamp((e - w[1]) / (w[2] - w[1]), 0, 1)
	return a * a * (3 - 2 * a)
end

-- Where a seated root is in `seat`.
-- (2026-12-22) and in from the door: a blocky body is ARM studs from its middle to an arm's outside, the doors 1.4 to 2.3
-- (the seat's baked SideRoom, Art/Cars/bake_headroom.luau), so the arms stood out through them. The two bodies side by
-- side still clear each other (TORSO: their shoulders just touch in the narrowest car). ARM is the crew's widest, over 6 s
-- of RideIdle: 2.17 (2.02, one still body, let their elbows through the Hatch's doors).
CarEntry.ARM, CarEntry.TORSO = 2.25, 0.85
function CarEntry.inward(seat: BasePart): number
	local room = seat:GetAttribute("SideRoom")
	local chassis = seat.Parent and seat.Parent:FindFirstChild("Chassis")
	if type(room) ~= "number" or not (chassis and chassis:IsA("BasePart")) then
		return 0
	end
	local x = chassis.CFrame:PointToObjectSpace(seat.Position).X
	return -math.sign(x) * math.clamp(CarEntry.ARM - room, 0, math.max(math.abs(x) - CarEntry.TORSO, 0))
end
function CarEntry.seated(seat: BasePart): CFrame
	return seat.CFrame * CFrame.new(CarEntry.inward(seat), CarEntry.SEAT_UP, 0)
end

-- The root `e` s into CarEnter: from `from` (stood at the door, facing the car) to seated in `seat`.
function CarEntry.enter(from: CFrame, seat: BasePart, e: number): CFrame
	local goal = CarEntry.seated(seat)
	return CFrame.new(from.Position:Lerp(goal.Position, span(e, IN))) * from.Rotation:Lerp(goal.Rotation, span(e, TURN))
end

-- The root `e` s into CarLeave: from `from` (seated) to `land` (standing outside, facing along the car), a little up
-- over the sill on the way.
function CarEntry.leave(from: CFrame, land: CFrame, e: number): CFrame
	local a = span(e, OUT)
	local at = from.Position:Lerp(land.Position, a) + Vector3.new(0, 1.2 * a * (1 - a), 0)
	return CFrame.new(at) * from.Rotation:Lerp(land.Rotation, a)
end

-- The pulled-out driver's root `e` s into JackedL: from `from` (seated) to `land` (on the ground outside, facing the
-- car: it falls on its back away from it), up over the sill on the way.
function CarEntry.drag(from: CFrame, land: CFrame, e: number): CFrame
	local a = span(e, DRAG)
	local at = from.Position:Lerp(land.Position, a) + Vector3.new(0, 2 * a * (1 - a), 0)
	return CFrame.new(at) * from.Rotation:Lerp(land.Rotation, math.min(1, a * 1.6))
end

-- The landing spots outside a car's door on `side` ("L" / "R"; chassis space, the ground under it left to the caller):
-- `out` where one stands after getting out of a seat `seatZ` along the car (facing along it), `thrown` where a
-- pulled-out driver lands (outward and forward of the door, facing the car).
CarEntry.STAND_OUT = 1.9 -- studs from the Chassis' side (SeatHop's door stand)
function CarEntry.out(chassis: BasePart, side: string, seatZ: number): CFrame
	local s = if side == "L" then -1 else 1
	return CFrame.new(s * (chassis.Size.X / 2 + CarEntry.STAND_OUT), 0, seatZ)
end
function CarEntry.thrown(chassis: BasePart, side: string, doorZ: number): CFrame
	local s = if side == "L" then -1 else 1
	local at = Vector3.new(s * (chassis.Size.X / 2 + CarEntry.STAND_OUT + 2.6), 0, doorZ - 2.2)
	return CFrame.lookAt(at, at - Vector3.new(s, 0, 0))
end

return CarEntry

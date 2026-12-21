-- Front doors (2026-12-19, picker "Cut real front doors that swing"; Art/Cars/add_doors.luau, Vehicles.SeatHop,
-- VehicleClient): every car rig has DoorL and DoorR on Motor6D DoorHinge<side> from its Body, opening outward (the
-- swing VehicleClient gives a door takes its rear edge away from the car), and SeatHop finds the driver's door for the
-- DriveSeat and none for a rear seat.
return function(t)
	local expect = t.expect
	local Vehicles = game:GetService("ReplicatedStorage").Vehicles
	local SeatHop = require(game:GetService("ServerScriptService").Vehicles.SeatHop)

	-- (2026-12-21 night, picker "Cut rear doors too") the four-door bodies with room hang DoorRearL / DoorRearR too
	local REAR = { Cruiser = true, Wagon = true, Pickup = true, Cab = true, PoliceCruiser = true, PoliceSUV = true,
		Limo = true, CrewVan = true, PoliceUnmarked = true, Luxury = true }

	t.test("every car has two front doors on hinges, opening outward (and the rear doors where they fit)", function()
		for _, car in Vehicles.Cars:GetChildren() do
			local body = car:FindFirstChild("Body")
			local chassis = car:FindFirstChild("Chassis") :: BasePart
			local sides = if REAR[car.Name] then { "L", "R", "RearL", "RearR" } else { "L", "R" }
			for _, side in sides do
				local door = car:FindFirstChild("Door" .. side) :: BasePart?
				local motor = door and door:FindFirstChild("DoorHinge" .. side) :: Motor6D?
				expect.truthy(door ~= nil and motor ~= nil)
				expect.truthy(motor.Part0 == body and motor.Part1 == door)
				-- the door's middle in the chassis' frame, shut and swung open (VehicleClient: 65 degrees out); its own axes
				-- are the mesh's, not the car's, so the middle (always behind the hinge) is what is measured
				local s = if string.sub(side, -1) == "L" then -1 else 1
				local function outX(angle: number): number
					local cf = body.CFrame * motor.C0 * CFrame.Angles(0, math.rad(angle), 0) * motor.C1:Inverse()
					return chassis.CFrame:PointToObjectSpace(cf.Position).X * s
				end
				expect.truthy(outX(s * 65) > outX(0) + 0.5)
			end
			expect.equal(car:GetAttribute("Doors"), table.concat(sides, ","))
		end
	end)

	t.test("the driver's seat opens the left door; a rear seat its rear door, or none", function()
		for _, car in Vehicles.Cars:GetChildren() do
			local _, side = SeatHop.doorFor(car.DriveSeat)
			expect.equal(side, "L")
			local rear = car:FindFirstChild("Passenger2") :: BasePart?
			local chassis = car.Chassis
			local behind = rear and chassis.CFrame:PointToObjectSpace(rear.Position).Z
				- chassis.CFrame:PointToObjectSpace(car.DriveSeat.Position).Z
			if rear and behind and behind > 2.5 then -- (a truck's second passenger sits in the cab, beside a door)
				local _, rearSide = SeatHop.doorFor(rear)
				expect.equal(rearSide, if REAR[car.Name] then "RearL" else nil)
				local right = car:FindFirstChild("Passenger3") :: BasePart?
				if right and REAR[car.Name] then
					local _, rightSide = SeatHop.doorFor(right)
					expect.equal(rightSide, "RearR")
				end
			end
		end
	end)

	t.test("the way in (2026-12-22): a 2-door body's back seat goes through the front door on its side; a van's back, none", function()
		local cars = Vehicles.Cars
		local _, side, door, via = SeatHop.wayIn(cars.Hatch.Passenger2)
		expect.equal(side, "L")
		expect.equal(door, cars.Hatch.DoorL)
		expect.equal(via, true)
		_, side, _, via = SeatHop.wayIn(cars.Offroad.Passenger3)
		expect.equal(side, "R")
		expect.equal(via, true)
		_, side, _, via = SeatHop.wayIn(cars.Coupe.Passenger2) -- (its long front door reaches the back seat: its own)
		expect.equal(side, "L")
		expect.equal(via, false)
		_, side, _, via = SeatHop.wayIn(cars.Cruiser.Passenger2) -- (its own rear door)
		expect.equal(side, "RearL")
		expect.equal(via, false)
		for _, name in { "SWAT", "Armored", "Ambulance" } do
			local car = cars[name]
			expect.equal((SeatHop.wayIn(car.Passenger2)), nil)
		end
		-- the landing: behind the front door's stand spot for a back seat, beside the seat for its own door
		local hatch = cars.Hatch
		local out = SeatHop.outAt(hatch.Chassis, hatch.Passenger2, hatch.DoorL, "L", true)
		local stand = SeatHop.standAt(hatch.Chassis, hatch.DoorL, "L")
		expect.truthy(math.abs(out.Position.Z - (stand.Position.Z + 1.5)) < 0.01)
		expect.truthy(out.Position.X < 0)
	end)
end

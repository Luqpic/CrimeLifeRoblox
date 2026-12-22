-- Tests for shooting out of a car and the cabin fit (2026-12-22): Vehicles.DriveBy's rules on the real weapons and the
-- real rigs, RiderFit.plan, CarEntry.inward on every baked seat.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerStorage = game:GetService("ServerStorage")
	local DriveBy = require(ReplicatedStorage.Vehicles.DriveBy)
	local CarEntry = require(ReplicatedStorage.Vehicles.CarEntry)
	local RiderFit = require(game:GetService("ServerScriptService").Vehicles.RiderFit)
	local expect = t.expect
	local cars = ReplicatedStorage.Vehicles.Cars
	local hatch = cars.Hatch
	local weapons = ServerStorage.Weapons

	t.test("melee stays out of every seat; the driver only one-handed guns; riders any gun", function()
		for _, seat in { hatch.DriveSeat, hatch.Passenger1, hatch.Passenger2 } do
			expect.falsy((DriveBy.mayUse(weapons["Baseball Bat"], seat)))
			expect.truthy((DriveBy.mayUse(weapons["Glock 17"], seat)))
			expect.truthy((DriveBy.mayUse(weapons["MAC-10"], seat)))
			expect.equal((DriveBy.mayUse(weapons["AK47"], seat)), seat ~= hatch.DriveSeat)
			expect.equal((DriveBy.mayUse(weapons["RPG"], seat)), seat ~= hatch.DriveSeat)
		end
	end)
	t.test("a seat with no window: no gun", function()
		expect.falsy((DriveBy.mayUse(weapons["Glock 17"], cars.Coupe.Passenger2)))
	end)
	t.test("every driver and front rider has a window on their own side (not the trucks' middle seat)", function()
		for _, car in cars:GetChildren() do
			for _, name in { "DriveSeat", "Passenger1" } do
				local seat = car:FindFirstChild(name)
				if seat and math.abs(car.Chassis.CFrame:PointToObjectSpace(seat.Position).X) > 0.5 then
					expect.truthy(DriveBy.key(seat) ~= nil)
					expect.equal(DriveBy.sideOf(seat), if name == "DriveSeat" then -1 else 1)
				end
			end
		end
	end)
	t.test("the arc: out of the window yes, through the car no; clampAim holds an aim inside it", function()
		for _, seat in { hatch.DriveSeat, hatch.Passenger1 } do
			local side = DriveBy.sideOf(seat)
			local out = DriveBy.aimOf(seat, seat.CFrame.RightVector * side)
			local through = DriveBy.aimOf(seat, seat.CFrame.RightVector * -side)
			expect.truthy(DriveBy.inArc(seat, out))
			expect.truthy(DriveBy.inArc(seat, DriveBy.aimOf(seat, seat.CFrame.LookVector)))
			expect.falsy(DriveBy.inArc(seat, through))
			expect.truthy(DriveBy.inArc(seat, DriveBy.clampAim(seat, through), 1e-3))
			expect.near((DriveBy.direction(seat, out) - seat.CFrame.RightVector * side).Magnitude, 0, 1e-3)
		end
	end)
	t.test("a rider leans out past the sill, higher than sat, on their own side", function()
		for _, car in cars:GetChildren() do
			for _, name in { "Passenger1", "Passenger2", "Passenger3" } do
				local seat = car:FindFirstChild(name)
				if seat and DriveBy.key(seat) then
					local side = DriveBy.sideOf(seat)
					local at = DriveBy.rootAt(seat, Vector2.new(-side * math.pi / 2, 0)).Position
					expect.truthy(at.X * side > 1)
					expect.truthy(at.Y > CarEntry.SEAT_UP)
				end
			end
		end
	end)
	t.test("cabin fit: a high roof changes nothing, a low one slouches first, then the hat, the shrink last and never below 85%", function()
		local w, allowed, scale = RiderFit.plan(5, 3.1, { 0.4 }, 1)
		expect.near(w, 0, 1e-9)
		expect.equal(scale, 1)
		w, allowed, scale = RiderFit.plan(3.2, 3.1, { 0.1 }, 1)
		expect.truthy(w > 0 and w < 1 and scale == 1 and allowed == math.huge)
		w, allowed, scale = RiderFit.plan(2.9, 3.1, { 1.2 }, 1)
		expect.truthy(allowed < 1.2 and scale == 1) -- (the tall hat comes off)
		w, allowed, scale = RiderFit.plan(1, 3.1, { 1.2 }, 1)
		expect.equal(w, 1)
		expect.near(scale, RiderFit.MIN_SCALE, 1e-9)
	end)
	t.test("nobody's arms (2.17 out, the crew's) go through a door", function()
		for _, car in cars:GetChildren() do
			for _, seat in car:GetChildren() do
				local room = seat:GetAttribute("SideRoom")
				if room then
					expect.truthy(2.17 - math.abs(CarEntry.inward(seat)) <= room + 0.005)
				end
			end
		end
	end)
end

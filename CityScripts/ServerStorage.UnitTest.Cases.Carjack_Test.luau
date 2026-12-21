-- The realistic way in and out and the carjack (2026-12-21 night; Vehicles.CarEntry, Vehicles.SeatHop,
-- Vehicles.Carjack): the root's paths start and end where the clips do, and a car may be stolen only by a player on foot
-- at its driver's door while it stands about still, and only once.
return function(t)
	local expect = t.expect
	local Players = game:GetService("Players")
	local CollectionService = game:GetService("CollectionService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Vehicles = ReplicatedStorage.Vehicles
	local CarEntry = require(Vehicles.CarEntry)
	local SeatHop = require(game:GetService("ServerScriptService").Vehicles.SeatHop)
	local Carjack = require(game:GetService("ServerScriptService").Vehicles.Carjack)

	local function near(a: Vector3, b: Vector3): boolean
		return (a - b).Magnitude < 0.01
	end

	t.test("the way in ends seated, the way out stood at the landing, the pulled driver on the ground", function()
		local car = Vehicles.Cars.Cruiser
		local seat = car.DriveSeat
		local chassis = car.Chassis
		local _, side, door = SeatHop.doorFor(seat)
		local from = chassis.CFrame * SeatHop.standAt(chassis, door, side)
		expect.truthy(near(CarEntry.enter(from, seat, 0).Position, from.Position))
		local sat = CarEntry.enter(from, seat, CarEntry.ENTER)
		expect.truthy(near(sat.Position, CarEntry.seated(seat).Position))
		expect.truthy(sat.LookVector:Dot(seat.CFrame.LookVector) > 0.999) -- (turned along the car)
		local land = chassis.CFrame * CarEntry.out(chassis, "L", 0)
		expect.truthy(near(CarEntry.leave(sat, land, CarEntry.LEAVE).Position, land.Position))
		expect.truthy(near(CarEntry.leave(sat, land, 0).Position, sat.Position))
		expect.truthy(land.LookVector:Dot(chassis.CFrame.LookVector) > 0.999) -- (out facing along the car)
		local thrown = chassis.CFrame * CarEntry.thrown(chassis, "L", 0)
		expect.truthy(near(CarEntry.drag(sat, thrown, CarEntry.JACK_LAND).Position, thrown.Position))
		expect.truthy(chassis.CFrame:PointToObjectSpace(thrown.Position).X < -chassis.Size.X / 2 - 2) -- (outside the door)
	end)

	t.test("a car is stolen only standing still, at its driver's door, by someone on foot, once", function()
		local player = Players:GetPlayers()[1]
		local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not (root and humanoid) or humanoid.SeatPart then
			return -- (needs a player on foot: run in Play)
		end
		local car = Vehicles.Cars.Wagon:Clone()
		car.Name = "CarjackTestCar"
		car:PivotTo(CFrame.new(root.Position + Vector3.new(0, 200, 0)))
		car.Chassis.Anchored = true
		car.Parent = workspace
		local back = root.CFrame
		local ok, err = pcall(function()
			expect.equal(select(2, Carjack.canJack(player, car)), "car") -- (not an NPC car)
			CollectionService:AddTag(car, "NpcCar")
			local chassis = car.Chassis
			local _, side, door = SeatHop.doorFor(car.DriveSeat)
			local stand = chassis.CFrame * SeatHop.standAt(chassis, door, side)
			player.Character:PivotTo(stand)
			expect.equal(Carjack.canJack(player, car), true)
			player.Character:PivotTo(stand + chassis.CFrame.RightVector * 14)
			expect.equal(select(2, Carjack.canJack(player, car)), "far")
			player.Character:PivotTo(stand)
			car:SetAttribute("Stolen", 1)
			expect.equal(select(2, Carjack.canJack(player, car)), "car") -- (once)
			car:SetAttribute("Stolen", nil)
			car.DriveSeat:SetAttribute("HopBy", 1)
			expect.equal(select(2, Carjack.canJack(player, car)), "car") -- (someone getting in)
		end)
		player.Character:PivotTo(back)
		car:Destroy()
		if not ok then
			error(err, 0)
		end
	end)
end

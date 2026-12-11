-- Tests for ReplicatedStorage.Vehicles.Placement.carGroup (2026-12-11): a slow or parked car is never solid round a
-- person inside its Chassis box (developer: "when I get run over by a car and I am underneath it, I get stuck").
return function(t)
	local Placement = require(game:GetService("ReplicatedStorage").Vehicles.Placement)
	local expect = t.expect

	local function part(name: string, size: Vector3, at: Vector3, parent: Instance): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Anchored = name, size, CFrame.new(at), true
		p.Parent = parent
		return p
	end

	t.test("slow car: Car when empty, CarFast while a living person is in its box, Car again once they leave", function()
		local at = Vector3.new(6000, 600, 6000) -- far off the map
		local car = Instance.new("Model")
		car.Name = "CarGroupTestCar"
		local chassis = part("Chassis", Vector3.new(6, 1.8, 15), at, car)
		car.Parent = workspace
		local body = Instance.new("Model")
		body.Name = "CarGroupTestBody"
		local torso = part("Torso", Vector3.new(2, 2, 1), at + Vector3.new(0, 0.5, 2), body)
		local hum = Instance.new("Humanoid")
		hum.Parent = body
		local ok, err = pcall(function()
			expect.equal(Placement.carGroup(chassis, 0), "Car") -- (nobody yet: no body in the workspace)
			body.Parent = workspace
			expect.equal(Placement.carGroup(chassis, 0.1), "Car") -- (looked at every INSIDE_EVERY s: not yet)
			expect.equal(Placement.carGroup(chassis, 1), "CarFast")
			hum.Health = 0
			expect.equal(Placement.carGroup(chassis, 2), "Car") -- (a dead body does not keep it open)
			hum.Health = 100
			torso.CFrame = CFrame.new(at + Vector3.new(20, 0, 0))
			expect.equal(Placement.carGroup(chassis, 3), "Car")
		end)
		car:Destroy()
		body:Destroy()
		if not ok then
			error(err, 0)
		end
	end)
end

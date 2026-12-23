-- Tests for ServerScriptService.Vehicles.CarHealth's NPC rule and blasts (2026-12-21 night; developer: "Grneades or shots
-- from criminals doens7 Taffect vehicles which should"): an NPC's gun or blast hurts traffic and police cars too, never
-- its own boss's car; CarHealth.near (a grenade's car blast) hurts each car in reach once, less at the rim.
return function(t)
	local CollectionService = game:GetService("CollectionService")
	local CarHealth = require(game:GetService("ServerScriptService").Vehicles.CarHealth) :: any
	local expect = t.expect

	local function car(at: Vector3, tag: string): Model
		local m = Instance.new("Model")
		m.Name = "CarDamageTestCar"
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Anchored = "Chassis", Vector3.new(6, 2, 14), CFrame.new(at), true
		p.Parent = m
		m:SetAttribute("MaxHealth", 100)
		m:SetAttribute("Health", 100)
		CollectionService:AddTag(m, tag)
		m.Parent = workspace
		return m
	end

	local function npc(): Model
		local m = Instance.new("Model")
		m.Name = "CarDamageTestThug"
		Instance.new("Humanoid").Parent = m
		return m
	end

	t.test("an NPC may hurt a traffic car and a stranger's car, never its own boss's", function()
		local traffic = car(Vector3.new(6100, 600, 6000), "NpcCar")
		local owned = car(Vector3.new(6150, 600, 6000), "PlayerCar")
		owned:SetAttribute("Owner", 1234)
		local thug = npc()
		local ok, err = pcall(function()
			expect.truthy(CarHealth.mayHurt(thug, traffic))
			expect.truthy(CarHealth.mayHurt(thug, owned))
			thug:SetAttribute("CrewOwner", 1234)
			expect.falsy(CarHealth.mayHurt(thug, owned))
			expect.truthy(CarHealth.mayHurt(thug, traffic))
			traffic:SetAttribute("Wrecked", true)
			expect.falsy(CarHealth.mayHurt(thug, traffic))
		end)
		traffic:Destroy()
		owned:Destroy()
		thug:Destroy()
		if not ok then
			error(err, 0)
		end
	end)

	t.test("a blast hurts each car in reach once, the near one more, and none out of reach", function()
		local at = Vector3.new(6000, 600, 6200)
		local near = car(at + Vector3.new(4, 0, 0), "NpcCar")
		local rim = car(at + Vector3.new(11, 0, 0), "NpcCar")
		local far = car(at + Vector3.new(60, 0, 0), "NpcCar")
		local thug = npc()
		local ok, err = pcall(function()
			local n = CarHealth.near(at, 13, thug, 50, 0.4)
			expect.equal(n, 2)
			local a, b = near:GetAttribute("Health"), rim:GetAttribute("Health")
			expect.truthy(a < 100 and b < 100 and a < b)
			expect.equal(far:GetAttribute("Health"), 100)
		end)
		near:Destroy()
		rim:Destroy()
		far:Destroy()
		thug:Destroy()
		if not ok then
			error(err, 0)
		end
	end)

	t.test("an owned car has three times its body's health, any other its own (2026-12-22 evening)", function()
		local Catalog = require(game:GetService("ReplicatedStorage").Vehicles.Catalog) :: any
		expect.equal(Catalog.OWNED_HEALTH, 3)
		local own, tough = car(Vector3.new(6100, 600, 6000), "PlayerCar"), car(Vector3.new(6200, 600, 6000), "PlayerCar")
		tough:SetAttribute("BaseHealth", 200)
		CarHealth.setup(own)
		local plain = own:GetAttribute("MaxHealth")
		CarHealth.setup(own, Catalog.OWNED_HEALTH)
		CarHealth.setup(tough, Catalog.OWNED_HEALTH)
		local max, health, toughMax = own:GetAttribute("MaxHealth"), own:GetAttribute("Health"), tough:GetAttribute("MaxHealth")
		own:Destroy()
		tough:Destroy()
		expect.equal(plain, Catalog.CAR_HEALTH)
		expect.equal(max, 3 * Catalog.CAR_HEALTH)
		expect.equal(health, max)
		expect.equal(toughMax, 600)
	end)

	t.test("every car knows where its boost strips start on the paint (Art/Cars/bake_strips.luau)", function()
		for _, rig in game:GetService("ReplicatedStorage").Vehicles.Cars:GetChildren() do
			local chassis = rig:FindFirstChild("Chassis")
			for _, name in { "StripDoor", "StripTail" } do
				local at = rig:GetAttribute(name)
				if not (chassis and typeof(at) == "Vector3" and math.abs(at.X) < chassis.Size.X and math.abs(at.Z) < chassis.Size.Z) then
					error(`{rig.Name} {name} {at}`, 0)
				end
			end
		end
	end)
end

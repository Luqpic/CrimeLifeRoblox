local TestRunner = require(game.ReplicatedStorage.HeistShared.TestRunner)

return function()
	local Zone = TestRunner.freshRequire(game.ServerScriptService.Heist.Components.Zone)
	local ZoneService = TestRunner.freshRequire(game.ServerScriptService.Heist.Services.ZoneService)
	local Config = TestRunner.freshRequire(game.ReplicatedStorage.HeistShared.Config)
	local suite = TestRunner.new("Zone")

	-- Occupancy is driven by a table the test mutates, standing in for a real
	-- GetPartsInPart sweep.
	local function makeWorld()
		local occupancy = {}
		local function tempZone(role)
			local part = Instance.new("Part")
			part.Anchored = true
			part.CanCollide = false
			part.Transparency = 1
			part.Size = Vector3.new(20, 20, 20)
			part:SetAttribute("ZoneRole", role)
			part.Parent = workspace
			occupancy[part] = {}
			return part
		end
		local function query(part) return occupancy[part] or {} end
		return occupancy, tempZone, query
	end

	local function service(roles)
		local occupancy, tempZone, query = makeWorld()
		local zones, parts = {}, {}
		for _, role in ipairs(roles) do
			local part = tempZone(role)
			table.insert(parts, part)
			table.insert(zones, Zone.new(part, { config = Config, queryOccupants = query }))
		end
		local svc = ZoneService.new({ zones = zones, queryOccupants = query })
		return svc, occupancy, parts
	end

	suite:test("a zone reads its role from its attribute", function(expect)
		local svc, occupancy, parts = service({ "Vault" })
		expect.equal(#svc:GetOccupants("Vault"), 0, "starts empty")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	-- The real sweep (no queryOccupants injected; every other test here injects it). History: an Exclude filter
	-- walked every wall inside a building-sized volume in Luau (~835 ms/s, 2026-09), then an Include filter of
	-- characters still made the engine visit them (0.94 ms per zone per sweep, 2026-12-02). Since 2026-12-02 it is
	-- box math on each character's root, so the geometry inside the volume is never looked at: a far zone holds
	-- nobody, and when a character exists a zone round its root holds it (rotated too). Cleanup before assertions.
	suite:test("the real occupancy sweep is the box round each character's root", function(expect)
		local function zoneAt(cframe: CFrame): (any, BasePart)
			local zonePart = Instance.new("Part")
			zonePart.Anchored = true
			zonePart.CanCollide = false
			zonePart.Transparency = 1
			zonePart.Size = Vector3.new(80, 40, 80)
			zonePart.CFrame = cframe
			zonePart:SetAttribute("ZoneRole", "Vault")
			zonePart.Parent = workspace
			return Zone.new(zonePart, { config = Config }), zonePart
		end

		local far, farPart = zoneAt(CFrame.new(0, 5000, 0)) -- clear of the real map
		local farOccupants = far:GetOccupants()
		farPart:Destroy()

		local root
		for _, player in ipairs(game:GetService("Players"):GetPlayers()) do
			root = root or (player.Character and player.Character:FindFirstChild("HumanoidRootPart"))
		end
		local aroundCount = -1
		if root then
			local around, aroundPart = zoneAt(CFrame.new(root.Position + Vector3.new(15, 0, -15)) * CFrame.Angles(0, math.rad(35), 0))
			aroundCount = #around:GetOccupants()
			aroundPart:Destroy()
		end

		expect.equal(#farOccupants, 0, "nobody stands in a zone 5,000 studs up")
		if root then
			expect.truthy(aroundCount >= 1, "a rotated zone holding a character's root lists that player")
		end
	end)

	suite:test("entering fires Entered exactly once", function(expect)
		local svc, occupancy, parts = service({ "Vault" })
		local entered = {}
		svc.Entered:Connect(function(role, player) table.insert(entered, role .. ":" .. player) end)
		occupancy[parts[1]] = { "p1" }
		svc:Update()
		svc:Update()
		svc:Update()
		expect.equal(#entered, 1, "one Entered despite three sweeps")
		expect.equal(entered[1], "Vault:p1", "role and player")
		expect.truthy(svc:IsInside("Vault", "p1"), "occupancy tracked")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	suite:test("leaving fires Exited exactly once", function(expect)
		local svc, occupancy, parts = service({ "Vault" })
		local exited = {}
		svc.Exited:Connect(function(role, player) table.insert(exited, player) end)
		occupancy[parts[1]] = { "p1" }
		svc:Update()
		occupancy[parts[1]] = {}
		svc:Update()
		svc:Update()
		expect.equal(#exited, 1, "one Exited")
		expect.falsy(svc:IsInside("Vault", "p1"), "no longer inside")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	-- Regression for the duffel-display bug: a handler reacting to Exited by
	-- calling IsInside must see the NEW (departed) state, not the stale
	-- pre-exit snapshot -- otherwise a corrective push (e.g. HeistServer's
	-- pushDuffel) recomputes the wrong rate and the client extrapolates
	-- forever with no future correction ever coming.
	suite:test("IsInside reflects the new state synchronously during Exited", function(expect)
		local svc, occupancy, parts = service({ "Vault" })
		occupancy[parts[1]] = { "p1" }
		svc:Update()
		local sawDuringExit = "not fired"
		svc.Exited:Connect(function(role, player)
			if role == "Vault" and player == "p1" then
				sawDuringExit = svc:IsInside("Vault", "p1")
			end
		end)
		occupancy[parts[1]] = {}
		svc:Update()
		expect.equal(sawDuringExit, false, "IsInside must already report false while Exited handlers run")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	suite:test("IsInside reflects the new state synchronously during Entered", function(expect)
		local svc, occupancy, parts = service({ "Vault" })
		local sawDuringEnter = "not fired"
		svc.Entered:Connect(function(role, player)
			if role == "Vault" and player == "p1" then
				sawDuringEnter = svc:IsInside("Vault", "p1")
			end
		end)
		occupancy[parts[1]] = { "p1" }
		svc:Update()
		expect.equal(sawDuringEnter, true, "IsInside must already report true while Entered handlers run")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	suite:test("zones with different roles are tracked independently", function(expect)
		local svc, occupancy, parts = service({ "Vault", "Claim" })
		occupancy[parts[1]] = { "p1" }
		occupancy[parts[2]] = { "p2" }
		svc:Update()
		expect.truthy(svc:IsInside("Vault", "p1"), "p1 in vault")
		expect.falsy(svc:IsInside("Vault", "p2"), "p2 not in vault")
		expect.truthy(svc:IsInside("Claim", "p2"), "p2 in claim")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	suite:test("several players can occupy one zone", function(expect)
		local svc, occupancy, parts = service({ "Vault" })
		occupancy[parts[1]] = { "p1", "p2", "p3" }
		svc:Update()
		expect.equal(#svc:GetOccupants("Vault"), 3, "three occupants")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	suite:test("a player moving between zones fires both transitions", function(expect)
		local svc, occupancy, parts = service({ "Vault", "Claim" })
		local events = {}
		svc.Entered:Connect(function(role, player) table.insert(events, "in:" .. role) end)
		svc.Exited:Connect(function(role, player) table.insert(events, "out:" .. role) end)
		occupancy[parts[1]] = { "p1" }
		svc:Update()
		occupancy[parts[1]] = {}
		occupancy[parts[2]] = { "p1" }
		svc:Update()
		expect.equal(events[1], "in:Vault", "entered vault")
		expect.truthy(table.find(events, "out:Vault") ~= nil, "left vault")
		expect.truthy(table.find(events, "in:Claim") ~= nil, "entered claim")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	suite:test("a throwing query does not break the sweep", function(expect)
		local occupancy, tempZone, query = makeWorld()
		local goodPart = tempZone("Vault")
		occupancy[goodPart] = { "p1" }
		local badZone = { role = "Broken", GetOccupants = function() error("query failed") end,
			Seal = function() end, Rearm = function() end }
		local goodZone = Zone.new(goodPart, { config = Config, queryOccupants = query })
		local svc = ZoneService.new({ zones = { badZone, goodZone }, queryOccupants = query })
		svc:Update()
		expect.truthy(svc:IsInside("Vault", "p1"), "healthy zone still swept")
		goodPart:Destroy()
	end)

	suite:test("GetOccupants returns a copy, not the live table", function(expect)
		local svc, occupancy, parts = service({ "Vault" })
		occupancy[parts[1]] = { "p1" }
		svc:Update()
		local list = svc:GetOccupants("Vault")
		table.insert(list, "intruder")
		expect.equal(#svc:GetOccupants("Vault"), 1, "internal state untouched")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	-- Multiple zones sharing one role (spec addendum, 2026-09-11): BankVaultZone
	-- spans several volumes -- occupancy for that role must be the UNION of
	-- every zone sharing it, not whichever zone happens to be processed LAST
	-- in the sweep stomping the others' results.
	local function multiRoleService(role, count)
		local occupancy, tempZone, query = makeWorld()
		local zones, parts = {}, {}
		for _ = 1, count do
			local part = tempZone(role)
			table.insert(parts, part)
			table.insert(zones, Zone.new(part, { config = Config, queryOccupants = query }))
		end
		local svc = ZoneService.new({ zones = zones, queryOccupants = query })
		return svc, occupancy, parts
	end

	suite:test("occupancy for a shared role is the union across every zone that carries it", function(expect)
		local svc, occupancy, parts = multiRoleService("BankVaultZone", 3)
		occupancy[parts[1]] = { "p1" }
		occupancy[parts[2]] = { "p2" }
		occupancy[parts[3]] = {}
		svc:Update()
		expect.truthy(svc:IsInside("BankVaultZone", "p1"), "p1, present in volume 1")
		expect.truthy(svc:IsInside("BankVaultZone", "p2"), "p2, present in volume 2")
		expect.equal(#svc:GetOccupants("BankVaultZone"), 2, "both counted, not overwritten by the empty third volume")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	suite:test("a player leaving ALL volumes of a shared role fires exactly one Exited", function(expect)
		local svc, occupancy, parts = multiRoleService("BankVaultZone", 2)
		occupancy[parts[1]] = { "p1" }
		svc:Update()
		expect.truthy(svc:IsInside("BankVaultZone", "p1"), "inside via volume 1")

		local exited = {}
		svc.Exited:Connect(function(role, player) table.insert(exited, player) end)
		occupancy[parts[1]] = {}
		svc:Update()
		expect.equal(#exited, 1, "one Exited once truly outside every volume")
		expect.falsy(svc:IsInside("BankVaultZone", "p1"), "no longer inside")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	suite:test("moving from one shared-role volume to another does not fire spurious Entered/Exited", function(expect)
		local svc, occupancy, parts = multiRoleService("BankVaultZone", 2)
		occupancy[parts[1]] = { "p1" }
		svc:Update()
		local events = {}
		svc.Entered:Connect(function(role, player) table.insert(events, "in") end)
		svc.Exited:Connect(function(role, player) table.insert(events, "out") end)

		-- p1 walks from volume 1 into volume 2 -- still inside the SAME role the
		-- whole time, just via a different physical part.
		occupancy[parts[1]] = {}
		occupancy[parts[2]] = { "p1" }
		svc:Update()

		expect.equal(#events, 0, "no Entered/Exited fired -- still continuously inside the shared role")
		expect.truthy(svc:IsInside("BankVaultZone", "p1"), "still inside")
		for _, p in ipairs(parts) do p:Destroy() end
	end)

	suite:test("one failing volume of a shared role does not lose occupants from the others", function(expect)
		local occupancy, tempZone, query = makeWorld()
		local goodPart = tempZone("BankVaultZone")
		occupancy[goodPart] = { "p1" }
		local brokenZone = { role = "BankVaultZone", GetOccupants = function() error("query failed") end,
			Seal = function() end, Rearm = function() end }
		local goodZone = Zone.new(goodPart, { config = Config, queryOccupants = query })
		local svc = ZoneService.new({ zones = { brokenZone, goodZone }, queryOccupants = query })
		svc:Update()
		expect.truthy(svc:IsInside("BankVaultZone", "p1"), "the healthy volume's occupant still counted")
		goodPart:Destroy()
	end)

	return suite:run()
end

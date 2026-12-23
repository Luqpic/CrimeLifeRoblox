-- HeistPolice (heist police and Bank guards, 2026-11-20): the wave schedule of the Bank, its vault and NewsStation,
-- the caps, the waves into the building, the target filter, the steering, Seal and the squad hold.
local TestRunner = require(game.ReplicatedStorage.HeistShared.TestRunner)

return function()
	local HeistPolice = TestRunner.freshRequire(game.ServerScriptService.Heist.Services.HeistPolice)
	local BankInstance = TestRunner.freshRequire(game.ServerScriptService.Heist.BankInstance)
	local BankConfig = require(game.ReplicatedStorage.HeistShared.Config)
	local NewsConfig = require(game.ReplicatedStorage.NewsStationShared.Config)
	local SCATTER = require(game.ReplicatedStorage.Wanted.Constants).HEIST_POLICE_SCATTER
	local suite = TestRunner.new("HeistPolice")

	-- Officers alive `elapsed` seconds into `plan` when none die and the police room never binds.
	local function aliveAt(plan, elapsed)
		local alive = 0
		for index = 1, HeistPolice.wavesDue(plan, elapsed) do
			alive += HeistPolice.waveSize(plan, index, alive, math.huge)
		end
		return alive
	end

	local function expectRows(expect, plan, rows)
		for _, row in ipairs(rows) do
			expect.equal(aliveAt(plan, row[1]), row[2], string.format("alive at %d s", row[1]))
		end
	end

	suite:test("Bank: 0 police at 1:59, 3 at 2:00, 5 at 3:30, 7 at 5:00, 8 at 6:30 and never more", function(expect)
		local plan = BankConfig.HeistPolice
		expect.equal(plan.template, "Police", "plain police from the start")
		expectRows(expect, plan, { { 0, 0 }, { 119, 0 }, { 120, 3 }, { 209, 3 }, { 210, 5 }, { 300, 7 }, { 390, 8 }, { 600, 8 } })
	end)

	suite:test("NewsStation: 0 at 1:59, 2 at 2:00, 3 at 3:30, 4 at 5:00 and never more", function(expect)
		local plan = NewsConfig.HeistPolice
		expect.equal(plan.template, "Police", "plain police")
		expectRows(expect, plan, { { 119, 0 }, { 120, 2 }, { 209, 2 }, { 210, 3 }, { 300, 4 }, { 600, 4 } })
	end)

	suite:test("Bank vault: 4 Armed Police at the opening, 6 at 60 s, 8 at 120 s, still 8 at 180 s", function(expect)
		local plan = BankConfig.HeistPoliceVault
		expect.equal(plan.template, "Armed Police", "armed")
		expectRows(expect, plan, { { 0, 4 }, { 59, 4 }, { 60, 6 }, { 120, 8 }, { 180, 8 } })
	end)

	suite:test("a wave sends its size, never past the plan's cap or the free POLICE_CAP room", function(expect)
		local plan = BankConfig.HeistPolice
		expect.equal(HeistPolice.waveSize(plan, 1, 0, 24), 3, "the first wave")
		expect.equal(HeistPolice.waveSize(plan, 2, 3, 24), 2, "a later wave")
		expect.equal(HeistPolice.waveSize(plan, 4, 7, 24), 1, "one short of the cap")
		expect.equal(HeistPolice.waveSize(plan, 5, 8, 24), 0, "at the cap")
		expect.equal(HeistPolice.waveSize(plan, 1, 0, 2), 2, "only the free room")
		expect.equal(HeistPolice.waveSize(plan, 1, 0, -3), 0, "no room")
	end)

	-- ===== the component =====

	local function standIn(stars, position)
		local model = Instance.new("Model")
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Anchored = true
		root.Position = position or Vector3.new(0, 5000, 0)
		root.Parent = model
		Instance.new("Humanoid").Parent = model
		model.Parent = workspace
		local player = { Character = model, stars = stars or 0 }
		function player:GetAttribute(name)
			if name == "WantedStars" then return self.stars end
			return nil
		end
		return player
	end

	-- A Bank session with stub officers: spawn records what it was asked for, nothing enters the world.
	local function fixture(opts)
		local f = { clock = 1000, inside = {}, spawned = {}, room = opts.room or 24, reaches = true }
		f.bank = BankInstance.new({ config = BankConfig, now = function() return f.clock end })
		f.marker = Instance.new("Part")
		f.marker.Position = Vector3.new(100, 5000, 0)
		f.police = HeistPolice.new({
			bank = f.bank,
			plan = opts.plan or BankConfig.HeistPolice,
			vaultPlan = if opts.vault then BankConfig.HeistPoliceVault else nil,
			markers = { f.marker },
			innerMarkers = opts.inner,
			vaultMarkers = opts.upper,
			vaultFilter = opts.vaultFilter,
			goldPlan = if opts.goldMarkers then BankConfig.HeistPoliceGold else nil,
			goldMarkers = opts.goldMarkers,
			isInside = function(player) return f.inside[player] == true end,
			now = function() return f.clock end,
			players = function() return opts.players end,
			room = function() return f.room end,
			reaches = function() return f.reaches end,
			wait = function() end,
			sendCar = opts.sendCar,
			addSquadHold = function(fn) f.hold = fn end,
			addActiveRobbery = function(fn) f.active = fn end,
			spawn = function(template, position, filter)
				local ai = { template = template, position = position, filter = filter, state = "Patrol", destroyed = false }
				function ai:destroy() self.destroyed = true end
				function ai:investigate(goal) self.went = goal end
				table.insert(f.spawned, ai)
				return nil, ai
			end,
		})
		f.bank:RegisterComponent(f.police)
		function f.at(t)
			f.clock = t
			f.police:Update()
		end
		function f.count(template)
			local n = 0
			for _, ai in ipairs(f.spawned) do
				if ai.template == template and not ai.destroyed then n += 1 end
			end
			return n
		end
		return f
	end

	suite:test("waves go in while a robber is inside, at the markers; a wave due with nobody inside is skipped; Seal removes them all", function(expect)
		local robber = standIn(3)
		local f = fixture({ players = { robber } })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.at(1119)
		expect.equal(#f.spawned, 0, "nobody at 1:59")
		f.at(1120)
		expect.equal(f.count("Police"), 3, "3 police at 2:00")
		for _, ai in ipairs(f.spawned) do
			local offset = ai.position - f.marker.Position
			expect.truthy(math.abs(offset.X) <= SCATTER and math.abs(offset.Z) <= SCATTER and offset.Y == 0, "stands up at the marker")
		end
		f.inside[robber] = false
		f.at(1210)
		expect.equal(f.count("Police"), 3, "the 3:30 wave skipped: nobody inside")
		f.inside[robber] = true
		f.at(1300)
		expect.equal(f.count("Police"), 5, "+2 at 5:00")
		f.bank:_seal("timer_expired")
		expect.equal(f.count("Police"), 0, "Seal removes every officer")
		f.bank:_rearm()
		f.bank:TryStart(robber)
		f.at(f.clock + 119)
		expect.equal(f.count("Police"), 0, "a new session starts the schedule over")
		f.at(f.clock + 1)
		expect.equal(f.count("Police"), 3, "its first wave")
		robber.Character:Destroy()
	end)

	suite:test("a store's wave comes by car, counts once it is out, and is let go of at Seal, not removed; no car: at the markers", function(expect)
		for _, name in { "Gas2GoShared", "RestaurantShared" } do
			expect.equal(require(game.ReplicatedStorage[name].Config).HeistPolice.byCar, true, name .. " waves drive up")
		end
		local plan = { template = "Police", first = 60, count = 2, every = 60, more = 1, cap = 3, preferredRangeFraction = 0.1, byCar = true }
		local robber = standIn(2)
		local sent, carsLeft = {}, 1
		local f = fixture({ players = { robber }, plan = plan, sendCar = function(template, n, suspect, onOut)
			if carsLeft <= 0 then
				return false
			end
			carsLeft -= 1
			table.insert(sent, { template = template, n = n, suspect = suspect, onOut = onOut })
			return true
		end })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.at(1060)
		expect.equal(#sent, 1, "one car at 1:00")
		expect.equal(sent[1].n, 2, "with the wave's two officers")
		expect.equal(sent[1].suspect, robber, "to the robber inside")
		expect.equal(#f.spawned, 0, "nobody stands up at the door")
		local drove = {}
		for i = 1, 2 do
			local ai = { state = "Patrol", destroyed = false, config = { preferredRangeFraction = 0.6 } }
			function ai:destroy() self.destroyed = true end
			function ai:investigate(goal) self.went = goal end
			sent[1].onOut(ai)
			drove[i] = ai
			expect.equal(ai.config.preferredRangeFraction, 0.1, "closes in, as the store's police do")
		end
		f.at(1120)
		expect.equal(#f.spawned, 1, "no car left: the next one stands up at the marker (2 + 1 = the cap)")
		f.at(1180)
		expect.equal(#f.spawned, 1, "the two from the car count under the cap")
		f.bank:_seal("timer_expired")
		expect.equal(f.count("Police"), 0, "the one from the marker is removed")
		for _, ai in drove do
			expect.equal(ai.destroyed, false, "the ones who drove walk back to their car")
			expect.equal(ai.config.preferredRangeFraction, 0.6, "their own range again")
		end
		robber.Character:Destroy()
	end)

	suite:test("called police (the casino's computers): n now, toward the goal, up to callCap with the waves, only in a robbery", function(expect)
		local CasinoConfig = require(game.ReplicatedStorage.CasinoShared.Config)
		expect.equal(table.concat(CasinoConfig.HackPolice, ","), "2,3,4", "2, then 3, then 4")
		local robber = standIn(4)
		local f = fixture({ players = { robber }, plan = CasinoConfig.HeistPolice })
		local goal = Vector3.new(10, 5000, 10)
		f.police:Call(2, goal)
		expect.equal(#f.spawned, 0, "no robbery: nobody")
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.police:Call(2, goal)
		expect.equal(f.count("Police"), 2, "the first upload: 2")
		expect.equal(f.spawned[1].went, goal, "they head for the computer")
		f.police:Call(3, goal)
		f.police:Call(4, goal)
		expect.equal(f.count("Police"), 9, "2 + 3 + 4")
		f.at(1150)
		expect.equal(f.count("Police"), 9, "the plan's own first wave stops at its cap of 8")
		f.police:Call(4, goal)
		expect.equal(f.count("Police"), 12, "calls stop at callCap 12")
		f.bank:_seal("timer_expired")
		expect.equal(f.count("Police"), 0, "Seal removes the called ones too")
		robber.Character:Destroy()
	end)

	suite:test("dead officers are not replaced before the next wave, and a wave tops up only to the cap", function(expect)
		local robber = standIn(3)
		local f = fixture({ players = { robber } })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.at(1120)
		f.spawned[1].state = "Dead"
		f.at(1121)
		expect.equal(#f.spawned, 3, "no replacement between waves")
		for t = 1210, 1480, 90 do
			f.at(t)
		end
		local alive = 0
		for _, ai in ipairs(f.spawned) do
			if ai.state ~= "Dead" and not ai.destroyed then alive += 1 end
		end
		expect.equal(alive, 8, "8 alive at most")
		robber.Character:Destroy()
	end)

	suite:test("the vault plan starts at the vault door's opening, once a session, beside the timed plan", function(expect)
		local robber = standIn(3)
		local f = fixture({ players = { robber }, vault = true })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.at(1050)
		expect.equal(#f.spawned, 0, "nothing before the opening")
		f.police:OnVaultOpened()
		f.at(1050)
		expect.equal(f.count("Armed Police"), 4, "4 Armed Police at the opening")
		f.police:OnVaultOpened()
		f.at(1109)
		expect.equal(f.count("Armed Police"), 4, "a second opening does not restart the plan")
		f.at(1110)
		expect.equal(f.count("Armed Police"), 6, "+2 at 60 s")
		f.at(1120)
		expect.equal(f.count("Police"), 3, "the timed plan runs beside it")
		f.at(1170)
		f.at(1230)
		expect.equal(f.count("Armed Police"), 8, "8 armed at most")
		robber.Character:Destroy()
	end)

	suite:test("the gold room plan (2026-11-21): 3 police at its markers when the vault door opens, +2 at 60 s, 6 at most", function(expect)
		local robber = standIn(3)
		local gold = Instance.new("Part")
		gold.Position = Vector3.new(400, 5000, 0)
		local f = fixture({ players = { robber }, goldMarkers = { gold } })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		local function inGold()
			local n = 0
			for _, ai in ipairs(f.spawned) do
				if not ai.destroyed and (ai.position - gold.Position).Magnitude <= SCATTER * 1.5 then n += 1 end
			end
			return n
		end
		f.at(1050)
		expect.equal(inGold(), 0, "nothing before the opening")
		f.police:OnVaultOpened()
		f.at(1050)
		expect.equal(inGold(), 3, "3 at the opening")
		f.at(1110)
		expect.equal(inGold(), 5, "+2 at 60 s")
		f.at(1170)
		f.at(1230)
		expect.equal(inGold(), 6, "6 at most")
		expect.equal(f.spawned[1].filter(robber), true, "they fight the robbers")
		robber.Character:Destroy()
	end)

	suite:test("a wave takes only the free POLICE_CAP room, re-checked for every officer", function(expect)
		local robber = standIn(3)
		local f = fixture({ players = { robber }, room = 1 })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.at(1120)
		expect.equal(#f.spawned, 1, "one free place: one officer")
		robber.Character:Destroy()
	end)

	suite:test("a wave with no free POLICE_CAP room waits for room instead of being lost", function(expect)
		local robber = standIn(3)
		local f = fixture({ players = { robber }, room = 0 })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.at(1120)
		expect.equal(#f.spawned, 0, "no room at 2:00")
		f.room = 24
		f.at(1121)
		expect.equal(f.count("Police"), 3, "the 2:00 wave once room frees")
		robber.Character:Destroy()
	end)

	suite:test("officers target this robbery's participants and wanted players inside, never bystanders", function(expect)
		local robber = standIn(3)
		local f = fixture({ players = { robber } })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.at(1120)
		local filter = f.spawned[1].filter
		local participant, wantedInside, wantedOutside, bystander = standIn(0), standIn(1), standIn(4), standIn(0)
		f.bank:AddParticipant(participant)
		f.inside[wantedInside], f.inside[bystander] = true, true
		expect.truthy(filter(participant), "a participant, wherever")
		expect.truthy(filter(wantedInside), "a wanted player in the building")
		expect.falsy(filter(wantedOutside), "a wanted player outside: the squads' job")
		expect.falsy(filter(bystander), "a bystander in the building")
		for _, p in ipairs({ robber, participant, wantedInside, wantedOutside, bystander }) do p.Character:Destroy() end
	end)

	suite:test("officers without a target are sent to the robber when a path from the marker leads there", function(expect)
		local robber = standIn(3, Vector3.new(130, 5000, 0))
		local f = fixture({ players = { robber } })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.at(1120)
		expect.equal(f.spawned[1].went, robber.Character.HumanoidRootPart.Position, "sent to the robber")
		f.spawned[2].state = "Attack"
		f.reaches = false
		robber.Character.HumanoidRootPart.Position = Vector3.new(160, 5000, 0)
		f.at(1121)
		expect.equal(f.spawned[1].went, Vector3.new(130, 5000, 0), "no path: not sent")
		f.reaches = true
		f.spawned[2].went = nil
		f.at(1122)
		expect.equal(f.spawned[1].went, Vector3.new(160, 5000, 0), "a path again: sent")
		expect.equal(f.spawned[2].went, nil, "one already fighting is left to its own chase")
		robber.Character:Destroy()
	end)

	-- 2026-11-20 morning: police also after the Bank's obby pit; the armed police stay upstairs; Edit rigs.
	suite:test("markersIn: by prefix, in name order; each marker takes its Edit rig (the marker moves to it, the rig leaves)", function(expect)
		local folder = Instance.new("Folder")
		local function marker(name)
			local part = Instance.new("Part")
			part.Name = name
			part.Parent = folder
			return part
		end
		local _, first, inner = marker("HeistPoliceSpawn2"), marker("HeistPoliceSpawn1"), marker("HeistPoliceInnerSpawn1")
		local rig = Instance.new("Model")
		local root = Instance.new("Part")
		root.Parent = rig
		rig.PrimaryPart = root
		rig:PivotTo(CFrame.new(10, 5003, 4))
		rig.Parent = first
		local found = HeistPolice.markersIn(folder)
		expect.equal(#found, 2, "the HeistPoliceSpawn ones only")
		expect.equal(found[1], first, "in name order")
		expect.equal(rig.Parent, nil, "the rig left")
		expect.equal(first.Position, Vector3.new(10, 5003, 4), "the marker moved to its rig")
		expect.equal(HeistPolice.markersIn(folder, "HeistPoliceInnerSpawn")[1], inner, "another prefix")
		folder:Destroy()
	end)

	suite:test("a side with no path to a robber (its last check) gets no new officers for REACH_MEMORY s (2026-12-17 night, B10)", function(expect)
		local robber = standIn(3)
		local inner = Instance.new("Part")
		inner.Position = Vector3.new(200, 5000, 0)
		local f = fixture({ players = { robber }, inner = { inner } })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.police._reach[inner] = { ok = false, at = 1119 } -- (the steer found no way from the inner side)
		f.at(1120)
		local function near(ai, part)
			return (ai.position - part.Position).Magnitude <= SCATTER * 1.5
		end
		expect.equal(#f.spawned, 3, "the wave still comes")
		for _, ai in ipairs(f.spawned) do
			expect.truthy(near(ai, f.marker), "all on the side that reaches the robber")
		end
		robber.Character:Destroy()
	end)

	suite:test("the timed plan takes the two sides in turn; the vault plan has its own markers, filter and patrol, unsteered", function(expect)
		local robber = standIn(3)
		local inner, upper = Instance.new("Part"), Instance.new("Part")
		inner.Position, upper.Position = Vector3.new(200, 5000, 0), Vector3.new(300, 5000, 0)
		local upstairs = false
		local f = fixture({ players = { robber }, vault = true, inner = { inner }, upper = { upper },
			vaultFilter = function() return upstairs end })
		f.bank:TryStart(robber)
		f.inside[robber] = true
		f.at(1120)
		local function near(ai, part)
			return (ai.position - part.Position).Magnitude <= SCATTER * 1.5
		end
		expect.truthy(near(f.spawned[1], f.marker) and near(f.spawned[2], inner) and near(f.spawned[3], f.marker), "before the pit, after it, before it")
		f.police:OnVaultOpened()
		f.at(1121)
		local armed = {}
		for _, ai in ipairs(f.spawned) do
			if ai.template == "Armed Police" then table.insert(armed, ai) end
		end
		expect.equal(#armed, 4, "4 armed at the opening")
		expect.truthy(near(armed[1], upper) and near(armed[4], upper), "upstairs")
		expect.equal(armed[1].patrolRadius, BankConfig.HeistPoliceVault.patrolRadius, "a short patrol")
		expect.equal(armed[1].filter(robber), false, "not a robber downstairs")
		upstairs = true
		expect.equal(armed[1].filter(robber), true, "a robber upstairs")
		expect.equal(armed[1].went, nil, "never steered")
		expect.equal(f.spawned[1].patrolRadius, nil, "the timed plan keeps the usual patrol")
		robber.Character:Destroy()
	end)

	suite:test("squad hold: the squad of a participant or of anyone inside at the start waits until the first wave", function(expect)
		local participant, insider, outsider, late = standIn(3), standIn(3), standIn(3), standIn(3)
		local f = fixture({ players = { participant, insider, outsider, late } })
		expect.truthy(f.hold ~= nil, "registered with the dispatcher")
		expect.falsy(f.hold(participant), "no session: no hold")
		f.inside[insider] = true
		f.bank:TryStart(participant)
		f.bank:AddParticipant(participant)
		f.inside[late] = true
		f.clock = 1119
		expect.truthy(f.hold(participant), "a participant at 1:59")
		expect.truthy(f.hold(insider), "the trigger player still in the lobby")
		expect.falsy(f.hold(outsider), "nobody else")
		expect.falsy(f.hold(late), "a wanted player who walks in after the start is not held")
		expect.truthy(f.active ~= nil and f.active(insider), "a held robber is an active robbery: the alarm's stars hold")
		f.clock = 1120
		expect.falsy(f.hold(participant), "released with the first wave")
		expect.falsy(f.active(insider), "and no longer an active robbery through the hold")
		f.clock = 1010
		f.bank:_seal("timer_expired")
		expect.falsy(f.hold(participant), "released at the seal")
		for _, p in ipairs({ participant, insider, outsider, late }) do p.Character:Destroy() end
	end)

	return suite:run()
end

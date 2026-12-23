local TestRunner = require(game.ReplicatedStorage.HeistShared.TestRunner)

-- The casino heist (2026-11-28): its config, the camera sweep and cone, the jackpot reel timing, and the opt-in
-- extensions it needed from MasterComputer (no code reveal, one attempt at a time) and BroadcastDesk (its wording).
return function()
	local Config = TestRunner.freshRequire(game.ReplicatedStorage.CasinoShared.Config)
	local Heist = game.ServerScriptService.Heist
	local CasinoCamera = TestRunner.freshRequire(Heist.Components.CasinoCamera)
	local CasinoJackpot = TestRunner.freshRequire(Heist.Components.CasinoJackpot)
	local MasterComputer = TestRunner.freshRequire(Heist.Components.MasterComputer)
	local BroadcastDesk = TestRunner.freshRequire(Heist.Components.BroadcastDesk)
	local suite = TestRunner.new("Casino")

	suite:test("carries the picked tunables", function(expect)
		expect.equal(Config.SessionDuration, 720, "12 minute session (Bank-like, longer)")
		expect.equal(Config.CooldownDuration, 600, "10 minute cooldown")
		expect.equal(Config.DuffelCap, 25000, "about 2x the Bank's bag")
		expect.equal(Config.JewelValue, 15000, "the Jewel")
		expect.equal(Config.ComputerCount, 3, "three computers")
		expect.equal(Config.UploadSeconds, 15, "15 s upload (2026-12-18)")
		expect.equal(Config.UploadRange, 12, "held within 12 studs (18 on 2026-12-02 only)")
		expect.equal(Config.UpstairsGuards + Config.UnderGuards, 14, "heavy guard")
		expect.equal(Config.EscapeDistance, 200, "the city's getaway distance")
		expect.throws(function() Config.DuffelCap = 1 end, "frozen")
	end)

	suite:test("alarm heat is the Bank's (4, up to 5)", function(expect)
		local Constants = TestRunner.freshRequire(game.ReplicatedStorage.Wanted.Constants)
		expect.equal(Constants.ALARM_LEVELS.Casino, 4, "alarm floor")
		expect.equal(Constants.HEAT_CAPS.Casino, 5, "cap")
	end)

	suite:test("carries its own tags", function(expect)
		for _, name in { "CasinoZone", "CasinoComputer", "CasinoCamera", "CasinoGuardPost", "CasinoJackpot", "CasinoSlot", "CasinoTile", "CasinoPlatform", "CasinoLaser" } do
			expect.equal(Config.Tags[name], name, name)
		end
	end)

	-- (2026-12-23: new gold bars took the piles' burst and sound with them; CasinoServer only warns, so nobody could grab
	-- the gold and every test still passed)
	suite:test("every slot, ATM and gold pile in the map has what a robbery needs", function(expect)
		for tag, sound in { CasinoATM = "ATMRobSound", CasinoSlot = "SlotRobSound", CasinoVaultCash = "GoldGrabSound" } do
			local models = game:GetService("CollectionService"):GetTagged(Config.Tags[tag])
			expect.truthy(#models > 0, tag .. " is in the map")
			for _, model in models do
				local name = model:GetFullName()
				expect.truthy(model:FindFirstChildOfClass("Highlight"), name .. " has a Highlight")
				expect.truthy(model:FindFirstChildWhichIsA("ParticleEmitter", true), name .. " has its cash burst")
				expect.truthy(model:FindFirstChild(sound, true), name .. " has " .. sound)
			end
		end
	end)

	suite:test("the camera sweep is a pure function of time", function(expect)
		expect.near(CasinoCamera.yawAt(90, 40, 8, 0), 90, 1e-6, "centre at t = 0")
		expect.near(CasinoCamera.yawAt(90, 40, 8, 2), 130, 1e-6, "full sweep one way a quarter period in")
		expect.near(CasinoCamera.yawAt(90, 40, 8, 6), 50, 1e-6, "and the other way three quarters in")
		local look = CasinoCamera.lookOf(0, 0)
		expect.near(look.Z, -1, 1e-6, "yaw 0 looks along -Z")
		local down = CasinoCamera.lookOf(0, -30)
		expect.truthy(down.Y < 0, "negative pitch looks down")
	end)

	suite:test("the camera cone sees inside its half-angle and range only", function(expect)
		local origin, look = Vector3.zero, Vector3.new(0, 0, -1)
		expect.truthy(CasinoCamera.inCone(origin, look, 22, 70, Vector3.new(0, 0, -50)), "straight ahead")
		expect.truthy(CasinoCamera.inCone(origin, look, 22, 70, Vector3.new(15, 0, -50)), "17 degrees off")
		expect.falsy(CasinoCamera.inCone(origin, look, 22, 70, Vector3.new(30, 0, -50)), "31 degrees off")
		expect.falsy(CasinoCamera.inCone(origin, look, 22, 70, Vector3.new(0, 0, -80)), "out of range")
		expect.falsy(CasinoCamera.inCone(origin, look, 22, 70, Vector3.new(0, 0, 20)), "behind")
	end)

	suite:test("a reel stop lands on the 7 only near its centre", function(expect)
		local period, window = 1.2, 0.16
		-- phase 0: the 7 is centred at t0, t0 + period, ...
		expect.near(CasinoJackpot.offsetFromSeven(10, period, 0, 10), 0, 1e-9, "on centre")
		expect.near(CasinoJackpot.offsetFromSeven(10, period, 0, 10.6), 0.6, 1e-9, "half a turn away")
		expect.truthy(CasinoJackpot.hitAt(10, period, 0, window, 11.2 + 0.1, 0), "0.1 s after a centre")
		expect.falsy(CasinoJackpot.hitAt(10, period, 0, window, 11.2 + 0.3, 0), "0.3 s after a centre")
		expect.falsy(CasinoJackpot.hitAt(10, period, 0.5, window, 10, 0), "phase 0.5 puts the 7 half a turn away")
	end)

	suite:test("ping is forgiven up to the allowance, not beyond", function(expect)
		local period, window = 1.2, 0.16
		-- received 0.35 s after a centre: a miss on arrival, a hit if the press was up to 0.25 s earlier
		expect.falsy(CasinoJackpot.hitAt(10, period, 0, window, 11.55, 0), "no latency: miss")
		expect.truthy(CasinoJackpot.hitAt(10, period, 0, window, 11.55, 0.25), "0.25 s back: hit")
		expect.falsy(CasinoJackpot.hitAt(10, period, 0, window, 11.75, 0.25), "0.55 s after: still a miss")
	end)

	local function fakeModel(withBillboard)
		local model = Instance.new("Model")
		local p = Instance.new("Part") p.Anchored = true p.Parent = model
		Instance.new("Highlight").Parent = model
		if withBillboard then
			local bb = Instance.new("BillboardGui") bb.Parent = model
			Instance.new("TextLabel").Parent = bb
		end
		return model
	end

	suite:test("MasterComputer: no code reveal and onAttemptStart when the casino asks", function(expect)
		local reveals, breaches, starts = 0, 0, 0
		local net = {
			OnWordScrambleGuessSubmitted = function() end, OnWordScrambleExitRequested = function() end,
			OnRandomizeWordRequested = function() end, OpenWordScrambleGui = function() end,
			WordScrambleResult = function() end, RevealHackCode = function() reveals += 1 end,
		}
		local bank = { GetState = function() return "Active" end }
		local model = fakeModel(false)
		local mc = MasterComputer.new(model, { bank = bank, net = net, objectText = "Security Computer", revealCode = false,
			onAttemptStart = function() starts += 1 end, onBreached = function() breaches += 1 end })
		expect.equal(mc.prompt.ObjectText, "Security Computer", "object text")
		mc:OnSessionStart()
		local player = "p1"
		mc:_onTriggered(player)
		expect.equal(starts, 1, "onAttemptStart ran")
		for _ = 1, 3 do mc:_onSubmitGuess(player, mc._attempts[player].currentWord) end
		expect.equal(breaches, 1, "breached")
		expect.equal(reveals, 0, "no code revealed")
		mc:_onTriggered(player)
		expect.equal(reveals, 0, "a re-trigger reveals nothing either")
		mc:Destroy() model:Destroy()
	end)

	suite:test("MasterComputer keeps revealing the code by default (NewsStation)", function(expect)
		local reveals = 0
		local net = {
			OnWordScrambleGuessSubmitted = function() end, OnWordScrambleExitRequested = function() end,
			OnRandomizeWordRequested = function() end, OpenWordScrambleGui = function() end,
			WordScrambleResult = function() end, RevealHackCode = function() reveals += 1 end,
		}
		local model = fakeModel(false)
		local mc = MasterComputer.new(model, { bank = { GetState = function() return "Active" end }, net = net })
		mc:OnSessionStart()
		mc:_onTriggered("p")
		for _ = 1, 3 do mc:_onSubmitGuess("p", mc._attempts["p"].currentWord) end
		expect.equal(reveals, 1, "code revealed")
		mc:Destroy() model:Destroy()
	end)

	suite:test("BroadcastDesk shows the casino's wording when given texts", function(expect)
		local model = fakeModel(true)
		local state = "Active"
		local desk = BroadcastDesk.new(model, {
			bank = { GetState = function() return state end, IsParticipant = function() return true end, GetParticipants = function() return {} end },
			config = { BroadcastSeconds = 30, BroadcastRange = 12 },
			texts = { action = "Start Upload", object = "Security Computer", live = "UPLOAD %d:%02d", armed = "START UPLOAD", done = "HACKED", off = "LOCKED" },
			onLive = function() end, onComplete = function() end,
		})
		expect.equal(desk.prompt.ActionText, "Start Upload", "action")
		expect.equal(desk.label.Text, "LOCKED", "locked")
		desk:Arm()
		expect.equal(desk.label.Text, "START UPLOAD", "armed")
		desk:Destroy() model:Destroy()
	end)

	return suite:run()
end

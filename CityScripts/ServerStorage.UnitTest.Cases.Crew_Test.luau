-- Crew (2026-12-06, crew phase B2, Crew.CrewService): where a member stands and when it moves, and who it fights and hurts
-- (EnemyAI:_accepts / _hostileTo, canDamageHumanoid).
return function(t)
	local CollectionService = game:GetService("CollectionService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerScriptService = game:GetService("ServerScriptService")
	local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI)
	local CrewService = require(ServerScriptService.Crew.CrewService)
	local EnemyConstants = require(ReplicatedStorage.Enemy.Constants)
	local canDamageHumanoid = require(ReplicatedStorage.Blaster.Utility.canDamageHumanoid)
	local expect = t.expect

	local made = {}
	local function npc(faction: string, guard: boolean?): Model
		local model = Instance.new("Model")
		model:SetAttribute("Faction", faction)
		if guard then
			model:SetAttribute("WitnessRole", "Guard")
		end
		CollectionService:AddTag(model, EnemyConstants.ENEMY_TAG)
		Instance.new("Humanoid").Parent = model
		table.insert(made, model)
		return model
	end
	local function fakeEnemy(model: Model)
		return setmetatable({ character = model, config = {} }, EnemyAI)
	end
	local function hum(model: Model): Humanoid
		return model:FindFirstChildOfClass("Humanoid") :: Humanoid
	end

	local savedWanted = EnemyAI.crewWanted
	local savedGuardRule = EnemyAI.crewMayFightGuard
	local ok, err = pcall(function()
		t.test("rescue (2026-12-11): a robbing member is never put beside its owner; a follower's stuck clock runs", function()
			local function fake(rob: any?)
				local ai = { state = EnemyAI.State.Patrol, rootPart = { Position = Vector3.zero },
					humanoid = { GetState = function(_self) return Enum.HumanoidStateType.Running end } }
				-- `moving` and `toSpot` left over from its last follow, 60 studs from its spot
				return { index = 1, moving = true, toSpot = true, rob = rob }, ai
			end
			local ownerRoot = { Position = Vector3.new(0, 0, -60), CFrame = CFrame.new(0, 0, -60) }
			local ownerHum = { FloorMaterial = Enum.Material.Plastic }
			local robber, robberAi = fake({ phase = "rob", untilAt = math.huge })
			for i = 0, 4 do -- 0 to 8 s: past STUCK_FOR
				expect.equal(CrewService.rescue(robber, robberAi, ownerRoot, ownerHum, i * 2), false)
			end
			expect.equal(robber.stuckSince, nil)
			local follower, followerAi = fake(nil)
			expect.equal(CrewService.rescue(follower, followerAi, ownerRoot, ownerHum, 0), false)
			expect.equal(follower.stuckSince, 0) -- (its clock started: STUCK_FOR s more without closing in puts it)
			-- under its owner on another floor (2026-12-17 night): near across, still stuck
			local upstairs = { Position = Vector3.new(0, 12, -3), CFrame = CFrame.new(0, 12, -3) }
			local under, underAi = fake(nil)
			expect.equal(CrewService.rescue(under, underAi, upstairs, ownerHum, 0), false)
			expect.equal(under.stuckSince, 0)
			local level, levelAi = fake(nil)
			expect.equal(CrewService.rescue(level, levelAi, { Position = Vector3.new(0, 0, -3), CFrame = CFrame.new(0, 0, -3) }, ownerHum, 0), false)
			expect.equal(level.stuckSince, nil) -- (the same floor, near: fine)
		end)

		t.test("spots: rows of three, 4 studs apart, the first row 5 behind the owner", function()
			local owner = CFrame.new(10, 0, 0) -- facing -Z, so behind is +Z
			expect.equal(CrewService.formationSpot(owner, 1), Vector3.new(6, 0, 5))
			expect.equal(CrewService.formationSpot(owner, 2), Vector3.new(10, 0, 5))
			expect.equal(CrewService.formationSpot(owner, 3), Vector3.new(14, 0, 5))
			expect.equal(CrewService.formationSpot(owner, 4), Vector3.new(6, 0, 9))
		end)

		t.test("moves: stands near its spot, walks and runs after it, put back beyond TELEPORT_AT", function()
			expect.equal(CrewService.mode(5, 10, false, false), "stand")
			expect.equal(CrewService.mode(10, 14, false, false), "walk")
			expect.equal(CrewService.mode(5, 10, true, false), "walk") -- once moving, on until FOLLOW_STOP
			expect.equal(CrewService.mode(2, 6, true, false), "stand")
			expect.equal(CrewService.mode(1, 6, false, true), "walk") -- never stands behind a moving owner
			expect.equal(CrewService.mode(30, 34, false, true), "run")
			expect.equal(CrewService.mode(30, CrewService.TELEPORT_AT + 1, false, false), "teleport")
		end)

		t.test("pace: the owner's speed on the spot, faster behind it, slower ahead, never stopped", function()
			expect.equal(CrewService.paceSpeed(20, 2), 20)
			expect.equal(CrewService.paceSpeed(20, 6), 26)
			expect.equal(CrewService.paceSpeed(20, 15), 28)
			expect.equal(CrewService.paceSpeed(20, 0), 17)
			expect.equal(CrewService.paceSpeed(3, 0), 4)
			expect.equal(CrewService.paceSpeed(0, 10), CrewService.STILL_WALK)
		end)

		local crew, crew2, cop, guard, thug = npc("Crew"), npc("Crew"), npc("Police"), npc("Police", true), npc("Criminal")

		t.test("targets: never a player; police only while the owner is wanted; gangs always; guards only in the owner's heist", function()
			local player = {} -- (a stand-in: a crew member refuses every player before reading it)
			expect.falsy(fakeEnemy(crew):_accepts(player))
			EnemyAI.crewWanted = function()
				return false
			end
			expect.falsy(fakeEnemy(crew):_accepts(cop))
			expect.falsy(fakeEnemy(cop):_accepts(crew))
			expect.truthy(fakeEnemy(crew):_accepts(thug))
			expect.truthy(fakeEnemy(thug):_accepts(crew))
			EnemyAI.crewWanted = function()
				return true
			end
			expect.truthy(fakeEnemy(crew):_accepts(cop))
			expect.truthy(fakeEnemy(cop):_accepts(crew))
			EnemyAI.crewMayFightGuard = function()
				return false
			end
			expect.falsy(fakeEnemy(crew):_accepts(guard))
			expect.falsy(fakeEnemy(guard):_accepts(crew))
			EnemyAI.crewMayFightGuard = function()
				return true -- (2026-12-10: a crew fights the guards of its owner's heist)
			end
			expect.truthy(fakeEnemy(crew):_accepts(guard))
			expect.truthy(fakeEnemy(guard):_accepts(crew))
			EnemyAI.crewMayFightGuard = savedGuardRule
			expect.falsy(fakeEnemy(crew):_accepts(crew2))
			EnemyAI.crewWanted = savedWanted
		end)

		t.test("stay out (B4): a peaceful member picks no fight; a gang still goes for it", function()
			local calm = fakeEnemy(crew)
			expect.truthy(calm:_hostileTo(thug))
			calm.peaceful = true
			expect.falsy(calm:_hostileTo(thug))
			expect.truthy(fakeEnemy(thug):_hostileTo(crew))
		end)

		t.test("wanted: a member with no owner in the game is not", function()
			expect.falsy(EnemyAI.crewWanted(crew))
			expect.falsy(EnemyAI.crewMayFightGuard(crew, guard))
		end)

		t.test("crew AI pass (2026-12-10): threats first for THREAT_FOR s, never its own side, gone when far or dead", function()
			local CrewTactics = require(ServerScriptService.Crew.CrewTactics)
			local owner = {} :: any -- (a stand-in player key)
			local foe = Instance.new("Model")
			local r = Instance.new("Part")
			r.Name = "HumanoidRootPart"
			r.Anchored = true
			r.Position = Vector3.new(0, 500, 0)
			r.Parent = foe
			local h = Instance.new("Humanoid")
			h.Parent = foe
			foe.Parent = workspace
			table.insert(made, foe)
			CrewTactics.threat(owner, foe, 5)
			expect.truthy(CrewTactics.isThreat(owner, foe))
			expect.equal(#CrewTactics.threats(owner, Vector3.new(0, 500, 10)), 1)
			expect.equal(#CrewTactics.threats(owner, Vector3.new(0, 500, CrewTactics.THREAT_LOOK + 50)), 0) -- (too far: let go)
			CrewTactics.threat(owner, foe, 5)
			h.Health = 0
			expect.equal(#CrewTactics.threats(owner, Vector3.new(0, 500, 10)), 0)
			-- a threat that went down stays one DOWNED_GRACE s longer (2026-12-17 night); never one that was not a threat
			local crawler = Instance.new("Model")
			table.insert(made, crawler)
			local owner2 = {} :: any
			CrewTactics.threat(owner2, crawler, -5) -- (its last hit aged out 5 s ago)
			expect.falsy(CrewTactics.isThreat(owner2, crawler))
			crawler:SetAttribute("Downed", true)
			expect.truthy(CrewTactics.isThreat(owner2, crawler))
			expect.falsy(CrewTactics.isThreat({} :: any, crawler))
		end)

		t.test("feuds (2026-12-17 night): a hit makes two sides rivals for FEUD_FOR s, never on a plot; outnumbered; results", function()
			local Rivals = require(game:GetService("ReplicatedStorage").Crew.Rivals)
			local FeudService = require(ServerScriptService.Crew.FeudService)
			expect.equal(Rivals.feudKey(-5), "Feudn5")
			expect.equal(Rivals.FEUD_FOR, 30)
			expect.truthy(FeudService.outnumbered(1, 3))
			expect.falsy(FeudService.outnumbered(2, 3))
			expect.falsy(FeudService.outnumbered(0, 4)) -- (nobody left to fall back)
			expect.equal(FeudService.result(3, 1), "WON")
			expect.equal(FeudService.result(1, 3), "LOST")
			expect.equal(FeudService.result(2, 2), "EVEN")
			local live = game:GetService("Players"):GetPlayers()[1]
			if not live then
				return -- (the rest needs a player: run it in Play)
			end
			local mine, theirs = npc("Crew"), npc("Crew")
			mine:SetAttribute("CrewOwner", live.UserId)
			theirs:SetAttribute("CrewOwner", -4242) -- (a side with no player in the server: read from the live player's mark)
			live:SetAttribute(Rivals.feudKey(-4242), nil)
			local wasNew = live:GetAttribute("NewPlayer")
			live:SetAttribute("NewPlayer", nil)
			expect.falsy(Rivals.rivals(mine, theirs))
			expect.falsy(canDamageHumanoid(theirs, hum(mine)))
			Rivals.markFeud(live.UserId, -4242, 5)
			expect.truthy(Rivals.feuding(-4242, live.UserId))
			expect.truthy(Rivals.rivals(mine, theirs))
			expect.equal(Rivals.rivals(theirs, live), live:GetAttribute("PlotSafe") ~= true) -- (a player shielded on a plot: nobody's)
			expect.truthy(canDamageHumanoid(theirs, hum(mine)))
			expect.truthy(fakeEnemy(mine):_hostileTo(theirs))
			-- a new player's side is out of it, both ways (2026-12-23), police and gangs are not a player's side
			live:SetAttribute("NewPlayer", true)
			expect.falsy(Rivals.rivals(mine, theirs))
			expect.falsy(Rivals.rivals(theirs, live))
			expect.falsy(canDamageHumanoid(live, hum(theirs)))
			expect.falsy(canDamageHumanoid(theirs, hum(mine)))
			expect.falsy(Rivals.shielded(live, mine))
			expect.falsy(Rivals.shielded(npc("Police"), live))
			live:SetAttribute("NewPlayer", nil)
			expect.equal(fakeEnemy(theirs):_accepts(live), live:GetAttribute("PlotSafe") ~= true)
			theirs:SetAttribute("PlotSafe", true)
			expect.falsy(Rivals.rivals(mine, theirs)) -- (on a plot: nobody's rival)
			theirs:SetAttribute("PlotSafe", nil)
			live:SetAttribute(Rivals.feudKey(-4242), workspace:GetServerTimeNow() - 1)
			expect.falsy(Rivals.rivals(mine, theirs)) -- (run out)
			live:SetAttribute(Rivals.feudKey(-4242), nil)
			live:SetAttribute("NewPlayer", wasNew)
			-- the side of a hitter or a victim
			expect.equal(FeudService.sideOf(live), live.UserId)
			expect.equal(FeudService.sideOf(hum(theirs)), -4242)
			expect.equal(FeudService.sideOf(hum(thug)), nil)
		end)

		t.test("sharper fights (2026-12-17 night): the bodyguard is a healer, else a tank, else the lowest slot, and only with two out", function()
			local owner = Instance.new("Folder") -- (a stand-in key)
			local function m(index: number, key: string)
				return { index = index, key = key, order = "Follow", ai = { destroyed = false, peaceful = false } }
			end
			CrewService.crews[owner :: any] = { [1] = m(1, "Rookie") }
			expect.equal(CrewService.bodyguardOf(owner :: any), nil)
			CrewService.crews[owner :: any] = { [1] = m(1, "Rookie"), [2] = m(2, "Twitch") }
			expect.equal(CrewService.bodyguardOf(owner :: any).index, 1)
			CrewService.crews[owner :: any] = { [1] = m(1, "Rookie"), [2] = m(2, "Twitch"), [3] = m(3, "Patch") }
			expect.equal(CrewService.bodyguardOf(owner :: any).key, "Patch") -- (a healer)
			CrewService.crews[owner :: any] = nil
			owner:Destroy()
		end)

		t.test("sharper fights (2026-12-17 night): each takes its own opponent, the badly hurt are finished, Legendaries duel", function()
			local owner = { Character = nil } -- (no character: no leash check; no threats)
			local a, b = npc("Crew"), npc("Crew")
			local me = { index = 1, key = "Rookie", owner = owner }
			CrewService.crews[owner :: any] = { me, { index = 2, ai = { destroyed = false, target = a } } }
			local rank = CrewService.rankWithThreats(me :: any, nil)
			local function view(model: Model)
				return { character = model }
			end
			expect.equal(rank(view(a), 10), 10 + CrewService.SPREAD) -- (a teammate is on it)
			expect.equal(rank(view(b), 10), 10)
			hum(b).Health = hum(b).MaxHealth * 0.2
			expect.equal(rank(view(b), 10), 10 - CrewService.FINISH)
			hum(b).Health = hum(b).MaxHealth
			me.key = "Goldie"
			b:SetAttribute("CrewKey", "Titan")
			expect.equal(CrewService.rankWithThreats(me :: any, nil)(view(b), 10), 10 - CrewService.DUEL)
			CrewService.crews[owner :: any] = nil
		end)

		t.test("guard foes (2026-12-16): a guard that fights the owner is fair game for the crew until its mark runs out", function()
			local Rivals = require(game:GetService("ReplicatedStorage").Crew.Rivals)
			expect.equal(Rivals.guardFoeKey(-1), "Foen1")
			local foe = Instance.new("Model")
			table.insert(made, foe)
			Rivals.markGuardFoe(foe, 42, 5)
			local untilAt = foe:GetAttribute("Foe42")
			expect.truthy(typeof(untilAt) == "number" and untilAt > workspace:GetServerTimeNow() + 4)
			local live = game:GetService("Players"):GetPlayers()[1]
			if live and live:GetAttribute("InHeist") ~= true then
				local mine = Instance.new("Model")
				mine:SetAttribute("Faction", "Crew")
				mine:SetAttribute("CrewOwner", live.UserId)
				table.insert(made, mine)
				expect.falsy(Rivals.crewMayFightGuard(mine, foe))
				Rivals.markGuardFoe(foe, live.UserId, 5)
				expect.truthy(Rivals.crewMayFightGuard(mine, foe))
				foe:SetAttribute(Rivals.guardFoeKey(live.UserId), workspace:GetServerTimeNow() - 1)
				expect.falsy(Rivals.crewMayFightGuard(mine, foe))
				-- a guard fighting the owner is a threat from its foe mark, before its first hit (2026-12-17 night)
				local CrewTactics = require(ServerScriptService.Crew.CrewTactics)
				foe:SetAttribute("WitnessRole", "Guard")
				Instance.new("Humanoid").Parent = foe
				foe.Parent = workspace
				expect.falsy(CrewTactics.isThreat(live, foe))
				Rivals.markGuardFoe(foe, live.UserId, 5)
				expect.truthy(CrewTactics.isThreat(live, foe))
				foe:SetAttribute("Downed", true)
				expect.falsy(CrewTactics.isThreat(live, foe)) -- (down: left to the finishers)
			end
		end)

		t.test("threats are fair game (2026-12-16): an officer who hurt the owner, stars or not", function()
			local live = game:GetService("Players"):GetPlayers()[1]
			if not live or not EnemyAI.ordered then
				return -- (needs the running server's hook and a player: run it in Play)
			end
			local CrewTactics = require(ServerScriptService.Crew.CrewTactics)
			local mine = npc("Crew")
			mine:SetAttribute("CrewOwner", live.UserId)
			local officer = npc("Police")
			EnemyAI.crewWanted = function()
				return false
			end
			expect.falsy(fakeEnemy(mine):_hostileTo(officer))
			CrewTactics.threat(live, officer, 5)
			expect.truthy(fakeEnemy(mine):_hostileTo(officer))
			EnemyAI.crewWanted = savedWanted
		end)

		t.test("ATTACK orders (2026-12-10; guards anywhere since 2026-12-16): gangs, police and guards yes, never civilians or crews; an ordered officer is fair game", function()
			local CrewTactics = require(ServerScriptService.Crew.CrewTactics)
			local owner = Instance.new("Folder") -- (a stand-in with attributes)
			local civ = Instance.new("Model")
			table.insert(made, civ)
			expect.truthy(CrewTactics.attackable(owner :: any, thug))
			expect.truthy(CrewTactics.attackable(owner :: any, cop))
			expect.truthy(CrewTactics.attackable(owner :: any, guard))
			expect.falsy(CrewTactics.attackable(owner :: any, civ))
			expect.falsy(CrewTactics.attackable(owner :: any, crew2))
			owner:Destroy()
			local savedOrdered = EnemyAI.ordered
			EnemyAI.crewWanted = function()
				return false
			end
			EnemyAI.ordered = function(_, model)
				return model == cop
			end
			expect.truthy(fakeEnemy(crew):_hostileTo(cop)) -- (not wanted, but ordered)
			EnemyAI.ordered = savedOrdered
			expect.falsy(fakeEnemy(crew):_hostileTo(cop))
			crew:SetAttribute("AggroUntil", workspace:GetServerTimeNow() + 5)
			expect.truthy(fakeEnemy(cop):_hostileTo(crew)) -- (the officer fights back)
			crew:SetAttribute("AggroUntil", nil)
			EnemyAI.crewWanted = savedWanted
		end)

		t.test("kinds (2026-12-10): every character has one; healers by their heal; the strong carry", function()
			local CrewConfig = require(ReplicatedStorage.Crew.Config)
			for _, c in CrewConfig.CHARACTERS do
				expect.truthy(CrewConfig.CLASS_COLORS[CrewConfig.classOf(c.key)] ~= nil)
			end
			expect.equal(CrewConfig.classOf("Patch"), "HEALER") -- (a Fixer by role, a healer by its heal)
			expect.equal(CrewConfig.classOf("Glitch"), "HACKER")
			expect.equal(CrewConfig.classOf("Penny"), "THIEF")
			expect.truthy(CrewConfig.isStrong("Dozer") and CrewConfig.isStrong("Titan"))
			expect.falsy(CrewConfig.isStrong("Penny"))
		end)

		t.test("revive (2026-12-10): an NPC's hit is never absorbed; a non-lethal one never", function()
			local PlayerRevive = require(ServerScriptService.Crew.PlayerRevive)
			local h = hum(thug)
			h.MaxHealth, h.Health = 100, 50
			expect.equal(PlayerRevive.absorb(h, 80), 80)
			expect.equal(PlayerRevive.absorb(h, 10), 10)
		end)

		t.test("damage: a player never hurts their own crew or one on a plot, may hit another's (a feud); police and gangs do; crews never hurt each other", function()
			local player = { UserId = crew:GetAttribute("CrewOwner"), IsA = function(_, class: string): boolean
				return class == "Player"
			end }
			local stranger = { UserId = -777, IsA = player.IsA }
			expect.falsy(canDamageHumanoid(player :: any, hum(crew))) -- (their own)
			expect.truthy(canDamageHumanoid(stranger :: any, hum(crew))) -- (2026-12-17 night: starts a feud)
			crew:SetAttribute("PlotSafe", true)
			expect.falsy(canDamageHumanoid(stranger :: any, hum(crew))) -- (bases stay safe)
			crew:SetAttribute("PlotSafe", nil)
			expect.truthy(canDamageHumanoid(player :: any, hum(thug))) -- (as before)
			expect.truthy(canDamageHumanoid(cop, hum(crew)))
			expect.truthy(canDamageHumanoid(thug, hum(crew)))
			expect.truthy(canDamageHumanoid(crew, hum(cop)))
			expect.falsy(canDamageHumanoid(crew, hum(crew2)))
			expect.falsy(canDamageHumanoid(crew, hum(guard)))
		end)

		t.test("rivals (B7): two players' sides fight only in the same turf or a challenge, never their own; turf taking; fight ends", function()
			local Rivals = require(ReplicatedStorage.Crew.Rivals)
			local a, b = npc("Crew"), npc("Crew")
			a:SetAttribute("CrewOwner", 101)
			b:SetAttribute("CrewOwner", 202)
			expect.falsy(Rivals.rivals(a, b)) -- out in the city
			expect.falsy(canDamageHumanoid(a, hum(b)))
			a:SetAttribute("Turf", "Thug")
			b:SetAttribute("Turf", "Smuggler")
			expect.falsy(Rivals.rivals(a, b)) -- two different turfs
			b:SetAttribute("Turf", "Thug")
			expect.truthy(Rivals.rivals(a, b))
			expect.truthy(canDamageHumanoid(a, hum(b)))
			expect.truthy(fakeEnemy(a):_hostileTo(b))
			b:SetAttribute("CrewOwner", 101) -- one owner's two members
			expect.falsy(Rivals.rivals(a, b))
			expect.falsy(fakeEnemy(a):_hostileTo(b))
			local TurfService = require(ServerScriptService.Crew.TurfService)
			expect.equal(TurfService.taker({ 101 }, 0, nil), 101)
			expect.equal(TurfService.taker({ 101 }, 2, nil), nil) -- the gang still there
			expect.equal(TurfService.taker({ 101, 202 }, 0, nil), nil) -- two sides in it
			expect.equal(TurfService.taker({ 101 }, 0, 101), nil) -- already theirs
			expect.equal(TurfService.taker({ 202 }, 0, 101), 202) -- the owner's crew gone from it
			expect.equal(TurfService.taker({}, 0, 101), nil)
			-- the turf's look (2026-12-08): whose colour and words a viewer sees
			local TurfLook = require(ReplicatedStorage.Crew.TurfLook)
			expect.equal(TurfLook.side(0, 101), "gang")
			expect.equal(TurfLook.side(101, 101), "mine")
			expect.equal(TurfLook.side(202, 101), "other")
			expect.equal(TurfLook.label(0, "", "Thugs", 101), "THUGS")
			expect.equal(TurfLook.label(101, "Ana", "Thugs", 101), "YOUR TURF")
			expect.equal(TurfLook.label(202, "Ana", "Thugs", 101), "ANA")
			local outcome = require(ServerScriptService.Crew.ChallengeService).outcome
			expect.equal(outcome(3, 2, false), nil)
			expect.equal(outcome(2, 0, false), "a")
			expect.equal(outcome(0, 1, false), "b")
			expect.equal(outcome(0, 0, false), "draw")
			expect.equal(outcome(3, 2, true), "a")
			expect.equal(outcome(2, 2, true), "draw")
		end)

		-- B3 (2026-12-06): the roster and the recruit crate (Crew.Config)
		local CrewConfig = require(ReplicatedStorage.Crew.Config)
		local Looks = require(ServerScriptService.Crew.Looks) :: any

		t.test("characters: 75, keys unique, 17 Common 19 Rare 23 Epic 16 Legendary (the icons 2026-12-07, ten more 2026-12-08, thirty more 2026-12-24)", function()
			expect.equal(#CrewConfig.CHARACTERS, 75)
			local count = 0
			for _ in CrewConfig.byKey do
				count += 1
			end
			expect.equal(count, 75)
			expect.equal(#CrewConfig.byRarity.Common, 17)
			expect.equal(#CrewConfig.byRarity.Rare, 19)
			expect.equal(#CrewConfig.byRarity.Epic, 23)
			expect.equal(#CrewConfig.byRarity.Legendary, 16)
			-- the healers (2026-12-08): each a real character, a sane heal; Patch and Polly Gray revive, Polly faster
			for key, healer in CrewConfig.HEALERS do
				expect.truthy(CrewConfig.byKey[key] and healer.heal > 0 and healer.heal <= 0.05 and healer.range >= 20)
			end
			expect.truthy(CrewConfig.HEALERS.Tarot.revive < CrewConfig.HEALERS.Patch.revive)
			expect.equal(CrewConfig.HEALERS.Stitches.revive, nil)
			-- each icon reuses a built ability of one of the first 25, never another icon's alias
			for key, ability in CrewConfig.ABILITY_OF do
				expect.truthy(CrewConfig.byKey[key] and CrewConfig.byKey[ability] and CrewConfig.ABILITY_OF[ability] == nil)
				expect.truthy(CrewConfig.ABILITY_LIVE[ability])
			end
			expect.equal(CrewConfig.ability("Mayhem"), "Knuckles")
			expect.equal(CrewConfig.ability("Patch"), "Patch")
			-- every Legendary its own signature ability (2026-12-07 night); Thomas Shelby his own money (Goldie is Agent 47)
			local CrewAbilities = require(ServerScriptService.Crew.CrewAbilities)
			for _, key in CrewConfig.byRarity.Legendary do -- (byRarity holds keys: `def.key` read nil here until 2026-12-24)
				expect.equal(CrewConfig.ability(key), key)
				expect.truthy(CrewAbilities.SIGNATURE[key])
			end
			expect.equal(CrewConfig.ability("RazorTom"), "RazorTom")
		end)

		t.test("no crew drivers (2026-12-18): Fredo a Bag man, CJ a Street soldier with smoke, Dom a Bodyguard; no DRIVER kind", function()
			for _, def in CrewConfig.CHARACTERS do
				local text = string.lower(def.role .. " " .. def.plus .. " " .. (def.ability or ""))
				expect.falsy(string.find(text, "driv", 1, true) or string.find(text, "getaway", 1, true) or string.find(text, "pursuer", 1, true)
					or string.find(text, "%f[%a]cars?%f[%A]"))
				expect.truthy(CrewConfig.CLASS_COLORS[CrewConfig.classOf(def.key)] ~= nil)
			end
			expect.equal(CrewConfig.CLASSES.DRIVER, nil)
			expect.equal(CrewConfig.classOf("Mumbles"), "THIEF")
			expect.equal(CrewConfig.classOf("Twitch"), "THIEF")
			expect.equal(CrewConfig.classOf("Rocket"), "FIGHTER")
			expect.equal(CrewConfig.classOf("Nitro"), "TANK")
			expect.near(CrewConfig.bagShare("Mumbles"), 0.4, 0.001)
			expect.near(CrewConfig.bagShare("Rookie"), 0.25, 0.001)
			expect.equal(CrewConfig.ability("Rocket"), "Blaze")
			expect.equal(CrewConfig.ability("Nitro"), "TankTina")
		end)

		t.test("moves (2026-12-08): every character has its own idle, walk and run, asset ids; no stray keys", function()
			for _, def in CrewConfig.CHARACTERS do
				local id = CrewConfig.idleAnimation(def.key)
				expect.truthy(id and string.match(id, "^rbxassetid://%d+$"))
				local idle, walk, run = CrewConfig.motion(def.key)
				for _, clip in { idle, walk, run } do
					expect.truthy(string.match(tostring(clip), "^%d+$"))
				end
			end
			for key in CrewConfig.MOTION do
				expect.truthy(CrewConfig.byKey[key])
			end
			expect.equal(CrewConfig.idleAnimation("Nobody"), nil)
			-- the prop idles: a character, a built prop with its PrimaryPart, a clip; a keyed joint names its moving part
			local props = game:GetService("ReplicatedStorage").HeldProps -- (Crew.Props until the robbery props joined them)
			for key, spec in CrewConfig.PROP_IDLE do
				expect.truthy(CrewConfig.byKey[key])
				local template = props:FindFirstChild(spec.prop)
				expect.truthy(template and template:IsA("Model") and template.PrimaryPart)
				expect.truthy(string.match(spec.clip, "^%d+$") and (spec.part == "RightHand" or spec.part == "LeftHand"))
				if spec.joint then
					expect.equal(template.PrimaryPart.Name, spec.prop)
				end
			end
			expect.equal(CrewConfig.holdProp(Instance.new("Model"), "BigTony"), nil) -- no hand: nothing
		end)

		t.test("slots: 1 from the start (B7), 2 at level 5, 3 at 15, 4 and 5 bought in order", function()
			local open = CrewConfig.slotOpen
			expect.truthy(open(1, 1, 0))
			expect.falsy(open(2, 4, 0))
			expect.truthy(open(2, 5, 0))
			expect.falsy(open(3, 14, 2))
			expect.truthy(open(3, 15, 0))
			expect.falsy(open(4, 99, 0))
			expect.truthy(open(4, 1, 1))
			expect.falsy(open(5, 1, 1))
			expect.truthy(open(5, 1, 2))
			expect.falsy(open(6, 99, 2))
		end)

		t.test("autofill: the best free members into open empty slots, in slot order", function()
			local roster = {
				Rookie = { stars = 3, level = 1, xp = 0 },
				Brick = { stars = 1, level = 1, xp = 0 },
				Glitch = { stars = 1, level = 1, xp = 0 },
				Titan = { stars = 1, level = 1, xp = 0 },
			}
			local slots = { "", "Brick", "", "", "" }
			local changed = CrewConfig.autofill(slots, roster, function(slot)
				return slot ~= 3
			end)
			expect.truthy(changed)
			expect.equal(slots[1], "Titan") -- Legendary first
			expect.equal(slots[2], "Brick") -- kept
			expect.equal(slots[3], "") -- closed
			expect.equal(slots[4], "Glitch") -- Rare before Common
			expect.equal(slots[5], "Rookie")
			expect.falsy(CrewConfig.autofill(slots, roster, function()
				return true
			end))
		end)

		t.test("recruit: new at 1 star, a duplicate a star up, past 5 stars the duplicate cash", function()
			local roster = {}
			local stars, duplicate, cash = CrewConfig.recruit(roster, "Glitch")
			expect.equal(stars, 1)
			expect.falsy(duplicate)
			expect.equal(cash, 0)
			for want = 2, CrewConfig.MAX_STARS do
				stars, duplicate, cash = CrewConfig.recruit(roster, "Glitch")
				expect.equal(stars, want)
				expect.truthy(duplicate)
				expect.equal(cash, 0)
			end
			stars, duplicate, cash = CrewConfig.recruit(roster, "Glitch")
			expect.equal(stars, CrewConfig.MAX_STARS)
			expect.truthy(duplicate)
			expect.equal(cash, require(ReplicatedStorage.Gacha.Config).DUPLICATE_CASH.Rare)
		end)

		-- B4 (2026-12-06): the crew menu's rules
		t.test("menu: swap trades places, fire refunds by rarity and stars, names trimmed, home slots guard", function()
			local slots = { "Brick", "Glitch", "", "", "" }
			CrewConfig.swap(slots, 1, "Glitch")
			expect.equal(slots[1], "Glitch")
			expect.equal(slots[2], "Brick")
			CrewConfig.swap(slots, 3, "Titan") -- from the roster into an empty slot
			expect.equal(slots[3], "Titan")
			expect.equal(slots[1], "Glitch")
			expect.equal(CrewConfig.refund("Common", 1), 60)
			expect.equal(CrewConfig.refund("Legendary", 1), 1000)
			expect.equal(CrewConfig.refund("Rare", 5), 300)
			expect.equal(CrewConfig.cleanName("  Big   Tony "), "Big Tony")
			expect.equal(CrewConfig.cleanName("   "), nil)
			expect.equal(CrewConfig.cleanName(string.rep("a", CrewConfig.NAME_MAX + 1)), nil)
			expect.equal(CrewConfig.orderOf({ stars = 1, level = 1, xp = 0, orders = "StayOut" }, 2), "StayOut")
			expect.equal(CrewConfig.orderOf({ stars = 1, level = 1, xp = 0, orders = "StayOut" }, 4), "Guard")
			expect.equal(CrewConfig.orderOf({ stars = 1, level = 1, xp = 0, orders = "Nonsense" }, 1), "Follow")
		end)

		t.test("gear follows the trade-off: melee-only members get the Crowbar, no guns; Glitch no melee", function()
			expect.equal(CrewConfig.defaultGear("Knuckles"), "Crowbar")
			expect.equal(CrewConfig.defaultGear("Rookie"), nil)
			expect.truthy(CrewConfig.gearFits("Knuckles", "Melee"))
			expect.falsy(CrewConfig.gearFits("Knuckles", "Pistol"))
			expect.falsy(CrewConfig.gearFits("Glitch", "Melee"))
			expect.truthy(CrewConfig.gearFits("Glitch", "Shotgun"))
			expect.truthy(CrewConfig.gearFits("Rookie", "Melee"))
			expect.truthy(CrewConfig.gearFits("Rookie", "AutoRifle"))
			for key, rule in CrewConfig.GEAR_RULE do -- every rule names a real character whose trade-off says so
				local minus = string.lower(CrewConfig.byKey[key].minus)
				expect.truthy(if rule == "Melee" then string.find(minus, "gun") or string.find(minus, "melee only") else string.find(minus, "no melee"))
			end
		end)

		t.test("weapons (2026-12-08 evening): each Legendary's own, real and fitting; one member per weapon; melee swings in reach", function()
			for _, c in CrewConfig.CHARACTERS do
				local own = CrewConfig.OWN_WEAPON[c.key]
				expect.equal(own ~= nil, c.rarity == "Legendary")
				if own then
					local SS = game:GetService("ServerStorage")
					local tool = SS.Weapons:FindFirstChild(own) or SS.CrewWeapons:FindFirstChild(own)
					expect.truthy(tool and tool:IsA("Tool"))
					expect.truthy(CrewConfig.gearFits(c.key, tool:GetAttribute("Category")))
					expect.equal(CrewConfig.defaultGear(c.key), own)
				end
			end
			local roster = { Rookie = { stars = 1, level = 1, xp = 0, gear = "AK47" }, Brick = { stars = 1, level = 1, xp = 0 },
				Glitch = { stars = 1, level = 1, xp = 0, gear = "Glock 17" } }
			expect.equal(CrewConfig.giveGear(roster, "Brick", "AK47"), "Rookie")
			expect.equal(roster.Brick.gear, "AK47")
			expect.equal(roster.Rookie.gear, nil)
			expect.equal(CrewConfig.giveGear(roster, "Rookie", "Deagle"), nil)
			local saved = { Rookie = { stars = 1, level = 1, xp = 0, gear = "AK47" }, Brick = { stars = 1, level = 1, xp = 0, gear = "AK47" } }
			CrewConfig.oneEach(saved, { "Brick", "", "", "", "" })
			expect.equal(saved.Brick.gear, "AK47") -- the slotted one keeps it
			expect.equal(saved.Rookie.gear, nil)
			local crowbar = game:GetService("ServerStorage").Weapons.Crowbar
			local ai = setmetatable({ weapon = crowbar, config = { engageRangeFraction = 0.1 } }, EnemyAI)
			expect.truthy(ai:_engageRange() >= 5) -- the gunman's 0.1 would be 0.6 studs: never in reach
		end)

		t.test("turf blocks (2026-12-08 evening): each turf a box with its gang's pad inside; a gang keeps to its box", function()
			local keepOut = workspace:FindFirstChild("PatrolKeepOut")
			local pads = workspace:FindFirstChild("EnemySpawns")
			if keepOut and pads then -- (the city place only)
				for _, def in CrewConfig.TURFS do
					local region = keepOut:FindFirstChild(def.region)
					local pad = pads:FindFirstChild((def.region:gsub("^GangTurf_", "")))
					expect.truthy(region and pad)
					local at = region.CFrame:PointToObjectSpace(pad.Position)
					expect.truthy(math.abs(at.X) <= region.Size.X / 2 and math.abs(at.Z) <= region.Size.Z / 2)
					expect.truthy(region.Size.X <= 300 and region.Size.Z <= 520) -- a block, not the old 400 x 400 squares
				end
			end
			local ai = setmetatable({ spawnPosition = Vector3.zero, config = { leashRadius = 70,
				leashBox = { cframe = CFrame.new(), half = Vector3.new(10, 0, 20) } } }, EnemyAI)
			expect.equal(ai:_leashed(Vector3.new(50, 3, 0)), Vector3.new(10, 3, 0))
			expect.equal(ai:_leashed(Vector3.new(-5, 3, 15)), Vector3.new(-5, 3, 15))
			expect.equal(ai:_leashed(Vector3.new(-30, 0, -60)), Vector3.new(-10, 0, -20))
		end)

		t.test("levels (B5): XP fills levels to the rarity cap; training cost and time grow by level; stats by level and stars", function()
			local m = { stars = 1, level = 1, xp = 0 }
			expect.equal(CrewConfig.xpToNext(1), 75)
			expect.equal(CrewConfig.addXp(m, "Rookie", 74), 0)
			expect.equal(CrewConfig.addXp(m, "Rookie", 1), 1)
			expect.equal(m.level, 2)
			expect.equal(m.xp, 0)
			expect.equal(CrewConfig.addXp(m, "Rookie", 100 + 125), 2) -- (2 to 3 takes 100, 3 to 4 takes 125)
			expect.equal(m.level, 4)
			local capped = { stars = 1, level = 19, xp = 0 }
			CrewConfig.addXp(capped, "Rookie", 100000)
			expect.equal(capped.level, 20)
			expect.equal(capped.xp, 0)
			expect.equal(CrewConfig.addXp(capped, "Rookie", 50), 0)
			expect.equal(CrewConfig.capOf("Titan"), 40)
			expect.equal(CrewConfig.trainCost("Brick", 3), 450)
			expect.equal(CrewConfig.trainCost("Rookie", 3), 225) -- "Cheap to upgrade"
			expect.equal(CrewConfig.trainCost("TheBoss", 2), 3600) -- "Expensive to upgrade"
			expect.equal(CrewConfig.trainSeconds(1), 120)
			expect.equal(CrewConfig.trainSeconds(19), 2280)
			expect.equal(CrewConfig.rushCost(61), 120)
			expect.equal(CrewConfig.rushCost(-5), 0)
			expect.equal(CrewConfig.statMult(1, 1), 1)
			expect.truthy(math.abs(CrewConfig.statMult(11, 3) - 1.5) < 1e-9)
		end)

		t.test("faces (2026-12-08): a hit beats an ability beats a fight; a pose sets the controls, a blink shuts both eyes", function()
			local Faces = require(game:GetService("ReplicatedStorage").Crew.Faces)
			expect.equal(Faces.mood(1, 2, 2, true), "wince")
			expect.equal(Faces.mood(1, 0, 2, true), "grin")
			expect.equal(Faces.mood(1, 0, 0, true), "frown")
			expect.equal(Faces.mood(1, 0, 0, false), "neutral")
			local model = Instance.new("Model")
			local head = Instance.new("Part")
			head.Name = "Head"
			head.Parent = model
			local controls = Instance.new("FaceControls")
			controls.Parent = head
			expect.falsy(Faces.pose(model, "smile")) -- not a crew face (no OwnFace): left alone
			head:SetAttribute("OwnFace", true)
			expect.truthy(Faces.pose(model, "smile"))
			expect.truthy(math.abs(controls.LeftLipCornerPuller - 0.7) < 1e-3 and controls.LeftEyeClosed == 0)
			expect.truthy(Faces.pose(model, "frown", true))
			expect.truthy(controls.LeftLipCornerPuller == 0 and controls.LeftBrowLowerer > 0.5)
			expect.truthy(controls.LeftEyeClosed == 1 and controls.RightEyeClosed == 1)
			model:Destroy()
		end)

		t.test("accessories: no hair or accessory id on two characters, valid fields (2026-12-09; 3D clothes 2026-12-24)", function()
			local owner: { [number]: string } = {}
			local slots = { "h", "hat", "face", "neck" }
			for key, look in Looks do
				for field in look :: any do
					expect.truthy(table.find(slots, field) or table.find({ "head", "skin", "width", "height", "body", "tint", "fit" }, field))
				end
				for _, slot in slots do
					local value = (look :: any)[slot]
					for _, id in (if type(value) == "table" then value elseif value then { value } else {}) do
						expect.truthy(type(id) == "number" and id > 0)
						expect.equal(owner[id], nil) -- (the developer: "must not have the same accessories from other crew")
						owner[id] = key
					end
				end
			end
		end)

		t.test("characters (B6): a look and a sane trait each, no look a civilian's; stats with the trait and The Boss", function()
			local clothes = game:GetService("ServerStorage").CrewClothes
			local meshes, looks = {}, 0
			for _ in Looks do
				looks += 1
			end
			expect.equal(looks, #CrewConfig.CHARACTERS)
			expect.equal(#clothes:GetChildren(), #CrewConfig.CHARACTERS)
			for _, character in CrewConfig.CHARACTERS do
				local look = Looks[character.key]
				expect.truthy(look and look.skin and typeof(look.head) == "number") -- (h nil: bald)
				local worn = clothes:FindFirstChild(character.key) -- its own 3D clothes, textured (2026-12-24)
				local mesh = worn and worn:FindFirstChild("Handle")
				expect.truthy(mesh and mesh:IsA("MeshPart") and mesh.TextureID ~= "" and typeof(worn:GetAttribute("Rise")) == "number")
				expect.falsy(meshes[mesh.MeshId])
				meshes[mesh.MeshId] = true
				local Lines = require(ReplicatedStorage.Crew.Lines) :: any
				expect.truthy(Lines[character.key] and Lines[character.key].Recruit)
				local trait = CrewConfig.trait(character.key) :: any
				for _, field in { "hp", "damage", "speed", "accuracy" } do
					local value = trait[field] or 1
					expect.truthy(value >= 0.5 and value <= 3)
				end
			end
			local health, damage = CrewConfig.memberStats("Titan", 1, 1)
			expect.equal(health, 2.5)
			expect.equal(damage, 1.5)
			health, damage = CrewConfig.memberStats("Rookie", 1, 1, true) -- The Boss out: the others hit harder
			expect.equal(health, 1)
			expect.truthy(math.abs(damage - 1.15) < 1e-9) -- (Config.BOSS_DAMAGE, as a number so a lift of 1 fails)
			health, damage = CrewConfig.memberStats("TheBoss", 1, 1, true) -- (not The Boss himself)
			expect.equal(damage, 1)
			expect.truthy(CrewConfig.trait("Penny").noFight and CrewConfig.trait("Professor").noFight) -- "Can't fight"
			expect.truthy(CrewConfig.trait("Dozer").taunt and CrewConfig.trait("Echo").taunt)
			for key in CrewConfig.ABILITY_LIVE do
				expect.truthy(CrewConfig.byKey[key] and CrewConfig.byKey[key].ability)
			end
		end)
		t.test("clip abilities: Knuckles stuns every third swing; Ghost hidden is left alone; every ability line built", function()
			local CrewAbilities = require(ServerScriptService.Crew.CrewAbilities)
			local member = {}
			local hits = {}
			for i = 1, 6 do
				hits[i] = CrewAbilities.countSwing(member)
			end
			expect.truthy(not hits[1] and not hits[2] and hits[3] and not hits[4] and not hits[5] and hits[6])
			local offender, crew = npc("Criminal"), npc("Crew")
			expect.truthy(fakeEnemy(offender):_hostileTo(crew))
			crew:SetAttribute("CrewHidden", true)
			expect.equal(fakeEnemy(offender):_hostileTo(crew), false)
			-- Agent 47's ghost (2026-12-07 night): a Ghosted character is noticed by nobody, even crouched next to them
			local Stealth = require(ServerScriptService.Movement.Scripts.Stealth)
			local body = Instance.new("Model")
			body:SetAttribute("StealthRange", 20)
			expect.equal(Stealth.noticeRange(body, 100), 20)
			body:SetAttribute("Ghosted", true)
			expect.equal(Stealth.noticeRange(body, 100), 0)
			body:Destroy()
			for _, def in CrewConfig.CHARACTERS do
				if def.ability then
					expect.truthy(CrewConfig.ABILITY_LIVE[def.key])
				end
			end
		end)
		t.test("crew line-up: slots first, then yours, then the rest by rarity; the camera centres the box in the free rectangle and fits it", function()
			local CrewStage = require(ReplicatedStorage.Crew.CrewStage)
			local view, lo, hi = Vector2.new(1000, 500), Vector2.new(0, 60), Vector2.new(420, 380)
			local center, look = Vector3.new(10, 5, -3), Vector3.new(0, -0.15, -1).Unit
			local cf = CrewStage.frame(center, Vector2.new(16, 6), look, lo, hi, view, 40)
			local f = (view.Y / 2) / math.tan(math.rad(20))
			local function screen(p: Vector3): Vector2
				local q = cf:PointToObjectSpace(p)
				return view / 2 + Vector2.new(f * q.X / -q.Z, -f * q.Y / -q.Z)
			end
			expect.truthy((screen(center) - (lo + hi) / 2).Magnitude < 0.5) -- off the middle of the screen, in the rectangle's
			local left, right = screen(center - cf.RightVector * 16), screen(center + cf.RightVector * 16)
			expect.truthy(left.X >= lo.X - 0.5 and right.X <= hi.X + 0.5)
			expect.truthy(cf.LookVector:Dot(look) > 0.999)
			local line = CrewStage.order({ "Brick", "", "Goldie", "", "" }, { Brick = {}, Goldie = {}, Titan = {} }, function(slot)
				return slot <= 2
			end)
			expect.equal(line[1].key, "Brick")
			expect.truthy(line[2].slot == 2 and line[2].key == nil and not line[2].locked) -- open and empty
			expect.truthy(line[3].slot == 3 and line[3].key == nil and line[3].locked) -- shut: Goldie in it does not count
			expect.equal(#line, CrewConfig.SLOTS + #CrewConfig.CHARACTERS - 1) -- everyone once, Brick at his slot
			expect.equal(CrewConfig.byKey[line[6].key].rarity, "Legendary")
			expect.equal(CrewConfig.byKey[line[#line].key].rarity, "Common")
			for _, entry in line do
				if entry.slot == nil then
					expect.equal(entry.locked, entry.key ~= "Goldie" and entry.key ~= "Titan")
				end
			end
		end)

		-- (2026-12-08, crew polish) the shared copy the crate, the crew menu and the admin tab show
		t.test("Portrait: a copy stands on the origin facing -Z, its root anchored when animated; none for an unknown key", function()
			local Portrait = require(ReplicatedStorage.Crew.Portrait)
			expect.equal(Portrait.copy("NoSuchKey", true), nil)
			local looks = ReplicatedStorage:FindFirstChild("CrewLooks")
			local key = "BigTony"
			if not (looks and looks:FindFirstChild("Crew_" .. key)) then
				return -- (the looks are built at server start: none in a bare run)
			end
			local model, lift = Portrait.copy(key, true)
			expect.truthy(model)
			local m = model :: Model
			m:PivotTo(lift)
			local box, size = m:GetBoundingBox()
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
			expect.truthy(math.abs(box.Position.Y - size.Y / 2) < 0.6) -- the feet at 0 (within the shoe soles)
			expect.truthy(root.CFrame.LookVector:Dot(Vector3.new(0, 0, -1)) > 0.99)
			expect.truthy(root.Anchored)
			expect.falsy((m:FindFirstChild("Head") :: BasePart).Anchored)
			expect.equal((m:FindFirstChildOfClass("Humanoid") :: Humanoid).DisplayDistanceType, Enum.HumanoidDisplayDistanceType.None)
			m:Destroy()
		end)

		-- (2026-12-08 evening) the menu's icon tiles come from one list; civilians wear the crew's animated heads
		t.test("icons and civilian faces (2026-12-08 evening): MENU names real icons; every pose is real FACS; civilian moods", function()
			local CrewConfig = require(ReplicatedStorage.Crew.Config)
			local Icons = require(ReplicatedStorage.UI.Icons)
			for _, key in { "Follow", "Guard", "Hold", "StayOut", "Nearest", "Police", "Gangs", "Weakest", "Protect", "Rename",
				"Gear", "Own", "Train", "Training", "Swap", "Buy", "Recruit", "Fire" } do
				local entry = CrewConfig.MENU[key]
				expect.truthy(entry and typeof(Icons[entry.icon]) == "string")
			end
			for _, key in CrewConfig.ORDERS do
				expect.truthy(CrewConfig.MENU[key])
			end
			for _, key in CrewConfig.TARGETS do
				expect.truthy(CrewConfig.MENU[key])
			end
			local Faces = require(ReplicatedStorage.Crew.Faces)
			local controls = Instance.new("FaceControls")
			for _, pose in Faces.POSES do
				for prop, value in pose do
					expect.truthy(pcall(function()
						(controls :: any)[prop] = value
					end))
				end
			end
			controls:Destroy()
			local civ = Instance.new("Model")
			civ:SetAttribute("CivMood", "grumpy")
			expect.equal(Faces.civilian(10, 0, civ), "grumpy")
			civ:SetAttribute("Act", "laugh")
			expect.equal(Faces.civilian(10, 0, civ), "smile")
			civ:SetAttribute("Scared", true)
			expect.equal(Faces.civilian(10, 0, civ), "scared")
			expect.equal(Faces.civilian(10, 11, civ), "wince")
			civ:SetAttribute("Scared", false)
			civ:SetAttribute("Act", nil)
			civ:SetAttribute("CivMood", "shy")
			expect.equal(Faces.civilian(10, 0, civ), "tired")
			civ:Destroy()
		end)
		t.test("marketplace heads (2026-12-08 night): crew and civilian heads apart; looks' heads on the neck; workers wear one", function()
			local CrewConfig = require(ReplicatedStorage.Crew.Config)
			local CivilianService = require(game:GetService("ServerScriptService").Civilians.CivilianService) :: any
			local Faces = require(ReplicatedStorage.Crew.Faces)
			local crew = {}
			for _, look in Looks do -- (a face may repeat among the crew: developer, 2026-12-23)
				crew[look.head] = true
			end
			for _, list in CivilianService.HEADS do
				for _, id in list do
					expect.falsy(crew[id]) -- a civilian never wears a crew member's face
				end
			end
			for _ = 1, 20 do
				local f, n = CivilianService.headFor("f"), CivilianService.headFor(nil)
				expect.truthy(table.find(CivilianService.HEADS.f, f) or table.find(CivilianService.HEADS.n, f))
				expect.truthy(table.find(CivilianService.HEADS.n, n))
			end
			local looks = game:GetService("ServerStorage"):FindFirstChild("CrewLooks")
			expect.truthy(looks)
			for _, model in if looks then looks:GetChildren() else {} do
				local head, torso = model:FindFirstChild("Head") :: BasePart, model:FindFirstChild("UpperTorso") :: BasePart
				local a, b = torso:FindFirstChild("NeckRigAttachment") :: Attachment, head:FindFirstChild("NeckRigAttachment") :: Attachment
				expect.truthy((head.Position - (torso.CFrame * a.CFrame * b.CFrame:Inverse()).Position).Magnitude < 0.05)
				for _, joint in model:GetDescendants() do
					if joint:IsA("RigidConstraint") and joint.Attachment0 and joint.Attachment1
						and (joint.Attachment0.Parent == head or joint.Attachment1.Parent == head) then
						expect.truthy((joint.Attachment0.WorldPosition - joint.Attachment1.WorldPosition).Magnitude < 0.05) -- hats on the head
					end
				end
			end
			local workers = 0
			for _, tag in { "Cashier", "SlowFoodsManager", "Gas2GoCashier", "BankClerk", "CasinoCashier", "NewsWorker" } do
				for _, model in CollectionService:GetTagged(tag) do
					local head = model:FindFirstChild("Head")
					if model:IsDescendantOf(workspace) and head then
						workers += 1
						expect.truthy(head:GetAttribute("OwnFace") and head:FindFirstChildOfClass("FaceControls"))
					end
				end
			end
			expect.truthy(workers > 0)
			local worker = Instance.new("Model") -- (no CivMood, no Faction: a worker's face)
			expect.equal(Faces.civilian(10, 0, worker), "neutral")
			worker:SetAttribute("Scared", true)
			expect.equal(Faces.civilian(10, 0, worker), "scared")
			worker:Destroy()
		end)
		t.test("weapon holds (2026-12-09): each fighter its own Hold (+ Fire) for what it may carry; apply swaps a clone's", function()
			local ServerStorage = game:GetService("ServerStorage")
			local WeaponAnims = require(ServerScriptService.Crew.WeaponAnims)
			local Config = require(ReplicatedStorage.Crew.Config)
			local seen = {}
			for _, c in Config.CHARACTERS do
				local row = WeaponAnims.CLIPS[c.key]
				local own = Config.OWN_WEAPON[c.key]
				if Config.trait(c.key).noFight then
					expect.equal(row, nil)
				elseif own then -- a Legendary: its own weapon's pair only
					local tool = ServerStorage.Weapons:FindFirstChild(own) or ServerStorage.CrewWeapons:FindFirstChild(own)
					local category = tool:GetAttribute("Category")
					local hold, fire = WeaponAnims.of(c.key, category)
					expect.truthy(hold)
					expect.equal(fire ~= nil, category ~= "Melee")
					local count = 0
					for _ in row do
						count += 1
					end
					expect.equal(count, 1)
				else
					local rule = Config.GEAR_RULE[c.key]
					local guns, melee = rule ~= "Melee", rule ~= "Guns"
					local h1, f1 = WeaponAnims.of(c.key, "AutoRifle")
					local h2, f2 = WeaponAnims.of(c.key, "Pistol")
					local h3, f3 = WeaponAnims.of(c.key, "Melee")
					expect.equal(h1 ~= nil and f1 ~= nil, guns)
					expect.equal(h2 ~= nil and f2 ~= nil, guns)
					expect.equal(h3 ~= nil and f3 == nil, melee)
					local shotgun = WeaponAnims.of(c.key, "Shotgun")
					expect.equal(shotgun, h1)
					expect.equal((WeaponAnims.of(c.key, "Launcher")), nil)
				end
				for _, pair in row or {} do
					for _, id in pair do
						expect.truthy(id:match("^rbxassetid://%d+$") and not seen[id])
						seen[id] = true
					end
				end
			end
			local ak = ServerStorage.Weapons.AK47:Clone()
			local hold, fire = WeaponAnims.of("Vinnie", "AutoRifle")
			expect.truthy(WeaponAnims.apply("Vinnie", ak))
			expect.equal(ak.Animations.Idle.AnimationId, hold)
			expect.equal(ak.Animations.Shoot.AnimationId, fire)
			expect.truthy(ServerStorage.Weapons.AK47.Animations.Idle.AnimationId ~= hold) -- the source Tool untouched
			ak:Destroy()
			-- the free pistol a crew look came with has no Category: the armoury's M1911 gives it
			local bare = ServerStorage.CrewLooks.Crew_Vinnie:FindFirstChild("M1911"):Clone()
			expect.equal(bare:GetAttribute("Category"), nil)
			expect.truthy(WeaponAnims.apply("Vinnie", bare))
			expect.equal(bare.Animations.Idle.AnimationId, (WeaponAnims.of("Vinnie", "Pistol")))
			bare:Destroy()
			for _, tool in ServerStorage.Weapons:GetChildren() do
				if tool:GetAttribute("Category") == "Launcher" then
					local copy = tool:Clone()
					expect.equal(WeaponAnims.apply("Vinnie", copy), false)
					copy:Destroy()
				end
			end
		end)
	end)
	EnemyAI.crewWanted = savedWanted
	EnemyAI.crewMayFightGuard = savedGuardRule
	for _, model in made do
		model:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

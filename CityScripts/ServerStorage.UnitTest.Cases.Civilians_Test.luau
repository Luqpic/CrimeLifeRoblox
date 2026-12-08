-- Civilians (2026-12-03): the stored avatar pool, the lines (player-facing: no " - "), the clip ids, the landmarks'
-- steps and props, the spawn spacing, the counter queues (join in order, a full queue refuses, leaving moves
-- everyone behind up), and a player's talk kept clear of walkers. Pure: no civilian is spawned.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local AvatarPool = require(ServerScriptService.Civilians.AvatarPool)
	local CivilianService = require(ServerScriptService.Civilians.CivilianService)
	local expect = t.expect

	t.test("the pool holds distinct screened players and unique catalog outfits", function()
		local seen = {}
		for _, id in AvatarPool.users do
			expect.equal(type(id) == "number" and id > 0 and id % 1 == 0, true)
			expect.equal(seen[id], nil)
			seen[id] = true
		end
		local shirts, pants = {}, {}
		for _, o in AvatarPool.outfits do
			-- a full classic outfit: a shirt, pants and a hair, every shirt and pants worn by one outfit only
			for _, key in { "s", "p", "h" } do
				expect.equal(type(o[key]) == "number" and o[key] > 0, true)
			end
			expect.equal(o.style == "f" or o.style == "m", true)
			expect.equal(shirts[o.s], nil)
			expect.equal(pants[o.p], nil)
			shirts[o.s], pants[o.p] = true, true
		end
		expect.equal(#AvatarPool.users + #AvatarPool.outfits >= 150, true)
		expect.equal(#CivilianService._entries(), #AvatarPool.users + #AvatarPool.outfits)
	end)

	t.test("a new civilian never wears a live look or hair, the least recently seen first", function()
		local a = { key = "o1", hairs = { "mesh10" }, usedAt = 5 }
		local b = { key = "o2", hairs = { "mesh10" }, usedAt = 1 } -- the same style as a, in another colour
		local c = { key = "u3", hairs = { "mesh20", "mesh30" }, usedAt = 9 }
		local d = { key = "o4", hairs = {}, usedAt = 2 }
		local looks = { a, b, c, d } :: any
		expect.equal(CivilianService._pickLook(looks, {}), b) -- oldest
		expect.equal(CivilianService._pickLook(looks, { { look = b } }), d) -- a shares b's hair
		expect.equal(CivilianService._pickLook(looks, { { look = b }, { look = d } }), c)
		expect.equal(CivilianService._pickLook(looks, { { look = a }, { look = c }, { look = d } }), nil)
	end)

	t.test("names are full, unique among the live and fit the look", function()
		local live = {}
		for i = 1, 60 do
			local style = ({ "f", "m", nil :: any })[i % 3 + 1]
			local name = CivilianService._pickName(live, style)
			local first = string.match(name, "^%a+")
			local fits = table.find(CivilianService.FIRST.n, first) ~= nil
				or (style ~= nil and table.find(CivilianService.FIRST[style], first) ~= nil)
			expect.equal(fits, true)
			expect.equal(string.match(name, "^%a+ %a+$") ~= nil, true)
			for _, civ in live do
				expect.equal(civ.name ~= name, true)
			end
			table.insert(live, { name = name })
		end
	end)

	t.test("no line uses a dash as punctuation", function()
		for key, lines in CivilianService.LINES do
			expect.equal(#lines > 0, true)
			for _, line in lines do
				expect.equal(string.find(line, " - ", 1, true), nil)
			end
		end
	end)

	t.test("every clip is an asset id, and every landmark's steps, lines and props exist", function()
		for key, id in CivilianService.CLIPS do
			expect.equal(string.match(id, "^%d+$") ~= nil and id ~= "0", true)
		end
		for _, spec in CivilianService.PROPS do
			-- (a worn prop, the backpack, has no hold clip: 2026-12-05 night; the phone walks on its own gait: 2026-12-08)
			expect.equal(if spec.clip == nil then spec.worn == true or spec.gait ~= nil else CivilianService.CLIPS[spec.clip] ~= nil, true)
		end
		-- the walks (2026-12-08, marketplace packs): idle, walk and run, asset ids
		local gaits = table.clone(CivilianService.GAITS)
		table.insert(gaits, CivilianService.PHONE_GAIT)
		for _, gait in gaits do
			expect.equal(#gait, 3)
			for _, id in gait do
				expect.equal(string.match(id, "^%d+$") ~= nil, true)
			end
		end
		local props = game:GetService("ServerStorage"):FindFirstChild("CivilianProps")
		for name in CivilianService.PROPS do
			expect.equal(props ~= nil and props:FindFirstChild(name) ~= nil, true) -- its template exists
		end
		local share = 0
		for _, entry in CivilianService.CARRY do
			expect.equal(CivilianService.PROPS[entry[1]] ~= nil, true)
			share += entry[2]
		end
		expect.equal(share > 0.3 and share < 0.9, true) -- most, not all, carry something
		local steps = { queue = true, seat = true, browse = true, look = true, machine = true, pump = true }
		for loc, lm in CivilianService.LANDMARKS do
			expect.equal(CivilianService.LINES[loc] ~= nil, true)
			expect.equal(lm.noStaff == true or CivilianService.LINES["staff" .. loc] ~= nil, true)
			expect.equal(lm.take == nil or CivilianService.PROPS[lm.take] ~= nil, true)
			for _, step in lm.steps do
				local names = string.match(step, "^([%a|]+)%??$") or "" -- "a|b": one of them
				for _, name in string.split(names, "|") do
					expect.equal(steps[name] == true, true)
				end
			end
			expect.equal(not table.find(lm.steps, "browse") or lm.racks ~= nil, true) -- browsing needs racks
			expect.equal(not table.find(lm.steps, "pump?") or lm.pumps ~= nil, true)
		end
		-- about half the Casino's visitors start on a couch (developer, 2026-12-03: picker "About half lounge")
		expect.equal(CivilianService.LANDMARKS.Casino.steps[1], "seat|machine")
	end)

	-- 2026-12-03: the nav mesh routed walk-ins to the casino's south lounges along its divider walls' tops (walkers never
	-- jump); only a walk on foot counts. The north lounge's couch end is reachable, the south lounge's table is not.
	t.test("a walk that climbs the furniture is not on foot", function()
		local foyer = Vector3.new(-715, 4, 2798)
		expect.equal(CivilianService._reachable(foyer, Vector3.new(-763, 4, 2791)), true)
		expect.equal(CivilianService._reachable(foyer, Vector3.new(-757, 4, 2768)), false)
	end)

	t.test("spawns keep their distance", function()
		local civs = CivilianService.civs
		local fake = { dead = false, root = { Position = Vector3.new(0, 0, 0) } }
		table.insert(civs, fake)
		local ok, err = pcall(function()
			expect.equal(CivilianService._spaced(10, 10), false)
			expect.equal(CivilianService._spaced(100, 0), true)
		end)
		table.remove(civs, table.find(civs, fake))
		assert(ok, err)
	end)

	t.test("a queue fills in order, refuses when full, and moves up", function()
		local q = { key = "q", loc = "Bank", staff = Instance.new("Model"), look = Vector3.zAxis,
			spots = { Vector3.zero, Vector3.zAxis, Vector3.zAxis * 2 }, members = {} }
		local a, b, c, d = {}, {}, {}, {}
		expect.equal(CivilianService._joinQueue(q :: any, a), 1)
		expect.equal(CivilianService._joinQueue(q :: any, b), 2)
		expect.equal(CivilianService._joinQueue(q :: any, c), 3)
		expect.equal(CivilianService._joinQueue(q :: any, d), nil)
		CivilianService._leaveQueue(a)
		expect.equal(table.find(q.members, b), 1)
		expect.equal(table.find(q.members, c), 2)
		expect.equal((a :: any).queue, nil)
		expect.equal(CivilianService._joinQueue(q :: any, d), 3)
	end)

	-- 2026-12-03: react called playCivilian before its local was declared (a nil call on every civilian hit, found in Play)
	t.test("a hit civilian plays one of its own hit or flinch clips, never the stagger", function()
		local CollectionService = game:GetService("CollectionService")
		local HitReaction = require(game:GetService("ServerScriptService").Enemy.Scripts.HitReaction)
		local Clips = require(game:GetService("ReplicatedStorage").Combat.Clips)
		local own = {}
		for _, use in { "CivHit1", "CivHit2", "CivHit3", "CivFlinch1", "CivFlinch2" } do
			own[Clips.id(use) :: string] = true
		end
		local model = Instance.new("Model")
		model.Name = "_CivHitTest"
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Anchored = true
		root.CanCollide = false
		root.Transparency = 1
		root.Position = Vector3.new(0, -400, 0)
		root.Parent = model
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
		Instance.new("Animator").Parent = humanoid
		model.PrimaryPart = root
		CollectionService:AddTag(model, "Civilian")
		model.Parent = workspace
		for _, headshot in { false, true } do
			HitReaction.react(humanoid, root.Position + Vector3.new(0, 0, 30), nil, headshot, nil, nil)
		end
		local mine, other = 0, 0
		for _, track in humanoid.Animator:GetPlayingAnimationTracks() do
			if own[track.Animation.AnimationId] then
				mine += 1
			else
				other += 1
			end
		end
		model:Destroy()
		expect.equal(mine >= 1, true)
		expect.equal(other, 0)
	end)

	t.test("a walker stops short of a player's talk ahead of it, never one behind or far off", function()
		local civs = CivilianService.civs
		local talker = { root = { Position = Vector3.new(0, 0, 0) }, mode = "talk", dead = false, data = { player = {} } }
		local walker = { root = { Position = Vector3.new(6, 0, 0) }, mode = "normal", dead = false, data = {} }
		table.insert(civs, talker)
		table.insert(civs, walker)
		expect.equal(CivilianService._talkInWay(walker, Vector3.new(-20, 0, 0)), Vector3.new(0, 0, 0)) -- heading into it
		expect.equal(CivilianService._talkInWay(walker, Vector3.new(30, 0, 0)), nil) -- walking away from it
		walker.root = { Position = Vector3.new(15, 0, 0) }
		expect.equal(CivilianService._talkInWay(walker, Vector3.new(-20, 0, 0)), nil) -- not near yet
		talker.mode = "normal"
		walker.root = { Position = Vector3.new(6, 0, 0) }
		expect.equal(CivilianService._talkInWay(walker, Vector3.new(-20, 0, 0)), nil) -- no talk, no detour
		table.remove(civs, table.find(civs, walker))
		table.remove(civs, table.find(civs, talker))
	end)

	-- 2026-12-03 (developer: "holding a melee weapon around civilians also make them scared"): a melee weapon out
	-- (a tool with the Blaster's damage and meleeHitEffect) within 12 studs puts calm civilians' hands up; one already
	-- fleeing, cowering, calling or talking keeps what it does. A gun is not a melee weapon.
	t.test("a melee weapon out close by scares calm civilians", function()
		local PoliceBrain = require(game:GetService("ServerScriptService").Wanted.PoliceBrain)
		expect.equal(CivilianService._scaredByMelee("normal", 8), true)
		expect.equal(CivilianService._scaredByMelee("duck", 12), true) -- refreshed while it lasts
		expect.equal(CivilianService._scaredByMelee("normal", 12.5), false) -- too far
		for _, busy in { "cower", "flee", "call", "talk" } do
			expect.equal(CivilianService._scaredByMelee(busy, 4), false)
		end
		local character = Instance.new("Model")
		local tool = Instance.new("Tool")
		tool:SetAttribute("damage", 20)
		tool.Parent = character
		local player = { Character = character }
		expect.equal(PoliceBrain.hasMelee(player :: any), false) -- a gun
		tool:SetAttribute("meleeHitEffect", "Slash")
		expect.equal(PoliceBrain.hasMelee(player :: any), true)
		tool.Parent = nil
		expect.equal(PoliceBrain.hasMelee(player :: any), false) -- put away
		character:Destroy()
		tool:Destroy()
	end)
end

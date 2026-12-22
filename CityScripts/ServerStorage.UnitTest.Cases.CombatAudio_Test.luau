-- The combat sound overhaul (2026-12-17 later): ReplicatedStorage.Combat.CombatAudio. Run on the server: every sound here
-- plays at volume 0, far up in the sky, and the pool's attachments are removed at the end.
return function(t)
	local SoundService = game:GetService("SoundService")
	local Workspace = game:GetService("Workspace")
	local CombatAudio = require(game:GetService("ReplicatedStorage").Combat.CombatAudio)
	local expect = t.expect
	local SKY = Vector3.new(0, 7000, 0)
	local QUIET = { volume = 0, force = true }

	-- every CombatAudio.play call while `fn` runs: { name, opts }
	local function spy(fn: () -> ()): { { any } }
		local calls = {}
		local real = CombatAudio.play
		CombatAudio.play = function(name, at, opts)
			table.insert(calls, { name, opts or {} })
			return nil
		end
		local ok, err = pcall(fn)
		CombatAudio.play = real
		if not ok then
			error(err, 0)
		end
		return calls
	end
	local function names(calls: { { any } }): string
		local out = {}
		for _, c in calls do
			table.insert(out, c[1])
		end
		return table.concat(out, ",")
	end
	local function poolSize(): number
		local n = 0
		for _, c in Workspace.Terrain:GetChildren() do
			if c.Name == "CombatAudio" then
				n += 1
			end
		end
		return n
	end
	local function aim(at: Vector3)
		local cam = Workspace.CurrentCamera :: Camera
		cam.CFrame = CFrame.new(at)
	end

	t.test("every set's group is in the mix, every take has an id and a level in range", function()
		for name, set in CombatAudio.SETS do
			expect.truthy(CombatAudio.group(set.group) ~= nil)
			for _, take in set.takes do
				expect.truthy(take.id ~= nil and take.id ~= "" and take.id ~= 0)
				if take.rms then
					local level = 10 ^ ((set.target - take.rms) / 20)
					if level < 0.02 or level > 8 then
						error(name .. ": a take's level is out of range: " .. level)
					end
				end
			end
		end
		local main = SoundService:FindFirstChild("Main") :: SoundGroup
		expect.truthy(main.Combat.Far:FindFirstChild("Air") ~= nil)
		expect.truthy(main.Ambience:FindFirstChild("Duck") ~= nil)
		expect.equal((main.Ambience.Duck :: CompressorSoundEffect).SideChain, main.Combat)
	end)

	t.test("a take is levelled to its set's target, and the same take never plays twice running", function()
		local s = CombatAudio.play("FleshBullet", SKY, { force = true, volume = 1 }) :: Sound
		expect.truthy(s ~= nil)
		-- (-20 target over -14.2..-15.2 measured)
		expect.truthy(s.Volume > 0.5 and s.Volume < 0.6)
		s:Stop()
		local last = nil
		for _ = 1, 20 do
			local sound = CombatAudio.play("Concrete", SKY, QUIET) :: Sound
			expect.truthy(sound.SoundId ~= last)
			last = sound.SoundId
		end
	end)

	t.test("a set keeps its gap (full auto never stacks); force plays through it", function()
		CombatAudio.play("Ricochet", SKY, QUIET)
		expect.equal(CombatAudio.play("Ricochet", SKY, { volume = 0 }), nil)
		expect.truthy(CombatAudio.play("Ricochet", SKY, QUIET) ~= nil)
	end)

	t.test("the pool never grows past its cap: a full pool takes over its oldest sound", function()
		local cap = CombatAudio.POOL_3D
		CombatAudio.POOL_3D = math.max(poolSize(), 4)
		local ok, err = pcall(function()
			for _ = 1, 30 do
				expect.truthy(CombatAudio.play("Concrete", SKY, QUIET) ~= nil)
			end
			expect.truthy(poolSize() <= CombatAudio.POOL_3D)
		end)
		CombatAudio.POOL_3D = cap
		if not ok then
			error(err, 0)
		end
	end)

	t.test("gore sets are silent with Gore off; a body hit falls back to the thud", function()
		local real = CombatAudio.goreOn
		CombatAudio.goreOn = function()
			return false
		end
		local ok, err = pcall(function()
			expect.equal(CombatAudio.play("Sever", SKY, QUIET), nil)
			expect.equal(CombatAudio.play("FleshBullet", SKY, QUIET), nil)
			expect.truthy(CombatAudio.play("Thud", SKY, QUIET) ~= nil)
			expect.truthy(CombatAudio.play("Moan", SKY, QUIET) ~= nil) -- (voices are not gore)
		end)
		CombatAudio.goreOn = real
		if not ok then
			error(err, 0)
		end
	end)

	t.test("surfaces: metal, wood, glass, dirt and water by material; anything else is concrete", function()
		expect.equal(CombatAudio.SURFACE[Enum.Material.DiamondPlate], "Metal")
		expect.equal(CombatAudio.SURFACE[Enum.Material.WoodPlanks], "Wood")
		expect.equal(CombatAudio.SURFACE[Enum.Material.Glass], "Glass")
		expect.equal(CombatAudio.SURFACE[Enum.Material.Grass], "Dirt")
		expect.equal(CombatAudio.SURFACE[Enum.Material.Water], "Water")
		local part = Instance.new("Part")
		part.Material = Enum.Material.Brick
		aim(SKY)
		local calls = spy(function()
			CombatAudio.surface(SKY + Vector3.new(0, 0, 5), Vector3.zAxis, part, nil)
		end)
		expect.equal(calls[1][1], "Concrete")
		part.Material = Enum.Material.Metal
		calls = spy(function()
			CombatAudio.surface(SKY + Vector3.new(0, 0, 5), Vector3.zAxis, part, nil)
		end)
		expect.equal(calls[1][1], "Metal")
		-- far from the camera: nothing
		calls = spy(function()
			CombatAudio.surface(SKY + Vector3.new(0, 0, 500), Vector3.zAxis, part, nil)
		end)
		expect.equal(#calls, 0)
		part:Destroy()
	end)

	t.test("a flyby: a round passing within 7 studs of the camera from further than 14 whizzes once; not one that stops short, passes wide, comes from close by or is a blade", function()
		aim(SKY)
		local origin = SKY + Vector3.new(-60, 0, 0)
		local past = { { position = SKY + Vector3.new(60, 3, 0) } }
		local calls = spy(function()
			CombatAudio.flyby(origin, past, nil)
		end)
		expect.equal(names(calls), "Flyby")
		expect.equal(#spy(function()
			CombatAudio.flyby(origin, { { position = SKY + Vector3.new(-1, 3, 0) } }, nil) -- (stopped before it got here)
		end), 0)
		expect.equal(#spy(function()
			CombatAudio.flyby(origin, { { position = SKY + Vector3.new(60, 30, 0) } }, nil) -- (15 studs wide)
		end), 0)
		expect.equal(#spy(function()
			CombatAudio.flyby(SKY + Vector3.new(-8, 0, 0), past, nil)
		end), 0)
		local machete = game:GetService("ServerStorage").Weapons:FindFirstChild("Machete")
		if machete then
			expect.equal(#spy(function()
				CombatAudio.flyby(origin, past, machete)
			end), 0)
		end
	end)

	t.test("indoors: under a slab (or terrain) within 70 studs; a lamp-sized part overhead is still outdoors", function()
		local base = SKY + Vector3.new(400, 0, 400)
		local slab = Instance.new("Part")
		slab.Anchored = true
		slab.Size = Vector3.new(20, 1, 20)
		slab.Position = base + Vector3.new(0, 20, 0)
		slab.Parent = Workspace
		local lamp = slab:Clone()
		lamp.Size = Vector3.new(2, 1, 2)
		lamp.Position = base + Vector3.new(100, 20, 0)
		lamp.Parent = Workspace
		local ok, err = pcall(function()
			expect.equal(CombatAudio.indoors(base), true)
			expect.equal(CombatAudio.indoors(base + Vector3.new(100, 0, 0)), false)
			expect.equal(CombatAudio.indoors(base + Vector3.new(200, 0, 0)), false)
		end)
		slab:Destroy()
		lamp:Destroy()
		if not ok then
			error(err, 0)
		end
	end)

	t.test("gore: each blade its own wet layer; a limb off cuts and spurts; a head off cracks and chokes", function()
		local at = SKY
		expect.equal(names(spy(function()
			CombatAudio.gore("hit", at, "stab")
		end)), "FleshStab")
		local chop = spy(function()
			CombatAudio.gore("hit", at, "chop")
		end)
		expect.equal(names(chop), "FleshSlash")
		expect.near(chop[1][2].pitch, 0.85, 1e-6)
		expect.equal(#spy(function()
			CombatAudio.gore("hit", at, "shot") -- (a round's flesh is NpcHitReact's: never doubled)
		end), 0)
		expect.equal(names(spy(function()
			CombatAudio.gore("bone", at)
		end)), "BoneCrack")
		local neck = spy(function()
			CombatAudio.gore("sever", at, "Neck", nil, "Neck")
			task.wait(0.15)
		end)
		expect.equal(names(neck), "Sever,BoneCrack,Spurt")
	end)

	t.test("an NPC hit: the deep thud, then a round's flesh by the stagger tier; a melee blow adds no flesh (its weapon's own Hit)", function()
		local model = Instance.new("Model")
		expect.equal(names(spy(function()
			CombatAudio.body(model, SKY, 1, false)
		end)):sub(1, 19), "BodyThud,FleshHeavy")
		local melee = spy(function()
			CombatAudio.body(model, SKY, 0, true)
		end)
		for _, c in melee do
			expect.truthy(c[1] ~= "FleshBullet" and c[1] ~= "FleshHeavy" and c[1] ~= "Thud")
		end
	end)

	t.test("a hurt voice per hit (2026-12-22): every hit voiced by its kind, a man's or a woman's take, every set measured", function()
		local function body(female: boolean): Model
			local model = Instance.new("Model")
			local head = Instance.new("Part")
			head.Name, head.Anchored, head.Position = "Head", true, SKY
			head.Parent = model
			if female then
				model:SetAttribute("Voice", "f")
			end
			return model
		end
		local want = { blunt = "Oof", shot = "Pain", head = "Yelp", blade = "Cry", blast = "Yell", fire = "Yell" }
		for kind, stem in want do
			for _, female in { false, true } do
				local model = body(female)
				local calls = spy(function()
					CombatAudio.cry(model, kind)
				end)
				expect.equal(names(calls), stem .. (if female then "F" else "M"))
				for _, name in CombatAudio.HURT_VOICES[kind] do
					local set = CombatAudio.SETS[name]
					expect.truthy(set and #set.takes >= 2)
					for _, take in set.takes do
						expect.truthy(type(take.rms) == "number")
					end
				end
				model:Destroy()
			end
		end
		-- a hit with no kind: a round's pained grunt, a melee blow's "oof" (the spy plays nothing, so no voice gap here)
		local model = body(false)
		expect.truthy(names(spy(function()
			CombatAudio.body(model, SKY, 0, false)
		end)):find("PainM") ~= nil)
		expect.truthy(names(spy(function()
			CombatAudio.body(model, SKY, 0, true)
		end)):find("OofM") ~= nil)
		model:Destroy()
	end)

	t.test("the deep punch (2026-12-21 night): a shot plays its sub-bass thud under it, the heavy one for a shotgun or a launcher", function()
		local shoot = Instance.new("Sound")
		shoot.SoundId, shoot.Volume = "rbxassetid://139280678728984", 0
		for category, thud in { Shotgun = "ShotThudHeavy", Launcher = "ShotThudHeavy", Pistol = "ShotThud", AutoRifle = "ShotThud" } do
			local gun = Instance.new("Tool")
			gun:SetAttribute("Category", category)
			expect.equal(names(spy(function()
				CombatAudio.shot(shoot, nil, gun, true)
			end)), thud)
			gun:Destroy()
		end
		shoot:Destroy()
	end)

	t.test("(cleanup) the pool's attachments are removed", function()
		for _, c in Workspace.Terrain:GetChildren() do
			if c.Name == "CombatAudio" then
				c:Destroy()
			end
		end
		expect.equal(poolSize(), 0)
	end)
end

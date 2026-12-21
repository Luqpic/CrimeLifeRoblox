-- Anime VFX (2026-12-08, Combat.AnimeFX; v2 2026-12-21 with the Unreal sheets): every recipe layer names an uploaded
-- sheet (or a sequence of them); a marker carries its recipe and lives as long as its longest particle; an emitter plays
-- the 4x4 sheet once over a particle's life at half its drawn width (Roblox's Size rule); ink twins, flat rings and
-- `unless` fallbacks behave.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local AnimeFX = require(ReplicatedStorage.Combat.AnimeFX)
	local expect = t.expect

	local made = {}
	local ok, err = pcall(function()
		t.test("every sheet is uploaded and every recipe layer names one", function()
			for name, id in AnimeFX.SHEETS do
				expect.truthy(string.match(id, "^rbxassetid://%d+$") ~= nil)
			end
			for name, recipe in AnimeFX.RECIPES do
				expect.truthy(#recipe > 0)
				for _, layer in recipe do
					if layer.store then
						continue -- (a Creator Store group: checked in its own case)
					end
					local list = if typeof(layer.sheet) == "table" then layer.sheet else { layer.sheet }
					for _, s in list do
						expect.truthy(AnimeFX.SHEETS[s] ~= nil)
					end
					expect.truthy(layer.count >= 0 and layer.life > 0 and layer.size > 0)
					if layer.decal then
						expect.truthy(AnimeFX.SHEETS[layer.decal] ~= nil)
					end
				end
			end
		end)

		t.test("every interaction in the plan has its recipe", function()
			for _, name in { "MuzzlePistol", "MuzzleRifle", "MuzzleShotgun", "MuzzleSilenced", "Shell", "HitSurface", "HitMetal",
				"HitWood", "HitGlass", "HitBody", "HitHead", "KillPop", "RocketLaunch", "Explosion", "Molotov", "SmokeScreen",
				"CrashHit", "SwingArc", "HeavyArc", "Coil", "SlashHit", "BluntHit", "HeavyHit", "Block", "Parry", "Stun",
				"Sever", "GroundSlam", "Launch", "ShockCone", "Release", "Busted", "Vanish", "DashStrike", "ChemBlast",
				"DeadEye", "Offer", "CardBomb", "BloomRing", "HealPulse", "Revive", "CameraJam", "Taunt", "Decoy", "Recruit",
				"KO", "Confetti", "CashPop", "VaultOpen", "AlarmPulse", "Solved", "Jackpot", "Glint", "TurfBurst", "PaintMist",
				"Splinters", "LandDust", "LandHard", "SprintKick", "Skid", "Spawn", "DeathBurst", "StarGain", "Escaped",
				"LevelUp", "Purchase", "Forge", "StarPop", "Equip", "RevealCommon", "RevealRare", "RevealEpic",
				"RevealLegendary", "Blast", "Hit", "Flash", "Smoke", "Slash", "Sparkles", "Heal", "Slam", "Bloom", "Bank",
				"Card", "GoreSpray", "Decap", "GoreBlast", "HitNoGore", "HitHeadNoGore", "SlashNoGore", "CrateCharge",
				"CrateBurst", "CrateBeam", "GoldRain", "RobberyStart", "LaserZap", "VaultDoor", "LootGrab", "RipOut", "DropLoot",
				"BagBanked", "DragonRise", "Roll" } do
				expect.truthy(AnimeFX.RECIPES[name] ~= nil)
			end
		end)

		t.test("the Creator Store layers are script-free emitter copies, and every store layer names a group", function()
			local store = ReplicatedStorage:FindFirstChild("VFX") and ReplicatedStorage.VFX:FindFirstChild("Store")
			expect.truthy(store ~= nil)
			local emitters = 0
			for _, d in (store :: Instance):GetDescendants() do
				expect.falsy(d:IsA("LuaSourceContainer"))
				expect.truthy(d:IsA("Folder") or d:IsA("ParticleEmitter"))
				if d:IsA("ParticleEmitter") then
					emitters += 1
					expect.falsy(d.Enabled)
				end
			end
			expect.truthy(emitters >= 50)
			for _, recipe in AnimeFX.RECIPES do
				for _, layer in recipe do
					if layer.store then
						expect.truthy((store :: Instance):FindFirstChild(layer.store) ~= nil)
					end
				end
			end
		end)

		t.test("every gory recipe has a Gore-off stand-in or none", function()
			for gory, swap in AnimeFX.NO_GORE do
				expect.truthy(AnimeFX.RECIPES[gory] ~= nil)
				expect.truthy(swap == "" or AnimeFX.RECIPES[swap] ~= nil)
			end
		end)

		t.test("the 2.5x explosion: about 40 studs wide at a grenade's marker size", function()
			local first = AnimeFX.RECIPES.Explosion[1]
			expect.truthy(first.size * 13.2 >= 40) -- (Throwables.GRENADE_RADIUS 11 x 1.2 = the marker's FXSize)
		end)

		t.test("a marker carries its recipe and outlives its longest particle", function()
			local marker = AnimeFX.at(Vector3.new(0, 6000, 0), "Blast", Color3.new(1, 0, 0), 10)
			table.insert(made, marker)
			expect.truthy(marker:HasTag(AnimeFX.TAG))
			expect.equal(marker:GetAttribute("FX"), "Blast")
			expect.equal(marker:GetAttribute("FXSize"), 10)
			expect.truthy(marker.Anchored and not marker.CanCollide and not marker.CanQuery and marker.Transparency == 1)
			-- the longest Blast layer is the explosion's Store base (3 s), then its smoke column (0.3 + 2.8 s)
			expect.truthy(AnimeFX.duration("Blast") >= 3 * 1.1)
			expect.truthy(math.abs(AnimeFX.duration("Smoke", 8) - (2 * 1.1 + 8)) < 1e-6)
		end)

		t.test("an emitter plays its sheet once over a particle's life, tinted, at half its drawn width", function()
			local layer = AnimeFX.RECIPES.Hit[1]
			local e = AnimeFX.emitter(layer, Color3.new(0, 0, 1), 5) :: ParticleEmitter
			expect.truthy(e ~= nil)
			expect.equal(e.Texture, AnimeFX.SHEETS.UPow)
			expect.equal(e.FlipbookLayout, Enum.ParticleFlipbookLayout.Grid4x4)
			expect.equal(e.FlipbookMode, Enum.ParticleFlipbookMode.OneShot)
			expect.equal(e.Color.Keypoints[1].Value, Color3.new(0, 0, 1))
			expect.near(e.Size.Keypoints[1].Value, layer.size * 5 * 0.5, 1e-4)
			expect.falsy(e.Enabled)
			e:Destroy()
		end)

		t.test("flat layers lie across their direction and streaks follow it", function()
			local ring = AnimeFX.emitter({ sheet = "URing", count = 1, size = 1, life = 0.3, flat = true }, nil, 4) :: ParticleEmitter
			expect.equal(ring.Orientation, Enum.ParticleOrientation.VelocityPerpendicular)
			expect.truthy(ring.Speed.Max > 0) -- (a flat sprite needs a direction to show)
			local streak = AnimeFX.emitter({ sheet = "UStreak", still = true, count = 1, size = 1, life = 0.3, streak = true },
				nil, 4) :: ParticleEmitter
			expect.equal(streak.Orientation, Enum.ParticleOrientation.VelocityParallel)
			expect.equal(streak.Rotation.Min, -90)
			expect.equal(streak.FlipbookLayout, Enum.ParticleFlipbookLayout.None)
			ring:Destroy()
			streak:Destroy()
		end)

		t.test("the 2026-12-08 layers stand down once the Unreal sheets are in", function()
			for _, layer in AnimeFX.RECIPES.Blast do
				if layer.unless then
					expect.truthy(AnimeFX.SHEETS[layer.unless] ~= nil) -- so these layers are skipped
				end
			end
			local seq = AnimeFX.RECIPES.Explosion[1]
			expect.equal(typeof(seq.sheet), "table")
			expect.equal(#(seq.sheet :: { string }), 3)
		end)

		-- (2026-12-21 late) the 3D layers name real Combat.MeshFX styles, every explosion source has its own look, the
		-- crouch skid exists, and a big layer plays its 512 px sheets only once all of them are uploaded
		t.test("3D layers, explosion sources and HD sheets", function()
			local MeshFX = require(ReplicatedStorage.Combat.MeshFX)
			local meshes = 0
			for _, recipe in AnimeFX.RECIPES do
				for _, layer in recipe do
					if layer.mesh then
						meshes += 1
						expect.truthy(MeshFX.STYLES[layer.mesh] ~= nil)
					end
				end
			end
			expect.truthy(meshes >= 8)
			for _, name in { "BlastRPG", "BlastCar", "BlastC4", "CrouchSkid" } do
				expect.truthy(AnimeFX.RECIPES[name] ~= nil)
			end
			for _, list in AnimeFX.HD do
				for _, h in list do
					expect.truthy(AnimeFX.HD_SHEETS[h] ~= nil)
				end
			end
			local small = AnimeFX.hdSheets({ "UExplosion_1" }, AnimeFX.HD_MIN - 1)
			expect.equal(small[1], "UExplosion_1")
			local big = AnimeFX.hdSheets({ "UExplosion_1" }, AnimeFX.HD_MIN + 1)
			if (AnimeFX.HD_SHEETS.UExplosionHD_1 or "") == "" then
				expect.equal(big[1], "UExplosion_1") -- (not uploaded yet: the 4x4 sheet)
			else
				expect.equal(#big, 2)
			end
			expect.equal(MeshFX.play("Grenade", CFrame.new(), 10), 0) -- (the server never draws)
			-- only one still particle may hand its sheets over (a moving cloud would jump at each sheet)
			expect.truthy(AnimeFX.steady(AnimeFX.RECIPES.Explosion[1]))
			expect.falsy(AnimeFX.steady({ sheet = "USmoke", count = 6, size = 1, life = 1, speed = 16 }))
			expect.falsy(AnimeFX.steady({ sheet = "UBurst", count = 1, size = 1, life = 1, grow = 1.5 }))
			-- a column, a fire, rising smoke stand upright (their HD sheets too); round sheets turn at random
			expect.truthy(AnimeFX.upright("UExplosionHD_3") and AnimeFX.upright("UFireTallHD") and AnimeFX.upright("USmokeColumn"))
			-- (2026-12-21 night) the sprint lines leave from inside the back of the torso, shoulders to hips; the roll's ring
			-- and its two HD trail textures are in
			for _, at in AnimeFX.LINE_SPOTS do
				expect.truthy(math.abs(at.X) <= 1 and at.Y >= -1 and at.Y <= 1 and at.Z <= 0.5 and at.Z > 0)
			end
			expect.truthy(AnimeFX.RECIPES.RollRing ~= nil)
			expect.truthy((AnimeFX.SHEETS.UStrandTrail or "") ~= "" and (AnimeFX.SHEETS.UWindSweep or "") ~= "")
			expect.falsy(AnimeFX.upright("UPow"))
			local col = AnimeFX.emitter({ sheet = "USmokeColumn", count = 1, size = 1, life = 1 }, nil, 4) :: ParticleEmitter
			expect.equal(col.Rotation.Max, 0)
			col:Destroy()
		end)

		-- (2026-12-21 evening) every finisher has its own blow, the loops have ids, a negative spin is a valid range
		t.test("each finisher move names playable blow recipes", function()
			local FinisherMoves = require(ReplicatedStorage.Combat.FinisherMoves)
			local names = {}
			for _, move in FinisherMoves.MOVES do
				table.insert(names, move.name)
			end
			for _, move in FinisherMoves.GROUND do
				table.insert(names, move.name)
			end
			for _, name in names do
				local spec = AnimeFX.FINISHER[name]
				expect.truthy(spec ~= nil)
				for _, r in spec.blows or { spec.blow } do
					expect.truthy(AnimeFX.RECIPES[r] ~= nil)
				end
			end
			for _, r in { "FinisherStart", "FinisherKill", "Firework", "Geyser", "PumpBlow", "CrawlDown" } do
				expect.truthy(AnimeFX.RECIPES[r] ~= nil)
			end
			for _, id in AnimeFX.SOUND do
				expect.truthy(string.match(id, "^rbxassetid://%d+$") ~= nil)
			end
			local e = AnimeFX.emitter({ sheet = "URollSwirl", count = 1, size = 1, life = 0.5, spin = -260 }, nil, 2)
			expect.truthy(e ~= nil and e.RotSpeed.Max == 260)
			table.insert(made, e)
		end)
	end)
	for _, m in made do
		m:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

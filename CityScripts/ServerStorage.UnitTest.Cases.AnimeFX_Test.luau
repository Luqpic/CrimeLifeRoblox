-- Anime VFX (2026-12-08, Combat.AnimeFX): every recipe names an uploaded sheet; a marker carries its recipe and lives
-- as long as its longest particle; an emitter plays the 4x4 sheet once over a particle's life.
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
					expect.truthy(AnimeFX.SHEETS[layer.sheet] ~= nil)
					expect.truthy(layer.count >= 1 and layer.life > 0 and layer.size > 0)
				end
			end
		end)

		t.test("a marker carries its recipe and outlives its longest particle", function()
			local marker = AnimeFX.at(Vector3.new(0, 6000, 0), "Blast", Color3.new(1, 0, 0), 10)
			table.insert(made, marker)
			expect.truthy(marker:HasTag(AnimeFX.TAG))
			expect.equal(marker:GetAttribute("FX"), "Blast")
			expect.equal(marker:GetAttribute("FXSize"), 10)
			expect.truthy(marker.Anchored and not marker.CanCollide and not marker.CanQuery and marker.Transparency == 1)
			expect.truthy(math.abs(AnimeFX.duration("Blast") - 1.3 * 1.1) < 1e-6)
			expect.truthy(math.abs(AnimeFX.duration("Smoke", 8) - (1.6 * 1.1 + 8)) < 1e-6)
		end)

		t.test("an emitter plays its sheet once over a particle's life, tinted, sized", function()
			local e = AnimeFX.emitter(AnimeFX.RECIPES.Hit[1], Color3.new(0, 0, 1), 5) :: ParticleEmitter
			expect.truthy(e ~= nil)
			expect.equal(e.Texture, AnimeFX.SHEETS.Impact)
			expect.equal(e.FlipbookLayout, Enum.ParticleFlipbookLayout.Grid4x4)
			expect.equal(e.FlipbookMode, Enum.ParticleFlipbookMode.OneShot)
			expect.equal(e.Color.Keypoints[1].Value, Color3.new(0, 0, 1))
			expect.equal(e.Size.Keypoints[1].Value, 5)
			expect.falsy(e.Enabled)
			e:Destroy()
		end)
	end)
	for _, m in made do
		m:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

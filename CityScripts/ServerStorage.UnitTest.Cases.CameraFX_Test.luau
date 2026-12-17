-- The combat camera (2026-12-17): ReplicatedStorage.Combat.CameraFX, driven frame by frame through CameraFX.step (no
-- camera needed), and the hit direction Wanted.DeathCause leaves on a player's Humanoid.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerStorage = game:GetService("ServerStorage")
	local Players = game:GetService("Players")
	local CameraFX = require(ReplicatedStorage.Combat.CameraFX)
	local DeathCause = require(game:GetService("ServerScriptService").Wanted.DeathCause)
	local expect = t.expect
	local weapons = ServerStorage.Weapons

	local FRAME = 1 / 60
	-- runs `seconds` of frames from `t0`; returns the largest turn (degrees, per axis), push and FOV seen, and the last frame
	local function run(seconds: number, t0: number?): (Vector3, number, number, CFrame, number)
		local now = t0 or os.clock()
		local maxRot, maxPos, maxFov = Vector3.zero, 0, 0
		local last, lastFov = CFrame.identity, 0
		for _ = 1, math.ceil(seconds / FRAME) do
			now += FRAME
			local offset, fov = CameraFX.step(FRAME, now)
			local x, y, z = offset:ToEulerAnglesXYZ()
			maxRot = maxRot:Max(Vector3.new(math.abs(math.deg(x)), math.abs(math.deg(y)), math.abs(math.deg(z))))
			maxPos = math.max(maxPos, offset.Position.Magnitude)
			maxFov = math.max(maxFov, math.abs(fov))
			last, lastFov = offset, fov
		end
		return maxRot, maxPos, maxFov, last, lastFov
	end
	local function still(offset: CFrame, fov: number): boolean
		local x, y, z = offset:ToEulerAnglesXYZ()
		return offset.Position.Magnitude < 1e-3 and math.abs(x) + math.abs(y) + math.abs(z) < math.rad(0.01) and math.abs(fov) < 0.01
	end
	local function fresh()
		CameraFX.reset()
		CameraFX.slider = 1
	end
	local function soft(v: number, max: number): number
		return max * math.tanh(v / max)
	end
	local camPos = if workspace.CurrentCamera then workspace.CurrentCamera.CFrame.Position else Vector3.zero

	t.test("a kick peaks at its preset (through the soft cap) and springs back to rest", function()
		fresh()
		CameraFX.play("land") -- heavy (-1.6, 0, 0), push (0, -0.18, 0)
		local maxRot, maxPos, _, last, lastFov = run(1.5)
		expect.near(maxRot.X, soft(1.6, CameraFX.MAX_ROT.X), 0.05) -- (sampled at 60 Hz: within 3 %)
		expect.near(maxPos, soft(0.18, CameraFX.MAX_POS), 0.03)
		expect.truthy(still(last, lastFov))
	end)

	t.test("a shake fades in and out and leaves the view where it was", function()
		fresh()
		local t0 = os.clock()
		CameraFX.play("blastFar") -- a rumble only, 0.9 s
		local during = run(0.5, t0)
		expect.truthy(during.Magnitude > 0.05)
		local _, _, _, last, lastFov = run(0.6, t0 + 0.5)
		expect.truthy(still(last, lastFov))
	end)

	t.test("the CAMERA SHAKE slider at 0 stills the view; the recoil's climb still reaches the aim", function()
		fresh()
		CameraFX.slider = 0
		CameraFX.recoil(weapons.AK47)
		CameraFX.play("blast", { from = camPos + Vector3.new(0, 0, -10) })
		local maxRot, maxPos, maxFov = run(0.5)
		expect.near(maxRot.Magnitude + maxPos + maxFov, 0, 1e-9)
		expect.truthy(CameraFX.pendingClimb().Y > 0)
		fresh()
	end)

	t.test("each gun's class comes from its own attributes", function()
		local expected = {
			Deagle = "magnum", ["FN P-90"] = "smg", M249 = "lmg", DMR = "marksman", ["Mossberg 590"] = "shotgun",
			RPG = "launcher", AK47 = "rifle", ["Glock 18"] = "machinePistol", ["Battle Rifle"] = "battle",
			["Glock 17"] = "pistol", ["Double Barrel"] = "shotgun",
		}
		for name, class in expected do
			expect.equal(CameraFX.classOf(weapons[name]), class)
		end
		for _, w in weapons:GetChildren() do
			if w:GetAttribute("Category") ~= "Melee" then
				expect.truthy(CameraFX.RECOIL[CameraFX.classOf(w)] ~= nil)
				expect.truthy(CameraFX.RELOAD_WEIGHT[CameraFX.classOf(w)] ~= nil)
			end
		end
	end)

	t.test("a gun's pattern is its own and the same every time; the first round goes nearly straight up", function()
		local ak, scar = weapons.AK47, weapons["Scar L"]
		expect.equal(CameraFX.pattern(ak, 5), CameraFX.pattern(ak, 5))
		expect.truthy(CameraFX.pattern(ak, 5) ~= CameraFX.pattern(scar, 5))
		for _, w in weapons:GetChildren() do
			local lo, hi = w:GetAttribute("recoilMin"), w:GetAttribute("recoilMax")
			if w:GetAttribute("Category") ~= "Melee" and typeof(lo) == "Vector2" and typeof(hi) == "Vector2" then
				local first = CameraFX.pattern(w, 1)
				expect.truthy(first.Y > 0)
				expect.truthy(math.abs(first.X) <= math.max(math.abs(lo.X), math.abs(hi.X)) / 30 + 1e-6)
			end
		end
	end)

	t.test("a burst kicks, then mostly recovers: under 55 % of the old climb stays on the aim", function()
		fresh()
		local ak = weapons.AK47
		local old = 0
		for i = 1, 10 do
			CameraFX.recoil(ak)
			old += CameraFX.pattern(ak, i).Y
		end
		local kept = CameraFX.pendingClimb().Y / old
		expect.truthy(kept > 0.2 and kept <= 0.55)
		local maxRot, _, _, last, lastFov = run(1.5)
		expect.truthy(maxRot.X > 0.3) -- the kick itself
		expect.truthy(still(last, lastFov)) -- (the climb is apply()'s, not the offset's)
		fresh()
	end)

	t.test("aiming and a suppressor soften the kick; a suppressed gun has no FOV punch", function()
		local function peak(blaster: Instance, aiming: boolean): (number, number)
			fresh()
			CameraFX.recoil(blaster, aiming)
			local maxRot, _, maxFov = run(0.4)
			return maxRot.X, maxFov
		end
		local glock = weapons["Glock 17"] -- (no fire shake: the kick alone)
		expect.near(peak(glock, true) / peak(glock, false), 0.75, 0.03)
		local deagle = weapons.Deagle
		local quiet = deagle:Clone() -- (same name: same pattern)
		quiet:SetAttribute("Suppressed", true)
		local loud, loudFov = peak(deagle, false)
		local soft_, quietFov = peak(quiet, false)
		quiet:Destroy()
		local function raw(v: number): number -- (back through the soft cap: the kick itself)
			local max = CameraFX.MAX_ROT.X
			return max * 0.5 * math.log((1 + v / max) / (1 - v / max))
		end
		expect.near(raw(soft_) / raw(loud), 0.65, 0.02)
		expect.truthy(loudFov > 0.2)
		expect.equal(quietFov, 0)
		fresh()
	end)

	t.test("a blast scales with distance: a hard kick near, a rumble only far, nothing past three reaches", function()
		local reach = CameraFX.BLAST_REACH
		fresh()
		CameraFX.explosion(camPos + Vector3.new(0, 0, -10), 1)
		local near = run(0.4)
		fresh()
		CameraFX.explosion(camPos + Vector3.new(0, 0, -(reach * 2)), 1)
		expect.equal(CameraFX._springs.heavy.rv.Magnitude, 0) -- no push or turn from far away
		local far = run(0.4)
		expect.truthy(far.Magnitude > 0 and far.Magnitude < near.Magnitude * 0.3)
		fresh()
		CameraFX.explosion(camPos + Vector3.new(0, 0, -(reach * 3 + 5)), 1)
		local _, _, _, last, lastFov = run(0.1)
		expect.truthy(still(last, lastFov))
		expect.equal(CameraFX.falloff(reach, reach), 0)
		expect.near(CameraFX.falloff(0, reach), 1, 1e-9)
	end)

	t.test("a repeat inside its gap is dropped; incoming fire (hurt, flinch, impactNear) shares one gap", function()
		fresh()
		local heavy = CameraFX._springs.heavy
		local from = camPos + Vector3.new(10, 0, 0)
		CameraFX.play("flinch", { from = from })
		expect.truthy(heavy.rv.Magnitude > 0)
		heavy.rv = Vector3.zero
		CameraFX.play("impactNear", { from = from }) -- same group, inside the gap
		expect.equal(heavy.rv.Magnitude, 0)
		CameraFX.play("hurt", { from = from }) -- the same group too
		expect.equal(heavy.rv.Magnitude, 0)
		CameraFX.play("hurtHeavy", { from = from }) -- a big hit always kicks
		expect.truthy(heavy.rv.Magnitude > 0)
		heavy.rv = Vector3.zero
		CameraFX._lastPlayed.incoming = os.clock() - CameraFX.PRESETS.impactNear.gap - 0.01
		CameraFX.play("impactNear", { from = from }) -- the gap is over
		expect.truthy(heavy.rv.Magnitude > 0)
		fresh()
		expect.equal(next(CameraFX._lastPlayed), nil) -- reset() forgets the gaps
	end)

	t.test("away() turns and pushes the view away from where a hit came from", function()
		local turn, push = CameraFX.away(CFrame.identity, Vector3.new(0, 0, -10)) -- ahead
		expect.truthy(turn.X > 0.8 and math.abs(turn.Y) < 1e-6)
		expect.truthy(push.Z > 0.99)
		turn, push = CameraFX.away(CFrame.identity, Vector3.new(10, 0, 0)) -- on the right: turn left, pushed left
		expect.truthy(turn.Y > 0.99 and turn.Z > 0)
		expect.truthy(push.X < -0.99)
	end)

	t.test("last frame's offset comes off only if the camera is still where it was left", function()
		local v = Vector3.new(4, 5, 6)
		expect.truthy(CameraFX.shouldUndo(v, v))
		expect.falsy(CameraFX.shouldUndo(v + Vector3.new(0, 1, 0), v))
		expect.falsy(CameraFX.shouldUndo(v, nil))
	end)

	t.test("everything together stays inside the caps", function()
		fresh()
		for i = 1, 20 do
			CameraFX.play("blast", { scale = 2, from = camPos + Vector3.new(i, 0, -5) })
			CameraFX.play("finisherStomp", { scale = 2 })
		end
		local maxRot, maxPos, maxFov = run(0.6)
		local cap = CameraFX.MAX_ROT
		expect.truthy(maxRot.X <= cap.X + 1e-3 and maxRot.Y <= cap.Y + 1e-3 and maxRot.Z <= cap.Z + 1e-3)
		expect.truthy(maxPos <= CameraFX.MAX_POS + 1e-3)
		expect.truthy(maxFov <= CameraFX.MAX_FOV + 1e-3)
		fresh()
	end)

	t.test("a hold eases in and out; reset() leaves nothing behind", function()
		fresh()
		CameraFX.hold("test", Vector3.new(1, 0, 0), -3)
		local _, _, _, held, heldFov = run(1)
		local x = held:ToEulerAnglesXYZ()
		expect.near(math.deg(x), soft(1, CameraFX.MAX_ROT.X), 0.02)
		expect.near(heldFov, soft(-3, CameraFX.MAX_FOV), 0.05)
		CameraFX.hold("test")
		local _, _, _, last, lastFov = run(1.5)
		expect.truthy(still(last, lastFov))
		CameraFX.play("hurtHeavy", { from = camPos + Vector3.new(5, 0, 0) })
		CameraFX.recoil(weapons.Deagle)
		CameraFX.reset()
		local _, _, _, after, afterFov = run(FRAME)
		expect.truthy(still(after, afterFov))
		expect.equal(CameraFX.pendingClimb(), Vector2.zero)
	end)

	t.test("DeathCause notes where a hit came from on a player's Humanoid only", function()
		local model = Instance.new("Model")
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
		DeathCause.note(humanoid, "shot", nil, Vector3.new(1, 2, 3))
		expect.equal(humanoid:GetAttribute("HitFrom"), nil)
		model:Destroy()
		local player = Players:GetPlayers()[1]
		local mine = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if mine then
			local from = Vector3.new(7, 8, 9)
			DeathCause.note(mine, "melee", nil, from)
			expect.equal(mine:GetAttribute("HitFrom"), from)
			expect.equal(mine:GetAttribute("HitKind"), "melee")
			expect.truthy(math.abs(workspace:GetServerTimeNow() - (mine:GetAttribute("HitAt") :: number)) < 1)
			mine:SetAttribute("HitFrom", nil)
			mine:SetAttribute("HitKind", nil)
			mine:SetAttribute("HitAt", nil)
		end
	end)
end

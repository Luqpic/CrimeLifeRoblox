-- Far sleep (2026-12-17 night optimisation, Enemy.Scripts.FarSleep): a calm body far from every player is anchored and
-- marked; damage, a seat or leaving the Workspace wakes it (unanchored, the server's again); a body anchored by its own
-- design (a posted guard) is never touched; the wake and sleep ranges keep a gap so a body at the edge does not flicker.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local FarSleep = require(ServerScriptService.Enemy.Scripts.FarSleep)
	local expect = t.expect

	local function rig(anchored: boolean?)
		local model = Instance.new("Model")
		model.Name = "FarSleepTestRig"
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Size = Vector3.new(2, 2, 1)
		root.Anchored = anchored == true
		root.CFrame = CFrame.new(0, 5000, 0) -- (far above everything: nothing to land on)
		root.Parent = model
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
		model.PrimaryPart = root
		model.Parent = workspace
		return model, root, humanoid
	end

	t.test("the wake range is inside the sleep range", function()
		expect.equal(FarSleep.WAKE < FarSleep.SLEEP, true)
		expect.equal(FarSleep.SLEEP > 512, true) -- (Workspace.StreamingTargetRadius; game scripts cannot read it)
	end)

	t.test("a far body sleeps anchored and marked, and wakes unanchored", function()
		local model, root, humanoid = rig()
		expect.equal(FarSleep.far(Vector3.new(0, 1e6, 0), FarSleep.SLEEP), true)
		FarSleep.sleep(root, humanoid)
		expect.equal(root.Anchored, true)
		expect.equal(FarSleep.asleep(root), true)
		FarSleep.wake(root)
		expect.equal(root.Anchored, false)
		expect.equal(FarSleep.asleep(root), false)
		model:Destroy()
	end)

	t.test("damage wakes a sleeper at once", function()
		local model, root, humanoid = rig()
		FarSleep.sleep(root, humanoid)
		humanoid:TakeDamage(10)
		task.wait() -- (deferred signals)
		expect.equal(FarSleep.asleep(root), false)
		expect.equal(root.Anchored, false)
		model:Destroy()
	end)

	t.test("a body anchored by its own design is left alone", function()
		local model, root, humanoid = rig(true)
		FarSleep.sleep(root, humanoid)
		expect.equal(FarSleep.asleep(root), false)
		FarSleep.wake(root)
		expect.equal(root.Anchored, true) -- (wake only undoes its own sleep)
		model:Destroy()
	end)

	t.test("a body falling does not sleep (2026-12-17 night: one hung anchored in mid-air)", function()
		local model, root, humanoid = rig()
		root.AssemblyLinearVelocity = Vector3.new(0, -20, 0)
		FarSleep.sleep(root, humanoid)
		expect.equal(FarSleep.asleep(root), false)
		expect.equal(root.Anchored, false)
		model:Destroy()
	end)

	t.test("a dead body does not sleep", function()
		local model, root, humanoid = rig()
		humanoid.Health = 0
		FarSleep.sleep(root, humanoid)
		expect.equal(FarSleep.asleep(root), false)
		expect.equal(root.Anchored, false)
		model:Destroy()
	end)
end

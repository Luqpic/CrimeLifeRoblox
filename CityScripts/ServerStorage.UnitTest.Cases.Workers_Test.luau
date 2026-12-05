-- Batch E (2026-12-05 evening): robbery workers adopted as civilians (NPCSpawnManager restocking), the body-facing rule
-- (ReplicatedStorage.Modules.BodyFacing: a stomp with a weapon out no longer follows the camera) and the coplanar-face
-- check every build runs (ServerStorage.BuildTools.ZFightCheck).
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerStorage = game:GetService("ServerStorage")
	local NPCSpawnManager = require(ReplicatedStorage.SharedSystems.NPCSpawnManager)
	local BodyFacing = require(ReplicatedStorage.Modules.BodyFacing)
	local ZFightCheck = require(ServerStorage.BuildTools.ZFightCheck)
	local expect = t.expect

	local function rig(health: number?): Model
		local m = Instance.new("Model")
		local h = Instance.new("Humanoid")
		h.Parent = m
		if health then
			h.Health = health
		end
		return m
	end

	t.test("restock: a post is lost when its NPC was adopted or died, not while it stands there", function()
		local alive, dead, adopted = rig(), rig(0), rig()
		adopted:SetAttribute("Adopted", true)
		expect.equal(NPCSpawnManager._lost({ model = alive }), false)
		expect.equal(NPCSpawnManager._lost({ model = dead }), true)
		expect.equal(NPCSpawnManager._lost({ model = adopted }), true)
		expect.equal(NPCSpawnManager._lost({ model = Instance.new("Model") }), false) -- (a test fake without a Humanoid)
		expect.equal(NPCSpawnManager._lost({ model = nil }), false)
		adopted:Destroy()
		expect.equal(NPCSpawnManager._lost({ model = adopted }), true) -- (a destroyed model still answers)
	end)

	t.test("body facing: owned by a move, a takedown, a lock or an anchored root; free otherwise", function()
		local m = rig()
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Parent = m
		expect.equal(BodyFacing.owned(m), false)
		m:SetAttribute("MoveAction", "Stomp")
		expect.equal(BodyFacing.owned(m), true)
		m:SetAttribute("MoveAction", nil)
		m:SetAttribute("BodyLocked", true)
		expect.equal(BodyFacing.owned(m), true)
		m:SetAttribute("BodyLocked", nil)
		root.Anchored = true
		expect.equal(BodyFacing.owned(m), true)
		expect.equal(BodyFacing.owned(nil), true)
	end)

	t.test("z-fighting: two overlapping coplanar faces are found, a 0.05 stud step is not", function()
		local f = Instance.new("Folder")
		local function part(cf: CFrame, size: Vector3)
			local p = Instance.new("Part")
			p.Anchored, p.Size, p.CFrame = true, size, cf
			p.Parent = f
			return p
		end
		part(CFrame.new(0, 5000, 0), Vector3.new(4, 1, 4))
		part(CFrame.new(1, 5000, 0.3), Vector3.new(4, 1, 4)) -- (same top and bottom planes, overlapping)
		f.Parent = workspace
		local found = #ZFightCheck.scan(f)
		f:ClearAllChildren()
		part(CFrame.new(0, 5000, 0), Vector3.new(4, 1, 4))
		part(CFrame.new(1, 5000.05, 0.3), Vector3.new(4, 1, 4))
		local stepped = #ZFightCheck.scan(f)
		f:Destroy()
		expect.truthy(found >= 1)
		expect.equal(stepped, 0)
	end)
end

-- Lifts (2026-12-05: ServerScriptService.Lifts.Lift, the bank's and the casino's step-in cabs) and street muggings
-- (ServerScriptService.Civilians.Muggings): the pure parts.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local Lift = require(ServerScriptService.Lifts.Lift)
	local Muggings = require(ServerScriptService.Civilians.Muggings)
	local expect = t.expect

	local function cab(at: Vector3, look: Vector3, size: Vector3)
		return { id = "x", label = "X", frame = CFrame.lookAt(at, at + look), size = size }
	end

	t.test("within: inside the cab's box only (a stud of slack up and down)", function()
		local e = cab(Vector3.new(0, 10, 0), Vector3.new(-1, 0, 0), Vector3.new(10, 12, 6)) :: any
		expect.equal(Lift.within(e, Vector3.new(0, 13, 0)), true)
		expect.equal(Lift.within(e, Vector3.new(2.9, 13, 4.9)), true) -- (x is the depth, z the width here)
		expect.equal(Lift.within(e, Vector3.new(3.1, 13, 0)), false)
		expect.equal(Lift.within(e, Vector3.new(0, 13, 5.1)), false)
		expect.equal(Lift.within(e, Vector3.new(0, 22.5, 0)), true) -- (the box: floor 10 to ceiling 22, a stud over)
		expect.equal(Lift.within(e, Vector3.new(0, 23.5, 0)), false)
	end)

	t.test("map: the same place and facing in the other cab, kept inside a smaller cab's walls", function()
		local a = cab(Vector3.new(0, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(10, 12, 6)) :: any
		local b = cab(Vector3.new(100, -50, 30), Vector3.new(0, 0, -1), Vector3.new(10, 12, 6)) :: any
		local rider = a.frame * CFrame.new(1, 3, 0.5) * CFrame.Angles(0, 0.4, 0)
		local moved = Lift.map(a, b, rider)
		local rel = b.frame:ToObjectSpace(moved)
		expect.near((rel.Position - Vector3.new(1, 3, 0.5)).Magnitude, 0, 1e-3)
		local _, yaw = rel:ToOrientation()
		expect.near(yaw, 0.4, 1e-3)
		local small = cab(Vector3.new(0, 0, 0), Vector3.new(1, 0, 0), Vector3.new(4, 8, 3)) :: any
		local edge = a.frame * CFrame.new(4.5, 3, 2.8)
		local relSmall = small.frame:ToObjectSpace(Lift.map(a, small, edge))
		expect.truthy(math.abs(relSmall.X) <= 2 - 1.2 + 1e-3 and math.abs(relSmall.Z) <= 1.5 - 1.2 + 1e-3)
	end)

	t.test("floorsFrom: the list from the first end, reversed from the other", function()
		local floors = { "LOBBY", "B1", "B2", "VAULT" }
		expect.equal(table.concat(Lift.floorsFrom(floors, true), ","), "LOBBY,B1,B2,VAULT")
		expect.equal(table.concat(Lift.floorsFrom(floors, false), ","), "VAULT,B2,B1,LOBBY")
	end)

	t.test("muggings: only a civilian walking about, never near a spawn plot", function()
		expect.equal(Muggings.canMug("normal", false), true)
		expect.equal(Muggings.canMug("normal", true), false)
		expect.equal(Muggings.canMug("flee", false), false)
		expect.equal(Muggings.canMug("talk", false), false)
		local plots = { Vector3.new(0, 0, 0) }
		expect.equal(Muggings.awayFromPlots(Vector3.new(Muggings.PLOT_KEEP + 1, 0, 0), plots), true)
		expect.equal(Muggings.awayFromPlots(Vector3.new(Muggings.PLOT_KEEP - 1, 40, 0), plots), false)
	end)
end

-- Tests for Blaster.Utility.stanceSpread (2026-12-02): the spread multiplier by stance, which the client fires with and
-- the server rebuilds a player's rays with. Tightest crouched and aiming, widest in the air.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local stanceSpread = require(ReplicatedStorage.Blaster.Utility.stanceSpread)
	local C = require(ReplicatedStorage.Blaster.Constants)
	local expect = t.expect
	local function s(aiming, crouched, airborne, sprinting, speed)
		return stanceSpread.of({ aiming = aiming, crouched = crouched, airborne = airborne, sprinting = sprinting, speed = speed })
	end

	t.test("standing still at the hip is the weapon's own spread", function()
		expect.near(s(false, false, false, false, 0), 1, 1e-9)
	end)
	t.test("aiming and crouching tighten, together tightest", function()
		expect.near(s(true, false, false, false, 0), C.SPREAD_AIM, 1e-9)
		expect.near(s(false, true, false, false, 0), C.SPREAD_CROUCH, 1e-9)
		local both = s(true, true, false, false, 0)
		expect.near(both, math.max(C.SPREAD_AIM * C.SPREAD_CROUCH, C.SPREAD_MIN), 1e-9)
		expect.truthy(both < s(true, false, false, false, 0))
	end)
	t.test("moving widens up to SPREAD_MOVE at walking pace", function()
		expect.near(s(false, false, false, false, C.SPREAD_MOVE_SPEED / 2), 1 + (C.SPREAD_MOVE - 1) / 2, 1e-9)
		expect.near(s(false, false, false, false, C.SPREAD_MOVE_SPEED * 3), C.SPREAD_MOVE, 1e-9)
	end)
	t.test("sprinting and the air are the widest, aiming or not", function()
		expect.near(s(true, false, false, true, 30), C.SPREAD_SPRINT, 1e-9)
		expect.near(s(true, true, true, false, 0), C.SPREAD_AIR, 1e-9)
		expect.truthy(C.SPREAD_AIR >= C.SPREAD_SPRINT and C.SPREAD_SPRINT >= C.SPREAD_MOVE)
	end)
end

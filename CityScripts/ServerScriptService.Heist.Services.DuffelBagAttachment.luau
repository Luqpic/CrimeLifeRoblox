--!strict
local TweenService = game:GetService("TweenService")

local DuffelBagAttachment = {}
DuffelBagAttachment.__index = DuffelBagAttachment

-- Gives other nearby players a visible, in-world signal that a player is
-- currently carrying loot (spec addendum, 2026-09-13, corrected 2026-09-14:
-- Humanoid:AddAccessory produced no visible bag -- switched to a direct
-- clone-and-weld onto UpperTorso instead). Worn for exactly as long as
-- their DuffelBag GUI would be visible, on both the Bank and SlowFoods --
-- one shared instance per location (own tracking table each), constructed
-- with the SAME single ReplicatedStorage.HeistShared.DuffelBag template.
--
-- The DuffelBag GUI's own show/hide decision lives entirely client-side
-- (HeistClient: wantDuffel = amount > 0 or duffel.rate > 0, recomputed every
-- frame from the streamed DuffelState payload) -- there is no separate
-- server-side "show/hide" event to hook into. :Sync is instead called from
-- the SAME pushDuffel call site that computes and sends that exact payload,
-- with the SAME base/rate values, so the two can never diverge: whatever
-- the client is about to decide, the server decided identically the moment
-- before sending it.
--
-- R15 only (confirmed, spec addendum 2026-09-14) -- no R6 fallback.
local UPPER_TORSO = "UpperTorso"

-- Rough starting placement -- slung on the back, offset back and slightly
-- down from UpperTorso's own CFrame so the bag clears the torso mesh rather
-- than clipping through it. This is exactly the kind of value the addendum
-- calls out as needing visual tuning in Studio once a character is actually
-- on screen; it is not derived from measurement of a real rig.
-- Measured 2026-12-17 night (physics audit): at (0, -0.3, 0.65) and full size the 2.0 x 2.1 x 2.3 bag ran straight through
-- the 0.98-deep UpperTorso (its front face 0.01 past the chest) and hung 1.3 studs off the back. Now it is worn at
-- WORN_SCALE (1.5 x 1.6 x 1.7) resting on the back: its strap into the back, its body against it (checked from the side
-- on a coated avatar; at 1.25 it hung a strap's width off the back).
-- 2026-12-18 (developer: "Duffel bag is small"; picker "Full size, high on the back"): back to full size. The 2.0 x 2.1 x 2.3
-- box above is the Handle part's, not the mesh: rendered on a rig from the side, the full-size mesh at (0, -0.2, 0.95) only
-- touched the back, so the 0.75 shrink was not needed. Raised 0.3 to sit across the shoulder blades, 1.0 back (resting on
-- the back, no gap from the side, nothing through the chest).
local ATTACH_OFFSET = CFrame.new(0, 0.1, 1.0) * CFrame.Angles(0, math.rad(180), 0)
DuffelBagAttachment.WORN_SCALE = 1
local WORN_SCALE = DuffelBagAttachment.WORN_SCALE

-- Pop-in/pop-out scale animation (spec addendum, 2026-09-17). Model:ScaleTo()
-- exists and works (confirmed live: it resizes every part and leaves
-- PrimaryPart.CFrame exactly unchanged, since it scales around the model's
-- own pivot -- which is why the weld's fixed relative position/rotation
-- never drifts as the model grows/shrinks), but Model.Scale is NOT a real,
-- directly-tweenable property on this engine version (confirmed live:
-- reading it throws "Scale is not a valid member of Model") -- so, same
-- technique as RobbableObject's own bounce (a CFrameValue driving PivotTo
-- on every change), a NumberValue drives ScaleTo here instead.
local POP_START_SCALE = 0.1
local POP_IN_INFO = TweenInfo.new(0.4, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out)
local POP_OUT_INFO = TweenInfo.new(0.4, Enum.EasingStyle.Elastic, Enum.EasingDirection.In)

local function tweenScale(clone: Model, fromScale: number, toScale: number, info: TweenInfo, onDone: (() -> ())?): Tween
	clone:ScaleTo(fromScale)
	local scaleValue = Instance.new("NumberValue")
	scaleValue.Value = fromScale
	local conn
	conn = scaleValue:GetPropertyChangedSignal("Value"):Connect(function()
		pcall(function() clone:ScaleTo(scaleValue.Value) end)
	end)

	local tween = TweenService:Create(scaleValue, info, { Value = toScale })
	-- Fires on natural completion AND on :Cancel() alike (Roblox's own
	-- behavior) -- either way the clone ends up at a defined, intentional
	-- scale/state, never stuck mid-tween with a dangling connection.
	tween.Completed:Connect(function()
		conn:Disconnect()
		scaleValue:Destroy()
		pcall(function() clone:ScaleTo(toScale) end) -- exact final value, no float drift
		if onDone then onDone() end
	end)
	tween:Play()
	return tween
end

function DuffelBagAttachment.new(deps)
	local template = deps.template
	assert(template and template:IsA("Model"), "DuffelBagAttachment requires a Model template")
	assert(template.PrimaryPart, "DuffelBagAttachment requires a template with a PrimaryPart")

	-- Takes an independent, permanently-held copy the instant this
	-- constructs (spec addendum, 2026-09-14 correction): the live
	-- the live Workspace.DuffelBag used to disappear a couple of seconds into every
	-- session. CAUSE IDENTIFIED 2026-09-12 by tracing Destroying/
	-- AncestryChanged on the live instance: no script touched it -- its only
	-- part was Anchored=false AND CanCollide=false, so it fell straight
	-- through the Baseplate and the ENGINE removed it on crossing
	-- Workspace.FallenPartsDestroyHeight (-500). Measured: Y=2.4 at t=0,
	-- Y=-489.8 at t=3.19s, AncestryChanged -> nil at t=3.23s. As of
	-- 2026-09-13 the template lives in ReplicatedStorage.HeistShared instead,
	-- which removes the failure mode entirely -- it is a clone source, never a
	-- live world object, so there is no physics to fall through anything. The
	-- location scripts' boot asserts and WorldSpec's existence check now point
	-- there too.
	--
	-- Cloning once at construction is KEPT as defense in depth: it costs
	-- nothing and it means this module still works if the template is ever
	-- removed again for some other reason. Deliberately left unparented (a
	-- Lua reference alone keeps a clonable Instance alive regardless of
	-- DataModel membership).
	local master = template:Clone()

	-- The master -- and therefore every clone taken from it -- must be
	-- unanchored, because _attach welds clone.PrimaryPart to UpperTorso with
	-- a WeldConstraint, and an ANCHORED Part0 does not follow its Part1: the
	-- bag would hang motionless in world space while the player walked away.
	-- Owned here rather than left to the template's own properties so that the
	-- stored copy's own Anchored state cannot silently break the weld.
	for _, d in ipairs(master:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true -- (it added 20 to the wearer's mass: a worn bag weighs nothing to the physics)
			d.CanCollide = false
		end
	end

	return setmetatable({
		template = master,
		_worn = {}, -- player -> the specific clone instance currently welded on
		_popTweens = {}, -- player -> the in-flight pop-in/pop-out tween, if any (test/cleanup visibility)
	}, DuffelBagAttachment)
end

-- Guards on the tracked clone still being validly parented, not merely
-- non-nil (spec addendum, 2026-09-14): unlike an Accessory, a welded clone
-- has no engine-level persistence of its own -- if it were ever destroyed
-- alongside an old Character without going through :_detach first (e.g. the
-- character is torn down before VoidDuffel's DuffelChanged fire is
-- processed), a stale non-nil reference here would otherwise block every
-- future re-attach. Re-attaching from scratch on the next Sync is exactly
-- what should happen when that occurs.
function DuffelBagAttachment:_attach(player)
	local existing = self._worn[player]
	if existing and existing.Parent then return end
	local character = player.Character
	local torso = character and character:FindFirstChild(UPPER_TORSO)
	if not torso or not torso:IsA("BasePart") then return end -- no character/rig yet -- the next Sync retries

	local clone = self.template:Clone()
	clone:PivotTo(torso.CFrame * ATTACH_OFFSET)
	clone.Parent = character

	-- Locks the CURRENT relative offset (set via PivotTo just above) at
	-- creation time -- no separate C0/C1 bookkeeping needed, unlike a plain
	-- Weld.
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = clone.PrimaryPart
	weld.Part1 = torso
	-- Parented under the clone (not the character/torso) so destroying the
	-- clone on detach removes the weld with it automatically -- nothing left
	-- behind on the character.
	weld.Parent = clone.PrimaryPart

	self._worn[player] = clone

	-- Pop-in (spec addendum, 2026-09-17): welded first, at full scale, so the
	-- weld's own relative offset is captured against the model's real
	-- geometry -- THEN scaled down and tweened back up, growing in place.
	self._popTweens[player] = tweenScale(clone, POP_START_SCALE, WORN_SCALE, POP_IN_INFO)
end

-- Destroys the SPECIFIC tracked clone, never a name-based search (spec
-- addendum, 2026-09-13) -- correct even if some other DuffelBag-named model
-- somehow ever coexisted on one character. The WeldConstraint goes with it,
-- being parented to the clone's own PrimaryPart. Pop-out (spec addendum,
-- 2026-09-17): fire-and-forget -- claim/forfeiture/forced-eject must never
-- wait on a cosmetic shrink animation. self._worn is cleared immediately
-- (synchronously), so a re-attach for the SAME player can start a
-- brand-new clone right away without waiting for this one to finish
-- shrinking; the two animate independently.
function DuffelBagAttachment:_detach(player)
	local clone = self._worn[player]
	if not clone then return end
	self._worn[player] = nil
	self._popTweens[player] = tweenScale(clone, WORN_SCALE, POP_START_SCALE, POP_OUT_INFO, function()
		pcall(function() clone:Destroy() end)
	end)
end

-- hasBag must be computed by the caller from the exact same values already
-- being sent to the client (see pushDuffel in HeistServer/SlowFoodsServer),
-- never re-derived here -- that's what keeps this from being a second,
-- independently-triggered copy of the GUI's own visibility logic.
function DuffelBagAttachment:Sync(player, hasBag: boolean)
	if hasBag then
		self:_attach(player)
	else
		self:_detach(player)
	end
end

-- Session-end safety net (spec addendum, 2026-09-13): forcibly verified on
-- EVERY currently-connected player, not just whichever one is transitioning
-- right now -- protects against any missed :Sync call (e.g. a player who
-- disconnected mid-run and reconnected) leaving a stale weld equipped
-- indefinitely. Idempotent -- a no-op for anyone not currently wearing one.
function DuffelBagAttachment:ForceDetachAll(players)
	for _, player in ipairs(players) do
		self:_detach(player)
	end
end

-- PlayerRemoving cleanup, same shape as Forfeit:Forget/ZoneService:ForgetPlayer
-- elsewhere in this system -- the clone would vanish with the character
-- anyway, but this also clears the tracked reference so it can't leak.
function DuffelBagAttachment:Forget(player)
	self:_detach(player)
end

return DuffelBagAttachment

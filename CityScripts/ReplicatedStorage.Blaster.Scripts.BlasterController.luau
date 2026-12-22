-- Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- Constants
local Constants = require(ReplicatedStorage.Blaster.Constants)
local CameraAuthority = require(ReplicatedStorage.Modules.CameraAuthority)
local TouchInputController = require(script.Parent.TouchInputController)
-- every camera reaction (recoil, hits) through Combat.CameraFX (2026-12-17, the combat camera brief; was CameraRecoiler)
local CameraFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CameraFX"))
local ViewModelController = require(script.Parent.ViewModelController)
local CharacterAnimationController = require(script.Parent.CharacterAnimationController)
local MeleeController = require(script.Parent.MeleeController)
local GuiController = require(script.Parent.GuiController)
local disconnectAndClear = require(ReplicatedStorage.Utility.disconnectAndClear)
local getRayDirections = require(script.Parent.Parent.Utility.getRayDirections)
local drawRayResults = require(script.Parent.Parent.Utility.drawRayResults)
local castRays = require(script.Parent.Parent.Utility.castRays)
local thirdPersonAim = require(script.Parent.Parent.Utility.thirdPersonAim)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local canDamageHumanoid = require(script.Parent.Parent.Utility.canDamageHumanoid)
local stanceSpread = require(script.Parent.Parent.Utility.stanceSpread)
local DriveBy = require(ReplicatedStorage:WaitForChild("Vehicles"):WaitForChild("DriveBy")) -- (shooting out of a car, 2026-12-22)

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local remotes = ReplicatedStorage.Blaster.Remotes
local shootRemote = remotes.Shoot
local reloadRemote = remotes.Reload
local aimRemote = remotes:WaitForChild("AimPitch")

-- Shotgun-only pacing. PUMP_CYCLE_SECONDS is the pump action after each shot; the shell time scale
-- makes every shell but the last slightly quicker, so a full reload lands near the old total.
local PUMP_CYCLE_SECONDS = 0.25
local SHOTGUN_SHELL_TIME_SCALE = 0.85

local ZOOMED_FOV = 50
local CAMERA_OFFSET_ZOOMED = Vector3.new(0, 0, -2)
local ZOOMED_SENSITIVITY_SCALE = 0.5 -- Adjust this value to decrease sensitivity when zoomed in

local AIM_ASSIST_BIND_NAME = "AimAssist"
local AIM_ASSIST_CONE_ANGLE = math.rad(10)
local AIM_STICK_SPEED = 0.01

local BlasterController = {}
BlasterController.__index = BlasterController

function BlasterController.new(blaster: Tool)
	local viewModelController = ViewModelController.new(blaster)
	local guiController = GuiController.new(blaster)
	local touchInputController = TouchInputController.new(blaster)
	guiController.touchInput = touchInputController
	local characterAnimationController = CharacterAnimationController.new(blaster)

	local self = {
		blaster = blaster,
		viewModelController = viewModelController,
		guiController = guiController,
		touchInputController = touchInputController,
		characterAnimationController = characterAnimationController,
		activated = false,
		equipped = false,
		shooting = false,
		ammo = blaster:GetAttribute(Constants.AMMO_ATTRIBUTE),
		reloading = blaster:GetAttribute(Constants.RELOADING_ATTRIBUTE),
		infiniteAmmo = blaster:GetAttribute(Constants.INFINITE_AMMO_ATTRIBUTE) or false,
		isShotgun = blaster:GetAttribute(Constants.ISSHOTGUN_ATTRIBUTE) or false,
		reloadCancelRequested = false,
		connections = {},
		isZoomedIn = false,
		isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.GamepadEnabled,
		aimAssistBound = false,
	}
	setmetatable(self, BlasterController)

	-- Melee combos, heavy swings and block (combat depth, 2026-11-20).
	if blaster:GetAttribute(Constants.MELEE_HIT_EFFECT_ATTRIBUTE) ~= nil then
		self.melee = MeleeController.new(self)
	end

	self:initialize()

	return self
end

function BlasterController:isHumanoidAlive(): boolean
	return self.humanoid and self.humanoid.Health > 0
end

function BlasterController:canShoot(): boolean
	local hasAmmo = self.infiniteAmmo or self.ammo > 0
	return self:isHumanoidAlive() and self.equipped and hasAmmo and not self.reloading
		and (DriveBy.seatOf(self.humanoid) == nil or (DriveBy.ready ~= nil and DriveBy.ready()))
end

function BlasterController:canReload(): boolean
	-- An infinite-ammo weapon (melee) has nothing to reload, so the whole reload flow -- animation,
	-- remote, HUD state -- must never start.
	if self.infiniteAmmo then
		return false
	end

	local magazineSize = self.blaster:GetAttribute(Constants.MAGAZINE_SIZE_ATTRIBUTE)
	return self:isHumanoidAlive() and self.equipped and self.ammo < magazineSize and not self.reloading
end

-- A gun's kick (2026-12-17, picker "Kick, then mostly recover"): CameraFX.recoil springs the view back and keeps a share
-- of the gun's recoilMin..recoilMax on the aim, more the longer a burst runs, in the gun's own pattern. A melee swing's
-- camera is MeleeController's (by combo step).
function BlasterController:recoil()
	if self.melee then
		return
	end
	CameraFX.recoil(self.blaster, self.isZoomedIn == true)
end

-- The stance multiplier on this gun's spread (2026-12-02, Blaster.Utility.stanceSpread; ShotResolver rebuilds the same
-- cone from the server's view of the stance). A melee swing keeps its own fan: 1.
function BlasterController:stanceMultiplier(): number
	if self.blaster:GetAttribute(Constants.MELEE_HIT_EFFECT_ATTRIBUTE) then
		return 1
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local crouched = root ~= nil and root:GetAttribute("IsCrouching") == true
	return stanceSpread.of(stanceSpread.read(character, self.isZoomedIn == true, crouched))
end

function BlasterController:shoot()
	local spread = self.blaster:GetAttribute(Constants.SPREAD_ATTRIBUTE)
	if typeof(spread) == "number" then
		spread *= self:stanceMultiplier()
	end
	local raysPerShot = self.blaster:GetAttribute(Constants.RAYS_PER_SHOT_ATTRIBUTE)
	local range = self.blaster:GetAttribute(Constants.RANGE_ATTRIBUTE)
	local rayRadius = self.blaster:GetAttribute(Constants.RAY_RADIUS_ATTRIBUTE)
	local swingDelay = self.blaster:GetAttribute(Constants.SWING_DELAY_ATTRIBUTE) or 0

	-- One random pick, used for both views, so the first-person viewmodel and the third-person
	-- character never disagree about which swing/shoot variant is playing.
	local meleeHeavy = self.melee ~= nil and self.melee.heavyShot == true -- (MeleeController.release sets it for the heavy)
	local pickedAnimation = self.viewModelController:playShootAnimation()
	self.characterAnimationController:playShootAnimation(pickedAnimation)
	self:recoil()

	if not self.infiniteAmmo then
		self.ammo -= 1
		self.guiController:setAmmo(self.ammo)
	end

	-- Hit resolution is factored out so a melee weapon can defer it until the swing animation has
	-- visually reached the target. Animation, recoil and the ammo decrement stay immediate.
	--
	-- The aim is read live inside here rather than captured before the delay, so a swing connects
	-- wherever the camera is actually pointing at the moment of impact rather than being frozen to
	-- where it pointed when the button was pressed.
	--
	-- The timestamp (also the spread seed) is taken at the press, not at contact: the server paces shots
	-- by it, and a frame hitch during a melee swingDelay would otherwise shorten the gap to the next swing.
	local now = Workspace:GetServerTimeNow()
	self.lastShotTime = now -- MeleeController keys the combo and the heavy on it
	if DriveBy.shot then
		DriveBy.shot()
	end
	local function resolveHit()
		-- In first person the camera sits essentially at the character's head, so it's a valid shot origin.
		-- In third person the camera is off the shoulder and a long gun's muzzle is past the 5 studs the
		-- server's validateShot allows from the root part, so the shot leaves the head toward the point
		-- under the crosshair (thirdPersonAim). The tracer and flash still start at the muzzle.
		local isFirstPerson = player.CameraMode == Enum.CameraMode.LockFirstPerson or not self.viewModelController.thirdPerson

		local origin
		if isFirstPerson then
			origin = camera.CFrame
		else
			local character = player.Character
			local head = character and (character:FindFirstChild("Head") or character.PrimaryPart)
			if not head then
				return -- the character went during a melee swingDelay: nothing to shoot from
			end
			origin = thirdPersonAim(camera.CFrame, head.Position, range, function(from, direction)
				local result = castRays(player, from, { direction }, Constants.CROSSHAIR_RAY_RADIUS)[1]
				return if result.instance then result.position else nil
			end)
		end

		local rayDirections = getRayDirections(origin, raysPerShot, math.rad(spread), now)
		for index, direction in rayDirections do
			rayDirections[index] = direction * range
		end

		local rayResults = castRays(player, origin.Position, rayDirections, rayRadius)

		local tagged = {}
		local didTag = false
		for index, rayResult in rayResults do
			if rayResult.taggedHumanoid then
				tagged[tostring(index)] = rayResult.taggedHumanoid
				didTag = true
			end
		end

		if didTag then
			self.guiController:showHitmarker()
			-- the hit lands now, with its sound (drawRayResults below): a melee blow hits hard, with a hit-stop on you, the
			-- viewmodel and what you hit (a miss gets only the swing's nudge); a round on a body is a crisp tick
			if self.melee then
				local bodies: { Instance? } = { player.Character, self.viewModelController.model }
				for _, humanoid in tagged do
					table.insert(bodies, humanoid.Parent)
				end
				local damage = self.blaster:GetAttribute(Constants.DAMAGE_ATTRIBUTE)
				local weight = math.clamp((if type(damage) == "number" then damage else 40) / 40, 0.7, 1.5)
				CameraFX.play(if meleeHeavy then "meleeHeavyHit" else "meleeHit", { scale = weight, models = bodies })
			else
				CameraFX.play("hitConfirm")
			end
		end

		shootRemote:FireServer(now, self.blaster, origin, tagged)

		local muzzlePosition = self.viewModelController:getMuzzlePosition()
		drawRayResults(self.blaster, muzzlePosition, rayResults)
	end

	if swingDelay > 0 then
		task.delay(swingDelay, resolveHit)
	else
		resolveHit()
	end
end

function BlasterController:startShooting()
	-- A shotgun's shell-by-shell reload is interruptible: firing mid-reload aborts it and fires
	-- whatever is already chambered. Every other weapon keeps the old behaviour of simply being
	-- blocked while reloading (canShoot() below returns false).
	if self.isShotgun and self.reloading then
		self:cancelReload()
		while self.reloading do
			task.wait()
		end
		if self.ammo <= 0 then
			return
		end
	end

	if not self.infiniteAmmo and self.ammo == 0 then
		self:reload()
		return
	end

	if not self:canShoot() then
		return
	end

	local fireMode = self.blaster:GetAttribute(Constants.FIRE_MODE_ATTRIBUTE)

	if self.shooting then
		-- This press was held back by the client's own fire-rate cooldown: a dry-fire click. activate()
		-- reaches here once per press, so it plays at most once per held press. Semi only: not for auto
		-- fire (a re-press mid-loop keeps the loop firing, nothing is held back), not for a burst still
		-- firing rounds from its magazine (an empty one reloads above instead), and not for melee. A shot
		-- the server refuses never comes back to the client, so it cannot play this.
		if fireMode == Constants.FIRE_MODE.SEMI and not self.infiniteAmmo then
			self.guiController:playDryFire()
		end
		return
	end
	local rateOfFire = self.blaster:GetAttribute(Constants.RATE_OF_FIRE_ATTRIBUTE)

	if fireMode == Constants.FIRE_MODE.SEMI then
		self.shooting = true
		self:shoot()
		if self.isShotgun then
			task.wait(PUMP_CYCLE_SECONDS)
		end
		task.delay(60 / rateOfFire, function()
			self.shooting = false

			if self.ammo == 0 then
				self:reload()
			end
		end)
	elseif fireMode == Constants.FIRE_MODE.AUTO then
		task.spawn(function()
			self.shooting = true
			while self.activated and self:canShoot() do
				self:shoot()
				task.wait(60 / rateOfFire)
			end
			self.shooting = false

			if self.ammo == 0 then
				self:reload()
			end
		end)
	elseif fireMode == Constants.FIRE_MODE.BURST then
		-- Same shape as AUTO but bounded, and deliberately not gated on self.activated: releasing
		-- the trigger mid-burst does not cut the burst short. self.shooting stays true for the whole
		-- burst, so the guard at the top of this function blocks re-triggering until it finishes.
		task.spawn(function()
			self.shooting = true
			for _ = 1, Constants.BURST_ROUND_COUNT do
				if not self:canShoot() then
					break
				end
				self:shoot()
				task.wait(60 / rateOfFire)
			end
			self.shooting = false

			if self.ammo == 0 then
				self:reload()
			end
		end)
	end
end

function BlasterController:cancelReload()
	self.viewModelController:cancelReloadAnimation()
	self.reloadCancelRequested = true

	if self.reloadTask then
		task.cancel(self.reloadTask)
		self.reloadTask = nil
	end

	self.reloading = false
	self.guiController:setReloading(false)
end

function BlasterController:reload()
	if not self:canReload() then
		return
	end

	local reloadTime = self.blaster:GetAttribute(Constants.RELOAD_TIME_ATTRIBUTE)
	local magazineSize = self.blaster:GetAttribute(Constants.MAGAZINE_SIZE_ATTRIBUTE)

	self.reloading = true
	self.reloadCancelRequested = false
	self.guiController:setReloading(self.reloading)
	reloadRemote:FireServer(self.blaster)

	if self.isShotgun then
		-- One shell at a time, abortable between shells and mid-shell. For a shotgun reloadTime is
		-- the per-shell time, so the animation is scaled to each shell's own window rather than to
		-- the whole magazine.
		while self.ammo < magazineSize and self.equipped and not self.reloadCancelRequested do
			local isLastShell = (self.ammo + 1) == magazineSize
			local playTime = if isLastShell then reloadTime else reloadTime * SHOTGUN_SHELL_TIME_SCALE

			self.viewModelController:playReloadAnimation(playTime)
			self.characterAnimationController:playReloadAnimation(playTime)

			local elapsed = 0
			while elapsed < playTime do
				if self.reloadCancelRequested then
					self.reloading = false
					self.guiController:setReloading(false)
					return
				end
				elapsed += task.wait()
			end

			self.ammo += 1
			self.guiController:setAmmo(self.ammo)
		end

		self.reloading = false
		self.guiController:setReloading(false)
	else
		-- Unchanged monolithic reload for every non-shotgun weapon.
		self.viewModelController:playReloadAnimation(reloadTime)
		self.characterAnimationController:playReloadAnimation(reloadTime)

		self.reloadTask = task.delay(reloadTime, function()
			self.ammo = magazineSize
			self.reloading = false
			self.reloadTask = nil
			self.guiController:setAmmo(self.ammo)
			self.guiController:setReloading(self.reloading)
		end)
	end
end

function BlasterController:applyZoom()
	-- Camera ownership (FOV/CameraOffset/mouse sensitivity) goes through CameraAuthority so it
	-- resolves correctly against Crouch/Sprint/ShiftLock instead of last-write-wins.
	CameraAuthority.CameraOffset:Set("ADS", CAMERA_OFFSET_ZOOMED)
	CameraAuthority.FieldOfView:Set("ADS", ZOOMED_FOV)
	CameraAuthority.MouseDeltaSensitivity:Set("ADS", ZOOMED_SENSITIVITY_SCALE)

	self.isZoomedIn = true
	self.viewModelController:setAiming(true)
	self:startAimAssist()
	-- 2026-12-02: walking slows while aiming (Animate2 reads the local attribute AimSlow), and the server learns the
	-- aim in first person too (the shoulder view reports its own), so its spread matches this one (stanceSpread).
	if player.Character then
		player.Character:SetAttribute("AimSlow", true)
	end
	if not ShoulderCamera.active() then
		aimRemote:FireServer(0, true)
	end
end

function BlasterController:removeZoom()
	CameraAuthority.CameraOffset:Clear("ADS")
	CameraAuthority.FieldOfView:Clear("ADS")
	CameraAuthority.MouseDeltaSensitivity:Clear("ADS")

	local wasZoomed = self.isZoomedIn == true
	self.isZoomedIn = false
	self.viewModelController:setAiming(false)
	self:stopAimAssist()
	if player.Character then
		player.Character:SetAttribute("AimSlow", nil)
	end
	if wasZoomed and not ShoulderCamera.active() then
		aimRemote:FireServer(0, false)
	end
end

-- Finds the nearest valid enemy within a narrow cone in front of the camera, for the aim assist
-- loop to gently pull the crosshair toward while zoomed in. Reuses the same team-damage rules the
-- server enforces, so assist never latches onto a teammate you couldn't legally hit anyway.
function BlasterController:getClosestAimAssistTarget(): BasePart?
	local closestTarget: BasePart? = nil
	local closestAngle = math.huge

	for _, otherPlayer in Players:GetPlayers() do
		if otherPlayer == player then
			continue
		end

		local character = otherPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not (humanoid and rootPart) then
			continue
		end

		if not canDamageHumanoid(player, humanoid) then
			continue
		end

		local direction = (rootPart.Position - camera.CFrame.Position).Unit
		local angle = math.acos(camera.CFrame.LookVector:Dot(direction))

		if angle < AIM_ASSIST_CONE_ANGLE and angle < closestAngle then
			closestAngle = angle
			closestTarget = rootPart
		end
	end

	return closestTarget
end

function BlasterController:startAimAssist()
	if self.isMobile or self.aimAssistBound then
		return
	end
	self.aimAssistBound = true

	RunService:BindToRenderStep(AIM_ASSIST_BIND_NAME, Enum.RenderPriority.Camera.Value, function()
		local target = self:getClosestAimAssistTarget()
		if not target then
			return
		end

		local cameraPos = camera.CFrame.Position
		local direction = (target.Position - cameraPos).Unit
		local newLookVector = camera.CFrame.LookVector:Lerp(direction, AIM_STICK_SPEED)
		camera.CFrame = CFrame.lookAt(cameraPos, cameraPos + newLookVector)
	end)
end

function BlasterController:stopAimAssist()
	if not self.aimAssistBound then
		return
	end
	self.aimAssistBound = false
	RunService:UnbindFromRenderStep(AIM_ASSIST_BIND_NAME)
end

function BlasterController:activate()
	if self.activated then
		return
	end
	self.activated = true

	if self.melee then
		self.melee:press()
		return
	end
	-- in a car: out of the window first (DriveByClient), then the shot; an empty gun reloads inside
	if DriveBy.seatOf(self.humanoid) and (self.infiniteAmmo or self.ammo > 0) then
		if DriveBy.raise and DriveBy.raise() and self.equipped then
			if self.activated then
				self:startShooting()
			elseif not self.shooting and self:canShoot() then
				self:shoot() -- (a tap let go while leaning out: one round)
			end
		end
		return
	end
	self:startShooting()
end

function BlasterController:deactivate()
	if not self.activated then
		return
	end
	self.activated = false
	if self.melee then
		self.melee:release()
	end
end

function BlasterController:equip()
	if self.equipped then
		return
	end
	self.equipped = true
	pcall(function() -- (2026-12-21 later) a glint runs along the weapon as it comes out
		local handle = self.blaster:FindFirstChild("Handle") or self.blaster:FindFirstChildWhichIsA("BasePart", true)
		if handle then
			require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX")).attach("Equip", handle, nil, 4)
		end
	end)

	-- Resync ammo and reloading values
	self.ammo = self.blaster:GetAttribute(Constants.AMMO_ATTRIBUTE)
	self.reloading = self.blaster:GetAttribute(Constants.RELOADING_ATTRIBUTE)
	self.infiniteAmmo = self.blaster:GetAttribute(Constants.INFINITE_AMMO_ATTRIBUTE) or false
	self.isShotgun = self.blaster:GetAttribute(Constants.ISSHOTGUN_ATTRIBUTE) or false

	-- Enable view model
	self.viewModelController:enable()

	-- Enable GUI
	self.guiController:setAmmo(self.ammo)
	self.guiController:setReloading(self.reloading)
	self.guiController:enable()

	-- Enable touch input controller
	self.touchInputController:enable()

	-- Enable character animations
	self.characterAnimationController:enable()
	if self.melee then
		self.melee:enable()
	end

	-- Keep track of the humanoid in the character currently equipping the blaster.
	self.humanoid = self.blaster.Parent:FindFirstChildOfClass("Humanoid")

	-- BreakJointsOnDeath is off (RagdollController owns death presentation instead), so nothing else
	-- guarantees Tool.Unequipped fires when the character dies. Without this, a player who dies
	-- while zoomed into first person stays locked into a first-person view of their own ragdoll,
	-- with no Tool-side event left to reset the camera. unequip() already guards on self.equipped,
	-- so if the native Unequipped also fires the second call is a no-op.
	if self.humanoid then
		self.connections.died = self.humanoid.Died:Connect(function()
			self:unequip()
		end)
	end

	-- The crosshair opens with the stance's spread (2026-12-02; guns only).
	if not self.blaster:GetAttribute(Constants.MELEE_HIT_EFFECT_ATTRIBUTE) then
		self.connections.bloom = RunService.RenderStepped:Connect(function(dt)
			self.guiController:setBloom(self:stanceMultiplier(), dt)
		end)
	end

	-- Handle zoom events
	self.connections.zoomIn = UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			self:applyZoom()
		end
	end)

	self.connections.zoomOut = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			self:removeZoom()
		end
	end)
end

function BlasterController:unequip()
	if not self.equipped then
		return
	end
	self.equipped = false

	-- Force deactivate the blaster when unequipping it
	self:deactivate()

	-- If the blaster is being reloaded, stop it
	if self.reloadTask then
		task.cancel(self.reloadTask)
		self.reloadTask = nil
	end

	-- Disable view model
	self.viewModelController:disable()

	-- Disable GUI
	self.guiController:disable()

	-- Disable touch input controller
	self.touchInputController:disable()

	-- Disable character animations
	self.characterAnimationController:disable()
	if self.melee then
		self.melee:disable()
	end

	-- Clean up zoom connections
	if self.connections.zoomIn then
		self.connections.zoomIn:Disconnect()
		self.connections.zoomIn = nil
	end
	if self.connections.zoomOut then
		self.connections.zoomOut:Disconnect()
		self.connections.zoomOut = nil
	end
	if self.connections.died then
		self.connections.died:Disconnect()
		self.connections.died = nil
	end
	if self.connections.bloom then
		self.connections.bloom:Disconnect()
		self.connections.bloom = nil
	end

	-- Remove zoom adjustments
	self:removeZoom()
end

function BlasterController:initialize()
	-- (2026-11-20) the touch Reload button had no callback (TouchInputController.reloadCallback was never set, so a
	-- tap did nothing); VIEW and SWAP are the third-person buttons.
	self.touchInputController:setReloadCallback(function()
		self:reload()
	end)
	self.touchInputController:setViewCallbacks(function()
		self.viewModelController:toggleThirdPerson()
	end, ShoulderCamera.swapShoulder)
	table.insert(
		self.connections,
		self.blaster.Equipped:Connect(function()
			self:equip()
		end)
	)
	table.insert(
		self.connections,
		self.blaster.Unequipped:Connect(function()
			self:unequip()
		end)
	)
	table.insert(
		self.connections,
		self.blaster.Activated:Connect(function()
			self:activate()
		end)
	)
	table.insert(
		self.connections,
		self.blaster.Deactivated:Connect(function()
			self:deactivate()
		end)
	)
	table.insert(
		self.connections,
		UserInputService.InputBegan:Connect(function(inputObject: InputObject, processed: boolean)
			if processed then
				return
			end

			if
				inputObject.KeyCode == Constants.KEYBOARD_RELOAD_KEY_CODE
				or inputObject.KeyCode == Constants.GAMEPAD_RELOAD_KEY_CODE
			then
				self:reload()
			elseif
				inputObject.KeyCode == Constants.KEYBOARD_TOGGLE_VIEW_KEY_CODE
				or inputObject.KeyCode == Constants.GAMEPAD_TOGGLE_VIEW_KEY_CODE
			then
				self.viewModelController:toggleThirdPerson()
			elseif
				inputObject.KeyCode == Constants.KEYBOARD_SWAP_SHOULDER_KEY_CODE
				or inputObject.KeyCode == Constants.GAMEPAD_SWAP_SHOULDER_KEY_CODE
			then
				-- every Tool's controller hears the key; only the equipped one swaps (two swaps cancelled out)
				if self.equipped then
					ShoulderCamera.swapShoulder()
				end
			end
		end)
	)
end

function BlasterController:destroy()
	self:unequip()
	disconnectAndClear(self.connections)
	self.viewModelController:destroy()
	self.touchInputController:destroy()
	self.characterAnimationController:destroy()
	self.guiController:destroy()
end

return BlasterController

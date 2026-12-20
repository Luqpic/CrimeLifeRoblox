--!nocheck
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Blaster.Constants)
local CameraAuthority = require(ReplicatedStorage.Modules.CameraAuthority)
local disconnectAndClear = require(ReplicatedStorage.Utility.disconnectAndClear)
local WeaponViewmodelMotion = require(script.Parent.WeaponViewmodelMotion)
local CombatAudio = require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("CombatAudio"))
-- the reload's steps nudge the camera with their sounds (2026-12-17, Combat.CameraFX); the viewmodel is placed at
-- Camera + 3, after CameraFX's offset (+2), so the gun moves with the kicked or shaken view instead of against it
local CameraFX = require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("CameraFX"))
local SkinApplier = require(ReplicatedStorage.Cosmetics.SkinApplier)
local ShoulderCamera = require(script.Parent.ShoulderCamera)
local MuzzleFx = require(script.Parent.Parent.Utility.muzzleFx) -- (the anime muzzle flash, 2026-12-21)

local camera = Workspace.CurrentCamera
local player = Players.LocalPlayer
local viewModels = ReplicatedStorage.Blaster.ViewModels

-- Third person is the shoulder camera (Blaster.Scripts.ShoulderCamera, 2026-11-20), which also keeps the view the
-- player picked with V for the session. It replaced a fixed head offset rebuilt into camera.CFrame every frame.

-- Unequip camera reset: pulls the camera back to a clear, fixed third-person distance once no
-- weapon is equipped, then restores the normal free-zoom range. equippedCount is module-level (shared
-- by every Tool's ViewModelController, since they all require this same module) so that swapping
-- between weapons -- unequip old, equip new -- doesn't let the old tool's reset clobber the new tool's
-- camera setup: the reset only actually runs once the count confirms no weapon is equipped at all.
local UNEQUIPPED_ZOOM_DISTANCE = 10
local equippedCount = 0
-- The first-person put-away (2026-12-17 night): after an unequip in first person the viewmodel stays PUT_AWAY s on
-- its own render step while the weapon drops out of view (its draw run backwards), then the camera leaves the head.
local PUT_AWAY = 0.22
local PUT_AWAY_BIND = "ViewModelPutAway"

local ViewModelController = {}
ViewModelController.__index = ViewModelController

-- Arm clothing: dresses the viewmodel's bare arms in a sleeve mesh textured with whatever shirt
-- the player is actually wearing, so first-person hands match the character's real outfit.
local ARM_NAMES = { "LeftArm", "RightArm" }
local R15_ARM_NAMES = {
	LeftArm = "LeftUpperArm",
	RightArm = "RightUpperArm",
}
local SLEEVE_MESH_ID = "rbxassetid://488154609"
local SLEEVE_MESH_SCALE = Vector3.new(0.006, 0.02, 0.006)

local function createSleeve(name: string, armPart: BasePart): BasePart
	local sleeve = Instance.new("Part")
	sleeve.Name = name
	sleeve.Size = armPart.Size
	sleeve.Anchored = false
	sleeve.CanCollide = false
	sleeve.CanQuery = false
	sleeve.CanTouch = false
	sleeve.Massless = true
	sleeve.CastShadow = false
	sleeve.Material = Enum.Material.SmoothPlastic
	sleeve.Color = armPart.Color
	sleeve.CFrame = armPart.CFrame * CFrame.Angles(math.rad(90), 0, 0)
	sleeve.Parent = armPart.Parent

	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = SLEEVE_MESH_ID
	mesh.Scale = SLEEVE_MESH_SCALE
	mesh.Parent = sleeve

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = armPart
	weld.Part1 = sleeve
	weld.Parent = armPart
	return sleeve
end

-- Colours the sleeves with the character's arm colour (skin tone) and textures them with its shirt. Run at build, on
-- every equip and every second while held (2026-12-03, developer: "sometimes my hands are grey"): the tools are given
-- at spawn, often before the avatar's appearance has loaded, and a colour read then stayed the default grey all life.
local function applyArmsClothing(viewModel: Model)
	local character = Players.LocalPlayer.Character
	if not character then
		return
	end

	local shirt = character:FindFirstChildOfClass("Shirt")
	local shirtTemplate = if shirt and shirt.ShirtTemplate ~= "" then shirt.ShirtTemplate else nil

	for _, armName in ARM_NAMES do
		local armPart = viewModel:FindFirstChild(armName, true)
		if not (armPart and armPart:IsA("BasePart") and armPart.Parent) then
			continue
		end
		armPart.Transparency = 1
		local sleeve = armPart.Parent:FindFirstChild(armName .. "Sleeve") :: BasePart?
		if not sleeve then
			sleeve = createSleeve(armName .. "Sleeve", armPart)
		end
		local referencePart = character:FindFirstChild(R15_ARM_NAMES[armName] or armName)
		if referencePart and referencePart:IsA("BasePart") and sleeve.Color ~= referencePart.Color then
			sleeve.Color = referencePart.Color
		end
		local decal = sleeve:FindFirstChild("SleeveDecal") :: Decal?
		if shirtTemplate and not decal then
			decal = Instance.new("Decal")
			decal.Name = "SleeveDecal"
			decal.Face = Enum.NormalId.Back
			decal.Parent = sleeve
		end
		if decal then
			if shirtTemplate then
				if decal.Texture ~= shirtTemplate then
					decal.Texture = shirtTemplate
				end
			else
				decal:Destroy()
			end
		end
	end
end

function ViewModelController.new(blaster: Tool)
	-- Despite the blaster streaming mode being set to Atomic, objects outside of workspace are not streamed.
	-- This means we need to WaitForChild, since the blaster will be parented to the player's Backpack initially.
	local handle = blaster:WaitForChild("Handle")
	local sounds = blaster:WaitForChild("Sounds")

	local viewModelName = blaster:GetAttribute(Constants.VIEW_MODEL_ATTRIBUTE)
	local viewModelTemplate = viewModels[viewModelName]

	local viewModel = viewModelTemplate:Clone()
	local muzzle = viewModel:FindFirstChild("MuzzleAttachment", true)
	assert(muzzle, `{viewModel} is missing MuzzleAttachment!`)

	applyArmsClothing(viewModel)

	-- The viewmodel is parented into Workspace to render, which puts the player's own first-person
	-- weapon geometry directly in the path of their own shots. A thin ray (every gun's rayRadius is
	-- 0.4-0.5) slips past it, but a fatter one does not: the crowbar's swings were being absorbed by
	-- its own viewmodel 2.83 studs from the camera, which is what made melee hits feel like they
	-- "needed a certain angle" -- only swings angled away from the viewmodel got through. The Tool's
	-- own parts are already tagged for exactly this reason; the viewmodel was simply missed.
	for _, descendant in viewModel:GetDescendants() do
		if descendant:IsA("BasePart") then
			CollectionService:AddTag(descendant, Constants.RAY_EXCLUDE_TAG)
		end
	end


	-- The viewModel needs to be parented to the DataModel in order to load animations, otherwise it will throw an error
	viewModel.Parent = ReplicatedStorage

	-- Melee trail. Resolved from both models because the viewmodel is hidden in third person and
	-- the Tool is hidden in first person -- same split the muzzle already uses below in update().
	local trail = viewModel:FindFirstChild("Trail", true)
	local toolTrail = blaster:FindFirstChild("Trail", true)

	-- Shipped asset references remain in the template for rollback; authored joint motion owns playback.
	local shootNames = {}
	for _, animation in viewModel.Animations:GetChildren() do
		if animation:IsA("Animation") and animation.Name:lower():find("shoot") then
			table.insert(shootNames, animation.Name)
		end
	end
	table.sort(shootNames)
	if #shootNames == 0 then table.insert(shootNames, "Shoot") end

	local self = {
		enabled = false,
		blaster = blaster,
		handle = handle,
		model = viewModel,
		muzzle = muzzle,
		shootNames = shootNames,
		toolInstances = {},
		connections = {},
		stride = 0,
		bobbing = 0,
		thirdPerson = false,
		trail = trail, -- nil for every weapon except the crowbar
		toolTrail = toolTrail,
		lastShootAnimation = nil,
		trailSequence = 0,
	}
	setmetatable(self, ViewModelController)
	-- your own weapon's sounds, on this screen through Combat.CombatAudio (2026-12-17 later): a shot through the Indoor or
	-- Outdoor bus by where you stand, the rest (reload, equip) through Combat; pooled, never a new Sound per shot
	self.motion = WeaponViewmodelMotion.new(viewModel, blaster, function(name)
		local sound = sounds:FindFirstChild(name)
		if name == "Shoot" then
			CombatAudio.shot(sound, nil, blaster, true)
		else
			local template = CombatAudio.pick(sound)
			if template then
				CombatAudio.template(template, nil, CombatAudio.group("Combat"), { priority = 2 })
			end
			CameraFX.reloadStep(name, blaster)
		end
	end)

	-- Dressed last, after the model is built and WeaponViewmodelMotion has solved the joints.
	-- Ordering is load-bearing: that module asserts on a weapon it has no profile for and the
	-- exception aborts BlasterController.new, so anything that runs before it can take first person
	-- down with it. Colour is the only thing written, so the solved joints are unaffected.
	self:dressViewModel()

	return self
end

-- Re-applies the equipped skin to the viewmodel. Guarded because this is appearance code sitting
-- inside the viewmodel-build/equip path -- a failed skin must cost the player a colour, never their
-- first-person rig (mirrors WeaponShopService's own guard around CosmeticsService.applyToTool).
function ViewModelController:dressViewModel()
	local ok, err = pcall(SkinApplier.applyKey, self.model, self.blaster:GetAttribute("SkinId"))
	if not ok then
		warn("[Cosmetics] failed to skin the " .. self.blaster.Name .. " viewmodel: " .. tostring(err))
	end
end

function ViewModelController:update(deltaTime: number)
	local player = game.Players.LocalPlayer
	local character = player.Character
	local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart or not character:FindFirstChild("Head") then
		return
	end

	-- the avatar may still be loading its colours or shirt: catch up once a second while held
	if os.clock() - (self.dressedAt or 0) > 1 then
		self.dressedAt = os.clock()
		applyArmsClothing(self.model)
	end

	-- Gliding into first person after an equip (2026-11-21): still drawn as third person until the camera arrives.
	local isFirstPerson = player.CameraMode == Enum.CameraMode.LockFirstPerson or (not self.thirdPerson and not self.glidingIn)

	self.model.Parent = Workspace
	for _, part in self.model:GetDescendants() do
		if part:IsA("BasePart") or part:IsA("Decal") then
			part.LocalTransparencyModifier = if isFirstPerson then 0 else 1
		end
	end

	for _, instance in self.toolInstances do
		instance.LocalTransparencyModifier = if isFirstPerson then 1 else 0
	end

	if isFirstPerson then
		local viewmodelMuzzle = self.model:FindFirstChild("MuzzleAttachment", true)
		local toolMuzzle = self.blaster:FindFirstChild("MuzzleAttachment", false)
		if viewmodelMuzzle then
			self.muzzle = viewmodelMuzzle
		end
	else
		local toolMuzzle = self.blaster:FindFirstChild("MuzzleAttachment", true)
		local viewmodelMuzzle = self.model:FindFirstChild("MuzzleAttachment", false)
		if toolMuzzle then
			self.muzzle = toolMuzzle
		end
	end

	-- MouseBehavior is owned by CameraAuthority now (set once in enable()/disable()), not every frame.
	-- Third person: the shoulder camera runs whenever it can (it steps aside for panels, dialogue, seats, ragdoll and
	-- death, and is entered again from here); it owns the facing and the camera offset.
	if isFirstPerson then
		ShoulderCamera.exit()
	elseif not ShoulderCamera.active() and not self.glidingIn then
		ShoulderCamera.enter()
	end

	local moveSpeed = (humanoidRootPart.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local motionOffset = self.motion:step(deltaTime, moveSpeed, humanoidRootPart:GetAttribute("IsSprinting") == true)
	self.model:PivotTo(camera.CFrame * Constants.VIEW_MODEL_OFFSET * motionOffset)
end

function ViewModelController:checkForToolInstance(instance: Instance)
	if not (instance:IsA("BasePart") or instance:IsA("Decal")) then
		return
	end

	local tool = instance:FindFirstAncestorOfClass("Tool")
	if not tool then
		return
	end

	table.insert(self.toolInstances, instance)
end

function ViewModelController:hideToolInstances()
	local character = self.blaster.Parent

	table.insert(
		self.connections,
		character.DescendantAdded:Connect(function(descendant: Instance)
			self:checkForToolInstance(descendant)
		end)
	)

	table.insert(
		self.connections,
		character.DescendantRemoving:Connect(function(descendant: Instance)
			local index = table.find(self.toolInstances, descendant)
			if index then
				table.remove(self.toolInstances, index)
			end
		end)
	)

	-- Re-registered every enable(), not just once at construction: self.connections is fully
	-- disconnected on every :disable() (below, via stopHidingToolInstances), so a listener set up only
	-- once in .new() would silently stop working after the player's first weapon swap. The viewmodel
	-- is built once per Tool instance, so without a live listener here a skin change made while this
	-- weapon is equipped would redress the world Tool but leave the viewmodel on its old colour until
	-- the next respawn -- first and third person would visibly disagree. Re-dressing immediately below
	-- also catches a skin changed while the weapon was unequipped, so it is already current on re-equip.
	self:dressViewModel()
	table.insert(
		self.connections,
		self.blaster:GetAttributeChangedSignal("SkinId"):Connect(function()
			self:dressViewModel()
		end)
	)
	-- The loaded round (a launcher's rocket) follows the Tool's replicated ammo, the same way the Tool's
	-- own copy does on the server (WeaponShopService.grantWeapon), so first and third person agree.
	-- Registered here for the same reason as the skin listener above.
	self:showLoadedRound()
	for _, attribute in { Constants.AMMO_ATTRIBUTE, Constants.RELOADING_ATTRIBUTE } do
		table.insert(
			self.connections,
			self.blaster:GetAttributeChangedSignal(attribute):Connect(function()
				self:showLoadedRound()
			end)
		)
	end

	for _, descendant in character:GetDescendants() do
		self:checkForToolInstance(descendant)
	end
end

-- Also shown for the whole reload: the viewmodel's reload carries the round in the hand from the start
-- (picked up below the view, see WeaponViewmodelMotion's launcher reload), not only once it is loaded.
function ViewModelController:showLoadedRound()
	local empty = (self.blaster:GetAttribute(Constants.AMMO_ATTRIBUTE) or 0) <= 0
		and self.blaster:GetAttribute(Constants.RELOADING_ATTRIBUTE) ~= true
	for _, part in self.model:GetDescendants() do
		if part:IsA("BasePart") and part:GetAttribute(Constants.HIDE_WHEN_EMPTY_ATTRIBUTE) then
			part.Transparency = if empty then 1 else 0
		end
	end
end

function ViewModelController:stopHidingToolInstances()
	table.clear(self.toolInstances)
	disconnectAndClear(self.connections)
end

function ViewModelController:getMuzzlePosition(): Vector3
	return self.muzzle.WorldPosition
end

function ViewModelController:playShootAnimation(): string?
	local isFirstPerson = player.CameraMode == Enum.CameraMode.LockFirstPerson or not self.thirdPerson

	local options = {}
	for _, name in self.shootNames do
		if #self.shootNames == 1 or name ~= self.lastShootAnimation then table.insert(options, name) end
	end
	local pickedName = options[math.random(1, #options)]
	self.lastShootAnimation = pickedName
	self.motion:shoot(pickedName)

	-- A melee weapon has no muzzle flash, so its MuzzleAttachment is deliberately empty. Indexing
	-- the emitters directly would throw here, and an error raised inside shoot()'s call chain leaves
	-- BlasterController's self.shooting flag set, permanently soft-locking the weapon.
	-- the anime muzzle flash (2026-12-21, Combat.AnimeFX v2); the old FlashEmitter while its sheet is not uploaded
	local played = MuzzleFx.play(self.blaster, self.muzzle)
	local flashEmitter = self.muzzle:FindFirstChild("FlashEmitter")
	if flashEmitter and played == 0 then
		flashEmitter:Emit(1)
	end

	if isFirstPerson and played == 0 then
		local circleEmitter = self.muzzle:FindFirstChild("CircleEmitter")
		if circleEmitter then
			circleEmitter:Emit(1)
		end
	end

	-- Whichever model the player is actually looking at owns the visible trail.
	local trail = if isFirstPerson then self.trail else self.toolTrail
	if trail then
		self.trailSequence += 1
		local sequence = self.trailSequence
		trail.Enabled = true
		-- Keep the unchanged third-person clip's original one-second trail.
		local trailDuration = if isFirstPerson then (self.blaster:GetAttribute(Constants.SWING_DELAY_ATTRIBUTE) or 0.2) + 0.18 else 1
		task.delay(trailDuration, function()
			if self.trailSequence == sequence and trail.Parent then trail.Enabled = false end
		end)
	end

	return pickedName
end

function ViewModelController:playReloadAnimation(reloadTime: number)
	self.motion:reload(reloadTime)
end

function ViewModelController:cancelReloadAnimation()
	self.motion:cancelReload()
end

function ViewModelController:setAiming(aiming: boolean)
	self.motion:setAiming(aiming)
	ShoulderCamera.setAiming(aiming)
end

function ViewModelController:enable()
	if self.enabled then
		return
	end
	self.enabled = true
	equippedCount += 1
	applyArmsClothing(self.model)
	self.dressedAt = os.clock()

	-- A fresh equip starts in the view the player last picked with V this session: third person by default
	-- (developer, 2026-11-20; ShoulderCamera keeps the choice). CameraMode is forced either way, never inferred:
	-- first person must be LockFirstPerson or the camera stays wherever Classic zoom last left it while the
	-- viewmodel renders as if the camera were at the head; third person must be Classic for the shoulder camera.
	self.thirdPerson = ShoulderCamera.prefersThird()
	player:SetAttribute("ViewMode", if self.thirdPerson then "third" else "first")
	if self.thirdPerson then
		player.CameraMode = Enum.CameraMode.Classic
	elseif player.CameraMode == Enum.CameraMode.LockFirstPerson then
		-- a swap from another weapon in first person: already in the head, nothing to glide (2026-12-01)
	else
		player.CameraMode = Enum.CameraMode.Classic
		-- First person glides in from wherever the camera was (2026-11-21; LockFirstPerson alone cut straight in).
		self.glidingIn = true
		CameraAuthority.glideZoom(0.5, function()
			self.glidingIn = false
			if self.enabled and not self.thirdPerson then
				player.CameraMode = Enum.CameraMode.LockFirstPerson
			end
		end)
	end
	CameraAuthority.MouseBehavior:Set("Blaster", Enum.MouseBehavior.LockCenter)

	pcall(RunService.UnbindFromRenderStep, RunService, PUT_AWAY_BIND) -- (drawn again mid put-away)
	RunService:BindToRenderStep(
		Constants.VIEW_MODEL_BIND_NAME,
		Enum.RenderPriority.Camera.Value + 3,
		function(deltaTime: number)
			self:update(deltaTime)
		end
	)
	self.model.Parent = Workspace
	self:hideToolInstances()

	self.motion:equip()

	-- Explicit, marker-independent equip sound. See the loading loop for why this does not rely on
	-- the animation carrying a "Sound" marker. Plays even if the Equip animation itself failed to
	-- load, since the sound is not conditional on the track.
	-- 2026-12-01: the draw sound is OBT's per weapon kind, played for every character by
	-- StarterPlayerScripts.BackHolsterClient (developer: "equip/dequip animation from OBT with sounds"); the tool's own
	-- Sounds.Equip is no longer played here, so a draw is heard once.
end

function ViewModelController:disable()
	if not self.enabled then
		return
	end
	self.enabled = false
	equippedCount -= 1

	RunService:UnbindFromRenderStep(Constants.VIEW_MODEL_BIND_NAME)
	self:stopHidingToolInstances()
	-- First person: the weapon drops out of view before it goes; a weapon drawn meanwhile cuts it short (a swap).
	local putting = not self.thirdPerson and not self.glidingIn and player.CameraMode == Enum.CameraMode.LockFirstPerson
	if putting then
		self.motion:putAway(PUT_AWAY)
		RunService:BindToRenderStep(PUT_AWAY_BIND, Enum.RenderPriority.Camera.Value + 3, function(deltaTime: number)
			self.model:PivotTo(camera.CFrame * Constants.VIEW_MODEL_OFFSET * self.motion:step(deltaTime, 0, false))
		end)
	else
		self.model.Parent = nil
	end
	local function putDone()
		pcall(RunService.UnbindFromRenderStep, RunService, PUT_AWAY_BIND)
		if not self.enabled then
			self.model.Parent = nil
			self.motion:reset()
		end
	end

	-- The view is handed back only when no weapon follows (2026-12-01, developer: "When I switch my guns, the camera has
	-- to readjust, no need to do that when I am holding a gun and switching to a gun, I need the screen to be smooth"):
	-- a gun to gun swap unequips one and equips the next in the same frame, so the camera work below is deferred and
	-- skipped when equippedCount says another weapon is out. The shoulder view (its offset, zoom and facing), the
	-- first person lock and the mouse lock then carry straight over to the next gun; it used to drop them and blend back.
	self.glidingIn = false
	local function handBack()
		if equippedCount > 0 then
			return
		end
		-- Undo the Set("Blaster", ...) from enable() -- MouseBehavior falls back to whatever the next
		-- highest-priority source wants (e.g. ShiftLock) instead of unconditionally resetting to Default.
		CameraAuthority.MouseBehavior:Clear("Blaster")
		ShoulderCamera.exit()
		-- Undo the LockFirstPerson forced in enable() -- without a weapon equipped the camera should be
		-- free to orbit/zoom normally again.
		player.CameraMode = Enum.CameraMode.Classic
		-- Pull the camera back to a clear third-person distance so it's obvious no weapon is active: a glide there
		-- (2026-11-21; it was pinned for one frame, a cut from first person).
		CameraAuthority.glideZoom(UNEQUIPPED_ZOOM_DISTANCE)
	end
	task.defer(function()
		if not putting then
			handBack()
		elseif equippedCount > 0 then
			putDone()
		else
			task.delay(PUT_AWAY, function()
				putDone()
				handBack()
			end)
		end
	end)

	if not putting then
		self.motion:reset()
	end
	self.trailSequence += 1
	if self.trail then self.trail.Enabled = false end
	if self.toolTrail then self.toolTrail.Enabled = false end
end

function ViewModelController:toggleThirdPerson()
	if not self.enabled or self.switching then
		return
	end
	if self.thirdPerson then
		-- Third to first person glides into the head, then locks there (2026-11-21; it cut straight in).
		self.switching = true
		ShoulderCamera.leave(function()
			self.switching = false
			if not self.enabled then
				return
			end
			self.thirdPerson = false
			ShoulderCamera.setPrefersThird(false)
			player.CameraMode = Enum.CameraMode.LockFirstPerson
		end)
		return
	end
	-- First to third: Classic, and the shoulder view blends out from the head (ShoulderCamera.enter).
	self.thirdPerson = true
	ShoulderCamera.setPrefersThird(true)
	player.CameraMode = Enum.CameraMode.Classic
end

function ViewModelController:destroy()
	disconnectAndClear(self.connections)
	self:disable()
	pcall(RunService.UnbindFromRenderStep, RunService, PUT_AWAY_BIND) -- (no put-away for a weapon that is gone)
	self.motion:destroy()
	self.model:Destroy()
end

return ViewModelController

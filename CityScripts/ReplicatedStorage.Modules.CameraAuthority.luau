--!strict
-- CameraAuthority: shared, client-only PropertyAuthority instances for every camera/Humanoid
-- property that more than one system needs to drive. Both the Movement system and the Blaster
-- system must call through these instead of writing the underlying property directly, so that
-- unequipping/un-crouching/etc. always falls back to whatever the next-highest-priority system
-- wants instead of stomping it.
--
-- Priority orders are deliberately explicit here (not inferred from connection order):
--   FieldOfView:           Menu > Cuffed > Dialogue > ADS > Sprint > Crouch
--   CameraOffset:          Shoulder > Car > ADS > Crouch
--   MinZoomDistance:       Glide > Shoulder > Blaster > BobbingCamera
--   MaxZoomDistance:       Glide > Shoulder > Blaster > BobbingCamera
--   MouseBehavior:         Panel > Blaster > ShiftLock
--   MouseIconEnabled:      Panel > Blaster
--
-- "Panel" (UI.Panels, 2026-12-16, developer: "ensure the cursor is always a free cursor when there's a frame GUI on the
-- screen while you are equiping a weapon so your screen is not stuck on your camera. Apply this to future modules"):
-- while any panel is open the cursor is free and shown, over the equipped gun's LockCenter and hidden cursor. Every frame
-- GUI opens through UI.Panels, so a new one gets this for nothing.
--   MouseDeltaSensitivity: ADS
--
-- "Car" (StarterPlayerScripts.DriveByClient, 2026-12-22): a gun out in a car in first person; the eye on the real head,
-- which sits lower than the engine's guess, and out of the window while shooting. Applied at once, eased by its owner.
--
-- "Shoulder" (Blaster.Scripts.ShoulderCamera, 2026-11-20) is the third-person shoulder view: it outranks ADS (aiming
-- over the shoulder pulls the shoulder offset in instead of pushing the camera forward) and folds Crouch's drop into
-- its own offset. Its CameraOffset is applied at once, not tweened: it moves every frame with the wall clamp.
--
-- Crouch deliberately does NOT touch Min/MaxZoomDistance: narrowing the zoom-distance range
-- makes Roblox's own camera controller hard-clamp the player's LIVE zoom distance into the new
-- bounds instantly (a visible snap when the player was zoomed out past the new max), and
-- Roblox has no way to restore that distance when the range widens back on un-crouch -- the
-- clamp is a one-way street, not a cache-and-restore. Crouch conveys its feel through
-- FieldOfView and CameraOffset only, both of which we fully control and already tween.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local PropertyAuthority = require(script.Parent.PropertyAuthority)

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

-- Every camera change glides over GLIDE_TIME (2026-11-21, developer: "Ensure all camera movements are fluid, no sudden
-- cuts when using the weapons"; picker "Quick 0.2 s"; 0.3 before).
local GLIDE_TIME = 0.2
local TWEEN_INFO = TweenInfo.new(GLIDE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function currentHumanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local CameraAuthority = {}

-- Aiming glides like OBT's guns (2026-12-01, developer: "Reuse the aiming animation ... from OBT"; picker "OBT's aim
-- glide"): into ADS the zoom takes OBT's AIM_TWEEN (0.8 s Quint out), the shoulder offset eases in over 0.35 s; out of
-- ADS both glide home over OBT's RELEASE_TIME (0.3 s). Every other change keeps GLIDE_TIME.
-- 2026-12-05 night (developer: "When I aim using my weapons, the camera would not glide"): the Quint out curve did half
-- the zoom in 0.1 s (measured 72 to 64 in one frame): it read as a snap. Now an ease in and out over AIM_IN_TIME.
local AIM_IN_TIME = 0.4
local AIM_IN_FOV = TweenInfo.new(AIM_IN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local AIM_IN_OFFSET = TweenInfo.new(AIM_IN_TIME * 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
local AIM_OUT = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function infoFor(source: string?, previous: string?, aimIn: TweenInfo): TweenInfo
	if source == "ADS" then
		return aimIn
	elseif previous == "ADS" then
		return AIM_OUT
	end
	return TWEEN_INFO
end

local fovTween: Tween? = nil
local fovSource: string? = nil
-- "Menu" outranks "ADS" deliberately: an open full-screen menu is its own camera context and should
-- win outright over an in-progress zoom, rather than being silently overridden by it. "Dialogue"
-- (NPC conversations) sits just under it and is deliberately a SEPARATE source rather than reusing
-- "Menu": values here are keyed by source name, so two systems sharing one would overwrite each
-- other's value and, worse, either one's Clear would drop the other's contribution entirely.
-- "Shoulder" (2026-12-02): the shoulder view's own slightly wider view, the lowest claim (Blaster.Constants.SHOULDER_FOV).
-- "Cuffed" (2026-12-05 night, ArrestClient): the view closes in on you while you are being cuffed.
CameraAuthority.FieldOfView = PropertyAuthority.new(camera.FieldOfView, { "Menu", "Cuffed", "Dialogue", "ADS", "Sprint", "Crouch", "Shoulder" }, function(value: number, source: string?)
	if fovTween then
		fovTween:Cancel()
	end
	local info = infoFor(source, fovSource, AIM_IN_FOV)
	fovSource = source
	fovTween = TweenService:Create(camera, info, { FieldOfView = value })
	fovTween:Play()
end)

local cameraOffsetTween: Tween? = nil
local offsetSource: string? = nil
CameraAuthority.CameraOffset = PropertyAuthority.new(Vector3.new(0, 0, 0), { "Shoulder", "Car", "ADS", "Crouch" }, function(value: Vector3, source: string?)
	local humanoid = currentHumanoid()
	if not humanoid then
		return
	end
	if cameraOffsetTween then
		cameraOffsetTween:Cancel()
	end
	local previous = offsetSource
	offsetSource = source
	if source == "Shoulder" or source == "Car" then
		humanoid.CameraOffset = value
		return
	end
	cameraOffsetTween = TweenService:Create(humanoid, infoFor(source, previous, AIM_IN_OFFSET), { CameraOffset = value })
	cameraOffsetTween:Play()
end)

CameraAuthority.MinZoomDistance = PropertyAuthority.new(0.5, { "Glide", "Shoulder", "Blaster", "BobbingCamera" }, function(value: number)
	player.CameraMinZoomDistance = value
end)

CameraAuthority.MaxZoomDistance = PropertyAuthority.new(30, { "Glide", "Shoulder", "Blaster", "BobbingCamera" }, function(value: number)
	player.CameraMaxZoomDistance = value
end)

-- Glides the zoom distance from where the camera is to `to` over GLIDE_TIME (eased), then lets go and calls `done`
-- (2026-11-21). Roblox's camera jumps to a new zoom limit at once (into first person, out after an unequip); this walks
-- a pinned limit ("Glide", above every other source) there instead. A new glide replaces a running one (its `done` is
-- dropped).
local glideId = 0
function CameraAuthority.glideZoom(to: number, done: (() -> ())?)
	glideId += 1
	local id = glideId
	local from = (camera.CFrame.Position - camera.Focus.Position).Magnitude
	local start = os.clock()
	task.spawn(function()
		while id == glideId do
			local t = math.clamp((os.clock() - start) / GLIDE_TIME, 0, 1)
			local zoom = from + (to - from) * (t * t * (3 - 2 * t))
			-- the max first when growing, the min first when shrinking, so the pair never crosses
			if zoom >= player.CameraMaxZoomDistance then
				CameraAuthority.MaxZoomDistance:Set("Glide", zoom)
				CameraAuthority.MinZoomDistance:Set("Glide", zoom)
			else
				CameraAuthority.MinZoomDistance:Set("Glide", zoom)
				CameraAuthority.MaxZoomDistance:Set("Glide", zoom)
			end
			if t >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		if id ~= glideId then
			return
		end
		CameraAuthority.MinZoomDistance:Clear("Glide")
		CameraAuthority.MaxZoomDistance:Clear("Glide")
		if done then
			done()
		end
	end)
end

-- Set only while this module is itself writing UserInputService.MouseBehavior, so the
-- property-changed listener at the bottom of this file can tell our own writes apart from an
-- external writer's.
local applyingMouseBehavior = false

local function writeMouseBehavior(value: Enum.MouseBehavior)
	applyingMouseBehavior = true
	UserInputService.MouseBehavior = value
	applyingMouseBehavior = false
end

CameraAuthority.MouseBehavior = PropertyAuthority.new(Enum.MouseBehavior.Default, { "Panel", "Blaster", "ShiftLock" }, writeMouseBehavior)
CameraAuthority.MouseIconEnabled = PropertyAuthority.new(true, { "Panel", "Blaster" }, function(value: boolean)
	UserInputService.MouseIconEnabled = value
end)

CameraAuthority.MouseDeltaSensitivity = PropertyAuthority.new(1, { "ADS" }, function(value: number)
	UserInputService.MouseDeltaSensitivity = value
end)

-- Sources that belong to exactly ONE character and must never outlive it. The normal
-- death -> respawn path has each consumer clear its own on the Dead state, but a respawn that
-- bypasses that state (e.g. player:LoadCharacter()) skips the cleanup entirely and strands the
-- registration on these session-lifetime singletons: the old character's FOV/offset/zoom stay
-- applied, and the NEXT character's identical Set() silently no-ops (PropertyAuthority
-- deliberately suppresses re-applying an unchanged value), so crouch/sprint/ADS appear to stop
-- working for the rest of the session. Handled here rather than in each consumer so no consumer
-- needs its own copy of this lifecycle fix.
-- "Blaster" and "BobbingCamera" are deliberately NOT cleared -- they have their own lifecycle
-- (tool equip/unequip, and BobbingCamera's permanent top-level registration) that this would fight.
local CHARACTER_SCOPED_SOURCES = { "Crouch", "Sprint", "ADS", "ShiftLock", "Shoulder" }
local CHARACTER_SCOPED_AUTHORITIES = {
	CameraAuthority.FieldOfView,
	CameraAuthority.CameraOffset,
	CameraAuthority.MinZoomDistance,
	CameraAuthority.MaxZoomDistance,
	CameraAuthority.MouseBehavior,
	CameraAuthority.MouseDeltaSensitivity,
}

player.CharacterAdded:Connect(function()
	for _, authority in CHARACTER_SCOPED_AUTHORITIES do
		for _, source in CHARACTER_SCOPED_SOURCES do
			-- Only clear sources this authority actually arbitrates (MouseBehavior, for example,
			-- has no "Crouch"), so the intent stays readable and can't drift from priorityOrder.
			if table.find(authority._priorityOrder, source) then
				authority:Clear(source)
			end
		end
	end
end)

-- The default PlayerModule CameraModule (and this place's PlayerGui.Freecam.FreecamScript) also
-- assign UserInputService.MouseBehavior directly, outside this authority's knowledge, and nothing
-- reasserts against them any more -- the per-frame reasserts that used to were removed as
-- redundant against each other. So re-apply our own resolved value whenever an external writer
-- changes it while a source is still registered here. When no source is registered we leave the
-- property alone, so clearing the last source really does hand control back instead of pinning a
-- stale value (and so this can never fight itself into a loop).
UserInputService:GetPropertyChangedSignal("MouseBehavior"):Connect(function()
	if applyingMouseBehavior then
		return
	end

	local authority = CameraAuthority.MouseBehavior
	if authority._currentSource == nil then
		return
	end

	local resolved = authority._lastAppliedValue
	if UserInputService.MouseBehavior ~= resolved then
		writeMouseBehavior(resolved)
	end
end)

-- Your body shows in every cutscene shot (2026-12-09, developer: "When I am in first person and do finisher, I don't see
-- my character. Please consider first person actions in the future"). First person fades the character
-- (LocalTransparencyModifier, Roblox's camera) and Roblox stops updating that once the camera is Scriptable, so a
-- finisher, dialogue, the crew or crate stage, the death screen or a car shot filmed you invisible. While the camera is
-- Scriptable this puts the fade back to 0 on the character's own parts, accessories and face (the back-holster and
-- pocket copies and Tools keep their own: BackHolsterClient and the viewmodel own those). Back on Custom, Roblox's camera
-- fades it again in first person. Every Scriptable shot gets it: a new first-person action needs nothing more.
local function ownedElsewhere(d: Instance, character: Model): boolean
	local at = d.Parent
	while at and at ~= character do
		if at:IsA("Tool") or at.Name == "BackWeapon" or at.Name == "PocketWeapon" then
			return true
		end
		at = at.Parent
	end
	return false
end

local bodyStep: RBXScriptConnection? = nil
local function watchCameraType()
	local scripted = camera.CameraType == Enum.CameraType.Scriptable
	if scripted and not bodyStep then
		bodyStep = RunService.RenderStepped:Connect(function()
			local character = player.Character
			local head = character and character:FindFirstChild("Head") :: BasePart?
			if not (character and head and head.LocalTransparencyModifier > 0) then
				return
			end
			for _, d in character:GetDescendants() do
				if (d:IsA("BasePart") or d:IsA("Decal")) and d.LocalTransparencyModifier > 0 and not ownedElsewhere(d, character) then
					d.LocalTransparencyModifier = 0
				end
			end
		end)
	elseif not scripted and bodyStep then
		bodyStep:Disconnect()
		bodyStep = nil
	end
end
camera:GetPropertyChangedSignal("CameraType"):Connect(watchCameraType)
watchCameraType()

return CameraAuthority

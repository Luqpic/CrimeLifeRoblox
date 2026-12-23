local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Constants = require(ReplicatedStorage.Blaster.Constants)
local InputCategorizer = require(script.Parent.InputCategorizer)
local disconnectAndClear = require(ReplicatedStorage.Utility.disconnectAndClear)
local WeaponIcons = require(ReplicatedStorage.UI.WeaponIconsDiagonal) :: { [string]: string }
local Panels = require(ReplicatedStorage.UI.Panels)
local HudLayout = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("HudLayout"))
local CameraAuthority = require(ReplicatedStorage.Modules.CameraAuthority)
local Kit = require(ReplicatedStorage.UI.Kit)
local Transitions = require(ReplicatedStorage.UI.Transitions)
local CameraFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CameraFX"))

-- 2026-12-01 (developer: "Put the weapon HUD (the one on the right) to the bottom left and make it slide instead of
-- sudden cut when you equip and dequip"; picker "PC bottom left, phone by fire"; "I don't want to crowd the screen ...
-- mobile and tablet players"). Mouse and pad: the card rests bottom left, on the minimap's left edge and CARD_GAP above
-- it, and slides in from the left screen edge on equip and back out on dequip. Touch (phones, tablets): the card stays
-- hidden and a small ammo pill rides above the fire button (BlasterTouchGui), so the thumbstick corner stays clear.
-- While a panel holds the HUD away (UI.Panels) the card just switches: Panels owns its slide then.
local CARD_GAP = 10
-- MinimapGui.Minimap is authored at (115, -105 from the bottom), 220 tall; this gui pads 20 px
local CARD_FALLBACK = UDim2.new(0, 95, 1, -315)
local SLIDE_IN = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local SLIDE_OUT = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local PILL_SIZE = Vector2.new(112, 42)
-- the one ammo pill on the touch buttons, and which weapon's controller is writing it
local pillOwner: any = nil

local player = Players.LocalPlayer
local playerGui = player.PlayerGui
local blasterGuiTemplate = script.BlasterGui
local reticleGuiTemplate = script.ReticleGui
local hitmarkerSound = script.Hitmarker
local HITMARKER_SOUND_VOLUME = hitmarkerSound.Volume
-- Richer hit feedback (combat, 2026-11-20): a body hit marks white, a server-confirmed headshot red with a higher
-- ding, a kill a bigger red X with a lower, louder one. The server confirms through the existing DamageIndicator
-- (isHeadshot) and KillConfirmed remotes.
local remotes = ReplicatedStorage.Blaster.Remotes
local HIT_COLOR = Color3.fromRGB(255, 255, 255)
local HEADSHOT_COLOR = Color3.fromRGB(255, 62, 65)
local MARKS = {
	hit = { color = HIT_COLOR, rotation = 0, scale = 2, pitch = 1, volume = 1 },
	headshot = { color = HEADSHOT_COLOR, rotation = 0, scale = 2.3, pitch = 1.3, volume = 1.2 },
	kill = { color = HEADSHOT_COLOR, rotation = 45, scale = 2.8, pitch = 0.8, volume = 1.6 },
}
-- Dry-fire click for a trigger press the client's own fire-rate cooldown held back (BlasterController).
local dryFireSound = script.DryFire
-- A headshot has its own sound on top of the higher ding (2026-12-02, combat brief: "distinct audio differentiation
-- between standard body hits and headshots"): Creator Store "Headshot Ding" 118799613600209.
local headshotSound = script:FindFirstChild("Headshot") :: Sound?
-- (2026-12-17 later, the combat sound overhaul) the hit marks are in the Interface group (its slider on the player card),
-- and a kill lands a low thump under its ding (Combat.CombatAudio KillThump): a kill reads apart from a hit by weight
local CombatAudio = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CombatAudio"))
for _, s in { hitmarkerSound, dryFireSound, headshotSound } do
	if s then
		(s :: Sound).SoundGroup = CombatAudio.group("Interface")
	end
end

local AMMO_TEXT_FORMAT_STRING = `<font transparency="0.5">%s</font>%s`

local function isTouch(): boolean
	return InputCategorizer.getLastInputCategory() == InputCategorizer.InputCategory.Touch
end

local function scaleOf(gui: Instance): number
	local s = gui:FindFirstChildOfClass("UIScale")
	return if s then s.Scale else 1
end

local GuiController = {}
GuiController.__index = GuiController

function GuiController.new(blaster: Tool)
	local magazineSize = blaster:GetAttribute(Constants.MAGAZINE_SIZE_ATTRIBUTE)
	local leadingZeros = #tostring(magazineSize)
	local infiniteAmmo = blaster:GetAttribute(Constants.INFINITE_AMMO_ATTRIBUTE) or false

	local blasterGui = blasterGuiTemplate:Clone()
	-- 2026-12-01 (developer: "Fix the alignment of the words and numbers ... add a small logo of the weapon behind
	-- the GUI"): a fixed card, the name centred on top, the count and the magazine on one baseline below, and the
	-- weapon's icon faint behind them. The name never changes for the life of this GUI, so it is set once here.
	local card = blasterGui.Blaster
	card.NameLabel.Text = string.upper(blaster.Name)
	-- (2026-12-01 round 2, developer: "the weapon can be seen above the borders of the frame, make it behind the frame":
	-- the picture lives in ArtClip, a clip just inside the card's rim)
	local art = card:FindFirstChild("WeaponArt", true) :: ImageLabel?
	if art then
		art.Image = WeaponIcons[blaster.Name] or blaster.TextureId
	end
	-- An infinite-ammo weapon (melee) has no count worth showing, so the readout is hidden outright
	-- rather than left displaying a number that never moves: the name alone, centred in a shorter card.
	card.Ammo.Visible = not infiniteAmmo
	-- the bullet is the card's own, big at its left (2026-12-01, developer: "Put the bullet icon on the left side of the
	-- box, and make it big and clear"); out of the count's row
	local bullet = card:FindFirstChild("Bullet")
	if bullet and bullet:IsA("GuiObject") then
		bullet.Visible = not infiniteAmmo
	end
	if infiniteAmmo then
		card.Size = UDim2.fromOffset(card.Size.X.Offset, 64)
		card.NameLabel.AnchorPoint = Vector2.new(0, 0.5)
		card.NameLabel.Position = UDim2.fromScale(0, 0.5)
		card.NameLabel.Size = UDim2.new(1, 0, 0, 30)
		card.NameLabel.TextSize = 22
	end
	blasterGui.Blaster.Ammo.MagazineLabel.Text = `/{magazineSize}`
	blasterGui.Enabled = false
	blasterGui.Parent = playerGui

	local reticleGui = reticleGuiTemplate:Clone()
	reticleGui.Enabled = false
	reticleGui.Parent = playerGui

	local scaleTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local transparencyTweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local hitmarkerScaleTween = TweenService:Create(reticleGui.Hitmarker.UIScale, scaleTweenInfo, { Scale = 1 })
	local hitmarkerTransparencyTween =
		TweenService:Create(reticleGui.Hitmarker, transparencyTweenInfo, { GroupTransparency = 1 })

	local self = {
		blaster = blaster,
		blasterGui = blasterGui,
		reticleGui = reticleGui,
		hitmarkerScaleTween = hitmarkerScaleTween,
		hitmarkerTransparencyTween = hitmarkerTransparencyTween,
		enabled = false,
		leadingZeros = leadingZeros,
		infiniteAmmo = infiniteAmmo,
		ammo = 0,
		reloading = false,
		connections = {},
	}
	setmetatable(self, GuiController)
	-- The server's word on a hit this player landed: a headshot or a kill re-marks the reticle (only while this
	-- weapon's reticle is the live one).
	local damageIndicator = remotes:FindFirstChild("DamageIndicator")
	if damageIndicator then
		table.insert(self.connections, damageIndicator.OnClientEvent:Connect(function(_humanoid, _total, isHeadshot)
			if self.enabled and isHeadshot then
				self:showHitmarker("headshot")
				CameraFX.play("headshot") -- with the headshot mark and its sound (2026-12-17, Combat.CameraFX)
			end
		end))
	end
	local killConfirmed = remotes:FindFirstChild("KillConfirmed")
	if killConfirmed then
		table.insert(self.connections, killConfirmed.OnClientEvent:Connect(function(...)
			-- (2026-12-21, Combat.AnimeFX v2) the brush-ink X where the body dropped (LevelingService sends name, xp, at)
			local at = select(3, ...)
			if typeof(at) == "Vector3" then
				local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
				local cam = workspace.CurrentCamera
				AnimeFX.burst("KillPop", CFrame.lookAt(at + Vector3.new(0, 2, 0),
					if cam then cam.CFrame.Position else at + Vector3.zAxis), nil, 3.5)
			end
			if self.enabled then
				self:showHitmarker("kill")
				CameraFX.play("kill")
			end
		end))
	end
	self:initialize()
	return self
end

function GuiController:initialize()
	table.insert(
		self.connections,
		self.blasterGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			self:updateScale()
		end)
	)
	-- UI 2.2 (2026-12-20): the card rests above the crew strip, which grows and shrinks with the crew out
	table.insert(self.connections, HudLayout.changed:Connect(function()
		self:updateAlignment()
	end))

	table.insert(
		self.connections,
		InputCategorizer.lastInputCategoryChanged:Connect(function()
			self:updateAlignment()
		end)
	)

	self:updateScale()
	self:updateAlignment()
end

function GuiController:updateScale()
	-- Mouse and pad (2026-12-01): the card matches the HUD round it (the cash readout and the minimap), which
	-- UIScaleController scales with Custom Inventory's ResponsiveScale; it was a size bigger than both. Touch keeps the
	-- default touch controls' rule.
	local hud = playerGui:FindFirstChild("Custom Inventory")
	local hudScale = hud and hud:FindFirstChildOfClass("UIScale")
	if hudScale and not self.hudScaleWatched then
		self.hudScaleWatched = true
		table.insert(self.connections, hudScale:GetPropertyChangedSignal("Scale"):Connect(function()
			task.defer(function() -- (after the minimap has followed it)
				self:updateScale()
				self:updateAlignment()
			end)
		end))
	end
	local minScreenSize = math.min(self.blasterGui.AbsoluteSize.X, self.blasterGui.AbsoluteSize.Y)
	local isSmallScreen = minScreenSize < Constants.UI_SMALL_SCREEN_THRESHOLD
	-- UI 2.0 (2026-12-19): the card scales with the HUD (UI.HudLayout), at least 0.75 so the count stays readable
	self.blasterGui.UIScale.Scale = if isTouch() then (if isSmallScreen then Constants.UI_SMALL_SCREEN_SCALE else 1)
		else math.max(HudLayout.scale(), 0.75)
end

-- Where the card rests: its bottom left CARD_GAP above the live minimap's top left while that is on screen at rest,
-- else the minimap's authored spot. Worked out in this gui's own units (its padding and UIScale): where offset 0 puts
-- the card's anchor is measured, then the card is moved onto the target.
function GuiController:cardRest(): UDim2
	-- UI 2.0 (2026-12-19, board 03): bottom left at the safe edge (the minimap moved to the top right)
	local card = self.blasterGui.Blaster
	if Panels.hudAway() then
		return CARD_FALLBACK
	end
	local saved = card.Position
	local anchor = card.AnchorPoint
	local rest = HudLayout.position(card, HudLayout.weaponCard())
	card.Position, card.AnchorPoint = saved, anchor
	return rest
end

-- Past the left screen edge from `rest`.
function GuiController:cardAway(rest: UDim2): UDim2
	local card = self.blasterGui.Blaster
	local k = scaleOf(self.blasterGui)
	local saved = card.Position
	card.Position = rest
	local right = card.AbsolutePosition.X + card.AbsoluteSize.X
	card.Position = saved
	return rest - UDim2.fromOffset(math.ceil((right + 24) / k), 0)
end

-- The touch ammo pill above the fire button: on this weapon's own touch buttons (self.touchInput, BlasterController).
-- (It went onto the first weapon's, hidden while another is out: with several guns no count showed. 2026-12-22)
function GuiController:touchPill(): Frame?
	local buttons = self.touchInput and self.touchInput.gui:FindFirstChild("Buttons")
	local shoot = buttons and buttons:FindFirstChild("ShootButton")
	if not (buttons and shoot and shoot:IsA("GuiObject")) then
		return nil
	end
	local pill = buttons:FindFirstChild("AmmoPill") :: Frame?
	if not pill then
		local frame = Instance.new("Frame")
		frame.Name = "AmmoPill"
		frame.AnchorPoint = Vector2.new(0.5, 1)
		frame.Size = UDim2.fromOffset(PILL_SIZE.X, PILL_SIZE.Y)
		frame.BackgroundColor3 = Color3.fromRGB(30, 38, 72)
		frame.BackgroundTransparency = 0
		frame.Visible = false
		local count = Instance.new("TextLabel")
		count.Name = "Count"
		count.BackgroundTransparency = 1
		count.Size = UDim2.fromScale(1, 1)
		count.RichText = true
		count.TextSize = 22
		count.TextColor3 = Color3.new(1, 1, 1)
		count.Text = ""
		count.ZIndex = 2
		count.Parent = frame
		frame.Parent = buttons
		Kit.skin(frame, "PillNavy", { always = true })
		Kit.text(count)
		pill = frame
	end
	self.touchInput:placePill()
	return pill
end

function GuiController:updateAlignment()
	local card = self.blasterGui.Blaster
	card.AnchorPoint = Vector2.new(0, 1)
	-- touch: the pill by the fire button carries the count; the card stays out of the thumbstick corner
	card.Visible = not isTouch()
	if self.enabled then
		if isTouch() then
			self:showPill(true)
		else
			self:showPill(false)
			if not Panels.hudAway() then
				self.rest = self:cardRest()
				card.Position = self.rest
			end
		end
	end
end

function GuiController:showPill(shown: boolean)
	if shown then
		local pill = if not self.infiniteAmmo then self:touchPill() else nil
		if pill then
			pillOwner = self
			pill.Visible = true
			self:updateAmmoText()
		end
	elseif pillOwner == self then
		pillOwner = nil
		local pill = self:touchPill()
		if pill then
			pill.Visible = false
		end
	end
end

-- The card slides in from (or out past) the left screen edge and fades as it goes.
function GuiController:slide(shown: boolean)
	local card = self.blasterGui.Blaster
	self.slideGeneration = (self.slideGeneration or 0) + 1
	local generation = self.slideGeneration
	if self.slideTween then
		self.slideTween:Cancel()
		self.slideTween = nil
	end
	if Panels.hudAway() or not card.Visible then
		self.blasterGui.Enabled = shown
		return
	end
	if shown then
		self.blasterGui.Enabled = true
		local rest = self:cardRest()
		self.rest = rest
		card.Position = self:cardAway(rest)
		Transitions.refresh(card)
		Transitions.set(card, 1)
		self.slideTween = TweenService:Create(card, SLIDE_IN, { Position = rest })
		self.slideTween:Play()
		Transitions.fade(card, 0, SLIDE_IN.Time)
	else
		local rest = self.rest or card.Position
		self.slideTween = TweenService:Create(card, SLIDE_OUT, { Position = self:cardAway(rest) })
		self.slideTween:Play()
		Transitions.fade(card, 1, SLIDE_OUT.Time, function()
			if generation ~= self.slideGeneration then
				return
			end
			self.blasterGui.Enabled = false
			card.Position = rest
			Transitions.set(card, 0)
		end)
	end
end

function GuiController:updateAmmoText()
	if self.infiniteAmmo then
		return
	end

	local zeroText = ""
	local ammoText = ""

	-- A shotgun reloads shell by shell, so its count rises through the reload and is shown as it does;
	-- a magazine weapon keeps the dashes until the whole magazine is in.
	if self.reloading and not self.blaster:GetAttribute(Constants.ISSHOTGUN_ATTRIBUTE) then
		zeroText = string.rep("-", self.leadingZeros)
	else
		ammoText = tostring(self.ammo)
		local numZeros = self.leadingZeros - #ammoText
		if numZeros > 0 then
			-- Add leading zeros to the ammo text, using rich text to give them a higher transparency
			zeroText = string.rep("0", numZeros)
		end
	end

	self.blasterGui.Blaster.Ammo.AmmoLabel.Text = string.format(AMMO_TEXT_FORMAT_STRING, zeroText, ammoText)
	self:lowAmmo()
	if pillOwner == self then
		local pill = self:touchPill()
		local count = pill and pill:FindFirstChild("Count") :: TextLabel?
		if count then
			count.Text = `{if self.reloading then "--" else tostring(self.ammo)}<font size="15" transparency="0.35"> / {self.blaster:GetAttribute(Constants.MAGAZINE_SIZE_ATTRIBUTE)}</font>`
		end
	end
end

-- UI 2.0 (2026-12-19, Claude Design board 03 "Weapon card"): at 20 % of the magazine or less the count pulses cherry
-- (0.45 s Sine, back and forth) until a reload brings it up; the label's own colour comes back after.
local LOW_RATIO = 0.2
local LOW_COLOR = Color3.fromRGB(255, 79, 107)
function GuiController:lowAmmo()
	local label = self.blasterGui.Blaster.Ammo.AmmoLabel :: TextLabel
	local magazine = tonumber(self.blaster:GetAttribute(Constants.MAGAZINE_SIZE_ATTRIBUTE)) or 0
	local low = not self.reloading and magazine > 0 and self.ammo <= math.floor(magazine * LOW_RATIO)
	if low == (self.lowPulse ~= nil) then
		return
	end
	if low then
		self.lowRest = label.TextColor3
		self.lowPulse = TweenService:Create(label,
			TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { TextColor3 = LOW_COLOR })
		self.lowPulse:Play()
	else
		self.lowPulse:Cancel()
		self.lowPulse = nil
		label.TextColor3 = self.lowRest or label.TextColor3
	end
end

function GuiController:setAmmo(ammo: number)
	self.ammo = ammo
	self:updateAmmoText()
end

function GuiController:setReloading(reloading: boolean)
	self.reloading = reloading
	self:updateAmmoText()
end

function GuiController:playDryFire()
	dryFireSound:Play()
end

function GuiController:showHitmarker(kind: string?)
	local mark = MARKS[kind or "hit"] or MARKS.hit
	for _, line in self.reticleGui.Hitmarker:GetChildren() do
		if line:IsA("Frame") then
			line.BackgroundColor3 = mark.color
		end
	end
	self.reticleGui.Hitmarker.Rotation = mark.rotation
	-- Slightly delay the hitmarker sound so it doesn't overlap the shooting sound. A gun's sound only (2026-12-05 evening,
	-- developer: "Remove whatever gun shots I hear when I attack a civilian using the machete": the laser-tag hit marker
	-- played on every melee kill and crit; a melee weapon's own Hit sound already plays).
	local character = game:GetService("Players").LocalPlayer.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local melee = tool ~= nil and tool:GetAttribute(Constants.MELEE_HIT_EFFECT_ATTRIBUTE) ~= nil
	task.delay(Constants.HITMARKER_SOUND_DELAY, function()
		if melee then
			if kind == "headshot" and headshotSound then
				headshotSound:Play()
			end
			return
		end
		hitmarkerSound.PlaybackSpeed = mark.pitch
		hitmarkerSound.Volume = HITMARKER_SOUND_VOLUME * mark.volume
		hitmarkerSound:Play()
		if kind == "kill" then
			CombatAudio.play("KillThump", nil, { pitch = 0.6 })
		end
		if kind == "headshot" and headshotSound then
			headshotSound:Play()
		end
	end)

	if self.hitmarkerScaleTween.PlaybackState == Enum.PlaybackState.Playing then
		self.hitmarkerScaleTween:Cancel()
	end
	if self.hitmarkerTransparencyTween.PlaybackState == Enum.PlaybackState.Playing then
		self.hitmarkerTransparencyTween:Cancel()
	end

	self.reticleGui.Hitmarker.GroupTransparency = 0
	self.reticleGui.Hitmarker.UIScale.Scale = mark.scale

	self.hitmarkerScaleTween:Play()
	self.hitmarkerTransparencyTween:Play()
end

-- The crosshair opens with the shot's spread (2026-12-02): its box grows by the stance multiplier (stanceSpread), eased;
-- the arms sit on the box's edges, so they spread apart.
function GuiController:setBloom(k: number, dt: number)
	local reticle = self.reticleGui:FindFirstChild("Reticle") :: Frame?
	if not reticle then
		return
	end
	self.reticleBase = self.reticleBase or reticle.Size.X.Offset
	local bloom = self.bloom or 1
	bloom += (k - bloom) * (1 - math.exp(-Constants.RETICLE_BLOOM_SPEED * dt))
	self.bloom = bloom
	local px = math.floor(self.reticleBase * bloom + 0.5)
	if reticle.Size.X.Offset ~= px then
		reticle.Size = UDim2.fromOffset(px, px)
	end
end

function GuiController:enable()
	if self.enabled then
		return
	end
	self.enabled = true
	self.reticleGui.Enabled = true
	self:updateScale()
	self:updateAlignment()
	if isTouch() then
		self.blasterGui.Enabled = true -- (the card is hidden: the pill shows the count)
	else
		self:slide(true)
	end

	CameraAuthority.MouseIconEnabled:Set("Blaster", false) -- (an open panel's "Panel" claim shows it anyway)
end

function GuiController:disable()
	if not self.enabled then
		return
	end
	self.enabled = false
	self.reticleGui.Enabled = false
	self:showPill(false)
	if isTouch() then
		self.blasterGui.Enabled = false
	else
		self:slide(false)
	end

	CameraAuthority.MouseIconEnabled:Clear("Blaster")
end

function GuiController:destroy()
	self:disable()
	if self.slideTween then
		self.slideTween:Cancel()
	end
	if self.lowPulse then
		self.lowPulse:Cancel() -- (a looping tween is not cleaned up by the label's Destroy on its own)
		self.lowPulse = nil
	end
	disconnectAndClear(self.connections)
	self.blasterGui:Destroy()
	self.reticleGui:Destroy()
end

return GuiController

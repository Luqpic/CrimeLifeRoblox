--!strict
-- The crate roll's 3D stage (2026-12-01; developer: "The rolling GUI looks meh, it doesn't feel climatic. I like OBT's
-- one because it feels cinematic, I want that too for Crimelife" and "I want the cards to be 3d"; picked "A 3D crate
-- stage": the menu slides away, letterbox bars, the camera cuts to a lit crate room; the crate shakes and bursts
-- open, real 3D cards circle clockwise and the winner flips in front of the camera).
-- Client only. The room is built locally high above the city when a roll starts (never replicated, never streamed)
-- and removed when the player leaves the crates. The crate is the city's own weapon cache box (the warehouse's
-- Box1, ReplicatedStorage.Gacha.StageCrate, with a lid plate added so it can blow off).
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(script.Parent:WaitForChild("Config"))
local UI = ReplicatedStorage:WaitForChild("UI")
local Kit = require(UI:WaitForChild("Kit"))
local CinematicBars = require(UI:WaitForChild("CinematicBars"))
local UiParticles = require(UI:WaitForChild("UiParticles"))
local WeaponIcons = require(UI:WaitForChild("WeaponIconsDiagonal")) :: { [string]: string }
local CrewPortrait = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Portrait"))

local player = Players.LocalPlayer

local CrateStage = {}

local ORIGIN = CFrame.new(0, 2600, 0) -- high above the city: nothing of the map in view
local PEDESTAL_TOP = 1.2
local RING_Y, RING_R, RING_CARDS = 5.4, 6.4, 12
local CARD = Vector3.new(2.1, 2.75, 0.14)
local SPIN_TIME, SPIN_TURNS = 3.4, 3
local CAM_START = CFrame.lookAt(Vector3.new(0, 9.5, 21), Vector3.new(0, 3.6, 0))
local CAM_RING = CFrame.lookAt(Vector3.new(0, 9, 16.5), Vector3.new(0, 4.6, 0))
local REVEAL_AT = Vector3.new(0, 6.2, 10.2) -- the winner's spot, close to the camera
local GOLD = Color3.fromRGB(255, 210, 80)
local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }
local BLOCK_ACTION = "CrateStageBlock"
local RING_LIME = Color3.fromRGB(120, 170, 35)
-- A recruit's entrance (2026-12-08, crew polish): the camera on the pedestal, and a sting by tier. Since 2026-12-09
-- evening the house reveals (RevealCommon to RevealLegendary); they were APM Music stings (9039712090 short tag,
-- 9039712094, 9045298695 heist brass hit, 9045751375 the 1812 Overture's sting), kept here in case they come back.
local HERO_CAM = CFrame.lookAt(Vector3.new(0, 4.3, 7.6), Vector3.new(0, 3.5, 0))
-- (the house sounds, 2026-12-09 evening: UI.SoundIds; the reveal stings by rarity, the reel tick)
local HouseSounds = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("SoundIds"))
local STINGS = { Common = HouseSounds.RevealCommon, Rare = HouseSounds.RevealRare, Epic = HouseSounds.RevealEpic,
	Legendary = HouseSounds.RevealLegendary }

local folder: Folder? = nil
local crate: Model? = nil
local camLocal = CAM_START
local shakeUntil, shakePower = 0, 0
local skipped = false
local soundTemplates = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("SoundTemplates")

local function sound(name: string, volume: number?, pitch: number?)
	local template = soundTemplates:FindFirstChild(name)
	if template and template:IsA("Sound") then
		local s = template:Clone()
		s.Volume = volume or s.Volume
		s.PlaybackSpeed = pitch or 1
		s.Parent = workspace.CurrentCamera
		s:Play()
		s.Ended:Once(function()
			s:Destroy()
		end)
	end
end

local function at(local_: Vector3): Vector3
	return ORIGIN:PointToWorldSpace(local_)
end

local function block(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Size = size
	p.CFrame = ORIGIN * cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Parent = folder
	return p
end

-- The room: a dark navy box (no sky, no sun), a round pedestal with a lime ring, a warm key light from above and two
-- cool rim lights. About a dozen parts, built once per visit.
local function buildRoom()
	local navy, deep = Color3.fromRGB(14, 18, 42), Color3.fromRGB(8, 11, 28)
	block("Floor", Vector3.new(90, 1, 90), CFrame.new(0, -0.5, 0), deep)
	block("Back", Vector3.new(90, 44, 1), CFrame.new(0, 21, -26), navy)
	block("Front", Vector3.new(90, 44, 1), CFrame.new(0, 21, 34), navy)
	block("Left", Vector3.new(1, 44, 90), CFrame.new(-34, 21, 0), navy)
	block("Right", Vector3.new(1, 44, 90), CFrame.new(34, 21, 0), navy)
	block("Ceiling", Vector3.new(90, 1, 90), CFrame.new(0, 42, 0), deep)
	block("Pedestal", Vector3.new(PEDESTAL_TOP, 9, 9), CFrame.new(0, PEDESTAL_TOP / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(38, 48, 90), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
	-- the lime trim: a disc just under the pedestal's top, a little wider, so only its rim shows (a full neon disc bloomed
	-- into a yellow floor)
	block("Ring", Vector3.new(0.16, 9.5, 9.5), CFrame.new(0, PEDESTAL_TOP - 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)),
		RING_LIME, Enum.Material.Neon, Enum.PartType.Cylinder)
	local key = block("KeyLight", Vector3.new(1, 1, 1), CFrame.new(0, 20, 6), deep)
	key.Transparency = 1
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 55
	spot.Range = 34
	spot.Brightness = 5
	spot.Color = Color3.fromRGB(255, 236, 200)
	spot.Shadows = true
	spot.Parent = key
	for i, x in { -14, 14 } do
		local rim = block("Rim" .. i, Vector3.new(1, 1, 1), CFrame.new(x, 9, -10), deep)
		rim.Transparency = 1
		local light = Instance.new("PointLight")
		light.Name = "RimLight"
		light.Range = 24
		light.Brightness = 2.2
		light.Color = Color3.fromRGB(80, 120, 255)
		light.Parent = rim
	end
	local fx = block("Fx", Vector3.new(1, 1, 1), CFrame.new(0, 4, 0), deep)
	fx.Transparency = 1
	local flash = Instance.new("PointLight")
	flash.Name = "Flash"
	flash.Range = 26
	flash.Brightness = 0
	flash.Color = GOLD
	flash.Parent = fx
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = Kit.PIECES.Twinkle.id
	sparks.Rate = 0
	sparks.Lifetime = NumberRange.new(0.6, 1.1)
	sparks.Speed = NumberRange.new(14, 30)
	sparks.SpreadAngle = Vector2.new(70, 70)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	sparks.Acceleration = Vector3.new(0, -22, 0)
	sparks.Drag = 2
	sparks.LightEmission = 1
	sparks.Color = ColorSequence.new(GOLD)
	sparks.Parent = fx
end

-- 2026-12-01 (developer: "Find a crate box from creator store or design yourself in Blender as the initial one looks too
-- plain and ugly"; picker "Match the crate icons"): StageCrate is the Creator Store wooden chest (2865396247): Body and
-- Lid are its wood, MetalBottom and MetalTop its bands, KeyHole its lock. Standard: warm wood, gold bands, a brass lock.
-- Premium: navy wood, gold bands and a glowing violet gem for a lock, as the crate screen's icons draw them.
local WOOD, NAVY, BAND = Color3.fromRGB(150, 96, 52), Color3.fromRGB(46, 58, 110), Color3.fromRGB(255, 190, 46)
local GEM = Color3.fromRGB(176, 110, 255)
-- 2026-12-01 round 2 (developer: "Add textures on the model crates"; picker "Roblox materials"): wood planks on the
-- body and lid, metal on the bands and the brass lock; the Premium gem stays glowing neon.
local function paintCrate(model: Model, name: string)
	local premium = name == "Premium"
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Material = Enum.Material.Metal
			if p.Name == "Body" or p.Name == "Lid" then
				p.Material = Enum.Material.WoodPlanks
				p.Color = if premium then NAVY else WOOD
			elseif p.Name == "KeyHole" and premium then
				p.Color = GEM
				p.Material = Enum.Material.Neon
				local glow = Instance.new("PointLight")
				glow.Color = GEM
				glow.Range = 8
				glow.Brightness = 2
				glow.Parent = p
			else
				p.Color = BAND
			end
		end
	end
end

local function placeCrate(name: string)
	if crate then
		crate:Destroy()
	end
	local template = script.Parent:FindFirstChild("StageCrate")
	if not (template and template:IsA("Model")) then
		return
	end
	local m = template:Clone()
	paintCrate(m, name)
	local _, size = m:GetBoundingBox()
	m:PivotTo(ORIGIN * CFrame.new(0, PEDESTAL_TOP + size.Y / 2, 0) * CFrame.Angles(0, math.rad(20), 0))
	m.Parent = folder
	crate = m
end

-- A card: a thin slab with the drawn card back on BOTH faces (2026-12-01, developer: "During the roll, I saw the back of
-- the card when it was spinning which spoils the surprise"): a winner's weapon face replaces the Back face's card back
-- at the flip's half turn (flipCard), when the card is edge-on to the camera.
local function makeCard(): Part
	local p = Instance.new("Part")
	p.Name = "Card"
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Size = CARD
	p.Color = Color3.fromRGB(14, 20, 48)
	p.Material = Enum.Material.SmoothPlastic
	-- 2026-12-01 (developer: "The 3d cards have sharp edges which doesn't correlate with the rounded edges"): the slab
	-- itself is invisible; only its two drawn faces show (a SurfaceGui draws on a transparent part), so the card's edge is
	-- the art's own rounded corners. Edge-on it thins to nothing, as a card does.
	p.Transparency = 1
	local back = Instance.new("SurfaceGui")
	back.Name = "BackSide"
	back.Face = Enum.NormalId.Front
	back.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	back.PixelsPerStud = 90
	back.LightInfluence = 0.15
	back.Parent = p
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	Kit.setImage(img, "CardBack")
	img.ScaleType = Enum.ScaleType.Stretch
	img.Parent = back
	local hidden = back:Clone()
	hidden.Name = "HiddenFace"
	hidden.Face = Enum.NormalId.Back
	hidden.Parent = p
	p.Parent = folder
	return p
end

local function paintFace(card: Part, result: any)
	local color = Config.COLORS[result.rarity] or Color3.new(1, 1, 1)
	local face = Instance.new("SurfaceGui")
	face.Name = "FaceSide"
	face.Face = Enum.NormalId.Back
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 90
	face.LightInfluence = 0
	face.Parent = card
	local bg = Instance.new("ImageLabel")
	bg.BackgroundTransparency = 1
	bg.Size = UDim2.fromScale(1, 1)
	Kit.setImage(bg, "Card")
	bg.Parent = face
	local glow = Instance.new("ImageLabel")
	glow.BackgroundTransparency = 1
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.4)
	glow.Size = UDim2.fromScale(1.1, 0.85)
	glow.Image = Kit.PIECES.GlowSoft.id
	glow.ImageColor3 = color
	glow.ImageTransparency = 0.25
	glow.ZIndex = 2
	glow.Parent = face
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.4)
	icon.Size = UDim2.fromScale(0.82, 0.62)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Image = WeaponIcons[result.weapon or ""] or ""
	icon.ZIndex = 3
	icon.Parent = face
	local function text(value: string, y: number, h: number, c: Color3, z: number)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, y)
		t.Size = UDim2.fromScale(0.86, h)
		t.Text = value
		t.TextScaled = true
		t.TextColor3 = c
		t.FontFace = Font.new(Kit.FONT, Enum.FontWeight.Bold)
		t.ZIndex = z
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2.5
		stroke.Color = Color3.fromRGB(11, 14, 28)
		stroke.Parent = t
		t.Parent = face
	end
	-- a recruit: its letters (crew B3). A ViewportFrame draws nothing in this SurfaceGui (seen 2026-12-08), so the
	-- character itself steps out onto the pedestal after the flip (CrateStage.hero) and the reveal panel shows it.
	if result.badge then
		text(result.badge, 0.4, 0.42, color, 3)
	end
	text(string.upper(result.weapon or result.name or "?"), 0.78, 0.11, Color3.new(1, 1, 1), 4)
	text(string.upper(result.rarity or ""), 0.89, 0.07, color, 4)
end

local function ringPose(angle: number): CFrame
	-- angle 0 = the front (toward the camera, +Z); the card's Front (its back art) faces outward
	local pos = Vector3.new(math.sin(angle) * RING_R, RING_Y, math.cos(angle) * RING_R)
	return ORIGIN * CFrame.lookAt(pos, pos + Vector3.new(math.sin(angle), 0, math.cos(angle)))
end

local function tweenCFrame(part: BasePart, goal: CFrame, time: number, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local t = TweenService:Create(part, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), { CFrame = goal })
	t:Play()
	return t
end

local function wait_(seconds: number)
	local t = 0
	while t < seconds and not skipped do
		t += RunService.RenderStepped:Wait()
	end
end

-- A world point in the GUI's pixels (UiParticles' layer sits under the top bar inset).
local function screenPoint(world: Vector3): Vector2
	local v = workspace.CurrentCamera:WorldToViewportPoint(world)
	return Vector2.new(v.X, v.Y) - GuiService:GetGuiInset()
end

-- Bars, and the SKIP in the bottom one. 2026-12-01 round 2 (developer: "Add cinematic bars when you are rolling"): the
-- shared bars (UI.CinematicBars, the NPC talk's too) slide in as the roll starts and stay through the reveal, behind
-- the reveal card, until you go back to the crates or close (leave); SKIP shows only while the roll plays.
local function cinemaGui(show: boolean)
	CinematicBars.set("CrateRoll", show)
	local bottom = CinematicBars.bottom()
	local skip = bottom:FindFirstChild("Skip") :: TextButton?
	if not skip then
		local b = Instance.new("TextButton")
		b.Name = "Skip"
		b.AnchorPoint = Vector2.new(1, 0.5)
		b.Position = UDim2.fromScale(0.97, 0.5)
		b.Size = UDim2.fromOffset(150, 40)
		b.Text = "SKIP"
		b.TextSize = 20
		b.TextColor3 = Color3.new(1, 1, 1)
		b.BackgroundTransparency = 1
		b.Visible = false
		b.Parent = bottom
		Kit.skin(b, "PillNavy", { always = true })
		Kit.text(b)
		b.Activated:Connect(function()
			skipped = true
		end)
		skip = b
	end
	(skip :: TextButton).Visible = show
end
local function hideSkip()
	local skip = CinematicBars.bottom():FindFirstChild("Skip")
	if skip and skip:IsA("GuiObject") then
		skip.Visible = false
	end
end

local function cameraStep()
	local camera = workspace.CurrentCamera
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local cf = ORIGIN * camLocal
	local now = os.clock()
	if now < shakeUntil then
		local k = shakePower * (shakeUntil - now)
		cf *= CFrame.Angles((math.random() - 0.5) * 0.02 * k, (math.random() - 0.5) * 0.02 * k, 0)
	end
	camera.CFrame = cf
end

local function shake(power: number, seconds: number)
	shakePower, shakeUntil = power / seconds, os.clock() + seconds
end

-- The camera glides between two local poses.
local function glide(goal: CFrame, time: number)
	local value = Instance.new("CFrameValue")
	value.Value = camLocal
	local conn = value.Changed:Connect(function(v)
		camLocal = v
	end)
	local t = TweenService:Create(value, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Value = goal })
	t.Completed:Once(function()
		conn:Disconnect()
		value:Destroy()
	end)
	t:Play()
end

local function enter()
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "CrateStage"
	f.Parent = workspace
	folder = f
	buildRoom()
	camLocal = CAM_START
	RunService:BindToRenderStep("CrateStageCamera", Enum.RenderPriority.Camera.Value + 20, cameraStep)
	-- the body stays put while the stage plays (the camera is far away from it)
	ContextActionService:BindActionAtPriority(BLOCK_ACTION, function()
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward,
		Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)
end

-- Back to the city: camera, controls, the room gone.
function CrateStage.leave()
	if not folder then
		return
	end
	RunService:UnbindFromRenderStep("CrateStageCamera")
	ContextActionService:UnbindAction(BLOCK_ACTION)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
	cinemaGui(false)
	if folder then
		folder:Destroy()
	end
	folder, crate = nil, nil
end

function CrateStage.active(): boolean
	return folder ~= nil
end

-- One roll's show. `results` from the server (1 or 10), `crateName` "Standard" or "Premium", `cancelled()` true once the
-- roll was superseded (closed, another roll). Returns false when cancelled. The winners end face up in front of the
-- camera; the caller then shows the reveal page over the stage.
function CrateStage.play(results: { any }, crateName: string, cancelled: () -> boolean): boolean
	skipped = false
	enter()
	cinemaGui(true)
	-- a roll again: the last roll's cards go, the lights go back to blue
	for _, child in (folder :: Folder):GetChildren() do
		if child.Name == "Card" or child.Name == "Hero" or child.Name == "HeroLight" then
			child:Destroy()
		end
		if child.Name == "Ring" and child:IsA("BasePart") then
			child.Color = RING_LIME
		end
		local light = child:FindFirstChild("RimLight")
		if light and light:IsA("PointLight") then
			light.Color = Color3.fromRGB(80, 120, 255)
		end
	end
	placeCrate(crateName)
	local fxPart = (folder :: Folder):FindFirstChild("Fx") :: Part
	local flash = fxPart:FindFirstChild("Flash") :: PointLight
	local sparks = fxPart:FindFirstChild("Sparks") :: ParticleEmitter
	local best = results[1]
	for _, r in results do
		if (RANK[r.rarity] or 1) > (RANK[best.rarity] or 1) then
			best = r
		end
	end
	local bestRank = RANK[best.rarity] or 1
	local bestColor = Config.COLORS[best.rarity] or GOLD
	camLocal = CAM_START
	glide(CAM_RING, 1.6)

	-- 1. the crate shakes, harder and harder, the ticks speeding up
	local body = crate and crate:FindFirstChild("Body") :: BasePart?
	local lid = crate and crate:FindFirstChild("Lid") :: BasePart?
	-- (2026-12-21 later; picker "Charge, burst, beam") energy gathers into the crate in the best roll's colour while it shakes
	local AnimeFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX"))
	local crateAt = at(Vector3.new(0, 3, 0))
	if body then
		AnimeFX.burst("CrateCharge", CFrame.new(body.Position), bestColor, 6)
		-- (2026-12-21 evening; developer: "when the chest is shaking ... it sucks so much air particles with anime lines in
		-- the background") air rushing into the crate while it shakes. The manga focus lines round the screen went on
		-- 2026-12-22 (developer: "Remove the white lines from when you open the crate (The one on the screen)")
		AnimeFX.suck(body.Position, 14, bestColor, 1.25)
	end
	if body and lid then
		local bodyRest, lidRest = body.CFrame, lid.CFrame
		local t, tick = 0, 0
		local SHAKE = 1.25
		while t < SHAKE and not skipped do
			if cancelled() then
				return false
			end
			local k = t / SHAKE
			local jolt = CFrame.Angles((math.random() - 0.5) * 0.12 * k, (math.random() - 0.5) * 0.1 * k, (math.random() - 0.5) * 0.12 * k)
			body.CFrame = bodyRest * jolt
			lid.CFrame = bodyRest * jolt * bodyRest:ToObjectSpace(lidRest)
			local dt = RunService.RenderStepped:Wait()
			t += dt
			tick += dt
			if tick > 0.32 - 0.22 * k then
				tick = 0
				sound("C4TickSound", 0.5, 1 + k * 0.6)
			end
		end
		body.CFrame = bodyRest
		-- 2. the lid blows off, light floods out
		tweenCFrame(lid, lidRest * CFrame.new(0, 9, -3) * CFrame.Angles(math.rad(-70), math.rad(40), math.rad(25)), 0.7, Enum.EasingStyle.Quad)
		task.delay(0.6, function()
			if lid.Parent then
				lid:Destroy()
				for _, p in (crate :: Model):GetDescendants() do
					if p:IsA("BasePart") and p:GetAttribute("OnLid") then
						p:Destroy()
					end
				end
			end
		end)
	end
	sound("ExplosionSound", 0.35, 1.4)
	-- the burst open and the beam, in the best roll's colour; a Legendary rains gold
	AnimeFX.burst("CrateBurst", CFrame.lookAt(crateAt, workspace.CurrentCamera.CFrame.Position), bestColor, 6)
	AnimeFX.burst("CrateBeam", CFrame.new(crateAt - Vector3.new(0, 2, 0)), bestColor, 8)
	if bestRank >= 4 then
		AnimeFX.burst("GoldRain", CFrame.new(crateAt + Vector3.new(0, 14, 0)), nil, 10)
		UiParticles.flash(screenPoint(crateAt), "GlowSoft", GOLD, 200, 1400, 0.5)
	end
	-- the festive explosion by rarity (developer: "a huge festive explosion depending on rarity"): more, bigger and higher
	-- fireworks the rarer the best roll; Epic and up an impact frame
	do
		local festive = ({ { 2, 6 }, { 4, 8 }, { 6, 10 }, { 9, 13 } })[math.clamp(bestRank, 1, 4)]
		local palette = { bestColor, Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 210, 80), Color3.fromRGB(120, 220, 255),
			Color3.fromRGB(255, 120, 200) }
		for i = 1, festive[1] do
			task.delay((i - 1) * 0.12, function()
				local spot = crateAt + Vector3.new(math.random(-10, 10), 4 + math.random() * (4 + bestRank * 2), math.random(-6, 6))
				AnimeFX.burst("Firework", CFrame.lookAt(spot, workspace.CurrentCamera.CFrame.Position),
					palette[(i - 1) % #palette + 1], festive[2])
			end)
		end
		if bestRank >= 3 then
			AnimeFX.impactFrame()
		end
	end
	flash.Color = GOLD
	flash.Brightness = 12
	TweenService:Create(flash, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 1.5 }):Play()
	sparks.Color = ColorSequence.new(GOLD)
	sparks:Emit(45)
	shake(1.2, 0.4)
	UiParticles.flash(screenPoint(at(Vector3.new(0, 3.6, 0))), "GlowSoft", GOLD, 80, 520, 0.6)

	-- 3. the cards fly out of the crate into the ring
	local cards: { Part } = {}
	local winners = {}
	local prizeIndex = math.random(1, RING_CARDS)
	for i = 1, RING_CARDS do
		local c = makeCard()
		c.CFrame = ORIGIN * CFrame.new(0, PEDESTAL_TOP + 2.2, 0)
		c.Size = CARD * 0.3
		cards[i] = c
	end
	-- the winners: one card for a single roll (at prizeIndex), ten for x10 (prizeIndex and the nine after it)
	for k = 1, #results do
		local i = ((prizeIndex - 1 + (k - 1)) % RING_CARDS) + 1
		winners[i] = results[k] -- (painted at its flip)
	end
	local step = math.pi * 2 / RING_CARDS
	local start = math.random() * math.pi * 2
	for i, c in cards do
		local pose = ringPose(start + (i - 1) * step)
		task.delay((i - 1) * 0.03, function()
			if c.Parent then
				TweenService:Create(c, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = pose, Size = CARD }):Play()
			end
		end)
	end
	wait_(0.7)
	if cancelled() then
		return false
	end

	-- 4. the ring spins clockwise (seen from above, the front runs right to left) and eases onto the prize
	local target = -(prizeIndex - 1) * step
	local final = start - (SPIN_TURNS * math.pi * 2 + (start - target) % (math.pi * 2))
	local value = Instance.new("NumberValue")
	value.Value = start
	local spin = TweenService:Create(value, TweenInfo.new(SPIN_TIME, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Value = final })
	local lastFront = -1
	spin:Play()
	while spin.PlaybackState == Enum.PlaybackState.Playing do
		if cancelled() then
			spin:Cancel()
			value:Destroy()
			return false
		end
		if skipped then
			spin:Cancel()
			break
		end
		local base = value.Value
		local front, best_ = 1, -2
		for i, c in cards do
			local a = base + (i - 1) * step
			c.CFrame = ringPose(a)
			if math.cos(a) > best_ then
				best_, front = math.cos(a), i
			end
		end
		if front ~= lastFront then
			lastFront = front
			local tick = Instance.new("Sound")
			tick.SoundId = HouseSounds.CrateTick
			tick.Volume = 0.4
			tick.Parent = workspace.CurrentCamera
			tick:Play()
			tick.Ended:Once(function()
				tick:Destroy()
			end)
			UiParticles.trail(screenPoint(cards[front].Position), GOLD, 0.9)
		end
		RunService.RenderStepped:Wait()
	end
	value:Destroy()
	for i, c in cards do
		c.CFrame = ringPose(final + (i - 1) * step)
	end
	if cancelled() then
		return false
	end

	-- 5. the losers sink back into the crate; the winners come forward face down
	for i, c in cards do
		if not winners[i] then
			TweenService:Create(c, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = ORIGIN * CFrame.new(0, PEDESTAL_TOP + 1.5, 0),
				Size = CARD * 0.2,
			}):Play()
			task.delay(0.4, function()
				c:Destroy()
			end)
		end
	end
	local lookBack = function(pos: Vector3): CFrame
		-- face down toward the camera: the card's Front (back art) looks at the camera
		local camPos = (ORIGIN * camLocal).Position
		return CFrame.lookAt(pos, camPos)
	end
	local order = {}
	for k = 1, #results do
		order[k] = ((prizeIndex - 1 + (k - 1)) % RING_CARDS) + 1
	end
	if #results == 1 then
		local c = cards[order[1]]
		local pos = at(REVEAL_AT)
		tweenCFrame(c, lookBack(pos), 0.55, Enum.EasingStyle.Back)
		TweenService:Create(c, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = CARD * 1.25 }):Play()
	else
		-- ten: two rows of five in front of the camera
		for k, i in order do
			local col, row = (k - 1) % 5, (k - 1) // 5
			local pos = at(Vector3.new((col - 2) * 2.55, 7.3 - row * 3.2, 7.6))
			local c = cards[i]
			task.delay((k - 1) * 0.04, function()
				if c.Parent then
					tweenCFrame(c, lookBack(pos), 0.5, Enum.EasingStyle.Back)
				end
			end)
		end
	end
	wait_(0.75)
	if cancelled() then
		return false
	end

	-- 6. the flip: each card turns over, its burst in its rarity's colour, growing with the rarity
	local function flipCard(c: Part, result: any, big: boolean)
		local color = Config.COLORS[result.rarity] or GOLD
		local rank = RANK[result.rarity] or 1
		local rest = c.CFrame
		local half = rest * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, math.rad(90), 0)
		local t1 = tweenCFrame(c, half, 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		t1.Completed:Wait()
		-- edge-on now: the weapon face goes on where the second card back was
		local hidden = c:FindFirstChild("HiddenFace")
		if hidden then
			hidden:Destroy()
		end
		if not c:FindFirstChild("FaceSide") then
			paintFace(c, result)
		end
		tweenCFrame(c, rest * CFrame.Angles(0, math.rad(180), 0), 0.22, Enum.EasingStyle.Back)
		sound("LockpickSuccessSound", 0.6, 0.9 + rank * 0.08)
		sparks.Color = ColorSequence.new(color)
		fxPart.Position = c.Position
		sparks:Emit(if big then 16 + rank * 14 else 6 + rank * 4)
		-- (2026-12-21, Combat.AnimeFX v2) the anime reveal by rarity: a puff, a blue ring, purple lightning, a gold column
		local reveal = ({ "RevealCommon", "RevealRare", "RevealEpic", "RevealLegendary" })[math.clamp(rank, 1, 4)]
		require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("AnimeFX")).burst(reveal,
			CFrame.lookAt(c.Position, workspace.CurrentCamera.CFrame.Position), nil, if big then 6 else 4)
		flash.Color = color
		flash.Brightness = if big then 6 + rank * 3 else 3 + rank
		TweenService:Create(flash, TweenInfo.new(0.7), { Brightness = 1 }):Play()
		UiParticles.rarityBurst(screenPoint(c.Position), rank, color, if big then 1 else 0.5, nil)
		if rank >= 3 then
			shake(if rank >= 4 then 2.2 else 1.2, if rank >= 4 then 0.5 else 0.3)
		end
		if rank >= 4 and big then
			UiParticles.rain("Coin", Color3.new(1, 1, 1), 1.6, 24)
			sound("CashOutSuccessSound", 0.6)
		elseif rank >= 3 then
			sound("WordScrambleCorrectSound", 0.5)
		end
	end
	if #results == 1 then
		-- a rarity tease: the rim lights take the winner's colour just before it turns
		for _, rim in (folder :: Folder):GetChildren() do
			local light = rim:FindFirstChild("RimLight")
			if light then
				TweenService:Create(light, TweenInfo.new(0.4), { Color = bestColor }):Play()
			end
		end
		wait_(0.35)
		flipCard(cards[order[1]], results[1], true)
	else
		for k, i in order do
			if cancelled() then
				return false
			end
			flipCard(cards[i], results[k], results[k] == best and bestRank >= 3)
			if not skipped then
				wait_(0.28)
			end
		end
	end
	wait_(if #results == 1 then 1.1 else 0.9)
	if cancelled() then
		return false
	end

	-- 7. a recruit steps out (2026-12-08, crew polish): one roll's recruit, or a ten's best when it is Epic or Legendary,
	-- rises through the pedestal playing its own idle with its prop, under a light in its tier's colour, to its tier's
	-- sting; the cards drop away and the camera comes in.
	local hero = if #results == 1 then results[1] elseif bestRank >= 3 then best else nil
	if hero and hero.key then
		local still = {}
		for _, i in order do
			table.insert(still, cards[i])
		end
		CrateStage.hero(hero, still)
		wait_(if (RANK[hero.rarity] or 1) >= 4 then 2.6 else 1.9)
		if cancelled() then
			return false
		end
	end
	hideSkip() -- the bars stay through the reveal (leave() takes them away)
	return true
end

-- The entrance itself (step 7 of play): `result` a recruit, `cards` the face-up cards to clear away.
function CrateStage.hero(result: any, cards: { Part })
	if not folder then
		return
	end
	local model, lift = CrewPortrait.copy(result.key, true)
	if not model then
		return
	end
	local color = Config.COLORS[result.rarity] or GOLD
	local rank = RANK[result.rarity] or 1
	for _, c in cards do
		if c.Parent then
			TweenService:Create(c, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = c.CFrame + Vector3.new(0, -9, 0),
				Size = CARD * 0.5,
			}):Play()
		end
	end
	if crate then
		crate:Destroy()
		crate = nil
	end
	-- the tier light: the pedestal's ring and a spot from above in the tier's colour
	local ring = (folder :: Folder):FindFirstChild("Ring")
	if ring and ring:IsA("BasePart") then
		ring.Color = color
	end
	local lamp = block("HeroLight", Vector3.new(1, 1, 1), CFrame.new(0, 13, 3), color)
	lamp.Transparency = 1
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Bottom
	spot.Angle = 38
	spot.Range = 22
	spot.Brightness = 0
	spot.Color = color
	spot.Shadows = true
	spot.Parent = lamp
	TweenService:Create(spot, TweenInfo.new(0.5), { Brightness = 2 + rank * 1.5 }):Play()
	-- the character, facing the camera (+Z), rises through the pedestal
	model.Name = "Hero"
	local stand = ORIGIN * CFrame.new(0, PEDESTAL_TOP, 0) * CFrame.Angles(0, math.pi, 0) * lift
	model:PivotTo(stand * CFrame.new(0, -5.5, 0))
	model.Parent = folder
	CrewPortrait.animate(model, result.key)
	local rise = Instance.new("NumberValue")
	rise.Changed:Connect(function(v)
		if model.Parent then
			model:PivotTo(stand * CFrame.new(0, -5.5 * (1 - v), 0))
		end
	end)
	local up = TweenService:Create(rise, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 })
	up.Completed:Once(function()
		rise:Destroy()
	end)
	up:Play()
	glide(HERO_CAM, 0.6)
	local fxPart = (folder :: Folder):FindFirstChild("Fx") :: Part
	local flash = fxPart:FindFirstChild("Flash") :: PointLight
	local sparks = fxPart:FindFirstChild("Sparks") :: ParticleEmitter
	fxPart.Position = at(Vector3.new(0, PEDESTAL_TOP + 0.5, 0))
	sparks.Color = ColorSequence.new(color)
	sparks:Emit(10 + rank * 12)
	flash.Color = color
	flash.Brightness = 4 + rank * 2
	TweenService:Create(flash, TweenInfo.new(1.2), { Brightness = 1.2 }):Play()
	local sting = Instance.new("Sound")
	sting.SoundId = STINGS[result.rarity] or STINGS.Common
	sting.Volume = 0.6 + rank * 0.1
	sting.Parent = workspace.CurrentCamera
	sting:Play()
	sting.Ended:Once(function()
		sting:Destroy()
	end)
	if rank >= 4 then
		shake(1.6, 0.45)
		UiParticles.rain("Coin", Color3.new(1, 1, 1), 1.6, 24)
	end
end

return CrateStage

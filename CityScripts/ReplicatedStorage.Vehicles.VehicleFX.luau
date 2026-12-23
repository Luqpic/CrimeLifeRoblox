--!strict
-- VehicleFX (2026-12-04, developer: the driving feel of Criminal Life, picker "Handling feel": arcade drifting, a boost,
-- engine and tyre sounds). A car's client-side effects, ported from OBT (studio-mirror ReplicatedStorage/Vehicles/
-- VehicleFX) and cut down: one set per car, made once when VehicleClient starts watching it (cars within its VIEW),
-- afterwards only switched on and off, so a nearby car costs a few emitters and three sounds (phones first).
--   dust    a ParticleEmitter at each rear tyre: on while the car slides sideways or brakes hard at speed
--   skids   a Trail at each rear tyre: draws while sliding (none on the lowest graphics levels); the marks stay on the
--           road SKID_LIFE s and fade over the last quarter (2026-12-05, picker "Skid marks that stay")
--   flames  blue exhaust flames at the rear while it boosts; since 2026-12-22 (developer: "Give VFX for cars when you
--           nitro"; picker "Cartoon jets + burst") also a 3D cartoon flame jet out of each exhaust (MeshFX NitroJet,
--           re-made every JET_EVERY s, dropping blue toon puffs behind) and, as the boost kicks in, MeshFX NitroBurst
--           (a ring facing back, blue puffs and spike lines thrown back); your own screen's speed lines: VehicleClient
--   wind    white wind streaks (the sprint lines', AnimeFX.windLine) along the doors and off the tail's corners, starting
--           on the paint (the rig's StripDoor / StripTail), while boosting fast; they fade out when the boost ends
--   engine  a looped engine (OBT's) whose pitch follows the revs, on while someone drives it
--   skid    a looped tyre screech whose volume follows the slide
--   whoosh  once as a boost kicks in
--   lights  a police car's light bar (PoliceCars: LightBar.Red / .Blue) flashes red and blue while attribute Siren is set
-- (OBT's damage smoke is not ported: CarHealth already smokes and burns a hurt car on the server.)
--
-- VehicleFX.new(car) -> fx;  fx:update(state);  fx:destroy()
--   state = { slip = studs/s sideways, hardBrake = bool, boost = bool, speed = studs/s, rpm = 0..1, driven = bool }
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local VehicleFX = {}
VehicleFX.__index = VehicleFX

local SLIDE = 14 -- studs/s sideways before the tyres smoke and screech
local SKID_LIFE = 20
local DUST_RATE = 40
local WIND_SPEED = 20
local JET_EVERY = 0.06 -- s between a jet's flickers (touch screens: JET_EVERY_TOUCH)
local JET_EVERY_TOUCH = 0.1
-- (2026-12-22) more 3D toon effects (Combat.MeshFX), for cars within TOON_RANGE of the camera: tyre-smoke puffs while it
-- drifts, dust as it lands a jump, sparks and puffs along a wall it scrapes
local TOON_RANGE = 250
local TYRE_EVERY = 0.07 -- s between puffs, the rear wheels in turn (touch screens: TYRE_EVERY_TOUCH)
local TYRE_EVERY_TOUCH = 0.16
local TYRE_SPEED = 12
local AIR_MIN = 0.25 -- s off the ground before a landing raises dust
local SCRAPE_EVERY = 0.1
local SCRAPE_SPEED = 25
local Combat = game:GetService("ReplicatedStorage"):WaitForChild("Combat")
local AnimeFX = require(Combat:WaitForChild("AnimeFX")) :: any
local MeshFX = require(Combat:WaitForChild("MeshFX")) :: any
local UserInputService = game:GetService("UserInputService")
local ENGINE_ID = HouseSounds.EngineLoop -- (was OBT's engine loop)
local SKID_ID = HouseSounds.Skid -- (was Creator Store "Tire skid/screech sound")
local WHOOSH_ID = HouseSounds.Whoosh -- (was Creator Store "long whoosh")

local function lowGraphics(): boolean
	local ok, level = pcall(function()
		return UserSettings().GameSettings.SavedQualityLevel.Value
	 end)
	return ok and level ~= 0 and level <= 3 -- (0 = Automatic)
end

local function sound(id: string, volume: number, looped: boolean, parent: Instance): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.Looped = looped
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 160
	s.Parent = parent
	return s
end

local function dustEmitter(): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	-- (2026-12-21, Combat.AnimeFX v2) the anime cel smoke, played once per puff
	local cel = require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).SHEETS.USmoke
	if cel then
		e.Texture = cel
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		e.Rotation = NumberRange.new(0, 360)
		e.LightInfluence = 0.6
	end
	e.Color = ColorSequence.new(Color3.fromRGB(205, 200, 195))
	e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.6, 1.1), NumberRange.new(2, 5), Vector2.new(35, 35)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Acceleration, e.Drag = Vector3.new(0, 2, 0), 2
	e.EmissionDirection = Enum.NormalId.Back
	e.Rate = DUST_RATE
	e.Enabled = false
	return e
end

local function flameEmitter(): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/fire_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(120, 200, 255), Color3.fromRGB(30, 80, 255))
	e.LightEmission, e.Lifetime, e.Rate, e.Speed = 1, NumberRange.new(0.12, 0.22), 60, NumberRange.new(10, 14)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.1) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.EmissionDirection = Enum.NormalId.Back
	e.Enabled = false
	return e
end

-- grounded: false while its wheels are off the road (a car in the air or tumbling slid there too: its skid marks hung
-- in mid-air, seen 2026-12-05)
export type State = { slip: number, hardBrake: boolean?, boost: boolean?, speed: number, rpm: number?, driven: boolean?, grounded: boolean? }

function VehicleFX.new(car: Model)
	local root = car:WaitForChild("Chassis") :: BasePart
	local self = setmetatable({
		car = car, root = root, made = {} :: { Instance }, dust = {} :: { ParticleEmitter }, skids = {} :: { Trail },
		flames = {} :: { ParticleEmitter }, wind = {} :: { Trail }, boostOn = false, windOn = false, slideOn = false,
		jets = {} :: { CFrame }, jetSize = 2, burstAt = CFrame.new(), nextJet = 0,
		tyres = {} :: { Attachment }, tyre = 0, nextTyre = 0, airSince = nil :: number?, nextScrape = 0,
		lo = Vector3.zero, hi = Vector3.zero, walls = RaycastParams.new(), toon = not lowGraphics(),
	}, VehicleFX)
	local radius = car:GetAttribute("WheelRadius") or 1.6
	local rest = car:GetAttribute("RestLength") or 1.6
	local low = lowGraphics()
	local function attach(name: string, at: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = at
		a.Parent = root
		table.insert(self.made, a)
		return a
	end
	for _, n in { "RL", "RR" } do
		local mount = root:FindFirstChild(n) :: Attachment?
		if not mount then
			continue
		end
		local ground = mount.Position - Vector3.new(0, rest * 0.7 + radius * 0.9, 0)
		local e = dustEmitter()
		local tyre = attach("Dust" .. n, ground)
		e.Parent = tyre
		table.insert(self.tyres, tyre)
		table.insert(self.dust, e)
		if not low then
			local t = Instance.new("Trail")
			t.Attachment0 = attach("Skid0" .. n, ground + Vector3.new(-0.4, -0.08, 0))
			t.Attachment1 = attach("Skid1" .. n, ground + Vector3.new(0.4, -0.08, 0))
			t.Color = ColorSequence.new(Color3.fromRGB(25, 25, 25))
			t.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.75, 0.45), NumberSequenceKeypoint.new(1, 1),
			})
			t.Lifetime, t.MinLength, t.FaceCamera, t.LightInfluence = SKID_LIFE, 0.4, false, 1
			t.Enabled = false
			t.Parent = root
			table.insert(self.made, t)
			table.insert(self.skids, t)
		end
	end
	-- the car's box in chassis space (front = -Z): exhausts at the rear bottom, wind off the roof's front corners
	local bcf, bsize = car:GetBoundingBox()
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				local p = root.CFrame:PointToObjectSpace(bcf:PointToWorldSpace(bsize * Vector3.new(x, y, z)))
				lo, hi = lo:Min(p), hi:Max(p)
			end
		end
	end
	local width = hi.X - lo.X
	self.lo, self.hi = lo, hi
	self.walls.FilterDescendantsInstances = { car }
	self.walls.RespectCanCollide = true
	self.jetSize = math.clamp(width * 0.42, 1.8, 3.6)
	self.burstAt = CFrame.new(0, lo.Y + 1.3, hi.Z + 0.3) * CFrame.Angles(math.pi / 2, 0, 0) -- (+Y back)
	for _, side in { -1, 1 } do
		local at = Vector3.new(side * width * 0.25, lo.Y + 1.1, hi.Z - 0.2)
		local e = flameEmitter()
		e.Parent = attach("Exhaust", at)
		table.insert(self.flames, e)
		table.insert(self.jets, CFrame.new(at + Vector3.new(0, 0, 0.25)) * CFrame.Angles(math.pi / 2, 0, 0))
		if not low then
			-- a streak along the doors and one off the tail's corner, both on the paint: spots baked off each body
			-- (Art/Cars/bake_strips.luau; Chassis space, the right side). (2026-12-22 evening; developer: "ensure it's on
			-- the vehicle and not floating above the vehcile"; picker "Along the doors and tail": they started at the
			-- corners of the car's box, 1 to 3 studs over the bonnet)
			for _, name in { "StripDoor", "StripTail" } do
				local spot = car:GetAttribute(name)
				if typeof(spot) ~= "Vector3" then
					continue -- (a body not baked yet: no streak rather than a floating one)
				end
				spot = Vector3.new(spot.X * side, spot.Y, spot.Z)
				local t = AnimeFX.windLine(root, spot, Vector3.yAxis, 0.5, 0.42, 0.8) :: Trail
				table.insert(self.made, t)
				table.insert(self.made, t.Attachment0 :: Attachment)
				table.insert(self.made, t.Attachment1 :: Attachment)
				table.insert(self.wind, t)
			end
		end
	end
	local bar = car:FindFirstChild("LightBar")
	self.red = bar and bar:FindFirstChild("Red") :: BasePart?
	self.blue = bar and bar:FindFirstChild("Blue") :: BasePart?
	self.engine = sound(ENGINE_ID, 0.3, true, root)
	self.skid = sound(SKID_ID, 0, true, root)
	self.whoosh = sound(WHOOSH_ID, 0.5, false, root)
	table.insert(self.made, self.engine)
	table.insert(self.made, self.skid)
	table.insert(self.made, self.whoosh)
	return self
end

-- The 3D extras of a frame (2026-12-22): drift puffs, a jump's landing dust, a wall's scrape
function VehicleFX:_toon(state: State, sliding: boolean)
	local camera = workspace.CurrentCamera
	local root = self.root :: BasePart
	if not self.toon or not camera or (camera.CFrame.Position - root.Position).Magnitude > TOON_RANGE then
		return
	end
	local now = os.clock()
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	if sliding and state.speed > TYRE_SPEED and now >= self.nextTyre and #self.tyres > 0 then
		self.nextTyre = now + (if touch then TYRE_EVERY_TOUCH else TYRE_EVERY)
		self.tyre = self.tyre % #self.tyres + 1
		MeshFX.play("TyrePuff", CFrame.new(self.tyres[self.tyre].WorldPosition), 2.6)
	end
	if state.grounded == false then
		self.airSince = self.airSince or now
	elseif self.airSince then
		if now - self.airSince >= AIR_MIN then
			MeshFX.play("Dust", root.CFrame * CFrame.new(0, self.lo.Y + 0.5, 0), (self.hi.X - self.lo.X) * 1.3)
		end
		self.airSince = nil
	end
	if state.speed > SCRAPE_SPEED and now >= self.nextScrape then
		self.nextScrape = now + SCRAPE_EVERY
		local y = self.lo.Y + (self.hi.Y - self.lo.Y) * 0.35
		for _, side in { -1, 1 } do
			local reach = (if side < 0 then -self.lo.X else self.hi.X) + 0.35
			for _, z in { self.lo.Z * 0.75, self.hi.Z * 0.75 } do
				local hit = workspace:Raycast(root.CFrame:PointToWorldSpace(Vector3.new(0, y, z)), root.CFrame.RightVector * side * reach, self.walls)
				local body = hit and hit.Instance:FindFirstAncestorOfClass("Model")
				if hit and math.abs(hit.Normal.Y) < 0.5 and not (body and body:FindFirstChildOfClass("Humanoid")) then
					MeshFX.play("Scrape", CFrame.new(hit.Position), 2.4)
					break -- (one a side)
				end
			end
		end
	end
end

function VehicleFX:update(state: State)
	local sliding = (state.slip > SLIDE or state.hardBrake == true) and state.grounded ~= false
	self:_toon(state, sliding)
	if self.slideOn ~= sliding then
		self.slideOn = sliding
		for _, e in self.dust do
			e.Enabled = sliding
		end
		for _, t in self.skids do
			t.Enabled = sliding
		end
	end
	-- the screech swells with the slide, never above 0.55, and only while it is moving
	local screech = if sliding and state.speed > 12 then math.clamp((state.slip - SLIDE) / 30 + 0.2, 0.15, 0.55) else 0
	local skid: Sound = self.skid
	skid.Volume += (screech - skid.Volume) * 0.25
	if skid.Volume > 0.02 and not skid.Playing then
		skid:Play()
	elseif skid.Volume <= 0.02 and skid.Playing then
		skid:Stop()
	end
	local boost = state.boost == true
	if self.boostOn ~= boost then
		self.boostOn = boost
		for _, e in self.flames do
			e.Enabled = boost
		end
		if boost then
			self.whoosh:Play()
			MeshFX.play("NitroBurst", self.burstAt, self.jetSize * 1.6, nil, 0, self.root)
		end
	end
	if boost then
		local now = os.clock()
		if now >= self.nextJet then
			self.nextJet = now + (if UserInputService.PreferredInput == Enum.PreferredInput.Touch then JET_EVERY_TOUCH else JET_EVERY)
			for _, at in self.jets do
				MeshFX.play("NitroJet", at, self.jetSize, nil, 0, self.root)
			end
		end
	end
	local windy = boost and state.speed > WIND_SPEED
	if self.windOn ~= windy then
		self.windOn = windy
		for _, t in self.wind do
			if windy then
				AnimeFX.lineOn(t)
			else
				AnimeFX.lineOff(t)
			end
		end
	end
	if self.red and self.blue then
		local on = self.car:GetAttribute("Siren") == true
		local phase = math.floor(os.clock() * 5) % 2 == 0
		for part, lit in { [self.red] = on and phase, [self.blue] = on and not phase } do
			part.Transparency = if lit then 0 else 0.6
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Enabled = lit
			end
		end
	end
	local engine: Sound = self.engine
	local driven = state.driven ~= false
	if engine.Playing ~= driven then
		if driven then
			engine:Play()
		else
			engine:Stop()
		end
	end
	if driven then
		engine.PlaybackSpeed = 0.7 + (state.rpm or 0.3) * 0.9 + (if boost then 0.25 else 0)
		engine.Volume = 0.6 + math.min(state.speed / 200, 0.35) -- (was 0.22 + up to 0.3: the developer heard no engine, 2026-12-10)
	end
end

function VehicleFX:destroy()
	for _, i in self.made do
		i:Destroy()
	end
	table.clear(self.made)
end

return VehicleFX

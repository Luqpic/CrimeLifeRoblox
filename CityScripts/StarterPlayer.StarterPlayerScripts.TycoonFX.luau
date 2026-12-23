--!strict
-- The tycoons' machines, drawn on each screen (2026-12-23): scrap falling from the feeders and riding the belt, rams that
-- slam, sparks and glow while loot runs them hot, a bought machine dropping in, scrap and cars going into the press, and
-- the fire of a Go Bigger. All from the plots' attributes (Owned, HotUntil, LastBuy) and Remotes.Beat; nothing here counts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = ReplicatedStorage:WaitForChild("UI")
local CashIcon = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("CashIcon"))
local Kit = require(UI:WaitForChild("Kit"))
local SoundIds = require(UI:WaitForChild("SoundIds")) :: any
local CameraFX = require(ReplicatedStorage:WaitForChild("Combat"):WaitForChild("CameraFX")) :: any
local Tycoon = ReplicatedStorage:WaitForChild("Tycoon")
local Remotes = Tycoon:WaitForChild("Remotes")

local player = Players.LocalPlayer
local tycoons = workspace:WaitForChild("Tycoons")
local NEAR = 170 -- studs from the Foundry within which its machines move
local CHUNKS = 36 -- scrap on belts at once, all plots together
local BELT_SPEED, EVERY = 11, 1.7 -- studs a second; s between two pieces from one feeder

local folder = Instance.new("Folder")
folder.Name = "TycoonFX"
folder.Parent = workspace

-- plan coordinates (the floor plan's x, z) to the world
local function at(frame: CFrame, x: number, y: number, z: number): CFrame
	return frame * CFrame.new(x - 180.5, y, z - 150)
end

local function sound(name: string, where: Vector3, volume: number, reach: number, pitch: number?)
	local a = Instance.new("Attachment")
	a.WorldPosition = where
	a.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = SoundIds[name]
	s.Volume = volume
	s.RollOffMaxDistance = reach
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.PlaybackSpeed = pitch or 1
	s.Parent = a
	s:Play()
	task.delay(3, function() a:Destroy() end)
end

local function burst(where: Vector3, kind: string, amount: number)
	local a = Instance.new("Attachment")
	a.WorldPosition = where
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	if kind == "dust" then
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(196, 186, 170))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.5, 0.9), NumberRange.new(6, 14), Vector2.new(85, 85)
		e.Drag = 4
	else
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 110, 30))
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.35, 0.8), NumberRange.new(12, 26), Vector2.new(70, 70)
		e.Acceleration = Vector3.new(0, -50, 0)
	end
	e.Parent = a
	e:Emit(amount)
	task.delay(1.4, function() a:Destroy() end)
end

local function popup(where: Vector3, words: string)
	local a = Instance.new("Attachment")
	a.WorldPosition = where
	a.Parent = workspace.Terrain
	local g = Instance.new("BillboardGui")
	g.Adornee = a
	g.Size = UDim2.fromOffset(150, 50)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = 90
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextSize = 30
	t.TextColor3 = Color3.fromRGB(255, 210, 46)
	t.Text = words
	t:SetAttribute("KitDisplay", true)
	t.Parent = g
	Kit.text(t)
	CashIcon.attach(t)
	g.Parent = a
	TweenService:Create(g, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 5, 0) }):Play()
	task.delay(0.6, function()
		TweenService:Create(t, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
		task.wait(0.4)
		a:Destroy()
	end)
end

-- ===== The machines of one plot =====
type Ram = { part: BasePart, rest: CFrame, travel: number, phase: number, down: boolean, rate: number }
type Chunk = { part: Part, path: { Vector3 }, seg: number, d: number, plot: Instance, spin: CFrame }
type View = { rams: { Ram }, feeders: { { x: number, mouth: Vector3, nextAt: number } }, belt: boolean, moulder: boolean, frame: CFrame, glow: { Instance }, stale: boolean }
local views: { [Instance]: View } = {}
local chunks: { Chunk } = {}
local spare: { Part } = {}
local COLOURS = { Color3.fromRGB(150, 84, 50), Color3.fromRGB(120, 130, 142), Color3.fromRGB(86, 94, 108), Color3.fromRGB(170, 60, 48) }

local function clearGlow(view: View)
	for _, g in view.glow do
		g:Destroy()
	end
	view.glow = {}
end

local function look(plot: Instance): View?
	local frame = plot:GetAttribute("Frame")
	local purchases = plot:FindFirstChild("Purchases")
	if typeof(frame) ~= "CFrame" or not purchases then
		return nil
	end
	local view: View = { rams = {}, feeders = {}, belt = purchases:FindFirstChild("Conveyor") ~= nil,
		moulder = purchases:FindFirstChild("Moulder") ~= nil, frame = frame, glow = {}, stale = false }
	for _, model in purchases:GetChildren() do
		for _, d in model:GetChildren() do
			if d.Name == "Ram" and d:IsA("BasePart") then
				local rest = d:GetAttribute("RestCFrame")
				if typeof(rest) ~= "CFrame" then
					rest = d.CFrame
					d:SetAttribute("RestCFrame", rest)
				end
				table.insert(view.rams, { part = d, rest = rest, travel = tonumber(d:GetAttribute("Travel")) or 3, phase = #view.rams * 0.45, down = false, rate = 1 })
			elseif d.Name == "Mouth" and d:IsA("BasePart") and string.sub(model.Name, 1, 6) == "Feeder" then
				local x = frame:PointToObjectSpace(d.Position).X + 180.5
				table.insert(view.feeders, { x = x, mouth = d.Position, nextAt = os.clock() + math.random() * EVERY })
			end
		end
	end
	return view
end

local function setHot(view: View, hot: boolean)
	if hot == (#view.glow > 0) then
		return
	end
	clearGlow(view)
	if not hot then
		return
	end
	for _, ram in view.rams do
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 128, 40)
		light.Range, light.Brightness, light.Shadows = 26, 3.4, false
		light.Parent = ram.part
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(255, 220, 130), Color3.fromRGB(255, 90, 20))
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime, e.Rate, e.Speed = NumberRange.new(0.4, 0.9), 22, NumberRange.new(8, 18)
		e.SpreadAngle, e.Acceleration = Vector2.new(80, 80), Vector3.new(0, -34, 0)
		e.Parent = ram.part
		table.insert(view.glow, light)
		table.insert(view.glow, e)
	end
end

local function release(c: Chunk)
	c.part.CFrame = CFrame.new(0, -400, 0)
	table.insert(spare, c.part)
end

local function feed(plot: Instance, view: View, feeder: { x: number, mouth: Vector3, nextAt: number })
	if #chunks >= CHUNKS then
		return
	end
	local part = table.remove(spare)
	if not part then
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.CorrodedMetal
		p.Parent = folder
		part = p
	end
	local p = part :: Part
	p.Size = Vector3.new(0.9 + math.random() * 0.8, 0.5 + math.random() * 0.5, 0.9 + math.random() * 0.7)
	p.Color = COLOURS[math.random(#COLOURS)]
	local f = view.frame
	local path: { Vector3 }
	local press = at(f, 250, 3, 43).Position
	if view.belt then
		path = { feeder.mouth, at(f, feeder.x, 2.1, 58).Position, at(f, 238.6, 2.1, 58).Position }
		if view.moulder then
			table.insert(path, at(f, 242.2, 3.2, 59).Position)
		else
			table.insert(path, at(f, 246, 7, 51).Position)
			table.insert(path, press)
		end
	else
		-- no belt yet: it drops, and tumbles over the floor to the press
		path = { feeder.mouth, at(f, feeder.x, 0.9, 53).Position, at(f, 246, 0.9, 51).Position, press }
	end
	p.CFrame = CFrame.new(path[1])
	table.insert(chunks, { part = p, path = path, seg = 1, d = 0, plot = plot, spin = CFrame.Angles(math.random() * 6, math.random() * 6, 0) })
end

local movingParts: { BasePart } = {}
local movingTo: { CFrame } = {}
RunService.Heartbeat:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	table.clear(movingParts)
	table.clear(movingTo)
	local now, server = os.clock(), workspace:GetServerTimeNow()
	local rates: { [Instance]: number } = {}
	for plot, view in views do
		local near = (at(view.frame, 230, 0, 55).Position - camera.CFrame.Position).Magnitude < NEAR
		local hotUntil = plot:GetAttribute("HotUntil")
		local hot = typeof(hotUntil) == "number" and hotUntil > server
		setHot(view, hot and near)
		if not near then
			continue
		end
		local rate = if hot then 3 else 1
		rates[plot] = rate
		for _, ram in view.rams do
			if not ram.part.Parent then
				view.stale = true
				continue
			end
			-- up slowly, a slam, a short stay
			ram.phase = (ram.phase + dt * rate / 1.9) % 1
			local p = ram.phase
			local drop = if p < 0.62 then 0 elseif p < 0.7 then ((p - 0.62) / 0.08) ^ 2 elseif p < 0.78 then 1 else 1 - (p - 0.78) / 0.22
			local down = p >= 0.7 and p < 0.78
			if down and not ram.down and #view.feeders > 0 then
				local where = ram.rest.Position
				if (where - camera.CFrame.Position).Magnitude < 70 then
					sound("ShotThudHeavy", where, 0.16, 70, 0.8 + math.random() * 0.1)
				end
			end
			ram.down = down
			table.insert(movingParts, ram.part)
			table.insert(movingTo, ram.rest * CFrame.new(0, -ram.travel * (if #view.feeders > 0 then drop else 0), 0))
		end
		for _, feeder in view.feeders do
			if now >= feeder.nextAt then
				feeder.nextAt = now + EVERY / rate * (0.85 + math.random() * 0.3)
				feed(plot, view, feeder)
			end
		end
	end
	for i = #chunks, 1, -1 do
		local c = chunks[i]
		local rate = rates[c.plot]
		local from, to = c.path[c.seg], c.path[c.seg + 1]
		if not rate or not to then
			release(c)
			table.remove(chunks, i)
			continue
		end
		local length = math.max((to - from).Magnitude, 0.01)
		c.d += dt * BELT_SPEED * rate * (if c.seg == 1 then 1.6 else 1)
		if c.d >= length then
			c.d -= length
			c.seg += 1
			from, to = c.path[c.seg], c.path[c.seg + 1]
			if not to then
				release(c)
				table.remove(chunks, i)
				continue
			end
			length = math.max((to - from).Magnitude, 0.01)
		end
		table.insert(movingParts, c.part)
		table.insert(movingTo, CFrame.new(from:Lerp(to, math.min(c.d / length, 1))) * c.spin)
	end
	if #movingParts > 0 then
		workspace:BulkMoveTo(movingParts, movingTo, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

-- ===== A bought machine drops in =====
local function dropIn(model: Instance)
	task.wait(0.05) -- (its parts are here)
	local parts, rest = {}, {}
	local low, middle, n = math.huge, Vector3.zero, 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			table.insert(rest, d.CFrame)
			if d.Transparency < 1 then
				low = math.min(low, d.Position.Y - d.Size.Y / 2)
				middle += d.Position
				n += 1
			end
		end
	end
	if n == 0 then
		return
	end
	middle /= n
	local ground = Vector3.new(middle.X, low + 0.4, middle.Z)
	if #parts <= 260 then
		local goal = table.create(#parts)
		local t0 = os.clock()
		while true do
			local t = math.min((os.clock() - t0) / 0.42, 1)
			local up = 7 * (1 - TweenService:GetValue(t, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out))
			for i, cf in rest do
				goal[i] = cf + Vector3.new(0, up, 0)
			end
			workspace:BulkMoveTo(parts, goal, Enum.BulkMoveMode.FireCFrameChanged)
			if t >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
	end
	burst(ground, "dust", 16)
	sound("SupplyDrop", ground, 0.6, 120)
end

-- ===== Plots coming and going =====
local function watch(plot: Instance)
	local function rescan()
		local old = views[plot]
		if old then
			clearGlow(old)
			for _, ram in old.rams do
				if ram.part.Parent then
					ram.part.CFrame = ram.rest
				end
			end
		end
		views[plot] = look(plot) :: View
	end
	task.spawn(function()
		local purchases = plot:WaitForChild("Purchases", 30)
		if not purchases then
			return
		end
		local pending = false
		local function later()
			if not pending then
				pending = true
				task.delay(0.6, function() -- (after its drop, so a ram rests where it belongs)
					pending = false
					if plot.Parent then
						rescan()
					end
				end)
			end
		end
		purchases.ChildAdded:Connect(function(model)
			local ids = string.match(tostring(plot:GetAttribute("LastBuy") or ""), "^(.-)|")
			if ids and table.find(string.split(ids, ","), model.Name) and os.clock() > 6 then
				task.spawn(dropIn, model)
			end
			later()
		end)
		rescan()
	end)
end
tycoons.ChildAdded:Connect(watch)
tycoons.ChildRemoved:Connect(function(plot)
	views[plot] = nil
end)
for _, plot in tycoons:GetChildren() do
	watch(plot)
end
-- (streaming brings a machine's parts later than its model: look again now and then where something was missing)
task.spawn(function()
	while true do
		task.wait(3)
		for plot, view in views do
			local owned = tostring(plot:GetAttribute("Owned") or "")
			local wantPress = string.find(owned, "PowerPress") ~= nil
			local _, wantFeeders = string.gsub(owned, "Feeder%d", "")
			if view.stale or (wantPress and #view.rams == 0) or wantFeeders > #view.feeders then
				clearGlow(view)
				local new = look(plot)
				if new then
					views[plot] = new
				end
			end
		end
	end
end)

-- ===== Beats =====
local beats: { [string]: (...any) -> () } = {}
local function plotFrame(name: string): (CFrame?, Instance?)
	local plot = tycoons:FindFirstChild(name)
	local frame = plot and plot:GetAttribute("Frame")
	return if typeof(frame) == "CFrame" then frame else nil, plot
end
local function pressOf(plot: Instance?, frame: CFrame): Vector3
	local owned = tostring(plot and plot:GetAttribute("Owned") or "")
	return (if string.find(owned, "PowerPress") then at(frame, 250, 3.4, 43) else at(frame, 260, 4, 43.4)).Position
end
local function fly(part: BasePart, to: Vector3, seconds: number, arc: number)
	local from = part.CFrame
	local t0 = os.clock()
	while part.Parent do
		local t = math.min((os.clock() - t0) / seconds, 1)
		part.CFrame = CFrame.new(from.Position:Lerp(to, t) + Vector3.new(0, math.sin(t * math.pi) * arc, 0)) * from.Rotation * CFrame.Angles(t * 5, 0, t * 3)
		if t >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
end

-- hands on a part: turned to it, or the pull goes the wrong way
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
	local part, root = prompt.Parent, player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if (prompt.ActionText == "RIP IT OFF" or prompt.ActionText == "GRAB SCRAP") and part and part:IsA("BasePart") and root and root:IsA("BasePart") then
		local to = (part.Position - root.Position) * Vector3.new(1, 0, 1)
		if to.Magnitude > 0.5 then
			root.CFrame = CFrame.lookAlong(root.Position, to.Unit)
		end
	end
end)
function beats.rip(_: string, where: Vector3)
	sound("MetalClang", where, 0.7, 110, 0.9)
	burst(where, "sparks", 14)
end
function beats.crush(name: string, from: CFrame, size: Vector3, color: Color3, took: number, who: number)
	local frame, plot = plotFrame(name)
	if not frame then
		return
	end
	local press = pressOf(plot, frame)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Size, p.Color, p.Material, p.CFrame = size, color, Enum.Material.Metal, from
	p.Parent = folder
	fly(p, press, math.min(0.35, took * 0.5), 2.5)
	TweenService:Create(p, TweenInfo.new(math.max(took - 0.4, 0.15), Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(size.X, 0.2, size.Z) }):Play()
	task.wait(math.max(took - 0.4, 0.15))
	p:Destroy()
	sound("CarCrash", press, 0.55, 110, 1.25)
	burst(press, "sparks", 18)
	popup(press + Vector3.new(0, 4, 0), "+50")
	if who == player.UserId then
		CameraFX.shake(0.3)
		sound("CashPickup", press, 0.6, 90)
	end
end
function beats.car(name: string, car: Model?)
	local frame, plot = plotFrame(name)
	if not (frame and car) then
		return
	end
	local copy = Instance.new("Model")
	for _, d in car:GetDescendants() do
		if d:IsA("MeshPart") and d.Transparency < 1 then
			local p = d:Clone()
			p:ClearAllChildren()
			for _, extra in d:GetChildren() do
				if extra:IsA("SurfaceAppearance") then
					extra:Clone().Parent = p
				end
			end
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Parent = copy
		end
	end
	if #copy:GetChildren() == 0 then
		return
	end
	copy.Parent = folder
	task.wait(0.35)
	local press = pressOf(plot, frame)
	local from = copy:GetPivot()
	local mouth = at(frame, 252, 4, 34).Position
	local t0 = os.clock()
	sound("Shutter", mouth, 0.7, 140)
	while true do
		local t = math.min((os.clock() - t0) / 1, 1)
		copy:PivotTo(CFrame.new(from.Position:Lerp(Vector3.new(mouth.X, from.Y, mouth.Z), t * t)) * from.Rotation)
		if t >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	local last = 1
	for i = 1, 10 do
		local s = 1 - i * 0.085
		copy:ScaleTo(copy:GetScale() * s / last)
		last = s
		copy:PivotTo(CFrame.new(copy:GetPivot().Position:Lerp(press, 0.3)) * copy:GetPivot().Rotation)
		if i % 3 == 1 then
			sound("CarCrash", press, 0.8, 170, 0.8 + i * 0.03)
			burst(press, "sparks", 24)
		end
		task.wait(0.06)
	end
	copy:Destroy()
	burst(press, "dust", 14)
	CameraFX.near("LandHard", press, 90)
	CameraFX.shake(if (press - workspace.CurrentCamera.CFrame.Position).Magnitude < 80 then 0.7 else 0)
end
function beats.loot(name: string)
	local frame, plot = plotFrame(name)
	if not frame then
		return
	end
	local press = pressOf(plot, frame)
	for i = 1, 7 do
		task.delay(i * 0.07, function()
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Size, p.Color, p.Material = Vector3.new(1.5, 0.6, 0.8), Color3.fromRGB(92, 176, 96), Enum.Material.Fabric
			p.CFrame = CFrame.new(at(frame, 252 + math.random(-6, 6), 4, 24).Position)
			p.Parent = folder
			fly(p, press, 0.6, 6)
			p:Destroy()
			burst(press, "sparks", 6)
		end)
	end
	sound("RobKaching", press, 0.8, 140)
end
function beats.bigger(userId: number)
	for _, plot in tycoons:GetChildren() do
		local frame = plot:GetAttribute("Frame")
		if plot:GetAttribute("Owner") == userId and typeof(frame) == "CFrame" then
			local lights = {}
			for i = 1, 14 do
				local a = Instance.new("Attachment")
				a.WorldCFrame = at(frame, ({ 185, 205, 225, 245, 260, 60, 90, 120, 150, 40, 80, 110, 210, 235 })[i], 6, ({ 45, 70, 45, 70, 55, 50, 60, 50, 60, 110, 110, 110, 60, 50 })[i])
				a.Parent = workspace.Terrain
				local e = Instance.new("ParticleEmitter")
				e.Texture = "rbxasset://textures/particles/fire_main.dds"
				e.LightEmission = 0.9
				e.Color = ColorSequence.new(Color3.fromRGB(255, 190, 70), Color3.fromRGB(200, 50, 20))
				e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 9), NumberSequenceKeypoint.new(1, 2) })
				e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
				e.Lifetime, e.Rate, e.Speed = NumberRange.new(0.7, 1.3), 26, NumberRange.new(10, 20)
				e.SpreadAngle = Vector2.new(25, 25)
				e.Parent = a
				table.insert(lights, a)
			end
			local centre = at(frame, 200, 6, 58).Position
			sound("Explosion", centre, 1.2, 500, 0.85)
			CameraFX.explosion(centre, 1)
			task.wait(1.4)
			sound("Explosion", at(frame, 90, 6, 60).Position, 1.2, 500, 0.7)
			CameraFX.explosion(centre, 1.2)
			task.wait(1.4)
			for _, a in lights do
				local e = a:FindFirstChildOfClass("ParticleEmitter")
				if e then
					e.Enabled = false
				end
			end
			burst(centre, "dust", 60)
			task.wait(1.6)
			for _, a in lights do
				a:Destroy()
			end
		end
	end
end
Remotes.Beat.OnClientEvent:Connect(function(kind: string, ...)
	local beat = beats[kind]
	if beat then
		beat(...)
	end
end)

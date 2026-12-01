--!strict
-- 2D particles for the GUI (2026-12-01; developer: "Use particles and VFX by first creating them and implementing
-- them"). Roblox has no particle emitter for screen GUIs, so this is one: drawn kit particles (UI.Kit: Twinkle,
-- GlowSoft, Confetti1..3, Shockwave, Coin, Spark; white ones are tinted) moved by ONE RenderStepped loop with
-- velocity, gravity, drag, spin, shrink and fade. Everything draws on its own top layer (UiFxLayer), so a page that
-- hides mid-effect never cuts it. Presets scale with rarity (developer picked "Rarity-scaled").

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent:WaitForChild("Kit"))

local UiParticles = {}

type Particle = {
	gui: ImageLabel,
	pos: Vector2,
	vel: Vector2,
	gravity: number,
	drag: number,
	spin: number,
	age: number,
	life: number,
	size: number,
	shrink: boolean,
}

local live: { Particle } = {}
local layer: ScreenGui? = nil
local stepping: RBXScriptConnection? = nil

local function getLayer(): ScreenGui?
	if layer and layer.Parent then
		return layer
	end
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return nil
	end
	local l = Instance.new("ScreenGui")
	l.Name = "UiFxLayer"
	l.DisplayOrder = 90
	l.ResetOnSpawn = false
	l.Parent = pg
	layer = l
	return l
end

-- `o`'s centre in the effect layer's pixels.
function UiParticles.centreOf(o: GuiObject): Vector2
	local l = getLayer()
	local off = if l then l.AbsolutePosition else Vector2.zero
	return o.AbsolutePosition + o.AbsoluteSize / 2 - off
end

local function step(dt: number)
	for i = #live, 1, -1 do
		local p = live[i]
		p.age += dt
		if p.age >= p.life or not p.gui.Parent then
			p.gui:Destroy()
			table.remove(live, i)
		else
			p.vel = (p.vel + Vector2.new(0, p.gravity * dt)) * math.max(0, 1 - p.drag * dt)
			p.pos += p.vel * dt
			local t = p.age / p.life
			p.gui.Position = UDim2.fromOffset(p.pos.X, p.pos.Y)
			p.gui.Rotation += p.spin * dt
			p.gui.ImageTransparency = if t < 0.7 then 0 else (t - 0.7) / 0.3
			if p.shrink then
				local s = p.size * (1 - t * 0.6)
				p.gui.Size = UDim2.fromOffset(s, s)
			end
		end
	end
	if #live == 0 and stepping then
		stepping:Disconnect()
		stepping = nil
	end
end

local function image(piece: string, at: Vector2, size: number, color: Color3, z: number): ImageLabel?
	local l = getLayer()
	if not l then
		return nil
	end
	local g = Instance.new("ImageLabel")
	g.BackgroundTransparency = 1
	if piece == "Coin" then
		-- the game's cash icon (2026-12-02: "the old cash icon to the new cash icon"), not the kit's old coin
		g.Image = require(script.Parent:WaitForChild("Icons")).Cash
		g.ScaleType = Enum.ScaleType.Fit
	else
		Kit.setImage(g, piece)
	end
	g.ImageColor3 = color
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = UDim2.fromOffset(at.X, at.Y)
	g.Size = UDim2.fromOffset(size, size)
	g.ZIndex = z
	g.Parent = l
	return g
end

export type Spec = {
	pieces: { string },
	colors: { Color3 },
	count: number,
	speed: { number }, -- min, max px/s
	angle: { number }?, -- min, max degrees (0 = right, 90 = down); all round when nil
	size: { number },
	life: { number },
	gravity: number?,
	drag: number?,
	spin: number?, -- max deg/s either way
	shrink: boolean?,
	spread: number?, -- start scatter radius px
}

local function rand(r: { number }): number
	return r[1] + math.random() * (r[2] - r[1])
end

-- Throw `spec.count` particles out of `at`.
function UiParticles.burst(at: Vector2, spec: Spec)
	for _ = 1, spec.count do
		local deg = if spec.angle then rand(spec.angle) else math.random() * 360
		local a = math.rad(deg)
		local speed = rand(spec.speed)
		local size = rand(spec.size)
		local jitter = if spec.spread then Vector2.new(math.random() - 0.5, math.random() - 0.5) * 2 * spec.spread else Vector2.zero
		local pos = at + jitter
		local g = image(spec.pieces[math.random(1, #spec.pieces)], pos, size, spec.colors[math.random(1, #spec.colors)], 40)
		if g then
			g.Rotation = math.random(0, 359)
			table.insert(live, {
				gui = g,
				pos = pos,
				vel = Vector2.new(math.cos(a), math.sin(a)) * speed,
				gravity = spec.gravity or 0,
				drag = spec.drag or 0,
				spin = ((math.random() * 2) - 1) * (spec.spin or 0),
				age = 0,
				life = rand(spec.life),
				size = size,
				shrink = spec.shrink == true,
			})
		end
	end
	if not stepping and #live > 0 then
		stepping = RunService.RenderStepped:Connect(step)
	end
end

-- A light that blooms and fades (GlowSoft) or a ring that expands (Shockwave).
function UiParticles.flash(at: Vector2, piece: string, color: Color3, from: number, to: number, duration: number, delay: number?)
	task.delay(delay or 0, function()
		local g = image(piece, at, from, color, 30)
		if not g then
			return
		end
		local tween = TweenService:Create(g, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(to, to),
			ImageTransparency = 1,
		})
		tween.Completed:Once(function()
			g:Destroy()
		end)
		tween:Play()
	end)
end

-- Coins falling across the whole screen for `duration` seconds (legendary).
function UiParticles.rain(piece: string, color: Color3, duration: number, perSecond: number)
	local l = getLayer()
	if not l then
		return
	end
	local width = l.AbsoluteSize.X
	task.spawn(function()
		local t = 0
		while t < duration do
			UiParticles.burst(Vector2.new(math.random() * width, -30), {
				pieces = { piece },
				colors = { color },
				count = 1,
				speed = { 80, 160 },
				angle = { 80, 100 },
				size = { 26, 40 },
				life = { 2.2, 2.8 },
				gravity = 420,
				spin = 200,
			})
			local wait = 1 / perSecond
			t += wait
			task.wait(wait)
		end
	end)
end

-- Shake a frame (the panel) for a hit of weight.
function UiParticles.shake(o: GuiObject, power: number, duration: number)
	local rest = o.Position
	task.spawn(function()
		local t = 0
		while t < duration and o.Parent do
			local k = power * (1 - t / duration)
			o.Position = rest + UDim2.fromOffset((math.random() * 2 - 1) * k, (math.random() * 2 - 1) * k)
			t += RunService.RenderStepped:Wait()
		end
		o.Position = rest
	end)
end

local CONFETTI = { "Confetti1", "Confetti2", "Confetti3" }
local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 210, 80)

-- The flip of a card: everything in the rarity's colour, growing with the rarity (1 Common .. 4 Legendary).
-- `scale` 0.5 for a small card (the ten grid), `shakeTarget` the panel to shake for epic and legendary.
function UiParticles.rarityBurst(at: Vector2, rank: number, color: Color3, scale: number?, shakeTarget: GuiObject?)
	local k = scale or 1
	local r = math.clamp(rank, 1, 4)
	UiParticles.flash(at, "GlowSoft", color, 60 * k, (180 + r * 80) * k, 0.45)
	for i = 1, r - 1 do
		UiParticles.flash(at, "Shockwave", color, 40 * k, (220 + r * 60) * k, 0.5, (i - 1) * 0.08)
	end
	UiParticles.burst(at, {
		pieces = { "Twinkle" },
		colors = { color, WHITE },
		count = math.floor((6 + r * 6) * k),
		speed = { 120 * k, 320 * k },
		size = { 18 * k, 34 * k },
		life = { 0.5, 0.9 },
		drag = 2.5,
		spin = 180,
		shrink = true,
	})
	UiParticles.burst(at, {
		pieces = CONFETTI,
		colors = { color, WHITE, if r >= 4 then GOLD else color },
		count = math.floor((8 + r * 14) * k),
		speed = { 220 * k, 520 * k },
		angle = { 200, 340 }, -- upward fan, then gravity brings it down
		size = { 12 * k, 22 * k },
		life = { 1.2, 1.9 },
		gravity = 700,
		drag = 1.2,
		spin = 540,
		spread = 20 * k,
	})
	if r >= 3 and shakeTarget then
		UiParticles.shake(shakeTarget, if r >= 4 then 10 else 5, if r >= 4 then 0.45 else 0.25)
	end
	if r >= 4 and k >= 1 then
		UiParticles.rain("Coin", WHITE, 1.8, 26)
	end
end

-- Sparkles shed by a moving card (the spinning ring). Call every frame or so with the card's centre.
function UiParticles.trail(at: Vector2, color: Color3, strength: number)
	if math.random() > strength then
		return
	end
	UiParticles.burst(at, {
		pieces = { "Twinkle" },
		colors = { color, WHITE },
		count = 1,
		speed = { 20, 70 },
		angle = { 240, 300 },
		size = { 12, 22 },
		life = { 0.4, 0.7 },
		spin = 120,
		shrink = true,
		spread = 40,
	})
end

return UiParticles

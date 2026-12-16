--!strict
-- Anime VFX (2026-12-08; developer: "For special character's particles, I don't like the roblox particles. Connect to
-- Blender, find references ... of explosion, particles, anime VFX ... use and adjust to your judgement in blender then
-- export it to roblox"). Seven 4x4 flipbook sheets, cel-shaded in Blender (CrimeLifeRoblox/tools/vfx/build_vfx.py:
-- 16 frames of 256 px). Explosion keeps its own colours; the other six are white and tinted per use.
-- A server Emit doesn't reach clients (Blaster.Scripts.ShotResolver), so the server drops a marker: an invisible anchored
-- part tagged AnimeFX naming a recipe (FX), its colour (FXColor), size in studs (FXSize) and, for a lasting cloud, how
-- long (FXSeconds). Each client plays the recipe on it (AnimeFX.start, StarterPlayerScripts.AnimeFXRunner). An aura is a
-- plain emitter the server makes (AnimeFX.aura): a steady Rate does replicate.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local AnimeFX = {}

AnimeFX.TAG = "AnimeFX"
-- the uploaded sheets (2026-12-09, Studio upload_image; "" would play nothing: why Kiryu showed no VFX until then)
AnimeFX.SHEETS = {
	Explosion = "rbxassetid://115996111330046",
	Puff = "rbxassetid://124196932500389",
	Impact = "rbxassetid://74392210539059",
	Sparkle = "rbxassetid://133198506853370",
	Slash = "rbxassetid://92306815826282",
	Flame = "rbxassetid://135205324484782",
	Ring = "rbxassetid://88058171984902",
	-- a still image, not a sheet: the game's own coin, the one every robbed object bursts (CashBurstEmitter; layer still)
	Coin = "rbxassetid://134682502484497",
} :: { [string]: string }

export type Layer = {
	sheet: string, -- an AnimeFX.SHEETS name
	count: number, -- particles at once (a lasting cloud keeps about this many alive)
	size: number, -- times the marker's FXSize
	life: number, -- s: the 16 frames play once over it
	speed: number?, -- studs/s out from the marker
	spread: number?, -- degrees round straight up
	rise: number?, -- studs/s² upward pull
	light: number?, -- LightEmission
	colour: Color3?, -- its own colour (else the marker's, else white)
	z: number?, -- ZOffset (drawn in front)
	-- (2026-12-16, the bank-in burst, roblox-vfx's beats: a flash, then the body, then the sparkle)
	still: boolean?, -- one image, not a 4x4 flipbook (fades out over its last fifth)
	delay: number?, -- s after the marker
	grow: number?, -- its size at the end of its life, times the start
	drag: number?, -- Drag: the half-life of its speed, s
	spin: number?, -- RotSpeed between -spin and spin, degrees/s
}

local WHITE = Color3.new(1, 1, 1)

AnimeFX.RECIPES = {
	-- a grenade (Tony's volley), the RPG, a car going up: a white flash, the fireball, smaller ones thrown out, smoke
	Blast = {
		{ sheet = "Impact", count = 1, size = 1.4, life = 0.3, light = 1, colour = Color3.fromRGB(255, 236, 190), z = 2 },
		-- ponytail: the Explosion sheet (115996111330046) does not load yet (held by moderation since its 2026-12-09
		-- upload; re-uploading it returns the same id), so the fireball is the Flame sheet tinted fire orange. Put
		-- "Explosion" with colour WHITE back here once it loads (AssetService:CreateEditableImageAsync succeeds on it).
		{ sheet = "Flame", count = 1, size = 1, life = 0.9, colour = Color3.fromRGB(255, 150, 60), z = 1 },
		{ sheet = "Flame", count = 3, size = 0.5, life = 0.8, speed = 10, spread = 100, colour = Color3.fromRGB(255, 120, 40) },
		{ sheet = "Puff", count = 5, size = 0.45, life = 1.3, speed = 12, spread = 180, colour = Color3.fromRGB(85, 80, 78) },
	},
	-- a blow landing (a shove, an uppercut, a Dead Eye shot)
	Hit = { { sheet = "Impact", count = 1, size = 1, life = 0.3, light = 1, z = 2 } },
	-- a flask or canister bursting, a power coming on
	Flash = {
		{ sheet = "Impact", count = 1, size = 1, life = 0.35, light = 1, z = 2 },
		{ sheet = "Puff", count = 4, size = 0.5, life = 1.2, speed = 6, spread = 180 },
	},
	-- smoke or gas (lasting with FXSeconds)
	Smoke = { { sheet = "Puff", count = 6, size = 1, life = 1.6, speed = 4, spread = 180, rise = 1 } },
	-- a dash strike
	Slash = { { sheet = "Slash", count = 1, size = 1, life = 0.3, light = 1, z = 2 } },
	-- a vanish, an offer, a heal on one
	Sparkles = {
		{ sheet = "Ring", count = 1, size = 1, life = 0.45, light = 1 },
		{ sheet = "Sparkle", count = 6, size = 0.35, life = 0.7, speed = 6, spread = 180, light = 1, z = 1 },
	},
	-- a healer's pulse on a hurt crew member
	Heal = {
		{ sheet = "Ring", count = 1, size = 1, life = 0.6, light = 1 },
		{ sheet = "Sparkle", count = 4, size = 0.3, life = 0.9, speed = 3, spread = 50, rise = 2, light = 1, z = 1 },
	},
	-- Trevor's ground slam
	Slam = {
		{ sheet = "Ring", count = 1, size = 1, life = 0.45, light = 1 },
		{ sheet = "Impact", count = 1, size = 0.7, life = 0.3, light = 1, z = 2 },
		{ sheet = "Puff", count = 6, size = 0.35, life = 1, speed = 12, spread = 80, colour = Color3.fromRGB(150, 130, 105) },
	},
	-- Poison Ivy's bloom
	Bloom = {
		{ sheet = "Ring", count = 1, size = 1, life = 0.7, light = 1 },
		{ sheet = "Sparkle", count = 10, size = 0.12, life = 0.9, speed = 9, spread = 180, light = 1, z = 1 },
		{ sheet = "Puff", count = 4, size = 0.25, life = 1.1, speed = 5, spread = 180 },
	},
	-- a bag or a heavy carry banked at the getaway (2026-12-16, the robbery's payoff; roblox-vfx: a gold flash, a
	-- shockwave, the game's coin thrown up and raining down, a gold sparkle last). Heist.Services.Net drops it at the robber
	Bank = {
		{ sheet = "Impact", count = 1, size = 1.3, life = 0.3, light = 1, colour = Color3.fromRGB(255, 238, 170), z = 3 },
		{ sheet = "Ring", count = 1, size = 1.4, life = 0.55, light = 1, colour = Color3.fromRGB(255, 200, 60), z = 2, delay = 0.04 },
		{ sheet = "Coin", still = true, count = 18, size = 0.15, life = 1.25, speed = 30, spread = 38, rise = -45, drag = 0.8,
			spin = 360, z = 1, delay = 0.06 },
		{ sheet = "Sparkle", count = 12, size = 0.3, life = 0.9, speed = 9, spread = 180, rise = 2, light = 1,
			colour = Color3.fromRGB(255, 226, 120), z = 2, delay = 0.15 },
	},
	-- Lupin's calling card: a smoke bomb with a glint
	Card = {
		{ sheet = "Puff", count = 6, size = 0.6, life = 1.4, speed = 5, spread = 180 },
		{ sheet = "Sparkle", count = 5, size = 0.25, life = 0.7, speed = 6, spread = 180, light = 1, z = 1 },
	},
} :: { [string]: { Layer } }

-- How long a recipe's marker must live: its longest particle, plus a lasting cloud's `seconds`.
function AnimeFX.duration(recipe: string, seconds: number?): number
	local longest = 0
	for _, layer in AnimeFX.RECIPES[recipe] or {} do
		longest = math.max(longest, (layer.delay or 0) + layer.life * 1.1)
	end
	return longest + (seconds or 0)
end

-- One layer's emitter (nil while its sheet isn't uploaded), not parented, not emitting.
function AnimeFX.emitter(layer: Layer, colour: Color3?, size: number): ParticleEmitter?
	local texture = AnimeFX.SHEETS[layer.sheet]
	if not texture or texture == "" then
		return nil
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "AnimeFX" .. layer.sheet
	e.Texture = texture
	if layer.still then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.None
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1),
		})
	else
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		e.Transparency = NumberSequence.new(0)
	end
	e.Color = ColorSequence.new(layer.colour or colour or WHITE)
	local from = layer.size * size
	e.Size = if layer.grow then NumberSequence.new(from, from * layer.grow) else NumberSequence.new(from)
	e.Drag = layer.drag or 0
	if layer.spin then
		e.RotSpeed = NumberRange.new(-layer.spin, layer.spin)
	end
	e.Lifetime = NumberRange.new(layer.life * 0.9, layer.life * 1.1)
	e.Speed = NumberRange.new((layer.speed or 0) * 0.6, layer.speed or 0)
	e.SpreadAngle = Vector2.new(layer.spread or 0, layer.spread or 0)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, layer.rise or 0, 0)
	e.Rotation = NumberRange.new(0, 360)
	e.LightEmission = layer.light or 0
	e.LightInfluence = 0 -- flat colours, the same by day and night
	e.ZOffset = layer.z or 0
	e.Rate = 0
	e.Enabled = false
	return e
end

-- Server: a marker for `recipe` at `position`; the clients play it. Returns the marker (a sound can ride it).
function AnimeFX.at(position: Vector3, recipe: string, colour: Color3?, size: number?, seconds: number?): BasePart
	local part = Instance.new("Part")
	part.Name = "AnimeFX"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency, part.Size, part.Position = 1, Vector3.one, position
	part:SetAttribute("FX", recipe)
	part:SetAttribute("FXColor", colour)
	part:SetAttribute("FXSize", size or 6)
	part:SetAttribute("FXSeconds", seconds)
	part:SetAttribute("FXAt", Workspace:GetServerTimeNow())
	part:AddTag(AnimeFX.TAG)
	part.Parent = Workspace
	Debris:AddItem(part, AnimeFX.duration(recipe, seconds) + 0.5)
	return part
end

-- Server: rising flames on `parent` (a torso) in `colour` for `seconds` (Trevor's rage, Kiryu's Heat).
function AnimeFX.aura(parent: Instance, colour: Color3, seconds: number, size: number?): ParticleEmitter?
	local e = AnimeFX.emitter({ sheet = "Flame", count = 0, size = 1, life = 0.6, speed = 2, rise = 6, light = 1 }, colour,
		size or 4)
	if not e then
		return nil
	end
	e.Rate = 12
	e.Enabled = true
	e.Parent = parent
	task.delay(seconds, function()
		e.Enabled = false
	end)
	Debris:AddItem(e, seconds + 1)
	return e
end

-- Client: play a marker's recipe on it (a burst older than 0.75 s, streamed in late, is skipped).
function AnimeFX.play(part: Instance): number
	if not part:IsA("BasePart") or not part:IsDescendantOf(Workspace) then
		return 0
	end
	local recipe = AnimeFX.RECIPES[tostring(part:GetAttribute("FX"))]
	if not recipe then
		return 0
	end
	local at = tonumber(part:GetAttribute("FXAt"))
	local seconds = tonumber(part:GetAttribute("FXSeconds")) or 0
	local age = if at then Workspace:GetServerTimeNow() - at else 0
	if age > seconds + 0.75 then
		return 0
	end
	local colour = part:GetAttribute("FXColor")
	local size = tonumber(part:GetAttribute("FXSize")) or 6
	local played = 0
	for _, layer in recipe do
		local e = AnimeFX.emitter(layer, if typeof(colour) == "Color3" then colour else nil, size)
		if not e then
			continue
		end
		e.Parent = part
		if layer.delay and layer.delay > 0 then
			task.delay(layer.delay, function()
				if e.Parent then
					e:Emit(layer.count)
				end
			end)
		else
			e:Emit(layer.count)
		end
		played += 1
		if seconds > 0 then
			e.Rate = layer.count / layer.life
			e.Enabled = true
			task.delay(math.max(0, seconds - age), function()
				e.Enabled = false
			end)
		end
	end
	return played
end

-- Client: play every marker as it arrives.
function AnimeFX.start()
	CollectionService:GetInstanceAddedSignal(AnimeFX.TAG):Connect(function(part)
		AnimeFX.play(part)
	end)
end

return AnimeFX

--!strict
-- A car's look and tune from its garage settings (2026-12-01): paint (the body's palette image), rims (a rim pack
-- style, fitted), underglow and the upgraded tune. Used by the server on a spawned car and by the garage on its
-- show car, so what the garage shows is what drives out.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(script.Parent:WaitForChild("Catalog"))

export type Mods = { paint: string?, rim: string?, glow: string?, up: { [string]: number }? }

local CarLook = {}
local CORNERS = { "FL", "FR", "RL", "RR" }

local function template(key: string): Model?
	local cars = script.Parent:FindFirstChild("Cars")
	return cars and cars:FindFirstChild(key) :: Model?
end

-- Rims (2026-12-10): a style of the rim pack (Vehicles.Rims) on `car`, scaled to its wheel; "Stock" is the car's own
-- style (attribute RimStyle). Each corner keeps its Motor6D's position; its Offset turns the wheel half round where the
-- style's rim (attribute RimFaces, +X when unset) would face inward. Not while driving: the Chassis reads the wheels
-- when it starts.
function CarLook.setRims(car: Model, _key: string, rimKey: string)
	local rims = script.Parent:FindFirstChild("Rims")
	local own = car:GetAttribute("RimStyle") :: string?
	local style = if rimKey ~= "Stock" and rims and rims:FindFirstChild(rimKey) then rimKey else own
	local proto = rims and style and rims:FindFirstChild(style) :: MeshPart?
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if not (proto and chassis) then
		return
	end
	local scale = (car:GetAttribute("WheelRadius") :: number? or 1.5) / (proto:GetAttribute("Radius") :: number? or 1.5)
	for _, n in CORNERS do
		local motor = chassis:FindFirstChild(n .. "_Tyre") :: Motor6D?
		local current = motor and motor.Part1 :: MeshPart?
		if motor and current and (current:GetAttribute("RimStyle") or own) ~= style then
			local mount = chassis:FindFirstChild(n) :: Attachment?
			local side = mount and mount:GetAttribute("Side") or (if motor.C0.Position.X < 0 then -1 else 1)
			local offset = if side * (proto:GetAttribute("RimFaces") or 1) < 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
			motor.C0 = CFrame.new(motor.C0.Position) * offset
			motor:SetAttribute("Offset", offset)
			local wheel = proto:Clone()
			wheel.Name = current.Name
			wheel.Size = proto.Size * scale
			wheel.TextureID = current.TextureID
			wheel:SetAttribute("Radius", nil)
			wheel:SetAttribute("RimStyle", style)
			wheel.Anchored = current.Anchored
			wheel.CFrame = chassis.CFrame * motor.C0 * motor.Transform
			wheel.Parent = car
			motor.Part1 = wheel
			current:Destroy()
		end
	end
end

function CarLook.apply(car: Model, key: string, mods: Mods?)
	local m = mods or {}
	local spec = Catalog.BY_KEY[key]
	local body = car:FindFirstChild("Body") :: MeshPart?
	if body and spec then
		local paint = m.paint or "Factory"
		body.TextureID = Catalog.PAINT_TEXTURE[paint] or (car:GetAttribute("FactoryTexture") :: string? or body.TextureID)
	end
	CarLook.setRims(car, key, m.rim or "Stock")
	local glow = car:FindFirstChild("Underglow") :: BasePart?
	if glow then
		local color = Catalog.GLOW_COLOR[m.glow or "None"]
		glow.Transparency = if color then 0 else 1
		local light = glow:FindFirstChild("Light") :: PointLight?
		if light then
			light.Enabled = color ~= nil
			light.Color = color or Color3.new(1, 1, 1)
		end
		if color then
			glow.Color = color
		end
	end
	if spec then
		for attribute, value in Catalog.tune(key, m.up) do
			car:SetAttribute(attribute, value)
		end
	end
	car:SetAttribute("CarKey", key)
end

-- The car's box at rest, for placement: size and the pivot's height above the ground.
function CarLook.footprint(key: string): (Vector3, CFrame)
	local t = template(key)
	if not t then
		return Vector3.new(9, 6, 18), CFrame.new(0, 2.5, 0)
	end
	local cf, size = t:GetBoundingBox()
	return size, t:GetPivot() - Vector3.new(cf.Position.X, 0, cf.Position.Z)
end

_ = ReplicatedStorage
return CarLook

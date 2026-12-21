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

-- Rims (2026-12-10, reworked 2026-12-19): a style of the rim pack (Vehicles.Rims) on `car`; "Stock" is the car's own
-- style (attribute RimStyle). Until 2026-12-19 a style replaced the whole wheel, and the pack's wheels are nearly all
-- rim with a hairline of tyre, so a bought rim showed no tyre (developer: "I don't see tyres when I buy new rims").
-- Now every corner keeps the car's own wheel (its tyre, Motor6D and Offset untouched) and the style is a face
-- (`<corner>_RimFace`) welded over the wheel's rim pocket: the Sculta wheels cut a pocket of RIM_POCKET x the tyre radius
-- on the outer face (+X of the wheel part, outward on both sides through the Offset), with a chrome hub standing out of
-- it to the part's +X edge. The pack rims' spokes sit deep in their barrels, so the face is squashed to RIM_DEPTH x the
-- tyre radius and its outer edge stands RIM_PROUD past the hub (spokes in front of the hub and the pocket floor, never
-- coplanar); RIM_FIT x the pocket radius leaves a thin lip of the pocket wall round it. It spins with the wheel.
-- Massless and without collision, so the Chassis and the crash code see only the wheel.
local RIM_POCKET, RIM_FIT, RIM_DEPTH, RIM_PROUD = 0.62, 0.97, 0.08, 0.05
function CarLook.setRims(car: Model, _key: string, rimKey: string)
	local rims = script.Parent:FindFirstChild("Rims")
	local own = car:GetAttribute("RimStyle") :: string?
	local style = if rimKey ~= "Stock" and rims and rims:FindFirstChild(rimKey) then rimKey else own
	local proto = rims and style and rims:FindFirstChild(style) :: MeshPart?
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if not (proto and chassis) then
		return
	end
	local radius = car:GetAttribute("WheelRadius") :: number? or 1.5
	local scale = radius * RIM_POCKET * RIM_FIT / (proto:GetAttribute("Radius") :: number? or 1.5)
	for _, n in CORNERS do
		local motor = chassis:FindFirstChild(n .. "_Tyre") :: Motor6D?
		local wheel = motor and motor.Part1 :: BasePart?
		local face = car:FindFirstChild(n .. "_RimFace") :: BasePart?
		if face and (style == own or face:GetAttribute("RimStyle") ~= style) then
			face:Destroy()
			face = nil
		end
		if wheel and style ~= own and not face then
			local f = proto:Clone()
			f.Name = n .. "_RimFace"
			f.Size = Vector3.new(radius * RIM_DEPTH, proto.Size.Y * scale, proto.Size.Z * scale)
			f:SetAttribute("Radius", nil)
			f:SetAttribute("RimStyle", style)
			f.Massless = true
			f.CanCollide, f.CanQuery, f.CanTouch = false, false, false
			f.CastShadow = false
			f.Anchored = wheel.Anchored
			f.CollisionGroup = wheel.CollisionGroup
			f.CFrame = wheel.CFrame * CFrame.new(wheel.Size.X / 2 + RIM_PROUD - f.Size.X / 2, 0, 0)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = wheel
			weld.Part1 = f
			weld.Parent = f
			f.Parent = car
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
		for _, side in { "L", "R", "RearL", "RearR" } do -- (2026-12-19: the doors are body panels of their own; rear 12-21)
			local door = car:FindFirstChild("Door" .. side)
			if door and door:IsA("MeshPart") then
				door.TextureID = body.TextureID
			end
		end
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

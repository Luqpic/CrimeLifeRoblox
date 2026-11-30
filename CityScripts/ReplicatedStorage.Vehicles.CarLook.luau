--!strict
-- A car's look and tune from its garage settings (2026-12-01): paint (the body's texture), rims (another car's
-- wheels, fitted), underglow and the upgraded tune. Used by the server on a spawned car and by the garage on its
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

-- The wheels of `rimKey`'s car on `car` (same corners, scaled to this car's wheel size). Not while driving: the
-- Chassis reads each wheel's Offset when it starts.
function CarLook.setRims(car: Model, key: string, rimKey: string)
	local donorKey = if rimKey == "Stock" or not Catalog.BY_KEY[rimKey] then key else rimKey
	local donor = template(donorKey)
	local chassis = car:FindFirstChild("Chassis") :: BasePart?
	if not (donor and chassis) then
		return
	end
	local donorChassis = donor:FindFirstChild("Chassis") :: BasePart
	local ratio = (car:GetAttribute("WheelRadius") :: number? or 1.5) / (donor:GetAttribute("WheelRadius") :: number? or 1.5)
	for _, n in CORNERS do
		local motor = chassis:FindFirstChild(n .. "_Tyre") :: Motor6D?
		local donorMotor = donorChassis:FindFirstChild(n .. "_Tyre") :: Motor6D?
		local donorWheel = donor:FindFirstChild(n .. "_Wheel") :: BasePart?
		local current = motor and motor.Part1
		if motor and donorMotor and donorWheel and current and current:GetAttribute("RimKey") ~= donorKey then
			local wheel = donorWheel:Clone()
			wheel.Size = donorWheel.Size * ratio
			wheel:SetAttribute("RimKey", donorKey)
			local offset = donorMotor:GetAttribute("Offset") :: CFrame? or CFrame.identity
			motor.C0 = CFrame.new(motor.C0.Position) * offset
			motor:SetAttribute("Offset", offset)
			wheel.CFrame = chassis.CFrame * motor.C0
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
		body.TextureID = spec.paints[paint] or (car:GetAttribute("FactoryTexture") :: string? or body.TextureID)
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

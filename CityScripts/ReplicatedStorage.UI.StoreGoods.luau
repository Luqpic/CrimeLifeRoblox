--!strict
-- What stands on the street for each thing the STORE sells (2026-12-23, "Getaway Comic"): cash packs are bundles of the
-- game's own money (HeldProps.Cash) stacked higher the more you buy, with the heist's duffel bag beside the big ones;
-- a pass shows what it is about: the RPG itself, two duffels, you at a sprint. A pass with nothing to hold up stands as a
-- big comic card with its icon. StoreController hands the result to UI.StreetStage.put. Client only.
--   local model, how = StoreGoods.make("Cash100K", { icon = "rbxassetid://...", color = Color3.new(1, 0, 0) })
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent:WaitForChild("Kit"))
local WeaponPose = require(script.Parent:WaitForChild("WeaponPose"))

local StoreGoods = {}

local INK = Color3.fromRGB(11, 10, 23)
local BUNDLE = 2.1 -- HeldProps.Cash (0.5 x 0.28 x 0.95 studs) this much bigger
local CELL = Vector3.new(0.5, 0.31, 0.95) * BUNDLE + Vector3.new(0.09, 0, 0.09) -- a bundle and the dark gap round it

type Build = (Model) -> ()

-- One bundle standing on `at` (its foot), turned `turn` radians. A thin ink slab under it draws the line between layers.
local function bundle(into: Model, at: Vector3, turn: number)
	local cash = (ReplicatedStorage:WaitForChild("HeldProps"):WaitForChild("Cash") :: Model):Clone()
	cash:ScaleTo(BUNDLE)
	for _, d in cash:GetDescendants() do
		if d:IsA("BasePart") then
			d.Color = d.Color:Lerp(INK, 0.28) -- (the lamp washes a pile's bright green out)
		end
	end
	local box, size = cash:GetBoundingBox()
	local foot = cash:GetPivot():ToObjectSpace(box * CFrame.new(0, -size.Y / 2, 0)).Position
	cash:PivotTo(CFrame.new(at + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, turn, 0) * CFrame.new(-foot))
	cash.Parent = into
	local slab = Instance.new("Part")
	slab.Name = "InkSlab"
	slab.Size = Vector3.new(size.X + 0.05, 0.05, size.Z + 0.05)
	slab.CFrame = CFrame.new(at + Vector3.new(0, 0.025, 0)) * CFrame.Angles(0, turn, 0)
	slab.Color, slab.Material = INK, Enum.Material.SmoothPlastic
	slab.Parent = into
end

-- A block of nx x ny x nz bundles, its foot's middle on `at`. `peak`: each layer loses one bundle across (a heap).
local function stack(nx: number, ny: number, nz: number, at: Vector3, peak: boolean?): Build
	return function(into)
		for y = 0, ny - 1 do
			local across = if peak then nx - y else nx
			for x = 0, across - 1 do
				for z = 0, nz - 1 do
					local crooked = math.sin(x * 12.9 + y * 78.2 + z * 37.7) * 0.05 -- the same small mess every time
					bundle(into, at + Vector3.new((x - (across - 1) / 2) * CELL.X, y * CELL.Y, (z - (nz - 1) / 2) * CELL.Z), crooked)
				end
			end
		end
	end
end

local function loose(at: Vector3, turn: number): Build
	return function(into)
		bundle(into, at, turn)
	end
end

local function duffel(at: Vector3, turn: number, size: number): Build
	return function(into)
		local bag = (ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("DuffelBag") :: Model):Clone()
		local glow = bag:FindFirstChildWhichIsA("Highlight", true)
		if glow then
			glow:Destroy() -- (the stage draws its own line)
		end
		local mesh = bag:FindFirstChildWhichIsA("SpecialMesh", true)
		if mesh then
			mesh.VertexColor = Vector3.new(1.9, 1, 0.16) -- the grey bag in its icon's orange, here only
		end
		bag:ScaleTo(size)
		-- (the mesh hangs 20 degrees askew in its box, as on a back: levelled, its bottom is 0.8 studs under the middle)
		bag:PivotTo(CFrame.new(at + Vector3.new(0, 0.8 * size, 0)) * CFrame.Angles(0, turn, 0) * CFrame.Angles(0, 0, math.rad(-20)))
		bag.Parent = into
	end
end

local CASH: { [string]: { Build } } = {
	Cash5K = { stack(2, 2, 1, Vector3.zero, true) },
	Cash25K = { stack(3, 3, 1, Vector3.zero, true), loose(Vector3.new(-0.9, 0, 2), 1.2) },
	Cash100K = { duffel(Vector3.new(0, 0, -0.5), 0.4, 1.7), stack(2, 2, 1, Vector3.new(-1.5, 0, 1.9), true), loose(Vector3.new(1.4, 0, 2.2), -0.7) },
	Cash250K = { stack(4, 3, 2, Vector3.zero), loose(Vector3.new(-1, 0, 2.9), 1.1) },
	Cash500K = { stack(4, 5, 2, Vector3.zero), loose(Vector3.new(1.2, 0, 2.9), -0.9), loose(Vector3.new(-1.3, 0, 2.7), 0.7) },
	Cash1M = { stack(4, 6, 2, Vector3.new(0, 0, -0.7)), duffel(Vector3.new(-1.6, 0, 1.9), 0.4, 1.15), duffel(Vector3.new(1.6, 0, 1.9), -0.5, 1.15) },
	DoubleCash = { stack(2, 4, 1, Vector3.new(-1.45, 0, 0)), stack(2, 4, 1, Vector3.new(1.45, 0, 0)) },
	CrewDuffelX2 = { duffel(Vector3.new(-1.35, 0, 0.3), 0.45, 1.45), duffel(Vector3.new(1.35, 0, -0.3), -0.35, 1.45) },
}

-- A comic card as tall as the crate, its picture on both sides.
local function card(icon: string, color: Color3): Model
	local model = Instance.new("Model")
	local board = Instance.new("Part")
	board.Name = "Board"
	board.Size = Vector3.new(3.2, 4, 0.06)
	board.Transparency = 1 -- (only its two faces show: the card's corners are round)
	board.CFrame = CFrame.new(0, 2, 0)
	board.Parent = model
	model.PrimaryPart = board
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Name = face.Name
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(640, 800)
		gui.LightInfluence = 0
		gui.Parent = board
		for i, spec in { { "FanFill", 40, color }, { "FanCard", 0, Color3.new(1, 1, 1) } } do
			local piece = Kit.PIECES[spec[1] :: string]
			local inset = spec[2] :: number
			local image = Instance.new("ImageLabel")
			image.Name = spec[1] :: string
			image.BackgroundTransparency = 1
			image.Position = UDim2.fromOffset(inset, inset)
			image.Size = UDim2.new(1, -inset * 2, 1, -inset * 2)
			image.Image = piece.id
			image.ImageColor3 = spec[3] :: Color3
			image.ScaleType, image.SliceCenter, image.SliceScale = Enum.ScaleType.Slice, piece.slice :: Rect, 1.75
			image.ZIndex = i
			image.Parent = gui
		end
		local art = Instance.new("ImageLabel")
		art.Name = "Art"
		art.BackgroundTransparency = 1
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromOffset(470, 470)
		art.ScaleType = Enum.ScaleType.Fit
		art.Image = icon
		art.ZIndex = 3
		art.Parent = gui
	end
	return model
end

-- The model for `key` and how UI.StreetStage.put stands it (always a new copy: the stage destroys what it is given).
function StoreGoods.make(key: string, look: { icon: string, color: Color3 }): (Model, { [string]: any })
	local parts = CASH[key]
	if parts then
		local model = Instance.new("Model")
		for _, part in parts do
			part(model)
		end
		model.WorldPivot = CFrame.new()
		return model, { pose = CFrame.Angles(0, -0.45, 0), sway = 0.16 }
	end
	if key == "RPG" then
		local entry = ReplicatedStorage.Weapons:FindFirstChild("Catalog") and ReplicatedStorage.Weapons.Catalog:FindFirstChild("RPG")
		local blaster = entry and entry:FindFirstChild("Blaster")
		if entry and blaster and blaster:IsA("Model") then
			local gun = blaster:Clone()
			WeaponPose.lay(gun, entry, true)
			gun.PrimaryPart = nil
			gun.WorldPivot = CFrame.new(gun:GetBoundingBox().Position) -- it hangs and turns by its middle, as laid
			return gun, { size = 6.2, height = 2.7, pose = CFrame.Angles(0, 0, math.rad(14)), sway = 0.3 }
		end
	elseif key == "InfiniteSprint" then
		local StreetStage = require(script.Parent:WaitForChild("StreetStage")) :: any
		local you = StreetStage.person(Players.LocalPlayer)
		if you then
			local sprint = ReplicatedStorage:WaitForChild("PlayerMovement"):WaitForChild("Animations"):WaitForChild("Sprint") :: Animation
			return you, { alive = sprint.AnimationId, pose = CFrame.Angles(0, math.rad(125), 0), drop = false, line = Color3.fromRGB(248, 243, 230), lift = 0.1 }
		end
	end
	return card(look.icon, look.color), { ink = false, sway = 0.35, size = 4.8, height = 2.55 }
end

return StoreGoods

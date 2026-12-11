-- 2026-12-11 (developer: "duplicate variants of the same street objects such as the fire hydrant, stick with the
-- original low poly designs. Apply this to all the street objects that has a second variant"): the Creator Store
-- Hydrant and TrashCan of the 2026-12-11 street props become copies of the map's own FireHydrant and BinDesign_1
-- (Map.City.Props), on the same spots and yaws, standing on the same ground. The templates in
-- ServerStorage.AtmosphereProps are swapped too, so a re-run of 2026-12-11-atmosphere-4-street-props keeps them.
-- The meters, bollards, bike racks, vending machines and bus stops have no original and stay. Run in Edit.
local Props = workspace.Map.City.Props
local Templates = game.ServerStorage.AtmosphereProps
local Street = workspace.Map.Atmosphere.StreetProps
local SWAP = { Hydrant = "FireHydrant", TrashCan = "BinDesign_1" }

local made = 0
for newName, origName in SWAP do
	local orig = Props:FindFirstChild(origName) :: MeshPart
	assert(orig, origName)
	-- the template: a Model whose pivot is the bottom centre, as the old one's (the placer sets pivots on the ground)
	local tpl = Instance.new("Model")
	tpl.Name = newName
	local mesh = orig:Clone()
	mesh:ClearAllChildren()
	mesh.Name = origName
	mesh.Anchored, mesh.CanCollide = true, true
	mesh.Parent = tpl
	tpl.PrimaryPart = mesh
	-- (after PrimaryPart: the Model's pivot is the PrimaryPart's PivotOffset, and WorldPivot set before it is lost: the
	-- first run sank every copy half its height into the pavement)
	mesh.PivotOffset = CFrame.new(0, -mesh.Size.Y / 2, 0)
	mesh.CFrame = CFrame.new(0, mesh.Size.Y / 2, 0)
	tpl:SetAttribute("Original", origName)
	local old = Templates:FindFirstChild(newName)
	if old then
		old:Destroy()
	end
	tpl.Parent = Templates
	for _, m in Street:GetChildren() do
		if m.Name == newName and not m:GetAttribute("Original") then
			local copy = tpl:Clone()
			copy:PivotTo(m:GetPivot())
			copy.Parent = Street
			m:Destroy()
			made += 1
		end
	end
end
return made

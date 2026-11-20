-- NPC faces (2026-11-20 night, developer: "all of the NPCs have the default animated faces. Can you give them all a variety
-- of different mesh faces?"; picker "Classic faces, random"). An NPC's head (Roblox's default dynamic head, which carries
-- FaceControls, or one already dressed: attribute RandomFace) is hidden, keeping its joints, hats and hitbox, and a
-- visual-only classic head (Part + Head SpecialMesh, no collision, no queries, massless) is welded on in its place with a
-- classic face decal, a random one from FACES each time an NPC appears. Player characters are never touched. The Edit
-- rigs and templates are dressed in Edit too; start() (NpcFacesRunner) dresses every NPC that enters the Workspace.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local NpcFaces = {}

-- Roblox classic faces (image ids; the catalog face in the comment), human-looking ones only.
NpcFaces.FACES = {
	144080495, -- Smile
	7074749, -- Chill
	7075412, -- Toothy Grin
	7317606, -- Good Intentioned
	209713384, -- Joyful Smile
	12145059, -- Freckles
	83017053, -- Man Face
	7075459, -- :-/
	8560915, -- Stare
	20418518, -- Err...
	31117192, -- Skeptic
	25165947, -- Squiggle Mouth
	13038247, -- ¬_¬
	7074932, -- Uh Oh
	7075130, -- Fang
	30394483, -- Braces
}

local rng = Random.new()

local function classicHead(head: BasePart): BasePart
	local classic = head:FindFirstChild("ClassicHead")
	if classic and classic:IsA("BasePart") then
		return classic
	end
	for _, child in head:GetChildren() do
		if child:IsA("FaceControls") then
			child:Destroy()
		end
	end
	head.Transparency = 1
	local part = Instance.new("Part")
	part.Name = "ClassicHead"
	part.Size = Vector3.new(2, 1, 1)
	part.Color = head.Color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = head.CFrame
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.one * head.Size.Y -- the classic head (a 2x1x1 part, the Head mesh) as tall as the hidden one
	mesh.Parent = part
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = part
	weld.Parent = part
	local decal = Instance.new("Decal")
	decal.Name = "face"
	decal.Face = Enum.NormalId.Front
	decal.Parent = part
	part.Parent = head
	head:SetAttribute("RandomFace", true)
	return part
end

-- Gives `model` a classic head with a random face; false when it is a player's character or has no default head.
function NpcFaces.dress(model: Instance, faceId: number?): boolean
	if not model:IsA("Model") or Players:GetPlayerFromCharacter(model) then
		return false
	end
	local head = model:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return false
	end
	if not head:FindFirstChildOfClass("FaceControls") and not head:GetAttribute("RandomFace") then
		return false -- a head that already has its own face (the map's prop dummies)
	end
	local decal = classicHead(head):FindFirstChild("face") :: Decal
	decal.Texture = "rbxassetid://" .. (faceId or NpcFaces.FACES[rng:NextInteger(1, #NpcFaces.FACES)])
	return true
end

function NpcFaces.start()
	Workspace.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("Humanoid") then
			task.defer(function()
				local model = descendant.Parent
				if model and model.Parent then
					NpcFaces.dress(model)
				end
			end)
		end
	end)
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("Humanoid") and descendant.Parent then
			NpcFaces.dress(descendant.Parent)
		end
	end
end

return NpcFaces

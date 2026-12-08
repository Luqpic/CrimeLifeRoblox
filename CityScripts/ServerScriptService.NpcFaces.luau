-- NPC faces (2026-11-20 night). Every NPC's head (Roblox's default dynamic head, which carries FaceControls, or one
-- already dressed: attribute RandomFace) is hidden, keeping its joints, hats and hitbox, and a visual-only classic head
-- (Part + Head SpecialMesh, no collision, no queries, massless) is welded on in its place with a classic face decal.
-- The face follows the NPC's mood (developer, after the first silly set: "more serious faces ... angry, fearful and
-- whatnot when it comes to the police and criminals ... NPCs ... neutral or happy faces but when they are in robbed
-- state, they give fearful or scared face"; picker "Reacts to the fight"):
--   fighters (a Faction attribute: gangs, police, guards): serious, angry while they have a target (EnemyAI's Aware),
--     scared when wounded (Finishers' Wounded) or below HURT_SHARE of their health;
--   civilians (tagged Witness, no Faction: cashiers, clerks, managers, news workers): calm, scared while their place is
--     robbed (NPCReactionAnimator's Scared);
--   everyone else (quest givers, the supplier): serious.
-- Each NPC draws one face per mood from POOLS each time it appears (kept on the head as Face_<mood>). Player characters
-- are never touched. The Edit rigs and templates are dressed in Edit too; start() (NpcFacesRunner) dresses every NPC that
-- enters the Workspace and follows its mood.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local NpcFaces = {}

-- Image ids. calm: Roblox classic faces (Smile, Chill, Good Intentioned, Joyful Smile, Freckles, Man Face, Stare); the
-- others: free Creator Store face decals picked by eye on a test head (transparent, classic style), 2026-11-20 night.
NpcFaces.POOLS = {
	calm = { 144080495, 7074749, 7317606, 209713384, 12145059, 83017053, 8560915 },
	serious = { 315622231, 18636752982, 75329801173437, 27457322, 868473744, 2741886140, 67505878, 13726863904 },
	angry = { 304904077, 41675658, 6733187, 873240105, 1928771830, 92923204057753, 110991019542836 },
	scared = { 308541535, 288918235, 17104347268, 100410801422239, 121602047, 186465390, 1088101607 },
}
NpcFaces.HURT_SHARE = 0.3

local MOODS = {
	fighter = { "serious", "angry", "scared" },
	civilian = { "calm", "scared" },
	other = { "serious" },
}

local rng = Random.new()
local wired = setmetatable({}, { __mode = "k" }) -- [Model] = true once its mood signals are connected

function NpcFaces.roleOf(model: Instance): string
	if model:GetAttribute("Faction") ~= nil then
		return "fighter"
	end
	if CollectionService:HasTag(model, "Witness") or CollectionService:HasTag(model, "Civilian") then
		return "civilian" -- (street civilians, Civilians.CivilianService, 2026-12-03)
	end
	return "other"
end

function NpcFaces.moodOf(model: Instance): string
	local role = NpcFaces.roleOf(model)
	if role == "civilian" then
		return if model:GetAttribute("Scared") then "scared" else "calm"
	elseif role == "fighter" then
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local hurt = humanoid ~= nil and humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth < NpcFaces.HURT_SHARE
		if hurt or model:GetAttribute("Wounded") then
			return "scared"
		end
		return if model:GetAttribute("Aware") then "angry" else "serious"
	end
	return "serious"
end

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

-- Shows the face of `model`'s current mood (a dressed NPC); false when it has none.
function NpcFaces.apply(model: Instance): boolean
	local head = model:FindFirstChild("Head")
	local classic = head and head:FindFirstChild("ClassicHead")
	local decal = classic and classic:FindFirstChild("face")
	local id = head and head:GetAttribute("Face_" .. NpcFaces.moodOf(model))
	if not (decal and decal:IsA("Decal") and typeof(id) == "number") then
		return false
	end
	decal.Texture = "rbxassetid://" .. id
	return true
end

local function wire(model: Model)
	if wired[model] then
		return
	end
	wired[model] = true
	local function refresh()
		NpcFaces.apply(model)
	end
	for _, name in { "Aware", "Wounded", "Scared" } do
		model:GetAttributeChangedSignal(name):Connect(refresh)
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.HealthChanged:Connect(refresh)
	end
end

-- Gives `model` a classic head and a face for each of its moods, shows the current one and (unless `still`, the Edit
-- pass) follows its mood from then on. False when it is a player's character or has no default head.
function NpcFaces.dress(model: Instance, still: boolean?): boolean
	if not model:IsA("Model") or Players:GetPlayerFromCharacter(model) then
		return false
	end
	local head = model:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return false
	end
	if head:GetAttribute("OwnFace") then
		return false -- a crew member's marketplace head (Crew.Faces poses it, 2026-12-08)
	end
	if not head:FindFirstChildOfClass("FaceControls") and not head:GetAttribute("RandomFace") then
		return false -- a head that already has its own face (the map's prop dummies)
	end
	classicHead(head)
	for _, mood in MOODS[NpcFaces.roleOf(model)] do
		local pool = NpcFaces.POOLS[mood]
		head:SetAttribute("Face_" .. mood, pool[rng:NextInteger(1, #pool)])
	end
	NpcFaces.apply(model)
	if not still then
		wire(model)
	end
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

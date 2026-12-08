-- NPC faces (2026-11-20 night; Roblox's own dynamic heads since 2026-12-08 late, developer: "for the animated faces of
-- heads, I prefer they use the ones under roblox, they're more expressive. Apply it to civilians, cops, criminals and
-- whatnot"). Every NPC rig and template in the place wears a Roblox dynamic head drawn from its role's list:
--   police (Faction Police: police, armed police, security), criminals (any other Faction), civilians (Witness or
--   Civilian with no head of their own: the robbery fallbacks), everyone else (the illegal supplier).
-- dress() swaps the rig's real Head through the Humanoid (ApplyDescriptionAsync, the body's own colours kept): a head
-- welded over a hidden one shows its texture white, the skin tint only reaches a real body part (Engine Trap,
-- 2026-12-08). It runs in Edit, rig by rig: the swap makes a new Head instance and takes about 0.4 s, too slow and too
-- disruptive for a live NPC whose AI holds its head. The head is marked OwnFace, so Crew.Faces (client) poses it like
-- the crew's: blinks, a frown in a fight, a wince when hit, scared when wounded or robbed. start() (NpcFacesRunner)
-- marks any other NPC's animated head the same way. Heads of their own (crew, civilians, robbery workers) and heads
-- with a face of their own (prop dummies) are left alone; player characters are never touched.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local NpcFaces = {}

-- Roblox dynamic heads (creator Roblox; asset ids), picked by thumbnail 2026-12-08 late, each checked to load with
-- FaceControls and take the skin tint. None is a crew member's (Crew_Test).
NpcFaces.HEADS = {
	-- Skeptic, Suspicious, Drill Sergeant, Secret Service, Chill McCool, Hut Hut Hike!, Daring Beard, Furious George
	police = { 14532846222, 13692956122, 113711018795336, 127362126459173, 138629924353464, 13692942131, 97709344552035,
		85263717490387 },
	-- Bad Dog, Sneaky Steve, Just Trouble, Mischievous, Troublemaker, Meanie, Evil Skeptic, Punk Face, Bandage, Slick
	-- Fang, Grr!, The Big Dog, It's Go Time!, Silver Punk Face, Bluffing
	criminal = { 97428175809716, 82338169245404, 111481431844333, 84987410068512, 76400441982455, 84930555025211,
		88871634439416, 113079082964778, 135342343158385, 14478101144, 13702615195, 99138878800007, 14525047012,
		83506696853331, 133805065130462 },
	-- Friendly Smile, Cheerful Hello, Joyful Smile, Stay Positive
	civilian = { 13692975981, 71779342356507, 12954264879, 11822739674 },
	other = { 87433619747584 }, -- Smith McCool
}

local rng = Random.new()

function NpcFaces.roleOf(model: Instance): string
	local faction = model:GetAttribute("Faction")
	if faction == "Police" then
		return "police"
	elseif faction ~= nil then
		return "criminal"
	elseif CollectionService:HasTag(model, "Witness") or CollectionService:HasTag(model, "Civilian") then
		return "civilian"
	end
	return "other"
end

-- An NPC (not a player) whose head is Roblox's default animated head, not one of its own yet.
local function defaultHead(model: Instance): BasePart?
	if not model:IsA("Model") or Players:GetPlayerFromCharacter(model) then
		return nil
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") and head:FindFirstChildOfClass("FaceControls") and not head:GetAttribute("OwnFace") then
		return head
	end
	return nil
end

-- Edit: swaps `model`'s head for a Roblox head of its role (`id` to choose one), keeping its clothes, accessories and
-- colours. Yields. False when it is a player's character, has a head of its own, or has no animated head.
function NpcFaces.dress(model: Instance, id: number?): boolean
	local head = defaultHead(model)
	local humanoid = head and model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end
	local pool = NpcFaces.HEADS[NpcFaces.roleOf(model)]
	local d = humanoid:GetAppliedDescription()
	d.Head = id or pool[rng:NextInteger(1, #pool)]
	-- the colours the body shows now (a rig's stored description can hold stale ones: the grey arms, 2026-12-08)
	for prop, part in { HeadColor = "Head", TorsoColor = "UpperTorso", LeftArmColor = "LeftUpperArm",
		RightArmColor = "RightUpperArm", LeftLegColor = "LeftUpperLeg", RightLegColor = "RightUpperLeg" } do
		local p = model:FindFirstChild(part)
		if p and p:IsA("BasePart") then
			(d :: any)[prop] = p.Color
		end
	end
	if not pcall(humanoid.ApplyDescriptionAsync, humanoid, d) then
		return false
	end
	local new = model:FindFirstChild("Head")
	if not (new and new:FindFirstChildOfClass("FaceControls")) then
		return false
	end
	new:SetAttribute("OwnFace", true)
	return true
end

-- Run time: an NPC that still has the default animated head gets its face posed too (Crew.Faces).
function NpcFaces.start()
	local function mark(model: Instance?)
		local head = model and defaultHead(model)
		if head then
			head:SetAttribute("OwnFace", true)
		end
	end
	Workspace.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("Humanoid") then
			task.defer(mark, descendant.Parent)
		end
	end)
	for _, descendant in Workspace:GetDescendants() do
		if descendant:IsA("Humanoid") then
			mark(descendant.Parent)
		end
	end
end

return NpcFaces

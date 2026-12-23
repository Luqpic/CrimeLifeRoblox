-- NPC faces (2026-11-20 night; Roblox dynamic heads since 2026-12-08 late): every NPC rig and template wears a Roblox
-- dynamic head of its role (its real Head, so the skin tint shows), marked OwnFace for Crew.Faces; a head of its own and
-- a head with its own face are left alone.
return function(t)
	local CollectionService = game:GetService("CollectionService")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local ServerScriptService = game:GetService("ServerScriptService")
	local Workspace = game:GetService("Workspace")
	local NpcFaces = require(ServerScriptService.NpcFaces)
	local expect = t.expect

	local function npc(dynamic: boolean): (Model, BasePart)
		local model = Instance.new("Model")
		local head = Instance.new("Part")
		head.Name = "Head"
		head.Parent = model
		if dynamic then
			Instance.new("FaceControls").Parent = head
		end
		Instance.new("Humanoid").Parent = model
		return model, head
	end

	t.test("each role has its own list: police, criminals, civilians, everyone else; none a crew head", function()
		local cases = {
			police = function(m: Model) m:SetAttribute("Faction", "Police") end,
			criminal = function(m: Model) m:SetAttribute("Faction", "Criminal") end,
			civilian = function(m: Model) CollectionService:AddTag(m, "Witness") end,
			other = function(_m: Model) end,
		}
		for role, setup in cases do
			local model = npc(true)
			setup(model)
			expect.equal(NpcFaces.roleOf(model), role)
			model:Destroy()
		end
		local crew = {}
		for _, look in require(game:GetService("ServerScriptService").Crew.Looks) do
			if look.head then
				crew[look.head] = true
			end
		end
		for _, ids in NpcFaces.HEADS do
			expect.truthy(#ids > 0)
			for _, id in ids do
				expect.falsy(crew[id])
			end
		end
	end)

	t.test("a head of its own and a head with its own face are left alone", function()
		local own, head = npc(true)
		head:SetAttribute("OwnFace", true)
		expect.falsy(NpcFaces.dress(own))
		local prop = npc(false)
		expect.falsy(NpcFaces.dress(prop))
		own:Destroy()
		prop:Destroy()
	end)

	t.test("every NPC rig in the world wears its own animated head, tinted like its arms (no grey arms)", function()
		local bad = {}
		for _, humanoid in Workspace:GetDescendants() do
			local model = humanoid.Parent
			if humanoid:IsA("Humanoid") and model and model:GetAttribute("Faction") ~= "Crew"
				and not game:GetService("Players"):GetPlayerFromCharacter(model) then
				local head = model:FindFirstChild("Head")
				local arm = model:FindFirstChild("RightUpperArm")
				if head and head:IsA("BasePart") and head:FindFirstChildOfClass("FaceControls") then
					local skin = arm and arm:IsA("BasePart") and arm.Color
					if not head:GetAttribute("OwnFace") or head:FindFirstChild("ClassicHead")
						or (skin and (skin.R - head.Color.R) ^ 2 + (skin.G - head.Color.G) ^ 2 > 0.002) then
						table.insert(bad, model:GetFullName())
					end
				end
			end
		end
		expect.equal(table.concat(bad, ", "), "")
	end)
end

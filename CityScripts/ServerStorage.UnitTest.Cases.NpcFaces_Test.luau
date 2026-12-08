-- NPC faces (2026-11-20 night): a default dynamic head is hidden under a welded classic head; the face follows the
-- mood (fighters serious / angry / scared, civilians calm / scared); a head with its own face is left alone.
return function(t)
	local CollectionService = game:GetService("CollectionService")
	local ServerScriptService = game:GetService("ServerScriptService")
	local NpcFaces = require(ServerScriptService.NpcFaces)
	local expect = t.expect

	local made = {}
	local function npc(dynamic: boolean): (Model, BasePart, Humanoid)
		local model = Instance.new("Model")
		local head = Instance.new("Part")
		head.Name = "Head"
		head.Size = Vector3.new(1.16, 1.18, 1.16)
		head.Anchored = true
		head.Position = Vector3.new(0, 6000, 0)
		head.Parent = model
		if dynamic then
			Instance.new("FaceControls").Parent = head
		end
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
		table.insert(made, model)
		return model, head, humanoid
	end
	local function faceOf(head: BasePart): number?
		local decal = head:FindFirstChild("ClassicHead") and head.ClassicHead:FindFirstChild("face") :: Decal
		return decal and tonumber(decal.Texture:match("%d+"))
	end

	local ok, err = pcall(function()
		t.test("a crew member's marketplace head (OwnFace, 2026-12-08) is left alone", function()
			local model, head = npc(true)
			head:SetAttribute("OwnFace", true)
			expect.falsy(NpcFaces.dress(model, true))
			expect.equal(head.Transparency, 0)
			expect.truthy(head:FindFirstChildOfClass("FaceControls") ~= nil and head:FindFirstChild("ClassicHead") == nil)
		end)

		t.test("a default head is hidden under a classic head (no collision, no queries)", function()
			local model, head = npc(true)
			expect.truthy(NpcFaces.dress(model, true))
			expect.equal(head.Transparency, 1)
			expect.equal(head:FindFirstChildOfClass("FaceControls"), nil)
			local classic = head:FindFirstChild("ClassicHead") :: BasePart
			expect.truthy(classic ~= nil and not classic.CanCollide and not classic.CanQuery and classic.Massless)
			expect.truthy(NpcFaces.dress(model, true)) -- dressed again (a respawned copy): the same classic head
			expect.equal(#head:GetChildren(), 1)
		end)

		t.test("a fighter is serious, angry with a target, scared when hurt", function()
			local model, head, humanoid = npc(true)
			model:SetAttribute("Faction", "Criminal")
			NpcFaces.dress(model, true)
			expect.truthy(table.find(NpcFaces.POOLS.serious, faceOf(head)) ~= nil)
			model:SetAttribute("Aware", true)
			NpcFaces.apply(model)
			expect.truthy(table.find(NpcFaces.POOLS.angry, faceOf(head)) ~= nil)
			humanoid.Health = humanoid.MaxHealth * 0.2
			NpcFaces.apply(model)
			expect.truthy(table.find(NpcFaces.POOLS.scared, faceOf(head)) ~= nil)
		end)

		t.test("a civilian is calm, scared while robbed", function()
			local model, head = npc(true)
			CollectionService:AddTag(model, "Witness")
			NpcFaces.dress(model, true)
			expect.truthy(table.find(NpcFaces.POOLS.calm, faceOf(head)) ~= nil)
			model:SetAttribute("Scared", true)
			NpcFaces.apply(model)
			expect.truthy(table.find(NpcFaces.POOLS.scared, faceOf(head)) ~= nil)
		end)

		t.test("a head with its own face is left alone", function()
			local model, head = npc(false)
			expect.falsy(NpcFaces.dress(model, true))
			expect.equal(head:FindFirstChild("ClassicHead"), nil)
		end)
	end)
	for _, model in made do
		model:Destroy()
	end
	if not ok then
		error(err, 0)
	end
end

-- NPC faces (2026-11-20 night): a default dynamic head is hidden under a welded classic head with a face from the pool;
-- a head with its own face is left alone.
return function(t)
	local ServerScriptService = game:GetService("ServerScriptService")
	local NpcFaces = require(ServerScriptService.NpcFaces)
	local expect = t.expect

	local made = {}
	local function npc(dynamic: boolean): (Model, BasePart)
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
		Instance.new("Humanoid").Parent = model
		table.insert(made, model)
		return model, head
	end

	local ok, err = pcall(function()
		t.test("a default head is hidden under a classic head with a face from the pool", function()
			local model, head = npc(true)
			expect.truthy(NpcFaces.dress(model))
			expect.equal(head.Transparency, 1)
			expect.equal(head:FindFirstChildOfClass("FaceControls"), nil)
			local classic = head:FindFirstChild("ClassicHead") :: BasePart
			expect.truthy(classic ~= nil and not classic.CanCollide and not classic.CanQuery and classic.Massless)
			local id = tonumber((classic:FindFirstChild("face") :: Decal).Texture:match("%d+"))
			expect.truthy(table.find(NpcFaces.FACES, id) ~= nil)
			-- dressed again (a respawned copy): a new face on the same classic head
			expect.truthy(NpcFaces.dress(model, NpcFaces.FACES[1]))
			expect.equal(#head:GetChildren(), 1)
		end)

		t.test("a head with its own face is left alone", function()
			local model, head = npc(false)
			expect.falsy(NpcFaces.dress(model))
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

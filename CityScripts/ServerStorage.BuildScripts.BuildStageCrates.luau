--!strict
-- Re-runnable Edit build of ReplicatedStorage.Gacha.StageCrateStandard and StageCratePremium, the crates on the crate
-- screen's street (2026-12-24; Sculta + Blender sources in Art/Props/Crates, uploaded with Art/Props/upload_props.py, ids
-- in Art/Props/ids.json). Front = +Z, the pivot on the ground under the middle.
--   require(game.ServerStorage.BuildScripts.BuildStageCrates)()            both
--   require(game.ServerStorage.BuildScripts.BuildStageCrates)("Standard")  one
local IDS = { Standard = 102553953750024, Premium = 115330349017063 }
local INK = Color3.fromRGB(11, 10, 23)

return function(only: string?)
	local home = game:GetService("ReplicatedStorage"):FindFirstChild("Gacha") :: Instance
	for name, id in IDS do
		if id == 0 or (only and only ~= name) then
			continue
		end
		local got = game:GetService("InsertService"):LoadAsset(id)
		local m = Instance.new("Model")
		m.Name = "StageCrate" .. name
		local parts: { [string]: MeshPart } = {}
		for _, key in { "Body", "Lid", "BodyInk", "LidInk" } do
			local p = got:FindFirstChild(key, true) :: MeshPart
			assert(p and p:IsA("MeshPart"), `{name}: no {key} in the model`)
			local ink = string.find(key, "Ink") ~= nil
			p.Material, p.Color = Enum.Material.SmoothPlastic, if ink then INK else Color3.new(1, 1, 1)
			p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, true
			p.Anchored, p.CastShadow = not ink, not ink
			p:SetAttribute("OnLid", if key == "LidInk" then true else nil)
			parts[key] = p
			p.Parent = m
		end
		for ink, root in { BodyInk = "Body", LidInk = "Lid" } do
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = parts[root], parts[ink]
			w.Parent = parts[ink]
		end
		local body = parts.Body
		m.PrimaryPart = body
		body.PivotOffset = body.CFrame:ToObjectSpace(CFrame.new(body.Position.X, 0, body.Position.Z) * CFrame.Angles(0, math.pi, 0))
		m:PivotTo(CFrame.identity)
		local old = home:FindFirstChild(m.Name)
		if old then
			old:Destroy()
		end
		m.Parent = home
		got:Destroy()
	end
end

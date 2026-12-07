-- Hand props (2026-12-08, ReplicatedStorage.HeldProps): every prop has a model and a grip, attach welds the whole model
-- into the hand (the crew's first props lost every part but the main one) and touches nothing, clear takes it away.
return function(t)
	local expect = t.expect
	local module = game:GetService("ReplicatedStorage").HeldProps
	local HeldProps = require(module)

	local function rig()
		local model = Instance.new("Model")
		for _, name in { "RightHand", "LeftHand" } do
			local hand = Instance.new("Part")
			hand.Name = name
			hand.Anchored = true
			hand.CFrame = CFrame.new(if name == "RightHand" then 2 else -2, 50, 0)
			hand.Parent = model
		end
		model.Parent = workspace
		return model
	end

	t.test("every grip has a model with a main part", function()
		for name in HeldProps.GRIPS do
			local template = module:FindFirstChild(name)
			expect.truthy(template and template:IsA("Model") and template.PrimaryPart)
		end
	end)

	t.test("attach welds every part to the hand at the grip, touching nothing; clear removes it", function()
		local model = rig()
		for name, spec in HeldProps.GRIPS do
			local prop = HeldProps.attach(model, name) :: Model
			expect.truthy(prop)
			local main = prop.PrimaryPart :: BasePart
			local joint = main:FindFirstChild(name) :: Weld
			expect.equal(joint.Part0, model[spec.part])
			local hand = model[spec.part] :: BasePart
			expect.truthy((prop:GetPivot().Position - (hand.CFrame * spec.grip).Position).Magnitude < 0.01)
			for _, p in prop:GetDescendants() do
				if p:IsA("BasePart") then
					expect.equal(p.Anchored, false)
					expect.equal(p.CanCollide or p.CanQuery or p.CanTouch, false)
					if p ~= main then
						local weld = p:FindFirstChildOfClass("WeldConstraint")
						expect.truthy(weld and weld.Part0 == main)
					end
				end
			end
			HeldProps.clear(model)
			expect.equal(model:FindFirstChild(name), nil)
		end
		model:Destroy()
	end)

	t.test("attach gives nil for an unknown prop or a missing hand", function()
		local model = rig()
		expect.equal(HeldProps.attach(model, "Bazooka"), nil)
		model.LeftHand:Destroy()
		expect.equal(HeldProps.attach(model, "Flashlight"), nil)
		model:Destroy()
	end)
end

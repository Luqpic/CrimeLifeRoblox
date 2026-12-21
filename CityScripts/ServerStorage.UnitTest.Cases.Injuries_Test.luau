-- Realistic injuries (2026-12-17): ServerScriptService.Enemy.Scripts.Injuries and ReplicatedStorage.Combat.Gore.
-- Bodies are copies of the Thug's Edit rig (R15, AnimationConstraint + BallSocket joints), held up by an anchored root.
return function(t)
	local CollectionService = game:GetService("CollectionService")
	local ServerStorage = game:GetService("ServerStorage")
	local Injuries = require(game:GetService("ServerScriptService").Enemy.Scripts.Injuries)
	local Gore = require(game:GetService("ReplicatedStorage").Combat.Gore)
	local expect = t.expect
	local weapons = ServerStorage.Weapons

	local n = 0
	local function body(faction: string?): (Model, Humanoid)
		-- (EnemySpawner moves the spawner's rig to ServerStorage.EnemyTemplates at run time)
		local templates = ServerStorage:FindFirstChild("EnemyTemplates")
		local template = (templates and templates:FindFirstChild("Thug") or workspace.EnemySpawns.ThugSpawner:FindFirstChild("Thug")) :: Model
		local model = template:Clone()
		for _, d in model:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Tool") then
				d:Destroy()
			end
		end
		n += 1
		model:PivotTo(CFrame.new(n * 12, 6000, 0))
		;(model:FindFirstChild("HumanoidRootPart") :: BasePart).Anchored = true
		model:SetAttribute("Faction", faction)
		local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		humanoid.BreakJointsOnDeath = false
		model.Parent = workspace
		return model, humanoid
	end
	local function shoot(humanoid: Humanoid, partName: string, damage: number, weapon: Instance?)
		local part = (humanoid.Parent :: Model):FindFirstChild(partName) :: BasePart
		local from = part.Position + part.CFrame.LookVector * 8
		Injuries.hit(humanoid, from, part.Position, part, damage, weapon, nil)
	end
	-- a blow at `offset` (in the part's own space) from `distance` studs in front of the part
	local function hitAt(humanoid: Humanoid, partName: string, offset: Vector3, damage: number, weapon: Instance?, distance: number?)
		local part = (humanoid.Parent :: Model):FindFirstChild(partName) :: BasePart
		local at = part.CFrame:PointToWorldSpace(offset)
		local from = at + part.CFrame.LookVector * (distance or 8)
		Injuries.hit(humanoid, from, at, part, damage, weapon, nil)
	end
	local function joined(model: Model, childName: string, jointName: string): boolean
		return (model:FindFirstChild(childName) :: BasePart):FindFirstChild(jointName) ~= nil
	end
	local function count(model: Model, tag: string): number
		local c = 0
		for _, d in model:GetDescendants() do
			if CollectionService:HasTag(d, tag) then
				c += 1
			end
		end
		return c
	end

	t.test("Gore: the nearest joint: a hand at the wrist, a forearm at the elbow, a foot at the ankle, the head at the neck", function()
		expect.equal(Gore.CUT_JOINT.LeftHand, "LeftWrist")
		expect.equal(Gore.CUT_JOINT.LeftLowerArm, "LeftElbow")
		expect.equal(Gore.CUT_JOINT.RightFoot, "RightAnkle")
		expect.equal(Gore.CUT_JOINT.RightLowerLeg, "RightKnee")
		expect.equal(Gore.CUT_JOINT.RightUpperArm, "RightShoulder")
		expect.equal(Gore.CUT_JOINT.Head, "Neck")
		expect.equal(Gore.CUT_JOINT.UpperTorso, nil)
		expect.equal(Gore.LIMB.LeftFoot, "LeftLeg")
	end)

	t.test("a hand cut at the wrist leaves the forearm on; thrown off along the blow", function()
		local model, humanoid = body("Criminal")
		humanoid.Health = 0
		task.wait()
		shoot(humanoid, "LeftHand", 60, weapons:FindFirstChild("Fire Axe"))
		local hand = model:FindFirstChild("LeftHand") :: BasePart
		expect.falsy(hand:FindFirstChild("LeftWrist"))
		expect.truthy((model:FindFirstChild("LeftLowerArm") :: BasePart):FindFirstChild("LeftElbow"))
		expect.truthy(hand.AssemblyLinearVelocity.Magnitude > 15)
		model:Destroy()
	end)

	t.test("decapitation: an axe's killing blow takes the head; a living head never comes off", function()
		local model, humanoid = body("Criminal")
		local s = nil
		for _ = 1, 4 do
			shoot(humanoid, "Head", 60, weapons:FindFirstChild("Fire Axe"))
		end
		expect.truthy((model:FindFirstChild("Head") :: BasePart):FindFirstChild("Neck")) -- alive: hurt, never off
		humanoid.Health = 0
		task.wait()
		task.wait(0.35) -- (past the cut gap)
		shoot(humanoid, "Head", 60, weapons:FindFirstChild("Fire Axe"))
		expect.falsy((model:FindFirstChild("Head") :: BasePart):FindFirstChild("Neck"))
		expect.equal(model:GetAttribute("LostHead"), true)
		expect.equal(count(model, Gore.STUMP_TAG), 2)
		model:Destroy()
	end)

	t.test("concentrated gunfire: a fifth of its health on one limb within 0.8 s rolls the cut, once a burst", function()
		local keep = Injuries.BURST_CHANCE
		Injuries.BURST_CHANCE = 1
		local model, humanoid = body("Criminal")
		shoot(humanoid, "LeftUpperArm", 10, weapons:FindFirstChild("AK47"))
		local upper = model:FindFirstChild("LeftUpperArm") :: BasePart
		expect.truthy(upper:FindFirstChild("LeftShoulder")) -- 10 of 100: not yet
		shoot(humanoid, "LeftUpperArm", 10, weapons:FindFirstChild("AK47"))
		expect.falsy(upper:FindFirstChild("LeftShoulder")) -- 20: cut
		Injuries.BURST_CHANCE = 0
		local model2, humanoid2 = body("Criminal")
		for _ = 1, 6 do
			shoot(humanoid2, "RightUpperLeg", 10, weapons:FindFirstChild("AK47"))
		end
		expect.truthy((model2:FindFirstChild("RightUpperLeg") :: BasePart):FindFirstChild("RightHip"))
		Injuries.BURST_CHANCE = keep
		model:Destroy()
		model2:Destroy()
	end)

	t.test("bruises: a bat's hit bruises the skin (tag Bruise, not Gore); a car bruises the side it hit", function()
		local model, humanoid = body("Criminal")
		shoot(humanoid, "UpperTorso", 40, weapons:FindFirstChild("Baseball Bat"))
		expect.equal(count(model, Gore.BRUISE_TAG), 1)
		expect.equal(count(model, Gore.TAG), 0)
		local model2, humanoid2 = body("Criminal")
		local root = model2:FindFirstChild("HumanoidRootPart") :: BasePart
		Injuries.bump(humanoid2, -root.CFrame.RightVector, 30, nil) -- (a car from the right, driving left)
		expect.equal(count(model2, Gore.BRUISE_TAG), 3)
		for _, d in model2:GetDescendants() do
			if CollectionService:HasTag(d, Gore.BRUISE_TAG) then
				-- on the right side of the body
				expect.truthy(root.CFrame:PointToObjectSpace((d :: BasePart).Position).X > 0)
			end
		end
		model:Destroy()
		model2:Destroy()
	end)

	t.test("a shot leaves one wound where it went in, facing out; a shotgun blast up to SHOTGUN_WOUNDS", function()
		local model, humanoid = body("Criminal")
		shoot(humanoid, "UpperTorso", 10, weapons:FindFirstChild("AK47"))
		expect.equal(count(model, Gore.TAG) >= 1, true)
		-- (on the body part since 2026-12-18, never a hat's or a hoodie's box)
		local wound = model:FindFirstChild("Wound", true) :: BasePart
		expect.truthy(wound)
		local torso = model:FindFirstChild("UpperTorso") :: BasePart
		-- on the skin, facing the shooter (the torso's front)
		expect.truthy(wound.CFrame.LookVector:Dot(torso.CFrame.LookVector) > 0.7)
		expect.truthy((wound.Position - torso.Position).Magnitude < 1.2)
		local model2, humanoid2 = body("Criminal")
		for _ = 1, 8 do
			shoot(humanoid2, "UpperTorso", 15, weapons:FindFirstChild("Pump Action"))
		end
		local wounds = 0
		for _, d in model2:GetDescendants() do
			if d.Name == "Wound" then
				wounds += 1
			end
		end
		expect.equal(wounds, 3)
		model:Destroy()
		model2:Destroy()
	end)

	t.test("wounds lie ON the body (2026-12-18): flush on the hit face of the body part, inside its edges, none on a hat", function()
		local model, humanoid = body("Criminal")
		local torso = model:FindFirstChild("UpperTorso") :: BasePart
		local head = model:FindFirstChild("Head") :: BasePart
		-- a hat (a big Box-collision handle round the head, as the civilians' hair and backpacks are)
		local hat = Instance.new("Accessory")
		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Size = Vector3.new(2.5, 2.5, 2.5)
		handle.CFrame = head.CFrame
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = handle, head
		weld.Parent = handle
		handle.Parent = hat
		hat.Parent = model
		local function marks(part: Instance): { BasePart }
			local list = {}
			for _, d in part:GetDescendants() do
				if d:IsA("BasePart") and d.Name == "Wound" then
					table.insert(list, d)
				end
			end
			return list
		end
		-- a shot near the torso's top corner: the mark is pulled inside the face, flush on it
		hitAt(humanoid, "UpperTorso", Vector3.new(torso.Size.X / 2 - 0.02, torso.Size.Y / 2 - 0.02, -torso.Size.Z / 2), 10, weapons:FindFirstChild("AK47"))
		local list = marks(torso)
		expect.equal(#list, 1)
		local w = list[1]
		local here = torso.CFrame:PointToObjectSpace(w.Position)
		expect.near(here.Z, -torso.Size.Z / 2 - 0.012, 0.01) -- flush on the front
		expect.truthy(math.abs(here.X) + w.Size.X / 2 <= torso.Size.X / 2 + 0.01)
		expect.truthy(math.abs(here.Y) + w.Size.Y / 2 <= torso.Size.Y / 2 + 0.01)
		expect.truthy(w.CFrame.LookVector:Dot(torso.CFrame.LookVector) > 0.99) -- facing out of that face
		-- a shot to the hatted head: on the head, nothing on the hat
		task.wait(0.2)
		shoot(humanoid, "Head", 5, weapons:FindFirstChild("AK47"))
		expect.equal(#marks(head), 1)
		expect.equal(#marks(hat), 0)
		Injuries.heal(model)
		expect.equal(#marks(torso) + #marks(head), 0)
		model:Destroy()
	end)

	t.test("an exploding car (2026-12-18): a body it killed loses both arms, both legs and the head; a living one keeps them", function()
		local model, humanoid = body("Police")
		local centre = (model:FindFirstChild("LowerTorso") :: BasePart).Position + Vector3.new(3, -1, 0)
		expect.equal(Injuries.blowApart(humanoid, centre), 0) -- alive: nothing
		humanoid.Health = 0
		task.wait()
		expect.equal(Injuries.blowApart(humanoid, centre), 5)
		for _, lost in { "LostHead", "LostLeftArm", "LostRightArm", "LostLeftLeg", "LostRightLeg" } do
			expect.equal(model:GetAttribute(lost), true)
		end
		-- each piece thrown away from the blast
		local head = model:FindFirstChild("Head") :: BasePart
		expect.truthy(head.AssemblyLinearVelocity.Magnitude > 20)
		expect.equal(Injuries.blowApart(humanoid, centre), 0) -- nothing left to cut
		model:Destroy()
	end)

	t.test("a corpse is left alone (2026-12-19): past KILL_GRACE no wound, bruise or cut; the killing blow still counts", function()
		local model, humanoid = body("Criminal")
		humanoid.Health = 0
		-- dead a second ago (RagdollController stamps DiedAt with the Corpse tag)
		model:SetAttribute("DiedAt", workspace:GetServerTimeNow() - 1)
		local centre = (model:FindFirstChild("LowerTorso") :: BasePart).Position + Vector3.new(3, -1, 0)
		shoot(humanoid, "UpperTorso", 30, weapons:FindFirstChild("AK47"))
		hitAt(humanoid, "UpperTorso", Vector3.new(0, 0.8, 0), 60, weapons:FindFirstChild("Machete") or weapons:FindFirstChild("Knife"))
		Injuries.blast(humanoid, centre, 12, 80, nil)
		Injuries.bump(humanoid, Vector3.xAxis, 40, nil)
		Injuries.finish(humanoid, weapons:FindFirstChild("Machete"), nil, "Finish")
		expect.equal(Injuries.blowApart(humanoid, centre), 0)
		expect.equal(count(model, "Gore") + count(model, "Bruise") + count(model, Gore.SEVERED_TAG), 0)
		expect.equal(model:GetAttribute("LimbLost"), nil)
		-- inside the grace (the killing blow, a car's blast on the riders it killed): it still comes apart
		model:SetAttribute("DiedAt", workspace:GetServerTimeNow())
		expect.equal(Injuries.blowApart(humanoid, centre), 5)
		model:Destroy()
	end)

	t.test("a hurt leg limps: every walk speed written comes out slower", function()
		local keep = Injuries.BURST_CHANCE
		Injuries.BURST_CHANCE = 0 -- (three rounds on one leg are a burst: kept on here)
		local model, humanoid = body("Criminal")
		for _ = 1, 3 do
			shoot(humanoid, "LeftUpperLeg", 10, weapons:FindFirstChild("AK47"))
		end
		Injuries.BURST_CHANCE = keep
		expect.near(model:GetAttribute("HurtLeftLeg") :: number, 0.48, 0.01)
		humanoid.WalkSpeed = 16
		task.wait()
		expect.near(humanoid.WalkSpeed, 16 * (1 - 0.55 * 0.48), 0.05) -- 11.78
		model:Destroy()
	end)

	t.test("a hurt arm spoils the aim (AimPenalty)", function()
		local model, humanoid = body("Criminal")
		shoot(humanoid, "RightLowerArm", 20, weapons:FindFirstChild("AK47"))
		expect.near(model:GetAttribute("AimPenalty") :: number, 1.64, 0.01) -- 1 + 2 x 0.32
		model:Destroy()
	end)

	t.test("a machete takes a living arm off once it is hurt enough: cut at the elbow, two caps, LimbLost; the off arm keeps the gun", function()
		local model, humanoid = body("Criminal")
		local machete = weapons:FindFirstChild("Machete")
		shoot(humanoid, "LeftLowerArm", 35, machete)
		local lower = model:FindFirstChild("LeftLowerArm") :: BasePart
		expect.truthy(lower:FindFirstChild("LeftElbow")) -- one chop: hurt 0.56, not yet
		shoot(humanoid, "LeftLowerArm", 35, machete)
		expect.falsy(lower:FindFirstChild("LeftElbow"))
		expect.falsy(lower:FindFirstChild("LeftElbowBallSocket"))
		expect.truthy(CollectionService:HasTag(lower, Gore.SEVERED_TAG))
		expect.truthy(CollectionService:HasTag(model:FindFirstChild("LeftHand") :: Instance, Gore.SEVERED_TAG))
		expect.equal(lower:GetAttribute("CutFrom"), "LeftUpperArm")
		expect.equal(lower.CanQuery, false)
		expect.equal(count(model, Gore.STUMP_TAG), 2)
		expect.equal(model:GetAttribute("LimbLost"), true)
		expect.equal(model:GetAttribute("LostLeftArm"), true)
		expect.equal(model:GetAttribute("Disarmed"), nil) -- (only the gun hand's loss drops the gun)
		task.wait(0.5)
		-- the forearm fell away from the upper arm
		expect.truthy((lower.Position - (model:FindFirstChild("LeftUpperArm") :: BasePart).Position).Magnitude > 1.5)
		model:Destroy()
	end)

	t.test("the gun hand cut off: disarmed, and the arm-loss clip plays (then the maimed run)", function()
		local model, humanoid = body("Criminal")
		local axe = weapons:FindFirstChild("Fire Axe")
		shoot(humanoid, "RightLowerArm", 60, axe)
		expect.equal(model:GetAttribute("LostRightArm"), true)
		expect.equal(model:GetAttribute("Disarmed"), true)
		local s = Injuries._state(model)
		local loss = s and s.tracks.ArmLossR
		expect.truthy(loss and loss.IsPlaying)
		expect.truthy(s and s.tracks.MaimedRunR)
		model:Destroy()
	end)

	t.test("crawlClip: no legs drags by the arms, no arms worms, else the plain crawl", function()
		local model = Instance.new("Model")
		expect.equal(Injuries._crawlClip(model, nil), nil)
		model:SetAttribute("LostLeftLeg", true)
		expect.equal(Injuries._crawlClip(model, nil), nil)
		model:SetAttribute("BrokenRightLeg", true)
		expect.equal(Injuries._crawlClip(model, nil), "DragCrawl")
		model:SetAttribute("LostLeftArm", true)
		model:SetAttribute("LostRightArm", true)
		expect.equal(Injuries._crawlClip(model, nil), "ArmlessWorm")
	end)

	t.test("an axe's killing blow takes the leg it hit; a dead body is cut once only", function()
		local model, humanoid = body("Criminal")
		humanoid.Health = 0
		task.wait()
		shoot(humanoid, "RightUpperLeg", 60, weapons:FindFirstChild("Fire Axe"))
		local upper = model:FindFirstChild("RightUpperLeg") :: BasePart
		expect.falsy(upper:FindFirstChild("RightHip"))
		expect.equal(count(model, Gore.STUMP_TAG), 2)
		shoot(humanoid, "RightLowerLeg", 60, weapons:FindFirstChild("Fire Axe"))
		expect.equal(count(model, Gore.STUMP_TAG), 2) -- (the knee's parent is off already)
		model:Destroy()
	end)

	t.test("a bat breaks the bone: the elbow lets go, the gun arm drops the gun", function()
		local model, humanoid = body("Criminal")
		shoot(humanoid, "RightLowerArm", 40, weapons:FindFirstChild("Baseball Bat"))
		local elbow = (model:FindFirstChild("RightLowerArm") :: BasePart):FindFirstChild("RightElbow") :: AnimationConstraint
		expect.equal(elbow.Enabled, false)
		expect.equal(model:GetAttribute("BrokenRightArm"), true)
		expect.equal(model:GetAttribute("Disarmed"), true)
		model:Destroy()
	end)

	t.test("a crew member never loses a limb alive and is never disarmed", function()
		local model, humanoid = body("Crew")
		for _ = 1, 4 do
			shoot(humanoid, "LeftLowerArm", 35, weapons:FindFirstChild("Machete"))
		end
		expect.truthy((model:FindFirstChild("LeftLowerArm") :: BasePart):FindFirstChild("LeftElbow"))
		shoot(humanoid, "RightLowerArm", 40, weapons:FindFirstChild("Baseball Bat"))
		expect.equal(model:GetAttribute("Disarmed"), nil)
		model:Destroy()
	end)

	-- 2026-12-17 later (picker "Generous": "the limbs doesn't come off easily, teh decapitation is quite rare")
	t.test("a torso blow cuts at the nearest joint: high in the middle the neck, high at the side a shoulder, low the shoulder or hip on that side", function()
		local model = body("Criminal")
		local upper = model:FindFirstChild("UpperTorso") :: BasePart
		local lower = model:FindFirstChild("LowerTorso") :: BasePart
		local function at(part: BasePart, x: number, y: number): Vector3
			return part.CFrame:PointToWorldSpace(Vector3.new(x * part.Size.X / 2, y * part.Size.Y / 2, -part.Size.Z / 2))
		end
		expect.equal(Injuries.cutJoint(model, upper, at(upper, 0, 0.8)), "Neck")
		expect.equal(Injuries.cutJoint(model, upper, at(upper, -0.9, 0.7)), "LeftShoulder")
		expect.equal(Injuries.cutJoint(model, upper, at(upper, 0.3, -0.6)), "RightShoulder")
		expect.equal(Injuries.cutJoint(model, lower, at(lower, -0.5, 0)), "LeftHip")
		expect.equal(Injuries.cutJoint(model, model:FindFirstChild("LeftHand") :: BasePart, (model:FindFirstChild("LeftHand") :: BasePart).Position), "LeftWrist")
		Injuries.sever(model, "Neck")
		expect.equal(Injuries.cutJoint(model, upper, at(upper, 0, 0.8)) ~= "Neck", true) -- (gone: the nearer shoulder)
		model:Destroy()
	end)

	t.test("a machete: two chops on the chest's side take that arm off alive; a killing chop high on the chest takes the head", function()
		local machete = weapons:FindFirstChild("Machete")
		local model, humanoid = body("Criminal")
		hitAt(humanoid, "UpperTorso", Vector3.new(-0.7, -0.3, -0.5), 35, machete)
		expect.truthy(joined(model, "LeftUpperArm", "LeftShoulder")) -- one chop: not yet
		task.wait(0.35) -- (past the cut gap)
		hitAt(humanoid, "UpperTorso", Vector3.new(-0.7, -0.3, -0.5), 35, machete)
		expect.falsy(joined(model, "LeftUpperArm", "LeftShoulder"))
		expect.equal(model:GetAttribute("LostLeftArm"), true)
		expect.truthy(joined(model, "Head", "Neck")) -- alive: the head stays
		humanoid.Health = 0
		task.wait(0.35)
		hitAt(humanoid, "UpperTorso", Vector3.new(0, 0.6, -0.5), 35, machete)
		expect.falsy(joined(model, "Head", "Neck"))
		model:Destroy()
	end)

	t.test("a shotgun kill within POINT_BLANK (15) tears off the joint nearest the blast; from further, nothing", function()
		local keep = Injuries.SHOTGUN_LIMB_CHANCE
		Injuries.SHOTGUN_LIMB_CHANCE = 1
		local shotgun = weapons:FindFirstChild("Remington 870")
		local model, humanoid = body("Criminal")
		humanoid.Health = 0
		task.wait()
		hitAt(humanoid, "LeftUpperLeg", Vector3.zero, 16, shotgun, 12)
		expect.falsy(joined(model, "LeftUpperLeg", "LeftHip"))
		local model2, humanoid2 = body("Criminal")
		humanoid2.Health = 0
		task.wait()
		hitAt(humanoid2, "LeftUpperLeg", Vector3.zero, 16, shotgun, 20)
		expect.truthy(joined(model2, "LeftUpperLeg", "LeftHip"))
		Injuries.SHOTGUN_LIMB_CHANCE = keep
		model:Destroy()
		model2:Destroy()
	end)

	t.test("a heavy gun's killing headshot takes the head (HEAVY_GUN); a light pistol's does not", function()
		local keep = Injuries.HEAVY_HEAD_CHANCE
		Injuries.HEAVY_HEAD_CHANCE = 1
		local model, humanoid = body("Criminal")
		humanoid.Health = 0
		task.wait()
		shoot(humanoid, "Head", 52, weapons:FindFirstChild("Magnum Revolver"))
		expect.falsy(joined(model, "Head", "Neck"))
		local model2, humanoid2 = body("Criminal")
		humanoid2.Health = 0
		task.wait()
		shoot(humanoid2, "Head", 22, weapons:FindFirstChild("Glock 17"))
		expect.truthy(joined(model2, "Head", "Neck")) -- (one round is no burst either)
		Injuries.HEAVY_HEAD_CHANCE = keep
		model:Destroy()
		model2:Destroy()
	end)

	t.test("healed to full: the hurt, the aim penalty, broken bones and wounds go", function()
		local model, humanoid = body("Criminal")
		humanoid.Health = 50
		shoot(humanoid, "LeftLowerArm", 40, weapons:FindFirstChild("Baseball Bat"))
		expect.equal(model:GetAttribute("BrokenLeftArm"), true)
		humanoid.Health = humanoid.MaxHealth
		task.wait()
		expect.equal(model:GetAttribute("HurtLeftArm"), nil)
		expect.equal(model:GetAttribute("AimPenalty"), nil)
		expect.equal(((model:FindFirstChild("LeftLowerArm") :: BasePart):FindFirstChild("LeftElbow") :: AnimationConstraint).Enabled, true)
		expect.equal(count(model, Gore.TAG), 0)
		expect.equal(count(model, Gore.BRUISE_TAG), 0)
		model:Destroy()
	end)
end

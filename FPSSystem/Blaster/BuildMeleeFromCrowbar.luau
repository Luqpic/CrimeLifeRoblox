-- Re-runnable build for melee weapons on the Crowbar skeleton (2026-11-28). Run in Studio Edit (command bar or
-- MCP execute_luau). Reads Workspace.NewGuns.<name> or ServerStorage.WeaponSources.NewGuns.<name>: a model whose BaseParts are direct children, lying with the
-- handle at world -X, the tip at +X and the spine up (+Y; an axe head's edge points -Y). For each spec it
-- (re)creates ServerStorage.Weapons.<name> and ReplicatedStorage.Blaster.ViewModels.<name> from the Crowbar:
-- Body stays as the hidden rig hub (arm joints, tool weld, MuzzleAttachment, trail), the Trim collars go, and
-- the new mesh welds to Body with its handle end just behind the hand, running toward Body -Z. Measured in Play
-- (2026-11-28): the equipped Tool's right hand sits at Body (0, 0.13, 0.98), the viewmodel's at (-0.29, -0.04, 0)
-- (the Knife viewmodel's handle end is (-0.295, -0.042, 0.35)); the Tool's Handle part (z -2.03) is NOT the hand.
-- Source meshes are copied, not consumed.
local W = game.ServerStorage.Weapons
local VMS = game.ReplicatedStorage.Blaster.ViewModels
local SPECS = {
	{name="Fire Axe", len=3.2, stats={Price=650, Rarity="Rare", Description="Heavy axe, slow swings that hit hard",
		damage=60, rateOfFire=60, range=6.5, knockbackForce=110, swingDelay=0.25}},
	{name="Baseball Bat", len=3.6, stats={Price=400, Rarity="Common", Description="Wooden bat that knocks targets back",
		damage=40, rateOfFire=100, range=6.5, knockbackForce=140}},
	-- roll (optional): turn the mesh about its own long axis. 2026-11-30: the three melee sources were replaced by
	-- Creator Store low-poly models (Zolee1986 fire axe 77306195709797, flensosten wooden bat 133686678022625, xSnug
	-- machete 419208985), staged handle -X, tip +X, blade up; the old sources sit in WeaponSources.Replaced20261129.
	{name="Machete", len=3.0, stats={Price=600, Rarity="Rare", Description="Fast blade that leaves a short bleed",
		damage=35, rateOfFire=110, range=6, knockbackForce=40, bleedDuration=3, bleedDamagePerSecond=4}},
}
-- staged frame (tip +X, spine +Y) -> Body frame (tip -Z, spine +Y)
local ROT = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, -1), Vector3.new(0, 1, 0))
local TOOL_ANCHOR = Vector3.new(0, 0.13, 1.30) -- handle end: 0.32 behind the Tool hand
local VM_ANCHOR = Vector3.new(-0.295, -0.042, 0.35) -- handle end: the Knife viewmodel's, 0.35 behind the hand

local function visible(model, frame)
	local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz in { -1, 1 } do
				local q = frame:PointToObjectSpace((p.CFrame * CFrame.new(p.Size.X / 2 * sx, p.Size.Y / 2 * sy, p.Size.Z / 2 * sz)).Position)
				lo = lo:Min(q) hi = hi:Max(q)
			end end end
		end
	end
	return lo, hi
end

local report = {}
for _, s in SPECS do
	local staged = workspace:FindFirstChild("NewGuns") or game.ServerStorage:FindFirstChild("WeaponSources") and game.ServerStorage.WeaponSources:FindFirstChild("NewGuns")
	local src = staged and staged:FindFirstChild(s.name)
	if not src then table.insert(report, s.name .. ": source missing, skipped") continue end
	local frame = CFrame.new(src:GetBoundingBox().Position) -- staged models are world-axis aligned
	local lo, hi = visible(src, frame)
	local k = s.len / (hi.X - lo.X)
	-- handle centreline: the Y/Z middle of the geometry in the first 15 % of the length
	local hLo, hHi = Vector3.one * 1e9, -Vector3.one * 1e9
	for _, p in src:GetChildren() do
		if p:IsA("BasePart") then
			local q = frame:PointToObjectSpace(p.Position)
			if q.X < lo.X + (hi.X - lo.X) * 0.15 then
				local plo, phi = visible({ GetDescendants = function() return { p } end }, frame)
				hLo = hLo:Min(plo) hHi = hHi:Max(phi)
			end
		end
	end
	local handle = Vector3.new(lo.X, (hLo.Y + hHi.Y) / 2, (hLo.Z + hHi.Z) / 2)
	if hLo.X > 1e8 then handle = Vector3.new(lo.X, (lo.Y + hi.Y) / 2, (lo.Z + hi.Z) / 2) end

	local function dress(root, isVM)
		local body = root.Blaster.Body
		for _, c in root.Blaster:GetChildren() do
			if c:IsA("BasePart") and c ~= body then c:Destroy() end
		end
		body.Transparency = 1
		local anchor = isVM and VM_ANCHOR or TOOL_ANCHOR
		for i, p in src:GetChildren() do
			if p:IsA("BasePart") then
				local m = p:Clone()
				for a in m:GetAttributes() do m:SetAttribute(a, nil) end
				for _, ch in m:GetChildren() do if ch:IsA("JointInstance") or ch:IsA("WeldConstraint") then ch:Destroy() end end
				m.Name = "Mesh" .. i
				m.Size = m.Size * k
				local sm = m:FindFirstChildOfClass("SpecialMesh")
				if sm then sm.Scale = sm.Scale * k sm.Offset = sm.Offset * k end
				local l = frame:ToObjectSpace(p.CFrame)
				local rel = CFrame.Angles(s.roll or 0, 0, 0) * CFrame.new((l.Position - handle) * k) * l.Rotation
				m.CFrame = body.CFrame * CFrame.new(anchor) * ROT * rel
				m.Anchored = false m.CanCollide = false m.Massless = true
				m.CanTouch = not isVM m.CanQuery = not isVM m.CastShadow = true
				m.Parent = root.Blaster
				local w = Instance.new("WeldConstraint") w.Part0 = body w.Part1 = m w.Parent = m
			end
		end
		local ts, te = body:FindFirstChild("TrailStart"), body:FindFirstChild("TrailEnd")
		if ts then ts.Position = anchor - Vector3.new(0, 0, s.len - 0.05) end -- tip
		if te then te.Position = anchor - Vector3.new(0, 0, s.len * 0.4) end
	end

	local old = W:FindFirstChild(s.name) if old then old:Destroy() end
	old = VMS:FindFirstChild(s.name) if old then old:Destroy() end
	local tool = W.Crowbar:Clone()
	tool.Name = s.name
	tool.TextureId = ""
	for key, v in s.stats do tool:SetAttribute(key, v) end
	tool:SetAttribute("Category", "Melee")
	tool:SetAttribute("viewModel", s.name)
	dress(tool, false)
	local vm = VMS.Crowbar:Clone()
	vm.Name = s.name
	dress(vm, true)
	tool.Parent = W
	vm.Parent = VMS
	table.insert(report, string.format("%s k=%.3f parts=%d", s.name, k, #src:GetChildren()))
end
return table.concat(report, "\n")

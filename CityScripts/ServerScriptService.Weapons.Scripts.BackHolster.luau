--[[
	BackHolster (server; 2026-12-01, developer: "Reuse the aiming animation, putting weapon at the back (use first slot)
	and equip/dequip animation from OBT with sounds"; picker "Slot 1 on the back"). Ported from OBT's BackHolster
	(studio-mirror/ServerScriptService/BackHolster.lua, 2026-11-21 to 11-25), which hangs hotbar slot 2 there.
	  - The weapon: loadout slot 1 (player attribute LoadoutSlot1, WeaponShopService) when that Tool is held (Backpack or
	    character). None: nothing on the back.
	  - The copy: model "BackWeapon" in the character, the Tool's parts only (meshes, decals, textures, looks; no scripts,
	    sounds, lights or effects), welded to one another and to the UpperTorso across the back (BackWeld): its longest
	    side along a diagonal, grip end up over the right shoulder, its thinnest against the back. Model attributes Tool
	    (the weapon name), RestC0 (the weld's C0), Look (the Tool's SkinId). Nothing on it collides, touches, queries or
	    weighs.
	  - In hand: every client hides the copy itself and slides the weapon between the back and the hand
	    (StarterPlayerScripts.BackHolsterClient), so a far server never shows two guns or a gap.
	  - Rebuilt when slot 1 changes, the Tool changes, its skin changes, and on every new character.
]]
local Players = game:GetService("Players")

local GAP = 0.06 -- studs between the back and the weapon
local TILT = math.rad(35) -- the diagonal across the back
local KEEP = { "SpecialMesh", "Decal", "SurfaceAppearance" } -- (Texture is a Decal) what a part keeps of its children

local function toolNamed(player: Player, name: string): Tool?
	if name == "" then
		return nil
	end
	for _, holder in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		local t = holder and holder:FindFirstChild(name)
		if t and t:IsA("Tool") then
			return t
		end
	end
	return nil
end

local function slotOne(player: Player): Tool?
	local name = player:GetAttribute("LoadoutSlot1")
	return if typeof(name) == "string" then toolNamed(player, name) else nil
end

local function keep(x: Instance): boolean
	for _, class in KEEP do
		if x:IsA(class) then
			return true
		end
	end
	return false
end

-- The handle's pose on the back, relative to the UpperTorso: the parts' box (in the handle's frame) turned so its longest
-- side runs along the diagonal and its thinnest out of the back, its centre on the back, the grip end raised (OBT's
-- box rule; CrimeLife's tools carry no measured BackAxis fit).
local function restPose(torso: BasePart, root: BasePart, parts: { BasePart }, grip: Vector3): CFrame
	-- only what can be seen (2026-12-01, developer: "The back weapon has a gap between the body"): the invisible Handle
	-- (a 0.92 stud cube on the crowbar) made the box thicker than the weapon and held it off the back
	local seen = {}
	for _, p in parts do
		if p.Transparency < 0.99 then
			table.insert(seen, p)
		end
	end
	if #seen == 0 then
		seen = parts
	end
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in seen do
		local h = p.Size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local q = root.CFrame:PointToObjectSpace(p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)))
					lo, hi = lo:Min(q), hi:Max(q)
				end
			end
		end
	end
	local size, centre = hi - lo, (hi + lo) / 2
	local axes = { { size.X, 1 }, { size.Y, 2 }, { size.Z, 3 } }
	table.sort(axes, function(a, b)
		return a[1] > b[1]
	end) -- longest, middle, thinnest
	local longIdx, outIdx = axes[1][2], axes[3][2]
	local midIdx = 6 - longIdx - outIdx
	local up = 1
	local along = ({ grip.X - centre.X, grip.Y - centre.Y, grip.Z - centre.Z })[longIdx]
	if along < 0 then
		up = -1
	end
	local img = {}
	img[longIdx] = Vector3.xAxis * up
	img[outIdx] = Vector3.zAxis -- (its - face on the back)
	img[midIdx] = Vector3.yAxis * up
	if img[1]:Cross(img[2]):Dot(img[3]) < 0 then
		img[midIdx] = -img[midIdx] -- (stay right-handed)
	end
	local rot = CFrame.fromMatrix(Vector3.zero, img[1], img[2], img[3])
	local half = ({ size.X, size.Y, size.Z })[outIdx] / 2
	local place = CFrame.new(0, 0.1, torso.Size.Z / 2 + half + GAP) * CFrame.Angles(0, 0, TILT)
	return place * CFrame.new(-rot:VectorToWorldSpace(centre)) * rot
end

local function build(character: Model, tool: Tool): Model?
	local torso = character:FindFirstChild("UpperTorso") :: BasePart?
	local handle = tool:FindFirstChild("Handle")
	if not (torso and handle and handle:IsA("BasePart")) then
		return nil
	end
	local was = tool.Archivable
	tool.Archivable = true
	local copy = tool:Clone() -- (unparented: its scripts never run)
	tool.Archivable = was
	local model = Instance.new("Model")
	model.Name = "BackWeapon"
	local parts, root = {}, nil
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			if d.Name == "Handle" and d.Parent == copy then
				root = d
			end
		end
	end
	for _, p in parts do
		for _, x in p:GetChildren() do
			if not keep(x) then
				x:Destroy()
			end
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, false, true
		p.Parent = model
	end
	copy:Destroy()
	if not root then
		model:Destroy()
		return nil
	end
	for _, p in parts do
		if p ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = root, p, p
		end
	end
	local rest = restPose(torso, root, parts, tool.Grip.Position)
	model.PrimaryPart = root
	model:PivotTo(torso.CFrame * rest) -- (in place before the weld holds it there)
	local weld = Instance.new("Weld")
	weld.Name, weld.Part0, weld.Part1, weld.C0 = "BackWeld", torso, root, rest
	weld.Parent = root
	model:SetAttribute("Tool", tool.Name)
	model:SetAttribute("RestC0", rest)
	model:SetAttribute("Look", tool:GetAttribute("SkinId") or "")
	model.Parent = character
	return model
end

local pending: { [Player]: boolean } = {}
local skinWatch = setmetatable({}, { __mode = "k" }) :: { [Tool]: RBXScriptConnection }
local function refresh(player: Player)
	if pending[player] then
		return
	end
	pending[player] = true
	task.defer(function()
		pending[player] = nil
		local c = player.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not (c and c.Parent and hum and hum.Health > 0) then
			return
		end
		local tool = slotOne(player)
		if tool and not skinWatch[tool] then
			skinWatch[tool] = tool:GetAttributeChangedSignal("SkinId"):Connect(function()
				refresh(player)
			end)
		end
		local model = c:FindFirstChild("BackWeapon")
		-- a copy whose weld isn't on today's UpperTorso (a body swap), or of another weapon or skin, is built again
		local weld = model and (model :: Model).PrimaryPart and (model :: Model).PrimaryPart:FindFirstChild("BackWeld") :: Weld?
		local torso = c:FindFirstChild("UpperTorso")
		if model and not (weld and torso and weld.Part0 == torso) then
			model:Destroy()
			model = nil
		end
		if model and (not tool or model:GetAttribute("Tool") ~= tool.Name or model:GetAttribute("Look") ~= (tool:GetAttribute("SkinId") or "")) then
			model:Destroy()
			model = nil
		end
		if tool and not model then
			local ok, err = pcall(build, c, tool)
			if not ok then
				warn("BackHolster: " .. tostring(err))
			end
		end
	end)
end

local function watchPlayer(player: Player)
	local function onCharacter(c: Model)
		-- (any child: a tool, a body part swapped, the copy itself taken away)
		c.ChildAdded:Connect(function(x)
			if x:IsA("Tool") or x:IsA("BasePart") then
				refresh(player)
			end
		end)
		c.ChildRemoved:Connect(function(x)
			if x:IsA("Tool") or x:IsA("BasePart") or x.Name == "BackWeapon" then
				refresh(player)
			end
		end)
		refresh(player)
	end
	local function onBackpack(b: Instance)
		b.ChildAdded:Connect(function(x)
			if x:IsA("Tool") then
				refresh(player)
			end
		end)
		b.ChildRemoved:Connect(function(x)
			if x:IsA("Tool") then
				refresh(player)
			end
		end)
		refresh(player)
	end
	player.CharacterAdded:Connect(onCharacter)
	player.ChildAdded:Connect(function(x)
		if x:IsA("Backpack") then
			onBackpack(x)
		end
	end)
	if player.Character then
		onCharacter(player.Character)
	end
	local b = player:FindFirstChildOfClass("Backpack")
	if b then
		onBackpack(b)
	end
	player:GetAttributeChangedSignal("LoadoutSlot1"):Connect(function()
		refresh(player)
	end)
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(watchPlayer, p)
end
Players.PlayerRemoving:Connect(function(p)
	pending[p] = nil
end)

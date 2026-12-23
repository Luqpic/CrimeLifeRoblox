--!strict
-- Crew Look Lab (its own small place): stands every character's new look (New) under the one it had (Old, on a shelf), five a row.
-- A ModuleScript there (ServerStorage.CrewLab). lab.py prints one line per look; call require(module:Clone())(lines) from execute_luau (Edit).
local Players, InsertService = game:GetService("Players"), game:GetService("InsertService")
local SKIN = { Color3.fromRGB(255, 224, 196), Color3.fromRGB(241, 194, 160), Color3.fromRGB(234, 184, 146), Color3.fromRGB(214, 161, 120), Color3.fromRGB(198, 140, 104),
	Color3.fromRGB(175, 118, 82), Color3.fromRGB(150, 98, 66), Color3.fromRGB(124, 80, 52), Color3.fromRGB(98, 62, 42), Color3.fromRGB(72, 46, 32) } -- CrewService's tones
local SLOTS = { h = "HairAccessory", hat = "HatAccessory", face = "FaceAccessory", neck = "NeckAccessory", shoulder = "ShouldersAccessory", front = "FrontAccessory", back = "BackAccessory", waist = "WaistAccessory" }
local function body(look): Model
	local d = Instance.new("HumanoidDescription")
	d.BodyTypeScale, d.ProportionScale = 0.3, 1
	d.WidthScale, d.DepthScale, d.HeightScale = look.width or 1, look.width or 1, look.height or 1
	local c = SKIN[look.skin % #SKIN + 1]
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = c, c, c, c, c, c
	d.Head, d.Shirt, d.Pants = look.head or 0, look.s or 0, look.p or 0
	for k, slot in SLOTS do
		local v = look[k]
		if v then
			(d :: any)[slot] = v
		end
	end
	return Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
end
-- The 3D clothes: one skinned mesh worn as an accessory. No WrapLayer: its bones carry the body parts' names, so Roblox moves the skin
-- with the parts. AddAccessory scales it with the body (build.py divided that out).
local function wear(model: Model, id: number)
	local got = InsertService:LoadAsset(id)
	local mesh = got:FindFirstChildWhichIsA("MeshPart", true) :: MeshPart
	local up = mesh.Position.Y
	mesh.Name, mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.Massless = "Handle", false, false, false, false, true
	mesh:ClearAllChildren()
	local a = Instance.new("Accessory")
	a.Name, a.AccessoryType = "Clothes3D", Enum.AccessoryType.Front
	local at = Instance.new("Attachment")
	at.Name = "BodyFrontAttachment"
	at.Position = (model:FindFirstChild("UpperTorso") :: any).BodyFrontAttachment.Position - Vector3.new(0, up - 1.197 / 1.06127, 0)
	at.Parent = mesh
	mesh.Parent = a
	got:Destroy();
	(model:FindFirstChildOfClass("Humanoid") :: Humanoid):AddAccessory(a)
end
-- marketplace pieces of one kind (Hair, Hat, Face, Neck: how the attachment's name starts) in another size: times (sx, sy, sz), then moved.
-- OriginalSize / OriginalPosition too, or the body scaling puts the old size back
local function refit(model: Model, kind: string, n: { number })
	local size, move, done = Vector3.new(n[1], n[2], n[3]), Vector3.new(n[4], n[5], n[6]), 0
	for _, a in model:GetChildren() do
		local at0 = a:IsA("Accessory") and a:FindFirstChildWhichIsA("Attachment", true)
		if at0 and (at0.Name:sub(1, #kind) == kind or a.Name:find(kind, 1, true)) then
			local b = a:Clone()
			a:Destroy()
			local h, at = b:FindFirstChild("Handle") :: any, b:FindFirstChildWhichIsA("Attachment", true) :: any
			for _, j in h:GetDescendants() do if j:IsA("JointInstance") or j:IsA("RigidConstraint") or j:IsA("WeldConstraint") then j:Destroy() end end
			h.Size *= size
			at.Position = at.Position * size + move
			h.OriginalSize.Value *= size
			at.OriginalPosition.Value = at.OriginalPosition.Value * size + move;
			(model:FindFirstChildOfClass("Humanoid") :: Humanoid):AddAccessory(b)
			done += 1
		end
	end
	assert(done > 0, "no accessory of kind " .. kind)
end
-- a hair or beard in one flat colour (its own texture off), so both can match exactly. kind: how the attachment's name starts, or a word in the item's name
local function tint(model: Model, kind: string, c: Color3)
	local done = 0
	for _, a in model:GetChildren() do
		local at = a:IsA("Accessory") and a:FindFirstChildWhichIsA("Attachment", true)
		if at and (at.Name:sub(1, #kind) == kind or a.Name:find(kind, 1, true)) then
			local h = a:FindFirstChild("Handle") :: any
			for _, s in h:GetDescendants() do if s:IsA("SurfaceAppearance") then s:Destroy() elseif s:IsA("SpecialMesh") then s.TextureId = "" end end
			if h:IsA("MeshPart") then h.TextureID = "" end
			h.Color, h.Material = c, Enum.Material.SmoothPlastic
			done += 1
		end
	end
	assert(done > 0, "nothing to tint: " .. kind)
end
-- one look per line, New: N,index,key,head,skin,width,height,h,hat,face,neck,mesh,body colours,tints,fits,name,of   (several ids in a slot: a+b; none: -;
-- body colours Head|Torso|LeftArm...:rrggbb and fits kind:sx:sy:sz:dx:dy:dz joined by ;).  Old: O,... ,0,shirt,pants
local function ids(v: string): any
	return if v == "-" then nil else (v:gsub("%+", ","))
end
return function(lines: string): string
	local home = workspace.Lineup
	local log = {}
	for line in lines:gmatch("[^\n]+") do
		local w = line:split(",")
		local new, i, key = w[1] == "N", tonumber(w[2]) :: number, w[3]
		local name = (if new then "New_" else "Old_") .. key
		local was = home:FindFirstChild(name)
		if was then was:Destroy() end
		local ok, m = pcall(body, { head = tonumber(w[4]), skin = tonumber(w[5]), width = tonumber(w[6]), height = tonumber(w[7]), h = ids(w[8]), hat = ids(w[9]), face = ids(w[10]), neck = ids(w[11]),
			s = if new then nil else tonumber(w[13]), p = if new then nil else tonumber(w[14]) })
		if not ok then table.insert(log, name .. ": " .. tostring(m)) continue end
		m.Name = name
		if new then
			for _, c in m:GetChildren() do if c:IsA("Clothing") then c:Destroy() end end -- no classic clothes: Roblox bakes those down to a blur
			local colours = m:FindFirstChildOfClass("BodyColors") :: any -- the only body colours it draws; a part's own Color is ignored
			for name, hex in w[13]:gmatch("(%a+):(%x+)") do colours[name .. "Color3"] = Color3.fromHex(hex) end
			local sign = Instance.new("BillboardGui")
			sign.Name, sign.Size, sign.StudsOffsetWorldSpace, sign.MaxDistance, sign.Adornee = "Sign", UDim2.fromScale(4.8, .95), Vector3.new(0, 1.75, 0), 200, m:FindFirstChild("Head") :: BasePart
			local t = Instance.new("TextLabel")
			t.Size, t.BackgroundTransparency, t.TextScaled, t.RichText, t.Font, t.TextColor3, t.TextStrokeTransparency = UDim2.fromScale(1, 1), 1, true, true, Enum.Font.GothamBold, Color3.new(1, 1, 1), .4
			t.Text = `{w[16]}\n<font size="9" color="#ffd86b">{w[17]}</font>`
			t.Parent = sign
			sign.Parent = m
		end
		m.Parent = home
		local row = i // 5
		local h, root = m:FindFirstChildOfClass("Humanoid") :: Humanoid, m:FindFirstChild("HumanoidRootPart") :: BasePart
		root.Anchored = true
		m:PivotTo(CFrame.new((2 - i % 5) * 5, h.HipHeight + root.Size.Y / 2 + (if new then 0 else 8.6), row * 40)) -- index runs left to right seen from the front
		if new then
			local fine, err = pcall(function()
				wear(m, tonumber(w[12]) :: number)
				for kind, hex in w[14]:gmatch("(%a+):(%x+)") do tint(m, kind, Color3.fromHex(hex)) end
				for part in (if w[15] == "-" then "" else w[15]):gmatch("[^;]+") do
					local f, n = part:split(":"), {}
					for c = 2, 7 do table.insert(n, tonumber(f[c]) :: number) end
					refit(m, f[1], n)
				end
			end)
			if not fine then table.insert(log, key .. " clothes: " .. tostring(err)) end
			local top, sign = 0, m:FindFirstChild("Sign") :: any -- the sign clears a tall hat
			for _, a in m:GetChildren() do
				local hd = a:IsA("Accessory") and a.Name ~= "Clothes3D" and a:FindFirstChild("Handle") :: any
				if hd then top = math.max(top, hd.Position.Y + hd.Size.Y / 2 - sign.Adornee.Position.Y) end
			end
			sign.StudsOffsetWorldSpace = Vector3.new(0, math.max(1.75, top + .55), 0)
		end
		local head = m:FindFirstChild("Head") :: any
		local f = head and head:FindFirstChildOfClass("FaceControls") :: any
		if new and f then f.LeftBrowLowerer, f.RightBrowLowerer = 0.6, 0.6 end
		local n, want = 0, if new then 1 else 0
		for _, a in m:GetChildren() do if a:IsA("Accessory") then n += 1 end end
		for c = 8, 11 do if w[c] ~= "-" then want += #w[c]:split("+") end end
		if n ~= want or not f then table.insert(log, string.format("%s: %d of %d accessories, face %s", name, n, want, tostring(f ~= nil))) end
		if not home:FindFirstChild("Wall" .. row) then -- the shelf holds the old looks; the thirty newcomers have none
			for name, q in { Wall = { Vector3.new(34, 20, 1), Vector3.new(0, 9, row * 40 + 14) }, Floor = { Vector3.new(34, 1, 40), Vector3.new(0, -0.5, row * 40) }, Shelf = { Vector3.new(25, 0.2, 3), Vector3.new(0, 8.5, row * 40) } } do
				if name == "Shelf" and row > 8 then continue end
				local part = Instance.new("Part")
				part.Name, part.Anchored, part.Size, part.Position, part.Color, part.Material, part.CastShadow = name .. row, true, q[1], q[2], Color3.fromRGB(150, 160, 172), Enum.Material.SmoothPlastic, name == "Wall"
				part.Parent = home
			end
		end
		task.wait()
	end
	return if #log == 0 then "all dressed" else table.concat(log, "\n")
end

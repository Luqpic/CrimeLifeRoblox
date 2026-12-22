-- (the half of swap.luau that never changes; swap.py writes the tables above it)
local function at(path) local o = game for part in string.gmatch(path, "[^%.]+") do o = o and o:FindFirstChild(part) end return o end
local log = {}
at("ReplicatedStorage.UI.Icons").Source = ICONS_SRC
assert(at("ReplicatedStorage.UI.Icons").Source == ICONS_SRC, "Icons did not take")
for _, e in EDITS do
	local s = assert(at(e[1]), e[1])
	local src = s.Source
	if not string.find(src, e[3], 1, true) then
		local a, b = string.find(src, e[2], 1, true)
		assert(a, e[1] .. " has no " .. e[2])
		s.Source = string.sub(src, 1, a - 1) .. e[3] .. string.sub(src, b + 1)
		assert(string.find(s.Source, e[3], 1, true) and not string.find(s.Source, e[2], 1, true), e[1] .. " did not take")
		table.insert(log, "script " .. e[1])
	end
end
local function role(path)
	for tail, name in ROLE do if string.sub(path, -#tail) == tail then return name end end
	return nil
end
local n = 0
local function pick(id, path) -- the new picture for an old id at this place, and its name; nil = leave it
	local name = OLD[string.match(id, "(%d+)%D*$") or ""]
	if not name then return nil end
	local want = role(path)
	if want and NEW[want] then name = want end
	return NEW[name], name
end
for _, service in { game.StarterGui, game.ReplicatedStorage, game.ServerStorage, game.Workspace } do
	for i, d in service:GetDescendants() do
		if i % 5000 == 0 then task.wait() end
		if d:IsA("ImageLabel") or d:IsA("ImageButton") then
			local id, name = pick(d.Image, d:GetFullName())
			if id then
				d.Image = id
				n += 1
				if d:GetAttribute("IconName") then d:SetAttribute("IconName", name) end
			end
		end
		for k, v in d:GetAttributes() do
			if typeof(v) == "string" and string.find(v, "^rbxassetid://") then
				local id = pick(v, d:GetFullName())
				if id then d:SetAttribute(k, id) n += 1 end
			end
		end
	end
end
return n .. " pictures and attributes; " .. table.concat(log, ", ")

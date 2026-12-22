-- Pushes scripts from CityScripts/ into Studio (Edit): loadstring(GetAsync(".../Art/push.luau"))({ "A.B.C", ... }).
-- Each is compiled first; a missing one is made (a ModuleScript, or the class given as { "A.B.C", "LocalScript" }).
-- One undo step; returns a line per script with the old and new lengths.
return function(names)
	local Http, CHS = game:GetService("HttpService"), game:GetService("ChangeHistoryService")
	local got, out = {}, {}
	for _, n in names do
		local name, class = if type(n) == "table" then n[1] else n, if type(n) == "table" then n[2] else "ModuleScript"
		local source = Http:GetAsync("http://localhost:8774/CityScripts/" .. Http:UrlEncode(name) .. ".luau", true)
		local fn, err = loadstring(source, name)
		if not fn then
			return "NOTHING PUSHED: " .. name .. ": " .. tostring(err)
		end
		table.insert(got, { name = name, class = class, source = source })
	end
	local rec = CHS:TryBeginRecording("Push scripts")
	for _, g in got do
		local at = game
		local parts = string.split(g.name, ".")
		for i, p in parts do
			local child = if i == 1 then game:GetService(p) else at:FindFirstChild(p)
			if not child then
				assert(i == #parts, "no parent for " .. g.name)
				child = Instance.new(g.class)
				child.Name = p
				child.Parent = at
			end
			at = child
		end
		local was = #at.Source
		at.Source = g.source
		table.insert(out, string.format("%s %d -> %d%s", g.name, was, #at.Source, if at.Source == g.source then "" else " MISMATCH"))
	end
	if rec then
		CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit)
	end
	return table.concat(out, "\n")
end

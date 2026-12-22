-- Pushes scripts, then starts Play (Edit). loadstring(GetAsync(".../Art/play.luau"))({ names }): stop the last Play first.
return function(names)
	local Http, STS = game:GetService("HttpService"), game:GetService("StudioTestService")
	local r = if #names > 0 then loadstring(Http:GetAsync("http://localhost:8774/Art/push.luau", true))()(names) else ""
	local last
	for try = 1, 12 do
		task.wait(1)
		local res
		task.spawn(function()
			res = table.pack(pcall(STS.ExecutePlayModeAsync, STS, {}))
		end)
		task.wait(1.5)
		if not res then
			return r .. "\nstarted " .. try
		end
		last = tostring(res[2])
	end
	return r .. "\nnot started: " .. tostring(last)
end

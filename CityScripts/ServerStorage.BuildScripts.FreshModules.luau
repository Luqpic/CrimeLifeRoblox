--!strict
-- Edit only. Studio's command context keeps a module's first loaded code, so a build after an edit would run the old kit.
-- This runs `work` while fresh copies of ReplicatedStorage.UI and .Gacha stand in for the real folders, then puts them back:
--   require(game.ServerStorage.BuildScripts.FreshModules:Clone())(function(build) build("BuildCrateStreetGui") end)
-- `build(name, ...)` requires a fresh copy of that build script and calls it. `skin(gui)` applies the kit to a StarterGui GUI
-- by its KitMap rules (what KitSkinner does in Play), so Edit shows the look.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(work: (build: (string, ...any) -> any, skin: (Instance) -> ()) -> ())
	local real, fresh, copies = {}, {}, {}
	for _, name in { "UI", "Gacha" } do
		local folder = ReplicatedStorage:FindFirstChild(name) :: Instance
		local copy = folder:Clone()
		folder.Name = name .. "_real"
		copy.Parent = ReplicatedStorage
		real[name], fresh[name] = folder, copy
	end
	-- the builders stand in too: they require each other (ComicBuild)
	local scripts = game:GetService("ServerStorage"):FindFirstChild("BuildScripts") :: Instance
	local stand = scripts:Clone()
	stand.Name = "BuildScriptsFresh"
	stand.Parent = scripts.Parent
	copies[1] = stand
	local ok, err = xpcall(work, debug.traceback, function(name: string, ...: any): any
		return (require(stand:FindFirstChild(name)) :: any)(...)
	end, function(gui: Instance)
		local ui = fresh.UI :: any
		require(ui.Kit).apply(gui, require(ui.KitMap)[gui.Name] or {})
	end)
	for name, folder in real do
		-- what a builder put into the stand-in (a model under Gacha) moves to the real folder
		for _, child in fresh[name]:GetChildren() do
			if not folder:FindFirstChild(child.Name) then
				child.Parent = folder
			end
		end
		fresh[name]:Destroy()
		folder.Name = name
	end
	stand:Destroy()
	assert(ok, err)
end

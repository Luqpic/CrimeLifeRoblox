"""python3 clothes.py [KEY ...]   -> the Luau that (re)builds ServerStorage.CrewClothes.<Key> (Edit) from Art/Crew/ids.json: run it with
tools/studio.py run. Each is an Accessory "Clothes3D"-to-be: the skinned mesh as its Handle, a BodyFrontAttachment, and the
attribute Rise (how far the mesh's middle sits above the body's front attachment). Crew.CrewService `wear` puts a copy on."""
import json, os, sys
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here); import specs
ids = json.load(open(here + '/../ids.json')); keys = sys.argv[1:] or list(specs.CREW)

print('local IDS = {' + ', '.join(f'{k} = {ids[k + "_mesh"]}' for k in keys) + '}')
print('''local InsertService, ServerStorage = game:GetService("InsertService"), game:GetService("ServerStorage")
local home = ServerStorage:FindFirstChild("CrewClothes") or Instance.new("Folder")
home.Name, home.Parent = "CrewClothes", ServerStorage
local log, left = {}, 0
for key, id in IDS do
	left += 1
	task.spawn(function()
		local ok, err = pcall(function()
			local got = InsertService:LoadAsset(id)
			local mesh = got:FindFirstChildWhichIsA("MeshPart", true) :: MeshPart
			local a, at = Instance.new("Accessory"), Instance.new("Attachment")
			a.Name, a.AccessoryType = key, Enum.AccessoryType.Front
			a:SetAttribute("Rise", mesh.Position.Y - 1.197 / 1.06127) -- (the body the clothes were modelled on: build.py)
			mesh:ClearAllChildren()
			mesh.Name, mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.Massless = "Handle", false, false, false, false, true
			at.Name, at.Parent = "BodyFrontAttachment", mesh
			mesh.Parent = a
			got:Destroy()
			local was = home:FindFirstChild(key)
			if was then
				was:Destroy()
			end
			a.Parent = home
		end)
		if not ok then
			table.insert(log, key .. ": " .. tostring(err))
		end
		left -= 1
	end)
	task.wait()
end
local started = os.clock()
while left > 0 and os.clock() - started < 100 do
	task.wait(0.2)
end
return `{#home:GetChildren()} clothes, {left} still loading\\n` .. table.concat(log, "\\n")''')

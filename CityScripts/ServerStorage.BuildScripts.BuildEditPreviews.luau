-- Re-runnable Edit build of the Edit copies of GUIs that scripts build at run time (2026-11-30; developer: "Can you
-- properly adjust teh GUI layout in the studio viewport"; picker "Edit matches Play"; the 2026-11-20 rule: "if you
-- added enemies during the gameplay, I also need to see teh enemies in edit mode ... Likewise for GUIs too").
--   require(game.ServerStorage.BuildScripts.BuildEditPreviews)()
-- Each copy is a ScreenGui in StarterGui with the attribute EditPreview, at the place Play draws it (captured at
-- 1100 x 679 in EditPreviewData, or cloned from the template its script clones). Panels and modals are there but
-- switched off, so they do not stack in the viewport. They are previews: ServerScriptService.EditPreviewSweep moves
-- them out of StarterGui at server start, and a HUD element still moves by changing its own script.
-- Not copied: HeistHUD (HeistClient builds it; none of its widgets shows outside a robbery) and SkinsCardGui (a
-- sub-panel of the weapon panel, built per open).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local ABBREVIATIONS = {
	{ "~BT", "BackgroundTransparency" }, { "~BC", "BackgroundColor3" }, { "~TT", "TextTransparency" },
	{ "~TC", "TextColor3" }, { "~TS", "TextStrokeTransparency" }, { "~IT", "ImageTransparency" },
	{ "~BS", "BorderSizePixel" }, { "~TX", "TextXAlignment" }, { "~TY", "TextYAlignment" }, { "~AP", "AnchorPoint" },
	{ "~PO", "Position" }, { "~f", "rbxasset://fonts/families/" }, { "~a", "rbxassetid://" },
}
local NOTE = "Edit copy of a GUI a script builds at run time: changes here do not reach Play. Rebuild with "
	.. "require(game.ServerStorage.BuildScripts.BuildEditPreviews)()"

local function decode(inst: Instance, prop: string, v: any): any
	if type(v) == "table" then
		local tag = v[1]
		if tag == "U" then
			return UDim2.new(v[2], v[3], v[4], v[5])
		elseif tag == "u" then
			return UDim.new(v[2], v[3])
		elseif tag == "V" then
			return Vector2.new(v[2], v[3])
		elseif tag == "R" then
			return Rect.new(v[2], v[3], v[4], v[5])
		elseif tag == "F" then
			return Font.new(v[2], (Enum.FontWeight :: any)[v[3]], (Enum.FontStyle :: any)[v[4]])
		elseif tag == "CS" then
			local points = {}
			for i = 2, #v, 2 do
				table.insert(points, ColorSequenceKeypoint.new(v[i], Color3.fromHex(string.sub(v[i + 1], 2))))
			end
			return ColorSequence.new(points)
		elseif tag == "NS" then
			local points = {}
			for i = 2, #v, 2 do
				table.insert(points, NumberSequenceKeypoint.new(v[i], v[i + 1]))
			end
			return NumberSequence.new(points)
		end
	elseif type(v) == "string" then
		local enumType, name = string.match(v, "^E:([^:]+):(.+)$")
		if enumType then
			return (Enum :: any)[enumType][name]
		end
		if typeof((inst :: any)[prop]) == "Color3" then
			return Color3.fromHex(string.sub(v, 2))
		end
	end
	return v
end

local function build(node: any, parent: Instance?): Instance?
	if node.n == "ResponsiveScale" then
		return nil -- UIScaleController's, made at run time
	end
	local inst = Instance.new(node.c)
	inst.Name = node.n
	for prop, value in node.p do
		local ok, err = pcall(function()
			(inst :: any)[prop] = decode(inst, prop, value)
		end)
		if not ok then
			warn(string.format("[BuildEditPreviews] %s.%s: %s", node.n, prop, tostring(err)))
		end
	end
	for _, child in node.k or {} do
		build(child, inst)
	end
	inst.Parent = parent
	return inst
end

local function place(gui: ScreenGui)
	local old = StarterGui:FindFirstChild(gui.Name)
	if old and old:GetAttribute("EditPreview") then
		old:Destroy()
	elseif old then
		warn("[BuildEditPreviews] StarterGui already has a real " .. gui.Name .. "; its copy is skipped")
		gui:Destroy()
		return
	end
	gui:SetAttribute("EditPreview", true)
	gui:SetAttribute("EditPreviewNote", NOTE)
	gui.Parent = StarterGui
end

-- A switched-off ScreenGui holding a clone of `template` (the panel templates and the weapon GUIs).
local function fromTemplate(name: string, template: Instance, props: { [string]: any }?)
	local gui: ScreenGui
	if template:IsA("ScreenGui") then
		gui = template:Clone()
		gui.Name = name
	else
		gui = Instance.new("ScreenGui")
		gui.Name = name
		gui.ResetOnSpawn = false
		template:Clone().Parent = gui
	end
	for k, v in props or {} do
		(gui :: any)[k] = v
	end
	gui.Enabled = false
	for _, d in gui:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	place(gui)
end

return function()
	local json = require(script.Parent:WaitForChild("EditPreviewData"):Clone())
	for _, pair in ABBREVIATIONS do
		json = string.gsub(json, pair[1], pair[2])
	end
	local made = {}
	for _, node in HttpService:JSONDecode(json) do
		local gui = build(node, nil)
		if gui and gui:IsA("ScreenGui") then
			place(gui)
			table.insert(made, gui.Name)
		end
	end
	local templates = ReplicatedStorage.GuiTemplates
	for _, spec in {
		{ "WeaponaryShopGui", "WeaponaryShop" }, { "QuestLogGui", "QuestLog" }, { "PlayerCardGui", "PlayerCard" },
	} do
		fromTemplate(spec[1], templates[spec[2]], { ZIndexBehavior = Enum.ZIndexBehavior.Global })
		table.insert(made, spec[1])
	end
	-- the STORE (2026-12-01): built by the same module its controller uses
	local store = require(ReplicatedStorage.UI.StoreBuild).build(templates)
	store.Enabled = false
	place(store)
	table.insert(made, "StoreGui")
	local blaster = ReplicatedStorage.Blaster.Scripts
	fromTemplate("BlasterGui", blaster.GuiController.BlasterGui)
	fromTemplate("ReticleGui", blaster.GuiController.ReticleGui)
	fromTemplate("BlasterTouchGui", blaster.TouchInputController.BlasterTouchGui)
	table.insert(made, "BlasterGui, ReticleGui, BlasterTouchGui")
	return "Edit copies: " .. table.concat(made, ", ")
end

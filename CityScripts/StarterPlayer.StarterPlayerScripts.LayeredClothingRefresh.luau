--!strict
-- Layered clothing refresh (2026-12-05 evening, developer: "My 3d clothing sometimes gets buggy when I first join";
-- picker "Stretched or floating"). On a first join the clothes are wrapped while the body's and the clothes' cage meshes
-- are still downloading (and PlotService moves the character onto its plot meanwhile), so a jacket can sit stretched or
-- off the body until something rebuilds it. Here: half a second after a character's last WrapLayer arrives on this
-- client (they come in one by one as the appearance loads; the client never sees CharacterAppearanceLoaded for a
-- character that arrives already dressed, measured), its meshes are preloaded and every WrapLayer is switched off and
-- on again, which rebuilds the wrap against the loaded body. Local only (nothing replicates), every player's character.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SETTLE = 0.5 -- seconds after the last WrapLayer arrived

local function refresh(character: Model)
	local assets = {}
	for _, d in character:GetDescendants() do
		if d:IsA("MeshPart") or d:IsA("WrapLayer") or d:IsA("WrapTarget") then
			table.insert(assets, d)
		end
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, assets)
	if not character.Parent then
		return
	end
	local layers = {}
	for _, d in character:GetDescendants() do
		if d:IsA("WrapLayer") and d.Enabled then
			d.Enabled = false
			table.insert(layers, d)
		end
	end
	RunService.Heartbeat:Wait()
	for _, layer in layers do
		if layer.Parent then
			layer.Enabled = true
		end
	end
end

local due: { [Model]: number } = {}
local function schedule(character: Model)
	local first = due[character] == nil
	due[character] = os.clock() + SETTLE
	if not first then
		return
	end
	task.spawn(function()
		while os.clock() < due[character] do
			task.wait(0.1)
		end
		due[character] = nil
		if character.Parent then
			refresh(character)
		end
	end)
end

local function watch(player: Player)
	local function onCharacter(character: Model)
		character.DescendantAdded:Connect(function(d)
			if d:IsA("WrapLayer") then
				schedule(character)
			end
		end)
		if character:FindFirstChildWhichIsA("WrapLayer", true) then
			schedule(character)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end

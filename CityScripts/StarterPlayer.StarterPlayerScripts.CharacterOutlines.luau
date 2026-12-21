--!strict
-- An outline on every character, coloured by side (2026-12-10; developer: "add highlights to our characters, crew,
-- polices and criminals as well. Basically every Humanoid in teh game"; picker "Outline by side, nearest 31"):
-- your crew green, another player's crew pale green, police blue, gangs red, players white, everyone else (civilians,
-- cashiers, managers) a faint grey. Roblox draws at most 31 Highlights at once, so the nearest LIMIT characters within
-- RANGE get one from a pool (7 left for hit flashes, ability marks and robbery prompts); Occluded, so nobody shows
-- through walls. Your own character only in third person. The crate and crew stages' display rigs are left alone.
-- Since 2026-12-19 (developer: "Sicne highlights have a limit, prioritise highlighst for criminals, police, crew and
-- player"; picker "Civilians first, then the farthest"): players, crews, police and gangs take the pool first, nearest
-- first; civilians and other bystanders (side "other") only get the slots left over.
-- Also hides the engine's name and health label on every NPC (developer, same day: "The manager at slowfoods had a
-- humanoid viewer, hide teh label"); players keep PlayerNameplates.
local Players = game:GetService("Players")

local LIMIT = 24
local RANGE = 120
local EVERY = 0.4
local STAGES = { CrateStage = true, CrewStageActors = true }
local LOOK = {
	mine = { Color3.fromRGB(120, 235, 90), 0.05 },
	crew = { Color3.fromRGB(175, 235, 200), 0.25 },
	police = { Color3.fromRGB(70, 150, 255), 0.05 },
	gang = { Color3.fromRGB(235, 60, 60), 0.05 },
	rival = { Color3.fromRGB(255, 120, 30), 0 }, -- (2026-12-17 night: a player or crew your side feuds or fights with)
	player = { Color3.new(1, 1, 1), 0.2 },
	other = { Color3.fromRGB(200, 200, 200), 0.65 },
}

local me = Players.LocalPlayer
local tracked: { [Model]: Humanoid } = {}

local function onStage(model: Model): boolean
	local p = model.Parent
	while p and p ~= workspace do
		if STAGES[p.Name] then
			return true
		end
		p = p.Parent
	end
	return false
end

local function consider(h: Instance)
	if h.ClassName ~= "Humanoid" then
		return
	end
	local model = h.Parent
	if not (model and model:IsA("Model")) or not model:IsDescendantOf(workspace) or onStage(model) then
		return
	end
	if not Players:GetPlayerFromCharacter(model) then
		(h :: Humanoid).DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	tracked[model] = h :: Humanoid
end
for _, d in workspace:GetDescendants() do
	consider(d)
end
workspace.DescendantAdded:Connect(consider)

local Rivals = require(game:GetService("ReplicatedStorage"):WaitForChild("Crew"):WaitForChild("Rivals"))

-- (a rival side: Crew.Rivals, a feud, a turf or a challenge: orange, 2026-12-17 night)
local function sideOf(model: Model): string
	local player = Players:GetPlayerFromCharacter(model)
	if player then
		return if player ~= me and Rivals.rivals(me, player) then "rival" else "player"
	end
	local faction = model:GetAttribute("Faction")
	if faction == "Crew" then
		return if model:GetAttribute("CrewOwner") == me.UserId then "mine" elseif Rivals.rivals(me, model) then "rival" else "crew"
	elseif faction == "Police" then
		return "police"
	elseif faction == "Criminal" then
		return "gang"
	end
	return "other"
end

local pool: { Highlight } = {}
for i = 1, LIMIT do
	local h = Instance.new("Highlight")
	h.Name = "Outline"
	h.FillTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = workspace.CurrentCamera
	pool[i] = h
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	for _, h in pool do
		h.Parent = workspace.CurrentCamera
	end
end)

-- (2026-12-17 night optimisation: a character keeps its outline while it stays among the nearest LIMIT; the pool was
-- handed out again in distance order every EVERY s, so in a fight the outlines swapped bodies all the time, and colours
-- were written even when they had not changed)
local holder: { [Model]: Highlight } = {}
local free: { Highlight } = table.clone(pool)
local wanted: { [Model]: string } = {}
local near: { { model: Model, d: number, side: string } } = {}
while true do
	local camera = workspace.CurrentCamera
	local at = camera and camera.CFrame.Position
	table.clear(near)
	if at then
		for model, humanoid in tracked do
			if not model.Parent or humanoid.Parent ~= model then
				tracked[model] = nil
				continue
			end
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root or humanoid.Health <= 0 or model:GetAttribute("TalkHidden") then -- (a crew out of a talk's shot, DialogModule)
				continue
			end
			if model == me.Character then
				local head = model:FindFirstChild("Head") :: BasePart?
				if head and head.LocalTransparencyModifier > 0.5 then
					continue -- (first person: no outline on your own hidden body)
				end
			end
			local d = (root.Position - at).Magnitude
			if d <= RANGE then
				table.insert(near, { model = model, d = d, side = sideOf(model) })
			end
		end
		table.sort(near, function(a, b)
			local aOther, bOther = a.side == "other", b.side == "other"
			if aOther ~= bOther then
				return bOther -- (bystanders last)
			end
			return a.d < b.d
		end)
	end
	table.clear(wanted)
	for i = 1, math.min(LIMIT, #near) do
		wanted[near[i].model] = near[i].side
	end
	for model, h in holder do
		if not wanted[model] then
			holder[model] = nil
			h.Enabled = false
			h.Adornee = nil
			table.insert(free, h)
		end
	end
	for model, side in wanted do
		local h = holder[model]
		if not h then
			h = table.remove(free)
			if not h then
				break
			end
			holder[model] = h
			h.Adornee = model
		end
		local look = LOOK[side]
		if h.OutlineColor ~= look[1] then
			h.OutlineColor = look[1]
		end
		if h.OutlineTransparency ~= look[2] then
			h.OutlineTransparency = look[2]
		end
		if not h.Enabled then
			h.Enabled = true
		end
	end
	task.wait(EVERY)
end

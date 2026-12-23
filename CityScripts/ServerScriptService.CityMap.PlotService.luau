--!strict
-- Plots (Phase 1, 2026-11-30; developer: "They will spawn in their tycoon base which is teh blue baseplate").
-- Each player gets a plot on join, nearest to SlowFoods first (Config.PLOT_ORDER), keeps it until leaving, and spawns
-- and respawns on it, facing the first robbery. Plots are safe for players with 0 stars (picker "Only with 0 stars",
-- the 2026-11-14 call "PvP in the city, bases safe"): an invisible ForceField while on any plot, 0 stars and no weapon
-- in hand (Claude's ruling: a player aiming out of a safe plot is not safe). Also publishes every player's map position
-- (attribute MapPos, once a second) for friends on the city map.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.CityMap.Config)
local MapMath = require(ReplicatedStorage.CityMap.MapMath)
local PlotBuild = require(game:GetService("ServerScriptService").Tycoon.PlotBuild)

local plots = workspace:WaitForChild("Plots")
local SHIELD = "PlotShield"
local WEAPON_TAG = "Weapon"

local owner: { [string]: Player } = {}
local plotOf: { [Player]: string } = {}

local function firstRobberyPosition(): Vector3?
	local markers = workspace:FindFirstChild("SlowFoodsMarkers")
	local anchor = markers and markers:FindFirstChild("StatusBillboardAnchor")
	return if anchor and anchor:IsA("BasePart") then anchor.Position else nil
end

local function spawnCFrame(plot: BasePart, player: Player): CFrame
	-- A small, stable offset per player so two players never stack on one point of a shared respawn.
	local seed = Random.new(player.UserId)
	-- (2026-12-23) at the tycoon's StartSpot: the wreck, the Foundry's open door and the press are all in view from there
	local start = PlotBuild.markerCFrame(plot.Name, "StartSpot")
	if start then
		return start * CFrame.new(seed:NextNumber(-3, 3), Config.SPAWN_HEIGHT, 0)
	end
	local offset = Vector3.new(seed:NextNumber(-12, 12), 0, seed:NextNumber(-12, 12))
	local at = plot.Position + Vector3.new(0, plot.Size.Y / 2 + Config.SPAWN_HEIGHT, 0) + offset
	local target = firstRobberyPosition()
	if target then
		return CFrame.lookAt(at, Vector3.new(target.X, at.Y, target.Z))
	end
	return CFrame.new(at)
end

local function assign(player: Player)
	local name = MapMath.pickPlot(Config.PLOT_ORDER, owner)
	if not name then
		return -- more players than plots: they spawn at the city spawn
	end
	owner[name] = player
	plotOf[player] = name
	player:SetAttribute("Plot", name)
end

local function onCharacter(player: Player, character: Model)
	local name = plotOf[player]
	local plot = name and plots:FindFirstChild(name)
	if not (plot and plot:IsA("BasePart")) then
		return
	end
	-- CharacterAdded fires before the character is parented into the world (measured 2026-11-30: a PivotTo then is
	-- undone by the spawn), so wait for it to arrive first.
	local deadline = os.clock() + 10
	while not character:IsDescendantOf(workspace) and os.clock() < deadline do
		character.AncestryChanged:Wait()
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not character:IsDescendantOf(workspace) then
		return
	end
	task.wait() -- one step after arriving, so the spawn's own placement has landed
	local cf = spawnCFrame(plot, player)
	pcall(function()
		player:RequestStreamAroundAsync(cf.Position, 2)
	end)
	if character.Parent ~= nil then
		character:PivotTo(cf)
	end
end

local function onPlayer(player: Player)
	assign(player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	local name = plotOf[player]
	if name and owner[name] == player then
		owner[name] = nil
	end
	plotOf[player] = nil
	-- somebody who came with every plot taken gets the one that is free now
	for _, waiting in Players:GetPlayers() do
		if name and waiting ~= player and not plotOf[waiting] then
			assign(waiting)
			break
		end
	end
end)

-- On any plot's plate (its footprint, up to 60 studs above it)?
local function onAPlot(position: Vector3): boolean
	for _, plot in plots:GetChildren() do
		if plot:IsA("BasePart") then
			local localPos = plot.CFrame:PointToObjectSpace(position)
			if math.abs(localPos.X) <= plot.Size.X / 2 and math.abs(localPos.Z) <= plot.Size.Z / 2
				and localPos.Y >= -2 and localPos.Y <= 60 then
				return true
			end
		end
	end
	return false
end

local function holdsWeapon(character: Model): boolean
	for _, child in character:GetChildren() do
		if child:IsA("Tool") and CollectionService:HasTag(child, WEAPON_TAG) then
			return true
		end
	end
	return false
end

local function shield(character: Model, on: boolean)
	local existing = character:FindFirstChild(SHIELD)
	if on and not existing then
		local field = Instance.new("ForceField")
		field.Name = SHIELD
		field.Visible = false
		field.Parent = character
	elseif not on and existing then
		existing:Destroy()
	end
end

local tick = 0
while true do
	task.wait(0.25)
	tick += 1
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character and root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			local stars = tonumber(player:GetAttribute("WantedStars")) or 0
			local safe = stars <= 0 and onAPlot(root.Position) and not holdsWeapon(character)
			shield(character, safe)
			player:SetAttribute("PlotSafe", safe)
			if tick % 4 == 0 then
				local p = root.Position
				player:SetAttribute("MapPos", Vector3.new(math.round(p.X), math.round(p.Y), math.round(p.Z)))
			end
		end
	end
	-- crew members on a plot (2026-12-17 night, picker "Feud on any hit": bases stay safe): no rival player or crew may
	-- hurt or target one there (Crew.Rivals, canDamageHumanoid); police and gangs as before
	for _, model in CollectionService:GetTagged("Enemy") do
		local root = model:GetAttribute("Faction") == "Crew" and model:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local safe = onAPlot(root.Position) or nil
			if model:GetAttribute("PlotSafe") ~= safe then
				model:SetAttribute("PlotSafe", safe)
			end
		end
	end
end

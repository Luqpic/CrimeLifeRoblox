--!strict
-- Street ATMs (Phase 1, 2026-11-30; picker "Wire them, off the map"). The five ATMs standing in Workspace.Map.Props
-- become quick robs: the heist ATM prompt ("Rob ATM machine", so InteractionAnimations plays the grab and locks the
-- player in place), held for its full time, pays Config.STREET_ATM.CASH straight into Cash and 1 star of heat, then
-- the ATM sleeps for COOLDOWN seconds. Nothing is added to the world but the prompt; no highlight (2026-11-30 rule).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.CityMap.Config)
local carryState = require(ReplicatedStorage.SharedSystems.CarryState)
local currency = require(ServerScriptService.PlayerData.CurrencyService)
local WantedService = require(ServerScriptService.Wanted.WantedService)
local Economy = require(ReplicatedStorage.Tycoon.Economy)
local HeistEvents = require(ServerScriptService.Heist.Services.HeistEvents)
local template = ReplicatedStorage.HeistShared.PromptTemplates.RobATMPrompt :: ProximityPrompt
local ATM = Config.STREET_ATM

local holdStarted: { [ProximityPrompt]: { [Player]: number } } = {}

local function hostOf(atm: Model): BasePart?
	local sound = atm:FindFirstChild("ATMRobSound", true)
	local host = sound and sound.Parent
	return if host and host:IsA("BasePart") then host else atm:FindFirstChildWhichIsA("BasePart", true)
end

local function wire(atm: Model)
	local host = hostOf(atm)
	if not host then
		return
	end
	local prompt = template:Clone()
	prompt.Name = "StreetATMPrompt"
	prompt.Parent = host
	local starts: { [Player]: number } = {}
	local ends: { [Player]: number } = {}
	holdStarted[prompt] = starts
	holdStarted[ends :: any] = ends

	prompt.PromptButtonHoldBegan:Connect(function(player)
		starts[player] = os.clock()
		ends[player] = nil
	end)
	-- The server sees HoldEnded just before Triggered (measured 2026-11-30), so the end is recorded, not cleared.
	prompt.PromptButtonHoldEnded:Connect(function(player)
		ends[player] = os.clock()
	end)
	prompt.Triggered:Connect(function(player)
		local began, ended = starts[player], ends[player]
		starts[player], ends[player] = nil, nil
		-- The hold is measured here, not trusted from the client: begun, and held the full time before release.
		local heldFor = (ended or os.clock()) - (began or math.huge)
		if not began or heldFor < prompt.HoldDuration - 0.5 then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not (root and root:IsA("BasePart") and humanoid and humanoid.Health > 0) then
			return
		end
		if (root.Position - host.Position).Magnitude > ATM.REACH then
			return
		end
		if carryState:IsCarrying(player) then
			return
		end
		if (tonumber(atm:GetAttribute("ReadyAt")) or 0) > workspace:GetServerTimeNow() then
			return
		end
		atm:SetAttribute("ReadyAt", workspace:GetServerTimeNow() + ATM.COOLDOWN)
		prompt.Enabled = false
		local paid = currency:City(player.UserId, Economy.ATM_SECONDS, ATM.CASH)
		HeistEvents.fire("atm", "Street", player, paid) -- (Goldie doubles one, Crew.RosterService)
		WantedService.addHeat(player, ATM.HEAT, "street_atm")
		local sound = host:FindFirstChild("ATMRobSound")
		if sound and sound:IsA("Sound") then
			sound:Play()
		end
		local burst = host:FindFirstChild("CashBurstEmitter")
		if burst and burst:IsA("ParticleEmitter") then
			burst:Emit(20)
		end
		-- (2026-12-21, Combat.AnimeFX v2) the anime cash pop every client sees
		require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).at(
			(if host:IsA("BasePart") then host.Position else atm:GetPivot().Position) + Vector3.new(0, 2, 0), "CashPop", nil, 4)
		task.delay(ATM.COOLDOWN, function()
			prompt.Enabled = true
		end)
	end)
end

for _, atm in workspace.Map.Props:GetChildren() do
	if atm:IsA("Model") and atm:GetAttribute("StreetATM") then
		wire(atm)
	end
end

Players.PlayerRemoving:Connect(function(player)
	for _, starts in holdStarted do
		starts[player] = nil
	end
end)

--!strict
-- A prompt that opens one of the new heist puzzles (Heist.Services.HeistPuzzles) and runs onSolved(player) the first
-- time a robber solves it in a robbery (2026-11-30; casino computers 2 and 3: wire splice and pattern memory, picker
-- "Bank and casino, fixed"). The prompt sits on the model's part nearest its pivot (as MasterComputer's), is on only
-- while the robbery is Active and until solved, and refuses a non-participant or a player carrying loot through
-- onRefused.
local ServerScriptService = game:GetService("ServerScriptService")

local HeistPuzzles = require(ServerScriptService.Heist.Services.HeistPuzzles)

local PuzzlePrompt = {}
PuzzlePrompt.__index = PuzzlePrompt

local function attachPart(model: Model): BasePart
	local pivot = model:GetPivot().Position
	local best, bestDistance = nil, math.huge
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local distance = (d.Position - pivot).Magnitude
			if distance < bestDistance then
				best, bestDistance = d, distance
			end
		end
	end
	assert(best, "PuzzlePrompt requires a BasePart in " .. model:GetFullName())
	return best
end

-- deps = { bank, preset (a HeistPuzzles.PRESETS name), objectText, onSolved(player), onRefused(player, reason)?,
-- isBlocked(player)?, onAttemptStart(player)? }
function PuzzlePrompt.new(model: Model, deps)
	assert(deps.bank and deps.preset and deps.onSolved, "PuzzlePrompt requires bank, preset, onSolved")
	local part = attachPart(model)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PuzzlePrompt"
	prompt.ActionText = "Hack"
	prompt.ObjectText = deps.objectText or "Computer"
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = part
	local self = setmetatable({
		model = model,
		part = part,
		prompt = prompt,
		bank = deps.bank,
		preset = deps.preset,
		deps = deps,
		solved = false,
	}, PuzzlePrompt)
	self._conn = prompt.Triggered:Connect(function(player)
		self:_onTriggered(player)
	end)
	return self
end

function PuzzlePrompt:_refuse(player: Player, reason: string)
	if self.deps.onRefused then
		self.deps.onRefused(player, reason)
	end
end

function PuzzlePrompt:_onTriggered(player: Player)
	if self.solved or self.bank:GetState() ~= "Active" or HeistPuzzles.isBusy(player) then
		return
	end
	if not self.bank:IsParticipant(player) then
		self:_refuse(player, "not_participant")
		return
	end
	if self.deps.isBlocked and self.deps.isBlocked(player) then
		self:_refuse(player, "carrying_supplies")
		return
	end
	if self.deps.onAttemptStart then
		pcall(self.deps.onAttemptStart, player)
	end
	HeistPuzzles.start(player, self.preset, self.part, function(solver)
		if self.solved then
			return
		end
		self.solved = true
		self.prompt.Enabled = false
		-- (2026-12-21, Combat.AnimeFX v2) the anime "solved" burst on the terminal, seen by the crew
		pcall(function()
			local part = self.prompt.Parent
			if part and part:IsA("BasePart") then
				require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).at(
					part.Position + Vector3.new(0, 1.5, 0), "Solved", nil, 4)
			end
		end)
		self.deps.onSolved(solver)
	end, function()
		return not self.solved and self.bank:GetState() == "Active"
	end)
end

function PuzzlePrompt:OnSessionStart()
	self.solved = false
	self.prompt.Enabled = true
end

function PuzzlePrompt:Seal()
	self.prompt.Enabled = false
end

function PuzzlePrompt:Rearm()
	self.solved = false
	self.prompt.Enabled = false
end

function PuzzlePrompt:Destroy()
	if self._conn then
		self._conn:Disconnect()
		self._conn = nil
	end
	self.prompt:Destroy()
end

return PuzzlePrompt

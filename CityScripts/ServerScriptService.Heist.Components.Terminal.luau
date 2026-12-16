--!strict
local Terminal = {}
Terminal.__index = Terminal

local DEBOUNCE_SECONDS = 0.5

-- Pure so the security rules are unit-testable. Every condition is checked on
-- the server; the ProximityPrompt's own distance test lives on the client.
function Terminal.validate(bank, distance: number, maxDistance: number, alreadyPressed: boolean): (boolean, string?)
	if bank:GetState() ~= "Active" then return false, "inactive" end
	if alreadyPressed then return false, "already_pressed" end
	if type(distance) ~= "number" or distance > maxDistance then return false, "too_far" end
	return true
end

local function defaultMeasure(part: BasePart, player): number
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return math.huge end
	return (root.Position - part.Position).Magnitude
end

-- A terminal opens no gate itself: the single shared lobby barrier retracts
-- only when BOTH terminals are lit, wired off BankInstance.TerminalsChanged
-- (Task 14). deps = {config, bank}.
function Terminal.new(part: BasePart, deps)
	assert(part and part:IsA("BasePart"), "Terminal requires a BasePart")
	local id = part:GetAttribute("TerminalId")
	assert(id == 1 or id == 2, "Terminal " .. part:GetFullName() .. " needs TerminalId 1 or 2")

	local self = setmetatable({
		part = part,
		id = id,
		config = deps.config,
		bank = deps.bank,
		measure = deps.measure or defaultMeasure,
		maxDistance = 12,
		_lastPress = {},
		_prompt = nil,
		_conn = nil,
	}, Terminal)

	local prompt = part:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Activate"
		prompt.ObjectText = "Terminal " .. tostring(id)
		prompt.HoldDuration = 0.4
		prompt.RequiresLineOfSight = false
		prompt.MaxActivationDistance = self.maxDistance
		prompt.Parent = part
	end
	self._prompt = prompt
	self.maxDistance = prompt.MaxActivationDistance

	-- New puzzles (2026-11-30, picker "Bank and casino, fixed"): with deps.terminalPuzzle(player, id, part, done) the
	-- prompt opens the terminal's puzzle (Terminal 1 wire splice, Terminal 2 pattern memory, HeistServer) and done()
	-- presses it (Press re-checks everything). Without it, the prompt presses at once as before.
	self.puzzle = deps.terminalPuzzle
	self._conn = prompt.Triggered:Connect(function(player)
		if self.puzzle then
			local ok = Terminal.validate(self.bank, self.measure(self.part, player), self.maxDistance, self.bank:IsTerminalPressed(self.id))
			if ok then
				self.puzzle(player, self.id, self.part, function()
					self:Press(player)
				end)
			end
		else
			self:Press(player)
		end
	end)

	return self
end

function Terminal:Press(player): (boolean, string?)
	local now = os.clock()
	local last = self._lastPress[player]
	if last and (now - last) < DEBOUNCE_SECONDS then
		return false, "debounced"
	end
	self._lastPress[player] = now

	local alreadyPressed = self.bank:IsTerminalPressed(self.id)
	local distance = self.measure(self.part, player)
	local ok, reason = Terminal.validate(self.bank, distance, self.maxDistance, alreadyPressed)
	if not ok then return false, reason end

	if not self.bank:SetTerminal(self.id) then
		return false, "already_pressed"
	end
	-- done: no "Activate" left on a lit terminal that would open nothing (2026-12-16 Bank playtest); Rearm brings it back
	if self._prompt then
		self._prompt.Enabled = false
	end

	-- Pre-placed Sound (spec addendum, 2026-08-28) -- referenced by explicit
	-- path, never constructed here.
	local soundOk, soundErr = pcall(function() self.part.ButtonClickSound:Play() end)
	if not soundOk then warn("[Terminal] ButtonClickSound play failed: " .. tostring(soundErr)) end

	-- A terminal does NOT open a gate. There is one shared lobby barrier, and it
	-- retracts only when BOTH terminals are lit; HeistServer wires that off
	-- BankInstance.TerminalsChanged. See spec section 5.1.
	return true
end

function Terminal:Seal()
	if self._prompt then self._prompt.Enabled = false end
end

function Terminal:Rearm()
	if self._prompt then self._prompt.Enabled = true end
	self._lastPress = {}
end

function Terminal:Destroy()
	if self._conn then self._conn:Disconnect() end
	self._conn = nil
end

return Terminal

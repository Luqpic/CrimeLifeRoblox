--!strict
local Players = game:GetService("Players")

local DeathVolume = {}
DeathVolume.__index = DeathVolume

local DEBOUNCE_SECONDS = 3.0

function DeathVolume.new(part: BasePart, deps)
	assert(part and part:IsA("BasePart"), "DeathVolume requires a BasePart")
	local self = setmetatable({
		part = part,
		config = deps.config,
		bank = deps.bank,
		onContact = deps.onContact or function() end,
		_sealed = false,
		_last = {},
		_conn = nil,
	}, DeathVolume)

	-- Touched is adequate here: the volume is large and falling into it is
	-- unambiguous, unlike a thin laser plane.
	self._conn = part.Touched:Connect(function(hit)
		local model = hit:FindFirstAncestorOfClass("Model")
		local player = model and Players:GetPlayerFromCharacter(model)
		if player then
			self:_handle(player)
		elseif model and not self._sealed then
			self:_handleNpc(model)
		end
	end)

	return self
end

function DeathVolume:_handle(player)
	if self._sealed then return end
	if self.bank:GetState() ~= "Active" then return end

	local now = os.clock()
	local last = self._last[player]
	if last and (now - last) < DEBOUNCE_SECONDS then return end
	self._last[player] = now

	local ok, err = pcall(self.onContact, player)
	if not ok then warn("[DeathVolume] onContact failed: " .. tostring(err)) end
end

-- An NPC that falls in (2026-12-16 Bank playtest: a timed police officer stood in the pit for good, holding a place in
-- its wave) dies like a robber would, so the wave can send another. A crew member is its owner's rescue's (put beside).
function DeathVolume:_handleNpc(model: Model)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or model:GetAttribute("Faction") == "Crew" then
		return
	end
	humanoid.Health = 0
end

function DeathVolume:Seal()
	self._sealed = true
end

function DeathVolume:Rearm()
	self._sealed = false
	self._last = {}
end

function DeathVolume:Destroy()
	if self._conn then self._conn:Disconnect() end
	self._conn = nil
end

return DeathVolume

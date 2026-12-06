--!strict
-- CasinoCamera (2026-11-28, developer picker "Security cameras"): a security camera on the casino's walls.
-- The head sweeps its yaw SweepDegrees either side of BaseYaw over SweepPeriod seconds. The sweep is a pure function
-- of server time (yawAt), so the client draws it from the model's attributes with nothing replicated per frame.
-- While a robbery is Active, Update() looks for watched players (this robbery's participants, or anyone wanted) inside
-- the cone (CameraHalfAngle) within CameraRange with a clear line from the lens; a player Stealth would not notice at
-- that distance (crouched among cover) is not seen. A sighting calls onSpotted(player, self) at most once a
-- CameraCooldown per player. The camera's wall plate (HackBox) carries a held prompt (server-timed), reachable from
-- the floor below (model attribute HackReach, studs), that blinds it for CameraBlindSeconds (attribute BlindUntil,
-- server time, which the client also reads). Head is a part or a model (2026-11-30: a Creator Store camera whose
-- head model turns about its pivot, the Spin joint).
--
-- deps = {config, bank, now?, players?, watched(player)->boolean, noticeRange(player, normal)->number,
--   clearLine?(origin, target, ignore)->boolean, onSpotted(player, camera), onHacked?(player, camera)}
local Players = game:GetService("Players")

local CasinoCamera = {}
CasinoCamera.__index = CasinoCamera

local HOLD_TOLERANCE = 0.2

-- Pure: the head's yaw (degrees) at server time t.
function CasinoCamera.yawAt(baseYaw: number, sweepDegrees: number, period: number, t: number): number
	return baseYaw + sweepDegrees * math.sin(2 * math.pi * t / period)
end

-- Pure: the camera's look direction for a yaw and pitch (degrees), as CFrame.fromOrientation builds it.
function CasinoCamera.lookOf(yawDeg: number, pitchDeg: number): Vector3
	return CFrame.fromOrientation(math.rad(pitchDeg), math.rad(yawDeg), 0).LookVector
end

-- Pure: is `target` inside the cone from `origin`?
function CasinoCamera.inCone(origin: Vector3, look: Vector3, halfAngle: number, range: number, target: Vector3): boolean
	local d = target - origin
	local dist = d.Magnitude
	if dist > range or dist < 1e-3 then return dist < 1e-3 end
	local cos = math.clamp(look:Dot(d / dist), -1, 1)
	return math.deg(math.acos(cos)) <= halfAngle
end

local function defaultClearLine(origin: Vector3, target: Vector3, ignore: { Instance }): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local hit = workspace:Raycast(origin, target - origin, params)
	return hit == nil
end

function CasinoCamera.new(model: Model, deps)
	assert(model and model:IsA("Model"), "CasinoCamera requires a Model")
	assert(deps and deps.config and deps.bank, "CasinoCamera requires config and bank")
	assert(type(deps.onSpotted) == "function", "CasinoCamera requires onSpotted")
	local head = model:FindFirstChild("Head") :: PVInstance
	local box = model:FindFirstChild("HackBox", true) :: BasePart
	assert(head and box and box:IsA("BasePart"), "CasinoCamera requires a Head and a HackBox part")
	local config = deps.config
	model:SetAttribute("SweepDegrees", config.CameraSweepDegrees)
	model:SetAttribute("SweepPeriod", config.CameraSweepPeriod)
	model:SetAttribute("BlindUntil", 0)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "HackCameraPrompt"
	prompt.ActionText = "Hack Camera"
	prompt.ObjectText = "Security Camera"
	prompt.HoldDuration = config.CameraHackHold
	prompt.MaxActivationDistance = model:GetAttribute("HackReach") or 8
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.Enabled = false
	prompt.Parent = box

	local self = setmetatable({
		model = model,
		head = head,
		box = box,
		prompt = prompt,
		config = config,
		bank = deps.bank,
		now = deps.now or function() return workspace:GetServerTimeNow() end,
		players = deps.players or function() return Players:GetPlayers() end,
		watched = deps.watched or function() return true end,
		noticeRange = deps.noticeRange or function(_, normal) return normal end,
		clearLine = deps.clearLine or defaultClearLine,
		onSpotted = deps.onSpotted,
		onHacked = deps.onHacked,
		baseYaw = model:GetAttribute("BaseYaw") or 0,
		pitch = model:GetAttribute("Pitch") or -25,
		_lastSpotted = {},
		_holdBegan = {},
		_conns = {},
	}, CasinoCamera)
	-- seen from the head's pivot (the joint it turns about)
	self.origin = head:GetPivot().Position
	table.insert(self._conns, prompt.PromptButtonHoldBegan:Connect(function(player) self._holdBegan[player] = os.clock() end))
	table.insert(self._conns, prompt.Triggered:Connect(function(player) self:_onTriggered(player) end))
	return self
end

function CasinoCamera:IsBlind(): boolean
	return (self.model:GetAttribute("BlindUntil") or 0) > self.now()
end

function CasinoCamera:LookAt(t: number): Vector3
	local yaw = CasinoCamera.yawAt(self.baseYaw, self.config.CameraSweepDegrees, self.config.CameraSweepPeriod, t)
	return CasinoCamera.lookOf(yaw, self.pitch)
end

function CasinoCamera:_onTriggered(player)
	local began = self._holdBegan[player]
	self._holdBegan[player] = nil
	if not began or os.clock() - began < self.config.CameraHackHold - HOLD_TOLERANCE then return end
	if self.bank:GetState() ~= "Active" then return end
	self.model:SetAttribute("BlindUntil", self.now() + self.config.CameraBlindSeconds)
	if self.onHacked then
		local ok, err = pcall(self.onHacked, player, self)
		if not ok then warn("[CasinoCamera] onHacked failed: " .. tostring(err)) end
	end
end

-- Called from the casino heartbeat.
function CasinoCamera:Update()
	if self.bank:GetState() ~= "Active" or self:IsBlind() then return end
	local t = self.now()
	local look = self:LookAt(t)
	local range = self.config.CameraRange
	for _, player in ipairs(self.players()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- CameraHidden: crouched next to Whisper (Crew.CrewAbilities, 2026-12-06)
		if humanoid and humanoid.Health > 0 and root and self.watched(player)
			and not (typeof(player) == "Instance" and player:GetAttribute("CameraHidden"))
		then
			local last = self._lastSpotted[player]
			if not last or t - last >= self.config.CameraCooldown then
				local target = root.Position + Vector3.new(0, 1, 0)
				local dist = (target - self.origin).Magnitude
				if CasinoCamera.inCone(self.origin, look, self.config.CameraHalfAngle, range, target)
					and dist <= self.noticeRange(player, range)
					and self.clearLine(self.origin, target, { self.model, character })
				then
					self._lastSpotted[player] = t
					local ok, err = pcall(self.onSpotted, player, self)
					if not ok then warn("[CasinoCamera] onSpotted failed: " .. tostring(err)) end
				end
			end
		end
	end
end

function CasinoCamera:OnSessionStart()
	table.clear(self._lastSpotted)
	table.clear(self._holdBegan)
	self.model:SetAttribute("BlindUntil", 0)
	self.prompt.Enabled = true
end

function CasinoCamera:Seal()
	self.prompt.Enabled = false
	self.model:SetAttribute("BlindUntil", 0)
end

function CasinoCamera:Forget(player)
	self._lastSpotted[player] = nil
	self._holdBegan[player] = nil
end

function CasinoCamera:Destroy()
	for _, c in self._conns do c:Disconnect() end
	table.clear(self._conns)
	self.prompt:Destroy()
end

return CasinoCamera

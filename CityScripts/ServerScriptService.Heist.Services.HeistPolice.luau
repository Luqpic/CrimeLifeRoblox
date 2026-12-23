-- HeistPolice: the police a big robbery calls INTO the building (heist police and Bank guards, 2026-11-20;
-- developer decisions 1 and 3, the controller's squad hold).
--
-- A bank component (BankInstance's OnSessionStart / Seal / Rearm) of the Bank and NewsStation; Update() runs on the
-- location's heartbeat and acts once a HEIST_POLICE_TICK. `plan` (the location Config's HeistPolice) sends waves from
-- the session's start: plan.count officers at plan.first seconds, then plan.more every plan.every seconds, never more
-- than plan.cap of the plan alive. The Bank's `vaultPlan` (HeistPoliceVault) does the same from the vault door's
-- opening (OnVaultOpened, once a session), and so does its `goldPlan` (HeistPoliceGold, 2026-11-21: normal police at
-- the gold room's own markers, steered like the timed plan). A wave goes only while a robber is inside (a participant, or a wanted
-- player, in the building); a wave due with nobody inside is skipped, and dead officers wait for the next wave.
--
-- Officers come from PoliceDispatcher.spawnLoose, so they look, fight, count and pay like police (faction Police,
-- witnesses, "seen"); they stand up at the location's HeistPoliceSpawn markers in turn, and their target filter is
-- this robbery's participants and wanted players inside the building, never bystanders. Each tick the ones without
-- a target are sent toward the robber nearest the first marker, when a path from that marker leads there (one path
-- check a tick: an unreachable robber, past the Bank's obby pit, costs no path per officer). They share POLICE_CAP
-- with the star squads: a wave takes only free room (PoliceDispatcher.room, re-checked per officer) and moves no
-- squad officer, and the squads count them as taken room. Seal removes every one; the getaway is the squads' job.
--
-- plan.byCar (Gas2Go, SlowFoods; 2026-12-22 evening, developer: "When Polices appear, make them drive up to you with a
-- police car, not spawned out of nowhere"): a wave comes down the road in a police car (PoliceDispatcher.sendBackup),
-- counts and is steered from when it gets out, and is let go of at Seal (it walks back and drives off, as radio backup
-- does) instead of removed. No car free: at the markers, as before.
--
-- holdsSquad(player), registered with PoliceDispatcher.addSquadHold: until the first wave is due, the star squad of
-- a participant or of anyone in the building waits (the stars and the HUD still rise at the alarm). It is also an
-- active robbery for WantedService (the held robber counts as seen), so those stars do not drain while the police
-- wait: the Bank's trigger player is no participant until the vault teleporter, and nobody would see them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.Wanted.Constants)
local CALL_SEARCH = 25 -- seconds a called officer searches toward its goal (Call)
local EditRig = require(ServerScriptService.Heist.EditRig)
local STATE = require(ServerScriptService.Enemy.Scripts.EnemyAI).State

local HeistPolice = {}
HeistPolice.__index = HeistPolice

-- Pure: the waves of `plan` due `elapsed` seconds after it started.
function HeistPolice.wavesDue(plan, elapsed: number): number
	if elapsed < plan.first then
		return 0
	end
	return 1 + math.floor((elapsed - plan.first) / plan.every)
end

-- Pure: the officers wave `index` (1 = the first) sends, with `alive` of the plan up and `room` free under POLICE_CAP.
function HeistPolice.waveSize(plan, index: number, alive: number, room: number): number
	local size = if index == 1 then plan.count else plan.more
	return math.max(0, math.min(size, plan.cap - alive, room))
end

-- The location's spawn markers named <prefix><n> (default HeistPoliceSpawn), in name order. Each takes its Edit rig
-- (EditRig: the officer the developer sees there in Edit; the marker moves to it and it leaves the world).
function HeistPolice.markersIn(folder: Instance, prefix: string?): { BasePart }
	local pattern = "^" .. (prefix or "HeistPoliceSpawn") .. "%d+$"
	local markers = {}
	for _, child in folder:GetChildren() do
		if child:IsA("BasePart") and string.match(child.Name, pattern) then
			EditRig.take(child)
			table.insert(markers, child)
		end
	end
	table.sort(markers, function(a, b)
		return a.Name < b.Name
	end)
	return markers
end

-- A plan's markers: the sides' markers taken in turn (A1, B1, A2, B2, ...), each remembered with its side's first
-- marker, the point its officers are steered from.
local function sides(entry, lists: { { BasePart } })
	entry.markers, entry.sideOf, entry.next = {}, {}, 0
	local longest = 0
	for _, list in lists do
		longest = math.max(longest, #list)
	end
	for i = 1, longest do
		for _, list in lists do
			if list[i] then
				table.insert(entry.markers, list[i])
				entry.sideOf[list[i]] = list[1]
			end
		end
	end
end

-- deps: bank, plan, vaultPlan (optional), markers, innerMarkers (optional: a second side for the timed plan),
-- vaultMarkers and vaultFilter(player) (optional: the vault plan's own markers and an extra test for its targets),
-- goldPlan and goldMarkers (optional, together: the gold room plan, 2026-11-21),
-- isInside(player); seams: now, spawn, room, reaches, players, wait, addSquadHold, addActiveRobbery.
HeistPolice.REACH_MEMORY = 20 -- s a side's failed path check keeps new officers off it

function HeistPolice.new(deps)
	local dispatcher = require(ServerScriptService.Wanted.PoliceDispatcher)
	assert(deps.markers and #deps.markers > 0, "HeistPolice needs at least one HeistPoliceSpawn marker")
	local self = setmetatable({
		bank = deps.bank,
		isInside = deps.isInside,
		now = deps.now or os.clock,
		spawn = deps.spawn or dispatcher.spawnLoose,
		sendCar = deps.sendCar or dispatcher.sendBackup,
		room = deps.room or dispatcher.room,
		reaches = deps.reaches or dispatcher._reaches,
		players = deps.players or function() return Players:GetPlayers() end,
		wait = deps.wait or task.wait,
		_timed = { plan = deps.plan, officers = {}, fired = 0 },
		_vault = if deps.vaultPlan then { plan = deps.vaultPlan, officers = {}, fired = 0 } else nil,
		_gold = if deps.goldPlan then { plan = deps.goldPlan, officers = {}, fired = 0 } else nil,
		_nextTick = 0,
		_origin = setmetatable({}, { __mode = "k" }), -- [officer] = the first marker of the side it stood up on
		_drove = setmetatable({}, { __mode = "k" }), -- [officer] = its own preferredRangeFraction: came by car
		_steerTurn = 0,
		_steering = false,
		_reach = {}, -- [a side's first marker] = { ok, at }: its last path check to a robber (_steer)
		_insideAtStart = {}, -- [player] = true: inside the building when this session started
		_session = 0, -- bumped by every clear: a wave still sending from an earlier session stops
	}, HeistPolice)
	self._plans = { self._timed, self._vault, self._gold }
	self._filter = function(player)
		return self:mayTarget(player)
	end
	-- The timed plan's officers take the sides in turn (the Bank: before the obby pit, then after it; developer,
	-- 2026-11-20 morning). The vault plan stands at its own markers when it has them (the Bank's lobby: the armed police
	-- stay upstairs so the vault is not crowded), fights only players vaultFilter allows, keeps plan.patrolRadius and is
	-- never steered.
	sides(self._timed, { deps.markers, deps.innerMarkers or {} })
	self._timed.filter = self._filter
	local vault = self._vault
	if vault then
		if deps.vaultMarkers and #deps.vaultMarkers > 0 then
			sides(vault, { deps.vaultMarkers })
			vault.steer = false
		else
			sides(vault, { deps.markers, deps.innerMarkers or {} })
		end
		local vaultFilter = deps.vaultFilter
		vault.filter = if vaultFilter
			then function(player)
				return self:mayTarget(player) and vaultFilter(player) == true
			end
			else self._filter
	end
	local gold = self._gold
	if gold then
		assert(deps.goldMarkers and #deps.goldMarkers > 0, "HeistPolice's gold plan needs HeistPoliceGoldSpawn markers")
		sides(gold, { deps.goldMarkers })
		gold.filter = self._filter
	end
	local function holds(player)
		return self:holdsSquad(player)
	end
	;(deps.addSquadHold or dispatcher.addSquadHold)(holds)
	;(deps.addActiveRobbery or require(ServerScriptService.Wanted.WantedService).addActiveRobbery)(holds)
	return self
end

-- This robbery's participants anywhere, and wanted players inside the building.
function HeistPolice:mayTarget(player): boolean
	return self.bank:IsParticipant(player)
		or ((player:GetAttribute("WantedStars") or 0) >= 1 and self.isInside(player) == true)
end

-- Held until the first wave: this robbery's participants and whoever was inside when it started (the Bank's trigger
-- player is a participant only from the vault teleporter); not a wanted player who walks in later (review I1).
function HeistPolice:holdsSquad(player): boolean
	local started = self._timed.startedAt
	return started ~= nil
		and self.bank:GetState() == "Active"
		and self.now() - started < self._timed.plan.first
		and (self.bank:IsParticipant(player) or self._insideAtStart[player] == true)
end

function HeistPolice:_clear()
	for _, entry in self._plans do
		for _, ai in entry.officers do
			if self._drove[ai] then
				ai.config.preferredRangeFraction = self._drove[ai]
			elseif not ai.destroyed then
				ai:destroy()
			end
		end
		entry.officers, entry.startedAt, entry.fired = {}, nil, 0
	end
	self._insideAtStart = {}
	self._reach = {}
	self._session += 1
end

function HeistPolice:OnSessionStart()
	self:_clear()
	self._timed.startedAt = self.now()
	for _, player in self.players() do
		if self.isInside(player) == true then
			self._insideAtStart[player] = true
		end
	end
end

function HeistPolice:Seal()
	self:_clear()
end

function HeistPolice:Rearm()
	self:_clear()
end

-- The Bank's vault door has opened (HeistServer's once-a-session latch): the vault and gold room plans start now.
function HeistPolice:OnVaultOpened()
	if self.bank:GetState() ~= "Active" then
		return
	end
	for _, entry in { self._vault, self._gold } do
		if not entry.startedAt then
			entry.startedAt = self.now()
			self._nextTick = 0
		end
	end
end

-- Live officers of a plan; the dead and the removed leave its list.
function HeistPolice:_alive(entry): number
	local officers = entry.officers
	for i = #officers, 1, -1 do
		if officers[i].destroyed or officers[i].state == STATE.Dead then
			table.remove(officers, i)
		end
	end
	return #officers
end

-- A wave of the plan (index: its wave number), or a call (`size` officers up to `cap` alive, heading for `goal`).
-- `suspect`: the robber a plan.byCar wave drives up to.
function HeistPolice:_sendWave(entry, index: number?, size: number?, cap: number?, goal: Vector3?, suspect: Player?)
	cap = cap or entry.plan.cap
	local n = if size
		then math.max(0, math.min(size, (cap :: number) - self:_alive(entry), self.room()))
		else HeistPolice.waveSize(entry.plan, index :: number, self:_alive(entry), self.room())
	if n <= 0 then
		return
	end
	local session = self._session
	if entry.plan.byCar and suspect and self.sendCar(entry.plan.template, n, suspect, function(ai)
		if self._session ~= session then
			return -- (the robbery is over: radio backup like any other)
		end
		self._drove[ai] = ai.config.preferredRangeFraction
		self._origin[ai] = entry.sideOf[entry.markers[1]]
		ai.config.preferredRangeFraction = entry.plan.preferredRangeFraction or self._drove[ai]
		table.insert(entry.officers, ai)
	end) then
		return
	end
	task.spawn(function()
		for _ = 1, n do
			-- Re-checked per officer: a squad or the other plan may have taken the room since, or the session may have
			-- been cleared while this wave waited a frame (review minor 4).
			if self._session ~= session or self.bank:GetState() ~= "Active" or self.room() <= 0 or self:_alive(entry) >= cap then
				break
			end
			-- the next marker in turn, skipping a side whose last path check found no way to a robber (2026-12-17 night,
			-- open B10: the Bank's inner side stood its officers behind a closed gate, idle 28 to 39 studs from the robber)
			local marker
			for _ = 1, #entry.markers do
				entry.next = entry.next % #entry.markers + 1
				local known = self._reach[entry.sideOf[entry.markers[entry.next]]]
				if not (known and not known.ok and self.now() - known.at < HeistPolice.REACH_MEMORY) then
					marker = entry.markers[entry.next]
					break
				end
			end
			marker = marker or entry.markers[entry.next] -- (every side cut off: as before)
			local scatter = Constants.HEIST_POLICE_SCATTER
			local position = marker.Position
				+ Vector3.new((math.random() * 2 - 1) * scatter, 0, (math.random() * 2 - 1) * scatter)
			local _, ai = self.spawn(entry.plan.template, position, entry.filter)
			if ai then
				table.insert(entry.officers, ai)
				self._origin[ai] = entry.sideOf[marker]
				if entry.plan.patrolRadius then
					ai.patrolRadius = entry.plan.patrolRadius -- EnemyAI wanders this far from where it stood up
				end
				if entry.plan.preferredRangeFraction then
					-- Store police (2026-11-20): this officer closes in to this share of its engage range (its own config).
					ai.config.preferredRangeFraction = entry.plan.preferredRangeFraction
				end
				if goal then
					ai:investigate(goal)
					-- long enough to get there: the 5 s default search ran out halfway across the casino floor and they
					-- went back to patrolling their door (measured 2026-12-03: 100 -> 40 studs, then Patrol)
					ai.searchUntil = os.clock() + CALL_SEARCH
				end
			end
			self.wait() -- one officer a frame
		end
	end)
end

-- Called police (2026-12-03, developer: "when I rob teh casino, more polices show up as I hack the computers"; picker
-- "Escalate 2, 3, then 4"): `n` more of the timed plan, now, at its markers, heading for `goal`; the timed plan's
-- callCap (else its cap) bounds them with its waves, and POLICE_CAP's room as ever. Only during the robbery.
function HeistPolice:Call(n: number, goal: Vector3?)
	if self.bank:GetState() ~= "Active" then
		return
	end
	local plan = self._timed.plan
	self:_sendWave(self._timed, nil, n, plan.callCap or plan.cap, goal)
end

-- Officers with no target head for the robber nearest their side's first marker, when a path from that marker leads
-- there: one side a tick, in turn (one path check a tick); a plan that is not steered is left alone.
function HeistPolice:_steer(robbers: { BasePart })
	if self._steering then
		return
	end
	local idleBySide, sideList = {}, {}
	for _, entry in self._plans do
		if entry.steer ~= false then
			for _, ai in entry.officers do
				local side = self._origin[ai]
				if side and not ai.destroyed and (ai.state == STATE.Patrol or ai.state == STATE.Search) then
					if not idleBySide[side] then
						idleBySide[side] = {}
						table.insert(sideList, side)
					end
					table.insert(idleBySide[side], ai)
				end
			end
		end
	end
	if #sideList == 0 then
		return
	end
	table.sort(sideList, function(a, b)
		return a.Name < b.Name
	end)
	self._steerTurn = self._steerTurn % #sideList + 1
	local side = sideList[self._steerTurn]
	local idle = idleBySide[side]
	local from = side.Position
	local goal, best = nil, math.huge
	for _, root in robbers do
		local d = (root.Position - from).Magnitude
		if d < best then
			goal, best = root.Position, d
		end
	end
	self._steering = true
	task.spawn(function()
		local ok, reaches = pcall(self.reaches, from, goal)
		self._steering = false
		self._reach[side] = { ok = ok and reaches == true, at = self.now() }
		if ok and reaches then
			for _, ai in idle do
				if not ai.destroyed then
					ai:investigate(goal)
				end
			end
		end
	end)
end

function HeistPolice:Update()
	local now = self.now()
	if now < self._nextTick or self.bank:GetState() ~= "Active" then
		return
	end
	self._nextTick = now + Constants.HEIST_POLICE_TICK
	local robbers = {}
	local suspect = nil -- (the first of them: a plan.byCar wave drives up to them)
	for _, player in self.players() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and humanoid.RootPart and self.isInside(player) == true and self:mayTarget(player) then
			table.insert(robbers, humanoid.RootPart)
			suspect = suspect or player
		end
	end
	for _, entry in self._plans do
		if entry.startedAt then
			local due = HeistPolice.wavesDue(entry.plan, now - entry.startedAt)
			while entry.fired < due do
				if #robbers > 0 and self.room() <= 0 then
					break -- no room under POLICE_CAP: the wave waits for room instead of being lost (review minor 1)
				end
				entry.fired += 1
				if #robbers > 0 then
					self:_sendWave(entry, entry.fired, nil, nil, nil, suspect)
				end
			end
		end
	end
	if #robbers > 0 then
		self:_steer(robbers)
	end
end

return HeistPolice

-- WantedService: the server-owned wanted level (police and wanted, Task 1, 2026-11-17).
--
-- Heat per player (0..5, saved nowhere), replicated as the player attributes WantedHeat and WantedStars;
-- the client only reads those. Raised by robbery alarms (onAlarm, called where each robbery path announces
-- NotifyRobberyTriggered), by police kills, and by witnessed crimes on other NPCs (onDamaged /
-- onEliminated, fed by Blaster.Events.Damaged and Eliminated). Unseen for DRAIN_INTERVAL seconds, heat drops
-- one step; seen, the timer restarts. Leaving clears it, and so does a death after damage; a death with no
-- damage in the last RESET_DAMAGE_SECONDS (a self-reset) keeps it (open items pass 2026-11-18). Each step also
-- publishes WantedSeen (seen, or the active-robbery bypass) and WantedDraining (the unseen timer is running)
-- for the star meter (Task 4). Since 2026-11-21 a wanted spell (heat above 0) is capped: STREET_HEAT_CAP, or the
-- HEAT_CAPS of the biggest robbery alarmed in it (capOf); an admin's setStars may go past it.
--
-- Requiring this connects nothing: WantedRunner calls start() and steps the drain at SEEN_CHECK_HZ.
-- _deps holds the clock, the seen provider, the witness check and the character-to-player lookup, so the
-- tests (WantedService_Test) can inject them and drive _step without waiting real seconds.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Constants = require(ReplicatedStorage.Wanted.Constants)
local HeatModel = require(ReplicatedStorage.Wanted.HeatModel)
local Witnesses = require(script.Parent.Witnesses)

local WantedService = {}

WantedService._deps = {
	now = os.clock,
	-- Task 2 installs the police and guard line-of-sight check through setSeenProvider.
	seen = function(_player): boolean return false end,
	-- Is the attacker seen by a witness (Witness tag, WITNESS_RANGE, line of sight; Task 3)? The victim's own
	-- model is no witness (final review 2026-11-17).
	witness = function(player, victim: Instance?): boolean
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return root ~= nil and Witnesses.sees(root.Position, victim)
	end,
	-- Still in the game (final review 2026-11-17): a departed player gets no heat and no entry.
	inGame = function(player): boolean
		return player.Parent == Players
	end,
	playerFromCharacter = function(character) return Players:GetPlayerFromCharacter(character) end,
	-- Still in the game with a living character. A hit or kill from anyone else (a bleed or a bullet landing
	-- after the shooter died or left) must not re-create heat on a player who was just cleared.
	attackerActive = function(attacker): boolean
		if attacker.Parent ~= Players then return false end
		local character = attacker.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid.Health > 0
	end,
}
-- Design section 9 (fix round 1): seconds after a rise in heat before the unseen timer may start.
WantedService._deps.searchSeconds = Constants.SEARCH_SECONDS

-- Robberies register a check "is this player a participant of my Active session?" (LocationServer:Start,
-- HeistServer); a participant of any of them counts as seen.
local robberies = {}
function WantedService.addActiveRobbery(isActiveFor: (Player) -> boolean)
	table.insert(robberies, isActiveFor)
	return {
		Disconnect = function()
			local i = table.find(robberies, isActiveFor)
			if i then table.remove(robberies, i) end
		end,
	}
end
WantedService._deps.activeRobbery = function(player): boolean
	for _, isActiveFor in robberies do
		local ok, active = pcall(isActiveFor, player)
		if ok and active == true then return true end
	end
	return false
end

local deps = WantedService._deps

local heatOf = {} -- [player] = heat, only while > 0
local timerFrom = {} -- [player] = when the drain timer last restarted
local raisedAt = {} -- [player] = when heat last rose (the search window runs from here)
local capOf = {} -- [player] = the most heat this wanted spell may reach, while above STREET_HEAT_CAP
local hurtAt = {} -- [player] = when the server last saw them take damage (_watchCharacter, _onTaggedEvent)
local lastSeenWarning = -math.huge

-- A minimal signal: :Connect(fn) returns { Disconnect }, fire(...) spawns every listener.
local function newSignal()
	local listeners = {}
	local signal = {
		Connect = function(_, fn)
			table.insert(listeners, fn)
			return {
				Disconnect = function()
					local i = table.find(listeners, fn)
					if i then table.remove(listeners, i) end
				end,
			}
		end,
	}
	local function fire(...)
		for _, fn in table.clone(listeners) do
			task.spawn(fn, ...)
		end
	end
	return signal, fire
end

local fireChanged, fireAlarmed
-- Changed(player, heat, stars), fired on every change of heat.
WantedService.Changed, fireChanged = newSignal()
-- Alarmed(locationName, players), fired by every onAlarm with a level: the police dispatcher sends the first
-- squad to that location (Task 2).
WantedService.Alarmed, fireAlarmed = newSignal()

local function set(player, heat: number)
	if not deps.inGame(player) then
		-- Departed: drop every entry, so nothing steps them forever.
		heatOf[player], timerFrom[player], raisedAt[player], capOf[player] = nil, nil, nil, nil
		return
	end
	local old = heatOf[player] or 0
	if heat > 0 then
		heatOf[player] = heat
	else
		heatOf[player] = nil
		timerFrom[player] = nil
		raisedAt[player] = nil
		capOf[player] = nil -- the spell is over: the next one starts at the street cap
		player:SetAttribute("WantedSeen", false)
		player:SetAttribute("WantedDraining", false)
	end
	local stars = HeatModel.stars(heat)
	player:SetAttribute("WantedHeat", heat)
	player:SetAttribute("WantedStars", stars)
	if heat ~= old then
		fireChanged(player, heat, stars)
	end
end

function WantedService.getHeat(player): number
	return heatOf[player] or 0
end

function WantedService.setSeenProvider(fn: (Player) -> boolean)
	deps.seen = fn
end

-- The most heat `player`'s wanted spell may reach.
function WantedService.capOf(player): number
	return capOf[player] or Constants.STREET_HEAT_CAP
end

-- reason is for reading call sites and debugging only. Never past the spell's cap (and never lowers heat that is
-- already above it).
function WantedService.addHeat(player, amount: number, _reason: string)
	if amount <= 0 or not deps.inGame(player) then return end
	local heat = WantedService.getHeat(player)
	set(player, math.min(HeatModel.raise(heat, amount), math.max(WantedService.capOf(player), heat)))
	timerFrom[player] = deps.now()
	raisedAt[player] = deps.now()
	player:SetAttribute("WantedDraining", false) -- the search window starts now, not at the next step
end

-- A robbery's alarm: every participant's heat becomes at least the location's level. A location without a
-- level (a test location) gives nothing.
function WantedService.onAlarm(locationName: string, players: { Player })
	local level = Constants.ALARM_LEVELS[locationName]
	if not level then return end
	local present = {}
	for _, player in players do
		if deps.inGame(player) then
			table.insert(present, player)
			capOf[player] = math.max(WantedService.capOf(player), Constants.HEAT_CAPS[locationName] or Constants.STREET_HEAT_CAP)
			set(player, HeatModel.atLeast(WantedService.getHeat(player), level))
			timerFrom[player] = deps.now()
			raisedAt[player] = deps.now()
			player:SetAttribute("WantedDraining", false)
		end
	end
	fireAlarmed(locationName, present)
end

function WantedService.clear(player)
	set(player, 0)
end

-- Admin (2026-11-20): the wanted level set outright (0..5 stars) through the normal paths, clear then addHeat,
-- so the HUD, the search timer and the police follow.
function WantedService.setStars(player, stars: number)
	WantedService.clear(player)
	if stars > 0 then
		capOf[player] = math.max(Constants.STREET_HEAT_CAP, stars) -- an admin may set any level
		WantedService.addHeat(player, stars, "admin")
	end
end

local function isPolice(character): boolean
	return Constants.POLICE_TEMPLATES[character:GetAttribute("EnemyTemplate")] == true
end

-- A non-police NPC: anything that is not a player's character.
local function isNpc(character): boolean
	return deps.playerFromCharacter(character) == nil
end

-- Seen by the police or a guard, `except` (the victim) not counting; a throwing provider counts as not seen.
local function seenBy(player, except: Instance?): boolean
	local ok, result = pcall(deps.seen, player, except)
	return ok and result == true
end

-- attacker is a Player (start()'s handlers filter) still in the game and alive. A hit on police: nothing (2026-11-21,
-- picker "Alarm floor + kills"; it was +0.25). A heist civilian (tagged Witness) hurt while a witness sees: +0.25.
-- Anything else: nothing.
function WantedService.onDamaged(attacker, humanoid: Humanoid, _amount: number?)
	local character = humanoid.Parent
	if not character or not deps.attackerActive(attacker) or isPolice(character) then return end
	if isNpc(character) and CollectionService:HasTag(character, "Witness") and deps.witness(attacker, character) then
		WantedService.addHeat(attacker, Constants.PUBLIC_HURT_HEAT, "civilian hurt")
	end
end

-- Police kill: at least POLICE_KILL_FLOOR, else +POLICE_KILL_HEAT (2026-11-21; it was +1). Any other NPC killed
-- while a witness sees: +0.5. A player killed: nothing. A silent takedown on police (`kind` "Takedown", 2026-11-21,
-- picker "Heat only if seen") counts only when a witness or another officer sees it.
function WantedService.onEliminated(attacker, humanoid: Humanoid, kind: string?)
	local character = humanoid.Parent
	if not character or not deps.attackerActive(attacker) then return end
	if isPolice(character) then
		if kind == "Takedown" and not (deps.witness(attacker, character) or seenBy(attacker, character)) then return end
		local heat = WantedService.getHeat(attacker)
		WantedService.addHeat(attacker, math.max(Constants.POLICE_KILL_HEAT, Constants.POLICE_KILL_FLOOR - heat), "police kill")
	elseif isNpc(character) and deps.witness(attacker, character) then
		WantedService.addHeat(attacker, Constants.PUBLIC_KILL_HEAT, "public kill")
	end
end

-- A throwing seen provider counts as "not seen" (warned at most once a minute), so it cannot stop the drain.
local function isSeen(player, t: number): boolean
	local ok, result = pcall(deps.seen, player)
	if ok then return result == true end
	if t - lastSeenWarning >= 60 then
		lastSeenWarning = t
		warn("[WantedService] seen provider failed: " .. tostring(result))
	end
	return false
end

-- Is the player a participant of an active robbery near its building? The dispatcher sends officers there.
function WantedService.inActiveRobbery(player): boolean
	return deps.activeRobbery(player) == true
end

-- Do the police know where the player is? During the search window after a rise in heat, and while a
-- robbery they are in is active. Either one holds the drain back.
function WantedService.knowsWhere(player, now: number?): boolean
	local t = now or deps.now()
	local raised = raisedAt[player]
	return (raised ~= nil and t - raised <= deps.searchSeconds) or deps.activeRobbery(player) == true
end

-- One drain evaluation for every wanted player. now defaults to the injected clock. Seen, inside the
-- search window or in an active robbery: the timer restarts. Otherwise the player is draining.
function WantedService._step(now: number?)
	local t = now or deps.now()
	for player, heat in heatOf do
		if not deps.inGame(player) then
			set(player, 0) -- departed without a clear: dropped here, never stepped again
			continue
		end
		local seen = deps.activeRobbery(player) == true or isSeen(player, t)
		local draining = not (seen or WantedService.knowsWhere(player, t))
		if not draining then
			timerFrom[player] = t
		elseif t - (timerFrom[player] or t) >= Constants.DRAIN_INTERVAL then
			set(player, HeatModel.drainStep(heat))
			if heatOf[player] then timerFrom[player] = t end
		end
		if heatOf[player] then
			player:SetAttribute("WantedSeen", seen)
			player:SetAttribute("WantedDraining", draining)
		end
	end
end

-- A death with damage in the last RESET_DAMAGE_SECONDS clears heat (the haul goes as before). One without is a
-- self-reset: the stars carry into the next character, and the search window and the drain start over from the
-- death, so a reset is never a faster way out than hiding.
function WantedService._onDied(player)
	local now = deps.now()
	local hurt = hurtAt[player]
	if hurt and now - hurt <= Constants.RESET_DAMAGE_SECONDS then
		WantedService.clear(player)
		-- Task 1 review (2026-11-18): this damage is spent. Kept, a new crime and a reset within the window
		-- would read as a damage death and clear the new stars.
		hurtAt[player] = nil
	elseif heatOf[player] then
		timerFrom[player], raisedAt[player] = now, now
		player:SetAttribute("WantedSeen", false)
		player:SetAttribute("WantedDraining", false)
	end
end

-- A server kill from full health that is not a Blaster hit (the Bank death pit sets Health = 0) records its
-- damage here first, so the death clears heat like any other (open items pass Task 2, 2026-11-18).
function WantedService.markHurt(player)
	hurtAt[player] = deps.now()
end

-- Damage is what the server saw: a health drop the player survived (shots, guards, lasers; a client's own
-- partial health changes never reach the server), or a Blaster hit (Tagged, lethal ones included). A drop
-- straight to 0 proves nothing: a reset reaches the server as exactly that (measured 2026-11-18).
function WantedService._watchCharacter(player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		local health = humanoid.Health
		humanoid.HealthChanged:Connect(function(new)
			-- A drop to exactly MaxHealth is a clamp from lowering MaxHealth, not damage.
			if new > 0 and new < health and new < humanoid.MaxHealth then
				hurtAt[player] = deps.now()
			end
			health = new
		end)
		humanoid.Died:Connect(function()
			WantedService._onDied(player)
		end)
	end
end

local function isPlayer(value): boolean
	return typeof(value) == "Instance" and value:IsA("Player")
end

local function isHumanoid(value): boolean
	return typeof(value) == "Instance" and value:IsA("Humanoid")
end

-- The handlers start() connects. Both events also carry NPC attackers (an enemy's shot); only a player
-- commits a crime.
function WantedService._onDamagedEvent(attacker, humanoid, amount)
	if isPlayer(attacker) and isHumanoid(humanoid) then
		WantedService.onDamaged(attacker, humanoid, amount)
	end
end

function WantedService._onEliminatedEvent(attacker, humanoid, _amount, kind)
	if isPlayer(attacker) and isHumanoid(humanoid) then
		WantedService.onEliminated(attacker, humanoid, if type(kind) == "string" then kind else nil)
	end
end

-- Tagged fires on every Blaster hit (any attacker) right after the damage, before the Died it may cause; also
-- on a ForceField-protected body, which takes nothing (measured 2026-11-18), so that hit is no damage.
function WantedService._onTaggedEvent(_attacker, humanoid)
	local character = isHumanoid(humanoid) and humanoid.Parent
	local player = character and deps.playerFromCharacter(character)
	if player and not character:FindFirstChildOfClass("ForceField") then
		hurtAt[player] = deps.now()
	end
end

function WantedService._onPlayerRemoving(player)
	hurtAt[player] = nil
	WantedService.clear(player)
end

function WantedService.start()
	local function onPlayer(player: Player)
		player:SetAttribute("WantedHeat", 0)
		player:SetAttribute("WantedStars", 0)
		player:SetAttribute("WantedSeen", false)
		player:SetAttribute("WantedDraining", false)
		player.CharacterAdded:Connect(function(character)
			WantedService._watchCharacter(player, character)
		end)
		if player.Character then
			task.spawn(WantedService._watchCharacter, player, player.Character)
		end
	end
	require(ReplicatedStorage.Utility.safePlayerAdded)(onPlayer)
	Players.PlayerRemoving:Connect(WantedService._onPlayerRemoving)
	local events = ServerScriptService.Blaster.Events
	events.Damaged.Event:Connect(WantedService._onDamagedEvent)
	events.Eliminated.Event:Connect(WantedService._onEliminatedEvent)
	events.Tagged.Event:Connect(WantedService._onTaggedEvent)
end

return WantedService

--!strict
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Players = game:GetService("Players")

local NPCSpawnManager = {}
NPCSpawnManager.__index = NPCSpawnManager

-- Restocking (2026-12-05 evening, robbery workers became civilians when hit: CivilianService.adopt): a post whose NPC
-- was adopted (it ran off as a civilian) or killed gets a fresh one RESTOCK_AFTER s later, when no robbery or cooldown
-- is on (those end in Rearm, which reclones everyone) and no player stands within RESTOCK_CLEAR studs of the post.
NPCSpawnManager.RESTOCK_AFTER = 30
NPCSpawnManager.RESTOCK_CLEAR = 30

-- Owns the FULL population of one kind of NPC at one location (e.g. every
-- Bank Clerk, or every SlowFoods Cashier) -- registered ONCE per location
-- as a single BankInstance component (spec addendum, 2026-09-09), unlike
-- the individual per-NPC registry binding this replaces. That distinction
-- matters: an NPC instance is now destroyed and a fresh one recloned every
-- cooldown-end regardless of whether it died, so nothing about it can be a
-- static, bind-once-at-boot registry component anymore -- something has to
-- own creating/destroying instances across the server's whole lifetime,
-- and that's this manager, not NPCReactionAnimator itself (which only ever
-- owns ONE instance's DURING-session lifecycle, for however long that
-- particular instance happens to exist).
--
-- deps:
--   template: Model to clone for each spawn point (an inert ModelTemplates
--     entry, never itself tagged/parented into the live world)
--   npcTag: CollectionService tag applied to every clone (e.g. "BankClerk")
--   spawnerTemplateValue: matches each NPCSpawner placeholder's own
--     NPCTemplate attribute, so one shared "NPCSpawner" tag can mark
--     placeholders for multiple different NPC populations/locations
--     without a separate tag per kind
--   npcParent: Instance every clone is parented under
--   controllerClass: the per-NPC controller class (NPCReactionAnimator),
--     injected rather than required directly -- lets tests substitute a
--     lightweight fake instead of loading real animations/rig requirements
--   controllerDeps: forwarded verbatim to controllerClass.new(model, deps)
function NPCSpawnManager.new(deps)
	assert(deps and deps.template, "NPCSpawnManager requires a template")
	assert(deps.npcTag, "NPCSpawnManager requires an npcTag")
	assert(deps.spawnerTemplateValue, "NPCSpawnManager requires a spawnerTemplateValue")
	assert(deps.npcParent, "NPCSpawnManager requires an npcParent")
	assert(deps.controllerClass, "NPCSpawnManager requires a controllerClass")

	local self = setmetatable({
		template = deps.template,
		npcTag = deps.npcTag,
		spawnerTemplateValue = deps.spawnerTemplateValue,
		npcParent = deps.npcParent,
		controllerClass = deps.controllerClass,
		controllerDeps = deps.controllerDeps or {},
		_npcs = {},
		_rigs = {}, -- [spawner] = its Edit rig: the clone source (2026-11-20 night)
		_spawnerOf = {}, -- [npc] = its spawner (restocking)
		_lostAt = {}, -- [npc] = when it was first seen adopted or dead
		_busy = false, -- a robbery or its cooldown is on (OnSessionStart to Rearm)
		_destroyed = false,
	}, NPCSpawnManager)

	-- The very first construction (server boot) has nothing tracked in
	-- self._npcs yet to hand to the normal _destroyAll -- but the ORIGINAL,
	-- pre-placed NPCs (or leftovers from some earlier, untracked state) may
	-- still be sitting in the world under npcParent. Clear those by tag,
	-- scoped to this location's own container so this can never touch the
	-- other location's same-named-but-differently-tagged population,
	-- before the first real generation is cloned in.
	self:_clearPreexisting()
	self:_spawnAll()
	if RunService:IsServer() and RunService:IsRunning() then
		task.spawn(function()
			while not self._destroyed and self.npcParent:IsDescendantOf(game) do
				task.wait(2)
				local ok, err = pcall(self._restockStep, self, os.clock())
				if not ok then warn("[NPCSpawnManager] restock failed: " .. tostring(err)) end
			end
		end)
	end

	return self
end

-- Gone from its post: adopted (a civilian now) or dead. A destroyed model still answers both.
function NPCSpawnManager._lost(npc): boolean
	local model = npc.model
	if typeof(model) ~= "Instance" then return false end
	if model:GetAttribute("Adopted") == true then return true end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health <= 0
end

local function playerNear(position: Vector3, range: number): boolean
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude < range then
			return true
		end
	end
	return false
end

function NPCSpawnManager:_spawnOne(spawner: BasePart)
	local clone = (self._rigs[spawner] or self.template):Clone()
	clone:PivotTo(spawner.CFrame)
	clone.Parent = self.npcParent
	CollectionService:AddTag(clone, self.npcTag)
	local npc = self.controllerClass.new(clone, self.controllerDeps)
	self._spawnerOf[npc] = spawner
	return npc
end

-- An NPC's model is destroyed with it, except an adopted one still alive (CivilianService's civilian now).
local function dropModel(npc)
	local model = npc.model
	if not model then return end
	if typeof(model) == "Instance" and model:GetAttribute("Adopted") == true then
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then return end
	end
	model:Destroy()
end

function NPCSpawnManager:_restockStep(now: number)
	if self._busy then
		table.clear(self._lostAt)
		return
	end
	for i, npc in ipairs(self._npcs) do
		local spawner = self._spawnerOf[npc]
		if not (spawner and NPCSpawnManager._lost(npc)) then
			self._lostAt[npc] = nil
			continue
		end
		self._lostAt[npc] = self._lostAt[npc] or now
		if now - self._lostAt[npc] >= NPCSpawnManager.RESTOCK_AFTER
			and not playerNear(spawner.Position, NPCSpawnManager.RESTOCK_CLEAR)
		then
			pcall(npc.Destroy, npc)
			pcall(dropModel, npc)
			self._lostAt[npc], self._spawnerOf[npc] = nil, nil
			local ok, fresh = pcall(self._spawnOne, self, spawner)
			if ok then
				self._npcs[i] = fresh
			else
				warn("[NPCSpawnManager] restock failed at " .. spawner:GetFullName() .. ": " .. tostring(fresh))
			end
		end
	end
end

function NPCSpawnManager:_clearPreexisting()
	for _, instance in ipairs(CollectionService:GetTagged(self.npcTag)) do
		if instance:IsDescendantOf(self.npcParent) then
			local ok, err = pcall(function() instance:Destroy() end)
			if not ok then warn("[NPCSpawnManager] failed to clear a pre-existing " .. self.npcTag .. ": " .. tostring(err)) end
		end
	end
end

-- Edit is the truth (developer rule, 2026-11-20): a placeholder's Model child is its NPC as the developer sees it in
-- Edit. On the server the first search (at boot) takes it: the placeholder moves to it and it leaves the world
-- (ServerScriptService.Heist.EditRig), so moving the rig in Edit moves the NPC. The clone comes from that rig
-- (2026-11-20 night, developer: the store and bank NPCs "appeared grey": the plain template has no clothes or
-- accessories); `template` only for a spawner with no rig.
function NPCSpawnManager:_findSpawners()
	local spawners = {}
	for _, part in ipairs(CollectionService:GetTagged("NPCSpawner")) do
		if part:GetAttribute("NPCTemplate") == self.spawnerTemplateValue then
			if RunService:IsServer() and part:FindFirstChildWhichIsA("Model") then
				local rig = require((game:GetService("ServerScriptService") :: any).Heist.EditRig).take(part)
				if rig then
					self._rigs[part] = rig
				end
			end
			table.insert(spawners, part)
		end
	end
	return spawners
end

-- One clone per spawner. A single bad clone/controller-construction must
-- not stop the rest from spawning, same resilience principle as
-- ComponentRegistry:BindAll.
function NPCSpawnManager:_spawnAll()
	for _, spawner in ipairs(self:_findSpawners()) do
		local ok, result = pcall(self._spawnOne, self, spawner)
		if ok then
			table.insert(self._npcs, result)
		else
			warn(string.format("[NPCSpawnManager] failed to spawn %s at %s: %s",
				self.npcTag, spawner:GetFullName(), tostring(result)))
		end
	end
end

function NPCSpawnManager:_destroyAll()
	for _, npc in ipairs(self._npcs) do
		local ok, err = pcall(function()
			npc:Destroy()
			dropModel(npc)
		end)
		if not ok then
			warn(string.format("[NPCSpawnManager] failed to destroy an npc: %s", tostring(err)))
		end
	end
	self._npcs = {}
	table.clear(self._spawnerOf)
	table.clear(self._lostAt)
end

-- RobberyActive becomes true: every currently-live NPC reacts. One bad
-- controller must not stop the rest from reacting.
function NPCSpawnManager:OnSessionStart()
	self._busy = true
	for _, npc in ipairs(self._npcs) do
		local ok, err = pcall(npc.OnSessionStart, npc)
		if not ok then warn("[NPCSpawnManager] OnSessionStart failed on an npc: " .. tostring(err)) end
	end
end

-- Session end: survivors revert Scared -> Idle; a dead one stays ragdolled
-- untouched (both handled by NPCReactionAnimator:Seal itself) -- nothing
-- is destroyed here. Recloning is a cooldown-END event (Rearm, below), not
-- a session-end one, so a dead NPC's corpse (and a survivor's calmed idle)
-- is what actually persists visually through the cooldown.
function NPCSpawnManager:Seal()
	for _, npc in ipairs(self._npcs) do
		local ok, err = pcall(npc.Seal, npc)
		if not ok then warn("[NPCSpawnManager] Seal failed on an npc: " .. tostring(err)) end
	end
end

-- Cooldown ends -- the location becomes robbable again. EVERY NPC at this
-- location is destroyed and a fresh generation is cloned from the
-- NPCSpawner placeholders, unconditionally, regardless of whether any of
-- them died last session (spec addendum, 2026-09-09: recloning replaces
-- restore-in-place entirely -- one consistent path, no per-NPC "did this
-- one die" branching needed here).
function NPCSpawnManager:Rearm()
	self:_destroyAll()
	self:_spawnAll()
	self._busy = false
end

function NPCSpawnManager:Destroy()
	self._destroyed = true
	self:_destroyAll()
end

return NPCSpawnManager

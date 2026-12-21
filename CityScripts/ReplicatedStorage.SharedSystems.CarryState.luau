--!strict

-- Supplies Robbery (spec addendum, 2026-09-19): global singleton -- one
-- player, one Backpack, and carrying is meaningful regardless of which of
-- the two locations (or the Bank) the player is currently standing in.
-- Self-instantiating, same pattern as CurrencyService/GamepassManager: the
-- module itself returns the one shared instance at the bottom, so every
-- `require()` anywhere (SlowFoodsServer, Gas2GoServer, HeistServer,
-- SuppliesServer) gets the SAME table regardless of which script requires
-- it first -- no separate "owner" construction call needed anywhere.
local CarryState = {}
CarryState.__index = CarryState

-- Heavy-loot carry (heist layers 2026-11-17): an object with a numeric speedCap slows its carrier
-- through this character attribute; the movement scripts read it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SPEED_CAP_ATTRIBUTE = require(ReplicatedStorage.Movement.Constants).CARRY_SPEED_CAP_ATTRIBUTE
-- 2026-11-18 (developer decision): a heavy carry also names its getaway location (the object's
-- getawayLocation) in this character attribute, so HeistClient shows that location's getaway widget.
local GETAWAY_ATTRIBUTE = require(ReplicatedStorage.HeistShared.Config).CarryGetawayAttribute

-- Heist layers 2026-11-17 (Task 6): a capped carrier's character parts join the "Carrier" collision
-- group, which also collides with "CarrierLedge" (carrier-only ledges on the Bank vault obby; the
-- Default group does not). Set and cleared together with the attribute; only parts in Default or
-- Carrier are touched.
local CARRIER_GROUP = "Carrier"

local function setCarrierGroup(character: Instance, on: boolean)
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") and (part.CollisionGroup == "Default" or part.CollisionGroup == CARRIER_GROUP) then
			part.CollisionGroup = if on then CARRIER_GROUP else "Default"
		end
	end
end

-- On the player's CURRENT character, if any (a fake string player in a spec has none). value nil clears
-- the cap, the getaway location and the Carrier group together.
local function setSpeedCap(player, value: number?, getawayLocation: string?)
	local character = type(player) ~= "string" and player.Character
	if character then
		character:SetAttribute(SPEED_CAP_ATTRIBUTE, value)
		character:SetAttribute(GETAWAY_ATTRIBUTE, if value ~= nil then getawayLocation else nil)
		setCarrierGroup(character, value ~= nil)
	end
end

function CarryState.new()
	return setmetatable({
		_carrying = {}, -- player -> {tool, supplyObject, unequipConn}
	}, CarryState)
end

function CarryState:IsCarrying(player): boolean
	return self._carrying[player] ~= nil
end

-- The carried supplyObject, or nil.
function CarryState:GetCarried(player)
	local state = self._carrying[player]
	return state and state.supplyObject
end

-- toolTemplate: Tool to clone + force-equip server-side (Humanoid:EquipTool
-- is a real, documented Roblox Humanoid method -- no script-driven tool
-- equip precedent existed anywhere in this codebase before this).
-- supplyObject: the SupplyObject instance that was just picked up, needed
-- later so Drop/Consume know which world object to reappear (or leave
-- gone). Returns false (no-op) if already carrying or there's no live
-- character/Humanoid to equip onto.
function CarryState:PickUp(player, toolTemplate: Tool, supplyObject): boolean
	if self._carrying[player] then return false end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return false end

	local tool = toolTemplate:Clone()
	local backpack = player:FindFirstChildOfClass("Backpack")
	tool.Parent = backpack or character
	humanoid:EquipTool(tool)

	-- Safeguard (spec: "prevent the player from manually switching to a
	-- different Backpack tool while carrying"): this re-forces the carry tool
	-- back whenever something unequips it (e.g. another hotbar slot). It is
	-- not enough on its own: in Play (heist layers Task 4) a hotbar swap still
	-- fired a Deagle before the re-equip landed. What closes the swap is
	-- Weapons.Scripts.EquipService, which ignores equip and unequip requests
	-- while the player carries; the isBlocked gates on RobbableObject/Safe and
	-- the weapon-trigger path refuse robbing while carrying.
	local unequipConn
	unequipConn = tool.Unequipped:Connect(function()
		local state = self._carrying[player]
		if state and state.tool == tool then
			humanoid:EquipTool(tool)
		end
	end)

	self._carrying[player] = { tool = tool, supplyObject = supplyObject, unequipConn = unequipConn }
	if supplyObject and type(supplyObject.speedCap) == "number" then
		setSpeedCap(player, supplyObject.speedCap, supplyObject.getawayLocation)
	end
	return true
end

-- Shared by voluntary Drop (GUI button) and death-while-carrying: discards
-- the Tool, reappears the ORIGINATING SupplyObject at dropCFrame.
function CarryState:Drop(player, dropCFrame: CFrame)
	local state = self._carrying[player]
	if not state then return end
	self._carrying[player] = nil
	setSpeedCap(player, nil)
	if state.unequipConn then state.unequipConn:Disconnect() end
	pcall(function() state.tool:Destroy() end)
	state.supplyObject:DropAt(dropCFrame)
end

-- Illegal Supplier cash-out: discards the Tool with NO drop-back-into-world
-- step -- the originating SupplyObject just stays hidden for the rest of
-- the session (OnSessionStart is the only thing that ever brings it back).
-- Returns false if the player wasn't actually carrying, so the caller can
-- tell the two dialog outcomes apart ("sold" vs "no supplies"). SECOND
-- return value (spec addendum, 2026-09-2X): the consumed supplyObject
-- itself, so the caller can read ITS OWN cashOutAmount instead of a flat
-- global constant -- required now that NewsStation's ExpensiveCamera
-- grants a different amount than SlowFoods/Gas2Go's supplies do. Additive:
-- every existing boolean-only caller is unaffected (Luau callers that only
-- capture the first return value simply never see the second).
function CarryState:Consume(player): (boolean, any?)
	local state = self._carrying[player]
	if not state then return false, nil end
	self._carrying[player] = nil
	setSpeedCap(player, nil)
	if state.unequipConn then state.unequipConn:Disconnect() end
	pcall(function() state.tool:Destroy() end)
	return true, state.supplyObject
end

-- Where a carry is put down (moved here from SuppliesServer 2026-12-19 so EquipService shares it): two studs ahead of
-- the carrier, unless a wall is there (2026-12-17 night physics audit: facing a wall, the load was put inside it and
-- the physics pushed it out at speed), then at the carrier's own spot. It is unanchored and falls from there.
local dropParams = RaycastParams.new()
dropParams.FilterType = Enum.RaycastFilterType.Exclude
dropParams.RespectCanCollide = true
function CarryState.dropSpot(character): CFrame?
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return character:GetPivot() end
	local ahead = root.CFrame * CFrame.new(0, 0, -2)
	dropParams.FilterDescendantsInstances = { character }
	if workspace:Raycast(root.Position, ahead.Position - root.Position + root.CFrame.LookVector * 1.5, dropParams) then
		return root.CFrame
	end
	return ahead
end

-- 2026-12-19 (developer: "I can't equip guns or weapons when I am holding an item"; picker "Set it down, gun out"):
-- puts the carry down in front of the carrier with its pick-up prompt, as the DROP button does. False when not
-- carrying or there is no character.
function CarryState:SetDown(player): boolean
	local character = self._carrying[player] and type(player) ~= "string" and player.Character
	local cframe = character and CarryState.dropSpot(character)
	if not cframe then return false end
	self:Drop(player, cframe)
	return true
end

-- PlayerRemoving cleanup, same shape as every other per-player table in
-- this system -- does NOT try to preserve/restore carried state across a
-- reconnect (matches DuffelBag's own "not persisted" precedent).
-- Open items pass 2026-11-18: a carry still held when its player leaves is dropped as a death drops it
-- (Drop: the object reappears with its re-pickup prompt and despawn timer), at dropCFrame (where the leaver
-- stood), or at the object's own start (originalCFrame) when there is no spot. Death and leave now agree.
function CarryState:Forget(player, dropCFrame: CFrame?)
	local state = self._carrying[player]
	if not state then return end
	local cframe = dropCFrame or (state.supplyObject and state.supplyObject.originalCFrame)
	if cframe then
		self:Drop(player, cframe)
		return
	end
	if state.unequipConn then state.unequipConn:Disconnect() end
	setSpeedCap(player, nil)
	self._carrying[player] = nil
end

return CarryState.new()

--!strict
-- The crew AI pass (2026-12-10; developer: "The crew member AI is kinda stupid ... I just don't feel teh crew being useful
-- especially when I am robbing places or having PVP with the police, they just felt so absent. Overcome this."; pickers
-- "Bodyguard reflex", "Heist roles", "Tougher in fights", "Revive you", role labels, "Quick commands", "Crew status
-- strip", "Abilities on their own"). Crew.CrewService runs it; what lives here:
--   threats   whoever hurts the owner or one of its crew (Blaster's Tagged: an NPC or a rival crew) is every member's
--             first target for THREAT_FOR s (CrewService's rank hook), and a member that can't see it goes to it
--   commands  the CrewCommand remote: "attack" (the character the owner points at becomes a threat), "regroup" (fights
--             dropped REGROUP_FOR s, everyone back to the owner, far ones put beside them), "hold" (stay where the
--             owner stood until a regroup); one every MIN_GAP s
--   helpers   a following Hacker or Thief near the owner helps with a heist puzzle (Heist.Services.HeistPuzzles.helper)
--   classes   each character's kind (Config.classOf) on its plate and the HUD strip
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local CrewConfig = require(ReplicatedStorage.Crew.Config)
local Rivals = require(ReplicatedStorage.Crew.Rivals)

local CrewTactics = {}
CrewTactics.THREAT_FOR = 10
CrewTactics.ATTACK_FOR = 20 -- s a pointed-at target stays first
CrewTactics.THREAT_LOOK = 120 -- studs from the owner past which a threat is let go
CrewTactics.REGROUP_FOR = 4
CrewTactics.REGROUP_PUT = 45 -- studs: a regrouping member further than this is put beside the owner
CrewTactics.HELP_REACH = 60
CrewTactics.MIN_GAP = 0.25

local threats: { [Player]: { [Model]: number } } = {}
local ordered: { [Player]: { [Model]: number } } = {} -- ATTACK orders: hostile for that owner's crew until then
type Orders = { hold: Vector3?, regroupUntil: number?, lastAt: number? }
local orders: { [Player]: Orders } = {}

local function ownerOf(model: Instance): Player?
	local player = Players:GetPlayerFromCharacter(model)
	if player then
		return player
	end
	if model:IsA("Model") and model:GetAttribute("Faction") == "Crew" then
		return Players:GetPlayerByUserId(model:GetAttribute("CrewOwner") or 0)
	end
	return nil
end

local function aliveModel(model: Model): boolean
	local humanoid = model.Parent and model:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- A posted guard fighting the owner (2026-12-17 night playtest: robbing members went on robbing until a guard's first
-- hit landed, 1.1 s one run and 2.6 s the next): its Foe<UserId> mark (Heist.Components.GuardPost sets it while the
-- owner is its target, FOE_HOLD s; Crew.Rivals) makes it a threat from the moment it takes them, not from its first
-- hit. Not one down or being finished. (`owner` must be a Player: Crew_Test's stand-in keys have no marks.)
local function guardFighting(owner: any, model: Instance): boolean
	if typeof(owner) ~= "Instance" or not model:IsA("Model") or model:GetAttribute("WitnessRole") ~= "Guard"
		or model:GetAttribute("Downed") == true or model:GetAttribute("TakenDown") == true
	then
		return false
	end
	return (tonumber(model:GetAttribute(Rivals.guardFoeKey(owner.UserId))) or 0) > workspace:GetServerTimeNow()
		and aliveModel(model :: Model)
end

function CrewTactics.threat(owner: Player, model: Model, seconds: number)
	if ownerOf(model) == owner then
		return -- (never its own side)
	end
	local list = threats[owner] or {}
	threats[owner] = list
	list[model] = math.max(list[model] or 0, os.clock() + seconds)
end

-- The live threats to `owner` near `at` (the owner's position), nearest first.
function CrewTactics.threats(owner: Player, at: Vector3?): { Model }
	local list = threats[owner] or {}
	local out = {}
	local now = os.clock()
	if at and typeof(owner) == "Instance" then
		for _, guard in CollectionService:GetTagged("Witness") do
			local root = guard:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not list[guard] and root and (root.Position - at).Magnitude <= CrewTactics.THREAT_LOOK
				and guardFighting(owner, guard)
			then
				table.insert(out, guard)
			end
		end
	end
	for model, untilAt in list do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if now > untilAt or not aliveModel(model) or not root
			or (at and (root.Position - at).Magnitude > CrewTactics.THREAT_LOOK)
		then
			list[model] = nil
		else
			table.insert(out, model)
		end
	end
	if at then
		table.sort(out, function(a, b)
			return ((a :: any).HumanoidRootPart.Position - at).Magnitude < ((b :: any).HumanoidRootPart.Position - at).Magnitude
		end)
	end
	return out
end

-- What an ATTACK may name: a gang member, an officer, a posted guard (since 2026-12-16 anywhere: ordering it makes the
-- guard the owner's foe, Crew.Rivals.crewMayFightGuard) (CrewService checks the rest: not its own side, alive, near).
-- Civilians and other players' crews are not the crew's to attack.
function CrewTactics.attackable(owner: Player, model: Model): (boolean, string?)
	local faction = model:GetAttribute("Faction")
	if faction == "Criminal" then
		return true
	elseif faction == "Police" then
		return true
	end
	return false, if faction == "Crew" then "Not another crew" else "Not a civilian"
end

function CrewTactics.isOrdered(owner: Player, model: Model): boolean
	local list = ordered[owner]
	return list ~= nil and (list[model] or 0) > os.clock()
end

-- A threat that went down stays one DOWNED_GRACE s longer (2026-12-17 night, Gas2Go playtest: a downed officer holds its
-- fire, so its last hit aged out while it crawled and a starless owner's crew left it to get up again; finishers ask
-- `_hostileTo`, which asks this).
CrewTactics.DOWNED_GRACE = 15
function CrewTactics.isThreat(owner: Player, model: Model): boolean
	local list = threats[owner]
	local untilAt = list and list[model] or 0
	if untilAt > 0 and model:GetAttribute("Downed") == true then
		untilAt += CrewTactics.DOWNED_GRACE
	end
	return untilAt > os.clock() or guardFighting(owner, model)
end

function CrewTactics.ordersOf(owner: Player): Orders
	local o = orders[owner] or {}
	orders[owner] = o
	return o
end

function CrewTactics.regrouping(owner: Player): boolean
	return (CrewTactics.ordersOf(owner).regroupUntil or 0) > os.clock()
end

-- A following member that can help with a puzzle (a Hacker or a Thief), nearest the owner within HELP_REACH, or nil.
function CrewTactics.helperOf(crew: { [number]: any }, ownerAt: Vector3): any?
	local best, bestD = nil, CrewTactics.HELP_REACH
	for _, member in crew do
		local ai = member.ai
		local class = CrewConfig.classOf(member.key)
		if ai and not ai.destroyed and (class == "HACKER" or class == "THIEF") and not member.seat then
			local d = (ai.rootPart.Position - ownerAt).Magnitude
			if d < bestD then
				best, bestD = member, d
			end
		end
	end
	return best
end

function CrewTactics.start(crews: { [Player]: any }, onRegroup: (Player) -> ())
	local events = ServerScriptService:WaitForChild("Blaster"):WaitForChild("Events")
	events:WaitForChild("Tagged").Event:Connect(function(attacker: unknown, humanoid: unknown)
		if typeof(attacker) ~= "Instance" or typeof(humanoid) ~= "Instance" or not (humanoid :: Instance):IsA("Humanoid") then
			return
		end
		-- a player who hurts you or a member is a threat too (2026-12-17 night, picker "Feud on any hit": Crew.FeudService
		-- makes the two sides rivals, so the crew may fight them); before, a player's shots were never the crew's business
		if (attacker :: Instance):IsA("Player") then
			-- whoever you shoot out of a car, the crew riding with you shoots too (2026-12-22, picker "On their own in a
			-- fight"); on foot they pick their own fights as before
			local shooter, hit = attacker :: Player, (humanoid :: Humanoid).Parent
			local own = shooter.Character and shooter.Character:FindFirstChildOfClass("Humanoid")
			if crews[shooter] and own and own.SeatPart and hit and hit:IsA("Model") and CrewTactics.attackable(shooter, hit) then
				CrewTactics.threat(shooter, hit, CrewTactics.THREAT_FOR)
			end
			attacker = shooter.Character
		end
		if typeof(attacker) ~= "Instance" or not (attacker :: Instance):IsA("Model") then
			return
		end
		local victim = (humanoid :: Humanoid).Parent
		local owner = victim and ownerOf(victim)
		if owner and crews[owner] then
			CrewTactics.threat(owner, attacker :: Model, CrewTactics.THREAT_FOR)
			if (attacker :: Model):GetAttribute("WitnessRole") == "Guard" then
				Rivals.markGuardFoe(attacker :: Model, owner.UserId, CrewTactics.THREAT_FOR) -- (a guard that hurts you or the crew)
			end
		end
	end)

	local remote = ReplicatedStorage.Crew:FindFirstChild("CrewCommand") :: RemoteEvent?
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "CrewCommand"
		remote.Parent = ReplicatedStorage.Crew
	end
	(remote :: RemoteEvent).OnServerEvent:Connect(function(player: Player, what: unknown, target: unknown)
		local o = CrewTactics.ordersOf(player)
		local now = os.clock()
		if now - (o.lastAt or -math.huge) < CrewTactics.MIN_GAP or not crews[player] then
			return
		end
		o.lastAt = now
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		if what == "attack" then
			if typeof(target) ~= "Instance" or not (target :: Instance):IsA("Model") or not (target :: Instance):IsDescendantOf(workspace) then
				return
			end
			local model = target :: Model
			local tRoot = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not tRoot or not aliveModel(model) or (tRoot.Position - root.Position).Magnitude > CrewTactics.THREAT_LOOK
				or ownerOf(model) == player or Players:GetPlayerFromCharacter(model) or not CrewTactics.attackable(player, model)
			then
				return
			end
			o.hold = nil
			CrewTactics.threat(player, model, CrewTactics.ATTACK_FOR)
			local list = ordered[player] or {}
			ordered[player] = list
			list[model] = os.clock() + CrewTactics.ATTACK_FOR
			if model:GetAttribute("WitnessRole") == "Guard" then
				Rivals.markGuardFoe(model, player.UserId, CrewTactics.ATTACK_FOR) -- (canDamageHumanoid lets the crew's shots land)
			end
			-- sent at an officer: the police fight that crew back for the while (EnemyAI._hostileTo, AggroUntil)
			if model:GetAttribute("Faction") == "Police" then
				for _, member in crews[player] or {} do
					local ai = member.ai
					if ai and not ai.destroyed then
						ai.character:SetAttribute("AggroUntil", workspace:GetServerTimeNow() + CrewTactics.ATTACK_FOR)
					end
				end
			end
		elseif what == "regroup" then
			o.hold = nil
			o.regroupUntil = now + CrewTactics.REGROUP_FOR
			threats[player] = nil
			onRegroup(player)
		elseif what == "hold" then
			o.hold = root.Position
		end
	end)

	-- fair game for a crew: what its owner named with ATTACK, and (2026-12-16, picker "When they fight you"; playtest: the
	-- SlowFoods store police shot a starless owner for 25 s while the crew stood 2 studs off) whoever hurt the owner or a
	-- member in the last THREAT_FOR s, police or guards included, stars or not. Civilians have no faction: never.
	require(ServerScriptService.Enemy.Scripts.EnemyAI).ordered = function(crew: Model, model: Model): boolean
		local owner = Players:GetPlayerByUserId(crew:GetAttribute("CrewOwner") or 0)
		return owner ~= nil and (CrewTactics.isOrdered(owner, model) or CrewTactics.isThreat(owner, model))
	end
	Players.PlayerRemoving:Connect(function(player)
		threats[player] = nil
		orders[player] = nil
		ordered[player] = nil
	end)
end

return CrewTactics

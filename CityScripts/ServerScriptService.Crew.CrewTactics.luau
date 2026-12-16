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
	local list = threats[owner]
	local out = {}
	if not list then
		return out
	end
	local now = os.clock()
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

function CrewTactics.isThreat(owner: Player, model: Model): boolean
	local list = threats[owner]
	return list ~= nil and (list[model] or 0) > os.clock()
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
		if typeof(attacker) ~= "Instance" or not (attacker :: Instance):IsA("Model") or typeof(humanoid) ~= "Instance"
			or not (humanoid :: Instance):IsA("Humanoid")
		then
			return -- (a player shooting: their own rivalry, not a crew's business)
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

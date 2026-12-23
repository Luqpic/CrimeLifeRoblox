--!strict
-- Feuds between players' sides (2026-12-17 night; developer: "add more ideas and sharpen the crew system. Especially what
-- happens when a crew engages with another crew"; pickers "Feud on any hit" and "Retreat and rewards"). Started by
-- Crew.CrewServer. The rule itself is Crew.Rivals (feuding, markFeud); here:
--   hits       Blaster's Tagged: the player or a crew member of one side hurts the other side (player or crew), outside a
--              challenge between them: the two sides feud for Rivals.FEUD_FOR s, renewed by each hit. Both owners hear
--              of it when it starts, and both crews shout (Callouts "Feud").
--   knockouts  Blaster's Eliminated during a feud: the side that knocked one out counts it; its owner gets BOUNTY_CREW or
--              BOUNTY_PLAYER cash and KO_XP XP (each victim pays out once per BOUNTY_AGAIN s: no farming an alt)
--   the end    the feud's time runs out: WON, LOST or EVEN by knockouts, as a CREW notification
--   the HUD    player attributes FeudVs (the other side's name), FeudEnds (server time), FeudCount ("mine|theirs"):
--              CrewFightGui's Fight card shows the latest feud while no challenge is on
--   outnumbered  player attribute CrewOutnumbered while the rival side has OUTNUMBERED_BY more fighters standing within
--              LOOK studs of them: Crew.CrewService pulls that crew in tight round its owner (and they shout FallBack)
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Economy = require(ReplicatedStorage.Tycoon.Economy)
local Rivals = require(ReplicatedStorage.Crew.Rivals)

local FeudService = {}
FeudService.BOUNTY_CREW = 100
FeudService.BOUNTY_PLAYER = 250
FeudService.BOUNTY_AGAIN = 180
FeudService.BOUNTY_SECOND = 50 -- dollars of a bounty that are worth one second of income (5 s a player, 2 s a member)
FeudService.KO_XP = 15
FeudService.LOOK = 120
FeudService.OUTNUMBERED_BY = 2
FeudService.TICK = 0.5

type Feud = { a: number, b: number, ko: { [number]: number } }
local feuds: { [string]: Feud } = {}
local paidAt: { [string]: number } = {}

local function pairKey(a: number, b: number): string
	return if a < b then `{a}|{b}` else `{b}|{a}`
end

-- The side (a UserId) a hitter or a victim is on: a player's, or a crew member's owner's; nil for anyone else.
function FeudService.sideOf(x: unknown): number?
	if typeof(x) ~= "Instance" then
		return nil
	end
	local inst = x :: Instance
	if inst:IsA("Player") then
		return inst.UserId
	end
	if inst:IsA("Humanoid") then
		inst = inst.Parent :: Instance
	end
	if not inst or not inst:IsA("Model") then
		return nil
	end
	local player = Players:GetPlayerFromCharacter(inst)
	if player then
		return player.UserId
	end
	return if inst:GetAttribute("Faction") == "Crew" then Rivals.ownerOf(inst :: Model) else nil
end

local function nameOf(id: number): string
	local player = Players:GetPlayerByUserId(id)
	return if player then player.DisplayName else "a rival"
end

local function news(id: number, line: string)
	local player = Players:GetPlayerByUserId(id)
	if player then
		(require(script.Parent.RosterService) :: any).news(player, line)
	end
end

local function grantXp(player: Player, amount: number)
	local event = ServerScriptService:FindFirstChild("Weapons") and ServerScriptService.Weapons:FindFirstChild("Events")
		and ServerScriptService.Weapons.Events:FindFirstChild("GrantXp")
	if event and event:IsA("BindableEvent") then
		event:Fire(player, amount)
	end
end

-- The fighters of side `id` standing within LOOK of `at`: its player and its crew members.
local function standing(id: number, at: Vector3): number
	local n = 0
	local player = Players:GetPlayerByUserId(id)
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid and humanoid.Health > 0 and root and (root.Position - at).Magnitude <= FeudService.LOOK then
		n += 1
	end
	for _, model in CollectionService:GetTagged("Enemy") do
		if model:GetAttribute("Faction") == "Crew" and model:GetAttribute("CrewOwner") == id then
			local h = model:FindFirstChildOfClass("Humanoid")
			local r = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if h and h.Health > 0 and r and (r.Position - at).Magnitude <= FeudService.LOOK then
				n += 1
			end
		end
	end
	return n
end
FeudService.standing = standing

-- Pure: whether a side with `mine` fighters standing is outnumbered by one with `theirs` (Crew_Test).
function FeudService.outnumbered(mine: number, theirs: number): boolean
	return mine >= 1 and theirs >= mine + FeudService.OUTNUMBERED_BY
end

-- Pure: how a feud ended for the side that knocked out `mine` against `theirs` (Crew_Test).
function FeudService.result(mine: number, theirs: number): string
	return if mine > theirs then "WON" elseif theirs > mine then "LOST" else "EVEN"
end

-- The HUD attributes of `id` (a player in the server): its latest live feud.
local function paint(id: number)
	local player = Players:GetPlayerByUserId(id)
	if not player then
		return
	end
	local best: Feud?, bestEnds = nil, 0
	for _, feud in feuds do
		if feud.a == id or feud.b == id then
			local other = if feud.a == id then feud.b else feud.a
			local ends = tonumber(player:GetAttribute(Rivals.feudKey(other))) or 0
			local theirs = Players:GetPlayerByUserId(other)
			ends = math.max(ends, if theirs then tonumber(theirs:GetAttribute(Rivals.feudKey(id))) or 0 else 0)
			if ends > bestEnds then
				best, bestEnds = feud, ends
			end
		end
	end
	if not best then
		player:SetAttribute("FeudVs", nil)
		player:SetAttribute("FeudEnds", nil)
		player:SetAttribute("FeudCount", nil)
		return
	end
	local other = if best.a == id then best.b else best.a
	player:SetAttribute("FeudVs", nameOf(other))
	player:SetAttribute("FeudEnds", bestEnds)
	player:SetAttribute("FeudCount", `{best.ko[id] or 0}|{best.ko[other] or 0}`)
end

-- Each crew of the feud shouts its "Feud" line once as it starts.
local function shout(id: number)
	local Callouts = require(ServerScriptService.Enemy.Scripts.Callouts) :: any
	for _, model in CollectionService:GetTagged("Enemy") do
		if model:GetAttribute("Faction") == "Crew" and model:GetAttribute("CrewOwner") == id then
			Callouts.say(model, "Feud", 0.6)
		end
	end
end

-- Side `a` hurt side `b`: they feud (a new feud is announced), unless a challenge between them is already the fight.
function FeudService.hit(a: number, b: number)
	if a == b then
		return
	end
	local pa, pb = Players:GetPlayerByUserId(a), Players:GetPlayerByUserId(b)
	local challenge = pa and pa:GetAttribute("Challenge")
	if challenge and pb and challenge == pb:GetAttribute("Challenge") then
		return
	end
	Rivals.markFeud(a, b, Rivals.FEUD_FOR)
	local key = pairKey(a, b)
	if not feuds[key] then
		feuds[key] = { a = a, b = b, ko = {} }
		news(b, `FEUD! {nameOf(a)} hit your side. Your crew fights back.`)
		news(a, `FEUD with {nameOf(b)}! Their crew will fight you.`)
		shout(a)
		shout(b)
	end
	paint(a)
	paint(b)
end

-- Side `a` knocked out `victim` (a Humanoid) of side `b` during their feud.
function FeudService.knockout(a: number, b: number, victim: Humanoid)
	local feud = feuds[pairKey(a, b)]
	if not feud or not Rivals.feuding(a, b) then
		return
	end
	feud.ko[a] = (feud.ko[a] or 0) + 1
	Rivals.markFeud(a, b, Rivals.FEUD_FOR)
	local model = victim.Parent
	local isPlayer = model ~= nil and Players:GetPlayerFromCharacter(model) ~= nil
	local victimKey = if isPlayer then `p{b}` else `c{b}{tostring(model and model:GetAttribute("CrewKey"))}`
	local winner = Players:GetPlayerByUserId(a)
	if winner and os.clock() >= (paidAt[victimKey] or 0) then
		paidAt[victimKey] = os.clock() + FeudService.BOUNTY_AGAIN
		local bounty = if isPlayer then FeudService.BOUNTY_PLAYER else FeudService.BOUNTY_CREW
		local currency = require(ServerScriptService.PlayerData.CurrencyService) :: any
		bounty = currency:City(winner.UserId, bounty / FeudService.BOUNTY_SECOND, bounty)
		grantXp(winner, FeudService.KO_XP)
		news(a, `Rival down! +{Economy.short(bounty)} cash and {FeudService.KO_XP} XP.`)
	end
	paint(a)
	paint(b)
end

local function finish(key: string, feud: Feud)
	feuds[key] = nil
	for _, pair in { { feud.a, feud.b }, { feud.b, feud.a } } do
		local id, other = pair[1], pair[2]
		local player = Players:GetPlayerByUserId(id)
		if player then
			player:SetAttribute(Rivals.feudKey(other), nil)
			player:SetAttribute("CrewOutnumbered", nil)
			local mine, theirs = feud.ko[id] or 0, feud.ko[other] or 0
			local result = FeudService.result(mine, theirs)
			news(id, if result == "EVEN" then `Feud with {nameOf(other)} over: even, {mine} to {theirs}.`
				else `Feud with {nameOf(other)} over: you {result}, {mine} to {theirs}.`)
			paint(id)
		end
	end
end

-- The feuds now (Crew_Test, checks): { { a, b, ko } }.
function FeudService.list(): { Feud }
	local out = {}
	for _, feud in feuds do
		table.insert(out, feud)
	end
	return out
end

local started = false
function FeudService.start()
	if started then
		return
	end
	started = true
	local events = ServerScriptService:WaitForChild("Blaster"):WaitForChild("Events")
	events:WaitForChild("Tagged").Event:Connect(function(attacker: unknown, humanoid: unknown)
		local a, b = FeudService.sideOf(attacker), FeudService.sideOf(humanoid)
		if a and b and a ~= b then
			FeudService.hit(a, b)
		end
	end)
	events:WaitForChild("Eliminated").Event:Connect(function(attacker: unknown, humanoid: unknown)
		local a, b = FeudService.sideOf(attacker), FeudService.sideOf(humanoid)
		if a and b and a ~= b and typeof(humanoid) == "Instance" and (humanoid :: Instance):IsA("Humanoid") then
			FeudService.knockout(a, b, humanoid :: Humanoid)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(FeudService.TICK)
			for key, feud in feuds do
				if not Rivals.feuding(feud.a, feud.b) then
					finish(key, feud)
					continue
				end
				-- outnumbered: counted round each side's player
				for _, pair in { { feud.a, feud.b }, { feud.b, feud.a } } do
					local player = Players:GetPlayerByUserId(pair[1])
					local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if player and root then
						local low = FeudService.outnumbered(standing(pair[1], root.Position), standing(pair[2], root.Position))
						if low ~= (player:GetAttribute("CrewOutnumbered") == true) then
							player:SetAttribute("CrewOutnumbered", low or nil)
						end
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		for key, feud in feuds do
			if feud.a == player.UserId or feud.b == player.UserId then
				finish(key, feud)
			end
		end
	end)
end

return FeudService

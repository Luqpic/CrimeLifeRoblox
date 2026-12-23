--!strict
-- Crew challenges (crew phase B7, 2026-12-07; picks "Fight where you stand", "Renown + 10% of their cash" and "Rival
-- crews and players"). Started by Crew.CrewServer; the remote is Crew.Remotes.Challenge: ("send", userId) and
-- ("answer", userId, accept), each { ok, message }.
-- A player within CHALLENGE_RANGE of another, both with a crew member out, sends; the other has CHALLENGE_ANSWER s to
-- answer (their attribute ChallengeInvite "userId|name|endsAt", server time). Accepted: a red ring
-- (ServerStorage.CrewChallengeRing, made in Edit, CHALLENGE_RADIUS) on the ground between them, and both players'
-- attribute Challenge (the fight's id) makes the two sides rivals (Crew.Rivals). For the HUD: ChallengeVs (the other's
-- name), ChallengeEnds (server time) and ChallengeCount ("mine|theirs", crew members standing).
-- The fight ends when one crew is all down, the time is up (more standing wins, a tie is a draw), a player stays out
-- of the ring CHALLENGE_LEAVE s, or leaves the server. The winner takes CHALLENGE_TAKE of the loser's cash and
-- CHALLENGE_XP (the rank is the renown). It adds no heat: WantedService counts kills of police and NPCs only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Crew.Config)
local Economy = require(ReplicatedStorage.Tycoon.Economy)
local CrewService = require(script.Parent.CrewService)
local RosterService = require(script.Parent.RosterService)

local ChallengeService = {}
ChallengeService.TICK = 0.5

type Fight = { id: string, a: Player, b: Player, center: Vector3, ends: number, ring: Instance?, out: { [Player]: number } }
local invites: { [Player]: { from: Player, ends: number } } = {} -- by the player asked
local fights: { [Player]: Fight } = {}
local lastSent: { [Player]: number } = {}
local paidAt: { [string]: number } = {} -- by the two UserIds: when their fights last paid

-- Whether a fight between these two pays now; saying yes starts their CHALLENGE_PAID_AGAIN.
function ChallengeService.pays(a: number, b: number, now: number): boolean
	local pair = `{math.min(a, b)}_{math.max(a, b)}`
	if now - (paidAt[pair] or -math.huge) < Config.CHALLENGE_PAID_AGAIN then
		return false
	end
	paidAt[pair] = now
	return true
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

-- Pure: how a fight stands, or nil while it goes on. `a`, `b`: crew members still standing on each side (Crew_Test).
function ChallengeService.outcome(a: number, b: number, timeUp: boolean): string?
	if a == 0 and b == 0 then
		return "draw"
	elseif b == 0 then
		return "a"
	elseif a == 0 then
		return "b"
	elseif timeUp then
		return if a > b then "a" elseif b > a then "b" else "draw"
	end
	return nil
end

-- Crew members out in the city (slots 1 to FOLLOWERS) still standing.
local function standing(player: Player): number
	local n = 0
	for index, member in CrewService.crews[player] or {} do
		if index <= Config.FOLLOWERS and CrewService.alive(member) then
			n += 1
		end
	end
	return n
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then root else nil
end

local function grantXp(player: Player, amount: number)
	local event = ServerScriptService.Weapons.Events:FindFirstChild("GrantXp")
	if event and event:IsA("BindableEvent") then
		event:Fire(player, amount)
	end
end

local function clear(player: Player)
	for _, name in { "Challenge", "ChallengeVs", "ChallengeEnds", "ChallengeCount" } do
		player:SetAttribute(name, nil)
	end
end

local function finish(fight: Fight, winner: Player?, why: string)
	for _, player in { fight.a, fight.b } do
		fights[player] = nil
		if player.Parent then
			clear(player)
		end
	end
	if fight.ring then
		fight.ring:Destroy()
	end
	if not winner then
		for _, player in { fight.a, fight.b } do
			if player.Parent then
				RosterService.news(player, `Crew fight: a draw{why}.`)
			end
		end
		return
	end
	local loser = if winner == fight.a then fight.b else fight.a
	local currency = require(ServerScriptService.PlayerData.CurrencyService)
	local taken = 0
	-- the same two again within CHALLENGE_PAID_AGAIN fight for nothing (two friends took turns losing for XP)
	local pays = ChallengeService.pays(winner.UserId, loser.UserId, os.clock())
	if pays and loser.Parent and winner.Parent then
		-- never more than two minutes of the loser's income, nor of the winner's (2026-12-23: no feeding a second account)
		local share = math.floor(currency:Get(loser.UserId) * Config.CHALLENGE_TAKE)
		taken = currency:Take(loser.UserId, currency:Most(winner.UserId, currency:Most(loser.UserId, share)))
		if taken > 0 then
			currency:Earn(winner.UserId, taken)
		end
	end
	if winner.Parent then
		pcall(function() -- (2026-12-21 later) the win: gold confetti over the winner
			local root = winner.Character and winner.Character:FindFirstChild("HumanoidRootPart")
			if root then
				require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).at(root.Position, "Confetti", nil, 6)
			end
		end)
		if pays then
			grantXp(winner, Config.CHALLENGE_XP)
		end
		RosterService.news(winner, if pays then `Your crew beat {loser.DisplayName}'s{why}! +{Economy.short(taken)} cash and {Config.CHALLENGE_XP} XP.`
			else `Your crew beat {loser.DisplayName}'s again{why}! A rematch this soon pays nothing.`)
	end
	if loser.Parent then
		RosterService.news(loser, if pays then `{winner.DisplayName}'s crew beat yours{why}. You paid {Economy.short(taken)} cash.`
			else `{winner.DisplayName}'s crew beat yours again{why}.`)
	end
end

local function begin(a: Player, b: Player, mid: Vector3)
	local filter = {}
	for _, player in { a, b } do
		table.insert(filter, player.Character)
		for _, member in CrewService.crews[player] or {} do
			local ai = CrewService.alive(member)
			if ai then
				table.insert(filter, ai.character)
			end
		end
	end
	rayParams.FilterDescendantsInstances = filter
	local hit = Workspace:Raycast(mid + Vector3.new(0, 20, 0), Vector3.new(0, -80, 0), rayParams)
	local ground = if hit then hit.Position else mid - Vector3.new(0, 3, 0)
	local template = ServerStorage:FindFirstChild("CrewChallengeRing")
	local ring = template and template:Clone()
	if ring and ring:IsA("PVInstance") then
		ring:PivotTo(CFrame.new(ground))
		ring.Parent = Workspace
	end
	local fight: Fight = { id = `{a.UserId}_{b.UserId}_{math.floor(os.clock())}`, a = a, b = b, center = ground,
		ends = os.clock() + Config.CHALLENGE_SECONDS, ring = ring, out = {} }
	fights[a], fights[b] = fight, fight
	for _, player in { a, b } do
		local other = if player == a then b else a
		player:SetAttribute("Challenge", fight.id)
		player:SetAttribute("ChallengeVs", other.DisplayName)
		player:SetAttribute("ChallengeEnds", Workspace:GetServerTimeNow() + Config.CHALLENGE_SECONDS)
		RosterService.news(player, `Crew fight with {other.DisplayName}! Last crew standing wins. Stay in the ring.`)
	end
end

function ChallengeService.send(from: Player, userId: unknown): (boolean, string)
	local target = if typeof(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	if not target or target == from then
		return false, "Pick another player."
	end
	if from:GetAttribute("NewPlayer") or target:GetAttribute("NewPlayer") then
		return false, if from:GetAttribute("NewPlayer") then "Bring your first robbery home first." else `{target.DisplayName} is new here. Give them a few minutes.`
	end
	if fights[from] or fights[target] then
		return false, "One of you is already in a crew fight."
	end
	local pending = invites[target]
	if pending and os.clock() < pending.ends then
		return false, `{target.DisplayName} has a challenge to answer first.`
	end
	if os.clock() < (lastSent[from] or 0) + Config.CHALLENGE_COOLDOWN then
		return false, "Wait a moment before the next challenge."
	end
	if standing(from) == 0 then
		return false, "Bring your crew out first: CREW."
	end
	if standing(target) == 0 then
		return false, `{target.DisplayName} has no crew out.`
	end
	local ra, rb = rootOf(from), rootOf(target)
	if not (ra and rb) or (ra.Position - rb.Position).Magnitude > Config.CHALLENGE_RANGE then
		return false, `Get within {Config.CHALLENGE_RANGE} studs of {target.DisplayName}.`
	end
	lastSent[from] = os.clock()
	invites[target] = { from = from, ends = os.clock() + Config.CHALLENGE_ANSWER }
	target:SetAttribute("ChallengeInvite", `{from.UserId}|{from.DisplayName}|{Workspace:GetServerTimeNow() + Config.CHALLENGE_ANSWER}`)
	return true, `Challenge sent to {target.DisplayName}.`
end

function ChallengeService.answer(target: Player, userId: unknown, accept: unknown): (boolean, string)
	local invite = invites[target]
	if not invite or invite.from.UserId ~= userId then
		return false, "That challenge is gone."
	end
	invites[target] = nil
	target:SetAttribute("ChallengeInvite", nil)
	local from = invite.from
	if accept ~= true then
		if from.Parent then
			RosterService.news(from, `{target.DisplayName} turned down your crew challenge.`)
		end
		return true, "Challenge declined."
	end
	if os.clock() > invite.ends or not from.Parent or fights[from] or fights[target] then
		return false, "That challenge is gone."
	end
	if standing(from) == 0 or standing(target) == 0 then
		return false, "Both crews must be out."
	end
	local ra, rb = rootOf(from), rootOf(target)
	if not (ra and rb) or (ra.Position - rb.Position).Magnitude > Config.CHALLENGE_RANGE * 1.5 then
		return false, "You are too far apart now."
	end
	begin(from, target, (ra.Position + rb.Position) / 2)
	return true, "Crew fight!"
end

local function tick(fight: Fight)
	for _, player in { fight.a, fight.b } do
		local other = if player == fight.a then fight.b else fight.a
		if not player.Parent then
			finish(fight, other, ` ({player.DisplayName} left)`)
			return
		end
		local root = rootOf(player)
		local away = root and Vector3.new(root.Position.X - fight.center.X, 0, root.Position.Z - fight.center.Z).Magnitude
		if away and away > Config.CHALLENGE_RADIUS + Config.CHALLENGE_LEAVE_PAD then
			fight.out[player] = fight.out[player] or os.clock()
			if os.clock() - fight.out[player] >= Config.CHALLENGE_LEAVE then
				finish(fight, other, ` ({player.DisplayName} left the ring)`)
				return
			end
		else
			fight.out[player] = nil
		end
	end
	local na, nb = standing(fight.a), standing(fight.b)
	for _, pair in { { fight.a, `{na}|{nb}` }, { fight.b, `{nb}|{na}` } } do
		if pair[1]:GetAttribute("ChallengeCount") ~= pair[2] then
			pair[1]:SetAttribute("ChallengeCount", pair[2])
		end
	end
	local timeUp = os.clock() >= fight.ends
	local result = ChallengeService.outcome(na, nb, timeUp)
	local why = if timeUp then " (time up)" else ""
	if result == "a" then
		finish(fight, fight.a, why)
	elseif result == "b" then
		finish(fight, fight.b, why)
	elseif result == "draw" then
		finish(fight, nil, why)
	end
end

local function step()
	for target, invite in invites do
		if os.clock() > invite.ends then
			invites[target] = nil
			if target.Parent then
				target:SetAttribute("ChallengeInvite", nil)
			end
			if invite.from.Parent then
				RosterService.news(invite.from, `{target.DisplayName} did not answer your crew challenge.`)
			end
		end
	end
	local seen: { [Fight]: boolean } = {}
	for _, fight in fights do
		if not seen[fight] then
			seen[fight] = true
			tick(fight)
		end
	end
end

function ChallengeService.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		invites[player] = nil
		lastSent[player] = nil
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(step)
			if not ok then
				warn("[Challenge] " .. tostring(err))
			end
			task.wait(ChallengeService.TICK)
		end
	end)
end

return ChallengeService

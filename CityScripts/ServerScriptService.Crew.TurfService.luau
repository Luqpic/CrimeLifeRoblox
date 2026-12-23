--!strict
-- Gang turfs (crew phase B7, 2026-12-07; developer: "the location of where each of the criminals are (smuggler, thug,
-- ect.) Those are the turfs"; picks "Take it over" and "Rival crews and players"). Started by Crew.CrewServer.
-- A turf is a gang's GangTurf square (Crew.Config.TURFS). Your crew alone in one (no gang member alive in it, no rival
-- player's crew) for TURF_TAKE_SECONDS takes it. Its spawn points stop (attribute TurfHeld, read by
-- Enemy.Scripts.EnemySpawner) while it is held and while any crew is in it: the gang refills its 5 at once, so a crew
-- has to beat the ones there, not an endless stream (measured 2026-12-07). A held turf pays TURF_CASH (more with the owner's income since 2026-12-23) and TURF_HOLD_XP every TURF_PAY_EVERY, and it stays yours until a rival
-- crew takes it the same way or you leave the server. Inside a turf, sides are rivals (Crew.Rivals): the attribute Turf
-- (the turf's id) on each Player and crew model standing in one is set here.
-- For the HUD, the map and the world look (Crew.TurfLook): ReplicatedStorage.Crew.Turfs.<id> (a Configuration) with
-- Name, Center, Size, Floor, OwnerId, OwnerName, TakerId and Progress (0 to 1).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Crew.Config)
local SPAWN_POINT_TAG = require(ReplicatedStorage.Enemy.Constants).SPAWN_POINT_TAG
local Economy = require(ReplicatedStorage.Tycoon.Economy)
local CrewService = require(script.Parent.CrewService)
local RosterService = require(script.Parent.RosterService)

local TurfService = {}
TurfService.TICK = 0.5

type Turf = { id: string, name: string, region: BasePart, points: { Instance }, owner: Player?, taker: number?,
	progress: number, info: Configuration, held: boolean }
local turfs: { Turf } = {}

-- Pure: who takes a turf this tick, or nil. `present`: the UserIds with a living crew member inside; `gang`: gang
-- members alive inside; `owner`: its owner's UserId or nil. Only a lone side takes it, with no gang member left; the
-- owner's own crew standing there keeps it (Crew_Test).
function TurfService.taker(present: { number }, gang: number, owner: number?): number?
	if gang > 0 or #present ~= 1 or present[1] == owner then
		return nil
	end
	return present[1]
end

local function inside(region: BasePart, at: Vector3): boolean
	-- Height counts too since 2026-12-09: the Saboteurs' box sits under the east overpass, and a car on the deck above
	-- is not on their turf.
	local p = region.CFrame:PointToObjectSpace(at)
	return math.abs(p.X) <= region.Size.X / 2 and math.abs(p.Y) <= region.Size.Y / 2 and math.abs(p.Z) <= region.Size.Z / 2
end

local function turfAt(at: Vector3): Turf?
	for _, turf in turfs do
		if inside(turf.region, at) then
			return turf
		end
	end
	return nil
end

local function mark(x: Instance, id: string?)
	if x:GetAttribute("Turf") ~= id then
		x:SetAttribute("Turf", id)
	end
end

local function set(info: Instance, name: string, value: any)
	if info:GetAttribute(name) ~= value then
		info:SetAttribute(name, value)
	end
end

local function publish(turf: Turf)
	set(turf.info, "OwnerId", if turf.owner then turf.owner.UserId else 0)
	set(turf.info, "OwnerName", if turf.owner then turf.owner.DisplayName else "")
	set(turf.info, "TakerId", turf.taker or 0)
	set(turf.info, "Progress", math.clamp(math.floor(turf.progress / Config.TURF_TAKE_SECONDS * 20) / 20, 0, 1))
end

local function hold(turf: Turf, held: boolean)
	if turf.held == held then
		return
	end
	turf.held = held
	for _, point in turf.points do
		point:SetAttribute("TurfHeld", if held then true else nil)
	end
end

-- The turf's floor (2026-12-08, turf look): the median ground under its edges, read here once where the whole map is
-- (a client streams). Since the evening each turf is one block of one ground with its gang's pad on open ground in it: the
-- ground under the pad (a block's edges are lined with buildings: the median was a roof, 37 studs up); the median without one.
local function floorOf(region: BasePart, points: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { region.Parent :: Instance, table.unpack(points) }
	params.RespectCanCollide = true
	for _, point in points do
		local at = if point:IsA("BasePart") then point.Position elseif point:IsA("Attachment") then point.WorldPosition else nil
		local hit = at and Workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), params)
		if hit then
			return hit.Position.Y
		end
	end
	local c, s = region.Position, region.Size
	local ys = {}
	for i = 0, 39 do
		local t, edge = (i % 10 + 0.5) / 10 - 0.5, i // 10
		local off = if edge == 0 then Vector3.new(t * s.X, 0, -s.Z / 2) elseif edge == 1 then Vector3.new(s.X / 2, 0, t * s.Z)
			elseif edge == 2 then Vector3.new(-t * s.X, 0, s.Z / 2) else Vector3.new(-s.X / 2, 0, -t * s.Z)
		local hit = Workspace:Raycast(Vector3.new(c.X + off.X, c.Y + s.Y / 2, c.Z + off.Z), Vector3.new(0, -s.Y - 60, 0), params)
		if hit then
			table.insert(ys, hit.Position.Y)
		end
	end
	table.sort(ys)
	return if #ys > 0 then ys[#ys // 2 + 1] else c.Y - s.Y / 2
end

local function grantXp(player: Player, amount: number)
	local event = ServerScriptService.Weapons.Events:FindFirstChild("GrantXp")
	if event and event:IsA("BindableEvent") then
		event:Fire(player, amount)
	end
end

local function take(turf: Turf, player: Player)
	local before = turf.owner
	turf.owner, turf.taker, turf.progress = player, nil, 0
	hold(turf, true)
	publish(turf)
	grantXp(player, Config.TURF_TAKE_XP)
	RosterService.news(player, `Your crew took the {turf.name} turf! It pays {Economy.short(Economy.city(tonumber(player:GetAttribute("IncomeBase")) or 0, Economy.TURF_SECONDS, Config.TURF_CASH))} cash a minute.`)
	pcall(function() -- (2026-12-21 later) the claim: a green column and ring at the turf's centre
		require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("AnimeFX")).at(turf.region.Position, "TurfBurst", Color3.fromRGB(90, 230, 110), 10)
	end)
	if before and before ~= player and before.Parent then
		RosterService.news(before, `{player.DisplayName}'s crew took your {turf.name} turf.`)
	end
end

local function release(turf: Turf)
	turf.owner, turf.taker, turf.progress = nil, nil, 0
	hold(turf, false)
	publish(turf)
end

local function step(dt: number)
	local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI) :: any
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local turf = root and root:IsA("BasePart") and turfAt(root.Position)
		mark(player, turf and turf.id or nil)
	end
	local present: { [Turf]: { number } } = {}
	for owner, crew in CrewService.crews do
		for _, member in crew do
			local ai = CrewService.alive(member)
			if ai then
				local turf = turfAt(ai.rootPart.Position)
				mark(ai.character, turf and turf.id or nil)
				if turf and not owner:GetAttribute("NewPlayer") then -- (nobody could fight them for it)
					local list = present[turf] or {}
					present[turf] = list
					if not table.find(list, owner.UserId) then
						table.insert(list, owner.UserId)
					end
				end
			end
		end
	end
	local gang: { [Turf]: number } = {}
	for e in EnemyAI._activeEnemies do
		if not e.destroyed and e.rootPart and e.humanoid.Health > 0 and e.character:GetAttribute("Faction") == "Criminal" then
			local turf = turfAt(e.rootPart.Position)
			if turf then
				gang[turf] = (gang[turf] or 0) + 1
			end
		end
	end
	for _, turf in turfs do
		if turf.owner and not turf.owner.Parent then
			release(turf) -- (they left the server)
		end
		hold(turf, turf.owner ~= nil or present[turf] ~= nil)
		local id = TurfService.taker(present[turf] or {}, gang[turf] or 0, turf.owner and turf.owner.UserId)
		if id and id == turf.taker then
			turf.progress += dt
		else
			turf.taker, turf.progress = id, 0
		end
		local who = id and Players:GetPlayerByUserId(id)
		if who and turf.progress >= Config.TURF_TAKE_SECONDS then
			take(turf, who)
		else
			publish(turf)
		end
	end
end

-- Every TURF_PAY_EVERY: each owner's turfs pay, in one news line.
local function pay()
	local currency = require(ServerScriptService.PlayerData.CurrencyService)
	local held: { [Player]: number } = {}
	for _, turf in turfs do
		if turf.owner and turf.owner.Parent then
			held[turf.owner] = (held[turf.owner] or 0) + 1
		end
	end
	for player, count in held do
		local paid = 0
		for _ = 1, count do
			paid += currency:City(player.UserId, Economy.TURF_SECONDS, Config.TURF_CASH)
		end
		grantXp(player, Config.TURF_HOLD_XP * count)
		RosterService.news(player, if count == 1 then `Your turf paid {Economy.short(paid)} cash.`
			else `Your {count} turfs paid {Economy.short(paid)} cash.`)
	end
end

function TurfService.start()
	local keepOut = Workspace:FindFirstChild("PatrolKeepOut")
	local folder = Instance.new("Folder")
	folder.Name = "Turfs"
	for _, def in Config.TURFS do
		local region = keepOut and keepOut:FindFirstChild(def.region)
		if not (region and region:IsA("BasePart")) then
			warn(`[Turf] no {def.region} in Workspace.PatrolKeepOut`)
			continue
		end
		local info = Instance.new("Configuration")
		info.Name = def.id
		info:SetAttribute("Name", def.name)
		info:SetAttribute("Center", region.Position)
		info:SetAttribute("Size", region.Size)
		local turf: Turf = { id = def.id, name = def.name, region = region, points = {}, owner = nil, taker = nil,
			progress = 0, info = info, held = false }
		for _, point in CollectionService:GetTagged(SPAWN_POINT_TAG) do
			local at = if point:IsA("BasePart") then point.Position elseif point:IsA("Attachment") then point.WorldPosition else nil
			if at and inside(region, at) then
				table.insert(turf.points, point)
			end
		end
		info:SetAttribute("Floor", math.round(floorOf(region, turf.points) * 10) / 10)
		info.Parent = folder
		table.insert(turfs, turf)
		publish(turf)
	end
	folder.Parent = ReplicatedStorage.Crew
	task.spawn(function()
		local paidAt = os.clock()
		while true do
			local ok, err = pcall(step, TurfService.TICK)
			if not ok then
				warn("[Turf] " .. tostring(err))
			end
			if os.clock() - paidAt >= Config.TURF_PAY_EVERY then
				paidAt = os.clock()
				pcall(pay)
			end
			task.wait(TurfService.TICK)
		end
	end)
end

return TurfService

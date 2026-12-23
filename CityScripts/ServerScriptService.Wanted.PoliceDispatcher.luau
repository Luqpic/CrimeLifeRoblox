-- PoliceDispatcher: police squads for wanted players (police and wanted, Task 2, 2026-11-17).
--
-- One squad per wanted player, topped up every TOPUP_INTERVAL toward SquadPlan.target(stars), the server
-- cap shared highest stars first (SquadPlan.allocate). Officers are the Police / Armed Police templates on
-- the shared EnemyAI, built by EnemyRig like any enemy, with config.targetFilter = "wanted" and
-- config.faction = "Police". The first squad after an alarm spawns in a ring around the robbed location's
-- StatusBillboardAnchor; later ones in a ring around the player; every point passes isValidSpawn. Officers
-- head for where the police believe their player is (design section 9): the player's position during an
-- active robbery (the robbery's entrance when the player is inside it), else the spot an officer or guard
-- last saw them, also in the search window (no live tracking, 2026-11-18); their own chase takes over on
-- sight, and each prefers its squad's player. An officer whose player is cleared, dead or gone takes another
-- wanted player it can see, or walks away and despawns once no player sees it (LEAVE_MIN at least, so it is seen
-- walking off past a death or a bust; LEAVE_TIMEOUT at most); a leaving officer sees nobody for "seen". A player whose
-- heat reaches 0 is forgotten by every AI's provoke memory too (2026-12-03, developer: "Police still target me even when
-- I have no stars": EnemyAI provokedBy outlived a death and a bust). When stars fall, officers above the new squad target leave the same
-- way, Armed Police first. A squad keeps its player through a respawn that kept the stars (2026-11-18). Radio backups
-- (spawnBackup, 2026-12-03) stay outside the squad but walk off the same way once their suspect is no longer wanted.
--
-- Also installs WantedService's seen provider: a wanted player is seen while a live officer within
-- SEEN_RANGE can see them, or a live guard within SEEN_RANGE has them in sight (Witnesses.guardSees, Task 3).
-- Heist police (2026-11-20): spawnLoose takes a target filter and returns the officer's EnemyAI (Heist.Services.
-- HeistPolice sends officers into a robbed building through it), room() is the free POLICE_CAP room, and
-- addSquadHold lets a robbery hold a participant's squad until its first wave.
-- Out of a finished robbery (evict, 2026-12-03): officers left inside a building whose robbery ended come out at its
-- ExitSpawn after the robbers and search where they are now.
-- By car (2026-12-22 evening, developer: "When Polices appear, make them drive up to you with a police car, not spawned out
-- of nowhere"; picker "All street police"): Traffic.PoliceCars registers itself as the carrier (setCarrier) and brings
-- every squad officer and radio backup in a police car; they join the squad as they get out (stepOut), those still in a
-- car count as alive (squad, cap) and a crewed car that sees the player counts as police seeing them. Leaving officers
-- walk back to their car while it takes them (`ai.boarding`). The rings of spawn points below are only used with no
-- carrier (unit tests, or the cars' script failed), and by sendBackup's caller inside a building no path leads into.
-- start() is called by WantedRunner.
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Wanted.Constants)
local SquadPlan = require(ReplicatedStorage.Wanted.SquadPlan)
local WantedService = require(script.Parent.WantedService)
local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI)
local EnemyRig = require(ServerScriptService.Enemy.Scripts.EnemyRig)
local Sight = require(script.Parent.Sight)
local Witnesses = require(script.Parent.Witnesses)
local Stealth = require(ServerScriptService.Movement.Scripts.Stealth)

local PoliceDispatcher = {}

local FACTION = "Police"
-- Where each alarm location's StatusBillboardAnchor lives (names WantedService.onAlarm receives).
local MARKERS = { Bank = "HeistMarkers", SlowFoods = "SlowFoodsMarkers", Gas2Go = "Gas2GoMarkers", NewsStation = "NewsStationMarkers", Casino = "CasinoMarkers" }
-- The four robbery locations' roots (CityMerge/phase3/locations.md 6.1): main models are one box each, the
-- zone folders one box per zone part. Map.Robbery's children are boxes too.
-- Each markers model's location model (the building the robber is in).
-- A dotted path from Workspace where the model is not top level (the casino, 2026-11-28).
local LOCATION_MODEL = { HeistMarkers = "Bank", SlowFoodsMarkers = "SlowFoods", Gas2GoMarkers = "Gas2Go", NewsStationMarkers = "NewsStation", CasinoMarkers = "Map.Robbery.CasinoMain" }
local ROBBERY_MODELS = { "SlowFoods", "Gas2Go", "NewsStation", "Bank", "BankVault" }
local ROBBERY_ZONE_FOLDERS = { "SlowFoodsZones", "Gas2GoZones", "NewsStationZones", "HeistZones", "CasinoZones" }

-- ===== where police may stand =====

local boxes -- { plots = { {cframe, size} }, robbery = { {cframe, size} } }, measured once (static geometry)
local groundRoots -- road and footpath containers (not Workspace.Ground: one baseplate under the whole city)

local function partBox(part: BasePart)
	return { part.CFrame, part.Size }
end

local function getBoxes()
	if boxes then
		return boxes
	end
	local plots, robbery = {}, {}
	for _, plot in Workspace.Plots:GetChildren() do
		if plot:IsA("BasePart") then
			table.insert(plots, partBox(plot))
		end
	end
	for _, name in ROBBERY_MODELS do
		local model = Workspace:FindFirstChild(name)
		if model and model:IsA("Model") then
			table.insert(robbery, { model:GetBoundingBox() })
		end
	end
	for _, name in ROBBERY_ZONE_FOLDERS do
		local folder = Workspace:FindFirstChild(name)
		for _, zone in folder and folder:GetChildren() or {} do
			if zone:IsA("BasePart") then
				table.insert(robbery, partBox(zone))
			end
		end
	end
	for _, child in Workspace.Map.Robbery:GetChildren() do
		if child:IsA("Model") then
			table.insert(robbery, { child:GetBoundingBox() })
		end
	end
	boxes = { plots = plots, robbery = robbery }
	return boxes
end

local function isGround(instance: Instance): boolean
	if not groundRoots then
		local map = Workspace.Map
		groundRoots = { map.City.Roads, map.Roads, map.City.FootPaths }
	end
	for _, root in groundRoots do
		if instance:IsDescendantOf(root) then
			return true
		end
	end
	return false
end

-- A plot counts by its footprint (any height above or below the plate); a robbery box in full.
local function inBox(box, position: Vector3, footprintOnly: boolean): boolean
	local cframe, size = box[1], box[2]
	local p = cframe:PointToObjectSpace(position)
	return math.abs(p.X) <= size.X / 2
		and math.abs(p.Z) <= size.Z / 2
		and (footprintOnly or math.abs(p.Y) <= size.Y / 2)
end

local function policeFolder(): Folder
	local folder = Workspace:FindFirstChild("Police")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Police"
		folder.Parent = Workspace
	end
	return folder :: Folder
end

-- The rays and the line-of-sight probe live in Sight (Task 3: shared with witnesses and guards).
local worldParams = Sight.params
-- Would an officer standing at `position` be in view from `eye`?
PoliceDispatcher._inSight = Sight.inSight

function PoliceDispatcher._reaches(from: Vector3, to: Vector3): boolean
	local path = PathfindingService:CreatePath(Constants.POLICE_AGENT)
	local ok = pcall(function()
		path:ComputeAsync(from, to)
	end)
	return ok and path.Status == Enum.PathStatus.Success
end

-- The ExitSpawn of the robbery location whose box holds `position`, or nil.
local function entranceNear(position: Vector3): Vector3?
	for _, name in MARKERS do
		local markers = Workspace:FindFirstChild(name)
		local location: Instance? = markers and LOCATION_MODEL[name] and Workspace or nil
		for part in string.gmatch(location and LOCATION_MODEL[name] or "", "[^%.]+") do
			location = location and location:FindFirstChild(part)
		end
		if location and location:IsA("Model") and inBox({ location:GetBoundingBox() }, position, false) then
			for _, child in markers:GetChildren() do
				if child:IsA("BasePart") and string.sub(child.Name, -9) == "ExitSpawn" then
					return child.Position
				end
			end
		end
	end
	return nil
end

-- The cheap checks (rays and boxes only): not in a plot's footprint or a robbery building's box, on road or
-- footpath ground; with a player, out of that player's line of sight. Returns the first reason that failed.
function PoliceDispatcher._cheapReason(position: Vector3, player: Player?): string?
	local b = getBoxes()
	for _, box in b.plots do
		if inBox(box, position, true) then
			return "plot"
		end
	end
	for _, box in b.robbery do
		if inBox(box, position, false) then
			return "robbery"
		end
	end
	local params = worldParams()
	local hit = Workspace:Raycast(position, Vector3.new(0, -Constants.GROUND_PROBE, 0), params)
	if not hit or not isGround(hit.Instance) then
		return "ground"
	end
	if not player then
		return nil
	end
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not character:FindFirstChild("HumanoidRootPart") then
		return "no character"
	end
	if PoliceDispatcher._inSight(head.Position, position) then
		return "sight"
	end
	return nil
end

-- The expensive check: a path to the player, or, when no path leads to the player (the robbery interiors are
-- cut off from the city's navmesh: measured at SlowFoods, door to inside NoPath), to the entrance of the
-- robbery location they are in, its ExitSpawn marker. Each ComputeAsync spends one from `budget` when given;
-- an empty budget fails the check.
local function reachesPlayer(position: Vector3, player: Player, budget): boolean
	local function reaches(to: Vector3): boolean
		if budget then
			if budget.paths <= 0 then
				return false
			end
			budget.paths -= 1
		end
		return PoliceDispatcher._reaches(position, to)
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	if reaches(root.Position) then
		return true
	end
	local entrance = entranceNear(root.Position)
	return entrance ~= nil and reaches(entrance)
end

-- Can a police officer stand at `position` (SPAWN_HEIGHT above its ground)? The cheap checks, then with a
-- player the path check. Returns false and the first reason that failed.
function PoliceDispatcher.isValidSpawn(position: Vector3, player: Player?): (boolean, string?)
	local why = PoliceDispatcher._cheapReason(position, player)
	if why then
		return false, why
	end
	if player and not reachesPlayer(position, player) then
		return false, "path"
	end
	return true
end

-- A valid point in the ring rMin..rMax (horizontal) around `center`, or nil after SPAWN_SAMPLES samples or
-- when `budget` runs out of path checks (slow fill fix, 2026-11-17: only path checks are budgeted).
-- No player and no budget (patrols, 2026-11-20): the cheap checks only.
local function findSpawn(center: Vector3, rMin: number, rMax: number, player: Player?, budget): Vector3?
	for i = 1, Constants.SPAWN_SAMPLES do
		if budget and budget.paths <= 0 then
			return nil
		end
		if i % 50 == 0 then
			task.wait() -- spread the rays over frames
		end
		local angle = math.random() * 2 * math.pi
		local radius = rMin + math.random() * (rMax - rMin)
		local top = Vector3.new(center.X + math.cos(angle) * radius, Constants.SAMPLE_TOP_Y, center.Z + math.sin(angle) * radius)
		local hit = Workspace:Raycast(top, Vector3.new(0, -Constants.SAMPLE_DEPTH, 0), worldParams())
		if hit and isGround(hit.Instance) then
			local position = hit.Position + Vector3.new(0, Constants.SPAWN_HEIGHT, 0)
			if not PoliceDispatcher._cheapReason(position, player) and (player == nil or reachesPlayer(position, player, budget)) then
				return position
			end
		end
	end
	return nil
end

-- ===== squads =====

local squads = {} -- [Player] = { [record] = true }; record = { ai, owner }
local leaving = {} -- [record] = time it started leaving
local alarmAnchor = {} -- [Player] = anchor position for that player's next spawn round
local lastSeen = {} -- [Player] = where an officer last saw them
local leavingAi = setmetatable({}, { __mode = "k" }) -- [EnemyAI] = true while leaving: sees nobody for "seen"
local nextTopUp = 0
type Carrier = {
	send: (player: Player, template: string, n: number, squad: boolean, onOut: ((any) -> ())?) -> boolean, -- a car with n officers sets off
	aboard: (player: Player) -> (number, number), -- squad officers on their way to them: police, armed
	total: () -> number, -- all squad officers in cars
	sees: (player: Player, at: Vector3, range: number) -> boolean, -- a crewed car within range has them in sight
}
local carrier: Carrier? = nil
local lastCar: { [Player]: number } = {} -- when a squad car last set off for them
local REPLACE_WAIT = 15 -- s: one lost officer is replaced by a car of its own only this long after the last car
local toppingUp = false
-- Play-check aid, off by default: when true, every spawn is logged in _spawnLog (last 40).
PoliceDispatcher.debug = false
PoliceDispatcher._spawnLog = {}

local function isWanted(player): boolean
	return (player:GetAttribute("WantedStars") or 0) >= 1
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid.RootPart
	end
	return nil
end

local function isLive(record): boolean
	return not record.ai.destroyed and record.ai.state ~= EnemyAI.State.Dead
end

local function forget(record)
	leaving[record] = nil
	local squad = record.owner and squads[record.owner]
	if squad then
		squad[record] = nil
	end
end

-- `owner` nil (spawnLoose: the admin panel, heist police): the officer joins no squad and patrols where it stands;
-- its character and EnemyAI are returned. `targetFilter` (heist police, 2026-11-20) replaces "wanted".
local function spawnOfficer(templateName: string, position: Vector3, owner: Player?, alarm: boolean, targetFilter: ((Player) -> boolean)?): (Model?, any)
	local template = ServerStorage.EnemyTemplates:FindFirstChild(templateName)
	if not template then
		warn(`PoliceDispatcher: no template {templateName}`)
		return
	end
	local character, weapon, config = EnemyRig.build(template, templateName)
	if not character or not weapon then
		return
	end
	local record = { owner = owner }
	config.faction = FACTION
	config.targetFilter = targetFilter or isWanted
	config.preferTarget = function()
		return record.owner
	end
	CollectionService:AddTag(character, "Witness")
	EnemyRig.place(character, weapon, CFrame.new(position), policeFolder())

	local root = owner and rootOf(owner)
	record.ai = EnemyAI.new(character, weapon, root and root.Position or position, function()
		forget(record)
	end, config)
	if not owner then
		return character, record.ai
	end
	squads[owner] = squads[owner] or {}
	squads[owner][record] = true

	if not PoliceDispatcher.debug then
		return character, record.ai
	end
	local ownerCharacter = owner.Character
	table.insert(PoliceDispatcher._spawnLog, {
		template = templateName,
		distance = root and (root.Position - position).Magnitude or -1,
		seenAtSpawn = ownerCharacter ~= nil and record.ai:canSee(ownerCharacter),
		alarm = alarm,
		time = os.clock(),
	})
	if #PoliceDispatcher._spawnLog > 40 then
		table.remove(PoliceDispatcher._spawnLog, 1)
	end
	return character, record.ai
end

local function countLive(): number
	local n = 0
	for _, ai in EnemyAI.getLive() do
		if ai.config.faction == FACTION then
			n += 1
		end
	end
	return n + (if carrier then carrier.total() else 0)
end

-- Seams for PoliceSpawnPoint_Test (final review 2026-11-17): count the searches, spawn nothing.
PoliceDispatcher._findSpawn = findSpawn
PoliceDispatcher._spawnOfficer = spawnOfficer

-- Admin (2026-11-20): one officer at `position` outside any squad. It patrols there, engages only wanted players
-- (or whom `targetFilter` accepts: heist police, 2026-11-20) and stays until it is killed or cleared. Returns its
-- character and EnemyAI, or nil.
function PoliceDispatcher.spawnLoose(templateName: string, position: Vector3, targetFilter: ((Player) -> boolean)?): (Model?, any)
	return spawnOfficer(templateName, position, nil, false, targetFilter)
end

-- Radio backup for `suspect` (PoliceBrain.callBackup, 2026-12-03): outside the squad, which would shed it as surplus at
-- once, but it leaves like a squad officer: once `suspect` is no longer wanted and it sees no other wanted player, it
-- walks off (tick, startLeaving). Loose, backups stayed in the city for good and searched round a busted suspect
-- (measured: eight of them closing to 1 to 8 studs under the BUSTED screen; developer: "don't immediately remove the
-- police when I am dead or busted menu, make them walk away so it looks realistic").
local backups = {} -- [record] = suspect
function PoliceDispatcher.spawnBackup(templateName: string, position: Vector3, suspect: Player): (Model?, any)
	local character, ai = spawnOfficer(templateName, position, nil, false)
	if ai then
		backups[{ ai = ai }] = suspect
	end
	return character, ai
end

------------------------------------------------------------------------------------------------ by car
-- Returns the one before it: a unit test puts that back (run from a server Script it shares the live cars' module).
function PoliceDispatcher.setCarrier(c: Carrier?): Carrier?
	local was = carrier
	carrier = c
	return was
end

-- An officer getting out of a police car, seated at `at`: into `suspect`'s squad, or as radio backup.
function PoliceDispatcher.stepOut(templateName: string, at: CFrame, suspect: Player, squad: boolean): (Model?, any)
	local character, ai
	if squad then
		character, ai = spawnOfficer(templateName, at.Position, suspect, false)
	else
		character, ai = PoliceDispatcher.spawnBackup(templateName, at.Position, suspect)
	end
	if character then
		character:PivotTo(at)
	end
	return character, ai
end

-- `n` backup officers for `suspect` by car. False when none can be sent (no cars, no road to them, the car cap).
-- `onOut(ai)`: called with each as they get out (a store robbery's wave: Heist.Services.HeistPolice).
function PoliceDispatcher.sendBackup(templateName: string, n: number, suspect: Player, onOut: ((any) -> ())?): boolean
	return carrier ~= nil and carrier.send(suspect, templateName, n, false, onOut)
end

-- Is this officer on its way out of it all (startLeaving)?
function PoliceDispatcher.isLeaving(ai: any): boolean
	return leavingAi[ai] == true
end

-- Heist police (2026-11-20): how many more police may be alive under POLICE_CAP (squads, loose and leaving count).
function PoliceDispatcher.room(): number
	return Constants.POLICE_CAP - countLive()
end

-- Heist police (2026-11-20): a hold keeps a wanted player's squad from spawning (HeistPolice: until the robbery's
-- first wave). isHeld is true while any registered hold says so; a throwing hold holds nobody.
local holds = {}
function PoliceDispatcher.addSquadHold(isHeld: (Player) -> boolean)
	table.insert(holds, isHeld)
	return {
		Disconnect = function()
			local i = table.find(holds, isHeld)
			if i then table.remove(holds, i) end
		end,
	}
end

function PoliceDispatcher.isHeld(player): boolean
	for _, isHeld in holds do
		local ok, held = pcall(isHeld, player)
		if ok and held == true then
			return true
		end
	end
	return false
end

-- One player's spawn round: up to n officers, `police` / `armed` still owed by kind. Around the robbed
-- location (`anchor`) first; where its ring has no valid point (SlowFoods' own box covers most of it), around
-- the player as for a top-up. A ring that found no point is not searched again this round, and a round with
-- no point at all stops (final review 2026-11-17). The round's searches share SPAWN_PATH_BUDGET path checks
-- (slow fill fix, 2026-11-17): a player off the navmesh (an interior, a roof) costs at most that many path
-- computations per round and cannot starve the other squads, while cheap misses (sight, ground) cost none.
function PoliceDispatcher._spawnRound(player: Player, n: number, anchor: Vector3?, police: number, armed: number)
	if carrier then
		-- by car: what is owed, plain police first, in as many cars as it takes (SquadPlan.loads)
		police = math.clamp(police, 0, n)
		armed = math.clamp(armed, 0, n - police)
		local now = os.clock()
		if police + armed == 1 and now - (lastCar[player] or 0) < REPLACE_WAIT then
			return
		end
		for _, load in SquadPlan.loads(police, armed, player:GetAttribute("WantedStars") or 0) do
			if carrier.send(player, load.template, load.n, true) then
				lastCar[player] = now
			end
		end
		return
	end
	local budget = { paths = Constants.SPAWN_PATH_BUDGET }
	for _ = 1, n do
		local root = rootOf(player)
		if not root or not isWanted(player) then
			break
		end
		local position = anchor and PoliceDispatcher._findSpawn(anchor, Constants.ALARM_RING_MIN, Constants.ALARM_RING_MAX, player, budget)
		local fromAlarm = position ~= nil
		if not position then
			anchor = nil
			position = PoliceDispatcher._findSpawn(root.Position, Constants.TOPUP_RING_MIN, Constants.TOPUP_RING_MAX, player, budget)
		end
		if not position then
			break
		end
		local templateName = if police > 0 or armed <= 0 then "Police" else "Armed Police"
		if templateName == "Police" then
			police -= 1
		else
			armed -= 1
		end
		PoliceDispatcher._spawnOfficer(templateName, position, player, fromAlarm)
	end
end

PoliceDispatcher._players = function()
	return Players:GetPlayers()
end

-- A held player (addSquadHold) asks for no officers (stars 0 to SquadPlan) while its live ones still count.
local function topUp()
	local requests = {}
	local inSquads = 0
	for _, player in PoliceDispatcher._players() do
		if isWanted(player) and rootOf(player) then
			local alive = 0
			for record in squads[player] or {} do
				if isLive(record) then
					alive += 1
				end
			end
			if carrier then
				local police, armed = carrier.aboard(player)
				alive += police + armed
			end
			inSquads += alive
			local held = PoliceDispatcher.isHeld(player)
			table.insert(requests, {
				player = player,
				stars = if held then 0 else player:GetAttribute("WantedStars"),
				alive = alive,
				held = held,
			})
		end
	end
	-- Officers outside these squads (leaving ones) still count against the server cap.
	local allowed = SquadPlan.allocate(requests, Constants.POLICE_CAP - (countLive() - inSquads))
	for _, request in requests do
		local player = request.player
		if request.held then
			continue -- keeps its alarm ring for the first round after the hold
		end
		local n = allowed[player] or 0
		-- An alarm sends only the round right after it; with no room now, the next round is a normal top-up.
		local anchor = alarmAnchor[player]
		alarmAnchor[player] = nil
		if n > 0 then
			local police, armed = SquadPlan.target(request.stars)
			if carrier then
				local policeIn, armedIn = carrier.aboard(player)
				police -= policeIn
				armed -= armedIn
			end
			for record in squads[player] or {} do
				if isLive(record) then
					if record.ai.character:GetAttribute("EnemyTemplate") == "Armed Police" then
						armed -= 1
					else
						police -= 1
					end
				end
			end
			PoliceDispatcher._spawnRound(player, n, anchor, police, armed)
		end
	end
end

-- Seams for HeistSquadHold_Test (2026-11-20).
PoliceDispatcher._topUp = topUp
PoliceDispatcher._alarmAnchor = alarmAnchor

-- A wanted, living player this officer can see, or nil.
local function visibleWanted(ai)
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if root and isWanted(player)
			and (root.Position - ai.rootPart.Position).Magnitude <= ai.config.detectionRadius
			and ai:canSee(player.Character)
		then
			return player
		end
	end
	return nil
end

local function seenByAnyPlayer(ai): boolean
	for _, player in Players:GetPlayers() do
		if rootOf(player) and ai:canSee(player.Character) then
			return true
		end
	end
	return false
end

local function startLeaving(record, now: number)
	leaving[record] = now
	record.owner = nil
	local ai = record.ai
	leavingAi[ai] = true
	ai.config.targetFilter = function() return false end -- leaving: engage nobody
	ai:_setState(EnemyAI.State.Patrol) -- not Search: that would walk it to the player's last known spot
	-- Walk away from the nearest player: the patrol picks its next point around this.
	local nearest, best = nil, math.huge
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local d = root and (root.Position - ai.rootPart.Position).Magnitude
		if d and d < best then
			nearest, best = root, d
		end
	end
	if nearest then
		local away = ai.rootPart.Position - nearest.Position
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude < 1e-3 then
			away = Vector3.new(1, 0, 0)
		end
		ai.spawnPosition = PoliceDispatcher._leavePoint(ai.rootPart.Position, away.Unit)
		ai:_clearPath()
	end
end

-- Where a leaving officer heads: of 8 bearings, the most open one, leaning away from the player, and short of what
-- it runs into (2026-12-03: two officers who cuffed a suspect against a wall were sent through the building, found no
-- path to any point there and stood beside the suspect until LEAVE_TIMEOUT).
function PoliceDispatcher._leavePoint(from: Vector3, away: Vector3): Vector3
	local params = worldParams()
	local reach = Constants.LEAVE_DISTANCE
	local best, bestScore = from + away * reach, -math.huge
	for i = 0, 7 do
		local direction = CFrame.Angles(0, math.rad(i * 45), 0):VectorToWorldSpace(away)
		local hit = Workspace:Raycast(from, direction * reach, params)
		local open = if hit then hit.Distance else reach
		local score = open / reach + 0.5 * direction:Dot(away)
		if score > bestScore then
			best, bestScore = from + direction * (if hit then math.max(open - 10, 0) else reach), score
		end
	end
	return best
end

-- Stars fell (final review 2026-11-17): officers above SquadPlan.target leave by the leave path, per kind,
-- Armed Police first. Every record left in `squad` is live (tick dropped the rest).
local function shed(squad, stars: number, now: number)
	local byKind = { Police = {}, Armed = {} }
	for record in squad do
		local kind = if record.ai.character:GetAttribute("EnemyTemplate") == "Armed Police" then "Armed" else "Police"
		table.insert(byKind[kind], record)
	end
	local police, armed = SquadPlan.surplus(stars, #byKind.Police, #byKind.Armed)
	for _, kind in { "Armed", "Police" } do
		for i = 1, if kind == "Armed" then armed else police do
			local record = byKind[kind][i]
			squad[record] = nil
			startLeaving(record, now)
		end
	end
end

-- Where the police believe `player` is, or nil when they have no idea. An active robbery near its building
-- gives the place away (design section 9); otherwise the spot an officer or guard last saw them. The search
-- window adds no live tracking (developer decision 2026-11-18): officers search the last-seen spot and
-- re-engage only on sight; a squad that never saw the player patrols where it last went.
-- Robbers inside a building the police can walk into (2026-11-20, developer: "the polices wouldn't enter the building.
-- They should"): whether a path from the entrance reaches the robber, rechecked every REACH_RECHECK seconds.
local REACH_RECHECK = 3
-- While their robber is in there, squad officers close in to this share of their engage range (about 9 studs), as
-- the store waves do (HeistPolice plan preferredRangeFraction), instead of shooting in from 50 studs out.
local STORE_CLOSE_IN = 0.1
local reachCache: { [Player]: { at: number, inside: boolean } } = {}
Players.PlayerRemoving:Connect(function(player)
	reachCache[player] = nil
end)

local function believedPosition(player: Player, root: BasePart?): Vector3?
	if root and WantedService.inActiveRobbery(player) then
		-- In a robbery building: the robber themselves when the interior is reachable from its entrance (SlowFoods and
		-- Gas2Go since the 1.5-stud agent, 2026-11-20), else the entrance (past the Bank's obby pit, for one).
		local entrance = entranceNear(root.Position)
		if not entrance then
			return root.Position
		end
		local now = os.clock()
		local cached = reachCache[player]
		if not cached or now - cached.at >= REACH_RECHECK then
			cached = { at = now, inside = PoliceDispatcher._reaches(entrance, root.Position) }
			reachCache[player] = cached
		end
		return if cached.inside then root.Position else entrance
	end
	return lastSeen[player]
end

-- Where a police car sent for `player` drives: to them, or to the door of the building they rob when no path leads in.
function PoliceDispatcher.callPosition(player: Player): Vector3?
	local root = rootOf(player)
	if not root then
		return nil
	end
	return if WantedService.inActiveRobbery(player) then believedPosition(player, root) else root.Position
end

-- Patrols (2026-11-20): where the police believe a wanted player is (the squads' own rule), or nil.
function PoliceDispatcher.believedPosition(player: Player): Vector3?
	return if isWanted(player) then believedPosition(player, rootOf(player)) else nil
end

-- Every DISPATCH_TICK: squads of players no longer wanted break up, squads head for the believed position,
-- leavers despawn out of sight; every TOPUP_INTERVAL a top-up runs on its own thread (one at a time, so the
-- cap holds) and cannot stall this loop.
local function tick(now: number)
	local adopted = {} -- applied after the walk: no new keys in squads while iterating it
	for player, squad in squads do
		-- A wanted player between characters (a self-reset keeps the stars) keeps the squad, searching as before.
		local wanted = player.Parent == Players and isWanted(player)
		local root = if wanted then rootOf(player) else nil
		for record in squad do
			if not isLive(record) then
				squad[record] = nil
			elseif not wanted then
				squad[record] = nil
				local other = visibleWanted(record.ai)
				if other then
					record.owner = other
					table.insert(adopted, record)
				else
					startLeaving(record, now)
				end
			else
				local believed = believedPosition(player, root)
				if believed and not record.ai.boarding then -- (not one getting back into its car: Traffic.PoliceCars)
					record.ai.spawnPosition = believed -- a later patrol circles here, not the spawn point
					record.ai:investigate(believed)
				end
				-- Squads follow a robber into a store (2026-11-20, developer picker "Squads follow + a store wave").
				local cached = reachCache[player]
				local inside = root ~= nil and WantedService.inActiveRobbery(player) and cached ~= nil and cached.inside
				record.preferredRange = record.preferredRange or record.ai.config.preferredRangeFraction
				record.ai.config.preferredRangeFraction = if inside then STORE_CLOSE_IN else record.preferredRange
			end
		end
		if wanted then
			shed(squad, player:GetAttribute("WantedStars") or 0, now)
		end
		if next(squad) == nil then
			squads[player] = nil
		end
	end
	for _, record in adopted do
		squads[record.owner] = squads[record.owner] or {}
		squads[record.owner][record] = true
	end
	for record, suspect in backups do
		if not isLive(record) then
			backups[record] = nil
		elseif not (suspect.Parent == Players and isWanted(suspect)) and not visibleWanted(record.ai) then
			backups[record] = nil
			startLeaving(record, now)
		end
	end
	for record, since in leaving do
		if not isLive(record) then
			leaving[record] = nil
		elseif now - since >= Constants.LEAVE_TIMEOUT
			or (now - since >= Constants.LEAVE_MIN and not record.ai.boarding and not seenByAnyPlayer(record.ai)) then
			leaving[record] = nil
			record.ai:destroy()
		end
	end
	if now >= nextTopUp and not toppingUp then
		nextTopUp = now + Constants.TOPUP_INTERVAL
		toppingUp = true
		task.spawn(function()
			local ok, err = pcall(topUp)
			toppingUp = false
			if not ok then
				warn("[PoliceDispatcher] top-up failed: " .. tostring(err))
			end
		end)
	end
end

-- Seen: a live officer, not leaving, within SEEN_RANGE has line of sight to the player, or a live guard
-- within SEEN_RANGE does (Task 3); records where. Strictly a boolean.
-- `except` (2026-11-21): a body that does not count, the officer a takedown is killing.
function PoliceDispatcher.isSeen(player: Player, except: Instance?): boolean
	local root = rootOf(player)
	if not root then
		return false
	end
	-- Crouch stealth (2026-11-20): a crouched or hidden player is seen only within its StealthRange.
	local range = Stealth.noticeRange(player.Character, Constants.SEEN_RANGE)
	for _, ai in EnemyAI.getLive() do
		if ai.config.faction == FACTION
			and ai.character ~= except
			and not leavingAi[ai]
			and (ai.rootPart.Position - root.Position).Magnitude <= range
			and ai:canSee(player.Character)
		then
			lastSeen[player] = root.Position
			return true
		end
	end
	if Witnesses.guardSees(root.Position, range, except) or (carrier and carrier.sees(player, root.Position, range)) then
		lastSeen[player] = root.Position
		return true
	end
	return false
end

-- ===== out of a finished robbery =====

-- 2026-12-03 (developer: "If you have a gun fight inside of the robbery places and the building automatically finishes,
-- you will be teleported out but teh police you fought with is stuck inside"; picker "Come out after you"): a robbery
-- ends (its LocationState leaves Active, after its timer's eject has put the robbers at the ExitSpawn) and EVICT_DELAY s
-- later every live officer still in the building's zones stands up round the ExitSpawn (EVICT_MIN to EVICT_MAX out, on
-- the ground there, never back inside) and searches where the nearest wanted player now stands; squads believe it too.
-- Guards (not the Police faction) keep their posts; an officer whose target is still inside stays on them.
local EVICT_DELAY, EVICT_MIN, EVICT_MAX, EVICT_NEAR = 1.5, 8, 14, 60
local ZONE_FOLDER = { Bank = "HeistZones", SlowFoods = "SlowFoodsZones", Gas2Go = "Gas2GoZones",
	NewsStation = "NewsStationZones", Casino = "CasinoZones" }

local function exitOf(loc: string): Vector3?
	local markers = Workspace:FindFirstChild(MARKERS[loc] or "")
	for _, child in markers and markers:GetChildren() or {} do
		if child:IsA("BasePart") and string.sub(child.Name, -9) == "ExitSpawn" then
			return child.Position
		end
	end
	return nil
end

-- Returns how many officers came out.
function PoliceDispatcher.evict(loc: string): number
	local zones = {}
	local folder = Workspace:FindFirstChild(ZONE_FOLDER[loc] or "")
	for _, zone in folder and folder:GetChildren() or {} do
		if zone:IsA("BasePart") then
			table.insert(zones, partBox(zone))
		end
	end
	local exit = exitOf(loc)
	if #zones == 0 or not exit then
		return 0
	end
	local function inside(position: Vector3): boolean
		for _, box in zones do
			if inBox(box, position, false) then
				return true
			end
		end
		return false
	end
	local wanted = {}
	for _, player in Players:GetPlayers() do
		local root = isWanted(player) and rootOf(player)
		if root and not inside(root.Position) and (root.Position - exit).Magnitude <= EVICT_NEAR then
			table.insert(wanted, root)
			lastSeen[player] = root.Position -- the squads' believed spot: out here now, not where it was in there
		end
	end
	local moved = 0
	for _, ai in EnemyAI.getLive() do
		local root = ai.rootPart
		local target = typeof(ai.target) == "Instance" and ai.target:IsA("Player") and rootOf(ai.target)
		if ai.config.faction ~= FACTION or not (root and root.Parent) or not inside(root.Position)
			or (target and inside(target.Position))
		then
			continue
		end
		local spot = nil
		for _ = 1, 16 do
			local angle = math.random() * 2 * math.pi
			local radius = EVICT_MIN + math.random() * (EVICT_MAX - EVICT_MIN)
			local top = exit + Vector3.new(math.cos(angle) * radius, 6, math.sin(angle) * radius)
			local hit = Workspace:Raycast(top, Vector3.new(0, -14, 0), worldParams())
			if hit and math.abs(hit.Position.Y - exit.Y) < 4 and not inside(hit.Position) then
				spot = hit.Position + Vector3.new(0, Constants.SPAWN_HEIGHT, 0)
				break
			end
		end
		spot = spot or exit + Vector3.new(0, Constants.SPAWN_HEIGHT, 0)
		ai:_clearPath()
		ai.character:PivotTo(CFrame.lookAt(spot, Vector3.new(exit.X, spot.Y, exit.Z)))
		ai.spawnPosition = spot
		local chased, best = nil, math.huge
		for _, theirs in wanted do
			local d = (theirs.Position - spot).Magnitude
			if d < best then
				chased, best = theirs, d
			end
		end
		if chased then
			ai:investigate(chased.Position)
			ai.lastKnownPosition = chased.Position
		end
		moved += 1
	end
	return moved
end

function PoliceDispatcher.start()
	WantedService.setSeenProvider(PoliceDispatcher.isSeen)
	task.spawn(function()
		local shared = ReplicatedStorage:WaitForChild("HeistShared", 30)
		local states = shared and shared:WaitForChild("LocationState", 30)
		if not states then
			warn("[PoliceDispatcher] no HeistShared.LocationState: police are not moved out of finished robberies")
			return
		end
		for loc in MARKERS do
			local attribute = loc .. "State"
			local last = states:GetAttribute(attribute)
			states:GetAttributeChangedSignal(attribute):Connect(function()
				local now = states:GetAttribute(attribute)
				if last == "Active" and now ~= "Active" then
					task.delay(EVICT_DELAY, function()
						local ok, err = pcall(PoliceDispatcher.evict, loc)
						if not ok then
							warn("[PoliceDispatcher] evict " .. loc .. ": " .. tostring(err))
						end
					end)
				end
				last = now
			end)
		end
	end)
	local function forgetPlayer(player)
		alarmAnchor[player] = nil
		lastSeen[player] = nil
		lastCar[player] = nil
		for _, ai in EnemyAI.getLive() do
			if ai.provokedBy then
				ai.provokedBy[player] = nil
			end
		end
	end
	WantedService.Changed:Connect(function(player, heat)
		if heat <= 0 then
			forgetPlayer(player)
		elseif heat >= 1 and not squads[player] and not lastCar[player] then
			nextTopUp = 0 -- newly wanted: the first car sets off now
		end
	end)
	Players.PlayerRemoving:Connect(forgetPlayer)
	WantedService.Alarmed:Connect(function(locationName: string, players: { Player })
		local markers = Workspace:FindFirstChild(MARKERS[locationName] or "")
		local anchor = markers and markers:FindFirstChild("StatusBillboardAnchor")
		if not anchor then
			return
		end
		for _, player in players do
			alarmAnchor[player] = anchor.Position
		end
		nextTopUp = 0 -- the first squad goes now, not at the next top-up
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(tick, os.clock())
			if not ok then
				warn("[PoliceDispatcher] tick failed: " .. tostring(err))
			end
			task.wait(Constants.DISPATCH_TICK)
		end
	end)
end

return PoliceDispatcher

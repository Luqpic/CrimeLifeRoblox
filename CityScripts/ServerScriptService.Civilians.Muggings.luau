--!strict
-- Muggings (2026-12-05, developer: "Criminals also can attack civilians too"; picker "Street muggings now and then": a
-- criminal near civilians picks one, aims at them (hands up, begging), takes cash, and shoots or punches if they run;
-- others flee or call the police; never close to a player's spawn plot). Turf gangs never leave their areas and the
-- civilians walk 130 to 200 studs from them (measured), so the muggers are street criminals (picker "Street muggers"):
--   when    every EVERY_MIN..EVERY_MAX s, at most MAX_ACTIVE at once, round a player: a civilian walking about (mode
--           normal, not seated) CIV_NEAR..CIV_FAR studs from them, no spawn plot within PLOT_KEEP
--   who     a lone criminal (TEMPLATES: two with pistols, one with a crowbar) built by EnemyRig on the ground SPAWN_DIST
--           studs from that civilian, out of every player's sight; an EnemyAI of the Criminal faction that fights only a
--           player who hits it (and police, by faction, as any criminal)
--   how     the AI is held (moveLockUntil, as EnemyMoves holds it) while this drives it: it walks up (its own path
--           finding), the civilian goes to CivilianService's MODES.mugged (hands up, begging) once it is close, the
--           mugger stands HOLD s with the weapon on them and talks; RUN_CHANCE of them bolt: a pistol fires SHOTS shots
--           through ShotResolver (its own weapon: damage, tracers, sounds as any NPC shot), the crowbar chases and
--           swings; the rest hand it over and hurry off. Then it walks off, away from the players, and is removed
--           once nobody has seen it for GONE_UNSEEN s.
--   people  civilians within WITNESS flee; one further off phones the police (MODES.call with a mugger): the nearest
--           police officer on patrol within POLICE_RANGE heads there (EnemyAI.investigate; seeing the criminal, the
--           factions fight as they do).
--   abort   the mugger hurt, given a target, stunned or downed, or the civilian gone: it is let go at once (the
--           civilian runs) and fights or patrols as the AI decides; it is removed once unseen like the rest.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Muggings = {}
Muggings.EVERY_MIN, Muggings.EVERY_MAX = 35, 70
Muggings.MAX_ACTIVE = 1
Muggings.CIV_NEAR, Muggings.CIV_FAR = 35, 200 -- studs from a player to the civilian picked
Muggings.SPAWN_DISTS = { 40, 60, 80 } -- studs from the civilian the mugger starts (ahead of where it walks: they meet)
-- out of every player's sight, or (open streets: everything round a civilian near you is in sight, measured) at least
-- POP_FAR studs from every player
Muggings.POP_FAR = 110
Muggings.PLOT_KEEP = 90 -- studs from any spawn plot
Muggings.HOLD = 3.2 -- s the weapon stays on a civilian who hands it over
Muggings.RUN_CHANCE = 0.35
Muggings.SHOTS = 2
Muggings.WITNESS = 40
Muggings.POLICE_RANGE = 320
Muggings.GONE_UNSEEN = 6
Muggings.LIFE_MAX = 150 -- s a mugger lives at most (removed when unseen after that)
Muggings.TEMPLATES = { "Offender", "Smuggler", "Thug" }
local CATCH = 6 -- studs: close enough to hold them up
local NOTICE = 16 -- studs: the civilian sees the mugger coming and freezes
local APPROACH_MAX = 20 -- s to get there
local LEAVE_DIST = 80 -- studs it walks off after

local DEMAND = { "Wallet. Now.", "Hands where I can see them.", "Empty your pockets.", "Nice and slow.",
	"Don't make me ask twice." }
local TAKEN = { "Pleasure doing business.", "Now get lost.", "Smart choice.", "Keep walking." }
local BOLTED = { "Hey! Get back here!", "Big mistake!", "You wanna run?!" }

local active = 0

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function pick(list: { string }): string
	return list[math.random(#list)]
end

-- A mode a civilian can be mugged from: walking about, nothing else going on.
function Muggings.canMug(mode: string?, seated: boolean): boolean
	return mode == "normal" and not seated
end

-- Is `at` far enough from every spawn plot?
function Muggings.awayFromPlots(at: Vector3, plots: { Vector3 }): boolean
	for _, p in plots do
		if flat(p - at).Magnitude < Muggings.PLOT_KEEP then
			return false
		end
	end
	return true
end

local function plotSpots(): { Vector3 }
	local spots = {}
	local plots = Workspace:FindFirstChild("Plots")
	for _, p in (if plots then plots:GetChildren() else {}) do
		if p:IsA("PVInstance") then
			table.insert(spots, (p :: PVInstance):GetPivot().Position)
		end
	end
	return spots
end

local function playerRoots(): { BasePart }
	local roots = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			table.insert(roots, root)
		end
	end
	return roots
end

local function seen(at: Vector3, roots: { BasePart }): boolean
	local PolicePatrols = require(ServerScriptService.Wanted.PolicePatrols) :: any
	return PolicePatrols.seenByAny(at, roots)
end

local function sayFrom(CivilianService: any, model: Model, text: string)
	pcall(CivilianService.sayText, model, text, "warn")
end

-- The nearest police officer on patrol heads to `at` (a witness's call).
local function callPolice(EnemyAI: any, at: Vector3)
	local best, bestD = nil, Muggings.POLICE_RANGE
	for _, ai in EnemyAI.getLive() do
		if ai:_faction() == "Police" and ai.state == EnemyAI.State.Patrol and ai.rootPart then
			local d = (ai.rootPart.Position - at).Magnitude
			if d < bestD then
				best, bestD = ai, d
			end
		end
	end
	if best then
		best:investigate(at)
	end
end

-- One shot (or swing) of the mugger's own weapon at the civilian's torso, the way EnemyAI fires.
local function fireAt(ai: any, civ: any)
	local ShotResolver = require(ServerScriptService.Blaster.Scripts.ShotResolver) :: any
	local torso = (civ.model:FindFirstChild("UpperTorso") or civ.root) :: BasePart
	local muzzle = ai:_muzzlePosition()
	local aim = torso.Position + Vector3.new((math.random() - 0.5) * 0.8, (math.random() - 0.5) * 0.8, 0)
	if ai.animationController then
		pcall(function()
			ai.animationController:playShootAnimation()
		end)
	end
	pcall(ShotResolver.resolveShot, {
		shooter = ai.character,
		weapon = ai.weapon,
		origin = CFrame.lookAt(muzzle, aim),
		seed = Workspace:GetServerTimeNow(),
	})
end

-- A spot on the ground SPAWN_DISTS studs from `near`, at its level (a kerb either way), in the open (no roof), out of
-- every player's sight or POP_FAR from them; the way `heading` points tried first (ahead of a walking civilian).
local function spawnSpot(near: Vector3, heading: Vector3, roots: { BasePart }): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	for _, name in { "Civilians", "Enemies", "Traffic", "PoliceCars", "Police" } do
		local f = Workspace:FindFirstChild(name)
		if f then
			table.insert(ignore, f)
		end
	end
	for _, r in roots do
		if r.Parent then
			table.insert(ignore, r.Parent)
		end
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local start = if heading.Magnitude > 0.5 then math.atan2(heading.Z, heading.X) else math.random() * math.pi * 2
	local far: Vector3? = nil
	for _, dist in Muggings.SPAWN_DISTS do
		for i = 0, 11 do
			local a = start + (if i % 2 == 0 then 1 else -1) * math.ceil(i / 2) * math.pi / 6 -- (ahead, then either side)
			local p = near + Vector3.new(math.cos(a), 0, math.sin(a)) * dist
			local hit = Workspace:Raycast(p + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), params)
			if hit and math.abs(hit.Position.Y - near.Y) < 5.5 then
				local ground = hit.Position
				local roof = Workspace:Raycast(ground + Vector3.new(0, 3, 0), Vector3.new(0, 25, 0), params)
				if not roof then
					if not seen(ground + Vector3.new(0, 3, 0), roots) then
						return ground
					end
					if not far then
						local nearest = math.huge
						for _, r in roots do
							nearest = math.min(nearest, (r.Position - ground).Magnitude)
						end
						if nearest >= Muggings.POP_FAR then
							far = ground
						end
					end
				end
			end
		end
	end
	return far
end

-- A street criminal at `at`: a Criminal EnemyAI that only fights a player who hit it (hitBy) and police.
local function buildMugger(EnemyAI: any, at: Vector3): (any?, { [Player]: boolean })
	local EnemyRig = require(ServerScriptService.Enemy.Scripts.EnemyRig) :: any
	local hitBy: { [Player]: boolean } = {}
	local template = ServerStorage.EnemyTemplates:FindFirstChild(pick(Muggings.TEMPLATES))
	if not template then
		return nil, hitBy
	end
	local character, weapon, config = EnemyRig.build(template, template.Name)
	if not character or not weapon then
		return nil, hitBy
	end
	config.targetFilter = function(player: Player): boolean
		return hitBy[player] == true
	end
	config.leashRadius = nil
	local folder = Workspace:FindFirstChild("Enemies")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Enemies"
		folder.Parent = Workspace
	end
	EnemyRig.place(character, weapon, CFrame.new(at + Vector3.new(0, 3, 0)), folder)
	character:SetAttribute("StreetMugger", true)
	local ai = EnemyAI.new(character, weapon, at, function() end, config)
	return ai, hitBy
end

local function run(CivilianService: any, EnemyAI: any, ai: any, civ: any, hitBy: { [Player]: boolean })
	active += 1
	local born = os.clock()
	local model: Model, humanoid: Humanoid, root: BasePart = ai.character, ai.humanoid, ai.rootPart
	-- hit by anyone: the mugging is off; a player who hits it is fought from then on (its target filter). (Its health
	-- is not compared: the rig sets it to the template's MaxHealth just after the build.)
	local attacked = false
	local tagged = ServerScriptService.Blaster.Events.Tagged.Event:Connect(function(attacker: unknown, hum: unknown)
		if hum == humanoid then
			attacked = true
			if typeof(attacker) == "Instance" and attacker:IsA("Player") then
				hitBy[attacker] = true
			end
		end
	end)
	local function aborted(): boolean
		local stunned = (root:GetAttribute("StunnedUntil") or 0) > os.clock()
		local why = if ai.destroyed or humanoid.Health <= 0 then "dead"
			elseif attacked then "hit"
			elseif ai.target ~= nil then "target"
			elseif stunned then "stunned"
			elseif civ.dead or not civ.model.Parent then "civilian gone"
			elseif model:GetAttribute("Downed") == true then "downed"
			else nil
		if why and model.Parent then
			model:SetAttribute("MugAbort", why) -- (read by tests)
		end
		return why ~= nil
	end
	local function hold(seconds: number)
		ai.moveLockUntil = os.clock() + seconds
	end
	local function walk(to: Vector3, speed: number)
		ai:_followPath(to, speed, os.clock())
		ai:_updateLocomotionAnimation()
	end
	hold(APPROACH_MAX + 2)
	model:SetAttribute("Mugging", true)
	-- up to them; they freeze with their hands up once it is close
	local caught = false
	local t0 = os.clock()
	while os.clock() - t0 < APPROACH_MAX and not aborted() do
		local at = civ.root.Position
		local to = flat(at - root.Position)
		if to.Magnitude <= NOTICE and civ.mode ~= "mugged" and Muggings.canMug(civ.mode, civ.seatSpot ~= nil) then
			CivilianService.setMode(civ, "mugged", { mugger = model })
			sayFrom(CivilianService, model, pick(DEMAND))
		end
		if to.Magnitude <= CATCH then
			caught = true
			break
		end
		walk(at - to.Unit * (CATCH - 1.5), ai.config.chaseSpeed or 16)
		task.wait(0.2)
	end
	if caught and not aborted() and civ.mode == "mugged" and civ.data.mugger == model then
		-- the weapon on them
		ai:_stopMoving()
		hold(Muggings.HOLD + 6)
		ai:_faceTowards(civ.root.Position)
		ai:_updateLocomotionAnimation()
		local bolt = math.random() < Muggings.RUN_CHANCE
		local waitFor = if bolt then 1.4 + math.random() * 0.8 else Muggings.HOLD
		local t1 = os.clock()
		while os.clock() - t1 < waitFor and not aborted() do
			ai:_faceTowards(civ.root.Position)
			task.wait(0.2)
		end
		-- witnesses: the near ones run, one further off phones the police
		local caller = nil
		for _, other in CivilianService.civs do
			if other ~= civ and not other.dead and other.root and Muggings.canMug(other.mode, other.seatSpot ~= nil) then
				local d = (other.root.Position - root.Position).Magnitude
				if d <= Muggings.WITNESS then
					CivilianService.setMode(other, "flee", { from = root.Position, say = "panic" })
				elseif not caller and d <= Muggings.WITNESS * 2.5 then
					caller = other
				end
			end
		end
		if caller then
			local at = root.Position
			CivilianService.setMode(caller, "call", { mugger = model, onCalled = function()
				callPolice(EnemyAI, at)
			end })
		end
		if not aborted() then
			if bolt then
				civ.data.done = "run"
				sayFrom(CivilianService, model, pick(BOLTED))
				hold(5)
				if ai:_isMelee() then
					-- after them, a swing when in reach
					local t2 = os.clock()
					while os.clock() - t2 < 3 and not aborted() do
						local to = flat(civ.root.Position - root.Position)
						if to.Magnitude <= 4.5 then
							ai:_stopMoving()
							ai:_faceTowards(civ.root.Position)
							fireAt(ai, civ)
							task.wait(0.6)
							break
						end
						humanoid.WalkSpeed = ai.config.chaseSpeed or 18
						humanoid:MoveTo(civ.root.Position)
						ai:_updateLocomotionAnimation()
						task.wait(0.15)
					end
				else
					task.wait(0.35)
					for _ = 1, Muggings.SHOTS do
						if ai.destroyed or humanoid.Health <= 0 or civ.dead then
							break
						end
						ai:_faceTowards(civ.root.Position)
						fireAt(ai, civ)
						task.wait(0.4)
					end
				end
			else
				civ.data.done = "comply"
				task.wait(1.2)
				sayFrom(CivilianService, model, pick(TAKEN))
				task.wait(0.6)
			end
		end
	end
	if civ.mode == "mugged" and civ.data.mugger == model and not civ.data.done then
		civ.data.done = "run"
	end
	if model.Parent then
		model:SetAttribute("Mugging", nil)
	end
	-- off, away from the players, then gone once nobody sees it (a fight first if one started)
	if not ai.destroyed then
		ai:_releaseFacing()
		local away = Vector3.zero
		for _, r in playerRoots() do
			local d = flat(root.Position - r.Position)
			if d.Magnitude > 0.1 then
				away += d.Unit / math.max(d.Magnitude, 10)
			end
		end
		local dir = if away.Magnitude > 1e-4 then away.Unit else flat(root.CFrame.LookVector).Unit
		local goal = root.Position + dir * LEAVE_DIST
		local unseenSince: number? = nil
		local stillSince: number? = nil
		while not ai.destroyed and humanoid.Health > 0 do
			local now = os.clock()
			local fighting = ai.target ~= nil or ai.state ~= EnemyAI.State.Patrol
			if not fighting then
				-- there, or stuck on the way (still for 2 s): on again, another way off when blocked
				local moving = flat(root.AssemblyLinearVelocity).Magnitude > 1
				stillSince = if moving then nil else (stillSince or now)
				if flat(goal - root.Position).Magnitude < 6 or (stillSince and now - stillSince > 2) then
					if stillSince and now - stillSince > 2 then
						dir = CFrame.Angles(0, (math.random() - 0.5) * math.pi, 0):VectorToWorldSpace(dir)
					end
					stillSince = nil
					ai:_clearPath()
					goal = root.Position + dir * LEAVE_DIST
				end
				hold(1)
				walk(goal, ai.config.walkSpeed or 11)
			end
			if not fighting and not seen(root.Position + Vector3.new(0, 2, 0), playerRoots()) then
				unseenSince = unseenSince or now
				if now - (unseenSince :: number) > Muggings.GONE_UNSEEN or now - born > Muggings.LIFE_MAX then
					break
				end
			else
				unseenSince = nil
			end
			task.wait(0.5)
		end
		if not ai.destroyed and humanoid.Health > 0 then
			ai:destroy()
		end
	end
	tagged:Disconnect()
	active -= 1
end

-- One mugging round a player if a civilian and a hidden start fit. Returns true when one started.
function Muggings.tryOne(CivilianService: any): boolean
	if active >= Muggings.MAX_ACTIVE then
		return false
	end
	local roots = playerRoots()
	if #roots == 0 then
		return false
	end
	local plots = plotSpots()
	local options = {}
	for _, civ in CivilianService.civs do
		if not civ.dead and civ.root and Muggings.canMug(civ.mode, civ.seatSpot ~= nil)
			and Muggings.awayFromPlots(civ.root.Position, plots) then
			local nearest = math.huge
			for _, r in roots do
				nearest = math.min(nearest, (r.Position - civ.root.Position).Magnitude)
			end
			if nearest >= Muggings.CIV_NEAR and nearest <= Muggings.CIV_FAR then
				table.insert(options, civ)
			end
		end
	end
	while #options > 0 do
		local i = math.random(#options)
		local civ = options[i]
		table.remove(options, i)
		local v = civ.root.AssemblyLinearVelocity
		local at = spawnSpot(civ.root.Position, Vector3.new(v.X, 0, v.Z), roots)
		if at and Muggings.awayFromPlots(at, plots) then
			local EnemyAI = require(ServerScriptService.Enemy.Scripts.EnemyAI) :: any
			local ai, hitBy = buildMugger(EnemyAI, at)
			if ai then
				task.spawn(run, CivilianService, EnemyAI, ai, civ, hitBy)
				return true
			end
			return false
		end
	end
	return false
end

local started = false
function Muggings.start(CivilianService: any)
	if started then
		return
	end
	started = true
	Muggings._service = CivilianService
	while true do
		task.wait(Muggings.EVERY_MIN + math.random() * (Muggings.EVERY_MAX - Muggings.EVERY_MIN))
		if Workspace:GetAttribute("MuggingsOff") ~= true then
			local ok, err = pcall(Muggings.tryOne, CivilianService)
			if not ok then
				warn("[Muggings] " .. tostring(err))
			end
		end
	end
end

-- (tests and the admin panel: the next round at once)
Workspace:GetAttributeChangedSignal("MuggingNow"):Connect(function()
	if Workspace:GetAttribute("MuggingNow") and Muggings._service then
		Workspace:SetAttribute("MuggingNow", nil)
		pcall(Muggings.tryOne, Muggings._service)
	end
end)

return Muggings

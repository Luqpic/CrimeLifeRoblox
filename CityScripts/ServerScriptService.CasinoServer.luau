--!strict
-- The casino heist (2026-11-28; developer request and picker answers in the CrimeLife Vault: 90 Reference/Original
-- Prompts/Tycoon/2026-11-28 New Guns and Casino Heist, 80 Decisions/Robbery Decisions). A fifth location on the shared
-- Heist.Services.LocationServer (like NewsStation): an armed player inside the casino starts the alarm (4 stars, up
-- to 5); everyone inside joins. Upstairs: registers and ATMs as at every store, slot machines (8 Crack Open, 3 golden
-- Rig Jackpot), chip stacks on the obby routes, sweeping security cameras, ten security guards. The vault door at
-- the far end of the slot floor opens from its button once all three computers are hacked (a word hack, then a 15 s
-- upload held within 12 studs); behind it the lift goes down to the underground: a catwalk obby over a pit (lasers,
-- collapsing tiles, a moving platform, four more guards, police from the door's opening) to the vault with the gold
-- piles and the Jewel (a 15,000 heavy carry). A fall into the pit kills; the bag drops at the last ground stood on.
-- Polish (2026-11-29): an objective toast when the alarm starts, the computers read HACK while a robbery runs, the
-- button post counts the hacks (0/3 .. PRESS .. OPEN), the alarm sounds in all three zones, and the door, lift and
-- computers have sounds.
-- Redo (2026-11-30, developer: "reuse the assets from the world ... STOP CREATING NEW OBJECTS"): everything robbable
-- is the casino's own (its six ATMs, its slot machines, its three computers back at their original spots on the
-- floor); the added registers, counter, chip stacks, neon obby pads, tower and wall beacons are gone. During the
-- alarm the casino's own lights and the underground's turn red. The lift, cameras, door lamps and lasers are
-- Creator Store models (elevator doors 12332039513, camera 15289577049, alarm light 108259453712638, laser
-- emitter 73295810497789); the falling tiles and the platform wear the catwalk's own look.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.CasinoShared.Config)
local HeistConfig = require(ReplicatedStorage.HeistShared.Config)
local RobbableObject = require(ReplicatedStorage.SharedSystems.RobbableObject)
local SupplyObject = require(ReplicatedStorage.SharedSystems.SupplyObject)
local carryState = require(ReplicatedStorage.SharedSystems.CarryState)

local Heist = ServerScriptService.Heist
local ComponentRegistry = require(Heist.ComponentRegistry)
local LocationServer = require(Heist.Services.LocationServer)
local GuardPost = require(Heist.Components.GuardPost)
local LaserHazard = require(Heist.Components.LaserHazard)
local AccessBarrier = require(Heist.Components.AccessBarrier)
local MasterComputer = require(Heist.Components.MasterComputer)
local PuzzlePrompt = require(Heist.Components.PuzzlePrompt)
local HeistPuzzles = require(Heist.Services.HeistPuzzles)
HeistPuzzles.startService()
local BroadcastDesk = require(Heist.Components.BroadcastDesk)
local CasinoCamera = require(Heist.Components.CasinoCamera)
local CasinoJackpot = require(Heist.Components.CasinoJackpot)
local CollapsingTile = require(Heist.Components.CollapsingTile)
local MovingPlatform = require(Heist.Components.MovingPlatform)
local CarryGetaway = require(Heist.Services.CarryGetaway)
local HeistPolice = require(Heist.Services.HeistPolice)
local WantedService = require(ServerScriptService.Wanted.WantedService)
local Stealth = require(ServerScriptService.Movement.Scripts.Stealth)

local T = Config.Tags
local shared = ReplicatedStorage.CasinoShared
local prompts = shared.PromptTemplates
local remotes = shared.Remotes
local casino = workspace.Map.Robbery.CasinoMain
local underground = workspace.Map.Robbery.CasinoUnderground
local door = casino.CasinoVaultDoor
local markers = workspace:WaitForChild("CasinoMarkers")

-- Boot invariants: a misplaced or missing piece must name the casino.
local function expect(tag: string, count: number)
	local n = #CollectionService:GetTagged(tag)
	assert(n == count, string.format("[CasinoServer] expected %d %s, found %d", count, tag, n))
end
expect(T.CasinoZone, 3)
expect(T.CasinoATM, Config.ATMCount)
expect(T.CasinoSlot, 8)
expect(T.CasinoJackpot, 3)
expect(T.CasinoComputer, Config.ComputerCount)
expect(T.CasinoCamera, 4)
expect(T.CasinoGuardPost, Config.UpstairsGuards + Config.UnderGuards)
expect(T.CasinoVaultCash, 3)
expect(T.CasinoLaser, 4)
expect(T.CasinoTile, 3)
expect(T.CasinoPlatform, 1)

-- The underground's box: the pit, last-ground tracking and the lift.
local ugCF, ugSize = underground:GetBoundingBox()
local function inUnderground(pos: Vector3): boolean
	local l = ugCF:PointToObjectSpace(pos)
	return math.abs(l.X) <= ugSize.X / 2 + 2 and math.abs(l.Z) <= ugSize.Z / 2 + 2 and pos.Y < ugCF.Position.Y + ugSize.Y / 2 + 4
end

-- Laser contact: the same debounced damage as NewsStation's oil.
local recentLaserHit = {}
local function applyLaserDamage(player, source)
	local nowClock = os.clock()
	local perPlayer = recentLaserHit[player]
	if not perPlayer then perPlayer = {} recentLaserHit[player] = perPlayer end
	local last = perPlayer[source]
	if last and nowClock - last < Config.LaserDamageCooldown then return end
	perPlayer[source] = nowClock
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		require(ServerScriptService.Wanted.DeathCause).note(humanoid, "laser") -- described deaths (2026-12-03)
		humanoid:TakeDamage(humanoid.MaxHealth * Config.LaserDamageFraction)
	end
end

local lastGround = {} -- [player] = Vector3: the last ground stood on in the underground, above the pit
local guardPosts, lasers, cameras, jackpots, computers, desks, platforms = {}, {}, {}, {}, {}, {}, {}
local updateUploadRings: () -> () = function() end -- (set below with the computers' upload rings)
local heistPolice, jewel, jewelGetaway, location
local hackedFlags = {} -- [computer index] = true once its upload finished this robbery
local hackedCount = 0
local uploadCalled = {} -- [computer index] = true once its upload called police this robbery (Config.HackPolice)
local uploadsStarted = 0
local doorOpen = false

local function participantsToast(text: string)
	for _, player in ipairs(location.bank:GetParticipants()) do location.net:Toast(player, text) end
end

-- The alarm: LocationServer hosts its sound in one interior zone only; the casino has three (two wings and the
-- underground), so all three host it. The casino's own lights (upstairs and the underground's) fade red with it;
-- the door lamps and the cameras' cones keep their own colours.
local alarmLights = {}
for _, root in ipairs({ casino, underground }) do
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Light") and not d:FindFirstAncestor("CasinoVaultDoor") and not d:FindFirstAncestor("CasinoCameras")
			and not d:FindFirstAncestor("CasinoHazards") then
			table.insert(alarmLights, d)
		end
	end
end

location = LocationServer.new({
	name = "Casino",
	config = Config,
	model = casino,
	interiorRole = "Casino",
	zoneTag = T.CasinoZone,
	markerFolder = "CasinoMarkers",
	exitCFrame = function()
		local spawn = CollectionService:GetTagged(T.CasinoExitSpawn)[1]
		return spawn and spawn.CFrame or CFrame.new()
	end,
	alarmExtras = {
		soundHosts = CollectionService:GetTagged(T.CasinoZone),
		templights = alarmLights,
	},
	-- after the alarm banner, so the roster (everyone inside) has joined
	onActive = function()
		task.delay(1.5, participantsToast, "Hack the three security computers, then open the vault door.")
	end,
	onSealed = function() end,
	heartbeatExtras = function()
		for _, post in ipairs(guardPosts) do post:Update() end
		for _, laser in ipairs(lasers) do laser:Update() end
		for _, desk in ipairs(desks) do desk:Update() end
		updateUploadRings()
		for _, cam in ipairs(cameras) do cam:Update() end
		for _, platform in ipairs(platforms) do platform:Update() end
		heistPolice:Update()
		jewelGetaway:Step()
		-- the pit and the last ground stood on
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if humanoid and root and humanoid.Health > 0 and inUnderground(root.Position) then
				if root.Position.Y < Config.PitY then
					WantedService.markHurt(player)
					require(ServerScriptService.Wanted.DeathCause).note(humanoid, "pit") -- described deaths (2026-12-03)
					humanoid.Health = 0
				elseif humanoid.FloorMaterial ~= Enum.Material.Air and root.Position.Y > Config.PitY + 8 then
					lastGround[player] = root.Position
				end
			end
		end
		-- the Jewel never stays in the pit: back to its plinth
		local jewelModel = jewel.model
		if jewelModel.Parent and jewelModel:GetPivot().Position.Y < Config.PitY then
			jewel:DropAt(underground:GetAttribute("JewelPlinth") or jewelModel:GetAttribute("PlinthCFrame"))
		end
	end,
	onPlayerRemoving = function(player)
		recentLaserHit[player] = nil
		lastGround[player] = nil
		for _, c in ipairs(computers) do c:Forget(player) end
		for _, d in ipairs(desks) do d:Forget(player) end
		for _, cam in ipairs(cameras) do cam:Forget(player) end
		for _, j in ipairs(jackpots) do j:Forget(player) end
		jewelGetaway:Forget(player)
	end,
	onDied = function(player)
		for _, d in ipairs(desks) do d:Forget(player) end
		for _, j in ipairs(jackpots) do j:Forget(player) end
	end,
	-- Picker "Drops at the pit edge": a death in the pit drops the bag on the last ground stood on.
	dropPosition = function(player, root)
		if root.Position.Y < Config.PitY + 4 and lastGround[player] then return lastGround[player] end
		return nil
	end,
})
local bank = location.bank

-- The front desk's staff (2026-12-03, developer: "Add staff members to the casino just like how other robbery places have
-- their staff at teh counter", at the desk with "The Big Casino" on it): two cashiers in the Bank clerks' suits
-- (CasinoMain.NPCSpawners, each with its Edit rig), recloned every cooldown end like every location's staff; they put
-- their hands up when the casino is robbed (NPCReactionAnimator).
local NPCSpawnManager = require(ReplicatedStorage.SharedSystems.NPCSpawnManager)
local NPCReactionAnimator = require(ReplicatedStorage.SharedSystems.NPCReactionAnimator)
bank:RegisterComponent(NPCSpawnManager.new({
	template = ReplicatedStorage.HeistShared.ModelTemplates.BankClerk,
	npcTag = T.CasinoCashier,
	spawnerTemplateValue = "CasinoCashier",
	npcParent = casino,
	controllerClass = NPCReactionAnimator,
}))
local net = location.net
local notifyRefused = location.notifyRefused
pcall(function() require(ServerScriptService.Admin.Hooks).heists.Casino = bank end)
local function carrying(player) return carryState:IsCarrying(player) end

-- Guards and lasers through the registry, as at every location.
local registry = ComponentRegistry.new({
	config = Config,
	componentDeps = { onContact = applyLaserDamage },
	-- (2026-12-02, developer: "Add the red barrier when the casino goes on cooldown mode just like the other robbery
	-- buildings"): the entrance barrier seals and rearms with the session, as at the other buildings
	classes = { [T.CasinoGuardPost] = GuardPost, [T.CasinoLaser] = LaserHazard, [T.CasinoAccessBarrier] = AccessBarrier },
})
local byTag = registry:BindAll(bank)
guardPosts = byTag[T.CasinoGuardPost] or {}
lasers = byTag[T.CasinoLaser] or {}

-- Robbables into the bag.
local function robbable(tag: string, template: ProximityPrompt, amount: number, soundName: string?)
	for _, model in ipairs(CollectionService:GetTagged(tag)) do
		-- one bad model never stops the casino (2026-12-16: a gold pile's assert halted this script at boot, so the jackpots,
		-- cameras, computers, the door, the lift and the police plan below never ran)
		local built, obj = pcall(RobbableObject.new, model, {
			bank = bank,
			promptTemplate = template,
			amount = amount,
			onRefused = notifyRefused,
			playRobSound = function(part)
				local sound = soundName and part:FindFirstChild(soundName)
				if sound and sound:IsA("Sound") then sound:Play() end
			end,
			isBlocked = carrying,
		})
		if built then
			bank:RegisterComponent(obj)
		else
			warn("[CasinoServer] " .. model:GetFullName() .. " is not robbable: " .. tostring(obj))
		end
	end
end
robbable(T.CasinoATM, ReplicatedStorage.HeistShared.PromptTemplates.RobATMPrompt, Config.ATMRobAmount, "ATMRobSound")
robbable(T.CasinoSlot, prompts.CrackSlotPrompt, Config.SlotCrackAmount, "SlotRobSound")
robbable(T.CasinoVaultCash, prompts.GrabGoldPrompt, Config.VaultCashAmount, "GoldGrabSound")

-- Golden slots: Rig Jackpot.
local jackpotRemotes = { Open = remotes.JackpotOpen, Stop = remotes.JackpotStop, Result = remotes.JackpotResult, Exit = remotes.JackpotExit }
for _, model in ipairs(CollectionService:GetTagged(T.CasinoJackpot)) do
	local j = CasinoJackpot.new(model, {
		bank = bank,
		config = Config,
		remotes = jackpotRemotes,
		isBlocked = carrying,
		onRefused = notifyRefused,
		onMiss = function(player)
			WantedService.addHeat(player, Config.JackpotMissHeat, "casino_jackpot_alarm")
			for _, post in ipairs(guardPosts) do post:Alert() end
			net:Toast(player, "The machine's alarm went off.")
		end,
	})
	bank:RegisterComponent(j)
	table.insert(jackpots, j)
end
remotes.JackpotStop.OnServerEvent:Connect(function(player)
	for _, j in ipairs(jackpots) do if j:IsBusyWith(player) then j:Stop(player) return end end
end)
remotes.JackpotExit.OnServerEvent:Connect(function(player)
	for _, j in ipairs(jackpots) do j:Exit(player) end
end)

-- The door: three lamps, the button, the leaves, the lift.
local lamps = { door.Lamp1, door.Lamp2, door.Lamp3 }
local RED, GREEN = Color3.fromRGB(255, 40, 60), Color3.fromRGB(60, 255, 120)
-- (+ the seam strip between the slabs, 2026-12-18: it stayed standing in the middle of the open doorway; there were two
-- stacked copies, one now in ServerStorage.CityQuarantine.Duplicates)
local leaves = { door.LeafA, door.LeafB, door:FindFirstChild("Seam") }
local leafHome = {}
for i, leaf in ipairs(leaves) do
	leafHome[i] = leaf.CFrame
end
local buttonPrompt = casino.OpenBTN:FindFirstChildWhichIsA("ProximityPrompt", true)
assert(buttonPrompt, "[CasinoServer] the vault door button has no ProximityPrompt")
buttonPrompt.ActionText = "Open Vault Door"
buttonPrompt.ObjectText = "Door Button"
buttonPrompt.HoldDuration = 1
buttonPrompt.RequiresLineOfSight = false
buttonPrompt.Enabled = false
local buttonLabel = casino.OpenBTN:FindFirstChildWhichIsA("TextLabel", true) :: TextLabel?
local AMBER = Color3.fromRGB(255, 190, 40)
local liftPrompt = Instance.new("ProximityPrompt")
liftPrompt.Name = "LiftDownPrompt" liftPrompt.ActionText = "Ride Down" liftPrompt.ObjectText = "Vault Lift"
liftPrompt.HoldDuration = 0.5 liftPrompt.MaxActivationDistance = 9 liftPrompt.RequiresLineOfSight = false
liftPrompt.Style = Enum.ProximityPromptStyle.Custom liftPrompt.Enabled = false
liftPrompt.Parent = door.LiftPromptPart
local ugLift = underground.CasinoLiftDown
local upPrompt = Instance.new("ProximityPrompt")
upPrompt.Name = "LiftUpPrompt" upPrompt.ActionText = "Ride Up" upPrompt.ObjectText = "Casino Lift"
upPrompt.HoldDuration = 0.5 upPrompt.MaxActivationDistance = 9 upPrompt.RequiresLineOfSight = false
upPrompt.Style = Enum.ProximityPromptStyle.Custom upPrompt.Enabled = true
upPrompt.Parent = ugLift.LiftPromptPart

-- Each lamp is an alarm light model: its dome and the light inside go green when that computer is hacked.
local function setLamp(i: number, on: boolean)
	local dome = lamps[i]:FindFirstChild("Dome", true) :: BasePart
	dome.Color = on and GREEN or RED
	local light = dome:FindFirstChildOfClass("PointLight")
	if light then light.Color = dome.Color end
end
-- The button post's little display: hacks so far, then PRESS, then OPEN.
local function showButton()
	if not buttonLabel then return end
	if doorOpen then
		buttonLabel.Text, buttonLabel.TextColor3 = "OPEN", GREEN
	elseif hackedCount >= Config.ComputerCount then
		buttonLabel.Text, buttonLabel.TextColor3 = "PRESS", GREEN
	else
		buttonLabel.Text = string.format("%d/%d", hackedCount, Config.ComputerCount)
		buttonLabel.TextColor3 = hackedCount > 0 and AMBER or RED
	end
end
-- The two slabs (9 studs tall, laid on their side): open, they sink their whole height under the floor (2026-12-05,
-- developer: "for the casino lift, the doors were sticking out when you open them, fix it and polish it": they sank 5.6
-- and stood 3.4 studs out of the floor), the second a beat after the first, eased in and out, with the door sound.
-- They are also the doors of the lift cab behind them (Lifts.Lift: shut for a ride, open again after it).
local LEAF_SINK = 9.4
local function moveLeaves(open: boolean, seconds: number)
	for i, leaf in ipairs(leaves) do
		local goal = open and (leafHome[i] - Vector3.new(0, LEAF_SINK, 0)) or leafHome[i]
		leaf.CanCollide = not open
		if seconds <= 0 then
			leaf.CFrame = goal
		else
			task.delay((i - 1) * 0.12, function()
				TweenService:Create(leaf, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
					{ CFrame = goal }):Play()
			end)
		end
	end
	if seconds > 0 then
		door.LiftPromptPart.DoorOpen:Play()
	end
end
local function setDoor(open: boolean)
	doorOpen = open
	moveLeaves(open, Config.DoorOpenSeconds)
	liftPrompt.Enabled = open
	showButton()
end
local function resetDoor()
	table.clear(hackedFlags)
	hackedCount = 0
	table.clear(uploadCalled)
	uploadsStarted = 0
	for i = 1, #lamps do setLamp(i, false) end
	buttonPrompt.Enabled = false
	setDoor(false)
end

-- The lift (2026-12-05, developer: "I want like a lift building tween door instead of just an abrupt teleport"; picker
-- "Step-in lift cabs, both"; it faded the screen and teleported): Lifts.Lift with two cabs (Workspace.Lifts, built by
-- CityMerge/builds/2026-12-05-lifts.luau). Up top the space behind the vault door is the cab and the slabs are its doors
-- (open between rides while the vault is open; "Ride Down" is liftPrompt, live only then); below, a cab behind the lift
-- doors, called from the button outside them (upPrompt, now "Call Lift"). Down only with the vault open in an active
-- robbery; up always.
do
	local Lift = require(ServerScriptService.Lifts.Lift) :: any
	local cabs = workspace:FindFirstChild("Lifts")
	local topCab = cabs and cabs:FindFirstChild("CasinoTop")
	local underCab = cabs and cabs:FindFirstChild("CasinoUnder")
	if topCab and underCab then
		local lift = Lift.new({
			ends = {
				Lift.endFromCab(topCab, "Top", "CASINO", {
					prompt = liftPrompt,
					setDoors = moveLeaves,
					idleOpen = function()
						return doorOpen
					end,
				}),
				Lift.endFromCab(underCab, "Under", "VAULT"),
			},
			floors = { "CASINO", "B1", "B2", "B3", "VAULT" },
			canRide = function(_player: Player, id: string): (boolean, string?)
				if id == "Top" and (not doorOpen or bank:GetState() ~= "Active") then
					return false, "inactive"
				end
				return true
			end,
			onRefused = notifyRefused,
		})
		upPrompt.ActionText = "Call Lift"
		upPrompt.RequiresLineOfSight = true -- (hidden from inside the cab behind its shut doors)
		upPrompt.MaxActivationDistance = 7
		upPrompt.Triggered:Connect(function(player)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and (root.Position - ugLift.LiftPromptPart.Position).Magnitude <= 12 then
				lift:call("Under", player)
			end
		end)
	else
		warn("[CasinoServer] the casino's lift cabs are missing (Workspace.Lifts): no lift")
	end
end
local function pressButton(player)
	if bank:GetState() ~= "Active" or doorOpen then return end
	if hackedCount < Config.ComputerCount then return end
	if not bank:IsParticipant(player) then notifyRefused(player, "not_participant") return end
	setDoor(true)
	door.LiftPromptPart.DoorBuzzer:Play()
	door.LiftPromptPart.DoorOpen:Play()
	heistPolice:OnVaultOpened()
	participantsToast("The vault door is open. Take the lift down.")
end
buttonPrompt.Triggered:Connect(pressButton)

-- Computers: a hack, then the defended upload (BroadcastDesk's mechanics). Computer 1 the word hack (MasterComputer);
-- since 2026-11-30 (picker "Bank and casino, fixed") computer 2 a wire splice and computer 3 a pattern memory
-- (PuzzlePrompt + HeistPuzzles). Starting one closes the player's attempt at another.
local uploadConfig = { BroadcastSeconds = Config.UploadSeconds, BroadcastRange = Config.UploadRange }

-- Upload rings (2026-12-02, developer: "the moment you need to upload them, form a glowing circle around it and make it
-- green when the player is in it and make it red when the player isn't in it"): a ring of glowing segments on the floor
-- round each computer, UploadRange from the desk's measuring part, shown only while its upload runs (`Live`). Each
-- client colours it for its own player (StarterPlayerScripts.UploadRingClient: green inside the range, red outside),
-- measuring the way the desk does (attributes Center, Range).
local RING_SEGMENTS = 40
local uploadRings: { [any]: Model } = {}
local function buildUploadRing(model: Model, index: number): Model
	local attach = (model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)) :: BasePart
	local pivot = model:GetPivot().Position
	local best, bestDistance = attach, math.huge
	for _, d in model:GetDescendants() do -- the desk's own measuring part: the part nearest the pivot
		if d:IsA("BasePart") and (d.Position - pivot).Magnitude < bestDistance then
			best, bestDistance = d, (d.Position - pivot).Magnitude
		end
	end
	local center = best.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model }
	params.RespectCanCollide = true
	local floor = workspace:Raycast(center, Vector3.new(0, -20, 0), params)
	local y = (if floor then floor.Position.Y else center.Y - 3) + 0.08
	-- the range is measured from the part to a player's root (about 3 studs over the floor): on the floor the edge is
	-- a little inside it
	local rootY = y + 2.9
	local radius = math.sqrt(math.max(Config.UploadRange ^ 2 - (rootY - center.Y) ^ 2, 1))
	local ring = Instance.new("Model")
	ring.Name = "UploadRing" .. index
	ring:SetAttribute("Center", center)
	ring:SetAttribute("Range", Config.UploadRange)
	ring:SetAttribute("Live", false)
	local chord = 2 * radius * math.sin(math.pi / RING_SEGMENTS) + 0.15
	for k = 1, RING_SEGMENTS do
		local a = (k - 0.5) / RING_SEGMENTS * 2 * math.pi
		local seg = Instance.new("Part")
		seg.Name = "Segment"
		seg.Anchored = true
		seg.CanCollide, seg.CanQuery, seg.CanTouch = false, false, false
		seg.CastShadow = false
		seg.Material = Enum.Material.Neon
		seg.Color = Color3.fromRGB(255, 70, 70)
		seg.Transparency = 1
		seg.Size = Vector3.new(0.5, 0.12, chord)
		seg.CFrame = CFrame.new(center.X + math.cos(a) * radius, y, center.Z + math.sin(a) * radius)
			* CFrame.Angles(0, -a, 0)
		seg.Parent = ring
	end
	local fill = Instance.new("Part") -- a faint disc inside the ring
	fill.Name = "Fill"
	fill.Shape = Enum.PartType.Cylinder
	fill.Anchored = true
	fill.CanCollide, fill.CanQuery, fill.CanTouch = false, false, false
	fill.CastShadow = false
	fill.Material = Enum.Material.Neon
	fill.Color = Color3.fromRGB(255, 70, 70)
	fill.Transparency = 1
	fill.Size = Vector3.new(0.06, radius * 2, radius * 2)
	fill.CFrame = CFrame.new(center.X, y - 0.02, center.Z) * CFrame.Angles(0, 0, math.rad(90))
	fill.Parent = ring
	ring.Parent = model
	game:GetService("CollectionService"):AddTag(ring, "UploadRing")
	return ring
end
updateUploadRings = function()
	for desk, ring in uploadRings do
		local live = desk.state == "live"
		if ring:GetAttribute("Live") ~= live then
			ring:SetAttribute("Live", live)
			for _, part in ring:GetChildren() do
				if part:IsA("BasePart") then
					part.Transparency = if not live then 1 elseif part.Name == "Fill" then 0.88 else 0.15
				end
			end
		end
	end
end
local computerModels = CollectionService:GetTagged(T.CasinoComputer)
table.sort(computerModels, function(a, b) return (a:GetAttribute("ComputerIndex") or 0) < (b:GetAttribute("ComputerIndex") or 0) end)
for i, model in ipairs(computerModels) do
	local desk = BroadcastDesk.new(model, {
		bank = bank,
		config = uploadConfig,
		texts = { action = "Start Upload", object = "Security Computer", live = "UPLOAD %d:%02d", paused = "COME BACK %d:%02d", armed = "START UPLOAD", done = "HACKED", off = "LOCKED", waiting = "HACK" },
		isBlocked = carrying,
		onRefused = function(player, reason)
			if reason == "not_participant" or reason == "carrying_supplies" then notifyRefused(player, reason) end
		end,
		onLive = function(player)
			net:Toast(player, "Upload started. Hold the computer.")
			-- 2026-12-03 (developer: "more polices show up as I hack the computers"; picker "Escalate 2, 3, then 4"):
			-- each computer's first upload this robbery calls police through the doors toward it, more each time
			if not uploadCalled[i] and heistPolice then
				uploadCalled[i] = true
				uploadsStarted += 1
				local sizes = Config.HackPolice
				heistPolice:Call(sizes[math.min(uploadsStarted, #sizes)], model:GetPivot().Position)
			end
		end,
		onComplete = function()
			if hackedFlags[i] then return end
			hackedFlags[i] = true
			hackedCount += 1
			setLamp(i, true)
			showButton()
			local chime = model:FindFirstChild("HackedSound", true)
			if chime and chime:IsA("Sound") then chime:Play() end
			if hackedCount >= Config.ComputerCount then
				buttonPrompt.Enabled = true
				participantsToast("All three computers hacked. Press the button at the vault door.")
			else
				participantsToast(string.format("Computer hacked (%d / %d).", hackedCount, Config.ComputerCount))
			end
		end,
	})
	bank:RegisterComponent(desk)
	table.insert(desks, desk)
	uploadRings[desk] = buildUploadRing(model, i)
	local puzzlePreset = if i == 2 then "CasinoComputer2" elseif i == 3 then "CasinoComputer3" else nil
	if puzzlePreset then
		local host = PuzzlePrompt.new(model, {
			bank = bank,
			preset = puzzlePreset,
			objectText = "Security Computer",
			isBlocked = carrying,
			onRefused = function(player, reason)
				if reason == "not_participant" or reason == "carrying_supplies" then notifyRefused(player, reason) end
			end,
			onAttemptStart = function(player)
				for _, other in ipairs(computers) do other:_onExitRequested(player) end
			end,
			onSolved = function()
				desk:Arm()
			end,
		})
		bank:RegisterComponent(host)
		continue
	end
	local mc
	mc = MasterComputer.new(model, {
		bank = bank,
		net = net,
		objectText = "Security Computer",
		revealCode = false,
		onAttemptStart = function(player)
			for _, other in ipairs(computers) do if other ~= mc then other:_onExitRequested(player) end end
			HeistPuzzles.cancel(player)
		end,
		onBreached = function()
			desk:Arm()
			mc.prompt.Enabled = false
		end,
	})
	bank:RegisterComponent(mc)
	table.insert(computers, mc)
end

-- Cameras.
for _, model in ipairs(CollectionService:GetTagged(T.CasinoCamera)) do
	local cam = CasinoCamera.new(model, {
		config = Config,
		bank = bank,
		watched = function(player) return bank:IsParticipant(player) or WantedService.getHeat(player) > 0 end,
		noticeRange = function(player, normal) return Stealth.noticeRange(player.Character, normal) end,
		onSpotted = function(player)
			WantedService.addHeat(player, Config.CameraHeat, "casino_camera")
			for _, post in ipairs(guardPosts) do post:Alert() end
			net:Toast(player, "A security camera spotted you.")
		end,
		onHacked = function(player) net:Toast(player, string.format("Camera blinded for %d seconds.", Config.CameraBlindSeconds)) end,
	})
	bank:RegisterComponent(cam)
	table.insert(cameras, cam)
end

-- The Jewel: the gold bar's way (a visible SupplyObject on its plinth, a slow bank-only carry, CarryGetaway).
local jewelModel = underground.Jewel
underground:SetAttribute("JewelPlinth", jewelModel:GetAttribute("PlinthCFrame") or jewelModel:GetPivot())
jewel = SupplyObject.new(jewelModel, {
	bank = bank,
	promptTemplate = prompts.PickUpJewelPrompt,
	repickupPromptTemplate = prompts.RepickupJewelPrompt,
	cashOutAmount = Config.JewelValue,
	bankOnly = true,
	speedCap = Config.JewelSpeedCap,
	getawayLocation = "Casino",
	checkReach = true,
	onRefused = notifyRefused,
	isBlocked = carrying,
	onPickup = function(player, obj)
		return carryState:PickUp(player, shared.ModelTemplates.JewelTool, obj)
	end,
})
bank:RegisterComponent(jewel)
jewelGetaway = CarryGetaway.new({
	escapeDistance = Config.EscapeDistance,
	anchor = markers:WaitForChild("StatusBillboardAnchor"),
	isInsideBuilding = function(player) return location.zoneService:IsInside("Casino", player) end,
	matches = function(carried) return carried == jewel end,
	value = Config.JewelValue,
	carryState = carryState,
	currency = location.currency,
	net = net,
	getPlayers = function() return Players:GetPlayers() end,
	addActiveRobbery = WantedService.addActiveRobbery,
})

-- Hazards that run always (the underground is only reachable during a robbery).
for _, part in ipairs(CollectionService:GetTagged(T.CasinoTile)) do CollapsingTile.new(part, { config = Config }) end
for _, part in ipairs(CollectionService:GetTagged(T.CasinoPlatform)) do table.insert(platforms, MovingPlatform.new(part, { config = Config })) end

-- Police: into the casino from the start, into the underground from the door's opening.
heistPolice = HeistPolice.new({
	bank = bank,
	plan = Config.HeistPolice,
	markers = HeistPolice.markersIn(markers),
	vaultPlan = Config.HeistPoliceVault,
	vaultMarkers = HeistPolice.markersIn(markers, "CasinoPoliceUnder"),
	isInside = function(player) return location.zoneService:IsInside("Casino", player) end,
})
bank:RegisterComponent(heistPolice)

-- The door resets with every robbery and every reopening.
bank:RegisterComponent({
	OnSessionStart = function() resetDoor() end,
	Seal = function() buttonPrompt.Enabled = false liftPrompt.Enabled = false end,
	Rearm = function() resetDoor() end,
})
resetDoor()

do
	local manifest = registry:Manifest()
	local parts = {}
	for tag, count in pairs(manifest) do table.insert(parts, string.format("%s=%d", tag, count)) end
	table.sort(parts)
	print(string.format("[CasinoServer] Casino booted: %s jackpots=%d computers=%d cameras=%d, zones=%d",
		table.concat(parts, " "), #jackpots, #computers, #cameras, #location.zones))
end

-- Admin and test seam (the admin panel's Hooks, as heists.Casino): the casino's live parts.
pcall(function()
	require(ServerScriptService.Admin.Hooks).casino = {
		bank = bank, location = location, computers = computers, desks = desks, jackpots = jackpots, cameras = cameras,
		jewel = jewel, guardPosts = guardPosts, heistPolice = heistPolice, lastGround = lastGround,
		isDoorOpen = function() return doorOpen end,
		hackedCount = function() return hackedCount end,
		pressButton = pressButton,
		rideDown = rideDown,
		rideUp = rideUp,
	}
end)

location:Start()

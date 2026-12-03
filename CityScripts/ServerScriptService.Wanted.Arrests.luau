--!strict
-- Arrests (2026-12-03, developer: "When Polices are near you, they'll try to arrest you (holding a handcuffs, find in
-- creator store and add an animation for this). If they do arrest you, you'll be in handcuffs pose, and then after 2
-- seconds, they'll be a GUI prompt with an E at your character hands. Clicking it would trigger another puzzle ..., if
-- you fail teh puzzle, you'll get busted (same thing as dying but you lose money)"; pickers "Low stars cuff, high shoot",
-- "5% of cash per star", "Free, officers dazed 3s").
--
-- At 1 to MAX_STARS stars an officer the suspect has not attacked or threatened (EnemyAI provokedBy) walks up with the
-- cuffs out and its gun away (EnemyAI:_thinkArrest, wants, holdCuffs) and cuffs them within REACH (tryCuff): the suspect
-- is held still (root anchored, tools put away), cuffs on the wrists, player attributes Cuffed and CuffedAt (server
-- time). PROMPT_AFTER s later the client (ArrestClient) shows an E at the hands for PROMPT_SECONDS; E opens the cuffs
-- puzzle (remote PoliceRemotes.Arrest "pick"), whose result comes back as ("result", won). Won: the cuffs snap off, the
-- officers within DAZE_RADIUS are dazed DAZE_SECONDS, the stars stay, and nobody cuffs them again for COOLDOWN s. Lost,
-- or no answer in time: BUSTED, a death (the haul goes and the stars clear, WantedService.markHurt) with a fine of
-- FINE_PER_STAR of the cash for each star, which the death screen names (DeathCause "busted").
-- The puzzle runs on the client; the server takes one answer per arrest, no sooner than MIN_PUZZLE s after the pick
-- and no later than PUZZLE_SECONDS. ponytail: a forged "won" only frees a 1 to 2 star suspect; a server-run puzzle is
-- the upgrade if that is ever abused.
--
-- Requiring this connects nothing: WantedRunner calls start().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Wanted.Constants)
local PoliceBrain = require(script.Parent.PoliceBrain)
local DeathCause = require(script.Parent.DeathCause)
local RagdollController = require(ReplicatedStorage.Modules.RagdollController)

local Arrests = {}
Arrests.MAX_STARS = 2
Arrests.REACH = 5 -- studs, root to root, flat
Arrests.PROMPT_AFTER = Constants.ARREST_PROMPT_AFTER
Arrests.PROMPT_SECONDS = Constants.ARREST_PROMPT_SECONDS
Arrests.PUZZLE_SECONDS = Constants.ARREST_PUZZLE_SECONDS + 2
Arrests.MIN_PUZZLE = 0.8
Arrests.GRACE = 1 -- latency allowance on the deadlines
Arrests.DAZE_SECONDS = 3
Arrests.DAZE_RADIUS = 16
Arrests.COOLDOWN = 8
Arrests.FINE_PER_STAR = 0.05
-- Where the cuffs sit: on the officer's right hand, dangling, and round the suspect's wrists (the Root's X axis runs
-- from cuff to cuff).
Arrests.HOLD_OFFSET = CFrame.new(0, -0.45, -0.1) * CFrame.Angles(0, 0, math.rad(90))
Arrests.WRIST_OFFSET = CFrame.new(-0.5, -0.25, 0)

type Cuff = { officer: any, at: number, picked: number?, model: Model?, conn: RBXScriptConnection? }
local cuffs: { [Player]: Cuff } = {}
local freedAt: { [Player]: number } = {}

local remotes = ReplicatedStorage:WaitForChild("PoliceRemotes")
local Arrest = remotes:FindFirstChild("Arrest") or Instance.new("RemoteEvent")
Arrest.Name = "Arrest"
Arrest.Parent = remotes

local function EnemyAI(): any
	return require(ServerScriptService.Enemy.Scripts.EnemyAI)
end

-- The fine for `stars` on `cash`: FINE_PER_STAR of it per star, whole dollars, never more than the cash.
function Arrests.fine(cash: number, stars: number): number
	if cash <= 0 or stars <= 0 then
		return 0
	end
	return math.clamp(math.floor(cash * Arrests.FINE_PER_STAR * math.min(stars, 5)), 0, math.floor(cash))
end

local function money(n: number): string
	local text = tostring(math.floor(n))
	local formatted = string.reverse((string.gsub(string.reverse(text), "(%d%d%d)", "%1,")))
	return "$" .. (string.gsub(formatted, "^,", ""))
end
Arrests._money = money

local function cuffsModel(): Model?
	local kit = ServerStorage:FindFirstChild("ArrestKit")
	local model = kit and kit:FindFirstChild("Handcuffs")
	return if model and model:IsA("Model") then model:Clone() else nil
end

local function attach(model: Model, hand: BasePart, offset: CFrame)
	local root = model.PrimaryPart :: BasePart
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = hand, root, offset
	weld.Parent = root
	model:PivotTo(hand.CFrame * offset)
	model.Parent = hand.Parent
end

local function play(humanoid: Humanoid, id: string): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator or id == "rbxassetid://0" then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action2
	track.Looped = false
	track:Play(0.15)
	return track
end

-- A police AI on a player at 1 to MAX_STARS stars who has not attacked or threatened it: it arrests instead of shooting.
function Arrests.wants(ai: any, player: any): boolean
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		return false
	end
	local stars = player:GetAttribute("WantedStars")
	if typeof(stars) ~= "number" or stars < 1 or stars > Arrests.MAX_STARS then
		return false
	end
	local provoked = ai.provokedBy and ai.provokedBy[player]
	return not (provoked and os.clock() < provoked)
end

function Arrests.isCuffed(player: Player): boolean
	return cuffs[player] ~= nil
end

-- The officer's gun away and the cuffs in its right hand (on), or back (off). Safe to call every think.
function Arrests.holdCuffs(ai: any, on: boolean)
	if (ai.cuffsOut ~= nil) == on then
		return
	end
	local weapon = ai.weapon
	if on then
		local hand = ai.character:FindFirstChild("RightHand") :: BasePart?
		local model = hand and cuffsModel()
		if not (hand and model) then
			return
		end
		attach(model, hand, Arrests.HOLD_OFFSET)
		ai.cuffsOut = model
		PoliceBrain.say(ai, "cuffsOut")
	else
		ai.cuffsOut:Destroy()
		ai.cuffsOut = nil
	end
	if weapon then
		for _, part in weapon:GetDescendants() do
			if part:IsA("BasePart") then
				if on and part.Transparency < 1 then
					part:SetAttribute("ArrestShown", part.Transparency)
					part.Transparency = 1
				elseif not on and part:GetAttribute("ArrestShown") ~= nil then
					part.Transparency = part:GetAttribute("ArrestShown") :: number
					part:SetAttribute("ArrestShown", nil)
				end
			end
		end
	end
end

local function release(player: Player, cuff: Cuff)
	if cuffs[player] ~= cuff then
		return
	end
	cuffs[player] = nil
	if cuff.conn then
		cuff.conn:Disconnect()
	end
	if cuff.model then
		cuff.model:Destroy()
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
	end
	player:SetAttribute("Cuffed", nil)
	player:SetAttribute("CuffedAt", nil)
end

local function bust(player: Player, cuff: Cuff)
	if cuffs[player] ~= cuff then
		return
	end
	release(player, cuff)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	local stars = player:GetAttribute("WantedStars")
	local balance = cash and cash:IsA("ValueBase") and (cash :: any).Value
	local fine = if typeof(balance) == "number" and typeof(stars) == "number" then Arrests.fine(balance, stars) else 0
	if fine > 0 then
		(cash :: any).Value -= fine
	end
	PoliceBrain.say(cuff.officer, "suspectDown", true)
	DeathCause.note(humanoid, "busted", nil,
		if fine > 0 then `You got busted! The police fined you {money(fine)}.` else "You got busted!")
	require(script.Parent.WantedService).markHurt(player)
	humanoid.Health = 0
end

local function free(player: Player, cuff: Cuff)
	if cuffs[player] ~= cuff then
		return
	end
	release(player, cuff)
	freedAt[player] = os.clock()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local HitReaction = require(ServerScriptService.Enemy.Scripts.HitReaction)
	for _, ai in EnemyAI().getLive() do
		if PoliceBrain.isPolice(ai) and ai.rootPart and ai.humanoid
			and (ai.rootPart.Position - root.Position).Magnitude <= Arrests.DAZE_RADIUS then
			HitReaction.daze(ai.humanoid, Arrests.DAZE_SECONDS)
			PoliceBrain.say(ai, "escaped", true)
		end
	end
end

-- `ai` within REACH of `player`: cuff them. False while they cannot be (already cuffed, just escaped, in a seat, down).
function Arrests.tryCuff(ai: any, player: Player): boolean
	local now = os.clock()
	if cuffs[player] or now - (freedAt[player] or -math.huge) < Arrests.COOLDOWN then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (character and humanoid and root) or humanoid.Health <= 0 or humanoid.SeatPart
		or RagdollController.isRagdolled(character) then
		return false
	end
	local cuff: Cuff = { officer = ai, at = now }
	cuffs[player] = cuff
	humanoid:UnequipTools()
	-- a tool equipped while cuffed goes straight back
	cuff.conn = character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(function()
				humanoid:UnequipTools()
			end)
		end
	end)
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	local hand = character:FindFirstChild("RightHand") :: BasePart?
	local model = hand and cuffsModel()
	if hand and model then
		attach(model, hand, Arrests.WRIST_OFFSET)
		cuff.model = model
	end
	player:SetAttribute("CuffedAt", Workspace:GetServerTimeNow())
	player:SetAttribute("Cuffed", true)
	PoliceBrain.say(ai, "arrest", true)
	if ai.humanoid then
		play(ai.humanoid, Constants.CUFFING_ANIMATION)
	end
	humanoid.Died:Once(function()
		release(player, cuff)
	end)
	task.delay(Arrests.PROMPT_AFTER + Arrests.PROMPT_SECONDS + Arrests.GRACE, function()
		if cuffs[player] == cuff and not cuff.picked then
			bust(player, cuff)
		end
	end)
	return true
end

function Arrests._onRemote(player: Player, action: unknown, won: unknown)
	local cuff = cuffs[player]
	if not cuff then
		return
	end
	local now = os.clock()
	if action == "pick" and not cuff.picked and now - cuff.at >= Arrests.PROMPT_AFTER - 0.3 then
		cuff.picked = now
		task.delay(Arrests.PUZZLE_SECONDS + Arrests.GRACE, function()
			bust(player, cuff)
		end)
	elseif action == "result" and cuff.picked then
		local took = now - cuff.picked
		if won == true and took >= Arrests.MIN_PUZZLE and took <= Arrests.PUZZLE_SECONDS + Arrests.GRACE then
			free(player, cuff)
		else
			bust(player, cuff)
		end
	end
end

function Arrests.start()
	Arrest.OnServerEvent:Connect(Arrests._onRemote)
	Players.PlayerRemoving:Connect(function(player)
		local cuff = cuffs[player]
		if cuff then
			release(player, cuff)
		end
		freedAt[player] = nil
	end)
end

return Arrests

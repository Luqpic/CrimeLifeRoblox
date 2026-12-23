--!strict
-- Your crew picks you up (2026-12-10, crew AI pass; picker "Revive you": "When you are knocked down, the nearest crew
-- member runs over and picks you up (a short channel, interrupted if shot)"). Players were never downed before: a hit
-- that would kill them killed them.
--   absorb(humanoid, dealt)  ShotResolver asks it before every TakeDamage (shots, melee, blasts, cars): a hit that
--                            would kill a player whose crew can save them (canSave: CrewService, a following member
--                            alive within REACH) leaves them on 1 health and down instead; once every COOLDOWN s. A
--                            downed player has no such luck: the next hit kills.
--   down                     the crawl (Combat.Clips Crawl) over everything, walking capped at CRAWL_SPEED (character
--                            attribute CarrySpeedCap, which Animate2 obeys), tools put away and kept away, attribute
--                            PlayerDowned on the character; BLEED s later, not picked up, they die.
--   revive(player, by)       up on UP_HEALTH of their health; CrewService's chosen member calls it after CHANNEL s
--                            kneeling beside them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clips = require(ReplicatedStorage.Combat.Clips)
local CAP = require(ReplicatedStorage.Movement.Constants).CARRY_SPEED_CAP_ATTRIBUTE

local PlayerRevive = {}
PlayerRevive.BLEED = 20
PlayerRevive.CHANNEL = 2.5
PlayerRevive.COOLDOWN = 60
PlayerRevive.REACH = 90
PlayerRevive.UP_HEALTH = 0.35
PlayerRevive.CRAWL_SPEED = 4
PlayerRevive.canSave = nil :: ((Player) -> boolean)? -- CrewService sets it
PlayerRevive.news = nil :: ((Player, string) -> ())? -- CrewService sets it (RosterService.news: a toast)

type Down = { untilAt: number, track: AnimationTrack?, cap: any, conn: RBXScriptConnection? }
local downed: { [Player]: Down } = {}
local lastSaved: { [Player]: number } = {}

function PlayerRevive.isDowned(player: Player): boolean
	return downed[player] ~= nil
end

local function clear(player: Player, character: Model?)
	local d = downed[player]
	if not d then
		return
	end
	downed[player] = nil
	if d.conn then
		d.conn:Disconnect()
	end
	if d.track then
		d.track:Stop(0.25)
	end
	if character then
		character:SetAttribute("PlayerDowned", nil)
		character:SetAttribute(CAP, d.cap)
	end
end

local function down(player: Player, humanoid: Humanoid)
	local character = humanoid.Parent :: Model
	if downed[player] or humanoid.Health <= 0 or not character then
		return
	end
	local d: Down = { untilAt = os.clock() + PlayerRevive.BLEED, cap = character:GetAttribute(CAP) }
	downed[player] = d
	lastSaved[player] = os.clock()
	character:SetAttribute("PlayerDowned", true)
	pcall(function() -- (2026-12-21 evening; developer: "Add VFX during the transition to crawl")
		local root = humanoid.RootPart
		if root then
			require(ReplicatedStorage.Combat.AnimeFX).at(root.Position - Vector3.new(0, 2, 0), "CrawlDown", nil, 4)
		end
	end)
	character:SetAttribute(CAP, PlayerRevive.CRAWL_SPEED)
	humanoid:UnequipTools()
	d.conn = character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			task.defer(function()
				humanoid:UnequipTools()
			end)
		end
	end)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local id = Clips.id("Crawl")
	if animator and id then
		local anim = Instance.new("Animation")
		anim.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(anim)
		end)
		if ok and track then
			track.Priority = Enum.AnimationPriority.Action4
			track.Looped = true
			track:Play(0.2)
			d.track = track
		end
	end
	if PlayerRevive.news then
		PlayerRevive.news(player, "You're down! Your crew is coming to pick you up.")
	end
	humanoid.Died:Once(function()
		clear(player, character)
	end)
	task.delay(PlayerRevive.BLEED, function()
		if downed[player] == d and humanoid.Health > 0 then
			clear(player, character)
			humanoid.Health = 0 -- (bled out)
		end
	end)
end

-- What a kit from the tycoon takes off first: an armour plate, a round (Tycoon.GoodsService sets it).
PlayerRevive.kit = nil :: ((Humanoid, number) -> number)?

-- The damage to actually deal (see the top).
function PlayerRevive.absorb(humanoid: Humanoid, dealt: number): number
	if PlayerRevive.kit then
		dealt = PlayerRevive.kit(humanoid, dealt)
	end
	if dealt < humanoid.Health or humanoid.Health <= 0 then
		return dealt
	end
	local player = Players:GetPlayerFromCharacter(humanoid.Parent)
	if not player or downed[player] or os.clock() < (lastSaved[player] or -math.huge) + PlayerRevive.COOLDOWN then
		return dealt
	end
	local canSave = PlayerRevive.canSave
	if not canSave or not canSave(player) or humanoid.SeatPart or (humanoid.Parent :: Instance):FindFirstChildOfClass("ForceField") then
		return dealt -- (a force field: TakeDamage does nothing anyway, so no knock-down)
	end
	task.defer(down, player, humanoid)
	return math.max(0, humanoid.Health - 1)
end

function PlayerRevive.revive(player: Player, byName: string?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not downed[player] or not humanoid or humanoid.Health <= 0 then
		return
	end
	clear(player, character)
	humanoid.Health = math.max(humanoid.Health, humanoid.MaxHealth * PlayerRevive.UP_HEALTH)
	if PlayerRevive.news then
		PlayerRevive.news(player, if byName then `{byName} got you back up!` else "Back on your feet!")
	end
end

-- seconds left before a downed player bleeds out (nil: not down)
function PlayerRevive.left(player: Player): number?
	local d = downed[player]
	return d and math.max(0, d.untilAt - os.clock())
end

Players.PlayerRemoving:Connect(function(player)
	downed[player] = nil
	lastSaved[player] = nil
end)

return PlayerRevive

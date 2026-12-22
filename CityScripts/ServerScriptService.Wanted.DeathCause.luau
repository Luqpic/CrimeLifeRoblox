--!strict
-- DeathCause (2026-12-03, developer: "When you die, instead of saying die, you get described deaths like You were shot
-- by the Police, Player, car crash, gave up in life (restarted character), you fell into a pit").
--
-- Every server damage source notes what is about to hit a body (note), right before its damage: ShotResolver (shots,
-- melee, blasts, bleed, cars), the pits and lasers of the Casino, the Bank and the News Station (an arrest is no death
-- since 2026-12-03: Arrests' BUSTED screen). When a player's character dies, a note from the last FRESH_SECONDS names the killing
-- blow; none is a reset ("gave up on life": a reset reaches the server as a plain drop to 0, measured 2026-11-18).
-- The result is published as the player attributes DeathTitle (the banner) and DeathLine (the roast), then
-- DeathAt (server time) last, which the client DeathScreen waits for. Player text never uses " - " as punctuation.
--
-- Out of the world: a body below Workspace.FallenPartsDestroyHeight loses its parts, but with RequiresNeck off (the
-- ragdolls) the Humanoid lives on with no body and the player never respawns (found 2026-12-03). The root leaving the
-- world while alive is a death here ("void").
--
-- Requiring this connects nothing: WantedRunner calls start().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DeathCause = {}

-- The killing note is made in the same frame as the damage; a bleed tick or a staggered hit can land a moment later.
DeathCause.FRESH_SECONDS = 1

-- 2026-12-03 (developer: "write teh cause of death in teh yellow banner and the ragebait lines below it"; picker
-- "Playful roasts"): the banner names the cause and the killer ("SHOT BY THE POLICE"); the line under it is a cheeky,
-- kid-safe roast picked at random for that cause. kind = { banner, banner with the killer (%s), banner when it was your
-- own doing, roasts }.
DeathCause.TEXT = {
	shot = { "SHOT DOWN", "SHOT BY %s", nil, {
		"Maybe don't bring a crowbar to a gunfight next time.",
		"Cover exists. Just saying.",
		"You were the target practice today.",
		"Bullets 1, you 0.",
	} },
	melee = { "BEATEN DOWN", "BEATEN BY %s", nil, {
		"Next time, try swinging first.",
		"That was a very close conversation.",
		"Your dodge button must be on vacation.",
	} },
	blast = { "BLOWN UP", "BLOWN UP BY %s", "BLEW YOURSELF UP", {
		"Explosions look better from far away.",
		"You went out with a bang.",
		"Boom. That was you.",
	}, {
		"Pro tip: aim it AWAY from yourself.",
		"Your own worst enemy, as usual.",
	} },
	fire = { "BURNT TO A CRISP", "SET ON FIRE BY %s", "SET YOURSELF ON FIRE", {
		"Stop, drop and roll. In that order.",
		"Water was an option.",
		"Extra crispy, straight from the oven.",
	}, {
		"Fire is hot. Now you know.",
	} },
	bleed = { "BLED OUT", "CUT DOWN BY %s", nil, {
		"It was only a scratch. A lot of scratches.",
		"A bandage would have been a great idea.",
		"Should have walked it off faster.",
	} },
	ram = { "HIT BY A CAR", "RUN OVER BY %s", nil, {
		"Look both ways next time.",
		"The road is for cars, not for you.",
		"That car did not even slow down.",
	} },
	wreck = { "CAR CRASH", "WRECKED BY %s", nil, {
		"Your driving test is not going well.",
		"Maybe let someone else take the wheel.",
		"The brakes are the other pedal.",
	} },
	carblast = { "CAR EXPLOSION", "CAR EXPLOSION", nil, {
		"Cars really don't like being shot.",
		"Wrong place, very hot time.",
	} },
	pit = { "FELL INTO A PIT", "FELL INTO A PIT", nil, {
		"The floor ended before you did.",
		"Watch your step next time.",
		"Gravity wins again.",
	} },
	void = { "FELL OFF THE CITY", "FELL OFF THE CITY", nil, {
		"The city has edges. You found one.",
		"That was a long way down.",
	} },
	laser = { "FRIED BY A LASER", "FRIED BY A LASER", nil, {
		"Red lasers are not decorations.",
		"Those lasers were very easy to see.",
		"Extra crispy.",
	} },
	reset = { "GAVE UP ON LIFE", "GAVE UP ON LIFE", nil, {
		"Even the respawn button felt sorry for you.",
		"A tiny rage quit. We saw it.",
		"Giving up is also a strategy. A bad one.",
	} },
} :: { [string]: { any } }

-- An enemy's template (ServerStorage.EnemyTemplates) as the sentence names it.
local ENEMY_NAMES = {
	Police = "the Police",
	["Armed Police"] = "the Police",
	Security = "a security guard",
	Thug = "a thug",
	Offender = "an offender",
	Disrupters = "a Disrupter",
	Bandits = "a bandit",
	Saboteur = "a saboteur",
	Smuggler = "a smuggler",
}

type Note = { kind: string, who: Instance?, at: number }
local notes: { [Humanoid]: Note } = setmetatable({}, { __mode = "k" }) :: any

DeathCause._deps = { now = os.clock }

local function rootOf(who: Instance?): BasePart?
	local model = if who and who:IsA("Player") then who.Character elseif who and who:IsA("Model") then who else nil
	local root = model and (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart)
	return if root and root:IsA("BasePart") then root else nil
end

-- `who`: the Player or enemy Model behind it (nil: nobody, a car that crashed on its own). `from`: where it came from
-- when that is not `who` (a blast's centre).
-- A player's Humanoid also gets HitFrom (that point, or `who`'s root), HitKind and HitAt (server time) before the damage
-- lands, so its client can kick the camera away from the hit, redden that side and point at it (2026-12-17, the combat
-- camera brief: StarterPlayerScripts.CameraFXClient). Every damage path already notes here, so none is missed.
function DeathCause.note(humanoid: Humanoid, kind: string, who: any?, from: Vector3?)
	local source = if typeof(who) == "Instance" then who else nil
	notes[humanoid] = {
		kind = kind,
		who = source,
		at = DeathCause._deps.now(),
	}
	local character = humanoid.Parent
	if character and Players:GetPlayerFromCharacter(character) then
		local root = rootOf(source)
		humanoid:SetAttribute("HitFrom", from or (root and root.Position) or nil)
		humanoid:SetAttribute("HitKind", kind)
		humanoid:SetAttribute("HitAt", Workspace:GetServerTimeNow())
	end
end

function DeathCause.nameOf(who: Instance?): string?
	if not who then
		return nil
	elseif who:IsA("Player") then
		return who.DisplayName
	end
	local template = who:GetAttribute("EnemyTemplate")
	if type(template) == "string" then
		return ENEMY_NAMES[template] or ("a " .. string.lower(template))
	end
	return nil
end

DeathCause._deps.random = Random.new()

-- The banner and the roast for `player` whose body `humanoid` just died.
function DeathCause.describe(player: Player, humanoid: Humanoid): (string, string)
	local note = notes[humanoid]
	notes[humanoid] = nil
	local kind = if note and DeathCause._deps.now() - note.at <= DeathCause.FRESH_SECONDS then note.kind else "reset"
	local text = DeathCause.TEXT[kind] or DeathCause.TEXT.reset
	local who = note and note.who
	local own = who == player
	local name = if own then nil else DeathCause.nameOf(who)
	local banner = if own and text[3] then text[3] elseif name then string.format(text[2], string.upper(name)) else text[1]
	local roasts = if own and text[5] then text[5] else text[4]
	return banner, roasts[DeathCause._deps.random:NextInteger(1, #roasts)]
end

local function watch(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not (humanoid and humanoid:IsA("Humanoid")) then
		return
	end
	humanoid.Died:Once(function()
		local title, line = DeathCause.describe(player, humanoid)
		player:SetAttribute("DeathTitle", title)
		player:SetAttribute("DeathLine", line)
		player:SetAttribute("DeathAt", Workspace:GetServerTimeNow())
	end)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if root then
		root.AncestryChanged:Connect(function()
			if not root:IsDescendantOf(Workspace) and character:IsDescendantOf(Workspace) and humanoid.Health > 0 then
				DeathCause.note(humanoid, "void")
				humanoid.Health = 0
			end
		end)
	end
end

function DeathCause.start()
	require(ReplicatedStorage.Utility.safePlayerAdded)(function(player: Player)
		player.CharacterAdded:Connect(function(character)
			watch(player, character)
		end)
		if player.Character then
			task.spawn(watch, player, player.Character)
		end
	end)
end

return DeathCause

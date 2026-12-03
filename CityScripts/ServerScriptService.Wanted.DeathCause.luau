--!strict
-- DeathCause (2026-12-03, developer: "When you die, instead of saying die, you get described deaths like You were shot
-- by the Police, Player, car crash, gave up in life (restarted character), you fell into a pit").
--
-- Every server damage source notes what is about to hit a body (note), right before its damage: ShotResolver (shots,
-- melee, blasts, bleed, cars), the pits and lasers of the Casino, the Bank and the News Station, and an arrest
-- (Arrests, "busted"). When a player's character dies, a note from the last FRESH_SECONDS names the killing
-- blow; none is a reset ("gave up on life": a reset reaches the server as a plain drop to 0, measured 2026-11-18).
-- The result is published as the player attributes DeathTitle (the banner word) and DeathLine (the sentence), then
-- DeathAt (server time) last, which the client DeathScreen waits for. Player text never uses " - " as punctuation.
--
-- Out of the world: a body below Workspace.FallenPartsDestroyHeight loses its parts, but with RequiresNeck off (the
-- ragdolls) the Humanoid lives on with no body and the player never respawns (found 2026-12-03). The root leaving the
-- world while alive is a death here ("void").
--
-- Requiring this connects nothing: WantedRunner calls start().
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DeathCause = {}

-- The killing note is made in the same frame as the damage; a bleed tick or a staggered hit can land a moment later.
DeathCause.FRESH_SECONDS = 1

-- kind = { banner word, sentence with the killer, sentence without one, sentence when it was your own doing }
DeathCause.TEXT = {
	shot = { "SHOT DOWN", "You were shot by %s.", "You were shot." },
	melee = { "BEATEN", "You were beaten down by %s.", "You were beaten down." },
	blast = { "BLOWN UP", "You were blown up by %s.", "You were blown up.", "You blew yourself up." },
	bleed = { "BLED OUT", "You bled out after a hit from %s.", "You bled out." },
	ram = { "RUN OVER", "You were run over by %s.", "You were hit by a car." },
	wreck = { "CAR CRASH", "%s wrecked the car you were in.", "You crashed and your car went up in flames." },
	carblast = { "BLOWN UP", "You were caught in a car explosion.", "You were caught in a car explosion." },
	pit = { "FELL", "You fell into a pit.", "You fell into a pit." },
	void = { "FELL", "You fell off the edge of the city.", "You fell off the edge of the city." },
	laser = { "FRIED", "You walked into a security laser.", "You walked into a security laser." },
	busted = { "BUSTED!", "You got busted!", "You got busted!" },
	reset = { "GAVE UP", "You gave up on life.", "You gave up on life." },
}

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

type Note = { kind: string, who: Instance?, line: string?, at: number }
local notes: { [Humanoid]: Note } = setmetatable({}, { __mode = "k" }) :: any

DeathCause._deps = { now = os.clock }

-- `who`: the Player or enemy Model behind it (nil: nobody, a car that crashed on its own). `line` replaces the
-- sentence (an arrest's fine).
function DeathCause.note(humanoid: Humanoid, kind: string, who: any?, line: string?)
	notes[humanoid] = {
		kind = kind,
		who = if typeof(who) == "Instance" then who else nil,
		line = line,
		at = DeathCause._deps.now(),
	}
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

-- The banner word and the sentence for `player` whose body `humanoid` just died.
function DeathCause.describe(player: Player, humanoid: Humanoid): (string, string)
	local note = notes[humanoid]
	notes[humanoid] = nil
	local kind = if note and DeathCause._deps.now() - note.at <= DeathCause.FRESH_SECONDS then note.kind else "reset"
	local text = DeathCause.TEXT[kind] or DeathCause.TEXT.reset
	if kind ~= "reset" and note and note.line then
		return text[1], note.line
	end
	local who = note and note.who
	if who == player then
		return text[1], text[4] or text[3]
	end
	local name = DeathCause.nameOf(who)
	return text[1], if name then string.format(text[2], name) else text[3]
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

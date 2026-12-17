--!strict
-- Callouts and taunts in a fight (2026-12-09 afternoon, developer: "find more ideas on how we can make teh ai combat feel
-- more entertaining to watch"; picker "Callouts and taunts": "Short shouted lines in speech bubbles: spotting, reloading,
-- a kill, a gang member taunting your crew, crew cheering after a kill").
-- say(model, event, chance?) shouts one line for `event` over `model`'s head, by its side: a gang member (Faction
-- Criminal) "gang" .. event, a crew member "crew" .. event, police their own (PoliceBrain's keys, left to PoliceBrain).
-- The bubble, the 140-stud reach and one line per SAY_EVERY a speaker are PoliceBrain.sayModel's (the officers' Callout:
-- PoliceClient draws it; a "gang" line on a red plate, a "crew" one on green). Kid-safe, no swearing, no threats of
-- harm beyond a fight; player text rules (no " - " as punctuation).
local ServerScriptService = game:GetService("ServerScriptService")

local PoliceBrain = require(ServerScriptService.Wanted.PoliceBrain)

local Callouts = {}

Callouts.LINES = {
	gangSpot = { "Get off our turf!", "This block is ours!", "Wrong street, pal!", "We got company!", "Who invited you?" },
	gangTaunt = { "Is that all you got?", "Come on then!", "You call that a crew?", "Too slow!", "My grandma hits harder!",
		"Run home!", "Missed me!", "That tickled!" },
	gangReload = { "Reloading!", "Cover me!", "Hold on, reloading!" },
	gangHurt = { "Ugh!", "I'm hit!", "Ow!", "Lucky shot!" },
	gangKill = { "Got one!", "Who's next?", "Stay down!", "That's our turf!" },
	gangThrow = { "Fire in the hole!", "Catch!", "Heads up!", "Special delivery!" },
	gangDown = { "Man down!", "They got one of ours!", "Get back up!" },
	crewSpot = { "Contact!", "Got eyes on them!", "Let's ride!", "Here they come!", "Boss, enemies!" },
	crewTaunt = { "Too easy!", "You're done!", "Bring it!", "That all you got?" },
	crewReload = { "Reloading!", "Changing mags!", "Cover me, boss!" },
	crewHurt = { "I'm hit, boss!", "Ow!", "Ugh, that stung!" },
	crewKill = { "Got one!", "He's down!", "Next!", "Easy.", "One less!" },
	crewFinish = { "Lights out!", "Stay down!", "Night night!", "Nap time!", "Sit this one out!" },
	crewCheer = { "Clear!", "That's how we do it!", "Turf's ours!", "Who's next?", "Too easy, boss!" },
	crewThrow = { "Fire in the hole!", "Heads up!" },
	crewRob = { "Got the cash!", "Bag's filling up!", "Easy money!", "Cha-ching!", "Grabbed it, boss!" }, -- (Crew.CrewRobbery)
	-- crew against crew (2026-12-17 night, picker "Standoff and callouts"; Crew.CrewService, Crew.FeudService, Crew.CrewRobbery)
	crewRival = { "Rival crew!", "Easy now...", "Who's this lot?", "Keep walking.", "Don't even think about it.",
		"Eyes on them, boss." },
	crewFeud = { "They want a war? Fine!", "Crew war!", "Nobody hits our boss!", "Get them!", "Big mistake!" },
	crewFallBack = { "Fall back!", "Too many of them!", "On the boss, now!", "Back up, back up!", "Patch me up!" },
	crewGrab = { "Their bag's ours!", "Finders keepers!", "Grabbed their bag, boss!", "Thanks for the cash!" },
}
for key, lines in Callouts.LINES do
	PoliceBrain.LINES[key] = lines
end

-- Each crew character's own lines (2026-12-09 evening, Crew.Lines: original lines in each one's spirit, voiced; PoliceClient
-- plays the voice): keys "crew_<CrewKey>_<Event>", registered with the rest. A member with its own line for an event
-- says that; otherwise (Throw) the shared crew line, unvoiced.
local CrewLines = require(game:GetService("ReplicatedStorage"):WaitForChild("Crew"):WaitForChild("Lines"))
for crewKey, events in CrewLines do
	for event, said in events do
		PoliceBrain.LINES["crew_" .. crewKey .. "_" .. event] = said
	end
end

-- The line key for `model` saying `event`, or nil (police and everyone else: no gang or crew line).
function Callouts.keyFor(model: Instance, event: string): string?
	local faction = model:GetAttribute("Faction")
	local own = faction == "Crew" and model:GetAttribute("CrewKey")
	if own and PoliceBrain.LINES["crew_" .. tostring(own) .. "_" .. event] then
		return "crew_" .. tostring(own) .. "_" .. event
	end
	local key = if faction == "Crew" then "crew" .. event elseif faction == "Criminal" then "gang" .. event else nil
	return if key and Callouts.LINES[key] then key else nil
end

-- Shouts `event` over `model` (`chance` of the time, default always).
function Callouts.say(model: Instance?, event: string, chance: number?)
	if not (model and model:IsA("Model")) or (chance and math.random() >= chance) then
		return
	end
	local key = Callouts.keyFor(model, event)
	if key then
		PoliceBrain.sayModel(model, key)
	end
end

return Callouts

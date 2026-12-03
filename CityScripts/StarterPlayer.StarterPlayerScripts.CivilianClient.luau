--!strict
-- Talking to street civilians (2026-12-03, picker "Lines + short talk"): E on a civilian (its TalkPrompt) opens the NPC
-- talk's chat thread (DialogModule): a greeting, then ask about easy money (the robbery states the city map reads:
-- one being hit, an open one, the soonest to open again) or about police (the nearest officer: compass and distance), or
-- say goodbye. A wanted player (WantedStars 2 or more) is turned away.
-- Variety (2026-12-03, developer: "I want the dialogue to be a variety"): each civilian has a full name (its name tag
-- in the talk, CivName) and a mood (CivMood: friendly, grumpy, shy, chatty) that picks the greeting and the goodbye,
-- sometimes introducing themselves by first name; a third topic is small talk about their day (any of SMALL_TALK);
-- every answer has several wordings. The server stands the civilian still, facing you,
-- while it lasts (CivilianRemotes.Talking). Their bubbles and a gun on them run through PoliceClient (Callout, AimedAt).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DialogModule = require(ReplicatedStorage:WaitForChild("DialogModule"))
local Talking = ReplicatedStorage:WaitForChild("CivilianRemotes"):WaitForChild("Talking") :: RemoteEvent
local player = Players.LocalPlayer

local TAG = "Civilian"
local PLACES = { Bank = "the bank", SlowFoods = "SlowFoods", Gas2Go = "Gas 2 Go", NewsStation = "the news station",
	Casino = "the casino" }
-- {name} is the civilian's first name.
local GREET = {
	friendly = { "Hey there! Need something?", "Oh, hi! Can I help you?", "Nice day, huh?", "Hi! I'm {name}. What's up?",
		"Hey, friend. Lost?", "Morning! Or is it afternoon already?", "Oh hey, you look like you've got a question." },
	grumpy = { "What do you want?", "Make it quick.", "Ugh. Yeah?", "I'm busy. What is it?", "Name's {name}. Talk fast.",
		"Do I know you?", "If you're selling something, I'm not buying." },
	shy = { "Oh! Um, hi.", "S-sorry, were you talking to me?", "Hi... I'm {name}.", "Um. Can I help?",
		"Oh, hello. Didn't see you there.", "Is... everything okay?" },
	chatty = { "Hey hey! I'm {name}, what's going on?", "Finally, someone to talk to! What's up?",
		"Oh, you won't believe the day I'm having. Anyway, hi!", "Hi! Love the outfit, by the way.",
		"Hey! You new around here? I know everybody.", "What's up? I was just about to grab a snack." },
}
local BYE = {
	friendly = { "See you around!", "Stay safe out there.", "Take it easy!", "Nice talking to you." },
	grumpy = { "Finally.", "Yeah, yeah. Bye.", "Don't follow me.", "Whatever." },
	shy = { "Okay... bye.", "B-bye!", "Take care, I guess.", "Um, see you." },
	chatty = { "Catch you later! Don't be a stranger!", "Bye! Say hi to the city for me!", "Later! Oh, and stay out of trouble!",
		"Gotta go, my bus! Bye!" },
}
local SMALL_TALK = {
	"Work was long today. Twelve hours at the warehouse.", "Saving up for a car. Bus fare adds up, you know?",
	"My landlord raised the rent again. Unbelievable.", "I'm thinking of trying the casino. Just once. Probably.",
	"Did you hear the sirens last night? Couldn't sleep at all.", "The burgers at SlowFoods are better than they look.",
	"Gas 2 Go ran out of my favourite chips. Again.", "I used to want to be a cop. Then I saw the paperwork.",
	"My cousin swears the bank vault is haunted.", "Just got off a double shift. My feet are killing me.",
	"I'm learning guitar. My neighbours hate it.", "Somebody keeps parking in my spot. Every single day.",
	"I lost my phone this morning. Found it in the fridge.", "This city never sleeps. Neither do I, apparently.",
	"I'm on my lunch break. Fifteen whole minutes.", "My dog ate my bus pass. True story.",
	"They say the news station is hiring. Night shifts though.", "Weather's nice. Shame about all the gunfire.",
	"I'm just walking. Doctor said I need more steps.", "I had a dream I won big at the slots. Then I woke up.",
	"Traffic on the main road is a nightmare today.", "I sell insurance. Want some? No? Nobody ever does.",
	"My mom keeps telling me to move to the country.", "First week in the city. Is it always this loud?",
}
local MORE = { "Anything else?", "What else?", "Something else?", "Go on.", "Anything more?", "What else is on your mind?" }
local ASK = { "Heard about any easy money?", "Seen any cops around?", "How's your day going?", "Take care." }
-- after an answer: the first ends the talk, the second asks on (one wording of each per talk)
local BACK_END = { "Thanks.", "Good to know.", "Got it, thanks.", "Huh. Okay, bye." }
local BACK_MORE = { "One more thing.", "Wait, another question.", "Hold on, one more." }
local TURNED = { "You're the one they're looking for! Get away from me!", "I'm not talking to you. Go away!",
	"Help! It's that criminal from the news!", "Don't come any closer, I'll scream!", "I didn't see anything! Leave me alone!" }

local function pick(list: { string }): string
	return list[math.random(#list)]
end

local function capital(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

local function robberyTip(): string
	local shared = ReplicatedStorage:FindFirstChild("HeistShared")
	local states = shared and shared:FindFirstChild("LocationState")
	if not states then
		return "No idea. I keep my head down."
	end
	local now = workspace:GetServerTimeNow()
	local open, active, soon, soonest = {}, nil, nil, math.huge
	for key, place in PLACES do
		-- no state yet: Idle, as the city map reads it (a location publishes only once it changes)
		local state = states:GetAttribute(key .. "State") or "Idle"
		if state == "Active" then
			active = place
		elseif state == "Cooldown" then
			local ends = states:GetAttribute(key .. "CooldownEndsAt")
			if typeof(ends) == "number" and ends - now < soonest then
				soon, soonest = place, ends - now
			end
		elseif state == "Idle" then
			table.insert(open, place)
		end
	end
	if active then
		return `Didn't you hear? {capital(active)} is getting robbed right now!`
	elseif #open > 0 then
		return `Word is {open[math.random(#open)]} is wide open. Just saying.`
	elseif soon then
		return `{capital(soon)} just got hit. Give it about {math.max(1, math.ceil(soonest / 60))} minutes.`
	end
	return "Quiet lately. Nobody's robbing anything."
end

local COMPASS = { "north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest" }
local function policeTip(): string
	local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not mine then
		return "Cops? Haven't seen any."
	end
	local best, bestD = nil, math.huge
	for _, model in CollectionService:GetTagged("Witness") do
		local template = model:GetAttribute("EnemyTemplate")
		if model:IsDescendantOf(workspace) and (template == "Police" or template == "Armed Police") then
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if humanoid and humanoid.Health > 0 and root then
				local d = (root.Position - mine.Position).Magnitude
				if d < bestD then
					best, bestD = root, d
				end
			end
		end
	end
	if not best then
		return "No cops around here. Quiet day."
	elseif bestD < 60 then
		return "Cops? There's one right over there. Careful."
	end
	local to = best.Position - mine.Position
	-- north is -Z (the city map's up)
	local angle = math.deg(math.atan2(to.X, -to.Z)) % 360
	local way = COMPASS[math.floor((angle + 22.5) / 45) % 8 + 1]
	return `Saw a patrol about {math.floor(bestD / 10 + 0.5) * 10} studs to the {way}.`
end

local talks: { [Instance]: any } = {}

local function attach(model: Instance)
	if talks[model] or not model:IsA("Model") then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 10)
	local prompt = root and root:WaitForChild("TalkPrompt", 10)
	if not (prompt and prompt:IsA("ProximityPrompt")) or talks[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local name = model:GetAttribute("CivName")
	local talk = DialogModule.new(if type(name) == "string" then name else "Local", model, prompt)
	local first = if type(name) == "string" then string.match(name, "^%S+") or name else "me"
	local mood = model:GetAttribute("CivMood")
	mood = if type(mood) == "string" and GREET[mood] then mood else "friendly"
	talks[model] = talk
	-- the grudge (2026-12-03 round 2, developer: "You can't talk to a npc that was scared or hit by you"): a civilian
	-- that holds one against this player (attribute Grudge ",id,id,") never offers them a talk again. Through the
	-- dialog's `blocked` (DialogModule's prompt check sets Enabled a few times a second and would undo it here)
	local mine = "," .. tostring(player.UserId) .. ","
	local function grudge()
		local list = model:GetAttribute("Grudge")
		talk.blocked = type(list) == "string" and string.find(list, mine, 1, true) ~= nil
	end
	model:GetAttributeChangedSignal("Grudge"):Connect(grudge)
	grudge()
	local turned = false
	prompt.Triggered:Connect(function()
		local stars = player:GetAttribute("WantedStars")
		turned = typeof(stars) == "number" and stars >= 2
		local greet = string.gsub(pick(GREET[mood]), "{name}", first)
		local BACK = { pick(BACK_END), pick(BACK_MORE) }
		talk.dialogs = {
			if turned then { text = pick(TURNED), responses = { "Fine." } } else { text = greet, responses = ASK },
			{ text = robberyTip(), responses = BACK },
			{ text = policeTip(), responses = BACK },
			{ text = pick(MORE), responses = ASK },
			{ text = pick(SMALL_TALK), responses = BACK },
		}
		Talking:FireServer(model, true)
		talk:triggerDialog(player, 1)
	end)
	talk.responded:Connect(function(responseNum: number, dialogNum: number)
		if turned then
			talk:hideGui()
		elseif dialogNum == 1 or dialogNum == 4 then
			if responseNum == 1 then
				talk:triggerDialog(player, 2)
			elseif responseNum == 2 then
				talk:triggerDialog(player, 3)
			elseif responseNum == 3 then
				talk.dialogs[5].text = pick(SMALL_TALK)
				talk:triggerDialog(player, 5)
			else
				talk:hideGui(pick(BYE[mood]))
			end
		elseif responseNum ~= 1 then
			talk.dialogs[4].text = pick(MORE)
			talk:triggerDialog(player, 4)
		else
			talk:hideGui(pick(BYE[mood]))
		end
	end)
	talk.ended:Connect(function()
		Talking:FireServer(model, false)
	end)
end

local function detach(model: Instance)
	local talk = talks[model]
	if talk then
		talks[model] = nil
		talk:destroy()
	end
end

for _, model in CollectionService:GetTagged(TAG) do
	task.spawn(attach, model)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(function(model)
	task.spawn(attach, model)
end)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(detach)

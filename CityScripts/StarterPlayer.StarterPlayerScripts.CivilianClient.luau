--!strict
-- Talking to street civilians (2026-12-03, picker "Lines + short talk"): E on a civilian (its TalkPrompt) opens the NPC
-- talk's chat thread (DialogModule): a greeting, then ask about easy money (the robbery states the city map reads:
-- one being hit, an open one, the soonest to open again) or about police (the nearest officer: compass and distance), or
-- say goodbye. A wanted player (WantedStars 2 or more) is turned away. The server stands the civilian still, facing you,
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
local GREET = { "Hey. Need something?", "Oh, hi there.", "Can I help you?", "Nice day, huh?", "What's up?" }
local MORE = { "Anything else?", "What else?", "Something else?" }
local ASK = { "Heard about any easy money?", "Seen any cops around?", "Take care." }
local BACK = { "Thanks.", "One more thing." }
local BYE = { "See you around.", "Stay safe out there.", "Bye now." }
local TURNED = { "You're the one they're looking for! Get away from me!", "I'm not talking to you. Go away!" }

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
		talk.dialogs = {
			if turned then { text = pick(TURNED), responses = { "Fine." } } else { text = pick(GREET), responses = ASK },
			{ text = robberyTip(), responses = BACK },
			{ text = policeTip(), responses = BACK },
			{ text = pick(MORE), responses = ASK },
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
			else
				talk:hideGui(pick(BYE))
			end
		elseif responseNum == 2 then
			talk:triggerDialog(player, 4)
		else
			talk:hideGui(pick(BYE))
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

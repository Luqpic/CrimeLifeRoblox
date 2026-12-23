-- A player's PROFILE: your own (the HUD's PROFILE button) or another player's (their "View Card" prompt through
-- UI.OpenPlayerCard, or the chat command /view <username>). Since 2026-12-23 ("Getaway Comic") it is a place like the
-- crate screen: the player stands on the painted street, alive (UI.StreetStage), between two comic pages
-- (StarterGui.ProfileStreetGui, built by BuildScripts.BuildProfileStreetGui): level, rank, XP, health, armor and cash
-- left, the combat record and the one action right. Reads only data that already replicates to every client (player
-- attributes from LevelingService and KillStatsService, leaderstats, the Humanoid), so somebody else's needs no remote.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local UI = ReplicatedStorage:WaitForChild("UI")
local EnemyCombat = require(ReplicatedStorage:WaitForChild("Enemy"):WaitForChild("Combat"))
local InkWipe = require(UI:WaitForChild("InkWipe"))
local LevelingConstants = require(ReplicatedStorage:WaitForChild("Leveling"):WaitForChild("Constants"))
local Lively = require(UI:WaitForChild("Lively"))
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
local Panels = require(UI:WaitForChild("Panels"))
local StatsConstants = require(ReplicatedStorage.Stats.Constants)
local StreetStage = require(UI:WaitForChild("StreetStage"))
local TiltStage = require(UI:WaitForChild("TiltStage"))

local player = Players.LocalPlayer
local street = player:WaitForChild("PlayerGui"):WaitForChild("ProfileStreetGui") :: ScreenGui
local view = TiltStage.new(street)
local left, right = view.slots.Left.page :: any, view.slots.Right.page :: any
local close = (view.slots.Wallet.page :: any).Close :: ImageButton

local ORDER = { "Title", "Wallet", "Left", "Right", "Who" }
local STAGE = { camera = CFrame.lookAt(Vector3.new(0, 4.2, 9.8), Vector3.new(0, 2.6, 0)), shadow = 6, turn = true }
local PAPER = Color3.fromRGB(248, 243, 230) -- the line round a person: ink is lost on dark clothes against the night
local idle = ReplicatedStorage:WaitForChild("PlayerMovement"):WaitForChild("Animations"):WaitForChild("Idle") :: Animation

local shown: Player? = nil -- whose profile is open
local connections: { RBXScriptConnection } = {}

local function withThousands(value: number): string
	local grouped = tostring(math.floor(value)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (grouped:gsub("^,", ""))
end

local function bar(row: any, text: string, share: number)
	row.Value.Text = text
	local fill = row.Room.Fill
	fill.Visible = share > 0.001
	fill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
end

local function refreshHealth()
	local character = shown and shown.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		bar(left.Health, `{math.floor(humanoid.Health)} / {math.floor(humanoid.MaxHealth)}`,
			if humanoid.MaxHealth > 0 then humanoid.Health / humanoid.MaxHealth else 0)
	else
		bar(left.Health, "...", 0) -- mid-respawn: no character to read yet
	end
end

local function refreshLevel()
	local who = shown :: Player
	local level = (who:GetAttribute("Level") :: number?) or 1
	local xp = (who:GetAttribute("XP") :: number?) or 0
	local nextLevelXp = (who:GetAttribute("NextLevelXP") :: number?) or 0
	bar(left.XP, if nextLevelXp > 0 then `{xp} / {nextLevelXp}` else tostring(xp), if nextLevelXp > 0 then xp / nextLevelXp else 1)
	-- level armor (Enemy.Combat.armor: what an NPC's or an officer's shot loses)
	local armor = EnemyCombat.armor(level)
	bar(left.Armor, `{math.floor(armor * 1000 + 0.5) / 10}%`, armor / EnemyCombat.ARMOR_MAX)
	-- the criminal rank in its tier's colour, the level in a ring of the same
	local rank = LevelingConstants.rankForLevel(level)
	left.Rank.Title.Text = string.upper(rank.title)
	left.Rank.Title.TextColor3 = rank.color
	left.Rank.Ring.ImageColor3 = rank.color
	left.Rank.Ring.Level.Text = tostring(level)
end

local function refreshRecord()
	local who = shown :: Player
	right.Criminals.Count.Text = tostring(who:GetAttribute(StatsConstants.CRIMINAL_ATTRIBUTE) or 0)
	right.Police.Count.Text = tostring(who:GetAttribute(StatsConstants.POLICE_ATTRIBUTE) or 0)
end

-- The balance now: nothing in the game tracks lifetime earnings.
local function refreshCash()
	local leaderstats = (shown :: Player):FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	left.Cash.Value.Text = if cash then withThousands(cash.Value) else "..."
end

-- The person on the street, as they look now. Somebody with no body on this client (far away, or between two lives)
-- comes in their Roblox avatar instead.
local function stand()
	local who = shown :: Player
	local how = { alive = idle.AnimationId, pose = CFrame.Angles(0, math.pi, 0), sway = 0, drop = false, line = PAPER }
	local body = StreetStage.person(who)
	if body then
		StreetStage.put(body, how)
		return
	end
	StreetStage.put(nil)
	task.spawn(function()
		local ok, avatar = pcall(Players.CreateHumanoidModelFromUserIdAsync, Players, who.UserId)
		if ok and avatar then
			if shown == who and StreetStage.active() == "Profile" and not StreetStage.thing() then
				StreetStage.put(avatar, how)
			else
				avatar:Destroy()
			end
		end
	end)
end

local function unhook()
	for _, connection in connections do
		connection:Disconnect()
	end
	connections = {}
end

local function hook(who: Player)
	unhook()
	local mine = connections
	local function on(signal: RBXScriptSignal, call: (...any) -> ())
		table.insert(mine, signal:Connect(call))
	end
	-- leaderstats/Cash may not have replicated yet when a profile opens early in the session
	local leaderstats = who:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	if cash then
		on(cash.Changed, refreshCash)
	elseif leaderstats then
		on(leaderstats.ChildAdded, function(child)
			if child.Name == "Cash" then
				on(child.Changed, refreshCash)
				refreshCash()
			end
		end)
	end
	for _, name in { "Level", "XP", "NextLevelXP" } do
		on(who:GetAttributeChangedSignal(name), refreshLevel)
	end
	for _, name in { StatsConstants.CRIMINAL_ATTRIBUTE, StatsConstants.POLICE_ATTRIBUTE } do
		on(who:GetAttributeChangedSignal(name), refreshRecord)
	end
	on(who.CharacterAdded, function()
		task.wait(1) -- (its clothes)
		if shown == who and StreetStage.active() == "Profile" then
			stand()
		end
	end)
	-- Health: the Humanoid is a new one after each respawn and changes all the time in a fight, so it is read twice a
	-- second while the profile is open.
	task.spawn(function()
		while connections == mine do
			refreshHealth()
			task.wait(0.5)
		end
	end)
end

local function closeCard()
	if not shown then
		return
	end
	shown = nil
	unhook()
	view:hide()
	Lively.rest(right)
	Lively.rest(close)
	InkWipe.play(function()
		if not shown then
			StreetStage.close("Profile")
		end
	end)
	Panels.closed("PlayerCard")
end

local function openCard(target: Player)
	local already = shown ~= nil
	shown = target
	Panels.opened("PlayerCard", closeCard, street) -- exclusive: closes whichever other panel is up, hides the HUD
	;(view.slots.Who.page :: any).Text.Text = target.DisplayName
	right.Settings.Visible = target == player
	right.Challenge.Visible = target ~= player -- (crew phase B7: Crew.ChallengeService checks range and both crews)
	refreshHealth()
	refreshLevel()
	refreshRecord()
	refreshCash()
	hook(target)
	if already and StreetStage.active() == "Profile" then
		stand() -- from one profile to the next: the same street
		return
	end
	InkWipe.play(function()
		if not shown then
			return
		end
		StreetStage.open("Profile", STAGE)
		stand()
		view:show(ORDER)
		Lively.padTo(right, 0.9)
	end)
end

for _, button in { right.Settings, right.Challenge } do
	Lively.bind(button, { grow = 1.07, tip = -2 })
end
Lively.bind(close, { grow = 1.14, tip = 8 })
close.Activated:Connect(closeCard)
-- SETTINGS: volume, gore, camera and the sound credits (SettingsController's window; this is the way in)
right.Settings.Activated:Connect(function()
	closeCard()
	local openSettings = UI:FindFirstChild("OpenSettings")
	if openSettings and openSettings:IsA("BindableEvent") then
		task.delay(0.2, function()
			openSettings:Fire()
		end)
	end
end)
right.Challenge.Activated:Connect(function()
	local target = shown
	if not target then
		return
	end
	local remote = ReplicatedStorage.Crew.Remotes:FindFirstChild("Challenge") :: RemoteFunction?
	local ok, reply = false, nil
	if remote then
		ok, reply = pcall(remote.InvokeServer, remote, "send", target.UserId)
	end
	local answer = if ok and typeof(reply) == "table" then reply else { ok = false, message = "Try again in a moment." }
	NotificationController.show(answer.message, "CREW")
	if answer.ok and shown == target then
		closeCard()
	end
end)

-- ============================================
-- YOUR OWN: the HUD's PROFILE button
-- ============================================
local cardButton = require(UI:WaitForChild("HudLayout")).button("playerCardButton") :: ImageButton
cardButton.MouseButton1Click:Connect(function()
	if shown then
		closeCard()
	else
		openCard(player)
	end
end)

-- ============================================
-- OTHER PLAYERS': /view <username>
-- ============================================
local function findPlayerByName(query: string): Player?
	query = query:lower()
	local prefixMatch: Player? = nil
	for _, candidate in Players:GetPlayers() do
		local name = candidate.Name:lower()
		if name == query then
			return candidate
		end
		if not prefixMatch and name:sub(1, #query) == query then
			prefixMatch = candidate
		end
	end
	return prefixMatch
end

-- TextChatCommand is the modern, correct way to register a slash command: unlike parsing
-- Player.Chatted by hand, the command text is NOT posted as a public chat message. This place runs
-- TextChatService (ChatVersion confirmed live), so this is the right API here.
local viewCommand = Instance.new("TextChatCommand")
viewCommand.Name = "ViewPlayerCard"
viewCommand.PrimaryAlias = "/view"
viewCommand.Parent = TextChatService

-- The nameplate script raises this when someone triggers another player's "View Card" prompt. It
-- goes through a BindableEvent rather than a require because openCard is a local function in this
-- file's closure; /view above already proves the card renders an arbitrary player correctly.
local openPlayerCard = UI:WaitForChild("OpenPlayerCard")
openPlayerCard.Event:Connect(function(target: Player)
	if typeof(target) == "Instance" and target:IsA("Player") and target.Parent then
		openCard(target)
	end
end)

viewCommand.Triggered:Connect(function(_, unfilteredText: string)
	local username = unfilteredText:match("^/view%s+(%S+)$")
	if not username then
		return
	end
	local target = findPlayerByName(username)
	if target then
		openCard(target)
	end
end)

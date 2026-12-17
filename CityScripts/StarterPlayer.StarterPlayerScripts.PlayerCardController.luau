-- Opens a player card: your own (top-right button) or another player's (the /view <username> chat
-- command). Reads only data that already replicates to every client by default -- Player attributes
-- (Level/XP/NextLevelXP, set by LevelingService) and Humanoid properties (Health/MaxHealth) -- so
-- viewing someone else needs no RemoteEvent or server script.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local guiTemplates = ReplicatedStorage:WaitForChild("GuiTemplates")
local MenuFovBlur = require(ReplicatedStorage.Modules.MenuFovBlur)
local Effects = require(ReplicatedStorage.UI.Effects)
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
local StatsConstants = require(ReplicatedStorage.Stats.Constants)
local LevelingConstants = require(ReplicatedStorage:WaitForChild("Leveling"):WaitForChild("Constants"))

local gui = Instance.new("ScreenGui")
gui.Name = "PlayerCardGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local Panels = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("Panels"))
-- This panel cannot be bound through UI.Transitions like the other four: those toggle a persistent
-- frame's Visible, whereas this one CREATES its card on open and DESTROYS it on close, so there is
-- no lasting node to observe. The fade is therefore driven here, around those two moments.
local Transitions = require(ReplicatedStorage.UI:WaitForChild("Transitions"))

local currentCard: Frame? = nil

local function closeCard()
	if currentCard then
		local card = currentCard
		-- Cleared BEFORE the fade, not after: the card is logically gone the moment close is called,
		-- so a re-open landing mid-fade builds a fresh card instead of being swallowed by the guard.
		currentCard = nil
		Panels.closed("PlayerCard")
		-- Inside the guard, not outside: openCard calls closeCard first, so counting a close that
		-- did not actually close anything would drop the reference count below the number of menus
		-- genuinely open and clear the effect early.
		MenuFovBlur.close()
		-- Destroyed only once the exit has played; the fade cache is weak-keyed, so the entry for
		-- this one-shot card is collected with it.
		Transitions.pop(card, false) -- pop and fade (2026-11-30)
		Transitions.fade(card, 1, 0.15, function()
			card:Destroy()
		end)
	end
end

-- The volume sliders (2026-12-17 later, picker "Sliders on the player card"): COMBAT, AMBIENCE, INTERFACE, 0..100 on
-- the mix's groups (Combat.CombatAudio.SLIDERS). Tap or drag a track (mouse or touch): the sound follows at once (the
-- attribute set here), the server keeps it on release (Combat.Remotes.SetVolume, saved with the profile).
-- Since 2026-12-17 (the combat camera brief, picker "Shake slider") CAMERA SHAKE too: 0..100 on every kick, shake and
-- punch of Combat.CameraFX (attribute CamShake); the panel is SETTINGS now.
local SLIDERS = { { "VolCombat", "COMBAT" }, { "VolAmbience", "AMBIENCE" }, { "VolInterface", "INTERFACE" },
	{ "CamShake", "CAMERA SHAKE" } }
local function slider(parent: Instance, attribute: string, label: string, order: number)
	local row = Instance.new("Frame")
	row.Name = attribute
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -8, 0, 34)
	row.LayoutOrder = order
	row.ZIndex = 51
	row.Parent = parent
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Size = UDim2.new(0.3, 0, 1, 0)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Font = Enum.Font.GothamBold
	name.TextSize = 13
	name.TextColor3 = Color3.new(1, 1, 1)
	name.Text = label
	name.ZIndex = 52
	name.Parent = row
	local value = name:Clone()
	-- (the kit pads a label 8 px a side: a long name like "CAMERA SHAKE" shrinks to fit its column; the rest stay at 13)
	name.TextWrapped = true
	name.TextScaled = true
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 13
	cap.Parent = name
	value.Size = UDim2.new(0.14, 0, 1, 0)
	value.Position = UDim2.fromScale(0.86, 0)
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.TextColor3 = Color3.fromRGB(255, 200, 60)
	value.Parent = row
	-- the track (the fill and knob show the level; Grab over it takes the input)
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = Color3.fromRGB(48, 54, 86)
	track.Size = UDim2.new(0.52, 0, 0, 10)
	track.Position = UDim2.new(0.31, 0, 0.5, 0)
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.ZIndex = 52
	track.Parent = row
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.fromRGB(255, 200, 60)
	fill.BorderSizePixel = 0
	fill.ZIndex = 53
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.Size = UDim2.fromOffset(20, 20)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.ZIndex = 54
	knob.Parent = track
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
	-- a taller invisible strip over the track: a thumb need not land on 10 px
	local grab = Instance.new("TextButton")
	grab.Name = "Grab"
	grab.Text = ""
	grab.BackgroundTransparency = 1
	grab.Size = UDim2.new(1, 24, 0, 34)
	grab.Position = UDim2.new(0, -12, 0.5, 0)
	grab.AnchorPoint = Vector2.new(0, 0.5)
	grab.ZIndex = 55
	grab.Parent = track
	local function show()
		local v = player:GetAttribute(attribute)
		local f = if type(v) == "number" then math.clamp(v, 0, 1) else 1
		fill.Size = UDim2.fromScale(f, 1)
		knob.Position = UDim2.fromScale(f, 0.5)
		value.Text = tostring(math.floor(f * 100 + 0.5))
	end
	show()
	local watch = player:GetAttributeChangedSignal(attribute):Connect(show)
	local dragging: InputObject? = nil
	local function set(x: number)
		local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		player:SetAttribute(attribute, math.floor(f * 100 + 0.5) / 100)
	end
	-- (a held slider stops the list scrolling under a thumb)
	local list = parent:IsA("ScrollingFrame") and parent or nil
	local function release()
		if dragging then
			dragging = nil
			if list then
				list.ScrollingEnabled = true
			end
			local remote = ReplicatedStorage.Combat.Remotes:FindFirstChild("SetVolume") :: RemoteEvent?
			if remote then
				remote:FireServer(attribute, player:GetAttribute(attribute))
			end
		end
	end
	grab.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = input
			if list then
				list.ScrollingEnabled = false
			end
			set(input.Position.X)
		end
	end)
	local moved = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragging) then
			set(input.Position.X)
		end
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1) then
			release()
		end
	end)
	row.Destroying:Once(function()
		release()
		watch:Disconnect()
		moved:Disconnect()
		ended:Disconnect()
	end)
end

-- The sound panel (2026-12-10 the credits; since 2026-12-17 later the volume sliders above them): a scrolling list over
-- the card, each CC BY sound's title, creator and licence.
local function showSound(card: Instance)
	local old = card:FindFirstChild("Credits")
	if old then
		old:Destroy()
		return
	end
	local list = require(ReplicatedStorage.UI:WaitForChild("SoundCredits")) :: any
	local panel = Instance.new("Frame")
	panel.Name = "Credits"
	panel.Size = UDim2.fromScale(0.92, 0.86)
	panel.Position = UDim2.fromScale(0.5, 0.53)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = Color3.fromRGB(22, 26, 48)
	panel.ZIndex = 50
	panel.Parent = card
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel
	local title = Instance.new("TextButton")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 34)
	title.Text = "SETTINGS  (tap to close)"
	title.TextSize = 16
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = Color3.fromRGB(255, 200, 60)
	title.ZIndex = 51
	title.Parent = panel
	title.Activated:Connect(function()
		panel:Destroy()
	end)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.BackgroundTransparency = 1
	scroll.Position = UDim2.fromOffset(10, 38)
	scroll.Size = UDim2.new(1, -20, 1, -46)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ScrollBarThickness = 6
	scroll.ZIndex = 51
	scroll.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder -- (a new UIListLayout sorts by Name: the sliders sank to the bottom)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = scroll
	-- (no links: Roblox does not allow off-platform links in an experience; each source's page is in Art/Audio/OV/credits.json)
	for i, s in SLIDERS do
		slider(scroll, s[1], s[2], i - 10)
	end
	local lines = { "SOUND CREDITS. Sound effects found through Openverse, mostly from Freesound, trimmed and levelled for the game. These are under Creative Commons Attribution:" }
	for _, c in list do
		table.insert(lines, `"{c.title}" by {c.creator}, {c.license}`)
	end
	table.insert(lines, "Combat sounds: Roblox's licensed Pro Sound Effects library. Every other sound: CC0 or public domain, and our own.")
	for i, text in lines do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, -8, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.TextWrapped = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Text = text
		l.TextSize = 13
		l.Font = if i == 1 then Enum.Font.GothamBold else Enum.Font.Gotham
		l.TextColor3 = Color3.new(1, 1, 1)
		l.ZIndex = 52
		l.LayoutOrder = i
		l.Parent = scroll
	end
end

local function openCard(target: Player)
	-- Exclusive: closes whichever other panel is up, and hides the HUD behind this one.
	Panels.opened("PlayerCard", closeCard)
	closeCard()
	MenuFovBlur.open()

	local card = guiTemplates:WaitForChild("PlayerCard"):Clone()
	card.Parent = gui
	currentCard = card
	-- Entrance: start fully transparent, then fade to the card's own authored transparencies.
	Transitions.set(card, 1)
	Transitions.fade(card, 0)
	Transitions.pop(card, true) -- pop and fade (2026-11-30, picker "Pop and fade")

	local nameLabel = card:WaitForChild("PlayerName") :: TextLabel
	local rankLabel = card:WaitForChild("RankLabel") :: TextLabel
	local thumbnail = card:WaitForChild("Thumbnail") :: ImageLabel
	local statsContainer = card:WaitForChild("StatsContainer")
	local healthValue = statsContainer:WaitForChild("HealthRow"):WaitForChild("Value") :: TextLabel
	local levelRow = statsContainer:WaitForChild("LevelRow")
	-- The rows are label + value over a coloured track now (Figma PlayerCard), so the fills live
	-- inside a Track frame and the figures sit in the row's own Value column.
	local levelValue = levelRow:WaitForChild("Value") :: TextLabel
	local levelFill = levelRow:WaitForChild("Track"):WaitForChild("Fill") :: Frame
	local healthFill = statsContainer:WaitForChild("HealthRow"):WaitForChild("Track"):WaitForChild("Fill") :: Frame
	local closeButton = card:WaitForChild("CloseButton") :: ImageButton
	-- CHALLENGE CREW (crew phase B7, 2026-12-07; Crew.ChallengeService checks range and both crews): others' cards only
	local challenge = card:FindFirstChild("ChallengeButton")
	if challenge and challenge:IsA("GuiButton") then
		challenge.Visible = target ~= Players.LocalPlayer
		Effects.bind(challenge)
		challenge.Activated:Connect(function()
			local remote = ReplicatedStorage.Crew.Remotes:FindFirstChild("Challenge") :: RemoteFunction?
			local ok, reply = false, nil
			if remote then
				ok, reply = pcall(remote.InvokeServer, remote, "send", target.UserId)
			end
			local answer = if ok and typeof(reply) == "table" then reply else { ok = false, message = "Try again in a moment." }
			NotificationController.show(answer.message, "CREW")
			if answer.ok then
				closeCard()
			end
		end)
	end
	-- SOUND on your own card, where CHALLENGE CREW sits on others' (2026-12-10 SOUND CREDITS: the game's sounds come from
	-- Openverse; the CC BY ones are credited here, UI.SoundCredits, generated by Art/Audio/gen_luau.py; since 2026-12-17
	-- later it opens the volume sliders above the credits)
	if challenge and challenge:IsA("GuiButton") and target == Players.LocalPlayer then
		local credits = challenge:Clone()
		credits.Name = "CreditsButton"
		credits.Visible = true
		local label = if credits:IsA("TextButton") then credits else credits:FindFirstChildWhichIsA("TextLabel", true)
		if label then
			(label :: any).Text = "SETTINGS"
		end
		local mirrored = credits:FindFirstChild("KitText", true) -- (the kit draws a button's text in its own label)
		if mirrored and mirrored:IsA("TextLabel") then
			mirrored.Text = "SETTINGS"
		end
		-- GORE on/off beside it (2026-12-17, picker "Setting, on by default"; saved: Persistence.Scripts.GoreSetting):
		-- the row splits in two, 10 px apart
		local row, size = challenge.Position, challenge.Size
		credits.Size = UDim2.new(0.5, (size.X.Offset - 10) / 2, size.Y.Scale, size.Y.Offset)
		local goreButton = credits:Clone()
		goreButton.Name = "GoreButton"
		goreButton.Position = UDim2.new(0.5, row.X.Offset + size.X.Offset / 2 + 5, row.Y.Scale, row.Y.Offset)
		local function goreText()
			local text = if player:GetAttribute("GoreOff") == true then "GORE: OFF" else "GORE: ON"
			if goreButton:IsA("TextButton") then
				goreButton.Text = text
			end
			local kit = goreButton:FindFirstChild("KitText", true)
			if kit and kit:IsA("TextLabel") then
				kit.Text = text
			end
		end
		goreText()
		local watch = player:GetAttributeChangedSignal("GoreOff"):Connect(goreText)
		goreButton.Destroying:Once(function()
			watch:Disconnect()
		end)
		credits.Parent = challenge.Parent
		goreButton.Parent = challenge.Parent
		Effects.bind(credits)
		Effects.bind(goreButton)
		credits.Activated:Connect(function()
			showSound(card)
		end)
		goreButton.Activated:Connect(function()
			local remote = ReplicatedStorage.Combat.Remotes:FindFirstChild("SetGore") :: RemoteEvent?
			if remote then
				remote:FireServer(player:GetAttribute("GoreOff") ~= true)
			end
		end)
	end
	local combatRecord = card:WaitForChild("CombatRecord")
	local criminalsCount = combatRecord:WaitForChild("CriminalsTile"):WaitForChild("Count") :: TextLabel
	local policeCount = combatRecord:WaitForChild("PoliceTile"):WaitForChild("Count") :: TextLabel

	nameLabel.Text = target.DisplayName
	-- Motion + hover/click audio come from the shared module, identical to every other close X in
	-- this place and in Robbery System. Nothing button-specific here on purpose.
	Effects.bindClose(closeButton)
	closeButton.MouseButton1Click:Connect(closeCard)

	local function refreshHealth()
		local character = target.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			healthValue.Text = `{math.floor(humanoid.Health)} / {math.floor(humanoid.MaxHealth)}`
			local fraction = if humanoid.MaxHealth > 0 then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1) else 0
			healthFill.Visible = fraction > 0.001
			healthFill.Size = UDim2.fromScale(fraction, 1)
		else
			healthValue.Text = "\u{2014}" -- mid-respawn: no character to read yet
			healthFill.Visible = false
		end
	end

	local function refreshLevel()
		local level = (target:GetAttribute("Level") :: number?) or 1
		local xp = (target:GetAttribute("XP") :: number?) or 0
		local nextLevelXp = (target:GetAttribute("NextLevelXP") :: number?) or 0

		-- The level itself is on the LevelChip above; this row is the XP bar, so it reads xp / next.
		levelValue.Text = if nextLevelXp > 0 then `{xp} / {nextLevelXp}` else tostring(xp)
		local fraction = if nextLevelXp > 0 then math.clamp(xp / nextLevelXp, 0, 1) else 1
		levelFill.Visible = fraction > 0.001
		levelFill.Size = UDim2.fromScale(fraction, 1)
		-- Criminal rank under the name, in its tier's colour; re-read on every Level change like the rest.
		local rank = LevelingConstants.rankForLevel(level)
		rankLabel.Text = string.upper(rank.title)
		rankLabel.TextColor3 = rank.color
		-- the level on the shield at the avatar's corner (2026-12-01 card rebuild)
		local badge = card:FindFirstChild("LevelBadge")
		local badgeText = badge and badge:FindFirstChild("Level")
		if badgeText and badgeText:IsA("TextLabel") then
			badgeText.Text = tostring(level)
		end
	end

	-- Kill counts are Player attributes written by KillStatsService, so they replicate to every
	-- client the same way Level/XP do -- which is what lets the /view command show another player's
	-- record without a RemoteEvent, exactly like the rest of this card.
	local function refreshCombatRecord()
		criminalsCount.Text = tostring(target:GetAttribute(StatsConstants.CRIMINAL_ATTRIBUTE) or 0)
		policeCount.Text = tostring(target:GetAttribute(StatsConstants.POLICE_ATTRIBUTE) or 0)
	end

	-- Cash pill.
	--
	-- NOTE ON "TOTAL EARNED": leaderstats.Cash is the only cash figure this game keeps. Nothing
	-- anywhere tracks lifetime earnings -- CashService, QuestService and MonetizationService all just
	-- add to this one IntValue, and spending subtracts from it -- so this shows the CURRENT BALANCE.
	-- A true lifetime total would need a second stat incremented at every grant site and persisted.
	local cashRow = statsContainer:FindFirstChild("CashRow")
	local cashValue = cashRow and cashRow:FindFirstChild("Value")

	local function refreshCash()
		if not cashValue then
			return
		end
		local leaderstats = target:FindFirstChild("leaderstats")
		local cash = leaderstats and leaderstats:FindFirstChild("Cash")
		if not cash then
			cashValue.Text = "\u{2014}"
			return
		end
		local text = tostring(math.floor(cash.Value))
		local grouped = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		cashValue.Text = (grouped:gsub("^,", ""))
	end

	refreshHealth()
	refreshLevel()
	refreshCombatRecord()
	refreshCash()

	local connections = {}
	do
		-- leaderstats/Cash may not have replicated yet when a card opens early in the session.
		local leaderstats = target:FindFirstChild("leaderstats")
		local cash = leaderstats and leaderstats:FindFirstChild("Cash")
		if cash then
			table.insert(connections, cash.Changed:Connect(refreshCash))
		elseif leaderstats then
			table.insert(connections, leaderstats.ChildAdded:Connect(function(child)
				if child.Name == "Cash" then
					table.insert(connections, child.Changed:Connect(refreshCash))
					refreshCash()
				end
			end))
		end
	end
	table.insert(connections, target:GetAttributeChangedSignal("Level"):Connect(refreshLevel))
	table.insert(connections, target:GetAttributeChangedSignal("XP"):Connect(refreshLevel))
	table.insert(connections, target:GetAttributeChangedSignal("NextLevelXP"):Connect(refreshLevel))
	table.insert(
		connections,
		target:GetAttributeChangedSignal(StatsConstants.CRIMINAL_ATTRIBUTE):Connect(refreshCombatRecord)
	)
	table.insert(
		connections,
		target:GetAttributeChangedSignal(StatsConstants.POLICE_ATTRIBUTE):Connect(refreshCombatRecord)
	)
	table.insert(
		connections,
		target.CharacterAdded:Connect(function()
			task.wait(0.1)
			refreshHealth()
		end)
	)

	-- Health has no single changed-signal to hook once: the Humanoid instance itself is replaced on
	-- every respawn, and Health changes continuously in combat. Polling while the card is open is
	-- simpler and more robust than chasing every Humanoid instance's Changed signal individually.
	task.spawn(function()
		while card.Parent do
			refreshHealth()
			task.wait(0.5)
		end
	end)

	card.Destroying:Connect(function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end)

	task.spawn(function()
		local ok, image = pcall(
			Players.GetUserThumbnailAsync,
			Players,
			target.UserId,
			-- head and shoulders (2026-12-01: the head shot cut off tall hats and horns at the square's edge), round
			-- inside the gold hexagon frame (AvatarFrame)
			Enum.ThumbnailType.AvatarBust,
			Enum.ThumbnailSize.Size180x180
		)
		if ok and card.Parent then
			thumbnail.Image = image
		end
	end)
end

-- ============================================
-- OWN CARD: top-right button
-- ============================================
local inventoryGui = playerGui:WaitForChild("Custom Inventory")
local cardButton = inventoryGui:WaitForChild("playerCardButton") :: ImageButton
cardButton.MouseButton1Click:Connect(function()
	if currentCard then
		closeCard()
	else
		openCard(player)
	end
end)

-- ============================================
-- OTHER PLAYERS' CARDS: /view <username>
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
local openPlayerCard = ReplicatedStorage:WaitForChild("UI"):WaitForChild("OpenPlayerCard")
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

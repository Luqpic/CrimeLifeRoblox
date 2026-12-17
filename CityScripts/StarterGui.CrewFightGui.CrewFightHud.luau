--!strict
-- The crew-against-crew HUD and the one-time how-to-play card (crew phase B7, 2026-12-07). StarterGui.CrewFightGui,
-- built in Edit from the kit's HUD card and prompt panel:
--   Cards.Turf    the gang turf you stand in: whose it is, what it does, the take bar while your crew takes it
--   Cards.Fight   a crew challenge: the time left, who is still standing on each side; else a feud (2026-12-17 night):
--                 its time left, the knockouts each way, outnumbered
--   Invite        another player's challenge to answer (ACCEPT / DECLINE, a countdown)
--   Hint          the card a player sees once: the quests are gone, this is the game
-- Server side: Crew.TurfService (player attribute Turf, ReplicatedStorage.Crew.Turfs), Crew.ChallengeService
-- (ChallengeInvite, Challenge, ChallengeVs, ChallengeEnds, ChallengeCount; remote Crew.Remotes.Challenge), Crew.CrewServer
-- (ShowHint; remote HintSeen). Results come as CREW notifications (CrewNews).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CrewConfig = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Config"))
local Effects = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Effects"))
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
-- (the invite and the how-to card free the cursor while they show, over an equipped gun: UI.Panels.modal, 2026-12-16)
local Panels = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Panels"))

local player = Players.LocalPlayer
local gui = script.Parent :: ScreenGui
local cards = gui:WaitForChild("Cards")
local turfCard = cards:WaitForChild("Turf") :: GuiObject
local fightCard = cards:WaitForChild("Fight") :: GuiObject
local invite = gui:WaitForChild("Invite") :: GuiObject
local hint = gui:WaitForChild("Hint") :: GuiObject
local remotes = ReplicatedStorage.Crew:WaitForChild("Remotes")
local t, f, i, h = turfCard :: any, fightCard :: any, invite :: any, hint :: any

local function text(label: any, value: string)
	if label.Text ~= value then
		label.Text = value
	end
end

local function turfInfo(id: unknown): Instance?
	local folder = ReplicatedStorage.Crew:FindFirstChild("Turfs")
	return if typeof(id) == "string" and folder then folder:FindFirstChild(id) else nil
end

local function paintTurf()
	local info = turfInfo(player:GetAttribute("Turf"))
	turfCard.Visible = info ~= nil
	if not info then
		return
	end
	local name = tostring(info:GetAttribute("Name"))
	local ownerId = info:GetAttribute("OwnerId") or 0
	local mine = ownerId == player.UserId
	text(t.Title, if mine then `{name} · YOURS` elseif ownerId ~= 0 then `{name} · {string.upper(tostring(info:GetAttribute("OwnerName")))}'S`
		else `{name}' TURF`)
	text(t.Current, if mine then `Pays ${CrewConfig.TURF_CASH} a minute while it is yours.`
		elseif ownerId ~= 0 then "Beat their crew to take it."
		else "Clear the gang with your crew to take it.")
	local taking = info:GetAttribute("TakerId") == player.UserId
	local progress = tonumber(info:GetAttribute("Progress")) or 0
	text(t.Next, if taking then `TAKING IT: {math.floor(progress * 100)} %`
		elseif mine then "A rival crew can take it from you."
		else "Rival crews and players can shoot you here.")
	t.Bar.Visible = taking
	t.Bar.Fill.Size = UDim2.fromScale(progress, 1)
end

local function paintFight()
	local id = player:GetAttribute("Challenge")
	-- a feud (2026-12-17 night, Crew.FeudService: FeudVs, FeudEnds, FeudCount) shows on the same card while no challenge is on
	local feudEnds = tonumber(player:GetAttribute("FeudEnds"))
	local feud = typeof(id) ~= "string" and feudEnds ~= nil and feudEnds > Workspace:GetServerTimeNow()
	fightCard.Visible = typeof(id) == "string" or feud
	if not fightCard.Visible then
		return
	end
	if feud then
		local left = math.max(0, math.ceil((feudEnds :: number) - Workspace:GetServerTimeNow()))
		text(f.Title, "CREW FEUD")
		text(f.Count, string.format("%d:%02d", left // 60, left % 60))
		text(f.Current, "vs " .. string.upper(tostring(player:GetAttribute("FeudVs") or "")))
		local mine, theirs = string.match(tostring(player:GetAttribute("FeudCount") or ""), "^(%d+)|(%d+)$")
		text(f.Next, if player:GetAttribute("CrewOutnumbered") == true then `Outnumbered! Your crew falls back to you. KOs {mine or 0} to {theirs or 0}.`
			else `KOs {mine or 0} to {theirs or 0}. Each hit keeps it going.`)
		return
	end
	text(f.Title, "CREW FIGHT")
	local left = math.max(0, math.floor((tonumber(player:GetAttribute("ChallengeEnds")) or 0) - Workspace:GetServerTimeNow()))
	text(f.Count, string.format("%d:%02d", left // 60, left % 60))
	text(f.Current, "vs " .. string.upper(tostring(player:GetAttribute("ChallengeVs") or "")))
	local mine, theirs = string.match(tostring(player:GetAttribute("ChallengeCount") or ""), "^(%d+)|(%d+)$")
	text(f.Next, `Your crew {mine or "?"}  ·  Theirs {theirs or "?"}. Stay in the ring.`)
end

local inviteFrom: number? = nil
local function paintInvite()
	local raw = player:GetAttribute("ChallengeInvite")
	local from, name, ends = string.match(if typeof(raw) == "string" then raw else "", "^(%d+)|(.*)|([%d%.]+)$")
	local left = if ends then (tonumber(ends) :: number) - Workspace:GetServerTimeNow() else 0
	local show = from ~= nil and left > 0
	if show and not invite.Visible and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = i.Ok
	end
	invite.Visible = show
	if show then
		inviteFrom = tonumber(from)
		text(i.Note, `{name} challenges your crew! Last crew standing wins; the loser pays the winner `
			.. `{math.floor(CrewConfig.CHALLENGE_TAKE * 100)} % of their cash. ({math.ceil(left)})`)
	end
end

local function answer(accept: boolean)
	local from = inviteFrom
	invite.Visible = false
	if not from then
		return
	end
	local ok, reply = pcall(remotes.Challenge.InvokeServer, remotes.Challenge, "answer", from, accept)
	local result = if ok and typeof(reply) == "table" then reply else { ok = false, message = "Try again in a moment." }
	NotificationController.show(result.message, "CREW")
end

for button, accept in { [i.Ok] = true, [i.Cancel] = false } do
	Effects.bind(button)
	button.Activated:Connect(function()
		answer(accept)
	end)
end

Effects.bind(h.Ok)
h.Ok.Activated:Connect(function()
	hint.Visible = false
	Panels.modal("CrewHint", false)
	remotes.HintSeen:FireServer()
end)
local function paintHint()
	hint.Visible = player:GetAttribute("ShowHint") == true
	Panels.modal("CrewHint", hint.Visible)
end
player:GetAttributeChangedSignal("ShowHint"):Connect(paintHint)
paintHint()

while true do
	paintTurf()
	paintFight()
	paintInvite()
	Panels.modal("CrewInvite", invite.Visible)
	task.wait(0.25)
end

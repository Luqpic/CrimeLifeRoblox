--!strict
-- Scrap by hand (2026-12-23): the wrecked car on the drop comes apart in your hands, and the heap beside it never runs out.
-- One part at a time, hugged to the chest; carried to the press it goes in by itself: $50 to the plot's owner, and $50 to
-- the carrier too when that is a friend. Not the robberies' carry (CarryState): a robbery never sees it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clips = require(ReplicatedStorage.Combat.Clips) :: any
local Economy = require(ReplicatedStorage.Tycoon.Economy)
local carryState = require(ReplicatedStorage.SharedSystems.CarryState) :: any
local PlotBuild = require(script.Parent.PlotBuild)
local TycoonService = require(script.Parent.TycoonService)
local Remotes = ReplicatedStorage.Tycoon.Remotes

local ScrapService = {}
ScrapService.GAP = 2 -- s between two parts
ScrapService.REACH = 9 -- studs from the press that count as there
ScrapService.OFF_AT = 0.65 -- s into TycoonRip at which the part comes away
ScrapService.BY_HAND, ScrapService.POWERED = 1.2, 0.6 -- s in the press

local crushedEvent = Instance.new("BindableEvent")
ScrapService.crushed = crushedEvent.Event -- (carrier, owner)

type Carry = { part: BasePart, tracks: { AnimationTrack }, conns: { RBXScriptConnection } }
local carrying: { [Player]: Carry } = {}
local last: { [Player]: number } = {}

function ScrapService.canTear(now: number, lastAt: number, isCarrying: boolean): boolean
	return not isCarrying and now - lastAt >= ScrapService.GAP
end

local function drop(player: Player)
	local carry = carrying[player]
	if carry then
		carrying[player] = nil
		for _, c in carry.conns do
			c:Disconnect()
		end
		for _, track in carry.tracks do
			track:Stop(0.15)
		end
		carry.part:Destroy()
		player:SetAttribute("CarryingScrap", nil)
	end
end

-- `came` hears whether the part really came away (the carrier may fall over while pulling).
local function pickUp(player: Player, source: BasePart, came: ((boolean) -> ())?): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
	local now = os.clock()
	if not (character and humanoid and torso) or humanoid.Health <= 0 or humanoid.SeatPart or carryState:IsCarrying(player)
		or not ScrapService.canTear(now, last[player] or -math.huge, carrying[player] ~= nil) then
		return false
	end
	last[player] = now
	humanoid:UnequipTools()
	local part = source:Clone()
	part:ClearAllChildren()
	part.Name = "CarriedScrap"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, false, true
	-- flat against the chest, its thinnest side to the body, no wider than arms can hold
	local size = part.Size
	local most = math.max(size.X, size.Y, size.Z)
	if most > 3.4 then
		part.Size = size * (3.4 / most)
		size = part.Size
	end
	local turn = if size.X <= size.Z then CFrame.Angles(0, math.rad(90), 0) else CFrame.identity
	local depth = math.min(size.X, size.Z)
	local hug = CFrame.new(0, 0.1, -(torso.Size.Z / 2 + depth / 2 + 0.25)) * turn
	-- torn off, then hugged: the rip plays over the carry and ends in its pose
	local tracks: { AnimationTrack } = {}
	local animator = humanoid:FindFirstChildOfClass("Animator")
	for i, clip in if animator then { "CarryBox", "TycoonRip" } else {} do
		local anim = Instance.new("Animation")
		anim.AnimationId = Clips.ids[clip]
		local ok, track = pcall(animator.LoadAnimation, animator, anim)
		if ok then
			track.Priority = if i == 1 then Enum.AnimationPriority.Action else Enum.AnimationPriority.Action2
			track.Looped = i == 1
			track:Play(0.1)
			table.insert(tracks, track)
		end
	end
	local carry: Carry
	carry = { part = part, tracks = tracks, conns = {
		humanoid.Died:Connect(function() drop(player) end),
		character.AncestryChanged:Connect(function() if not character.Parent then drop(player) end end),
		-- a gun or other loot in hand, or a car: hands full, the part goes
		character.ChildAdded:Connect(function(child) if child:IsA("Tool") then drop(player) end end),
		humanoid.Seated:Connect(function(on) if on then drop(player) end end),
	} }
	carrying[player] = carry
	player:SetAttribute("CarryingScrap", true)
	task.delay(ScrapService.OFF_AT, function()
		local mine = carrying[player] == carry and torso.Parent ~= nil
		if mine then
			part.CFrame = torso.CFrame * hug
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = torso, part, part
			part.Parent = character
		end
		if came then
			came(mine)
		end
	end)
	return true
end

local function promptOn(part: BasePart, text: string, reach: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = text
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = reach
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt:SetAttribute("PromptLabel", true)
	-- CrateFirst (OpeningService): the free crate stands beside the wreck, and one E press must not mean both
	prompt:SetAttribute("HideIfPlayerAttribute", "CarryingScrap,CrateFirst")
	prompt.Parent = part
	return prompt
end

local function anchorAt(parent: Instance, name: string, at: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.new(1, 1, 1)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p.Position = at
	p.Parent = parent
	return p
end

-- The heap: always there. The wreck: only while the opening lasts (OpeningService.strip takes it).
local function dress(plot: Model)
	local heap = PlotBuild.marker(plot, "HeapPoint")
	if heap then
		local prompt = promptOn(anchorAt(plot, "HeapPrompt", heap.Position + Vector3.new(0, 3, 0)), "GRAB SCRAP", 12)
		prompt.Triggered:Connect(function(player)
			local chunks = plot:FindFirstChild("Shell") and plot.Shell:FindFirstChild("ScrapHeap")
			local pieces = {}
			for _, d in if chunks then chunks:GetDescendants() else {} do
				if d:IsA("Part") and d.Size.Magnitude < 7 then
					table.insert(pieces, d)
				end
			end
			if #pieces > 0 then
				pickUp(player, pieces[math.random(#pieces)])
			end
		end)
	end
end

function ScrapService.wreck(plot: Model)
	local source = game:GetService("ServerStorage").TycoonTemplate:FindFirstChild("Wreck")
	if not source or plot:FindFirstChild("Wreck") then
		return
	end
	local wreck = source:Clone() :: Model
	wreck:PivotTo((plot:GetAttribute("Frame") :: CFrame) * wreck:GetPivot())
	wreck.Parent = plot
	-- a prompt on every loose part (the nearest one on screen shows): that door, that wheel comes off. One prompt in the
	-- car's middle was off the screen for somebody standing beside it, and prompts off the screen do not work.
	for _, d in wreck:GetChildren() do
		if d:IsA("BasePart") and d:GetAttribute("Loose") then
			local prompt = promptOn(d, "RIP IT OFF", 12)
			prompt.Triggered:Connect(function(player)
				if d.Parent and prompt.Enabled and pickUp(player, d, function(came)
					if came then
						Remotes.Beat:FireAllClients("rip", plot.Name, d.Position)
						d:Destroy()
					else
						prompt.Enabled = true
					end
				end) then
					prompt.Enabled = false -- (one pair of hands on it)
				end
			end)
		end
	end
end

function ScrapService.stripBare(plot: Model?)
	local wreck = plot and plot:FindFirstChild("Wreck")
	if wreck then
		wreck:Destroy()
	end
end

local function deliver(player: Player, plot: Model)
	local owner = TycoonService.ownerOf(plot)
	local carry = carrying[player]
	if not (owner and carry) then
		return
	end
	local state = TycoonService.state(owner)
	local took = if state and state.owned.PowerPress then ScrapService.POWERED else ScrapService.BY_HAND
	Remotes.Beat:FireAllClients("crush", plot.Name, carry.part.CFrame, carry.part.Size, carry.part.Color, took, player.UserId)
	drop(player)
	task.delay(took, function()
		if owner.Parent then
			TycoonService.pay(owner, Economy.PART_CASH)
		end
		if player ~= owner and player.Parent then
			TycoonService.pay(player, Economy.PART_CASH)
		end
		if player == owner then
			TycoonService.hand(owner)
		end
		crushedEvent:Fire(player, owner)
	end)
end

function ScrapService.start()
	Players.PlayerRemoving:Connect(function(player)
		drop(player)
		last[player] = nil
	end)
	local plots = workspace:FindFirstChild("Tycoons") or Instance.new("Folder")
	plots.Name = "Tycoons"
	plots.Parent = workspace
	plots.ChildAdded:Connect(function(plot)
		task.defer(function() -- (its shell and markers are in by then)
			if plot.Parent and plot:IsA("Model") then
				dress(plot)
			end
		end)
	end)
	for _, plot in plots:GetChildren() do
		dress(plot :: Model)
	end
	task.spawn(function()
		while true do
			task.wait(0.15)
			for player in carrying do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				for _, plot in if root then plots:GetChildren() else {} do
					local press = PlotBuild.marker(plot, "LoadPoint")
					if press and carrying[player].part.Parent and ((press.Position - (root :: BasePart).Position) * Vector3.new(1, 0, 1)).Magnitude <= ScrapService.REACH then
						deliver(player, plot :: Model)
						break
					end
				end
			end
		end
	end)
end

return ScrapService

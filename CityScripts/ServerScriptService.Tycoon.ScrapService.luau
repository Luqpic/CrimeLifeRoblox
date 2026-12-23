--!strict
-- Scrap by hand (2026-12-23): the wrecked car on the drop comes apart in your hands, and the heap beside it never runs out.
-- One part at a time, hugged to the chest; carried to the press it goes in by itself: $50 to the plot's owner, and $50 to
-- the carrier too when that is a friend. Not the robberies' carry (CarryState): a robbery never sees it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clips = require(ReplicatedStorage.Combat.Clips) :: any
local Economy = require(ReplicatedStorage.Tycoon.Economy)
local PlotBuild = require(script.Parent.PlotBuild)
local TycoonService = require(script.Parent.TycoonService)
local Remotes = ReplicatedStorage.Tycoon.Remotes

local ScrapService = {}
ScrapService.GAP = 2 -- s between two parts
ScrapService.REACH = 9 -- studs from the press that count as there
ScrapService.BY_HAND, ScrapService.POWERED = 1.2, 0.6 -- s in the press

local crushedEvent = Instance.new("BindableEvent")
ScrapService.crushed = crushedEvent.Event -- (carrier, owner)

type Carry = { part: BasePart, track: AnimationTrack?, conns: { RBXScriptConnection } }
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
		if carry.track then
			carry.track:Stop(0.15)
		end
		carry.part:Destroy()
		player:SetAttribute("CarryingScrap", nil)
	end
end

local function pickUp(player: Player, source: BasePart)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
	local now = os.clock()
	if not (character and humanoid and torso) or humanoid.Health <= 0 or humanoid.SeatPart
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
	part.CFrame = torso.CFrame * CFrame.new(0, 0.1, -(torso.Size.Z / 2 + depth / 2 + 0.25)) * turn
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = torso, part, part
	part.Parent = character
	local track
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		local anim = Instance.new("Animation")
		anim.AnimationId = Clips.ids.CarryBox
		local ok, t = pcall(animator.LoadAnimation, animator, anim)
		if ok then
			track = t
			track.Priority = Enum.AnimationPriority.Action
			track.Looped = true
			track:Play(0.15)
		end
	end
	carrying[player] = { part = part, track = track, conns = {
		humanoid.Died:Connect(function() drop(player) end),
		character.AncestryChanged:Connect(function() if not character.Parent then drop(player) end end),
	} }
	player:SetAttribute("CarryingScrap", true)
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
	prompt:SetAttribute("HideIfPlayerAttribute", "CarryingScrap")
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
			promptOn(d, "RIP IT OFF", 12).Triggered:Connect(function(player)
				if d.Parent and pickUp(player, d) then
					Remotes.Beat:FireAllClients("rip", plot.Name, d.Position)
					d:Destroy()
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
					if press and ((press.Position - (root :: BasePart).Position) * Vector3.new(1, 0, 1)).Magnitude <= ScrapService.REACH then
						deliver(player, plot :: Model)
						break
					end
				end
			end
		end
	end)
end

return ScrapService

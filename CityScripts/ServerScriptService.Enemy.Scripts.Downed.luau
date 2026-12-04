--!strict
-- Downed (2026-12-05 night, developer: "Add crawl animation for enemies/police/civilians when they are crawling";
-- picker "Crawl away, then get up"): a body shot down to low health drops and crawls slowly away from whoever did it.
--   start(model, from, onUp?)  the Combat.Clips Crawl loop over everything (Action4), the humanoid walking at
--                              CRAWL_SPEED away from `from`; health down to LAST_HEALTH, so any hit finishes it (through
--                              the shot's own damage: kill credit, XP and cash as any kill); police and gangs hold fire
--                              (StunnedUntil, which EnemyAI obeys; it leaves the walk speed of a Downed body alone).
--                              Left alone CRAWL_TIME s it gets up (GetUpFront, face down to standing) and `onUp` runs.
--                              Attribute Downed on the model meanwhile (the stomp finisher, CombatActions; bars).
--   stop(model)                ends it at once (killed, stomped, removed)
-- Police and gangs: a player's hit that leaves one at DOWN_AT of its health or less, once a life (here, from Blaster's
-- Damaged). Civilians: CivilianService's downed mode calls start (it adds the begging).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Clips = require(ReplicatedStorage.Combat.Clips)
local ENEMY_TAG = require(ReplicatedStorage.Enemy.Constants).ENEMY_TAG

local Downed = {}
Downed.DOWN_AT = 0.3
Downed.CRAWL_TIME = 8
Downed.CRAWL_SPEED = 2.6
Downed.LAST_HEALTH = 5
Downed.ATTRIBUTE = "Downed"
local STEP = 0.25

type State = { token: number, crawl: AnimationTrack?, walkSpeed: number }
local states: { [Model]: State } = {}
local tokens: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

function Downed.isDown(model: Instance): boolean
	return model:GetAttribute(Downed.ATTRIBUTE) == true
end

local function finish(model: Model, state: State)
	if states[model] ~= state then
		return
	end
	states[model] = nil
	if state.crawl then
		state.crawl:Stop(0.2)
	end
	model:SetAttribute(Downed.ATTRIBUTE, nil)
end

function Downed.stop(model: Model)
	local state = states[model]
	if state then
		finish(model, state)
	end
end

function Downed.start(model: Model, from: Vector3?, onUp: (() -> ())?): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not (humanoid and root) or humanoid.Health <= 0 or states[model] or model:GetAttribute("IsRagdolled")
		or model:GetAttribute("TakenDown") then
		return false
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	local crawl = animator and Clips.track(animator, "Crawl", {})
	if not crawl then
		return false
	end
	tokens[model] = (tokens[model] or 0) + 1
	local state: State = { token = tokens[model], crawl = crawl, walkSpeed = humanoid.WalkSpeed }
	states[model] = state
	model:SetAttribute(Downed.ATTRIBUTE, true)
	humanoid.Health = math.min(humanoid.Health, Downed.LAST_HEALTH)
	root:SetAttribute("StunnedUntil", math.max(root:GetAttribute("StunnedUntil") or 0, os.clock() + Downed.CRAWL_TIME + 2))
	crawl.Priority = Enum.AnimationPriority.Action4
	crawl.Looped = true
	crawl:Play(0.25)
	local away = if from then Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z) else -root.CFrame.LookVector
	away = if away.Magnitude > 0.1 then away.Unit else -root.CFrame.LookVector
	task.spawn(function()
		local t0 = os.clock()
		while states[model] == state and humanoid.Parent and humanoid.Health > 0 and os.clock() - t0 < Downed.CRAWL_TIME do
			humanoid.WalkSpeed = Downed.CRAWL_SPEED
			humanoid:MoveTo(root.Position + away * 6)
			local moving = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude > 0.8
			crawl:AdjustSpeed(if moving then 1 else 0.35)
			task.wait(STEP)
		end
		if states[model] ~= state then
			return -- stopped meanwhile (killed or stomped)
		end
		if not (humanoid.Parent and humanoid.Health > 0) then
			finish(model, state)
			return
		end
		-- up again: the face-down get-up, standing still for it, then back to what it was doing
		humanoid:MoveTo(root.Position)
		humanoid.WalkSpeed = 0
		local getUp = animator and Clips.track(animator :: Animator, "GetUpFront", {})
		if getUp then
			getUp.Priority = Enum.AnimationPriority.Action4
			getUp.Looped = false
			getUp:Play(0.2)
		end
		if state.crawl then
			state.crawl:Stop(0.2)
		end
		task.wait(if getUp and getUp.Length > 0 then getUp.Length else 1.4)
		if states[model] ~= state then
			return
		end
		finish(model, state)
		if humanoid.Parent and humanoid.Health > 0 then
			humanoid.WalkSpeed = state.walkSpeed
			root:SetAttribute("StunnedUntil", os.clock())
			if onUp then
				onUp()
			end
		end
	end)
	humanoid.Died:Once(function()
		Downed.stop(model)
	end)
	return true
end

-- Police and gangs (ENEMY_TAG): a player's hit that leaves one low goes down, once a life.
local wasDowned: { [Humanoid]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local started = false
function Downed.listen()
	if started then
		return
	end
	started = true
	ServerScriptService.Blaster.Events.Damaged.Event:Connect(function(attacker: unknown, humanoid: unknown)
		if typeof(attacker) ~= "Instance" or not attacker:IsA("Player") or typeof(humanoid) ~= "Instance"
			or not humanoid:IsA("Humanoid") then
			return
		end
		local model = humanoid.Parent
		if not (model and model:IsA("Model")) or not CollectionService:HasTag(model, ENEMY_TAG) or wasDowned[humanoid]
			or humanoid.Health <= 0 or humanoid.Health > humanoid.MaxHealth * Downed.DOWN_AT
			or model:GetAttribute("Wounded") or Players:GetPlayerFromCharacter(model) then
			return
		end
		wasDowned[humanoid] = true
		local theirs = attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		Downed.start(model, if theirs then theirs.Position else nil)
	end)
end

return Downed

--!nocheck
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local AnimationPriorities = require(ReplicatedStorage.Modules.AnimationPriorities)
local CategoryClips = require(ReplicatedStorage.Blaster.CategoryClips)
local DriveBy = require(ReplicatedStorage:WaitForChild("Vehicles"):WaitForChild("DriveBy"))

-- 2026-12-02 (sprint and weapon animations remake): a player's gun whose Category has a row in Blaster.CategoryClips
-- plays those clips instead of its Tool.Animations: Idle = Hold (Action), Aim (Action2, while the local attribute AimSlow
-- is on), SprintArmed (Action2, under Movement's SprintLegs: its weight, time and speed), Shoot = Fire and Reload
-- (Action3, over both). The legs stay Movement's (the clips carry the waist, neck and arms only).
-- A row with RaiseToShoot (the pistol: a low one-handed Hold) also raises into Aim while shooting, for RAISE_HOLD s after
-- the last shot (developer, 2026-12-02: "when you are not shooting, hands down (while holding gun) and only when you aim
-- (hands up)"). A row with FirePump plays it instead of Fire for the guns in its Pump list.
local SPRINT_LEGS = ReplicatedStorage.PlayerMovement.Animations:FindFirstChild("SprintLegs")
local AIM_FADE = 0.15
local RAISE_HOLD = 1.0
local RAISE_FADE = 0.08 -- a first shot from the lowered Hold: the Fire clip fades up instead of snapping

local CharacterAnimationController = {}
CharacterAnimationController.__index = CharacterAnimationController

function CharacterAnimationController.new(blaster: Tool)
	local self = {
		enabled = false,
		loadedAnimations = false,
		blaster = blaster,
		animationTracks = {},
		lastShootAnimation = nil,
		lastShotAt = -math.huge,
		clips = nil, -- the CategoryClips row in use (players only)
		stepConnection = nil,
		legsTrack = nil,
		legsSearchAt = 0,
	}
	setmetatable(self, CharacterAnimationController)

	return self
end

-- At the wheel (2026-12-22) none of these clips play: the driving clip and DriveByClient's arm hold the gun in one hand (a
-- two-handed clip under the arm solvers made the gun and the steering hand flicker).
function CharacterAnimationController:atWheel(): boolean
	local character = self.blaster.Parent
	local seat = DriveBy.seatOf(character and character:FindFirstChildOfClass("Humanoid"))
	return self.clips ~= nil and seat ~= nil and DriveBy.isDriver(seat)
end

-- `animationName` is the variant the viewmodel just picked, so first and third person stay in sync.
-- speed: the clip's playback speed (a crew trait's melee rate, 2026-12-09); 1 when nil.
function CharacterAnimationController:playShootAnimation(animationName: string?, speed: number?)
	if self.clips then -- one Fire clip for the category (the viewmodel's variant names are its own)
		local track = self.animationTracks.Shoot
		local now = os.clock()
		local lowered = self.clips.RaiseToShoot and not self:raised(now)
		self.lastShotAt = now
		if track and not self.driving then
			track:Play(if lowered then RAISE_FADE else 0, 1, speed or 1)
		end
		return
	end
	if animationName then
		local track = self.animationTracks[animationName]
		if track then
			track:Play(0, 1, speed or 1)
		else
			warn("[CharacterAnimationController] No animation named", animationName)
		end
		return
	end

	-- Fallback: pick independently, same rule as ViewModelController. Only reached when no name
	-- was passed in.
	local shootList = {}
	for name, track in self.animationTracks do
		if name:lower():find("shoot") then
			table.insert(shootList, { name = name, track = track })
		end
	end
	if #shootList == 0 then
		return
	end

	local options = shootList
	if #shootList > 1 and self.lastShootAnimation then
		options = {}
		for _, data in shootList do
			if data.name ~= self.lastShootAnimation then
				table.insert(options, data)
			end
		end
	end
	local pick = options[math.random(1, #options)]
	self.lastShootAnimation = pick.name
	pick.track:Play(0)
end

function CharacterAnimationController:playReloadAnimation(reloadTime: number)
	local reload = self.animationTracks.Reload
	if not reload or self.driving then
		return
	end
	local speed = reload.Length / reloadTime
	reload:Play(0.1, 1, speed)
end

function CharacterAnimationController:loadAnimations()
	if self.loadedAnimations then
		return
	end

	self.loadedAnimations = true

	local animationsFolder = self.blaster.Animations
	-- This should only be called when the blaster has been equipped
	local humanoid = self.blaster.Parent:FindFirstChildOfClass("Humanoid")
	assert(humanoid, "Blaster is not equipped")
	local animator = humanoid.Animator

	local animationTracks = {}
	local clips = Players:GetPlayerFromCharacter(self.blaster.Parent) and CategoryClips[self.blaster:GetAttribute("Category")]
	if clips then
		self.clips = clips
		local function load(name: string, id: string, priority: Enum.AnimationPriority, looped: boolean)
			local animation = Instance.new("Animation")
			animation.Name = name
			animation.AnimationId = id
			local track = animator:LoadAnimation(animation)
			track.Priority = priority
			track.Looped = looped
			animationTracks[name] = track
		end
		load("Idle", clips.Hold, AnimationPriorities.CombatAction, true)
		load("Aim", clips.Aim, Enum.AnimationPriority.Action2, true)
		load("SprintArmed", clips.SprintArmed, Enum.AnimationPriority.Action2, true)
		local pump = clips.FirePump and clips.Pump and clips.Pump[self.blaster.Name]
		load("Shoot", if pump then clips.FirePump else clips.Fire, Enum.AnimationPriority.Action3, false)
		load("Reload", clips.Reload, Enum.AnimationPriority.Action3, false)
		self.animationTracks = animationTracks
		return
	end
	for _, animation in animationsFolder:GetChildren() do
		local animationTrack = animator:LoadAnimation(animation)
		animationTrack.Priority = AnimationPriorities.CombatAction
		animationTracks[animation.Name] = animationTrack

		-- Unlike the ViewModelController, we won't tie any sounds to these animations.
		-- Since we're playing these animations from the client and relying on default replication behavior,
		-- any sounds we played here would overlap the view model sounds and wouldn't replicate.
	end

	self.animationTracks = animationTracks
end

-- Movement's SprintLegs track on this Animator, while it plays (Movement plays it under a held tool whenever the sprint
-- blend is above 0 and keeps the one track object): found among the playing tracks (at most five times a second
-- until then), kept after.
function CharacterAnimationController:sprintLegs(animator: Animator): AnimationTrack?
	local track = self.legsTrack
	if track then
		return if track.IsPlaying then track else nil
	end
	local now = os.clock()
	if not SPRINT_LEGS or now < self.legsSearchAt then
		return nil
	end
	self.legsSearchAt = now + 0.2
	for _, t in animator:GetPlayingAnimationTracks() do
		if t.Animation and t.Animation.AnimationId == SPRINT_LEGS.AnimationId then
			self.legsTrack = t
			break
		end
	end
	return self.legsTrack
end

-- Up in Aim: aiming (the local attribute AimSlow), or for a RaiseToShoot row, shot within RAISE_HOLD s.
function CharacterAnimationController:raised(now: number): boolean
	local character = self.blaster.Parent
	if character and (character:GetAttribute("AimSlow") == true or character:GetAttribute("LeanAim") ~= nil) then
		return true -- (LeanAim: out of a car window, Vehicles.DriveBy)
	end
	return self.clips ~= nil and self.clips.RaiseToShoot == true and now - self.lastShotAt < RAISE_HOLD
end

-- Each frame while a category gun is out (own character): Aim in and out with the aim (and the shooting, for a
-- RaiseToShoot row); SprintArmed at the sprint legs' weight, in step with them.
function CharacterAnimationController:step()
	local tracks = self.animationTracks
	local character = self.blaster.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local driving = self:atWheel()
	if driving ~= self.driving then
		self.driving = driving
		if driving then
			for _, track in tracks do
				track:Stop(0.1)
			end
		elseif tracks.Idle then
			tracks.Idle:Play()
		end
	end
	if driving then
		return
	end
	local aiming = self:raised(os.clock())
	local aim = tracks.Aim
	if aim then
		if aiming and not aim.IsPlaying then
			aim:Play(AIM_FADE)
		elseif not aiming and aim.IsPlaying then
			aim:Stop(AIM_FADE)
		end
	end
	local sprint = tracks.SprintArmed
	if not sprint then
		return
	end
	local legs = self:sprintLegs(animator)
	local weight = if legs and not aiming then legs.WeightCurrent else 0
	if weight > 0.02 then
		if not sprint.IsPlaying then
			sprint:Play(0.1)
		end
		sprint:AdjustWeight(weight, 0)
		sprint:AdjustSpeed(legs.Speed)
		local length = sprint.Length
		if length > 0 and legs.Length > 0 then
			local want = (legs.TimePosition / legs.Length) * length
			local off = math.abs(sprint.TimePosition - want)
			if math.min(off, length - off) > 0.04 then
				sprint.TimePosition = want
			end
		end
	elseif sprint.IsPlaying then
		sprint:Stop(0.15)
	end
end

function CharacterAnimationController:enable()
	if self.enabled then
		return
	end
	self.enabled = true

	-- Load animations if they haven't been loaded already
	if not self.loadedAnimations then
		self:loadAnimations()
	end

	self.driving = self:atWheel()
	if self.animationTracks.Idle and not self.driving then
		self.animationTracks.Idle:Play()
	end
	if self.clips and RunService:IsClient() then
		self.stepConnection = RunService.PreRender:Connect(function()
			self:step()
		end)
	end
end

function CharacterAnimationController:disable()
	if not self.enabled then
		return
	end
	self.enabled = false
	if self.stepConnection then
		self.stepConnection:Disconnect()
		self.stepConnection = nil
	end

	for _, animation in self.animationTracks do
		animation:Stop()
	end
end

function CharacterAnimationController:destroy()
	self:disable()
	-- Clear the animationTracks table so we don't keep any references around.
	-- This makes sure the animation tracks get garbage collected correctly and don't cause a memory leak.
	table.clear(self.animationTracks)
	self.legsTrack = nil
end

return CharacterAnimationController

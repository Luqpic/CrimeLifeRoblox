--!strict
-- Crew faces (2026-12-08; developer: "can you use the animated faces from the marketplace, is that possible?"; pickers:
-- a marketplace dynamic head that suits each of the 45, skin matched; blink every few seconds, frown in a fight, grin on
-- the ability, wince when hit, smile in the crate reveal). The head comes from Config.LOOKS (`head`, put on by
-- Crew.CrewService's dress, marked OwnFace so NpcFaces leaves it alone); its FaceControls are posed here, client side
-- only (start(), CrewFacesRunner): the server only says Aware (EnemyAI) and AbilityAt (Crew.CrewAbilities).
-- Civilians wear marketplace heads too since 2026-12-08 evening (developer: "Give civilians animated faces too"; picker
-- "Plus personalities", Civilians.CivilianService), and the robbery workers since 2026-12-08 night (their Edit rigs;
-- developer: "Apply this to the NPC clerks and cashiers and managers too"): anyone with no Faction (not a fighter) blinks,
-- looks scared when robbed or shot at (Scared), smiles through a chat (Act: talk, laugh, wave; Mode talk: talking to
-- you), and rests in a mood of their own from how they talk (CivMood; neutral without one).
-- Police, criminals and the other NPCs since 2026-12-08 late (developer: "I prefer they use the ones under roblox ...
-- Apply it to civilians, cops, criminals and whatnot"): NpcFaces gives them a Roblox dynamic head in Edit (marked
-- OwnFace); a fighter frowns in a fight, winces when hit and looks scared while wounded.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Faces = {}

-- FaceControls values per pose (FACS, 0..1); a pose sets every value any pose uses, 0 where it has none.
Faces.POSES = {
	neutral = {},
	frown = { LeftBrowLowerer = 0.9, RightBrowLowerer = 0.9, LeftLipCornerDown = 0.5, RightLipCornerDown = 0.5, LipPresser = 0.4 },
	grin = { LeftLipCornerPuller = 1, RightLipCornerPuller = 1, LeftCheekRaiser = 0.6, RightCheekRaiser = 0.6, JawDrop = 0.2 },
	-- a hit (2026-12-17, picker "Full pain cycle": a real grimace, teeth showing, was a squint)
	wince = { LeftEyeClosed = 0.9, RightEyeClosed = 0.9, LeftNoseWrinkler = 0.9, RightNoseWrinkler = 0.9,
		LeftLipStretcher = 0.9, RightLipStretcher = 0.9, LeftBrowLowerer = 1, RightBrowLowerer = 1,
		LeftUpperLipRaiser = 0.6, RightUpperLipRaiser = 0.6, JawDrop = 0.3 },
	-- the injury layer (Faces.injury): a big hit or a lost limb, a lasting pain while hurt, terror, the dead face
	scream = { JawDrop = 1, LeftEyeClosed = 0.55, RightEyeClosed = 0.55, LeftBrowLowerer = 0.8, RightBrowLowerer = 0.8,
		LeftLipStretcher = 1, RightLipStretcher = 1, LeftUpperLipRaiser = 0.8, RightUpperLipRaiser = 0.8,
		LeftNoseWrinkler = 0.7, RightNoseWrinkler = 0.7 },
	hurt = { LeftBrowLowerer = 0.6, RightBrowLowerer = 0.6, LeftInnerBrowRaiser = 0.5, RightInnerBrowRaiser = 0.5,
		LeftEyeClosed = 0.35, RightEyeClosed = 0.35, LeftLipStretcher = 0.5, RightLipStretcher = 0.5,
		LeftLipCornerDown = 0.4, RightLipCornerDown = 0.4, JawDrop = 0.15 },
	terror = { LeftInnerBrowRaiser = 1, RightInnerBrowRaiser = 1, LeftOuterBrowRaiser = 0.8, RightOuterBrowRaiser = 0.8,
		LeftEyeUpperLidRaiser = 1, RightEyeUpperLidRaiser = 1, LeftLipStretcher = 1, RightLipStretcher = 1, JawDrop = 0.7,
		LeftLipCornerDown = 0.5, RightLipCornerDown = 0.5 },
	dead = { LeftEyeClosed = 0.7, RightEyeClosed = 0.55, JawDrop = 0.4, LeftLipCornerDown = 0.2, RightLipCornerDown = 0.2 },
	smile = { LeftLipCornerPuller = 0.7, RightLipCornerPuller = 0.7, LeftCheekRaiser = 0.4, RightCheekRaiser = 0.4 },
	scared = { LeftInnerBrowRaiser = 1, RightInnerBrowRaiser = 1, LeftOuterBrowRaiser = 0.6, RightOuterBrowRaiser = 0.6,
		LeftEyeUpperLidRaiser = 0.8, RightEyeUpperLidRaiser = 0.8, LeftLipStretcher = 0.6, RightLipStretcher = 0.6, JawDrop = 0.3 },
	grumpy = { LeftBrowLowerer = 0.5, RightBrowLowerer = 0.5, LeftLipCornerDown = 0.4, RightLipCornerDown = 0.4,
		ChinRaiser = 0.4 },
	cheerful = { LeftLipCornerPuller = 0.4, RightLipCornerPuller = 0.4, LeftCheekRaiser = 0.2, RightCheekRaiser = 0.2 },
	tired = { LeftEyeClosed = 0.45, RightEyeClosed = 0.45, LeftInnerBrowRaiser = 0.3, RightInnerBrowRaiser = 0.3 },
} :: { [string]: { [string]: number } }
Faces.BLINK = { every = { 2, 5 }, hold = 0.12 } -- a blink every 2 to 5 s, eyes shut for 0.12 s
Faces.WINCE = 0.5 -- s after a hit
Faces.SCREAM = 0.9 -- s after a big hit (BIG_HIT of its health or more in one go) or a lost limb (x 1.6)
Faces.BIG_HIT = 0.2
Faces.HURT_AT = 0.3 -- a limb's hurt (Enemy.Scripts.Injuries' Hurt<Limb>) that shows a lasting pain
Faces.GRIN = 1.5 -- s after an ability
-- a civilian's resting face, by how it talks (Civilians.CivilianService.MOODS)
Faces.REST = { friendly = "cheerful", chatty = "cheerful", grumpy = "grumpy", shy = "tired" } :: { [string]: string }
Faces.SMILE_ACTS = { talk = true, laugh = true, wave = true } :: { [string]: boolean }
Faces.RANGE = 80 -- studs from the camera; farther faces are too small to read and stay as they are
Faces.HZ = 15

local USED: { string } = {}
do
	local seen = {}
	for _, pose in Faces.POSES do
		for prop in pose do
			if not seen[prop] then
				seen[prop] = true
				table.insert(USED, prop)
			end
		end
	end
	for _, prop in { "LeftEyeClosed", "RightEyeClosed" } do
		if not seen[prop] then
			table.insert(USED, prop)
		end
	end
end

-- The pose for a member's state: a hit beats an ability, an ability beats a fight; wounded (dazed, Finishers) looks
-- scared.
function Faces.mood(now: number, winceUntil: number, grinUntil: number, aware: boolean, wounded: boolean?): string
	if now < winceUntil then
		return "wince"
	elseif wounded then
		return "scared"
	elseif now < grinUntil then
		return "grin"
	elseif aware then
		return "frown"
	end
	return "neutral"
end

-- A civilian's pose: a hit beats a fright, a fright beats a chat, a chat beats its resting mood.
function Faces.civilian(now: number, winceUntil: number, model: Instance): string
	if now < winceUntil then
		return "wince"
	elseif model:GetAttribute("Scared") == true then
		return "scared"
	elseif Faces.SMILE_ACTS[model:GetAttribute("Act") :: any] or model:GetAttribute("Mode") == "talk" then
		return "smile"
	end
	return Faces.REST[model:GetAttribute("CivMood") :: any] or "neutral"
end

-- The injury layer over both moods (2026-12-17, picker "Full pain cycle"): nil leaves the mood's own face (its
-- wince included). Dead, then a big hit's scream, then the hit's wince, then terror (a limb lost, maimed, running
-- disarmed, being finished), then a lasting pain (under half health, down, or a hurt limb).
local HURT_LIMBS = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }
function Faces.injury(now: number, screamUntil: number, winceUntil: number, model: Instance, health: number,
	maxHealth: number): string?
	if health <= 0 then
		return "dead"
	elseif now < screamUntil then
		return "scream"
	elseif now < winceUntil then
		return nil
	elseif model:GetAttribute("LimbLost") or model:GetAttribute("Maimed") or model:GetAttribute("Fleeing")
		or model:GetAttribute("TakenDown") then
		return "terror"
	elseif health < maxHealth * 0.5 or model:GetAttribute("Downed") then
		return "hurt"
	end
	for _, limb in HURT_LIMBS do
		local hurt = model:GetAttribute("Hurt" .. limb)
		if typeof(hurt) == "number" and hurt >= Faces.HURT_AT then
			return "hurt"
		end
	end
	return nil
end

function Faces.controls(model: Instance): FaceControls?
	local head = model:FindFirstChild("Head")
	return if head and head:GetAttribute("OwnFace") then head:FindFirstChildOfClass("FaceControls") else nil
end

-- Puts pose `name` on `model`'s face, eyes shut when `blink`. False when it has no crew face.
function Faces.pose(model: Instance, name: string, blink: boolean?): boolean
	local controls = Faces.controls(model)
	local pose = Faces.POSES[name]
	if not (controls and pose) then
		return false
	end
	for _, prop in USED do
		local value = pose[prop] or 0
		if blink and (prop == "LeftEyeClosed" or prop == "RightEyeClosed") then
			value = 1
		end
		(controls :: any)[prop] = value
	end
	return true
end

type State = { nextBlink: number, blinkUntil: number, winceUntil: number, grinUntil: number, shown: string,
	screamUntil: number, humanoid: Humanoid? }

-- Client: every crew face in the Workspace near the camera follows its member.
function Faces.start()
	if not RunService:IsClient() then
		return
	end
	local rng = Random.new()
	local tracked: { [Model]: State } = {}
	local function track(controls: Instance)
		local head = controls.Parent
		local model = head and head.Parent
		if not (model and model:IsA("Model") and head:GetAttribute("OwnFace")) or tracked[model] then
			return
		end
		if Players:GetPlayerFromCharacter(model) then
			return
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local state: State = { nextBlink = os.clock() + rng:NextNumber(0, 3), blinkUntil = 0, winceUntil = 0, grinUntil = 0, shown = "",
			screamUntil = 0, humanoid = humanoid }
		tracked[model] = state
		if humanoid then
			local last = humanoid.Health
			humanoid.HealthChanged:Connect(function(health)
				if health < last - 0.5 then
					state.winceUntil = os.clock() + Faces.WINCE
					if last - health >= humanoid.MaxHealth * Faces.BIG_HIT then
						state.screamUntil = os.clock() + Faces.SCREAM
					end
				end
				last = health
			end)
		end
		model:GetAttributeChangedSignal("LimbLost"):Connect(function()
			state.screamUntil = os.clock() + Faces.SCREAM * 1.6
		end)
		model:GetAttributeChangedSignal("AbilityAt"):Connect(function()
			state.grinUntil = os.clock() + Faces.GRIN
		end)
	end
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("FaceControls") then
			task.defer(track, d)
		end
	end)
	for _, d in Workspace:GetDescendants() do
		if d:IsA("FaceControls") then
			track(d)
		end
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 1 / Faces.HZ then
			return
		end
		acc = 0
		local camera = Workspace.CurrentCamera
		local eye = camera and camera.CFrame.Position
		local now = os.clock()
		for model, state in tracked do
			local head = model.Parent and model:FindFirstChild("Head")
			if not (head and head:IsA("BasePart")) then
				tracked[model] = nil
				continue
			end
			if eye and (head.Position - eye).Magnitude > Faces.RANGE then
				continue
			end
			if now >= state.nextBlink then
				state.blinkUntil = now + Faces.BLINK.hold
				state.nextBlink = now + rng:NextNumber(Faces.BLINK.every[1], Faces.BLINK.every[2])
			end
			local hum = state.humanoid
			local injury = if hum then Faces.injury(now, state.screamUntil, state.winceUntil, model, hum.Health, hum.MaxHealth)
				else nil
			local blink = now < state.blinkUntil and injury ~= "dead" and injury ~= "scream"
			local mood = if injury then injury
				elseif model:GetAttribute("Faction") == nil then Faces.civilian(now, state.winceUntil, model)
				else Faces.mood(now, state.winceUntil, state.grinUntil, model:GetAttribute("Aware") == true,
					model:GetAttribute("Wounded") == true)
			local shown = mood .. (if blink then "*" else "")
			if shown ~= state.shown then
				state.shown = shown
				Faces.pose(model, mood, blink)
			end
		end
	end)
end

return Faces

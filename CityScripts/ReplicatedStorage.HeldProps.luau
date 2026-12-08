--!strict
-- Hand props (2026-12-08, developer: "Add props to animation such as cash to robbing registers, id cards to atms"; picker
-- groups Robbing, Police, Crew idles). The models are this module's children, built from parts (cartoon: SmoothPlastic,
-- no outlines); each model's pivot is its hold point. attach puts one in a character's hand. The server attaches them,
-- so everyone sees them: the crew's idles (Crew.Config.holdProp), police (Enemy.Scripts.EnemyAI), and players while a
-- robbery clip plays (StarterPlayerScripts.InteractionAnimations asks through Request, ServerScriptService.HeldPropsServer).
local Clips = require(script.Parent:WaitForChild("Combat"):WaitForChild("Clips"))

local HeldProps = {}

-- Each prop's default hand and grip (hand to the prop's pivot). Redone 2026-12-08 (developer: "the items carried in hands,
-- it's not placed properly at the right orientation of the hand"): each grip is built in the body's frame at the clip's
-- hold frame (Cash flat along the fingers on CrimeRegisterLoop; IdCard flat, out of the fingers into the slot on
-- CrimeATMHack; C4 level under the kneeling hand on RepairLoop; Phone and Notepad between both hands, screen to the face,
-- on DeviceBrowse (the UGC texting idle); Radio above the fist, grille to the mouth, on PoliceBrain.RADIO_ANIMATION;
-- Flashlight in the fist, lens forward, on the patrol look round), then read back in hand space and checked on camera.
-- Blocky hands are a stud wide: a prop sits out of the fingers or above the fist, never inside it.
HeldProps.GRIPS = {
	Cash = { part = "RightHand", grip = CFrame.new(0, -0.5, 0) * CFrame.fromEulerAnglesXYZ(1.5708, 0, -2.3131) },
	IdCard = { part = "RightHand", grip = CFrame.new(0, -0.4, 0) * CFrame.fromEulerAnglesXYZ(1.5708, 0, 2.7941) },
	C4 = { part = "RightHand", grip = CFrame.new(0, -0.38, 0) * CFrame.fromEulerAnglesXYZ(-2.9439, 1.1087, -3.0661) },
	Phone = { part = "RightHand", grip = CFrame.new(-0.161, -0.305, -0.043) * CFrame.fromEulerAnglesXYZ(-0.3728, 0.6248, -1.5516) },
	Notepad = { part = "RightHand", grip = CFrame.new(-0.161, -0.305, -0.043) * CFrame.fromEulerAnglesXYZ(-0.3728, 0.6248, -1.5516) },
	Radio = { part = "RightHand", grip = CFrame.new(-0.201, -0.012, 0.42) * CFrame.fromEulerAnglesXYZ(-1.1908, 0.4754, 2.9565) },
	Flashlight = { part = "LeftHand", grip = CFrame.new(-0.003, -0.238, -0.119) * CFrame.fromEulerAnglesXYZ(-0.1493, 0.0265, 0.2807) },
} :: { [string]: { part: string, grip: CFrame } }

local TAG = "HeldProp" -- on each attached prop: its name

-- A copy of prop `name` in `model`'s hand (`part` and `grip` default to GRIPS), every part welded to its main part,
-- massless and touching nothing; `joint`: a Motor6D named after the prop that a clip keys (the coin's flight) instead of
-- a Weld. Nil when the prop, the hand or a grip is missing.
function HeldProps.attach(model: Model, name: string, part: string?, grip: CFrame?, joint: boolean?): Model?
	local spec = HeldProps.GRIPS[name]
	local handName = part or (spec and spec.part)
	local offset = grip or (spec and spec.grip)
	local template = script:FindFirstChild(name)
	local hand = handName and model:FindFirstChild(handName)
	if not (template and template:IsA("Model") and template.PrimaryPart and hand and hand:IsA("BasePart") and offset) then
		return nil
	end
	local prop = template:Clone()
	local main = prop.PrimaryPart :: BasePart
	for _, p in prop:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.Massless = true
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			if p ~= main then -- (the crew's first props had none: all but the main part fell away)
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = main, p
				weld.Parent = p
			end
		end
	end
	prop:PivotTo(hand.CFrame * offset)
	local held = Instance.new(if joint then "Motor6D" else "Weld") :: JointInstance
	held.Name = name
	held.Part0, held.Part1 = hand, main
	held.C0 = offset * prop:GetPivot():ToObjectSpace(main.CFrame)
	held.Parent = main -- (goes with the prop)
	prop:SetAttribute(TAG, name)
	prop.Parent = model
	return prop
end

-- Every prop attach put on `model`, gone.
function HeldProps.clear(model: Model)
	for _, child in model:GetChildren() do
		if child:GetAttribute(TAG) then
			child:Destroy()
		end
	end
end

-- Server: prop `name` in `player`'s hand for `seconds` while clip `use` (Combat.Clips) plays once (a safe's cash scooped
-- into the pockets). Ends early if the character goes.
function HeldProps.flash(player: Player, name: string, use: string, seconds: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not (character and animator) then
		return
	end
	HeldProps.clear(character)
	local prop = HeldProps.attach(character, name)
	local track = Clips.track(animator, use, {})
	if track then
		track.Looped = false
		track:Play(0.15)
	end
	task.delay(seconds, function()
		if track then
			track:Stop(0.25)
		end
		if prop then
			prop:Destroy()
		end
	end)
end

return HeldProps
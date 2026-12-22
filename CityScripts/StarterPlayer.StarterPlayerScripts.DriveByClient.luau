--!strict
-- Shooting out of a car on this screen (2026-12-22; the rules and the pose: ReplicatedStorage.Vehicles.DriveBy, the
-- checks: ServerScriptService.Vehicles.DriveByServer).
--   Everyone out of a window (tag CarGun: players, crew, police gunners) is drawn here: a rider's seat weld eased between
--   the seat and the window, the waist and neck turned onto the aim; the driver's gun arm out over the sill (an IKControl,
--   the body still: see DriveBy.rootAt).
--   Yours too, from your camera at once. You come out while you aim (AimSlow) or fire, for DriveBy.HOLD s after the last
--   shot, and duck back in to reload.
--   Third or first person (V, as on foot; developer 2026-12-22: "you have to consider first person view"): the camera
--   follows you, not the seat, while the gun is out; in first person the eye is on your real head, slouched in the cabin,
--   and out of the window while you shoot.
--   Pad: R2 is the throttle, so at the wheel L1 fires.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Vehicles = ReplicatedStorage:WaitForChild("Vehicles")
local DriveBy = require(Vehicles:WaitForChild("DriveBy")) :: any
local Catalog = require(Vehicles:WaitForChild("Catalog"))
local ShoulderCamera = require(ReplicatedStorage:WaitForChild("Blaster"):WaitForChild("Scripts"):WaitForChild("ShoulderCamera")) :: any
local CameraAuthority = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CameraAuthority")) :: any
local muzzleFx = require(ReplicatedStorage.Blaster:WaitForChild("Utility"):WaitForChild("muzzleFx"))
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController")) :: any
local remote = Vehicles:WaitForChild("Remotes"):WaitForChild("DriveBy") :: RemoteEvent

local player = Players.LocalPlayer
local SEND_EVERY, SEND_STEP = 0.1, math.rad(3)
local TURN_SPEED = 14 -- the body's ease onto the aim, per second

type Body = {
	humanoid: Humanoid, seat: BasePart, weld: Weld, rest: CFrame, blend: number, aim: Vector2,
	waist: any, neck: any, ik: IKControl?, target: Attachment?, elbow: Attachment?,
}
local bodies: { [Model]: Body } = {}

local function drop(character: Model)
	local b = bodies[character]
	if not b then
		return
	end
	bodies[character] = nil
	if b.ik then
		b.ik:Destroy()
	end
	if b.target then
		b.target:Destroy()
	end
	if b.elbow then
		b.elbow:Destroy()
	end
	if DriveBy.isDriver(b.seat) then
		return
	end
	if b.weld.Parent and b.humanoid.SeatPart == b.seat then
		b.weld.C0 = b.rest
	end
	ShoulderCamera.tilt(b.waist, b.neck, 0, 0)
end

local function take(character: Model): Body?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = DriveBy.seatOf(humanoid)
	local weld = seat and seat:FindFirstChild("SeatWeld")
	local rest = seat and seat:GetAttribute("RestC0")
	if not (humanoid and seat and weld and weld:IsA("Weld") and typeof(rest) == "CFrame") then
		return nil
	end
	local b: Body = {
		humanoid = humanoid, seat = seat, weld = weld, rest = rest, blend = 0,
		aim = Vector2.new(-DriveBy.sideOf(seat) * math.pi / 2, 0),
		waist = ShoulderCamera.joint(character, "UpperTorso", "Waist"),
		neck = ShoulderCamera.joint(character, "Head", "Neck"),
	}
	bodies[character] = b
	return b
end

-- The driver's left arm: the hand to its place over the sill, the barrel on the aim, by `out` (the solver's weight; at 0
-- the hand is where the driving clip has it, on the wheel).
local shotAt = 0
local function arm(character: Model, b: Body, out: number)
	local hand = character:FindFirstChild("LeftHand") :: BasePart?
	local tool = character:FindFirstChildOfClass("Tool")
	local muzzle = tool and tool:FindFirstChild("MuzzleAttachment", true)
	local chassis = b.seat.Parent and b.seat.Parent:FindFirstChild("Chassis") :: BasePart?
	local upper = character:FindFirstChild("LeftUpperArm") :: BasePart?
	if not (hand and tool and chassis and upper) or b.humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	if not b.ik then
		local target = Instance.new("Attachment")
		target.Name = "DriveByHand"
		target.Parent = chassis
		local ik = Instance.new("IKControl")
		ik.Name = "DriveByArm"
		ik.Type = Enum.IKControlType.Transform
		ik.ChainRoot, ik.EndEffector, ik.Target = upper, hand, target
		local elbow = Instance.new("Attachment") -- (the elbow hangs down)
		elbow.Name = "DriveByElbow"
		elbow.WorldPosition = Vector3.zero
		elbow.Parent = target.Parent
		elbow.WorldPosition = b.seat.CFrame * Vector3.new(DriveBy.sideOf(b.seat) * 2, 0.4, 0)
		ik.Pole = elbow
		b.elbow = elbow
		ik.SmoothTime = 0.03
		ik.Priority = 2
		ik.Parent = b.humanoid
		b.ik, b.target = ik, target
	end
	-- where the barrel points in the hand (the grip holds it still there): that way onto the aim, the hand's back up
	local barrel = Vector3.new(0, -1, 0)
	if muzzle and muzzle:IsA("Attachment") then
		barrel = hand.CFrame:VectorToObjectSpace(muzzleFx.aimed(muzzle).WorldCFrame.LookVector)
	end
	local held = CFrame.lookAt(Vector3.zero, barrel, if math.abs(barrel.Z) > 0.9 then Vector3.yAxis else -Vector3.zAxis)
	local look = DriveBy.direction(b.seat, b.aim)
	local kick = if character == player.Character then 0.16 * math.exp(-(os.clock() - shotAt) * 16) else 0 -- (your shots)
	local at = b.seat.CFrame * DriveBy.driverHand(b.seat, b.aim) - look * kick;
	(b.target :: Attachment).WorldCFrame = CFrame.lookAt(at, at + look, b.seat.CFrame.UpVector) * CFrame.Angles(kick, 0, 0) * held:Inverse();
	(b.ik :: IKControl).Weight = out
end

---------------------------------------------------------------------------------------------- your own
local holdUntil, wantOut, sentAt = 0, false, 0
local sentAim: Vector2? = nil
local legs: AnimationTrack? = nil
local legsOf: Humanoid? = nil

local function own(): (Model?, Humanoid?, BasePart?, Tool?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = DriveBy.seatOf(humanoid)
	local tool = character and character:FindFirstChildOfClass("Tool")
	if character and humanoid and seat and tool and humanoid.Health > 0 and character:GetAttribute("CarGun") == true then
		return character, humanoid, seat, tool
	end
	return nil, nil, nil, nil
end

local function cameraAim(seat: BasePart): Vector2
	return DriveBy.aimOf(seat, workspace.CurrentCamera.CFrame.LookVector)
end

local function legsClip(humanoid: Humanoid, on: boolean)
	if legsOf ~= humanoid then
		legs, legsOf = nil, humanoid
	end
	if on and not legs then
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator then
			local anim = Instance.new("Animation")
			anim.AnimationId = Catalog.SEAT_CLIPS.LeanOut
			local track = animator:LoadAnimation(anim)
			track.Priority, track.Looped = Enum.AnimationPriority.Action2, true
			legs = track
		end
	end
	if legs then
		if on and not legs.IsPlaying then
			legs:Play(0.2)
		elseif not on and legs.IsPlaying then
			legs:Stop(0.2)
		end
	end
end

-- Out while you aim or fire, in to reload; the server told as it changes and as the aim moves.
local function stepOwn()
	local character, humanoid, seat, tool = own()
	if not (character and humanoid and seat and tool) then
		if wantOut then
			wantOut, sentAim = false, nil
			if legsOf then
				legsClip(legsOf, false)
			end
		end
		return
	end
	local key = DriveBy.key(seat)
	local now = os.clock()
	local trying = key ~= nil and tool:GetAttribute("_reloading") ~= true
		and (character:GetAttribute("AimSlow") == true or now < holdUntil)
	wantOut = trying and (seat.Parent :: Instance):GetAttribute(key :: string) == true
	if trying and not wantOut and now - sentAt >= SEND_EVERY then -- (a whole window: the server smashes it)
		sentAt = now
		remote:FireServer(DriveBy.clampAim(seat, cameraAim(seat)))
	end
	if not DriveBy.isDriver(seat) then
		legsClip(humanoid, wantOut)
	end
	if wantOut then
		local aim = DriveBy.clampAim(seat, cameraAim(seat))
		if not sentAim or (now - sentAt >= SEND_EVERY and (aim - sentAim).Magnitude > SEND_STEP) then
			sentAim, sentAt = aim, now
			remote:FireServer(aim)
		end
	elseif sentAim then
		sentAim = nil
		remote:FireServer(false)
	end
end

DriveBy.ready = function(): boolean
	local character, _, seat = own()
	local b = character and bodies[character]
	return b ~= nil and seat ~= nil and wantOut and b.blend >= 0.92 and DriveBy.inArc(seat, cameraAim(seat))
end
DriveBy.shot = function()
	shotAt = os.clock()
	holdUntil = math.max(holdUntil, shotAt + DriveBy.HOLD)
end
local toldAt = 0
DriveBy.raise = function(): boolean
	local start = os.clock()
	while os.clock() - start < 1.8 do
		local character, _, seat, tool = own()
		if not (character and seat and tool) or tool:GetAttribute("_reloading") == true then
			return false
		end
		holdUntil = math.max(holdUntil, os.clock() + 0.3)
		if DriveBy.ready() then
			return true
		end
		local b = bodies[character]
		if b and b.blend >= 0.92 then -- (out, but the aim is behind the car's far side)
			if os.clock() - toldAt > 4 then
				toldAt = os.clock()
				NotificationController.show("Turn toward your window to shoot.", "CAR")
			end
			return false
		end
		task.wait()
	end
	return false
end

-- The camera while your gun is out in a car: on you (the wheel's seat takes it as you sit down) and, for first person,
-- the eye on your head; out of the window with the driver's arm. Handed back when the gun goes away.
local EYE = Vector3.new(0, 1.5, 0) -- where the engine puts a first-person eye over the root
local viewing: BasePart? = nil
local eyeAt = Vector3.zero -- (root space, from EYE)
local function stepView(dt: number)
	local character, humanoid, seat = own()
	local camera = workspace.CurrentCamera
	local head, root = character and character:FindFirstChild("Head"), humanoid and humanoid.RootPart
	if not (character and humanoid and seat and root and head and head:IsA("BasePart")) then
		if viewing then
			CameraAuthority.CameraOffset:Clear("Car")
			local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if h and h.SeatPart == viewing and viewing:IsA("VehicleSeat") and camera.CameraSubject == h then
				camera.CameraSubject = viewing
			end
			viewing = nil
		end
		return
	end
	if camera.CameraSubject ~= humanoid and camera.CameraType == Enum.CameraType.Custom then
		camera.CameraSubject = humanoid
	end
	local b = bodies[character]
	local eye = head.Position
	if DriveBy.isDriver(seat) and b then
		eye = eye:Lerp(seat.CFrame * DriveBy.driverEye(seat), b.blend * b.blend * (3 - 2 * b.blend))
	end
	local want = root.CFrame:PointToObjectSpace(eye) - EYE
	eyeAt = if viewing == seat then eyeAt:Lerp(want, 1 - math.exp(-18 * dt)) else want
	viewing = seat
	CameraAuthority.CameraOffset:Set("Car", eyeAt)
end

---------------------------------------------------------------------------------------------- every body, each frame
-- before the shoulder camera (Camera - 1), which reads the root this moves
RunService:BindToRenderStep("DriveByBodies", Enum.RenderPriority.Camera.Value - 2, function(dt: number)
	stepOwn()
	for _, character in CollectionService:GetTagged(DriveBy.TAG) do
		if character:IsA("Model") and not bodies[character] then
			take(character)
		end
	end
	for character, b in bodies do
		local mine = character == player.Character
		if not character.Parent or not b.weld.Parent or b.humanoid.SeatPart ~= b.seat then
			drop(character)
			continue
		end
		local given = character:GetAttribute("LeanAim")
		local out = if mine then wantOut else typeof(given) == "Vector2"
		b.blend = math.clamp(b.blend + (if out then dt else -dt) / DriveBy.LEAN_TIME, 0, 1)
		if b.blend == 0 and not CollectionService:HasTag(character, DriveBy.TAG) then
			drop(character)
			continue
		end
		if out then
			local goal = if mine then DriveBy.clampAim(b.seat, cameraAim(b.seat)) else given :: Vector2
			local k = 1 - math.exp(-TURN_SPEED * dt)
			local turn = (goal.X - b.aim.X + math.pi) % (2 * math.pi) - math.pi
			b.aim = DriveBy.clampAim(b.seat, Vector2.new(b.aim.X + turn * k, b.aim.Y + (goal.Y - b.aim.Y) * k))
		end
		local e = b.blend * b.blend * (3 - 2 * b.blend)
		if DriveBy.isDriver(b.seat) then
			if character:FindFirstChildOfClass("Tool") then
				arm(character, b, e)
			end
			continue
		end
		local from, to = b.rest * b.weld.C1:Inverse(), DriveBy.rootAt(b.seat, b.aim)
		-- sideways first, then up: through the window, not through the roof's edge
		local p = from.Position:Lerp(to.Position, e)
		p = Vector3.new(p.X, from.Position.Y + (to.Position.Y - from.Position.Y) * e * e, p.Z)
		b.weld.C0 = CFrame.new(p) * from.Rotation:Lerp(to.Rotation, e) * b.weld.C1
		-- the waist and neck: what is left of the aim from where the root now faces
		local root = b.humanoid.RootPart
		if root then
			local d = root.CFrame:VectorToObjectSpace(DriveBy.direction(b.seat, b.aim))
			local yaw = math.clamp(math.atan2(-d.X, -d.Z), -1.2, 1.2)
			ShoulderCamera.tilt(b.waist, b.neck, math.asin(math.clamp(d.Y, -1, 1)) * 1.25 * e, -yaw * e, 0)
		end
	end
	stepView(dt)
end)

---------------------------------------------------------------------------------------------- notices, pad, the hint
remote.OnClientEvent:Connect(function(text: unknown, title: unknown)
	if type(text) == "string" then
		NotificationController.show(text, if type(title) == "string" then title else "CAR")
	end
end)

-- At the wheel on a pad R2 drives, and a Tool fires on it: the Tool's own trigger off, L1 fires.
local function padDriver(): Tool?
	local _, _, seat, tool = own()
	return if seat and tool and DriveBy.isDriver(seat) and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then tool else nil
end
local manual: Tool? = nil
RunService.Heartbeat:Connect(function()
	local tool = padDriver()
	if tool ~= manual then
		if manual and manual.Parent then
			manual.ManualActivationOnly = false
		end
		manual = tool
		if tool then
			tool.ManualActivationOnly = true
		end
	end
end)
local pressed: Tool? = nil
UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonL1 then
		local tool = padDriver()
		if tool then
			pressed = tool
			tool:Activate()
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.ButtonL1 and pressed then
		pressed:Deactivate()
		pressed = nil
	end
end)

-- Once a session, the first time you sit in a car with a gun you could use there.
local told = false
local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		local seat = DriveBy.seatOf(humanoid)
		local backpack = player:FindFirstChildOfClass("Backpack")
		if told or not seat or not backpack then
			return
		end
		for _, tool in backpack:GetChildren() do
			if tool:IsA("Tool") and DriveBy.isGun(tool) and DriveBy.mayUse(tool, seat) then
				told = true
				task.delay(2, function()
					if humanoid.SeatPart == seat then
						NotificationController.show(if DriveBy.isDriver(seat) then "Pull a pistol to shoot out of the window."
							else "Pull a gun to shoot out of the window.", "CAR")
					end
				end)
				return
			end
		end
	end)
end
player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end

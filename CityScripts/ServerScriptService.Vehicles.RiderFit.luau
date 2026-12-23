--!strict
-- RiderFit (2026-12-22, developer: "when players or crew sit at every vehicle, do their heads petrude out? It's very
-- offputting and I need you to find a creative way to solve this"; picker "Cabin fit"): whoever sits in a car (a player,
-- crew, police, a traffic driver) is made to fit under its roof, by the seat's baked HeadRoom (Art/Cars/bake_headroom.luau):
--   1. they slouch back, low-rider style (Catalog.SEAT_CLIPS.SeatSlouch at the weight this roof needs)
--   2. a hat, hair or mask that would still touch comes off until they get out (hidden, nothing destroyed)
--   3. only what is left over shrinks them, never below MIN_SCALE
-- and they sit in from the door (CarEntry.inward): the arms stood out through it. A broad crew member (Big Pain, The Puffin) sits
-- at normal width for the same reason (2026-12-24). The seated root (seat space) is the
-- seat's attribute RestC0 while someone sits there, for Vehicles.DriveBy.
-- All of it goes back when they leave the seat. One hook on each seat's Occupant, so no way of seating anyone can miss it.
--   RiderFit.watch(car)            hook a car's seats (VehicleService, for every PlayerCar / NpcCar)
--   RiderFit.upright(humanoid, on) sat up while they lean out of the window (Vehicles.DriveBy), slouched again after
--   RiderFit.plan(...)             pure: the slouch weight, the height accessories may reach and the scale
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage:WaitForChild("Vehicles"):WaitForChild("Catalog"))
local CarEntry = require(ReplicatedStorage.Vehicles:WaitForChild("CarEntry"))

local RiderFit = {}
RiderFit.MIN_SCALE = 0.85
RiderFit.GAP = 0.2 -- studs kept free under the roof (0.08 left hat corners up to 0.12 over in 10 of 76 seats)
RiderFit.SIT_DROP = 0.81 -- studs the sit clip lowers the hips (Catalog.SIT_ID, measured in Play)
RiderFit.STAND_TOP = 2.23 -- studs from the root to the head's top on the city's own body: the clips' moves are for this one
-- how far the slouch lowers the head's top at weight 0, 0.25 .. 1 (measured in Play on the city's body, for a hat:
-- laid back, its corner comes up; the bare head goes 0.12 lower still)
RiderFit.DROP = { 0, 0.18, 0.42, 0.72, 1.08 }
RiderFit.FLOOR = -1.05 -- studs under the seat: gear on the back or belt hanging lower would show under the car

local function dropAt(weight: number): number
	local x = math.clamp(weight, 0, 1) * (#RiderFit.DROP - 1)
	local i = math.min(math.floor(x), #RiderFit.DROP - 2)
	return RiderFit.DROP[i + 1] + (RiderFit.DROP[i + 2] - RiderFit.DROP[i + 1]) * (x - i)
end
RiderFit.dropAt = dropAt

local function weightFor(drop: number): number
	for i = 0, 40 do
		if dropAt(i / 40) >= drop then
			return i / 40
		end
	end
	return 1
end

-- `room`: the roof over the seat; `top`: the bare head's top over the seat, sat upright; `extras`: how far each head
-- accessory rises over the head's top; `k`: the body's size against the city's. Returns the slouch weight, the most an
-- accessory may rise over the head (higher ones come off) and the scale.
function RiderFit.plan(room: number, top: number, extras: { number }, k: number): (number, number, number)
	local free = room - RiderFit.GAP
	local tallest = 0
	for _, e in extras do
		tallest = math.max(tallest, e)
	end
	local need = (top + tallest - free) / k
	if need <= RiderFit.DROP[#RiderFit.DROP] then
		return weightFor(math.max(need, 0)), math.huge, 1 -- (all of it fits: nothing comes off)
	end
	local lowest = top - RiderFit.DROP[#RiderFit.DROP] * k -- the bare head at the full slouch
	local allowed = free - lowest
	if allowed < 0 then
		return 1, 0, math.clamp(free / lowest, RiderFit.MIN_SCALE, 1)
	end
	local kept = 0
	for _, e in extras do
		if e <= allowed then
			kept = math.max(kept, e)
		end
	end
	return weightFor((top + kept - free) / k), allowed, 1
end

-- Studs from the root's centre up to the head's top, stood at rest (from the rig's joints, whatever is playing).
local function standTop(character: Model): number?
	local y = 0
	local function up(part: string, joint: string, from: string): boolean
		local a, b = character:FindFirstChild(from), character:FindFirstChild(part)
		local lower = a and a:FindFirstChild(joint .. "RigAttachment")
		local upper = b and b:FindFirstChild(joint .. "RigAttachment")
		if lower and upper and lower:IsA("Attachment") and upper:IsA("Attachment") then
			y += lower.Position.Y - upper.Position.Y
			return true
		end
		return false
	end
	local head = character:FindFirstChild("Head")
	if up("LowerTorso", "Root", "HumanoidRootPart") and up("UpperTorso", "Waist", "LowerTorso") and up("Head", "Neck", "UpperTorso")
		and head and head:IsA("BasePart") then
		return y + head.Size.Y / 2
	end
	return nil
end

-- Head accessories and how far each rises over the head's top; and the gear that hangs through the floor (a scythe on the
-- back), by its lowest point under the chest, which sits 1.17 over the seat.
local function headwear(character: Model): ({ { item: Accessory, over: number } }, { Accessory })
	local out, low = {}, {}
	local chest = character:FindFirstChild("UpperTorso")
	local head = character:FindFirstChild("Head")
	if not (head and head:IsA("BasePart") and chest and chest:IsA("BasePart")) then
		return out, low
	end
	local function reach(cf: CFrame, size: Vector3): number
		local half = size / 2
		return math.abs(cf.RightVector.Y) * half.X + math.abs(cf.UpVector.Y) * half.Y + math.abs(cf.LookVector.Y) * half.Z
	end
	for _, item in character:GetChildren() do
		local handle = item:IsA("Accessory") and item.Name ~= "Clothes3D" and item:FindFirstChild("Handle") -- (a crew member's clothes)
		if handle and handle:IsA("BasePart") then
			local cf = head.CFrame:ToObjectSpace(handle.CFrame)
			local over = cf.Position.Y + reach(cf, handle.Size) - head.Size.Y / 2
			local under = chest.CFrame:ToObjectSpace(handle.CFrame)
			if 1.17 + under.Position.Y - reach(under, handle.Size) < RiderFit.FLOOR then
				table.insert(low, item :: Accessory)
				continue
			end
			if over > 0 then
				table.insert(out, { item = item :: Accessory, over = over })
			end
		end
	end
	return out, low
end

type Fit = { track: AnimationTrack?, weight: number, hidden: { [BasePart]: number }, character: Model, scale: number?,
	upright: boolean?, broad: { [NumberValue]: number } }
local fits: { [Humanoid]: Fit } = setmetatable({}, { __mode = "k" }) :: any

local function fit(humanoid: Humanoid, seat: BasePart)
	local room = seat:GetAttribute("HeadRoom")
	local character = humanoid.Parent
	if type(room) ~= "number" or not (character and character:IsA("Model")) or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	local stand = standTop(character)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (stand and root) then
		return
	end
	local broad = {}
	for _, name in { "BodyWidthScale", "BodyDepthScale" } do
		local value = humanoid:FindFirstChild(name)
		if value and value:IsA("NumberValue") and value.Value > 1 then
			broad[value] = value.Value
			value.Value = 1
		end
	end
	local k = stand / RiderFit.STAND_TOP
	-- (the weld may not have moved the body yet: the engine sits the root 1.74 up on the city's body)
	local top = 1.74 * k + stand - RiderFit.SIT_DROP * k
	local worn, low = headwear(character)
	local extras = {}
	for _, w in worn do
		table.insert(extras, w.over)
	end
	local weight, allowed, scale = RiderFit.plan(room, top, extras, k)
	local f: Fit = { weight = weight, hidden = {}, character = character, broad = broad }
	fits[humanoid] = f
	for _, w in worn do
		if w.over > allowed then
			table.insert(low, w.item)
		end
	end
	for _, item in low do
		for _, d in item:GetDescendants() do
			if d:IsA("BasePart") then
				f.hidden[d] = d.Transparency
				d.Transparency = 1
			end
		end
	end
	local weld = seat:FindFirstChild("SeatWeld")
	if weld and weld:IsA("Weld") then
		weld.C0 = CFrame.new(CarEntry.inward(seat), (scale - 1) * weld.C0.Position.Y, 0) * weld.C0
		seat:SetAttribute("RestC0", weld.C0)
	end
	if scale < 0.995 then
		f.scale = character:GetScale()
		character:ScaleTo(character:GetScale() * scale)
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if weight > 0.02 and animator then
		local anim = Instance.new("Animation")
		anim.AnimationId = Catalog.SEAT_CLIPS.SeatSlouch
		local track = animator:LoadAnimation(anim)
		track.Looped = true
		track.Priority = Enum.AnimationPriority.Action3 -- (over the sit, DriveIdle / RideIdle and a held gun's stance)
		track:Play(0.25, weight)
		f.track = track
	end
end

local function unfit(humanoid: Humanoid)
	local f = fits[humanoid]
	if not f then
		return
	end
	fits[humanoid] = nil
	if f.track then
		f.track:Stop(0.2)
	end
	for part, was in f.hidden do
		if part.Parent then
			part.Transparency = was
		end
	end
	if f.scale and f.character.Parent then
		f.character:ScaleTo(f.scale)
	end
	for value, was in f.broad do
		value.Value = was
	end
end

-- Sat up (leaning out of the window) or back down under the roof.
function RiderFit.upright(humanoid: Humanoid, on: boolean)
	local f = fits[humanoid]
	if not (f and f.track) or (f.upright == true) == on then
		return
	end
	f.upright = on
	if on then
		f.track:Stop(0.2)
	else
		f.track:Play(0.25, f.weight)
	end
end

local hooked: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function RiderFit.watch(car: Instance)
	for _, seat in car:GetChildren() do
		if (seat:IsA("Seat") or seat:IsA("VehicleSeat")) and seat:GetAttribute("HeadRoom") and not hooked[seat] then
			hooked[seat] = true
			local last: Humanoid? = nil
			local function update()
				if last then
					unfit(last)
				end
				last = seat.Occupant
				if last then
					fit(last, seat)
				else
					seat:SetAttribute("RestC0", nil)
				end
			end
			seat:GetPropertyChangedSignal("Occupant"):Connect(update)
			update()
		end
	end
end

-- (a player who leaves or dies in the seat: the Occupant change covers it; the table is weak)
_ = Players
return RiderFit

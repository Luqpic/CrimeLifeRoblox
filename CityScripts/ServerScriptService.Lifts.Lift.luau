--!strict
-- Lift (2026-12-05, developer: "For the bank teleporting to the underground, I want like a lift building tween door
-- instead of just an abrupt teleport, I wanna make more realistic. Also for the casino lift, the doors were sticking out
-- when you open them, fix it and polish it"; picker "Step-in lift cabs, both"). Two cabs (ends); a ride moves everyone
-- inside one to the same spot in the other while both doors are shut, so it reads as one lift travelling.
--   call(id, player)  the doors at that end open (canRide checked); shut again after OPEN_TIME if nobody rides
--   auto              someone in a cab with its doors open for AUTO_RIDE s (not one who has just arrived): it goes, as
--                     if they pressed the panel (the panel's E can lose to a call button's E outside, one prompt a key)
--   sensor            doors never shut on someone inside, and a shut cab with someone in it opens (nobody is shut in:
--                     measured, a rider who stayed in the casino's top cab was shut in when its doors closed again)
--   ride(id, player)  the panel inside: the doors shut (DOOR_TIME), each rider's screen gets LiftRemotes.LiftRide (the
--                     hum, the jolts and a light shake: LiftClient), the indicators count the floors, RIDE_TIME s; each
--                     rider is moved (streamed round the far cab first) to the same place in the other cab (kept inside
--                     its walls when the cabs differ in size); the ding, its doors open
-- An end: { id, label (indicator text when idle), frame (interior floor centre; LookVector out through the doors), size
-- (interior width, height, depth), doors = { { part, open: CFrame, shut: CFrame } } or setDoors(open, seconds),
-- idleOpen() (its doors stand open between rides, the casino's vault lift), panel (the inside button part: the prompt
-- goes there unless `prompt` is given), indicators = { TextLabel } }. Spec: { ends = { A, B }, floors = { from A to B },
-- canRide(player, id) -> (ok, reason?), onRide(player, id)?, onRefused(player, reason)? }.
local HouseSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("UI"):WaitForChild("SoundIds")) -- (the sound overhaul, 2026-12-09 evening: earshot)
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Lift = {}
Lift.__index = Lift
Lift.DOOR_TIME = 1.1
Lift.RIDE_TIME = 3.2
Lift.OPEN_TIME = 8
Lift.AUTO_RIDE = 3.5
Lift.ARRIVED_GRACE = 8 -- s a rider who has just come out is not taken back by the auto ride
Lift.HUM_ID = HouseSounds.LiftHum -- (was Creator Store "Dark Deception - Elevator Moving Loop" (LiftClient))
Lift.DOOR_ID = HouseSounds.BarrierSlide -- (was Creator Store "Elevator Door Open/Close")
Lift.DING_ID = HouseSounds.LiftDing -- (was the casino lift's own ding)
local WALL_MARGIN = 1.2 -- studs a moved rider is kept inside the far cab's walls

export type Door = { part: BasePart, open: CFrame, shut: CFrame }
export type End = {
	id: string, label: string, frame: CFrame, size: Vector3, doors: { Door }?,
	setDoors: ((open: boolean, seconds: number) -> ())?, idleOpen: (() -> boolean)?, panel: BasePart,
	prompt: ProximityPrompt?, indicators: { TextLabel }?,
}

local function rideRemote(): RemoteEvent
	local folder = ReplicatedStorage:FindFirstChild("LiftRemotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "LiftRemotes"
		folder.Parent = ReplicatedStorage
	end
	local r = (folder :: Instance):FindFirstChild("LiftRide")
	if not r then
		r = Instance.new("RemoteEvent")
		;(r :: Instance).Name = "LiftRide"
		;(r :: Instance).Parent = folder
	end
	return r :: RemoteEvent
end

local function playAt(parent: Instance, id: string, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.RollOffMaxDistance = 70
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 6)
end

-- An end read off a cab Model built by CityMerge/builds/2026-12-05-lifts.luau (Workspace.Lifts): Frame (attributes
-- FrameCFrame and Size), Panel, Indicators (parts with a TextLabel "Text"), Doors (ObjectValues, attributes Shut and
-- Slide). `extra` fields are copied over (setDoors, idleOpen, prompt).
function Lift.endFromCab(cab: Instance, id: string, label: string, extra: { [string]: any }?): End
	local frame = cab:FindFirstChild("Frame") :: BasePart
	local e: any = {
		id = id, label = label, frame = frame:GetAttribute("FrameCFrame"), size = frame:GetAttribute("Size"),
		panel = cab:FindFirstChild("Panel"), indicators = {}, doors = {},
	}
	local indicators = cab:FindFirstChild("Indicators")
	for _, ind in (if indicators then indicators:GetChildren() else {}) do
		local text = ind:FindFirstChild("Text", true)
		if text and text:IsA("TextLabel") then
			table.insert(e.indicators, text)
		end
	end
	local doors = cab:FindFirstChild("Doors")
	for _, v in (if doors then doors:GetChildren() else {}) do
		local p = (v :: ObjectValue).Value
		local shut, slide = v:GetAttribute("Shut"), v:GetAttribute("Slide")
		if p and p:IsA("BasePart") and typeof(shut) == "CFrame" and typeof(slide) == "Vector3" then
			table.insert(e.doors, { part = p, shut = shut, open = shut + slide })
		end
	end
	for k, v in extra or {} do
		e[k] = v
	end
	return e
end

-- Is `position` inside end `e`'s cab (its interior box, a stud of slack up and down)?
function Lift.within(e: End, position: Vector3): boolean
	local l = (e.frame * CFrame.new(0, e.size.Y / 2, 0)):PointToObjectSpace(position)
	return math.abs(l.X) <= e.size.X / 2 and math.abs(l.Y) <= e.size.Y / 2 + 1 and math.abs(l.Z) <= e.size.Z / 2
end

-- The players standing in end `e`'s cab.
function Lift.inside(e: End): { Player }
	local list = {}
	for _, p in Players:GetPlayers() do
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 and Lift.within(e, root.Position) then
			table.insert(list, p)
		end
	end
	return list
end

-- Where a pivot `cf` in cab `from` lands in cab `to`: the same place and facing, kept WALL_MARGIN inside `to`'s walls.
function Lift.map(from: End, to: End, cf: CFrame): CFrame
	local rel = from.frame:ToObjectSpace(cf)
	local hx = math.max(to.size.X / 2 - WALL_MARGIN, 0)
	local hz = math.max(to.size.Z / 2 - WALL_MARGIN, 0)
	local p = rel.Position
	local kept = Vector3.new(math.clamp(p.X, -hx, hx), p.Y, math.clamp(p.Z, -hz, hz))
	return to.frame * (CFrame.new(kept) * rel.Rotation)
end

-- The floors passed from end `id` (the spec's list, reversed from B).
function Lift.floorsFrom(floors: { string }, fromFirst: boolean): { string }
	if fromFirst then
		return table.clone(floors)
	end
	local out = {}
	for i = #floors, 1, -1 do
		table.insert(out, floors[i])
	end
	return out
end

function Lift.new(spec: any)
	local self = setmetatable({
		ends = {} :: { [string]: End },
		first = spec.ends[1].id,
		floors = spec.floors or { spec.ends[1].label, spec.ends[2].label },
		canRide = spec.canRide,
		onRide = spec.onRide or function() end,
		onRefused = spec.onRefused or function() end,
		busy = false,
		isOpen = {} :: { [string]: boolean },
		closeAt = {} :: { [string]: number },
		insideSince = {} :: { [string]: number },
		arrived = setmetatable({}, { __mode = "k" }) :: { [Player]: number },
		remote = rideRemote(),
	}, Lift)
	for i, e in spec.ends do
		self.ends[e.id] = e
		local prompt = e.prompt
		if not prompt then
			local made = Instance.new("ProximityPrompt")
			made.Name = "LiftRidePrompt"
			made.ObjectText = "Lift"
			made.HoldDuration = 0.3
			made.MaxActivationDistance = 7
			made.RequiresLineOfSight = true
			made.Style = Enum.ProximityPromptStyle.Custom
			made.Parent = e.panel
			prompt = made
		end
		;(prompt :: ProximityPrompt).ActionText = if i == 1 then "Ride Down" else "Ride Up"
		-- (never seen through the cab's walls or shut doors: 2026-12-05 evening, developer: "Ensure the prompt is not see
		-- through for the lift in the bank")
		;(prompt :: ProximityPrompt).RequiresLineOfSight = true
		;(prompt :: ProximityPrompt).Triggered:Connect(function(player)
			self:ride(e.id, player)
		end)
		self:_doors(e, e.idleOpen ~= nil and e.idleOpen(), 0)
		self:_show(e, e.label)
	end
	-- doors left open with nobody riding shut after OPEN_TIME (not a cab that stands open between rides)
	task.spawn(function()
		while true do
			task.wait(0.5)
			if not self.busy then
				local now = os.clock()
				for id, e in self.ends do
					-- the auto ride: someone waiting inside with the doors open (and allowed to go)
					local waiting: Player? = nil
					if self.isOpen[id] then
						for _, p in Lift.inside(e) do
							if now - (self.arrived[p] or -math.huge) > Lift.ARRIVED_GRACE and self.canRide(p, id) then
								waiting = p
								break
							end
						end
					end
					if waiting then
						self.insideSince[id] = self.insideSince[id] or now
						if now - self.insideSince[id] >= Lift.AUTO_RIDE then
							self.insideSince[id] = nil
							task.spawn(self.ride, self, id, waiting)
							break
						end
					else
						self.insideSince[id] = nil
					end
					local stays = e.idleOpen ~= nil and e.idleOpen()
					local occupied = #Lift.inside(e) > 0
					if self.isOpen[id] and not stays and not occupied and now >= (self.closeAt[id] or 0) then
						self:_doors(e, false, Lift.DOOR_TIME)
					elseif (stays or occupied) and not self.isOpen[id] then
						self:_doors(e, true, Lift.DOOR_TIME)
						self.closeAt[id] = now + Lift.OPEN_TIME
					end
				end
			end
		end
	end)
	return self
end

function Lift._other(self: any, id: string): End
	for otherId, e in self.ends do
		if otherId ~= id then
			return e
		end
	end
	return self.ends[id]
end

function Lift._show(_self: any, e: End, text: string)
	for _, label in e.indicators or {} do
		label.Text = text
	end
end

-- Opens or shuts end `e`'s doors over `seconds` (0: at once), with the door sound.
function Lift._doors(self: any, e: End, open: boolean, seconds: number)
	if self.isOpen[e.id] == open and seconds > 0 then
		return
	end
	self.isOpen[e.id] = open
	if e.setDoors then
		e.setDoors(open, seconds)
	else
		for _, d in e.doors or {} do
			local goal = if open then d.open else d.shut
			if seconds <= 0 then
				d.part.CFrame = goal
			else
				TweenService:Create(d.part, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
					{ CFrame = goal }):Play()
			end
		end
	end
	if seconds > 0 and not e.setDoors then -- (an end with its own doors plays its own sound)
		playAt(e.panel, Lift.DOOR_ID, 0.6)
	end
end

-- The doors at end `id` open for `player` (the call button, or the heist's own prompt). True if they opened.
function Lift.call(self: any, id: string, player: Player): (boolean, string?)
	local e = self.ends[id]
	if not e then
		return false, "no_end"
	end
	if self.busy then
		return false, "busy"
	end
	local ok, reason = self.canRide(player, id)
	if not ok then
		pcall(self.onRefused, player, reason)
		return false, reason
	end
	self:_doors(e, true, Lift.DOOR_TIME)
	self.closeAt[id] = os.clock() + Lift.OPEN_TIME
	return true
end

-- From the panel inside end `id`: everyone in that cab rides to the other end. True if the ride ran.
function Lift.ride(self: any, id: string, player: Player): boolean
	local from = self.ends[id]
	if not from or self.busy then
		return false
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not Lift.within(from, root.Position) then
		return false
	end
	local ok, reason = self.canRide(player, id)
	if not ok then
		pcall(self.onRefused, player, reason)
		return false
	end
	local to = self:_other(id)
	self.busy = true
	self:_doors(from, false, Lift.DOOR_TIME)
	self:_doors(to, false, Lift.DOOR_TIME)
	task.wait(Lift.DOOR_TIME)
	local riders = Lift.inside(from)
	local floors = Lift.floorsFrom(self.floors, id == self.first)
	for _, p in riders do
		pcall(self.onRide, p, id)
		self.remote:FireClient(p, Lift.RIDE_TIME)
		task.spawn(function()
			pcall(function()
				p:RequestStreamAroundAsync(to.frame.Position, Lift.RIDE_TIME)
			end)
		end)
	end
	-- the indicators count the floors on both cabs
	local down = id == self.first
	for i, floor in floors do
		local text = if i == #floors then floor else floor .. (if down then "  DOWN" else "  UP")
		self:_show(from, text)
		self:_show(to, text)
		task.wait(Lift.RIDE_TIME / #floors)
	end
	for _, p in riders do
		local character = p.Character
		local r = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if character and r and Lift.within(from, r.Position) then
			character:PivotTo(Lift.map(from, to, character:GetPivot()))
			self.arrived[p] = os.clock()
		end
	end
	playAt(to.panel, Lift.DING_ID, 1)
	task.wait(0.3)
	self:_show(from, from.label)
	self:_show(to, to.label)
	self:_doors(to, true, Lift.DOOR_TIME)
	self.closeAt[to.id] = os.clock() + Lift.OPEN_TIME
	if from.idleOpen and from.idleOpen() then
		self:_doors(from, true, Lift.DOOR_TIME)
	end
	self.busy = false
	return true
end

return Lift

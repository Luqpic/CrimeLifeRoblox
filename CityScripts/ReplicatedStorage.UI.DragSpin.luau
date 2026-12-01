--!strict
-- Drag to rotate a preview (2026-12-01, developer: "Let me drag and rotate the cars and weapons in their preview").
-- One grab for both previews: the weapon page's 3D stage (a ViewportFrame: grab it) and the garage's car (a world
-- model: grab any spot of the screen that is not a GUI). Mouse and touch; the turn keeps a little spin when let go
-- and slows down. The owner reads yaw / pitch each frame (`step`) and adds them to its own pose; `idle()` says how
-- long since the last drag (the garage resumes its slow turn after a while).
local UserInputService = game:GetService("UserInputService")

local DragSpin = {}
DragSpin.__index = DragSpin

export type DragSpin = typeof(setmetatable({} :: {
	yaw: number,
	pitch: number,
	velocity: number,
	dragging: boolean,
	lastDrag: number,
	pitchLimit: number,
	speed: number,
	input: InputObject?,
	last: Vector2?,
	connections: { RBXScriptConnection },
}, DragSpin))

local FRICTION = 4 -- how fast a released spin slows (per second)

local function isPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- target: the GuiObject to grab (made Active so a drag on it never reaches the world), or nil for any press that is
-- not on a GUI. opts.pitch: how far it may tilt (radians, 0 = turn only); opts.speed: radians per pixel.
function DragSpin.new(target: GuiObject?, opts: { pitch: number?, speed: number? }?): DragSpin
	local o = opts or {}
	local self = setmetatable({
		yaw = 0,
		pitch = 0,
		velocity = 0,
		dragging = false,
		lastDrag = -math.huge,
		pitchLimit = o.pitch or 0,
		speed = o.speed or 0.012,
		input = nil :: InputObject?,
		last = nil :: Vector2?,
		connections = {} :: { RBXScriptConnection },
	}, DragSpin)

	local function begin(input: InputObject)
		self.dragging = true
		self.input = input
		self.last = Vector2.new(input.Position.X, input.Position.Y)
		self.velocity = 0
		self.lastDrag = os.clock()
	end
	if target then
		target.Active = true
		table.insert(self.connections, target.InputBegan:Connect(function(input: InputObject)
			if isPress(input) then
				begin(input)
			end
		end))
	else
		table.insert(self.connections, UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if not processed and isPress(input) then
				begin(input)
			end
		end))
	end
	table.insert(self.connections, UserInputService.InputChanged:Connect(function(input: InputObject)
		if not self.dragging or not self.last then
			return
		end
		local mine = input == self.input
			or (self.input ~= nil and self.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)
		if not mine then
			return
		end
		local now = Vector2.new(input.Position.X, input.Position.Y)
		local delta = now - self.last
		self.last = now
		local turn = delta.X * self.speed
		self.yaw += turn
		local t = os.clock()
		local dt = math.max(t - self.lastDrag, 1 / 240)
		self.velocity = self.velocity * 0.4 + math.clamp(turn / dt, -12, 12) * 0.6 -- radians per second, smoothed
		if self.pitchLimit > 0 then
			self.pitch = math.clamp(self.pitch + delta.Y * self.speed * 0.6, -self.pitchLimit, self.pitchLimit)
		end
		self.lastDrag = t
	end))
	table.insert(self.connections, UserInputService.InputEnded:Connect(function(input: InputObject)
		if self.dragging and (input == self.input or (self.input and input.UserInputType == self.input.UserInputType)) then
			self.dragging = false
			self.input = nil
			self.last = nil
			self.lastDrag = os.clock()
		end
	end))
	return self
end

-- The spin left after a release, slowing down; call once a frame. Returns yaw, pitch.
function DragSpin.step(self: DragSpin, dt: number): (number, number)
	if self.dragging and os.clock() - self.lastDrag > 0.08 then
		self.velocity = 0 -- held still: no fling on release
	end
	if not self.dragging and math.abs(self.velocity) > 0.01 then
		self.yaw += self.velocity * dt
		self.velocity *= math.exp(-FRICTION * dt)
	elseif not self.dragging then
		self.velocity = 0
	end
	return self.yaw, self.pitch
end

-- Seconds since the last drag (0 while dragging).
function DragSpin.idle(self: DragSpin): number
	return if self.dragging then 0 else os.clock() - self.lastDrag
end

function DragSpin.reset(self: DragSpin)
	self.yaw, self.pitch, self.velocity = 0, 0, 0
	self.lastDrag = -math.huge
end

function DragSpin.destroy(self: DragSpin)
	for _, c in self.connections do
		c:Disconnect()
	end
	table.clear(self.connections)
end

return DragSpin

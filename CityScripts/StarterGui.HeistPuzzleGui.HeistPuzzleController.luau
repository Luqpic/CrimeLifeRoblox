--!strict
-- The new heist puzzles, client side (2026-11-30; server: Heist.Services.HeistPuzzles, which makes, keeps and judges
-- every puzzle; this only draws and sends moves). Screens built in Edit by ServerStorage.BuildScripts.
-- BuildHeistPuzzleGui from the Claude Design canvas "Heist Puzzles". One at a time, registered with UI.Panels (another
-- panel closes it like its X); the blur, the HUD fade and the pop come from UiButtonEffects.watchModal and
-- UI.Transitions like every heist puzzle.
--   Wire splice: pick a wire, then the socket of its colour (a line follows the pointer while one is picked).
--   Pattern memory: the pads light in order (WATCH), then press them in the same order (YOUR TURN).
--   Fingerprint match: pick the 4 pieces cut from the target print, then CHECK. The prints are drawn from ridge rings.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Panels = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Panels"))
local Effects = require(ReplicatedStorage.UI:WaitForChild("Effects"))
local Sounds = require(ReplicatedStorage.UI:WaitForChild("Sounds"))
local Kit = require(ReplicatedStorage.UI:WaitForChild("Kit"))
local PuzzleFx = require(ReplicatedStorage.UI:WaitForChild("PuzzleFx"))
local UITheme = require(ReplicatedStorage:WaitForChild("SharedSystems"):WaitForChild("UITheme"))
local NotificationController = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("NotificationController"))
local remote = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("Remotes"):WaitForChild("HeistPuzzle") :: RemoteEvent

local C = UITheme.Color
local gui = script.Parent
local frames = { Wire = gui:WaitForChild("WireSplice"), Memory = gui:WaitForChild("PatternMemory"), Fingerprint = gui:WaitForChild("Fingerprint") }
local PANEL = "HeistPuzzle"
local WIRE_COLORS = {
	Red = Color3.fromRGB(255, 90, 90),
	Blue = Color3.fromRGB(76, 141, 255),
	Yellow = Color3.fromRGB(255, 210, 63),
	Green = Color3.fromRGB(61, 220, 132),
	Purple = Color3.fromRGB(190, 120, 255),
}
local SOFT = Color3.fromRGB(201, 206, 218)
-- HeistPuzzles.WATCH_LEAD(_FIRST) / WATCH_STEP(_SLOW) (2026-12-01: 1.2 s before the first pattern, slower, a miss replays slower)
local WATCH_LEAD, WATCH_LEAD_FIRST, LIT, GAP, LIT_SLOW, GAP_SLOW = 0.8, 1.2, 0.55, 0.15, 0.75, 0.2

type Current = { id: number, kind: string, frame: Frame, deadline: number?, mistakes: number, max: number, data: any }
local current: Current? = nil
local generation = 0

------------------------------------------------------------------------------------------------ shared bits
local function setMistakes(frame: Frame, used: number, max: number)
	local box = frame:FindFirstChild("Mistakes") :: Frame
	for i = 1, 3 do
		local dot = box:FindFirstChild("D" .. i) :: Frame
		dot.Visible = i <= max
		dot.BackgroundTransparency = if i <= used then 0 else 1
	end
end

local function pill(frame: Frame, value: string, warn: boolean?)
	local pillFrame = frame:FindFirstChild("Pill") :: Frame
	local label = pillFrame:FindFirstChild("Label") :: TextLabel
	if warn and label.Text ~= value then
		PuzzleFx.pulse(pillFrame) -- the last seconds tick visibly
	end
	label.Text = value
	label.TextColor3 = if warn then C.danger else C.white
end

-- A mistake: red flash on the device and a shake (UI.PuzzleFx; the callers play the sound).
local function shake(frame: GuiObject)
	PuzzleFx.fail(frame, true)
end

-- A straight line between two points of `parent` (its own pixel space).
local function line(parent: Instance, a: Vector2, b: Vector2, color: Color3, thickness: number, name: string?): Frame
	local d = b - a
	local f = Instance.new("Frame")
	f.Name = name or "Wire"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	f.Size = UDim2.fromOffset(d.Magnitude, thickness)
	f.Rotation = math.deg(math.atan2(d.Y, d.X))
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = 2
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	f.Parent = parent
	return f
end

local function send(kind: string, a: any?, b: any?)
	if current then
		remote:FireServer(kind, current.id, a, b)
	end
end

local conns: { RBXScriptConnection } = {}
local function hide()
	generation += 1
	for _, c in conns do
		c:Disconnect()
	end
	conns = {}
	if current then
		current.frame.Visible = false
		current = nil
		Panels.closed(PANEL)
	end
end

-- The X, another panel opening: tell the server, then close.
local function closeByPlayer()
	if current then
		remote:FireServer("close", current.id)
	end
	hide()
end
for _, frame in frames do
	local close = frame:FindFirstChild("Close") :: GuiButton
	Effects.bindClose(close)
	close.Activated:Connect(closeByPlayer)
end
UserInputService.InputBegan:Connect(function(input, processed)
	if current and not processed and input.KeyCode == Enum.KeyCode.ButtonB then
		closeByPlayer()
	end
end)

------------------------------------------------------------------------------------------------ wire splice
local wireBody = frames.Wire:WaitForChild("Body") :: Frame
local wires = wireBody:WaitForChild("Wires")
local live = wireBody:WaitForChild("Live") :: Frame
local picked: number? = nil
-- 2026-12-01 round 2: plugs are drawn cable-and-plug pictures (Kit WireEnd, 120 x 47) and sockets drawn ports on a
-- plate (Kit Socket, 139 x 47, the colour's name in their Name label); a picked plug slides out toward the sockets.
local ROW_H = 47
local PLUG_X, PICK_SHIFT, SOCKET_X = 8, 16, 8
local PORT_IN = 20 -- from a socket's left edge to its port
local QUICK = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function plug(i: number): TextButton
	return wireBody:FindFirstChild("L" .. i) :: TextButton
end
local function socket(i: number): TextButton
	return wireBody:FindFirstChild("R" .. i) :: TextButton
end
-- Ends in the body's own pixels: a plug's pins (where it rests, or where it is now while picked), a socket's port.
local function plugEnd(i: number, now: boolean?): Vector2
	local p = plug(i)
	local x = if now then p.Position.X.Offset else PLUG_X
	return Vector2.new(x + p.Size.X.Offset - 6, p.Position.Y.Offset + ROW_H / 2)
end
local function socketEnd(i: number): Vector2
	local s = socket(i)
	return Vector2.new(wireBody.Size.X.Offset - SOCKET_X - s.Size.X.Offset + PORT_IN, s.Position.Y.Offset + ROW_H / 2)
end
local function pick(i: number?)
	if picked then
		local p = plug(picked)
		TweenService:Create(p, QUICK, { Position = UDim2.fromOffset(PLUG_X, p.Position.Y.Offset) }):Play()
	end
	picked = i
	if i then
		local p = plug(i)
		TweenService:Create(p, QUICK, { Position = UDim2.fromOffset(PLUG_X + PICK_SHIFT, p.Position.Y.Offset) }):Play()
	end
	live.Visible = i ~= nil
end

local function setupWire(data: any)
	wires:ClearAllChildren()
	pick(nil)
	local n = #data.left
	local bodyH = wireBody.Size.Y.Offset
	local step = if n > 1 then (bodyH - 28 - ROW_H) / (n - 1) else 0
	for i = 1, 5 do
		local p, s = plug(i), socket(i)
		p.Visible, s.Visible = i <= n, i <= n
		if i <= n then
			local y = math.round(14 + (i - 1) * step)
			local l, r = data.left[i], data.right[i]
			p.Position = UDim2.fromOffset(PLUG_X, y)
			p.BackgroundColor3 = WIRE_COLORS[l] -- the plug's tint
			p.Text = string.upper(l)
			s.Position = UDim2.new(1, -SOCKET_X, 0, y)
			s.Text = string.upper(r)
			local name = s:FindFirstChild("Name") :: TextLabel?
			if name then
				name.Text = string.upper(r)
				name.TextColor3 = WIRE_COLORS[r]
			end
			p:SetAttribute("Wired", nil)
			s:SetAttribute("Wired", nil)
		end
	end
end

for i = 1, 5 do
	plug(i).Activated:Connect(function()
		if current and current.kind == "Wire" and not plug(i):GetAttribute("Wired") then
			Sounds.click():Play()
			pick(if picked == i then nil else i)
		end
	end)
	socket(i).Activated:Connect(function()
		if current and current.kind == "Wire" and picked and not socket(i):GetAttribute("Wired") then
			send("wire", picked, i)
			pick(nil)
		end
	end)
end

-- The pending wire follows the pointer while one is picked.
RunService.RenderStepped:Connect(function()
	if not (current and current.kind == "Wire" and picked) then
		return
	end
	local scale = wireBody.AbsoluteSize.X / wireBody.Size.X.Offset
	local mouse = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
	local local_ = (mouse - wireBody.AbsolutePosition) / scale
	local a = plugEnd(picked, true)
	local d = local_ - a
	live.Position = UDim2.fromOffset((a.X + local_.X) / 2, (a.Y + local_.Y) / 2)
	live.Size = UDim2.fromOffset(d.Magnitude, 10) -- as thick as a placed wire
	live.Rotation = math.deg(math.atan2(d.Y, d.X))
	live.BackgroundColor3 = plug(picked).BackgroundColor3
end)

local function wireResult(update: any)
	local l, r = update.l, update.r
	if typeof(l) ~= "number" or typeof(r) ~= "number" or not plug(l) or not socket(r) then
		return
	end
	if update.result == "ok" then
		local color = plug(l).BackgroundColor3
		line(wires, plugEnd(l), socketEnd(r), color, 10)
		PuzzleFx.burst(socket(r), 0.5)
		plug(l):SetAttribute("Wired", true)
		socket(r):SetAttribute("Wired", true)
		Sounds.play("WireCut") -- (the house sounds, 2026-12-09: a splice snaps in)
	else
		Sounds.denied():Play()
		PuzzleFx.fail(socket(r), true) -- the wrong socket flashes red and jolts
		shake(frames.Wire)
	end
end

------------------------------------------------------------------------------------------------ pattern memory
local memory = frames.Memory
local statusLabel = (memory:WaitForChild("Status") :: Frame):WaitForChild("Label") :: TextLabel
local progress = (memory:WaitForChild("Status") :: Frame):WaitForChild("Progress") :: Frame
local pads = memory:WaitForChild("Pads") :: Frame
local yourTurn = false
-- each pad its own pitch of the keypad beep, so the pattern can be heard as well as seen (the sound pass, 2026-12-09)
local function padTone(i: number)
	local beep = Sounds.get("KeypadBeep")
	if beep then
		beep.PlaybackSpeed = 0.75 + i * 0.12
		beep.TimePosition = 0
		beep:Play()
	end
end

local function pad(i: number): TextButton
	return pads:FindFirstChild("P" .. i) :: TextButton
end
local function light(i: number, on: boolean, color: Color3?)
	local p = pad(i)
	p.BackgroundColor3 = if on then (color or C.accent) else C.raised
	p.TextColor3 = if on then C.deep else C.muted;
	(p:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = if on then (color or C.accent) else C.line
end
local function setProgress(done: number, rounds: number)
	for i = 1, 6 do
		local seg = progress:FindFirstChild("S" .. i) :: Frame
		seg.Visible = i <= rounds
		seg.BackgroundColor3 = if i <= done then C.accent else C.line
	end
end
local function status(text: string, color: Color3)
	statusLabel.Text = text
	statusLabel.TextColor3 = color
end

local function play(seq: { number }, round: number, rounds: number, lead: number?, slow: boolean?)
	generation += 1
	local mine = generation
	yourTurn = false
	status("WATCH", C.accent)
	pill(memory, string.format("ROUND %d / %d", round, rounds))
	setProgress(round - 1, rounds)
	for i = 1, 9 do
		light(i, false)
	end
	local lit, gap = if slow then LIT_SLOW else LIT, if slow then GAP_SLOW else GAP
	task.spawn(function()
		task.wait(lead or WATCH_LEAD)
		for _, i in seq do
			if generation ~= mine then
				return
			end
			light(i, true)
			padTone(i)
			task.wait(lit)
			light(i, false)
			task.wait(gap)
		end
		if generation == mine then
			yourTurn = true
			status("YOUR TURN", C.white)
		end
	end)
end

for i = 1, 9 do
	pad(i).Activated:Connect(function()
		if not (current and current.kind == "Memory" and yourTurn) then
			return
		end
		padTone(i)
		light(i, true)
		task.delay(0.18, function()
			light(i, false)
		end)
		send("pad", i)
	end)
end

local function memoryResult(update: any)
	local data = (current :: Current).data
	if update.result == "wrong" then
		Sounds.play("KeypadWrong")
		yourTurn = false
		local left = ((current :: Current).max or 3) - (update.mistakes or 0)
		status(if left == 1 then "WRONG, LAST TRY. WATCH AGAIN" else "WRONG, WATCH AGAIN", C.danger)
		shake(memory)
		task.delay(0.5, function()
			if current and current.kind == "Memory" then
				play(update.seq, update.round, data.rounds, nil, true)
			end
		end)
	elseif update.result == "round" then
		play(update.seq, update.round, data.rounds)
	end
end

------------------------------------------------------------------------------------------------ fingerprint match
local finger = frames.Fingerprint
local targetPrint = (finger:WaitForChild("Target") :: Frame):WaitForChild("Print") :: Frame
local pieces = finger:WaitForChild("Pieces") :: Frame
local pickLabel = finger:WaitForChild("PickLabel") :: TextLabel
local checkButton = finger:WaitForChild("Check") :: TextButton
local PRINT_W, PRINT_H = 200, 240
local selected: { [number]: boolean } = {}

-- One drawn fingerprint (kit PrintWhorl, GUI revamp 2026-12-01) instead of stroked ellipse rings: sized to the
-- print's outermost ring, so its ring spacing (sx, sy) still reads as size and shape, and tilted with it -- the
-- two things HeistPuzzles.printsDiffer judges. `k` px a print pixel.
local function drawPrint(parent: Instance, print: any, k: number, color: Color3)
	local rings = print.rings or 11
	local img = Instance.new("ImageLabel")
	img.Name = "Print"
	img.BackgroundTransparency = 1
	Kit.setImage(img, "PrintWhorl")
	img.ScaleType = Enum.ScaleType.Stretch
	img.ImageColor3 = color
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromOffset(print.cx * PRINT_W * k, print.cy * PRINT_H * k)
	img.Size = UDim2.fromOffset((10 + (rings - 1) * print.sx) * 2 * k, (14 + (rings - 1) * print.sy) * 2 * k)
	img.Rotation = print.tilt
	img.Parent = parent
end

local function piece(i: number): TextButton
	return pieces:FindFirstChild("Piece" .. i) :: TextButton
end
local function refreshPicks()
	local n = 0
	for i = 1, 8 do
		local on = selected[i] == true
		if on then
			n += 1
		end
		local s = piece(i):FindFirstChildOfClass("UIStroke") :: UIStroke
		s.Color = if on then C.accent else C.line
	end
	pickLabel.Text = string.format("PICK THE 4 PIECES OF THE TARGET (%d / 4)", n)
	checkButton.BackgroundColor3 = if n == 4 then C.accent else C.line
	checkButton.TextColor3 = if n == 4 then C.deep else C.muted
end

-- A frame that really clips: ClipsDescendants skips a rotated child, and every print is drawn tilted (up to about
-- 35 degrees) and larger than its box, so the target spilled over its frame and the panel border (2026-12-16 Bank
-- playtest) and a piece window over its neighbours. A CanvasGroup draws its content into its own rectangle.
local function clipper(parent: Instance): CanvasGroup
	local clip = Instance.new("CanvasGroup")
	clip.Name = "Clip"
	clip.BackgroundTransparency = 1
	clip.BorderSizePixel = 0
	clip.Size = UDim2.fromScale(1, 1)
	clip.Parent = parent
	return clip
end

local function setupFingerprint(data: any)
	targetPrint:ClearAllChildren()
	drawPrint(clipper(targetPrint), data.target, 1, C.accent)
	selected = {}
	for i = 1, 8 do
		local view = piece(i):FindFirstChild("View") :: Frame
		view:ClearAllChildren()
		local p = data.pieces[i]
		if p then
			local k = view.Size.X.Offset / 90 -- a 90 x 90 window of the print fills the view
			local holder = Instance.new("Frame")
			holder.Name = "Print"
			holder.BackgroundTransparency = 1
			holder.Position = UDim2.fromOffset(-p.x * k, -p.y * k)
			holder.Size = UDim2.fromOffset(PRINT_W * k, PRINT_H * k)
			drawPrint(holder, p.print, k, SOFT)
			holder.Parent = clipper(view)
		end
	end
	refreshPicks()
end

for i = 1, 8 do
	piece(i).Activated:Connect(function()
		if not (current and current.kind == "Fingerprint") then
			return
		end
		local count = 0
		for _ in selected do
			count += 1
		end
		if selected[i] then
			selected[i] = nil
		elseif count < 4 then
			selected[i] = true
		else
			Sounds.denied():Play()
			return
		end
		Sounds.play("Toggle")
		refreshPicks()
	end)
end
Effects.bind(checkButton)
checkButton.Activated:Connect(function()
	if not (current and current.kind == "Fingerprint") then
		return
	end
	local picks = {}
	for i in selected do
		table.insert(picks, i)
	end
	if #picks ~= 4 then
		Sounds.denied():Play()
		return
	end
	send("check", picks)
end)

local function fingerprintResult(update: any)
	if update.result == "wrong" then
		Sounds.play("PuzzleFail")
		shake(finger)
		selected = {}
		refreshPicks()
	end
end

------------------------------------------------------------------------------------------------ open, update, close
local function open(payload: any)
	hide()
	local frame = frames[payload.kind]
	if not frame then
		return
	end
	current = { id = payload.id, kind = payload.kind, frame = frame, deadline = payload.deadline, mistakes = 0, max = payload.mistakes or 3, data = payload.data };
	(frame:FindFirstChild("Title") :: TextLabel).Text = payload.title or "";
	(frame:FindFirstChild("Subtitle") :: TextLabel).Text = string.upper(payload.subtitle or "")
	setMistakes(frame, 0, (current :: Current).max)
	if payload.kind == "Wire" then
		setupWire(payload.data)
	elseif payload.kind == "Memory" then
		play(payload.data.seq, 1, payload.data.rounds, WATCH_LEAD_FIRST)
	else
		setupFingerprint(payload.data)
	end
	Panels.opened(PANEL, closeByPlayer)
	frame.Visible = true
	-- the clock
	if payload.deadline then
		table.insert(conns, RunService.Heartbeat:Connect(function()
			if not current or not current.deadline then
				return
			end
			local left = math.max(0, current.deadline - workspace:GetServerTimeNow())
			pill(current.frame, string.format("%d:%02d", math.floor(left / 60), math.ceil(left) % 60), left <= 5)
		end))
	end
end

remote.OnClientEvent:Connect(function(kind: string, payload: any)
	if kind == "open" then
		open(payload)
		return
	end
	if not current or typeof(payload) ~= "table" or payload.id ~= current.id then
		return
	end
	if kind == "update" then
		if typeof(payload.mistakes) == "number" then
			current.mistakes = payload.mistakes
			setMistakes(current.frame, payload.mistakes, current.max)
		end
		if current.kind == "Wire" then
			wireResult(payload)
		elseif current.kind == "Memory" then
			memoryResult(payload)
		else
			fingerprintResult(payload)
		end
	elseif kind == "close" then
		local result = payload.result
		if result == "solved" then
			Sounds.play("PuzzleSuccess")
			local frame = current.frame
			PuzzleFx.burst(frame, 1)
			local title = frame:FindFirstChild("Title") :: TextLabel
			title.Text = "ACCESS GRANTED"
			if current.kind == "Memory" then
				setProgress(current.data.rounds, current.data.rounds)
				status("DONE", C.accent)
			end
			local mine = generation
			task.delay(0.6, function()
				if generation == mine then
					hide()
				end
			end)
		elseif result == "failed" or result == "timeout" then
			Sounds.play("PuzzleFail")
			shake(current.frame)
			NotificationController.error(if result == "timeout" then "Out of time. Try again." else "Too many mistakes. Try again.", "HACK FAILED")
			local mine = generation
			task.delay(0.4, function()
				if generation == mine then
					hide()
				end
			end)
		else
			hide()
		end
	end
end)

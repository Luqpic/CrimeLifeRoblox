--!strict
-- New heist puzzles (2026-11-30, developer: "Add new puzzle GUIs (You research, then create them), ensure it follows our
-- design GUI rules"; pickers: wire splice, pattern memory, fingerprint match; "Bank and casino, fixed"). Researched from
-- Jailbreak's power plant, Criminal Tycoon's PIN pad, GTA Online's casino keypad and fingerprint hacks and the wire
-- puzzles of Among Us and heist packs; designed on the Claude Design canvas "Heist Puzzles".
--
-- Server-authoritative: the server makes each puzzle (the wire order, the pattern, which print pieces match), keeps the
-- answer and judges every move; the client (StarterGui.HeistPuzzleGui, HeistPuzzleClient) only draws and sends moves.
-- One attempt per player at a time. An attempt ends solved (onSolved), failed (too many mistakes, out of time), closed
-- (the X, another panel, the robbery ending: `stillValid`), away (more than the host's reach plus REACH_ALLOWANCE from
-- it) or by death. A failed attempt closes the screen; the player tries again with a new puzzle.
--
-- Where they are: Bank Terminal 1 (wire splice) and Terminal 2 (pattern memory), the Bank vault door (fingerprint match
-- before its roll), casino computers 2 (wire splice) and 3 (pattern memory). Numbers: PRESETS.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HeistPuzzles = {}

HeistPuzzles.COLORS = { "Red", "Blue", "Yellow", "Green", "Purple" }
HeistPuzzles.PADS = 9
HeistPuzzles.PIECES = 8
HeistPuzzles.PICK = 4
-- 2026-12-01 (developer: "For pattern memory, start the pattern sequence atleast 1 second, not immediately when opening the
-- GUI. Also be forgiving"; picker "3 tries, replays on a miss"): slower steps, 1.2 s before the first pattern, a miss
-- replays the same pattern slower, three tries.
HeistPuzzles.WATCH_STEP = 0.7 -- a pattern step on screen: 0.55 s lit and a 0.15 s gap (HeistPuzzleController)
HeistPuzzles.WATCH_STEP_SLOW = 0.95 -- the replay after a miss: 0.75 s lit and a 0.2 s gap
HeistPuzzles.WATCH_LEAD = 0.8 -- the pause before a pattern plays
HeistPuzzles.WATCH_LEAD_FIRST = 1.2 -- the pause before the first one (the screen has just opened)
HeistPuzzles.REACH_ALLOWANCE = 6
HeistPuzzles.INPUTS_PER_SECOND = 20 -- moves past this in one second are ignored (taps can arrive in one frame)
HeistPuzzles.CHECK_EVERY = 0.25

HeistPuzzles.PRESETS = table.freeze({
	BankTerminal1 = { kind = "Wire", title = "WIRE SPLICE", subtitle = "Bank · Terminal 1", wires = 4, seconds = 20, mistakes = 3 },
	BankTerminal2 = { kind = "Memory", title = "PATTERN MEMORY", subtitle = "Bank · Terminal 2", rounds = { 3, 4, 5, 6 }, mistakes = 3 },
	BankVault = { kind = "Fingerprint", title = "FINGERPRINT MATCH", subtitle = "Bank · Vault door", seconds = 30, mistakes = 2 },
	CasinoComputer2 = { kind = "Wire", title = "WIRE SPLICE", subtitle = "Casino · Security computer 2", wires = 5, seconds = 18, mistakes = 3 },
	CasinoComputer3 = { kind = "Memory", title = "PATTERN MEMORY", subtitle = "Casino · Security computer 3", rounds = { 4, 5, 6 }, mistakes = 3 },
})

------------------------------------------------------------------------------------------------ pure (HeistPuzzles_Test)
local function shuffle(list: { any }, rng: Random): { any }
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

-- Wire splice: `count` colours in a random order down the left, the same colours in another order down the right.
function HeistPuzzles.makeWire(count: number, rng: Random)
	local colors = {}
	for i = 1, math.clamp(count, 2, #HeistPuzzles.COLORS) do
		colors[i] = HeistPuzzles.COLORS[i]
	end
	local left = shuffle(table.clone(colors), rng)
	local right = shuffle(table.clone(colors), rng)
	local guard = 0
	while table.concat(left) == table.concat(right) and guard < 20 do -- never straight across
		shuffle(right, rng)
		guard += 1
	end
	return { left = left, right = right, done = {} :: { [number]: number } }
end

-- Wire left[l] to socket right[r]: "ok", "solved" (the last one), "wrong" (another colour), "taken" (either end is
-- wired already) or "bad" (no such wire).
function HeistPuzzles.judgeWire(state, l: number, r: number): string
	if typeof(l) ~= "number" or typeof(r) ~= "number" or not state.left[l] or not state.right[r] then
		return "bad"
	end
	if state.done[l] then
		return "taken"
	end
	for _, wired in state.done do
		if wired == r then
			return "taken"
		end
	end
	if state.left[l] ~= state.right[r] then
		return "wrong"
	end
	state.done[l] = r
	local wired = 0
	for _ in state.done do
		wired += 1
	end
	return if wired == #state.left then "solved" else "ok"
end

-- Pattern memory: `length` pads (1 to PADS), never the same pad twice in a row.
function HeistPuzzles.makePattern(length: number, rng: Random): { number }
	local pattern = {}
	for i = 1, length do
		local pad = rng:NextInteger(1, HeistPuzzles.PADS)
		while pad == pattern[i - 1] do
			pad = rng:NextInteger(1, HeistPuzzles.PADS)
		end
		pattern[i] = pad
	end
	return pattern
end

function HeistPuzzles.makeMemory(rounds: { number }, rng: Random)
	return { rounds = rounds, round = 1, seq = HeistPuzzles.makePattern(rounds[1], rng), pos = 1 }
end

-- A pad press: "ok", "wrong" (back to the start of this round's pattern), "round" (the round is done and the next
-- pattern is made) or "solved" (the last round is done).
function HeistPuzzles.judgePress(state, pad: number, rng: Random): string
	if pad ~= state.seq[state.pos] then
		state.pos = 1
		return "wrong"
	end
	if state.pos < #state.seq then
		state.pos += 1
		return "ok"
	end
	if state.round >= #state.rounds then
		return "solved"
	end
	state.round += 1
	state.seq = HeistPuzzles.makePattern(state.rounds[state.round], rng)
	state.pos = 1
	return "round"
end

-- Fingerprint match: a target print and two decoys, each drawn by the client from ridge rings: core (cx, cy as
-- fractions of the 200 x 240 print), ring growth (sx, sy px a ring: tall ovals, sy 1.3 to 1.6 times sx, so the tilt
-- shows), tilt (degrees), ring count. A decoy differs from the target by at least 30 degrees of tilt or 2.5 px of ring
-- spacing (seen in play: a near-round print looked the same at any tilt). PIECES square views (90 x 90 at x, y): PICK
-- from the target at different spots, the rest from the decoys, shuffled.
local WINDOWS = { { 0, 0 }, { 110, 0 }, { 0, 75 }, { 110, 75 }, { 0, 150 }, { 110, 150 }, { 55, 40 }, { 55, 110 } }
local function makePrint(rng: Random)
	local sx = rng:NextNumber(6.5, 11)
	return {
		cx = rng:NextNumber(0.38, 0.62),
		cy = rng:NextNumber(0.38, 0.58),
		sx = sx,
		sy = sx * rng:NextNumber(1.3, 1.6),
		tilt = rng:NextNumber(-40, 40),
		rings = 11,
	}
end
function HeistPuzzles.printsDiffer(a, b): boolean
	return math.abs(a.tilt - b.tilt) >= 30 or math.abs(a.sx - b.sx) >= 2.5
end
function HeistPuzzles.makeFingerprint(rng: Random)
	local target = makePrint(rng)
	local decoys = {}
	local guard = 0
	while #decoys < 2 and guard < 200 do
		guard += 1
		local candidate = makePrint(rng)
		if HeistPuzzles.printsDiffer(candidate, target) and (decoys[1] == nil or HeistPuzzles.printsDiffer(candidate, decoys[1])) then
			table.insert(decoys, candidate)
		end
	end
	local windows = shuffle(table.clone(WINDOWS), rng)
	local pieces = {}
	for i = 1, HeistPuzzles.PIECES do
		local from = if i <= HeistPuzzles.PICK then 0 elseif i <= HeistPuzzles.PICK + 2 then 1 else 2
		pieces[i] = { from = from, x = windows[i][1], y = windows[i][2] }
	end
	shuffle(pieces, rng)
	local answer = {}
	for i, piece in pieces do
		if piece.from == 0 then
			answer[i] = true
		end
	end
	return { target = target, decoys = decoys, pieces = pieces, answer = answer }
end

-- PICK distinct piece numbers: "solved" when they are exactly the target's pieces, "wrong" otherwise, "bad" when
-- malformed.
function HeistPuzzles.judgePicks(state, picks: any): string
	if typeof(picks) ~= "table" or #picks ~= HeistPuzzles.PICK then
		return "bad"
	end
	local seen = {}
	for _, i in picks do
		if typeof(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > #state.pieces or seen[i] then
			return "bad"
		end
		seen[i] = true
	end
	for i in seen do
		if not state.answer[i] then
			return "wrong"
		end
	end
	return "solved"
end

-- What the client draws for a fingerprint: the target and each piece's print and view (never which pieces match).
local function fingerprintView(state)
	local prints = { [0] = state.target, [1] = state.decoys[1], [2] = state.decoys[2] }
	local pieces = {}
	for i, piece in state.pieces do
		pieces[i] = { print = prints[piece.from], x = piece.x, y = piece.y }
	end
	return { target = state.target, pieces = pieces }
end

------------------------------------------------------------------------------------------------ attempts
type Attempt = {
	id: number,
	player: Player,
	preset: any,
	host: BasePart,
	reach: number,
	deadline: number?,
	mistakes: number,
	state: any,
	watchUntil: number,
	windowStart: number,
	windowCount: number,
	onSolved: (Player) -> (),
	stillValid: ((Player) -> boolean)?,
}

local attempts: { [Player]: Attempt } = {}
local nextId = 0
local rng = Random.new()
local remote: RemoteEvent? = nil

local function getRemote(): RemoteEvent
	if remote then
		return remote
	end
	local folder = ReplicatedStorage:WaitForChild("HeistShared"):WaitForChild("Remotes")
	local found = folder:FindFirstChild("HeistPuzzle")
	if not (found and found:IsA("RemoteEvent")) then
		found = Instance.new("RemoteEvent")
		found.Name = "HeistPuzzle"
		found.Parent = folder
	end
	remote = found :: RemoteEvent
	return remote :: RemoteEvent
end

local function near(a: Attempt): boolean
	local character = a.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid and humanoid.Health > 0 and a.host.Parent) then
		return false
	end
	return (root.Position - a.host.Position).Magnitude <= a.reach + HeistPuzzles.REACH_ALLOWANCE
end

-- Ends an attempt: "solved", "failed", "timeout", "closed" or "away". The client closes its screen on it.
local function finish(a: Attempt, result: string)
	if attempts[a.player] ~= a then
		return
	end
	attempts[a.player] = nil
	getRemote():FireClient(a.player, "close", { id = a.id, result = result })
	if result == "solved" then
		local ok, err = pcall(a.onSolved, a.player)
		if not ok then
			warn("[HeistPuzzles] onSolved failed: " .. tostring(err))
		end
	end
end

local function mistake(a: Attempt): boolean -- true when that was the last one allowed
	a.mistakes += 1
	if a.mistakes >= a.preset.mistakes then
		finish(a, "failed")
		return true
	end
	return false
end

local function watchTime(seq: { number }, lead: number?, step: number?): number
	return os.clock() + (lead or HeistPuzzles.WATCH_LEAD) + #seq * (step or HeistPuzzles.WATCH_STEP)
end

-- Opens `presetName` (PRESETS) for `player` at `host` (reach: its prompt's MaxActivationDistance). onSolved(player) runs
-- once if it is solved; stillValid(player) is asked every CHECK_EVERY seconds (false closes it). False when the player
-- already has an attempt open or the preset is unknown.
-- A crew member helping (2026-12-10, crew AI pass; picker "Heist roles"): Crew.CrewService sets `helper`, which names a
-- following Hacker or Thief near the player and sends it to stand by the puzzle; the attempt then gets HELP_SECONDS
-- more (a timed one: HELP_SHARE of its time, at least that) and one more mistake, and says who is helping.
HeistPuzzles.helper = nil :: ((Player, BasePart) -> string?)?
HeistPuzzles.HELP_SECONDS = 8
HeistPuzzles.HELP_SHARE = 0.5

function HeistPuzzles.start(player: Player, presetName: string, host: BasePart, onSolved: (Player) -> (), stillValid: ((Player) -> boolean)?): boolean
	local preset = HeistPuzzles.PRESETS[presetName]
	if not preset or attempts[player] then
		return false
	end
	local helperName = nil
	if HeistPuzzles.helper then
		local ok, name = pcall(HeistPuzzles.helper, player, host)
		helperName = if ok then name else nil
	end
	if helperName then
		preset = table.clone(preset)
		preset.mistakes += 1
		if preset.seconds then
			preset.seconds += math.max(HeistPuzzles.HELP_SECONDS, math.floor(preset.seconds * HeistPuzzles.HELP_SHARE))
		end
		preset.subtitle = `{preset.subtitle} · {helperName} is helping`
	end
	local prompt = host:FindFirstChildWhichIsA("ProximityPrompt", true)
	nextId += 1
	local a: Attempt = {
		id = nextId,
		player = player,
		preset = preset,
		host = host,
		reach = if prompt then prompt.MaxActivationDistance else 12,
		deadline = if preset.seconds then workspace:GetServerTimeNow() + preset.seconds else nil,
		mistakes = 0,
		state = nil,
		watchUntil = 0,
		windowStart = 0,
		windowCount = 0,
		onSolved = onSolved,
		stillValid = stillValid,
	}
	local data
	if preset.kind == "Wire" then
		a.state = HeistPuzzles.makeWire(preset.wires, rng)
		data = { left = a.state.left, right = a.state.right }
	elseif preset.kind == "Memory" then
		a.state = HeistPuzzles.makeMemory(preset.rounds, rng)
		a.watchUntil = watchTime(a.state.seq, HeistPuzzles.WATCH_LEAD_FIRST)
		data = { round = 1, rounds = #preset.rounds, seq = a.state.seq }
	else
		a.state = HeistPuzzles.makeFingerprint(rng)
		data = fingerprintView(a.state)
	end
	attempts[player] = a
	getRemote():FireClient(player, "open", {
		id = a.id,
		kind = preset.kind,
		title = preset.title,
		subtitle = preset.subtitle,
		deadline = a.deadline,
		mistakes = preset.mistakes,
		data = data,
	})
	return true
end

function HeistPuzzles.isBusy(player: Player): boolean
	return attempts[player] ~= nil
end

-- Test seam (2026-12-16, the robbery playtest): a player's live attempt state (for the fingerprint, `.answer[i]` marks
-- the right pieces) for a server test script to solve a puzzle through the real GUI. Server only: no remote sends it.
function HeistPuzzles.peek(player: Player): any?
	local a = attempts[player]
	return a and a.state
end

function HeistPuzzles.cancel(player: Player)
	local a = attempts[player]
	if a then
		finish(a, "closed")
	end
end

local function onInput(player: Player, kind: unknown, id: unknown, x: unknown, y: unknown)
	local a = attempts[player]
	if not a or id ~= a.id then
		return
	end
	if kind == "close" then
		finish(a, "closed")
		return
	end
	local now = os.clock()
	if now - a.windowStart >= 1 then
		a.windowStart, a.windowCount = now, 0
	end
	a.windowCount += 1
	if a.windowCount > HeistPuzzles.INPUTS_PER_SECOND then
		return
	end
	if not near(a) then
		finish(a, "away")
		return
	end
	if a.deadline and workspace:GetServerTimeNow() > a.deadline then
		finish(a, "timeout")
		return
	end
	local remoteEvent = getRemote()
	local pk = a.preset.kind
	if pk == "Wire" and kind == "wire" then
		local result = HeistPuzzles.judgeWire(a.state, x :: number, y :: number)
		if result == "solved" then
			remoteEvent:FireClient(player, "update", { id = a.id, result = "ok", l = x, r = y })
			finish(a, "solved")
		elseif result == "ok" then
			remoteEvent:FireClient(player, "update", { id = a.id, result = "ok", l = x, r = y })
		elseif result == "wrong" then
			if not mistake(a) then
				remoteEvent:FireClient(player, "update", { id = a.id, result = "wrong", l = x, r = y, mistakes = a.mistakes })
			end
		end
	elseif pk == "Memory" and kind == "pad" then
		if now < a.watchUntil - 0.1 or typeof(x) ~= "number" then
			return -- still showing the pattern
		end
		local result = HeistPuzzles.judgePress(a.state, x :: number, rng)
		if result == "solved" then
			finish(a, "solved")
		elseif result == "round" or result == "wrong" then
			if result == "wrong" and mistake(a) then
				return
			end
			local slow = result == "wrong"
			a.watchUntil = watchTime(a.state.seq, nil, if slow then HeistPuzzles.WATCH_STEP_SLOW else nil)
			remoteEvent:FireClient(player, "update", {
				id = a.id,
				result = result,
				round = a.state.round,
				seq = a.state.seq,
				mistakes = a.mistakes,
				slow = slow,
			})
		end
	elseif pk == "Fingerprint" and kind == "check" then
		local result = HeistPuzzles.judgePicks(a.state, x)
		if result == "solved" then
			finish(a, "solved")
		elseif result == "wrong" then
			if not mistake(a) then
				remoteEvent:FireClient(player, "update", { id = a.id, result = "wrong", mistakes = a.mistakes })
			end
		end
	end
end

local started = false
function HeistPuzzles.startService()
	if started then
		return
	end
	started = true
	getRemote().OnServerEvent:Connect(onInput)
	Players.PlayerRemoving:Connect(function(player)
		attempts[player] = nil
	end)
	local last = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - last < HeistPuzzles.CHECK_EVERY then
			return
		end
		last = now
		local serverNow = workspace:GetServerTimeNow()
		for _, a in attempts do
			if a.deadline and serverNow > a.deadline then
				finish(a, "timeout")
			elseif not near(a) then
				finish(a, "away")
			elseif a.stillValid and not a.stillValid(a.player) then
				finish(a, "closed")
			end
		end
	end)
end

return HeistPuzzles

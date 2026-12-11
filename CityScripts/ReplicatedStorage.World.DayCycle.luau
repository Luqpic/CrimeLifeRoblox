--!strict
-- The day and night cycle's clock (2026-12-11; the developer: "add a day and night cycle with a GUI of it at the same
-- row as the roblox menu"; picks "Living sky", "24 min, short night"). A full day lasts LENGTH seconds: the day
-- (06:00 to 18:00, sunrise and sunset included) takes DAY_SHARE of it, the night (18:00 to 06:00) the rest. Every
-- client works the clock out from Workspace:GetServerTimeNow() and Workspace's DayOffset attribute (a phase, 0 to 1),
-- so nothing is sent each frame and every client agrees. ServerScriptService.DayCycleStart sets DayOffset when a server
-- starts (START_CLOCK); the admin panel's SKIP TIME moves it to the next mark.
local DayCycle = {}

DayCycle.LENGTH = 24 * 60
DayCycle.DAY_SHARE = 2 / 3
DayCycle.START_CLOCK = 7.5
DayCycle.MARKS = { 6, 12, 18, 0 } -- sunrise, noon, sunset, midnight
DayCycle.LAMPS_ON = 18.35 -- street lamps from dusk ...
DayCycle.LAMPS_OFF = 5.65 -- ... to dawn

-- a phase through the cycle (0 to 1) to clock hours (0 to 24)
function DayCycle.clockOf(phase: number): number
	phase %= 1
	if phase < DayCycle.DAY_SHARE then
		return 6 + phase / DayCycle.DAY_SHARE * 12
	end
	return (18 + (phase - DayCycle.DAY_SHARE) / (1 - DayCycle.DAY_SHARE) * 12) % 24
end

function DayCycle.phaseOf(clock: number): number
	local fromSix = (clock - 6) % 24
	if fromSix < 12 then
		return fromSix / 12 * DayCycle.DAY_SHARE
	end
	return DayCycle.DAY_SHARE + (fromSix - 12) / 12 * (1 - DayCycle.DAY_SHARE)
end

function DayCycle.clockAt(serverTime: number, offset: number): number
	return DayCycle.clockOf(serverTime / DayCycle.LENGTH + offset)
end

-- the DayOffset that puts the clock at `clock` at `serverTime`
function DayCycle.offsetFor(serverTime: number, clock: number): number
	return (DayCycle.phaseOf(clock) - serverTime / DayCycle.LENGTH) % 1
end

-- the next mark at least half an hour ahead of `clock`
function DayCycle.nextMark(clock: number): number
	local best, bestGap = DayCycle.MARKS[1], math.huge
	for _, mark in DayCycle.MARKS do
		local gap = (mark - clock) % 24
		if gap < 0.5 then
			gap += 24
		end
		if gap < bestGap then
			best, bestGap = mark, gap
		end
	end
	return best
end

function DayCycle.lampsOn(clock: number): boolean
	return clock >= DayCycle.LAMPS_ON or clock < DayCycle.LAMPS_OFF
end

-- "6:30 AM"
function DayCycle.format(clock: number): string
	local minutes = math.floor((clock % 24) * 60)
	local h, m = minutes // 60, minutes % 60
	local h12 = if h % 12 == 0 then 12 else h % 12
	return string.format("%d:%02d %s", h12, m, if h < 12 then "AM" else "PM")
end

return DayCycle

--!strict
-- One server-side signal for what happens to a player in a robbery (2026-11-30, for the first-score guide):
-- ("started", location, player) when they trigger it, ("bag", location, player, amount) when their bag changes,
-- ("banked", location, player, amount) when it banks. Fired by Heist.Services.LocationServer; listeners must not yield.
-- "banked" also hands on what this player had banked there before in the same robbery (2026-12-23: one robbery is one job,
-- however many trips, the last of them after it shut): `fresh(location)` starts the count again when the place is robbed anew.
-- ("atm", "Street", player, amount) when a street ATM pays (CityMap.StreetATMs). `codes[location]` reads that place's
-- safe code (set by HeistServer and NewsStationServer; Professor tells it, Crew.CrewAbilities).
local event = Instance.new("BindableEvent")

local HeistEvents = {}
HeistEvents.codes = {} :: { [string]: () -> string? }

local banked: { [string]: { [any]: number } } = {} -- location -> player -> dollars in this robbery

-- Counts `amount` and returns what was there before it.
function HeistEvents._count(location: string, player: any, amount: number): number
	local here = banked[location] or setmetatable({}, { __mode = "k" }) :: any
	banked[location] = here
	local before = here[player] or 0
	here[player] = before + amount
	return before
end

function HeistEvents.fire(kind: string, location: string, player: Player, amount: number?)
	event:Fire(kind, location, player, amount, if kind == "banked" then HeistEvents._count(location, player, tonumber(amount) or 0) else 0)
end

function HeistEvents.fresh(location: string)
	banked[location] = nil
end

function HeistEvents.connect(fn: (string, string, Player, number?, number?) -> ()): RBXScriptConnection
	return event.Event:Connect(fn)
end

return HeistEvents

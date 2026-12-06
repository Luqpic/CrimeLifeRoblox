--!strict
-- One server-side signal for what happens to a player in a robbery (2026-11-30, for the first-score guide):
-- ("started", location, player) when they trigger it, ("bag", location, player, amount) when their bag changes,
-- ("banked", location, player, amount) when it banks. Fired by Heist.Services.LocationServer; listeners must not yield.
-- ("atm", "Street", player, amount) when a street ATM pays (CityMap.StreetATMs). `codes[location]` reads that place's
-- safe code (set by HeistServer and NewsStationServer; Professor tells it, Crew.CrewAbilities).
local event = Instance.new("BindableEvent")

local HeistEvents = {}
HeistEvents.codes = {} :: { [string]: () -> string? }

function HeistEvents.fire(kind: string, location: string, player: Player, amount: number?)
	event:Fire(kind, location, player, amount)
end

function HeistEvents.connect(fn: (string, string, Player, number?) -> ()): RBXScriptConnection
	return event.Event:Connect(fn)
end

return HeistEvents

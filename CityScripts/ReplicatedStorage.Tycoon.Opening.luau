--!strict
-- The guided opening, pure: what the player has done (marks) and how much stands (count) decide the one goal on screen.
-- Marks: crate (the free first roll was given), mate (it was rolled), scrap (first part crushed), press, car (a stolen car
-- brought home), robbery (a robbery brought home).
local Opening = {}

-- (on the plot: its Frame times these) the free crate, left of the way from the start to the wreck, and where the cab's
-- passenger ends up
Opening.CRATE = Vector3.new(243.5 - 180.5, 0.3, 12.5 - 150)
Opening.DROP = Vector3.new(264 - 180.5, 0.3, 32.8 - 150)
Opening.DRIVE_IN = 3.9 -- s from the gate to the stop
Opening.PACE = 15 -- studs a second from the cab

Opening.RIDE_AT = 5 -- buys before the first trip
Opening.ROBBERY_AT = 12 -- buys before the first robbery
Opening.OVER_AT = 16 -- buys at which the opening ends even without one, and with it the shield and the short HUD: nobody stays
-- untouchable by never robbing

-- The path from the cab's back door to DROP (plot coordinates), and how long the whole way in takes.
Opening.OUT = Vector3.new(272 - 180.5, 0.3, 25.5 - 150)
function Opening.cabSeconds(): number
	return Opening.DRIVE_IN + (Opening.DROP - Opening.OUT).Magnitude / Opening.PACE
end

export type Marks = { [string]: boolean }

function Opening.goal(marks: Marks, count: number): string?
	if marks.robbery or count >= Opening.OVER_AT then
		return nil
	elseif not marks.mate then
		return "roll"
	elseif not marks.scrap and count == 0 then
		return "scrap"
	elseif count < Opening.RIDE_AT then
		return "buy"
	elseif not marks.car and count < Opening.ROBBERY_AT then
		return "ride"
	elseif count < Opening.ROBBERY_AT then
		return "buy"
	end
	return "robbery"
end

return Opening

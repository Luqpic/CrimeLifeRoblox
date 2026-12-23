--!strict
-- The guided opening, pure: what the player has done (marks) and how much stands (count) decide the one goal on screen.
-- Marks: scrap (first part crushed), press, mate (the first recruit came), car (a stolen car brought home), robbery (a robbery brought home).
local Opening = {}

Opening.RIDE_AT = 5 -- buys before the first trip
Opening.ROBBERY_AT = 12 -- buys before the first robbery
Opening.OVER_AT = 16 -- buys at which the opening ends even without one, and with it the shield and the short HUD: nobody stays
-- untouchable by never robbing

export type Marks = { [string]: boolean }

function Opening.goal(marks: Marks, count: number): string?
	if marks.robbery or count >= Opening.OVER_AT then
		return nil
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

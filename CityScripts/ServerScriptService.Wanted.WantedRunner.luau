-- Starts WantedService and steps its drain twice a second (police and wanted, Task 1, 2026-11-17).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Constants = require(ReplicatedStorage.Wanted.Constants)
local WantedService = require(script.Parent.WantedService)

WantedService.start()
-- Police squads for wanted players, and the seen provider (Task 2).
require(script.Parent.PoliceDispatcher).start()
-- Road patrols (2026-11-20).
require(script.Parent.PolicePatrols).start()
-- Described deaths for the death screen, and arrests at low stars (2026-12-03).
require(script.Parent.DeathCause).start()
require(script.Parent.Arrests).start()

while true do
	task.wait(1 / Constants.SEEN_CHECK_HZ)
	-- One error must not end the drain for the rest of the server's life.
	local ok, err = pcall(WantedService._step)
	if not ok then warn("[WantedRunner] step failed: " .. tostring(err)) end
end

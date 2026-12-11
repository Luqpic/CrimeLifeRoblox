-- Starts the day and night cycle's clock (2026-12-11): a new server begins at DayCycle.START_CLOCK (07:30, the
-- morning). Clients read Workspace's DayOffset with the server time (ReplicatedStorage.World.DayCycle); the admin
-- panel's SKIP TIME moves it.
local Workspace = game:GetService("Workspace")
local DayCycle = require(game:GetService("ReplicatedStorage"):WaitForChild("World"):WaitForChild("DayCycle"))

Workspace:SetAttribute("DayOffset", DayCycle.offsetFor(Workspace:GetServerTimeNow(), DayCycle.START_CLOCK))

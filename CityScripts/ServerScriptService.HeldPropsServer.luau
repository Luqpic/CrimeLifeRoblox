--!strict
-- Players' hand props during robbery clips (2026-12-08; StarterPlayerScripts.InteractionAnimations asks): one prop at a
-- time from PLAYER_PROPS, or none. Cosmetic only. Checked: a known name or nil, a live character; attaching is rate
-- limited, letting go never is (a dropped clear would leave the prop in the hand).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeldProps = require(ReplicatedStorage:WaitForChild("HeldProps"))

local PLAYER_PROPS = { Cash = true, IdCard = true, C4 = true, Phone = true }
local CAPACITY, REFILL = 4, 2 -- attaches: a burst of 4, then 2 a second

local buckets: { [Player]: { tokens: number, at: number } } = {}

local function allow(player: Player): boolean
	local now = os.clock()
	local bucket = buckets[player]
	if not bucket then
		bucket = { tokens = CAPACITY, at = now }
		buckets[player] = bucket
	end
	bucket.tokens = math.min(CAPACITY, bucket.tokens + (now - bucket.at) * REFILL)
	bucket.at = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

ReplicatedStorage.HeldProps:WaitForChild("Request").OnServerEvent:Connect(function(player: Player, name: unknown)
	if name ~= nil and not (type(name) == "string" and PLAYER_PROPS[name]) then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	HeldProps.clear(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if name and humanoid and humanoid.Health > 0 and allow(player) then
		HeldProps.attach(character, name :: string)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	buckets[player] = nil
end)

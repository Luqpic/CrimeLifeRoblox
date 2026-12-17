--!strict
-- Starts this client's combat audio (Combat.CombatAudio, 2026-12-17 later): the server's cues (block, parry, explosions),
-- others' reloads, this player's hurt and low-health sounds, the downed bodies' moans, the volume sliders.
require(game:GetService("ReplicatedStorage"):WaitForChild("Combat"):WaitForChild("CombatAudio")).start()

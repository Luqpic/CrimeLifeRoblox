---
type: batch
tags: [batch, police, heists, wanted, npc-ai, ui, camera, world]
updated: 2026-11-21
sources: ["90 Reference/Original Prompts/Tycoon/2026-11-21 Vault Police Realistic Heat Quest HUD Wall Patrols Sneak Camera Cleanup Underworld.md", "CityMerge/after-import.md (2026-11-21 second block)"]
---

# 2026-11-21 Vault Police Realistic Heat Quest HUD Patrols Sneak Camera Cleanup Underground

Crimelife City, cloud place "Crimelife Tycoon". Saved as place versions 108 and 110, never published.

## Asked for
Verbatim: [[2026-11-21 Vault Police Realistic Heat Quest HUD Wall Patrols Sneak Camera Cleanup Underworld]]. More police in the Bank vault; realistic stars (stores 2 to 3 by police kills, the Bank 4 to 5, robbing every place must not leave 5); the side HUD shows active quests; armed police walked through a lobby wall; patrols nearer the colourful buildings all over the map; sneak attacks on police too; an eye bar for sneak visibility over the vignette; a camera that glides (aim, third to first person) with no cuts; remove the stuff outside the map; no underworld view underground.

Picker answers: rob stars "Alarm floor + kills"; street stars "Biggest robbery sets cap"; vault cops "Waves into the gold room"; quest HUD "Right side, under stars"; cop sneak "Heat only if seen"; eye bar "Above crosshair, crouched"; glide "Quick 0.2 s"; cleanup "Archive in ServerStorage"; underground "Seal it in"; patrol walk "Hug buildings, whole map".

## What changed
- **Realistic heat** (`Wanted.Constants`, `Wanted.WantedService`). `ALARM_LEVELS` Gas2Go / SlowFoods / NewsStation 2, Bank 4 (were 1, 1, 2, 3). A wanted spell (heat above 0) is capped: `STREET_HEAT_CAP` 3, raised by an alarm to the place's `HEAT_CAPS` (stores 3, Bank 5) and kept until the spell ends (`capOf`; `WantedService.capOf(player)`); an admin's `setStars` may go past it. A police kill makes heat at least `POLICE_KILL_FLOOR` 1, else adds `POLICE_KILL_HEAT` 0.25 (was +1): about four kills earn a robbery's last star. A non-lethal hit on police adds nothing (was +0.25; `POLICE_HIT_HEAT`, `HIT_MERGE_WINDOW` and the per-officer hit merge removed).
- **Gold room police** (`Heist.Services.HeistPolice`, `HeistShared.Config`, `HeistServer`, Edit). A third plan `Config.HeistPoliceGold` (Police, 3 at the vault door's opening, +2 every 60 s, at most 6, steered like the timed plan) stands up at `HeistMarkers.HeistPoliceGoldSpawn1..3`, just inside the vault door (floor y -98), each carrying its Edit rig; `OnVaultOpened` starts the vault and gold plans.
- **Armed police through the lobby wall** (`Enemy.Scripts.EnemyMoves`). Cause: `measureLedge` probes 0.7 studs past the wall it faces for a top; next to a wall taller than CLIMB_MAX with a planter behind it, the probe found the planter top (2.5 studs) and called it a vault, and `goOver` tweened the anchored body up and through the wall (the lobby wall with the two potted palms). Now the way over must be open at the top's height (a level ray from the knee's x, z to the top). In Edit, 202 spots on the Bank's upper floor read as a vault or climb through a wall before; none after.
- **Patrols by the buildings** (`Wanted.PolicePatrols`, `Wanted.Constants`). A leg end or a patrol's spawn is walk ground between `PATROL_WALL_GAP` 3 and `PATROL_BUILDING_NEAR` 6 studs from a building (12 and no gap before); patrols stand up anywhere in the city (the footpaths' extent), out of every player's sight, and are no longer removed for being far from the players (`PATROL_SPAWN_MIN/MAX/PATHS`, `PATROL_FAR` gone).
- **Sneak attacks on police** (`Enemy.Scripts.Finishers`, `CombatActions`, `Heist.Components.GuardPost`, `Wanted.WantedService`, `PoliceDispatcher`, `Witnesses`). `Finishers.unaware(ai, model)`: an EnemyAI with no target or searching (lost sight), a heist guard (GuardPost, no EnemyAI: the server refused every guard before) without `Aware`; GuardPost publishes `Aware` and does nothing while `TakenDown`; the client prompt also offers a searching enemy (`AIState` Search). A takedown on police counts as a police kill only when a witness or another officer sees it (`seenBy(player, except)`: `PoliceDispatcher.isSeen` and `Witnesses.guardSees` take an `except`, the victim).
- **Quest tracker** (new LocalScript `StarterPlayerScripts.QuestTracker`). Under the wanted star meter (top centre +160 px, moves up while the meter is hidden, left of centre on a small screen): each accepted or ready quest (at most 3, lowest level first) as a dark plate with its name, "Defeat Thugs  3 / 10" and a lime bar; ready: a tick and "Done! Return to the officer"; handed in: fades out. Hidden with a full-screen panel. Reads only the `Quest_*` player attributes.
- **Eye bar** (Edit `StarterGui.StealthVignette.EyeBar`, `StealthVignetteController`). An eye and a 64 px bar 32 px above the crosshair, shown while crouched. Every 0.1 s: the nearest enemy, cop or guard (tag Enemy) facing you with a clear line (`RespectCanCollide`), empty at twice your `StealthRange`, full at it; white, amber from half, red inside the range.
- **Camera glides** (`Modules.CameraAuthority`, `Blaster.Scripts.ShoulderCamera`, `ViewModelController`). Tweens 0.3 s -> 0.2 s; `CameraAuthority.glideZoom(to, done)` walks a pinned zoom limit ("Glide", above every source) instead of the camera's jump; the shoulder view's aim offset blends over 0.2 s (it jumped); `ShoulderCamera.leave(done)` glides the zoom to 0.5 and the offset out before first person locks (V); an equip in first person glides in (drawn as third person until it arrives, `glidingIn`); an unequip glides out to 10 studs (was pinned for one frame); the shoulder blend in 0.35 -> 0.2 s.
- **Cleanup** (Edit). Everything wholly south of the city's border fence (z < 751 by extent: the old FPS test ground round the origin) and the spare Plot7 / Plot8 moved to `ServerStorage.OutsideMapArchive` (folders named for where each came from, attribute `ArchivedFrom`): 106 units, 1,679 parts (Dev with FpsMap, DevSpawn (disabled) and the old OverheadGui template, Targets (7 range targets), Map.Loose 35, Map.City.Props 17, nature 15, Roads 7, Lights 2, Advertisement 1, Map.Props 3, Plots 2). Kept: `Ground.Baseplate` (2048 studs, reaches z 1024: ground under the city's south strip, used by a police spawn test), a billboard on the fence line, the highway pillar footings and the sunken road bed at y -17.
- **Underground seal** (Edit `Workspace.Map.UndergroundShells.BankVault`). The Bank's underground was the only one (x 1312..1431, y -146..-42, z 2233..2637) and had no ceiling: 117 floor columns saw the sky, the rest the underside of the city. Six dark concrete slabs (ceiling at y -40, floor at -160 under the deepest zone, four walls, 6 studs clear of the vault; CanCollide and CanQuery on so the camera stays inside, CastShadow off so the light is as before).
- **Tests.** `WantedService_Test` (alarm levels, caps, kill floor, takedown seen or unseen, admin 5 stars), `Finishers_Test` (unaware), `EnemyMoves_Test` (no vault through a wall onto a planter), `HeistPoliceSpec` (the gold room plan).

## Decisions
- Kill heat: the first police kill makes 1 star, each after +0.25 (Claude's numbers inside the picker's rule).
- A cop searching for you counts as unaware for a takedown (Claude, from "sneak attack to polices too").
- The gold room markers stand just inside the vault door (Claude: no floor beside the walkway outside it).
- Cleanup boundary: the border fence's south edge; the baseplate stays.

## Verified
In Play and Edit, by read-back:
- Heat: a SlowFoods alarm 2 stars (cap 3), a Bank alarm 4 (cap 5).
- Gold room: 5 s after the vault opened, 3 officers within 20 studs of the door, all on the robber, beside the 4 armed police upstairs.
- Patrols, 40 s: 6 alive, every leg end 3 to 6 studs from a wall, 80 of 120 positions within 6 studs of a building, 7 map cells, up to 1,985 studs from the player.
- Takedown on a lobby guard accepted and the guard killed (1 star: other guards and clerks saw it).
- Quest tracker: two quests drawn under the stars (screenshot), the handed-in one faded out.
- Eye bar: hidden and far, empty and white; crouched at 0.8 x the range, full and red; hidden when standing.
- Camera: V from third to first glided 8.5 -> 0.5 studs over about 0.25 s, back out 0.5 -> 8.6 over about 0.2 s (Studio at about 15 fps); no client or server errors.
- Underground: from 705 floor spots, nothing past the shell or the vault up or in 8 rising directions (5,640 rays).
- Tests: city 407 / 407, heist 771 / 0.

## Not verified
- An unseen takedown on a patrol cop live (the unit test covers it; staged cops kept turning to gang members).
- The aim offset glide, the equip and unequip glides by eye; the eye bar's amber band live; phones and other players.
- A full Bank robbery with the gold room waves to the end.

## Left open
- The gacha Robux products still wait for the developer's approval of `open_cloud_invoke`.
- `ServerStorage.OutsideMapArchive` can be deleted once the developer is sure.

## Links
[[Current Work]] · [[Police and Wanted]] · [[Robbery Heists and Getaway]] · [[Enemies and Spawner]] · [[Camera Authority]] · [[HUD and UI Shell]] · [[Quests and Dialogue]] · [[City Map and Plots]] · [[Physics and Character Traps]]

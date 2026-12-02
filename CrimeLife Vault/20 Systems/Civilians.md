---
type: system
tags: [system, civilians, npc-ai, dialogue, animation]
updated: 2026-12-03
sources: ["70 Batches/2026-12-03 Eight Bug Fixes and Street Civilians.md", "CrimeLifeRoblox/CityScripts/ServerScriptService.Civilians.CivilianService.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Civilians.AvatarPool.luau", "CrimeLifeRoblox/CityScripts/StarterPlayer.StarterPlayerScripts.CivilianClient.luau"]
---

# Civilians

**Skills:** `roblox-npc-ai`, `roblox-characters-animation`, `roblox-game-systems` (add `roblox-text-chat` / `roblox-ui` for the talk)

Crimelife City only, since 2026-12-03 ([[2026-12-03 Eight Bug Fixes and Street Civilians]]).

## What it does
About 20 civilians live around the players. They have blocky avatars borrowed from real Roblox users (looks only), walk the footpaths, chat in pairs, wave and phone, and visit the robbery landmarks' counters. They say police-style bubble lines and talk on E (with tips). They react to crime: they cower in a robbed building, duck or put their hands up when aimed at (a hold-up drops cash), scatter from gunfire, phone the police on a player they saw (heat), and keep away from wanted players. Bystanders leave after a robbery. They can be killed (ragdoll); hurting one is a crime within 45 studs and a kill within 70, so others scatter and one may phone it in.

## Where it lives
- `ServerScriptService.Civilians.CivilianService` (ModuleScript): the one brain; `CivilianRunner` (Script) calls `start()`. Live civilians are under `Workspace.Civilians`, tagged `Civilian`, attributes `CivName`, `Mode`, `Scared`, `Calling`.
- `ServerScriptService.Civilians.AvatarPool`: 230 user ids (blocky Torso, arms and legs; dressed).
- `StarterPlayer.StarterPlayerScripts.CivilianClient`: the E talk (`TalkPrompt` on the root, `DialogModule` chat thread, `CivilianRemotes.Talking`).
- Shared hooks: `PolicePatrols.walkway / playerRoots / seenByAny`, `PoliceBrain.hasGun / canSee`, `Wanted.Sight`, `ShotResolver`'s `Shot` BindableEvent, `Admin.Hooks.cashDrop` (CashService), `PoliceClient` (bubbles; reports a gun on a civilian as `AimedAt`), `NpcFaces` (civilian faces), `canDamageHumanoid` (no NPC stray-shot damage), `DeathGrunt`, `RagdollController` (Corpse tag).
- Collision group `Civilians`, registered in the place: off with Civilians, Corpse, Ragdoll, CarrierLedge; on with Default.
- Test: `ServerStorage.UnitTest.Cases.Civilians_Test` (pool, no dash in lines, clip ids, queues).

## How it works
- **Spawn:** up to `MAX_CIVILIANS` 20 within `NEAR` 230 of a player; a footpath point 70 to 190 studs out and out of every player's sight; gone past `DESPAWN` 320 from all players. Templates are built ahead (40, one every 2 s) because avatar lookups are throttled. The look comes from `GetHumanoidDescriptionFromUserIdAsync` with the head made classic and the scale evened out. The username is never shown; a first name from a list is.
- **Modes:** normal (street legs 30 to 90 studs at walk 7, ambient clip at the leg's end, chat 15 %, landmark visit 30 % within 320), listen, talk, cower, duck, handsUp, flee, avoid, call, leave. Movement is pathfinding with the patrols' costs (`OpenLot` 3, `GangTurf` 40).
- **Visits:** `LANDMARKS` (SlowFoods, Bank, Gas2Go, NewsStation; the SlowFoods manager is skipped). A queue per staff member, 3.2 studs apart. Civilians walk to the last place and join on arrival; leaving moves the rest up. At the counter: the landmark's `counter` clips and its staff line. After: a spot 3 to 6 studs back and 4 to 7 aside (either side, played only once standing there), the landmark's `after` clips for 6 to 14 s, then out through the entrance.
- **Robbery:** on `LocationState` Active, civilians indoors (a roof within 30 studs above and staff within 45 studs) cower; calm ones within 70 of the entrance flee. On Cooldown, cowering ones leave.
- **Aimed at** (`PoliceClient` reports AimedAt): within 20 studs, hands up, and after 1.6 s a hold-up (cash 15 to 45 drops), then a phone call once the gun is off them; within 60 studs, duck, then flee 2.5 s after the aim is gone.
- **Shots and kills:** `Shot` within 80 studs makes civilians flee; one who saw a player's crime calls (6 s, +0.5 heat, cooldown 25 s) unless killed or held up first.
- **Fear:** 2 stars within 22 studs means walk off (avoid); 4 stars within 45 studs means run. Again after 15 s.
- **Lines:** `LINES` per mood and per landmark (and `staff<Landmark>` for the staff's answers), at most one bubble per civilian every 3 s, seen within 140 studs. Player-facing: no " - " (test).
- **Clips:** `CLIPS` (asset ids). Reactions (`scared`, `getDown`, `handsUp`, `phone`) play at Action2, the rest at Action; wave, point, cheer and laugh are one-shots. Locomotion is the player's own idle, walk, run and jump.

## Extend it
- A new landmark: a row in `LANDMARKS` (exit marker, staff to skip, `counter` and `after` clip keys) plus `LINES[loc]` and `LINES["staff" .. loc]`; the test checks the clips exist.
- New clips: add the id to `CLIPS`. The four reactions are interim until the Route C clips are approved: upload with `python3 Blender/_pipeline/upload_anims.py 4998611 --prefix Player_Civ` (the `.rbxmx` are built) and change only those four ids.
- More avatars: screen more ids in Studio (blocky parts, dressed) and append to `AvatarPool`.

## Watch out
- `require` from the Studio MCP gets its own module copy: count civilians in `Workspace.Civilians`, not through the module. [[Luau and Scripting Traps]]
- A landmark model's box includes its lot, trees and parking: never use it for "inside". [[Physics and Character Traps]]
- `LocationState` has no `<Loc>State` attribute until a location changes: read a missing one as Idle (the city map does). [[Luau and Scripting Traps]]
- The bubbles are always on top: Studio captures don't draw them; read the bubble's text instead. [[Billboard and World GUI Traps]]
- A queue place must be taken on arrival (one held from far away stalls everyone behind an empty counter).

## History
- 2026-12-03: built. [[2026-12-03 Eight Bug Fixes and Street Civilians]]

---
type: batch
tags: [batch, npc-ai, police, heists, combat, world, npc]
updated: 2026-11-20
sources: ["90 Reference/Original Prompts/Tycoon/2026-11-20 Bank Police Patrol Paths Vault Shots Knockback Faces Trees.md", "CityMerge/after-import.md (2026-11-20 night blocks)"]
---

# 2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces

Crimelife City, cloud place "Crimelife Tycoon". Saved as place versions 88 and 93, never published.

## Asked for
Verbatim: [[2026-11-20 Bank Police Patrol Paths Vault Shots Knockback Faces Trees]]. Bugs: the Bank heist's police and security guards stuck in the air and not moving; patrols should walk along buildings, not across the open platforms; shots blocked at the open vault door; the kill knockback not noticeable, it should be like OBT, from the part hit. Changes: police facing a criminal and a player take the criminal first, and criminals take police first; trees on the empty grass block beside the park, like the park; the NPCs all have the default animated face, give them a variety of faces.

Picker answers: knockback "OBT's numbers"; faces "Classic faces, random"; patrols "Footpaths by buildings"; trees "Same mix as the park".

## What changed
- **Bank guards** (`Heist.Components.GuardPost`, Edit `HeistMarkers`). The six `CoverPoint` and four `GuardPost` markers were invisible SOLID 2x1x2 blocks 2.7 studs above the vault floor: a gun guard walked to its cover point and stood on it (root 6.38 above the floor), the "stuck in the air". Made non-colliding (and CanTouch off) in Edit. In a robbery a gun guard held its cover and a Baton guard its post with nobody in sight: now, with no robber in sight for `ENGAGE_HOLD` 4 s, a guard walks a beat `ROBBERY_BEAT_RADIUS` 14 studs round its post at its own pace and gives its cover back (`_releaseCover`); a gun guard ending a burst moves to another free cover point with `COVER_SHIFT_CHANCE` 0.4 (`_shiftCover`); `_patrol(now, radius?, speed?)`. Its sight check is `ShotResolver.hasLineOfSight` (a plain ray stopped at the zone boxes). `GuardSpec`'s walk case now expects the beat in a robbery.
- **Vault shots** (`Blaster.Utility.castRays`, new mirror). The vault room's zone box (`HeistZones.VaultZone`) meets the corridor's (`BankVaultZone3`) exactly at the door, and a spherecast hits any queryable part, so a shot leaving the room stopped on the corridor's invisible box. 302 such parts in the city (zones, prompt anchors, spawn pads, `OpenCloseBarrier`). `solidcast`: a hit on an invisible (Transparency >= 0.95), non-collidable part that belongs to no humanoid is filtered and the cast runs again (`GHOST_PASSES` 8). Every player and NPC shot, the client's prediction and NPC sight route through it.
- **Kill knockback** (`Blaster.Scripts.ShotResolver`). OBT's death fling: `killPushFor(weapon, blow, maxHealth)` = 20 + 60 x clamp(blow / MaxHealth x 2, 0, 1) studs/s, the blow being the health the target had when this shot first hit it (`healthAtShot`, so a shotgun's volley counts whole); the body gets the full push (`BODY_SHARE` 0.75 -> 1), the hit part 1.6x, 35 % up; a `killPush` attribute still wins. The per-category table is gone.
- **Faction priority** (`Enemy.Scripts.EnemyAI`). `_findHostileNpc` runs first in `_findVisibleTarget`: a hostile NPC in sight beats any player, a squad's own included; Chase and Attack call `_preferHostileNpc` (every `FACTION_RECHECK` 0.5 s while on a player); a player's shot does not pull an NPC off a living hostile NPC it is fighting.
- **Patrol paths** (`Wanted.PolicePatrols`, `Wanted.Constants`, `EnemyAI`, Edit). A leg ends beside a building (`besideBuilding`: the ground a BaseBrick or footpath plate that is not an open platform, a `Map.City.Buildings` part within `PATROL_BUILDING_NEAR` 12 studs, none on the spot; `PATROL_LEG_SAMPLES` 300). A `PathfindingModifier` "OpenLot" sits on the 6 empty BaseBricks with both sides 20+ (the four plates round the spawn, 329x48, 73x86) and the 8 plots; patrol officers carry `config.pathCosts = { OpenLot = 25 }`, read by `EnemyAI:_computePath` (other enemies have no costs).
- **Second park** (Edit, `Map.City.nature.GrassBlockPark`). The empty Terrain grass block (x -395..-245, z 2275..2760) beside the park (x -605..-455) got the park's own models turned 180 degrees round the block's centre (x' = -848 - x, z' = 5036 - z, random yaw +-25): 4 LargeTree, 5 ThickTree, 5 PineTree2, 4 Rock, 11 bush clusters, 5 Palm_1. One pond (122 Terrain water columns, water to y 4) on 30 brown bed tiles (Ground, top y 2.1, no collision or queries) that hide a concrete `FootPaths.Part` slab (162x499, top y 2.0) under the block. The Thug and Offender spawn pads and the Level 1 Quest giver stand on this block: the ponds within 25 studs of them were taken out again (2 ponds, and 2 one-voxel specks).
- **NPC faces** (new `ServerScriptService.NpcFaces` + Script `NpcFacesRunner`, Edit). An NPC's default dynamic head (FaceControls) is hidden (Transparency 1, FaceControls removed; joints, hats, nameplate and hitbox stay) and a visual-only classic head is welded on (`ClassicHead`: Part 2x1x1 + Head SpecialMesh at the head's height, no collision, no queries, massless) with a `face` Decal from `FACES` (16 Roblox classic faces, image ids checked in Play). The runner dresses every NPC entering the Workspace with a random face (heads with `RandomFace` re-roll); player characters are skipped. All 60 NPCs in Edit (templates, Edit rigs, quest givers, civilians, supplier) were dressed in Edit.

## Decisions
- The guards' beat in a robbery and the cover shift are Claude's numbers (14 studs, 4 s, 40 %).
- Ghost parts are skipped in the one shared cast, not by editing 302 parts.
- Faces are classic decals on a welded classic head: a decal on the dynamic head mesh follows its UVs and showed a fragment (tried in Edit).
- The second park keeps the gang pads clear (no pond within 25 studs).

## Verified
In Play and Edit, by read-back:
- Bank guards: no robber in sight, the four walked 25 to 58 studs in 15 s; with the player in sight, 47 hits in 20 s, cover claims shifted (CoverPoint4 -> 3), roots at most 3.96 above the floor (before: 0.0 studs moved in 12 s, one standing 6.38 up).
- Vault: a cast from the vault room out through the open door stopped at z 2585.0 on `BankVaultZone3` before; after, it flies to z 2543.8 (a real wall); in Edit a zone2 -> zone3 cast reaches the real `Barrier`.
- Knockback on open ground: finishing shots at 15 hp threw the body 18.7, 22.9, 21.0 studs (before: an AUG kill 2.0); a 40 hp blow 18.4; a one-shot from full health 39.8 studs, 5.9 up, peak 92 studs/s.
- Faction priority: a cop shooting a wanted player turned to an Offender put in view within 2 s (0 degrees to it, 133 off the player); the Offender faced and shot the cop, 0 hits on the player.
- Patrols, 240 samples in 40 s: 160 beside a building, 53 on roads, 12 on open platforms, 15 other; 0 warnings.
- Second park: screenshots before and after; pond columns copied 329 of 329, then reworked; no water within 25 studs of a pad.
- Faces: in Play 37 NPCs dressed, 13 different faces, 0 animated heads left, the player's head untouched; shots at a dressed face still land on the NPC (an accessory Handle in front, as before).
- Tests: `FactionFights_Test` +1, `NpcFaces_Test` (2), `GuardSpec` changed; city 400 / 400, heist 767 / 0 (the 38 console warnings are the suites' deliberate failure cases).

## Not verified
- The second park and the classic faces as other players see them on phones (no device run); the 72 bed tiles and 34 models are not profiled.
- Patrols before the change were not measured with the same probe (only after).
- A Bank robbery from start to end with the new guard beat; the vault Armed Police and the obby waves were only seen moving.

## Left open
- The gacha Robux products still wait for the developer's approval of `open_cloud_invoke`.

## Links
[[Current Work]] · [[Robbery Heists and Getaway]] · [[Weapons and Blaster]] · [[Enemies and Spawner]] · [[Police and Wanted]] · [[City Map and Plots]] · [[Physics and Character Traps]] · [[Luau and Scripting Traps]]

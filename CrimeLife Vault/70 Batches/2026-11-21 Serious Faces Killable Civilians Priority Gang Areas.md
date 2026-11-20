---
type: batch
tags: [batch, npc-ai, police, heists, npc, faces, ragdoll]
updated: 2026-11-21
sources: ["90 Reference/Original Prompts/Tycoon/2026-11-20 Serious Faces Killable Civilians Grey NPCs Priority Gang Areas.md", "CityMerge/after-import.md (2026-11-21 block)"]
---

# 2026-11-21 Serious Faces Killable Civilians Priority Gang Areas

Crimelife City, cloud place "Crimelife Tycoon". Saved as place version 101, never published.

## Asked for
Verbatim: [[2026-11-20 Serious Faces Killable Civilians Grey NPCs Priority Gang Areas]]. The classic faces were too silly: police and criminals should look serious, angry or fearful; civilians neutral or happy, scared while robbed. Shop and bank NPCs can be killed, ragdoll like everyone, disappear when the robbery ends and are back alive at the next opening. The store and bank NPCs showed grey (no clothes or accessories). The mutual NPC priority backfired: police take players first, criminals still take police first. Patrols stay away from the gang areas. Criminals never leave their area but still attack from a distance.

Picker answers: faces "Reacts to the fight"; civilians "Heat only, no pay"; gang area "Their 70-stud wander circle"; patrol gap "Out of sight: 200 studs".

## What changed
- **Faces by mood** (`ServerScriptService.NpcFaces`). Four pools of classic face images, picked by eye on a test head from Roblox classic faces (calm) and free Creator Store decals (the rest): calm 7, serious 8, angry 7, scared 7. Each NPC draws one face per mood when it appears (`Face_<mood>` on the head) and shows the one for its mood. Fighters (a `Faction` attribute: gangs, police, guards) are serious, angry while they have a target (`Aware`), scared when `Wounded` or below 30 % health. Civilians (tagged `Witness`) are calm, scared while their place is robbed (`Scared`). Everyone else (quest givers, the supplier) is serious. It follows the `Aware`, `Wounded` and `Scared` attributes and `HealthChanged`. 60 NPCs re-dressed in Edit (39 fighters, 14 civilians, 7 others).
- **Grey civilians** (`SharedSystems.NPCSpawnManager`). The manager took each spawner's dressed Edit rig out of the world at boot but cloned the plain template, which has no clothes or accessories. Now it clones the rig (`_rigs[spawner]`); the template only for a spawner with no rig.
- **Robbed faces** (`SharedSystems.NPCReactionAnimator`, new mirror; `Heist.Components.FleeingManager`). `OnSessionStart` marks the NPC `Scared`, `Seal` calms a survivor. The SlowFoods Manager runs on `FleeingManager`, not the animator, so he got the same marks.
- **Killable civilians.** The `Invulnerable` tag came off the 14 civilian rigs and templates (Edit) and they carry `NoKillReward` (no cash, XP, quest or spraypaint credit; the usual +0.5 heat when a witness sees the kill). `NPCReactionAnimator` ragdolls through the shared `RagdollController` (the kill push throws the body like anyone's); settle-anchor 2.5 s -> 4 s; at `Seal` a dead NPC's body is destroyed (`NPCSpawnManager:Rearm` clones a fresh one at the next opening, as before). `FleeingManager`: `RagdollController.prepare` and a Died hook (`_die`: the path ends, the body unanchors and ragdolls); the Take Key prompt stays on his body; `_stop` no longer anchors a body; `Seal` destroys a dead Manager; a Manager killed before the alarm keeps his key on the body.
- **Priority** (`Enemy.Scripts.EnemyAI`). `_findVisibleTarget`: criminals take a police NPC in sight first, police take a player first and a criminal NPC only with no player in sight. `_preferBetterTarget` (was `_preferHostileNpc`, every 0.5 s in Chase and Attack) switches both ways: a criminal on a player to a police NPC that comes into sight, a cop on a criminal to a wanted player who comes into sight. A player's shot does not pull a criminal off a living police NPC; a cop it hits turns to the player.
- **Gang leash** (`EnemyAI:_leashed`, `EnemyMoves.rollTo`, `EnemySpawner`). Gang NPCs get `config.leashRadius` = `PATROL_RADIUS` (70): every move goal (path destination, sidestep, cover, back-off, chase arrival, search point, roll) is clamped onto the circle round their spawn point; they still shoot beyond it in range. Police and guards have no leash.
- **Patrol gap** (`Wanted.PolicePatrols`, `Wanted.Constants`, Edit). No patrol leg end and no patrol spawn within `PATROL_GANG_GAP` 200 studs of a gang pad (tag `EnemySpawnPoint`); six invisible `Workspace.PatrolKeepOut.GangTurf_<Spawner>` boxes (400x60x400, no collision, queries or touch) carry a `PathfindingModifier` "GangTurf" that costs patrols `PATROL_GANG_COST` 50 a stud.
- **Tests.** `NpcFaces_Test` (4), `FactionFights_Test` (priority both ways and the switch), `NPCReactionAnimatorSpec` (+1, two changed), `FleeingManagerSpec` (+2), `WorldSpec` (the Manager template is a killable Witness with `NoKillReward`), `PoliceSpawnPoint_Test` (counts only path checks toward its stand-in: a live patrol choosing a leg calls the same stubbed `_reaches` and made it flaky by one).

## Decisions
- Fight faces react to the fight, civilians are calm or scared; the face sets are Claude's picks.
- A killed civilian pays heat only; its body goes at the robbery's end, not at the next opening.
- The Manager's key stays on his body when he is killed (Claude): killing him does not lock the storage safe.
- Police switch from a criminal to a wanted player mid-fight (Claude, from the developer's "police prioritise players"): a live test showed a cop locked on a gang member ignoring a wanted player beside him.
- The gang leash is their 70-stud wander circle; the patrol gap 200 studs.

## Verified
In Play and Edit, by read-back:
- Grey civilians: all 10 have shirt, pants and accessories (SlowFoods 4, Gas2Go 2, NewsStation 2, Bank 2).
- Robbed faces: at all four places every civilian calm before, scared in the robbery, calm after; the Manager too.
- Killing: a cashier killed by 7 AUG shots ragdolled, showed the scared face, paid no cash or XP (30,111 and 576 unchanged), its body was gone after `_seal` and 4 civilians were back alive after `_rearm`. Kill push on a cashier with open ground behind: 35 studs/s (behind the counter only 2 to 3 studs: the counter stops the body). The Manager: Health 0 -> ragdolled, root unanchored, Take Key prompt still on him; gone after `_seal`; a fresh calm Manager after `_rearm`.
- Priority: a cop locked on a gang member switched to a wanted player put 8 studs away within 0.5 s and stayed on him (before the fix it never switched in 5 s); criminals switched from the player to a police NPC (6 times in 25 s).
- Gang leash: 25 s with a lure 100 studs from the Smuggler pad and a cop beside him: the gangs' furthest from their pads 62 to 74 studs (leash 70; the extra is body width and knockback).
- Patrol gap: the other patrols' closest approach to any pad in 25 s was 185 studs while one answered the wanted player 100 studs from a pad; a snapshot before: every patrol 429+ studs away.
- Fighter faces: 49 fighters, every face matches its mood (36 serious, 13 angry); a gang member at 20 % health scared, healed back to serious.
- Tests: city 402 / 402, heist 770 / 0; console clean apart from the known asset permission lines.

## Not verified
- The faces and ragdolled civilians as another player or a phone sees them.
- A civilian killed outside a robbery: its body stays until a robbery there ends (nothing removes it sooner).
- Patrol spread over a long session (only 25 s windows were measured).

## Left open
- The gacha Robux products still wait for the developer's approval of `open_cloud_invoke`.

## Links
[[Current Work]] · [[Enemies and Spawner]] · [[Police and Wanted]] · [[Robbery Heists and Getaway]] · [[Ragdoll]] · [[Luau and Scripting Traps]] · [[Enemy and World Decisions]] · [[Robbery Decisions]]

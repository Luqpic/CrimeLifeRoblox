---
type: system
tags: [system, enemies, npc-ai, fps]
updated: 2026-12-17
sources: ["[[2026-12-09 AI Combat Speed Movement Spectacle]]", "70 Batches/2026-11-17 Known Issues Pass.md", "70 Batches/2026-11-17 Police and Wanted.md", "CLAUDE.md (Instance tree, Systems)", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Enemy-AI-6-Types.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Enemy-Roster-Rework-3-New-Recruits.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Miss-Tracers-And-Spawn-Cap.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/Enemy-Spread-Spawn-Rate-And-Slot-Click-Equip.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Clustered-Enemies-Stop-Attacking.md", "CrimeLifeRoblox/CrimeLife Vault/90 Reference/Original Prompts/FPSSystem/FPS-Enemy-AI-6-Types.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-1-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-1-review.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Enemies and Spawner

**Skills:** `roblox-npc-ai`, `roblox-physics`, `roblox-game-systems` (load these for work here)

In the FPS place and, since 2026-11-15, in the city (an exact copy; see "In the city").

## What it does
Keeps a criminal-side enemy population alive around the map: each spawn point tops up its own enemy type to a per-type cap, the AI patrols, detects, chases, shoots or swings, searches when it loses a living target, and reacts to stun. Kills feed quests, leveling, cash drops and the kill toast.

## Where it lives
- `ServerScriptService.Enemy.Scripts.EnemySpawner`, `ServerScriptService.Enemy.Scripts.EnemyAI`, `ServerScriptService.Enemy.Scripts.EnemyRig` (city, 2026-11-17: `build` and `place`, the rig half of the spawner, shared with the police dispatcher).
- `ReplicatedStorage.Enemy.Constants` (`MAX_CONCURRENT_ENEMIES_PER_TYPE`, recoil-decay constants, `ALLY_SIDESTEP` 4), `ReplicatedStorage.Enemy.AimConfig`, `ReplicatedStorage.Enemy.templateConfig` (per-type accuracy ceiling and recoil overrides).
- `ServerStorage.EnemyTemplates.*`: nine rigs (see below), each with its weapon Tool inside.
- `Workspace.EnemySpawns`: six `<Type>Spawner` parts, each with an `EnemyType` `StringValue` child.
- `ReplicatedStorage.GuiTemplates.EnemyGUI`: the overhead name and health display, attached at spawn.
- Hit resolution and line of sight: `ServerScriptService.Blaster.Scripts.ShotResolver`, `ReplicatedStorage.Blaster.Utility.findOwningHumanoid` / `castRays` (see [[Weapons and Blaster]]).

## How it works
- **Roster (as of 2026-09-17).** Spawning, all criminal-side: Thug (Crowbar), Offender (was Criminal), Disrupters (was Armed Criminal, AKM), Smuggler (PB pistol), Bandits (Mossberg 590), Saboteur (FN P-90). Kept but not spawning from `EnemySpawns`: Security (Baton), Police, Armed Police; their outfits dress the quest givers ([[Quests and Dialogue]]). In the city since 2026-11-17 Police and Armed Police spawn from the police dispatcher for wanted players only ([[Police and Wanted]]). Health, speed and accuracy of the three newest are placeholders on the difficulty curve, not balance.
- **Spawner.** A spawn point is considered only while its own type is below `MAX_CONCURRENT_ENEMIES_PER_TYPE` = 5 (six points, so 30 alive at most). Top-up every `TOP_UP_INTERVAL` = 2.5 s. A rig is placed at a random offset within `SPAWN_SCATTER_RADIUS` = 22 studs, radius sampled through a square root so the disc fills evenly. Rigs go into the `EnemyCharacter` collision group, which does not collide with itself (still collides with world and players; weapon raycasts unaffected).
- Every spawned rig is renamed `Enemy`, keeps its type in the `EnemyTemplate` attribute (shown on the kill toast and nameplate), and has **all its scripts destroyed on spawn**. `EnemyGUI` is attached afterwards for that reason. Roblox's own name/health display is off on all templates.
- **Damage and aim.** Each template carries `DamageOverride` (set to 20% of its weapon's stock damage on 2026-09-11; the shared config otherwise forces a debug value of 3). Melee types carry `EngageRangeFraction`. Ranged enemies accumulate and decay recoil from their weapon's own recoil attributes; Armed Police / Armed Criminal (now Disrupters) have extra accuracy-ceiling and recoil overrides.
- **AI states.** Patrol, Chase, Attack, Search; it reconsiders four times a second. Losing a living target: go to last-seen spot, turn once (about 50 degrees), then hold. A dead target ends pursuit on the spot and returns to Patrol. Melee damage waits for the swing delay, matching the player side.
- **Line of sight** skips past allies: `hasLineOfSight` steps `LINE_OF_SIGHT_ALLY_STEP` = 2.5 studs past anything with a Humanoid in its ancestry, up to `LINE_OF_SIGHT_MAX_ALLY_SKIPS` = 8; walls still block. Bullets themselves still stop on an ally.
- **Ally in the line (2026-11-18).** `EnemyAI:_allyInLine(from, to, target)` runs in `_fireOnce` after the muzzle line-of-sight check: one cast at the bullet's own `rayRadius` from the muzzle to the aim point, with the shot's `castRays`. If the first hit is a humanoid that is not the target and that this shooter cannot damage (another enemy, police, a Witness or Invulnerable NPC), the shot is held and the ally's position and time are recorded. While an ally was in the line within the last two thinks, `_thinkAttack` calls `_sidestep` (a `MoveTo` to a point `ALLY_SIDESTEP` 4 across the line, on the side away from the ally) instead of stopping or following. Melee is exempt (a swing fans its rays, and a ring of melee enemies is the 2026-09-21 case). `hasLineOfSight` is unchanged. Police use the same path.
- **Stun.** `ShotResolver` stamps `StunnedUntil`; EnemyAI sets `WalkSpeed = 0`, cancels movement and fire loop once, and restarts an automatic weapon's fire loop when the stun lifts. The baton stun is also a 1 s ragdoll stagger ([[Ragdoll]], [[Melee]]).
- **Rewards.** A kill has a 30% chance to drop a physical cash pickup scaled by the enemy's weapon tier ([[Economy and Cash]]); quest credit comes from the spawn-kind tag ([[Quests and Dialogue]]).

## In the city
Measured 2026-11-15 for placing the six points in Crimelife City ([[2026-11-15 FPS Systems Into City]]):
- A spawn point is a `Part` (4 by 1 by 4, anchored, `CanCollide` false) in `Workspace.EnemySpawns` with tag `EnemySpawnPoint` and one child, a `StringValue` named `EnemyType`. No attributes.
- `EnemySpawner` reads `point.Position` on every spawn and ignores orientation; the rig appears at the position plus a random scatter within 22 studs, plus 3 studs up. A point is skipped while any living player is within 60 studs. Cap 5 alive per type, top-up every 2.5 s.
- The AI patrols to random points within 70 studs of the spawn point's position at spawn time, with `PathfindingService` (agent radius 2, height 5, can jump); an unreachable target fails and is retried. So a point needs walkable ground for about 22 studs and ideally 70 around it, and must not sit where a patrol reaches a plot or a quest giver.
- **Walk and run clip speed (2026-11-30):** `_updateLocomotionAnimation` plays the walk clip at speed / `WALK_CLIP_SPEED` 14.5 (clamped 0.35 to 1.6) and the run clip at `RUN_CLIP_RATE` 1.3, like the player's Animate, so slow walkers (guards on their beats at 6) do not slide. Guards turn through `GuardPost`'s `Facing` AlignOrientation instead of PivotTo snaps. [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]
- Where the six points stand now: [[City Map and Plots]]. The positions are provisional. In the run from the city spawn all 30 enemies came up (5 per type) and 5 of 6 types moved; one Thug stuck at about (215, 5, 2485) against `Building_15`.

## Police on the AI (city, 2026-11-17)
[[2026-11-17 Police and Wanted]]. The gangs pass none of these, so their code path is unchanged (measured: 30 alive, 5 per type, 0 with a filter, in every Play of the closing run).
- `EnemyAI.new(..., config)` takes `config.targetFilter(player): boolean` (consulted in `_findVisibleTarget`, `_targetHumanoid` and `onDamagedBy`: a refused target is dropped mid-fight and an unwanted shooter is not retaliated against) and `config.preferTarget` (a player chosen over the nearest when visible).
- `EnemyAI:canSee(character)` (strict boolean, the AI's own `hasLineOfSight` from the eyes), `EnemyAI:investigate(position)` (Patrol and Search only; the AI's own Chase wins on sight), `EnemyAI.getLive()` (live instances, from `activeEnemies`), `EnemyAI._players()` (a test seam).
- `EnemyRig.build(template, label)` and `EnemyRig.place(character, weapon, cframe, parent)` are the old `trySpawn` body, moved verbatim; the spawner keeps its points, caps and counts. Police are built with the same two calls into `Workspace.Police`.
- `CityMergeDeviation` on `EnemyAI` and `EnemySpawner`; rows in `CityMerge/after-import.md`.

## Readable gunfights (2026-11-20)
Details: [[2026-11-20 Readable Gunfights and Level Toughness]]. Every number is in `ReplicatedStorage.Enemy.Combat` (pure maths: `reactionTime`, `aimError`, `shotInterval`, `burstShots`, `burstPause`, `rangeFalloff`, `armor`, `npcDamage`, `regenStep`, `newTokens`); the shared server code is `ServerScriptService.Enemy.Scripts.NpcFire`. They apply to gangs, police, heist police and guards; PvP is unchanged.
- **Tokens.** At most 2 shooters fire at one player at a time; a token is held for one burst and released at its end, on lost sight, stun, death, target change and destroy. Registry cleared on the player's death and leave; stale after 8 s.
- **Wind-up.** The first shot of an engagement (a new target, or after 1.5 s unseen) waits 0.6 s (semi) or 0.8 s (auto) while `NpcFire.showTell` shows a plain red Beam from the muzzle to the target. It ends at the first shot.
- **Focus ramp.** Aim cone x2.5 to x1 over 2 s of sight; lost sight resets it. A hit on the shooter flinches it (focus back 0.75 s, next shot +0.3 s), at most once a second (`FLINCH_COOLDOWN` 1). A rolling target (`RollingUntil`, see [[Movement and Stamina]]) gets the widest cone.
- **Bursts.** Guns fire 3 to 5 shots, then pause 0.8 to 1.2 s; semi-automatic at most one shot per 0.45 s. Melee keeps `_tryFire`, no token and no line.
- **Falloff and armor.** NPC shots on a player: x1 to 25 studs, linear to x0.5 at 90 studs; then the victim's level armor ([[Leveling and Renown]]). Lasers, the death pit, NPC explosions and bleed skip both.
- **Template changes.** `EnemyTemplates.Police.DamageOverride` 9 (was 12), `Bandits` 1.5 a pellet (was 3); other types as read: Thug 9, Security 9, Offender 8, Smuggler 4, Disrupters 4, Saboteur 2, Armed Police 3.
- **Measured.** 1v2 at 35 studs, level 1, Glock 17: Offender 62 % health left standing, Police 59 %, Bandits 59 %; 1v5 mixed gangs 56.1 to 14.9 dps; Crowbar rush 1v1 arrives with 92 HP. See the batch note for the full table.

## Edit rigs and patrol radius (2026-11-20 morning)
- EnemyAI's patrol reads `self.patrolRadius` before `Constants.PATROL_RADIUS` (heist armed police: 12).
- The Edit rule ([[Verify in Edit and by Screenshot]]): NPCs that appear in Play are rigs in Edit. Heist guards and heist police have them ([[2026-11-20 Walking Bank Guards and Edit Rigs]]), and so do the 6 criminal spawn pads: a rig of the pad's type stands on it, and `EnemySpawner` takes it at start so the pad moves under the rig ([[2026-11-20 Edit Rigs on Every Spawner]]). Star squads and admin-spawned NPCs have none by the developer's choice (no fixed place).


## Crouch stealth (2026-11-20)
`EnemyAI` notices and keeps a target only within `Stealth.noticeRange(character, detectionRadius)`: 25 when hidden, 70 when crouched in the open. [[2026-11-20 Crouch Stealth]]

## Hit reactions, wounds, finishers, takedowns (2026-11-20)
- `Enemy.Scripts.HitReaction` (from `ShotResolver.applyDamage`, once per shot per NPC a player hits): red flash and a 6 studs/s push; headshot stagger 0.5 s (once per 1.5 s); shotgun within 8 studs knocks down (once per 3 s).
- `Enemy.Scripts.Finishers` (Script `FinishersServer` starts it): below 20 % health a player's hit has a 40 % chance, once per life, to kneel the enemy 6 s (`Wounded` attribute, stun, crouch idle clip). E within 8 studs finishes it; crouched within 5 studs behind an enemy with no target, E takes it down silently. +50 % XP and cash on top of the normal kill.
- `EnemyAI` publishes `Aware` (true while it has a target) and does not see a crouched player behind it (look dot below 0).
Details: [[2026-11-20 Combat Feel]].

## Smarter enemies (2026-11-20)
`Enemy.Scripts.Tactics` (pure) and EnemyAI glue: an enemy that takes a target sends idle same-faction enemies within 60 studs to investigate; gun enemies below 30 % health back off while firing and hold at 0.9 of engage range; after a burst a gun enemy may (50 %) take 2 s of cover at a spot the target cannot see; a later attacker on the same target flanks 60 to 90 degrees round it. Melee enemies keep rushing. The model's `Tactic` attribute (`Cover`, `Flank`, `BackOff`) shows it in Studio. [[2026-11-20 Smarter Enemies]]

## Extend it
- New enemy type: clone a template in `ServerStorage.EnemyTemplates`, **clear every attribute the donor carried** before setting new ones (a Saboteur built from Disrupters would otherwise keep AKM recoil/aim), set `DamageOverride` (and `EngageRangeFraction` for melee), add a `<Type>Spawner` with an `EnemyType` StringValue in `Workspace.EnemySpawns`, and point a quest at it in `QuestConfig`.
- Anything that must run on an enemy goes on after spawn (like `EnemyGUI`), never in the template.
- Population and pacing are the three constants above; tune there, not per point.

## Watch out
- Scripts in a template never run: the spawner strips them.
- A stunned enemy (`StunnedUntil` on its root) cannot be moved by other code: `EnemyAI`'s think sets WalkSpeed to 0 every tick and cancels moves on the first stunned tick. That is why a wounded enemy kneels in place. [[2026-11-20 Combat Feel]]
- In `EnemyGUI` the label `Name` and the script `Text` collide with built-in properties; the scripts deliberately never index them by name. Keep it that way.
- A Tool's geometry sits in its own Model inside the Tool: one `Parent` hop from a hit part does not reach the character. Always use `findOwningHumanoid`.
- Cash/XP tier comes from the weapon's firing mode; there is no shotgun tier, so Smuggler and Bandits pay at pistol rate (accepted).
- An enemy no longer fires through an ally (2026-11-18): it holds the shot and sidesteps. Measured, a back enemy 35 studs out behind a front enemy at 20 (Disrupters, AKM, 15 s): before 89 shots, 58 into the ally, 0 on the target; after 84 shots, 0 into the ally, 19 on the target, 9.1 studs sidestepped. Police (Mateba): 16 of 18 shots into the ally before, 1 after. A ring of 6 Offenders at 8 studs: 4 of 6 hitting before, 6 of 6 after; 7 Thugs at 3 studs (melee) all still hitting. Still true: `_sidestep` has no ledge or wall check and its extra ray per shot is unmeasured, and `allyInLine` is not cleared when the target changes.
- Armed Police may not fire when standing idle on flat ground: the Scar L muzzle is about 1.5 studs under the floor ([[Police and Wanted]]).
- `CLAUDE.md`'s instance tree still lists `StandardEnemy`; it was removed on 2026-09-11.
- The enforcement spawn positions were recorded before deletion (2026-09-17) in case the Robbery place wants them; where they were recorded is not stated.
- The staging folder of downloaded outfit assets (`ServerStorage.EnemyOutfitStaging`, 2026-09-16) does not exist in the city: searched in every service by exact name and by "outfitstaging" on 2026-11-18, nothing found, nothing moved. `ServerStorage.CityQuarantine.LooseTycoon` and `CityQuarantine.WorkspaceHQ` hold tycoon display outfits, a different thing.
- The three newest types as measured on 2026-11-18 (placeholders, not changed): Smuggler MaxHealth 85, WalkSpeed 11, ChaseSpeed 17, DetectionRadius 95, DamageOverride 4, weapon PB (semi, 480 rpm, range 650); Bandits 100, 12, 19, 110, 3, Mossberg 590 (8 pellets, spread 9, range 550); Saboteur 130, 12, 21, 150, 2, FN P-90 (auto, 850 rpm, range 1000). All three have PreferredRangeFraction 0.6 and Faction Criminal.

## Movement fixes (2026-11-20)
- Next waypoint on `Humanoid.MoveToFinished`; straight for the goal while a first path computes; `AgentRadius` 1.5.
- Chase → Search on reaching the last seen spot without sight; Search sweeps spots 8 to 12 studs round it (`SEARCH_SWEEP_RADIUS`).
- A flank spot must see the target (else the other side, else no flank). The wound's kneel clip is Action4. [[2026-11-20 Enemy Movement and Store Police]]

## Melee gang members chase out (2026-11-30)
`EnemyAI._extendLeash`: each think that sees the target stretches a melee member's leash (`config.leashRadius`, 70) by `Tactics.MELEE_CHASE_SLACK` 60 for `MELEE_CHASE_MEMORY` 6 s, unless the target is further out than that (`Tactics.mayChaseOut`); then it walks back to its circle's edge and searches. Gun members keep the circle. Measured: out to 88 studs from home to attack; with the target at 200, chased to 116 then back. [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]

## History
- 2026-12-03 (later): the arrest ring (`_holdRing`); melee hits flagged so the client skips the body thud. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]
- 2026-12-03: no more run-and-stop on patrol; arrests; daze; civilians' own hit clips. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]
- 2026-12-02 (night): police glance at open space, hit springs on the server. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]
- 2026-11-30: melee gang members chase up to 60 studs past their area. [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]
- 2026-12-02: the dazed loop and the three finishers remade with the animation skill (Route C): stumbling dizzy; round 2 (after the developer's references): a forehand sweep, a forehand then a charged backhand, a two-handed home run, the bat held along the arm line, the enemy spun then falling; built and exported, not yet in the game (gaps 3.9 / 3.3 / 3.6 and impact frames 22 / 13, 46 / 24 go into `Finishers.MOVES` with the upload). [[2026-12-02 Finisher and Dazed Rework With Animation Skill]]
- 2026-12-02 night: round 3 (the developer's animation quality audit): all seven rebuilt to real joint limits and checked on every frame (no joint past a limit, no bat or body inside the other character or the own body; impacts touch); finisher 3 is now a one-handed called-shot home run (two-handed R15 grips always clip, the developer picks); in the game the same night: `Combat.Clips` ids (CrimeDazed 93592731753711, Finish1/Finished1 119432888700836 / 108348440764575, Finish2/Finished2 90534474643583 / 73254531248627, Finish3/Finished3 99266728375343 / 117321896435983) and `Finishers.MOVES` gaps 3.1 / 3.3 / 3.3, impacts 21 / 12, 45 / 23 (frames from 0), lengths 70 / 82 / 76, kills 65 / 75 / 67. [[2026-12-02 Finisher and Dazed Rework With Animation Skill]]
- 2026-11-21: `EnemyMoves.measureLedge` needs the way over open at the top's height (a tall wall with a planter behind it read as a vault and the tween went through the wall); `Finishers.unaware`: a searching enemy and a guard without Aware can be taken down. [[2026-11-21 Vault Police Realistic Heat Quest HUD Patrols Sneak Camera Cleanup Underground]]
- 2026-11-21: faces by mood (`NpcFaces` v2: fighters serious, angry with a target, scared when hurt or wounded; civilians calm, scared while robbed; others serious); priority: police a player first, criminals a police NPC first, `_preferBetterTarget` switches both ways mid-fight (was `_preferHostileNpc`); gang leash: `config.leashRadius` (`PATROL_RADIUS` 70, set by `EnemySpawner`) clamps every move goal and roll (`EnemyAI:_leashed`, `EnemyMoves.rollTo`), they still shoot beyond it. [[2026-11-21 Serious Faces Killable Civilians Priority Gang Areas]]
- 2026-11-20 night: faction priority (`_findHostileNpc` first, `_preferHostileNpc` in Chase and Attack, a player's shot does not pull it off a hostile NPC); `config.pathCosts` into `_computePath`; every NPC's default animated head is hidden under a welded classic head with a random classic face (`ServerScriptService.NpcFaces`, `NpcFacesRunner`). [[2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces]]
- 2026-11-20: faction fights: police and criminal NPCs target each other on sight by the models' `Faction` (a target is a Player or a hostile NPC's Model: `characterOf`, `_hostileTo`), retaliate, and their shots land (`canDamageHumanoid`; guards excluded); NPC kills pay nobody. [[2026-11-20 Smooth Enemies Patrols and Dropped Duffels]]
- 2026-11-20: smooth facing in Attack (an AlignOrientation `Facing` on the root instead of 4 Hz CFrame snaps fighting AutoRotate; developer: enemies "jitter and lag"). [[2026-11-20 Smooth Enemies Patrols and Dropped Duffels]]
- 2026-11-20: the takedown is a client ProximityPrompt and a 1.6 s chokehold (`Finishers.chokehold`, both anchored, Choked clip); headshot stagger plays `CrimeStagger` once uploaded. [[2026-11-20 Interaction Animations and Takedown Prompt]]
- 2026-11-20: climb and vault (path Jump waypoints and stuck enemies, `Enemy.Scripts.EnemyMoves`), roll to dodge and to cover, with the player's LedgeClimb and Roll clips. [[2026-11-20 Enemies Climb Vault and Roll]]
- 2026-11-20: fluid movement (waypoints on MoveToFinished), no standing on the last seen spot, search sweep, agent radius 1.5, flank spots that see the target, kneel at Action4. [[2026-11-20 Enemy Movement and Store Police]]
- 2026-11-20: alert, back off, cover and flank (`Enemy.Scripts.Tactics`), `Tactic` attribute. [[2026-11-20 Smarter Enemies]]
- 2026-11-20: hit reactions (flash, push, stagger, knockdown), wounded enemies, finishers and stealth takedowns; `Aware` attribute; no sight behind for a crouched player. [[2026-11-20 Combat Feel]]
- 2026-11-20: shooter tokens, wind-up aim line, focus ramp, bursts, range falloff, flinch (1 s cooldown), `Enemy.Combat` and `NpcFire`; Police 12 to 9, Bandits 3 to 1.5; heist police run this same AI. [[2026-11-20 Readable Gunfights and Level Toughness]] [[2026-11-20 Heist Police and Bank Guards]]
- 2026-11-20: the admin panel spawns non-police enemy types (1 to 6, no spawner accounting) and clears them (CLEAR MINE for admin-spawned, CLEAR ALL with `EnemyAI.getLive()` kills with `Health = 0` so the spawner refilled 30 live within 10 s; the spawner's accounting stayed intact). [[Admin Panel]] [[2026-11-20 Admin Animations Third Person]]
- 2026-11-18: enemies hold a shot with an ally in the line and sidestep (`_allyInLine`, `_sidestep`, `ALLY_SIDESTEP` 4; melee exempt); the outfit staging folder does not exist in the city. Tests: Play measurements only, no unit spec. [[2026-11-18 Open Items Pass]]
- 2026-11-17: the Thug that stood stuck at the east road end did not reproduce (185 s Play, five Thugs sampled every 10 s, none within 2 studs for 30 s); no change, because every other point breaks a placement rule. [[2026-11-17 Known Issues Pass]]
- 2026-11-17 (city): target filter, preferred target, `canSee`, `investigate`, `getLive` on `EnemyAI`; `EnemyRig` extracted; Police and Armed Police spawn for wanted players. [[2026-11-17 Police and Wanted]]
- 2026-11-15: ported into the city as an exact copy; the six points moved onto the city's roads. [[2026-11-15 FPS Systems Into City]]
- 2026-09-24: overhead health bar gains a white Health icon; kill toast names the enemy from `EnemyTemplate`. [[FPS-Criminal-Ranks-Overhead-Health-Icons-Toast-Icons]] [[FPS-Kill-Toast-Title-Buy-To-Equip-Knife-Backstab]]
- 2026-09-22: per-type cap 10 -> 5 (60 -> 30 alive, plateau measured); missed-shot tracers capped at 150 studs. [[FPS-Miss-Tracers-And-Spawn-Cap]]
- 2026-09-21: ally bodies and carried guns no longer block enemy line of sight; carried weapons no longer absorb hits; guard Baton gets `stunDuration` 1 s. [[FPS-Clustered-Enemies-Stop-Attacking]] [[FPS-Carried-Weapons-Absorbed-Hits]] [[FPS-Baton-Stun-Becomes-A-Stagger]]
- 2026-09-19: 22-stud scatter, top-up 1 -> 2.5 s; `EnemyCharacter` collision group stops rigs climbing each other (rise 365 studs -> 0.3). [[Enemy-Spread-Spawn-Rate-And-Slot-Click-Equip]] [[Enemies-Climbing-Each-Other-And-Nameplate-Gap]]
- 2026-09-17: roster becomes criminal-only (Offender, Disrupters, Smuggler, Bandits, Saboteur); cap per type. Search turns once; dead targets are dropped. [[FPS-Enemy-Roster-Rework-3-New-Recruits]] [[FPS-Enemy-Search-State-Spin-Fix]]
- 2026-09-16: six types dressed (three garments unsourced); `EnemyGUI` on every enemy. [[FPS-Enemy-Marketplace-Outfits]] [[FPS-Enemy-Overhead-GUI-Integration]]
- 2026-09-15: stunned enemies resume automatic fire. [[FPS-Weaponary-Tab-Overflow-EmptyLabel-BatonIcon-EnemyStun-Fixes]]
- 2026-09-12: per-enemy recoil override for the two rifle types. [[FPS-Upgrade-Button-Sounds-Recoil-Respawn-Hotbar-PFP-Landing]]
- 2026-09-11: six types with dedicated spawners; `StringValue` spawn tags; damage to 20%, enemy recoil; rifle rebalance, `StandardEnemy`/`HeavyEnemy` removed; enemy melee swing delay; 30% tiered cash drops. [[FPS-Enemy-AI-6-Types]] [[FPS-Spawner-Rework-Enemy-Nerf-Death-Inventory]] [[FPS-Rifle-Enemy-Balance-Death-Camera-Cleanup]] [[FPS-Death-Screen-Stuck-Crowbar-Desync-Lean-Turning-Errors]] [[FPS-Billboard-Scale-And-Cash-Drop-System]]

## Injuries, maimed crawls, throwables (2026-12-17)
- EnemyAI: `_fireOnce` refuses while `Disarmed`; `_applyAimError` x `AimPenalty`; a stunned `Fleeing` body keeps its walk speed (as `Downed`); `outOfFight` includes `Fleeing`. Set by `Enemy.Scripts.Injuries` ([[Injuries and Gore]]).
- Downed: a `Maimed` body crawls for good (after `CRAWL_TIME` it lies struggling); `CrawlClip` (DragCrawl, ArmlessWorm) at `MAIMED_CRAWL` 0.55 of the speed; `Downed.restyle(model)` swaps a playing crawl.
- Throwables: the Grenade and Molotov models (Combat.ThrowableModels: a Creator Store frag mesh, a Sculta molotov), tumbling (tag `ThrownProjectile`); the grenade lies on its side through the fuse; the warning is a `ThrowableWarning` marker (Kind, Mode Incoming / Burn, Radius, Start, Impact, Blast, Until) drawn by `StarterPlayerScripts.ThrowableWarningClient`; `GRENADE_LIFT` 0.9 and `GRENADE_EDGE_PUSH` 0.6 throw bodies up and out. [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

See [[Batch Log]].

## Far sleep (2026-12-17 night)
`ServerScriptService.Enemy.Scripts.FarSleep` (picker "Fewer NPCs far away"): a calm NPC with no player root within SLEEP 560 studs stands anchored (out of physics), its root marked `FarAsleep`; it wakes (unanchored, server-owned again) within WAKE 520, on any HealthChanged, a seat, or leaving the Workspace. `sleep` skips a root anchored by design, a dead body and a seated one; `wake` only undoes its own sleep.
- `EnemyAI:_farAsleep(now)`, checked once a second before the scheduler spawns a think: calm = Patrol, no target, no follow, alive, not Downed, not a ragdoll. A sleeper skips its think (next in 1 s). An `investigate` (police dispatch, PolicePatrols' respond) sets Search, which wakes it.
- `GuardPost`: a passive guard (no robbery, not provoked, no wanted player near) ends its walk and sleeps; anything else wakes it. `GuardPost:_farAway` is a method so the heist specs can stand a player near.
- `PolicePatrols` starts no leg for a sleeping officer.
- `HitReaction`: a body leaves the spring loop once settled (about 0.4 s after the last kick), not after 2 s.
- Measured in a fixed 16-enemy fight: server Lua 3.44 to 2.84 s per 20 s, physics 7.74 to 6.85 ms, 80 asleep. [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]]

## Open space, hit springs on the server (2026-12-02 night)
`EnemyAI._openness(at, dir, reach)` / `_faceOpen(avoid?)`: patrol dwell glances (every 1.4 to 3 s), the search look-around and patrol destinations (the most open of 5) all turn toward open space, so officers no longer face walls; walking releases the facing (`_releaseFacing`). Police: an idle earpiece touch every 25 to 60 s (half the time), callouts on spotting, losing, reloading, an officer down and the suspect down (`PoliceBrain.say`), the squad roles in `_thinkAttack`, and `onDamagedBy` tells `PoliceBrain.onOfficerShot` before the retaliation check.
`Enemy.Scripts.HitReaction` now kicks joint springs on the server (`PreSimulation`, neck, waist, shoulders, knees; stiffness 170, damping 13, kick by tier x9, max 55°, 2 s per body): a client `Transform` on a server-owned rig shows nothing (see [[Physics and Character Traps]]). `react(humanoid, from, weapon, isHeadshot, part?, point?)`; each hit goes to players within 150 through `Enemy.NpcHit` for `NpcHitReact` (sparks, dust, thud 9113568338, a grunt 118159008749338 at most every 1.3 s). Measured: torso lean 22° on a hit against 8° idle. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]

## Dazed, finishers, facing, ownership (2026-12-02 afternoon)
- **Dazed:** a wounded enemy plays Combat.Clips `Dazed` (Blender, looped, Action4) instead of the crouch (kept only as the fallback); `Finishers.wound` keeps the track so the finisher can stop it.
- **Finishers:** E on a dazed enemy within 8 studs runs one of `Finishers.MOVES` (gap, impact frames, player clip length, Kill frame at 30 fps): both anchored on their marks (`Finishers.stand`, a wall check turns the mark 90, -90 or 180 degrees), the paired clips, `Combat.Remotes.FinishFx` ("Impact" to all at each blow, "Begin" to the finisher), the kill on the Kill frame. Every Action4 track on the enemy stops first. Client: `FinisherClient` (FINISH THEM pill, stars, VFX, camera).
- **Chokehold** 1.15 studs behind (was 1.6); a tool in hand is put away and comes back.
- **Facing:** `EnemyAI:_setState` releases the facing lock on every change, and a search sweep or chase releases it before `_followPath` (thugs ran sideways at you).
- **Ownership:** unanchoring a root (EnemyMoves climb and vault, the chokehold, the finisher) hands its physics to a nearby client; each sets `SetNetworkOwner(nil)` after, or the server's hit-reaction springs never show. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## Chase lanes and the finisher reward (2026-12-02 evening)
`EnemyAI:_laneGoal`: each enemy runs at its own lane, `LANE_MIN` 3 to `LANE_MAX` 7 studs either side of its line to the target, narrowing over the last `LANE_FADE` 18 studs (Chase and Attack's closing in), so a pack fans out instead of walking single file (five crowbar members came in about 80 degrees apart). `Finishers.kill` (finisher and takedown) gives `REWARD_HEALTH` 25 health and fills every carried gun's magazine; `FinishFx("Reward")` shows "+25 health, magazine refilled" (FINISHER / TAKEDOWN). [[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

## Death grunt (2026-12-03)
`Enemy.Scripts.DeathGrunt.play(character)` plays one of three short Pro Sound Effects death cries, quiet, 3D at the body, on every enemy and officer death (`EnemyAI:_enterDead`) and on civilians. Picker "Short grunt", after the developer: "There's a weird crash sound when you kill teh enemies, I suggest just use a normal death sound". [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## Walking on, arrests, civilians' hits (2026-12-03)
Patrols pick and path the next point while still walking the last studs (`nextPatrolPoint` from `PolicePatrols` for police, ahead not back); `PATROL_DWELL_CHANCE` 0.2 of arrivals stop `PATROL_DWELL_DURATION` 4 s with an emote (police radio or `PATROL_LOOK_ANIMATION` 507766666). Measured over 40 s: criminals 15.3 to 10.7 stops a minute, median 1.2 s to 0.2 s, pauses of 0.5 s or more 3.0 a minute; police 9.9 to 5.7, 1.2 s to 0.1 s, 0.8. Police at 1 to 2 stars arrest instead of shooting ([[Police and Wanted]]). `HitReaction.daze(humanoid, s)` is the stun plus the stagger clip. `HitReaction.react` plays a civilian's own clip (`CivHit1..3`, `CivFlinch1..2` in `Combat.Clips`) instead of the stagger. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## Ring hold and melee hits (2026-12-03, later)
`EnemyAI:_holdRing(now, target)`: an officer on an arrest that is not the arrester walks (runs past 12 studs) to `Arrests.ringSpot` and, within `RING_REACHED` 2.5, stands facing the suspect, no fire; called from `_thinkArrest` and from `_thinkChase` within `RING_FAR + 10` of a suspect another officer is cuffing. `HitReaction.react` sends `melee` on `Enemy.NpcHit` (the weapon has the Blaster's meleeHitEffect); `NpcHitReact` plays the thud (9113568338) only when it is false. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]

## Downed and crawling, stomp (2026-12-05 night)
`Enemy.Scripts.Downed` (listen() from Finishers.start): a player's hit that leaves an ENEMY_TAG body at 30 % or less, once a life and not Wounded: health to 5, Combat.Clips Crawl (Action4), crawls away at 2.6 studs/s for 8 s with StunnedUntil (EnemyAI keeps a Downed body's walk speed), then GetUpFront and back to the fight. Attribute Downed. Finishers' wound roll skips a downed body. [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]

## Straight into the crawl (2026-12-05 late)
`Downed.willDown(model)` (civilians 35 %, ENEMY_TAG 30 %, once a life, not Wounded, not TakenDown, never a player, never seated) is asked by `HitReaction.react`: the downing hit plays no fall, stagger or push. `Downed.start` waits a frame, then a body still ragdolled gets `CrawlNext` and `RagdollController.recover` stands it into the crawl's first pose (no get-up clip); attribute `Crawling` while the crawl plays (the stomp's test), cleared at the get-up and at death. [[70 Batches/2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk|2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk]]

## Street muggers (2026-12-05)
`Civilians.Muggings`: every `EVERY_MIN`..`EVERY_MAX` (35 to 70) s, `MAX_ACTIVE` 1, a civilian walking about (`canMug`: mode normal, not seated) 35 to 200 studs from a player and 90+ from every spawn plot (`awayFromPlots`); a lone `TEMPLATES` criminal (Offender, Smuggler, Thug) built with `EnemyRig.build` / `place` into Workspace.Enemies 40 / 60 / 80 studs ahead of where it walks (out of every player's sight, else 110+ from them), attribute `StreetMugger`, an `EnemyAI` with no leash and `targetFilter` = players who hit it (`hitBy`, from Tagged). Held by `moveLockUntil` while the mugging drives it (`_followPath`, `_faceTowards`, its own `resolveShot` / swing); any hit, a target, a stun or Downed ends the mugging (attribute `MugAbort` names why). After: it walks off away from the players (a new way when stuck) and `destroy()`s once unseen 6 s (150 s at most). [[70 Batches/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts]]

## Personal space (2026-12-05 evening)
Two enemies in one spot doubled their overheads ("THTHUG", two bars). `EnemyAI` (`SPACE` 2.2): a patrolling or searching enemy within 2.2 studs of another (flat, |dy| < 3, checked every 0.5 s) steps 3.7 studs away and holds that step 0.7 s (`steppingUntil`). `GuardPost` (robbery guards, their own patrol): a guard stopped within 2.2 studs of another enemy walks on at once. [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]

## Crew members (2026-12-06)
A player's crew members are `EnemyAI`s of faction `Crew` ([[Crew]]).
- **Follow hook.** `_thinkPatrol` runs `self.follow` after its target search, so a crew member follows instead of patrolling but still spots enemies.
- **Never a player.** `_accepts` refuses every player for a crew member, provoked or not.
- **`_hostileTo`.** Crew and police are hostile only while the crew member's owner is wanted (`EnemyAI.crewWanted`). Heist guards (`WitnessRole` Guard) and crews ignore each other. Gangs and crews fight by faction.
- **Shots.** `canDamageHumanoid`: a crew member never hurts a player and no player's shot hurts it.
- **Finishers.** `Finishers.request` refuses a crew member.
[[70 Batches/2026-12-06 Crew B2 One Follower|2026-12-06 Crew B2 One Follower]]

## Turf blocks and melee reach (2026-12-08 evening)
- Each gang's turf is one block of one ground: a box in `Workspace.PatrolKeepOut` (`GangTurf_<Gang>Spawner`). `EnemySpawner` hands the box that holds the spawn to the config as `leashBox`; `EnemyAI:_leashed` and `_patrolPoint` keep the gang `LEASH_BOX_INSET` (4) studs inside it. `TurfService.floorOf` reads the ground under the pad.
- A pad follows its preview rig (`EditRig.take`): move both in Edit ([[Physics and Character Traps]]).
- Melee engages at `MELEE_ENGAGE_FRACTION` (0.9) of its reach whatever the template's `engageRangeFraction` (the gunman's 0.1 left crew brawlers at 0.6 studs, never swinging). [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]

## NPC against NPC (2026-12-09 afternoon)
Developer: "it feels sluggish, unresponsive and not chaotic enough". [[70 Batches/2026-12-09 AI Combat Speed Movement Spectacle|2026-12-09 AI Combat Speed Movement Spectacle]]
- **Pace** (`Combat.NPC_*`, `Combat.atPlayer`): against an NPC target, no aim line, no shooter tokens, a 0.15 s reaction, semi-automatics at 0.25 s, bursts 0.25 to 0.5 s apart, cover rarer and shorter (`Tactics.NPC_COVER_*`). A fighting NPC thinks every `Combat.FIGHT_THINK_INTERVAL` 0.1 s. Players' rules unchanged.
- **Damage** (Blaster `ShotResolver`): an NPC's hit on an ENEMY_TAG body x`NPC_VS_NPC_DAMAGE` 2.5, on a crew member x`NPC_ON_CREW_DAMAGE` 1.5. Its hit gets `HitReaction.react` as a player's does; `Downed` also listens to Tagged from NPC shooters (never a crew member: `willDown`).
- **`EnemyAI.outOfFight(model)`:** a body that is Downed, Wounded or TakenDown is no target (`_findHostileNpc`, `_targetHumanoid`, `_isTargetDead`).
- **Movement:**
  - `_strafe(now, aim, everyMin, everyMax, step)` for every gunman holding its ground (Tactic `Strafe`) and the police suppressor;
  - `_keepApart` in Chase and Attack (allies within 3 studs);
  - `_lunge` for melee in Chase (`EnemyMoves.lunge`, `lungeReach`);
  - `_extendLeash` for guns too (`Tactics.GUN_CHASE_SLACK` 40).
- **Spectacle:**
  - `Enemy.Scripts.Callouts`: gang and crew lines on the officers' bubble;
  - `Enemy.Scripts.Throwables`: gang grenades and molotovs, with a ring tell; `lob` is shared with CrewAbilities;
  - `Finishers.npcFinish` / `npcCanFinish`, driven by [[Crew]].
- **Test:** `NpcFights_Test`.

## Voices and grunts (2026-12-09 evening)
Police and the six gangs speak their callouts in designed voices (VoiceStudio): an officer one of three police voices, a gang its gang's voice by `EnemyTemplate` (`PoliceClient.speak`, `UI.VoiceLines`). Hit grunts (`NpcHitReact`, four) and death cries (`DeathGrunt`, three) are gang voices too. [[70 Batches/2026-12-09 Sound Overhaul earshot Voices|2026-12-09 Sound Overhaul earshot Voices]] · [[Audio]]

## Crew and guards, labels, plates (2026-12-10)
A crew fights its owner's heist guards (`EnemyAI.crewInHeist`, player attribute `InHeist`). Every NPC's Humanoid label is hidden (`CharacterOutlines`); the plates sit in world space over the head (`EnemyGUI.StudsOffsetWorldSpace`). Police and gang voices removed. [[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]

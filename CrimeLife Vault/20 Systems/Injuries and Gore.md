---
type: system
tags: [system, combat, gore, ragdoll, npc, faces, animation]
updated: 2026-12-17
sources: ["CityScripts/ServerScriptService.Enemy.Scripts.Injuries.luau", "CityScripts/ReplicatedStorage.Combat.Gore.luau", "CityScripts/StarterPlayer.StarterPlayerScripts.GoreClient.luau", "CityScripts/ServerScriptService.Persistence.Scripts.GoreSetting.luau", "Blender/_skill/CrimeLife/Civilians/injury_clips.py"]
---

# Injuries and Gore

**Skills:** `roblox-physics`, `roblox-characters-animation`, `roblox-vfx` (+ `animate-roblox-characters` for its clips)

## What it does
Realistic injuries on NPCs (enemies, police, civilians, guards, robbery workers, the crew; never players): wounds where they are hit, per-limb damage that changes how they move and shoot, limbs cut by blades and blasts, purple blood on the world, pain on their faces, injury clips that carry each state into the next, and a Gore setting. Built 2026-12-17 ([[2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]], study: [[Injury Ragdoll Study]]).

## Where it lives
- `ReplicatedStorage.Combat.Gore`: textures, colours (COLOR, DARK, DROP, BRUISE), tags (Gore, SeveredLimb, GoreStump), part to limb and cut-joint maps, `isOn(player)`.
- `ServerScriptService.Enemy.Scripts.Injuries`: `hit` (per ray, from `ShotResolver.applyDamage`), `blast` (`ShotResolver.explode`), `finish` (`Enemy.Scripts.Finishers`), `sever`, `heal`; the limp and maimed-run loop (every 0.15 s).
- `StarterPlayer.StarterPlayerScripts.GoreClient`: spurts, splats, pools, Gore off (hide, hold cut limbs on the body).
- `ServerScriptService.Persistence.Scripts.GoreSetting` + profile `goreOff` + remote `Combat.Remotes.SetGore`; the GORE button on your own player card ([[Player Card]]).
- Remote `Combat.Remotes.Gore` (UnreliableRemoteEvent): `("hit"|"sever", at, normal, dir, style, damage)` to players within 150 studs.
- Faces: `ReplicatedStorage.Crew.Faces` (`Faces.injury`, poses scream / hurt / terror / dead).
- Clips: Combat.Clips uses ArmLossR/L, MaimedRunR/L, LimpR/L, DragCrawl, ArmlessWorm, BleedOut; specs `Blender/_skill/CrimeLife/Civilians/injury_clips.py`.
- Weapon attributes: `SeversLimbs` (Machete 1, Fire Axe 1.25, Knife 0.6), `BreaksBones` (Baseball Bat, Crowbar, Baton).

## How it works
- **Hurt:** each limb (Head, Torso, arms, legs) takes damage / MaxHealth x LIMB_SCALE 1.6 (1 = ruined). Model attributes `Hurt<Limb>`, `Broken<Limb>`, `Lost<Limb>`, `AimPenalty`, `Disarmed`, `Fleeing`, `Maimed`, `LimbLost`, `CrawlClip`.
- **Wounds:** a decal part welded to the outermost surface the round met (clothes before skin), facing out, its drips down; 1 a shot, 3 a shotgun blast (WOUND_GAP 0.12 s), at most 10 a body. Tagged Gore.
- **Leg:** LIMP_AT 0.25: every WalkSpeed written comes out x (1 - 0.55 x hurt) (a WalkSpeed listener, not the AI's code); ruined or broken: Maimed: a ragdoll fall (`RagdollController.stagger`) that `Downed` recovers into its crawl, never up; bleeds out after BLEED_OUT 25 s (Tagged / Eliminated to the attacker).
- **Arm:** AimPenalty = 1 + 2 x max(right, left / 2) (EnemyAI `_applyAimError`); ruined or broken gun arm: Disarmed (EnemyAI `_fireOnce` refuses), the grip weld goes (the gun falls), ArmLoss then MaimedRun; an AI runs FLEE_TIME 7 s at 15 (EnemyAI keeps the walk speed of a Fleeing body, `outOfFight` includes it), then collapses; no AI: collapses after SHOCK_SECONDS 1.
- **Cut:** a blade at SEVER_AT 0.75 / power on that limb, or its killing blow (chance = power), a shotgun kill within POINT_BLANK 7, a blast kill within half its radius (one or two limbs); one cut per CUT_GAP 0.3 s; the joint's AnimationConstraint and BallSocket go, the pieces fall in group Ragdoll with CanQuery off (shots pass), CutFrom / CutOffset on each piece, a cap each side (the body's spurts). Head never; crew never alive.
- **Crawl styles:** both legs out (lost, broken or ruined): DragCrawl; both arms lost: ArmlessWorm; `Downed.restyle` swaps the playing crawl when it changes (MAIMED_CRAWL 0.55 of the speed). BleedOut holds the body (`Downed.hold`), plays, then the death.
- **Clips:** ArmLoss ends on MaimedRun's first pose; MaimedRun stops when the body is down, taken down, a ragdoll, dead or RUN_SECONDS 9 passed; Limp<side> (Action, legs only) plays while it moves faster than 1.5 studs/s, at speed / 3.6 (0.6 to 2.2).
- **Hold the wound:** civilians (and a disarmed body after its run) hold a torso or leg wound with the hand on that side (IKControl ClutchIK, 5 s). Never across the body.
- **Blood (client):** spurt layers Spray and Drops (DROP colour: COLOR read magenta in the sun), splats behind and below, pools under NPC corpses and stumps once still; at most 40 marks, fade after 30 s.
- **Gore off:** decals and emitters' Transparency and parts' LocalTransparencyModifier hidden (a plain table of what was hidden, pruned every 200); cut pieces held at their CutOffset each RenderStep (rigid: the pose they were cut in).
- **Heal:** back to 95 % of MaxHealth clears hurt, limp, aim, broken bones and wounds (a cut limb stays cut).

## Extend it
- A new cutting or bone-breaking weapon: set `SeversLimbs` (number) or `BreaksBones` (true) on the Tool. Nothing else.
- A new crawl or injured state: a clip through `injury_clips.py` (mirror() makes the other side), a Combat.Clips use, and a case in `crawlClip` / `tick`.

## Watch out
- Wounds sit on clothes: a ray that hits a hat far from the skin (over 1.5 studs) falls back to the skin.
- Corpses still go after 4 s (Enemy.Constants CORPSE_LINGER_DURATION): cut limbs and caps go with them; pools stay 30 s.
- A Maimed body at 5 health dies to the knife's or machete's own bleed in seconds (as designed, the kill pays).
- See [[Engine Traps MOC]]: weak tables and Instances, a player's ragdoll velocity, welds and clone positioning.

## History
- 2026-12-17: built. [[2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

See [[Batch Log]].

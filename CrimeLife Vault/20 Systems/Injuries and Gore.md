---
type: system
tags: [system, combat, gore, ragdoll, npc, faces, animation]
updated: 2026-12-19
sources: ["CityScripts/ServerScriptService.Enemy.Scripts.Injuries.luau", "CityScripts/ReplicatedStorage.Combat.Gore.luau", "CityScripts/StarterPlayer.StarterPlayerScripts.GoreClient.luau", "CityScripts/ServerScriptService.Persistence.Scripts.GoreSetting.luau", "Blender/_skill/CrimeLife/Civilians/injury_clips.py"]
---

# Injuries and Gore

**Skills:** `roblox-physics`, `roblox-characters-animation`, `roblox-vfx` (+ `animate-roblox-characters` for its clips)

## What it does
Realistic injuries on NPCs (enemies, police, civilians, guards, robbery workers, the crew; never players): wounds where they are hit, per-limb damage that changes how they move and shoot, limbs cut by blades and blasts, purple blood on the world, pain on their faces, injury clips that carry each state into the next, and a Gore setting. Built 2026-12-17 ([[2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]], study: [[Injury Ragdoll Study]]).

## Where it lives
- `ReplicatedStorage.Combat.Gore`: textures (Bruise 131182268416708 among them), colours (COLOR, DARK, DROP, BRUISE), tags (Gore, SeveredLimb, GoreStump; `BRUISE_TAG` Bruise), part to limb and cut-joint maps (`CUT_JOINT`: the nearest joint), `isOn(player)`.
- `ServerScriptService.Enemy.Scripts.Injuries`: `hit` (per ray, from `ShotResolver.applyDamage`), `blast` (`ShotResolver.explode`), `finish` (`Enemy.Scripts.Finishers`), `sever(model, joint, push, speed)`, `bump` (a car's hit, `ShotResolver.hurt`), `heal`; the limp and maimed-run loop (every 0.15 s).
- `StarterPlayer.StarterPlayerScripts.GoreClient`: spurts, splats, pools, the streak on a flying limb, the bleeding trail, the phone tier, Gore off (hide, hold cut limbs on the body).
- `ServerScriptService.Persistence.Scripts.GoreSetting` + profile `goreOff` + remote `Combat.Remotes.SetGore`; the GORE button on your own player card ([[Player Card]]).
- Remote `Combat.Remotes.Gore` (UnreliableRemoteEvent): `("hit"|"sever"|"bone", at, normal, dir, style, damage, sfx or joint, model)` to players within 150 studs; `GoreClient` hands each to `Combat.CombatAudio.gore` ([[Audio]]).
- Faces: `ReplicatedStorage.Crew.Faces` (`Faces.injury`, poses scream / hurt / terror / dead).
- Clips: Combat.Clips uses ArmLossR/L, MaimedRunR/L, LimpR/L, DragCrawl, ArmlessWorm, BleedOut; specs `Blender/_skill/CrimeLife/Civilians/injury_clips.py`.
- Weapon attributes: `SeversLimbs` (Machete 1, Fire Axe 1.25, Knife 0.6), `BreaksBones` (Baseball Bat, Crowbar, Baton).

## How it works
- **Hurt:** each limb (Head, Torso, arms, legs) takes damage / MaxHealth x LIMB_SCALE 1.6 (1 = ruined). Model attributes `Hurt<Limb>`, `Broken<Limb>`, `Lost<Limb>`, `AimPenalty`, `Disarmed`, `Fleeing`, `Maimed`, `LimbLost`, `CrawlClip`.
- **Wounds:** a decal part welded to the outermost surface the round met (clothes before skin), facing out, its drips down; 1 a shot, 3 a shotgun blast (WOUND_GAP 0.12 s), at most 10 a body. Tagged Gore.
- **Leg:** LIMP_AT 0.25: every WalkSpeed written comes out x (1 - 0.55 x hurt) (a WalkSpeed listener, not the AI's code); ruined or broken: Maimed: a ragdoll fall (`RagdollController.stagger`) that `Downed` recovers into its crawl, never up; bleeds out after BLEED_OUT 25 s (Tagged / Eliminated to the attacker).
- **Arm:** AimPenalty = 1 + 2 x max(right, left / 2) (EnemyAI `_applyAimError`); ruined or broken gun arm: Disarmed (EnemyAI `_fireOnce` refuses), the grip weld goes (the gun falls), ArmLoss then MaimedRun; an AI runs FLEE_TIME 7 s at 15 (EnemyAI keeps the walk speed of a Fleeing body, `outOfFight` includes it), then collapses; no AI: collapses after SHOCK_SECONDS 1.
- **Cut** ("Generous" since 2026-12-17, later): a blade's damage adds up per joint and cuts at SEVER_AT 0.6 / power (two machete hits, one axe hit), or its killing blow (chance = power: machete and axe always); a shotgun kill within POINT_BLANK 15 (the head its pellets crossed at 0.9, else the nearest joint at 0.8); a heavy gun's killing headshot (base damage >= HEAVY_GUN 35) at 0.7; a blast kill within BLAST_CUT_SHARE 0.75 of its radius (one or two limbs); one cut per CUT_GAP 0.3 s. **A torso blow cuts too** (`Injuries.cutJoint`): the upper torso's top half at the nearest of the neck and shoulders, its lower half at that side's shoulder, the lower torso at that side's hip. At the **nearest joint** above the part hit (a hand at the wrist, a forearm at the elbow, a foot at the ankle; the torso never). The joint's AnimationConstraint and BallSocket go, the piece is **thrown** along the blow at THROW_SPEED 20 (more for blasts and shotguns) spinning up to THROW_SPIN 14 rad/s, in group Ragdoll with CanQuery off (shots pass), CutFrom / CutOffset on each piece, a cap each side (the body's spurts). Both halves are set server-owned at the cut and once settled (a client owner dropped them through the floor). Crew never alive.
- **Decapitation** (2026-12-17 night): on a killing blow only. A blade's kill on the head (twice one limb's odds), a blade finisher, or a point-blank shotgun kill whose pellets crossed the head (every part one blast hit counts, and a pellet's line through the head counts even when the gun at the face stopped it). Caps on the neck and the head; the dead face stays on the head.
- **Concentrated gunfire:** BURST_SHARE 1/5 of MaxHealth from at least two rounds on one limb within BURST_WINDOW 0.8 s rolls BURST_CHANCE 0.6 (shotguns 1/3 and 0.35), once a burst, alive or on the kill (the head on the kill only).
- **Bruises:** blunt blows and punches bruise instead of bleeding (a decal tagged Bruise, not Gore: they stay with Gore off), sized and darkened by the hit; a beating finisher: the chest and the face; a car (`Injuries.bump`): the side it hit, by how hard. MAX_BRUISES 8 a body (the oldest goes); never collide (RagdollController); healed with the rest. NPCs only.
- **Crawl styles:** both legs out (lost, broken or ruined): DragCrawl; both arms lost: ArmlessWorm; `Downed.restyle` swaps the playing crawl when it changes (MAIMED_CRAWL 0.55 of the speed). BleedOut holds the body (`Downed.hold`), plays, then the death.
- **Clips:** ArmLoss ends on MaimedRun's first pose; MaimedRun stops when the body is down, taken down, a ragdoll, dead or RUN_SECONDS 9 passed; Limp<side> (Action, legs only) plays while it moves faster than 1.5 studs/s, at speed / 3.6 (0.6 to 2.2).
- **Hold the wound:** civilians (and a disarmed body after its run) hold a torso or leg wound with the hand on that side (IKControl ClutchIK, 5 s). Never across the body.
- **Blood (client):** spurt layers Spray and Drops (DROP colour: COLOR read magenta in the sun), splats behind and below, pools under NPC corpses and stumps once still; at most 40 marks, fade after 30 s. A flying piece leaves a purple streak for 1.5 s; a body with a stump drops a splat every TRAIL_STEP 1.6 studs it moves for 25 s (each gone after 15 s).
- **Phones** (`PreferredInput` Touch): 16 marks, 15 s, half the spray, no far-side spray, no streak, a trail drop every other step.
- **Gore off:** decals and emitters' Transparency and parts' LocalTransparencyModifier hidden (a plain table of what was hidden, pruned every 200); cut pieces held at their CutOffset each RenderStep (rigid: the pose they were cut in).
- **Heal:** back to 95 % of MaxHealth clears hurt, limp, aim, broken bones and wounds (a cut limb stays cut).

## Extend it
- A new cutting or bone-breaking weapon: set `SeversLimbs` (number) or `BreaksBones` (true) on the Tool. Nothing else.
- A new crawl or injured state: a clip through `injury_clips.py` (mirror() makes the other side), a Combat.Clips use, and a case in `crawlClip` / `tick`.

## Watch out
- Wounds sit on clothes: a ray that hits a hat far from the skin (over 1.5 studs) falls back to the skin.
- Corpses still go after 4 s (Enemy.Constants CORPSE_LINGER_DURATION): cut limbs and caps go with them; pools stay 30 s (the developer did not pick longer-lived bodies).
- Bruises on arms sit on the skin: layered clothing (coats, long sleeves) hides them.
- A cut resets both halves to automatic network ownership: set the server again, or a near player's client takes them (Corpse group: through the floor). [[Physics and Character Traps]]
- A Maimed body at 5 health dies to the knife's or machete's own bleed in seconds (as designed, the kill pays).
- See [[Engine Traps MOC]]: weak tables and Instances, a player's ragdoll velocity, welds and clone positioning.

## History
- 2026-12-17, later: "Generous" cuts (torso blows, per-joint blade damage, heavy headshots, shotguns to 15, bursts a fifth); gore and pain sounds per hit. [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]
- 2026-12-17 night: nearest joint, thrown pieces, bleeding trail, decapitation, gunfire cuts, bruises, the floor fix, the phone tier. [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]]
- 2026-12-17: built. [[2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

See [[Batch Log]].

## 2026-12-18: marks on the body, cars blow NPCs apart
- **Marks flush on the body (`place`):** wounds and bruises go on the body part only, flush (0.012) on the face the round hit, inside its edges (shrunk on a narrow face); on a non-box mesh (a dynamic head) on the hit point at `HEAD_MARK` 0.75 of the size. `outerHit` went: accessories have Box collision and the marks floated on those boxes.
- **`Injuries.blowApart(humanoid, centre)`:** a dead NPC loses `BLOW_APART` (neck, shoulders, hips), thrown out at `BLOW_SPEED` 38. `Vehicles.CarHealth.explode` calls it for everyone its blast killed.
- **A cut piece is known by `SeveredLimb`** (`sever`, `cuttable`), not by CanQuery: car drivers have CanQuery off on every part. [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## No gore on corpses (2026-12-19)
`Injuries.KILL_GRACE` 0.3 s: `npcBody` refuses a body dead longer than that (`DiedAt`, server time, set once by `RagdollController.markCorpse`), so hits, blasts, blowApart, finishers and bumps leave corpses alone (the way in was a car's dead riders blown apart). The killing blow's own cuts still land. Test `Injuries_Test` "a corpse is left alone". [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

## Headless corpses stay (2026-12-22)
- `Enemy.Constants.DECAPITATED_LINGER_DURATION` 8 s; `EnemyAI` reads `LostHead` when the normal 4 s end. [[70 Batches/2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices|2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices]]

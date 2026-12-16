---
type: batch
tags: [batch, combat, gore, animation, weapons, performance, npc]
updated: 2026-12-17
sources: ["The developer's request, 2026-12-17 night", "CityScripts/ServerScriptService.Enemy.Scripts.Injuries.luau", "CityScripts/ServerScriptService.Enemy.Scripts.FarSleep.luau", "CityScripts/StarterPlayer.StarterPlayerScripts.BackHolsterClient.luau", "Blender/_skill/CrimeLife/Weapons/equip_clips.py"]
---

# 2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation

Place: local file `Roblox Games/Crimelife city .rbxl`. **Saved by Claude** after each part (the developer asked for that, then went to sleep); never published. Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|the prompt]].

## Asked for
- Limbs cut more realistically; decapitation by a blade or a shotgun to the head; bruises from strong hits (melee, finishers, cars); a chance to shoot a limb off under concentrated fire.
- Draw and put-away clips: "the weapons just slide in and out as of now".
- Then "heavy optimisation as I notice the game became laggier" (felt in big fights).

## What changed

### Part 1: limbs, decapitation, bruises, gunfire cuts ([[Injuries and Gore]])
- **The slide, found first:** the 2026-12-09 sound overhaul (commit 690e6d9) had put sound ids into `BackHolsterClient`'s four reach clips, so every put-away and melee draw failed to load ("Asset type does not match", open since 2026-12-16). The four ids are restored.
- **The nearest joint:** a hand comes off at the wrist, a forearm at the elbow, a foot at the ankle (`Gore.CUT_JOINT`); the head at the neck. The torso is never cut.
- **Limbs fly with the blow:** `Injuries.sever(model, joint, push, speed)` throws the piece along the hit at THROW_SPEED 20 (more for blasts and shotguns) with up to THROW_SPIN 14 rad/s; on PC, a purple streak behind it for 1.5 s.
- **A bleeding trail:** a body with a stump drops a small splat every 1.6 studs it moves, for 25 s after the cut (each gone after 15 s).
- **Decapitation** (stylised: a purple cap on the neck and on the head, a spurt, the dead face on the head): a blade's killing blow to the head (twice one limb's odds), a blade finisher, or a point-blank shotgun kill whose pellets crossed the head. A living head never comes off.
- **Concentrated gunfire:** a third of the body's MaxHealth on one limb within 0.5 s rolls a 35 % cut, once a burst, alive or on the kill (the head on the kill only; never a crew member's limb while alive).
- **Bruises** (tag `Bruise`, not `Gore`, so they stay with Gore off; texture 131182268416708, purple core, yellow-green rim): blunt blows and punches bruise instead of bleeding, sized and darkened by the hit; a beating finisher leaves one on the chest and one on the face; a car hit bruises the side it struck (`Injuries.bump` from `ShotResolver.hurt`, cause Car). At most 8 a body, the oldest goes; healing clears them.
- **Cut bodies fell through the floor:** a cut splits the body in two assemblies, both fall back to automatic network ownership, a near player's client took them, and in the Corpse group (no floor collision there) they dropped out of the world within 2 s. `sever` sets the server as owner now and again once the split settles.
- **Shotgun pellets missed the head:** only the killing pellet reached `Injuries.hit` dead, and an aiming gunman's pistol and hand stopped the pellets aimed at the face (0 heads in 5 point-blank kills). Every part one blast hit now counts, and a pellet whose line ran through the head counts for it: 3 heads in 8 kills (blasts that hit only the torso or the hand rightly miss).

### Part 2: draw and put-away clips ([[Viewmodels and Weapon Animation]])
- 16 new clips (animate-roblox-characters, `Blender/_skill/CrimeLife/Weapons/equip_clips.py`, upper body, Action4, group 4998611): put-aways to the back and the hip for each gun type (AR, PI, SG, RL), plus draws and put-aways from the back and the hip for blades and blunt weapons. Ids in [[Viewmodels and Weapon Animation]].
- `Blaster.CategoryClips`: HolsterBack / HolsterHip and the moment the weapon leaves the hand (BackStow / HipStow) for AutoRifle, Pistol, Shotgun and Launcher.
- `BackHolsterClient`: a melee row (Blade, Blunt) with its own clips and timings; the stowed copy rides the hand until the clip's stow moment, then settles on the back or in the pocket (it used to slide on a fixed timer).
- First person: putting a weapon away lowers the viewmodel arm off screen (`WeaponViewmodelMotion:putAway`, 0.22 s) before the camera goes back to third person; a gun-to-gun swap stays in first person as before.
- Players have no fists tool: the fist draw clips stayed crew-only.

### Part 3: optimisation (picks: code and effects first, lower effects on phones, fewer NPCs far away)
- **Far sleep** (`Enemy.Scripts.FarSleep`, new): a calm NPC (patrolling, no target, not hurt, not seated) with no player within 560 studs stops: it stands anchored, out of physics and off its AI's think. It wakes when a player comes within 520, when it is hurt, seated or leaves the Workspace, or when its AI stops being calm. Used by `EnemyAI` (checked once a second), `GuardPost` (passive guards) and `CivilianService` (walkers off their spot). Police patrols skip legs for sleeping officers; a dispatch to one moves it to Search, which wakes it.
- **Server code:** `HitReaction` drops a body from its spring loop once settled (it stepped every body for the full 2 s).
- **Client code:** `CityLife` birds only move when their pose changes; `DayNight` applies light 10 times a second, not every frame; `DialogModule` turns heads only for NPCs within look range (a near list rebuilt 4 times a second; it walked every NPC in the city each frame) and skips far prompts; `CombatActions` checks distance first; `Footsteps` lost a stray `print(ray)` and a per-step `RaycastParams.new()`; `CharacterOutlines` keeps each outline on its body (no reshuffle, writes only on change); `DamageDirectionIndicator` reuses an arrow from the same side (at most 8) and cancels old fades; `OverheadFixedSize` skips billboards behind the camera; `UI.Kit` batches billboard refits (one pass every 0.3 s).
- **Phones** (`UserInputService.PreferredInput` Touch, like CityLife): blood marks 16 (40 on PC) and 15 s, half the spray, no far-side spray, no streak on a flying limb, a trail drop every other step; hit sparks and dust halved.
- Traffic already despawns far cars (at most 10), so it was left alone.

## Decisions
- Picks in [[Weapon and Combat Decisions]]. Claude's calls: far sleep at 560 studs, wake at 520 (outside the 512 streaming radius, a gap so a body at the edge does not flicker); a sleeper wakes on any damage; bruises are not gore; fist clips crew-only; the phone tier by `PreferredInput`. [[Enemy and World Decisions]]

## Asset sources
- Bruise texture: drawn (`tools/vfx/gore_textures.py`), uploaded 131182268416708.
- 16 clips: Blender (animate-roblox-characters), uploaded to group 4998611. No Creator Store assets this batch.

## Statement check
- "The limb system need to be more realistic": nearest joint, thrown pieces, bleeding trail. Met.
- "decapitate teh head by slicing off the head or shotgun on the head": blade kill, blade finisher, point-blank shotgun. Met (3 heads in 8 point-blank kills; a blast that misses the head takes none).
- "Add bruises ... from strong hits like melee or finishers or crashed by a car": all three. Met; on NPCs only (pick).
- "when teh body gets too much bullet at once ... shoot of the limb": a third of health on one limb in 0.5 s, 35 %. Met.
- "the weapons just slide in and out": restored ids, 16 new clips, first-person put-away. Met for guns and melee; no fists tool exists for players.
- "do heavy optimisation": measured before and after, numbers below. Met for server and client code; real phone frame rates not measurable here ([[Performance Measurement]]).
- Free cursor, mobile first, camera home: no GUI added; camera home done.

## Verified
- **Suites:** city 519 / 520 from a temporary Script in Play; the one fail was the new `FarSleep_Test` reading `StreamingTargetRadius` (game scripts cannot), fixed, its rerun 5 / 5. Heist `RunAll` 789 / 0 (it read 787 / 1: see below). Mutants: Injuries (three constants broken, all caught); FarSleep without its wake hooks (2 fail); GuardPost never sleeping (the new Guard spec fails).
- **The heist suite caught a regression:** "a guard walks a beat round its post outside a robbery" failed because the spec's post stands far from every player, where a passive guard now sleeps. The balcony spec next to it then passed for the wrong reason. `GuardPost:_farAway` is now a method; `GuardSpec` stands a player near (its fresh copy only) and gained a far sleep spec (asleep alone, awake when a player comes, asleep again, awake for a robbery).
- **On screen (part 1):** a headless body with caps on the neck and the head and a pool under it; a bruise round an eye.
- **Part 2 in Play:** every draw and put-away clip plays (Crowbar back 0.90 s, Machete hip 0.77 s, AK hip 0.60 s, Glock hip 0.50 s); the pocket copy rides the hand; in first person the viewmodel arm went off screen in about 0.18 s before the camera left first person. Review GIFs for all 16: `Blender/_skill/CrimeLife/Weapons/gif/` (the melee put-aways are their draws reversed, checked frame for frame).
- **Far sleep in Play:** 38 of 79 NPCs asleep in a quiet city; an enemy woke when the player came within 60 studs and attacked; a far kill unanchored and ragdolled the body; a hurt sleeping guard woke and slept again (not provoked, nobody near, as designed); outlines went only to the characters in range; a civilian's head still turns to the player (-34 and +65 degrees either side); 18 sleeping civilians all on their idle clip (a sleeper is streamed in up to 512 studs, so one put to sleep mid-step would have walked in place: `updateLocomotion` once at sleep).
- **Server, a fixed fight** (16 enemies, 5 hits a second, same session, far sleep off then on): Lua 3.44 to 2.84 s per 20 s; heartbeat 3.22 to 2.85 ms; physics 7.74 to 6.85 ms; contacts 518 to 393; asleep 27 to 80. `_thinkPatrol` 0.363 to 0.007 s, `_findVisibleTarget` 0.197 to 0.016, `GuardPost` 0.122 to 0.024. Quiet city physics 4.85 ms (before) to 1.68 ms.
- **Client:** quiet city per 20 s: CityLife pose 0.204 to 0.014 s, its PivotTo 0.213 to 0.037, DayNight 0.105 to 0.014, DialogModule 0.199 to 0.009 (15 s). In the fixed fight, 2.73 to 2.35 s per 20 s: KitSkinner 0.215 to 0.012, Kit refits 0.158 to 0.028, CharacterOutlines 0.134 to 0.052, DamageDirectionIndicator 0.099 to 0.013, Highlight.Adornee 0.097 to 0.034.
- Console: no new errors; only the known ones (sound 113356549160785 not approved, 81504106 and 124987465 not found) and 1541634 not approved, which is in no template, script or world part (likely a civilian's avatar item).

## Not verified
- Nobody has played it on a phone; the phone tier is checked by reading only.
- A real blade finisher's decapitation and a car's bruise were tested through code paths, not watched in a live fight.
- Bruises on arms are hidden under layered clothing (coats, long sleeves), like wounds on the skin.
- Studio's memory read 9.1 GB during part 3 (the vault's restart line is about 10 GB).

## Left open
- Client leaders now: Roblox's own camera (Poppercam, 0.23 s per 20 s), OverheadFixedSize 0.18, SolarAudio Movement 0.14, crew Faces 0.13, VehicleClient 0.11, CombatActions pick 0.10. [[Open Items]]
- Server leaders now: Spherecast 0.15 s, GetAttribute 0.14, pathfinding 0.14, Clone 0.12, GetPartBoundsInBox 0.12 per 20 s (CarDriver and others).

## Links
[[Batch Log]] · [[Injuries and Gore]] · [[Viewmodels and Weapon Animation]] · [[Enemies and Spawner]] · [[Civilians]] · [[Performance Measurement]] · [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|the first injuries batch]]

---
type: batch
tags: [batch, police, npc-ai, lighting, robbery, vehicles, casino, gui, performance, tests]
updated: 2026-12-02
sources: ["[[2026-12-02 Police AI Cinematic Graphics Robbery Triggers Car Explosions Upload Ring]] (prompt, 4 picker answers)", "Studio session 2026-12-02 night (local file Crimelife city.rbxl)", "OBT studio-mirror Enemy hit reactions (read as reference, not changed)", "Research the same night: GTA V last-known-position search, Dishonored 2 guard mastermind, Left 4 Dead director, F.E.A.R. and Killzone cover, flank and suppression, Jeff Orkin's callouts, utility cover scoring (The Last of Us, XCOM)"]
---

# Police Squad AI, Golden Hour, Robbery Triggers

## Asked for
Bugs: hovering a crate card doubled its card strip (only the crate icon and the buttons should move); NPCs inside a robbery building could be shot from outside without starting it; a tree should still fall but stop the car there, with a camera shake (and shakes wherever else they fit); aiming a gun at police or any law enforcement turns them hostile; NPC, police and criminal overheads one size at any distance; clicking speeds up dialogue; a car explosion blows up its surroundings and throws and hurts the people round it; a glowing ring round each casino upload computer, green with the player in it, red without; carried objects that despawn come back at their first spot; the red barrier when the casino cools down; text vertically centred on pills and boxes. Additions: optimise the game; a cinematic, realistic look with our skybox that hides where the map is cut off; police that think, move in real time, call for backup on an earpiece (animation through the pipeline), react to hits like OBT, and stop facing walls, wandering and ignoring the player who shoots them. Picks: aimed-at police warn, then turn hostile; dialogue click only on the bubble; golden hour; backup brings real officers, shouted lines, hit sparks and dust (no blood), and more SFX on top.

## What changed
**Police brain** (`ServerScriptService.Wanted.PoliceBrain`, new ModuleScript): a light squad "mastermind" over `EnemyAI`. Every second the officers fighting the same suspect get roles, nearest first: one holds and suppresses (strafes 5 studs every 1.8 to 3.4 s where open), the rest flank left and right (70° round the suspect at `clamp(engage x 0.55, 16, 36)` studs), and the farthest, when the suspect has had no call for 25 s and the police cap has room, stops, plays the earpiece clip and radios (2.6 s); 2 officers (`Police` or `Armed Police`) then stand up out of the suspect's sight, are told about them for 45 s and come in with a siren. The spot comes from the dispatcher's finder (25 to 60 studs round the caller, then 40 to 80 round the suspect, 5 path checks each), then, for back alleys the street navmesh doesn't reach, a spot 15 to 40 studs round the caller on its own floor that the caller can walk to. Shouted lines over the officer's head (spot, shots fired, flanking, suppressing, reloading, lost them, radio, backup, officer down, suspect down, warning, calm, hurt, searching), one per officer every 3.2 s at most, to players within 140 studs.
**Memory and the first shot:** a player who shoots an officer or a guard becomes at least 1 star, and every officer within 90 studs takes that player as a target for 45 s even without stars (`EnemyAI:provoke`, `_accepts`), then investigates the spot.
**Aimed at** (`PoliceClient` reports 4 times a second, the server checks gun, range 160 and line of sight): the officer or guard shouts a warning ("Drop the weapon!") and faces the player; 2 s on them, or a shot, turns them hostile with 1 star; lowering the gun in time calms them.
**EnemyAI** for police: no more facing walls (`_openness`, `_faceOpen`: idle glances and the search look-around turn toward open space, patrol picks the most open of 5 destinations, walking releases the facing); idle officers sometimes touch their earpiece (every 25 to 60 s, half the time); callouts on spotting, losing, reloading, an officer down and the suspect down; the radio pauses its fire.
**Hit reactions** (`Enemy.Scripts.HitReaction`, server): OBT-style joint springs on the NPC's neck, waist, shoulders and knees (stiffness 170, damping 13, kick by tier: flinch, stagger, knockdown; up to 55°, 2 s), applied on the server's `PreSimulation` so every player sees them; each hit is also sent to nearby players (`Enemy.NpcHit`), whose `NpcHitReact` plays sparks and a dust puff at the hit point (no blood), a body thud, and a grunt now and then.
**Police sounds** (`PoliceClient`): a radio squelch on radio lines and the earpiece clip, a short siren where backup stands up. The callout bubble sits 16 px above the officer's nameplate at any distance (same anchor, pixel offset).
**Golden hour** (Edit, `Lighting`): Realistic style, a fixed low sun at 18° toward the Honey Sun Sky's painted sun (ClockTime 12, latitude -48), warm ambient and colour shift, Atmosphere density 0.27 with a warm haze 1.05 that hides the map's end, Bloom, Sun rays, a `CinematicGrade` colour correction, soft warm clouds; the old default `Sky` moved to `ServerStorage` as "Sky (unused since 2026-12-02)".
**Robbery triggers:** shooting a staff member or guard standing in a location's zone starts that robbery for the shooter, wherever they stand (`LocationServer`, `HeistServer`; not while it runs or cools down).
**Cars:** a tree stops the car dead (speed and spin to 0) as it falls, with a crash sound and a hard camera kick (`CarCrashClient`); a shared `UI.CameraShake` (strongest wins, undone before the camera scripts) also shakes for explosions and RPG blasts within 90 studs and for hits of 15+ health (`CameraShakeClient`). An exploding car knocks every tree, bush and prop within 22 studs away from it, hurts people within 22 (85 at the centre, thrown 95), hurts other cars (45 at the centre) and throws loose parts (`CarHealth`, `Vehicles.Knockables` new, shared with `CarCrash`).
**Casino:** a ring of 40 neon segments and a faint disc round each upload computer, at its upload range (18), shown only while that upload runs; green when you stand in it, red when you don't (`CasinoServer` builds and shows, `UploadRingClient` colours). The main entrance barrier (`OpenCloseBarrier`, tag `CasinoAccessBarrier`) now seals on cooldown like the others, with their striped textures and slide sound.
**Carried objects** that despawn come back at their first spot with their first prompt (`SupplyObject`); a supplier's hidden object hides again and waits to be handed out.
**GUI:** crate card hover moves only the chest art (scale 1.1, tilt) (`CrateController`); the kit lifts pill, button and tag text by its lip so it sits in the middle of the face (`UI.Kit` `LIP_SHIFT` Button 14, Pill 14, Tag 5 art px x SliceScale); a click or tap on the NPC's speech bubble finishes the line (`DialogModule`); inside a robbery building the other buildings' far badges hide (`HeistClient`).
**Overheads:** the client already showed every overhead in pixels; Edit now matches (13 converted at 34 px a stud: the 6 quest givers, the supplier, the `EnemyGUI` template, the casino upload labels, the C4 countdown, the quest replies).
**Optimisation:** robbery zones answer "who is inside" with box math on each player's root (box grown by 1.5 / 3 / 1.5 studs) instead of an engine overlap query (`Heist.Components.Zone`).
**Tests:** `ZoneSpec` (real sweep: far zone empty, a rotated zone round a root holds it), `SupplyObjectSpec` (despawn back to the first spot; the supplier's object), and three stale expectations from earlier batches (`CasinoSpec` upload range 18, `CashClaimVFXSpec` reads `UI.Icons.Cash`, `Admin_Test` 22 owner-only actions; Studio's `Admin_Test` also carried a 2026-11-28 edit the mirror missed, now merged).

## Decisions
- Shooting police or a guard, or keeping a gun on one for 2 s after the warning, makes the player at least 1 star; officers within 90 studs hunt that player for 45 s even without stars.
- Police fight as a squad: one suppresses, the rest flank, the farthest radios for 2 real officers every 25 s while the cap has room.
- The city's look is a fixed golden hour with the Honey Sun Sky; no day and night cycle.
- A despawned carried object returns to its first spot; a supplier's object hides again.
- Robbery zones count a player by their root inside the box (plus half a body), not by any part touching it.

## Asset sources
World: Honey Sun Sky (already in Lighting), the SlowFoods barrier's textures and slide sound copied to the casino barrier, the existing upload computers. Creator Store sounds: 9118026930 (Pro Sound Effects "Radio Static 5"), 94414774820152 ("single police siren short"), 9113568338 (Pro Sound Effects "Boxing Hits 9"), 118159008749338 ("Damage grunt 2"). Animation: the earpiece radio clip generated with Studio's animation generator, `rbxassetid://139203812102567` (its KeyframeSequence kept in `ServerStorage.RBX_ASSISTANT_ANIMGEN`). Built-in particle textures (sparkles, smoke). No Blender, nothing bought.

## Statement check
- Crate hover: met (capture: only the chest grows and tilts; the strip keeps sliding).
- Shot from outside starts the robbery: met (a hit on the SlowFoods cashier with the tester outside the zone: `SlowFoodsState` Active).
- Tree stops the car, camera shake, shakes elsewhere: met for the stop (probe 18 studs out, palm knocked, speed 55 to 0); the shake runs through the same calls (not measured on screen).
- Aiming at police: met (warning "Drop the weapon!", 1 star at 2.6 s, "Police! Don't move!", the officer shot the tester dead).
- Overheads one size: met in Play (EnemyGUI read 170 x 40 px on the client); Edit converted to match.
- Dialogue click on the bubble: code only (see Not verified).
- Car explosion: met (6 of 6 knockables within 22 studs knocked; an officer 10 studs away 100 to 35, thrown at 31 studs/s).
- Upload ring green and red: met (a clone of the ring: green inside, red outside, capture).
- Carried objects back at their spot: met by the specs (5 updated, 1 new, all pass).
- Casino barrier: bound at boot (`CasinoAccessBarrier=1`) with the others' look; the seal itself not run (no casino cooldown in a test).
- Pill text centred: met (captures: CASH, KEYS, BACK, MELEE, DRAG TO ROTATE, stat numbers, COMMON).
- Optimise: met (server script time over a 20 s window 4,064 ms to 318 ms).
- Golden hour, haze hiding the map's end: met (captures from the earlier part of the night).
- Police AI: squad roles, memory, callouts, earpiece, radio, hit springs (torso lean 22° on a hit against 8° idle), sparks and sounds in place; backup spawning seen failing in a back alley, fixed with the caller fallback (5 of 5 spots found there), not seen spawning live afterwards.
- [[Developer Statements]]: no overlaps (callout bubble 16 px above the nameplate at any distance; far robbery badges hide inside buildings); no dash punctuation in the new lines; police are NPCs only; blood stays out (sparks and dust); phones: the bubble and ring are world GUI in pixels, the aim check works from the screen centre on touch too (not run on a phone); optimised (above).

## Common sense extras
The callout bubble never stacks (a new line replaces the officer's old one) and fades after 2.4 s; lowering the gun calms a warned officer; the radio pauses the caller's fire; backup arrives with a siren and a line; an officer down and a suspect down are called; the ring shows only while its upload runs; a supplier's object goes back to the supplier rather than lying in the world; the camera shake never stacks (the strongest wins); hit sounds and sparks only within 150 studs; command bar test cars, rings and the shield removed; the zone test runs without any player too.

## Verified
Play (local file): aim warning to hostile; the officer killing the tester; two Deagle hits (100 to 30, lean 22°); radio at 0.4 s after the hit; robbery trigger from outside; upload ring colours; car explosion; tree stop; crate hover; pill text; all four new sounds and the earpiece clip load (`PreloadAsync` Success). Optimisation: script profiler, server 4,064 ms before and 318 ms after over 20 s (zones 3,515 ms before, gone after; `GetPartsInPart` and `GetPartBoundsInBox` both 0.94 ms a call on these zones); client Lua about 10 ms a second in all (GuideArrow the largest at 2.4 ms/s), left alone. Tests: heist `RunAll` 784 passed, 0 failed (775 / 8 before the spec fixes); city suite 420 / 421 with the one failure the stale admin count, `Admin_Test` 17 / 17 after it. Boot logs: no errors or warnings beyond the known footstep sounds. Mirrors: 29 changed or new scripts match Studio. Saved to the local file. Camera home.

## Not verified
Phones and tablets; two players; backup officers standing up live after the alley fallback; the casino barrier sealing on a real cooldown and a real upload with the ring; the dialogue click (the quest prompt never showed for the tester during the robbery test); the camera shake on screen; the full city suite after the admin count fix (only `Admin_Test` re-run).

## Left open
- The earpiece clip is owned by the developer's account (generated in Studio): if the place moves to a group, it needs re-uploading there.
- Golden hour costs some GPU (Realistic, bloom, sun rays, atmosphere); phones scale effects down by quality level, not measured here.
- The full city suite should run once more after the admin count fix.

## Links
[[2026-12-02 Police AI Cinematic Graphics Robbery Triggers Car Explosions Upload Ring]] · [[Police and Wanted]] · [[Enemies and Spawner]] · [[Robbery Heists and Getaway]] · [[Vehicles and Garage]] · [[HUD and UI Shell]] · [[Nameplates and Billboards]] · [[Quests and Dialogue]] · [[Performance Measurement]] · [[Unit Test Runner]] · [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

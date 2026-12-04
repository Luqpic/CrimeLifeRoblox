---
type: batch
tags: [batch, vehicles, traffic, police, civilians, ragdoll, death-screen, weapons]
updated: 2026-12-05
sources: ["The developer's request with a 166 s screen recording of Criminal Life and one picker round, 2026-12-05: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|the prompt]]", "Studio live reads and Play measurements, Crimelife city.rbxl (local file), 2026-12-05"]
---

# 2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos

Place: Crimelife City, local file `Roblox Games/Crimelife city.rbxl`. Not saved by Claude; not published.

## Asked for
"Add more reactions to cars (cars can also ram you over and ragdoll you)", with a screen recording of Criminal Life: their driving is "way better" (ours "very unstable and bugs alot especially when hitting civilians and cars"), their death screen is nicer, hitting civilians with weapons is more responsive, their police chase is more chaotic. "Study, analyse the recording and improve on top of our game." What the recording shows is in [[90 Reference/Original Prompts/Tycoon/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|the prompt note]].
Picked: car reactions "Drivers react", "Spin-outs and pile-ups", "Skid marks that stay", "Bump feedback"; death screen "Slanted ribbon, cause as title"; civilian hits "Damage numbers", "Every hit reacts", "Downed and begging", "Kill rewards pop" and "Make them more ragdoll-like"; police "More cars, earlier", "Roadblocks", "Shooting from cars".

## What changed
- **Driving through people and cars** ([[Vehicles and Garage]], [[Traffic and Police Cars]]). Measured first: our car at 62 studs/s into three civilians was thrown 68 to 89 studs/s up, tipped to 0.41 upright, spun 11.2 rad/s; at 72 into a stopped traffic car it stopped dead (72 to 1 in 0.2 s) and the traffic car never moved. Both because the player's client simulates its car and the server everything else: to the client a body or an NPC car is a wall.
  - Collision groups (`VehicleService`): `Players` (players' characters, Default's pairs), `Car` (a slow or parked car), `CarFast` (a moving car: off with players, civilians, police and gangs). Every car's Chassis (its only solid part) switches by speed, over 12 studs/s CarFast, under 8 Car (`CarCrash.fastGroup` on the server for all cars; `VehicleClient` at once for the car you drive). People are run over by the ram instead.
  - NPC cars near a driving player are simulated on that player's machine (`CarDriver.handTo`, every 0.25 s, nearest driver within 45 studs, attribute PhysicsBy). The client reports its hits (`Remotes.CarHit`, checked: tag NpcCar, closing 0 to 300, 10 a second, the reporter's car within 40 studs or PhysicsBy them): the car is knocked loose (from 20 studs/s; police chase cars are hardy), loses health by the closing speed, and other players see the crash. The client lets a non-hardy car go at once and gives it a spin by the hit; a loose car it runs has its suspension stepped there (`VehicleClient.stepLoose`), and reports what it hits in turn (pile-ups, `CarCrashClient.pileUps`).
- **Cars run people over** (`CarCrash`): traffic and police cars (tag NpcCar) throw and hurt whoever is on foot in their way from 12 studs/s, players too; a police car's kill is its officer's ("RUN OVER BY THE POLICE"), a traffic car's nobody's. Players now get up through the get-up clip too (`RagdollController.recover`: their root goes back to them after it).
- **Car reactions** (`TrafficService`, from the morning): a driver whose car is rammed loose or shot to pieces bails out and runs (a real civilian at the door); a head-on car honks and swerves; fleeing cars ignore people in the way. **Bump feedback** (`CarCrashClient`): every hit of the car you drive from 10 studs/s plays sparks, a crunch and a camera kick by how hard, at once (collision summaries on its Chassis; the server's late "crash" for your own car is skipped then). **Skid marks** stay 20 s and fade over the last quarter (`VehicleFX`), drawn only with the wheels on the road (airborne cars drew them in mid-air).
- **Civilian hits** ([[Civilians]]): every hit pops its own big number by the head ("-24", gold "Headshot! -38"; `IndicatorClient` turns the server's running total into per-hit numbers); a hit that leaves a civilian at 35 % or less drops it **downed**: a ragdoll for 9 s with a health bar over it, begging (11 new lines, one every 2.6 s and one at every hit); another hit finishes it, left alone it gets up and runs. More ragdoll-like: civilians take 1.6 times the joint kick and a headshot drops them. More hurt lines.
- **Kill rewards pop** (new `KillPops`): "+XP" floats off the body (`KillConfirmed` now carries the XP and where), a civilian's kill bursts 2 or 3 small bills ($3 to $12, picked up as any drop) with "$" labels, and kills 4 s apart or closer show "x2 DOUBLE KILL", "x3 TRIPLE KILL", "x4 QUAD KILL", then "RAMPAGE"; run-overs count (`ShotResolver.hurt` fires Eliminated).
- **Death screen** ([[Death Screen]]): a slanted red ribbon slides in across the middle, the cause as its big title, "BACK ON YOUR FEET IN 5" ("RELEASED IN" for a bust) under it, a red cross badge spinning in on its left, the roast small below; the world goes dark grey (`DeathGrade`). The old banner plate, pill and skull are gone from the template (and from `KitMap`).
- **Police chaos** ([[Police and Wanted]], [[Traffic and Police Cars]]): cars from 2 stars, 1 / 3 / 4 / 6 at 2 / 3 / 4 / 5 stars (cap 12 with roadblocks; roles 5 and 6 ram and cut in). The side cars carry a gunner on the window facing the target: from 3 stars, within 95 studs and in sight of a target who drives, he leans out (seat weld moved and rolled), shows the red aim line 0.45 s and fires 3 real shots (ShotResolver, the template's damage 9). From 4 stars, every 25 s while the target drives fast: a roadblock of two cruisers across the road 170 to 320 studs ahead, noses in toward them, two officers on foot behind; rammed hard, a block car spins off.

## Decisions
- People are never solid to a moving car; the ram decides what happens to them ([[Vehicle and Traffic Decisions]]).
- An NPC car's physics runs where the nearest driving player is; that client is trusted with hit reports only inside the server's checks.
- The roadblock and the gunners reuse the cruisers, `PoliceDispatcher` officers and `ShotResolver`: no second police AI.

## Asset sources
- World and code only: the cruiser rig, `EnemyTemplates.Police` and its Mateba with its Idle and Shoot clips, the existing crash, metal and pickup sounds, the cash drop. No new assets.

## Statement check
- "cars can also ram you over and ragdoll you": traffic and police cars throw players, who get up with the clip. Met.
- "very unstable and bugs alot especially when hitting civilians and cars": measured before and after (below). Met for the two cases measured.
- "the death screen is nicer": the picked ribbon design. Met (screenshot).
- "the weapon ary system to hitting the civilians is more responsive": numbers, every-hit lines, downed and begging, kill pops, more ragdoll. Met by read-back; not felt with a real gun.
- "their police chase is more chaotic": more cars earlier, gunners, roadblocks. Met.
- [[Common Sense Completeness]]: players get up too; gunners only on the window facing you (no shots through their own car); roadblocks leave room to squeeze past; a downed civilian cannot be picked to phone the police, put its hands up or duck. Mobile first: the banner and the ribbon are scale-sized with floors and caps; not seen on a phone.

## Verified
- Crowd run (Play, three civilians on the road, the car at 71 studs/s): upright 1.00 (was 0.41), spin 0.7 rad/s at most (was 11.2), vertical -4.0 to 4.3 studs/s (was +68 to +89); the civilians thrown and up again. One run lost 13 studs/s at the crowd, the repeat none (no contacts logged); the wheels skip bodies.
- Car into a stopped traffic car at 72: handed to the client at 45 studs, 72 to 31 at the hit and driving on (was 72 to 1), the traffic car shoved to 63 studs/s and spun 7.8 rad/s, let go by the client at once. It then sat on its belly until "Loose" arrived and its springs threw it 6 studs up: the client now steps it from its own let-go (not re-measured).
- A player run over by a traffic car at 45 studs/s: ragdolled at 3.2 s (104 to 86 health), the get-up clip at 4.7 s with the root held, then back to the player (owner, Running state).
- Police at 4 stars: 4 cars, 2 with gunners, both leaning out (seat weld offsets +-1.1, 0.6), the car took 78 damage in 3.5 s of driving; roadblock 313 studs ahead, two cars facing (-0.95, -0.32) and (0.94, -0.33), 6 officers on foot nearby; screenshot.
- Civilian hits (server-made hits through the real remotes and events): 24 / 20 / 22 left one at 34 health and downed (ragdolled, Downed set); numbers read back "-30" then "Headshot! -38", the downed bar at 0.32; two kills 0.5 s apart showed "x2 DOUBLE KILL" (560 x 56 px) and dropped 5 bills, the XP levelled the tester 1 to 2.
- Death screen: screenshot of the ribbon ("GAVE UP ON LIFE", "BACK ON YOUR FEET IN 4", the badge, the roast, the grey blurred world).
- Suites: city 445 / 445 (temporary Script, ForceField), heist RunAll 788 passed, 0 failed. Boot logs: nothing new (only the specs' own warnings). All 17 changed scripts compile.

## Not verified
- With a real gun: the numbers and the downed state on screen (read back only), the gunner's shots hitting a moving player in a car, the lean pose from close up.
- The pile-up report path (a loose car this machine runs hitting a third car), and the let-go spin re-measured after the belly fix.
- The call fix live (a downed civilian was picked to phone the police; fixed after, not re-run), the downed bar and lines on screen.
- Phones and pads (ribbon, streak banner, damage numbers), two players (another player seeing your bumps, a handed car changing hands).

## Left open
See [[Open Items]]: save the place, then the mirrors (`CityScripts`); feel the drive and the hits with real input; phone check of the new GUIs.

## Links
[[Vehicles and Garage]] · [[Traffic and Police Cars]] · [[Civilians]] · [[Ragdoll]] · [[Death Screen]] · [[Police and Wanted]] · [[Physics and Character Traps]] · [[Batch Log]]

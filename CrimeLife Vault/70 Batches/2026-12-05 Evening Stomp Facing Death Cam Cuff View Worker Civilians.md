---
type: batch
tags: [batch, finishers, camera, death-screen, lifts, arrests, police, sounds, melee, enemies, civilians, robbery, cosmetics, build-rules]
updated: 2026-12-06
sources: ["The developer's message, 2026-12-05 evening, with a screenshot and four picker rounds: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build|the prompt]]", "Studio live reads and Play measurements, Crimelife city.rbxl, 2026-12-05 evening to 2026-12-06", "CityMerge/builds/2026-12-05-lifts.luau"]
---

# 2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians

Place: Crimelife City, local file `Roblox Games/Crimelife city.rbxl`. **Saved to the local file by Claude** (picker "Yes, save each phase"); `CityScripts` mirrors refreshed (18 changed, 4 new). Not published. This is **Part A** of the request; Part B (the crew) follows in its own batches, see [[00 Start/Current Work|Current Work]].

## Asked for
Ten bugs (the body following the camera during a stomp with a weapon out, the death camera through walls underground, the bank lift's prompt seen through walls, the cuffed view: bars and only the cuff prompt, layered clothing on first join, gunshots on a machete hit, the crowbar and axe hit sounds, police roasts while cuffed, z-fighting in the lift cabs and a rule against it, doubled criminal overheads) and two changes (robbery workers get the civilian mechanics; walking into a robbery gives its stars). Picks: in [[90 Reference/Original Prompts/Tycoon/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build|the prompt note]].

## What changed
- **1. The body never follows the camera while something scripted owns it** (new `ReplicatedStorage.Modules.BodyFacing`, [[Camera Authority]]). `BodyFacing.owned(character)` is the one answer to "may the camera turn this body now?": true for `MoveAction` (roll, climb), `TakingDown` (finishers, takedowns, the stomp), `BodyLocked` (robbery holds, set by `InteractionAnimations`, and any new scripted move), the player's `Cuffed`, an anchored root, or PlatformStand. `ShoulderCamera` (a gun out) and `SmoothShiftLock` ask it before turning the body, and the shoulder camera also stops tilting the waist and neck. Measured with a Glock out and the body turned 90° on the client: free, it snapped back to the camera (1.9°); stomping, it stayed at 90°.
- **2. Death camera never through a wall** (`DeathScreen`, [[Death Screen]]). The pan (16 up, 6 back) sweeps a 0.7-stud sphere from just over the body to where it wants the camera and stops 0.3 in front of the first anchored thing. Bodies, cars and loose props are looked past (`panBlock`): the first version stopped on the arresting officer 2 studs away and held the BUSTED camera inside the head (measured, fixed, re-measured: it climbs 1.7 to 11.9 studs away with nothing between). Measured in the bank vault (ceiling 12.5 studs up): the camera holds at y -106.5, a stud under the ceiling, where it used to climb through it.
- **3. Bank lift prompts** ([[Robbery Heists and Getaway]]): every lift prompt (calls and rides) needs line of sight (`Lift`, was `RequiresLineOfSight = false`).
- **4. Cuffed view** (`ArrestClient`, [[Police and Wanted]]): the cinematic bars, overheads off, and every ProximityPrompt off (`ProximityPromptService.Enabled = false`: a nearby prompt took the E the break-free binding waited for); all back when the cuffs come off. Measured: cuffed, bars on, only NotificationGui and the bars on screen, prompts off, camera at 8.8 studs, FOV 56; after the bust, prompts on, bars gone, FOV 70, the HUD back.
- **8. Police roasts** (`PoliceBrain` LINES.roast, 16 kid-safe lines; `Arrests` `ROAST_RANGE` 26, `ROAST_EVERY` 2.2 s): while cuffed, officers within range take turns, never the same one twice running. Measured: the arrest line at 0 s, roasts at 1.6, 4.5, 7.1, 9.4 and 12.4 s, until the bust.
- **5. Layered clothing on first join** (new LocalScript `StarterPlayerScripts.LayeredClothingRefresh`, [[Cosmetics and Skins]]): on every client, for every character, 0.5 s after its last WrapLayer arrives it preloads the clothing meshes and toggles each WrapLayer off and on (the cage re-fits). Measured: the refresh ran 0.6 s after the coat arrived and the coat rendered normally after it.
- **6. "Gunshots" on a machete hit** ([[Melee]]): every client sound during a real machete hit was logged; no gunshot played (the hit grunt 118159008749338 followed the swing). Two sounds that read as shots were changed: the laser-tag hit marker (`GuiController`) now plays for guns only (a melee weapon's own Hit sound already plays), and a car hitting a person plays a body impact (`CarCrashClient` SOUNDS.body 9113525391) instead of the metal crash. The root cause is not certain; see Left open.
- **7. Hit sounds** ([[Melee]]): the Crowbar's Hit is the axe's old one (111155812664366), on the shop crowbar and the Thugs' (`ServerStorage.Weapons`, `EnemyTemplates.Thug`, the ThugSpawner's); the Fire Axe's is Pro Sound Effects "Sword Hit 2" (9119746592: blade into wood with a metal ring).
- **9. Z-fighting** (new `ServerStorage.BuildTools.ZFightCheck`, rule [[No Coplanar Faces]]): it finds visible block faces that point the same way, lie in one plane (0.02) and overlap. The lifts had 46 pairs at first; the cab parts were resized and offset (floor 0.03 over the room's floor, ceiling 0.05 over the cab's top, sides 0.1 shorter, indicators off the walls) and the build file `CityMerge/builds/2026-12-05-lifts.luau` matches and runs the check at its end. Now: no coplanar faces.
- **10. Doubled criminal overheads** ([[Enemies and Spawner]]): two enemies stood in one spot (the screenshot's "THTHUG" and two bars). `EnemyAI`: a patrolling or searching enemy within 2.2 studs of another (flat, |dy| < 3) steps aside and holds the step 0.7 s (the patrol code had undone it at once). `GuardPost` (the bank's and casino's guards run their own patrol): a guard stopped on another walks on. Measured over 50 s: overlaps only as single 0.5 s samples (one police pair at 1.17 studs); the vault guards that stood stacked 4.5 s now part.
- **11. Robbery workers are civilians when hit** ([[Civilians]], [[Robbery Heists and Getaway]]; picker "Full civilian set"). `CivilianService.WORKERS` (BankClerk, Cashier, SlowFoodsManager, Gas2GoCashier, NewsWorker, CasinoCashier); the first hit adopts the worker (`CivilianService.adopt`: unanchored, attribute `Adopted`, the civilian loop with hit reactions, the crawl when low, the stomp, begging, kill pay and crimes). An adopted worker first runs out of its building's entrance (jumping on Jump waypoints), then flees like any civilian; the victim is never the one who phones the police. `NPCReactionAnimator` and `FleeingManager` stand down on `Adopted` (the SlowFoods Manager's key prompt stays). `NPCSpawnManager` restocks a lost post (adopted or dead) 30 s later when no robbery runs and no player is within 30 studs; a dead worker's body stays until the restock. Measured: Gas2Go cashiers out of the shop (61 studs in 12 s); both posts restocked; a clerk to the crawl at 5 HP; a NewsWorker stomped to death; kills raised the stars (1 to 2); a cashier hit mid-robbery ran 32 studs and the robbery stayed Active.
- **12. Walking into a robbery** ([[Police and Wanted]]; picker "The robbery's alarm level"): `LocationServer` (SlowFoods, Gas2Go, NewsStation, Casino) and `HeistServer` (the bank's lobby while Active) call `WantedService.onAlarm` for a player who walks in. Measured at Gas2Go: 0 to 2 stars on walking back in.

## Decisions
- One module answers "may the camera turn this body"; every new scripted move sets `BodyLocked` (or anchors the root) while it runs ([[Admin, Animation and Camera Decisions]]).
- The death camera stops at anchored world only; bodies and cars never hold it.
- Robbery workers stay robbery props until hit; the first hit makes them civilians for good, and the post restocks out of sight ([[Robbery Decisions]]).
- No two visible faces in one plane: every build runs `ZFightCheck` before it is called done ([[No Coplanar Faces]]).

## Asset sources
- Creator Store: Pro Sound Effects "Sword Hit 2" 9119746592 (axe), "Body Impact 1" 9113525391 (car into a person). The crowbar reuses the axe's old hit 111155812664366.
- World: the lift cabs resized in place; nothing new built.

## Statement check
- "my character would follow the camera, even when I am performing a stomp finisher. Please ensure this problem doesn't arise again": met (measured), and every scripted hold now goes through `BodyFacing`.
- "ensure my camera doesn't go past the wall when I am underground": met (measured in the vault).
- "Ensure the prompt is not see through for the lift in the bank": met (line of sight on every lift prompt); not looked at through a wall live.
- "add the cinematic borders and also ensure I only see the handcuffed prompt": met (measured).
- "My 3d clothing sometimes gets buggy when I first join": a refresh after the clothes arrive; the real first download cannot be reproduced in Studio (cached assets).
- "Remove whatever gun shots I hear when I attack a civilian using the machete": no gunshot found in a logged hit; the two likely sounds changed. Needs your ear.
- "Change the hit sound of the crowbar to the axe's hit sound and find a better sound for the axe": met.
- "give a ragebait speech by the polices mocking you": met (measured).
- "There were z-fighting in the elevator models ... ensure no builds have this issue in the future": met (0 pairs, rule and checker).
- "There were bugs in the overhead of the criminals": met (no lasting overlaps, measured).
- "Cashiers, bank clerks, manager and all the NPC workers ... the same civilian mechanics": met (measured on Gas2Go, the bank and NewsStation).
- "When you enter a place that's being robbed, you immediately get stars too": met (measured at Gas2Go).
- [[Common Sense Completeness]]: hit workers restock, robberies keep working with a worker gone, the victim never makes the call, the cuff prompt can't lose its E to another prompt, the death camera never sits inside a body.

## Verified
- Play read-backs above. City suite 453 / 453 (Workers_Test new: restock rule, `BodyFacing.owned`, `ZFightCheck` on two test parts), heist RunAll 788 passed, 0 failed (command bar). All edited scripts compile; logs clean but for the old water footstep sounds ("not authorized", not this batch). The DeathScreen `panBlock` change came after the suites (client only; measured live).

## Not verified
- The first-join clothing glitch itself (Studio has the assets cached); the lift prompt through a wall by eye; the SlowFoods Manager's path out at agent radius 2 (NoPath; it falls back to running away) and the NewsWorker's (no path out); phones and pads; two players.

## Left open
- Bug 6: if the machete still sounds like gunshots, record where you stand and what is near (cars, police). See [[Open Items]].

## Links
[[Camera Authority]] · [[Death Screen]] · [[Police and Wanted]] · [[Melee]] · [[Enemies and Spawner]] · [[Civilians]] · [[Robbery Heists and Getaway]] · [[Cosmetics and Skins]] · [[No Coplanar Faces]] · [[Batch Log]]

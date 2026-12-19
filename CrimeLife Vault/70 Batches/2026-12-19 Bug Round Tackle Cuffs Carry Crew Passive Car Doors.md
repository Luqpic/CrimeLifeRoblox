---
type: batch
tags: [batch, bugs, animation, police, crew, vehicles, robbery]
updated: 2026-12-19
sources: ["the developer's request, 2026-12-19", "Blender/_skill/CrimeLife/Civilians/police_clips.py, arrest_scene_clips.py, carry_clips.py, crew_walk_clips.py, door_clips.py", "Art/Cars/Sculta/to_fbx.py, Art/Cars/add_doors.luau, Art/Cars/rig_cars.luau"]
---

# 2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors

## Asked for
Six bugs (a carried item took a hotbar slot and blocked weapons; no tyres after new rims; gore still on corpses; cut-up bodies fell through the world; the first-person finisher turned the body to the camera; outlines past the limit should favour criminals, police, crew and players) and seven animation jobs (a police tackle and arrest, a cuffing cutscene, a pick-up and hold per carried supply, a police set that draws only when needed, the same for security, a passive walk for every crew member, all weapon viewmodels, opening doors to get in and out of cars). Pickers: set the carry down for a gun; tackle a fleeing suspect at 1-2 stars, 30 %; the cuff scene on every arrest, about 3 s; own pick-up and hold each; the police's own set through the skill; crew mirror you and any threat; an own calm walk for every member (45); audit every weapon; cut real front doors that swing; Blender free; save after each part; outlines: civilians first, then the farthest. Plan: 75 clips. [[90 Reference/Original Prompts/Tycoon/2026-12-19 Carry Slot Rims Corpse Gore Tackle Cuff Scene Police Crew Passive Viewmodels Car Doors|Prompt]]

## What changed
**Bugs**
- **Carry:** a carried supply takes no hotbar slot (`InventoryController.SETTINGS newTool` skips `IsSupplyCarryTool`); equipping a gun or weapon while carrying sets the item down first (`EquipService` -> `CarryState:SetDown`, which drops it at `CarryState.dropSpot`, moved from SuppliesServer).
- **Rims:** the pack wheels are nearly all rim with a hairline tyre, so a style is now a welded `<corner>_RimFace` (MeshPart, sized to the car's own wheel pocket) on the car's own wheel (`CarLook.setRims`, RIM_POCKET 0.62, RIM_FIT 0.97, RIM_DEPTH 0.08, RIM_PROUD 0.05); Stock removes them.
- **Corpses:** shots and blasts already skipped Health 0; the way in was a car's riders blown apart after death. `Injuries` refuses a body dead longer than `KILL_GRACE` 0.3 s (`DiedAt`, set by `RagdollController.markCorpse`).
- **Falling pieces:** the Corpse collision group did not collide with Default (the floor); a client-owned head fell to -507. Corpse now collides with Default and not with Players.
- **First-person finisher:** its side shot is fixed at the pair's direction and midpoint from the start (`FinisherClient` shot `dir` / `mid`), so a thrown body no longer swings the camera; facing the camera 0.99 -> 0.08.
- **Outlines:** bystanders sort last, then by distance (`CharacterOutlines` side "other"); 6 / 6 police and gang outlined among 31 near civilians.

**Animation and systems** (every clip through animate-roblox-characters: FINAL audit, qc, treadmill for walks; GIFs in `Blender/_skill/CrimeLife/Civilians/gif/`)
- **Viewmodels:** 23 rifle-skeleton guns held both hands 2.6 to 3.9 studs off the gun (donor rests); `WeaponViewmodelMotion.fitGrips` puts the AK47's approved grips on each gun's own box (bullpup and top-feed further forward). 61 / 61 hands on the gun.
- **Police set (5 clips):** PoliceIdleCalm, PoliceWalkCalm (gun away), PoliceAlertIdle, PoliceTacWalk, PoliceRun on 51 rigs (Police, Armed Police, Security, GuardTemplate). `EnemyAI.loadClips` (calm set, the category's draw and holster from `CategoryClips`), `EnemyAI.holsterGun` (quiet at spawn); `GuardPost` holsters while nothing is wrong. Hands on the belt are out of reach of the R15 arm (1.73 studs): relaxed arms.
- **Tackle and cuff scene (3 clips):** PoliceTackle, CuffGrabbed, CuffGrabCop. `Arrests.tackleStep` (every think of an officer with its cuffs out): a 30 % roll every 2.5 s on a fleeing suspect 3.5 to 22 studs off, a sprint at 26 for 3 s, a dive within 8 (reach 14), the suspect ragdolled 1.8 s, GetUpFront. Then every arrest: the officer 2.5 studs behind, a 3 s close-up of your face (`ArrestClient.sceneShot`), into the Cuffed loop.
- **Carry (12 clips):** CarryBox / Barrel / ATM / GoldBar / Jewel / Camera holds and their PickUp clips (`Civilians/carry_clips.py`). A new client `CarryGrips` keeps the item between both hands every frame (the Tool's Grip only fits one pose: items swung through the legs and the floor), on the ground until the hands close (`CarryStart`, `CarryGrab`), never under the carrier's ground; the tools carry `CarryClip`, `CarryHold` (+ `CarryLift`, `CarryOneHand`, `CarryFromFloor`). Pick-ups play at weight 50 (Movement's IdleLegs layer, Action4 too, halved the squat).
- **Crew passive (45 clips):** a calm walk per member (`Civilians/crew_walk_clips.py`, 15 personality styles, each member's own changes and a fixed spread), `Crew.Config.CALM_WALK`, `AnimWalkCalm`. `CrewService` passive: no fight, target, standoff or threat and the owner holding no weapon: the weapon stays away. `EnemyAI` walks a calm walk up to 23.2 studs/s (1.6 x 14.5) so it shows at the owner's pace.
- **Car doors (6 clips + models):** `to_fbx.py cut_doors` cuts both front doors and their windows out of all 20 bodies (EXACT booleans, a nudged retry and self-intersection mode); re-uploaded; `add_doors.luau` swapped Body and Glass in place and hung `Door<side>` on Motor6D `DoorHinge<side>` on all 20 rigs (`rig_cars.luau` does the same on a rebuild). Clips DoorOpenL/R, DoorShutL/R, DoorPushL/R. `SeatHop`: open -> hop -> shut, push -> climb -> shut (`doorFor`, `swingDoor`, remote `DoorBeat`); `VehicleClient` swings watched cars' doors by `Door<side>` (65 degrees, 0.35 s), plays the beats, lets the wheel go while the driver's door is open; `CarLook` paints the doors; crew swing the door getting in and out; police leave the driver's door open when they get out.

## Decisions
- The tackle is a dive into a ragdoll plus the shared GetUpFront: 3 new clips for that group, not 4.
- Draw and holster for police and crew reuse `CategoryClips` (the player's own), not new clips.
- Two-handed holds sit at the chest: the R15 arm cannot hold anything lower without the forearms cutting the torso.
- Doors are cut from the bodies (the design review asked for no seams; the developer's picker this batch overrides it for the front doors only).
- [[Admin, Animation and Camera Decisions]] · [[Vehicle and Traffic Decisions]] · [[Enemy and World Decisions]] · [[Robbery Decisions]]

## Asset sources
Blender (the skill's R15 rig, 71 clips: 5 police, 3 arrest, 12 carry, 45 crew, 6 doors); the 20 car bodies re-cut in Blender from the existing Sculta GLBs (no new modelling, no Creator Store parts). Uploaded to the group through Open Cloud.

## Statement check
- "when I hold an item, tehre's liek a new slot": met (no slot). "I can't equip guns ... when I am holding an item": met (set down, picker).
- "I don't see tyres when I buy new rims": met (own tyre kept, the style as a face).
- "Gore system still apply to corpse": met (0 gore 1 s after death). "drop to bewlo teh world": met (rests at 1.5).
- "my player is facing teh camera": met (0.08).
- "prioritise highlighst for criminals, police, crew and player": met.
- "police tackling a player down and arrest ... a chance": met (30 %, fleeing, 1-2 stars).
- "a cutscene ... grab ypur hands ... close up of your face and teh polce hbehind you": met (3 s, every arrest).
- "carry each supplying objects": met (6 pick-ups, 6 holds).
- "a police set ... walk without a gun ... draw out their guns when they need to (same for security)": met.
- "each crew member ... passive mode": met (45 walks, mirror you + any threat).
- "Fix all teh viewmodel animation for all weapons": met for the grips (61 / 61); reloads not captured.
- "open doors and get in and get out": met (20 cars, both front doors).

## Verified
- Each bug in Play (numbers above). Tackle: dive 13.8 studs, ragdoll at 4.7 s, cuffed 7.3 s, busted. Police: 9 / 9 patrolling holstered, calm clips. Carry: all six on the player, steps under 0.31 stud a frame, the floor at worst 0.08, holds clear of the body. Crew: Brick's gun hidden and his calm walk at rate 1.1 to 1.6 while I walked unarmed; the crowbar out, his gun out. Doors: in (stood at the door, opened, hop, seated 2.9 s, shut 3.7 s) and out (push, climb, shut 8.1 s) on the Cruiser; doors open in the world (paint matches).
- Tests: city 569 / 569 (new `CarRims_Test`, `ViewmodelGrips_Test`, `CarryClips_Test`, `CarDoors_Test`, more in `Injuries_Test`, `Arrests_Test`, `PoliceAnims_Test`), heist 792 / 0.
- Saved to the local file after each part; camera home.

## Not verified
- Phones (no new GUI; the cuff close-up on a phone not seen). A second player watching the door clips and carry (CarryGrips runs for every character on every screen; not watched).
- The gold bar's mesh does not load in this local file (asset permission, pre-existing), so its hold was placed by numbers.
- Crew and police door use, and the other 19 cars' doors, not walked in Play (the rigs checked by `CarDoors_Test`).
- A weapon reload in first person (the test reload never started).

## Left open
- The open clip shows about 0.5 s before the hop (the server's timing; the rider's round trip eats the rest).
- Crew get in by appearing in the seat (as before) with the door swinging and the shut clip; no walk to the door.
- Studio caches an updated animation version: re-uploaded clips need a new id to be checked in the same session.

## Links
[[Inventory and Hotbar]] · [[Vehicles and Garage]] · [[Injuries and Gore]] · [[Ragdoll]] · [[Melee]] · [[Nameplates and Billboards]] · [[Viewmodels and Weapon Animation]] · [[Police and Wanted]] · [[Crew]] · [[Robbery Heists and Getaway]] · [[Traffic and Police Cars]] · [[Physics and Character Traps]] · [[Luau and Scripting Traps]]

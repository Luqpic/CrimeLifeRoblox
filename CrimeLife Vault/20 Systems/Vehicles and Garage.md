---
type: system
tags: [system, vehicles, garage, ui]
updated: 2026-12-24
sources: ["[[2026-12-11 Driving Polish Reset Self-Righting Drive Animations]]", "[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "70 Batches/2026-12-03 Civilians Round 2 Weapons Cars.md", "70 Batches/2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation.md", "OBT studio-mirror/ReplicatedStorage/Vehicles/Chassis.lua (ported)"]
---

# Vehicles and Garage

**Skills:** `roblox-physics`, `roblox-input`, `roblox-ui` (load these for work here; CrimeLife's way wins: [[Roblox Skills]])

## What it does
Players buy cars with cash, customise them in a garage (paint, rims, underglow, upgrades) and park their selected car anywhere near them by pointing: a green ghost can park, a red one says why not. One car each; only its owner drives it. Built 2026-12-01 ([[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]).

## Where it lives
- Shared: `ReplicatedStorage.Vehicles`: `Chassis` (OBT's raycast suspension, unchanged), `Catalog` (cars, prices, options, the tune), `CarLook` (paint, rims, underglow, tune onto a model), `Placement` (the spawn test), `Cars` (the six rigs), `Remotes.Garage` (RemoteFunction, made by the server).
- Server: `ServerScriptService.Vehicles.VehicleService`.
- Client: `StarterPlayer.StarterPlayerScripts.VehicleClient`; the garage menu since 2026-12-24 is `StarterGui.GarageStreetGui` (`BuildScripts.BuildGarageStreetGui`, `Vehicles.GarageStreet`, the car on `Vehicles.GarageStage`; [[Comic GUI Kit]]); GUI `StarterGui.GarageGui` (the old Garage menu is removed; DriveHud, PlaceHud, Templates.ItemCard); the CAR button `Custom Inventory.garageButton` (and key G).
- Art: `Art/Cars/Paint` (36 paint textures, `roblox_ids.json`).

## How it works
- **Rigs** (`Vehicles.Cars.<Key>`): `Chassis` (invisible collider box, the root; `Root` attachment, `Force` VectorForce and `Turn` Torque, both world-relative), `FL FR RL RR` attachments (attributes Front, Side) at the suspension mounts, `<corner>_Tyre` Motor6Ds to the `<corner>_Wheel` meshes (attribute Offset = the wheel's rest orientation), four `Ballast` parts at the corners, `Body` (massless, no collision), `DriveSeat` (VehicleSeat), `Underglow` (neon strip with a PointLight). Car attributes are the Chassis tune (Stiffness, Damping, RestLength, WheelRadius, Torque, TopSpeed, SteerAngle, Grip, DriveSplit) plus FactoryTexture. Wheels sit on y = 0 at the origin.
- **Bodies** come from the GlazzVex "Low Poly Cars Pack" (Creator Store 78100533916748), split into body and wheels with the mesh splitter. Keys: Hatch, Wagon, Cruiser, Cab, CrewVan, Mobster.
- **Catalog** prices (cash): by run since 2026-12-23: Hatch 2,500 and Wagon 6,000 for beginners, Pickup to Cab 55,000 to 100,000 (run 1), Ambulance to Mobster 750,000 to 1,500,000 (run 2), Luxury to Supercar 7 to 14 million (run 3), each one to two minutes of the income at the end of its run; paint 500, rims 750, underglow 1,000 once per car; upgrades Engine, Tyres, Handling at 1,500, 3,500, 7,000 (each level +8, +10, +8 % of the car's stat). `Catalog.tune(key, upgrades)` is the one formula.
- **Paint** swaps the body's TextureID for a recoloured copy of the car's own texture (a MeshPart's Color does not tint its texture). **Rims** put another car's wheels (same corners) on, scaled to this car's wheel radius. **Underglow** shows the strip in a colour.
- **Saves**: `profile.Data.cars = { owned, selected, mods }`, checked against the catalog on load. The client reads it from the player attribute `Garage` (JSON).
- **Spawning**: `Placement.check(key, at, yaw, from, extra, ownCar)` = ground under the point, within `SPAWN_RANGE` 150 studs, slope normal.Y at least 0.85, nothing solid within 60 studs above, nothing collidable in the car's box. The server re-runs it, holds an 8 s cooldown, removes the old car and parks the new one anchored, `ModelStreamingMode` PersistentPerPlayer for its owner.
- **Driving**: sitting in your own DriveSeat unanchors the car and gives your client its physics; `VehicleClient` steps the Chassis on Heartbeat with the seat's throttle and steer. Keys since 2026-12-04: SPACE (pad X, touch DRIFT) drifts, SHIFT (pad R1, touch BOOST) boosts, F (pad B, touch OUT) gets out of any seat, H (DPadUp) honks, S brakes and reverses (section below). After you leave it keeps holding the car until the server anchors it (3 s still), so it never drops onto its belly.
- **Garage**: a client-only room at 600, 2600, 0 with the car on a turntable; the camera is scripted while open. The menu fit-scales to a 1100 x 690 safe area. A strip item previews on the car before buying.

## Extend it
- A new car: split the mesh into body and four wheels, run the rig builder in [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]] (same steps), recolour its texture for the paints, add a Catalog row.
- A new option list: add it to Catalog, the server's `unlockAndSet`, CarLook and the garage tabs.

## Watch out
- Rims change only outside driving: the Chassis reads each wheel's Offset when it starts.
- Only the driver poses the wheels: closed 2026-12-04 (every screen probes and poses the cars near it).
- MeshPart MeshId cannot change at runtime: rims replace the wheel part and rewire its Motor6D.

## Getting in: Drive and Ride (2026-12-01)
Every rig has `Passenger1` (front), `Passenger2` and `Passenger3` (rear) welded to the Chassis; all seats `CanTouch` off. `VehicleService.seatPrompts` adds a `SeatPrompt` per seat (Drive on the DriveSeat for the owner, Ride on the passenger seats; attributes `Drive`, `PromptLabel`; `OnePerButton`); the server checks each press (alive, not seated, seat free, 12 studs, only the owner drives) and calls `Sit`; despawn empties every seat. `VehicleClient` shows Drive only to the owner, Ride only to others, hides taken seats and every prompt while you sit. Out: jump. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## Drag the car, placement controls (2026-12-01 night)
The garage car turns with a drag on any free spot (`UI.DragSpin`, world mode), its show turn resuming 2 s later. Placement: right mouse turns the camera; Q, pad B or CANCEL end it; R or ROTATE turn the car 45 degrees; the bar (`GarageGui.PlaceHud`) 400 wide, left of the quest card. Refusals are red error cards. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## History
- 2026-12-04: drift, nitro boost, F out, horn, car effects, other screens' wheels. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
- 2026-12-02 (night): trees stop the car, camera shake, explosion blast on the surroundings. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]
- 2026-12-02: crashes, car health, buy celebrations. [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]
- 2026-12-01 (night): drag the car, placement controls. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]
- 2026-12-01 (evening): getting in: drive and ride. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]
- 2026-12-01: built (cars, garage, point-to-spawn, driving). [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## Drag and tabs (2026-12-01 late night)
The car takes the drag's yaw change since the last frame (`carDragSeen`): it used to take only the change across `DragSpin.step`, the release spin, so it turned after you let go. The tab row shows only once the car on show is yours. Prices, the action button and the balance carry the cash icon. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

## Crashes, car health, buy celebrations (2026-12-02)
`ServerScriptService.Vehicles.CarCrash` (Script): rams (every 0.1 s at 18 studs/s or more, people in the car's box ahead thrown and hurt: NPCs 0.9, players 0.3 of their health at top speed, via `ShotResolver.hurt` credited to the driver; 3 car health each), hard crashes (flat speed down 25 studs/s within 0.15 s: `(drop - 15) x 0.6` health; `Remotes.CarFx` "crash" / "ram" for sounds, chips and the riders' camera kick) and knocks (`Remotes.Knock`: tag `CarKnock`, attribute `KnockKind` tree / bush / prop; min speeds 30 / 8 / 16; attributes `KnockAt`, `KnockDir`; collisions off for 60 s; costs 6 / 0 / 2). `StarterPlayerScripts.CarCrashClient`: the driver's look-ahead (0.15 s, ghosts the object locally, slows the car, kicks the camera), every client's topple (about its base toward `KnockDir`, accelerating, a bounce, 2.5 s on the ground, a fade; a bush bursts), the return fade, the sounds. `ServerScriptService.Vehicles.CarHealth` (module): `setup` at spawn (Health / MaxHealth 100, hood smoke under 40 %, fire under 20 %), `hit`, `carOf`, `mayHurt` (NPCs always; never your own car or the one you ride; another player's car where PvP lets you hurt its owner), `explode` (riders out and dead, 14 stud blast, the car flies apart in group `CarWreck` and fades, owner attribute `CarReadyAt` = now + `Catalog.WRECK_WAIT` 30; `spawn` refuses until then). Cars carry `TopSpeed`. Gunfire and RPG blasts reach it through `ShotResolver`; a driver is visible to NPCs through their car. The drive HUD's `Health` row (icon, kit bar, number) follows the car. Buying a car, a part or an upgrade celebrates (`celebrateCar`, `celebrateUpgrade`: swoop, flash, confetti, banner, fanfare). [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

## Trees stop the car, shake, blast on the surroundings (2026-12-02 night)
`CarCrashClient`: `SLOW` tree 0 (bush 0.97, prop 0.92), a tree also zeroes the spin and plays the crash sound; `KICK` tree 1.1 through the shared `UI.CameraShake` (`shake(strength, time?)`, the strongest wins, undone before the camera scripts at `Camera - 1`, applied at `Camera + 2`). `CameraShakeClient` shakes for an `Explosion` or `RPGBlast` within 90 studs and for a health drop of 15+. `CarHealth.explode`: `BLAST_RADIUS` 22, `BLAST_DAMAGE` 85, `BLAST_PUSH` 95; knocks every `Vehicles.Knockables.within(centre, 22)` object away from the centre; other cars `BLAST_CARS` 45 at the centre; loose unanchored parts thrown. `Vehicles.Knockables` (new ModuleScript: `down`, `isDown`, `within`, `boxOf`) is shared by `CarCrash` and `CarHealth`. Measured: palm knocked with the probe 18 studs out, speed 55 to 0; 6 of 6 knockables within 22 studs knocked, an officer 10 studs away 100 to 35 and thrown at 31 studs/s. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]

## Spawn beside roads, crash box to the body (2026-12-03 night)
- Placing: the cursor ray in `VehicleClient` respects CanCollide (the roads' invisible light slabs 12 studs up, canopies and zones stopped it, and the ground test under that point found nothing). `Placement.check` drives over a kerb, footpath or step up to `STEP` 1.5 studs and sets the car on the highest one under it; it returns the lift, and `VehicleService` leaves a lifted car unanchored to settle before it parks. 12 of 12 grass spots beside roads accepted.
- Crash box: `CarCrash`'s ram box is the body's own box (was 1.5 studs wider on every side); `CarCrashClient`'s look-ahead is speed x 0.05 s + 1.5 (was 0.15 s + 3, 16 studs at speed), and non-colliding canopies and palm leaves are not obstacles (bushes still are). Developer: "Car's crash sensitivity hitbox is too high" (picker "Hitbox reaches too far").
- "Spawn a car while having one and decline, can't get to the old car": not reproduced (cancel by button and Q, a cooldown refusal and a replace each left the old car drivable). [[2026-12-03 Civilians Round 2 Weapons Cars]]

## Drift, boost, effects (2026-12-04)
- **Drift** (`Chassis`): the handbrake above 15 studs/s sets `drift` toward 1 in 0.1 s (back in 0.35 s): rear grip x `DriftGrip` 0.35, the rear keeps driving on the throttle (off it, 0.25 of a lock), the front wheels point along the car's motion plus 10 degrees x steer (`wheelAngle`, up to 55: it counter-steers by itself), a spring on the body's yaw (45 / 9 x its yaw inertia) holds the tail `DriftAngle` 35 degrees past the motion at full steer (half at a light touch), and 85 % of the tyres' pull against the motion is given back on the throttle. Below 15 studs/s the handbrake is a full rear lock (parking, the settle after you leave). Measured: all six rigs hold 29 to 32 degrees at 70 studs/s (before: 70 to 0 in 1.2 s).
- **Boost:** a 4 s nitro bar (`NITRO_MAX`), refilled in 8 s off the boost, 0.5 s back after running dry; `Chassis` boost (x1.8 acceleration, x1.25 top speed). The drive HUD's `Nitro` row (blue, grey while dry; a NOS tag until the developer's icon comes). `Remotes.CarState("boost" | "horn", on)` (driver only, 10 a second): attribute `Boost` on the car, the Chassis' `Horn` (OBT's 587945238) played by the server.
- **Effects** (`ReplicatedStorage.Vehicles.VehicleFX`, new): per car within 150 studs of the camera, made once: rear dust and skid trails while sliding, blue flames and roof wind trails while boosting, an engine loop by revs (OBT's 358130654), a tyre screech loop by slide (73429750798250), a whoosh as a boost starts (95621752377347), a police car's light bar flashing. No trails on the lowest graphics levels. The view widens 10 degrees with speed and 8 more with boost.
- **Other screens:** every car not driven here is probed at 20 Hz and posed every frame (its wheels turned and spun), engine on while someone sits at the wheel or attribute `Driven` is set. Closes the old open item "only the driver poses the wheels".
- **Phones:** `GarageGui.DriveTouch` (BOOST 100, DRIFT 90, OUT 64, clear of the jump button), shown while you sit in a car (BOOST and DRIFT to the driver only); the drive HUD moves to the top, left of the wanted stars, without the key hint. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]

## Through people, bumps, skid marks that stay (2026-12-05)
- A moving car is `CarFast` (off with every character), a slow one `Car`: `VehicleClient` switches the driven car's Chassis at once, `CarCrash.fastGroup` every car on the server. Players' characters are group `Players` (Default's pairs).
- `CarCrashClient` bumps: collision summaries on the driven car's Chassis, from 10 studs/s: metal clang, the crash sound from 25, neon sparks and a camera kick by how hard; an NPC car hit at 18+ is reported (`Remotes.CarHit`) and, run on this machine and not hardy, let go and spun at once. Loose NPC cars run here report their own hits (pile-ups).
- `VehicleFX` skids: `SKID_LIFE` 20 s, dark for 15 then fading; skids, dust and screech only with 2+ wheels on the ground (state `grounded`). [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]

## Exact knocks, wheels by walls, free-rolling hit cars, own damage (2026-12-05 night)
- `CarCrashClient`'s look-ahead uses `GetPartsInPart` with an invisible probe (bounding boxes knocked trees up to 9 studs early). `Chassis.probe`: a wheel sphere that meets a wall finds the road under it with a thin ray. `Chassis.freeRoll` (FREE_GRIP 0.45, no hold-still) for loose NPC cars run on a client (`VehicleClient.stepLoose`).
- Your car loses half of what an NPC car you hit loses (`CarDriver` CarHit, `CarHitAt`); `CarCrash` leaves crashes into NPC cars to that report. RAM_SELF 1 a person. Seated players are never thrown out of their car by a blast (`ShotResolver`). [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]

## Crew passengers (2026-12-06)
When the owner sits in a car (any seat of a model with a `DriveSeat`), their crew members within 40 studs take its free passenger `Seat`s. They play PoliceCars' seated clip and hold their AI (no fights from the seat), and get out with a jump when the owner leaves that car. A seat a crew member holds is taken for other players' Ride prompts (open item). Driving with a crew member aboard was not measured. [[Crew]] [[70 Batches/2026-12-06 Crew B2 One Follower|2026-12-06 Crew B2 One Follower]]

## The car explosion is an anime marker (2026-12-08)
`CarHealth.boom` clones `RPGBlast` with FXSize 22 and `FXAt` (the Blender Blast recipe, `Combat.AnimeFX`); the engine Explosion stays but is invisible, as the camera shake's cue; the bang is unchanged. Shows nothing until the sheets are uploaded. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## Parked on the ground (2026-12-09)
`Vehicles.Placement.park(car)` stops a car and anchors it, first setting it down upright on its heading on the ground under it when there is more than `AIR` (0.8 studs) of air. `groundGap` measures that air. Ground ignores characters, cars and unanchored parts. `VehicleService` parks through it, and a 2 s sweep re-parks any anchored `PlayerCar` or `NpcCar` left in the air. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## Your own car takes your damage (2026-12-09 evening)
`CarHealth.mayHurt`: the owner's shots and blasts hurt their own car (developer: "I want it to get hurt"); nobody's from inside the car. [[70 Batches/2026-12-09 Crew Car Exit Store Icon Own Car Damage|2026-12-09 Crew Car Exit Store Icon Own Car Damage]]

## Sculpted fleet, 15 garage cars (2026-12-10)
Every body is traced from the developer's blueprint sheets and sculpted in Sculta (`Art/Cars/Blueprints/gen_car.py`, the standard in `memory/model-from-references.md`), converted by `Art/Cars/Sculta/to_fbx.py` and rigged by `Art/Cars/rig_cars.luau`. Five more garage cars: Offroad (Ridge Runner), TowTruck, Ambulance, Limo, Armored. `CarHealth` reads `BaseHealth` (Armored 250, SWAT 200). [[70 Batches/2026-12-10 Sculta Car Fleet From Blueprints|2026-12-10 Sculta Car Fleet From Blueprints]]

## Low-poly fleet and the Executive Sedan (2026-12-11)
The developer's design review: every body is now low-poly (`CAR_STYLE=low` in `gen_car.py`; details painted as 0.03 cut-ins, lamps as `LampHead` / `LampTail` Neon parts the rig welds on, 2-3 thick grille bars, wheels 8 % bigger, one 0.08 chamfer from `to_fbx.py`). A 16th garage car, `Luxury` (Executive Sedan, 45,000, order 13). [[70 Batches/2026-12-11 Low-Poly Car Fleet From Design Review|2026-12-11 Low-Poly Car Fleet From Design Review]]

## Engine volume (2026-12-10)
The developer heard no engine: it played at 0.22 on a quiet loop. `VehicleFX` now 0.6 plus up to 0.35 with speed; the Openverse batch brings a recorded engine. [[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]

## Steady chassis, reset, self-righting, driving animations (2026-12-11)
- **Chassis:** each corner's spring, damper, bump stop and anti-roll bar run in 1/240 s steps inside the frame (`cornerPush`, any frame rate); the damper reads the body's speed at the mount; corners sprung for their own load share (`LOAD_SHARE`); `ANTI_ROLL` 0.5, `ANTI_PITCH` 0.6; self-righting on its side or roof when stopped (0.8 s, then about 2 s to upright); one live table `Chassis.TUNE_LIVE`. The driver's step runs on PreSimulation.
- **RESET:** X / pad Y / touch RESET (`DriveTouch.Reset`) -> `CarState("reset")` -> `VehicleService.resetCar`: fade (`Fading`, `FadeInAt`), upright 1.5 over the ground (`Placement.setDown`) or at `lastSafe`, back to the driver; 4 s apart. Automatic under the map or wedged over for 4 s. `Placement.park` sets a tipped car upright (`UPRIGHT` 0.7).
- **Hands on the wheel:** `SteerLeft` / `SteerRight` IKControls on every DriveSeat occupant (VehicleService), aimed at the Chassis' `LeftGrip` / `RightGrip` (Chassis attributes `SteerHub`, `SteerAxis`, `SteerRim` 0.62; `rig_cars.luau` builds them); each screen enables those of the cars it watches (`VehicleClient.handsOn`), off with a Tool, the right one off while reversing.
- **Clips** (`Catalog.SEAT_CLIPS`): DriveIdle, DriveLeanL / R (by the steer), DriveLookBack (reversing), DriveBoost, DriveCrash (a 25 studs/s drop in 0.15 s), RideIdle (passengers); NPC drivers DriveIdle, crew passengers RideIdle.
- **Measure changes with** `ServerStorage.DevTools.DriveBench` (Play, Server): `B.start(tests, oldChassis, newChassis)` runs both side by side in the same frames; `B.report()`.
[[70 Batches/2026-12-11 Driving Polish Reset Self-Righting Drive Animations|2026-12-11 Driving Polish Reset Self-Righting Drive Animations]]

## Under a car, OBT hop in and climb out, calm driving (2026-12-11, later)
- **Under a car:** `Placement.carGroup(chassis, now)` is the one rule for both callers (`CarCrash`, `VehicleClient`): `CarFast` above 12 studs/s, `Car` below 8 or anchored, and a car that would be `Car` stays `CarFast` while `Placement.personInside` finds a living, unseated humanoid in its Chassis box (checked every 0.25 s). Test `CarGroup_Test`.
- **Hop in, climb out (OBT's):** `ServerScriptService.Vehicles.SeatHop` (`hopIn` from the seat prompts; `Remotes.Exit` from F, Out, a passenger's SPACE) and `VehicleClient` "hop in, climb out" (`hopCarry`, `exitCarry`). Rider group `CarRider` while moving through the car. Dormant until `Catalog.hopReady()` (CarHop, CarSeat, CarExitR, CarExitL all set); until then getting in and out is the old way. No client prediction of the hop (OBT predicts it): add it if the round trip shows.
- **Calm sit:** `DriveIdle` and `DriveCrash` only; both hands on the wheel even reversing. [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## The hop in and climb out are live (2026-12-11 night)
`Catalog.SEAT_CLIPS` holds OBT's own `CarHop` 104117151492407, `CarSeat` 87939094083864, `CarExitR` 123396508213680 and
`CarExitL` 84970218261650, so `Catalog.hopReady()` is true and `SeatHop` / `VehicleClient` hop the driver in and climb
them out over the side (walked live: seated at 1.04 s, out 6.1 studs to the side). Clearing any one id returns to the
old way in and out. [[70 Batches/2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm|2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm]]

## 2026-12-18: exploding cars
`CarHealth.explode` lifts NPC riders out of the car model before `breakApart` (which destroys every joint under the car), Debris 6 s, and calls `Injuries.blowApart` on every NPC the blast killed (riders and bystanders). [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## Rims on the car's own tyre; front doors (2026-12-19)
- **Rims:** `CarLook.setRims` keeps the car's own wheel and puts a pack style on as a welded, massless `<corner>_RimFace` sized to the wheel's pocket (RIM_POCKET 0.62, RIM_FIT 0.97, RIM_DEPTH 0.08, RIM_PROUD 0.05); Stock removes them (the pack wheels were all rim with a hairline tyre). Test `CarRims_Test`.
- **Front doors:** every rig has `DoorL` / `DoorR` (the body's texture: `CarLook` paints them) on Motor6D `DoorHinge<side>` from the Body at the door's front edge, each with its `DoorGlass<side>`; rig attribute `Doors` "LR". Cut in Blender (`Art/Cars/Sculta/to_fbx.py` `cut_doors`: the front side window's span clipped to the front seat, floor + 0.3 to the window top, the side wall outside |x| 2.4), put on the installed rigs by `Art/Cars/add_doors.luau` (`rig_cars.luau` builds them on a rebuild). The car's attribute `Door<side>` (true open) is what every screen swings (`VehicleClient`, 65 degrees out over 0.35 s, the cars it watches).
- **In and out with a door** (`SeatHop`): a seat beside a door (`SeatHop.doorFor`) is got into by standing at the door (`DoorBeat` "open", DoorOpen<side>, the door swings at OPEN_PULL 0.4 s), OBT's hop at OPEN 0.8 s, then DoorShut<side> seated (shut at SHUT_AT); out: DoorPush<side> (open at PUSH_AT), the climb out at PUSH 0.5 s, shut DOOR_CLOSE 0.5 s after it lands. Rear seats keep the hop. The wheel hands let go while the driver's door is open. Crew members' doors swing as they sit in and get out (DoorShut on the member); police leave the driver's door open when they get out. Test `CarDoors_Test`. [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

## Realistic in and out, rear doors, carjack (2026-12-22)
- **Clips** (`Vehicles.Catalog.SEAT_CLIPS`): CarEnter<side> (turn, inner leg in, duck, sit, outer leg in; 1.5 s), CarLeave<side> (outer leg out, push up and out, stand; 1.2 s), DoorClose<side>, CarjackL (1.8 s), JackedL. Timings and the root's path in `ReplicatedStorage.Vehicles.CarEntry`; the player's client carries its own body along it (`VehicleClient`), the server a crew member's and a pulled-out driver's.
- **Rear doors:** `DoorRearL` / `DoorRearR` on Cab, CrewVan, Cruiser, Limo, Luxury, Pickup, PoliceCruiser, PoliceSUV, PoliceUnmarked, Wagon (rig attribute `Doors` "L,R,RearL,RearR"; `Art/Cars/add_doors.luau`). The others have front doors only.
- **The way in** (`SeatHop.wayIn(seat)` -> car, side, door, via): the seat's own door; else a cabin back seat within the front door's half-length + `CABIN_REACH` 2.6 goes through that door (`via`, no "shut" beat, the door still swings shut); else none (van backs: the hop). `SeatHop.outAt` lands a via exit 1.5 studs behind the door. `SeatHop.carry` breaks a stray SeatWeld before anchoring.
- **Carjack** (`ServerScriptService.Vehicles.Carjack`, test `Carjack_Test`): a Steal prompt (`CarjackPrompt`) on every NpcCar's driver's seat, shown to players on foot while the car is under `JACK_SPEED` 6 studs/s, pressed within `REACH` 8 of the driver's door. The thief's CarjackL, the driver's JackedL (held on its last frame until GetUpBack runs), +1 star, in through the open door; the car is `adopt`ed by VehicleService (Stolen, Thief, PlayerCars, tag PlayerCar). Abandoned after `ABANDON` 60 s empty with its thief `AWAY` 150+ studs (or dead), or when the thief leaves. An empty NPC car: the same prompt, straight in.
- **Damage:** NPC guns, grenades (`Throwables`, CAR_BLAST) and molotovs (`MOLOTOV_CAR` 3 a tick) hurt any car but the one the NPC rides (`CarHealth.mayHurt`, `CarHealth.near`). [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]]

## Nitro and cartoon car effects (2026-12-22, later)
- `VehicleFX:update` with `boost`: two `NitroJet`s, a `NitroBurst` at the start, wind streaks; the driver's screen gets `AnimeFX.speedLines`. `_toon`: tyre puffs, landing dust after `AIR_MIN` 0.25 s in the air, wall scrape; within 250 studs, off on low graphics.
- The drive panel is 264 px wide on PC so its key hint fits; `HUD_PC` in `VehicleClient` keeps the touch size. [[70 Batches/2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices|2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices]]

## Cabin fit, windows, shooting out (2026-12-22, latest)
- **Seat attributes**, baked on the rigs: `HeadRoom`, `SideRoom` (`Art/Cars/bake_headroom.luau`), `Window`, `WindowAt`, `WindowTop` (`bake_windows.luau`). Run both after a new or re-cut body, then `head_stage.luau` and `head_measure.luau` in Play.
- **`RiderFit`** hooks every seat's Occupant: slouch (`SeatSlouch` by weight), hats hidden (never `Clothes3D`), scale at least 0.85; a broad crew member sits at normal width and gets its width back outside (2026-12-24). `RestC0` on the seat is the seated root. `CarEntry.inward` keeps the arms inside (`ARM` 2.25, `TORSO` 0.85).
- **`DriveBy`** holds the rules (`mayUse`, `inArc`, `key`) and the pose (`rootAt`, `driverHand`). `DriveByServer` breaks windows (car attribute `Broken<key>`), checks shots (`mayShoot`) and leans NPCs (`npc`). `DriveByClient` draws every body tagged `CarGun`. RESET mends the windows.
- **Touch:** `VehicleClient.placeTouch` and `TouchInputController.IN_CAR` fit round each other: change them together. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## Owned cars 3x, strips on the paint (2026-12-23)
- `Catalog.OWNED_HEALTH` 3: `VehicleService` passes it to `CarHealth.setup(car, times)`. The bar and the smoke stages follow the car's own maximum.
- `VehicleFX` starts the boost strips at the rig's `StripDoor` and `StripTail` attributes (Chassis space, right side, mirrored). After a new or re-cut body run `Art/Cars/bake_strips.luau` in Edit, with `bake_headroom` and `bake_windows`. [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]

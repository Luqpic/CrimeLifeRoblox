---
type: batch
tags: [batch, vehicles, physics, animation]
updated: 2026-12-11
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-11 Driving System Polish Respawn Balance Animations|the prompt]]", "CityScripts/ReplicatedStorage.Vehicles.Chassis.luau", "CityScripts/ServerStorage.DevTools.DriveBench.luau", "Blender/_skill/CrimeLife/Civilians/drive_clips.py"]
---

# 2026-12-11 Driving Polish Reset Self-Righting Drive Animations

Place: the local file `Roblox Games/Crimelife city.rbxl` (Studio "Crimelife city.rbxl", id `71a0836f…`). **NOT saved / NOT published** (saving was not given; the map atmosphere batch's changes are in the same unsaved Studio session).

## Asked for
"Improve the driving system ... respawning the car, balancing the car when it's not upright, more stable in the ground, doesn't get jumpy, etc. Also add animations for driving and such. No questions for this prompt, you do all the judgement, research across online to see what makes a good chassis for roblox and implement it." ([[90 Reference/Original Prompts/Tycoon/2026-12-11 Driving System Polish Respawn Balance Animations|the prompt]])

Research (web): DevForum raycast-suspension threads ("In Depth Scripted Car Physics", "Trying to create Ray-cast Suspension; Editable, Open, Stable and Optimized", the Pacejka friction-circle chassis), A-Chassis' tune (AutoFlip, ABS, TCS), Unity's vehicle docs (anti-roll bars, friction curves) and Sergey Makeev's ArcadeCarPhysics (stabilizer bars, downforce, normalized lateral friction). Common advice: per-corner spring and damper, anti-roll bars, low-FPS stability (forces held over a long frame overshoot), an auto-flip, a reset to the road.

## What changed

**Chassis** (`ReplicatedStorage.Vehicles.Chassis`, every car: players', traffic, police):
- **Each corner's spring runs in 1/240 s steps inside the frame** (`cornerPush`): spring, damper (soft in compression, firm in rebound), bump stop and anti-roll bar, from the corner's compression and the body's own speed into it at the mount; the frame's push is the steady one that changes that corner's speed by the same amount. Replaces the push worked out once a frame (with a knee, a semi-implicit `k*dt` term and `CALM_DT` scaling), which over-pushed off every bump as the frame got longer.
- **The damper reads the body, not the ray:** a kerb's edge is now a jump in compression the spring answers, not a 40 studs/s spike in the damper.
- **Load shares** (`LOAD_SHARE`): each corner is sprung for its own share of the weight (from where the centre of mass sits between the axles and sides). A car set down at ride height is level and still.
- **Anti-roll bars** (`ANTI_ROLL` 0.5) and **anti-squat / anti-dive** (`ANTI_PITCH` 0.6: drive and brake pitch partly taken out).
- **Self-righting:** on its side or roof (`up.Y` < 0.35), nearly stopped (< 8 studs/s) for 0.8 s, the car is lifted clear and turned back upright about its nose (speed targets chased at a rate kept under 1 a frame, so it is steady at any frame rate), let go once upright and calm, and drops on its wheels.
- One live table `Chassis.TUNE_LIVE` (the bench tunes it on the server). The steering-wheel grips (below) are posed here.

**Reset / respawn** (`VehicleService` + `VehicleClient`):
- **RESET**: X, pad Y, or the new touch RESET button (`GarageGui.DriveTouch.Reset`, 60 px, at 178,142 in the frame, clear of BOOST, DRIFT and the phone jump button). `CarState("reset")` to the server: the car fades out (attribute `Fading`), is set upright on its heading 1.5 studs over the ground under it (`Placement.setDown`), anchored 0.1 s, handed back to its driver and fades in (`FadeInAt`); riders stay seated; 4 s apart. No ground under it: back where it last drove upright (`lastSafe`, kept every 0.5 s).
- **Automatic:** a driven car that falls under the map, or lies on its side or roof, stopped, for 4 s (the self-righting failed: wedged) is reset by the server.
- **Parked cars:** `Placement.park` now also sets a car upright when it is tipped (`UPRIGHT` 0.7). Before, a car left on its roof was anchored that way for good (its roof on the ground counted as no air).
- The drive HUD hint reads `SPACE drift   SHIFT boost   X reset   F out`.
- The driver's physics step moved from Heartbeat to PreSimulation (as OBT's): the seat's input reaches the car the same frame.

**Driving animations:**
- **Hands on the wheel:** every DriveSeat occupant (player, police, traffic driver; R15) gets two IKControls (`SteerLeft` / `SteerRight`) from the upper arm to the hand's grip point, aimed at the Chassis' `LeftGrip` / `RightGrip`.
  - The grips sit on the rim of the body's own steering wheel: Chassis attributes `SteerHub` (from `gen_car.py`: 1.55 ahead of the driver's seat, `dash z1 - seat + 0.5` above it), `SteerAxis` (the column, tilted 28 degrees) and `SteerRim` 0.62.
  - The grips are 70 degrees either side of the top and turn with the steering, up to 55 degrees. The right hand goes to the hub while the horn sounds.
  - Elbows aim at `LeftPole` / `RightPole`.
  - Each screen turns on the IK only for the cars it watches (within 150 studs). It is off while the driver holds a Tool, and the right hand lets go while reversing.
  - `Art/Cars/rig_cars.luau` builds the grips on a rebuild.
- **Seven clips** made through `animate-roblox-characters` on the city's R15 rig (`Blender/_skill/CrimeLife/Civilians/drive_clips.py`, `Drive_work.blend`), uploaded to the group and listed in `Vehicles.Catalog.SEAT_CLIPS`:
  - DriveIdle 131453923278332
  - DriveLeanL 82644274137489
  - DriveLeanR 116020024262317
  - DriveLookBack 133037747800359
  - DriveBoost 114729220550083
  - DriveCrash 105104499893765
  - RideIdle 80073422621565
- **What the clips carry:** the wheel clips and RideIdle are waist-and-neck layers ("torso") over the seated pose; the hands are the IK. DriveLookBack also carries the arms ("upper"): the right arm over the passenger seat.
- **Your own character (VehicleClient):**
  - DriveIdle, with the leans weighted by the steer;
  - LookBack while reversing (below -3 studs/s);
  - Boost while boosting;
  - Crash once when the car loses 25 studs/s within 0.15 s;
  - RideIdle as a passenger.
- **NPCs:** police and traffic drivers play DriveIdle (server, `VehicleService.gripWheel`); crew passengers play RideIdle (`CrewService.sitIn`).
- The preview GIF is `Blender/_skill/CrimeLife/Civilians/gif/DriveClips.gif`: all 7 clips, front, side and three-quarter, 88 frames.

**Dev tool:** `ServerStorage.DevTools.DriveBench` (ModuleScript, required by hand in Play on the server). It runs every rig, or every rig twice with an old and a new Chassis side by side in the same frames, through seven tests:
- set down at ride height;
- launch;
- full lock at 85 % of top speed;
- a 1-stud kerb at 60 studs/s;
- a 6-stud drop;
- upside down;
- 0.6-stud bumps at 50.

It is timed in simulated time. `hold` updates the forces only every N frames, as a slower machine would.

## Decisions
- Improve the chassis in place (every car uses it) rather than move to constraints: the raycast design was right, its frame-rate dependence was the fault ([[Vehicle and Traffic Decisions]]).
- Grips just outside the 0.5 rim (0.62, 70 degrees): R15 hands and forearms are a stud wide and met in the middle of the wheel.
- The wheel clips carry no arms: the IK owns them, and a standing rig cannot pose a seated lap without the arms crossing the belly (qc 0.2-0.3).
- Not saved: no save permission this batch, and the atmosphere batch's unreviewed changes share the session.

## Asset sources
Animations: Blender (Route C, the skill) on the city's own R15 rig. No models, no Creator Store assets.

## Statement check
- "respawning the car": RESET (X / Y / touch), automatic for a car under the map or wedged; the garage's point-to-spawn unchanged. Met.
- "balancing the car when it's not upright": self-righting in about 2 s; parked cars set upright. Met.
- "more stable in the ground, doesn't get jumpy": kerb, drop, bumps, launch and settle all measured better on all 20 rigs (below). Met.
- "animations for driving and such": hands on the wheel, 6 driver layers, 1 passenger layer, NPC drivers and crew passengers too. Met.
- "research across online": done (above). Met.
- Phones first ([[Phones First and Keep Optimised]]): the RESET touch button; IK only near the camera. Met (layout checked by numbers, not on a device).

## Verified
Bench, side by side in the same frames (31-56 force updates a second), A = before (git HEAD), B = after, all 20 rigs:

| Test | Before | After |
|---|---|---|
| Set down at ride height (vertical speed) | up to 17.6 studs/s, settling 1.5-3 s | 0.0 (still) |
| Launch pitch | up to 1.9 degrees | 0.1-0.5 |
| Full lock at 85 % top speed | no flip, 0-2 degrees roll | no flip, 0-0.9 |
| 1-stud kerb at 60 (thrown up / rise / frames airborne) | 7.7-26.2 studs/s / up to 4.2 studs / up to 10 | 1.3-11.2 / under 1 / 0 |
| 6-stud drop | 2 bounces, back up at 19.5-34.3 studs/s | 1 landing, 11.0, settles |
| Upside down, no input | never upright | upright in 1.9-2.1 s, all stay up |
| 0.6-stud bumps at 50 (peak / rms vertical / frames airborne) | 20-44 / 6-12.5 studs/s / up to 35 | 3.6-9.5 / 1.4-3.2 / 0 |

Top speeds unchanged; 3-second launch speeds within a few % (slightly lower on some trucks).

At Studio's unfocused 15-20 updates a second the old chassis bobbed at up to 32 studs/s on unanchoring and pitched up to 31 degrees on launch; the new one stayed level.

In Play, the real path (garage buy, select, spawn, seat, keyboard), on the Cruiser:
- **Full left turn at 71 studs/s:** DriveLeanL at weight 0.58 (the lock shrinks with speed), both hand IKs on.
- **Reversing at 22.7 studs/s:** DriveLookBack at 1.0; the right IK off, the left on.
- **X:** fade, set upright 1.5 up, back to the driver, health 100.
- **Turned upside down under the driver:** upright in 2.35 s, stays upright.
- **As a passenger:** RideIdle at 1.0, the driving clips gone.
- **Scripts:** 0 VehicleClient errors after a fix (below). Every changed script in Studio matches its mirror.
- **Clips:** final audits pass, loops welded, zero foot drift. qc is clean on DriveLookBack and RideIdle; the arm-only flags on the torso clips (0.07-0.17) are on arms that aren't exported.
- A plain R15 test driver holds the wheel, arms forward, elbows out (screenshot).

## Not verified
- Not watched on a phone or a tablet. On tablets Roblox's large jump button (120 px) overlaps DRIFT (already before this batch) and now RESET; phones are clear (checked by numbers).
- Other players' view of your clips: the weight changes are made on your client; whether AdjustWeight replicates was not checked with two players.
- Only the Cruiser was driven by hand; the other 19 went through the bench only.
- One test car exploded about 70 s after it was spawned. It sat stopped in a traffic lane between test steps, and NPC cars that hit your car cost it health; most likely that, not the reset (a later reset kept health 100). Not reproduced.
- The fade was logged on the server (attribute timing). The client's fade was not seen on screen.

## Left open
In [[Open Items]]: a phone/tablet check of RESET, a two-player check of the clips, the tablet jump-button overlap, the unexplained explosion if it recurs.

## Links
[[Vehicles and Garage]] · [[Traffic and Police Cars]] · [[Crew]] · [[Vehicle and Traffic Decisions]] · [[Physics and Character Traps]] · [[Animation Skill and Blender MCP]] · [[2026-12-11 Low-Poly Car Fleet From Design Review]]

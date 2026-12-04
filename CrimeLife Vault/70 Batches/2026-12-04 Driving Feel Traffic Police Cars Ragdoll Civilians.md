---
type: batch
tags: [batch, vehicles, traffic, police, civilians, ragdoll, rea-games]
updated: 2026-12-04
sources: ["The developer's request and two picker rounds, 2026-12-04: [[90 Reference/Original Prompts/Tycoon/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|the prompt]]", "Studio live reads and Play measurements, Crimelife city.rbxl (local file), 2026-12-04"]
---

# 2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians

Place: Crimelife City, local file `Roblox Games/Crimelife city.rbxl` (newest copy, saved by the developer 11:45 that morning). Not saved by Claude; not published.

## Asked for
Criminal Life's car system and ragdoll civilians, "using this skill" (first morluto/rea, then erkamyaman/rea-games). Picked: NPC traffic, handling feel, police car chases (not stealing cars); all four ragdoll kinds (thrown by cars, knocked down by hits, stumble and fall, fall from heights); Space drift, Shift boost, F out; a refilling nitro bar; the get-up clip by the animation skill, GIF first; police cars only at 3+ stars. Reference: "You play, I build".

## What changed
- **No copying.** Neither REA nor rea-games can read a Roblox game: REA analyses local programs, rea-games records games it can run with a fake clock (its README: network games "need more work"). Pulling Criminal Life's scripts would need an exploit in the Roblox client (Terms of Use; their place has `copyingAllowed` false). Built our own; rea-games installed (`Documents/Roblox/rea-games`, skill linked in `.claude/skills/rea-games`) and its GAME.md format used for [[Cars and Civilians Behavior Spec]].
- **Driving feel** ([[Vehicles and Garage]]): `Chassis` drift (the handbrake at speed lets the rear go, keeps the drive, springs the body to `DriftAngle` 35 degrees past the motion, counter-steers the front wheels by itself, gives back 85 % of the scrub on the throttle); `VehicleFX` (new, OBT's cut down: dust, skid trails, boost flames, wind trails, engine loop by revs, skid loop by slide, boost whoosh, police light bars); `VehicleClient`: Space / pad X / DRIFT drift, Shift / pad R1 / BOOST boost on a 4 s nitro bar (refill 8 s, 0.5 s back after running dry), F / pad B / OUT out of any seat, H / DPadUp horn, a Nitro row in the drive HUD, the view widens with speed and boost, every car within 150 studs gets its effects and (if someone else drives it) its wheels posed; `VehicleService`: `Remotes.CarState` (driver only, 10 a second) sets attribute Boost and plays the Chassis' Horn.
- **Ragdoll civilians** ([[Civilians]], [[Ragdoll]]): `RagdollController.stagger(character, duration, { keepMomentum, push })` stays down until the body is nearly still (3 studs/s for 0.3 s, 4 s more at most: bodies stood up mid-flight), and a non-player gets up through `Combat.Clips` GetUpBack / GetUpFront with its root held (attribute GettingUp); no clip yet means the old GettingUp state. `HitReaction`: a melee hit or a close shotgun blast knocks a civilian away (26 studs/s + 10 up); a shot while it runs (12 studs/s+) trips it forward. `CivilianService`: a fall of 10+ studs lands as a ragdoll; any ragdoll it survives is MODES.down, which waits, says a `down` line and then runs (or keeps the fright it was going into); `setMode` during a down queues the next mode. Car rams already staggered survivors (`ShotResolver.hurt`): they now land before getting up.
- **NPC traffic** (new [[Traffic and Police Cars]]): `Traffic.RoadGraph` reads the road network from `Map.City.Roads` at server start (59 nodes, 75 edges, 6 curves; crossings fixed first, ends merged into them; square corners by geometry, S-bends through the corner unions); `Traffic.CarDriver` moves a rig along a path with an AlignPosition and an AlignOrientation (server-owned, smooth on every screen); `Traffic.TrafficService`: up to 10 cars (4 + 3 per player), right-hand lanes 12 studs off centre, 34 studs/s, stop-sign junctions held by one car at a time, U-turns at dead ends, brakes for anything ahead, honks at a player in the way, overtakes something that does not move, flees gunfire (honk, 52 studs/s, no stops, 10 s), pulls over for a siren behind; rammed by a car at 20 studs/s+ (collision summaries) it rolls on its own suspension and parks; shootable (`CarHealth` takes tag NpcCar); a dressed driver from the civilians' looks (`CivilianService.driverModel`).
- **Police cars** (`Traffic.PoliceCars`): at 3 / 4 / 5 stars 2 / 3 / 4 cars for a player in a car (cap 8), black Cruisers with a red and blue light bar, a siren loop and an officer at the wheel; along the roads' centre lines to the target's road (a route kept 2.5 s, entered at one of the 3 nearest nodes ahead of the car), straight at them within 110 studs and in sight: role 1 rams, 2 cuts in ahead, 3 and 4 hit the sides; they shove traffic and never let go for a hit; wedged 4 s, they park; the target on foot within 60 studs: they pull up 14 studs away and the officer gets out (`PoliceDispatcher.spawnBackup`); under 3 stars: siren off, away, gone once unseen.
- Test: `ServerStorage.UnitTest.Cases.RoadGraph_Test` (a T junction is one node of three roads, a square corner gets a curve, the city's roads connect and route).

## Get-up clips (later the same day, Blender open)
- Route C on the city's unarmed rig (`Blender/_skill/CrimeLife/Civilians/getup_clips.py`, `GetUp_work.blend`, a copy of `Civilians_work.blend`): keys written as joint angles, `derive` grounds the body and turns the legs into foot plants (ankle, foot pitch and yaw, knee direction) so every frame plants both feet by IK on interpolated numbers (the shared sampler switches free legs to planted ones at half-way and keeps knees out of the blend: a lying-to-standing clip would jump). Both end on the rest pose. GetUpBack 7 keys (lying, sit-up on the hands, sitting with both hands pushing wide, rolling forward with the arms out, crouch, rising, standing); GetUpFront 6 (face down, push-up, hands and knees, one knee, rising, standing). 42 frames each.
- Audits: FINAL ok both; planted feet drift 0.0001 (Back, both feet 17-42) and 0.00007 (Front, right foot 26-42); qc: arm against torso 0.21 for a few frames behind the reclined back (wider hands brought it from 0.48), legs brushing 0.09 to 0.11 (feet on their standing spots a stud apart). Exported `.rbxanim`, packaged (`Weapons/make_ks.py`, full body, Action4), uploaded to group 4998611: GetUpBack 77697685320693, GetUpFront 111525987826309 (`Combat.Clips`). GIFs: `Civilians/gif/GetUpBack.gif`, `GetUpFront.gif` (42 frames, 1.4 s, 30 fps, front | side | 3/4).
- Wiring (`RagdollController`): the root goes 1.5 (Back) / 0.75 (Front) studs ahead of the lying LowerTorso along the facing and at a height from where the hips lie (0.46 / 0.77 above the floor, within 0.8 of the floor under them), both measured on the clips in Studio; each clip's first pose is read once per server off a hidden copy and written into the joints just before a physics step, then they come back on; the clip holds the root for what is left of its 1.37 s; at the hand-back the humanoid leaves the Physics state (GettingUp).
- Disproved on the way: waiting a frame before switching the joints on (the animator writes only enabled joints: the body still flashed standing); switching them on with no strength (the stale target came back with the strength); the hips offsets from Blender (1.3 / 0.95 at the hip joint: the part's centre sits 1.5 / 0.75).
- Measured in Play (after-physics states, what players are sent): the hips move 0.00 to 0.22 studs into the clip, at most 0.22 a frame during it, at most 0.12 at the hand-back; held 1.38 s; upright after; then they run. 10 face-down and 3 on-the-back knockdowns.

## Decisions
- Build the mechanics from observation, never from another game's code ([[Vehicle and Traffic Decisions]]).
- Traffic and police are physics movers on the server, not stepped suspensions (cost) and not anchored CFrames (smoothness, rams).
- Police drive centre lines (clear of both lanes); traffic yields to sirens.

## Asset sources
- World: the road parts (the graph), the six store rigs, `ServerStorage.EnemyTemplates.Police` (the police driver), the civilians' looks (traffic drivers).
- Creator Store audio: tyre skid 73429750798250, boost whoosh 95621752377347, NYPD siren loop 1334940365; OBT's engine 358130654 and horn 587945238. All loaded in Studio (PreloadAsync Success).
- Blender: the two get-up clips (Route C, the developer's plan), uploaded to group 4998611.

## Statement check
- "the driving/car system and the civilians system" of Criminal Life: own build of the picked parts; nothing copied. Met.
- "Using this skill ... install under this folder": rea-games installed in `Documents/Roblox`, its spec format used; its record and verify loop cannot run on a Roblox game (said before building).
- Common sense completeness: phone buttons (DRIFT, BOOST, OUT), pad keys, horn for players, drivers in every NPC car, sirens and lights, traffic yielding, officers getting out, cars that drive off replaced, knocked cars cleared once unseen.
- Mobile first: touch buttons clear of the jump button and thumbstick; the drive HUD moves to the top on touch. Not seen on a phone yet.

## Verified
- Drift (server harness on a flat test pad, Hatch at 74 studs/s, full steer 1.5 s): before, 70 to 0 in 1.2 s (a stop, slide 18.5); after, every rig holds 29 to 32 degrees (max 34 to 37) at 70 to 71 studs/s and straightens within 0.8 s of release; half steer 15 degrees, 0.3 steer 7; boost 99.5 vs 77.5 studs/s in 4 s.
- Real keys in Play (Cruiser): Shift drained the nitro 4.0 to 1.2 in 2.8 s, 97 studs/s, FOV 70 to 88, Boost replicated; Space + D slid 30 to 57 studs/s at 74 to 80 without getting out; the nitro refilled 0.5 a second; F got out; FOV back to 70.
- Ragdolls (Play, live civilians): a car ram (45 studs/s) threw one 56 studs, down 1.6 s, then flee; melee 9.5 studs, down 1.5 s; a trip at 19 studs/s, up after 1.3 s; a 24-stud fall ragdolled on landing (0.7 s), a 6-stud drop did not.
- Traffic: 7 cars round one player, 60 s with no knock after the fixes (two earlier causes found: a server hitch dragging the point, and motion-based hit guesses); cruise gap to the pulled point 2.3 studs mean; stops at junctions about 2 s; overtook a stuck car in the other lane; a shot 15 studs away: honk and 34 to 47 studs/s; a player car at 45 to 50 studs/s knocked one loose, it stayed on its wheels (y 4.5), stopped, anchored after 3.5 s still.
- Police: 2 cars from about 310 studs to 20 in 8 s; one kept within 30 to 64 studs of a driving player; out of the car, they pulled up, parked, officers got out (+3 officers).
- Suites: city 445 / 445 (442 + RoadGraph_Test 3), heist RunAll 788 passed, 0 failed.

## Not verified
- The get-up clips on a client's screen (measured on the server's physics states only), on players (players get up as before) and on police and gang NPCs (the same code; tried on civilians only).
- Phones and pads: the touch buttons and the moved drive HUD, pad X / R1 / B / DPadUp.
- Two players: another player's car effects, wheels, Boost flames and horn; police on two wanted players.
- A full drive through every junction; the casino plaza, a ramp foot and two edge stubs are dead ends (U-turns); the highways have no traffic.
- Police: one car detoured round a block once the target drove off; a wedged parked car was flung at 155 to 367 studs/s once (now stopped past 120 studs/s, not re-measured).

## Left open
See [[Open Items]]: the GIF review, the mirrors after the save, phone and pad checks, highways, the plaza.

## Links
[[Vehicles and Garage]] · [[Traffic and Police Cars]] · [[Civilians]] · [[Ragdoll]] · [[Police and Wanted]] · [[Cars and Civilians Behavior Spec]] · [[Batch Log]]

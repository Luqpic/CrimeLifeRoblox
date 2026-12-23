---
type: system
tags: [system, vehicles, traffic, police, npc-ai, physics]
updated: 2026-12-23
sources: ["70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians.md", "Studio: ServerScriptService.Traffic.*"]
---

# Traffic and Police Cars

**Skills:** `roblox-physics`, `roblox-npc-ai` (CrimeLife's way wins: [[Roblox Skills]])

## What it does
NPC cars on the city's roads: traffic with a driver in every car, and police cars that chase a wanted player who is driving (3+ stars). Built 2026-12-04 after Criminal Life's car system ([[2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]); the behaviour is written down in [[Cars and Civilians Behavior Spec]].

## Where it lives
- `ServerScriptService.Traffic.RoadGraph` (ModuleScript): the road network, read from `Workspace.Map.City.Roads` at server start; `build`, `fromMap`, `pointAt`, `pointOn`, `nearestNode`, `distances`, `entryToward`, `route`.
- `ServerScriptService.Traffic.CarDriver` (ModuleScript): moves one car rig along a path (`new`, `extend`, `setPath`, `step`, `blocked`, `letGo`, `trim`, `destroy`; field `hardy` for police).
- `ServerScriptService.Traffic.TrafficService` (Script): traffic. Cars in `Workspace.Traffic` (attributes `KnockedLoose`, `RemovedFar`, `RemovedLoose` count events).
- `ServerScriptService.Traffic.PoliceCars` (Script): police cars. Cars in `Workspace.PoliceCars`; per car attributes `Mode` (chase, chase direct, pullup, parked, leave), `Want`, `Left`, `Ahead`, `Routed`, `Siren`, `Police`.
- Client: `VehicleClient` watches tags `PlayerCar` and `NpcCar` (effects, engine, wheel poses), `ReplicatedStorage.Vehicles.VehicleFX` (light bars).
- Test: `ServerStorage.UnitTest.Cases.RoadGraph_Test`.

## How it works
- **Graph:** straight strips (a part with one side 49 studs: the road width; ramps included) give centre lines on their top face. Crossings of two centre lines (within both strips, heights within 5) become fixed nodes first; strip ends merge into a node within 28 studs (an end never moves a crossing); consecutive nodes along a strip are edges. Loose ends whose roads meet at about a right angle within 110 studs get a curved edge through the crossing; the remaining loose ends inside a corner union (100 to 200 studs square) are joined through it (and a touching one) with a smoothed line. 2026-12-04: 59 nodes, 75 edges, 6 curves; dead ends at the casino plaza, a ramp foot and two map-edge stubs. The highways (`Map.Roads`) are not in it.
- **Driving:** the car is unanchored and server-owned; `DriveAlign` (AlignPosition, OneAttachment on the Chassis' Root, 4 x its weight, responsiveness 120, at most 110 studs/s) and `DriveTurn` (AlignOrientation, 6 rad/s at most) pull it to a point sliding along the path; height = the rig's Root above its bounding box bottom. A frame counts at most 1/30 s. Wheels and engine are posed and played by every client.
- **Loose:** a hit by another car (`PlayerCar` or `NpcCar`) at 20 studs/s+ closing speed, from the Chassis' collision summaries, or held 12 studs to the side or above its point for 0.5 s. Then the movers let go, the car keeps its suspension (OBT's `Chassis` stepped on the server, handbrake on), is anchored after 2 to 3 s still, or at once past 120 studs/s.
- **Traffic:** up to `MAX_CARS` 10 (4 + 3 per player), spawned 140 to 340 studs from a player, out of sight when nearer than 230, never within 40 of another car; removed past 520 studs or 15 s after a knock when unseen. Lanes 12 studs right of the centre line; turns are curves between lanes (U-turn at a dead end), straight on twice as likely. A junction (3+ roads) is a stop sign: 1.2 s at the line, then one car holds it 2.4 s. The box ahead (6 + 0.9 x speed studs) stops it; a player in it 1 s: horn; something that does not move for 3 s with 100 studs of straight left: it overtakes in the other lane for 60 studs. A shot within 90 studs: horn, 52 studs/s, no stops, 10 s. A siren within 50 studs behind: 6 studs toward the kerb at 10 studs/s.
- **Police:** `CARS_AT` 3 = 2, 4 = 3, 5 = 4 for a wanted player in a car (cap 8); spawned 180 to 340 studs away on the roads. Road mode: the centre line by Dijkstra to the target's nearest node, entered at the one of the 3 nearest nodes ahead of the car that makes the trip shortest, kept 2.5 s unless the target's node changes; 70 studs/s, 30 in bends. Direct mode (within 110 studs and in sight): straight at its role's spot, target speed + 18 (+6 within 25 studs), 92 at most, 30 at a player on foot. A car or person ahead: past it on its role's side. Hits never let it go (`hardy`). Wedged 4 s: parked. Target on foot within 60 studs: pull up 14 studs from them, park, the officer gets out as `PoliceDispatcher.spawnBackup("Police", door, target)` if there is room under the police cap. Target under 3 stars or gone: siren off, a route away; parked and leaving cars go once unseen (20 s, 6 s when the target is clear).

## Extend it
- A new road: nothing to do if it is a 49-stud strip under `Map.City.Roads`; a curve made of other pieces needs a corner union or its ends at right angles.
- Highways: give `RoadGraph.fromMap` the highway strips (their pieces are concrete, many small parts: needs its own reader).
- A new NPC car kind: a template from `Vehicles.Cars`, tag `NpcCar`, attribute `Driven`, a `CarDriver`, and remove it like the services do.

## Watch out
- A server hitch must not move the pulled point far ahead: one long frame read as a knock and sent seven cars loose ([[Physics and Character Traps]]).
- Guessing hits from the car's own motion fails both ways (the pull's lag, the path's small kinks): use collision summaries ([[Physics and Character Traps]]).
- A pull into something that will not give flings cars (143 to 225 studs/s before `MaxVelocity`); a wedged car's springs threw one at 367 ([[Physics and Character Traps]]).
- Re-routing every plan from the nearest node turned chasing cars round; a route entered at any node drove one into a building.
- `require` from the Studio MCP gets its own module copy: read the services through workspace attributes, not their tables ([[Luau and Scripting Traps]]).

## History
- 2026-12-04: built. [[2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]

## Physics where the driver is, rams, gunners, roadblocks (2026-12-05)
- **Handoff:** every 0.25 s each traffic and police car is simulated by the nearest player driving within 45 studs (`CarDriver.handTo`, attribute `PhysicsBy`), else the server. That client reports hits (`Remotes.CarHit`, `CarDriver.start(CarHealth)` checks them: tag NpcCar, closing 0 to 300, 10 a second, the reporter's car within 40 or `PhysicsBy` them): loose from 20 studs/s unless hardy, health by the closing speed, the crash shown to everyone else. A parked or knocked car run by a client is only watched by the server (`knocked`, `settle`), its suspension stepped on that client (`VehicleClient.stepLoose`).
- **Collision:** every car's Chassis is `Car` slow and `CarFast` moving (12 / 8 studs/s, `CarCrash.fastGroup`): a moving car passes through people and `CarCrash` rams them (NPC cars from 12 studs/s; a police car's kill is its officer's, attribute `EnemyTemplate` on the seated officers).
- **Drivers react** (`TrafficService`): bail out and run when rammed loose or wrecked; honk and swerve from a head-on car; fleeing cars ignore people.
- **Police:** `CARS_AT` 1 / 3 / 4 / 6 at 2 / 3 / 4 / 5 stars (`MIN_STARS` 2, `CAP` 12 with roadblocks; roles 5 and 6 act as 1 and 2). Gunners: role 3 on `Passenger1`, role 4 on `Passenger2` (the window facing the target), the template's Mateba at its `DamageOverride`; from 3 stars, within 95 studs, in sight, on their side: lean out (seat weld C0 moved 1.1 out, 0.4 up, rolled 20 degrees, turned to the target), `NpcFire.showTell` 0.45 s, 3 shots 0.22 s apart through `ShotResolver.resolveShot`, every 2.6 to 3.4 s. Roadblocks (`placeBlock`): from 4 stars, every 25 s while the target drives faster than 25 studs/s, on a straight edge along their heading 170 to 320 studs ahead (unseen spots preferred), two cruisers 10 studs either side of the centre line, noses in and 20 degrees toward them, mode `block` (held by their movers, not hardy), two `spawnBackup` officers behind. Chase cars carry attribute `Hardy`. [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]

## Floating fix, settling fix, armed from 4 (2026-12-05 night)
- `PoliceCars.ground` respects CanCollide (the roads' invisible light panel at y 14 lifted chasing cars 10 studs). `TrafficService.knocked` keys its first pass on `knockedAt` (the bail-out's `looseAt` had kept the server from ever stepping or parking a knocked car). Roadblock officers and pull-up officers are regular Police. [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]

## No stacking, panicked drivers (2026-12-05)
- `PoliceCars`: a chasing car near a target whose car stands still (`BOX_RANGE` 45, `STILL` 4 studs/s) pulls up like for a target on foot, at `freeSpot` (14 / 21 / 28 studs round, `SPOT_CLEAR` 9 from any car and any other unit's `stopAt`; crowded all round: 34 out) and parks, officer out; a pull-up that cannot reach its stop parks after `STUCK_FOR`. Roles 5 and 6 aim at their own spots (5 rams from behind left, 6 cuts in 44 ahead). Twice a second a loose or parked unit resting on another car slides off it (`unstack`: 24 studs/s away from the other car's middle, 8 up).
- `CarDriver`: a driven car held more than `LIFT` 2.5 studs above its pulled point for 0.3 s lets go (`liftAt`); `CarDriver.onTopOf(car)` is the car under its Chassis (tag NpcCar or PlayerCar).
- `TrafficService` panic: on a health drop (shot, or a hit that did not knock it loose) a car decides once (`PANIC_SHARE` 0.5): floor it on (`PANIC_SPEED` 74, `PANIC_ACCEL` 34, `PANIC_TIME` 12 s, bends at 1.7 x `TURN_SPEED`, no siren yield, no dodge; attribute `Panic`) or bail. Any fleeing car (gunfire or panic) goes straight through a junction it is waiting at. [[70 Batches/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts]]

## The unmarked car (2026-12-10)
`PoliceUnmarked` (sculpted from the second police sheet) takes the cut-in role (2) below 5 stars; it has no light bar, so `dress` gives it the roof pair. Traffic draws from the 15 garage rows, trucks and the limo included. [[70 Batches/2026-12-10 Sculta Car Fleet From Blueprints|2026-12-10 Sculta Car Fleet From Blueprints]]

## The unmarked car's grille lights (2026-12-11)
`PoliceUnmarked` now carries a small red and a blue light in its grille (`LightRed` / `LightBlue`), so the rig gives it a `LightBar`: the siren flashes them and `dress` adds no roof pair any more. [[70 Batches/2026-12-11 Low-Poly Car Fleet From Design Review|2026-12-11 Low-Poly Car Fleet From Design Review]]

## Flung cars set down, not frozen (2026-12-09)
`TrafficService` and `PoliceCars` park a car through `Vehicles.Placement.park`, both a still car and one the springs flung. Before this, a flung car was anchored where it was: one crashed car hung 23 studs over a road. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## Drivers hold the wheel (2026-12-11)
Police and traffic drivers get the same steering IK as players (VehicleService `SteerLeft` / `SteerRight`, on for cars a screen watches) and lean back in DriveIdle (server, Action2 over the sit clip). Every NPC car runs the new chassis too (each corner's spring in 1/240 s steps, self-righting). [[70 Batches/2026-12-11 Driving Polish Reset Self-Righting Drive Animations|2026-12-11 Driving Polish Reset Self-Righting Drive Animations]]

## Doors (2026-12-19)
An officer getting out of a chase car opens the driver's door and leaves it open (`PoliceCars.getOut`, attribute DoorL). Traffic and police cars share the rigs' front doors ([[Vehicles and Garage]]). [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

## Carjacking (2026-12-22)
- Every traffic and police car (tag NpcCar) can be stolen while slow (`Vehicles.Carjack`, see [[Vehicles and Garage]]): TrafficService and PoliceCars let a car go once it has `Stolen`. A traffic driver gets up and flees as a civilian of the same look (CivilianService); a police driver gets up as an officer on foot after the thief (`PoliceDispatcher.spawnBackup`), and a gunner gets out at once. Police cars themselves come only from 2 stars with the target in a car (`PoliceCars.MIN_STARS`). [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]]

## Gunners smash their window (2026-12-22)
- `PoliceCars.lean` uses `DriveByServer.npc`, as the crew do: the window breaks, then the gunner leans and fires. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## Every street officer by car (2026-12-23)
- `PoliceDispatcher.setCarrier({ send, aboard, total, sees })`: `PoliceCars` registers itself; the dispatcher asks it for a car instead of standing an officer up. Without a carrier the old way on foot still works (the unit tests use it). `setCarrier` returns the one before it: a test must put it back.
- `SquadPlan.loads(police, armed, stars)`: who sits in which car (`CAR_CREW` 2, from 3 stars 4). Officers aboard count toward the squad.
- The way there: `roadSpawn` out of sight, `RoadGraph.path`, `toKerb` (`KERB` 15 studs from the centre line, `KEEP_OFF` 13 from the player, `CAR_GAP` 21 between cars), then `SeatHop.npcOut` one by one.
- Back in: `walkBack` holds their thinking (`moveLockUntil`), `SeatHop.npcEnter`, then `depart` or the chase. `callOff` when the car is wrecked, stolen or tipped.
- On the road: a car behind another slows and passes on the free side (`u.side`, plus or minus 12). `besideThem` counts parked cars with their crew out against `CARS_AT`. `groundBetween` refuses a straight line over a plot with no floor; `FALLEN` -30 removes a car that fell.
- `SeatHop` holds the door code for police and crew (`npcEnter`, `npcOut`, `groundBeside`). [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]

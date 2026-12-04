---
type: reference
tags: [reference, spec, vehicles, traffic, police, civilians, ragdoll, rea-games]
updated: 2026-12-04
sources: ["rea-games docs/game-md.md (the GAME.md format)", "70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians.md"]
---

# Cars and Civilians: behavior spec

Written in rea-games' GAME.md headings (installed 2026-12-04, `Documents/Roblox/rea-games`). It states what CrimeLife's cars and civilians do, with every number, so a change can be checked against it. The system notes carry where the code lives: [[Vehicles and Garage]], [[Traffic and Police Cars]], [[Civilians]], [[Ragdoll]].

Original: Criminal Life (Roblox, universe 10775543660, Criminal Gun Studio), closed source, copying off. Nothing of it is used: no code, art, sound or name. Its behaviour is the inspiration only, as the developer plays it and tells us ("You play, I build").

## What was recorded
Nothing from Criminal Life: rea-games records a game it can run with a fake clock and seeded random numbers; a Roblox server game is neither. The numbers below are CrimeLife's own, measured in Studio on 2026-12-04 (server harness on a flat test pad, Play with real keys, live civilians). The developer's notes or recordings of Criminal Life go here when they come, as targets to tune to.

## State that is compared
Car: speed (studs/s), slide (sideways studs/s), the angle between the body and its motion (degrees), upright (UpVector.Y). Nitro (s). Traffic and police: distance to the pulled point, distance to the target, mode. Civilian: IsRagdolled, GettingUp, Mode, distance thrown.

## Constants
| What | Value | From |
|---|---|---|
| Drift: rear grip at full drift | 0.35 (`DriftGrip`) | tuned on the pad |
| Drift: tail angle at full steer | 35 degrees (`DriftAngle`), half at a touch | measured 29 to 32 held |
| Drift in / out | 0.1 s / 0.35 s | |
| Drift: scrub given back on the throttle | 85 % | 74 to 70 studs/s over 1.5 s |
| Handbrake below 15 studs/s | a full rear lock (parking) | |
| Boost | x1.8 acceleration, x1.25 top speed | OBT's |
| Nitro | 4 s, refill 8 s, 0.5 s back after empty | picker |
| Traffic | 10 cars max (4 + 3 a player), 34 studs/s, lanes 12 off centre, stop 1.2 s | |
| Traffic flee | 90 studs, 52 studs/s, 10 s | |
| Police cars | 2 / 3 / 4 at 3 / 4 / 5 stars, cap 8, road 70, bends 30, direct 92 max | picker |
| Knocked loose | a car hit at 20 studs/s+, or 12 studs off line for 0.5 s | |
| Civilian knockdown | melee or close shotgun: 26 studs/s away + 10 up, 1.2 s at least | |
| Civilian trip | running at 12 studs/s+ when shot: momentum x1.05 + 6 up, 0.9 s at least | |
| Civilian fall | 10 studs or more lands as a ragdoll, 0.8 s at least | |
| Up again | under 3 studs/s for 0.3 s (4 s more at most), then the get-up clip | |

## Order of operations in one step
- **Driver's car (client, Heartbeat):** nitro, then `Chassis:step(throttle, steer, drift, boost)`: drift share, front wheel angle (counter-steer while drifting), springs and dampers, tyres (rear grip x drift), the tail's spring toward its angle, the scrub given back, air and roll guards.
- **NPC car (server, Heartbeat):** plan (traffic: next leg at a bend or after a junction stop; police: re-plan every 0.3 s), speed (wanted, bends, the end of the plan, the box ahead, a siren behind), step the pulled point (`speed x min(dt, 1/30)`), aim the movers, check the side offset.
- **Civilian hit:** damage events first (a hurt civilian's next mode is flee), then the ragdoll (down mode), then the body's rest, then the get-up, then the queued mode.

## Quirks
- A car rammed while parked at a junction may be hit by the car behind before it rolls; both go loose.
- A police car that loses sight of a target may go round the block before coming back.

## Not modelled, and why that is safe
- Stealing cars: not picked.
- Helicopters, SWAT: not asked.
- Highway traffic: the highways are not in the graph (open item).

## Coverage
Drift on six rigs, full and part steer; boost; real keys; traffic over 60 s; one ram; one shot; police from 3 to 5 stars with a stopped and a moving target, and on foot.

## Not covered
The get-up clips; phones and pads; two players; a long drive through every junction; the highways and the casino plaza.

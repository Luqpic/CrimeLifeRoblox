---
type: batch
tags: [batch, vehicles, carjack, crew, animation, vfx, audio, combat]
updated: 2026-12-22
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-21 Roll Three HD Effects Torso Lines Carjack Realistic Car Entry Crew NPC Car Damage Deep Sounds|original prompt]]", "Live Studio work, `Crimelife city .rbxl` (Studio 4e076048), 2026-12-21 night to 2026-12-22", "Blender/_skill/CrimeLife/Civilians/car_entry_clips.py, CarEntry_work.blend", "CrimeLifeRoblox/Art/Audio/thuds.py", "CrimeLifeRoblox/tools/vfx/niagara/roll_trails.py"]
---

# 2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage

## Asked for

Six points ([[90 Reference/Original Prompts/Tycoon/2026-12-21 Roll Three HD Effects Torso Lines Carjack Realistic Car Entry Crew NPC Car Damage Deep Sounds|prompt]]):
- The roll "feels not hd": three effects like a reference clip, with the dash swapped for a roll.
- The sprint lines don't start from the back of the torso (a photo).
- Steal cars by pulling the driver out and getting in; crew members get in and out with an animation too.
- Car entry should be realistic rather than OBT's hop, shared with the crew.
- Criminals' grenades and shots should hurt vehicles.
- Deeper, bassier thuds for guns and for the player getting hurt ("load out whisper to listen").

Pickers:
- "Out of the torso's back"
- "Traffic + police, +1 star" (a civilian driver flees, an officer fights)
- "Cut rear doors too"
- "Deep punch" (a sub-bass thud under every shot and body hit, the crack kept)

## What changed

### NPC damage on cars
- `CarHealth.mayHurt`: an NPC's gun or blast (police, gangs, guards, crew) now hurts **any** car except the one it rides. Before, only players' cars took damage.
- A crew member never hurts its own boss's car. This includes a stolen car, through `Catalog.driverOf`.
- `CarHealth.near(at, radius, attacker, amount, edge)` puts a blast on every car within the radius.
- `Throwables`:
  - a grenade blast hurts cars, like an RPG's (CAR_BLAST x the damage);
  - a molotov's flames tick a car standing in them (`MOLOTOV_CAR` 3).
- Test: `CarDamage_Test`.

### Sprint lines out of the torso's back
- `AnimeFX` `LINE_SPOTS` are now all inside the back of the R15 torso, shoulders to hips.
- They sit a little shallower up high, where a running lean brings the back forward, so each line leaves the back with no gap.
- Before, the lines spread from head to knees and stood 0.3 to 0.5 studs behind the body, which left a gap behind a leaning runner.

### Roll: three HD effects
All three are Trails with 1024 px textures (`tools/vfx/niagara/roll_trails.py`), so they stay crisp at any size:
1. **Strand ribbons** from both hands and both feet: five strands fanning apart, about 12 studs long. Texture `UStrandTrail` 114889909046344.
2. **Two wind arcs** swept round the body: a Trail between two radii on a turning part, flat to its plane. `AnimeFX.SWEEP` is 2.4 to 4.6 studs, 240 degrees, 0.32 s. Texture `UWindSweep` 135288179468902.
3. **A ring burst at the feet** (`R.RollRing`, flat 512 px rings), with `AnimeFX.RISERS` 10 white streaks rising from it (6 on phones).

The dust puff stays (2026-12-21: "No, add that puff back.").

### The deep punch
- `Art/Audio/thuds.py` synthesises four sub-bass thuds:

  | Name | Id |
  |---|---|
  | BodyThud | 82599980935562 |
  | HurtThud | 122857026049223 |
  | ShotThud | 139280678728984 |
  | ShotThudHeavy | 138553341399302 |

- `CombatAudio` layers them **under** every shot (ShotThudHeavy for the heavy guns), every hit on a body, and your own hit taken. HurtThud's volume rises with the damage, 0.6 to 1.4.
- Sub-bass share of the shot, before → after:
  - Glock: 0.008 → 0.361
  - AK47: 0.057 → 0.498
  - Remington: 0.459 → 0.537
- The crack's energy is kept (0.96 to 1.03 of before).
- Whisper only transcribes speech, so the sounds were judged by spectrum numbers and earshot rather than by Whisper.

### Rear doors
- `Art/Cars/add_doors.luau` (and `rig_cars.luau` on a rebuild) cuts `DoorRearL` / `DoorRearR` on Motor6D hinges, with their glass. The rig attribute `Doors` reads "L,R,RearL,RearR".
- **10 bodies have room:** Cab, CrewVan, Cruiser, Limo, Luxury, Pickup, PoliceCruiser, PoliceSUV, PoliceUnmarked, Wagon.
- **Front doors only (no room behind the front door):** Ambulance, Armored, BoxTruck, Coupe, Hatch, Mobster, Offroad, SWAT, Supercar, TowTruck.

### Realistic in and out: player, crew and carjack share the clips
New clips, made with the animate-roblox-characters skill (`Blender/_skill/CrimeLife/Civilians/car_entry_clips.py`; GIFs in `Civilians/gif/`):

| Clip | Id |
|---|---|
| CarEnterL | 114886192841775 |
| CarEnterR | 139279852554610 |
| CarLeaveL | 97959300850104 |
| CarLeaveR | 135204119054794 |
| DoorCloseL | 78589114504834 |
| DoorCloseR | 74454044118266 |
| CarjackL | 71114208055820 |
| JackedL | 106417655603369 |

- **CarEnter:** the turn, the inner leg in, the duck, sitting down, the outer leg in.
- **CarLeave:** the outer leg out, the push up and out, standing.
- **New module `ReplicatedStorage.Vehicles.CarEntry`:**
  - the clips' timings (ENTER 1.5 s, LEAVE 1.2 s, JACK 1.8 s, JACK_OPEN, JACK_GRAB, JACK_LAND, CLOSE_AT, SEAT_UP 1.74);
  - the path the root follows during each clip.
- **Who carries the body along that path:**
  - your client carries yours (`VehicleClient`);
  - the server carries a crew member's (`CrewService`) and a pulled-out driver's (`Carjack`).
- `Vehicles.Catalog.SEAT_CLIPS` names the clips.
- **`SeatHop.wayIn(seat)`** decides how a seat is reached:
  - **its own door**, if it has one;
  - **for a cabin back seat with no door of its own,** the front door on that side, when the seat is within the door's half-length + `CABIN_REACH` 2.6 studs. Hatch, Offroad and other two-door bodies work this way.
  - **otherwise nothing.** Van backs (SWAT, Armored, Ambulance) keep the hop.
- **`SeatHop.outAt`** gives the landing spot. Out through a front door from a back seat, you land 1.5 studs behind the door.
- With `via` (a back seat reached through a front door), the "shut" DoorBeat is skipped; the door still swings shut.
- `SeatHop.carry` first breaks a SeatWeld the seat made on its own, then anchors.
- **Crew (`CrewService`):**
  - members walk to the door and take turns: `doorBusy`, a step back from the door while the boss or another member uses it, `DOOR_WAIT` 3 s;
  - `freeSeat` prefers a front seat with its own free door, then a back seat through a free front door, then doorless seats;
  - in and out play the same clips as the player;
  - a member that a Seat auto-sat at the end of the carry is adopted (`follow`), not re-boarded.
- **Carjack (new `ServerScriptService.Vehicles.Carjack`):**
  - **The prompt:** a Steal prompt sits on the driver's seat of every traffic and police car. It opens while the car is under `JACK_SPEED` 6 studs/s and the player is on foot within `REACH` 8 studs.
  - **The thief:** stands at the door and plays CarjackL. The door flies open at JACK_OPEN.
  - **The driver:** plays JackedL. It leaves the seat at JACK_GRAB and is carried to the ground on its back by JACK. The clip holds its last frame until GetUpBack runs.
  - **What the driver becomes:**
    - a traffic driver: a fleeing civilian with the same look;
    - a police driver: an officer on foot after the thief (`PoliceDispatcher.spawnBackup`).
  - **A police car's gunner** gets out on foot at once.
  - **The thief** gets +1 star, gets in through the open door, and the car is theirs to drive. VehicleService's `adopt` gives it what a garage car has.
  - **Leaving it:** a stolen car left empty goes after `ABANDON` 60 s, but only while its thief is more than `AWAY` 150 studs off or dead. It also goes when the thief leaves the game.
  - **An empty traffic or police car:** the same prompt puts you straight in, as with your own car.
  - Tests: `Carjack_Test`; `CarDoors_Test` gained a "way in" case.

## Decisions

- **NPC damage:** NPC fire hurts every car except the one the shooter rides. A crew member spares its boss's car.
- **Back seats in two-door bodies** use the front door on their side (within 2.6 studs). Van backs keep the hop. A door is never cut where the body has no room.
- **Carjack rules:**
  - only a slow car (under 6 studs/s) from its driver's door;
  - +1 star;
  - a civilian driver flees, an officer fights;
  - a stolen car is abandoned only when its thief is away (150 studs) for 60 s.
- **Timing by the clip's own clock:** holds and hand-offs follow the clip's `TimePosition`, not wall time. A clip's first use in a server starts late while it loads, and its `Length` reads 0 until then.

## Asset sources

- **Clips:** Blender (animate-roblox-characters skill, the authentic R15 rig), uploaded to the group.
- **Thuds:** synthesised in Python (`thuds.py`), uploaded.
- **Roll textures:** drawn with numpy (`roll_trails.py`), uploaded.
- **Rear doors:** cut from the existing car rigs. Nothing from the Creator Store.

## Statement check

- **"Three effects for this … replace dash animation with rolling":** met. Ribbons, wind arcs, and a ring burst with risers, all HD Trails; the puff is kept.
- **"Lines start from the back of the torso":** met. All spots sit inside the torso's back, and there is no gap behind a leaning runner.
- **"Steal cars by pulling out the driver and get into the car":** met. Traffic and police cars, through the real prompt.
- **"Crew members have the animation to enter the vehicle and exit … shared animation":** met. The same clips, the same door rules, and members take turns at a door.
- **"More realistic approach":** met. Turn, leg in, duck, sit; leg out, push, stand; the door shuts behind. It replaces OBT's hop at every door. Van backs keep the hop.
- **"Grenades or shots from criminals don't affect vehicles":** met. NPC guns, grenades and molotovs hurt cars.
- **"More bassy and deep with thud sounds for gun system and hurting player":** met (numbers above). Whisper can't judge it, so spectrum numbers were used.
- **[[Developer Statements]], "No, add that puff back.":** kept.

## Verified

- **Tests** (Play, Server): 583 run, 580 passed. The 3 failures are the known `ProfileAdoption_Test` ones (lines 463, 498, 515).
  - New and changed cases pass: Carjack 2/2, CarDoors 3/3, CarDamage 2/2, CombatAudio 12/12, Crew_Test 38/38, CrewRobbery 5/5.
- **A traffic carjack through the real prompt:**
  - the door opens at about 0.5 s and the driver is dragged out onto their back;
  - the car becomes Stolen with a Thief, joins PlayerCars and gets the PlayerCar tag;
  - the thief is seated at about 4.0 s, with +1 star;
  - the civilian gets up and flees ("THAT STINGS!").
- **The driver's hold, by Animator tracks:**
  - JackedL holds its last frame until GetUpBack has started, then crossfades. No upright frame between them.
  - The hand-off to the fleeing civilian waits for GetUpBack to finish.
  - The first run showed both bugs this fixes: a 0.8 s load delay left JackedL ending before GetUpBack.
- **Player exit through a door:** the client carry replicates and the landing is right.
- **Crew walkthrough (Hatch, 2 Rookies):**
  - Rookie 2 walked round and took the front passenger seat through its own door;
  - Rookie 1 waited a step back while the boss used the left door, then went through it into the back seat;
  - both got out (DoorPush, CarLeave, DoorClose) and landed behind the doors;
  - re-entry had no fling.
- **All 47 changed scripts:** the Studio length equals the repo's.

## Not verified

- **A police-car carjack** (officer fights) and an empty-car steal, live. No patrol car spawned in the tries:
  - at 1 star police cars don't come, because PoliceCars starts at 2 stars and in a car;
  - at 3 stars the arrest respawned the test player first.
  - The code path calls `PoliceDispatcher.spawnBackup` with its real arguments.
- **Rear-door entry by a player** on a 4-door body (`CarDoors_Test` checks the rigs, not a walk).
- **On a phone:** the Steal prompt, the roll trails and the sprint lines.
- **Two players** watching a carjack.
- **The thuds** heard on real speakers or headphones.

## Left open

See [[Open Items]]:
- the developer's listen and look pass;
- a police carjack with a patrol at 2+ stars;
- the phone check.

## Links

- Systems: [[Vehicles and Garage]], [[Traffic and Police Cars]], [[Crew]], [[Audio]], [[Movement and Stamina]].
- Previous batch: [[70 Batches/2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD|2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD]].
- Traps: [[Physics and Character Traps]], [[Luau and Scripting Traps]], [[Sound and Asset Traps]].

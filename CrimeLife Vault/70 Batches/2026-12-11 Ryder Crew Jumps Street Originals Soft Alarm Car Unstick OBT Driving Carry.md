---
type: batch
tags: [batch, crew, vehicles, animation, audio, world, carry]
updated: 2026-12-11
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-11 Ryder Street Variants Alarm Car Stuck Crew Teleport Driving Carry|the prompt]]", "CityMerge/builds/2026-12-11-street-originals.luau", "Art/Audio/openverse.py (AlarmLoop slot)", "studio-mirror/ServerScriptService/SeatHop.lua (OBT)", "studio-mirror/StarterPlayer/StarterPlayerScripts/VehicleClient.lua (OBT hopCarry / exitCarry)"]
---

# 2026-12-11 Ryder, Crew Jumps, Street Originals, Soft Alarm, Car Unstick, OBT Driving, Carry

Place: **Crimelife Map** (cloud, placeId 127108882026285), saved by Claude as place version 15, never published.
**Half the request waits on two blockers:** Blender was closed all session (the clips go through the animate skill),
and the Mac could not resolve any host name (`curl: (6) Could not resolve host`; `nslookup` works; the resolvers are
192.168.10.1 / .2 while the Mac sits on 10.221.x), so nothing could be uploaded and Studio itself could not load a
single animation. Everything that needs no new asset is done; the code for the new clips is in and switches itself on
when their ids are filled in.

## Asked for
- Rework Ryder's idle; Ryder's run and jump did not show.
- Duplicate street objects (the fire hydrant and others): keep the original low-poly designs, for every object with a second variant.
- The robbery alarm's background noise.
- Stuck under a car after being run over (screenshot: wedged under a blue van).
- Crew teleporting to you while still playing their rob clip.
- Driving looks awkward: take inspiration from OBT's driving.
- A carry animation for illegal supplies.

Pickers: place "Crimelife Map"; alarm "A different, softer loop"; driving "The OBT way" (hop in, dip and bounce, calm sit
with both hands on the wheel, climb out over the side; the lean, boost and look-back clips go); Ryder: jump and fall for
all crew, new idle, new run, new walk.

## What changed
**Crew teleport (done).** Cause: `CrewService.rescue` runs before `CrewRobbery.step` and read the follow flags
(`moving`, `toSpot`) left over from the last walk, so a member robbing 60 studs away counted as "stuck following" and
was put beside its owner mid-clip. Now `rescue` only counts a member who is following (`not member.rob`, AI in Patrol),
and `besideOwner` calls the new `CrewRobbery.stop(member, ai)` first, so any put-beside ends the rob and its clip.

**Stuck under a car (done).** Cause: a stopped car went back to the solid `Car` group with a body inside its box (the
`CarFast` group only lasted above 12 studs/s). New shared rule `Placement.carGroup(chassis, now)`: `CarFast` above
`FAST_ON` 12 studs/s, `Car` below `FAST_OFF` 8 or anchored, and while `Car` it checks every 0.25 s
(`Placement.personInside`, the Chassis box plus 0.4) for a living humanoid not seated in this car and stays `CarFast`
while one is. Both callers use it: `CarCrash.fastGroup` (server) and `VehicleClient.fastGroup` (the driver's client).

**Street originals (done).** The AD Supply `Hydrant` and `TrashCan` kerb props became copies of the map's own
`Map.City.Props.FireHydrant` and `BinDesign_1` (templates in `ServerStorage.AtmosphereProps`, attribute `Original`):
69 swapped, 26 hydrants and 43 bins, each at its old pivot (`CityMerge/builds/2026-12-11-street-originals.luau`). Meters,
bollards, bike racks, vending machines and bus stops have no original in the map and stayed.

**Alarm (half done).** The noise was range, not only the clip: the bank's `AlarmSpeaker.AlarmSound` rolled off at 10,000
studs, so the whole map heard it. Now `AlarmSound` Volume 0.35 (was 0.5), InverseTapered 15 to 150 studs (was Inverse,
10 to 10,000); the vault door's `Spinnyspin.Alarm` Volume 0.45 (was 1), InverseTapered 12 to 61. The template is cloned
per robbery by `Heist.Services.AlarmEffects`, so every alarm gets it. The softer loop is chosen but **not uploaded**:
TRP's "180918 Alarm bell chime ring outside downtown TORONTO" (CC0, freesound 572529), `Art/Audio/SFX/World/AlarmLoop.wav`,
3.5 s, RMS -28.0 dB (old -20.1), spectral centroid 1434 Hz (old 4092), energy over 3 kHz 11 % (old 40 %). The old
`ALERT.flac` is barred in `OV/exclude.json`.

**OBT driving (code done, clips pending).** Following OBT's `SeatHop` and `VehicleClient`:
- `ServerScriptService.Vehicles.SeatHop` (new): `hopIn` holds the seat (attribute `HopBy`), lets the rider pass through
  cars (group `CarRider`: Players' pairs, off with `Car` and `CarFast`), fires `HopIn` and sits them at 0.8 s whatever
  their client did; `Remotes.Exit` climbs out on the seat's side, facing away, with the spot sent in the car's own
  space (`HopOut`), and places the body at 32/30 s only if the client never carried it.
- `VehicleClient`: `hopCarry` (an arc 4 studs over the higher end into the seat, CarHop then CarSeat, each holding its
  last frame) and `exitCarry` (CarExitR / CarExitL, a raycast landing, stops early when you walk off); seat prompts hide
  while someone hops in; F, the Out button and a passenger's SPACE fire `Exit`.
- `Catalog.SEAT_CLIPS`: `CarHop`, `CarSeat`, `CarExitR`, `CarExitL` are `""`. **Until all four have ids
  (`Catalog.hopReady()`), getting in and out works exactly as before.**
- The lean, look-back and boost layers are gone (`DriveLeanL` 82644274137489, `DriveLeanR` 116020024262317,
  `DriveLookBack` 133037747800359, `DriveBoost` 114729220550083: still on Roblox, no longer played); both hands stay on
  the wheel while reversing; `DriveIdle` and `DriveCrash` stay.

**Carry (code done, clip pending).** `Combat.Clips.uses.Carry = { "CrimeCarry" }`; `InteractionAnimations` plays it
looped at Action (arms and torso, so the walk keeps the legs) while the character holds any Tool marked
`IsSupplyCarryTool` (food box, barrel, ATM, camera, gold bar, jewel), and stops it when the tool goes.

**Crew jump and fall (code done, clips pending).** `EnemyAI` loads `AnimJump` (one-shot) and `AnimFall` (loop) at
Movement priority when both attributes are set, stops the walk or run in the air (a Freefall shorter than 0.2 s, a kerb,
keeps it) and picks the gait again on landing. `CrewService` sets both from `Crew.Config.JUMP` (`""` now). Ryder's own
idle, walk and run wait for Blender.

**Bank ceiling (a leftover from the morning's z-fight sweep).** `ZFighting_Test` found one pair in Play: two Bank
ceiling slabs 0.005 apart, both grown by the sweep. `ZFight.fix` only grew the slab into `Bank.Floor` (4 pairs), so I
searched the slab's bottom height for a clean window instead: its original 36.775 (top kept at 38.895, attribute `Why`).
World scan in Edit: 0 pairs.

## Decisions
- The hop and climb stay dormant until all four clips exist, rather than half on (Vehicle and Traffic Decisions).
- The carry clip covers every `IsSupplyCarryTool` at once, not one clip per item (Robbery Decisions).
- Jump and fall go through EnemyAI attributes, so every NPC can get them later, not only crew (Enemy and World Decisions).
- A stopped car stays pass-through while anyone is inside it (Vehicle and Traffic Decisions).

## Asset sources
- Street props: **World** (the map's own `FireHydrant`, `BinDesign_1`).
- Alarm: Openverse CC0 (freesound 572529, TRP), credits in `Art/Audio/OV/credits.json`.
- Clips: none made yet (animate-roblox-characters, Blender closed).

## Statement check
| Line | Result |
|---|---|
| "Rework Ryder's idle animation" | **Not yet**: Blender closed; plan in Open Items |
| "I didn't see Ryder's running and jumping animation" | Run plays (checked earlier this session); no jump clip existed for any crew member: plumbing in, clip pending |
| "stick with the original low poly designs ... all the street objects that has a second variant" | Met for both doubles (hydrant, bin); the other kerb props have no original |
| "I don't like the robbery alarm background noise" | Map-wide range fixed now; softer loop ready, upload pending |
| "when I get run over by a car and I am underneath it, I get stuck" | Met: checked live, walked out |
| "my crew ... still teleport to me while playing their robbing animation" | Met in code and unit test; not walked live |
| "Driving animation looks awkward, take inspo from OBT's driving animation" | Layers gone and hands fixed now; hop and climb in code, clips pending |
| "Add a carry objects animation (for carrying illegal supplies)" | Hook in, clip pending |

## Verified
- Every pushed script matches the repo byte for byte (Adler-32, 10 scripts).
- City 497 / 498 in a fresh Play from a temporary Script (15.4 s): the one failure was the Bank slab pair above, fixed
  after in Edit (world scan 0). New cases pass: `Crew_Test` "rescue: a robbing member is never put beside its owner",
  `CarGroup_Test` (Car, throttle, CarFast with a body inside, dead body, gone). Heist `RunAll` 788 / 0.
- Live, under the Hatch: the chassis went `CarFast` within 0.25 s with the player inside its box, the player walked 30
  studs out with A, and the car went back to `Car`. After F (the old exit) the player stood in the cabin, walked out,
  and the car turned solid again.
- Driving: reversing at 27 studs/s, both `SteerLeft` and `SteerRight` stay on; only `DriveIdle` plays over the sit.
- `HopIn`, `HopOut`, `Exit` exist; holding the food box raised no error; no client or server errors from this code.
- Street props: hydrant and bin sit flat on the pavement (Edit shots); bottoms 0.02 above the ground for 64 of 69, the
  rest on terrain grass where the old props sat.

## Not verified
- Any clip's look: Studio could not load animations (every track Length 0, 87 "Failed to load animation" lines,
  `DnsResolve`), and the new clips do not exist yet.
- The crew rob case live (unit-tested only), the phone and two-player walks of the hop and carry (no clips yet).

## Left open
In [[Open Items]]: open Blender and fix the network, then the clips (Ryder idle, walk, run; crew jump and fall; CarHop,
CarSeat, CarExitR, CarExitL; supply carry), their upload and ids, the carry grips; upload `AlarmLoop.wav` and set its id
in four places.

## Links
[[Crew]] · [[Vehicles and Garage]] · [[Audio]] · [[World Look and Lighting]] · [[Character Movement and Animation]] · [[Robbery Heists and Getaway]] · [[Batch Log]]

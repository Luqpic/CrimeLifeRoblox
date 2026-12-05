---
type: batch
tags: [batch, crew, npc-ai, enemies, police, vehicles]
updated: 2026-12-06
sources: ["Studio session 2026-12-06 (Crimelife city.rbxl)", "[[Crew Roster Plan]] (Build phases, step 2)", "90 Reference/Original Prompts/Tycoon/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build.md"]
---

# 2026-12-06 Crew B2 One Follower

## Asked for
Part B of the 2026-12-05 evening request, phase B2 of [[Crew Roster Plan]]: "one follower (measured server cost)". This proves the AI and measures what a crew member costs the server. Picker answers that apply here:
- 3 follow, 2 stay home.
- A downed member is back at base after about 60 s, a medic revives sooner, and none is ever lost.
- All phases in order, with a report each.
- Save each phase.

Prompt: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build|2026-12-05 Evening ... Crew Build]].

## What changed

**New: `ServerScriptService.Crew.CrewService` (ModuleScript) and `Crew.CrewServer` (Script).** A crew member is an `EnemyAI` of faction `Crew`, with attribute `CrewOwner` set to its owner's UserId.
- **Body.** Built by `EnemyRig` from the `Offender` template until B6. Overhead: "<OWNER>'S CREW" with a green bar.
- **Follow.** It follows through a new `EnemyAI` hook: `ai.follow`, run on a patrol think that found no target.
  - **Spot.** `formationSpot` puts members in rows of three, 4 studs apart, the first row 5 studs behind the owner.
  - **Pace.** Behind a moving owner it never stops: `paceSpeed` is the owner's speed plus 1.5 studs/s for each stud past 2 from its spot, clamped between 4 and the owner's speed + 8. It aims 0.5 s ahead (`LEAD`).
  - **Owner still.** With the owner standing still, it stands within 7 studs of its spot (once walking, it goes on until 3) and faces the owner's way.
  - **Route.** It walks straight at the spot while the spot is in sight and under 40 studs away; otherwise it follows a path (`_followPath`).
  - **Catch-up.** Past `TELEPORT_AT` 120 studs from the owner, it is put on the ground at its spot.
- **Car.** When the owner sits in a car (a seat whose model has a `DriveSeat`), the member takes a free passenger `Seat` within 40 studs.
  - It plays PoliceCars' seated clip and holds its AI (`moveLockUntil`): no fights from the seat.
  - When the owner gets out, it gets out the way a player does (`Sit = false`, a jump). Once off the seat, its body goes back to the server (`SetNetworkOwner(nil)`).
  - With no free seat it waits, and catches up afterwards.
- **Fights.** It breaks off a fight once its owner is 80 studs away (`DROP_AT`), and goes back to following instead of searching.
- **Down.** When killed, it is back at the owner's plot after `BACK_AFTER` 60 s and follows again.
- **Demo switch.** There is no roster yet (B3). Workspace attribute `CrewDemo` = members per player (nil or 0: none; at most 18). It is off in the saved place.

**Shared code** (one rule each, where every caller passes through):
- **`canDamageHumanoid`:** a crew shooter never damages a player; a player's shot never damages a crew member. Police and gangs damage crew by the faction rule. Crews never hurt each other (same faction plus `ENEMY_TAG`).
- **`EnemyAI:_accepts`:** a crew member never takes a player as a target, provoked or not.
- **`EnemyAI:_hostileTo`:**
  - Crew and police are hostile only while the crew member's owner has 1 star or more (`EnemyAI.crewWanted`, a seam for the test).
  - Heist guards (`WitnessRole` Guard) and crews leave each other alone.
  - Gangs: by faction, always.
- **`EnemyAI:_thinkPatrol`:** runs `self.follow` after the target search, instead of patrolling.
- **`Finishers.request`:** refuses a crew member.
- **Client loops skip `Faction == "Crew"`:** `CombatActions` (stomp, finish and takedown picks), `FinisherClient` (the finisher mark) and `StealthVignetteController`. Without that, your own crew would have lit the "being noticed" vignette.
- **Plate:** the crew plate is renamed `CrewGUI`, and `UI.KitMap` gains a `Billboard:CrewGUI` rule: `FillWhite` tinted by the fill's own colour. See the trap below.

**Test:** `ServerStorage.UnitTest.Cases.Crew_Test`, 6 cases:
- spots
- moves (the mode with and without a moving owner)
- pace
- targets: never a player; police only while wanted; gangs always; guards never; crew against crew never
- wanted with no owner
- damage

## Decisions
These are Claude's calls for B2, not picker answers. They are listed in [[CrimeLife Tycoon Decisions]] for the developer to confirm.
- **Players.** A crew never fights or hurts a player in B2. Crew against crew and player against crew come with B7's turf zones and challenges.
- **Police.** Police and a crew fight only while the owner is wanted. The plan says "police treat crew as criminals"; without stars, a cop would have opened fire on a law-abiding player's escort.
- **Gangs.** Gangs fight a crew on sight: gangs already attack players on sight.
- **Guards.** Heist guards and a crew ignore each other. A crew's shot cannot hurt a guard: `GuardsCleared` needs players.
- **Cars.** No fights from a car seat in B2 (drive-bys are an idea for later).
- **Body.** The `Offender` rig and its pistol stand in until B6's fixed catalog avatars.

## Asset sources
World only:
- `ServerStorage.EnemyTemplates.Offender`, its rig and its pistol.
- PoliceCars' seated clip `rbxassetid://2506281703`.
- The cars' own passenger seats.

Nothing from the Creator Store or Blender.

## Statement check
- **"Hire and upgrade your own criminal crew"** ([[Developer Statements]], 2026-12-03): the first crew member now walks, rides and fights. The roster, crate and menu are B3 and B4.
- **"Back at base after about 60 s; never lost"**: yes, 60 s, back at the owner's plot (measured with a 6 s test value). The medic is not built yet (B6).
- **"3 follow, 2 stay home"**: up to 18 followers for the measurement. The roster in B3 caps the city crew at 3.
- **Common sense** ([[Common Sense Completeness]]): a crew needs a way into the car, so it takes passenger seats and gets out with you. Your own crew never shows the stomp, finish or takedown prompt, the finisher mark or the stealth vignette. Its plate is green, not an enemy's red.

## Verified
Live in Play on 2026-12-06, through a temporary probe Script, deleted before the save.

**Follow.**
- First run: the member kept 10 to 12 studs behind a player walking at 20 to 25 studs/s, then stood on its spot (0.9 studs off).
- Its speed went 27 / 0.9 by turns: it reached each think's spot early and stood till the next think.
- With the lead (0.5 s), it still stopped and restarted: at 3 studs it stood, and only walked again at 7.
- With `paceSpeed` and no standing behind a moving owner, 3 members ran 20 studs/s at 7 to 9 studs behind. They were stopped in 3 of 69 samples, all at the player's turn-around.

**Car.** A `Hatch` clone (anchored), the player put in its `DriveSeat`:
- The member took `Passenger1` (`SeatPart` Passenger1, `Sit` true), with "SOLAR'S CREW" shown above the car.
- The player jumped out: the member's `SeatPart` became nil and it stood on the ground (Y 4.19, the same as before).

**Catch-up.** The player moved 150 studs in one jump; the member stood 6.4 studs from them 2 s later.

**Down.** The member was killed (health 0) and came back at the plot 6 s later (test value; 60 in the place), at the plot + (-4, 6), following again.

**Police.** A Police `EnemyAI` was spawned 30 studs away.
- With 0 stars, the crew member and the officer both stayed on Patrol for 4.5 s.
- With 2 stars, the crew member was on Attack against the officer within 1.5 s; the officer went from 100 to 0 in 12 s.
- The officer took the player first (police priority) and turned to the crew member for about 3 s.

**Plate.** The bar was still red after colouring the fill green: the kit's `KitSkin` (`FillRed`) covers the frame. Renamed to `CrewGUI` with its own rule, the bar draws green (screen capture; `KitSkin` image `FillWhite`, `ImageColor3` 155, 225, 93).

**Server cost.** Server Play, 10 s windows after 6 s to settle; think time is `EnemyAI.think` wall time.
- The live enemy count grew with the gangs' own spawner as well.
- 0 path computes for the crew in these runs: the plot area is open ground.

| Crew per player | Player | Crew think time | Thinks | Heartbeat avg / max | Live enemies |
|---|---|---|---|---|---|
| 0 | still | 0 | 0 | 0.80 / 1.53 ms | 18 |
| 1 | still | 0.16 ms/s | 38 | 0.83 / 1.25 ms | 30 |
| 6 | still | 1.43 ms/s | 231 | 0.91 / 1.40 ms | 41 |
| 18 | still | 4.56 ms/s | 695 | 0.99 / 1.54 ms | 55 |
| 6 | walking 80 studs back and forth | 1.65 ms/s | 231 | 0.83 / 1.14 ms | 43 |

About 0.25 ms of server time a second per member (0.07 ms a think at 4 thinks a second). Physics stayed at 60 FPS in every window.

**Suites.**
- City 459 / 459 from a temporary Script in Play.
- Heist `RunAll` 788 passed, 0 failed, from the Server command bar in Play.
- I first ran both from the wrong contexts, despite the documented trap ([[Unit Test Runner]]):
  - City from `execute_luau`: 5 false `ProfileAdoption_Test` failures.
  - Heist from Edit: 4 false failures (deaths need Play, and the Edit cashier count).
  - Heist from a Script: 2 false capability failures.
- All 7 changed scripts compile; `Crew_Test` also passes alone (6 / 6).

## Not verified
- **Driving with a crew member aboard.** The test car was anchored: the test profile has $500 and owns no car, and buying one would have written to the profile. Whether a passenger NPC changes the car's handling or ownership was not measured (players ride the same way).
- **Two players.** Another player's Ride prompt on a seat a crew member holds; another player's crew; crews seen from another screen.
- **Path following round corners.** 0 path computes in the runs (open ground). A crew member following you into a building or up the Bank's steps was not walked.
- **Crew against a gang, live.** Unit test only.
- **The arrest ring** (busted with a crew beside you).
- **A phone.** No new screen GUI in B2; the plate is the enemy plate, sized as before.

## Left open
In [[Open Items]]:
- Crew kills do not raise the owner's heat yet; the plan says they should.
- A crew member holding a seat blocks a player's Ride on it.
- `CrewDemo` has no admin panel switch.
- B3 to B7 per [[Crew Roster Plan]].

## Links
[[Crew]] · [[Enemies and Spawner]] · [[Police and Wanted]] · [[Nameplates and Billboards]] · [[Vehicles and Garage]] · [[Crew Roster Plan]] · [[Unit Test Runner]] · [[Billboard and World GUI Traps]]

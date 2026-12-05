---
type: system
tags: [system, crew, npc-ai, enemies]
updated: 2026-12-06
sources: ["[[2026-12-06 Crew B2 One Follower]]", "[[2026-12-06 Crew B3 Roster and Recruit Crate]]", "[[Crew Roster Plan]]", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.CrewService.luau"]
---

# Crew

**Skills:** `roblox-npc-ai`, `roblox-game-systems`, `roblox-physics`, `roblox-monetization` (load these for work here)

A player's own criminal crew: NPCs who follow you, ride in your car and fight police and gangs. Built in phases from [[Crew Roster Plan]]. **Built so far: B2 one follower and B3 the roster and recruit crate (2026-12-06).** No crew menu yet (B4): new recruits fill the open slots by themselves.

## Where it lives
| Thing | Path |
|---|---|
| Service | `ServerScriptService.Crew.CrewService` (ModuleScript), started by `Crew.CrewServer` |
| AI | `ServerScriptService.Enemy.Scripts.EnemyAI` (the `follow` hook, `_accepts`, `_hostileTo`, `crewWanted`) |
| Damage rule | `ReplicatedStorage.Blaster.Utility.canDamageHumanoid` |
| Plate skin | `ReplicatedStorage.UI.KitMap` rule `Billboard:CrewGUI` |
| Test | `ServerStorage.UnitTest.Cases.Crew_Test` |
| Roster and crate | `ServerScriptService.Crew.RosterService` (ModuleScript); data and rules `ReplicatedStorage.Crew.Config`; remotes `ReplicatedStorage.Crew.Remotes` (Roll, BuySlot, BuyKeys), wired in `Crew.CrewServer` |
| Crate screen | `StarterGui.CrateGui` RECRUITS tab (shared with the weapon crate; [[Weapon Shop and Upgrades]]) |
| Save | profile `crew*` fields ([[Persistence and Saves]]) |
| Demo switch | Workspace attribute `CrewDemo`: that many Rookies per player instead of the roster (a load test; at most 18; nil or 0: the roster; off in the saved place) |

## How it works
**Roster and slots** (B3, `Crew.Config` + `RosterService`).
- 25 characters (8 Common, 8 Rare, 6 Epic, 3 Legendary), one of each per player: a duplicate is a star (1 to 5), past 5 the weapon crate's duplicate cash.
- Five slots: 1 opens once the guided first robbery is over (or skipped, or a profile from before it), 2 at level 5, 3 at level 15, 4 ($15,000) and 5 ($50,000) bought in order (`BuySlot`; no button until B4).
- Slots 1 to 3 come out with you; 4 and 5 stay home (not in the world yet).
- Empty open slots take the best members in no slot (`autofill`), on a recruit, a level up or the end of the guided robbery.
- Player attributes: `CrewKeys`, `CrewSinceEpic`, `CrewSinceLegendary`, `CrewFreeRolls`, `CrewSlots` ("key,key,,,"), `CrewSlotsOpen`.

**The recruit crate.** The weapon crate's prices, odds and pity rules, its own keys (products `RecruitKey1` / `RecruitKey10`, 49 / 399 Robux, ids 0 until created), pity counters and free rolls. Restricted players (`GachaAllowed` false) open free rolls only. The first robbery's reward adds one free recruit roll. Admins: the CRATES page toggle ([[Admin Panel]]).

**A member.** Each member is an `EnemyAI` built by `EnemyRig` from the `Offender` template (until B6), with:
- attributes `Faction = "Crew"`, `CrewOwner = <UserId>` and `EnemyTemplate = "Crew"` (so no gang kill counts for quests or weapon XP);
- `leashRadius` nil;
- the plate named `CrewGUI`, reading "<NAME> · <OWNER>'S CREW" with a green bar;
- `CrewService.sync` spawns the roster's slots 1 to 3 (`RosterService.followers`) and replaces a member whose slot changed.

**Following** runs from `EnemyAI:_thinkPatrol` (after the target search, so a member still spots enemies).
- **Spot.** Rows of three, 4 studs apart, the first row 5 studs behind the owner (`formationSpot`).
- **Moving owner.** It never stops: `paceSpeed` is the owner's speed ±1.5 studs/s per stud of distance from 2 studs, between 4 and the owner's speed + 8. It aims 0.5 s ahead.
- **Still owner.** It stands within 7 studs of its spot (3 once walking) and faces the owner's way.
- **Route.** In sight and under 40 studs: `MoveTo` straight at the spot. Otherwise `_followPath`.
- **Catch-up.** Past 120 studs from the owner, it is put on the ground at its spot.

**Cars.** Owner in a car (a seat whose model has a `DriveSeat`):
- The member sits in a free passenger `Seat` within 40 studs, with the seated clip, and its AI is held (no fights).
- It gets out (a jump) when the owner leaves that car. Its body is set back to server ownership once it is off the seat.
- With no free seat it waits, then catches up.

**Fights.**
- **Players.** Never: `_accepts` refuses players, and `canDamageHumanoid` blocks damage both ways.
- **Gangs.** On sight, both ways.
- **Police.** Only while the owner has 1 star or more (`EnemyAI.crewWanted`). Police still put players first.
- **Heist guards.** Never, either way.
- **Breaking off.** A member breaks off at 80 studs from its owner, and goes back to following instead of searching.

**Down.** Killed (ragdoll as any enemy), it is back at the owner's plot 60 s later (`BACK_AFTER`) and follows again. Nothing is lost.

**Own crew is not a target for you.** These skip crew members: the stomp, finish and takedown picks (`CombatActions`), the finisher mark (`FinisherClient`), the stealth vignette, and `Finishers.request`.

## Cost
Measured 2026-12-06: about 0.25 ms of server time a second per member (18 members: 4.56 ms/s of think time). The heartbeat went from 0.80 to 0.99 ms on average. Table in [[2026-12-06 Crew B2 One Follower]].

## Traps
- A kit-skinned plate ignores its frame colour; see [[Billboard and World GUI Traps]].
- Run the suites from the right context; see [[Unit Test Runner]].

## History
- 2026-12-03: planned ([[Crew Roster Plan]]).
- 2026-12-06: B1 screens on the Claude Design canvas.
- 2026-12-06: B2 one follower, measured ([[2026-12-06 Crew B2 One Follower]]).
- 2026-12-06: B3 roster, slots and the recruit crate ([[70 Batches/2026-12-06 Crew B3 Roster and Recruit Crate|2026-12-06 Crew B3 Roster and Recruit Crate]]).

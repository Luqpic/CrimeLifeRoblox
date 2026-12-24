---
type: reference
tags: [tycoon, plan, design, crew, tycoon-mechanism]
updated: 2026-12-23
sources: ["[[2026-12-22 Tycoon Mechanism Research]] (the developer's picks)", "[[Top 10 Tycoon Study 2026-12]]", "[[Why Outbreak Tycoon Lost Players]]", "[[Compound Floor Plan]]", "CrimeLifeRoblox/tools/tycoon/pacing.py"]
---

# Tycoon Plan

The long-term plan for the CrimeLife tycoon. **Status: approved by the developer on 2026-12-22 ("Approve plan"). Nothing is built.** Lines marked *(picked)* are the developer's own answers; the rest are Claude's calls, approved with the plan.

> **Added the same evening and approved ("Yes, approve"):** [[How It All Connects]] (what each system takes and gives, the goods each room makes, one round step by step, four things in today's game that break the circle) and [[Endgame Plan]] (Crime Spree, boss styles, the weekly city). The main points were picked by the developer; the details are Claude's.

**In one sentence:** crush your first stolen car by hand, hire famous criminals to run the place for you, and rob the city to keep them busy.

## The loop
1. **Work a station by hand** *(picked)*. Cash drops out at once.
2. **Put a crew member on it** *(picked)*. They walk over and work, and the station speeds up. Rarer crew are better at it.
3. **Go out for loot.** A stolen car, a store, the bank. Three to four minutes.
4. **Bring it home.** Loot in a station makes it pay **three times as much** for four minutes. That is when you stay home and spend.
5. **Buy the next thing** *(picked: in the room, one tap)*. Each buy earns more or puts something alive in the room.
6. **Go Bigger** *(picked: 30 to 45 minutes for the first)*. Start the building again with double income and the next floor open.

The city supplies, the base multiplies, so the two halves of a session need each other. That is the 50/50 split *(picked)*. It also keeps the anti-goal of the 2026-11-14 design: never "a dropper tycoon with a city attached". In the pacing model a player who never leaves takes 58 minutes to the first Go Bigger, against 33 for one who goes out.

## Why this should hold players where OBT did not
| OBT | Here |
|---|---|
| First purchase at 3:15 | First cash at 0:15, first buy at 0:45 |
| 80 s of story first | You have control the moment you appear |
| First goal was away from the lab | First three minutes on your own plot; the first trip is a parked car down the road |
| 10 to 18 buys free at once, then nothing | Every buy is a short wait, then a jump: 12 buys in the first 10 minutes |
| Phones bought half as much through the menu | One tap on a ghost in the room |
| First rebirth 4.5 to 10 h away | 33 minutes in the model |
| Best content at level 120 | A Legendary fights beside you at minute 8 |

The minute-by-minute opening is [[First Ten Minutes]]. The numbers are [[Tycoon Economy]]. Who works where is [[Crew Jobs]]. What the builder needs is [[Builder Notes for the Tycoon]].

## Five runs, one compound
Rooms and stages are those of [[Compound Floor Plan]]; only the Bar moves up into the first run, because recruits need somewhere to walk in.

| Run | New rooms | New buys | Time in the model | What is new to do |
|---|---|---|---|---|
| 1 Corner Crew | Reception, Yard, Foundry, Bar, Warehouse, Dispatch | 26 | 0:33 | Cars and small stores feed the Foundry. Buyer orders. |
| 2 Paper Money | Upper floor, Printers, Cash Counting, Tailor, Lounge | 24 | 1:16 | Bank and NewsStation plates feed the Printers. Gang attacks. Player raids, opt in. |
| 3 Armed | Weapon Shop, Armory, Workshop, Range | 25 | 1:53 | Crew train while they work. Bigger attacks. |
| 4 Wheels | Garage bays, Showroom, Chop Shop, Meeting Office, Exec Hall | 27 | 2:27 | Better stolen cars are worth more. Car orders. |
| 5 Kingpin | Penthouse, bunker with Refinery and Vault, roof, towers, walls | 34 | 3:13 | Casino gold feeds the Refinery. Fight pit nights. |
| Total | everything | 136 | about 9:20 | *(picked: about 10 hours)* |

**Go Bigger.** The story: too much heat, so you burn the place for the insurance and come back larger. A short scene with the fire effects the game already has.
- **Resets:** cash, rooms, loot on the shelves.
- **Stays** *(picked)*: crew, their levels, cars, guns, skins. Also the crew index, turfs and rank.
- **Gives:** income x2 for good, the next floor, one free recruit roll.
- **Old rooms come back whole,** one tap a room, in about five minutes. Nobody buys the same shelf twice.

After run 5 each further Go Bigger is a **boss style** *(picked 2026-12-22, evening)*: Driver, Gunman or Businessman, each played differently ([[Endgame Plan]]). This replaces the "Kingpin rank" of the approved text.

## What happens at home
Picked: gang attacks, buyer orders, crew trouble. Rules for all three: never two at once, never in the first ten minutes, never while you are away, never during a purchase.

| Event | From | What you do | Reward | If you lose |
|---|---|---|---|---|
| **Buyer order** | Minute 12 (Order Board) | The phone rings: "40 parts in 4 minutes." Work the station yourself, or move crew to it. | Two to three minutes of income | Nothing |
| **Crew trouble** | Minute 15 | Someone sleeps, two argue, one is hurt after a job. Walk up and sort it out: shout, treat, or settle it in the pit. | That station runs 20% faster for 3 minutes | That one station stops until you come |
| **Gang attack** | End of run 1, small; then every 15 to 20 minutes at home | 20 seconds of warning, a car at the gate, three to eight gang members go for the cash box. You and your guards fight. | Their cash, sometimes a recruit roll | At most a quarter of the **uncollected** cash |
| **Player raid** *(picked: after the first Go Bigger, opt in)* | Run 2 | Switch the gate to OPEN: income +25% and others may raid. Only while you are online, with a cooldown. | The bonus | At most a quarter of the uncollected cash |

Rooms, crew and banked cash can never be lost.

## What each city activity brings home
| Activity (exists today) | Feeds | Notes |
|---|---|---|
| Steal a car (carjack or parked) and drive it home | Foundry; from run 4 the Chop Shop | The short trip that is always open. No cooldown. |
| SlowFoods, Gas2Go | Foundry (scrap), cash | A ripped-out ATM is a big load |
| NewsStation, Bank | Printers (plates), cash | |
| Casino | Refinery (gold), cash | |
| Turfs | $150 a minute as today, and more buyers at the Bar | A reason for the crew who walk with you |
| Dispatch runner (a crew job) | A small load every few minutes | Weaker than going yourself, so going out always wins |

**Full pay at home, half pay for a quick stash** at 200 studs, as the 2026-11-14 design says. A haul brought home also pays **at least two minutes of your income**, so a robbery is worth it in every run ([[Tycoon Economy]]). The loot itself only comes from hauling it home.

## What must change in the current game
1. **Starting cash $500 to $0** for new players. $500 buys the first two items and a crate before the loop has started.
2. **A guided start on the plot.** Today there is none: the SlowFoods guide was scrapped with the quests on 2026-12-07, and a new player gets a how-to-play card and a free recruit crate. SlowFoods becomes the step at minute 8. *(Corrected 2026-12-22, after approval: the plan first said the guide only had to move.)*
3. **The free recruit comes at 1:15 and is always Ryder,** so the scene can be staged. The free random roll a new player has today moves to the Bar Counter at minute 6.
4. **Crew get jobs**: Work, Guard, With you. One at a time *(picked)*. See [[Crew Jobs]].
5. **The recruit crate's price climbs** (from $300, 20% more a roll). At a flat $300 a guaranteed Legendary (100 rolls, $30,000) costs less than a minute of income by minute 20. ~~The weapon crate stays $300.~~ It climbs the same way since 2026-12-24 (developer's pick).
6. **Buying:** a ghost and one tap in the room, plus the BUILD menu *(picked; replaces "BUILD menu only", the no-pads rule stands)*.
7. **The base earns about half** *(picked; replaces "the base earns a trickle, heists are the main income")*.
8. **HUD for the first ten minutes:** cash, the next buy with its price, one arrow. Store, crates, turf cards and the rest appear when they are first useful.
9. **New-player shield:** no damage from other players until the first Go Bigger, unless they shoot first. *(Built narrower, 2026-12-23: until the first robbery comes home or the 16th buy, crews included, both ways.)*
10. **Cars and guns need new prices by run.** Cars have them since 2026-12-23 ([[Tycoon Economy]]); guns do not yet.
11. **A drop-off on every plot** for bags and for cars.
12. **Robberies reopen faster.** *(Found 2026-12-22, evening, after approval: a hole in this plan.)* The five places together allow about 11 robberies an hour for the whole server; six players on this loop want about 51. One trip in three as a robbery and a cooldown of 4 to 10 minutes after the last robber leaves closes it. See [[How It All Connects]].
13. **City cash in seconds of your income,** and nothing takes more than two minutes of it. Same note.

## Build order (scripts), while the builder works
Each phase ends with something playable and measured. No dates.

| Phase | What | Needs from the builder | Done when |
|---|---|---|---|
| T1 The first ten minutes | Hand press, cash, ghost buying, Ryder's entrance, the car trip, loot x3, saving | Foundry, or a graybox of it | Five people who never saw the game each reach the sixth buy without help |
| T2 Run 1 | 26 buys, collector, crew jobs, the first goods, city pay by income, Bar, Dispatch, offline earnings, Go Bigger, BUILD menu | Reception, Yard, Bar, Warehouse, Dispatch | A full run 1 on a phone in 30 to 45 minutes |
| T3 Home life | Buyer orders, crew trouble, gang attack | Gate and yard | Each event seen on PC and phone; none in the first ten minutes |
| T4 Run 2 | Printers, plates, upper floor, player raids, **a small Crime Spree (3 jobs)** | Upper floor | Run 2 in 60 to 90 minutes |
| **Soft launch** | Runs 1 and 2 only, a small group, then small ads for 2 to 4 weeks | | The targets below hold |
| T5 Runs 3 to 5 | Weapons, garage, bunker, roof | The rest | The full compound in 9 to 11 hours |
| T6 After | Boss styles, unlimited sprees, all twelve weeks, index rewards, later families | | Day 7 holds |

**T1 and T2 are built (2026-12-23)**, on the developer's word, in graybox rooms with old HQ props: [[Tycoon]]. The five-person test of T1 is still to do. **Before that, T1 waited for the builder's rooms** (developer, 2026-12-22: "Don't build in the studio yet, remember that I still don't have the buildings yet"), the Foundry first. No graybox in the city meanwhile. **T1's build plan:** `CrimeLifeRoblox/docs/superpowers/plans/2026-12-22-tycoon-t1-first-ten-minutes.md` (10 tasks).

**Soft launch before run 3 is the point of this order.** OBT shipped 40 live versions in 18 days after it was already losing players. Here the first 45 minutes are proven first.

## How we will know
Targets, set above OBT's best week (3 / 5 / 10 / 30 min: 66.5 / 54 / 41 / 18%) and Roblox's median day 1 of 10.3%.

| Measure | Target | If it misses |
|---|---|---|
| Still here at 1 min | 85% | The spawn view and the first prompt |
| at 3 min | 75% | Ryder's entrance, the wait between buys 3 and 6 |
| at 10 min | 50% | The car trip and SlowFoods |
| at 30 min | 25% | Buys 14 to 26, the events |
| Reached the first Go Bigger | 15% of new players | Prices of the last five buys |
| Phones against computers at buy 10 | Within 10 points | The ghost and its button |
| Back the next day | 15% | Offline earnings, the unfinished floor |

Funnel steps to log (server, `LogOnboardingFunnelStepEvent`): first part crushed, press bought, Ryder at work, buy 5, car home, buy 10, SlowFoods banked, buy 15, buy 20, Go Bigger.

## Money (Robux), kept light
Nothing is offered before the first Go Bigger except what already exists. Then: income x2 pass, longer offline earnings, a building skin. Recruit keys exist; the policy check for paid random items stays ([[Economy and Cash]]). Never sell protection from raids: it is free.

## Risks
- **Crew as workers cost performance** if each is a full NPC. They must not be: see the last part of [[Crew Jobs]].
- **Real character names** are in the roster now. The homage rename decided on 2026-12-07 has to land before any public ad.
- **The model is not a player.** `pacing.py` proves the prices agree with each other, not that it is fun. T1 with five strangers is the first real evidence.
- **Late waits.** In runs 4 and 5 the longest gap between buys is 13 to 14 minutes, one failed robbery included. Orders and attacks have to fill it, or those runs need more buys.

## Calls of Claude's, approved with the plan
- The first trip is a parked car (about 90 seconds), not SlowFoods. SlowFoods follows at minute 8. A failed robbery at minute 3 is the worst first memory the game can give.
- The Bar moves from stage 2 into run 1.
- New-player shield until the first Go Bigger.
- "Go Bigger" as the name, and the insurance fire as its story.

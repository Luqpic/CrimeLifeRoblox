---
type: reference
tags: [tycoon, plan, endgame, retention, crime-spree, tycoon-mechanism]
updated: 2026-12-22
sources: ["[[2026-12-22 Tycoon Mechanism Research]] (picker answers, round 3)", "[[Endgame Study 2026-12]]", "CrimeLifeRoblox/tools/tycoon/pacing.py"]
---

# Endgame Plan

What a player does after the last room is bought, and why it stays fun. Part of [[Tycoon Plan]]. Lines marked *(picked)* are the developer's answers of 2026-12-22; the rest are Claude's calls. **Approved by the developer ("Yes, approve").** Nothing is built.

**In one sentence:** the base stops being the goal and becomes your headquarters; the goal is how far you can push one night of crime.

## Four reasons to log in
| Reason | Feeling | How long it lasts |
|---|---|---|
| **Crime Spree** *(picked: the main one)* | "One more job" against "take the money" | Endless: skill, not content |
| **Boss styles** *(picked)* | A different way to play the same city | Six runs, about 10 hours |
| **The city changes every week by itself** | "What is it this week?" | Endless, no update needed |
| **Showing it off** *(picked: trophies, boss look and title, records board)* | "Look what I did" | As long as others are there |

**It starts early, not at hour 10.** Few players will ever own the whole compound. So the spree opens small after the first Go Bigger *(picked)*, at about 33 minutes, and the endgame is the same game with the limits taken off.

## Crime Spree
**At the City Map Wall in Dispatch,** a buy of run 1. Two jobs are offered, each with a rule and a pay. Pick one. Do it, and the board offers two more. The pot grows. After every job: **TAKE THE POT** or **ONE MORE**.

| Job | Pot (in minutes of your income) | Also |
|---|---|---|
| 1 | 1 | |
| 2 | 3 | |
| 3 | 6 | A recruit roll |
| 4 | 10 | |
| 5 | 15 | Spraypaint |
| 6 | 21 | |
| 7 | 28 | A recruit roll, an entrance onto the board |
| 8 | 36 | |
| 10 | 55 | A trophy, the first time |
| Each after | One minute more than the last step | |

- **Paid in minutes of your income,** so it is worth the same in run 2 and at hour 100.
- **If you fail, the pot is gone. Nothing else** *(picked)*. Bags you banked stay banked. Crew, cars and rooms are never touched. Failing means: you go down, you are busted, or the robbery's time runs out.
- **How many jobs:** 3 in run 2, 5 in run 3, 7 in run 4, 10 in run 5, no limit after.
- **Your runner's van takes the loot home** while you go to the next job. The rooms are hot when you get back.
- **A gold bar** from the Refinery saves you once in a spree. Earned only, never sold.
- **Stop and come back:** the spree waits at the board for ten minutes after a job. If you leave the game between jobs, you get the pot. If you leave during a job, it counts as failed. A crash or server shutdown pays the pot of the last finished job.

### Where to stop, by the numbers
If each job is a little harder than the one before, the best place to stop depends on how good you are (from `pacing.py`):

| You win the first job | Best to stop at |
|---|---|
| 7 times in 10 | 4 |
| 8 in 10 | 5 |
| 9 in 10 | 6 |
| Nearly always | 7 or more |

So there is no single right answer, and getting better at the game shows. In the model a player who makes every fourth trip a spree finishes the compound about 5% sooner: worth doing, never the only sensible thing.

### The jobs (all from things already in the city)
Five robberies, plus: bring home a named car, take a gang's turf, empty three street ATMs inside a time limit. **Eight kinds**, so a closed robbery never stops a spree, and a spree opens a closed, empty one for you ([[How It All Connects]]).

### The rules (they add up)
| Rule | What changes | Built on |
|---|---|---|
| Hot start | You begin with one star | Police stars |
| Short clock | The robbery's timer is a third shorter | Location timer |
| Extra guards | Two more | Guard posts |
| On foot | Your car stays home; steal one | Garage, stolen cars |
| One man short | One crew member stays behind | Crew slots |
| Stay down | Downed crew do not get up | Crew back-up rule |
| Riot squad | Armed Police from the first star | Police squads |
| Heavy lifting | Only the big piece counts: the ATM, a gold bar, the jewel | Heavy carry |
| Empty pockets | No kit | Goods |
| Company | A gang waits at the exit for your bag | Gang spawns |

Ten rules and eight jobs, two offered at a time: the same bank feels different every night. A new rule is a small update: one line in a table and its effect.

**With friends:** everyone in the spree gets the pot in minutes of their own income. One of you getting out with the bag is enough. Each friend adds one guard.

**On a phone:** the board is two big cards and two big buttons. The active rules show as small icons under the stars. No rule needs a new button.

## Boss styles
After run 5, every Go Bigger asks: **who are you this time?** *(picked)*

| Style | Pays double | Opens | Your building |
|---|---|---|---|
| **Driver** | Stolen cars and car orders | A second car out at once | Garage lights, tyre marks, a car on the roof |
| **Gunman** | Turfs, gang attacks | A fourth crew member with you | Weapons on the walls, guards at the gate |
| **Businessman** | Buyer orders, Printers | Two orders at once | Glass, plants, a front desk that is always busy |

- **Income stays at the level of run 5.** No more doubling: from here the choice is the reward, not the number.
- **A style run** is the whole compound back in a few minutes (one tap a room), then five goals that can only be done that way. For the Driver: ten cars home in one evening, a spree of five with no gun drawn, and so on. The Go Bigger costs about 90 minutes of income.
- **After the three single styles: the three pairs.** Six runs in all, about 10 hours.
- **Each finished style:** its coat and entrance, a title over your head, 10% more income for good (60% at most, so prices never run away).
- **All six:** the gold gate. After that you can change style whenever you like without resetting.

**Why a choice and not a bigger number:** the game with the best long-term figures in the study (Realm Grinder) starts every reset with a choice of side, and its trophies ask for different ways of playing. Payday 2's reset for a badge was called more grind.

## The city changes every week by itself
The developer does not know yet how often updates will come. So this needs none: a list of twelve weeks, chosen by the date, the same on every server, going round and round.

| Week | This week |
|---|---|
| 1 Casino Week | The Casino pays double and reopens fast |
| 2 Car Week | A stolen car heats the Foundry twice as long |
| 3 Crackdown | One star more on every job, bags pay half as much again |
| 4 Gang War | Turfs are attacked twice as often and pay double |
| 5 Street Cash | ATMs pay five times as much |
| 6 Heavy Week | ATMs, gold bars and the jewel pay double when carried home |
| 7 Crew Week | Crew learn twice as fast and carry twice as much |
| 8 Open Bar | One free recruit roll a day |
| 9 Paper Week | The NewsStation and Bank plates count double |
| 10 Two of Us | Jobs done with a friend pay both of you half as much again |
| 11 Rush Orders | Twice the orders, twice the pay |
| 12 Long Night | Sprees start with a pot of 3 |

Each one makes a different old thing the best thing to do, which is how GTA Online keeps old content alive. **Records reset with the week.** An update from the developer adds a week to the list, a spree rule, or a few crew: small, and it plugs into something people already play.

**Every day:** three special orders on the Order Board, chosen from rooms you own. Ten minutes on a phone finishes them. Missing a day costs nothing: no streaks.

## Showing it off
- **Trophies in the building** *(picked)*: the first time you bring home the jewel, a gold bar, an ATM, the news camera, a turf's flag, a spree of ten, it stands in your lobby. Twelve places, most of them props the game already has. Visitors walk past them.
- **Boss look and title** *(picked)*: the coat, the entrance, the title. Changed at the Tailor.
- **City records board** *(picked)*: longest spree this week, on every server, on a screen already standing in the city. One list for everybody and one for your friends, because a normal player can win only the second.

## Friends now, families later
*(picked: help first, families later)*. At launch: help in the rooms, rob together, spree together ([[How It All Connects]]).
**Families** (a name, a shared weekly goal, a shared place) come when there are people to fill them: servers with four or more players on average, and a quarter of sessions played with a friend. Before that an empty family feels worse than none.

## What it looks like for one player
| | What they do |
|---|---|
| **Hour 2, ten minutes on a phone** | Collects the box, three daily orders, a car home. Done. |
| **Hour 5, an evening** | A run 3 room, a spree of four, fails the fifth. "I should have stopped." |
| **Hour 12, a finished compound** | It is Crackdown week. Picks Driver. A spree of six with a friend, both on the board. |
| **Hour 40** | Two styles left. Tries for a spree of twelve with one gold bar. New players stop at the jewel in the lobby. |
| **Hour 100** | The gold gate. Comes back on the day the week changes, plays two or three sprees, helps a friend start. |

Hour 100 is allowed to be a visit twice a week. The aim is a player who comes back, not one who never stops.

## What is left out on purpose
- **A season pass as the main reason to return.** Jailbreak paused its own in 2026. It stays a possible extra (decision of 2026-11-14).
- **Buying back a failed spree with Robux.** It would turn the best moment into a till.
- **Losing rooms, crew or cars.** Ever.
- **Daily streaks.** Fear works for a month and then costs the player.
- **New floors for the sake of it.** A room that only adds a number is what players of other tycoons complained about.

## When it gets built
| Phase of [[Tycoon Plan]] | Endgame part |
|---|---|
| T2 Run 1 | Goods from Foundry, Bar and Dispatch. City pay in seconds of income. Shorter robbery cooldowns |
| T4 Run 2 | **Crime Spree up to 3 jobs,** four rules. The weekly list, first four weeks |
| Soft launch | The spree is tested here, by players 35 minutes in, long before anybody reaches the end |
| T5 Runs 3 to 5 | Longer sprees, all ten rules, the other goods, trophies, daily orders, records board |
| T6 After | Boss styles, no spree limit, the gold gate, all twelve weeks. Families when the numbers say so |

**The spree is in the soft launch on purpose.** If a three-job spree is not fun at minute 35, a ten-job spree at hour 10 will not save the game, and that is known before runs 3 to 5 are built.

## How we will know
| Measure | Target | If it misses |
|---|---|---|
| Players past the first Go Bigger who try a spree that day | 60% | The board is not seen, or the first job is too hard |
| Sprees started per hour of play after that | 1 | The pot, or the walk between jobs |
| Sprees ended by choice, not by failing | Half to two thirds | Too many failures: drop a rule. Too few: the rules are too soft |
| Back on day 7 | 6% | The weekly list, the daily orders |
| Back on day 30 | 2% | Styles, friends |

Day 7 and day 30 are Claude's first guesses, not figures from a source. Replace them after the soft launch.

## Risks
- **Eight jobs may still feel few.** The rules carry the variety; if they read as punishments, the spree becomes a chore. Test four good rules before making ten.
- **Going down to a bug or lag** and losing a pot of 40 minutes is the worst moment the game can produce. Hence the crash rule above. It needs its own test.
- **Cheaters on the records board.** The server counts jobs, and a spree faster than a car can drive is not listed.
- **The skill numbers are a guess:** "each job 3% harder" is the model's, not measured.
- **Six players a server** is thin for showing off. The board covers all servers for that reason.

Related: [[Endgame Study 2026-12]], [[How It All Connects]], [[Tycoon Plan]], [[Crew]], [[Robbery Heists and Getaway]].

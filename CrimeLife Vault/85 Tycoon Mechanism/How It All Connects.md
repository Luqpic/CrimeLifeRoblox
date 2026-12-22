---
type: reference
tags: [tycoon, plan, design, flow, tycoon-mechanism]
updated: 2026-12-22
sources: ["[[2026-12-22 Tycoon Mechanism Research]] (picker answers, round 3)", "[[Tycoon Plan]]", "[[Endgame Study 2026-12]]", "CrimeLifeRoblox/tools/tycoon/pacing.py", "CityScripts: BankInstance, TurfService, ChallengeService, Arrests, Crew.Config (read 2026-12-22)"]
---

# How It All Connects

The detailed flow of the tycoon: what every system takes, what it gives, and what pulls a player from one thing to the next. Part of [[Tycoon Plan]]. Asked for on 2026-12-22 ("breakdown the plan, and brainstorm a more detailed connection and flow"). Lines marked *(picked)* are the developer's answers; the rest are Claude's calls. **Approved by the developer on 2026-12-22 ("Yes, approve").** Nothing is built.

**The change in one sentence:** loot goes into a room, the room pays cash **and makes something you take on the next job** *(picked)*, so the base makes you a better robber and robbing makes a better base.

## The circle
```mermaid
flowchart LR
  CITY["CITY<br/>cars, stores, bank, turfs"] -- "loot" --> ROOMS["ROOMS<br/>crew work them"]
  ROOMS -- "cash" --> BUY["BUY<br/>rooms, crew, cars, guns"]
  BUY -- "more rooms, better crew" --> ROOMS
  ROOMS -- "goods: plates, fake cash, a round" --> KIT["YOUR KIT"]
  KIT -- "harder jobs" --> CITY
  CITY -- "XP, recruits, trophies" --> YOU["YOU AND YOUR CREW"]
  YOU -- "stronger" --> CITY
```
Before today the arrow from the rooms back to the city was missing. That is why cash would have run out of meaning after the last room.

## One room, one thing
**One haul makes one good.** Loot in a room heats it for four minutes (x3 pay, as approved) and leaves one good on that room's shelf. No timer to watch, nothing to craft.

| Run | Room | Makes | What it does on the next job | Built on |
|---|---|---|---|---|
| 1 | Foundry | **Armour plate** | Takes the next 50 damage before your health | New, in the shared damage step (`ShotResolver`) |
| 1 | Bar | **A round on the house** | The three with you shrug off their first knock-down | Crew downed and back-up rules, healers |
| 1 | Dispatch | **A tip** | One open robbery is marked and pays 25% more this trip | City map pins, location states |
| 2 | Printers | **Fake cash** | One tap when police have lost sight of you: one star gone | `WantedService` stars |
| 2 | Tailor | **A disguise** | The first crime a witness sees this trip does not count | Witness rule in [[Police and Wanted]] |
| 3 | Weapon Shop | **Smoke** | One smoke grenade | The smoke Michael De Santa already throws |
| 4 | Chop Shop | **Car plating** | Your next car takes twice the damage and boosts for longer | `CarHealth`, the nitro bar |
| 5 | Refinery | **Gold bar** | One second chance in a Crime Spree, one per spree | [[Endgame Plan]] |

Rules that keep it light on a phone:
- **It works by itself.** Plate, round, tip, disguise and plating need no button. Fake cash is a tap on the stars. Only smoke has a button, and only when you carry it.
- **Geared up on the way out.** Walking or driving out of the gate fills your kit from the shelves. A small strip shows it for two seconds. No menu.
- **Small amounts.** Two of each on a shelf, four with the Warehouse upgrade. Three kit places in run 1, up to six in run 5. You choose which only if you have more than fits; else it fills itself.
- **Never needed.** Every job can be done with an empty kit. Goods make it safer.
- **Never sold for Robux.** The gold bar above all.

## Who feeds whom
Every line must end in another line. A system that gives nothing the rest needs is a dead end.

| System (exists today unless marked) | Takes | Gives | Goes to |
|---|---|---|---|
| Stolen cars | You, a driver in your crew | Scrap (later car parts), a ride home | Foundry, Chop Shop |
| Robberies | Kit, crew with you, a car | Bag cash, plates, gold, XP, a trophy the first time | Cash, Printers, Refinery, rank, lobby |
| Street ATMs | A minute | Small cash, one star | The next buy when you are just short |
| Turfs | Your three, or a guard | Pay while you hold them, buyers | Bar and Order Board: each turf held brings one more order an hour |
| Crew challenges, feuds | Your three | Cash, XP | Rank, title |
| Police stars | Your crimes | Danger, a longer way home | A reason for fake cash, plating, disguise |
| Rooms (new) | Loot, workers | Cash, one good a haul | Buys, kit |
| Crew at work (new) | Recruit rolls, training | Station speed, trouble to settle | Rooms, home life |
| Crew with you | The same people | Bags, fights, abilities | Robberies, turfs |
| Orders (new) | A room running, for some minutes | Two to three minutes of income, a roll now and then | Cash, crew |
| Gang attack (new) | Guards, you | Their cash, a roll | Cash, crew |
| Recruit crate | Cash | Crew, stars | Rooms, your three |
| Weapon crate, shop | Cash | Guns | Robberies, attacks |
| Cars and garage | Cash | Speed, seats, boot space | Every trip |
| Spraypaint | Kills, levels, spree jobs | Weapon skins | How you look |
| Level and rank | XP | Health, title | Robberies, status |
| Go Bigger (new) | Cash, a full floor | x2 income, a floor, a free roll | Everything again, faster |
| Crime Spree (new) | All of the above | A pot, rolls, a place on the board | [[Endgame Plan]] |

## One round, step by step (about seven minutes, late in run 1)
1. **At home.** The Foundry is cold again. The line on screen says `NEXT: SOUTHSIDE SIGN $99,000`, and you have $60,000.
2. **The pull out.** Ryder: "We're out of metal." The tip on the map: Gas2Go, 25% more, open now. A plate lies on the shelf.
3. **Out of the gate.** The kit fills itself. Your three get in the car.
4. **The job.** The plate takes the first hits. The bag fills. One star.
5. **The way home.** Lose the police (from run 2, or hand them fake cash). Every street you pass has something: a turf that is yours, an ATM, a car worth more than the one you drive.
6. **Through the gate.** The bag banks, the loot drops in the intake, the room glows, x3 starts. A new plate appears on the shelf.
7. **The spending.** Two or three buys in a row. One of them opens a spot. You put someone on it.
8. **The pull to stay.** The phone rings with an order, or someone at the Bar needs sorting out. Four minutes later the Foundry is cold. Back to 1.

**Always two pulls at once:** something you can nearly afford, and something that is about to run out. When one is satisfied the other is still open. That is the "one more buy" the developer named as the thing that kept them playing.

## What each stage leaves open for the next
| When | What you just got | The door it leaves open |
|---|---|---|
| 3 min | The first room runs with Ryder | It is out of metal |
| 11 min | The first robbery paid | The Legendary leaves: "Call me when you can afford me" |
| 18 min | The first plate on the shelf | A job that was too hard now looks possible |
| 25 min | A turf, a full crew of three | An empty upper floor behind plastic, with prices on it |
| 33 min | Go Bigger, x2 | The Dispatch board lights up: **Crime Spree, up to 3 jobs** |
| Run 2 | Fake cash | Five-star robberies are now survivable |
| Run 3 | Smoke, trained crew | Sprees of five; the first name on the city board |
| Run 4 | Plated cars | The Casino run, and gold with nowhere to melt it |
| Run 5 | The Refinery, the whole compound | Second chances, sprees without a limit, three boss styles |

## One new idea at a time
Never two new systems within three minutes, and nothing new during a robbery.

| Time | New idea |
|---|---|
| 0:05 | Scrap is cash |
| 0:48 | One tap buys |
| 1:15 | Crew work for you |
| 3:00 | Cars bring loot, loot makes x3 |
| 6:00 | Recruiting |
| 8:00 | Robbery |
| 12:00 | Orders |
| 15:00 | Crew trouble |
| 18:30 | Goods: the first plate |
| 25:00 | Turfs matter |
| 33:00 | Go Bigger, then Crime Spree |
| Each later run | One money line, one or two goods, one kind of danger |

## Where today's game would break the circle
Found in the code on 2026-12-22. All of them need fixing before phase T2 ships.

**1. Robberies are shut most of the time.** This is a hole in the approved plan. A location stays closed until its timer runs out **and** the cooldown after it (`BankInstance:_seal`), for everyone on the server: Gas2Go 15 minutes, SlowFoods 22, NewsStation 30, Bank 40, Casino 52. Together that is about **11 robberies an hour for six players**. The plan as approved needs about 51.
- **Fix A:** one trip in three is a robbery; the others are cars, orders and turfs. The model still lands on 33 minutes for the first Go Bigger and 9:41 for the whole compound.
- **Fix B:** a location reopens 4 to 10 minutes after the last robber leaves, instead of waiting for the timer. That gives about 29 an hour, against 17 needed.
- **Fix C:** a Crime Spree job opens its location for you when it is closed and empty. The admin panel already does this (`ResetCooldown`).

**2. City money is flat, base money explodes.** A turf pays $150 a minute, a kill drops $20 to $50, a double weapon pays $60 to $1,000. By minute 25 the base makes $700 a **second**.
- **Fix, once for all of them:** the city pays in **seconds of your own income**, never less than today's number. A held turf: 4 seconds of income a minute (all six: 40% more). An ATM: 20 seconds. One shared function, not a new number in each script.

**3. Some things can take a lot of cash.** Being busted costs 5% of all cash per star, up to 25%. A lost crew challenge gives 10% of your cash to the winner. While someone saves for a Go Bigger, that is minutes of work gone, and it breaks the promise that banked cash is safe.
- **Fix:** nothing ever takes more than two minutes of **your** income, and the winner never gets more than two minutes of **theirs**. The second half also stops a rich player from feeding a second account.

**4. One payment may not be over $1,000,000** (`CurrencyService:Add`). Reached in run 4. Raise it with the same function as number 2.

## For friends
*(picked: help first, families later)*
- A friend can **work your press, carry parts, ride along, and rob with you.** Both are paid, each in minutes of **their own** income, so a new player and a veteran can play together and neither ruins the other's game.
- Goods can be handed over: walk up, one tap.
- A visiting friend counts as a worker at the spot they stand on.

Related: [[Tycoon Plan]], [[Endgame Plan]], [[Tycoon Economy]], [[Crew Jobs]], [[Robbery Heists and Getaway]], [[Police and Wanted]].

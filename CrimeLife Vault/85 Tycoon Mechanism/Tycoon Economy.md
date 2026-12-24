---
type: reference
tags: [tycoon, plan, economy, balance, tycoon-mechanism]
updated: 2026-12-22
sources: ["CrimeLifeRoblox/tools/tycoon/pacing.py (run 2026-12-22, all twelve checks pass)", "[[Economy and Cash]]", "[[Top 10 Tycoon Study 2026-12]]"]
---

# Tycoon Economy

Prices, waits and income for the plan in [[Tycoon Plan]]. **From a calculator, not from players.** They show that the prices agree with each other; playtests decide.

## The method
A price is the wait we want, times the income a normal player has at that moment. So the waits are designed and the prices follow. `tools/tycoon/pacing.py` does this for every buy, then plays the result second by second as three kinds of player and fails if a promise breaks. Run it again after any change:

```bash
python3 tools/tycoon/pacing.py
```

## Results (2026-12-22)
| Player | Run 1 done | Run 2 | Run 3 | Run 4 | Full compound |
|---|---|---|---|---|---|
| Steady: half city, half home | 33 min | 1:49 | 3:42 | 6:09 | 9:22 |
| Never leaves home | 58 min | 3:35 | 7:34 | 12:46 | 19:34 |
| Slow, loses half the robberies | 37 min | 2:10 | 4:26 | 7:32 | 11:28 |

Times are play time from the first join, averaged over 20 simulated players. **Going out nearly halves the time**, so the city matters, and staying home still works.

| Run | New buys | Prices | Go Bigger costs | Income at the end | Old rooms back in | Longest gap between buys |
|---|---|---|---|---|---|---|
| 1 | 26 | $250 to $130K | $360K | $888/s | | 7 min |
| 2 | 24 | $280K to $6M | $9.6M | $12.6K/s | 3 min | 6 min |
| 3 | 25 | $7.3M to $83M | $120M | $118K/s | 1 min | 11 min |
| 4 | 27 | $93M to $980M | $1.5B | $1.2M/s | 1 min | 13 min |
| 5 | 34 | $1B to $13B | | $14M/s | 1 min | 14 min |

(One sample player; gaps include the three and a half minutes of a robbery, and a failed one doubles it.)

**Robberies are scarce, so the model was run again (2026-12-22, evening).** The table above gives everybody a robbery on every trip. A server cannot offer that: about 11 an hour today, for six players who want 51.

| Player | Run 1 done | Run 2 | Run 3 | Run 4 | Full compound |
|---|---|---|---|---|---|
| Steady, one trip in three a robbery, the rest stolen cars | 33 min | 1:50 | 3:47 | 6:19 | 9:41 |
| The same, and every fourth trip a Crime Spree | 33 min | 1:50 | 3:39 | 6:01 | 9:12 |

So the plan holds without a robbery every time, because the x3 from any loot is the bigger half. It does need the shorter cooldowns: 17 robberies an hour are wanted, 29 would be possible ([[How It All Connects]]). The spree pot is in [[Endgame Plan]].

## Run 1, buy by buy
The four-minute waits are robberies, not standing still: two or three buys follow each one at once.

| Time | Room | Buy | Price | Income before | Wait |
|---|---|---|---|---|---|
| 0:48 | Foundry | Power Press | $250 | $0/s | 3 s |
| 1:05 | Foundry | Scrap Feeder 1 | $300 | $10/s | 17 s |
| 1:31 | Foundry | Conveyor | $580 | $16/s | 26 s |
| 2:02 | Foundry | Scrap Feeder 2 | $900 | $22/s | 31 s |
| 2:38 | Foundry | Loader's spot | $1,300 | $30/s | 36 s |
| 4:31 | Foundry | Moulder | $2,100 | $35/s | 113 s |
| 5:13 | Foundry | Scrap Feeder 3 | $3,000 | $62/s | 42 s |
| 5:39 | Foundry | Bigger Cash Box | $4,000 | $76/s | 26 s |
| 5:58 | Bar | Bar Counter | $4,700 | $83/s | 19 s |
| 6:33 | Bar | Stools and Regulars | $6,700 | $110/s | 35 s |
| 7:06 | Foundry | Scrap Feeder 4 | $12,000 | $123/s | 33 s |
| 7:46 | Warehouse | Loot Shelves | $14,000 | $143/s | 40 s |
| 11:31 | Foundry | Sorter's spot | $16,000 | $160/s | 225 s |
| 11:34 | Foundry | Scrap Feeder 5 | $22,000 | $196/s | 3 s |
| 11:37 | Reception | Order Board | $25,000 | $222/s | 3 s |
| 12:21 | Bar | Jukebox | $29,000 | $251/s | 44 s |
| 13:10 | Foundry | Scrap Feeder 6 | $33,000 | $271/s | 49 s |
| 13:51 | Warehouse | Forklift | $37,000 | $301/s | 41 s |
| 14:42 | Dispatch | Radio Desk | $43,000 | $334/s | 51 s |
| 18:31 | Dispatch | Runner's Van | $56,000 | $401/s | 229 s |
| 18:34 | Foundry | Hydraulic Press | $65,000 | $441/s | 3 s |
| 19:03 | Bar | Stage and Lights | $77,000 | $568/s | 29 s |
| 19:53 | Warehouse | Second Shelves | $92,000 | $613/s | 50 s |
| 20:43 | Reception | Southside Sign | $99,000 | $662/s | 50 s |
| 21:42 | Dispatch | City Map Wall | $110,000 | $715/s | 59 s |
| 25:31 | Foundry | Double Moulder | $130,000 | $773/s | 229 s |
| 32:31 | 1 Corner Crew | GO BIGGER | $360,000 | $888/s | 420 s |

## Rules behind the numbers
- **By hand:** $50 a part, about $12 a second.
- **Loot in a station:** x3 for 4 minutes. Loot on the shelves waits its turn, so two trips can feed one long evening at home.
- **Workers:** 40% with nobody, 100% with one, +20% each after, times rarity ([[Crew Jobs]]).
- **Go Bigger:** x2 each, so x16 in run 5.
- **Cash box:** holds about 10 minutes of income, more with upgrades. Full means it stops, and the box shows it.
- **A robbery brought home pays at least two minutes of your income,** or today's cash if that is more. Since 2026-12-23 the minutes follow the loot: two for $2,000, 20 s more for each $1,000 past it, less for a handful of notes, and trips from one robbery add up to one bag.
- **Offline** (earning while away was decided on 2026-11-14; the figures are Claude's): half the normal rate with no loot, up to 2 hours, up to 8 with the Vault.
- **Recruit crate:** $300, then 20% more for each roll, for good. In the model that is 24 rolls and about 17 crew by the first Go Bigger, 77 rolls and about 27 crew at the full compound. Free rolls from robberies, orders and the index come on top. **The weapon crate climbs the same way since 2026-12-24,** counted apart.

## Where this meets the city's money
Robberies pay cash today: a register $2,000, a store safe $3,000, a ripped ATM $9,000, a full Bank bag $15,000, a Casino bag $25,000 plus the $15,000 jewel. Base income passes that quickly.
- **At minute 11** the next buy costs $16,000 and SlowFoods pays about $2,500: a sixth of one buy for the scariest thing the player has done yet. That would teach them to stay home.
- **So a haul brought home pays at least two minutes of your income** (about $19,000 at that moment: one good buy), on top of the x3. It holds in every run without touching the robberies' own numbers. The x3 is still the bigger half.
- **Cars** have prices by run since 2026-12-23 (developer: "use your car prices"): the first two $2,500 and $6,000, then one to two minutes of the income at the end of a run each: $55,000 to $100,000 (run 1), $750,000 to $1.5M (run 2), $7M to $14M (run 3). **Guns** follow the runs since 2026-12-24 (developer's picks): the weapon crate climbs like the recruit crate (roll 10 about $1,500, roll 24 $20,000, roll 40 $370,000), upgrades have ten levels ($500 to $1.9M), and price tags go by rarity: Common and Rare run 1, Epic run 2, Legendary run 3. [[70 Batches/2026-12-24 Gun Prices By Run|2026-12-24 Gun Prices By Run]]

## What the model leaves out
Trades (x1.5), working by hand beside a crew member (+50%), buyer orders, turfs, offline earnings, the free roll at 6:00 and the Legendary's visit. All of them make a player faster, so real times should land a little under these. Raise prices after the first playtest, not before.

It also treats the base as one income figure instead of four lines. That is enough for pacing; split it by line when real prices are tuned.

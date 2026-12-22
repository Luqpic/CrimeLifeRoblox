---
type: reference
tags: [tycoon, research, market, tycoon-mechanism, in-progress]
updated: 2026-12-22
sources: ["Roblox public games API (search and games endpoints), read 2026-12-22 about 18:15 local", "YouTube captions, video ids in the note", "https://create.roblox.com/docs/production/discovery", "https://create.roblox.com/docs/production/game-design/onboarding"]
---

# Top 10 Tycoon Study 2026-12

What the biggest tycoons on Roblox do in their first ten minutes. Part of [[Tycoon Mechanism]].

**How it was studied.** Claude cannot play Roblox. The evidence is live API numbers, store descriptions, guides, and the captions of recorded playthroughs. Times are read from the video, and many YouTubers spend Robux, so treat them as the fast side.

## Live numbers (2026-12-22, about 18:15 local)

| Game | Playing | Visits | Server size | Liked | Created | Place id |
|---|---|---|---|---|---|---|
| Steal An Egg | 659,284 | 13.7B | 7 | 91% | 2026-07-25 | 107778070777162 |
| Chop a Tree and Grow an Egg | 169,843 | 81M | 8 | 98% | 2026-11-04 | 86473586185495 |
| Snipe For Animals | 162,869 | 270M | 6 | 96% | 2026-11-14 | 134649509355224 |
| Throw An Egg Into Space | 81,660 | 125M | 5 | 96% | 2026-11-10 | 128516664027669 |
| Steal a Brainrot | 53,214 | 74.9B | 8 | 85% | 2025-05-16 | 109983668079237 |
| Steal an Anime Pack | 50,541 | 58M | 5 | 96% | 2026-08-14 | 133151378618377 |
| Build a Bakery | 38,652 | 54M | 6 | 98% | 2025-12-30 | 113450637321433 |
| Build an Army! | 15,473 | 5.8M | 6 | 98% | 2026-11-17 | 85665362410523 |
| Build Your WaterPark | 14,853 | 6.4M | 5 | 73% | 2026-11-22 | 121405506891190 |
| Roll for Cars | 12,417 | 17.6M | 6 | 99% | 2026-10-09 | 88061837741961 |
| Criminal Simulator | 11,567 | 80M | 16 | 94% | 2026-10-08 | 83048653078891 |
| Barber Empire | 7,708 | 44M | 8 | 77% | 2026-10-31 | 129516203408961 |
| Mini War | 6,213 | 386M | 6 | 96% | 2026-03-05 | 131346454575416 |
| Restaurant Tycoon 3 | 5,408 | 407M | 6 | 95% | 2025-01-16 | 119048529960596 |
| Build an Office! | 4,734 | 8.4M | 4 | 87% | 2026-10-28 | 135971690190844 |
| Chicken Farm | 4,332 | 148M | 6 | 99% | 2026-05-23 | 137233438285284 |
| War Tycoon | 4,171 | 1.16B | 16 | 91% | 2020-01-29 | 4639625707 |
| My Cookie Factory | 3,604 | 28M | 6 | 84% | 2026-07-02 | 118004288206075 |
| Mansion Tycoon | 3,548 | 680M | 8 | 97% | 2023-03-26 | 12912731475 |
| Build a Bank | 3,464 | 6.7M | 6 | 89% | 2026-10-18 | 76827275723724 |
| Military Army Tycoon | 3,451 | 59M | 6 | 97% | 2026-08-13 | 95409544559668 |
| Sell Lemons | 3,451 | 515M | 10 | 94% | 2025-03-17 | 79268393072444 |
| Prison Tycoon (Big Oof Club) | 1,814 | 14.7M | 6 | 97% | 2026-11-03 | 139752339597157 |
| Military Tycoon | 1,396 | 1.02B | 12 | 91% | 2021-07-31 | 7180042682 |
| My Prison | 460 | 186M | 6 | 87% | 2022-07-04 | 10118504428 |
| Criminal Tycoon | 163 | 139M | 15 | 89% | 2023-07-28 | 14218711698 |
| Outbreak Tycoon | 7 | 4.9M | 4 | 82% | 2021-02-06 | 6354227383 |

Nearly every current hit runs 5 to 8 players a server. CrimeLife's six fits. To measure again: `games.roblox.com/v1/games?universeIds=` for counts; universe ids come from the place id.

**The ten studied:** Steal An Egg, Steal a Brainrot, Build a Bakery, Build an Army!, Barber Empire, Restaurant Tycoon 3, War Tycoon, My Cookie Factory, Military Army Tycoon, and the prison pair (the new Prison Tycoon and My Prison). Neighbours: Criminal Simulator (the closest heist competitor), Mini War, Criminal Tycoon. The first two are collect-and-steal games, not classic tycoons; they are in because they lead the genre.

## Opening by opening

### Build an Army! (video `KN0jYLtYeO0`)
First roll in about 10 s, the unit is placed, first fight by about 0:25. Luck upgrade and second roll at 0:45. A free trial of a nuke about 1:15: a taste of late power. Daily reward 1:30. Plot expansion is an early buy. Loop: fight, retreat, spend, go again, with a return measured in seconds. Upgrade tree: cash per kill, damage, luck, roll speed. Offline earnings.

### Barber Empire (video `oUredBZT8rk`)
A customer is already waiting at 0:00. The player does the job by hand and is paid by 0:45. A before-and-after "post" earns followers, which means more customers. Small shop buys with multipliers at 1:30. Skill tree at 3:00. **Two named barbers hired at 4:30 do the job the player did by hand.** "Level complete", all earnings x3 at 5:15. Sweeper hired 6:45. Staff can be rerolled and retrained and have traits. Back room expansion 8:15. Rare and VIP customers pay a lot more.

### My Cookie Factory (video `XY_7V27AJ7M`)
A 10 s story hook (broken factory, secret recipe). First cookie made by hand and sold by 0:45. First worker about 1:00. Automation arrives in stages: worker, restocker, auto-sell. An index of 8 cookies. Each new section repeats the same loop at a much bigger number. Golden rare variants. Rebirth.

### Military Army Tycoon (video `RhGjQXJ8n6w`)
Free first dropper (or $50) at 0:20 plus a **button the player hits by hand for cash**. First troops about 1:30: they line up and salute. More barracks by 3:00. Orders: Attack, Hold, Follow, Retreat. First outpost about 3:30 (+10% income), then the player is pushed back, which is the reason to upgrade. First rebirth costs $250,000. At about 12:45 the base was 55% built.
**What annoyed the player:** paying for carpets, paths, lights and barriers that earn nothing ("Something's got to pay me more money, right?"), hidden money sources, and griefing by other players at 10 to 12 min.

### War Tycoon (videos `mD1RwW5JgIY`, `hCTFbY7aw4Y`)
Floor pads, oil pumps, a cash collector, a starter shield, guide arrows. A test on a new account died 3 times in 24 min. Said of it: "forced to rebirth many many times before you can actually start raiding people" and "very repetitive".

### Restaurant Tycoon 3 (video `DjlpOybiID8`)
A chain of tiny tasks. After each dish the player picks **1 of 3** next unlocks. Hire a chef first, then a server. The best dishes are open in about 20 min. Offline earnings.

### Build a Bakery (videos `_Qe5lij9Bnk`, `k9YANt_E3qw`)
Free crates hold a mixer and an oven. Bake with a stop-in-the-green timing bar: a perfect gives a chance of double pay. First customer served and paid ($73) inside the first 1:30. Buy flour at the market next door: a batch costs about $4 and sells about $30. A new market stall opens at 2:15 and a second oven follows. **At 3:00 a letter arrives: pick 1 of 3 helpers.** The helper serves, later trains up to chef. Recipe index with counted goals (16, 21, 25, 32, 40); reaching 25 opens **a whole new town** at about 10:45. Friction is a bottleneck the player can see (oven too slow, register full: "1K to 4K now so we can store way more money"). Workstations plus a worker automate mixing and baking from about 6:00. A second copy of the same machine costs more each time.

### Old "Prison Tycoon" type (video `qRzGewISbIo`, an older game with the same name)
A worker in a mine makes ore, click to collect, worker upgrades, inmates pay per second, a daily schedule the player edits, inmates visible at all times. Complaint: long lists of walls and doors to buy.

### Prison Tycoon, November 2026 (store page, no playthrough read yet)
Book inmates and take mugshots, cook food so they do not riot, tackle escapers. Rooms: Gym, Library, TV Room, Security Room. Hire guards, clerks, cooks, camera guards. Stars unlock cells, bunks and buildings. Index of rare inmates; liking the game and joining the group gives a legendary inmate. Videos found to read: `IiHHU3fECfc` (Quacks, 2026-11-24), `kfplT8I3Has` (Bax, 2026-11-25), `gBZMETvBM1s`.

### Criminal Simulator (video `oEfL1e2QL84`; the nearest heist game)
Starts in a **hideout**: a van, a computer shop, a sell point. Pick a difficulty, start the night, creep through houses, carry goods to the van, sell at the hideout for a cut, buy tools (lock pick, glass cutter, bat, sleeping gas), go again. Three nights, then the debt is due. Being heard brings the police. Its hideout is only a shop: nothing works while the player is out. **That gap is CrimeLife's opening.**

### Steal An Egg (video `QvJDRoOPJkg`, a tips video, not a first session)
Speed is the main stat, trained on a treadmill even while away. Grab eggs from areas gated by speed, carry them home while others try to hit you, hatch creatures that earn cash. Mutations (gold, rainbow), rifts, a boss every 30 min, a rare top tier ("divine"). Complaint: cheaters and faster players taking an egg at the last moment.

## Study progress

| Read | Not read yet (captions, video id) |
|---|---|
| Build an Army!, Barber Empire, My Cookie Factory, Military Army Tycoon, War Tycoon x2, Restaurant Tycoon 3, Bakery x2, old Prison Tycoon, Criminal Simulator, Egg tips | My Prison `JyBUFqtr6R8`, new Prison Tycoon `IiHHU3fECfc`, Egg first session `7XeKTd9reNI`, Brainrot `a8DXIW43y78`, Mini War `GGT8Pp11ftQ`, Military Army Tycoon 2 `6lLkFQKK1OQ`, Criminal Simulator 2 `qfcUct1pKmU`, talks: `Y93DRfB-Deo`, `CjnIt7MHC6U`, `RIWPfMJyVhQ` |

## What they share
1. **Paid inside the first minute**, by the player's own hands.
2. **Do the job, then hire someone to do it.** Bakery 3:00, Barber 4:30, Cookie 1:00, Army troops 1:30. The hired person is named and visibly works.
3. **The next buy is always close and always raises income** or fixes a bottleneck the player can see. Buys that do neither are what players complain about.
4. **A collection** (index, recipes, rare units) with counted goals that open a new area.
5. **Small choice of three** instead of a long list (Bakery helper, Restaurant dish).
6. **A taste of late power early** (Army nuke).
7. **Offline earnings and a daily delivery** as the reason to come back.
8. **New players are safe.** Griefing at 10 minutes is a complaint in every game that allows it.

## How Roblox decides who gets shown
From Roblox's discovery documentation (read 2026-12-22): the Home "Recommended for You" ranking uses play-through rate, **first play bounce rate** (a negative signal, measured under 60 s and from 61 to 180 s), play days per user (day 1, 2 to 7, 8 to 28) and playtime per user (capped at 60 min a day per game) as its most important signals. Co-play days, qualified sessions, spend days and Robux per user come next. Only players who came from Home count, and the numbers are averages per user, so a small game is not disadvantaged. **The first three minutes are scored directly.**

Roblox's onboarding page (updated 2026-12-18): teach only the essentials, reach the fun quickly, leave players wanting more; low early thresholds and starter items; short, middle and long goals; visuals over text; tips when they are needed.

## Idle game arithmetic
Cost of the next copy = base x growth^owned. AdVenture Capitalist's lemonade stand grows 1.07 a level ([Game Developer, The Math of Idle Games part 1](https://gamedeveloper.com/design/the-math-of-idle-games-part-i)); another design write-up uses 1.15 ([Idle Game Design Principles](https://ericguan.substack.com/p/idle-game-design-principles)). Both read as search summaries, not in full. Cost grows exponentially and income roughly linearly, so every line slows down until a new line or a prestige resets the pace ([part 3](https://gamedeveloper.com/design/the-math-of-idle-games-part-iii)). For CrimeLife this means the floor plan's four money lines are the pacing tool: open the next line when the last one slows.

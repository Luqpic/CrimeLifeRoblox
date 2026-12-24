---
type: batch
tags: [batch, tycoon, weapons, economy]
updated: 2026-12-24
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-24 Gun Prices Follow The Runs.md", "tools/tycoon/abuse.luau"]
---

# 2026-12-24 Gun Prices By Run

## Asked for
"Yep" to "Should gun prices follow the runs like the cars?", with two picks: "Crate climbs too" and "10 levels, by run". [[90 Reference/Original Prompts/Tycoon/2026-12-24 Gun Prices Follow The Runs|The prompt]]

## What changed
A price tag alone would have changed nothing for most players: guns come from the weapon crate (a flat $300), and upgrades had no last level.

| What | Before | Now |
|---|---|---|
| Weapon crate, one roll | $300 always | $300, then 20 % more for each roll paid, for good: roll 10 $1,550, roll 24 $19,870, roll 40 $367,440 |
| Ten rolls | $2,700 | the next ten added up, a tenth off: $7,010 at the start |
| Upgrades | $50 more each level, no end ($41,000 made any gun +200 damage) | ten levels: $500, $1,200, $3,100, $7,800, $20,000, $49,000, $120,000, $310,000, $760,000, $1.9M; +5 damage each, then MAX LEVEL |
| Price tags (players who may not open paid crates) | $200 to $1,300 | Common $1,000 to $2,250, Rare $28,500 to $42,000 (run 1), Epic $450,000 to $570,000 (run 2), Legendary $4.2M to $5.2M (run 3) |

- **One formula for both crates:** `Gacha.Config.rollPrice(paid, count)`; `Crew.Config.recruitPrice` is the same function. Each crate counts its own rolls (`gachaPaidRolls`, `crewPaidRolls`).
- **What does not climb:** a free roll, and a roll that failed and gave its cash back.
- **Old saves:** levels above ten count as ten, in the hand and on the page. Weapon rolls paid before today are not counted.
- **Pages:** prices from 100,000 read short (367.4K, 8.5M, 1.9M) on ROLL, ROLL X10, UPGRADE, BUY and the list.

## Decisions
[[CrimeLife Tycoon Decisions]], 2026-12-24.

## Asset sources
None new.

## Statement check
[[Developer Statements]]: cash behind the coin, never "$"; Edit shows the new prices too (`CrateStreetGui` 7,010, `WeaponStreetGui` 3,100); phones checked at the smallest size; nothing published; only vault skills; no subagents.

## Verified
- **Heist suite in Play:** 792 of 795. `HazardSpec` (22) and `UITransitionsSpec` (7) are clean alone; `SupplyObjectSpec`'s countdown case left 0.05 s of room and failed on any slow frame: it waits 2 s now. **Its rerun in Play is still to do** (another chat had the Mac; Edit cannot run it, nothing moves there).
- **City suite, 631 cases in a server Script in Play:** 630 pass; the miss is the known `Civilians_Test` furniture walk. `ViewmodelGrips_Test` ran out of its 5 s on the loaded Mac and passes alone. Three cases are new in `Gacha_Test`: every tag in its rarity's group, the climb (and that doubles never pay back a roll), the ten levels.
- **The cheater** (`TycoonAbuse`, new step `guns`): a roll one dollar short, forty rolls in one frame with the cash for one, a free roll, a roll that gives nothing: nothing gained.
- **Through the real remotes:** 25 upgrades asked in one frame stop at level 10 for exactly $3,171,600; no upgrade on a gun you do not own; no direct buy while the crates are open; twenty buys in one frame with the cash for one Rare: one gun, $28,500. A level 40 save gives the Glock 72 damage (22 + 50).
- **Seen:** weapon page and crates on PC (UPGRADE by click, 760K then 1.9M; MAX LEVEL) and on the Galaxy A06 (705 x 338), the longest price 858.4M included.

## Not verified
A real save written before today (the level cap was tried by setting the level in Play); a real phone; a country where paid crates are closed (tried by setting `GachaAllowed`).

## Left open
- **Income after the first Go Bigger** is about $1,800 a second until run 2's rooms exist, so Epic tags and upgrade levels 7 to 9 are one to seven minutes each and level 10 is about 18.
- **Pacing model:** `tools/tycoon/pacing.py` does not count money spent on guns.

## Links
[[Weapon Shop and Upgrades]] · [[Economy and Cash]] · [[Tycoon Economy]] · [[Tycoon Plan]] · [[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]]

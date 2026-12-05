---
type: batch
tags: [batch, crew, ui, progression]
updated: 2026-12-06
sources: ["CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Config.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.RosterService.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.CrewService.luau", "CrimeLifeRoblox/CityScripts/StarterGui.CrewGui.CrewController.luau", "[[2026-12-06 Night Crew Until B6]]"]
---

# 2026-12-06 Crew B5 Training and Upgrades

## Asked for
Part B of the 2026-12-05 evening request, phase B5 of [[Crew Roster Plan]]: training and upgrades. The developer, 2026-12-06 night: "Do until B6, I am gonna sleep now" ([[2026-12-06 Night Crew Until B6]]). Picker answers that night:
- **Training:** "Away while training". The member leaves the crew until the timer ends; one at a time.
- **Pace:** "2 min a level". Level n takes n × 120 s; cost $150 / $300 / $600 / $1,200 × the level by rarity; finishing early $60 a minute left; caps Common 20, Rare 25, Epic 30, Legendary 40.

Earlier answers that shape it: "timers plus play" (levels from playing too), rushing by "cash by time left, or a Robux product", 4 rarities.

## What changed
**Data** (`ReplicatedStorage.Crew.Config`, pure):
- **Constants:** `LEVEL_CAP`, `XP_KILL` (10), `XP_SCORE` (40), `TRAIN_SECONDS` (120), `TRAIN_COST`, `TRAIN_MULT` (Rookie 0.5 "Cheap to upgrade", The Boss 1.5 "Expensive to upgrade"), `RUSH_PER_MINUTE` (60), `STAT_PER_LEVEL` (0.03), `STAT_PER_STAR` (0.10).
- **Helpers:** `capOf`, `xpToNext` (50 + 25 × level), `addXp` (fills levels, stops at the cap with xp 0), `trainCost`, `trainSeconds`, `rushCost` (whole minutes, rounded up), `statMult` (1 + 3 % a level past the first + 10 % a star past the first).

**Save** (`Persistence.Schema`): `crewTrainKey` ("" none) and `crewTrainEnds` (`os.time()`). The timer runs while offline; a key not in the roster is dropped on load.

**Server** (`Crew.RosterService`, started from `Crew.CrewServer`):
- **Actions** on the `Manage` remote:
  - `train key`: in the roster, nobody training, under the cap, enough cash. Takes `trainCost`, sets the end time.
  - `rush`: someone training and enough cash for `rushCost` of the time left. Finishes now.
  - Firing a member that's training clears the training.
- **`start()`:**
  - A once-a-second loop finishes due training (level + 1, news), then settles the crew so the member comes back.
  - Kills: `Blaster.Events.Eliminated` with a crew model as the attacker gives that member `XP_KILL`.
  - Robberies: `HeistEvents` "banked" gives `XP_SCORE` to each member in an open city slot (not one away training).
- **`slotMember`** now returns a table (key, order, target, gear, name, hold, `mult`), or nil for no member, a closed slot or a member away training.
- **News:** the player attribute `CrewNews` ("text|n") on every level up.
- **For the menu:** it publishes `CrewTrainKey` and `CrewTrainEnds`.

**World** (`Crew.CrewService`):
- Each member keeps its rig's base health and its weapon's base damage, then `applyStats` sets MaxHealth (keeping the health share) and the Tool's `damage` attribute to base × `mult`.
- A level gained in the field updates the live member in place.
- The model carries `CrewKey`, so a kill can be credited.

**Screen** (`StarterGui.CrewGui`):
- **TRAIN button** in the sheet's action row (`Sheet.Train`, kit `ButtonLime`). The row is re-laid: Gear 96, Train 104, Swap 76, Fire 92 wide. It reads TRAIN $cost, TRAINING m:ss, TRAIN BUSY (another member trains) or MAX LEVEL.
- **The sheet's info line:** LV level/cap · xp/next XP, or · MAX.
- **The card** reads "TRAINING · m:ss" in gold.
- **The prompt** has three modes:
  - rename: as before;
  - train: "TRAIN X?", "Level n to n+1. Takes m:ss, even while you're offline. Away from your crew until then.", TRAIN $cost;
  - rush: "X IS TRAINING", "Level n+1 in m:ss. Finish the training now?", FINISH $cost.
  The name box hides outside rename. Busy or maxed, the server's message explains.
- **News:** a CREW notification on each level up, menu open or not.

## Decisions
Claude's calls, to confirm ([[CrimeLife Tycoon Decisions]]):
- **Training lives in the crew menu.** The city has no base building to train in (`TycoonPreview` is only a preview).
- **XP:** a kill 10, a banked robbery 40 to each member in an open city slot. A kill counts any victim a crew model takes down.
- **Stats:** +3 % health and damage a level past the first, +10 % a star past the first. A Legendary at 40 with 5 stars is × 2.57. B6's traits multiply on top.
- **Trade-offs about cost** are real: Rookie trains at half price, The Boss at 1.5 ×.
- **No cancel.** Firing a member mid-training ends the training and the cash is not refunded.
- **The Robux finish is not wired.** The product can't be created (the scopes), and a purchase that lands after the timer ended needs its own rule (refund the level as a free one, or keep it as a credit).

## Asset sources
No new assets. The TRAIN button is a clone of SWAP, skinned by the existing kit piece `ButtonLime` through a new `KitMap` rule.

## Statement check
- **"Common sense, the whole feature" (2026-12-01).** Covered:
  - a confirm before spending;
  - the price, the time and that it runs offline, in the prompt;
  - the card and the button count down;
  - a refusal says why (busy, maxed, cash);
  - a level up shows a notification wherever you are;
  - firing a trainee clears the timer.

  Missing: the Robux finish (blocked), a cancel (not planned).
- **"Phones and tablets count":** the button sits in the sheet, which has its own Fit scale. Not checked on a phone-sized viewport (the device toggle is the developer's).
- **No dash in player text:** the new strings use "·", ":" and ".".
- **Camera home:** set before saving.

## Verified
**In Play, by clicks and read-back:**
- **Stats:**
  - Vinnie (Rare, 3 stars, level 1): 108 / 108 HP and M1911 damage 9.6 (base 90 and 8, × 1.2).
  - At level 2 he was updated in place: 111 HP and 9.84 damage (× 1.23).
  - Professor at level 2 with 1 star: 93 HP, 8.24.
- **Train:**
  - Professor's TRAIN read $600. The prompt read "TRAIN PROFESSOR?", "Level 1 to 2. Takes 2:00…", TRAIN $600 (screenshot).
  - Confirming took $600 and Professor left the world. His card and button read TRAINING 1:57.
- **Finished on its own:** after 2:00 Professor was level 2 (news "Professor reached level 2."), came back, his card read FOLLOWING YOU, and TRAIN read $1,200.
- **Rush:** Vinnie trained for $600. The prompt read "VINNIE IS TRAINING", "Level 3 in 3:57…", FINISH $240. Confirming took $240, he reached level 3, the prompt closed and the card read FOLLOWING YOU.
- **Refusals** (server messages): "Not in your roster.", "Already training.", "Echo is training. One at a time.", "No one is training.", "Not enough cash." Another member's button read TRAIN BUSY.
- **XP from robberies:** two banked robberies (a temporary Script firing `HeistEvents`) gave Vinnie 80 XP: level 2, 5 / 100.
  - The first robbery also finished the First Score step, which opened slot 1. Echo filled it, then got the same XP. That's correct.
- **XP from a kill:** 2 Offenders spawned near the crew; Echo's kill gave +10 XP.
- **Console:** no errors from the crew, kit or HUD scripts, client or server (only the existing unauthorized sound assets).

**Tests:**
- City suite 467 / 467 (`Crew_Test` 14 cases, one new: levels).
- Heist `RunAll`: 788 / 0.
- The new case fails with Rookie's multiplier at 1 (expected 225, got 450) and with no level cap (expected 20, got 90). Clean: 14 / 14.

**Pushes:** 7 sources pushed by hunks plus `KitMap`, equal on both sides (length and Adler-32). The saved file matches all 8 mirrors.

## Not verified
- A phone-sized viewport and gamepad (A on TRAIN, B out of the prompt).
- The timer across a rejoin (the profile store is offline in Studio).
- A member at its level cap (MAX LEVEL), shown by the unit test only.
- Two players.

## Left open
- **The Robux finish product.** Blocked on the `developer-product:read` / `write` scopes, like the recruit key products. It also needs a rule for a purchase that lands after the timer ends.
- **B6:** looks, trait stats and abilities.

## Links
[[Crew]] · [[Crew Roster Plan]] · [[2026-12-06 Crew B4 Crew Menu]] · [[Persistence and Saves]] · [[2026-12-06 Night Crew Until B6]]

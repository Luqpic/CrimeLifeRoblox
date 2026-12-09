---
type: batch
tags: [batch, crew, robbery, heist]
updated: 2026-12-09
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio]] (prompt and picker answers)", "Studio session 2026-12-09 evening (local file Crimelife city.rbxl): _TempRobProbe at SlowFoods, the heist card checks"]
---

# 2026-12-09 Crew Rob With You Own Duffels

## Asked for
> "When you rob places, I wnat the crew to spread out and help you rob, tehy can also carry duffel bag sizes for you too actually. (for crew that can rob)"

**Picker answers:**
- "Rob + own duffel (Recommended)":
  - members who can rob spread out to the registers, safes and ATMs near you and fill their own bags;
  - the bags bank when you get away;
  - a member who dies drops its bag;
  - fighters guard the entrances.
- "By rarity (Recommended)": Common half of yours, Rare 3/4, Epic the same, Legendary 1.5x.

## What changed
- **Who robs** (`Crew.Config`):
  - `canRob` is false for the two with "can't rob" (Marv / Dozer, Trevor / Titan: trait `noRob`);
  - Penny robs twice as fast (`robSpeed` 2);
  - `BAG_SHARE` by rarity, `bagShare(key)`.
- **`Crew.CrewRobbery`** (new), from `CrewService`'s tick before anything else:
  - **When:** the member's owner takes part in an Active robbery (any `RobbableObject`'s bank). It must be a member on Follow or Passive (Guard and Hold members keep their posts).
  - **Robbers:**
    - pick the nearest open object within 90 studs of the owner that no other member claimed and that fits their bag;
    - run there; Crew EnemyAI waits on `moveLockUntil`, so a robber doesn't fight while it robs;
    - rob it for the prompt's hold time with the player's own clip (Register or ATM);
    - put the cash in their own bag.
  - **The bag:** they wear the players' duffel while it has cash. Nothing left that fits: they follow and fight.
  - **Guards** (those who cannot rob) hold the location's `*AccessBarrier` entrances, 7 studs outside, through `postOf` and `keepPost`.
- **`RobbableObject`:**
  - `live` registry;
  - `IsOpenFor(owner)`;
  - `CrewRob(owner)`: the same gates, robbed state, sound, burst, bounce and `onRobbed` as a player's rob.
- **`Heist.Services.CrewBags`** (new): the crew's cash in server memory only, per owner, member, bank and run id; it counts only in its own live run.
  - Both getaways count it (`LocationServer`, `HeistServer`: `getDuffel` and the payout), so an empty own bag still banks the crew's.
  - The toast reads "Banked 2000 Cash, 2000 of it your crew's."
  - A member that dies or is sent away drops its bag where it stood (the players' `DuffelDrop`: anyone picks it up), and the owner hears of it (`RosterService.news`).
- **Heist card** (`HeistClient`):
  - the bag row's HAUL caption reads "+12.5K CREW" in gold while the crew carry cash, shortened to "+12.5K" when it would reach the amount (measured widths);
  - the row and the getaway widget show for the crew's bags alone;
  - an own bag with no cap yet shows "0", not a FULL "0 / 0".
- **Lines:** a crew "Rob" line (`Callouts`).
- **Tests:** `CrewRobbery_Test`, 3 cases: who robs and bag shares, crew bags against a stand-in bank, a crew rob of a stand-in register.

## Decisions
See [[Robbery Decisions]] (crew robbing). In short:
- Crew rob only `RobbableObject`s: registers, ATMs, storage safes, the Casino's.
- Puzzles, vaults, safes with codes and heavy carries stay yours.

## Asset sources
- Nothing new. The players' rob clips, duffel model and dropped bag are reused.

## Statement check

| Statement | Result |
|---|---|
| Spread out and help you rob | Met: Penny and Vinnie took different objects. |
| Carry duffel bags (for crew that can rob) | Met: own bags by rarity, worn; Marv guarded. |
| No weird overlaps ([[Developer Statements]]) | Met by measure: caption and amount apart in every case. |

## Verified
- **Suites:** city 484 / 484 (3 new); heist `RunAll` 788 / 0 (`RobbableObject` 38, `LocationServer` 22, `Getaway` 15, `DuffelDrop` 3 unchanged and passing).
- **Play at SlowFoods** (Penny, Vinnie, Marv; `TryStart` and `AddParticipant`, owner cap 4,000):
  - **Penny:** walked 2 s to a register, robbed it in 3.5 s (half its hold), 2,000 in her bag (her cap: 0.5 x 4,000). She wore the duffel and came back to the owner.
  - **Vinnie:** robbed the StorageSafe, 3,000.
  - The 3 other registers were left: their bags were full.
  - **Owner's attributes:** CrewBag 5,000, CrewBagAt SlowFoods.
  - **Marv:** stood 1 stud from his entrance post.
  - **Vinnie killed with 3,000:** a DroppedDuffel with Cash 3,000.
  - **Owner 260 studs out:** cash 500 to 2,525 (the crew's 2,000 and 25 from elsewhere in the run); attributes cleared, own bag 0.
- **Heist card:** "+37.5K CREW" ends at x 534, the amount's cash icon starts at 608; "+850 CREW"; back to HAUL when cleared. With only crew cash: "+2K CREW" over "0" in the normal colour.
- **Mirror:** `diff.py`: 0 changed.

## Not verified
- **Not watched by eye:** the walk to the objects, the rob clip and the worn bag (read back only).
- **Not tried at:** the Bank (its ATMs open after the vault), the Casino and the News Station.
- **Not tested:** a full robbery started through the trigger with police arriving.
- **The phone layout** of the card (it is a fixed 300 px card, unchanged).

## Left open
- **Your look:** rob SlowFoods or Gas2Go with a few crew members.
- **Maybe later:** crew carrying heavy loot (gold bars, ripped ATMs); left as yours.

## Links
- [[Crew]]
- [[Robbery Heists and Getaway]]
- [[Robbery Decisions]]

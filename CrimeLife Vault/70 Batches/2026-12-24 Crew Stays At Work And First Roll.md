---
type: batch
tags: [batch, tycoon, crew, onboarding]
updated: 2026-12-24
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-24 Crew Stays At Work And First Roll.md", "tools/tycoon/abuse.luau"]
---

# 2026-12-24 Crew Stays At Work And First Roll

## Asked for
A crew member told to work must stay there; a new player rolls their first crew member instead of being given one; one agent looks for more bugs. Picks: the roll comes right at the start, with the crate's real odds. [[90 Reference/Original Prompts/Tycoon/2026-12-24 Crew Stays At Work And First Roll|The prompt]]

## What changed

### At work means at work
Nobody leaves a post unless the player says COME WITH ME, swaps them or fires them. They left it in five ways:

| When | Why | Now |
|---|---|---|
| Every rejoin (seen live: Twist left the Loader) | the crew loads before the tycoon, so its workers looked free and filled the slots | `RosterService.staff` answers nil until the tycoon's save is there, and nobody is slotted on nil |
| The opening's car trip | the worker was borrowed as passenger | nobody is; whoever walks along comes |
| TRAIN | a trainee counted as free | the job waits for them |
| Go Bigger | all posts gone, so everybody was slotted | `state.was` remembers who had which post; bought again, it is theirs |
| COME WITH ME during a loan | slot 1 belonged to the Legendary, the member vanished | the loan takes the first place nobody has |

Workers also **walk** to their post now, round the machines, where they popped up before.

### The first roll
- A recruit crate with a FREE sign stands before a new player. Goal and card: OPEN YOUR FREE CRATE. Tapping the card opens it too.
- One free roll at the real odds (60 / 28 / 10 / 2). ROLL AGAIN is hidden, DONE goes back to the street.
- A cab drives in and drops the member off; they walk along, then take the Power Press once it is bought. If the player's screen never calls the cab, it comes after 90 s.
- The scrap prompts wait until the crate is open: both answered to E, side by side.
- Given once: firing the first one does not give another.

### The bug hunt: 13 found by reading, all checked in the code and fixed
1. Rejoin, 2. training, 3. the loan, 4. Go Bigger: the table above.
5. Room signs kept their old price after a buy.
6. Walking out of a robbery and dying much later ended the opening and its shield.
7. The crew page lost the member just sent to work.
8. A reviver ran into the wall while you bled out: now a path, and after 5 s they are put beside you.
9. A reviver was still paid for the register they had left.
10. FIRE held while the menu was closed by force fired that member at the next opening.
11. REGROUP and HOLD did not stop a crew that was robbing.
12. A new weapon in the middle of a robbery dropped the member's bag.
13. B on a gamepad during a roll closed the crates and hid the prize; it skips the animation now.

### Found on the phone walk
- **The reveal card:** its lines lay over each other and DONE was 22 px high. New phone layout (`PHONE_REVEAL`): wider card, a line for each trait, DONE 88 x 37 px.
- **The loading screen let taps through** onto the buttons behind it. Its backdrop is `Active` now.

## Decisions
[[CrimeLife Tycoon Decisions]], 2026-12-24 (midday).

## Asset sources
World: the recruit crate and the city's own cab. Nothing new was made or uploaded.

## Statement check
[[Developer Statements]]: "doesn't stay in place when I ask him to work" and "give the player to roll" both met; nobody appears out of nowhere (cab, or walking from where they were); cash behind the coin; phones checked at the smallest size; one agent, as asked; nothing published.

## Verified
- **PC, a new player from the first second:** crate, roll, DONE, cab, the member walks along, buys the press, they walk there in 3.6 s and work.
- **Phone (Galaxy A06, 705 x 338):** card, page, reveal and DONE by tap; the member walks along.
- **The cheater** (`TycoonAbuse`): every older step holds. New: `crew` 11 / 11 (rejoin, training, loan, Go Bigger), `mates` (HOLD, REGROUP, bag kept, picked up from behind a wall in 6.8 to 8.3 s), `abort`.
- **City suite** 630 / 632: the known `Civilians_Test` furniture walk, and `PoliceSpawnPoint_Test`, 9 / 9 alone twice.
- **Heist suite** 791 / 4 on a stuttering Mac (20 fps): `HazardSpec` 22 / 22 and `UITransitionsSpec` 7 / 7 alone, twice; `SupplyObjectSpec` 35 / 36, then 36 / 36.
- All 15 scripts and the cheater compared with the mirror after the last write.

## Not verified
- **Only read, not played:** B on a gamepad during a roll, FIRE held through a forced close, the crew page after a workplace press.
- **The loading screen's own change** went in after the last Play. A test cover with the same setting stopped the tap.
- A real phone; a real save from before today.

## Left open
- The mirror still holds `ServerScriptService.CityMap.FirstScoreService.luau`, but that script is in `ServerStorage.CityQuarantine.QuestsScrapped` and never runs. Its funnel numbers match the opening's, which looked like a bug from the mirror alone. **Check Studio before trusting a mirror file nobody pushed lately.**

## Links
[[Tycoon]] · [[Crew]] · [[First Ten Minutes]] · [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]

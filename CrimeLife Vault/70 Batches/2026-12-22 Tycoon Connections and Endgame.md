---
type: batch
tags: [batch, tycoon, endgame, plan]
updated: 2026-12-22
sources: ["[[2026-12-22 Tycoon Mechanism Research]] (follow-up and round 3)", "CrimeLifeRoblox/tools/tycoon/pacing.py", "CityScripts (read only)"]
---

# 2026-12-22 Tycoon Connections and Endgame

Planning only, while building is on hold. Studio was not touched; nothing to save or publish.

## Asked for
"breakdown the plan, and brainstorm a more detailed conncetion and flow. I also want you tp consider end game players and how can they retain their fun"

## What changed
- New notes in `85 Tycoon Mechanism`: [[How It All Connects]], [[Endgame Plan]], [[Endgame Study 2026-12]].
- [[Tycoon Plan]]: two new points under what must change, boss styles in place of the Kingpin rank, the spree in phase T4. [[Tycoon Economy]]: the model run again with scarce robberies. [[Builder Notes for the Tycoon]]: `Shelf`, `Trophy_1` to `Trophy_12`, `Board`.
- `tools/tycoon/pacing.py`: trips can be a robbery, a car or a spree; robbery supply; the spree pot and the best place to stop. Five new checks.

## Decisions
Eight picker answers and Claude's open calls: [[CrimeLife Tycoon Decisions]], 2026-12-22, "The same evening".

## Found
- **A hole in the approved plan:** the five robbery places together allow about 11 robberies an hour for a whole server, the plan wanted 51. `BankInstance:_seal` runs only when the timer ends, so a place stays shut for timer plus cooldown even if the robbers left early.
- Flat city pay (turf $150 a minute, kill drops, double weapons) is worthless beside base income by minute 25.
- The police fine (up to 25% of cash) and a lost crew challenge (10%) break the promise that banked cash is safe; the challenge would also let a rich account feed a second one.

## Verified
- The rewritten calculator gives exactly the old results for the old settings, and all twelve checks pass.
- Robbery timers and cooldowns, fines, challenge and turf pay were read from the code, not from notes.

## After the report
The developer approved both notes the same evening ("Yes, approve"). Building stays on hold until the buildings are in.

## Not verified
- Nothing was played or built. The spree's difficulty (each job 3% harder) and the day 7 and day 30 targets are guesses.
- GTA Online, Payday 2 and War Tycoon come from search summaries, not from reading the pages or playing.

---
type: batch
tags: [batch, tycoon, research, plan]
updated: 2026-12-22
sources: ["[[2026-12-22 Tycoon Mechanism Research]]", "CrimeLifeRoblox/tools/tycoon/pacing.py"]
---

# 2026-12-22 Tycoon Mechanism Research and Plan

Research and planning only. Studio was not touched; nothing to save or publish.

## Asked for
Study the current top 10 Roblox tycoons, learn why OBT lost its players, and write a long-term plan for how the CrimeLife tycoon starts, sells and grows with the crew, into a vault section called "Tycoon Mechanism". Interview the developer. Build nothing yet. Prompt: [[2026-12-22 Tycoon Mechanism Research]].

## What changed
- New vault section `85 Tycoon Mechanism`: [[Tycoon Mechanism]] (start), [[Tycoon Plan]], [[First Ten Minutes]], [[Crew Jobs]], [[Tycoon Economy]], [[Builder Notes for the Tycoon]], [[Top 10 Tycoon Study 2026-12]], [[Why Outbreak Tycoon Lost Players]].
- `tools/tycoon/pacing.py`: a calculator that sets a price for each of the 136 buys from the wait wanted before it, plays the result as three kinds of player and checks seven promises.
- Decisions, Developer Statements, Compound Floor Plan and the Game Plan's phase 5 point to the new plan.

## Decisions
Twelve picker answers and Claude's open calls: [[CrimeLife Tycoon Decisions]], section 2026-12-22. Two older decisions are replaced: "BUILD menu only" and "heists are the main income".

**Tried and dropped in the numbers:**
- Rebuying every item after a reset took 13 to 43 minutes a run. Old rooms now come back whole, one tap each.
- A recruit crate at a price that climbed 8 % a roll gave 25 of the 45 crew by the first reset. It climbs 20 %.
- An empty worker spot that lowered a station's average made buying one a loss. Spots now only add.
- Robberies at today's cash paid a sixth of the next buy at minute 11. A haul brought home now pays at least two minutes of income.

## Verified
- Live player counts read from Roblox's public games API on 2026-12-22.
- `python3 tools/tycoon/pacing.py`: all seven checks pass (first reset 33 min, full compound 9:22, 12 buys in the first 10 min).
- The trade table covers all 45 characters once; every wikilink in the section resolves.

## Not verified
- **No game was played.** Claude cannot play Roblox; the study rests on captions of recorded playthroughs, guides, store pages and live counts. YouTubers often spend Robux, so their times are on the fast side.
- Steal a Brainrot's captions could not be downloaded, and the Mini War video was about the late game: those two openings are not described.
- The pacing is a model, not players.

## Left open
The developer's approval of the plan and of Claude's calls listed at the end of [[Tycoon Plan]]. Then a build plan for phase T1.

## Links
[[Compound Floor Plan]], [[Crew]], [[Economy and Cash]], [[Tycoon Market Research 2026-11]]

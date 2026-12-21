---
type: batch
tags: [batch, vfx, movement]
updated: 2026-12-21
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-21 Sprint and Roll VFX Replace Trail|2026-12-21 Sprint and Roll VFX Replace Trail]]", "Live Studio work, `Crimelife city .rbxl` (Studio b5b56602), 2026-12-21", "CrimeLifeRoblox/tools/vfx/niagara/effects/SprintWake.py, RollSwirl.py"]
---

# 2026-12-21 Sprint Wake and Roll Swirl VFX

## Asked for

"Give a sprinting VFX, replace the trail. Same as rolling as well. No questions for this prompt, go" (no picker round).

## What changed

- **What "the trail" was:** there is no Trail on the player for sprinting or rolling (searched every script and every character in Play: none appears). What showed was last batch's one-shot dust puff on sprint start (`SprintKick`) and on a roll (`Skid`) in `CameraFXClient`. Both are removed and replaced.
- **Unreal:** two new sheets: `SprintWake` (speed streaks and thin wind arcs streaming back from the heels, a puff of dust at the root) and `RollSwirl` (a wind spiral of thin crescents chasing round the body, a low dust skirt). First takes were too fat (a bowl and a donut); thinned and rebaked. Uploaded: 80199750886067, 119318175747859.
- **`Combat.AnimeFX`:** `AnimeFX.start` now rigs every player's root with `SprintFX` (a wake emitter thrown back from the heels, streaked along its motion, plus dust) and switches it on only while that player's `IsSprinting` is true, they are on the ground, moving at 18+ studs/s and within 160 studs of the camera; one 10 Hz check, no per-frame work. Phones: about half the wakes. A roll (the server's `RollingUntil` stamp) plays `R.Roll` on the body: the swirl spinning, dust, a few streaks.
- **NPC rolls** (`EnemyMoves`) drop the same `Roll` marker, so enemies' rolls match players'.
- The swirl and wake fade in and out like every particle (last batch's rule).

## Follow-up the same day: the puffs back
- Developer: "No, add that puff back." The sprint-start dust kick (`SprintKick`) and the roll's dust skid (`Skid`) are back in `CameraFXClient` exactly as before, alongside the new wake and swirl (no word on removing those). Checked in Play: a sprint start and a roll each play their puff again (2 bursts), the `SprintFX` rig still on the root. [[90 Reference/Original Prompts/Tycoon/2026-12-21 Sprint and Roll Puff Back|prompt]]
- Lesson: "replace the trail" did not mean those puffs. Next time ask what "the trail" is when nothing in the game is called that.

## Decisions

- The wake runs as a continuous emitter (`Rate` 9 a second) on each player, enabled only while sprinting, instead of one-shot bursts: it reads as a stream behind the runner and costs nothing while off.

## Verified

- Tests (fresh Play, Server): AnimeFX 9 / 9, full suite 572 / 575 (the 3 known `ProfileAdoption_Test` cases).
- Play: the `SprintFX` rig is on the character; with `IsSprinting` and 30 studs/s the wake and dust switch on, and off when the sprint stops; a `RollingUntil` stamp adds the swirl, dust and streaks on the body.
- Look from the player's camera: the wake streaming off the heels mid-sprint; the roll's swirl and dust (the first roll capture showed a smeared tan block while the new texture streamed in; the replay drew the swirl).

## Not verified

- A real sprint with the key and a real roll with the roll input (the attributes were set directly), another player's sprint, an NPC roll in a fight, a phone.

## Links

[[Anime VFX Plan]] · [[70 Batches/2026-12-21 Anime VFX Store Mix Bigger Fire Gore Crates Robbery Fades|previous batch]] · [[Batch Log]] · [[Open Items]]

---
type: batch
tags: [batch, crew, ui, robbery, audio]
updated: 2026-12-10
sources: ["developer message 2026-12-10 (bugs after the crew AI pass)", "Studio session 2026-12-10 (local file Crimelife city.rbxl)"]
---

# 2026-12-10 Crew Strip Menus Register Loop Attack Order Alarm

## Asked for
> "Bugs: When i roll a crew, tehy already show at teh top left side. When I rob a register, I am stuck in a loop. When I aim at someone and click t, the crew just walks up and doesn't attack. Hide teh Crew HUD when you are in otehr menus. Please fix all these bugs and any possible bugs. Change: Change the siren song when you rob."

## What changed
- **The strip in menus, and while rolling:** `CrewStripGui` joins UI.Panels' HUD list, so it slides away and fades with the rest of the HUD whenever a menu is open: the crate roll, the crew menu, the Store and every other panel. A just-rolled member no longer appears on it before its reveal. The strip stops placing itself while the HUD is away, so it doesn't fight the slide.
- **The register loop:**
  - **Cause:** a crew member could rob the register its owner was holding. The prompt vanished mid-hold, and a vanished prompt never sends `PromptButtonHoldEnded`, so `InteractionAnimations` kept the rob clip looping and the controls locked.
  - **Fix, crew side:** a member never takes an object within `OWNER_SPARE` (10 studs) of its owner (`CrewRobbery`).
  - **Fix, client side:** a held prompt that is destroyed, unparented or hidden ends the clip and the lock.
- **ATTACK that only walked up:**
  - **Cause:** the order made the target a threat, so `follow` walked the crew to it. `_hostileTo` still refused police while the owner wasn't wanted, so they never fired.
  - **Fix:** an ordered target is fair game for that crew for 20 s (`EnemyAI.ordered`, set by `CrewTactics`). An officer fights back a crew sent at the police (the crew's `AggroUntil`).
  - **What can be ordered:** gangs and police; guards only in your heist; never civilians or another crew. The strip says why when the target can't be ordered ("They can't attack civilians").
- **HOLD left behind:** a hold ends when its owner goes 250 studs off (a drive, a teleport); before, the crew stood at the spot for good.
- **The robbery alarm:** `AlarmLoop` (the heists' alarm speaker sound) is now "ALERT.flac", a burglar-alarm siren. The first pick ("funkehuster.mp3") is barred in `Art/Audio/OV/exclude.json`.

## Verified
- **ATTACK:** in the open, ordering an officer while not wanted: all three members fighting in 1 s, the officer down in 2 s, and the officer fought back.
- **Strip and menus:** with the Store open the strip sat at y -219, faded, not clickable; on close it was back at (16, 10).
- **Register loop:** a stand-in "Rob Register" prompt held, then destroyed on the server: before, `BodyLocked` and the loop stayed; after, `BodyLocked` was nil and no looping clip played.
- **Suites:** city 488 / 488 (new `Crew_Test` case: ATTACK rules and ordered hostility). Heist 786 / 2 (`UITransitions` SlideIn, `CashClaimVFX` burst: run right after the city suite), then 788 / 0.

## Not verified
- A real register robbery in a live session (prompts exist only in a session).
- The new alarm heard by a person.

## Left open
- Ordering your crew at police does not make you wanted; the officer fights back the crew only. Say if it should give a star.

## Links
[[Crew]] · [[HUD and UI Shell]] · [[Robbery Heists and Getaway]] · [[Audio]] · [[2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]

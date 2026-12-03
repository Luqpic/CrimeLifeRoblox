---
type: batch
tags: [batch, lighting, cinematic, interiors, casino, staff, civilians, melee, wanted, hud, arrests, puzzle, busted, animation, tests]
updated: 2026-12-03
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle.md (prompt, 6 + 2 picker answers, the casino desk image)", "Studio session 2026-12-03 (local file Crimelife city.rbxl)", "CityMerge/builds/2026-12-03-interior-lights.luau"]
---

# Cinematic Lights Casino Staff Cuff Puzzle

## Asked for
Six changes and two bugs: civilians scared by a melee weapon held near them; the stars fill like a loading bar; ambient cinematic lights in every interior, kept optimised; staff at the casino counter like the other robberies; one surrender clip (the skill-made one); a more cinematic look. Bugs: a bust during a robbery showed "logged out"; the cuff puzzle could not be understood (a click as the box landed on the line turned it red). Picks: "Pins stop on the line", "Hands up, then back off", "Smooth fill", cinematic "Stronger film grade" + "Soft depth of field" + "Camera feel" (no vignette), interiors "A mood per place", casino staff "here" (the front desk, image). Prompt: [[90 Reference/Original Prompts/Tycoon/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|the original prompt]].

## What changed
**"Logged out" on a bust** (`Heist.Services.Forfeit.removalCause`, `LocationServer`, `HeistServer`): the toast was the robbery's "Your character was removed. Bag lost." (cause "removed"): the bust replaces the character with `LoadCharacterAsync`. A character removed within `Forfeit.BUSTED_WITHIN` 15 s of the player's `BustedAt` is now cause "busted": "Busted. Bag lost." (the Bank's `HeistServer` too). The haul is still forfeited.
**The cuff puzzle, round 3** (`ArrestClient`, `StarterGui.ArrestGui`, `Wanted.Constants.ARREST_PUZZLE_READY` 1, `Arrests`): the line sat at the fastest point of a sine, so a press "on the line" was already past it. Each pin now rises (ease out), stops on the gold line (`HOLDS` 0.6, 0.5, 0.42, 0.35 s for pins 1 to 4), drops (ease in) and rests; it glows gold while it sits there. Glow per cycle: 0.87, 0.77, 0.69, 0.62 s (round 2: about 0.3 to 0.2 s; the first version 0.09 to 0.05 s). The panel says how to play ("When a pin stops on the gold line and glows, PICK it. Set all 4 before time runs out. A miss costs 1 s."); a gold READY sits over the lock for 1 s before the clock runs (the server's windows grew by it: `PUZZLE_SECONDS` = ready + 9 + 2, `MIN_PUZZLE` = ready + 0.8); a click or tap counts on the press (`InputBegan`; `Activated` waited for the release), on PICK or on the lock. The panel grew 22 px (Fit 360 x 432, `DesignHeight` 432).
**Melee scares civilians** (`CivilianService.meleeStep`, `_scaredByMelee`, `PoliceBrain.hasMelee`): 4 times a second, a player holding a melee weapon (a tool with the Blaster's `damage` and `meleeHitEffect`) within `MELEE_SCARE_RANGE` 12 studs and in sight puts calm civilians in duck: hands up with the surrender clip, facing the player, a line ("Whoa, easy with that!"). Held, it is refreshed; put away or out of range, they hold 2.5 s (the gun rule) and hurry off. No witness call unless someone is hit.
**One surrender clip** (`NPCReactionAnimator`, `HeistShared.Config.BankClerkAnimations`, `FleeingManager`, `CivilianService`): every Scared and cower now plays 114053985703924 (the skill-made hands up); the braced desk clip 88601399527319 is gone from code and the place (no Animation, StringValue or attribute holds it).
**Stars like a loading bar** (`WantedHud.slideTo`, `FILL_TIME` 0.45): each star's clip slides to its width in order, rising from the lowest star, draining from the highest; a new tween cancels the last.
**Casino staff** (`CasinoServer`, `CasinoShared.Config.Tags.CasinoCashier`, Edit `CasinoMain.NPCSpawners`): two `NPCSpawner` parts (`NPCTemplate` "CasinoCashier") behind "The Big Casino" front desk, between its two registers, facing the door; `NPCSpawnManager` clones the `BankClerk` template there and `NPCReactionAnimator` gives them the same Idle, Surprised and Scared as every counter's staff.
**Interior lights** (`CityMerge/builds/2026-12-03-interior-lights.luau`, run in Edit): 179 PointLights in 12 `InteriorLights_<Zone>` models, a mood per place: SlowFoods warm diner (255, 196, 140), Gas2Go clean (228, 240, 255), Bank cool marble (236, 242, 255), the vaults cooler (205, 222, 255), News Station bright studio (255, 250, 240), Casino gold and purple alternating (255, 186, 96 / 186, 110, 255) upstairs and in the underground, Warehouse dim amber (255, 170, 90). One light per storey under a roof, on a 28 to 40 stud grid, at min(ceiling - 1.5, floor + 11), range spacing + 4, brightness 0.8 to 1.1, shadows off; each light its own 0.2 stud invisible part (no collide, query or touch) so it streams with its room. Per place: SlowFoods 8, Gas2Go 11, Bank 13, vaults 35, News Station 9, Casino 30 + underground 24, Warehouse 49.
**The film grade and a soft depth of field** (Lighting, Edit): teal shade, warm sun (`ColorShift_Bottom` 0.14, 0.2, 0.25 was 0.196, 0.157, 0.235; `OutdoorAmbient` 0.5, 0.48, 0.49 was 0.549, 0.463, 0.392); `CinematicGrade` contrast 0.22 (0.14), saturation 0.04 (0.10, "calmer colours"), brightness 0.01 (0.02). `Lighting.DepthOfField` on: far 0.1, near 0, focus 80, in-focus radius 150 (sharp to about 230 studs, only the far city softens). The death screen still borrows it and restores these values.
**Camera feel**: already in the game, nothing added: the Bobbing Camera sways on walk, strafe and mouse, and Sprint claims FOV + 15 through `CameraAuthority`.
**Extra: a shapecast error** (`Blaster.Utility.castRays`, `MAX_SHAPECAST_DISTANCE` 1023, was 1024): a 1024 stud shapecast built from floats came out 1024.000122 and threw.
**Tests:** `ForfeitSpec` + 1 (`removalCause`), `Civilians_Test` + 1 (`_scaredByMelee`, `hasMelee`), `WorldSpec` counts the 2 casino spawners (12 in all).

## Decisions
- A bust's removal is "busted" in every robbery's toast, not "removed".
- Cuff pins stop on the line; a 1 s READY before the clock; presses count on the press.
- A melee weapon out within 12 studs scares like a gun from further off (hands up, then away); no call without a hit.
- One surrender clip for every scared NPC.
- Interiors get static, shadowless point lights per storey, a colour per place; built by a rerunnable Edit script.
- Cinematic: teal shade and warm sun, more contrast, calmer colour, a soft far blur; no vignette.

## Asset sources
World: the `BankClerk` rig and its suit for the casino staff, the existing `Lighting.DepthOfField` and `CinematicGrade`, the surrender clip from the civilians batch. Nothing from the Creator Store or Blender.

## Statement check
- "holding a melee weapon around civilians also make them scared": met (Crowbar out at 7 studs: the civilian stopped with 114053985703924 playing; put away, it held, then hurried off 15 studs at speed 19).
- "The stars tween like a loading bar inside of teh stars": met (sampled every 0.1 s: star 1 fills, then 2, then 3 to 14 of 24 px; draining runs from the top).
- "add lights in every interior of a building. Keep it optimised ... nice ambient cinematic lighting": met for the six robbery places (179 lights, no shadows, streamed per light); SlowFoods before and after shows the warm diner. Other buildings (plots, shops without a zone) are not lit: see Left open.
- "Add staff members to the casino just like how other robbery places have their staff at teh counter": met (2 cashiers behind the desk, facing the door, Idle playing; same reaction animator as the other counters).
- "Let's just stick with one surrender animation": met (one id in all four places, none left in the place).
- "Make the game look more cinematic": met in part: the grade measured on the same shot: darkest tones 61 to 56, blue up 2.3, red down 1.4 (the YUV means); the far blur on; camera feel was already there. It is a moderate change; the values above are the knobs.
- "When I got busted, I got a GUi that says my character got logged out": met by code and tests (`removalCause`, LocationServer 22 / 22); not walked in a live robbery bust.
- "please provide instruction in the puzzle so players know how to play it": met (the how-to on the panel, READY, pins that stop and glow); the live puzzle was not opened by me (see Not verified).
- [[Developer Statements]]: no dash punctuation in new lines; reuse world assets (BankClerk rig, existing effects); Edit is the truth (lights, spawners, the puzzle panel and the grade live in Edit).

## Common sense extras
The READY second; clicks and taps count on press, the lock itself clickable; the melee scare refreshes while held and lets go 2.5 s after; casino staff use the same reaction animator so they surrender when the casino is robbed; the light builder is saved and reruns cleanly; the shapecast error fix; WorldSpec and the LocationServer spec kept green.

## Verified
Play (local file): casino cashiers spawned at (-723.6, 2822.7) and (-727.0, 2819.3) facing the door, Idle playing; the melee scare and release; the star slide (from nil and from 0); pin glow per cycle by the client's own `pinTop` code (0.87 to 0.62 s). Edit: 179 lights in 12 models; SlowFoods before and after; the grade before and after measured. City 441 / 441, heist 785 / 0. All 18 changed scripts pushed with a checksum and read back.

## Not verified
The puzzle live: the cuff prompt is a BillboardGui button and the MCP mouse clicks did not reach it, and keyboard input lands 15 to 23 s late against its 10 s window. The "Busted. Bag lost." toast in a live robbery. Casino staff reacting in a live casino robbery. The camera feel by input. Phones, two players. Light cost on a phone (no profile run).

## Left open
Interiors outside the six robbery places (shops, plots) have no lights; say if they should. See [[Open Items]].

## Links
[[World Look and Lighting]] · [[Police and Wanted]] · [[Civilians]] · [[Robbery Heists and Getaway]] · [[HUD and UI Shell]] · [[Weapons and Blaster]] · [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|the busted batch]]

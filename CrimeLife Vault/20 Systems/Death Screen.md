---
type: system
tags: [system, ui, death]
updated: 2026-12-09
sources: ["CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Death-Screen-Leveling-Tween-LevelUp-VFX.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Death-Screen-Stuck-Crowbar-Desync-Lean-Turning-Errors.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Death-Screen-Text-Stuck-Fix-V2.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Death-Screen-You-Died-And-Alignment.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass-2.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass-4.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Nameplate-Scaling-And-Death-Hud-Hide.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Upgrade-Button-Sounds-Recoil-Respawn-Hotbar-PFP-Landing.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Rifle-Enemy-Balance-Death-Camera-Cleanup.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-4-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-4-review.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/progress.md"]
---

# Death Screen

**Skills:** `roblox-ui`, `roblox-characters-animation` (load these for work here)

## What it does
On the local player's death: every other GUI hides, a red "YOU DIED" banner, a random taunting phrase and a respawn countdown fade in together, then a black curtain covers the respawn instant and fades back out. The HUD returns afterwards.

## Where it lives
- `StarterPlayer.StarterPlayerScripts.DeathScreen` (`runDeathSequence`).
- `ReplicatedStorage.GuiTemplates.DeathScreen`: `BlackOverlay`, `TextContainer` (a `CanvasGroup`, ZIndex 2 since 2026-11-18) with `BannerPlate`, `Phrase`, `Countdown`. `DeathScreenGui` is `ZIndexBehavior.Sibling` since 2026-11-18.
- Respawn timer: `ServerScriptService.Ragdoll.Scripts.PlayerRagdoll` ([[Ragdoll]]).
- Camera reset on death: `ReplicatedStorage.Blaster.Scripts.BlasterController`.

## How it works
- Respawn countdown is 5 s (raised from 2 on 2026-09-12, server timer matched).
- `TextContainer.GroupTransparency` tweens 1 -> 0 over `FADE_IN_TIME` 0.5 s (Quad-Out); banner, phrase and countdown fade as one.
- The banner text is pixels in `BannerPlate` (`rbxassetid://131786443590898`, 641x98, Figma group `BannerPlate · Export`, 4x). Children sit at offsets `-71 / +19 / +90` from a shared `0.5` centre.
- `BlackOverlay` is only the respawn curtain (no scrim).
- **Paint order (2026-11-18, developer decision: "renumber and switch to Sibling").** Template: `DeathScreen` z1, `BlackOverlay` z10, `TextContainer` z2 (was 5; `BackgroundTransparency` 1, no `UIStroke`, so it draws nothing itself), and `Phrase`, `Countdown`, `BannerPlate` z2. Measured with `CityMerge/phase2b/paint-order.luau`: before, the Global and Sibling lists differed by 3 swapped pairs, all overlapping (the three children against `TextContainer`); after, Global and Sibling give the same list (0 swapped pairs). The drawn objects paint in the same order before and after: Phrase, Countdown, BannerPlate, BlackOverlay. A literally identical list is impossible under Sibling, because a parent always paints before its children while Global painted `TextContainer` after them; only `TextContainer` moved, and it draws no pixels. Death in Play, 1.0 to 1.5 s after: every part at the same position and size before and after (DeathScreen and BlackOverlay 1100 x 679 at (0, -58), Phrase 1100 x 34, Countdown 300 x 60, BannerPlate 641 x 98).
- On death, `DeathScreen` records every `LayerCollector` in `PlayerGui`, disables all but its own, and restores the recorded values in the guaranteed-cleanup block (normal end, error or timeout).
- The respawn counter is captured synchronously at the instant of death; the wait for respawn is a bounded poll; the text is fully hidden between deaths.

## Extend it
- Any new element in the template takes the same ZIndex as its siblings (2), or Sibling order will put it under or over its neighbours.
- Changing the banner words is a Figma export through the same 4x pipeline, then an `Image` swap.
- The Figma frame also has a `by THUG` line and a respawn pill that the Studio template does not use (left out deliberately on 2026-09-19).

## Watch out
- `DeathScreenGui` uses `IgnoreGuiInset = true`; measure its centre against `viewport.Y / 2 - GuiService:GetGuiInset().Y` (a naive read is 58px high).
- The banner image `rbxassetid://131786443590898` does not load in a Studio session (`IsLoaded` false, `PreloadAsync` Failure, "Authentication required to access Asset"), so a Studio capture shows the phrase and the countdown pill but no banner. That is the asset-fetch class of the other ContentId lines and has nothing to do with `ZIndexBehavior`.
- Template values are the clone's resting state: a scrim set on the template sat over the HUD from spawn (2026-09-18 regression).
- Restore recorded GUI states, never `true`: `BlasterGui`, `ReticleGui`, `BlasterTouchGui`, `AdminLevelGui` are legitimately off at times.
- A fast manual respawn can race the sequence's baseline capture; keep the capture synchronous.

## History
- 2026-12-03 (later): BUSTED over the living, cuffed body ("Released in N"), no busted death. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]
- 2026-12-03: described deaths (`Wanted.DeathCause`), busted, out of the world kills, camera behind the character after respawn. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]
- 2026-12-01: the banner reads YOU DIED (KitMap ribbonTitle; the old art had the words baked in). [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]
- 2026-11-18: `DeathScreenGui` renumbered (`TextContainer` ZIndex 5 to 2) and switched to Sibling: Global and Sibling lists equal, drawn order unchanged. [[2026-11-18 Open Items Pass]]
- 2026-09-19: "YOU DIED", centred as one block (0.00px horizontal spread); fade measured, not rebuilt. Appearance not eyeballed. [[FPS-Death-Screen-You-Died-And-Alignment]]
- 2026-09-18: death hides every other GUI and restores recorded states. [[FPS-Nameplate-Scaling-And-Death-Hud-Hide]]
- 2026-09-18: scrim removed (it dimmed the whole HUD during death). [[FPS-Figma-UI-Bugfix-Pass-4]]
- 2026-09-18: countdown centred; scrim regression on the template fixed. [[FPS-Figma-UI-Bugfix-Pass-2]]
- 2026-09-18: rebuilt to Figma: baked red banner, acid respawn pill. [[FPS-Figma-UI-Bugfix-Pass]]
- 2026-09-12: stuck text, real root cause (respawn race), from a screen recording. [[FPS-Death-Screen-Text-Stuck-Fix-V2]]
- 2026-09-12: countdown 2 -> 5 s. [[FPS-Upgrade-Button-Sounds-Recoil-Respawn-Hotbar-PFP-Landing]]
- 2026-09-11: unconditional cleanup (also the "inventory button behind a black box" bug). [[FPS-Death-Screen-Stuck-Crowbar-Desync-Lean-Turning-Errors]]
- 2026-09-11: camera no longer stuck in first person after dying while equipped. [[FPS-Rifle-Enemy-Balance-Death-Camera-Cleanup]]
- 2026-09-11: first death screen (blur, phrase, black-screen respawn). [[FPS-Death-Screen-Leveling-Tween-LevelUp-VFX]]

## DeathScreenUp (2026-12-01 late night)
`setOtherGuisHidden` sets PlayerGui attribute `DeathScreenUp` from the hiding to the restore: the restore puts back what was on at the death, so code closing something because of a death waits for it (NPC talks do). [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

See [[Batch Log]].

## Death closes the open panel (2026-12-02)
`UI.Panels.closeCurrent()` closes the open panel through its own closer; `UI.Transitions.shown(root)` is a bound GUI's logical state (false from a close, while its fade-out still shows it). `DeathScreen` calls the first and records the second, so nothing closed at death comes back on at respawn. [[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

## Described deaths, the rise and the black (2026-12-03)
The server names every death (`ServerScriptService.Wanted.DeathCause`, started by `WantedRunner`): damage paths call `DeathCause.note(humanoid, kind, who?, line?)` right before their damage (`ShotResolver`: shot, melee, blast, bleed, ram, wreck, carblast; the Casino, Bank and News Station pits and lasers; `Arrests`: busted), and on `Died` a note from the last `FRESH_SECONDS` 1 picks `TEXT[kind]` (banner word, sentence with the killer's name, without one, your own doing); none is GAVE UP (a reset). It publishes the player attributes `DeathTitle`, `DeathLine`, then `DeathAt` (server time). A living character whose root leaves the world dies as FELL ("void": with `RequiresNeck` off a body under `FallenPartsDestroyHeight` kept a live Humanoid and never respawned). `DeathScreen` waits up to `CAUSE_WAIT` 1.5 s for a stamp from this life (`DeathAt` at least the spawn's server time less 2 s; keyed to the spawn because a busy server can stamp later than a second after the client's `Died`), else YOU DIED. The camera rises over the body, the banner fades in at `GUI_DELAY` 0.8 s, then into black; `stopPan` puts the camera behind the character before handing it back. Test: `Arrests_Test`. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## BUSTED without a death (2026-12-03, later)
`DeathScreen` runs the same sequence (rise, banner, countdown, black) when the server sets `BustedAt` (with `BustedLine`) on a living, cuffed player; the countdown reads "Released in N" (`WantedConstants.BUSTED_HOLD` 5 s) and the respawn the black covers is the server's `LoadCharacterAsync`. One sequence at a time (`running`): a death under the BUSTED screen does not start a second. `DeathCause.TEXT` has no busted cause any more. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]

## Cause in the banner, roasts, blur when running, overheads off (2026-12-03, round 4)
`DeathCause.TEXT[kind]` = { banner, banner with the killer ("SHOT BY %s"), your own doing, roasts, own roasts }: `DeathTitle` is the cause in capitals with the killer's name, `DeathLine` one kid-safe roast at random (`_deps.random`). The death tween also takes `DepthOfField.FocusDistance` to 0 (`DEATH_FOCUS_DISTANCE`): the far blur's focus 80 kept a body near the camera sharp after a run; the cleanup restores it. `CinematicBars.hideOverheads("DeathScreen", true)` plus every workspace `BillboardGui` held off (wanted state recorded, re-enables undone, new ones caught) and restored at the end. A talk closed during the screen waits for it (`DialogModule.endTalk`). Live: killed at 38 studs/s: "SHOT BY THE POLICE" / "Bullets 1, you 0.", far 1.0 focus 0 radius 2, 32 of 32 overheads off; all back after respawn. [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]

## Slanted ribbon (2026-12-05)
Picker "Slanted ribbon, cause as title": `GuiTemplates.DeathScreen.TextContainer.Ribbon` (Frame, scale 1.5 x 0.22, height 120 to 200 px, rotated -5, red gradient, white edge lines) slides in from the left; `Content` (screen-wide) holds `Badge` (white circle, red cross, spins in), `Title` (the cause, GothamSSm Heavy Italic, 20 to 72 px, pops) and `Sub` ("BACK ON YOUR FEET IN 5", "RELEASED IN" for a bust); `Phrase` (the roast) sits at 0.75 of the height. A `ColorCorrectionEffect` `DeathGrade` (saturation -0.9, brightness -0.12, contrast 0.12) greys the world with the blur, reset at the end. The old BannerPlate, Countdown pill and Skull are deleted, and `KitMap`'s DeathScreenGui entries with them; no cause yet reads "KNOCKED OUT". [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]

## The cuffed view and the BUSTED screen (2026-12-05 night)
`ArrestClient` hides the HUD while cuffed through `CinematicBars.hideOthers("Cuffed")`; the death screen records a GUI `CinematicBars.heldOff` as on, so after BUSTED the HUD comes back. The cuffed view lets go only once DeathScreenUp clears. [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]

## Never through a wall (2026-12-05 evening)
The pan sweeps a 0.7-stud sphere (`PAN_RADIUS`) from just over the body to where it wants the camera and stops `PAN_CLEAR` 0.3 in front of the first anchored part; bodies, cars and loose props are looked past (`panBlock`, up to 4 skips: an officer 2 studs away had held the BUSTED camera inside the head). In the bank vault the camera stops a stud under the 12.5-stud ceiling. [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]

## Bars carried through from the cuffs (2026-12-09)
The cuffed view's cinematic bars no longer vanish in one frame when BUSTED begins: they carry on and slide out with the cuffed view. `ArrestClient` shrinks the puzzle away (`FitScale`) rather than cutting it. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

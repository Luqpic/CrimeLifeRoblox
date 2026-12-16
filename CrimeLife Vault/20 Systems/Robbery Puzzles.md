---
type: system
tags: [system, robbery, puzzles, ui]
updated: 2026-12-16
sources: ["CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/NewsStation-Hacking-Randomize-Word-Button.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/Puzzle-Prompt-Guard-Cash-Logo-And-GUI-Fades.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/UI-Bug-Fixes-Notification-HUD-Lockpick-Titles.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/Shared-UI-Effects-FOV-Blur-And-Sounds.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/Figma-Slices-Imported-To-Studio.md", "CrimeLifeRoblox/CrimeLife Vault/90 Reference/Original Prompts/RobberySystem/Performance-Optimization-And-Unification.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-2-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-2-review.md", ".superpowers/sdd/2026-11-18-open-items-pass/task-5-report.md", ".superpowers/sdd/2026-11-18-open-items-pass/task-6-report.md"]
---

# Robbery Puzzles

**Skills:** `roblox-ui`, `roblox-security`, `roblox-networking` (load these for work here)

Runs in Crimelife City since 2026-11-16 ([[2026-11-16 Robbery Systems Into City]]); the Robbery place is the frozen reference. In the city the puzzles are the Robbery place's scripts and GUIs unchanged apart from the `UiButtonEffects` edits below. **None of the puzzles has been played by a person in the city**: the first run used no word scramble, lockpick, keypad or hack code, and the Bank's ATMs, registers and safe were not robbed ([[Open Items]]).

## What it does
The obstacles inside each robbery ([[Robbery Heists and Getaway]]): lockpicking locked doors, the NewsStation word-scramble hack, the safe keypad, and the Bank's gauntlet (Terminal 1 -> Terminal 2 -> C4 -> vault). Opening a puzzle panel puts the player in focus mode.

## Where it lives
- Server: `ServerScriptService.Heist.Components.MasterComputer` (NewsStation hack), `ReplicatedStorage.SharedSystems.LockedDoor` (lockpick), Bank components (Terminals, C4, GuardPost, VaultDoor), NewsStation Safe / oil hazard.
- Client: `StarterGui.LockpickGui`, `HackCodeGui`, `WordScrambleGui` (+ `StarterPlayerScripts.WordScrambleClient`), the safe keypad in `HeistClient`, focus mode in `StarterPlayerScripts.UiButtonEffects`.
- Remotes in `ReplicatedStorage.HeistShared.Remotes` via `Net` (one remote per event, e.g. `RandomizeWordRequested` / `Net:OnRandomizeWordRequested`).
- Specs under `ServerScriptService.Heist.Tests` (e.g. `MasterComputerSpec`).

## How it works
- **Word scramble:** 3 sequential anagram rounds from a 24-word pool (words 5-9 letters). "Randomise Word" gives **3 re-rolls per attempt, not per round** (developer's call); a swapped word is marked used so it cannot return in the same attempt. Letter tiles are built natively so any word length fits.
- **Lockpick:** the drawn success arc is rebuilt at the server's exact zone widths and picked by nearest match, so the drawn arc equals the hit test (wrong clicks now play the error cue). Ring sprites are white and tinted at runtime.
- **Guards:** `LockedDoor` and `MasterComputer` ignore a trigger from a player who already has an attempt in flight (server-side, not a client hide).
- **Every lockpick click is re-checked (2026-11-18).** `LockedDoor._onStopRequested` asks `_canStillPick(player)` before judging a click: `canAttempt` must still allow it (the deposit boxes ask "participant and not carrying" every click) and `measure(player)` (optional dep, default the living character's root) must be within `prompt.MaxActivationDistance` plus `REACH_ALLOWANCE` 6 studs of the prompt part, 3D. Otherwise the attempt drops, `LockpickSolved` closes the client's screen and nothing is judged. A death drops the attempt (`Humanoid.Died:Once`, guarded by attempt identity). `LockedDoor:Forget(player)` runs on each door's own `PlayerRemoving`. The click window `maxLatencyCompensation` is opt-in (default 1 s); the deposit boxes use `HeistShared.Config.DepositBoxClickWindow` 0.25.
- **Focus mode:** opening a puzzle panel fades the rest of the HUD out and back (`ReplicatedStorage.UI.Transitions`), with FOV pull and blur from `MenuFovBlur` ([[HUD and UI Shell]], [[Camera Authority]]). In the city `MenuFovBlur` gained `acquire()` from the Robbery copy, `UiButtonEffects` hides the city's `Custom Inventory.cashDisplay` (by `Visible`, not `Enabled`, which `UiTransitionBinder` owns) while a heist modal is open (measured with `LockpickGui`), and `HeistClient` no longer re-enables the Backpack core GUI.
- Puzzle GUIs are Studio-authored (convention: no runtime `Instance.new()` for custom puzzle GUIs); static text baked into Figma slices, live values native.

- **Puzzles register with `UI.Panels` (2026-11-18).** Lockpick (`exitLockpick`), safe keypad (`closeSafeGui`), word scramble (`exitWordScramble`) and hack code (`closeHackCodeGui`) each give `UI.Panels` their own X-path closer ([[HUD and UI Shell]]). Word scramble's server exit only drops the attempt (harmless during the breach hold). The word scramble closer was passed to `Panels.opened` before its local was declared (nil): fixed in Task 6's fix round, so B now closes the scramble (1 server exit) and round 2 plays.

## Extend it
- New puzzle: a component under `Heist.Components`, its remote pair in `Net`, a Studio-authored ScreenGui, a spec pinning its rules (the randomise spec pins "3 total" so it is not silently reverted).
- Guard re-entry on the server.

## Watch out
- Because the reach check lives in the shared `LockedDoor`, it also covers the SlowFoods, Gas2Go and NewsStation doors: a player who walks more than about 16 studs from the prompt with the lockpick open (10 plus 6) loses the attempt at the next click, and the screen closes with no message.
- `RobbableObject` has an opt-in `enforceHold` (the storage safe uses it) and `SupplyObject` and `RobbableObject` an opt-in `checkReach` ([[Robbery Heists and Getaway]]).
- The NewsStation safe paces attempts on the server (`Safe` `enforceHold`, 8 s per player across safes) because a prompt's `HoldDuration` is enforced on the client ([[Camera and Input Traps]]).
- `HackCodeGui.DialogFrame.CloseButton` is the 320x48 "GOT IT" confirm, not an X; it stays on the `rotate` effect.
- Fade code must count its own writes; a suppress flag fails because property-changed callbacks run deferred.
- A disabled ScreenGui never fires `MouseLeave`; effects reset buttons to rest when hidden.
- Breach / completion screens need their own artwork: boxes and buttons are baked into the panel.

## The new puzzles (2026-11-30)
Three server-judged puzzles ([[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]; design: Claude Design canvas "Heist Puzzles" https://claude.ai/artifact/178Qpkjek2JjXKxyx6tkcQ).
- **Where it lives:** `ServerScriptService.Heist.Services.HeistPuzzles` (makes and judges; `PRESETS`; pure helpers `makeWire`, `judgeWire`, `makePattern`, `makeMemory`, `judgePress`, `makeFingerprint`, `judgePicks`, `printsDiffer`; `start(player, preset, host, onSolved, stillValid)`, `isBusy`, `cancel`, `startService`), `Heist.Components.PuzzlePrompt` (a prompt that opens one, for the casino computers), remote `ReplicatedStorage.HeistShared.Remotes.HeistPuzzle`, `StarterGui.HeistPuzzleGui` (frames `WireSplice`, `PatternMemory`, `Fingerprint`, built by `ServerStorage.BuildScripts.BuildHeistPuzzleGui`) with `HeistPuzzleController`. Tests: `ServerStorage.UnitTest.Cases.HeistPuzzles_Test` (6).
- **Wire splice:** colours (red, blue, yellow, green, purple, each also named) in two orders, never straight across; pick a wire then the socket of its colour; a line follows the pointer while one is picked. Bank Terminal 1: 4 wires, 20 s, 3 mistakes. Casino computer 2: 5 wires, 18 s.
- **Pattern memory:** 3 x 3 pads; WATCH plays the pattern (0.45 s lit, 0.1 s gap, after 0.6 s), YOUR TURN repeats it; a wrong pad replays the round. Bank Terminal 2: rounds of 3, 4, 5, 6; casino computer 3: 4, 5, 6; 2 mistakes. The server ignores presses while the pattern plays.
- **Fingerprint match:** the target print and two decoys drawn from 11 tilted oval ridge rings (Frames, UICorner, UIStroke); 8 pieces (90 x 90 views), 4 from the target; pick 4, CHECK. Bank vault door, 30 s, 2 mistakes. Decoys differ by 30 degrees of tilt or 2.5 px of ring spacing.
- **Wiring:** `Terminal` deps.terminalPuzzle (HeistServer: the puzzle, then `Press`); `VaultDoor` deps.fingerprint (a short "Scan Fingerprint" press first; once a robber matches it this robbery the prompts roll the door as before; `Toggle` unchanged); `CasinoServer` computers 2 and 3 are `PuzzlePrompt`s whose solve arms the upload desk (computer 1 keeps the word hack).
- **Rules:** one attempt per player; the server checks every move, the reach (prompt distance + 6), life, the deadline and `stillValid` (the robbery Active, the terminal not yet pressed) every 0.25 s; 20 moves a second at most; a fail closes the screen with a "HACK FAILED" toast. The screens pop and fade, blur the world and hide the HUD through `UiButtonEffects.watchModal`, register with `UI.Panels` as "HeistPuzzle", and close on X or gamepad B.

## Round 2: layered pieces (2026-12-01)
Every puzzle piece is a separate drawn image exported at its full canvas, never trimmed (`tools/guikit/puzzles.py`, `Art/GUIKit/Puzzles`, Kit pieces LockDial2, ZoneArc60/45/32/22, PickHand, DialHub, Shackle, PadlockBody2, GlassTube, ScreenPlain, WireEnd, Socket). Lockpick: `Track` no longer clips; Shackle behind PadlockBody2, the Ring holds LockDial2, the Zone arc (one per server width, centred at 12 o'clock, `ZONE_SPRITE_BASE_DEG` 0), the PickHand needle (turns about the dial centre: only its Rotation moves) and the Hub; progress in a GlassTube; the shackle springs up on a solve. Wire splice: L1..L5 are WireEnd pictures tinted per wire (they slide out 16 px when picked), R1..R5 Socket pictures with a `Name` label in the wire colour. Safe keypad, hack code and word scramble have live titles and button words (the old slices had them baked in). [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## Pattern timing, word hints, titles, wire and lock fixes (2026-12-01 night)
Pattern memory: `WATCH_LEAD_FIRST` 1.2 s, `WATCH_LEAD` 0.8, `WATCH_STEP` 0.7 (0.55 lit, 0.15 gap), `WATCH_STEP_SLOW` 0.95 for the replay after a miss (update carries `slow`), 3 tries (presets). Word scramble: `MasterComputer` CLUES per word, `HINTS_PER_WORD` 2 via remote `WordScrambleHintRequested` (a random hidden letter, never the whole word), payload `clue`, `pattern`, `hintsRemaining` from `wordPayload`; the scramble stays the same across a hint. Titles: `IconFxBinder` places any `TitleIcon` 8 px left of its `Title`'s drawn text. Wire splice: the `Live` rule precedes `L*`. Lockpick: bigger padlock, same dial, capsule meter in a clip (`applyProgress`, `TUBE_INSET` 7). [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## History
- 2026-12-01 (night): pattern timing, word hints, titles, wire and lock fixes. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]
- 2026-11-30: wire splice, pattern memory and fingerprint match at the Bank terminals and vault door and casino computers 2 and 3; every puzzle pops and fades. [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]
- 2026-11-18: puzzles register with `UI.Panels` (word scramble closer fixed); the keypad releases text focus on close; `Zone` and the `PrimaryPart` spec noise fixed in the heist suite (Task 5). [[2026-11-18 Open Items Pass]]
- 2026-11-18: `LockedDoor` re-checks reach, life and `canAttempt` on every lockpick click, drops an attempt on death and on leave (`Forget`), and takes an opt-in `maxLatencyCompensation`; `RobbableObject` and `SupplyObject` gained `enforceHold` and `checkReach`. Spec `DepositBoxesSpec`: a solve finished from 200 studs pays nothing and gives no bar. [[2026-11-18 Open Items Pass]]
- 2026-11-17: `LockedDoor` gained `onSolved`, `objectText`, `canAttempt`, `Open(player)` and one live lockpick attempt per player across all doors (the Bank's 8 deposit boxes use them); `RobbableObject` gained `blockedReason`, `onRobbed`, `Close`, `payWith`; `MasterComputer` gained `onBreached`. [[2026-11-17 Heist Layers]]
- 2026-11-16 (city): puzzles imported with the heists; focus mode dims the city cash display; the NewsStation safe now refuses attempts closer than the prompt's hold. [[2026-11-16 Robbery Systems Into City]]
- 2026-09-19: re-trigger guard on `LockedDoor` and `MasterComputer`; GUI fades; focus mode with FOV/blur and shared button effects; close buttons via `UI.Effects.bindClose`. [[Puzzle-Prompt-Guard-Cash-Logo-And-GUI-Fades]] [[Shared-UI-Effects-FOV-Blur-And-Sounds]] [[Close-Button-Unified-With-FPS]]
- 2026-09-18: lockpick arcs match the hit test; breach panel; safe keypad boxes normalised; puzzles on Figma slices. [[UI-Bug-Fixes-Notification-HUD-Lockpick-Titles]] [[Figma-Slices-Imported-To-Studio]] [[Slice-Transparency-And-Anchor-Fixes]]
- 2026-09-12: "Randomise Word" button, 3 per attempt. [[NewsStation-Hacking-Randomize-Word-Button]]

See [[Batch Log]].

## Closed at death (2026-12-02)
A puzzle open at death closes and stays closed after respawn: `DeathScreen` calls `UI.Panels.closeCurrent()` (the panel's own closer, which also tells the server) before it records which GUIs were on, and records `Enabled and UI.Transitions.shown(gui) ~= false` (a GUI closed a moment ago is still on for its fade-out). Before, the lockpick and the reels came back on at respawn. [[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

## Fingerprint clipping, terminal prompts, a test seam (2026-12-16)
`HeistPuzzleController.clipper`: every fingerprint print (target and pieces) draws inside a CanvasGroup, because a tilted print is not clipped by `ClipsDescendants` ([[UI Layout Traps]]). A pressed Bank terminal's prompt switches off. `HeistPuzzles.peek(player)` (server only) returns a live attempt's state for a test script. Every puzzle panel frees the cursor through `UI.Panels`. [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]

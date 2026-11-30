---
type: batch
tags: [batch, arrow, crates, crouch, npc, transitions, admin, puzzles, edit-view]
updated: 2026-11-30
sources: ["[[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]] (prompt and picker answers)", "Claude Design canvas 'Heist Puzzles': https://claude.ai/artifact/178Qpkjek2JjXKxyx6tkcQ", "studio-mirror/StarterPlayer/StarterPlayerScripts/GuideBeam.lua (OBT's arrow)", "CrimeLifeRoblox/CityScripts/*.luau (the mirrors listed below)", "CityMerge/builds/2026-11-20-admin-panel-gui.luau"]
---

# 2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles

## Asked for
Four bugs (the guide arrow like OBT's, a crates button, crouch that will not stand up after a silent kill, the security guard backing away), three changes (interactive GUI transitions, the GUI layout in the Studio viewport and the admin GUI, melee gang members leaving their post to attack) and new puzzle GUIs, researched then built. Verbatim and the ten picker answers: [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]. Local file, Claude saves.

## What changed
- **Guide arrow** (`StarterPlayerScripts.GuideArrow`, new): OBT's `GuideBeam` (its 2026-11-25 form) in lime #CBF23C: an HDR line from the upper torso straight to the target over a soft glow strip, two-armed neon chevrons flowing 7 studs a second every 4 studs, both ends fading (4 studs in, 10 out), a pulsing ring with its halo flat on the ground at the target (OBT's three textures). The target is the player attribute `GuidePoint`, which `CityMapController` sets to the route's goal; the Phase 1 flat ground strip (`drawTrail`, `Config.ROUTE.TRAIL_AHEAD`) is gone. The map and minimap keep their route line.
- **Crates button:** `Custom Inventory.cratesButton`, a clone of the weapon button at the column's top slot (-459), icon the Creator Store "Open Box" outline (decal 86827134648552, image 93508506483480) tinted lime; `CrateController` opens the crate screen on tap and hides the button for a player whose crates are closed; `HudButtonEffects` gives it the column's hover and bounce. The ADMIN button moved one slot up (-547); `AdminPanelController` places it beside the crates button (x 115) when the column would not fit under the safe top (phones), and now follows the column's scale whenever `HudClusterScale` changes it.
- **Crouch** (`StarterCharacterScripts.Crouching`): the head-room check counts only solid world geometry (`RespectCanCollide`, straight up, looking through every model with a Humanoid, living or dead); a C press under a real ceiling is kept (`wantStand`) and the player stands the moment there is room; C again cancels.
- **Cops keep their distance** (`EnemyAI._thinkAttack`, `Tactics.policeSpacing`): a gun officer (faction Police) nearer than 15 studs steps back while it fires (Tactic `KeepDistance`), closes in beyond 40, holds between.
- **Baton guards chase** (`GuardPost`): a melee guard goes for its target anywhere within the location's `GuardSightRange` (120) of its post instead of walking back to it past 20 studs (it faced the robber, so it looked like backing off); having lost sight it goes where the robber was last seen for 6 s (`MELEE_MEMORY`), then its beat. A gun guard steps back while firing inside 15 studs (`_stepBack`).
- **Melee gang members chase out** (`EnemyAI._extendLeash`, `Tactics.mayChaseOut`): each think that sees the target stretches a melee member's leash by 60 studs for 6 s, unless the target is further out than that; gun members keep their 70-stud circle.
- **Pop and fade on every GUI** (`ReplicatedStorage.UI.Transitions`): a bind given `opts.pop` grows its frame 0.92 -> 1 with a Back overshoot while fading in (0.22 s) and shrinks it back while fading out (0.15 s); `Transitions.pop` for panels built per open (PlayerCard). Bound: the four shops (UiTransitionBinder), the crate screen and the city map (their own pop tweens removed), the admin panel, the player card, the lockpick, word scramble and safe keypad, the three new puzzles; the minimap and the ADMIN button fade. `HudButtonEffects` slides the column and the cash off the left edge and the hotbar down while a panel is up, and back after. Robustness in the shared module: the resting look is re-read at each open and close (it was read once at bind, so state set by a controller later was undone), but only while no fader holds the tree faded or mid-fade (`alphaOf`, `busyUntil`); a finished close puts the hidden tree back at rest; a direct set first cancels the tree's running tweens; children added while hidden keep their own look.
- **Edit matches Play:** the minimap is authored where Play puts it (above the cash, `(0,115,1,-105)`) and centred on Plot3; the map pin `Templates` became a hidden Frame (a Folder does not hide GUI children; they showed cut at the top-left in Edit and Play). Seventeen run-time GUIs now have Edit copies in StarterGui (attribute `EditPreview`): the HUD ones captured in Play (`ServerStorage.BuildScripts.EditPreviewData`, built by `BuildEditPreviews`), the shops, the player card and the three weapon GUIs cloned from their templates, panels switched off. `ServerScriptService.EditPreviewSweep` moves them to `ServerStorage.EditPreviews` at server start and removes any that reach a PlayerGui.
- **Admin GUI layout pass** (`CityMerge/builds/2026-11-20-admin-panel-gui.luau` and the Edit instances): panel 760 x 520 (was 480) so the PLAYERS actions fit without a scrollbar (canvas 336 in a 300 window before); every PLAYERS row ends at the same edge (they ended at 866, 890, 902 and 906 px); the HEISTS cards are a 3-column grid with THE CASINO added (the server knew five heists, the panel showed four); every HEISTS and ME row ends at the page edge; `Config.PANEL_SIZE` 760 x 520.
- **New puzzles** (`Heist.Services.HeistPuzzles`, `Heist.Components.PuzzlePrompt`, `StarterGui.HeistPuzzleGui` + `HeistPuzzleController`, built by `BuildHeistPuzzleGui`; remote `HeistShared.Remotes.HeistPuzzle`): server-authoritative wire splice (match colours; Bank 4 wires 20 s, casino 5 wires 18 s, 3 mistakes), pattern memory (3 x 3 pads, the pattern plays then the player repeats; Bank 4 rounds of 3 to 6, casino 3 rounds of 4 to 6, 2 mistakes) and fingerprint match (pick the 4 of 8 pieces cut from the target print, drawn natively from tilted oval ridge rings, 30 s, 2 mistakes). Placed: Bank Terminal 1 wire splice and Terminal 2 pattern memory (`Terminal` deps.terminalPuzzle; done presses it), the Bank vault door "Scan Fingerprint" before its 10 s roll (`VaultDoor` deps.fingerprint), casino computers 2 wire splice and 3 pattern memory (`PuzzlePrompt`, then the held upload as before). Moves are judged on the server; reach, life, the deadline and the robbery's state end an attempt; a fail closes the screen with a toast.

## Decisions
- The arrow points straight at the route's goal like OBT's (picker "OBT shape, CrimeLife lime"), not along the road; the map line still follows the road.
- ADMIN goes beside CRATES only where the column would not fit (phones); on desktop it is one slot above.
- Police spacing applies to EnemyAI officers (patrols, squads, heist police) and to gun guards' stepping back; posted gun guards still hold their cover points otherwise.
- The puzzle input gate is a 20-moves-a-second budget, not a minimum gap: two honest taps can land in one server frame (seen in play: the second was dropped and the round failed).
- Fingerprints: decoys differ by at least 30 degrees of tilt or 2.5 px of ring spacing, prints are tall ovals (a near-round print looked the same at any tilt).
- Edit copies are previews (moving one does not move Play); HeistHUD (nothing of it shows outside a robbery) and SkinsCardGui (built per open) are not copied.
- `UI.Transitions` is no longer byte-identical with the frozen Robbery place's copy (marked CityMergeDeviation).

## Asset sources
- Arrow textures: reused from OBT (`134101191846719` glow, `90214944465297` ring, `78288535072743` halo).
- Crates icon: Creator Store "Open Box" (decal 86827134648552 by Tollie_Mips, image 93508506483480).
- Puzzle screens and the crates button: Claude Design canvas "Heist Puzzles" first (https://claude.ai/artifact/178Qpkjek2JjXKxyx6tkcQ), built natively in the city's panel look; prints drawn from Frames, no uploaded art.
- Puzzle hosts: the Bank's own terminals and vault door, the casino's own computers 2 and 3. Nothing new placed in the world.

## Statement check
- "Fix the guide beam arrow, just make it like OBT's arrow": OBT's line, chevrons, fades, ring and halo, in lime (picker). Met.
- "Add a new button for crates where I can access immediately": one tap from the HUD column. Met.
- "I cannot uncrouch ... especially when I silent kill a cop": a body, leaves or invisible parts no longer block standing; a press under a real ceiling stands as soon as there is room. Met (the exact spot the developer hit was not reproduced: a takedown in the open stood fine before the fix too).
- "It should be teh cops that back away as tehy have a firearm": cops back away inside 15 studs; baton guards chase. Met.
- "I need teh transition between each GUI to be have like a interactive transition, not just a sudden cut": every panel pops and fades, swaps cross over, the HUD slides. Met for the panels listed; the death screen, notifications and heist widgets already animated.
- "properly adjust teh GUI layout in the studio viewport, the admin GUI also has some problem": Edit now shows the HUD as Play does with nothing overlapping; the admin panel fits, aligns and lists the Casino. Met.
- "For melee criminals, tehy can go off their port for a bit": up to 60 studs past their circle while they see you. Met.
- "Add new puzzle GUIs (You research, then create them), ensure it follows our design GUI rules": three puzzles, designed first, blurred world, one panel at a time, X closes, no overlap or cut measured. Met.
- Standing rules: Edit is the truth (the puzzle GUI and the Edit copies exist in Edit); no overlaps (minimap moved, templates hidden); no GUI cut (admin audit 0); every menu blurs (puzzles through watchModal); reuse the world (puzzle hosts are existing objects); no dash in player text (checked); designed on Claude Design first; vault skills only; no subagents; never published.

## Verified (Play, 1100 x 679)
- Crouch: under a non-solid part above the head C stands up (it stayed down before); under a solid ceiling C keeps you down and you stand 0.3 s after the ceiling goes, without another press. A real takedown in the open (server `Finishers.request`, the cop killed after 1.6 s) let C stand up already before the fix, so the developer's case was a body or non-solid part over the head.
- Cop: at 17 studs holds and fires (Attack, no tactic); walked into, steps back at 12 studs a second (Tactic KeepDistance); from 60 studs closes to 39.5 and holds.
- Bank baton guard (Post 3), provoked with the robber at Post 1 (37 studs): closed to 2.5 studs, 41 studs from its post (it would have backed off at 20).
- Melee gang member (home 70-stud circle): with the robber 20 studs outside it came out to 88 studs from home and attacked; with the robber at 200 it chased to 116, then went back to its edge and searched.
- Arrow: line, chevrons and ring drawn straight to SlowFoods' door (GuidePoint set by the first-score route).
- Crates button: 47 x 47 at the column top, icon loaded; one tap opens the crate screen with the blur. ADMIN at (16, 229) 47 x 47 above it after the scale fix (it had stayed 76 px beside the column).
- Pop and fade (map): Pop 0.92 -> 1.003 -> 1.000 while the title fades in; the column slid to x -53 and the hotbar down; Custom Inventory disabled after the fade; on close all back (crates 16, 284; cash 72, 561; hotbar y 559). After a crate screen and three puzzles in a row the HUD rests at transparency 0 (it came back invisible before the two Transitions fixes). The map's pins and its ROUTE SET fill survive a reopen.
- Puzzles through the real remote: wire splice 5 wires, one wrong then all right, solved once (`onSolved` 1); pattern memory 4 rounds of 3, 4, 5, 6 with taps 30 ms apart, solved; fingerprint one wrong CHECK then right, solved. Screens: blur, HUD hidden, mistakes dots, red clock under 5 s.
- Admin panel: 4 tabs, 0 cut text, 0 elements outside the panel, no unneeded scrollbar; PLAYERS rows all end at 592 (page px), HEISTS and ME rows at 608; Casino card present.
- Edit: the minimap at (115, 354) 220 x 220, 10 px above the cash, clear of the column; the pin templates hidden; 17 Edit copies; in Play 0 copies reach the PlayerGui and no GUI is duplicated.
- Suites: city 421 / 421 (new HeistPuzzles_Test 6, Tactics_Test +2); heist 783 / 0.

## Not verified
- The puzzles inside a real Bank or casino robbery (prompt to puzzle to terminal press, vault scan then roll, computer to upload): the pieces were tested apart; the wiring is by reading.
- The new fingerprint shapes (tall ovals, wider tilt) were not seen after the change; the network dropped (DnsResolve) after the last code change, so fresh images (the admin X, the crates icon) did not load in the last session.
- Phones: the ADMIN-beside-CRATES fallback, the HUD slide and the puzzle screens at 844 x 390; a gamepad on the puzzles (B closes; pads, wires and pieces are buttons, but selection order was not set).
- The exact spot where the developer could not stand up.

## Left open
- The developer's queued request: the full GUI revamp ([[2026-11-30 Full GUI Revamp]]).

## Links
[[Robbery Puzzles]] · [[HUD and UI Shell]] · [[Admin Panel]] · [[Enemies and Spawner]] · [[Police and Wanted]] · [[City Map and Navigation]] · [[Movement and Stamina]] · [[Batch Log]]

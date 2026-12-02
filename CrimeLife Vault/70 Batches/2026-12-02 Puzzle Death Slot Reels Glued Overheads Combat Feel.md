---
type: batch
tags: [batch, puzzles, death-screen, casino, slot-reels, overheads, billboards, camera, weapons, spread, tracers, impacts, audio, enemies, npc-ai, finishers, tests]
updated: 2026-12-02
sources: ["[[2026-12-02 Puzzle Death Slot Reels Fixed Overheads Combat Feedback]] (prompt, the pasted Gemini brief, three picker rounds)", "Studio session 2026-12-02 evening (local file Crimelife city.rbxl)", "Claude Design board Casino Slot Reels https://claude.ai/artifact/1hSZNXnpHyvyn2d1aLo6n1"]
---

# Puzzle Death, Slot Reels, Glued Overheads, Combat Feel

## Asked for
Bugs: puzzle frames still on screen after dying; the casino slot machine UI with icons and numbers instead of words, rolling like a real reel instead of jumping; NPC overheads and enemy health bars that do not change size with distance. Then the combat feedback, with a brief the developer got from Gemini as the reference (audit first; camera states, raycasts, recoil, spread, tracers, impacts, upper-body aim, strafing, crouch, weapon audio, enemy hit reactions, spacing, finisher reward).
Picks (three rounds): all four missing combat pieces (camera and sightline, gun feel, legs follow movement, enemy spacing + finisher reward), "Just dont remove the player accessories" (follow-up: see-through, not hidden); strafe clips with the animate-roblox-characters skill, 3 clips sped up to run, GIFs first; slot icons as Google Flow prompts with stand-ins; overheads seen scaling in Studio Play, then (third round, after the measurement) "Glued to the NPC"; save the local file after each part. Mid-batch: "currently blender is being used", so the strafe clips wait.

## What changed
**Audit (the brief's step 1).** Already built and kept (and, found after the picker round, the directional strafe clips, see 7): the shoulder camera (RMB zoom FOV 50, Z swap, V first person), head-to-crosshair shots that stop at walls (`thirdPersonAim`), `CameraRecoiler`, `AimPitch` upper body seen by all, crouch on C / Ctrl, hit flinch, stagger, knockdown, FINISH THEM with three finishers, reload sounds (MagOut, MagIn, Charger on every gun), gunshot variations. Not taken: Q / E for the swap (Q rolls, E interacts and finishes), F for the finisher (F blocks), a tap-RMB scope view (no scoped gun; V is first person). `Blaster.Constants` stays the one tuning table.

**1. Puzzle frames after death** (`UI.Panels`, `UI.Transitions`, `StarterPlayerScripts.DeathScreen`, `CasinoClient`, `Heist.Components.CasinoJackpot`). Reproduced: lockpick and jackpot reels opened, player killed; both hidden during the death screen and `Enabled = true` again at respawn (t+9 s). Root cause, from an `Enabled` change log: `DeathScreen` records every ScreenGui's `Enabled` at death and restores it at respawn; a puzzle closing at that moment is switched back on by `Transitions` for its 0.15 s fade-out, and the close path yields, so `DeathScreen` recorded "on". Fix: `Panels.closeCurrent()` (the open panel closes through its own closer, which also tells the server), called by `DeathScreen` before it records; `Transitions.shown(root)` (the logical state, false from the moment of a close) and `DeathScreen` records `Enabled and shown ~= false`. The jackpot reels are now a `UI.Panels` panel and a `UiButtonEffects` modal; the server ends a jackpot attempt on death (`Humanoid.Died`, outcome "dead"). After: lockpick, reels and wire splice all off at t+0.3 s and after respawn (t+9, t+11).

**2. Slot reels** (`CasinoClient` jackpot section rebuilt, `UI.KitMap.CasinoJackpot`, `UiButtonEffects`). Designed first on the Claude Design board (rolling, two locked, miss, jackpot). A kit panel (Panel, Well, tinted SlotWhite reels, RoundNavy / Lime / Red numbered badges, PillNavy prize with the cash icon, ButtonGold STOP, Close), Fredoka; each reel is one strip of pictures (7 drawn stand-ins in `tools/guikit/slots/symbols.py`, the 7 as a red number) that scrolls on the server's own formula (`p = ((t - t0) / period + phase) % 1`), symbols falling downward, about 420 px/s; a hit settles onto the 7 with a Back-out overshoot (strip offset 0 measured), green rim and lime badge, the next reel turns gold; a miss settles on the nearest symbol, red and shaking; the jackpot glows gold with sparks and a coin burst; SPACE / E / A or the STOP button, B or X closes; fits phones (`Fit` holder scale 0.55 to 1.15, the pop stays on the panel). The server's judging is unchanged (`CasinoJackpot` REEL_SYMBOLS and timing).

**3. Overheads glued to the NPC** (`StarterPlayerScripts.OverheadFixedSize`, `UI.Kit`, `FinisherClient`). Measured first: every overhead already read a constant 170 x 40 px (EnemyGUI) / 170 x 34 (quest givers) at any distance; no built-in Roblox name or bar on live NPCs except three Props rigs, the casino Being_Built rig and the SlowFoods Manager template. The developer then picked "Glued to the NPC". Stud sizing alone failed: the kit's pixel padding ate the text (11 x 4 px of text in a 99 px plate at 16 studs). Now an overhead on any character (NPCs and players; FINISH THEM by attribute `OverheadGlued`) keeps its pixel design and each root element carries a `Glue` UIScale set every frame to how big a stud looks over 34 px, its place scaled about the plate's centre; Kit treats `Glue` as transient, so rims scale too; capped at 1.6x (closer than about 9 studs) and drawn to 60 studs; the dazed stars stay native studs (`OverheadStuds`). Talk bubbles, police callouts and place badges keep pixels. After: plate 236 / 120 / 60 px wide at 10 / 20 / 40 studs, name text 47 x 16 / 24 x 9 / 13 x 5, bar and rims with it. The FINISH THEM pill's pop and hover moved onto its label so the holder can take the glue.

**4. Camera and sightline** (`ShoulderCamera`, `CameraAuthority`, `BlasterController`, `Animate2`, `Movement.Constants`). The shoulder view claims FOV 72 (new lowest source "Shoulder"); the aim tween to 50 is unchanged. Head accessories (welded to the Head, or Hat / Hair / Face) fade to `LocalTransparencyModifier` 0.7 while aiming or looking up past 25 degrees (fully at 40), written only while the shoulder view runs and never while gliding into first person, given back only where its own write stands. Aiming sets the local attribute `AimSlow`: Animate2 caps the walk at `AIM_WALK_SHARE` 0.65 and drops the sprint; first-person aim now also reports to `AimPitch` so the server knows the aim. Measured: hip FOV 72, aim FOV 50, walk 20 to 13, hair / antlers / mask 0.70 and the body accessories 0.00, all back to 0 after.

**5. Gun feel.** Spread by stance: `Blaster.Utility.stanceSpread` (new, pure; numbers `SPREAD_*` in `Blaster.Constants`: aim 0.6, crouch 0.72, moving up to 1.5 at 20 studs/s, sprint 1.8, air 2.2, floor 0.35), used by `BlasterController` when it fires and by `ShotResolver` when it rebuilds a player's rays from the seed (server view: attribute `Aiming`, `Stealth.isCrouched`, speed, air, `IsSprinting`), so both draw the same cone; melee and NPC shots unchanged. The crosshair box grows by the same multiplier, eased (`GuiController:setBloom`). Tracers: a 10 stud streak (LaserBeam beams 0.1 and 0.3 wide, were 1 and 3) flying at 900 studs/s (was 200). Impacts: a dust puff (`EnvironmentImpact.DustEmitter`) and a drawn bullet hole (`tools/guikit/fx/bullethole.py`, `BULLET_HOLE_*`: 0.45 studs, 40 at most, 8 s, only on anchored, visible, non-character parts, never from melee); character sparks in a 28 degree cone back toward the shooter. Audio: every gunshot (own and replicated) pitched within +-6 % (`playRandomSoundFromSource`, `SHOT_PITCH_JITTER`); a headshot adds the Creator Store "Headshot Ding" on top of the higher ding (`GuiController.Headshot`).

**6. Enemy spacing and the finisher reward** (`EnemyAI`, `Enemy.Constants`, `Finishers`, `FinisherClient`). Each enemy keeps a chase lane, 3 to 7 studs either side of its line to the target, narrowing to nothing over the last 18 studs (`_laneGoal`, used by Chase and by Attack's closing in). Five crowbar members chasing from 35 studs came in on bearings -64 to -143 degrees (about 80 degrees apart) rather than one behind another. Finisher and takedown reward: +25 health (`REWARD_HEALTH`) and every carried gun's magazine full, with a notification card "+25 health, magazine refilled" titled FINISHER or TAKEDOWN (measured: health 25 to 50 at the kill, AK47 10 to 30, the card at 1.7 s).

**7. Strafe clips: not needed (audit correction).** The audit listed "legs follow the movement" as missing; it was not. `StarterCharacterScripts.Movement` already blends OBT's directional clips (`Walk_`, `Jog_`, `Run_` x F / B / L / R, each with a `Legs` layer, in `ReplicatedStorage.PlayerMovement.Animations`) by the move direction against the facing. Checked in Play: strafing right in the shoulder view played `Run_R` 0.68, `Jog_R` 0.20, `Walk_R` 0.12 with their legs layers, all loaded (lengths 0.50 to 0.90 s, not the default-walk fallback). Picker: keep the existing clips; nothing was made in Blender.

## Decisions
- Overheads on characters are glued (developer pick); the dialogue bubble and police callouts stay fixed on screen (2026-12-01 statement for the speech).
- Accessories: see-through (0.7) on your own screen only, never hidden or removed (developer pick).
- Spread is shared math on both sides, not a client claim: the server rebuilds every player's cone from its own view of the stance.
- The finisher reward covers the takedown too (same `kill`).
- Keys stay: Z swaps, E finishes, F blocks, V first person.

## Asset sources
- Slot symbols: drawn stand-ins (`tools/guikit/slots/symbols.py`, ids in `.superpowers/sdd/uploaded-asset-ids.md`), to be replaced by the developer's Google Flow pictures (prompts in the report).
- Bullet hole: drawn (`tools/guikit/fx/bullethole.py`), 126796234963380.
- Headshot sound: Creator Store "Headshot Ding" 118799613600209 (free).
- Dust: Roblox's built-in `smoke_main.dds` particle texture.
- Screen design: Claude Design board https://claude.ai/artifact/1hSZNXnpHyvyn2d1aLo6n1.

## Statement check
- "When you die with teh puzzle frames, they are still attached": met (lockpick, reels, wire splice off at death and after respawn).
- "instead of words, use icons and numbers, make them all tween like an actual rolling": met with stand-in pictures; the developer's Flow pictures pending.
- "overheadGUI of the NPCs and the healthbar of the enemies ... don't scale based on distance, They stay a fixated size" + pick "Glued to the NPC": met (one piece, proportional, measured at three distances).
- "Just dont remove the player accessories" + pick "See-through": met (0.7 locally, nothing removed).
- Gemini brief: covered or already built item by item (audit above); strafing was already built (the audit's miss, corrected).
- "Ensure no GUIs is cut", "no weird overlaps": the reels and the reward card checked in Play; the FINISH THEM gap to the plate now scales with it.
- "Edit is the truth": the overheads' pixel designs in Edit are the glued plates' design size; the glue itself only exists at a distance (Play).
- Phones first: reels fit scale, glue capped, bullet holes capped at 40.
- "currently blender is being used": Blender untouched.

## Verified
Play (local file): the death repro before and after (numbers above); reels rolling, two hits settling on the 7, the death test with reels open; the glued plate at 10 / 20 / 40 studs and a screenshot; hip / aim FOV, walk speed, accessory transparency, crosshair 50 to 40 px; a 9-round burst: 9 holes, server ammo 30 to 21 (no shot refused); console: no script errors; headshot sound loads (2.07 s); finisher reward and card; the lanes sample. Tests: city 427 / 427 from a temporary Script (`StanceSpread_Test` 4 new), heist `RunAll` 784 passed, 0 failed. Mirrors: every changed or new script matched Studio by length and Adler-32 after each push.

## Not verified
- A phone-sized screen for the reels and the glued plates.
- Tracers and dust by eye (both last a fraction of a second; the capture is too slow).
- The bullet hole picture by eye: Roblox was still processing it ("content representation is being generated").
- The miss and jackpot reel states in Play (the hit path was driven; the miss and win use the same settle code).
- The enemy spacing has no before measurement (the lanes are fixed per enemy at creation).
- Another player seeing the gunshot pitch or the server spread on a real network.

## Left open
- Google Flow pictures for the 7 slot symbols.
- The FIRST SCORE tracker cuts its text ("2...", "Then: Fill your bag at the"), seen in the screenshots: not this batch.

## Links
[[Robbery Puzzles]] · [[Robbery Heists and Getaway]] · [[Nameplates and Billboards]] · [[Camera Authority]] · [[Weapons and Blaster]] · [[Enemies and Spawner]] · [[HUD and UI Shell]] · [[Death Screen]] · [[Movement and Stamina]] · [[Batch Log]]

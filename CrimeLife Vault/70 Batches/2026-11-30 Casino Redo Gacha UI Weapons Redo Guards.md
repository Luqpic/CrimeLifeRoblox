---
type: batch
tags: [batch, casino, heists, weapons, gacha, ui, guards, animation]
updated: 2026-11-30
sources: ["90 Reference/Original Prompts/Tycoon/2026-11-30 Casino Redo Gacha UI Weapons Redo Guards.md", "CityScripts/ServerScriptService.CasinoServer.luau", "CityScripts/ReplicatedStorage.CasinoShared.Config.luau", "CityScripts/ServerScriptService.Heist.Components.CasinoCamera.luau", "CityScripts/StarterPlayer.StarterPlayerScripts.CasinoClient.luau", "CityScripts/ServerScriptService.Heist.Components.GuardPost.luau", "CityScripts/ServerScriptService.Enemy.Scripts.EnemyAI.luau", "CityScripts/StarterGui.CrateGui.CrateController.luau", "CityScripts/ServerScriptService.Gacha.GachaService.luau", "FPSSystem/Blaster/BuildNewPistolsShotguns.luau", "FPSSystem/Blaster/BuildMeleeFromCrowbar.luau", "Claude Design canvas https://claude.ai/artifact/3pZiEAUMj2NJrGTBKmxwGT"]
---

# 2026-11-30 Casino Redo Gacha UI Weapons Redo Guards

Crimelife City, **local file** `Roblox Games/Crimelife city.rbxl` (Studio id `05dda6b3-...`). Claude saves, never publishes. Backup taken before the redo: `Roblox Games/Crimelife city BACKUP pre-casino-redo 2026-11-30.rbxl`.

## Asked for
Verbatim and every picker answer: [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]. Four parts:
- **Casino redo.** Reuse what the world already has; remove the glowing obby objects, the added registers, chip stacks and ATMs; no objects overlapping; only wire and script; a new casino logo on the overhead badge; a fixed size for the LOCKED text. Pickers: anything Claude built that stays (lift, cameras, door lamps, hazards) comes from the Creator Store or Blender with online reference images; the computers go back where they were; labels a fixed world size; logo 🎰.
- **Guards** walk and turn smoothly; idle guards walk short beats.
- **Weapons**: replace every gun and melee weapon of 2026-11-28/29 with stylised low-poly Creator Store models.
- **Gacha UI**: more interactive and immersive, rolling layouts from Pinterest, frames never overlapping, a blurred background; picker: "Case strip, upgraded" (blurred backdrop, rarity light burst, prize card flips and zooms, ten-roll one card at a time, tap to skip), blur behind **every menu in the game**, mock-up in Claude Design.

New standing rule from this request: **reuse the world, add nothing unasked** ([[Building Rules]]).

## What changed

### Part 1: casino redo (reuse the world)
- **Removed**: `CasinoLoot` (2 ATMs, 2 registers, the counter, 9 chip stacks), `CasinoObby` (23 neon pads), `CasinoAlarmLights` (7 beacons), 21 glow objects and 3 computer desks. 51 slot parts recoloured back to the original; the balcony ghost walls back to the original collision.
- **Computers back on their original spots** (from the untouched copy in `ServerStorage.CityQuarantine.Duplicates.CasinoMain`, transform from `OpenBTN`; 0 parts off).
- **Wired, not added**: the casino's own 6 ATMs are now `CasinoATM` (`Config.ATMCount = 6`, 3,000 each; the Bank ATM's highlight, emitter and sound copied, highlight off in Edit). Standard highlights back on the slots, computers, gold piles and the Jewel: `RobbableObject`, `MasterComputer`, `BroadcastDesk` and `SupplyObject` assert one.
- **Labels**: the computer billboards are world-sized (4 x 1 studs, 60-stud range, not through walls). Overhead badge icon 🎰.
- **Kept pieces remade from the Creator Store** (no Blender needed): security cameras 15289577049 (the head model turns about `Spin`; the hack prompt sits on the wall plate `HackBox`, `HackReach` 14), elevator doors 12332039513 (upstairs in the back wall's 3.5-stud recess; underground on the left wall's clear stretch), alarm lamps 108259453712638 x3 above the door (geometry only: the model carried a hidden Script, LocalScript, RemoteFunction and ScreenGui), laser emitters 73295810497789 x4 (plates on the corridor walls). Tiles and the platform restyled to the catwalk's Bright violet Fabric, 0.25 thick, tops flush. Every placement checked with `GetPartsInPart`: no overlaps. Sources kept in `ServerStorage.CasinoSources`.
- **Code**: `CasinoServer` (no registers, chips or beacons; `templights` = the casino's own lights; door lamps are models with a `Dome`; sounds on `LiftPromptPart`; toast "Hack the three security computers, then open the vault door."), `CasinoShared.Config`, `Heist.Components.CasinoCamera` (head model, recursive `HackBox`, `HackReach`), `CasinoClient` (pivots the head model, lens off while blind).

### Part 2: smooth guards
- Short beats already existed (`GuardPost._patrol`, 8 studs at 6). Two causes of the stiffness: the walk clip played at rate 1 at 6 studs/s (the player's Animate plays it at speed / 14.5), so the feet slid; and `_face` snapped the guard with `PivotTo` at 10 Hz, fighting `AutoRotate`.
- `EnemyAI._updateLocomotionAnimation` scales the walk clip by speed / 14.5 (0.35 to 1.6) and the run clip to 1.3, like Animate (enemies get it too).
- `GuardPost` turns through a `Facing` `AlignOrientation` (Responsiveness 30, `AutoRotate` off); released with no target, while moving, and on death.

### Part 3: weapons redo
- The 2026-11-28/29 batches added **23** weapons (20 guns + 3 melee), not 26 as the picker said; all 23 replaced, same names, tabs, prices and rarities.
- No free Creator Store set in the Silenced Pistol's chunky painted style covers rifles and shotguns (RabiMaster9 has pistols and a knife only), and the cube3D "stylised" store models are ProceduralModels that fail to generate here. So one consistent flat low-poly set: TastyTony's "Low Polygon Gun Pack" 131804714236369 for 18 guns (muzzles -X, turned when staged); revolvers 12859517858 (Magnum; Metal to SmoothPlastic, steel grey) and 8522513057 (Snub); melee 5610047334 axe, 133686678022625 bat, 419208985 machete (levelled -11 degrees; its spec roll removed).
- Rejected: MegaEquip revolvers and axe 9765999683 (hundreds of wedge parts), the photo-textured snub 17349787726 and the grunge axe 77306195709797.
- Old sources in `ServerStorage.WeaponSources.Replaced20261129`; specs (descriptions adjusted) in `BuildNewPistolsShotguns` and `BuildMeleeFromCrowbar`.
- Side-profile PNGs: `Documents/Roblox/Loadout Shots 2026-11-30/` (23, 2048 wide, drift 0; the matte now blanks a 30 px border).

### Part 4: crate screen and the menu blur
- **Mock-up first, in Claude Design**: canvas "Weapon Crate Roll", https://claude.ai/artifact/3pZiEAUMj2NJrGTBKmxwGT (private to the developer until shared). Four boards: 1 crate select, 2 rolling, 3 single reveal, 4 ten-roll reveal; built with CrimeLife's `UITheme` tokens and the 2026-11-30 PNGs (the account's "Design System" type was not used). Rolling-layout references from Pinterest: opening-case animation (pin 890657263783727100), CSGO case battles casino UI (pin 583568064246938900), pins 1025343040168639629 and 69805862957315611.
- **`StarterGui.CrateGui` rebuilt** (in Edit, so it shows there): one `Panel` (1120 x 640, translucent deep, `ClipsDescendants`) holding four page frames, only one visible at a time, plus `CardTemplate`:
  - `Select`: title, CASH and KEYS pills, the shared close X, two crate cards (showcase weapon, odds bars from `Config.ODDS`, ROLL / ROLL x10 or OPEN / OPEN x10, the key purchase buttons), a pity row with two live bars, a refusal line.
  - `Rolling`: 32 cards race past an accent marker and ease onto the prize (Quint out, 3.4 s), one tick per card passed, edge fades, TAP TO SKIP.
  - `Reveal`: rays and a glow in the rarity colour, the card zooms from 0.6 and flips face up (name, category, damage / rpm / rounds, duplicate cash), ROLL AGAIN and DONE.
  - `TenReveal`: a 5 x 2 grid of face-down cards (no rarity colour until flipped) that flip one every 0.35 s; tap a card to flip it early, REVEAL ALL for the rest; the best pull gets a thick edge; a summary line (count per rarity, duplicate cash).
- **Weapon art**: the catalog icon when there is one; otherwise the weapon's `Blaster` model in a ViewportFrame, posed like the weapon panel's detail view (the 23 new weapons have no icon).
- **`CrateController` rewritten**: registers with `UI.Panels` (opening it closes the weapon panel; the HUD hides) and `MenuFovBlur` (acquired before `Panels.opened`, so the hand-over from the weapon panel keeps the blur steady). A `generation` counter stops an older roll's animations when the panel closes or a new roll starts.
- **`GachaService.publish`** now also sets `GachaSinceEpic` and `GachaSinceLegendary` on the player, for the pity bars.
- **Blur behind every menu**: already true for every other menu (WeaponaryShop, PlayerCard, QuestLog, CashShop, GamepassShop, the admin panel; the puzzles through `UiButtonEffects`). The crate page was the only one without it; it now has it. No change to `Panels` or `MenuFovBlur`.

### Mirrors
`CityScripts/` refreshed from the saved place: `CasinoServer`, `EnemyAI`, `GachaService`, `GuardPost`, `CrateController`; new mirrors `ReplicatedStorage.CasinoShared.Config`, `Heist.Components.CasinoCamera`, `Heist.Tests.CasinoSpec`, `StarterPlayerScripts.CasinoClient`.

## Decisions
- Casino: reuse the world, nothing new unless it does not exist; remade pieces come from the Creator Store, stripped to geometry. [[Robbery Decisions]]
- Weapons: one flat low-poly set over a mix of styles. [[Weapon and Combat Decisions]]
- Crate screen: pages in one panel instead of stacked frames; ViewportFrames for weapons without an icon. [[UI and HUD Decisions]]

## Verified
- **Casino (Play)**: idle LOCKED and 0/3, then HACK; 6 / 6 ATM and 8 / 8 slot prompts; camera prompts reach 14; casino lights red; uploads 1/3, 2/3, PRESS; the door OPEN; ride down to (-702.8, -316, 2608.5) and up to (-596.7, 6.4, 2850.4); cameras sweep -62.5 to 17.5 degrees.
- **Guards (Play)**: walk 6.1 studs/s at clip rate 0.40; a gun guard tracking a robber who teleported 36 degrees every 0.6 s was more than 15 degrees off on 3 of 355 frames.
- **Weapons (Play)**: all 23 equip with 0 errors; muzzles 0.93 to 1.00 along the look.
- **Crate screen (Play, 1100 x 679 viewport, scale 0.92)**, clicked with the mouse tool: Select (no overlap: title 37 to 81, refusal line 81.5 to 100, cards from 103.7, pity row from 535.8), a single roll (strip, marker, ticks, reveal with rays, flip and stats), a ten-roll with skip (10 slots, 0 overlaps, grid bottom 528.4 above the buttons at 545; face-down cards show no rarity; best = the Legendary with a thick edge; summary "1 LEGENDARY 3 EPIC 3 RARE 3 COMMON +400 CASH"), "Not enough cash." with 100 cash, DONE, the X. Blur 20 and FOV 80 while open; blur 0, FOV 70 and the HUD back after closing; opened from the weapon panel, the weapon panel closed and the blur stayed 20. Pity read 8 / 30 after a ten-roll. Odds read 28% (not 28.0%).
- Heist suite **783 / 0** (Play, `Heist.Tests.RunAll`), city suite **407 / 407** (Play, temporary Script). 0 errors from the changed scripts; the console's "not authorized" lines are `FootstepModule` water sounds.
- `StarterGui.ShowDevelopmentGui` back on; no test leftovers; saved to the local file.

## Not verified
- Nobody has played the casino redo, the guards or the crate screen by hand.
- The crate screen on a phone: at 844 x 390 `UIScaleController` scales it to 0.57 (height-bound; the weapon panel gets 0.63, the old crate page 0.70), so 14 px labels draw at about 8 px (computed from `UIScaleController`'s rule). Not seen in the device simulator.
- Gamepad on the crate screen (no `SelectedObject` set on open, no B to close).
- Strip cost on phones: the cards of the 23 icon-less weapons are ViewportFrames, 23 of the 59 crate weapons, so about 12 of the 32 strip cards on average (computed, not measured).
- Premium keys with a real purchase; two players.

## Left open
- In [[Open Items]]: the crate screen on phones and gamepad; icons for the 23 new weapons; the casino, guards and crate screen by hand.
- Closed: "The Machete's model is crude" (replaced by store machete 419208985). The "not authorized" client sounds now have a holder: `FootstepModule`'s water sounds.

## Links
[[Robbery Heists and Getaway]] · [[Weapons and Blaster]] · [[Weapon Shop and Upgrades]] · [[HUD and UI Shell]] · [[Enemies and Spawner]] · [[Add a Gun]] · [[2026-11-29 Casino Polish and Ten More Guns]]

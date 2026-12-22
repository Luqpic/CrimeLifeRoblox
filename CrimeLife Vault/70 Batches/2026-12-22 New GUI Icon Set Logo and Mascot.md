---
type: batch
tags: [batch, ui, icons, google-flow]
updated: 2026-12-22
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-22 New Icon Set For The New GUI Google Flow Gun Style|the developer's prompt]]", "Art/GUIIcons2/"]
---

# 2026-12-22 New GUI Icon Set, Logo and Mascot

## Asked for
Every icon again, made in Google Flow, in a style that fits the Midnight Candy GUI and matches the gun icons. One icon per image. Picks: gun style + candy; everything plus the logo and the raccoon; put them in the game. The full wording is in the prompt note.

## What changed
- **89 pictures** in `Art/GUIIcons2/`: 84 icons, the CRIMELIFE logo and four raccoon poses. 72 were made with Nano Banana 3. The other 17 with Nano Banana 2.1 after Flow's limit ran out (developer: "Just use 2.1 for all then"): Range, SwingSpeed, Reach, Engine, Tyres, Handling, Nitro, Stamina, Armor, Locked, EyeOpen, EyeClosed, the four raccoons, the logo.
- **Swapped in Edit** (`swap.py` writes `swap.luau`): 138 saved pictures and attributes in the GUIs, and 15 scripts (`UI.Icons`, `UI.StatHex`, `UI.KitMap`, `UI.IconFx`, `UI.Kit`, `Crew.Config`, `Leveling.Constants`, `Spraypaint.Constants`, `LoadingScreen`, `HudFeatured`, `StoreController`, `HudTouchLayout`, `DeathScreen`, `VehicleClient`, `CrewController`).
- **Own pictures instead of stand-ins:** the crew orders, targets and FIRE; knockback, bleed, stun, range, swing speed and reach; the BUSTED badge (handcuffs); the Store (shopping bag); MENU on touch (was three drawn bars).
- **Extras:** the raccoon points at GOT IT on the How To Play card; padlock pictures on the locked crew slots (was an emoji) and on locked skins; Engine, Tyres and Handling pictures on the garage's UPGRADES cards (their wells were empty); the admin panel's OWNER chip no longer sits on the title, and its first four rail icons no longer touch their words.

## Decisions
- Gun style + candy is the icon style from now on: [[UI and HUD Decisions]]. Prompts: `Art/GUIIcons2/prompts.py`.
- The old ids stay in `Art/GUIIcons/roblox_ids.json` for undo.

## Asset sources
Google Flow (Nano Banana 3 and 2.1), one prompt per picture on magenta, cut out by `cut.py`, uploaded to the developer's Roblox account. New ids: `Art/GUIIcons2/roblox_ids.json`.

## Statement check
- "similar to the style of our guns": the low poly facets and the thick navy outline of the weapon icons, in the kit's candy colours. Met.
- "individually (one icon per photo)": 89 separate images. Met.
- "use nano banana 3": 72 of 89; the other 17 by their later pick.
- "Use a different account, not fallencreaper": they switched it, then the final images were made.

## Verified
| Check | Result |
|---|---|
| Old icon ids left in scripts, GUIs and decals (Edit) | 0 |
| All 89 ids loaded in Edit, with a made-up id as control | 89 load, the made-up one fails |
| Script mirrors against Studio | checksums equal, 15 scripts |
| Fresh Play, PC layout, by screenshot | loading screen, HUD, How To Play, Crew (locked slots, orders on a test member), Store, Weapons and the stat hex, skins, Weapon Crates, Garage and UPGRADES, admin panel, BUSTED and death badges |
| Fresh Play, touch layout on the desktop window | HUD, MENU tray, How To Play |
| Unit tests | 600 run, 598 passed. The 2 failures are `PoliceSpawnPoint_Test` ("no valid spawn: one search per round", "a round spends at most SPAWN_PATH_BUDGET"): from the unfinished police-by-car change in `PoliceDispatcher`, not from the icons |

## Not verified
- A real phone or tablet, or the device emulator.
- The settings window, the quest log and a live robbery's card.

## Left open
- **Not saved, not published.** Studio holds this batch and the unfinished blast, boost strip and police batch: the developer saves.
- Uploaded, no place in the game yet: Nitro, Armor, Speaker, CameraShake, and the raccoon's shrug and cheer.
- [[Open Items]], top entry.

## Links
[[HUD and UI Shell]], [[Crew]], [[UI and HUD Decisions]], [[GUI Revamp Icon Prompts]], [[Studio MCP Gotchas]]

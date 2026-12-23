---
type: batch
tags: [batch, ui, comic, crates]
updated: 2026-12-24
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-23 GUI Revamp From The YorusDevs Video|prompt]]", "docs/superpowers/specs/2026-12-23-comic-gui-design.md"]
---

# 2026-12-24 Getaway Comic GUI Revamp

Place: Crimelife City, local file, **saved by Claude, NOT published**. Backups: `Roblox Games/Archive/Crimelife city BACKUP pre-comic-gui 2026-12-23.rbxl` and `... BACKUP comic shared layer 2026-12-23.rbxl`.

## Asked for
Word for word in the [[90 Reference/Original Prompts/Tycoon/2026-12-23 GUI Revamp From The YorusDevs Video|prompt note]]: revamp the GUI and give it a 3D look after the YorusDevs video; buttons in the 3D GUI that answer the mouse, 1:1 to the picture; the crate screen's street style and layout on every GUI; neon signs instead of explosions with text on them; crates modelled in Sculta exactly like the picture; clean, not bloated, easy to read; every menu its own painted place.

## What changed
- **One look, one kit** ([[Comic GUI Kit]]): 102 kit pictures redrawn, 23 new ones; every window on comic paper with a neon sign and a road sign X.
- **Six full screen menus** instead of windows: Crates, Weapons (with skins), Store (cash and gamepasses), Garage, Crew, Profile. Tilted pages that lean with the mouse, buttons that lift and press, one real 3D thing in the lamp's light, cards at the bottom.
- **Every menu its own place:** crates' street, warehouse alley, bank with an open vault, workshop yard, hideout, police station. Same light cone, pool and colours (`StreetSet` option `place`).
- **Two new crates** from Sculta and Blender, painted shade and ink ([[Comic GUI Kit]], The crates).
- **HUD, map, loading screen, death and busted screens, puzzles, dialogs, admin** in the same look.
- **Clean pass:** paper text is plain ink, words level, pages tilt less, no splats and stripes, no fact twice, stat bars one colour, one bright action a screen, capitals everywhere, no `$` left in messages ("1,234 cash").
- **Studio light:** menus no longer change with the hour of the city ([[World Look and Lighting]]).
- **Fixed on the way:** outlines drawn 1.4 times too heavy on tilted pages; a renamed crew member's name on the HUD strip updates at once; garage paint burnt out; the crowbar was pink while its icon is red (its bar is now the icon's red, all four copies).
- **Bugs found in the walk through and fixed:**
  - The HUD could stay blank after a menu closed during a hitch: `UI.Transitions` and `UI.Panels` trusted a clock, now they read the tween's own state ([[UI Layout Traps]]).
  - The day clock stayed frozen for a slow join (`WaitForChild` with a time limit, in `DayNight` and `HudTouchLayout`).
  - Phones: thin outlines, top buttons under the minimap, the title plate under the notch, the crew strip lying over the open MENU tray (CREW did nothing), the dodge button on top of menus, long names in a ten roll.
  - Melee cards showed RPM and ROUNDS; now DAMAGE, SPEED, REACH.
  - Blue side lamps tinted car paint, faces and cash; the store's duffel is orange like its icon.
- **Removed** after searching for uses (all in the backup): `WeaponaryShopGui` with its templates, `SkinsCardController`, `UI.StatHex`, `UI.RarityRadar`, `UI.StoreBuild`, `StoreGui`, `PlayerCardGui`, `CrewGui`, `Workspace.CrewRoom` (417 instances), `GarageGui.Garage` and its templates, `UI.CardMarquee`, `Gacha.StageCrate`, the templates PlayerCard, CashShop, GamepassShop, WeaponaryShop, WeaponCard.

## Decisions
[[UI and HUD Decisions]] (three lines of 2026-12-23 and 24) and [[GUI Rules]] (Clean, not bloated, easy to read).

## Asset sources
- Pictures: Google Flow, Nano Banana 2.1 (concepts, the six painted places: `Art/GUI3`), and our own drawing script (`tools/guikit/ui3.py`).
- Crates: Sculta and Blender from the reference pictures (`Art/Props/Crates`), group models 102553953750024 and 115330349017063 (`Art/Props/ids.json`).
- The 3D things on the menus are the game's own weapons, cars, crew and players.

## Statement check
| Asked | Now |
|---|---|
| "revamp the GUI and 3d effect GUI look" | Tilted pages that lean with the mouse and a real 3D object on six menus |
| "buttons in the 3d GUI are responsive ... when I hover my mouse" | Cards and buttons lift on hover, press on click; captured on PC |
| "Apply what we did but for all the other GUIs" | Same kit on every GUI; full street pages for six menus, comic windows for the rest |
| "more grounded city vibe" instead of explosions with text | Neon signs on chains; no burst carries text |
| Crates "exactlu like the reference photo", occlusion, texture | Two crates from Sculta and Blender with painted shade and ink |
| "clean and not bloated ... easily readable" | The clean pass above; rules in [[GUI Rules]] |
| "each menu have their own background ... with a spotlight, same accent and color but different objects" | Six painted places, one light cone and one palette |

## Verified
- **PC 1083 x 679, in Play, by capture:** crates (standard and premium, hover, one roll with a new weapon, ten rolls, no keys notice), weapons (upgrade, equip into full slots, swap, skins and buying one), store (both tabs), garage (buy, spawn, upgrades tab), crew, profile, BUILD, MAP, admin and settings windows, death sign, HUD.
- **Phones:** iPhone 13 and iPhone 7 views: crates, ten recruits, MENU tray, crew page with members, HUD back complete after every menu. Profile, store and garage on a phone view earlier in the batch.
- **iPad 10 and 1920 x 1078 (Xbox view):** the crates page; button B closes it.
- **After the last light change, fresh Play:** store and profile captured, colours true.
- **Unit suites, fresh Play on the saved file:** city 627 / 628 (the known `Civilians_Test` furniture walk). Heist `RunAll` 792 / 3 on a stuttering Mac: one `UITransitionsSpec` (the heists' own module, a 0.15 s wait) and two `SupplyObjectSpec` timing cases; both specs alone, twice: 7 / 7 and 36 / 36.
- **Console:** no error from the new screens; only the old asset permission lines.
- **Edit read back:** six `*StreetGui` disabled, no test leftovers, no script names a removed module or GUI. Camera home. Saved 04:25.
- **Frame rate, this overloaded Mac (load 20 to 48):** city HUD 27 fps, crates menu 42 fps. Not a phone number.

- **After the crew batch (saved 06:24), Galaxy A06 view, 705 x 338:** all six menus, HUD and MENU tray captured. The CREW sign cut "RECRUITED 75 / 75": now clear of it (`TiltStage` `Clear`). Chains started in mid-air on phones: one more chain on every sign. Crew page captured again on iPhone 7, iPhone 13 and PC: unchanged. No unit test covers `TiltStage`; the suites were not run again after this change.

## Not verified
- A real phone, tablet or console; gamepad selection (injected keys cannot switch Roblox to gamepad mode; the code for it is in `UI.Panels`).
- Captured never: busted sign, jackpot, breached screen, single recruit reveal, another player's profile and CHALLENGE CREW, a player whose country bars paid random items.
- Not clicked: unequip the last weapon, garage turn by drag and CANCEL, rename from the strip, every Robux BUY (never bought in tests), admin tabs one by one, map drag.
- The garage's softer lamps and the melee card facts were read back, not captured again after the change.

## Left open
- **BEST VALUE** hangs on 100K, but the bigger packs give more per Robux: the developer's call.
- Every product and pass id except the RPG's is 0 (COMING SOON). DoubleCash, DoubleXp, ExtraSlot, FastReload and InfiniteSprint have no code behind them.
- The reset title "GAVE UP ON LIFE" (`Wanted.DeathCause`) is old text, but may clash with Roblox's self-harm rules: suggest another line.
- Tabs are 32 to 36 px high on a phone and some weapon buttons 38 to 43 px, under the 44 px rule.
- The recruit reel shows initials, not faces.
- The skins tab says WEARING IT for the stock skin of a weapon the player does not own.

## Links
[[Comic GUI Kit]] · [[GUI Rules]] · [[HUD and UI Shell]] · [[Weapon Shop and Upgrades]] · [[Vehicles and Garage]] · [[Crew]] · [[Player Card]] · [[Gamepasses]] · [[Cosmetics and Skins]] · [[UI Layout Traps]]

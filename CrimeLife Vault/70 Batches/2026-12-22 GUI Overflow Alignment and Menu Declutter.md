---
type: batch
tags: [batch, ui, icons]
updated: 2026-12-22
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-22 Place Four Icons Fix GUI Overflow Alignment Declutter Menu|the developer's prompt]]"]
---

# 2026-12-22 GUI Overflow Alignment and Menu Declutter

## Asked for
"Yes, place them" (Nitro, Armor, Speaker, CameraShake), then: fix the places where text or icons spill out of buttons or sit off centre, and declutter the menu. "No questions for this prompt": every call below is Claude's.

## What changed
**The four icons**
- **Nitro:** the drive HUD's boost bar (it said NOS).
- **Armor:** a new ARMOR row in PROFILE. Its number is the hit reduction in percent, and the bar fills at `ARMOR_MAX`.
- **Speaker:** the three volume rows in SETTINGS. **CameraShake:** the camera shake row. GORE got the Bleed drop so every row has a picture.

**Shared causes, fixed once**
- `UI.Kit`: words inside a piece with a 3D lip were centred on the whole picture, 2 to 3 px low. `Kit.liftChild` centres them on the face. Short tags no longer lose the bottom of their digits.
- `UI.CashIcon`: every coin sat 2 to 4 px under its number, because the kit pads Luckiest Guy text down. The icon now goes back up by the label's `KitInk`.

**Window by window**
- **HUD:** one column, PROFILE, CREW, GARAGE (and ADMIN). The MAP and SETTINGS tiles are gone: the minimap opens the map (tap, click or M), and PROFILE has SETTINGS with a gear. On touch the MENU tray is one row.
- **PROFILE:** names left and values right on every bar; kill tiles have the picture left, number and word right.
- **SETTINGS:** two columns kept, icons added, the slider knob stays on its track at 0 and 100.
- **STORE:** the CASH line under each amount is gone, the amount is bigger; COMING SOON is readable.
- **WEAPONS:** the tabs fill the row with one text size (SHOTGUN was 9 px beside an 18 px MELEE). Icon and word are real objects in the template now, so Edit shows them. Info page: CRATES / BUY in white and level with its price tag, BACK white, skin prices clear of the chip's edge, "Buy 500?" instead of "Buy for 500?".
- **CRATES:** the tag lines, "Cash" / "Keys" words and the pity sentence are gone; cash and keys level with the tabs; wider pity bars, names left and counts right.
- **CITY MAP:** the legend is gone, one short hint, shorter chips, taller rows; robbery pins are round again (they were squeezed into ovals).
- **GARAGE:** stat names left, values right; BUY spans the card when SPAWN is not there.
- **CREW:** bigger stars; the duffel line lost its upsell text.
- **ADMIN:** the open tab is a gold pill (its green bar ran through the icon); the player row's second line is inside the row.

## Decisions
[[UI and HUD Decisions]]: one way in per window, and names left / values right.

## Asset sources
The icons from [[70 Batches/2026-12-22 New GUI Icon Set Logo and Mascot|2026-12-22 New GUI Icon Set Logo and Mascot]]. Nothing new was made or uploaded.

## Statement check
- "Yes, place them": all four are in, seen in Play (the drive HUD by showing its frame, not from a moving car).
- "text/icons would overflow the buttons": each case found is fixed. "not being aligned vertically and horzintally": fixed in the two shared modules plus the labels listed above.
- "declutter the menu": the lines and tiles listed above are gone; nothing lost its only way in.

## Verified
- Play on PC, by screenshot: HUD, PROFILE, SETTINGS (combat volume dragged to 0), STORE, WEAPONS (grid, info page, skins), CRATES and FREE RECRUIT, CITY MAP, GARAGE, CREW with three test members, ADMIN (PLAYERS, and the tab change to HEISTS), the drive HUD's frame.
- Touch layout (`DebugTouchLayout`): the MENU tray is one row; a tap on the minimap opens the map.
- An overflow probe over every GUI: nothing left but known harmless lines (map pin words sit under their pins on purpose).
- Tests from a server Script: 600 run, 598 passed. The 2 failures are `PoliceSpawnPoint_Test`, the same two as before this batch, from the unfinished police batch.
- 17 script mirrors match Studio (size and checksum).

## Not verified
- A real phone, tablet or gamepad. The boost bar while driving.

## Left open
- MascotShrug and MascotCheer are still unused.
- `ServerStorage.BuildScripts.BuildCityMapGui` still has the old map texts; it only matters if the map is rebuilt with it.

## Links
[[HUD and UI Shell]] · [[UI Layout Traps]] · [[Open Items]]

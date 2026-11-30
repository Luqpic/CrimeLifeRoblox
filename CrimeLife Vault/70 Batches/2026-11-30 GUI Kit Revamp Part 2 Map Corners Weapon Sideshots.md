---
type: batch
tags: [batch, ui, gui-revamp, weapons, icons]
updated: 2026-11-30
sources: ["Studio MCP session 2026-11-30 night", "CityScripts/ReplicatedStorage.UI.KitMap.luau", "Art/WeaponSideshots/"]
---

# 2026-11-30 GUI Kit Revamp Part 2, Map Corners, Weapon Side Shots

## Asked for
The rest of [[2026-11-30 Full GUI Revamp]] ("continue until the end"), then the queued request [[2026-11-30 Map Corners Gun Sideshots Icon Prompt]]: "The map corners are poking out its pointy corners over the map. After that, give me sideshots fot all teh guns, I wanna recreate the icons but in a more cartoonihs low poly way. I need a universal prompt for it too so I can paste for google flow for all crimelife tycoon weapons".

## What changed
- **Overheads:** `KitSkinner` also watches Workspace BillboardGuis (rules under `Billboard:<name>`): quest-giver name Plate + gold dialog pill, enemy name with a kit bar and red fill, casino upload Plate; every billboard text styled. Robbery badge rings: `UITheme.Assets.StatusIdle / Active / Cooldown` now the kit rings (old ids kept in a comment; the city map pins read the same assets). Dialogue responses: navy pills, lime number.
- **HUD re-layout to the board:** `LevelingHud` bar 300 x 22 with "xp / next XP" (MAX at the cap) and a kit shield badge with the level on its left end (replaced the XP icon); Edit copy matched. Wanted stars are kit star images (rule option `always`).
- **Menus finished:** admin pages (navy pills, wells for inputs, stat cards; rule option `only` filters a glob by class), city map side list (selected robbery gold rim, ROUTE lime when set, people pills), cash shop / gamepasses / quest log / weapon slots show their highlight state as the gold-rim piece (`stateByRim`: a bright visible outline means on).
- **Map corners:** `MinimapGui.Minimap` and `CityMapGui.Panel.MapFrame` are CanvasGroups (build script `BuildCityMapGui` and the Edit instances): a CanvasGroup clips to its UICorner, `ClipsDescendants` only to the square box.
- **Weapon side shots:** 61 transparent PNGs (55 guns + 6 melee) in `CrimeLifeRoblox/Art/WeaponSideshots/` plus `pages/page1-6.png`; each tool posed as the hand holds it (`Grip`), melee laid flat, near-orthographic. Universal Google Flow prompt: [[Weapon Icon Prompt]].
- Kit: tint reset when a rule has none; stale `KitHide` removed from CanvasGroups.

## Decisions
- State that controllers express by outline, colour or transparency is mapped to kit pieces in KitMap hooks, never by editing the controllers ([[UI and HUD Decisions]]).
- Map frames clip with CanvasGroup; the minimap re-renders its group as it scrolls (220 px, cheap; watch on phones).

## Asset sources
Kit art drawn fresh (part 1). Weapon side shots rendered from the game's own tools (World). Icons still from the developer's Google Flow.

## Statement check
- "no ... overlaps", "no sudden cuts": admin, city map, crates, weapons, cash shop checked by screenshot; map art no longer pokes past the frame.
- Centred and padded text: every GUI and every world billboard.
- "images, not shapes": every mapped piece is a kit image; reticle, stealth eye bar, minimap art stay shapes.

## Verified
Play screenshots: HUD (level badge and XP text, minimap rounded), weapons, crates, cash shop, admin, city map (rounded map, row and ROUTE states read back: SlowFoods ButtonLime, others ButtonNavy), quest log (empty: no quests accepted), enemy overheads. Edit: wanted stars, level badge. Mirrors checked against Studio by checksum.

## Not verified
Gamepasses, player card, skins card, three puzzles, heist modals and heist HUD, death screen, casino jackpot, notifications in Play; phones and gamepad.

## Left open
- Quest log has no empty-state text (pre-existing).
- Column icons for crates, player card, quests and the Crowbar tool icon do not load for this account (pre-existing); the Google Flow icons replace them.
- Quest-giver tags read "NAME - LV n" (dash; pre-existing format).
- Re-run the Edit kit pass after any GUI build script.

## Links
[[2026-11-30 GUI Kit Revamp Part 1]] · [[Weapon Icon Prompt]] · [[HUD and UI Shell]] · [[City Map and Navigation]] · [[UI Layout Traps]]

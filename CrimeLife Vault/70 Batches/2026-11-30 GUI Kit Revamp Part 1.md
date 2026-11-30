---
type: batch
tags: [batch, ui, gui-revamp]
updated: 2026-11-30
sources: ["Studio MCP session 2026-11-30 night", "CityScripts/ReplicatedStorage.UI.Kit.luau", "CityScripts/ReplicatedStorage.UI.KitMap.luau"]
---

# 2026-11-30 GUI Kit Revamp Part 1

## Asked for
"completely revamp ALL the GUIs on the game, including the overhead GUI and the HUD GUI ... replicate it as 1:1, don't use shapes, print images and put them in. Use claude design to design the GUI, for the icons, just give me the prompt ... Make no design mistakes and any sudden cuts or overlaps" ([[2026-11-30 Full GUI Revamp]]). Mid-batch: "Can you center the text vertically and horizontally on each GUI", "Ensure there's a padding for each text in the frame and HUD GUI".

## What changed
- **Claude Design canvas "CrimeLife GUI Kit"** (https://claude.ai/artifact/PGZ628PL6cwHWwYcTHUNmS), 6 boards: Main (every kit piece), HUD, Panel (weapons pattern), Crates, Modals (level up, taken down, dialogue, wire splice), Overheads (robbery badge, quest giver, enemy bar, name plate, prompt, upload and C4). Every text centred both ways with padding.
- **Kit images:** 46 PNG slices (43 + ButtonWhite, PillWhite, SlotWhite for tinting) in `Art/GUIKit/`, generator `tools/guikit/kit.py`; uploaded to the developer's account, ids in `Art/GUIKit/roblox_ids.json` and in `UI.Kit.PIECES`.
- **`ReplicatedStorage.UI.Kit`** (new): skins any element from the kit without touching its controller. Image elements with no picture take the kit image; others get a `KitSkin` child (own background and text hidden by a fully clear `KitHide` UIGradient), layout frames, TextBoxes and content icons get a `KitBack_*` sibling; text redrawn by a `KitText` mirror. Follows fades (lowest transparency seen = rest), tints (`*White` pieces follow `BackgroundColor3`), state hooks, Global ZIndex GUIs, thin elements (slice scale shrinks to fit). Every text: Fredoka One, dark outline (none on dark text), centred both ways, `KitPad` padding.
- **`ReplicatedStorage.UI.KitMap`** (new): rules per GUI for 31 GUIs (HUD, every panel, puzzles, heist modals); ribbons get a real title (old UITheme banners had it baked in); shop tabs swap TabOn / TabOff by their transparency state.
- **`StarterPlayerScripts.KitSkinner`** (new): applies the map to every PlayerGui GUI and to every element added later. The same pass was run over StarterGui in Edit (178 skinned elements), so Edit shows the look.
- **Hotbar package** (`Custom Inventory.InventoryController.SETTINGS`, sandboxed, literals): slot images = kit Slot / SlotSelected ids, `EQUIPPED_TRANSPARENCY` 0, `HOVER_STROKE_THICKNESS` 0, hover lift skipped on clear slots; template `toolButton` sliced, UICorner 0, children ZIndex 2. (Package not mirrored: 4 small edits listed here.)

## Decisions
- Skin, don't rebuild: one shared layer instead of editing ~30 controllers ([[UI and HUD Decisions]]).
- Colour that carries meaning keeps it through white tintable pieces.
- Dark text on kit buttons turns white with the dark outline, like the reference.

## Asset sources
All kit art drawn fresh (SVG, `kit.py`) in the reference sheet's style, not traced (the sheet is a paid pack). Uploaded to the developer's account. Icons stay as they are until the developer's Google Flow icons ([[GUI Revamp Icon Prompts]]).

## Statement check
- Images, not shapes: every mapped frame, button, bar and badge is a kit image. Unmapped decorative frames (reticle, stealth eye bar, minimap art) keep their shapes.
- Centred text and padding: every text in every GUI, Edit and Play.
- No overlaps / no cuts: crate and weapon screens measured by screenshot; thin bars fit; level-up popup no longer shows an empty card.
- No sudden cuts: skins fade with their frames and with UI.Transitions.

## Verified
Play screenshots: HUD (column, admin, cash plate, quest card, map hint, level bar, hotbar slot), Weaponary (ribbon title, round close, tabs on/off, cards, icon wells), Crates (panel, cards, wells, odds bars, lime/gold/navy buttons with readable text). No script errors in the output.

## Not verified
Cash shop, gamepasses, quest log, player card, skins, admin panel, city map, three puzzles, heist modals, heist HUD, death screen, casino jackpot in Play; phones and gamepad.

## Left open
- **Overheads** (robbery badges, quest-giver tags, enemy bars, name plates, prompts) not skinned yet: they live in the world, KitSkinner watches PlayerGui only.
- HUD layout per the board (shield level badge, star images in Wanted) not rebuilt yet; stars only skinned.
- Crates, player card, quests column icons and the Crowbar tool icon do not load for this account (pre-existing, image assets); replaced when the Google Flow icons arrive.
- Re-run the Edit pass after any build script (`BuildCityMapGui`, `BuildHeistPuzzleGui`, `BuildEditPreviews`) rebuilds a GUI.

## Links
[[HUD and UI Shell]] · [[UI Layout Traps]] · [[2026-11-30 Full GUI Revamp]] · [[Current Work]]

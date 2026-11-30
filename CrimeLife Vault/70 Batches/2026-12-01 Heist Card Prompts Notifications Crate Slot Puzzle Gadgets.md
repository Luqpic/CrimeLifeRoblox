---
type: batch
tags: [batch, ui, gui-revamp, puzzles, heist]
updated: 2026-12-01
sources: ["Studio MCP session 2026-12-01", "CityScripts/ReplicatedStorage.UI.PuzzleFx.luau", "Art/GUIKit/Gadgets/"]
---

# 2026-12-01 Heist Card, Prompts, Notifications, Crate Slot, Puzzle Gadgets

## Asked for
[[2026-12-01 Broken GUIs Notifications Crate Slot Puzzle Gadgets]]: "Some of the GUIs are broken ... haven't had their GUI revamped yet such as the notification ... in the premium crate ... showing the icon of crate instead ... rework the frame GUI ... the GUI for the puzzles look ugly, rework them make them look more interactive and not made from shapes but rather drawn ... ensure no more traces of the old UI." Pickers: crate slot empty until Flow; puzzles as heist gadgets; full juice; one combined heist card.

## What changed
- **Heist HUD:** one kit `HeistCard` (HudCard, list layout) at top centre (y 92, clear of the stamina bar): rows timer ("TIME LEFT 0:49", red under a minute), bag value over a kit bar with a lime round "+", "GET AWAY 150 STUDS" over its bar. Rows show and hide, the card pops in and out (UI.Transitions.pop). The baked UITheme panels, image swaps and slides are gone (HeistClient).
- **Prompt (E):** `UI.PromptUI` drawn from the kit: RoundNavy disc, RoundLime hold fill rising inside a clip, lime halo, white Fredoka key with the dark outline. (PromptUI not mirrored before; this change lives in the place.)
- **Notifications:** template `GuiTemplates.Notification`: the lime bar became a 40 x 40 gold SquareGold badge with a "!" (fades with it), text in Fredoka with padding and wrapping; `NotificationController.wrapExtra` measures inside the padding, so long messages wrap instead of "...".
- **Crates:** select cards: the weapon showcase strip became a 200 x 200 crate icon slot (`Art.CrateIcon`, image from the card's `CrateIconImage` attribute, empty until the Flow icon), odds beside it; reveal card art, back, rarity bar and tag on the kit; reel markers as knobs. Glow and rays left as light (as kit pieces they read as solid beams).
- **Heist gadgets** (13 new drawn pieces, `tools/guikit/gadgets.py`, uploaded, in `UI.Kit.PIECES`): GadgetPlate (screwed steel), GadgetScreen (teal LCD), PadlockBody, LockDial, LockPick, PlugWhite, CableWhite, KeyCapWhite, ScanPad, PrintWhorl, LedWhite / LedOff, Spark.
  - Lockpick: plate, brass padlock behind a drawn dial (ring at UIScale 0.82), the pick as the needle, vertical well + gold fill; idle ring tint white.
  - Wire splice, pattern memory, fingerprint: steel plate, LCD timer, LEDs for mistakes and memory progress, sockets dark until wired then lit in the wire's colour, wires as kit cables, key-cap pads, scanner glass, one drawn fingerprint per print (sized by the outer ring, tilted; still what `printsDiffer` judges).
  - Safe keypad: plate + LCD digits; hack code and word scramble: terminal screen, wells, key-cap letters.
- **`UI.PuzzleFx`** (new, full juice): hover lift and press squash on every puzzle button (KitSkinner binds them), gold spark burst on a solve, a wire, a lock pin (`PuzzleFxLayer`, always on top so a closing puzzle keeps its burst), red flash and shake on a mistake, timer pulse in the last 5 s.
- **Sweep:** weapon stat bars, skins lock icons (drawn padlock), stealth eye, time picker (a Folder of GUIs: KitSkinner now watches Folders too); puzzles' DisplayOrder 20 (above the minimap).
- Kit: `only` rule filter (used by admin), tint reset, CanvasGroup stale `KitHide` cleared.

## Decisions
- Combined heist card instead of three slides (developer pick). Light effects (crate glow, rays, reel edge fades) stay gradient light, not kit chrome.

## Asset sources
All new art drawn fresh in the kit style (gadgets.py), uploaded to the developer's account.

## Statement check
- "no more traces of the old UI": the sweep lists only map art (content), lockpick zone arcs (functional geometry, tinted lime) and the reel fades/rays/glow (light) as non-kit.
- "not made from shapes but rather drawn", "more interactive": every puzzle part is a drawn piece; PuzzleFx feedback on every button and result.
- Centred, padded text; no cut text (notifications wrap).

## Verified
Play: heist card (rows forced visible), prompt states (idle, half, full), notification (badge, wrapping), crate select slot, a real crate roll reveal. Edit: lockpick device, wire splice device. Sweep scan in Play. Mirrors checked by checksum.

## Not verified
A real robbery start to finish (card rows by the real logic, lockpick hits, puzzle solves and bursts in play), pattern memory, fingerprint, safe, hack code and word scramble on screen, phones and gamepad.

## Left open
- Crate icons wait for the developer's Flow crate art (`CrateIconImage` attribute on `Panel.Select.Standard` / `Premium`).
- PromptUI and UITheme have no repo mirror.

## Links
[[2026-11-30 GUI Kit Revamp Part 2 Map Corners Weapon Sideshots]] · [[HUD and UI Shell]] · [[Robbery Puzzles]] · [[UI Layout Traps]]

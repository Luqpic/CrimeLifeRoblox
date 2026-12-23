---
type: rule
tags: [rule, gui, ui]
updated: 2026-12-24
sources: ["CLAUDE.md (Systems: UI; Known traps)", "70 Batches/FPS System/FPS-Banner-Title-Centring-And-UI-Fades.md", "70 Batches/FPS System/Close-Button-Unified-With-Robbery.md", "70 Batches/FPS System/FPS-Dialogue-Responses-Clickable-Fix.md", "70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass.md", "OBT Vault/10 Rules/GUI Rules.md (generic parts)"]
---

# GUI Rules

## Rule

- **A frame GUI frees the cursor** (developer, 2026-12-16: "ensure the cursor is always a free cursor when there's a frame GUI on the screen while you are equiping a weapon so your screen is not stuck on your camera. Apply this to future modules"). Every panel, puzzle, keypad, dialog and menu opens through `UI.Panels` (`Panels.opened` / `Panels.closed`); a small card with buttons that is not a full panel (an invite, a how-to card) calls `Panels.modal(name, visible)`. Panels holds `CameraAuthority`'s top "Panel" claims (MouseBehavior Default, MouseIconEnabled true) while any is up, over an equipped gun. Never write `UserInputService.MouseBehavior` or `MouseIconEnabled` directly. Check in Play with a gun out: open reads Default / true, closed LockCenter / false. [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]
- **Clean, not bloated, easy to read** (developer, 2026-12-23: "please ensure the deisgn is clean and not bloated. This is so that it's easily readable. You can do research abou tvideogame UI/UX rules"). For every screen:
  - **One brightest thing:** the main action (ROLL, BUY, UPGRADE). One lit pick (the lamp glow). Nothing else glows or moves.
  - **Contrast:** words at least 4.5 to 1 on what is behind them, big or switched off words 3 to 1 (Xbox guideline 102).
  - **Words on paper are plain dark ink without an outline;** the colour sits in the badge or icon beside them. White words with an ink outline only on colour or pictures.
  - **Words stand level.** A page may tilt a little (16 degrees sideways, 1.5 over), its words never dance.
  - **Nothing behind text:** no splats, bursts, stripes. No explosion shapes with text on them at all (developer, 2026-12-23: "Not really a big fan of the explosion kind of GUI where the text lies on it"); titles are neon signs on chains.
  - **No fact twice on a screen;** show what matters now, the rest behind a tab. Space between groups.
  - **Capitals through `string.upper`** in the display letters: their small letters are odd little capitals.
  - The hero (crate, car, gun, person) must be seen in its true colours: `UI.StreetSet` holds DayNight's `STUDIO` light.
  - Sources: Roblox UI and UX design (create.roblox.com/docs/production/game-design/ui-ux-design), Xbox accessibility guideline 102 (learn.microsoft.com), Persona 5's designers on words that moved too much (siliconera.com, inverse.com), uxpin.com/studio/blog/game-ux.
- **Route through the shared UI modules.** `UI.Panels` owns HUD visibility and panel exclusivity; `UI.Effects` owns hover, click and close-button behaviour; `UI.Transitions` owns fades; `UI.Theme` holds the look; `Modules.CameraAuthority` arbitrates camera claims; `Modules.MenuFovBlur` reference-counts blur; `Modules.NotificationController` owns toasts. A new panel uses them; it does not rebuild them ([[Shared Code Extended by Attributes]]).
- **Clickable UI lives under the player's PlayerGui.** A GUI parented into the world is drawn but never hit-tested for the mouse; point a PlayerGui GUI at the world object with `Adornee` instead ([[Billboard and World GUI Traps]]).
- **Panel art is Figma-exported slices at 4x** via the REST `/v1/images` pipeline ([[Figma and UI Art Pipeline]]). **Titles are baked into the banner artwork**, so re-centring a title is an export change, not a layout property.
- **No GUI is cut** (developer, 2026-11-20 morning: "Ensure no GUIs is cut"): every button, label and outline fits inside its frame on PC and phone. The admin panel has cut buttons today; they wait for the planned GUI revamp ([[Open Items]]).
- **A GUI built at run time also exists in Edit** ([[Verify in Edit and by Screenshot]]).
- **No text may overlap or clip**, and no outline may be cut off. Measure with `AbsolutePosition` / `AbsoluteSize`, not with the arithmetic you intended ([[Verify in Edit and by Screenshot]]).
- **A layout owns what it stacks.** Never animate Position or Size of a child under a `UIListLayout` or `UIGridLayout`; animate a `UIScale` or a wrapper ([[UI Layout Traps]]).
- **Mind the Known traps** before any GUI change: `UIPadding` offsets children; a `CanvasGroup` does not fade its own `UIStroke`; `ZIndexBehavior` is per ScreenGui; `AnchorPoint` and `Position` must agree; `AbsolutePosition` sits below the top-bar inset. All in [[UI Layout Traps]].
- **Clicks must work on touch** (no hover-only action; a drag is not a click). [[Phones First and Keep Optimised]]

## Why

- `CLAUDE.md`: "Most historical bugs in this place came from five panels each reimplementing the same widget."
- [[FPS-Dialogue-Responses-Clickable-Fix]]: replies in a world-parented billboard were visible but dead to the mouse; two wrong theories (the weapon's mouse lock, drawing through walls) were tried first.
- [[FPS-Banner-Title-Centring-And-UI-Fades]]: "The titles are baked into the plate artwork, so centring them is an export change, not a layout property."
- [[FPS-Figma-UI-Bugfix-Pass]]: two panels had `ClipsDescendants = true` and cut off the banner overhang where the title sits.
- [[Close-Button-Unified-With-Robbery]]: the close button was unified across both places through the shared effect code.

## How to apply

- Before a GUI change, read [[HUD and UI Shell]] and the panel's own system note.
- After it: read back `AbsolutePosition`, `AbsoluteSize`, `AbsoluteCanvasSize` for every touched element, and screenshot when the viewport renders ([[Screen Captures]]).

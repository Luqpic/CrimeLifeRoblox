---
type: system
tags: [system, ui, hud, comic]
updated: 2026-12-24
sources: ["developer messages 2026-12-23", "docs/superpowers/specs/2026-12-23-comic-gui-design.md", "Art/GUI3/concepts/raw/comic_3.jpg"]
---

# Comic GUI Kit

**Skills:** `roblox-ui` (load this for work here)

## What it does
The look and layout every CrimeLife screen shares since 2026-12-23, "Getaway Comic": an inked comic page over a painted night street. The developer picked concept Comic 3 (`Art/GUI3/concepts/raw/comic_3.jpg`) and "Tilt + 3D stage", then asked to "Apply what we did [on the crate screen] but for all the other GUIs to synchronise the styling and layout of all GUIs". The crate screen is the reference: copy it before inventing anything.

## The two kinds of screen
1. **Full screen menu** (crates, weapons, store, garage, crew, profile): a place, not a window. The painted street fills the screen, one real 3D thing stands in the lamp's light in the middle, and the controls are paper pages tilted in 3D round it:
   - top left: the name as a neon sign hanging on two chains (`C.title(gui, text, colour)`: Crates Pink, Weapons Sky, Store Gold, Garage Orange, Crew Lime, Profile Purple), then the tabs right of it (`C.tabs`: the shown one `TabOn`, the rest `TabOff`)
   - top right: ink chips for cash and other money (`C.wallet`), then the X on a red road sign (the only X)
   - left page: what you are choosing from, or what it is (`C.page(gui, "Left", "Left")`)
   - right page: what you can do, the main action the biggest and gold (`C.page(gui, "Right", "Right")`)
   - under the 3D thing: its name in big white letters with an ink outline (slot like the crates' `CrateName`)
   - bottom: a strip of comic cards (`FanCard` rim over a `FanFill` tinted with the rarity or category colour)
2. **Window** (puzzles, dialogs, map, admin, cards): the kit draws it. `UI.KitMap` gives the frame `"Paper"` with `win(...)`: a paper page with an ink line, the title on a neon sign at the top left corner, the road sign X on the top right corner. Inside: `Card` / `Well` panels, ink chips, gold / lime / red / navy buttons.

## Where it lives
- `ReplicatedStorage.UI.Kit` (`PIECES`: every picture with its size and slice; `Kit.window`, `Kit.skin`, `Kit.text`) and `UI.KitMap` (which piece each element wears, per ScreenGui). Art source: `tools/guikit/ui3.py` -> `out3/`, ids in `out3/roblox_ids.json`.
- `UI.TiltStage`: slots and tilted pages (read its header). `UI.Lively`: hover, press and gamepad lift for page buttons. `UI.InkWipe`: the ink that covers the screen going in and out. `UI.StreetSet`: the painted street, the paper border, the ink line round 3D things and the studio light. `UI.StreetStage`: a ready scene (street, lamps, camera, one 3D thing) for a menu with no stage of its own.
- `ServerStorage.BuildScripts.ComicBuild`: building blocks for a full screen menu (read its comments); `BuildCrateStreetGui` is the worked example; `FreshModules` runs a build with uncached modules.
- Worked example at run time: `Gacha.CrateStreet` (pages), `StarterGui.CrateGui.CrateController` (flow: open, wipe, close), `Gacha.CrateStage` (a menu with its own stage).

## Rules
- **Units.** Everything on a page is in units: 1180 x 600 fit any screen (at 16:9 it is 1180 x 664). A slot has `Units`, `At` and the other attributes in `TiltStage`'s header. An image's slice, a stroke's thickness and a text cap carry their size in the `Weight` attribute, never by hand.
- **Letters:** Luckiest Guy, white with an ink outline (`Color3.fromRGB(11, 10, 23)`) on colour and pictures; plain ink, no outline, on paper (`C.word` and `Kit.text` do it by themselves). Capitals through `string.upper`. No text under 24 units on a page and none under 14 px anywhere (a small phone is 0.565 px a unit). Nothing clipped, cut or overlapping; long names shrink inside their box.
- **Colour jobs:** gold = the main action and cash, lime = confirm or ready, red = danger, police and close, sky = selected and information, grape = Robux and epic, navy = the rest. Cash always shows the coin icon (`Icons.Cash`), never `$`.
- **Every button answers:** `Lively.bind` on pages, `UI.Effects.bind` / `bindClose` in windows. The sounds come with them. `Lively.rest(page)` when a page leaves.
- **Phones first:** on touch and gamepad the same pages lie flat (TiltStage does it). Touch targets 44 px or more. Check 844x390 and 667x375 as well as PC.
- **Gamepad:** the first button is selected when a menu opens (see `CrateStreet.padTo`), B closes through `UI.Panels`.
- **`UI.Panels` owns the screen** (`Panels.opened(name, close, gui)` / `Panels.closed(name)`): one menu at a time, the HUD hidden, the cursor free. In and out through `InkWipe`, never a cut.
- **Edit is the truth:** the ScreenGui is built in Edit by a re-runnable `Build...Gui` script and stays in StarterGui, switched off. Nothing of the old screen is left behind.

- **Light:** while a street is up (`Lighting` attribute `Streets`, counted by `StreetSet.new`), `DayNight` holds its `STUDIO` look: bright, neutral, the same at any hour and in rain. Lamps are soft (about 1.6 over, 0.35 in front; weapons 1.2, store 0.9); brighter burns faces and paint out. The blue side lamps are 0.8 on the stages and 0.6 in the garage: at 2.2 they turned teal paint cyan and cash grey.
- **A place for every menu** (developer, 2026-12-24: "each menu have their own background similar to teh crates menu with a spotlight, same accent and color but different objects"): `StreetSet.new(..., { place = "Garage" })` shows `Kit.PIECES.GarageA` and `GarageB`; `StreetStage.open(who)` passes its own name; no pictures under that name = the crates' street. Crates: the street; Weapons: a warehouse alley; Store: a bank with its vault open; Garage: a workshop yard; Crew: a hideout; Profile: a police station. Every picture is 1376 x 768 (two halves of 688) with its pool of light at 0.515, 0.625, nothing in the pool, the lower third empty, no letters. Pictures and prompts: `Art/GUI3/scene`.
- **Clean and readable:** [[GUI Rules]] has the list. One bright action, one lit pick (`C.glow`), nothing behind words.

## The crates
`Gacha.StageCrateStandard` and `StageCratePremium` (2026-12-24, Sculta and Blender, 1:1 with `Art/Props/Crates/ref`): Body and Lid with shade, occlusion and ink painted on one texture, BodyInk and LidInk = the thick outer line as a shell turned inside out (only its far side draws), welded on. Built by `BuildScripts.BuildStageCrates` from the uploaded models 102553953750024 and 115330349017063 (`Art/Props/ids.json`); sources and compare pictures in `Art/Props/Crates`.

## Traps
- **A `UIScale` scales a `UIStroke` by itself** (measured 2026-12-24) and a 9-slice's `SliceScale` too, but not a `TextSize` cap. So `TiltStage` sets both to their plain `Weight`; scaled twice, tilted pages had 1.4 times heavy letters and rims and small phones thin ones.
- A new picture logs "No asset content representation found ... do_not_fallback_to_baseline" in Studio and still draws: harmless.
- A `SurfaceGui` page's part needs `CanQuery = true`, or its buttons feel no hover and no click (TiltStage does it).
- An `AlwaysOnTop` world GUI never shows in a Studio capture.
- `UITextSizeConstraint.MaxTextSize` is in final pixels, not scaled by a `UIScale`, and Roblox draws no letter above 100 px. Hence `Weight` and TiltStage's `TEXT_MAX`.
- Pages must be placed again when the camera's lens moves (`MenuFovBlur`, a cinema ending), or they come back too big: TiltStage's `step` does it.
- A `Highlight` shows through a clear part with a picture on it: remove the ink line of a thing that goes behind 3D cards.
- `UI.Effects.bind` captures a button's size when bound; pages that resize their buttons use `Lively` (its own `UIScale`).
- `KitSkinner` restyles every text in a GUI listed in `KitMap`. Letters drawn by a builder carry the attribute `KitSkip`.
- Studio's command context caches required modules: build and skin through `FreshModules`.

- On a notched phone the painted plate is `StreetSet`'s `NOTCH` (1.15) wider, or it ends short of the screen's sides.
- A crew page lifts its right page 20 px off the edge and 6 down, the store its cards 12 up: on a phone the bottom strip covered the buttons.
- **The hanging sign on a short phone (2026-12-24):** Roblox's buttons (58 px) push the sign down over the left page. `TiltStage.layout` moves a page with the slot attribute `Clear` (units of its top the sign may cover) below the sign's end (`Low` on the slot Title). Set it on a page that starts with bare text (crew: 24); a page with a coloured header may sit under the sign. Test on the Galaxy A06 view (705 x 338): it is the tightest.

## Related
[[HUD and UI Shell]], [[GUI Rules]], [[UI Layout Traps]], [[Phones First and Keep Optimised]]

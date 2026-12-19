---
type: batch
tags: [batch, ui, ux, revamp, design-system, claude-design]
updated: 2026-12-19
sources: ["The developer's request and three picker rounds, 2026-12-19 afternoon: [[2026-12-19 Complete UI UX Overhaul]]", "Claude Design canvas CrimeLife UI Overhaul: https://claude.ai/artifact/AWyChKtGotw5Ty1odyAreN", "Studio MCP session 2026-12-19 (Crimelife city .rbxl, Studio id 8918f2f9)"]
---

# 2026-12-19 UI Overhaul: Midnight Candy

## Asked for
"A complete UI/UX redesign and overhaul of Crimelife ... vibrant, colourful, playful AAA-quality game UI designed for a younger audience": audit every GUI first, study the four reference sheets, design in Claude Design first (system, every screen and state), then build and test in Roblox; images over stacked shapes; consistent spacing; phones, tablets, console; motion; keep every function. Picks: midnight navy + candy, Luckiest Guy + Fredoka One, icons and mascot/logo as Google Flow prompts, wordmark CRIMELIFE + raccoon bandit mascot, build straight through, save after each part, park old UI until sign-off, emulator on a phone, Mac unlocked. Full prompt: [[2026-12-19 Complete UI UX Overhaul]].

## What changed
**Audit and design (Claude Design canvas "CrimeLife UI Overhaul", https://claude.ai/artifact/AWyChKtGotw5Ty1odyAreN)**
- 01 Design system "Midnight Candy": colour jobs (yellow cash and main action, lime confirm, cherry danger and police, sky info and navigation, grape premium and rare, silver locked), surfaces (ink #0A1030, night, panel, card, mist), type scale, every component in its states (hover 1.06, press 0.92, disabled silver, premium grape), spacing, one motion clock, input rules.
- 02 GUI audit A to Z: 47 run-time PlayerGui GUIs (33 built by scripts), 10 world billboards, every prompt, 120 world SurfaceGuis (signage, kept), 12 templates; each with its owner script and its fate. Gaps found: no loading screen, settings hidden on the player card, no gamepad selection anywhere, 9 GUIs on fallback fonts (Legacy Arial, Montserrat, Roboto Condensed, Gotham), TImeScripts dead.
- 03 HUD PC, 04 phones/tablets/console, 05 windows (Store, Weapons, crate reveal, Profile, Settings), 06 moments (loading, taken down, busted, tutorial, world GUIs, logo and mascot). Boards use the real uploaded pieces (9-slice CSS of the game art), not look-alikes.

**Art: `tools/guikit/ui2.py`** (63 pieces, same names as `UI.Kit.PIECES` plus new colours: Chip, Burst, Sky/Grape/Red/Lime/Gold buttons, pills, squares and rounds, four new ribbons, FillGrape). The CrimeLife cut: diagonal top-left and bottom-right corners, inside the 9-slice corners so any size keeps the shape. Ink outline 5, chunky lip, gloss band, corner glint. Rendered at 4x with headless Chrome Dev, cut by `crop.py ui2` into `tools/guikit/out2/`, uploaded with `upload_image` (localhost:8791), ids in `tools/guikit/out2/roblox_ids.json`.

**Studio**
- `UI.Kit`: new PIECES ids; `Kit.DISPLAY` Luckiest Guy on every pressable or title piece (buttons, pills, tabs, tags, ribbons, squares, rounds, window titles, `KitDisplay`), Fredoka One on numbers and body; `Kit.fitText` (display words shrink to their box, never under 14 px; `KitFitOn`); ink #0A1030, text outline 2; `Kit.retheme` turns the retired lime accent #CBF23C into cash yellow; lip shifts measured on the new art; no side padding under 30 px wide, no vertical padding on short boxes; `KitBodyText` keeps a piece's words in Fredoka.
- `UI.KitMap`: colour jobs (STORE yellow, CRATES grape, Robux buttons grape, ribbons per window: crates grape, profile sky), cash readout is a Chip, window ribbons centred on the window's top edge, minimap pins are icon-only round buttons.
- `UI.HudLayout` (new): one owner of where each HUD piece rests, from the safe area (a hidden CoreUISafeInsets probe, `HudLayoutRef`): player plate top left, crew strip under it, the rail centred between the plate and the weapon card (wraps to columns on short windows), stars top centre, minimap top right on every device, stamina over the hotbar, weapon card bottom left, toasts bottom right (touch: top right under the minimap). `changed` fires on device, viewport and safe-area changes. Studio test switch: player attribute `DebugTouchLayout` true (touch) or false (PC).
- `HudTouchLayout` lays out every device: PC rail in the colour-job order (STORE, WEAPONS, CRATES, GARAGE, CREW, PROFILE, SETTINGS, ADMIN), touch MENU with a 4 x 2 labelled grid on a kit panel; the settings gear is made here; the cash chip is placed and dressed (coin, amount, no CASH caption).
- Placed from `UI.HudLayout`: `LevelingHud` (badge + bar into the plate, hexagon badge number), `CityMapController` (minimap top right, scales with the HUD), `GuiController` (weapon card at the safe bottom left, HUD scale), `WantedHud` (stars top centre), `CrewStrip`, `NotificationController`, `StaminaHud` (over the hotbar), `HeistClient` (`CARD_TOP` 92 to 50, under the stars).
- `SettingsController` (new): SETTINGS window behind the gear: GORE toggle, COMBAT, AMBIENCE, MENU volume and CAMERA SHAKE sliders (two columns), SOUND CREDITS page; same remotes and saved attributes (SetGore, SetVolume). `PlayerCardController`: the card's own SETTINGS button opens it; the old sliders, credits panel and GORE button there are gone (one place for settings).
- `UI.Panels`: gamepad: a window opens with its first button selected in a yellow ring (`PlayerGui.SelectionImageObject`), B closes the open window through its own close path; `Panels.opened(name, close, root?)`.
- `UIScaleController`: fits each window to its own ScreenGui's safe area; adopts a `ResponsiveScale` carried by an Edit copy (CrateGui had a baked 0.923 and ran 1033 px wide on a 749 px phone).
- `DeathScreen`: the kit's red ribbon (sky for BUSTED), skull badge (key for a bust), Luckiest Guy title, mist roast line; same sequence.
- `ReplicatedFirst.LoadingScreen` (new): night sky and skyline, CRIMELIFE wordmark (Flow logo slot `LOGO_IMAGE`), mascot slot `MASCOT_IMAGE`, yellow progress bar (game load, then the HUD), rotating tips, lifts away. Studio hold: the script's attribute `HoldInStudio`.
- `CrewFightGui.Hint` (How to play) rebuilt to board 06: lime ribbon, three icon rows, GOT IT.
- `UI.PromptUI`: midnight navy plate, ink rim, yellow hold fill. `StoreController`, `WeaponaryShopController`, `CasinoClient`: the lime accent is cash yellow. `HudButtonEffects`: the click bounce returns to the live position; binds the gear. `KitSkinner`: skips `LoadingScreen` and `HudLayoutRef`.
- Parked (ServerStorage.UIOverhaulParked, delete on sign-off): `TImeScripts` (disabled, no owner).
- Edit copies laid out like Play (Edit is the truth); Edit camera on the spawn plots.

## Round 2 (2026-12-20, "continue")
- Screenshot pass at the new 1083 x 679 window (PC layout): Garage, Crew, City Map, Profile, crate reveal, busted, level-up toast all match the boards.
- Fixed: 45 labels still in the retired limes (#CBF23C, #B7F03A, set by controllers at run time: garage prices, map ROUTE/OPEN, crate buttons): `Kit.retheme` now maps them live (a number to cash yellow, a word to the new lime #A4EC3C) and follows later colour changes; 0 visible old-lime texts after. The SETTINGS button on your own profile card was invisible (cloned mid entrance fade, it copied transparency 1): made before the fade. City Map people chips ("ILLEGAL SUPPLIER" ran under its icon in Luckiest Guy): Fredoka One (`KitBodyText`). The minimap MAP M hint clipped: 120 x 30, Fredoka. The rail's gear carried the garage copy's hidden word CAR: SETTINGS. Weapon category tab icons fill their tab (were 26 x 16 on a phone).
- Built from board 01/03: the cash readout counts up or down in 0.6 s with a pop and a yellow (gain) or cherry (spend) flash (`CashHud`, measured 36 steps 1,700 to 800); the weapon card's count pulses cherry at 20 % of the magazine or less (`GuiController:lowAmmo`, seen at 2 / 15). The crate reveal already had rarity-coloured spinning rays (`startRays`), so no second sunburst was added.
- Verified: busted screen on screen (sky ribbon, key, "Caught red-handed. Fine paid."), level-up popup and toast, clipped-text sweep 0, city 569 / 569, heist 792 / 0. Saved to the local file.

## Decisions
- One shared HUD layout module instead of each piece measuring its neighbours (the minimap used to follow the cash display, the card followed the minimap). [[UI and HUD Decisions]]
- The CrimeLife cut (two diagonal corners) is the button and tag shape; windows keep round corners.
- Display face only where words are pressed or read as a title; numbers and sentences stay Fredoka One (readable small on phones).
- Settings get their own window; the profile card is the profile only.
- Minimap pins show the place's logo only; the full map keeps the words.
- Robux is grape everywhere; in-game cash is yellow everywhere.

## Asset sources
All kit art drawn fresh as SVG in `tools/guikit/ui2.py` from the four reference sheets' style (nothing traced), uploaded to the developer's account. Icons: the developer's existing Google Flow set (`UI.Icons`); the new icons, the logo and four mascot poses are Flow prompts in the report. Nothing from the Creator Store or Blender.

## Statement check
- "Audit ALL existing GUIs before designing": board 02, read live in Edit and Play.
- "Study ALL provided reference images": the four sheets copied to the vault, described in the prompt note, shown on board 01.
- "Use Claude Design to create the actual designs first": six boards before Studio; every Studio change traces to a board.
- "Creative freedom with layouts": new HUD composition (plate, rail, top-centre heat column, minimap top right), Settings window, tutorial card, loading screen.
- "Vector/image assets over primitives": every frame, button, bar, badge, ribbon and toggle is a kit image; the loading screen's skyline and the gamepad ring are the only primitives (simple shapes, allowed by the request).
- "Consistent spacing, alignment, proportions": safe-area slots from one module; a sweep of every enabled GUI in Play read 0 clipped texts.
- "Preserve existing game functionality": city 569 / 569, heist 792 / 0 (same as before).
- Developer Statements: no GUI cut (sweep), every frame blurs (Settings raises MenuFovBlur), transitions not cuts (pop, slide, lift), phones not crowded (MENU fold, round minimap, toasts off the thumbs), an X on every window (Settings has one), text centred and padded, no dash punctuation in new text.

## Verified
Play on the developer's phone emulator (749 x 381): phone HUD row (MENU 9,9; badge 60,9; cash 104,11; XP bar under it; minimap 629,10 round), PC layout through `DebugTouchLayout` false (rail wraps to 3 columns on this short window; plate; minimap top right), How to play card (all texts fit, Luckiest Guy ribbon), STORE, WEAPONS and CRATES windows fitted on screen with ribbons centred (screenshots), SETTINGS (opens from the gear event, 0 clipped, slider writes VolCombat, B closes it and the HUD returns), death screen (red ribbon, skull, title fits, screenshot), loading screen (wordmark, bar, tip; screenshot), clipped-text sweep of every enabled GUI: 0. Tests: city 569 / 569 (temporary Script, 36 s), heist `RunAll` 792 / 0.

## Not verified
A real tablet (read-back only); a real gamepad (B and the selection ring through keyboard input, not a pad); a 2-player session; the admin panel by screenshot (skinned, no clipped text in the sweep). (Round 2 saw a 1083 x 679 desktop-size window, busted, a real crate roll, Garage, Crew, City Map and Profile.)

## Left open
- The Flow logo, four mascot poses and the new icons (prompts in the report): set `LOGO_IMAGE` and `MASCOT_IMAGE` in `ReplicatedFirst.LoadingScreen`, the mascot in the tutorial card's slot.
- Delete `ServerStorage.UIOverhaulParked` after the developer's sign-off.

## Links
[[2026-12-19 Complete UI UX Overhaul]] · [[HUD and UI Shell]] · [[UI and HUD Decisions]] · [[Death Screen]] · [[Notifications]] · [[City Map and Navigation]] · [[Player Card]]

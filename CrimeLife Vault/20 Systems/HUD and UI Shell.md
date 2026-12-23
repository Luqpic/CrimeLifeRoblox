---
type: system
tags: [system, ui, hud]
updated: 2026-12-23
sources: ["70 Batches/2026-11-17 Known Issues Pass.md", "70 Batches/2026-11-17 Police and Wanted.md", ".superpowers/sdd/2026-11-17-police-and-wanted/task-4-report.md", "CLAUDE.md (Instance tree, Systems, Known traps)", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-1to1-Image-Export-And-Font-Fix.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass.md … Pass-5.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Quest-Overflow-And-Dead-Code-Removal.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Shop-Polish-And-Denied-Feedback.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/Close-Button-Unified-With-Robbery.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Banner-Title-Centring-And-UI-Fades.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-UltimateUIPack-Effects-Integration.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/Shared-UI-Effects-FOV-Blur-And-Sounds.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/Notification-Card-Fix-And-Weapon-HUD-Move.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/Notification-Blank-Card-ZIndexBehavior.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-4-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-4-review.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/progress.md", ".superpowers/sdd/2026-11-18-open-items-pass/task-6-report.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# HUD and UI Shell

**Skills:** `roblox-ui`, `roblox-architecture`, `roblox-audio` (load these for work here)

## What it does
The frame every screen sits in: the five HUD buttons (weaponary, player card, quests, cash shop, gamepass), panel exclusivity, HUD hide while a panel is open, menu blur, shared hover/click/close-button behaviour and sounds, fades, responsive scale, and the Figma-exported art (icons, baked banners). Shared with the Robbery place by byte-identical modules so the two can be merged.

## Where it lives
- `ReplicatedStorage.UI.Panels`: panel exclusivity, `HUD_GUIS`, `setHudHidden`, `current()`, `onChanged(callback)`.
- `ReplicatedStorage.UI.Effects`: hover / press styles, `CLOSE_IMAGE`, `CLOSE_SIZE`, `bindClose()`. Byte-identical with the Robbery copy.
- `ReplicatedStorage.UI.Sounds`: `bind`, `CLICK_SOUND_ID` (`rbxassetid://8816939097`), `denied()` (`rbxassetid://138405257788302`).
- `ReplicatedStorage.UI.Transitions` + `StarterPlayer.StarterPlayerScripts.UiTransitionBinder`: fades. Same module as the Robbery place.
- `ReplicatedStorage.Modules.MenuFovBlur` (reference-counted blur + FOV pull, see [[Camera Authority]]).
- `StarterPlayer.StarterPlayerScripts.HudButtonEffects`: one binder for all five HUD buttons.
- `StarterPlayer.StarterPlayerScripts.UIScaleController`: gives each `ScreenGui` a `ResponsiveScale` `UIScale` (`MAX_SCALE = 1`) unless it ships its own.
- `ReplicatedStorage.GuiTemplates.*`: panel templates (WeaponaryShop, PlayerCard, QuestLog, DeathScreen, Notification, WeaponCard, EnemyGUI, ...).
- `StarterGui."Custom Inventory"`: the HUD button column and hotbar ([[Inventory and Hotbar]]).
- `ReplicatedStorage.Blaster.Scripts.GuiController`: ammo / weapon-name HUD (desktop: middle-right).
- City, `ZIndexBehavior = Sibling` (one line after `Instance.new("ScreenGui")`, each script marked `CityMergeDeviation`): `StarterPlayerScripts.PromptUiController`, `AdminLevelController`, `DamageDirectionIndicator`, `ReplicatedStorage.UI.CashBurst`. Audit: `CityMerge/phase2b/zindex-audit.md`; tool: `CityMerge/phase2b/paint-order.luau`.
- City, 2026-11-17: `StarterPlayer.StarterPlayerScripts.WantedHud` builds the `WantedHud` star meter in code ([[Police and Wanted]]).
- Robbery place: `StarterPlayerScripts.UiButtonEffects` (focus mode), `Modules.PropertyAuthority`, `Modules.CameraAuthority`.

## How it works
- **One panel at a time.** Each panel hands `UI.Panels` its own close function; opening another calls it, so the panel closes through its own code path. Opening any panel hides `Custom Inventory`, `StaminaGui`, `LevelingGui`, `BlasterGui`, `ReticleGui`, `BlasterTouchGui` and restores each to its prior value (the blaster GUIs are per-equip, so never restored blindly to `true`). Exit is the X.
- **`Panels.onChanged`** fires on every open/close and once on subscribe. Subscribers: player nameplate prompts ([[Nameplates and Billboards]]), the notification queue ([[Notifications]]).
- **Close buttons:** one 36x36 `ImageButton` on the shared Figma slice via `Effects.bindClose()`; hover grows 36 to 39.6 with one hover sound, click sound on press. Call sites: PlayerCard, QuestLog, CashShop, GamepassShop, WeaponaryShop, AdminLevel.
- **HUD buttons:** `HudButtonEffects` reproduces the UltimateUIPack motion (hover 1.1, click bounce) plus `Sounds.bind`; base size/position captured once at bind time. Per-button scripts cannot live in `Custom Inventory` (restricted `Capabilities`).
- **Menu blur:** every menu raises/lowers `MenuFovBlur`, reference-counted so closing one of two open menus does not drop the effect: WeaponaryShop, PlayerCard, QuestLog, CashShop, GamepassShop, the admin panel and (since 2026-11-30) the crate screen from their controllers; the puzzles through `UiButtonEffects.watchModal`. A menu handing over to another acquires the blur before `Panels.opened` closes the first, so it never flickers. [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]
- **Fades:** `UiTransitionBinder` fades the HUD chrome and the four panel frames; combat elements fade faster than chrome.
- **Art:** Figma `iRetcvpbMMD190DJA9Mwrm`, page "02 · Redesign", exported via REST `/v1/images` at 4x. Icons whitened so `ImageColor3` can tint them (accent `#CBF23C`). Panel titles are baked into banner images in real Archivo Black; re-centring a title is a re-export.
- **Fonts:** only the Roblox catalogue resolves; Archivo/Barlow do not. Dynamic Archivo Black -> `Montserrat Heavy`, Barlow Semi Condensed 600/500 -> `RobotoCondensed SemiBold/Medium`.

## Puzzles in `UI.Panels` (city, 2026-11-18)
- The heist modals register with `UI.Panels` through their owners, each with a closer that is its own X path and calls `Panels.closed`: `HeistClient` (duffel upgrade dialog: its slide-out, registered once; safe keypad: `closeSafeGui`; lockpick: `exitLockpick`, which also tells the server) and `WordScrambleClient` (word scramble: `exitWordScramble`; hack code: `closeHackCodeGui`). Opening a city panel mid-puzzle closes the puzzle like its X; the HUD and star meter hide while a puzzle is open; heist cards queue behind it. A closer must be declared before the `Panels.opened` call that uses it (a forward use passed nil, caught and fixed in the Task 6 fix round: B over the scramble opened the shop with 0 server exits, now 1).
- The safe keypad releases the text focus of each digit box on close (it kept `Digit1` focused after a seal, death or panel close). A real-keyboard check is still open.
- `LevelingHud.placePopup`: the popup's scale follows the heist HUD's `UIScale` (`fullScale = heistScale / levelingScale`, the small-screen fit clamped to it); a `ViewportSize` change while the popup is shown (hold and fade) places it again; the camera is followed as `WantedHud` does. At 1100 x 679 the popup is (370, 262) 360 x 90, scale 1, overlapping nothing; 844 x 390 is computed (256 x 64, scale 0.71).
- `UIScaleController` caps every scale at 1 (`MAX_SCALE`), read back 1.000 on `LevelingGui`, `HeistHUD`, `HeistModals`, the shops and the puzzles; `NotificationGui` and `WantedHud` own a `UIScale` 1.000. So `LevelingGui` is never raised above 1; the ratio only matters below the fit (a viewport under 447 px wide shrinks `HeistHUD`, under 383 px `LevelingGui`).

## The star meter (city, 2026-11-17)
[[2026-11-17 Police and Wanted]]. `WantedHud` (LocalScript) builds a ScreenGui in code: `ZIndexBehavior = Sibling`, `ResetOnSpawn = false`, `ScreenInsets = CoreUISafeInsets`, its own `UIScale` of 1 (so `UIScaleController` leaves it alone).
- A 148 x 36 `UITheme` plate (`Color.panel` at 0.15, `UICorner` 8, `UIStroke` in `Color.line`) with five U+2605 text glyphs in `UITheme.Font.Display`: filled `Color.gold`, empty `Color.muted` at 0.55. No star slice exists and nothing was uploaded.
- Each star is a `ClipsDescendants` frame whose width maps the fraction over the glyph's ink: `round((24 - ink) / 2 + fraction * ink)`, ink = measured `TextBounds.X` (16.5).
- While `WantedSeen`: the stroke turns `Color.danger` and pulses (transparency 0.8 to 0, thickness 1 to 2.5). While `WantedDraining`: the next star to go blinks. Hidden at 0 heat and while a `UI.Panels` panel is open.
- Position: top centre, `(0.5, +160, 0, 6)` left-anchored (desktop: right of the heist column, clear of the chat bar); when the viewport's smaller side is under `Blaster.Constants.UI_SMALL_SCREEN_THRESHOLD` 500, `(0.5, -160, 0, 6)` right-anchored (clear of the heist cards). Re-placed on every `ViewportSize` change and on a camera swap (nil-safe `CurrentCamera`).
- Measured at 1080 x 659 during a real robbery: 0 overlaps with 40 drawn elements and 98 heist and HUD elements; 844 x 390 computed, not measured. From the fifth simultaneous heist card at 1080 wide, the cards reach the meter (computed).

## Admin panel and new touch buttons (2026-11-20)
The admin panel (`AdminPanelGui`, F2) and its HUD button (`AdminHudGui`, a 76 x 76 button at the Custom Inventory column's next slot, -459, scale copied from the column's `ClusterScale`, hidden while any panel is open) are delivered by the server to role holders only ([[Admin Panel]]); the panel registers with `UI.Panels` and raises `MenuFovBlur`. New touch buttons: the roll button (`UDim2.new(1, -288, 1, -84)`, 56 px, [[Character Movement and Animation]]) and VIEW and SWAP (64 x 64, ReloadButton style, [[Weapons and Blaster]]); the touch fly UP and DOWN sit top-right while flying. All computed at 844 x 390, none seen on a device ([[Open Items]]). The old "Admin: Set Level" panel and `AdminLevelGui` are gone.

## Extend it
- A new panel: register with `UI.Panels` (its own close function), use `Effects.bindClose()`, raise `MenuFovBlur`, route camera through [[Camera Authority]]. Reuse `WeaponCard` for card templates (cosmetics spec).
- A new `ScreenGui` built with `Instance.new`: set `ZIndexBehavior = Sibling` explicitly. To flip an existing one, measure its paint order under both modes first (`CityMerge/phase2b/paint-order.luau`) and flip only when the order is equal.
- Keep `UI.Effects` / `UI.Transitions` byte-identical across both places; change both or neither.

## Watch out
- `UIPadding` offsets children as well as text; give a button a `Label` child instead (cost two passes on the shop's price pill).
- A template's property values are the clone's resting state. Anything that fades needs its hidden state asserted in code for every sub-element (death scrim, dialogue plate, level-up popup twice).
- A `CanvasGroup`'s `GroupTransparency` does not fade its own `UIStroke`.
- `ZIndexBehavior` is per `ScreenGui`. In the city since 2026-11-15 `NotificationGui`, `PromptUiGui`, `AdminLevelGui`, `DamageDirectionIndicator` and `CashSpendBurst` are `Sibling` (paint order measured equal). `DeathScreenGui` joined them on 2026-11-18 after its `TextContainer` was renumbered 5 to 2 ([[Death Screen]]). Still `Global`: `CashShopGui`, `GamepassShopGui`, `WeaponaryShopGui`, `QuestLogGui` and `Custom Inventory`, because `Sibling` would change their order (swapped pairs 233, 51, 609, 2, 123 in the 2026-11-15 audit) ([[Open Items]]). `Freecam` was not measured.
- `PromptUiController` restyles a streamed-in prompt (checked 2026-11-18): a non-persistent prompt that the server leaves at `Default` held Style Custom on the client (28 client prompts), the client dropped it when the character was moved 1,722.7 studs away (8 prompts after 12 s), and on return to 5.41 studs with line of sight it was back with Style Custom while the server still read Default (29 prompts, all Custom) and `PromptUiGui` held an enabled `PromptUI` billboard adorned to it. No change was needed. Test from a spot with a clear line: at 6.0 studs the camera ray hit `Bar+Stage.Part107`.
- A `ScreenGui` with no `UIScale` of its own gets scaled up by `UIScaleController` on wide viewports.
- Images lazy-load: `IsLoaded = false` on a hidden GUI is not a bad asset id.
- `multi_edit` `replace_all` has reported success while under-applying, in both places; grep for the inserted text after editing.
- `ReplicatedStorage.UI.Theme` was dead code and was deleted on 2026-09-18 (its asset registry survives in the Figma change logs). Styling lives on instances.

## The minimap and the guide card (2026-11-30)
[[City Map and Navigation]]. The minimap (`StarterGui.MinimapGui`) sits bottom left just above the cash display at the HUD's ClusterScale (top right on touch); the bottom right belongs to the notification stack. The full map registers with `UI.Panels` as "CityMap" and uses `MenuFovBlur` like every menu. The first-score card is the first row of `QuestTracker` (220 x 128, wraps its lines).

## Pop and fade, the HUD slide, CRATES, Edit copies (2026-11-30)
[[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]].
- **Pop and fade:** `UI.Transitions` binds take `opts.pop` (the frame): it grows 0.92 -> 1 with a Back overshoot while fading in (0.22 s) and shrinks back while fading out (0.15 s); `Transitions.pop(frame, shown)` for panels built per open (PlayerCard). Bound with pop: the four shops (UiTransitionBinder), the crate screen and the city map (their controllers), the admin panel, the player card, the puzzles (watchModal). Fade only: the minimap, the ADMIN button, HackCodeGui (its frame has its own UIScale).
- **Resting look:** read again at each open and close, but only while no fader holds the tree faded or mid-fade (`alphaOf`, `busyUntil`); a finished close sets the hidden tree back to rest; a direct set cancels the tree's running tweens; children added while hidden keep their own look ([[UI Layout Traps]], [[Tween and Render Traps]]).
- **HUD slide:** `HudButtonEffects` slides the column buttons and the cash off the left edge and the hotbar down while a `UI.Panels` panel is up (0.22 s, with the fade), back after; a click bounce stops when the slide starts.
- **CRATES:** `Custom Inventory.cratesButton` at the column's top slot (-459), icon image 93508506483480 (Creator Store "Open Box"); `CrateController` opens the crate screen and hides it for a player whose crates are closed. ADMIN one slot above (-547), or beside CRATES (x 115) where the column would not fit; it follows the column's scale changes.
- **Edit copies:** StarterGui holds Edit copies (attribute `EditPreview`) of the run-time GUIs (HUD captured in Play into `ServerStorage.BuildScripts.EditPreviewData`; shops, player card and weapon GUIs from their templates; panels off); rebuild with `require(game.ServerStorage.BuildScripts.BuildEditPreviews)()` after a HUD change (re-capture first for the code-built ones). `ServerScriptService.EditPreviewSweep` moves them to `ServerStorage.EditPreviews` at server start. They are previews: moving one does not move Play.

## GUI particles and coloured buttons (2026-12-01)
`ReplicatedStorage.UI.UiParticles` draws 2D particles for any GUI on its own top layer `UiFxLayer` (DisplayOrder 90): `burst(at, spec)`, `flash`, `rain`, `shake`, `trail`, `rarityBurst(at, rank 1..4, colour, scale, shakeTarget)`; positions come from `UiParticles.centreOf(guiObject)`. Pieces are kit images (`GlowSoft`, `Shockwave`, `Twinkle`, `Confetti1..3`, `Coin`, white ones tinted). `UI.Kit` makes text white on any gold, lime or red piece, both mirrored button text and labels laid on the piece (`onColour`). [[2026-12-01 Weapon Icons and Gacha Card Ring]]

## One HUD motion and page swaps (2026-12-01)
`UI.Panels` owns the HUD while a panel is up: every top-level piece of `Custom Inventory` (not its Inventory panel), LevelingGui (not the level-up popup), StaminaGui, WantedHud, QuestTracker, MinimapGui, AdminHudGui, BlasterGui, ReticleGui, BlasterTouchGui, HeistHUD (not the toast) and StealthVignette (not the vignette) slides past its nearest screen edge and fades together (`HUD_OUT` 0.24 s Quad In, `HUD_IN` 0.34 s Quint Out; a piece in the middle third only fades), with `Interactable` off while away. A HUD GUI made while away joins away. Code that places a HUD piece itself checks `Panels.hudAway()` first (the minimap, the quest column). `UI.Transitions.swap(from, to, dir)` moves between pages (36 px drift and fade, 0.26 s); `Transitions.refresh(root)` re-reads a tree's resting look. Ammo card: fixed 236 x 92 (`Blaster.Scripts.GuiController.BlasterGui` + `StarterGui.BlasterGui`), name on top, count and magazine on one baseline, the diagonal weapon icon behind (`WeaponArt`). Weapon images everywhere are the diagonal set `UI.WeaponIconsDiagonal`. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## Icons and their moves (2026-12-01)
`ReplicatedStorage.UI.Icons` maps a name to the uploaded Flow icon (since 2026-12-22 the gun-style set, `Art/GUIIcons2`; [[70 Batches/2026-12-22 New GUI Icon Set Logo and Mascot|2026-12-22 New GUI Icon Set Logo and Mascot]]). **A new icon:** add its subject to `Art/GUIIcons2/prompts.py`, one image per icon on magenta, `cut.py`, upload, add the id to `roblox_ids.json` and to `UI.Icons`. The logo and the raccoon are not in `UI.Icons`: `LOGO_IMAGE` and `MASCOT_IMAGE` in `ReplicatedFirst.LoadingScreen`, and `CrewFightGui.Hint.Mascot` (the picture is mirrored by a negative `ImageRectSize.X`). `UI.Kit`'s `PadlockBody` is the Locked icon. `UI.IconFx`: `place`, `bind` (hover 1.15 + the icon's move, press 0.82, release pop), `hover`, `flourish`, `react`, `swap`, `label(button, text, side)` (kit Tooltip in `IconTips`, DisplayOrder 60; right of the button, or `"above"` for tabs). `StarterPlayerScripts.IconFxBinder` wires any PlayerGui GUI by attributes: `IconName` on the ImageLabel, `IconStatus` (`cash`, `xp`, `keys`, `spray` react on change), `IconOnShow` (plays when it comes on screen), `HoverLabel` / `HoverLabelSide` on the button. Icons are never tinted. Code that sets these after the GUI is on screen calls `IconFx.bind` / `label` itself. Heist card rows (Timer, Duffel, Getaway), the eye bar (EyeClosed / EyeOpen) and the shop tabs are placed in code. [[2026-12-01 GUI Icons Placed and Interactive]]

## Phones, the weapon card and the STORE (2026-12-01)
- Touch (`UserInputService.PreferredInput` Touch; Studio: player attribute `DebugTouchLayout`): `StarterPlayerScripts.HudTouchLayout` moves the column buttons and ADMIN into `Custom Inventory.MenuTray` (a 2 x 4 grid under `MenuButton`, top left; folds on MENU, a button or a panel) and the cash readout beside MENU; PC puts every one back where it was. `CityMapController.placeMinimap` makes the minimap a 0.5 circle top right on touch.
- The weapon card (`Blaster.Scripts.GuiController`): PC bottom left on the minimap's left edge, 10 px above it, the minimap's width; slides in and out (`slide`); touch shows `BlasterTouchGui.Buttons.AmmoPill` above the fire button instead.
- Column slots: STORE -19, quests -107, card -195, weapons -283, crates -371, CAR -459, ADMIN -547 (`AdminPanelController.ADMIN_SLOT`, beside CRATES on short screens).
- `UI.Effects.bind` bounce reads the resting Position at the click; a hide resets Position only after a bounce. [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]

## Outline weight and Edit = Play sizes (2026-12-01)
Every sliced kit piece draws its outline at the HUD buttons' weight on screen: `UI.Kit.fitSlice` (inside `Kit.setImage`, so every skin, `Kit.set` swap and outside caller) sets `SliceScale = 0.25 x Kit.hudScale() / resting UIScales`, thinner only where the box is shorter than the piece's corners; measured on the resting size (Pop, HoverPop, TiltScale, FxScale, PopScale, IconScale cancel out), refitted in Play on resize and viewport change. `Kit.hudScale()` is the HUD column's formula, used by `HudClusterScale` too. The kit art is heavier (`kit.py` `OW` 5). The Edit GUIs carry Play's layout scales at the developer's viewport (column 0.629, crates 0.923, city map 0.862, minimap 0.75, garage 0.90, weapon card 0.699) and Kit reads the Edit viewport. Bars are at least 14 px tall to carry the rim. IconFx tips drop when their button slides out from under the cursor and read `HoverLabel` live. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## Panels, swaps, close X (2026-12-01 night)
`UI.Panels.hudPieces` walks every HUD ScreenGui (duplicates too) and the return brings back everything in `pieces`. `Transitions.swap` cancels a page's drift before putting it at rest. Kit Close art has room around the X. `UI.DragSpin` is the shared drag to rotate. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## Comic GUI and the HUD (2026-12-24)
- The six full screen menus are `*StreetGui`, see [[Comic GUI Kit]]. `UI.Panels` also sends away the day clock, the drive HUD (`GarageGui`), the crew strip and Roblox's own touch buttons (`ContextActionGui`, the dodge roll).
- `UI.Transitions.atRest` and the return of `UI.Panels` ask the tweens (`PlaybackState`), not the clock: after a long frame the minimap, the MENU tray and the crew strip used to stay blank for good.
- Touch: the crew strip steps aside while the MENU tray is open (`HudTouchLayout.setFolded`); it lay over PROFILE, CREW and GARAGE. Without Roblox's top bar the top buttons end left of the minimap (`HudLayout.barRow`).
- `DayNight` and `HudTouchLayout` wait for the day clock without a time limit: on a slow join it stood still or unplaced.

## UI 2.2 top bar row and Edit sync (2026-12-20)
[[70 Batches/2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync|2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync]]
- **Top bar row:** the clock is placed by `HudLayout.clockRight` right of the Roblox icons. STORE / WEAPONS / CRATES are placed by `HudLayout.topButtons` (150 x 44, shrink to fit, y -46 in inset space) in ScreenGui `TopBarGui`, which `HudTouchLayout.layoutTop` makes and fills.
- **Finding a HUD button:** use `HudLayout.button(name, timeout?)`, which looks in Custom Inventory or TopBarGui. Never `WaitForChild` on the inventory for a top button.
- **Order down from the top:**
  - the level bar (`HudLayout.levelBar`, as wide as the three buttons);
  - the stars (`HudLayout.stars`);
  - the robbery strip (`HudLayout.heistCard`).
- **Right side:** the cash under the minimap (`placeCash`) on every device; touch toasts under the cash. There is no crate medallion.
- **Crew strip:** `HudLayout.crew` puts it bottom left on PC and under MENU on touch (`setCrewTop`); the weapon card sits above it.
- **Centring labels:** `Kit.ink` / `watchInk` shift Luckiest Guy text down by `Kit.INK` (0.14) x its size, through the label's UIPadding. The `KitInk` attribute keeps it idempotent.
- **Loading screen:** `ReplicatedFirst.LoadingScreen` preloads every content id in the place plus those the scripts hold (as typed instances), shows SKIP after 15 s, and gives up at 120 s. It sets the attributes Assets and AssetsLoaded.
- **Edit sync:**
  - Real StarterGui GUIs get Play's layout copied onto them; run-time GUIs are `EditPreview` copies (LevelingGui, StaminaGui; HudTilesPreview went on 2026-12-22 with the MAP and SETTINGS tiles).
  - Edit-only `TopbarEditInset` paddings (58 px / the gui's UIScale) stand in for the top bar Edit lacks. `EditPreviewSweep` removes them at server start.
  - To re-sync after a layout change, see [[UI Layout Traps]] (UI 2.2 finds).

## UI 2.1 reference layout (2026-12-20)
- **Fonts:** `Kit.faceFor` / `Kit.font`: Luckiest Guy unless the text is a sentence (`Kit.isSentence`) or the label carries `KitBody`; TextBoxes Fredoka One. Follows Text / FontFace changes. World signs via `KitSkinner.watchSign`.
- **HUD zones (`UI.HudLayout`):** `topButton(i)` STORE / WEAPONS / CRATES; `tileSlot(i)` the labelled tiles under `ticket()` (one column since 2026-12-22, two only when the screen is too short); `minimap()` + `crateMedal()` top right; `plate()` bottom left (badge, bar, cash); `weaponCard()` above it; `perk(i)` and `toasts()` bottom right; touch: MENU tray (`HudTouchLayout`, raised by TRAY_Z over the cash), plate under MENU, toasts under the crate medallion.
- **Owners:** `HudTouchLayout` (top buttons, tiles, MENU, cash chip; makes settingsButton and mapButton), `HudFeatured` (ticket, crate medallion, perks; gui HudFeaturedGui), LevelingHud, CityMapController, GuiController, WantedHud, HeistClient (card from `heistCard()`), NotificationController, CrewStrip, StaminaHud. AdminPanelController keeps only the scale.
- **Windows:** `Kit.window(frame, colour, title, icon, { mode = "above" | "inset", height, close, hide, raise, width, top })`, from KitMap `win()`. One header bar per window, the square close on it. A window centred on its anchor moves down by half the bar's rise once (`KitHeaderShift`); UIScaleController fits with `HEADER_RISE` 52.
- **Hover:** `HudButtonEffects` scales a UIScale "HoverPop"; never tween a HUD button's Size or Position.

## UI 2.0 "Midnight Candy" (2026-12-19)
[[70 Batches/2026-12-19 UI Overhaul Midnight Candy|2026-12-19 UI Overhaul Midnight Candy]]; Claude Design canvas "CrimeLife UI Overhaul" (boards 01 to 06).
- **Art:** `tools/guikit/ui2.py` -> `tools/guikit/out2/` (63 pieces, ids in `roblox_ids.json`), same names as before plus Chip, Burst and Sky/Grape/Red/Lime/Gold variants; `UI.Kit.PIECES` points at them. Colour jobs in `UI.KitMap`.
- **Type:** `Kit.DISPLAY` (Luckiest Guy) on every pressable or title piece and on labels with `KitDisplay`; Fredoka One elsewhere, and on a piece with `KitBodyText`. `Kit.fitText` shrinks display words to their box (floor 14). `Kit.retheme` maps the retired lime accent to cash yellow.
- **Layout:** `ReplicatedStorage.UI.HudLayout` owns the HUD slots from the safe area (`HudLayoutRef` probe): plate top left (badge, XP bar, cash chip), crew strip under it, rail centred between plate and weapon card (columns on short windows), stars top centre with the robbery card under them, minimap top right everywhere, stamina over the hotbar, weapon card bottom left, toasts bottom right (touch: under the minimap). Owners call `HudLayout.place` on `HudLayout.changed`. Studio switch: player attribute `DebugTouchLayout` (true touch, false PC).
- **Rail and MENU:** `HudTouchLayout` (all devices): STORE, WEAPONS, CRATES, GARAGE, CREW, PROFILE, SETTINGS (made here), ADMIN; touch folds them into MENU with a labelled 4 x 2 grid.
- **Windows:** ribbons centred on the top edge; `UIScaleController` fits each window to its gui's safe area and adopts an Edit-baked `ResponsiveScale`. `SettingsController` (gear) owns gore, volumes, camera shake and the credits.
- **Gamepad:** `UI.Panels.opened(name, close, root?)` selects the window's first button in a yellow ring and binds B to close; mouse and touch unchanged.
- **Loading:** `ReplicatedFirst.LoadingScreen` (wordmark, bar, tips; `LOGO_IMAGE`, `MASCOT_IMAGE` for the Flow art; `HoldInStudio` attribute to inspect it).

## History
- 2026-12-23: the NEXT card under the level bar, the kit strip under it; without Roblox's top bar the level bar goes under the STORE row and the clock beside the tiles. [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]
- 2026-12-20: UI 2.2 polish (top bar row, level bar, crew corner, loading preload, Edit sync). [[70 Batches/2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync|2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync]]
- 2026-12-20: UI 2.1 full redesign (font rule, reference HUD layout, header-bar windows). [[70 Batches/2026-12-20 UI 2.1 Full Redesign Reference Layout|2026-12-20 UI 2.1 Full Redesign Reference Layout]]
- 2026-12-19: UI 2.0 overhaul (art, type, HudLayout, settings window, gamepad, loading screen, window fit). [[70 Batches/2026-12-19 UI Overhaul Midnight Candy|2026-12-19 UI Overhaul Midnight Candy]]
- 2026-12-02 (night): crate hover, pill text lift, camera shake module. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]
- 2026-12-01 (night): panels, swaps, close x. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]
- 2026-12-01 (evening): outline weight and edit = play sizes. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]
- 2026-12-01: the CAR button shows the developer's car icon (`Icons.Garage`); the phone MENU copy drops it. [[2026-12-01 Friends Players Garage Icons]]
- 2026-12-01: weapon card bottom left with a slide; phones and tablets: MENU fold (`HudTouchLayout`), round minimap, ammo pill; the column without the cash shop button (STORE); `UI.Effects` reset keeps a controller-placed Position; `Transitions.makeTracker` keeps a mid-swap page's reading. [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]
- 2026-12-01: the GUI icons placed and interactive (`UI.Icons`, `UI.IconFx`, `IconFxBinder`), hover labels on the HUD column. [[2026-12-01 GUI Icons Placed and Interactive]]
- 2026-11-30: pop and fade on every panel, the HUD slide, the CRATES button, Edit copies of run-time GUIs, the minimap authored at its Play place. [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]
- 2026-11-21: the quest tracker (`StarterPlayerScripts.QuestTracker`) under the star meter, and the sneak eye bar above the crosshair (`StealthVignette.EyeBar`, while crouched). [[2026-11-21 Vault Police Realistic Heat Quest HUD Patrols Sneak Camera Cleanup Underground]]
- 2026-11-20: admin panel and HUD button, roll and VIEW and SWAP touch buttons. [[2026-11-20 Admin Animations Third Person]]
- 2026-11-18: heist puzzles register with `UI.Panels`; `LevelingHud` re-lays out on a viewport resize; `UIScaleController` cap 1 confirmed (every scale 1.000); safe keypad focus released on close; `WantedHud` header comment only. [[2026-11-18 Open Items Pass]]
- 2026-11-18: `DeathScreenGui` joined the `Sibling` list; the admin panel title reads "Admin: Set Level" (it used a spaced hyphen after "Admin", `AdminLevelController`); the streamed-in prompt restyle was measured and left unchanged. Name/tag separators (the hyphen between a quest giver's name and its level on the nameplate) are kept, like the one in "Name - [$Price]". [[2026-11-18 Open Items Pass]]
- 2026-11-17: level-up popup placement: `LevelingHud.placePopup` reads the live heist HUD boxes; desktop, the popup's top sits on the toast's bottom edge (centred, full size); a smaller side under `UI_SMALL_SCREEN_THRESHOLD` 500 scales it to the gap left of the duffel (0.71 at 844 x 390) and centres it on the duffel vertically; no heist HUD, the template's place. Measured live at 1100 x 679: the popup overlaps nothing (before: the getaway widget 240 x 34, the toast 360 x 48). 1080 x 659 and 844 x 390 are computed, not seen; the phone layout (clearing the star meter by 2 px) never ran live. [[2026-11-17 Known Issues Pass]]
- 2026-11-17 (city): the `WantedHud` star meter. [[2026-11-17 Police and Wanted]]
- 2026-11-15 (city): four ScreenGuis flipped to `Sibling` where the paint order is unchanged; six left `Global` with counts recorded. [[2026-11-15 FPS Hardening In City]]
- 2026-09-23: ammo/weapon HUD moved bottom-right to middle-right (`AnchorPoint (1,0.5)`); touch layout untouched. [[Notification-Card-Fix-And-Weapon-HUD-Move]]
- 2026-09-19: close buttons unified on `Effects.bindClose()` (five sizes/shapes/behaviours -> one 36px slice). [[Close-Button-Unified-With-Robbery]] / [[Close-Button-Unified-With-FPS]]
- 2026-09-19: titles re-centred in banner plates; `UI.Transitions` + `UiTransitionBinder` fades ported from Robbery. [[FPS-Banner-Title-Centring-And-UI-Fades]]
- 2026-09-19 (Robbery): `UI.Sounds`, `UI.Effects`, `PropertyAuthority`, `CameraAuthority`, `MenuFovBlur` ported verbatim; focus mode hides the HUD around puzzles; effects reset when a button is hidden. [[Shared-UI-Effects-FOV-Blur-And-Sounds]]
- 2026-09-19 (Robbery): `UI.Transitions` written; counts its own writes because deferred property signals defeat a suppress flag. [[Puzzle-Prompt-Guard-Cash-Logo-And-GUI-Fades]]
- 2026-09-18: `Panels.onChanged`; click sound id; `Sounds.denied()` + red flash on unaffordable buy (client feedback only, server still validates). [[FPS-Shop-Polish-And-Denied-Feedback]]
- 2026-09-18: dead-code audit of 170 scripts: `UI.Theme`, `QuestResponsesBillboard`, `WeaponStatPanel` removed; `Workspace.UI.OverheadGui` per-frame error fixed. [[FPS-Quest-Overflow-And-Dead-Code-Removal]]
- 2026-09-18: Figma UI passes 1-5: banner clipping, price pill, stat bars, stamina stroke fade, `UI.Panels` exclusivity, `HudButtonEffects`, PlayerCard stats. [[FPS-Figma-UI-Bugfix-Pass]], [[FPS-Figma-UI-Bugfix-Pass-2]], [[FPS-Figma-UI-Bugfix-Pass-3]], [[FPS-Figma-UI-Bugfix-Pass-4]], [[FPS-Figma-UI-Bugfix-Pass-5]]
- 2026-09-18: 59 of 95 text instances were on a fallback font; icons and five baked banners exported from Figma at 4x. [[FPS-Figma-1to1-Image-Export-And-Font-Fix]]
- 2026-09-18 (Robbery): GUI audit and Figma redesign on the FPS library's theme; slice background/anchor fixes. [[GUI-Audit-And-Figma-Redesign]], [[Slice-Transparency-And-Anchor-Fixes]], [[UI-Bug-Fixes-Notification-HUD-Lockpick-Titles]]
- 2026-09-16: menu blur via `MenuFovBlur`, cursor reactions from UltimateUIPack; shared hover tick and menu-button click sounds. [[FPS-UltimateUIPack-Effects-Integration]], [[FPS-Shop-Hover-Sound]]
- 2026-09-11: stamina, leveling, stat panel and damage arrow converted to `GuiTemplates`. [[FPS-Gui-Template-Conversion-Cash-Sound-Static-Leveling-Bar]]

## Inner frames, cash icons, 14 px floor (2026-12-01 late night)
`UI.CashIcon`: `attach(label)` (icon before a number, padding makes room) and `inline(label)` (icon inside "ROLL  300", re-done on new text, hidden after a word); placed from TextBounds divided by the icon's screen-to-set ratio. Inner frames via kit back skins with `KitBackOutset` (STORE `Inner`, map wells, weapon loadout and grid, quest list, profile stats, bag dialog); a ScrollingFrame's rim sits 5 px outside its clip; in a Global GUI the list is moved after its back once. Tabs stand on their frame. `Kit.MIN_TEXT` 14 (short boxes drop top and bottom padding); `KitKeepAlign` keeps a label's alignment. `UI.CinematicBars` (`set(owner, on)`, `bottom()`), shared by NPC talks and the crate roll, DisplayOrder 6. Overlap probe (icons against drawn text) read 0 on every panel. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

See [[Batch Log]].

## Menu lock, tabs, STORE pages, crates, overheads (2026-12-02)
`UI.Panels` MENUS (Store, WeaponaryShop, Crates, Garage, PlayerCard, QuestLog, CityMap, DuffelUpgrade, Admin, AdminPanel): opening one unequips tools and disables the PlayerModule controls; closing gives them back; seated (driving) nothing changes. `Effects.bindTab(tab, selected)`: a `HoverFade` (kit TabOn) fades in on hover, a click clears it with no scale; icons keep their IconFx pop (STORE and weapon category tabs). `UI.StoreBuild`: both pages are one kind of ScrollingFrame filling the `Inner` well (4 px inside it, 10 px padding, the 6 px bar in the right padding with `VerticalScrollBarInset` Always, so cards centre on the frame); `INNER_BOTTOM` 26; pass cards get the cash card's `Plate` with the pass icon (`StoreController.PASS_ICONS`) and a lime button. Crates: `Panel` no longer clips (the `Reveal` page clips its rays), so the `BannerPlate` ribbon overhangs like every frame's; `ButtonWell` (kit Well, Edit) behind each card's buttons; `UI.CardMarquee` slides a crate's weapon cards in its `Preview`. `OverheadFixedSize` turns every stud-sized BillboardGui into pixels (34 px a stud; 120 studs `MaxDistance` when none). `CashIcon` places again once a label's text has drawn (a label built before it is parented reads TextBounds 0). [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

## Crate hover, pill text, camera shake (2026-12-02 night)
Crate cards: hover scales and tilts only the chest art (`HoverScale` UIScale to 1.1, rotation rest - 6; `Kit` treats `HoverScale` as transient). `UI.Kit` lifts a piece's text by its lip: `LIP_SHIFT` Button 14, Pill 14, Tag 5 art px, as `KitText` UIPadding bottom `+ floor(2 x shift x SliceScale + 0.5)`, redone when `KitPiece` or the skin's `SliceScale` changes, so the text sits in the middle of the face. `UI.CameraShake` (new) is the one shake for every client effect. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]

## Cinematic moments share one hide (2026-12-02 afternoon)
`UI.CinematicBars.hideOthers(owner, on, keep?)` (moved from `DialogModule`): every other ScreenGui, the core chat, player list, emotes and health, and the touch controls go while any owner holds it, and exactly those come back. The NPC talk ("NpcTalk", keeps NpcChatGui) and the finisher camera ("Finisher") use it with the bars. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## Death closes the open panel (2026-12-02)
`UI.Panels.closeCurrent()` closes the open panel through its own closer; `UI.Transitions.shown(root)` is a bound GUI's logical state (false from a close, while its fade-out still shows it). `DeathScreen` calls the first and records the second, so nothing closed at death comes back on at respawn. [[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

## Stars fill like a loading bar (2026-12-03)
`WantedHud.slideTo(heat)`: each star's `Clip` tweens its Offset width (`FILL_TIME` 0.45 x the fraction, at least 0.08 s) after the star before it: rising from the lowest, draining from the highest; a new heat cancels running tweens. Appearing, the meter fills from empty. Live: 0 to 2.6 filled star 1 (0.25 s), star 2 (0.7 s), star 3 to 14 of 24 px (1 s). [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## Icon tiles (2026-12-08 evening)
A button with a `KitIcon` attribute (an image id) becomes an icon tile in `Kit.apply`: the icon on top, the text as a small word under it (or the icon alone with no text). Removing the attribute gives the plain button back. The crew menu uses it through `Crew.Config.MENU`. [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]

## The Store icon (2026-12-09 evening)
The cart (`96716975603193`) never renders (its review status: re-uploading returns the same id). `UI.Icons.Store` and the four objects that had it baked in use the cash stack (`98702581211323`) until a new Store icon comes. A baked `Image` in StarterGui does not follow `UI.Icons`: change both. [[70 Batches/2026-12-09 Crew Car Exit Store Icon Own Car Damage|2026-12-09 Crew Car Exit Store Icon Own Car Damage]]

## Crew strip, outlines, plates (2026-12-10)
- `CrewStrip`: top left (under MENU on touch): ATTACK / REGROUP / HOLD (T Y U, D-pad) and a card per crew member (kind colour, name, kind, state, health, ability dot, DOWN timer).
- `CharacterOutlines`: outlines by side on the nearest 24 characters within 120 studs (green yours, pale green others' crews, blue police, red gangs, white players, grey others), occluded.
- Overheads over characters use `StudsOffsetWorldSpace` (a `StudsOffset` leans with the camera).
- The player card shows SOUND CREDITS on your own card (where CHALLENGE CREW sits on others'). [[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]

## Free cursor and modal cards (2026-12-16)
`UI.Panels` claims the free cursor (`CameraAuthority` "Panel") while a panel is open, and `Panels.modal(name, on)` does the same for a small card with buttons that is not a full panel (the HUD stays; `CrewFightHud` registers the how-to card "CrewHint" and the challenge "CrewInvite"). Rule: [[GUI Rules]]. [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]

## Touch in a car (2026-12-22)
- BOOST, DRIFT, OUT, RESET (`VehicleClient.placeTouch`) and fire, reload, VIEW (`TouchInputController.IN_CAR`) share the right side; sizes follow `UI_SMALL_SCREEN_SCALE`. Jump, roll and the XP bar are kept hidden while seated.
- KitMap: `BlasterTouchGui` `Buttons.AmmoPill` has its own rule before `Buttons.*` (first match wins). [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## One column, one way in (2026-12-22 late night)
- **Tiles:** PROFILE, CREW, GARAGE (and ADMIN) in one column; on touch the MENU tray is one row sized from the tile count. No MAP or SETTINGS tile: the minimap's `Open` button (click, tap, M) opens the map, PROFILE's SETTINGS button (`CreditsButton`) opens the settings.
- **PROFILE** has an ARMOR row (`StatsContainer.ArmorRow`), filled in `PlayerCardController.refreshLevel` from `Enemy.Combat`.
- **WEAPONS tabs** share the row by Scale, with `Icon` and `Word` as real objects in the template.
- **ADMIN's open tab** is `BackgroundTransparency` 0 (PillGold), like the crew orders. [[70 Batches/2026-12-22 GUI Overflow Alignment and Menu Declutter|2026-12-22 GUI Overflow Alignment and Menu Declutter]]

## What stays clear of what at the top centre (2026-12-23)
- `HudLayout.centreSpan()` / `inSpan(slot, width, edge?)`: the free width between MENU or the tiles and the minimap; the level bar, robbery card and robbery message are kept inside it.
- `HudLayout.setGunButtons(frame, shown)` (from `TouchInputController`) and `leftOfGun(x, y0, y1)`: anything that could meet the gun's touch buttons asks for its right edge here.
- `HudLayout.setMessageBottom(y)` (from `HeistClient`): the notification cards stay under the robbery message. [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]

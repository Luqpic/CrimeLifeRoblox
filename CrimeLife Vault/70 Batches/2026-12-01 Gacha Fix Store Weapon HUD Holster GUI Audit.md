---
type: batch
tags: [batch, gui, gacha, weapons, animation, mobile, store]
updated: 2026-12-01
sources: ["[[2026-12-01 Gacha Crate Death Banner Weapon HUD OBT Motions GUI Sync]] (prompt, mid-batch additions, 9 picker answers)", "Studio session 2026-12-01 (local file Crimelife city.rbxl)", "OBT studio-mirror (read only): ServerScriptService/BackHolster.lua, StarterPlayerScripts/BackHolsterClient.lua, ReplicatedStorage/SFX.lua, GunEngine/Camera.lua"]
---

# Gacha Fix, STORE, Weapon HUD, Holster, A to Z GUI Audit

## Asked for
The crate reward screen stuck on a blank frame with only the weapon picture; a better crate (Creator Store or Blender); text on the death banner; the Edit camera back on the map's spot after every edit; the weapon HUD bottom left, sliding on equip and dequip; OBT's aim, slot-1-on-the-back and equip/dequip motions with sounds; the weapon info page reworked from online references; the player card without old UI and with an X; every GUI checked A to Z, synced and designed in Claude Design. Added mid-batch: phones and tablets must not be crowded; the cash shop and gamepass shop combined into one with a reworked top frame and seamless switching; the missing icons' prompts in chat. Prompt and picks: [[2026-12-01 Gacha Crate Death Banner Weapon HUD OBT Motions GUI Sync]].

## What changed
**Crates**
- Reward screen fix. Cause: after the 3D stage the panel was shown first, then `showPage` swapped Select to Reveal inside the panel's own fade-in, so `UI.Transitions` read the half-faded Reveal page (transparency 1) as the panel's rest and faded it to invisible. `CrateController.roll` now fills and switches the page while the panel is hidden, then shows the panel; `Transitions.makeTracker` keeps a page's own last reading while it is mid-swap or held faded (the same bug cannot come back on another panel). Seen in Play: stage 7.7 s, then the full card, ROLL AGAIN and DONE.
- New chest: `ReplicatedStorage.Gacha.StageCrate` is the Creator Store "Wooden Chest" (2865396247): Body and Lid its wood, MetalBottom and MetalTop its bands (welded), KeyHole its lock, scaled 1.2, lock turned to the camera (`Body.PivotOffset` 180 degrees). `CrateStage.paintCrate`: Standard warm wood, gold bands, brass lock; Premium navy, gold bands, a glowing violet gem lock (Neon + PointLight).

**Death screen**: the banner's words were baked into the old art; `KitMap` gives the ribbon `ribbonTitle("YOU DIED")` (runtime and Edit copy).

**Weapon HUD** (`Blaster.Scripts.GuiController`): PC card bottom left, its left edge on the minimap's, 10 px above it, as wide as the minimap (UIScale = minimap width / 236); slides in from the left edge on equip (0.32 s Quint) and out on dequip (0.22 s), fading; while UI.Panels holds the HUD away it just switches. Touch: the card hides and a kit ammo pill (`BlasterTouchGui.Buttons.AmmoPill`) rides above the fire button. Template and Edit copy moved too.

**OBT motions** (ported from OBT, ids unchanged, picks: slot 1 on the back, other slots from the hip, aim glide; group clips)
- `ServerScriptService.Weapons.Scripts.BackHolster`: loadout slot 1 (`LoadoutSlot1`) hangs across the back as `BackWeapon` (look-only copy welded to the UpperTorso, grip end up over the right shoulder), rebuilt on slot, tool, skin (`SkinId`) or body change.
- `StarterPlayerScripts.BackHolsterClient`: the slot 1 weapon slides from the back into the hand (RightGrip C0) and back; other weapons draw from and go back to the right hip (a look-only copy into the pocket); your own character plays OBT's `Player_Draw` / `Player_Holster` / `Player_DrawHip` / `Player_HolsterHip`; every character's draw plays OBT's equip sound by kind (Blade, Blunt, Pistol, Revolver, Rifle, Bolt, Heavy, Shotgun, Break, Launcher; Pro Sound Effects ids), a put-away the same softer and lower. `ViewModelController` no longer plays the tool's own equip sound.
- Aim glide (`Modules.CameraAuthority`): into ADS the zoom takes OBT's 0.8 s Quint, the offset 0.35 s; out of ADS 0.3 s Quad.

**Phones and tablets** (`StarterPlayerScripts.HudTouchLayout`, `CityMapController`): the HUD buttons fold into one MENU button top left (a 2 x 4 grid pops open under it; folds on a tap, a button or a panel), cash beside MENU, the thumbstick corner empty; the minimap is a small circle top right (scale 0.5, round corner, N at the top centre, the route's edge marker on the circle, MAP M hint hidden). Studio test switch: player attribute `DebugTouchLayout` (Studio only).

**STORE** (picks: one STORE button, tabs in the header): `UI.StoreBuild` builds one panel from the cash shop's frame (STORE ribbon, balance, close) with CASH and GAMEPASSES header tabs over two pages (`CashPage`, `PassPage`, tiles 226 x 196, two full rows); `StoreController` replaces `CashShopController` and `GamepassShopController` (same tiles, prices, remotes; unconfigured ones grey COMING SOON); a tab swap slides and fades (`Transitions.swap`); `UiTransitionBinder` binds `StoreGui.Store`; `KitMap.StoreGui`; Edit preview built by the same module (`BuildEditPreviews`). The column lost `cashShopButton` (hidden) and closed up: STORE -19, quests -107, card -195, weapons -283, crates -371, CAR -459, ADMIN -547 (`AdminPanelController.ADMIN_SLOT`).

**Weapon info page** (references: Apex Legends Mobile's stats page, Coherent Labs' weapon preview, the Chivalry II menu redesign): the detail panel takes the band the hidden tabs kept (the empty strip above the name); one header row (BACK, name, category pill); the stage (300 x 330) and description start at 56; STATS title over the stats in one kit Card; chips and buttons end at 434; the action button spans the column when EQUIP is hidden.

**Player card**: rebuilt in the kit to the board: gold PROFILE ribbon (the old lime plate's picture removed), the X always drawn (a clear button's skin had started hidden: the missing X), avatar in a well with the level shield (`LevelBadge`, set by `PlayerCardController`), rank in a navy pill, XP, health and cash rows (icon, value inside the bar, cash in a well), combat record title, divider and two tiles (skull, shield).

**A to Z audit** (Claude Design board "A to Z GUI audit"): old pictures still visible in Edit only on the player card; at run time two touch buttons still had old icons (the template was not updated in the icon batch; fixed), the safe keypad had no close (kit X added, runtime and Edit copy), the quest log was a blank panel with no quests (empty state added), ADMIN landed on CAR after a hide (`UI.Effects.resetToRest` wrote the bind-time Position back; now only after a bounce, and the bounce reads the position at click time).

**Claude Design** ("CrimeLife GUI Kit" canvas): new boards Weapon info page, Player card, STORE (interactive tabs), Phones and tablets, A to Z GUI audit; 18 icons uploaded to it.

**Camera home**: every batch ends with the Edit camera at (-250, 300, 2480) looking at (-250, 0, 1950): the spawn plots 3, 1 and 2.

## Decisions
- One STORE with header tabs replaces the two shops; the gamepass button is the STORE button.
- Phones: fold the column, round minimap, ammo pill by fire; PC keeps the column and the card.
- OBT's group clip ids are used as they are (they play in the group's cloud place).
- The crate is a Creator Store chest recoloured per crate (ladder: Store before Blender).
- Edit previews are rebuilt one by one (a full `BuildEditPreviews` run would put back older JSON copies of the HUD previews).

## Asset sources
Chest: Creator Store 2865396247 ("Wooden Chest", DuckZXY, free; scripts, click detector and sound removed). Sounds: Roblox Pro Sound Effects ids from OBT's SFX table. Clips: OBT's SolarArc group ids. Icons on the canvas: the developer's Flow icons. Nothing modelled.

## Statement check
- "stuck in the reward screen with a complete blank frame": met, Play read-back (every text and skin at 0) and screenshot.
- "Find a crate box from creator store or design yourself in Blender": met (store chest, matched to the crate icons).
- "no text in the yellow banner": met (YOU DIED read back in Play).
- "put the camera back on the original spot of the map": met, the spawn plots view (picked), and a standing rule.
- "Put the weapon HUD ... bottom left and make it slide": met, positions read back (card 72,284 165 wide, 10 px above the minimap), slide traced frame by frame.
- "Reuse the aiming animation, putting weapon at the back (use first slot) and equip/dequip animation from OBT with sounds": logic, slide and sounds verified in Play (back copy hidden at the grab, grip moving, sounds Blunt draw and put-away); the clips themselves are group-owned and do not play in the local file.
- "rework it and make it look proper ... Look for reference images online": met, references named, board then build, screenshot.
- Player card "no traces of the old UI ... x button": met, screenshot.
- "PLEASE CHECK FOR ALL OTHER GUIs ... sync them all ... edit on the claude design ... from a-z": audit board with every GUI; Edit previews rebuilt for the changed ones.
- "considering mobile players ... don't crowd the screen": phone layout built and seen through `DebugTouchLayout`; not seen on a real device.
- "combine the gamepass and cash shop ... transition seamlessly": met, the tab swap slides and fades, screenshots of both pages.
- [[Developer Statements]]: no dash punctuation in new text; no GUI cut (pass tiles made to fit); panels blur.

## Verified
Play: crate stage then the full reward card; death banner title; weapon card slide in and out (positions over time), card width and gap; back holster on the Crowbar (copy hidden at the grab, grip C0 moving, sounds); phone layout (MENU grid, cash beside it, round minimap) and back to PC exactly; STORE both pages; player card; weapon page (Knife, full-width CRATES); quest log; city map; the new chest on the stage. Edit: previews of the weapon shop, STORE, player card, touch buttons, safe keypad. Mirrors: all 21 changed or new scripts match Studio by length and checksum. Console: no new errors.

## Not verified
OBT's clips playing (local file: group assets do not load); another player's view of the holster slide and the sounds; the aim glide by feel; the Premium chest (paint only read in code); the reward screen for ten rolls after the fix (same code path); the safe keypad's X in a real robbery; phones and tablets on a device or the emulator (the Studio switch only); the empty quest log text on a phone; the ammo pill on touch.

## Left open
- Friends and Players icons do not show (the uploads seem held); prompts sent in chat with the garage icon's.
- The quest tracker and guide card are large on phones (tucking them away was not picked).
- Cash tiers and gamepasses have no product ids (COMING SOON), as before.

## Links
[[2026-12-01 Gacha Crate Death Banner Weapon HUD OBT Motions GUI Sync]] · [[HUD and UI Shell]] · [[Weapon Shop and Upgrades]] · [[Weapons and Blaster]] · [[Player Card]] · [[Death Screen]] · [[Gamepasses]] · [[City Map and Navigation]] · [[2026-12-01 GUI Icons Placed and Interactive]]

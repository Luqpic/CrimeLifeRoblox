---
type: system
tags: [system, shop, weapons, upgrades, fps]
updated: 2026-12-24
sources: ["70 Batches/2026-12-03 Civilians Round 2 Weapons Cars.md", "70 Batches/2026-11-17 Known Issues Pass.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Weaponary-Shop-Refactor.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Pistol-3D-Display-Fix-Persistent-Loadout-Slots.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Upgrade-Damage-CashBurst-SlotAnim-Baton-Sound-SpinFix.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Persistence-Phase-3.md", "CrimeLifeRoblox/FPSSystem/Weapons/WeaponUpgradeService.luau", "CrimeLifeRoblox/FPSSystem/Cosmetics/WeaponShopService.luau", "CrimeLifeRoblox/FPSSystem/Cosmetics/WeaponaryShopController.luau", "CLAUDE.md (Systems: Shop and upgrades)", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-review.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/progress.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Weapon Shop and Upgrades

**Skills:** `roblox-game-systems`, `roblox-ui`, `roblox-security` (load these for work here)

## What it does
The Weaponary shop is the only way to get a weapon. Players browse a catalogue by category, see stats and a spinning 3D preview, buy with Cash, pick which of four loadout slots carries it, and buy damage upgrades per weapon type. Ownership is permanent and uncapped; only the four carry slots are limited. Gamepass weapons (the RPG) are claimed free here once the pass is owned.

## Where it lives
- Server: `ServerScriptService.Weapons.Scripts.WeaponShopService` (catalogue, ownership, slots, `grantWeapon`), `ServerScriptService.Weapons.Scripts.WeaponUpgradeService`.
- Remotes: `ReplicatedStorage.Weapons.Remotes.BuyRequest`, `.UpgradeRequest`, plus a set/clear loadout-slot request (`SetLoadoutSlotRequest` in the persistence log).
- Data: `ReplicatedStorage.Weapons.UpgradeConfig` (`COSTS`, `MAX_LEVEL`, `bonus`, `nextCost`, `ownedAttributeFor`), weapon Tools in `ServerStorage.Weapons.*` (attributes `Category`, `Price`, `Gamepass`, `ShopViewRotation`).
- **Client since 2026-12-24**: `StarterGui.WeaponStreetGui` (`BuildScripts.BuildWeaponStreetGui`), `UI.WeaponStreet` (pages) and `StarterPlayerScripts.WeaponaryShopController` (flow); the weapon hangs on `UI.StreetStage`, drag turns it; left page = tabs and the list, right page = STATS (six bars, the next level's gain in lime) or SKINS, bottom = the four carry slots. [[Comic GUI Kit]]. The stat hexagon (`UI.StatHex`) and the detail popup are gone.
- Client before that (removed): `StarterPlayer.StarterPlayerScripts.WeaponaryShopController`; templates `ReplicatedStorage.GuiTemplates.WeaponaryShop` (`ShopArea.DetailPanel`, `WeaponGrid`, `TitleBar.CashChip`) and `.WeaponCard`.
- Repo copies: `CrimeLifeRoblox/FPSSystem/Cosmetics/WeaponShopService.luau`, `WeaponaryShopController.luau`, `FPSSystem/Weapons/WeaponUpgradeService.luau`.

## How it works
- **Catalogue.** Any Tool in `ServerStorage.Weapons` with a `Category` is listed; a Tool with a `Price` is cash-buyable. No price and not owned reads "not for sale". The server publishes a read-only catalogue (with a visual model copy) for clients to browse. Grid sorted cheapest first in every category.
- **Tabs.** Category tabs (Melee, Pistol, AutoRifle, Shotgun as icons; Owned as a word) then a Gamepass tab last; the shop opens on Melee. Tab widths are computed to fill the row exactly. The old "All" tab became the Gamepass tab on 2026-09-24.
- **APS in the shop (2026-11-18).** The APS is Category Pistol, magazine 20, Price 650, one of 12 Pistol entries (the Pistol tab filters on `Category`). Play with a mock store: `BuyRequest("APS")` took Cash 2000 to 1350 and set `WeaponOwned_APS`; `SetLoadoutSlotRequest("APS", 2)` put it in `LoadoutSlot2` and the Tool in the Backpack with Pistol, 20, `_ammo` 20. Loadout slots are generic (four carry slots, any owned weapon, no typed pistol slot). Its viewmodel profile was already `{"pistol", .68, .30}`.
- **Buying.** `BuyRequest` checks ownership, funds (or `GamepassOwned_<key>` for a gamepass weapon, cost 0) on the server. Buying only grants ownership (`WeaponOwned_<name>` player attribute); it never puts the gun in hand. Since 2026-09-24 a fresh buy drops the panel straight into the slot picker ("Select a slot to equip").
- **Slots.** Four carry slots published as `LoadoutSlot1..4` player values; these are what is restored on respawn. `grantWeapon` is the single choke point for a fresh equip and a respawn restore, and also applies the equipped skin ([[Cosmetics and Skins]]).
- **Upgrades.** Keyed on (player, weapon type), not the Tool. Damage is always recomputed as stock damage + `UpgradeConfig.bonus(level)` (+5 a level since 2026-09-16), never stacked. **Ten levels since 2026-12-24** (developer's pick "10 levels, by run"): $500, $1,200, $3,100, $7,800, $20,000, $49,000, $120,000, $310,000, $760,000, $1.9M; +50 damage at most, then the button reads MAX LEVEL. Before, a level cost $50 more than the last without end, and $41,000 made any gun +200. A save above ten counts as ten. [[70 Batches/2026-12-24 Gun Prices By Run|2026-12-24 Gun Prices By Run]]. The panel repaints when the new level attribute arrives, not on a timer. 
- **Preview.** The detail viewport clones the weapon, drops invisible parts, orients it from its own bounding box (muzzle forward, magazine down; melee long axis vertical, spinning at half a gun's rate), and spins about the centred origin. `ShopViewRotation` fixes the residual up/down flip a bounding box cannot decide (AK47 and RPG carry `180, 0, 0`). Only switching weapon rebuilds the model.
- **Feedback.** Client pre-checks affordability and flashes the button red with a denied tone (server still validates). Spending throws a coin burst from the button (`UI.CashBurst`, see [[Economy and Cash]]). Hover tick on cards and buttons; slots and tabs deliberately silent. Filled slots get an acid 2px stroke. Melee hides the Magazine stat row. A blue `LEVEL <n>` pill under the Spraypaint pill shows the weapon's upgrade level.
- **Skins card.** Opening a weapon's detail slides the shop left and the detached Skins card in beside it ([[Cosmetics and Skins]]).
- **Persistence.** Ownership, slots and upgrade levels are saved through `ProfileGateway` since 2026-09-23 ([[Persistence and Saves]]).

## Admin give weapon (2026-11-20)
`WeaponShopService.giveFree` is the buy tail without the charge (owned table, `WeaponOwned_<Name>` attribute, first free slot with the Tool granted, `publishSlots`, `mirrorLoadout`), registered as `Admin.Hooks.giveWeapon`; the buy path itself is untouched. Measured through the remote: Deagle gave `WeaponOwned_Deagle` true, `LoadoutSlot2` "Deagle", the Tool in the Backpack, profile `weaponsOwned.Deagle` true; a second give was refused "already owned". The panel's GIVE WEAPON list click was never exercised ([[Admin Panel]]).


## Weapon gacha (2026-11-20)
Unowned weapons come from crates (`ReplicatedStorage.Gacha`, `ServerScriptService.Gacha`, `StarterGui.CrateGui`); `BuyRequest` now sells only to players whose `GachaAllowed` is false (paid random items restricted) and gamepass weapons. Rarity is the `Rarity` attribute on each weapon Tool. [[2026-11-20 Weapon Gacha]]

**Prices by run (2026-12-24).** The Tools' `Price`, paid only by players whose `GachaAllowed` is false, are Common $1,000 to $2,250, Rare $28,500 to $42,000 (run 1), Epic $450,000 to $570,000 (run 2), Legendary $4.2M to $5.2M (run 3): the old price times 5, 60, 600 or 4,000, so the order inside a rarity stayed. A new weapon needs a price inside its rarity's group (`Gacha_Test` checks every Tool). Prices from 100,000 read short (`Economy.short`). [[70 Batches/2026-12-24 Gun Prices By Run|2026-12-24 Gun Prices By Run]]
- **Since 2026-12-24 the choosing page is `CrateStreetGui`** ([[Comic GUI Kit]]); `CrateGui` keeps only `Reveal` and `TenReveal`, the rolling happens on the street in `CrateStage`. What follows is the older layout.
- **Crate screen (2026-11-30)** ([[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]): `CrateGui.Panel` holds four pages, one visible at a time: `Select` (odds bars, CASH and KEYS, pity bars from `GachaSinceEpic` / `GachaSinceLegendary`, which `GachaService.publish` now sets), `Rolling` (32-card strip, Quint out 3.4 s, tick per card, TAP TO SKIP), `Reveal` (rarity rays and glow, zoom and flip, ROLL AGAIN), `TenReveal` (5 x 2 face-down cards flipping every 0.35 s, tap or REVEAL ALL, best pull edged, summary). Weapon art: the catalog icon, else the `Blaster` model in a ViewportFrame. Registers with `UI.Panels` as "Crates" and raises `MenuFovBlur`. Mock-up: Claude Design canvas "Weapon Crate Roll" (https://claude.ai/artifact/3pZiEAUMj2NJrGTBKmxwGT).
- **Card ring and VFX (2026-12-01)** ([[2026-12-01 Weapon Icons and Gacha Card Ring]]): `Rolling` no longer has a strip. `spinRing` turns 12 drawn face-down cards (kit `CardBack`) clockwise in a tilted ring centred on the reveal card's line (`RING_Y` = the reveal card's Y, radius 300 x 70, 3.6 s Quint out, 3 turns, tick per card at the front, gold sparkles), the winner rises to the reveal card's place and flips with `UiParticles.rarityBurst`; x10 flips each grid card with a half-size burst (Legendary: shake and coin rain). Weapon art: `UI.WeaponIcons` first, then the catalog icon, then the 3D view port; `fillArt` keeps `Kit*` children. Cards follow the CardBack shape: reveal 340 x 434, grid cells 178 x 228. Face down hides the face's own skin (`faceDown`).

## Extend it
- New weapon: give the Tool a `Category` and a `Price`; the shop picks it up with no shop code (this is how the Knife reached the shop). Reclassifying a category is a data change.
- Gamepass weapon: `Gamepass = "<key>"`, no `Price`, and a pass entry in `Monetization.Constants` ([[Gamepasses]]).
- A preview that shows upside down: set `ShopViewRotation` on the Tool rather than changing the shop's orientation code.

## Watch out
- A donor weapon's leftover `Price` makes a gamepass weapon cash-buyable; clear it.
- A weapon body built as a plain Part with a mesh child (not a MeshPart) mis-measures and frames wrong (the Baton, 2026-09-16).
- All 9 shotguns' previews are upright (read back 2026-11-18: the gun's up lands at +1.00 on screen for every shotgun and every other gun; without `ShopViewRotation` the AK47 and RPG read -1.00, which is why they carry it). The upside-down shotgun report was not real.
- A single fixed preview rotation framed 12 of 17 weapons; orientation must stay per-weapon (the 2026-09-15 fixed-rotation entry is superseded).
- `WeaponaryShopGui` is `ZIndexBehavior.Global`; the Skins card lives in its own Sibling ScreenGui rather than flipping this one.
- `WeaponaryShopController` owns the shop's `UIScale` (opts out of `UIScaleController`) so it can budget room for the Skins card.
- Rounded corners do not clip; the panel clips its own contents.
- Hover growth needs gap room (the action button needed 18px, had 10).
- Respawn restore goes through the same path as a buy: the purchase sound is armed by the click, so a respawn handing back four weapons is silent.
- Aiming head-on at an enemy at chest height can hit the gun it holds (zero damage) — matters for tests.

## Free rolls (2026-11-30)
[[2026-11-30 Phase 1 First Minute]]. `GachaService` keeps `freeRolls` (saved `gachaFreeRolls`, attribute `GachaFreeRolls`). A single Standard roll uses one before any cash; a failed roll that is not a duplicate gives it back; `GachaService.grantFreeRolls(player, 1..10)`. The first-score guide grants one (a restricted account gets the 300 cash instead). The crate page's Standard button reads ROLL FREE and the reveal's again button ROLL AGAIN FREE while any are left. Measured: free roll 500 -> 500 cash (a DMR, Epic), the next one 500 -> 200.

## Cinematic crate stage, admin rolls, 3D cards, info page (2026-12-01)
- `ReplicatedStorage.Gacha.CrateStage.play(results, crate, cancelled)`: client-only room at 0, 2600, 0; letterbox bars and SKIP (`CrateCinema` ScreenGui); the crate (since 2026-12-24 `Gacha.StageCrateStandard` or `StageCratePremium`, on the crates' street instead of the room) shakes, blows its lid, 12 slab cards (CardBack SurfaceGui on Front, the weapon face on Back for winners) ring and spin clockwise, losers sink, winners come forward and flip with `UiParticles.rarityBurst` (screen points from the world, minus the top inset). `CrateController.roll` hides the panel and blur for it, then opens the reveal page face up (`revealSingle`/`revealTen` with `flipped`). `CrateStage.leave()` on close and back.
- Crate select cards tilt and lift toward the pointer (`tiltCard`, a TiltScale UIScale and a glare). Crate pages swap with `Transitions.swap`.
- Admin roll controls: see [[Admin Panel]].
- The weapon info page's runtime layout lives in `ReplicatedStorage.GuiTemplates.WeaponaryShop` (the StarterGui copy is an Edit preview): HeroStage (rarity glow) behind the viewport, the model diagonal with a sway (no spin), chips side by side, stat rows as a PillNavy label and a Plate value over the bar. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## Hexagon stats, glow, crate hover and card backs (2026-12-01)
The detail page's stats are `UI.StatHex` (built into the template in Edit, `StatHex.set` at run time): a navy hexagon chart, a magenta to yellow polygon, six coloured hexagon badges (icon, value tag, name on hover and long press). Guns: damage (x pellets), fire rate, magazine, range, reload, accuracy (100 - 7 x spread); melee: damage, speed, reach, knockback, bleed, stun. The catalog carries reloadTime, spread, raysPerShot, knockbackForce and the bleed and stun values. The viewport sits at Z5 above the stage's lifted glow. The price or rarity pill fits its word. Crate buttons wider than 1.8 pop through a UIScale (no tilt); stage cards show only back art until their own flip (`HiddenFace`). [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## Drag, grid drift, price line (2026-12-01 night)
The detail stage drags to turn and tilt the weapon (`UI.DragSpin`, `HeroStage.DragHint` until the first drag). The grid and tabs no longer stay 36 px off after a close mid-swap (`Transitions.swap` cancels the drift before restoring). The upgrade or note line sits under the action buttons, centred, no coin. Not enough cash shows the red card. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## The recruit crate shares the crate screen (2026-12-06, crew B3)
`Panel.Select.Tabs` (WEAPONS / RECRUITS; the Store's tab skin, `KitMap` `Panel.Select.Tabs.*`) switch the controller's `kind`: the remotes (`Gacha.Remotes` or `Crew.Remotes`), the attribute prefix (`Gacha*` or `Crew*`), the key products, the banner (WEAPON CRATES / RECRUITS), the card headers (CRATE / RECRUIT) and the pity note. A recruit result carries `key`, `name`, `role`, `plus`, `minus`, `stars` and `slot` where a weapon result carries `weapon`; the controller adds `badge` (letters) for the card art, the 3D stage and the preview strip (`CardMarquee` item `text`). `Gacha.OpenCrates:Fire("Recruits")` opens that tab. The roll, stage and reveal code is shared. See [[Crew]]. [[70 Batches/2026-12-06 Crew B3 Roster and Recruit Crate|2026-12-06 Crew B3 Roster and Recruit Crate]]

## History
- 2026-12-01 (night): drag, grid drift, price line. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]
- 2026-12-01 (evening): hexagon stats, glow, crate hover and card backs. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]
- 2026-12-01: detail page reworked (header row, aligned columns, STATS card, full-width action); the crate reward screen fix (page switched before the panel shows); the stage chest is the Creator Store wooden chest, painted per crate. [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]
- 2026-12-01: category tabs show the Flow icons (full colour, 50 x 30, hover labels above), Upgrade on the level chip, Spray on the spray chip; the price row moved above UPGRADE (it sat under the chips). [[2026-12-01 GUI Icons Placed and Interactive]]
- 2026-11-20: `giveFree` added as the admin give-weapon hook. [[2026-11-20 Admin Animations Third Person]]
- 2026-11-18: the APS moves to the Pistol tab (Price 650, magazine 20); the shotgun-preview open item closed as not real (all 9 upright). [[2026-11-18 Open Items Pass]]
- 2026-11-17: re-slotting a held weapon no longer grants a second copy (`WeaponShopService` grants only when `findLiveTool` finds nothing in the Backpack or the character; the held Tool keeps its ammo); the shop's detail card reads `Description`; a gamepass weapon's grid card reads OWNED once the pass is owned. [[2026-11-17 Known Issues Pass]]
- 2026-09-25: the Gamepass panel's grid scrolls ([[Gamepasses]]). [[FPS-Gamepass-Shop-Scrolling-Grid]]
- 2026-09-24: buy goes straight to the slot picker; upgrades and re-views never do. [[FPS-Kill-Toast-Title-Buy-To-Equip-Knife-Backstab]]
- 2026-09-24: Gamepass tab replaces All (last), shop opens on Melee, CLAIM · FREE flow; Gamepass tab logo. [[FPS-RPG-Gamepass-Launcher]] [[FPS-RPG-Preview-Flip-Real-Pass-Sounds-Icons]]
- 2026-09-24: category tabs and spray badge become icons (white PNGs tinted to tab text colour). [[FPS-Weaponry-Category-Icons]]
- 2026-09-24: shop slides aside for the Skins card instead of shrinking; weapon level pill. [[FPS-Skins-Card-Shop-Slides-Aside]] [[FPS-Skins-Chip-Outline-And-Weapon-Level-Pill]] [[FPS-Skins-Card-Sticky-Fix-Responsive-Scale-Budget]]
- 2026-09-23: ownership, loadout slots and upgrade levels persist; `UpgradeRequest` gained an ownership guard. [[FPS-Persistence-Phase-3]]
- 2026-09-21: preview drops invisible geometry; melee stands upright. [[FPS-Melee-Shop-View-And-Bleed-Effect]]
- 2026-09-19: coin burst on spend replaces the red price label. [[Cash-Spend-Burst-Replaces-Price-Label]]
- 2026-09-18: grid overflow fixed (cells 120x148), upgrade cost under the viewport, melee hides Magazine; denied feedback, slot outlines; Cash chip in the title bar. [[FPS-Weapon-Grid-Overflow-And-Detail-Tweaks]] [[FPS-Shop-Polish-And-Denied-Feedback]] [[FPS-Figma-UI-Bugfix-Pass-4]]
- 2026-09-16: upgrade repaint race fixed, banknote symbol; +5 damage per level, slot pop, preview no longer resets; hover/click sounds; panel clips, Baton mesh rebuilt; permanent uncapped ownership with four loadout slots and an Equip button; eleven new guns. [[FPS-Upgrade-Realtime-Refresh-And-Cash-Emoji]] [[FPS-Upgrade-Damage-CashBurst-SlotAnim-Baton-Sound-SpinFix]] [[FPS-Shop-Hover-Sound]] [[FPS-Shop-Overflow-Fixes]] [[FPS-Pistol-3D-Display-Fix-Persistent-Loadout-Slots]] [[FPS-AK47-Display-Fix-11-New-Guns-Integration]]
- 2026-09-15: Weaponary shop replaces the 16 world pickups (archived to `ServerStorage.ArchivedWeaponPickups`); server-side ownership record, sorted grid, 3D preview, Owned tab, unsellable weapons listed, tab overflow fixed. [[FPS-Weaponary-Shop-Refactor]] [[FPS-Weaponary-Persistence-Sorting-Sounds-3D-Display]] [[FPS-Weaponary-Melee-Display-Fixes-And-Baton]] [[FPS-Weaponary-3D-Display-Fixes-Baton-Rebuild-Owned-Tab]] [[FPS-Weaponary-Tab-Overflow-EmptyLabel-BatonIcon-EnemyStun-Fixes]]
- 2026-09-12: upgrade button red and taller. [[FPS-Upgrade-Button-Sounds-Recoil-Respawn-Hotbar-PFP-Landing]]
- 2026-09-11: first damage upgrade (on world pickups' stat billboards). [[FPS-Weapon-Stat-Billboard-And-Cash-Upgrade-System]] [[FPS-Weapon-Pickups-And-Inventory-Integration]]

## Info page layout, frames, crate radar (2026-12-01 late night)
Description under the name (y 42); HeroStage and StatsContainer y 70, 312 tall; `UI.StatHex` laid out for 380 x 312 (S 1, CY 149, tags 62 x 22 at 15 px). The loadout and the grid sit in inner frames (`KitBackOutset` 8 and 10), the grid's frame under the tabs. The upgrade pill carries the cash icon. Crates: odds as `UI.RarityRadar` (diamond, hexagon badges C R E L, % tags; old Odds bars hidden), the ten-roll note on a blue tinted pill, ROLL prices with the cash icon, the stage crate in WoodPlanks and Metal, 3D cards edgeless (slab Transparency 1), the roll's bars (`UI.CinematicBars`) kept through the reveal. STORE: one `Inner` frame under the tabs, tiles 222 x 188, buttons 14 px above the tile bottom, GUI Sibling. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

See [[Batch Log]].

## Bigger stat badges, centred hexagon (2026-12-02)
`UI.StatHex`: badges x1.3 (65 px) with 34 px icons; tags 26 px under the badge centre (their text clear of the badge box); every badge lifted by half the tag's drop so each badge-and-tag group centres on the chart, which sits at the frame's middle (CY 156; about 12 px to the frame above and below); fill triangles overlap 3 px (no seams). `UI.RarityRadar` (crates) does the same with `opts.badge` 1.27, `letter` 28, `tagGap` 24. The detail page's "Upgrade to Lv.N" sits under the button. [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

## Shared card hover, crates back (2026-12-02 afternoon)
- `UI.Effects.bindCard(card, art)`: the crate cards' hover as one helper (a white `GlowSoft` behind the art, the art to 1.1 with a tilt); the crate cards and every weapon shop card use it (developer: "the cursor white glow ... also happen on the weapons menu").
- Crates: Studio always counts as `GachaAllowed`; a restricted live player sees the crate menu, opens Standard with free rolls only ("FREE ROLLS ONLY"), cannot buy keys or roll for cash (the server refuses), and buys weapons in the shop. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## Previews face front: `UI.WeaponPose` (2026-12-03 night)
`ReplicatedStorage.UI.WeaponPose.lay(model, entry, flat?)` lays a catalog Blaster model out for a ViewportFrame, one copy for the weapon page's 3D stage and the crate cards: the muzzle (`MuzzleAttachment`) is read first (on half the guns it hangs on an invisible part), invisible parts go, the model is centred, the longest extent across the screen (melee: up), the thinnest toward the camera, `ShopViewRotation` on top, then a gun's muzzle to the right and above the centre. It returns the extents, longest first, for the camera fit. A box alone left 25 of 50 guns backwards (developer: "some of them are not facing front"). All 61 weapons checked in one grid. Every tool and viewmodel is fully welded to its Handle. [[2026-12-03 Civilians Round 2 Weapons Cars]]

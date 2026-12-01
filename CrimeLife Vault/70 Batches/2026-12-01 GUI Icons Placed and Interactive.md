---
type: batch
tags: [batch, gui, icons, hud]
updated: 2026-12-01
sources: ["[[2026-12-01 GUI Icons In and Interactive]] (prompt and 4 picker answers)", "Studio session 2026-12-01 (local file Crimelife city.rbxl)"]
---

# GUI Icons Placed and Interactive

## Asked for
"Here's the icons for all teh GUI, ensure they are well placed and make the icons interactive" (53 Google Flow icons from [[GUI Revamp Icon Prompts]]). Picks: shared pop plus a themed flourish per icon; status icons react to changes; a label on hover beside the HUD column; for the garage icon "Send me teh prompt" (the prompt was given in the reply; the CAR text stays until the icon arrives). Prompt: [[2026-12-01 GUI Icons In and Interactive]].

## What changed
**Art and modules**
- 53 icons trimmed to a square 512 and uploaded: `Art/GUIIcons/Icon<Name>.png`, ids in `roblox_ids.json`, source names in `source_files.json`. Crates is the gold-cornered wooden crate, CrateStandard the dark one with a padlock.
- `ReplicatedStorage.UI.Icons`: name to id (`Icons.Cash`, `Icons.Timer`...).
- `ReplicatedStorage.UI.IconFx`: `place(parent, name, props)` (an `Icon` ImageLabel, full colour, `IconName` set), `bind(button, icon)` (hover lifts to 1.15 with a Back ease and plays the flourish; press squashes to 0.82; release pops to 1.25 and settles), `hover(icon)` (an icon on no button), `flourish(icon)` (the icon's own move: crate lid hop, coins spin, gun recoil, map unfold, cart roll, key turn, eye blink, timer shake, bag jiggle and 12 more, all on a `IconScale` UIScale and Rotation, back to the rest pose), `react(icon)` (a bigger pop plus the flourish), `swap(icon, name)`, `label(button, text, side)` (a kit Tooltip on the top layer `IconTips`, DisplayOrder 60, right of the button or `"above"` it; mouse hover or a touch long press).
- `StarterPlayerScripts.IconFxBinder` reads attributes on any PlayerGui GUI, now or later: `IconName` (bind to the nearest button within three parents, else hover), `IconStatus` (`cash` on leaderstats Cash, `xp` on XP, `keys` on GachaKeys, `spray` on the Spraypaint attribute: those icons react on a change), `IconOnShow` (the move plays each time the icon comes on screen), `HoverLabel` + `HoverLabelSide` on a button.

**Placed (Edit, templates and Edit copies)**
- HUD column: Crates, Weapons, PlayerCard, Quests, CashShop, Store at 0.74 of the button, each with a hover label; ADMIN shows the Admin icon instead of its word; the CAR button keeps its word (garage icon pending).
- Cash: the HUD cash readout, the weapon shop and cash shop balances, the weapon detail price, the crate screen's cash; Key on the crate screen's keys; CashShop on cash shop tiers; Store on gamepass tiles; XP on the player card level row; CrateStandard and CratePremium on the crate select cards.
- World badges: Bank, Burger, Fuel, News, Slots on the five robbery overheads (the old text glyph hidden).
- City map side list: QuestGiver, Supplier, Friends; the minimap's MAP M hint: Map.
- Puzzles: Wire, Keypad, Fingerprint titles; Lockpick; Hack on the hack code and word scramble; Safe on the safe keypad title (built in `HeistClient`). Each plays its move when the puzzle opens.
- Death screen: Skull above the banner (the GuiTemplates copy and the Edit copy), plays on show.
- Touch: Aim on shoot, Reload on reload, Roll on the roll button (`Movement`, `CAS:SetImage`, no word).
- Admin panel rail: Players, Bank (heists), Admin (me), Server, Crates.
- Ammo card: Bullet before the count (template and Edit copy). Eye bar: EyeClosed left of the track (the round eye hidden).

**In code**
- `HeistClient`: the heist card rows lead with Timer, Duffel and Getaway (text moved right); the timer shakes every second of the last ten; the bag jiggles each tenth it fills.
- `StealthVignetteController`: the eye opens with a blink from the amber level and shuts below it (`IconFx.swap`).
- `WeaponaryShopController`: category tabs show Melee, Pistol, Rifle, Shotgun, Store full colour (50 x 30, the long guns no longer drawn thin), hover labels above the tabs; the level chip uses Upgrade, the spray chip Spray (reacts). The price row ("Upgrade to Lv.1" and coins) sat under the spray and level chips since the chips moved side by side: it now sits in the right column above UPGRADE (template and Edit copy).
- `LevelingHud`: the level-up popup's icon is LevelUp, untinted, plays on show. `Leveling.Constants.XP_ICON_ID` and `Spraypaint.Constants.ICON_ASSET_ID` point at the new XP and Spray icons.
- `NotificationController`: a Flow icon (any `UI.Icons` id) shows untinted and plays on show; older white glyphs still tint; line icons 18 px (were 14). Quest complete leads with Check (`QuestFeedbackController`), the free crate roll with Crates (`QuestTracker`).
- `CityMapController`: map and minimap tags lead with QuestGiver or Supplier.
- `SkinsCardController`: the spray burst is white (a tint darkened the colour icon), the price icon 14 px.

## Decisions
- Icons are full colour and never tinted (ImageColor3 multiplies: a lime or gold tint turns the art dark). Selected states show on the plate, not the icon.
- Interactivity is attribute driven (`IconName`, `IconStatus`, `IconOnShow`, `HoverLabel`) so templates and runtime clones need no code; code that sets the attributes after the GUI is on screen calls `IconFx.bind` / `IconFx.label` itself (both no-ops the second time).
- Hover labels: right of a column button, above a row of tabs (beside would cover the next tab).
- Unused for now (no slot yet): SMG, Sniper, Settings, Crouch, Sprint.

## Asset sources
All 53 icons: the developer's Google Flow renders from [[GUI Revamp Icon Prompts]], trimmed here and uploaded to the developer's account. Nothing from the World or the Creator Store.

## Statement check
- "ensure they are well placed": every placed icon read back by `AbsolutePosition` / `AbsoluteSize`; HUD column, heist card, weapon shop (tabs and detail), eye bar and ammo card seen in screenshots. Two overlaps found and fixed: the tab label over the next tab, and the old price row under the chips.
- "make the icons interactive": hover lift and flourish seen (crate button at scale 1.15 with its label), status reactions read back (four cash icons popped to 1.25 on a +250).
- [[Developer Statements]] GUI: no overlaps (above), no GUI cut (icons inside their frames), text still centred and padded (labels moved by padding, not re-aligned); no dash in new player text (labels are single words).

## Verified
Play: HUD column icons and the CRATES hover label; cash reactions on four icons; the heist card with all three icons; weapon shop tabs (labels above), detail page (Upgrade and Spray chips, price row above UPGRADE); a quest-complete notification icon untinted with its name (read back; the card faded before a capture). Edit: eye bar, ammo card, death skull position. No script errors on client or server. Mirrors: every changed or new script matches Studio by length and checksum.

## Not verified
The flourishes one by one (each was read as code, only the crate's hover was watched); the XP, keys and spray reactions; the eye opening in a real crouch near an enemy; the timer shake in a real robbery's last ten seconds; touch long press labels and the roll and touch icons on a phone; the admin rail and puzzle title icons in Play (seen in Edit); gamepad selection with the new icons.

## Left open
- The garage icon (prompt sent; CAR stays text until it comes).
- SMG, Sniper, Settings, Crouch, Sprint icons have no slot yet.
- In Studio tests, simulated clicks did not close the weapon shop through its X (`MouseButton1Click`); a real click was not tried.

## Links
[[2026-12-01 GUI Icons In and Interactive]] · [[GUI Revamp Icon Prompts]] · [[HUD and UI Shell]] · [[Weapon Shop and Upgrades]] · [[Notifications]] · [[Robbery Heists and Getaway]] · [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

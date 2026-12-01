---
type: batch
tags: [batch, gui, kit, weapons, vehicles, animation, mobile]
updated: 2026-12-01
sources: ["[[2026-12-01 Skins Frame Hex Stats Crate Hover Card Back Avatar Holster Tilt Car Prompt]] (prompt, 2 picker answers, 4 mid-batch additions)", "Studio session 2026-12-01 evening (local file Crimelife city.rbxl)"]
---

# Outline Weight, Hex Stats, Avatar Frame, Car Prompts

## Asked for
The skins card's inner frame fixed; the weapon stats in the hexagon radar style of a reference; the green crate button not shrinking on hover; no card faces visible while the roll spins; a frame for the glitched profile picture (picked: gold hexagon); no gap between the back weapon and the body; the head tilting a little right while aiming; a way into the car (picked: owner drives, others ride). Standing rule added: common sense, the whole feature ([[Common Sense Completeness]]). Added mid-batch: thicker outlines on every frame, pill, button and bar (cartoon look) and the glow drawn over the weapon in the 3D view; buttons inside frames and the map must carry the HUD buttons' outline, on every GUI; Edit icons drawn big while the test play draws them small (follow Play); a txt of prompts for every missing icon. Prompt: [[2026-12-01 Skins Frame Hex Stats Crate Hover Card Back Avatar Holster Tilt Car Prompt]].

## What changed
**Outlines, every GUI**
- Kit art redrawn (`tools/guikit/kit.py`, `OW` 5 css px, every rim, fill, track, star, divider and tab heavier), 46 pieces uploaded, `UI.Kit.PIECES` and `Art/GUIKit/roblox_ids.json` remapped; 390 already skinned images in Edit swapped in place.
- Rim weight (`UI.Kit.fitSlice`, called from `Kit.setImage`, so `Kit.set` state swaps, HeistClient, LevelingHud and every skin route through it): each sliced piece draws its outline at the HUD buttons' weight on screen, `20 px at 4x x SLICE_SCALE x Kit.hudScale()`, whatever UIScale its GUI runs at; only a box shorter than the piece's corners gets a thinner rim. Measured on the resting size (pop, hover, tilt and icon scales cancel out); in Play it refits on resize and on a viewport change. Cause of the thin in-frame buttons: the old fit read `AbsoluteSize` mid pop-in and kept that (BACK pill 1.7 px, CasinoJackpot 0.4 px). Read back in Play: 372 of 430 pieces at exactly the HUD weight (3.1 px at 1100 x 679), the rest are 20 to 24 px pills (2.5 to 2.7 px) and thin bars.
- Bars made tall enough for the rim: crate odds 8 to 14 px, pity 6 to 14, stamina 10 to 14 (Edit copy and `GuiTemplates.StaminaBar`), stealth meter 4 to 10 (`EyeBar` 22 to 28).
- Minimap: the kit's dark rim at the HUD weight, square or round (`CityMapController.placeMinimap`; it had a 2 px grey stroke).
- `Kit.hudScale()` is the HUD column's formula (`clamp(viewport.Y / 1080, 44 / 76, 1)`), now also used by `HudClusterScale` (one source; the script is mirrored for the first time).

**Edit follows Play** (developer: "the icons looks big in my viewport but small in the test play"): the Edit GUIs carried their UIScales at 1.0; they now hold Play's values at the developer's viewport (HUD column and admin button 0.629, crates 0.923, city map 0.862, minimap 0.75, garage 0.90, weapon card 0.699), and Kit reads the Edit viewport too, so rims match. The minimap's Edit copy sits where Play puts it (above the cash plate); the weapon card's Edit copy lost a stale back skin at the old bottom-right spot and was re-skinned. Compared by screenshot: column, minimap, cash plate and XP bar in the same places and sizes.

**Weapon page**
- Glow over the weapon: in the Global GUI the kit lifts the stage's contents to Z3, which tied the glow with the viewport (Z3) and the glow won by tree order. Viewport Z5 (template and Edit copy).
- Stats as a hexagon radar (`UI.StatHex`, art `tools/guikit/stathex.py` to `Art/GUIKit/Stats`): a navy chart with rings, a magenta to yellow polygon (each sector one colour of the ramp, a cut gem), dots on the vertices, six coloured hexagon badges with the stat icons and a value tag each; names on hover and on a long press (`HoverLabel`, IconFx reads it live now). Guns: DAMAGE (pellets shown as 15x8), FIRE RATE, MAGAZINE, RANGE, RELOAD, ACCURACY (100 minus 7 x spread). Melee: DAMAGE, SPEED, REACH, KNOCKBACK, BLEED (duration x damage per second), STUN. The polygon grows from the last weapon's shape (0.45 s Back). Built into the template in Edit (sample AK47) so Edit shows it; the controller only calls `StatHex.set`. The catalog now carries reloadTime, spread, raysPerShot, knockbackForce, bleed and stun (`WeaponShopService.CATALOG_ATTRIBUTES`).
- The rarity or price pill on the action button fits its word (COMMON crowded the 68 px pill).

**Skins card**: the inner well fits its tiles (`Kit.backSkin` divides by the UIScales above, `scaleAbove`).

**Crates**: wide buttons (more than 1.8 as wide as tall) pop through a UIScale (1.04 hover, 0.96 press) instead of the tilt that changed Size and Rotation (`UI.Effects`); every stage card carries its back art on both sides (`HiddenFace`) until its own flip (`CrateStage`), the winner's face painted at the flip.

**Player card**: a gold pointy-top hexagon frame (`AvatarFrame`, Pillow) with a round head-and-shoulders picture (`AvatarBust`, UICorner circle, dark rim) and the level shield on its lower right corner; the Well rule for the thumbnail removed.

**Back weapon gap**: `BackHolster.restPose` measures only visible parts (the crowbar's invisible 0.92 stud Handle made the box thicker than the bar). Read back: 0.06 studs (the set gap).

**Head tilt**: `ShoulderCamera.tilt(..., roll)`, `AIM_ROLL` 12 degrees toward the right shoulder, eased by the aim blend; the AimPitch remote carries the aim state (boolean only, a change at most ten times a second, always cleared at the end) into character attribute `Aiming`; `AimPitchView` eases the same roll on everyone else.

**Cars**: three passenger seats added to all six rigs (front passenger mirrored from the driver, two rear at 22 % of the chassis length back; checked on see-through copies), every seat `CanTouch` off (walking into a car seats nobody). `VehicleService.seatPrompts`: a Drive prompt on the DriveSeat (owner only) and a Ride prompt on each passenger seat, `OnePerButton`; the server checks every press (alive, not seated, seat free, 12 studs, only the owner drives) and seats with `Seat:Sit`; despawn empties every seat. `VehicleClient` shows Drive to the owner and Ride to everyone else, hides a taken seat's prompt and all of them while you sit. Out: jump, as before.

**Prompts (every prompt in the game)**: `UI.PromptUI` (now mirrored) gets a touch tap (`InputHoldBegin` / `InputHoldEnd`; Custom style prompts had no touch target, so on phones no prompt could be used) and an opt-in action word (`PromptLabel` attribute: a kit pill beside the key; the seat prompts use it, other prompts keep the key-only design).

**Hover tips**: an IconFx tip goes when its button moves out from under a still cursor (the HUD sliding away left "ADMIN" over the crate panel).

**Icon prompts**: `Art/GUIKit/Icon Prompts 2026-12-01b.txt` (IconKnockback, IconBleed, IconStun needed; IconFireRate, IconRange, IconSwingSpeed, IconReach optional).

## Decisions
- One outline weight on screen for every kit piece: the HUD buttons' (5 px at 1080 and up, scaled with the HUD).
- No CanvasGroup for new GUI pieces (a frame inside the first hexagon CanvasGroup never drew in the weapon shop GUI).
- Edit GUIs carry Play's layout scales at the developer's viewport.
- Seats are entered by prompt only; the owner drives, anyone else rides; prompts show their word only where marked `PromptLabel`.
- The avatar is the AvatarBust thumbnail in a round window.

## Asset sources
Nothing from the world or the Creator Store: the kit art, the hexagon chart, badge, triangle masks and avatar frame are drawn in Pillow (`tools/guikit/kit.py`, `tools/guikit/stathex.py`) and uploaded to the developer's account. Icons: the developer's Flow icons (stand-ins for knockback, bleed and stun until the new prompts come back).

## Statement check
- "Fix the inner frame inside of it": met (screenshot, tiles inside the well).
- "It looks generic, I want like this style": met, hexagon radar with coloured hexagon badges (screenshots, AK47 and Machete).
- "When I put my cursor on the crate green button, it shrinks horizontally": met (hovered: Size and Rotation unchanged, both axes grow 1.04).
- "During the roll, I saw the back of the card when it was spinning": met (all 12 cards back-only through the spin, the winner until its flip, sampled every 0.5 s).
- "My profile picture is glitched, provide a frame for it that suits the design": met (screenshot, horns whole, gold hexagon).
- "The back weapon has a gap between the body": met (0.06 studs read back).
- "When you aim, have the head tilt abit to the right": met (neck roll -12 degrees, up vector toward +X, back to 0 on release; Aiming attribute set and cleared).
- "For the car, there's no prompt to get in and drive": met (E seats the owner, SPACE out, Ride seats a rider, prompts hide while seated).
- "more thicker outlines ... the frame, the pills, the buttons, the bars": met; "the glow is on top of the weapons": met.
- "The button inside the frame doesn't have the outline that the HUD buttons have ... the map ... ALL GUIs": met for every sliced piece (372 / 430 exact, the rest limited by their height); round pictures (touch buttons, close, stars) scale with their size, see Left open.
- "the icons looks big in my viewport but small in the test play ... follow the size in the test play": met at the developer's viewport (1100 x 679).
- [[Developer Statements]]: no dash punctuation in new text; no GUI cut (pill fits its word); phones (tap on prompts, long press on stat badges); Edit is the truth (template and Edit copies rebuilt).

## Common sense extras
Beyond the literal asks: a touch tap for every ProximityPrompt in the game (none worked on phones); DRIVE / RIDE words on the seat prompts; prompts hide while seated and on taken seats; despawn empties passengers too; the hover tip no longer sticks when the HUD slides away; the rarity pill fits its word; the melee chart has its own six stats (a melee weapon has no magazine or reload); the stats polygon grows from the last weapon's shape; the catalog carries the stats the chart needs; HudClusterScale and Kit share one formula.

## Verified
Play: kit rims read back on every GUI; HUD and minimap screenshot; crate panel (buttons, tags, bars); weapon page (AK47, Machete, hover tip); player card; skins well; car buy, select, spawn, Drive (E), exit (SPACE), Ride (E on a passenger seat), prompt visibility; head roll by joint read-back; holster gap by geometry; crate hover; card faces through a roll. Edit: screenshot of the HUD at Play's scales. Mirrors: all 18 changed or new scripts match Studio by length and checksum. Console: no new script errors (asset `DnsResolve` failures: the Mac lost DNS during the session).

## Not verified
The prompt faces on screen (Studio's capture never draws prompt billboards; judged by key presses and properties); the touch tap and the DRIVE / RIDE pill on a phone; a second player riding while the owner drives; other players seeing the head roll; the rims at 1080p; crates in this Play only after setting `GachaAllowed` by hand (the PolicyService check failed with the network, crates fail closed by design).

## Left open
- Round pictures (touch buttons, close, stars, shield) keep their art's outline, which grows with their size (the fire button draws about 16 px at the old scale).
- New icons: knockback, bleed and stun use stand-ins (prompts in the txt).
- Friends and Players icons still blank (moderation), as before.
- No Claude Design board for the hexagon stats or the avatar frame this time (built in Studio from the reference image); the GUI Kit canvas still shows the old stat rows and avatar square.

## Links
[[2026-12-01 Skins Frame Hex Stats Crate Hover Card Back Avatar Holster Tilt Car Prompt]] · [[HUD and UI Shell]] · [[Weapon Shop and Upgrades]] · [[Player Card]] · [[Vehicles and Garage]] · [[Weapons and Blaster]] · [[Robbery Prompts]] · [[City Map and Navigation]] · [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]

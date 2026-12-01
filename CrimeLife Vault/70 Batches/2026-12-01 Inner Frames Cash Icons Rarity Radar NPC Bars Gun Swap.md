---
type: batch
tags: [batch, gui, npc, dialogue, crates, weapons, vehicles, notifications, map, cosmetics]
updated: 2026-12-01
sources: ["[[2026-12-01 Notification Layer Card Gaps Gun Swap Baton Skins Inner Frames Heist Card Cinematic Bars]] (prompt, follow-ups, 4 picker answers)", "Studio session 2026-12-01 late night (local file Crimelife city.rbxl)"]
---

# Inner Frames, Cash Icons, Rarity Radar, NPC Bars, Gun Swap

## Asked for
Notifications in front of every GUI; a gap under the STORE cards' buttons; the ammo card's bullet centred and the gun behind the frame; 3D crate cards without sharp edges; the car drag without delay; no camera readjust on a gun to gun swap; the map's PEOPLE space filled; the stats badges off the frame's edges; the skins palette cut cleanly; skin colour on the baton (and other weapons). Inner frames in the STORE and across the GUIs; the heist card organised with a divider, its + centred and its empty dialog fixed; crate textures; a cash icon on every cash amount; the NPC's dialog on the left with no "Your reply", every other GUI hidden and cinematic bars; cinematic bars while rolling. Mid-batch: the map icons flickering; the weapon description under the name and the stats frame as tall as the preview; the rarity bars as a hexagon style radar in the open space and the "Ten rolls save" note on a blue badge; the lone garage CARS tab removed; tabs joined to their inner frame; bigger small text everywhere; no logo over any text. Picks: bubble on the NPC's left; Roblox materials for the crates; bag dialog rebuilt with COMING SOON; "Diamond radar + badges".

## What changed
**Notifications**: `NotificationGui` DisplayOrder 200 (it was 30: under the crate screen 40, its stage 45, tied with the garage 30, under IconFx 60, UiParticles 90, PuzzleFx 100). Seen: NOT ENOUGH CASH over the open crate screen; the crate refusal now says how much more.

**Cash icon on every amount** (`UI.CashIcon`, new): `attach(label)` puts `Icons.Cash` right before a number's drawn text (the label's padding makes room, so the pair stays centred); `inline(label)` does it for a price inside words ("ROLL  300", "BUY  2,500", "UPGRADE  500") by spacing the text and centring the icon in the gap, re-done on every new text, hidden when the text ends in a word (FREE, OWNED, MAXED, 1 KEY). Positions use the icon's own screen-to-set ratio (TextBounds come after UIScale) and the text's measured shares. Wired: STORE tiers, heist haul, crate ROLL / ROLL x10 / ROLL AGAIN, garage balance, car and part prices and the action button, the weapon page's upgrade pill.

**Inner frames**: STORE (both pages in one `Inner` well, tiles 222 x 188 with the button 14 px above the tile's bottom, the GUI now Sibling), city map (robbery rows and people pills each in a well filling the column to the legend; rows 62 tall; pills share the width), weapon page (loadout and grid), quest log (list), profile (stat rows on a Card), bag dialog. `UI.Kit` back skins take `KitBackOutset` (px outside the list) and a scrolling list's rim sits 5 px outside its clip (the skins palette now cuts at the frame's inner edge). In a Global GUI the back shares the list's level and the list is moved after it once (a tie draws the later one on top). Tabs touch their frame (STORE `INNER_TOP = TAB_TOP + TAB_H`; weapon grid at y 46).

**Text**: `Kit.MIN_TEXT` 14: no kit text smaller (a box too short drops its top and bottom padding); the stats and rarity tags 15 px in bigger tags. `KitKeepAlign` attribute lets a label keep its left or right alignment (the kit centres everything else).

**Icons never on text**: the overlap probe (every visible icon against every visible text's drawn letters) reads 0 on the HUD, STORE, crates, map, weapon grid and info page, garage and profile.

**Map flicker**: a route redraw (each point you pass) cleared everything: the minimap's edge badge was destroyed and remade a quarter second later and GuidePoint went nil and back. Redraws now swap only the lines (`clearLines`); the badge resets on a new target or a cleared route. Seen walking: 117 lines swapped, edge badge destroyed 0 times, GuidePoint changed 0 times.

**Ammo card**: bullet centred (both centres at y 344), the gun's picture in `ArtClip`, a clip 6 px inside the rim.

**Crates**: the 3D cards' slab is invisible (only the drawn faces show, so the edge is the art's rounded corners); the crate model in WoodPlanks with Metal bands (the Premium gem stays neon); the odds as a diamond radar (`UI.RarityRadar`: navy rings, sectors in rarity colours, hexagon badges lettered C R E L with % tags, square-rooted reach so 2 % still shows; RARE top, EPIC right, LEGENDARY bottom, COMMON left; old bars hidden); "Ten rolls save 300 cash" on a bright blue pill. The roll's bars are the shared `UI.CinematicBars` and stay through the reveal (behind the reveal card) until you go back; SKIP only while it plays.

**Garage drag**: the drag turned the car only after release. The angle changes between frames (input events), but the car took only the change across `step()` (the release spin). It now takes the change since the last frame: 11 px of drag turns it 6.4 degrees the same frame. The lone CARS tab hides until the car on show is yours (then CARS, PAINT, RIMS, GLOW, UPGRADES).

**Gun to gun swap**: `ViewModelController.disable` deferred the shoulder camera exit, mouse lock clear, camera mode and zoom glide and skips them when another weapon is out (`equippedCount`); a first person swap keeps LockFirstPerson. Seen: MAC-10 to MP5, the camera's offset from the character identical every frame, LockCenter and ShoulderCam held.

**Skins on textured weapons**: `Cosmetics.SkinApplier` (now mirrored) lifts a MeshPart's TextureID or a SpecialMesh's TextureId while a skin is on (kept in attribute `SkinOriginalTexture`, put back on removal), so the colour shows: Baton, Baseball Bat, Snub Revolver. Seen: Acid on the Baton preview.

**Weapon info page**: the description under the name; HeroStage and StatsContainer both y 70, 312 tall; the radar laid out for 380 x 312 (S 1, CY 149: about 21 px above and below; round 1 had S 0.9 at 272).

**Heist card**: each row reads caption left, value right (TIME LEFT 4:10, HAUL 2,000 / 4,000 with the cash icon, GET AWAY 150 STUDS); the kit Divider between shown rows (ZIndex 3); the + is two outlined white bars centred on the drawn circle. **Bag upgrade dialog** rebuilt in the kit: UPGRADE YOUR BAG, what it does, BAG X2 and BAG X4 cards in an inner frame with grey COMING SOON (R$ price and OWNED once the pass ids are set), the X in its corner.

**NPC talk**: the bubble on the NPC's left (SizeOffset -0.62, tail pointing right, at most 45 % of the screen wide), the camera aiming a little left of the NPC so it sits mid screen; no YOUR REPLY; every other ScreenGui, Roblox's chat, player list, emotes and health, and the phone's thumbstick hidden and given back exactly; `UI.CinematicBars` slide in. Seen: bubble x 137 to 517 of 1100 beside a head at 563. A death mid-talk: talks are refused from afar or dead (the front check alone passed from the spawn), and the close-out waits for the death screen's restore (it puts back what was on at the death: the talk GUIs came back on and the HUD stayed off). The death screen sets PlayerGui attribute `DeathScreenUp` while it is up.

## Decisions
- Every cash amount carries the cash icon, just before the number.
- Panels use inner frames; tabs stand on their frame with no gap.
- No kit text under 14 px.
- An icon never sits on text (the probe is the check).
- NPC talk: bubble on the NPC's left, bars, everything else hidden.
- Crate odds are a diamond radar; the roll keeps its bars through the reveal.

## Asset sources
Nothing modelled or bought. Roblox materials on the stage crate; kit pieces (Well, Card, Divider, PillWhite tinted, StatHex badge art) for the new frames and the radar.

## Statement check
- "Notifications is behind every GUI": met (card over the crate screen).
- "gap for the coming soon button": met (14 px).
- "bullet ... centered vertically ... weapon ... behind the frame": met (screenshot, clip read back).
- "The 3d cards have sharp edges": met (screenshot of the ring).
- "When I drag the cars, it has a strong delay": met (frame log).
- "When I switch my guns, the camera has to readjust": met (frame log).
- "Why is there open space here, Fill in the space": met (map column).
- "not make the icons touch the bottom or the top of the stats frame": met (21 px).
- "The bottom skin palette isn't cleanly cut by the inner frame": met (rim outside the clip).
- "color doesn't apply for batons (check other weapons)": met (Baton, Bat, Snub Revolver were the textured ones).
- "Add inner frame inside of the store frame", "Utilise inner frames inside of GUIs": met (STORE, map, weapon page, quest log, profile, bag dialog).
- "Add like a divider ... the plus button is not centered ... empty GUI": met (screenshots of a copy of the card and the dialog).
- "Add textures on the model crates": met (Roblox materials).
- "Add money logo on every cash GUI indicator": met (list above).
- NPC "left side ... remove the label 'Your reply' ... hide other GUIs and add cinematic bars": met (screenshot and read back).
- "Add cinematic bars when you are rolling": the 3D roll already had bars; now the shared bars, kept through the reveal.
- "The icons in the map is flickering too": cause found (the edge badge remade on every route redraw), fixed.
- Follow-ups: description under the header, stats frame as tall as the preview, rarity radar, blue badge, garage tab, tabs joined, bigger small text, no logo over text: met (screenshots, probe).
- [[Developer Statements]]: no dash punctuation in new text; no overlaps (probe); phones (bubble width, thumbstick hidden while talking, 14 px floor).

## Common sense extras
The crate's NOT ENOUGH CASH says how much more; the bag dialog's buttons turn into the Robux price and OWNED by themselves once the pass ids exist; the quest log's empty state and rows draw over their new frame; a death mid-talk hands everything back; talks refused from afar or dead; the garage tab row returns with an owned car; the death screen's flag for anything else that hides GUIs on death.

## Verified
Play: STORE, map (and its flicker counters), garage (drag log, icons, tab), weapon grid and info page, skins on the Baton, crates (radar, badge, icons, error card over the screen, 3D roll with bars and the crate's materials), ammo card, gun swap log, profile, quest log, heist card (a copy with all rows), bag dialog, NPC talk (bubble numbers, hidden GUIs, bars), a death mid-talk and LEAVE (27 GUIs back, chat back). Overlap probe 0 on every panel opened. Mirrors: 22 changed or new scripts match Studio. Saved to the local file.

## Not verified
Phones and tablets; the heist card in a real robbery with a bag (checked on a copy: the test robbery's police killed the tester); the bag dialog opened by its + in a robbery (opened by hand); quest rows over the new frame with a real accepted quest (z set in code); the roll's bars through a ten roll reveal.

## Left open
- Studio is ahead of the repo on 5 scripts nobody touched this batch (`HeistShared.Config`, `Wanted.Constants`, `Heist.Tests.RunAll`, `Wanted.PoliceDispatcher`, `UnitTest.Cases.Admin_Test`) and the repo still lists `ServerStorage.AdminPanel` scripts Studio no longer has; 25 stray space-named files in `CityScripts/`.
- A skin on a textured weapon paints over its print (wood grain on the bat) while it is on.

## Links
[[2026-12-01 Notification Layer Card Gaps Gun Swap Baton Skins Inner Frames Heist Card Cinematic Bars]] · [[HUD and UI Shell]] · [[Notifications]] · [[City Map and Navigation]] · [[Weapon Shop and Upgrades]] · [[Weapons and Blaster]] · [[Viewmodels and Weapon Animation]] · [[Cosmetics and Skins]] · [[Vehicles and Garage]] · [[Robbery Heists and Getaway]] · [[Quests and Dialogue]] · [[Death Screen]] · [[Player Card]] · [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

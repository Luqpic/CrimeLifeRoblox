---
type: batch
tags: [batch, gui, gacha, vehicles, puzzles, performance, admin]
updated: 2026-12-01
sources: ["[[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]] (prompt and 8 picker answers)", "Studio session 2026-12-01 night (developer asleep)"]
---

# Big Batch: Cinematic Crates, Cars, Puzzles, Optimisation

## Asked for
Admin roll controls; a cinematic crate roll like OBT's; cars (OBT's system reused, a garage with your own customised car, low-poly Creator Store cars with variants, buy different cars, spawn anywhere by pointing, green or red); puzzle GUIs redrawn as stacked pieces with no cropped edges (lockpick first); the weapon info page revamped; 3D cards; every GUI fading and sliding together; transitions between pages; a live minimap route; heavy optimisation; the ammo readout aligned with a weapon picture behind it; every weapon image diagonal. The developer was going to sleep: no questions after the pickers, every call written down here. Prompt: [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]].

## What changed
**HUD and transitions**
- Ammo card (`Blaster.Scripts.GuiController` + its `BlasterGui` template and the Edit copy): a fixed 236 x 92 card, the name centred on top, count and magazine on one baseline, the weapon's diagonal icon behind at 0.55 transparency. Melee shows the name alone in a 64 tall card.
- Diagonal weapon images: the 61 Flow icons rotated 38 degrees (muzzle up right), trimmed and centred on a square 512 canvas (`Art/WeaponIconsDiagonal`, uploaded), `ReplicatedStorage.UI.WeaponIconsDiagonal`. Every Tool's `TextureId` is the diagonal one (hotbar, inventory, shop grid), and the crate cards and ammo card use it. The weapon info page's 3D model no longer spins edge-on: it lies diagonal and sways, framed from its real on-screen extent.
- One HUD motion: `UI.Panels` owns the HUD while a panel is up. Every top-level piece of 12 HUD ScreenGuis slides past its nearest edge and fades together (out 0.24 s, back 0.34 s), with no input while away. The five old separate hides are gone (the column slide in `HudButtonEffects`, the `Enabled` toggles, the minimap fade, the tracker and stars cuts, the admin button). `Panels.hudAway()` tells placement code to leave a piece alone.
- Page transitions: `Transitions.swap(from, to, dir)` (the old page drifts 36 px and fades out while the new one drifts in) on the admin tabs, the weapon grid and detail pages, the crate pages and the garage strip; `Transitions.refresh(root)` re-reads a tree's resting look.
- Live minimap route (`CityMapController`): the line starts at you every frame, the part behind you is gone, and straying 45 studs off it asks for a new route (at most every 3 s). The map itself already panned with you.
- Text on gold, lime and red buttons is white everywhere (from the gacha batch; the ADMIN label confirmed white in Play).

**Puzzles** (round 2, `tools/guikit/puzzles.py`, `Art/GUIKit/Puzzles`, 13 pieces in `UI.Kit`)
- Cause of the cropped look: the old padlock's shackle ran past its sheet cell, so slicing cut it flat, and the lockpick frame clipped its children. New pieces are exported at their full canvas (every edge checked transparent) and the lockpick frame no longer clips.
- Lockpick: stacked drawn layers (shackle, brass body, steel dial with the zone groove, one zone arc per difficulty, the pick as a dial hand, a gold keyhole hub), a glass progress tube, a title and a one-line how-to. The pick turns about the dial centre; the shackle springs up on a solve. Same timing game (developer pick).
- Wire splice: drawn cable-and-plug wires tinted per colour, ported sockets with the colour's name, and the picked plug slides out. Hints shortened so none is cut. Safe keypad, hack code and word scramble got their titles and button words back (the old art had them baked in); small screens use a plain screen piece (the power LED read as a stray dot).

**Weapon info page**: a lit stage behind the model (the rarity colour as glow), dark chips side by side under it (lime and blue had no contrast on white), and stat rows as a navy label pill and a value plate over a full bar. The runtime page comes from `ReplicatedStorage.GuiTemplates.WeaponaryShop`, not the StarterGui copy (see Engine Traps).

**Crates**
- Admin CRATES tab (picked all four): give or take free rolls and keys, force the next roll (a rarity or a weapon, shown as "Next roll"), reset pity, one free roll for everyone (confirm click). Server: `GachaService.adminAdjust`, `forceNext`, `resetPity`; `Admin.Actions` giveRolls, giveKeys, forceNextRoll, resetPity, freeRollAll; limits in `Admin.Config`.
- Cinematic roll (`ReplicatedStorage.Gacha.CrateStage`, picked "A 3D crate stage"): the panel steps aside, letterbox bars and SKIP, the camera glides into a dark lit room built high above the city. The crate is the city's own warehouse weapon cache box (`Gacha.StageCrate`, a lid plate added); it shakes with ticking that speeds up, the lid blows off with a flash and sparks, 12 real 3D cards (the drawn card back on one face, the weapon on the other) fly into a ring and spin clockwise, the losers sink back and the winners come forward and flip, each with its rarity's burst (a Legendary shakes the camera and rains coins). Then the reveal page opens face up over the stage. x10 is one spin, then ten flips.
- The crate select cards lift and lean toward the pointer with a moving glare (picked crate select cards).

**Cars** (picked "Cash only", "Near you, one car", OBT's full set)
- Bodies: GlazzVex "Low Poly Cars Pack" (Creator Store 78100533916748), six cars split into a body and four wheels with the mesh splitter (Car5 and Car6 split badly, the truck and the police car were left out). Rigged to OBT's `Chassis` contract in `ReplicatedStorage.Vehicles.Cars` (a collider box, Force and Turn, wheel attachments and Motor6Ds, corner ballast, DriveSeat, underglow strip).
- `Vehicles.Chassis` is OBT's, copied unchanged from the mirror. `Vehicles.Catalog`: Getaway Hatch 2,500, Hauler Wagon 6,000, Cruiser 12,000, City Cab 18,000, Crew Van 25,000, Mobster Classic 40,000; 7 paints (500), 7 rims (another car's wheels, 750), 7 underglows (1,000), Engine, Tyres and Handling in 3 levels (1,500, 3,500, 7,000).
- Paints are recoloured copies of each car's own texture (body hue shifted, glass, chrome, lights and tyres kept; `Art/Cars/Paint`, 36 uploads), because a MeshPart's Color does not tint its texture and runtime recolouring needs images the creator owns.
- `ServerScriptService.Vehicles.VehicleService`: ownership, prices, saves in `profile.Data.cars`, one car per player in `workspace.PlayerCars` (streamed to its owner), only the owner can drive it, parked cars anchored after 3 s still.
- `Vehicles.Placement`: one test for the client's ghost and the server's spawn: within 150 studs, ground slope under about 32 degrees, nothing solid 60 studs above (indoors), nothing in the car's box.
- `StarterPlayerScripts.VehicleClient` + `StarterGui.GarageGui`: a placeholder garage room above the city (concrete floor, lime bay lines, turntable, warm light), the menu round the car (tabs CARS, PAINT, RIMS, GLOW, UPGRADES; the item strip with each car pictured; the car's card with stats, BUY or EQUIP and SPAWN), fit-scaled to the safe area. SPAWN turns the car into a green or red ghost under the pointer with the reason (R rotates, right click cancels); a click parks it. Driving runs the chassis on your client; SHIFT brakes, SPACE gets out. A CAR button tops the HUD column (ADMIN moved one slot up, or beside CRATES on short screens) and G opens the garage.

**Optimisation** (picked "Small visual trades OK")
- Untagged static decoration only (anything tagged, NPCs, seats, spawns, tools and cars untouched): shadows off on 27,746 small (under 4 studs) or see-through parts, touch events off on 18,271 parts (only two components use `.Touched`, both tagged), collisions off on 14,669 tiny anchored bits under 1.2 studs. World totals: shadow casters 78,135 to 50,755, CanTouch 29,784 to 11,865, colliders under 2 studs 38,439 to 24,008.
- The menu blur is disabled between menus (it stayed enabled at size 0). The server is not the bottleneck: its busiest code over 5 s was the heist zone sweep at about 0.6 ms.

## Decisions
- Admin, cars, stage and optimisation calls written down here because the developer was asleep (rule: decide and record).
- Players start with no car (Cash only): the Getaway Hatch at 2,500 is the first buy.
- The garage room and the crate room are client-only builds high above the city (never replicated, removed on close).
- Optimisation by rule, not by list: the same rule can be re-run or reversed.

## Asset sources
Cars: Creator Store (GlazzVex pack 78100533916748, free; Darkerio's pack was rejected for real-brand cars). Paints: derived from those textures. Puzzle pieces, diagonal icons: drawn or derived here, uploaded to the developer's account. Stage crate: the world's own warehouse box.

## Statement check
- "Add rolls for admins to control": met, tested (forced Legendary rolled a Legendary M249, the force cleared).
- "it doesn't feel climatic ... I want that too": met, the stage plays; seen mid-spin and at the flip.
- Cars ("own customised car on a garage", "buy different cars", "spawn where you want ... green ... red"): met, tested buy, paint, ghost (BLOCKED and CLICK TO PARK), spawn, drive at 73 studs/s, get out, park.
- Puzzles "cropped out ... edges trimmed ... individual elements added on top of each other": met, every piece has transparent edges, seen in Edit.
- Weapon info page, 3D cards, synced fades (read-back: all eight pieces left and returned together), transitions, live route, ammo alignment, diagonal images: done as above.
- "heavy optimisation": done structurally; frame rate not measurable in an unfocused Studio (see Not verified).
- No dash punctuation in new player text; no outlines cut; menus blur except the garage and crate stage (they replace the world view).

## Verified
Play: ammo card, hotbar and shop with diagonal icons, synced HUD hide and return (positions and opacity read back), admin CRATES tab and a forced roll, the crate stage (ring mid-spin, Legendary flip with coin rain), the reveal page after it, the garage (buy, paint, equip), placement ghost, spawn, driving, getting out, parking. Edit: lockpick, wire splice, pattern memory, scramble screens. Mirrors: every changed or new script matches Studio by length and checksum.

## Not verified
Frame rate on a real device (Studio caps an unfocused window near 16 FPS and the batch count moves with the camera); the live route trimming and rerouting in Play; the weapon page's stat plates after the ALWAYS fix; the crate card tilt; the garage RIMS, GLOW and UPGRADES tabs in Play; other players seeing your car's wheels turn (only the driver poses wheels); phones and gamepad for the garage, placement and driving; a real robbery through the redrawn puzzles.

## Left open
- Wheels of someone else's car do not spin or steer on your screen yet.
- Garage and car icons for the HUD set (the CAR button is a text placeholder); add a garage icon to [[GUI Revamp Icon Prompts]].
- The garage room is a placeholder (developer's words).
- Touch controls for placement (a tap places straight away) and driving.
- Studio: the Mac was at 24 GB of 24.6 GB swap and the viewport had collapsed while the display slept; a `caffeinate` keep-awake ran for this session.

## Links
[[2026-12-01 Weapon Icons and Gacha Card Ring]] · [[Vehicles and Garage]] · [[HUD and UI Shell]] · [[Robbery Puzzles]] · [[Weapon Shop and Upgrades]] · [[Admin Panel]] · [[City Map and Navigation]] · [[Performance Measurement]]

---
type: batch
tags: [batch, vehicles, gui, crates, store, weapons, robbery, police, casino]
updated: 2026-12-02
sources: ["[[2026-12-02 Car Crashes Car Health Menu Lock Purchase Feedback Tabs Crate Cards Police Casino Timer]] (prompt, 2 follow-ups, 4 picker answers)", "Studio session 2026-12-02 (local file Crimelife city.rbxl)", "OBT studio-mirror ServerScriptService/Vehicles (VehicleService ram, Armor, Trees) and ReplicatedStorage/Vehicles/Crash.lua (read as reference, not changed)"]
---

# Car Crashes, Car Health, Menu Lock, Buy Celebrations

## Asked for
Cars that crash into players, enemies, road objects, trees and bushes (OBT's crash system as the reference); enemies shooting cars, a car at 0 health exploding and killing whoever is inside, a health bar in the car HUD; a menu putting the weapon away and stopping the player; buying a car or an upgrade that feels rewarding. Bugs: tabs that fade on hover and switch colour on a click with no bounce (the icon still bounces); a gap under the inner frames; gamepass cards in the cash cards' format; the WEAPON CRATES ribbon; crate cards with the chest on the top left corner, roll buttons on the left, no ten-roll note and a rolling card preview along the bottom (both crates); the getaway counting inside SlowFoods; police at the casino and news station ignoring wanted players; the ACCESS CODE title lower and bigger; the cash burst on the new cash icon; overhead text fixed in size like its background; dark lines in the radar fill; "Upgrade to Lv.5" over its button ("GOLDEN RULE IN OUR GAME, NO WEIRD OVERLAPS"); the casino upload timer stalling. Follow-ups: gamepass cards centred, scrolled and framed like the cash cards; an inner frame for the crate buy buttons; much bigger rarity letters and stat icons; the stats hexagon centred between the stats. Picks: objects topple and come back; bullets and hard crashes hurt cars, 30 s respawn; big celebration; every full menu locks you, driving excluded.

## What changed
**Car crashes** (`ServerScriptService.Vehicles.CarCrash`, new Script; `StarterPlayerScripts.CarCrashClient`, new): OBT's ram, crash and tree system for CrimeLife. Rams: every 0.1 s a driven car at 18 studs/s or more throws and hurts the people in its box ahead (NPCs 0.9, players 0.3 of their health at top speed), credited to the driver through `ShotResolver.hurt` (wanted stars, kill pay), PvP and faction rules decide who may be hit; each costs the car 3. Hard crashes: the flat speed dropping 25 studs/s or more within 0.15 s costs `(drop - 15) x 0.6` health. Knocks: tag `CarKnock` (attribute `KnockKind` tree / bush / prop) on 429 trees, 619 bushes and 338 street lamps, hydrants, bins and benches (base between y -10 and 20); the driver's client sees one ahead at its speed (bush 8, prop 16, tree 30 studs/s), stops colliding with it, asks the server (`Vehicles.Remotes.Knock`, checked: tag, driver, speed, reach, finite direction, 12 a second) and plays the hit; every client topples it toward the drive (accelerating, a bounce, lies 2.5 s, fades), a bush bursts into leaf chips; back after 60 s. Sounds: Creator Store car crash, wood snap, brush impact, metal clang.

**Car health** (`ServerScriptService.Vehicles.CarHealth`, new): every car spawns with `Health` / `MaxHealth` 100 (`Catalog.CAR_HEALTH`) and a hood smoke (under 40 %) and fire (under 20 %). A ray that ends on a car's body hurts it (NPC shots lose damage with range as on players); an RPG blast hurts it 1.5 x; a player never hurts their own car or the one they ride, another player's only where PvP lets them hurt its owner. The police and gangs now see a driver through the car (its body is no cover in `hasLineOfSight`). At 0: an explosion (look and bang, the heist explosion sound, the RPG blast flash), everyone inside dies, people within 14 studs are hurt and thrown, the car flies apart and fades; its owner waits `Catalog.WRECK_WAIT` 30 s ("Your car was wrecked. A new one is ready in N s."). The drive HUD has a health row (car icon, kit bar lime, gold, red, the number; it pops on each hit).

**Menu lock** (`UI.Panels`): STORE, weapons, crates, garage, profile, quests, city map, bag upgrade and admin put the weapon away and disable the controls while open; nothing changes while seated (driving).

**Buy celebrations** (`VehicleClient`): a car bought: the camera swoops round it, a gold flash and light, confetti and coins, NEW CAR ribbon with its name, a fanfare. An upgrade, paint, rims or glow: a lime flash, sparks at the stat bar, UPGRADED (or NEW PAINT / NEW RIMS / NEW UNDERGLOW) with the level, a level-up sound.

**STORE**: tabs (`Effects.bindTab`) fade a highlight on hover and switch on a click with no size change; their icons still bounce (IconFx). Both pages are the same scrolling list filling the inner frame (cut at its edge, cards 14 px in and centred, the bar in the right padding, no bar when it fits); 26 px under the frame. Gamepass cards in the cash card's format (plate with the pass icon, name, line, lime button).

**Crates**: WEAPON CRATES ribbon (the panel no longer clips; the reveal clips its rays); each card's chest overhangs its top left corner; the roll and buy buttons in an inner frame on the left; the odds diamond on the right with 1.27 x badges and 28 px letters, each badge and tag group centred on the diamond; a strip of the crate's weapon cards sliding left to right along the bottom (`UI.CardMarquee`, new); the ten-roll note gone.

**Weapon page**: the stats badges 65 px with 34 px icons, every badge and tag group centred on the hexagon (now in the frame's middle), tags clear of the badges; no dark seams in the fill (triangles overlap 3 px); "Upgrade to Lv.N" under its button.

**Robberies and police**: guard posts wake for a wanted player within sight range outside a robbery (casino, news station); SlowFoods' restaurant zone covers the building to its walls (the getaway no longer counts inside); the casino upload range 18 (was 12), its label reads COME BACK m:ss while nobody holds it, and a failing component no longer ends a location's heartbeat for good (`LocationServer` tick in a pcall, each error warned once).

**Smaller**: ACCESS CODE title 26 px down, size 26; the cash burst, claim coins and UiParticles coins on `Icons.Cash`; every overhead fixed in pixels (`OverheadFixedSize`, new: 34 px a stud, 120 studs view distance when none was set); cash icons placed again once their text draws (the garage's Tyres and Handling prices had theirs on the "1,").

## Decisions
- Cars have health; gunfire, blasts, crashes and rams cost it; 0 explodes and kills everyone inside; 30 s before a new one.
- Knocked trees, lamps and props fall and come back in 60 s; bushes burst.
- Full menus lock the player (weapon away, no walking); driving excluded.
- Tabs never scale: hover fades, a click switches; the icon moves.
- Charts centre their badge-and-tag groups, not their badges.

## Asset sources
World: 1,386 existing trees, bushes, lamps, hydrants, bins and benches tagged, nothing new placed. Creator Store sounds: 7340406466 (car crash), 1924099373 (wood snap), 9116143977 and 9125819216 (Pro Sound Effects brush and metal). Game's own: HeistShared ExplosionSound, RPGBlast, `Icons.Garage`, kit Well / BarTrack / FillWhite. Built-in particle textures for smoke and fire. No Blender, nothing bought.

## Statement check
- Crashes into players, enemies, road objects, trees and bushes: met (ram log: a dummy at 100 took 65 and flew at 62 studs/s; a hydrant and a lamp knocked; a tree lying on the ground in a capture).
- Enemies shoot the car, it explodes, the player dies, a HUD health bar: met (smugglers took it from 84 to 32; smoke, fire, the bar going gold then red; the explosion killed the driver; refused spawn for 30 s).
- Menu: weapon away and no moving: met (Crowbar unequipped, W moved 0 studs; walking back on close; seated, controls stay on).
- Purchases rewarding: met (captures of NEW CAR and UPGRADED).
- Tabs, inner frame gap, gamepass cards, ribbon, crate cards, both crates: met (captures; probe 0 on STORE, crates, garage, weapon page).
- Getaway in SlowFoods: zone now spans the walls (x 37 to 123, z 1685 to 1758); not walked in a real robbery.
- Police at casino and news station: met (a news station guard shot a wanted tester in 6 s; a bush in the line of sight blocks it, as for any shot).
- ACCESS CODE, cash burst icon, overheads, radar lines, upgrade label: met (captures, 23 of 23 billboards in pixels).
- Casino timer: a mock desk reads UPLOAD 0:25, COME BACK 0:25 when away, resumes on return, HACKED at the end; the heartbeat can no longer die on one error; not run in a real casino robbery.
- Follow-ups (cards centred, scroll and frame, buy buttons' inner frame, bigger letters and icons, hexagon centred): met (measured: pass cards at the cash cards' x; badge groups within 1 px of the chart's centre lines).
- [[Developer Statements]]: no overlaps (probe 0), no dash punctuation in new text, phones (bar and HUD row sized like the rest; not run on a phone).

## Common sense extras
The garage refuses a spawn during the wreck wait and says how long; a destroyed car frees the garage; a wrecked car is never re-parked; seats and prompts die with it; passengers can't shoot their own ride; a driver's knock costs a little speed and kicks the camera (no drift: the kick is undone before the camera scripts run); objects streamed in while down stay hidden; parts arriving later come in hidden; the toppling probe ignores non-colliding parts (the roads' night light panel at y 14); the shot camera kick is per rider; the store's last pass row scrolls into view; Edit copies rebuilt (crate cards, STORE, stats hexagon, drive HUD).

## Verified
Play: STORE (hover, click, both pages, scrolled), crates (twice), garage (buy, upgrade, celebrations, prices), weapon page, drive HUD, knock, ram, wall crash, gunfire, smoke and fire, explosion and death, wreck wait, menu lock and its driving exception, wanted guard, upload desk (mock). Mirrors: 27 changed or new scripts match Studio. Saved to the local file.

## Not verified
Phones and tablets; two players (ramming another player, shooting another player's car, a passenger in an exploding car); a real casino upload and a real SlowFoods getaway; the explosion's look (the death screen covered it); a bush or a palm knocked by driving (lamps, hydrant and a scripted tree only).

## Left open
- A knocked object comes back solid even if a car is parked in its spot.
- The upgrade cards (Engine, Tyres, Handling) have empty icon wells: icons needed.
- Gangs shoot a parked or slow car on sight: 100 health lasts about 25 pistol hits; say if cars should be tougher.

## Links
[[2026-12-02 Car Crashes Car Health Menu Lock Purchase Feedback Tabs Crate Cards Police Casino Timer]] · [[Vehicles and Garage]] · [[HUD and UI Shell]] · [[Gamepasses]] · [[Weapon Shop and Upgrades]] · [[Weapons and Blaster]] · [[Robbery Heists and Getaway]] · [[Police and Wanted]] · [[Nameplates and Billboards]] · [[Economy and Cash]] · [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

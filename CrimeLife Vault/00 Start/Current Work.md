---
type: reference
tags: [start, in-progress]
updated: 2026-12-24
sources: ["The developer's request, 2026-11-20 evening: [[2026-11-20 Quest NPCs Combat Stealth Gacha]]"]
---

# Current Work

**Read this first after a context compaction.** It holds the request in progress, every answer the developer gave, what is done and what is next. Update it after each step. When a part is finished, it moves to a batch note in `70 Batches/` and the line here says so.

## Request (2026-12-24, midday): the crew stays at work, the first member is rolled by the player, an agent hunts for bugs. DONE
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-24 Crew Stays At Work And First Roll|prompt]]. Roll **right at the start**, with **the crate's real odds**; one agent reads the code for more bugs (developer asked for it). Seen live: Twist had the Loader job and was the "ride" goal's guest in slot 1, so he walked along and his post stood empty.
- [x] 1. A job wins over the opening's guest; nobody leaves a post unless told to (COME WITH ME).
- [x] 2. The first roll: goal "roll", the free recruit crate, the cab, walks along, takes the press.
- [x] 3. The agent's findings: check each, fix the real ones.
- [x] 4. Unit suite, heist suite, cheater, walk from the first second on PC and a small phone, save, notes, commit, push. Batch: [[70 Batches/2026-12-24 Crew Stays At Work And First Roll|2026-12-24 Crew Stays At Work And First Roll]]. **Next:** the developer plays it as a new player ([[Open Items]]).

## Request (2026-12-24): gun prices follow the runs, like the cars. DONE
Developer: "Yep" to "Should gun prices follow the runs like the cars?". Picks: **"Crate climbs too"** ($300, then 20 % more for each roll paid, like the recruit crate; price tags up by rarity: Common and Rare run 1, Epic run 2, Legendary run 3; this replaces the plan's "the weapon crate stays $300") and **"10 levels, by run"** (upgrades: +5 damage a level as before, level 1 $500, each 2.5 times the last, 10 at most; more than 10 already owned counts as 10). Studio is free (the GUI chat said so, saved 06:24); Claude saves after the tests; never published.
- [x] 1. `Gacha.Config`, `GachaService`, schema, crate page.
- [x] 2. `Weapons.UpgradeConfig`, `WeaponUpgradeService`, weapon page.
- [x] 3. Price attributes in `ServerStorage.Weapons`.
- [x] 4. Unit suite, walk on PC and a small phone, save, notes, commit, push. Batch: [[70 Batches/2026-12-24 Gun Prices By Run|2026-12-24 Gun Prices By Run]]. **Next:** the developer's word on Claude's calls ([[Open Items]]).

## Request (2026-12-23 night): the 30 newcomers' own animation sets, a crew-member skill, all 75 into the game. DONE, saved 2026-12-24
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-23 Newcomer Animation Sets And Crew Skill|prompt]]. Into the game: yes, when the GUI chat is out of the main place; new abilities for the new Legendaries; go straight through.
- [x] 1. Rarity, role, weapons, traits of the 30 (`Crew.Config` in the mirror).
- [x] 2. Clips in the open Blender: idle, walk, run, calm walk, weapon holds, Legendary ability clips (`Blender/_skill/CrimeLife/Civilians/crew_motion.py`, `crew_walk_clips.py`, `Weapons/crew_holds.py`).
- [x] 3. Uploaded, seen on the looks in the lab; the clothes of all 75 rebuilt so nothing comes through in motion (`Art/Crew/kit/kit.py`).
- [x] 4. The skill `crimelife-add-crew-member`.
- [x] 5. In the main place: clothes, scripts, admin tiles, tests 628 / 628, saved, not published. Batch: [[70 Batches/2026-12-24 Newcomer Animation Sets And Crew Skill|2026-12-24 Newcomer Animation Sets And Crew Skill]]. **Next:** the developer's look (first lines of [[Open Items]]).

## Request (2026-12-23, separate chat): crew look like their movie counterparts; 3D clothing experiment on Thomas Shelby. DONE, in the game since 2026-12-24
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-23 Crew Movie Looks 3D Clothing Experiment|prompt]]. Built in its own lab place, not in the main place (another chat works there). Stop for the developer's verdict after the test character.
- [x] 1 to 3. Built, dressed, compared, run in Play: [[70 Batches/2026-12-23 Crew 3D Clothing Test Thomas Shelby|batch note]] (ids, fits, pipeline). `Art/Crew/Sheets/thomas_first_test.jpg`. **Verdict: 3D for everyone; faces may repeat.**
- [x] 4. Thomas: neck gap at the collar and coat tails fixed.
- [x] 5. One clothing kit (`Art/Crew/kit/`) and a spec per character; costumes checked against photos.
- [x] 6. All 45 dressed in the Crew Look Lab, before and after sheets (`Art/Crew/Sheets/crew_1.jpg` to `crew_9.jpg`): [[70 Batches/2026-12-23 Crew 3D Clothes All 45|2026-12-23 Crew 3D Clothes All 45]].
- [x] 7. The pipeline saved as a project skill: `roblox-character-looks`.
- [x] 8. The developer's review (seven points): sharp clothes, hint names, hair and beard one colour, hats on the scalp, the eye patch, the Joker's white face, 30 newcomers. All 75 in the lab: [[70 Batches/2026-12-23 Crew Sharp Clothes Names And 30 Newcomers|2026-12-23 Crew Sharp Clothes Names And 30 Newcomers]].
- [x] 9. Second review passed ("Nice work", 2026-12-23 night; picker "Yes, into the game"). All 75 into the game (what it takes: [[Crew]], last section), when no other chat works in the main place; then guns, cars, busts, ragdoll and a phone.

## Request (2026-12-23, evening): car prices, gold bar, sharpen the flow, stress test for loopholes. DONE
Batch: [[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]].
Prompt: [[90 Reference/Original Prompts/Tycoon/2026-12-23 Car Prices Gold Bar Sharpen The Flow Stress Test|prompt]]. Local file `Crimelife city .rbxl`; Claude saves after each verified part; never published. Mirror scripts pushed to Studio by hand.
- [x] 1. Gold bar: own mesh (asset 108155435684219, `Art/Props/GoldBar`), 216 bars on the vault racks and in the casino, the loose bar and the carried one; gold registers off Metal.
- [x] 2. Car prices by run (`Vehicles.Catalog`), shown short in the garage.
- [x] 3. Loopholes fixed in the scripts (haul split, arrest, tips, shield, plotless players, loan, used goods, scrap, challenges): prove each in Play.
- [x] 4. Unit suite, heist suite, PC and phone walk, save, commit, push.
- [x] 5. Batch note, Tycoon, Robbery, Garage, Crew notes, Open Items, decisions, traps.

## Request (2026-12-23, evening): GUI revamp from the YorusDevs video. DONE, saved 2026-12-24
Prompt, picks and the video's method: [[90 Reference/Original Prompts/Tycoon/2026-12-23 GUI Revamp From The YorusDevs Video|prompt]]. The look, layout, modules and traps: [[Comic GUI Kit]]. Local file `Crimelife city .rbxl`; Claude saves after each checked part; never published. Backup from before: `Roblox Games/Archive/Crimelife city BACKUP pre-comic-gui 2026-12-23.rbxl`.
- [x] 1. to 3. Video studied; six concepts (`Art/GUI3/concepts/`); picks: **Comic 3**, odds as a list, tilt + 3D stage, save and upload yes.
- [x] 4. The Crates screen in game, then two follow-ups: "ensure the buttons in the 3d GUI are responsive ... when I hover my mouse ... make it look 1:1 to their reference" and "Apply what we did but for all the other GUIs to synchronise the styling and layout of all GUIs. You may use agents for effective output for this session" (so no stop for approval after Crates).
- [x] 5. The shared layer: 102 kit pieces swapped to the comic art, windows on paper with a burst title and burst X (`Kit.window`), `UI.StreetSet`, `UI.StreetStage`, `UI.Lively`, `BuildScripts.ComicBuild`, `FreshModules`. Saved 2026-12-23.
- [x] 6. Six agents, one Studio, each its own GUIs: weapons; store and profile; garage; crew; HUD, map, loading and death screens; puzzles, modals, casino, arrest, admin.
- [x] 7. Claude's own pass on PC and phone sizes, the unit suites, save, mirrors, batch note, commit, push. Batch: [[70 Batches/2026-12-24 Getaway Comic GUI Revamp|2026-12-24 Getaway Comic GUI Revamp]]. **Next:** the developer's look on a real phone and three questions (first lines of [[Open Items]]).

## Request (2026-12-23): build the tycoon, T1 then T2 (run 1). DONE
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-23 Build The Tycoon Run 1|prompt]]. Batch: [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]. System note: [[Tycoon]]. T1.1 to T1.10 and T2 are in the local file `Crimelife city .rbxl`, saved by Claude, not published. **Next:** the developer's playtest (first lines of [[Open Items]]), then T3.

## Request (2026-12-22, evening, separate chat): Tycoon Mechanism research, no build. PLAN APPROVED, T1 build plan written
**Same evening, follow-up, APPROVED ("Yes, approve"):** connections and endgame worked out with 8 more picks: [[How It All Connects]], [[Endgame Plan]], batch [[70 Batches/2026-12-22 Tycoon Connections and Endgame|2026-12-22 Tycoon Connections and Endgame]]. Next: nothing until the buildings are in and the developer says go; then phase T1. Still no Studio work.

Prompt and picks: [[2026-12-22 Tycoon Mechanism Research]]. The plan: [[Tycoon Plan]]; everything else from [[Tycoon Mechanism]]. Batch: [[70 Batches/2026-12-22 Tycoon Mechanism Research and Plan|2026-12-22 Tycoon Mechanism Research and Plan]]. Nothing in Studio was touched. **On hold:** the developer has no buildings yet, so nothing is built in Studio. On their word: phase T1 by `docs/superpowers/plans/2026-12-22-tycoon-t1-first-ten-minutes.md`.


## Request (2026-12-22, late night): place four icons, fix GUI overflow and alignment, declutter the menu. DONE, saved 2026-12-23
Prompt: [[90 Reference/Original Prompts/Tycoon/2026-12-22 Place Four Icons Fix GUI Overflow Alignment Declutter Menu|prompt]]. Batch: [[70 Batches/2026-12-22 GUI Overflow Alignment and Menu Declutter|2026-12-22 GUI Overflow Alignment and Menu Declutter]]. Saved 2026-12-23 with the police batch.

## Request (2026-12-22, night): a new icon set for the new GUI (Google Flow, gun style). DONE, saved 2026-12-23
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-22 New Icon Set For The New GUI Google Flow Gun Style|prompt]]. Batch: [[70 Batches/2026-12-22 New GUI Icon Set Logo and Mascot|2026-12-22 New GUI Icon Set Logo and Mascot]].  The police batch below was finished and saved 2026-12-23.

## Request (2026-12-22, evening): the blast's 2D smoke fades, boost strips on the car, owned cars 3x tougher, police drive up. DONE 2026-12-23, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-22 Explosion 2D Smoke Fade Boost Strips On Car Owned Cars Tougher Police Drive Up|prompt]]. Local file (Studio 4e076048); Claude saves after each verified part; never published.
- [x] 1. Explosion sheets (fireball, column, smoke, Store fire) fade out while the cloud is still whole.
- [x] 2. Boost strips touch the paint on all 20 cars: along the doors and off the tail corners.
- [x] 3. Player-owned cars have 3x health.
- [x] 4. Street police arrive in a police car about 10 s after the call, get out, and drive off again when it is over.
- [x] 5. Sent during the work: the robbery place notification no longer overlaps the robbery HUD.
- [x] 6. Tests, Play checks PC and phone, vault, commit, push. Batch: [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]

## Request (2026-12-22, later): heads inside every vehicle, drive-by shooting for you and the crew. DONE, saved (local file)
Prompt, picks and measurements: [[90 Reference/Original Prompts/Tycoon/2026-12-22 Heads Inside Every Vehicle Drive By Shooting Lean Out Break Window Player And Crew|prompt]]. Local file (Studio 4e076048); Claude saves after each verified part; never published.
- [x] 1. Cabin fit: headroom baked per seat, slouch clip, hat off, shrink to 85% at most; players, crew, police, traffic.
- [x] 2. Window smash (elbow clip, glass shards, sound), window back when the car is repaired or respawned.
- [x] 3. Lean out and shoot: driver one-handed pistols and SMGs, riders any gun; PC, phone, pad; server checks.
- [x] 4. Crew shoot from the car on their own in a fight; HOLD keeps them in. Police gunners smash their window too.
- [x] 5. Tests, Play checks on every vehicle, vault, commit, push.
- [x] 6. Sent during the work: blasts and fire affect people and objects round them ([[90 Reference/Original Prompts/Tycoon/2026-12-22 Effects Affect People And Objects Around Them|prompt]]).
- [x] 7. Sent during the work: guns no longer glitch; first person works in a car. Batch: [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## Request (2026-12-22): leaning sprint lines, trails fade out, nitro VFX, no crate screen lines, crew labels, explosions fade and 2x, decap corpse, more 3D VFX, enemy hurt voices. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-22 Leaning Sprint Lines Trail Fades Nitro VFX Crate Lines Crew Labels Explosion Fade Decap Corpse More 3D VFX Enemy Hurt Sounds|prompt]]. Local file (Studio 4e076048); Claude saves after each verified part; never published.
- [x] 1. Crate: the screen focus lines removed.
- [x] 2. Crew order labels fitted inside their buttons (PC + phone).
- [x] 3. Decapitated corpse 8 s (was 4).
- [x] 4. Sprint lines follow the torso's lean; sprint and roll lines fade out instead of vanishing.
- [x] 5. Explosions 2x longer and fade out.
- [x] 6. Nitro: 3D cartoon flame jets, kick-in shock ring + puffs, wind streaks, screen speed lines.
- [x] 7. More 3D cartoon VFX: cars, weapons, robbery, movement and world.
- [x] 8. Enemy hurt voices per hit type (Creator Store).
- [x] 9. Tests 581 / 585 (4 known), Play checks, vault, commit, push. Batch: [[70 Batches/2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices|2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices]]

## Request (2026-12-21, night): roll in three HD effects, torso lines, carjacking, realistic car entry (player + crew), NPC damage on cars, deeper sounds. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-21 Roll Three HD Effects Torso Lines Carjack Realistic Car Entry Crew NPC Car Damage Deep Sounds|prompt]]. Local file (Studio 4e076048); Claude saves after each verified part; never published. Blender open (MCP 9876).
- [x] 1. NPC shots, grenades and molotovs hurt every car (`CarHealth.mayHurt`, `Throwables`).
- [x] 2. Sprint lines out of the torso's back.
- [x] 3. Roll: three HD effects (multi-strand limb ribbons, wind arc, ring burst with rising streaks).
- [x] 4. Deep punch: sub thud under every shot and body hit, the player's hurt.
- [x] 5. Rear doors cut on every body with room; rigs.
- [x] 6. Realistic in and out clips (front and rear, both sides), shared by crew; carjack (pull out, victim falls, runs or fights, +1 star).
- [x] 7. Tests (580 / 583, 3 known), Play checks (PC; phone and a live police carjack not done: Open Items), vault, commit, push. Batch: [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]]

## Request (2026-12-21, late): straight sprint lines, crouch lines, roll like the clip, anime water, 3D VFX, HD, explosion variety. DONE, saved (local file); uploads done (follow-up)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-21 Straight Sprint Lines Crouch Roll Reference Water Splash 3D VFX HD Explosions|prompt]]. Local file (Studio a8a7e337, then 4e076048); Claude saves after each verified part; never published.
- [x] 1. Straight white sprint lines (Trails on the root), crouch-out-of-sprint skid.
- [x] 2. Roll: clock bug fixed, hand and foot ribbons, 3D wind crescents.
- [x] 3. `Combat.MeshFX` runtime 3D VFX; explosion look per source; 3D toon water geyser.
- [x] 4. HD: Lanczos repack, 512 px 2x2 sheets packed, `AnimeFX.HD` swap; fire loops animate. Uploaded in the follow-up (24 ids), sheet rows hand over smoothly, upright sheets stay upright.
- [x] 5. Tests 574 / 577 (3 known), Play checks, vault, commit, push. Batch: [[70 Batches/2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD|2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD]]

## Request (2026-12-21, evening): torso wind lines, roll, crawl, ground marks, hydrant, petrol, fire sound, crate suck, finishers. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-21 Torso Wind Roll Crawl Ground Marks Hydrant Petrol Fire Sound Crate Suck Finishers|prompt]]. Local file (Studio a8a7e337 after Studio restarted itself; was b5b56602); Claude saves after each verified part; never published.
- [x] 1. Sprint white lines from the whole torso, dust at the legs smaller; roll VFX stronger (torso wind + swirl).
- [x] 2. Crawl transition VFX (NPC Downed.start, player PlayerRevive down).
- [x] 3. Ground marks after a car blows: on the ground, never on the car.
- [x] 4. Hydrant geyser 8 s (car knock or shot), launches people; petrol pump explosion (hurts, burns, 60 s wreck).
- [x] 5. Fire sounds (molotov, car fire, pump fire).
- [x] 6. Crate: suction of air particles + anime lines behind while it shakes; festive explosion by rarity.
- [x] 7. Finisher VFX per move, start flash, killing-blow burst + impact frame.
- [x] 8. Tests (573 / 576, 3 known), Play checks, vault, commit, push, report. Batch: [[70 Batches/2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX|2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX]]

## Request (2026-12-21, later): anime VFX hooks, Store mix, crate unboxing, gore, bigger fire and explosions, robbery. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Hooks Store Mix Crates Gore Bigger Fire Robbery|2026-12-21 Anime VFX Hooks Store Mix Crates Gore Bigger Fire Robbery]]. Local file `Crimelife city .rbxl` (Studio 8918f2f9); Claude saves after each verified section; never published.
- [x] 1. Store packs: search, vet in memory, harvest script-free emitter layers into `ReplicatedStorage.VFX.Store`; `AnimeFX` layer field `store`.
- [x] 2. Fire and explosions 2.5x (+ smoke column, Store layers), molotov and car fire bigger.
- [x] 3. Crate unboxing: charge, burst, beam; rarity flips; Legendary flash and gold rain.
- [x] 4. Gore: anime blood sprays, decapitation, severs, bleed (Gore off respected).
- [x] 5. Robbery: every robbery moment.
- [x] 6. The 21 remaining hooks.
- [x] 7. Tests (571 / 575, 4 known), Play checks, every particle fades (mid-batch ask), vault, commit, push, report. Batch: [[70 Batches/2026-12-21 Anime VFX Store Mix Bigger Fire Gore Crates Robbery Fades|2026-12-21 Anime VFX Store Mix Bigger Fire Gore Crates Robbery Fades]]

## Request (2026-12-21): anime VFX build, Unreal installed (UE 5.9). DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Build Unreal Installed|2026-12-21 Anime VFX Build Unreal Installed]]. Local file `Crimelife city .rbxl` (Studio 8918f2f9); Claude saves after each verified section; never published. OBT Studio left open (developer). Plan: [[Anime VFX Plan]]; pipeline: [[Unreal Niagara VFX Pipeline]]. Unreal: `/Users/Shared/Epic Games/UE_5.9`.
- [x] 0. Pipeline: UE project `CrimeLifeRoblox/tools/vfx/niagara/`, anime material, bake tool (black + white films, cut-out, 4 x 4 sheets), proof effect (HitSurface) end to end in game.
- [x] 1. Guns G1 to G15.
- [x] 2. Melee M1 to M11.
- [x] 3. Finishers and takedowns F1 to F16.
- [x] 4. Throwables, cars, world T, V, W1 to W2.
- [x] 5. Crew C1 to C25.
- [x] 6. Robbery and world R1 to R13.
- [x] 7. Moves, police, rewards P, W3 to W6, L.
- [x] 8. Tests (569 / 572, 3 known), vault, commit, push, report. Fight frame rate and phone NOT measured (open). 21 rows without a hook (open). Batch: [[70 Batches/2026-12-21 Anime VFX Built Unreal|2026-12-21 Anime VFX Built Unreal]]

## Request (2026-12-21, night): anime VFX study (video), per-interaction VFX plan, Unreal Niagara route. DONE (study + plan; build waits for Unreal), nothing changed in the place
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Study Unreal Niagara|2026-12-21 Anime VFX Study Unreal Niagara]]. Local file `Crimelife city .rbxl` (Studio id 8918f2f9). Picks: wait for Unreal (tonight study + list only), all four scopes, max chaos phones scaled, Store base + ours on top.
- [x] 1. Study the video (transcript + frames): the Niagara-to-flipbook pipeline and the anime look rules.
- [x] 2. Deep study of the game (live Studio read): every existing emitter, VFX module and every interaction that fires (or should fire) an effect.
- [x] 3. The VFX plan: one entry per interaction (layers, hero flipbook, Store base, timing, phone budget), Creator Store candidates checked.
- [x] 4. The Unreal pipeline note (what to install, the bake tool, how it feeds `Combat.AnimeFX`).
- [x] 5. Vault (batch note, Batch Log, Open Items, decisions, statements), commit, push, report. Batch: [[70 Batches/2026-12-21 Anime VFX Study and Plan|2026-12-21 Anime VFX Study and Plan]]

## Request (2026-12-20, later): UI 2.2 polish (top bar, level bar, heist strip, crew strip, busted, loading, NPC chat, turf, dequip, carry clip, car-hit sounds). DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-20 UI 2.2 Polish Top Bar Level Bar Heist Card|2026-12-20 UI 2.2 Polish]]. Local file `Crimelife city .rbxl` (Studio id 8918f2f9); Claude saves after each verified part; never published.
- [x] 1. HUD: no hover pills on tiles; STORE / WEAPONS / CRATES and the clock in the Roblox top-bar row (GuiService.TopbarInset); crate medallion gone; long level bar under the buttons, stars and heist strip under it; cash under the minimap; crew strip bottom left (PC) / under MENU (phones), reworked; weapon card above the crew strip.
- [x] 2. Labels vertically centred (Luckiest Guy ink offset measured); overflowing buttons (drop supplies) and a sweep.
- [x] 3. Heist card as a slim strip; busted screen shows; NPC chat bubble (distance size, one font, lower); turf overhead in the kit look.
- [x] 4. Loading screen preloads every asset (progress, SKIP after 15 s).
- [x] 5. Faster holster; crouch-and-reach hold clip (skill); car-hit thud + pain voice (3D).
- [x] 6. Play designs baked into Edit; tests (city 569 / 569, heist 792 / 0); vault; commit; push. The Reach clip waits for Blender (kneel fallback). Batch: [[70 Batches/2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync|2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync]]

## Request (2026-12-20): full redesign, layout per reference, fonts synced everywhere. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-20 Full Redesign Layout and Font Sync|2026-12-20 Full Redesign Layout and Font Sync]]. Local file `Crimelife city .rbxl` (Studio id 8918f2f9); Claude saves after each verified part; never published. Picks: style from the four sheets (Downloads/Crimelife UI References), the new image for positions only; top centre STORE, WEAPONS, CRATES; top right minimap + crate button; top-left promo card for buyable passes (RPG); bottom-left cash stack with the weapon card sliding in above it; bottom right owned boosts + toasts; Luckiest Guy on every word and number, Fredoka One only for sentences; every GUI including world signs; build straight through.
- [x] 1. Fonts: one rule in UI.Kit (Kit.font), live-following, applied to every LayerCollector in the explorer (PlayerGui, world billboards and SurfaceGuis, templates, Edit copies); UITheme fonts; scan = 0 off-rule texts.
- [x] 2. Art: header bars per colour job, window body, square close, studded pattern tile, big top buttons, labelled tiles.
- [x] 3. HUD layout per the image (HudLayout slots), phones and tablets.
- [x] 4. Every window redesigned (header-bar windows, new compositions), billboards, clock, toasts, popups.
- [x] 5. Explorer-wide checklist, screenshots, clipped sweep, tests (city 569 / 569, heist 792 / 0), vault, commit, push. Canvas board not updated (open item). Batch: [[70 Batches/2026-12-20 UI 2.1 Full Redesign Reference Layout|2026-12-20 UI 2.1 Full Redesign Reference Layout]]

## Request (2026-12-19, afternoon): complete UI/UX overhaul. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-19 Complete UI UX Overhaul|2026-12-19 Complete UI UX Overhaul]]. Local file `Crimelife city .rbxl` (Studio id 8918f2f9); Claude saves after each verified part; never published. Picks: midnight navy + candy (yellow cash/main, lime confirm, cherry danger/police, sky info/nav, grape premium/rare), Luckiest Guy titles + Fredoka One numbers/body, icons and mascot/logo as Google Flow prompts (placeholders until sent), wordmark CRIMELIFE + raccoon bandit mascot, build straight through, old UI parked in ServerStorage until sign-off, emulator on a phone, Mac unlocked (caffeinate).
- [x] 1. Audit (live read, Edit + Play): 47 run-time PlayerGui GUIs (33 script-built), 10 world billboards, 7 world prompts (all Custom, PromptUiController), 120 world SurfaceGuis (signage, kept), 12 GuiTemplates. Gaps: no loading screen, settings (Gore + 3 volume sliders) hidden on the player card, no gamepad selection in any window. Non-Fredoka fonts on 9 GUIs (Legacy Arial, Montserrat, Roboto Condensed, Gotham). TImeScripts disabled, no owner. Board 02.
- [x] 2. Design system + boards on Claude Design canvas "CrimeLife UI Overhaul" https://claude.ai/artifact/AWyChKtGotw5Ty1odyAreN (slug 4d1173e8-4273-4ba5-b391-36741c706943): 01 design system, 02 audit, 03 HUD PC, 04 HUD phone/tablet/console, 05 windows (store, weapons, crate reveal, profile, settings), 06 moments (loading, taken down, busted, tutorial, world GUIs, logo + mascot notes). Canvas css = /_blob/1f30514e38d1988ec1d47926e7d21d6b (9-slice classes of the real pieces).
- [x] 3. Art: `tools/guikit/ui2.py` (Midnight Candy, "CrimeLife cut" = diagonal top-left + bottom-right corners, 9-slice safe), render: Chrome Dev headless 4x -> `crop.py ui2` -> `tools/guikit/out2/` (63 PNG + kit.json); uploaded via upload_image (localhost:8791), ids in `tools/guikit/out2/roblox_ids.json`. Same piece names as UI.Kit.PIECES + new: Chip, Burst, Button/Pill/Square/Round Sky/Grape/Red/Lime/Gold, Ribbon Grape/Red/Sky/Lime, FillGrape.
- [x] 4. Studio: UI.Kit PIECES swap + display font (Luckiest Guy on buttons/tabs/ribbons/titles, Fredoka numbers/body) + lip shifts; KitMap colour jobs; HUD re-layout (player plate top left, rail centred left, minimap top right everywhere, stars + heist under clock, stamina above hotbar); Settings window; loading screen; gamepad selection in UI.Panels; prompts/overheads; old UI parked in ServerStorage.UIOverhaulParked.
- [x] 5. QA in Play (PC read-back, phone emulator, tablet read-back), tests, compare to boards.
- [x] 6. Vault, commit, push, report (Flow prompts for icons, logo, 4 mascot poses). Batch: [[70 Batches/2026-12-19 UI Overhaul Midnight Candy|2026-12-19 UI Overhaul Midnight Candy]]

## Request (2026-12-19): carry slot, rims, corpse gore, limbs, first-person finisher, outlines, tackle, cuff scene, police / crew passive sets, carry clips, viewmodels, car doors. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-19 Carry Slot Rims Corpse Gore Tackle Cuff Scene Police Crew Passive Viewmodels Car Doors|2026-12-19 prompt]]. Local file `Crimelife city .rbxl` (Studio id 8bb2340c since a Studio auto-update force-quit the 93f1d95e window at 03:51; the file had been written 1 s before, every edit kept); Claude saves after each verified part; never published. Blender free to use.
- [x] 1. Bugs, verified in Play, saved. Carry: no slot (InventoryController.SETTINGS newTool), a weapon sets it down (EquipService + CarryState:SetDown/dropSpot). Rims: pack wheels are nearly all rim; now the car keeps its wheel and the style is a welded `<corner>_RimFace` (CarLook). Corpses: shots/blasts already skipped Health 0; the real path was CarHealth riders (a seated corpse blown apart): Injuries npcBody refuses bodies dead > KILL_GRACE 0.3 (DiedAt from RagdollController.markCorpse). Falling pieces: Corpse group was off with Default (the floor); a client-owned piece fell to -507; now Corpse collides with Default, off with Players. Finisher: side shot fixed at the pair's marks (faceToCam 0.99 -> 0.08). Outlines: bystanders last (6 / 6 police and gang outlined among 31 near civilians). City 563 / 563, heist 791 / 1 (UITransitions timing flake, 7 / 7 on rerun).
- [x] 2. Viewmodel audit, saved. Numeric audit of all 61 in Play first person: 23 rifle-skeleton guns (rifles, SMGs, RPG) had both hands 2.6 to 3.9 studs off the gun (donor rests turned the arms 60 to 100 deg out). `WeaponViewmodelMotion.fitGrips`: the AK47's approved grips moved onto each gun's box (bullpup / top-feed further forward); APS rifle-handled. After: 61 / 61 hands on the gun; AKM, MP5, AUG checked on screen. `ViewmodelGrips_Test`. ADS sight heights within a few hundredths of the AK47's (left as is). Not done: a reload capture (the test reload did not start).
- [x] 3. Police set, saved. Five clips (skill, `Civilians/police_clips.py`): PoliceIdleCalm, PoliceWalkCalm (gun away), PoliceAlertIdle, PoliceTacWalk, PoliceRun; attributes on 51 rigs (Police, Armed Police, Security, GuardTemplate). `EnemyAI.loadClips` (calm set + the category's draw / holster from `CategoryClips`), `EnemyAI.holsterGun` (quiet holster at spawn), GuardPost holsters while passive. Live: 9 / 9 patrolling police holstered, gun hidden, calm idle / walk. Hands on the belt are out of reach on R15 (1.73 stud arm): relaxed arms instead.
- [x] 4. Tackle + cuff scene, saved. Clips PoliceTackle, CuffGrabCop, CuffGrabbed (`Civilians/arrest_scene_clips.py`). `Arrests.tackleStep` runs every think of an officer with cuffs out (Chase too; the old hook sat in the arrest think, which a fleeing suspect never reached): roll 30 % every 2.5 s on a fleeing suspect 3.5 to 22 studs off, sprint 26 for 3 s straight at the lead, dive within 8 (reach 14), ragdoll 1.8 s, GetUpFront, then the cuff scene (officer 2.5 behind, close-up of the face, 3 s) and the Cuffed loop. Live: dive 13.8 studs, ragdoll at 4.7 s, cuffs at 7.3 s, busted. Also fixed: `_enterDead` indexed drawTracks' grab / stow numbers. City 566 / 566, heist 792 / 0.
- [x] 5. Supply carry, saved. 12 clips (`Civilians/carry_clips.py`, all FINAL ok, qc clean): CarryBox / Barrel / ATM / GoldBar / Jewel (upper, Action) and CarryCamera (upper_r, on the right shoulder), PickUp* (full, Action4, each ending on its hold). Tools carry CarryClip + CarryHold / CarryStart / CarryGrab (+ CarryLift, CarryOneHand, CarryFromFloor); new client `CarryGrips` keeps the item between both hands every frame (the static Grip only fits one pose: items swung through the legs and floor), on the ground until the grab, never under the carrier's ground. InteractionAnimations plays the pair (pick-up at weight 50: Movement's IdleLegs layer at Action4 halved the squat). Live on the player: all six play their own pair, no jumps (max 0.31 stud a frame), floor -0.08 at worst, holds clear of the body (ATM moved 0.2 out for a deeper torso). Old grips kept in attribute OldGrip. PickUpBarrel re-uploaded under a new id (Studio cached the updated one). Gold bar mesh 136863571256426 does not load in this local file (asset permission): pre-existing. `CarryClips_Test`. City 566 / 567 (Civilians_Test nav mesh, known open item), heist 792 / 0.
- [x] 6. Crew passive, saved. 45 calm walks (`Civilians/crew_walk_clips.py`: 15 personality styles, each member its own changes and a fixed per-member spread; all on the treadmill audit, drift under 0.0001; Chemist and Ace needed hips 0.03 lower), Crew.Config.CALM_WALK, AnimWalkCalm at spawn. CrewService `passive` (picker "Mirror you + any threat"): no fight / target / standoff / threat and the owner holding no weapon (a Tool with the Blaster damage attribute): weapon away; robbing, finishing, falling back are never passive. EnemyAI walks a calm walk up to 1.6 x 14.5 studs/s (it ran at the owner's 20 with its gun away). Live: Brick hidden gun + his calm walk at rate 1.1 to 1.6 while I walked unarmed; the crowbar out and his gun came out.
- [x] 7. Car doors, saved. `Art/Cars/Sculta/to_fbx.py` `cut_doors` (DOORS on): each front door boxed from the front side window's span (clipped to the front seat and the windscreen), the cabin floor + 0.3 to the window top, through the side wall outside |x| 2.4; body and glass cut by EXACT booleans (a nudged retry and use_self: the Offroad's right side), hinges into cars.json. 20 cars, both doors and windows each; re-uploaded (old ids @2026-12-19 in ids_replaced.json); `Art/Cars/add_doors.luau` swapped Body / Glass in place and hung Door<side> on Motor6D DoorHinge<side> (+ DoorGlass) on all 20 rigs. 6 clips (`Civilians/door_clips.py`): DoorOpenL/R (standing, full), DoorShutL/R, DoorPushL/R (seated, upper). SeatHop: doorFor / swingDoor, open -> hop -> shut, push -> climb -> shut; remote DoorBeat; VehicleClient swings watched cars' doors (65 deg, 0.35 s) by attribute Door<side>, plays the beats, wheel hands off while the driver's door is open; CarLook paints doors; crew sitIn / getOut swing the door (+ DoorShut); police leave the driver's door open when they get out. Live: in at 2.9 s, shut by 3.7; out pushed, landed, shut at 8.1 s.
- [x] 8. Tests (city 569 / 569, heist 792 / 0), GIFs, vault, commit, push. Batch: [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]
 + admin NIGHT + far z-fighting. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-18 Neon Night Ambience Revamp|2026-12-18 Neon Night Ambience Revamp]]. Local file `Crimelife city .rbxl` (Studio id 93f1d95e); Claude saves after each verified part; never published. Picks: facades "Mix: neon landmarks + lit windows", sky "Purple glow on the living sky", admin "Jump to midnight only", far buildings "Mix everywhere, kept loaded". Mid-batch: "I notice the buildings have some z-fighting".
- [x] 1. NIGHT keyframes in `DayNight` (purple living sky by Atmosphere, indigo ambient, night grade, bloom size and threshold blended).
- [x] 2. Existing lights at night: the 23 road SurfaceLights on (tinted), lamps warm, lamp heads.
- [x] 3. Facades: Edit build tags window Textures and neon facades (landmark / lit walls, warm / cool / dark per building); `DayNight` switches them at dusk and dawn, staggered. SLIM off + Persistent on the 139 that change.
- [x] 4. Admin NIGHT button (jump to midnight).
- [x] 4b. Added mid-batch: far z-fighting, buildings and skyline 0.2 apart through `WorldChecks.ZFight` (`FAR_GAP`), guard test.
- [x] 5. Verify (Play at night from several places, day unchanged, perf), city 561 / 561, heist 791 / 0, vault, commit, push. Batch: [[70 Batches/2026-12-18 Neon Night Ambience Revamp|2026-12-18 Neon Night Ambience Revamp]]

## Request (2026-12-18): bug round, casino lift in Sculta, crew roles, optimisation. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]. Local file `Crimelife city .rbxl` (Studio id 93f1d95e); Claude saves after each verified part; never published.
- [x] 1. Quick fixes: casino upload 30 to 15 s; duffel full size high on the back; my bullets pass through my crew (castRays, tag CrewSide). Saved.
- [x] 2. Wounds on the body: never on accessories (Box-collision hair/hats/backpacks), flush on the hit face, inside its edges (Injuries `place`). A Texture approach was tried and dropped (MeshPart tiles do not follow studs). Saved.
- [x] 3. Death: accessories (a scythe, a back gun) no longer collide when limp (the kickstand), limp bodies pass the living, a lean-over tip; 6 / 6 deaths flat. Saved.
- [x] 4. Exploding car: `Injuries.blowApart`; cut pieces known by tag (drivers had CanQuery off); riders lifted out of the wreck. Saved.
- [x] 5. Dialogue hides every crew (CrewSide) on your screen, plates, effects, outlines; the strip with the HUD. Saved.
- [x] 6. Crew roles done; shake-off code removed. City 557 / 558 (ProfileGateway 5 s timeout flake). Saved.
- [x] 7. Casino lift: one Sculta design, both cabs fitted to their spaces (top niche 2.84 deep), doors to the floor, the vault seam sinks; old pieces quarantined. Saved.
- [x] 8. Optimisation: research; 22,769 props shadowless, 198 meshes Automatic, WorldLOD (lights by Range past 160, far characters shadowless); frame time not measurable (22.7 fps cap). Saved.
- [x] 9. City 558 / 558, heist 791 / 0, vault, commit, push. Batch: [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## Request (2026-12-17, night): robbery AI round, crew bag limit + pass, crew feuds, physics audit. DONE
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Robbery AI Crew Bag Limit Crew Feuds|2026-12-17 Robbery AI Crew Bag Limit Crew Feuds]]. Local file `Crimelife city .rbxl` (Studio id 93f1d95e); Claude saves after each verified part; never published.
- [x] 1. Crew bags: rarity shares of the base bag (25 / 35 / 50 / 75 %), owner passes out, CREW DUFFELS X2 pass (id 0 until the developer pastes it); the last take may top a bag over (SlowFoods SF1).
- [x] 2. Feuds: any hit between two players' sides makes them rivals 30 s (renewed); crews defend you from players.
- [x] 3. Extras: standoff and callouts, smarter fights (spread, duels, fall back, a bodyguard), bag stakes, retreat and rewards (XP, bounty, WON / LOST).
- [x] 4. Robbery AI round: Sonnet playtest agent per place (enemies and crew), fix, replay, save (News Station, SlowFoods, Gas2Go replayed; Bank and Casino one round each).
- [x] 4b. Added mid-batch: physics audit (agent), fixes, saved.
- [x] 5. Tests (city 555 / 555, heist 791 / 0), vault, commit, push. Batch: [[70 Batches/2026-12-17 Robbery AI Crew Bag Limit Crew Feuds|2026-12-17 Robbery AI Crew Bag Limit Crew Feuds]]

## Request (2026-12-17, evening): fight lag after the audio and camera batches. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Fight Lag After Audio and Camera|2026-12-17 Fight Lag After Audio and Camera]]. Studio Play on the Mac; choppy the whole fight + freezes at moments; since today's batches; code first, keep the look, lighter effects in big fights. Mid-batch: leave OBT alone; the developer restarted CrimeLife Studio.
- [x] 1. The Mac first: two Studios, OBT in Play, swap full, kernel_task on 1.6 to 2.5 cores.
- [x] 2. Fights measured (server + client profiler, frame probe, render stats, camera share): render-bound; today's code about 1 ms a frame; the camera never settled under fire.
- [x] 3. CameraFX gaps, blur gap, others' impact cap.
- [x] 4. Replay before / after, city 548 / 549, heist 789 / 0, vault, commit, push. Batch: [[70 Batches/2026-12-17 Fight Lag Camera Gaps Impact Cap|2026-12-17 Fight Lag Camera Gaps Impact Cap]]

## Request (2026-12-17, latest): combat camera feedback overhaul. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]]. Local file; Claude saved after each part; never published. Picks: "Punchy, aim stays easy", "Kick, then mostly recover", extras: shake slider, melee hit-stop, FOV punches, damage screen effects.
- [x] 1. Audit (three uncoordinated writers, permanent random climb, viewmodel before the shake, invisible Explosions as cues).
- [x] 2. `Combat.CameraFX` + `CameraFXClient`; old CameraShake / CameraShakeClient / CameraRecoiler deleted.
- [x] 3. Wiring: recoil, reload, melee (swing, coil, heavy, hit-stop), hit confirm / headshot / kill, flyby, near impacts, finishers, crashes, lifts, DeathCause hit direction, explosion cues with power.
- [x] 4. CAMERA SHAKE slider (SETTINGS panel, saved).
- [x] 5. Tests (city 548 / 548, heist 789 / 0), Play QA by recorded camera traces, vault, commit, push. Batch: [[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]]

## Request (2026-12-17, later): gore sensitivity, gore and injury sounds, combat sound overhaul. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Gore Sensitivity Gore Sounds Combat Sound Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Sound Overhaul]]. Local file; Claude saved after each part; never published. Picks: Generous gore, real recorded pain voices, punchy not gross, sliders on the player card. Mid-batch: Creator Store allowed.
- [x] 1. Gore sensitivity (Generous): `Injuries.cutJoint`, per-joint cut damage, SEVER_AT 0.6, POINT_BLANK 15, heavy headshots, bursts 1/5 in 0.8 s (two rounds at least).
- [x] 2. Sounds: 53 takes from Roblox's licensed Pro Sound Effects library (`Art/Audio/store.py`), measured in Studio; Openverse moans rejected (speech).
- [x] 3. `Combat.CombatAudio`: static mix groups, pooled playback, gaps, voice caps, indoor / far / suppressed, flybys.
- [x] 4. Wiring: shots, impacts, gore and voices, reloads (others' by `_reloading`), hurt, low health, block / parry / explosion cues, kill thump.
- [x] 5. COMBAT / AMBIENCE / INTERFACE sliders in the card's SOUND panel, saved (`SetVolume`).
- [x] 6. QA (server-driven fight, real AK and machete, reload, low health, slider), city 535 / 535, heist 789 / 0, vault, commit, push. Batch: [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

## Request (2026-12-17 night): realistic limbs, decapitation, bruises, gun cuts, equip clips, optimisation. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]]. Local file; Claude saves after each part; never published.
- [x] Restore the four reach clip ids in BackHolsterClient (the slide).
- [x] Limbs: nearest joint (wrist, ankle), thrown with spin and a trail, a bleeding trail; decapitation (blade, point-blank shotgun); concentrated gunfire (1/3 health on a limb in 0.5 s, 35 %).
- [x] Bruises (melee, finishers, cars), not gore.
- [x] Equip clips: gun put-aways, blade / blunt draws and put-aways (no fists tool for players), first-person put-away.
- [x] Optimisation: measure a big fight (server + client), fix code and effects, phone effect tier, far NPCs paused.
- [x] Tests (city 519 / 520 then the new test fixed, heist 789 / 0), saves, vault, commit, push. Moved to [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]].

## Request (2026-12-17): realistic injuries, purple blood, limb loss, wounds, pain faces; injury clips; throwables. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Realistic Injuries Purple Blood Limb Loss Wound Faces|2026-12-17 Realistic Injuries Purple Blood Limb Loss Wound Faces]]. Place: local file `Roblox Games/Crimelife city .rbxl` (Studio "Crimelife city .rbxl"); Claude saves after each verified part; never published.
Picks: stylised purple (clean stumps), cutters Machete / Fire Axe / Knife / blasts and point-blank shotguns, limbs off alive or dead, per-limb injuries, full pain faces, spurts / drips / pools / splats, all NPCs incl. crew, Gore setting on by default, finishers too.
- [x] Study note: [[Injury Ragdoll Study]].
- [x] Server: per-limb damage, wounds, bone breaks, limb loss (alive and dead), AI effects, blasts, point-blank shotguns, finishers.
- [x] Client: spurts, drips, pools, splats; the Gore setting.
- [x] Faces: pain, scream, hurt, terror, dead.
- [x] Mid-batch: 9 injury clips (Blender, uploaded, wired); the throw warning, a store grenade, a Sculta molotov, players thrown by blasts.
- [x] Tests (511 / 511), Play checks, save, vault, commit and push. Batch: [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## Request (2026-12-16): robbery places playtest and polish, one place at a time; try the new skills. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-16 Robbery Places Polish Playtest Agent New Skills|2026-12-16 Robbery Places Polish Playtest Agent New Skills]]. Place: local file `Roblox Games/Crimelife city .rbxl` (Studio "Crimelife city .rbxl"); Claude saves after each place passes; never published.
Loop per place: a Sonnet playtest agent breaks it in Play (solo) -> Claude reviews and fixes in Edit -> the same agent (resumed) replays -> save. Order: NewsStation (the crew bug), SlowFoods, Gas2Go, Bank, Casino.
- [x] Six skills installed in `~/.claude/skills/` (read first). This batch: roblox-game-pipeline (QA), roblox-vfx, roblox-ui-maker (no stud style).
- [x] Crew fight posted guards that fight you or that you order ATTACK on (picker): `Crew.Rivals.crewMayFightGuard` (InHeist or guard attribute `Foe<UserId>`), guards scanned in `EnemyAI:_findHostileNpc`, damage through `canDamageHumanoid`, foe marks from `GuardPost` (target, provoke, a crew hit provokes the owner) and `CrewTactics` (hit, ATTACK; guards attackable anywhere). Live: crew engaged in 1 s, guard down in 3 s, no robbery.
- [x] NewsStation: 4 agent rounds (NS1-NS18). Fixed: crew never saw guards (NS1-3), robbing crew ignored fire (NS9, `CrewRobbery.step` drops the job while `CrewTactics.threats`), `NewsroomZone` 44 studs past the east wall (NS10: exit spawn, street and parking were "inside"; now x -681..-626, old values in attributes `OldSize`/`OldCFrame`), threat on another floor -> to the owner's side (NS14, `CrewService.OTHER_FLOOR` 7), a far member kept its target and never came back (NS18: `_setTarget(nil)` on break-off; rank refuses targets past the fight leash from the owner). Not bugs: NS4 (walls), NS7/11/16 (session runs on), NS13 (Downed), NS15 (8 s hold works), NS17 (the developer: a rung ladder at the north-west end, x -678.6 z 1104.5; crew can't path it, the stuck rescue puts them beside you), NS12 not reproduced (a guard-kill reward likely). Crew suites 36/36, heist 788/0. Saved; mirrors refreshed.
- [x] Free cursor (added mid-batch): any frame GUI on screen frees the cursor with a gun out; `UI.Panels` holds a top "Panel" claim on `CameraAuthority.MouseBehavior` and `MouseIconEnabled`; `Panels.modal` for small button cards (the how-to card, the crew invite); memory saved (`free-cursor-on-frames`).
- [x] Free cursor: `CameraAuthority` "Panel" claims (MouseBehavior Default, new MouseIconEnabled channel) held by `UI.Panels` while any panel is open; `GuiController` hides the icon through the channel. Live: gun out LockCenter/hidden, panel open Default/shown, closed back; the SlowFoods lockpick panel with a gun out read Default/shown.
- [x] SlowFoods: 3 agent rounds (SF1-SF9). Fixed: crew ignored store police shooting a starless owner (SF8: `CrewTactics` hook, threats are fair game; live 0.4 s, both police down in 10 s), Pick Lock shown only from the side (SF6: `LockedDoor` prompt RequiresLineOfSight false, every locked door). Not bugs: SF1 (Take Key shares E with the registers, OnePerButton; works when shown), SF2 (Manager escapes about 15 s), SF3 (ALARM_LEVELS SlowFoods 2), SF4 (busts), SF7/SF9 (teleport and scripted walking in tests only). Passed: key, Use Key, storage safe over the cap (bank 5000 on a 4000 cap), bank once past 200 studs, timer void. Crew 37/37 (new threats case), heist 788/0. Saved; mirrors refreshed.
- [x] Gas2Go: 2 agent rounds + Claude's own checks (G1-G10). Fixed: the carry refusal said "Supplies" for the ATM, gold bar and Jewel (G5: `HeistShared.Config.SupplyCarryingRefusalMessage` "Put down what you're carrying first."). By design: G1 (a dropped carry goes back to its spot after `SupplyDespawnTime`, 2026-12-02 rule), G2 (rob and rip are one or the other per run), G3 (balance), G7 (Brick is a porter: 12 x 1.3), G8 (the timer's eject consumes a heavy carry only inside the building; the ATM is on the zone's front edge). Test harness only: G4, G6, G9 (register hold works standing on the floor: 2,000 / 4,000), G10 (a barrel is refused while you hold a bag, "You're already holding a bag. Bank it first."; with an empty bag BarrelTool and DROP SUPPLIES). Passed: rip 9000 banked once at 203 studs, widget 146/51/7/0, ATM rebuilt at the next opening, Brick fights police in 1.1 s, lockpick free cursor. Heist 788/0. Saved; mirror refreshed.
- [x] Bank: round 1 done (B1-B8). Fixed: B2 (`Heist.Components.Terminal:Press` disables its prompt once pressed; Rearm re-enables), B5 (`HeistMarkers.CoverPoint4` was 0.93 studs from a HighBorder cover box, a guard climbed in and stuck: moved to (1348.6, 2395.3), clearance 3.19, old position in attribute `OldPosition`; all six cover points now >= 3.19), B8 (`UI.Panels.modal(name, on)`: small button cards free the cursor without hiding the HUD; `CrewFightHud` registers the how-to card and the invite; live: card up Default/shown, Ok LockCenter/hidden with the gun out). By design: B1 (the lift goes down only after the breach; "Go to Vault" outside), B3 (wire splice 20 s / 4 wires), B4 (the pattern plays at open), B6, B7. Heist 788/0. Rounds 2-3: the real route works (terminal 1 by GUI, C4, Go to Vault, lift down, crew beside you, the fingerprint solved through the GUI with the new server-only seam `HeistPuzzles.peek(player)`, the vault door rolls, vault loot accrues, Armed and gold-room police on clear ground). Fixed: B11 (`HeistPuzzleController.clipper`: each tilted print draws in a CanvasGroup; ClipsDescendants skipped rotated children; checked on screen), B12 (`DeathScreen`: the pan starts near the body when the camera was far, the cast clamped under 1024; no spam after 3 deaths), B14 (`Heist.Components.DeathVolume:_handleNpc`: an NPC that falls into the pit dies; crew left to the rescue). By design / for a person: B9 (lift auto-ride), B13, B15 (lockpick timing), the obby (moving platform), B16. Open: B10 (inner police idle at the vault door). Not tested by bot: gold bar carry over the ledges, Bank banking, deposit box contents. Heist 788/0. Saved; mirrors refreshed.
- [x] Casino boot blocker found ahead of its round: `RobbableObject` looked for the burst emitter only on the part nearest the pivot; the 288-part gold piles 1 and 2 kept theirs elsewhere, the assert halted `CasinoServer` at boot (no jackpots, cameras, computers, door, lift or police plan). Fixed: `RobbableObject` falls back to the model's `CashBurstEmitter`; `CasinoServer.robbable` builds each in a pcall and warns. Live: "[CasinoServer] Casino booted: ... jackpots=3 computers=1 cameras=4" (computers counts only the word-hack one; 2 and 3 are puzzle prompts).
- [x] Casino: 2 agent rounds (C1-C9) after the boot fix. Fixed: C1 (`Heist.Components.MasterComputer` "Hack" prompt needs no line of sight; an NPC at the desk hid it; News Station and Casino). Passed for real: computer 1 word hack, computer 2 wire splice, computer 3 pattern memory (sequence read with `peek`), three 30 s uploads with COME BACK, three lamps, Open Vault Door, the lift down with Brick beside, the Jewel taken and returned to its plinth from the pit, pit death "FELL INTO A PIT", gold pile 2. By design: C2 (24 police = wanted squad 4 + 4 armed, capped 24 overall, plus the casino plan and patrols), C5 (Ride Down sits inside the cab with line of sight, the 12-05 lift rule; the auto-ride works), C6 (15.6 = 12 x 1.3 porter), C8 (lift auto-ride). Minor: C3 (gold piles 1 and 3 across the pit, by the tiles and platform; for a person), C4 (NPCs nudge an idle player out of the ring), C7 (the Jewel's return spot 2.9 studs off), C9 (wire 20 s). Not reached by a bot: the underground Armed Police, crew combat in the casino, jackpots and cameras, the Jewel and bag banking. Saved; mirror refreshed.
- [x] Studio crashed during the Casino round (developer, 2026-12-16 evening); reopened as id 94d4e1a5-c38c-412d-b120-5adc8b91a050. Checked: all 22 changed scripts match the 18:20 save (length and checksum), the NewsroomZone and CoverPoint4 edits are there; nothing lost. The Casino agent was pointed at the new id.
- [x] Bank-in burst (roblox-vfx: `AnimeFX` "Bank" from `Net:NotifyRobberySuccess`; checked frozen at 0.12 / 0.5 / 1.1 s; live at 210 studs) and the UI sweep (roblox-ui-maker: no real defect; small close buttons flagged).
- [x] Vault, commit, push. Batch: [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]].

## Request (2026-12-12): sharper, punchier gunshots and hits. DONE, saved (local file)
Batch: [[70 Batches/2026-12-12 Sharper Punchier Gunshots and Hits|2026-12-12 Sharper Punchier Gunshots and Hits]]. Pickers "Both", "Clear but natural".
- [x] Mastering stage (`master`, `GUN_MASTER`, `HIT_MASTER`, `guns-remaster`); tuned by measurement; 165 uploads; 324 Sounds re-pointed; volumes up; saved; vault, commit, push.

## Request (2026-12-12): recheck every gunshot (shotguns sounding like rifles and back). DONE, saved (local file)
Batch: [[70 Batches/2026-12-12 Gunshot Sounds Recheck|2026-12-12 Gunshot Sounds Recheck]]. Prompt: [[90 Reference/Original Prompts/Tycoon/2026-12-12 Gunshot Sounds Recheck|2026-12-12 Gunshot Sounds Recheck]]. Picker "Fix wrong ones + 3 varied shots"; the music note was withdrawn.
- [x] Traced every gun to its source; label rule and two-pass assignment in `openverse.py`; 23 redone, 31 kept.
- [x] Uploaded (130), re-pointed (200 Sounds), credits pushed, saved; vault, commit, push.

## Request (2026-12-11 night): Blender clips, crew levels, character redesign. DONE, saved (local file)
Batch: [[70 Batches/2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm|2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm]].
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-11 Crew Levels Blender Clips Character Redesign|2026-12-11 Crew Levels Blender Clips Character Redesign]]. Place: the local file `Roblox Games/Crimelife city .rbxl` (Studio "Crimelife city .rbxl"), never published.
- [x] Clips: Ryder idle, walk (strut), run; CrimeCarry (Blender, animate skill); jump, fall, CarHop, CarSeat, CarExitR, CarExitL from OBT's uploads. Wired and checked in Play.
- [x] Crew levels: chip on the plate, chip and XP line on the crew strip.
- [x] Six carry grips fitted (Edit).
- [x] Alarm uploaded (125237394837551); repo ids set.
- [x] Redesign: look-alikes declined; original looks by role offered. Waiting for the developer's answer.
- [x] Studio reopened after the hang; alarm Sound set; city 498 / 498, heist 787 / 788; camera home; saved.
- [x] Vault, commit and push.

## Request (2026-12-11, later): Ryder, street originals, softer alarm, car unstick, crew teleport, OBT driving, carry. PART DONE, saved (place version 15); clips and the alarm upload blocked
Batch: [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]].
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-11 Ryder Street Variants Alarm Car Stuck Crew Teleport Driving Carry|2026-12-11 Ryder Street Variants Alarm Car Stuck Crew Teleport Driving Carry]]. Place: **Crimelife Map** (cloud, placeId 127108882026285, the developer's own account; Studio id changes on restart), saved by Claude after each verified part, never published.
- [x] Crew never teleported mid-rob (`rescue` ignores a robbing member; any put-beside stops its rob clip).
- [x] Car unstick: a car stays `CarFast` while a person is inside its box (server and driver's client, one shared rule).
- [x] Street originals: the Creator Store hydrant and trash can become copies of the map's `FireHydrant` and `BinDesign_1`.
- [x] Softer alarm: uploaded in the next request (the place's two Sounds still pending there).
- [x] Clips: done in the next request.
- [x] Code for the clips, dormant until ids exist (layers off and hands IK done now); then wire the ids: Ryder's MOTION; EnemyAI jump/fall for crew; VehicleClient hop in/out, calm sit with hands IK, lean/boost/look-back layers off; carry clip for every CarryState tool.
- [x] Tests, Play checks, save, vault, commit and push.

## Request (2026-12-11): Creator Store props, no flower pots, z-fighting, day and night. DONE, saved (local file)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-11 Creator Store Props Z-Fighting Day Night|2026-12-11 Creator Store Props Z-Fighting Day Night]]. Batch: [[70 Batches/2026-12-11 Creator Store Props Z-Fighting Day Night|2026-12-11 Creator Store Props Z-Fighting Day Night]].
- [x] Kerb props, puddles and pigeons from the Creator Store; planters gone.
- [x] Z-fighting: world scan 0 pairs (Edit and Play); `ZFighting_Test` guards it; rule [[No Coplanar Faces]].
- [x] Day and night: `DayCycle`, `DayNight`, living sky, lamps, the top-bar clock, admin SKIP TIME.
- [x] City 496 / 496, heist 788 / 0; local file saved by Claude (allowed); vault; commit and push.

## Request (2026-12-11, late night): driving polish, respawn, balance, driving animations. DONE, NOT saved
Prompt: [[90 Reference/Original Prompts/Tycoon/2026-12-11 Driving System Polish Respawn Balance Animations|2026-12-11 Driving System Polish Respawn Balance Animations]] (no questions; Claude's judgement). Batch: [[70 Batches/2026-12-11 Driving Polish Reset Self-Righting Drive Animations|2026-12-11 Driving Polish Reset Self-Righting Drive Animations]].
- [x] Research (DevForum raycast suspension, A-Chassis, anti-roll bars, arcade car physics).
- [x] Baseline and after on all 20 rigs (`ServerStorage.DevTools.DriveBench`, side by side).
- [x] Chassis: each corner's spring in 1/240 s steps, load shares, anti-roll bars, anti-squat, self-righting; parked cars set upright.
- [x] RESET (X, pad Y, touch) and automatic resets; PreSimulation driver step.
- [x] Hands on the wheel (IK), 7 clips (animate skill), NPC drivers and crew passengers.
- [x] Vault; commit and push. Studio NOT saved.

## Request (2026-12-11 night): map atmosphere, realism and lively (the YorusDevs video). DONE, NOT saved
Prompt, the video's 27 steps and the picks: [[90 Reference/Original Prompts/Tycoon/2026-12-11 Map Atmosphere Realism Lively|2026-12-11 Map Atmosphere Realism Lively]]. Batch: [[70 Batches/2026-12-11 Map Atmosphere Realism Lively|2026-12-11 Map Atmosphere Realism Lively]].
- [x] Light: environment light 1 / 1; billboard glow and screen lights.
- [x] Real materials (colours kept): CC0 scans on roads, pavements, highways and 6,678 walls (`Art/Materials/`). Neon facades left Neon (the developer's call, [[Open Items]]).
- [x] Skyline in the haze, ground to the horizon, SLIM on 194 buildings.
- [x] Grime: wall feet, rain streaks, manholes (14 steaming), patches, oil; 22 puddles.
- [x] 144 kerb props (AD Supply, Creator Store).
- [x] `CityLife`: dust, leaves, litter, pigeons; RAIN on the admin SERVER tab.
- [x] Measured before and after; city 488 / 488, heist 788 / 0; vault; commit and push.

## Request (2026-12-10): voices out, every SFX from Openverse, car sound, crew AI, plates, NPC labels, outlines. DONE
Prompt, critique and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-10 Remove Voices Openverse SFX Car Sound Crew AI Overheads Highlights|2026-12-10 Remove Voices Openverse SFX Car Sound Crew AI Overheads Highlights]]. Two batches, a commit each.
- [x] 1. Crew AI and fixes: voices removed; the plates over heads in world space; NPC labels hidden; outlines on every character; non-fighters unarmed; engine louder; guards fair game in your heist; the bank door guard follows you; rescue from pits and stuck spots; bodyguard reflex; tougher (x1, back in 20 s); revive you; puzzle helpers, porter, lookout; kinds on plates; quick commands; status strip; healers heal you. [[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]
- [x] 2. Every SFX from Openverse (CC0, PD, CC BY; `Art/Audio/openverse.py`, ranked by earshot), uploaded, re-pointed (weapons, placed Sounds, scripts), SOUND CREDITS on the player card. [[70 Batches/2026-12-10 Openverse Sound Revamp|2026-12-10 Openverse Sound Revamp]]

## IN PROGRESS (2026-12-10 afternoon): the cars, now modelled in Sculta (NOTHING SAVED in Studio yet)
- Developer, after the Blender set: "Actually stop, the models look terrible. I suggest instead of using blender, try using this tool https://github.com/wrong-nebula/sculta.git". Pickers: wrong = "Blobby, melted shapes", "Wrong proportions", "Too plain"; style "Crisp low-poly"; review "One car first" (the sedan); "Keep, swap bodies" (the car system stays: 10-car garage keeping the old keys, 8-style rim pack, police cruiser / SUV / SWAT by stars, no police in traffic).
- Pipeline: `Art/Cars/Sculta/<car>.sculta` (three-silhouette bodies, cut-in detail; Sculta CLI from the clone's `bin/sculta.mjs`, its prebuilt WASM, no install) -> GLB -> `Art/Cars/Sculta/to_fbx.py` in Blender (joins, palette UVs only) -> `Art/Cars/upload_cars.py` -> `Art/Cars/rig_cars.luau` (only.json for a partial rebuild; a car's own wheel joins the rim pack as Stock_<car>, RimFaces per prototype).
- [x] Sedan v1 (hand-placed numbers) shown; developer: "Let's try to rebuild again, perhaps you need better references. Here, build one of these and if it's good, we can build all of them" (24 blueprint sheets, `~/Downloads/Dec 10 - 14_38`; copies go to `Art/Cars/Blueprints/`), then "avoid having floating parts and consider z-fighting too when sculpting".
- [x] Sedan v2 from the sheet: `Art/Cars/Blueprints/extract.py` traces the four views (outline + every enclosed region), `gen_car.py` writes the Sculta script from a per-car pick list (body = side x front x top silhouettes, mirrors their own solids; cabin from the silhouettes pulled in 0.18; windows and glass from the traced windows; lights, trims, handles, panel lines as decals unioned 0.04 to 0.16 proud; seats on bases, steering on a plate and column, exhaust half inside). Checked: body one welded solid, glass 8 panes, wheel 1. The luxury-brand look-alike sedan sheet is not used (no brands). Developer then: "The outline in the reference is there to show you the shape of the car, don't literally draw teh outlines on the car, use bezels to show an extrsuion to separeate the parts, not lines. Also teh door handle is so thin. I need a proper door handle. Also teh rear lights is supposed to connect with each other, not separate ... Get a gist of what connects and what doesn't".
- [x] Sedan v3: no drawn lines (raised hood, trunk and door skins); lamps one unit each (tail red over amber, headlight + corner amber) wrapping the corner; bumpers one unit wrapping the corner with a recessed intake; a chrome-surround grille, recessed, with chrome bars; handles = dark pocket + chunky chrome grip. Body one welded solid, 11,828 tris.
- [x] Sedan v4 (developer's "Automotive Headlight Modelling – Quality Correction" brief, with a close-up of stacked amber slabs): lamps rebuilt as assemblies in `gen_car.py` (`lamps`): a housing pocket set into the body along the bodywork (eroded-body layers, wrapping the corner), one lens 0.03 to 0.09 under the surface (part of the glass), inside on the housing floor: projectors in chrome rings + a position strip + an amber section (headlights), red + amber sections (tail lamps); each lamp one convex, softened silhouette. Body 1 piece, glass 12 (8 windows, 4 lenses).
- [x] Sedan v5 (developer's "HEADLIGHT REWORK – SECOND ITERATION": "oversized white angular housing", "orange rectangular component sandwiched between separate sections"): each lamp now sits on its face only, 0.14 inside the body's corner (wrapped round the sharp corner it could only read as a front piece and a side piece with the corner between). One dark housing pocket, one lens (its own `Lens` part, SmoothPlastic, Transparency 0.9), depths measured straight back from the face (`in_layer`: no side-panel catching, no near-coincident whole-body booleans). Headlight: amber crescent along the outer contour, position strip along the top contour, projector in a chrome ring. Tail lamp: red over amber, one unit. Checked in Studio from the front, front three-quarter, side and rear three-quarter. SC_Sedan 116366264376178.
- [x] Sedan v6, bumpers (developer's "VEHICLE BODYWORK REFINEMENT – FRONT & REAR BUMPERS"; picker: body colour + dark lower trim): the dark 0.14 slabs replaced by moulded bands from the sheet (`bumpers` in `gen_car.py`): a body-colour bumper bar (0.10 proud) over a dark valance (0.06 proud; the sheet's crease is the step), both wrapping the corners and ending on the sides in an arc round the wheel arch. The nose's and tail's plan corners rounded (r 0.45; the traced top view ended square, so any bumper was a box; lamps keep their outlines via `plan_sharp`). Front: the intake a rounded slot in the valance. Rear: red reflectors set into the bar's corners, the exhaust a hollow tip in a round socket centred in the valance. Underside darkened along the side profile, axle to axle and under both overhangs. Checked in Studio: front, front three-quarter, side, rear, rear three-quarter, low angle (+ the exhaust close up). Body 1 piece, 14,408 tris. SC_Sedan 127893424467056. Waiting for the developer's look (Workspace.CarReview, renders `Art/Cars/Sculta/sedan_*.png`).
- [x] Approved ("Perfect, looks good"); all 19 sheets built, rigged and wired into the game: [[70 Batches/2026-12-10 Sculta Car Fleet From Blueprints|2026-12-10 Sculta Car Fleet From Blueprints]]. Motorcycles and the Sculta rim pack left open.

## (superseded) car models in Blender, police too
[[90 Reference/Original Prompts/Tycoon/2026-12-10 Car Models Blender Police|2026-12-10 Car Models Blender Police]].
- Routing and choices are settled (see the note): hand-built in Blender; Everyday, Fast and Work sets; police cruiser, SUV and SWAT truck; replace the pack, clean stylized.
- Each car: body, four wheels, see-through glass and an interior as separate parts, wheels rolling on their own, on the Chassis contract.
- [ ] Blender open with the MCP add-on (it was not connected 2026-12-10).

## Earlier request (2026-12-09 evening): car exit, HUD logos, own car damage, crew robs with their own duffels, the sound pass (VoiceStudio voices). DONE (voices removed 2026-12-10)
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio|2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio]]. **Save the local file after each verified part; never publish.** Four batches, a commit each.
- [x] 1. Bugs: the crew get out of the car with you; the left menu logos load; your own car takes your damage. [[70 Batches/2026-12-09 Crew Car Exit Store Icon Own Car Damage|2026-12-09 Crew Car Exit Store Icon Own Car Damage]]
- [x] 2. Crew rob with you: done, [[70 Batches/2026-12-09 Crew Rob With You Own Duffels|2026-12-09 Crew Rob With You Own Duffels]]
- [x] 3. Sound pass, part 1 (house UI set, re-pointed, hooks, broken water steps): [[70 Batches/2026-12-09 Sound Pass House UI Set|2026-12-09 Sound Pass House UI Set]]
- [x] 4. Voices: police and gang lines voiced in VoiceStudio (original voices), played with their bubbles. [[2026-12-09 Sound Overhaul earshot Voices]]
- Mid-task (same prompt note): revamp the WHOLE sound design with earshot (github.com/Leonxlnx/earshot, MIT); crew voices (original lines, designed voices: real game/film lines refused, copyright and actors' voices). Picks: guns earshot shaped per gun; UI foley clicks with the stingers kept; listening models; city ambience.
- [x] 5. Crew voices: original lines per character, a designed voice each.
- [x] 6. The overhaul: every existing sound from earshot (guns per gun, reloads, melee, impacts, explosions, doors, alarms, heist objects, cars, NPCs), UI foley, city ambience.

## Earlier request (2026-12-09 afternoon): AI combat responsive, chaotic and entertaining. DONE, see [[70 Batches/2026-12-09 AI Combat Speed Movement Spectacle|2026-12-09 AI Combat Speed Movement Spectacle]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-09 AI Combat Responsive Chaotic Entertaining|2026-12-09 AI Combat Responsive Chaotic Entertaining]]. **Save the local file after each verified part; never publish.**
- [x] Speed: instant reactions between NPCs (no wind-up, 10 thinks a second in a fight, shorter pauses), no 2-shooter cap between NPCs, hit reactions between NPCs, about 4 s a kill.
- [x] Movement: strafe and dodge, melee lunges, gangs leave their turf in a fight, no stacking.
- [x] Spectacle: crew finishers on downed or dazed enemies, callouts and taunts, throwables (molotov, grenade).
- [x] Measure before and after (first shot, shots a second, kill time, spacing); suite; vault; commit and push.

## Earlier request (2026-12-09 overnight): fast stomp, crawl finishers, first person, cuffs to BUSTED, no slow motion, turfs under the bridge, grounded cars, crew looks, crew weapon animations, Legendary damage, Kiryu VFX and speed. DONE in two batches: [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]] and [[70 Batches/2026-12-09 Crew Weapon Animations|2026-12-09 Crew Weapon Animations]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Anims Legend Damage Kiryu|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Anims Legend Damage Kiryu]]. Animation route from now on: animate-roblox-characters. **Save the local file after each verified part; never publish.**
- [x] Everything in the first batch (see its note).
- [x] Each crew member's own weapon holds, the Legendaries' own carries (159 clips, `Crew.WeaponAnims`).

## Earlier request (2026-12-08 evening): turf blocks, crew menu icons, fire animation, Legendary own weapons, one weapon per member, Kazuma fix, civilian faces. DONE except the VFX upload, see [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-08 Evening Turf Blocks Crew Menu Icons Fire Animation Own Weapons Kazuma Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Fire Animation Own Weapons Kazuma Civilian Faces]]. **Save the local file after each verified part; never publish.**
- [x] 1. Kazuma: no fight animation (find the cause, check all 45). His VFX wait on the sheet upload (Studio 401; this evening the auto-mode classifier refused `upload_image`).
- [x] 2. Turf: shine to about half; six new turfs, each one city block (one ground, no road crossing); each gang's spawns move inside its block.
- [x] 3. Crew menu: icons with a one-word label from one swappable list; firing plays a walk-off in the line-up, the card fades.
- [x] 4. Legendary own weapons: a fitting game gun each (Kiryu fists), locked, no gear picker.
- [x] 5. One weapon per member: an owned weapon goes to one member; the rest carry the free pistol or crowbar; the player keeps theirs.
- [x] 6. Civilian animated faces: the crew's classic heads, random, skin matched; blink, scared, smile chatting, a resting mood each.

## Earlier request (2026-12-08): turf look, UGC animations, prop grips, phone pose, Blender VFX, 10 more characters. DONE except the VFX upload, see [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-08 Turf Look UGC Animations Prop Grips Phone Pose Blender VFX 10 Characters|2026-12-08 Turf Look UGC Animations Prop Grips Phone Pose Blender VFX 10 Characters]]. **Save the local file after each verified part; never publish.**
UGC pack clips load and play on NPCs (tested 2026-12-08 in Play: WYRE Jolly idle, the adidas Community pack).
- [x] 1. Turf: a gradient light wall plus rising particles, coloured by holder; the holder's head (or the skull) on the map pin and an overhead.
- [x] 2. UGC clips: crew idles, walk and run; Police and Armed Police; civilians (an ordinary mix).
- [x] 3. Prop grips: each held item at the hand's right orientation.
- [x] 4. Phone pose: a UGC phone pack for Saul, The Professor and the robbery hack.
- [x] 5. 10 new characters (2 Common, 3 Rare, 3 Epic, 2 Legendary; 3 healers): looks, idles, abilities.
- [x] 6. Blender VFX from Pinterest references: Legendary, healer, Rare and Epic, weapon explosions. (Built and wired; **the upload is blocked**: Studio's upload answers 401. After the developer signs in again: upload the 7 sheets in `Documents/Roblox/Blender/CrimeLife_VFX`, fill `Combat.AnimeFX.SHEETS`, check live.)
- [x] 7. Animated faces: a marketplace dynamic head per character, skin matched; blink plus reactions (fight, ability, hit, reveal) through FaceControls.

## Earlier request (2026-12-07 night): real-name icons for all 35 crew, crew idles, Legendary signature abilities with VFX, prop moves, crew polish, the civilian run as sprint, police animation sets. DONE, see [[70 Batches/2026-12-07 Night Real Names Idles Props Police Crew Polish|2026-12-07 Night Real Names Idles Props Police Crew Polish]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-07 Night Real Icons Animations Props Police Crew Polish|2026-12-07 Night Real Icons Animations Props Police Crew Polish]]. **Save the local file after each verified part (allowed)**, mirrors, vault, one commit per part; never publish. The developer is asleep: build to the end, no questions.
Clips: Roblox's own Marketplace animations first, Route C (`animate-roblox-characters`, GUI Blender, the developer opens it) for the rest.
- [x] 1. Roster: 35 real-name icons (the 10 current icons renamed too; homage names come later). Looks from the Avatar Shop; keys kept (only names changed), so saved rosters need no map.
- [x] 2. Legendary 8: a signature ability with VFX each (Creator Store first, else made).
- [x] 3. Crew idles: one fitting idle each.
- [x] 4. Player sprint = the civilian run (+ a legs-only copy), speed matched.
- [x] 5. Police and Armed Police clip sets: idle, walk, run, shoot, reload, cuffing, hit, death.
- [x] 6. Prop moves: robbing, police, crew idles, civilians.
- [x] 7. Crew polish: crate reveal (3D pose and idle, tier light, sound), follow and fights, crew menu, full audit.
All seven parts verified and saved (local file); city 463 / 463, heist 788 / 0; NOT published.

## Earlier request (2026-12-07): a 3D preview of all the characters in the admin panel. DONE, see [[70 Batches/2026-12-07 Admin Character Preview|2026-12-07 Admin Character Preview]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-07 Admin Character Preview|2026-12-07 Admin Character Preview (prompt)]]. Not saved (the developer saves), never publish.

## Earlier request (2026-12-07): ten iconic film and TV criminals as crew recruits. DONE, see [[70 Batches/2026-12-07 Crew Icons|2026-12-07 Crew Icons]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-07 Crew Icons|2026-12-07 Crew Icons (prompt)]]. Not saved (the developer saves), never publish.

## Earlier request (2026-12-05 evening): ten bugs, worker civilians, stars on entering a robbery, then the crew system (all phases). IN PROGRESS
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build]]. Save the local file after each part (allowed), mirrors, commit; never publish.
Part A (bugs and changes): DONE, see [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]
- [x] 1. Stomp/finisher with a weapon out: the character never turns with the camera (and nothing else turns it mid-move).
- [x] 2. Death camera underground: never through walls.
- [x] 3. Bank lift prompts not seen through walls.
- [x] 4. Cuffed: cinematic bars; only the cuff prompt shows (others hidden while cuffed).
- [x] 5. Layered (3D) clothing stretched or floating on first join.
- [x] 6. Machete on a civilian: no gunshot sounds.
- [x] 7. Crowbar hit = the axe's current hit; the axe gets a better hit sound.
- [x] 8. Police roast you while you are cuffed (kid-safe).
- [x] 9. Lift cabs: no z-fighting; a build rule and check so no build has it again.
- [x] 10. Criminals' overheads: name and health bar doubled.
- [x] 11. Robbery workers get the civilian mechanics (ragdoll, crawl, stomp, flee out, crimes).
- [x] 12. Entering a robbery in progress: the robbery's alarm stars at once.
- [x] 13. Bug rounds, suites, camera home, save, mirrors, vault, commit.
Part B (the crew, [[Crew Roster Plan]], all phases in order, a report each):
- [x] B1. Claude Design screens (crew menu over the base, recruit crate, member card). DONE 2026-12-06: four boards on the "CrimeLife GUI Kit" canvas https://claude.ai/artifact/PGZ628PL6cwHWwYcTHUNmS (CrewMenu: the base behind, 3 city + 2 home cards, details sheet with stats, gear shared by type, targets, orders, TRAIN / SWAP / FIRE hold; CrewRecruit: Standard $300 / $2,700, Premium keys, the weapon crate's odds and pity, the free recruit roll, reveal as a wanted poster, a duplicate's stars; CrewCard: 8 card states, rename with the filter error, fire hold with crew tokens, the city overhead; CrewPhone: 844 x 390 landscape, 44 px targets). Open numbers as placeholders: slot unlock levels, slot prices, finish-training price.
- [x] B2. One follower (measured server cost). DONE 2026-12-06, see [[70 Batches/2026-12-06 Crew B2 One Follower|2026-12-06 Crew B2 One Follower]]: `Crew.CrewService` (demo switch Workspace `CrewDemo`), follow / ride / fight / back at the plot after 60 s; about 0.25 ms of server time a second per member. Next: B3 starts with a picker for the slot 2 and 3 unlock levels, the slot 4 and 5 prices and the finish-training price.
- [x] B3. Roster data and the recruit crate. DONE 2026-12-06, see [[70 Batches/2026-12-06 Crew B3 Roster and Recruit Crate|2026-12-06 Crew B3 Roster and Recruit Crate]]: `Crew.Config`, `Crew.RosterService`, the crate screen's RECRUITS tab, slots 1 to 3 follow from the roster. Picker answers 2026-12-06: slot 2 at level 5, slot 3 at level 15; slot 4 $15,000, slot 5 $50,000; the recruit crate at the weapon crate's prices ($300 a roll, $2,700 for 10, Premium by keys at 49 / 399 Robux) with its own recruit keys (not shared with weapon keys), the weapon crate's odds and pity; rushing training (B5): cash by time left or a Robux product.
- [x] B4. Crew menu over the base. DONE 2026-12-06, see [[70 Batches/2026-12-06 Crew B4 Crew Menu|2026-12-06 Crew B4 Crew Menu]]: `StarterGui.CrewGui`, the `Manage` remote, orders, fights first, gear (trade-offs bind it), swap, fire, hire, slots 4 and 5 guard the plot. Picker answers 2026-12-06: firing refunds cash by rarity (Common 60, Rare 150, Epic 400, Legendary 1,000, plus a bit per star); restricted players hire for cash at 1,500 / 4,000 / 12,000 / 45,000; orders: follow me, guard the base, hold this spot, stay out of fights ("rob with me" later); recruit key products: create both now (blocked: the Studio Assistant lacks the `developer-product:read` / `write` scopes, so the developer grants them in Assistant MCP Permissions).
- [x] B5. Training and upgrades. DONE 2026-12-06 night, see [[70 Batches/2026-12-06 Crew B5 Training and Upgrades|2026-12-06 Crew B5 Training and Upgrades]]: TRAIN in the crew menu, levels from kills and banked robberies, level and stars into health and damage. Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-06 Night Crew Until B6|2026-12-06 Night Crew Until B6]] ("Do until B6"; away while training, one at a time; 2 min a level, $150 / $300 / $600 / $1,200 × the level, $60 a minute to finish, caps 20 / 25 / 30 / 40; no new clips tonight).
- [x] B6. The 25 characters (looks, traits, abilities, clips). DONE 2026-12-06: the looks, traits and clip-free abilities in [[70 Batches/2026-12-06 Crew B6 Characters Looks Traits Abilities|2026-12-06 Crew B6 Characters Looks Traits Abilities]]; the 13 clip and robbery abilities (7 new clips) in [[70 Batches/2026-12-06 Crew Ability Clips|2026-12-06 Crew Ability Clips]]. Portraits wait for the developer's Google Flow images.
- [x] B7. Crew vs crew (turf zones + challenges). DONE 2026-12-07, see [[70 Batches/2026-12-07 Crew B7 Turfs Challenges Scrap Quests|2026-12-07 Crew B7 Turfs Challenges Scrap Quests]]: the six gang turfs taken and held by crews, challenges from the player card; with it the quest module scrapped (the developer's direction: hire crew, fight gangs and police, rob places, level up). Needs a 2-player test.

## Earlier request (2026-12-05, after the late batch): police cars stacking, stomp camera, register and ATM clips, muggings, fleeing drivers, lifts. DONE, see [[70 Batches/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts]]. Save the local file at the end (allowed), then the mirrors; never publish.
- [x] 1. Police cars stacking on each other: reproduce, find, fix.
- [x] 2. Stomp camera: low at the victim's face, looking up at the foot, push in, hard shake on the heel.
- [x] 3. Register clip (pry open, scoop) and ATM clip (hack keypad, grab cash), Route C, upload, wire (InteractionAnimations), GIFs.
- [x] 4. Street muggings: gang members mug civilians now and then (aim, hands up, cash, shoot or punch if they run; others flee or call police; not near spawn plots).
- [x] 5. Attacked NPC cars: about half floor it away (running over whoever is in front), half bail.
- [x] 6. Lifts: step-in cabs at the bank (lobby and vault) and the casino (door and underground), sliding doors, group ride ~3 s, floor counter, shake; casino vault doors slide fully away.
- [x] 7. Bug rounds, suites, camera home, save, mirrors, vault, commit.

## Earlier request (2026-12-05 late): stomp only crawling, crawl pose under the stomp, straight into the crawl, finisher sounds, pistol walk, bug rounds. DONE, see [[70 Batches/2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk|2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk|2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk]]. Never publish.
- [x] 1. Stomp only while crawling (client hint and server check).
- [x] 2. The stomped body keeps its crawl pose until the heel lands, then ragdolls.
- [x] 3. A hit that downs: straight into the crawl (no fall, no get-up first); a body already ragdolled goes to the crawl without the get-up clip.
- [x] 4. Finisher sounds in sync with the clips (all finishers and the stomp).
- [x] 5. Pistol hold without the left arm (re-export, re-upload, rewire).
- [x] 6. Bug rounds, suites, camera home, vault, commit.

## Earlier request (2026-12-05 night): bugs, crawl and stomp, armed police, civilian props, bug hunt. DONE, see [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]. Save the local file at the end (allowed), then the mirrors; never publish.
- [x] 1. Cuffed: close menus, hide the HUD but the break-free puzzle, camera in a little.
- [x] 2. Own car takes half of the damage it deals to a car; running people over costs it little.
- [x] 3. Car too sensitive to objects in narrow places (behind SlowFoods): measure the collider against the body, fix.
- [x] 4. Aim zoom glides on the first right click after equipping.
- [x] 5. A car you crash into "bugs": find out what (handoff jitter?) and fix.
- [x] 6. Stay in the car when a car next to you explodes (no ejection).
- [x] 7. Bank vault: police spawn outside the vault; vault prompt 15 s to 5 s.
- [x] 8. Floating police cars (suspect: ground rays hitting the invisible road light panel at y 14).
- [x] 9. Armed Police only from 4 stars (a mix); only Armed Police roll.
- [x] 10. Civilian props: phone, coffee, shopping bags, backpack, handbag, umbrella, newspaper.
- [x] 11. Crawl loop and stomp clip (Route C, Blender), GIFs; downed civilians / police / gangs crawl away, get up after ~8 s; stomp finisher prompt on bodies on the ground.
- [x] 12. Bug hunt (fun and vision check), suites, camera home, save, mirrors, vault, commit.

## Earlier request (2026-12-05): car reactions, driving through people and cars, death screen, civilian hits, police chaos. DONE, see [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|the prompt]]. Local file; not saved by Claude; never publish.
- [x] 1. Driving stability: collision groups (moving cars pass through people), NPC cars simulated by the nearest driver with checked hit reports; measured before and after.
- [x] 2. Car reactions: drivers bail and swerve, spin-outs, pile-up reports, bump sparks / crunch / kick, skid marks 20 s; NPC cars run players over, players get up with the clip.
- [x] 3. Civilian hits: per-hit numbers, downed and begging, more ragdoll, kill pops and streaks.
- [x] 4. Death screen: slanted ribbon, cause title, countdown, badge, grey world.
- [x] 5. Police: 1 / 3 / 4 / 6 cars from 2 stars, gunners, roadblocks.
- [x] 6. Suites 445 / 445 and 788 / 0, camera home, vault, commit. [ ] The developer saves; then the mirrors (12-04 and 12-05); a phone.

## Earlier request (2026-12-04): driving feel, NPC traffic, police car chases, ragdoll civilians. DONE, see [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]. Spec: [[Cars and Civilians Behavior Spec]]. Not copying Criminal Life's code (exploit, ToS); our own build. The developer sends Criminal Life notes or recordings for tuning.
- [x] 0. rea-games installed (`Documents/Roblox/rea-games`, skill linked); spec written.
- [x] 1. Handling feel: OBT's client feel ported (engine, horn, skids, smoke, turbo flames, FOV); Space drift, Shift boost (nitro bar), F out; phone and pad buttons; other clients pose wheels.
- [x] 2. Ragdoll civilians: thrown by cars, knocked down by hits, stumble and fall, fall from heights. [x] The get-up clips (animation skill, GIFs for review): uploaded and wired.
- [x] 3. NPC traffic: a lane graph from the road parts; kinematic cars that stop at junctions, honk, swerve, flee gunfire; physics when hit.
- [x] 4. Police cars at 3+ stars (2 / 3 / 4), chase, ram, box in; out on foot when you leave the car.
- [x] 5. Suites (445 / 445, 788 / 0), Play checks on PC, camera home, vault, commit. [ ] The developer saves; then the mirrors; a phone.

## Earlier request (2026-12-03, round 5): seated talks, stuck police, Gas2Go spread, casino lounge, hack police, crew plan. DONE, see [[70 Batches/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]. Saved to the local file; never published. Commit "Batch: Seated Talks Stuck Police Casino Lounge Crew Plan" (not pushed).
**Next when the developer is back:** the checks in [[Open Items]] (the moved divider wall, the casino by eye, a phone, two players) and the crew plan's questions.
- [x] 1. Seated customer stays seated in a talk; body shows in a first-person talk.
- [x] 2. Police inside a closing place come out after you.
- [x] 3. Gas2Go visitors use every rack and the pumps.
- [x] 4. Casino couches: all three lounges after the follow-up (the divider wall moved 2 studs, 14 seats on foot).
- [x] 5. 2, 3, then 4 officers per computer upload (cap 12).
- [x] 6. Crew restructure planned ([[Crew Roster Plan]]), not built.
- [x] Extras: walkers never jump (Bank steps), guards keep their floor.

## NEWEST request (2026-12-03, round 4): vault door, death lines, lively civilians, glitch hunt. DONE, see [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]. Saved to the local file; never published. Commit "Batch: Vault Door Death Lines Lively Civilians Glitch Hunt" (not pushed).
**Next when the developer is back:** the checks in [[Open Items]] (crack the vault by hand, a phone, the glitch deaths not walked, image #15's tables, the civilians by eye).
- [x] 1. Vault rolls after the fingerprint match.
- [x] 2. Banner = cause and killer, a random kid-safe roast under it.
- [x] 3. Civilians never inside each other; stuck walks give up.
- [x] 4. Gas2Go shelf browsing.
- [x] 5. 2 to 4 already inside a landmark you approach.
- [x] 6. Death blur when running (focus 0).
- [x] 7. A plain + on the duffel button.
- [x] 8. Overheads off on the death screen.
- [x] 9. Gunfire flinch, jump back from a landing, flee.
- [x] 10. Run, never walk, from a wanted player (server ownership re-claimed).
- [x] 11. Public table sets and the Bank's chairs.
- [x] 12. Supplier talk death; glitch deaths in a puzzle and a civilian talk.
- [x] 13. Suites (441 / 441, 786 / 0), Play checks on PC, save, camera home, vault, commit.


## Earlier request (2026-12-03, round 3): cinematic lights, casino staff, cuff puzzle. DONE, see [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]. Saved to the local file; never published. Commit "Batch: Cinematic Lights Casino Staff Cuff Puzzle" (not pushed).
**Next when the developer is back:** the checks in [[Open Items]] (the puzzle live, a robbery bust toast, the interiors by eye, the grade strength, the casino cashiers in a robbery, a phone).
- [x] 1. Busted toast in a robbery ("Busted. Bag lost.").
- [x] 2. Cuff pins stop and glow on the line; how-to; READY; press counts on press.
- [x] 3. Melee scares civilians (hands up, then away).
- [x] 4. One surrender clip everywhere.
- [x] 5. Stars fill like a loading bar.
- [x] 6. Casino cashiers behind the front desk.
- [x] 7. Interior lights, a mood per place (179).
- [x] 8. Grade, soft far blur; camera feel already present.
- [x] 9. Suites (441 / 441, 785 / 0), Play checks on PC, save, camera home, vault, commit.

## Earlier request (2026-12-03, later): nine bugs after the arrests batch, then the arrest crowd. DONE, see [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|the batch note]]
Prompt, picks and the follow-up: [[90 Reference/Original Prompts/Tycoon/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]. Saved to the local file; never published. Commit "Batch: Busted Cuffs Civilian Talks Melee Sounds" (not pushed).
**Next when the developer is back:** the checks in [[Open Items]] (the puzzle with the 1 s miss cost, the ring, the melee sound, busted landing on the plot, a phone).
- [x] 1. Overheads hide in a dialog.
- [x] 2. Walkers keep off a player's civilian talk.
- [x] 3. No fire at a cuffed suspect.
- [x] 4. BUSTED is no death: the screen, then a fresh body; officers walk off (backups too, the open way).
- [x] 5. Police engage wanted players only (provoke memory cleared at 0 heat; backups no longer provoked).
- [x] 6. Civilians surrender instead of lying prone.
- [x] 7. Melee: one clean weapon hit, louder; no body thud.
- [x] 8. The cuff puzzle made fair (slower pins, gold band, glow, hint); round 2: a miss costs 1 s.
- [x] 9. Round 2: one officer walks up, the rest on a ring 14 / 19 studs out.
- [x] 10. Play checks on PC, suites (440 / 440, 784 / 0), save, camera home, vault, commit.

## Earlier request (2026-12-03): arrests, death causes, unique civilians, smooth NPC walking, grey hands, slot icons. DONE, see [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|the batch note]]
Prompt and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]. Saved to the local file; never published. Commit "Batch: Arrests, death causes, unique civilians" (not pushed).
**Next when the developer is back:** the checks in [[Open Items]] (seven GIFs, a phone or the emulator, two players, far civilians standing).
- [x] 1. Slot machine icons (7 transparent PNGs) uploaded and in `CasinoClient.SYMBOL_IMAGES`.
- [x] 2. Viewmodel hands sometimes grey.
- [x] 3. NPC walking without pauses (civilians, police, criminals); stop only for emotes, talks, queues, fights.
- [x] 4. Civilian pool: full classic shirt and pants, accessories, a Robux item; no two alike alive (avatar, hair); a unique name shown only in the talk; varied dialogue.
- [x] 5. Civilian hits: 3 hit and 2 flinch clips (Route C), one at random.
- [x] 6. Death causes on the death screen (police, player, criminals, car crash, reset, pit); camera pans up slowly on the ragdoll; fade in, then black.
- [x] 7. Arrests: 1 to 2 stars officers come with Creator Store cuffs; cuffed pose; E at the hands after 2 s; escape puzzle; fail = BUSTED screen (death rules + 5 % cash per star), fade to black, respawn; success = free, officers dazed 3 s. Clips: officer cuffing, player cuffed.
- [x] 8. Play checks on PC (phone path by code only: needs the emulator), suites, save, camera home, vault, commit.

## Earlier request (2026-12-03 night, developer asleep: no questions): civilians round 2, weapons, cars. DONE, see [[2026-12-03 Civilians Round 2 Weapons Cars]]
Prompt and picks: [[2026-12-03 Civilians Round 2 Weapons Cars]]. Saved to the local file; never published. Commit "Batch: Civilians round 2, weapons, cars" (not pushed).
**Next when the developer is back:** the morning review in [[Open Items]] (eleven GIFs, all already in the game; the civilians by eye, since screenshots stalled after the display slept; what "decline" meant for the car bug; whether the Classic Rifle still vanishes and where).
- [x] 1. The four round 1 clips uploaded and in `CivilianService.CLIPS`; the heist Scared clip (`deskScared`) only at a counter or machine, `getDown` elsewhere.
- [x] 2. Avatars: 240 of 366 kept (any body, dressed, one Robux or limited item).
- [x] 3. Crowd: 40 over the city (1,960 by 2,200 studs, about 100 studs apart), 10 near each player; far ones only stand.
- [x] 4. Grudge: never talks to that player again (dialog `blocked`), backs off within 14 studs, nervous 60 to 120 s.
- [x] 5. Landmark steps: queue and pay, seats (36 chairs with invisible Seats), shelves, a look round with chats, Casino machines; random footpath legs outside.
- [x] 6. Clips: Roblox default Animate ids plus seven new Route C clips (wait, talk, pay, browse, tray, carry, eat), audited, uploaded, GIFs built.
- [x] 7. Props: tray (fitted to each avatar's hands), bag, suitcase.
- [x] 8. Weapons: all welded; previews face front (`UI.WeaponPose`); the Classic Rifle stays visible in first person (the disappearance was not reproduced).
- [x] 9. Cars: grass beside roads; crash box to the body; the decline bug not reproduced.
- [x] 10. Polish rounds in Play (seat stand points, the grudge prompt, the tray height); city 432 / 432, heist 784 / 0; saved; camera home; vault.

## Earlier request (2026-12-03): eight bugs, then civilians. DONE except the clip upload (waits for the developer's GIF review), see [[2026-12-03 Eight Bug Fixes and Street Civilians]]
Prompt and picks: [[2026-12-03 Eight Bugs and Civilians]]. Saving: the local file; never publish. Studio: `Crimelife city.rbxl` (newest copy).
**Next when the developer approves the GIFs** (`Blender/_skill/CrimeLife/Civilians/gif/`): `python3 Blender/_pipeline/upload_anims.py 4998611 --prefix Player_Civ` (the four `.rbxmx` are built), then swap `CivilianService.CLIPS` scared / getDown / handsUp / phone to the new ids (mirror, push, Play check, save). If they want changes: `civ_clips.py` specs, `civ_clips.make(name)` in `Civilians_work.blend`, re-render, re-export.
- [x] 1. Bugs, fixed and checked in Play (mirrors pushed, Adler-32 12 / 12): (a) one prompt per player (E without the key, F with it, by ShowIf / HideIfPlayerAttribute in PromptUiController); (b) RagdollController tags dead bodies Corpse, CorpseClient puts them in the Corpse collision group on each screen (ran through one: rise 0, vertical speed 0); (c) Crowbar metal pipe hit, Bat wood whoosh + 2x4 body hit, Fire Axe heavy whoosh + axe hit, Machete sword swish + machete slash (Thug's crowbar too); (d) the crash was the finisher's last blow (weapon hit doubled at half speed): plain hit now, plus Enemy.Scripts.DeathGrunt on every enemy death; (e) Finishers' takingDown adds an invisible ForceField FinisherShield while TakingDown is set; (f) the pocket copy was cloned a step late, when the server's out-of-step part update had moved the bat's Body 5 studs off the Handle: cloned at ChildRemoved now (worst gap 5.44 -> 0.98); (g) the kit padded the 10 px health number 4 + 4 px (2 px text): own UIPadding, bar 0.25 -> 0.36 (text 2 -> 9 px at 24 studs); (h) a low fill shrank the kit's pill art into an upright capsule: the fill keeps the track's width in a clipping Healthbar (enemy and player plates). HealthManager event driven.
- [x] 2. Avatar pool: 230 blocky, dressed avatars from 1,831 random user ids (`Civilians.AvatarPool`).
- [x] 3. Civilians: 20 near players on footpaths, landmark visits (arrival-order queues; SlowFoods, Bank, Gas2Go, NewsStation), ambient life (pairs chatting, phones, waves; benches and road crossings not built: open item), lines, E talk with tips, cower / duck / hands up, panic scatter, fear by reputation, witness calls (heat unless stopped), hold-ups (cash drop), bystanders leave after; killable. Tested in Play, city 431 / 431, heist 784 / 0.
- [x] 4. CivScared, CivGetDown, CivHandsUp, CivPhone made with the skill (FINAL audit and qc clean); GIFs in `Civilians/gif/`; `.rbxanim` and `.rbxmx` built; **not uploaded** (interim ids in game).
- [x] 5. Verified, saved to the local file, camera home, vault, commit.

## Earlier request (2026-12-02, late evening): remake the sprint and every gun category's equip, hold, aim, fire and reload clips, by the animation quality audit. DONE, see [[2026-12-02 Weapon Clips Per Category and Sprint Remake]]
Prompt and picks: [[2026-12-02 Sprint and Weapon Animations Remake]]. Route C, third person only, unarmed sprint + armed sprint per category, equip back + hip per category (current slot rule kept), AutoRifle + unarmed sprint first as GIFs (front, side, three-quarter), upload to group 4998611 after approval, save the local file per part.
Clips per category: EquipBack, EquipHip, Hold (loop), Aim (loop), Fire (one-shot), Reload (one-shot; shotgun: one shell, looped by the game), SprintArmed (loop); plus SprintUnarmed. Pump shotguns: FirePump.
Working folder: `Documents/Roblox/Blender/_skill/CrimeLife/Weapons/` (Weapons_work.blend saved; build_rigs.luau, wa.py, wclip.py, ar_clips.py, compose_views.py; export/, gif/, review/).
Round 4 picks (2026-12-02, in the prompt note): "Allow 0.15 brush" (two-handed long guns: forearm to chest and forearm to hand up to 0.15 studs; all else 0.06) and Hold "High ready".
- [x] 1. Rigs: five Offender clones from Studio (`build_rigs.luau`: CL_Unarmed, CL_AutoRifle AK47, CL_Pistol Glock 17, CL_Shotgun Remington 870, CL_Launcher RPG), guns on the game's RightGrip, imported (`__CL_<Kind>_Armature`).
- [x] 2. AutoRifle + unarmed sprint built and audited. Stance: bladed (chest turned 50 deg, the waist's limit), the only way both 1-stud hands reach the AK. Clips: Hold (61 f loop, high ready, muzzle -10), Aim (61 f loop, cheek tilt), Fire (8 f), Reload (54 f magazine swap, no handle rack: reaching the AK's right-side handle crossed the face), EquipHip (19 f, grab f6), EquipBack (25 f, grab f7), SprintArmed (21 f loop, Hold's grip in the chest frame, chest 38 deg), Sprint (21 f loop, the passing leg 6 deg out). Results: all eight pass the skill's FINAL audit (loops seam 0.0, feet drift 0); qc mesh audit clean on seven (brushes <= 0.15); EquipBack keeps a 0.09 elbow crease on 2 frames (limit 0.06, searched 20 key variants). Treadmill: stance feet 0.6 stud/frame straight back (18 studs/s). Exports `export/*.rbxanim` (v3.1.3 registered: `enable_bundled_addon` bypassed for the call, as the finishers). GIFs `gif/*.gif` (front | side | 3/4; Hold/Aim every 2nd frame at 15 fps; draws hide the gun before the grab).
- Tooling learned (for 50 Engine Traps at batch end): C.geo files the gun meshes under RightHand (the "hand" box was hand+gun: use `wa.body_geo`); qc reads only rendered parts (a hidden rig audits clean with nothing checked: `wa.audit` solos first); `arms.arm_frames`' elbow_pref is the upper arm's rest back axis carried (`wa.elbow_dir`), not the elbow's offset (47 deg apart); IK every frame flips elbows: solve at keys, in-betweens on the Catmull arc of key rotations (`wclip.frame_fk`), left hand re-solved onto the gun only between two gun contacts; near full stretch the elbow chatters (25 to 5 deg in 0.04 studs): soft reach (`wa.soft`); the key pass must solve each key as itself (sampling at a key returns the segment ending there).
- [x] 3. Developer reviewed the GIFs (fifth round): "Show me in Studio first" (upload and wire only the AutoRifle set, on test) and "Swap only is fine" (no handle rack).
- [x] 3b. On test in Studio (2026-12-02 night): Aim and Fire re-baked without the head lean (the game's `ShoulderCamera.AIM_ROLL` leans it; both still pass FINAL and qc). `Weapons/make_ks.py` -> `Blender/_enemies/Player/Player_GunAR_*.rbxmx` + `Player_SprintR4(Legs)` (upper = waist, neck, arms with weight-0 root containers; full; legs). Uploaded (group 4998611, `_enemies/ids.json`): Hold 84549250867307, Aim 114155387702590, Fire 71635410050252, Reload 140049694180757, SprintArmed 74965596046230, EquipBack 98056828466023, EquipHip 135675908267275, Sprint 76596311030997, SprintLegs 129735660125811. Wired: new `ReplicatedStorage.Blaster.CategoryClips`; `CharacterAnimationController` (players only, by Tool `Category`); `BackHolsterClient` (category draws, back slide 0.2 / 0.567 s, hip hide until 0.167 s, preload); `PlayerMovement.Animations.Sprint` / `SprintLegs` (old ids in attribute `PreviousAnimationId`), `Config.BaseSpeed.Sprint` 16.4. Mirrors pushed (Adler-32 matched). Play (local file): all nine load, hip draw + Hold, back draw (loadout slot 1 set to AK47 in Play only), Aim fade, a burst (Fire to its end), Reload at 1.18x, armed sprint in step with the legs at 2.2x. City 427 / 427 (temp Script), heist 784 / 0. Saved the local file, camera home. Vault: Weapons and Blaster, Character Movement and Animation, two traps. Not committed yet (one commit at the batch's end).
- [x] 3c. The developer tried the AutoRifle set in Play: "Good, do the rest" (NPCs stay on the Laser Tag kits).
- [ ] 4. Pistol, Shotgun (+ FirePump), Launcher; GIFs. Picks (seventh round): pistol two-handed, shotgun pump racked at reach, RPG's left hand on the tube at reach. Developer mid-build: "For the pistol, I suggest when you are not shooting, hands down (while holding gun) and only when you aim (hands up)" -> pistol Hold = low one-handed carry, Aim = two-handed raise, and the game raises it while shooting too (CategoryClips flag RaiseToShoot, to wire). Specs in `Weapons/cat_clips.py`; tools added: `wclip.search` (grid probe), `wclip.chest_relative`.
  - [x] Pistol baked (actions PI_*): Hold (low, clean), Aim (cup (0.6, 0, 0.1), chest 15 deg, clean, brushes 0.14), Fire (clean), Reload (48 f: magazine from under the grip, drop front-left, seat, side rack on the slide's left flank, back round under the gun; 0.16 brush on one frame, a strict 0.06 on one), EquipHip (clean), EquipBack (clean), SprintArmed (left arm swings, pistol fixed to the chest, clean). Blend saved.
  - [x] Shotgun baked (SG_*, the rifle's stance; left at reach (0.4, 0.85, -0.45), pump stroke to (0.4, 0.55, -0.45)): Hold, Aim, Fire (semi + double barrel), FirePump (17 f, pumps: Remington 870, Pump Action, Mossberg 590, Sawed-Off 870, Trench Shotgun, Spas 12), Reload (one shell, 15 f, starts and ends on the loading pose so shells chain), EquipHip, SprintArmed clean; EquipBack the rifle's 0.09 elbow crease on 2 frames. New key flag `lkeep` (keep the previous key's left elbow).
  - [x] Launcher baked (RL_*, the rifle's stance; left on the tube at reach (0.45, 0.9, -0.3)): Hold, Aim, Fire (14 f backblast kick), EquipHip, SprintArmed clean; Reload (58 f, mimed: tipped forward, rocket from the pouch pushed along the tube as far as the arm reaches; the RPG loads 6 studs ahead) a strict 0.06 on one frame; EquipBack the shared 0.09 crease.
  - [x] All 22 pass the FINAL audit; `.rbxanim` in `export/`; `make_ks.py` has their rows (Player_GunPI_ / GunSG_ / GunRL_; upload after the GIF review). Controller mirror prepared (not pushed): RaiseToShoot (Aim while shooting + 1 s, first shot fades up 0.08 s), FirePump for the row's Pump list.
  - [x] GIFs of all three in `Weapons/gif/` (PI_*, SG_*, RL_*; front | side | 3/4; Hold/Aim every 2nd frame at 15 fps; draws hide the gun before the grab). Blend saved.
  - [x] Reviewed: "Approved, wire them in". 22 uploaded; CategoryClips rows (Pistol RaiseToShoot, Shotgun FirePump + Pump), controller and BackHolsterClient pushed (Adler-32 matched); Play: all 30 load, raise to shoot, pump vs semi, shells chain, RPG fire + reload; city 427 / 427, heist 784 / 0; saved, camera home; vault batch note, commit.
- [x] 5. Uploaded and wired (see 3b and 4).

## NEWEST request (2026-12-02, evening): puzzle frames after death, slot reels, fixed overheads, combat feedback (Gemini brief). DONE (strafe clips already existed), see [[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]
Prompt and picks: [[2026-12-02 Puzzle Death Slot Reels Fixed Overheads Combat Feedback]]. Saving: the local file after each finished part, never publish.
Picks: all four combat gaps; accessories see-through (~70 %) on your own screen while aiming or looking up, never removed; strafe = 3 new clips (walk left, right, back, sped up to run) with the animate-roblox-characters skill, GIFs first, wired after review; slot icons = Google Flow prompts, drawn stand-ins until then; overheads seen scaling in Studio Play.
Kept from the Gemini brief as already built: shoulder camera (RMB zoom FOV 50, Z swap, V first person), head-to-crosshair shots blocked by walls, CameraRecoiler, AimPitch upper body, crouch (C / Ctrl), hit flinch / stagger, FINISH THEM. Not taken: Q / E swap (Q roll, E interact), F finisher (F block), tap-RMB optic (no scopes; V is first person).
- [x] 1. Puzzle frames close on death. Root cause: DeathScreen restored every GUI it had recorded as on, and a puzzle closed at death was caught mid exit fade (Transitions re-shows it to fade). Fix: `Panels.closeCurrent()` at death, `Transitions.shown(root)` (logical state) recorded by DeathScreen; jackpot is a Panels panel and the server ends its attempt on death. Lockpick, reels, wire splice closed at t+0.3 and after respawn (t+9). Saved.
- [x] 2. Slot reels rebuilt (CasinoClient, KitMap, UiButtonEffects): board https://claude.ai/artifact/1hSZNXnpHyvyn2d1aLo6n1, stand-ins uploaded (ids in `.superpowers/sdd/uploaded-asset-ids.md`), strips roll on the server clock ~420 px/s, hits settle on the 7 (offset 0). Flow prompts still to write in the report. Saved.
- [x] 3. Overheads: every plate already read a constant 170 x 40 px; third picker: the developer wants them "Glued to the NPC". `OverheadFixedSize` now glues every overhead on a character (and FINISH THEM by attribute): pixel design + a per-frame `Glue` UIScale on each root about the plate centre (Kit treats Glue as transient), capped 1.6x inside ~9 studs, 60 studs view; dazed stars native studs (`OverheadStuds`). Measured 236 / 120 / 60 px wide at 10 / 20 / 40 studs, text 47x16 / 24x9 / 13x5. Saved.
- [x] 4. Camera and sightline (ShoulderCamera, CameraAuthority "Shoulder" FOV, BlasterController AimSlow, Animate2 AIM_WALK_SHARE 0.65): FOV 72 hip / 50 aim; aiming walk 13 (20 x 0.65); hair, antlers, mask 0.70 while aiming, body accessories untouched, all back to 0 after. Saved.
- [x] 5. Gun feel: `Blaster.Utility.stanceSpread` on client and in ShotResolver (server stance: Aiming attr, Stealth crouch), StanceSpread_Test 4/4; crosshair bloom (40 px aiming+walking); tracers 0.1/0.3 wide streaks 10 studs at 900 studs/s; dust puff + drawn bullet holes (126796234963380, 40 max, 8 s, anchored world only, no melee); character sparks in a 28 deg cone; gunshot pitch +-6 %; headshot ding 118799613600209. 9 shots -> 9 holes, server ammo 30 -> 21. City 427/427 (temp Script), heist 784/0. Saved.
- [x] 6. Enemy spacing (`EnemyAI:_laneGoal`, lanes 3 to 7 studs, fade 18) + finisher / takedown reward (+25 health, full magazines, card). Bearings -64 to -143 deg chasing; health 25 to 50, AK 10 to 30, card at 1.7 s. Saved.
- [x] 7. Strafe clips: not needed. OBT's directional Walk / Jog / Run F / B / L / R clips already play when strafing in the shoulder view (Run_R 0.68, Jog_R 0.20, Walk_R 0.12, loaded); the audit had missed them. Picker: keep the existing ones.
- [x] 8. Verify (city 427 / 427 temp Script, heist 784 / 0), mirrors (all matched), saved, camera home, vault, commit.

## NEWEST request (2026-12-02, late afternoon): rework the finisher and dazed clips with the animate-roblox-characters skill. ROUND 2 BUILT, WAITING FOR REVIEW, see [[2026-12-02 Finisher and Dazed Rework With Animation Skill]]
Prompt and picks: [[2026-12-02 Rework Finisher and Dazed With Animation Skill]]. Developer (mid-task): "work on all 7 animations, then I'll review then you can export it into the game" (away; build to GIFs, no upload or wiring before the review).
Picks: same 3 moves redone; Dazed = stumbling dizzy; GIF previews first, new ids; Blender add-on updated to Cautioned v3.1.3 (SHA-256 83b4d296...7a9f2f = GitHub digest; skill archive audit ok); the developer logged in to Roblox in Blender (OAuth legacy-asset:manage, token in Blender's config folder) to fetch meshes.
Working files: `Documents/Roblox/Blender/_skill/CrimeLife/Finishers/` (Finishers_work.blend, rigs.rbxm, cl_anim.py, clipspec.py, dazed.py, finish1.py, review/). Rigs: Offender clones `__CL_Enemy_Armature` (origin, faces +Y) and `__CL_Player_Armature` (bat welded by the game's grip, faces -Y), authentic_ready (meta `armature` key set: v3 names its collection "<rig>.model Rig", not "RIG:"). 1 Blender unit = 1 stud (root 3.19 in both).
- [x] Dazed (CrimeDazed, 120 f loop): final audit ok, drift 2e-5, no hand overlaps, worst step 28.9 deg/frame.
- [x] Finish1 / Finished1 (skull crack, gap 4.0, Impact 22, player 70 f, enemy 96 f, Kill ~92): restaged: the enemy drops to its knees first (a level blow on a standing head would put the fist at the player's face with the game's square grip); rolled fist, 38 deg in from the right; prone fall to the enemy's right; ends on the opening ready hold. Audits ok, no contacts on any frame, impact gap 0.013.
- [x] Finish2 / Finished2 (gap 3.3, Impacts 13 and 46) and Finish3 / Finished3 (gap 3.4, Impact 24): audits ok, no contacts on any frame.
- [x] .rbxanim exports (Studio pose check: exact), GIFs in `gif/`, vault batch note, commit.
- [x] Round 1 reviewed: the swings were wrong (copied the old top-to-bottom chops). Round 2 redone from the developer's baseball / golf / sword references (pickers: wrist holds the bat along the arm, forehand / forehand+charged backhand / home run, enemy spun then falls): audits ok, no contacts on any frame, exports and GIFs re-made.
- [x] Round 2 reviewed: the developer sent an animation quality audit brief (biomechanics, joint articulation, no limb clipping, two-character contact, QC from front / side / three-quarter). Picker: real wrist limits win (the bat sits ~55 degrees off the arm line).
- [x] Round 3 done (2026-12-02): all seven pass `qc.audit` (no joint past a limit) and the FINAL audits; `pair_checks` clean on every frame of all three finishers; impacts touch (0.057; 0.073 and 0.054; 0.073); exports in `export/` (round 2 in `export/round2/`), GIFs in `gif/` (round 2 in `gif/round2/`). Added to `arms.py`: measured `roll_cap(flex)`, `arm_clip` (block test, re-ranks the arm search), `solve_roll` + torso-frame `arc_wrist_t` / `elbow_t` (joint-space in-betweens), `grip_left` and `two_hand` (two-handed search). Finisher 3 is one-handed (called-shot home run): every two-handed pose sinks a forearm 0.19-0.45 into the body. See the batch note.
- [x] Finisher 3's grip: the developer picked one-handed (the called shot as built).
- [x] (history) Round 3 start: `qc.py` (per-frame joint decomposition: elbow hinge / side / twist, wrist deviation / flex / twist, knee, waist, neck; self-penetration beyond the rest overlap, joint-region excluded) found round 2 needed forearm twists of 135-176 deg and wrist bends of 41-96 deg, arms 0.5 into the torso, legs crossing in the enemy falls. `arms.py`: every arm pose (keys and every in-between) solved with limits (elbow hinge 5-118, forearm twist +-80, wrist deviation -35 ulnar / +20 radial, no wrist twist); in-betweens interpolate wrist / elbow / thumb targets (Hermite) and re-solve; `pose_arm` anatomical FK (upper arm, elbow direction, bend, roll, cock); `hit` searches real grip angles (55-110 deg between forearm and bat). Learned: a neutral forearm points the bat toward the elbow's fold side (arm out to the side, hand up: the bat points inward); a one-handed forehand rolls the forearm from about +70 (coil) to -80 (contact). Next: an arm-design search per key, then finishers 1-3 through qc + pair_checks, GIFs, vault.
- [x] The developer said "export and wire in until finish": round 3 uploaded (new ids), `Combat.Clips` + `Finishers.MOVES` wired, Play-tested (see the batch note). The developer saves Studio.
Learned: the bat is square to the forearm (unrolled: 90 deg ahead of the forearm; rolled fist: 90 deg behind); R15 arm 1.73 studs to the wrist; side-lying props on the arm block (use prone); check every frame (pair_checks), not only keys; Studio `AnimRigs_Export` folder is a temporary helper (remove at the end).

## NEWEST request (2026-12-02, morning to afternoon): crates gone, thug facing, upload radius, guard baton, baton slow, finishers, dazed, criminal hit reactions. DONE, see [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]
Prompt and 7 picks (and the later messages): [[2026-12-02 Crates Gone Thug Facing Upload Radius Guard Baton Finishers Dazed]].
Picks: Studio shows crates, restricted live players free rolls only; upload ring 12; guard baton reaches too far; E with a gun swaps to melee for the finisher; daze 40 %, 6 s; finisher previews before upload; seen by all, +50 % bonus; weapons menu: button glow on hover.
- [x] 1. Crates back in Studio; restricted players keep free rolls (PolicyService).
- [x] 2. Thugs turn toward where they run (facing lock from the 2026-12-02 glances).
- [x] 3. Casino upload ring 12.
- [x] 4. Guard baton swing shorter and narrower.
- [x] 5. Baton stun leaves the player glitched and slow.
- [x] 6. Criminal hit reactions (NPC physics back to automatic after climbs and vaults).
- [x] 7. Dazed enemies: FINISH THEM overhead (kit, hovering), dazed clip, dazed stars (kit star; the store candidates failed).
- [x] 8. Three paired melee finishers (references, Blender pipeline, 4 preview rounds, upload and wire).
- [x] 9. Weapons menu cards: the crate menu's hover glow and card reaction.
- [x] 10. Chokehold closer (1.15 studs).
- [x] 11. Finisher hit VFX on top of the animation.
- [x] 12. Verify, mirrors, save, camera home, vault, commit.

## Previous request (2026-12-02, night): police AI, cinematic graphics, robbery triggers, car explosions, upload ring. DONE, see [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]
Prompt and 4 picks: [[2026-12-02 Police AI Cinematic Graphics Robbery Triggers Car Explosions Upload Ring]]. The developer is asleep: build to the end, no more questions.
Picks: aimed-at police warn ("Drop it!"), then hostile and 1 star after about 2 s or a shot; dialogue click only on the bubble; golden hour look (fixed time); police extras: backup brings real officers, shouted lines, hit sparks and dust (no blood), more SFX.
- [x] 1. Crate card hover: no doubled strip; only the crate icon and the buttons move.
- [x] 2. Shooting an NPC inside a robbery building from outside starts the robbery.
- [x] 3. Trees: knocked down but the car stops there, camera shake; shakes wherever else they fit (explosions near you, RPG, hard hits).
- [x] 4. Aiming a gun at police or guards: warn, then hostile and 1 star.
- [x] 5. NPC, police and criminal overheads one size at any distance.
- [x] 6. Dialogue: a click finishes the line only on the bubble.
- [x] 7. Car explosions hurt and throw people and knock the surroundings.
- [x] 8. Casino upload: a glowing ring at each computer, green when you are in it, red when not.
- [x] 9. Carried objects that despawn come back at their first spot.
- [x] 10. Casino red barrier on cooldown like the other buildings.
- [x] 11. Text vertically centred on pills and boxes.
- [x] 12. Optimise (measure before and after).
- [x] 13. Cinematic golden hour graphics with our skybox; haze hides the map's end.
- [x] 14. Police AI: research; real-time movement, cover, flanking, last seen position, never facing walls or wandering, always answering fire; backup radio with an earpiece animation (pipeline); shouted lines; OBT hit reactions; sparks and dust; more SFX.
- [x] 15. Verify, mirrors, save, camera home, vault, commit.

## NEWEST request (2026-12-02): car crashes and health, menu lock, purchase feedback, tabs, frames, crate cards, getaway, police targeting, overheads, casino timer. DONE, see [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]
Prompt and 4 picks: [[2026-12-02 Car Crashes Car Health Menu Lock Purchase Feedback Tabs Crate Cards Police Casino Timer]].
Picks: objects topple and come back; bullets + hard crashes hurt cars, 30 s respawn; big celebration on buying; every full menu locks you (driving excluded).
- [x] 1. Car crashes: people thrown and hurt by speed; trees, bushes, road objects topple and return (OBT's Crash).
- [x] 2. Car health: gunfire and hard crashes, HUD bar, smoke when low, explosion kills the riders, 30 s respawn cooldown.
- [x] 3. Menus put the weapon away and stop walking (driving excluded).
- [x] 4. Car and upgrade purchases celebrate (camera swoop, flash, confetti, banner, fanfare; part flash, stat sparks).
- [x] 5. Tabs joined to the frame: hover fades the colour, a click switches it with no bounce, the icon bounces.
- [x] 6. Gap at the bottom of the inner frames.
- [x] 7. Gamepass cards in the cash cards' format.
- [x] 8. WEAPON CRATES ribbon.
- [x] 9. Crate cards: chest icon on the top left corner, roll buttons on the left, no ten-roll note, a rolling card preview along the bottom (both crates).
- [x] 10. Getaway counting while still inside SlowFoods.
- [x] 11. Police at the casino and news station target wanted players.
- [x] 12. ACCESS CODE title lower and bigger.
- [x] 13. Cash burst uses the new cash icon.
- [x] 14. Overhead text stays a fixed size like its background.
- [x] 15. No dark lines inside the radar fill.
- [x] 16. "Upgrade to Lv.N" clear of the button (no overlaps anywhere).
- [x] 17. Casino timer stalling from the hacking computer.
- [x] 18. Verify, mirrors, save, camera home, vault, commit.
- [x] 19. Follow-ups: pass cards centred, scrolled and framed like the cash cards; the crate buttons' inner frame; much bigger rarity letters and stat icons; the stats hexagon centred between the stats (the diamond too).

## NEWEST request (2026-12-01, late night): notification layer, card gaps, ammo card, 3D card edges, car drag, gun swap camera, map space, stats margin, skins clip, baton colour, inner frames, heist card, crate textures, cash logos, NPC dialog left, cinematic bars. DONE, see [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]
Prompt and 3 picks: [[2026-12-01 Notification Layer Card Gaps Gun Swap Baton Skins Inner Frames Heist Card Cinematic Bars]].
Picks: NPC bubble on the NPC's left (replies stay right); crates in Roblox materials; bag upgrade dialog rebuilt with COMING SOON.
- [x] 1. Notifications in front of every GUI.
- [x] 2. STORE cards: gap under COMING SOON; inner frame in the STORE.
- [x] 3. Ammo card: bullet centred vertically; the gun's picture behind the frame (clipped inside).
- [x] 4. 3D crate cards: no sharp slab corners behind the rounded art.
- [x] 5. Garage car drag: no delay.
- [x] 6. Gun to gun swap: the camera stays put.
- [x] 7. Map PEOPLE: no open space (inner frames fill the column).
- [x] 8. Weapon stats: badges clear of the frame's top and bottom.
- [x] 9. Skins palette cut cleanly by its inner frame.
- [x] 10. Skin colour on the baton (and every textured weapon: bat, snub revolver).
- [x] 11. Heist card: divider, + centred, bag upgrade dialog rebuilt (COMING SOON).
- [x] 12. Crate models in Roblox materials.
- [x] 13. Cash icon on every cash amount.
- [x] 14. Inner frames across the GUIs.
- [x] 15. NPC talk: bubble on the NPC's left, no YOUR REPLY, every other GUI hidden, cinematic bars.
- [x] 16. Cinematic bars during the crate roll.
- [x] 17. Verify PC and phone, mirrors, save, camera home, vault, commit.
- [x] 18. (added) Map icons flickering: the minimap edge badge was remade on every route redraw.
- [x] 19. (added) Weapon info: description under the name, stats frame as tall as the preview.
- [x] 20. (added) Crate odds as a diamond radar (picked "Diamond radar + badges"), blue ten-roll badge.
- [x] 21. (added) The lone garage CARS tab removed.
- [x] 22. (added) Tabs joined to their inner frame; 14 px text floor; no logo over any text (overlap probe).

## NEWEST request (2026-12-01, night): previews, close X, overlaps, ammo bullet, crosshair, car right click, wiring, lockpick, carry GUI, notification logos, pattern memory, NPC talk, word hints, puzzle titles, robbery overheads, red errors. DONE, see [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]
Prompt and 4 picks: [[2026-12-01 Preview Drag Close Padding Ammo Icon Crosshair Wiring Lockpick NPC Dialogue Puzzles Errors]]. Icon prompts go in the chat reply.
- [x] 1. Drag to rotate the weapon preview and the garage car.
- [x] 2. Close X: smaller X with room inside its circle (kit art).
- [x] 3. Weapon cards no longer run over the loadout slots.
- [x] 4. Ammo card: a big, clear bullet on the left.
- [x] 5. Crosshair vanishing after long play: find and fix.
- [x] 6. Right click while placing a car no longer ends placement.
- [x] 7. Wire splice bug (the dragged wire drawn tiny and far off).
- [x] 8. Lockpick: bigger padlock, same dial size; meter fill matches its tube.
- [x] 9. Carry GUI (yellow) shows its text.
- [x] 10. Notification logos bigger.
- [x] 11. Pattern memory: 1.2 s before the pattern; 3 tries, a miss replays slower.
- [x] 12. NPC talk: camera slides behind you looking at the NPC; the NPC's head looks at you when you are in front; no talking from behind.
- [x] 13. NPC talk GUI: chat thread (NPC bubble beside the head, fixed size; your replies as bubbles on the right of the screen), free cursor.
- [x] 14. Word scramble: clue line + HINT (2 letters); every puzzle's title and logo laid out cleanly.
- [x] 15. Robbery overheads: shrink with distance to a fixed small size, visible map-wide, name hidden when small.
- [x] 16. Errors (not enough cash and the like): red notifications from the bottom right.
- [x] 17. Verify PC and phone, mirrors, save, camera home, vault, commit; icon prompts in chat.

## NEWEST request (2026-12-01, evening): skins frame, hex stats, crate hover, card faces, avatar frame, holster gap, head tilt, car prompts. DONE, see [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]
Prompt and picks: [[2026-12-01 Skins Frame Hex Stats Crate Hover Card Back Avatar Holster Tilt Car Prompt]]. New rule: [[Common Sense Completeness]].
- [x] 1. Skins card: the inner well fits the tiles.
- [x] 2. Weapon stats as a hexagon radar (6 real stats: damage, fire rate, magazine, range, reload speed, accuracy) with hexagon badges (built in Studio straight from the reference; no Claude Design board this time).
- [x] 3. Crate select green button no longer shrinks on hover.
- [x] 4. Crate stage cards: no weapon face visible before the flip.
- [x] 5. Avatar: head and shoulders in a gold hexagon frame.
- [x] 6. Back weapon sits on the back (no gap).
- [x] 7. Head tilts right while aiming (everyone sees it).
- [x] 8. Cars: DRIVE prompt (owner), RIDE prompts on new passenger seats; exits; phones.
- [x] 9. Verify, mirrors, save, camera home, vault, commit.
- [x] 10. (added mid-batch) Thicker outlines on every frame, pill, button and bar; the glow behind the weapon.
- [x] 11. (added mid-batch) Buttons inside frames and the map with the HUD buttons' outline, on every GUI (Kit rim weight).
- [x] 12. (added mid-batch) Edit sizes follow the test play (Play's scales in the Edit GUIs).
- [x] 13. (added mid-batch) A txt with the prompts for the missing icons (`Art/GUIKit/Icon Prompts 2026-12-01b.txt`).

## NEWEST request (2026-12-01, after the icons): gacha, crate, death banner, weapon HUD, OBT motions, weapon page, player card, every GUI synced, phones, STORE. DONE, see [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]
Prompt and 7 picks: [[2026-12-01 Gacha Crate Death Banner Weapon HUD OBT Motions GUI Sync]]. New standing rules: phones and tablets never crowded ([[Phones First and Keep Optimised]]); every batch ends with the Edit camera on the spawn plots.

Plan (tick as done):
- [x] 1. Gacha: reward screen stuck on a blank frame with an icon. Cause: the panel showed first and the Select to Reveal swap ran inside its fade-in, so the panel read the half-faded page as its rest. Fix: reveal page switched while hidden, then the panel pops (CrateController); `Transitions.makeTracker` keeps a mid-swap page's own reading. Seen in Play (stage 7.7 s, then the full card).
- [x] 2. Crates on the roll stage: Standard (wooden, gold corners, padlock) and Premium (ornate navy and gold, glowing lock); Creator Store first, Blender if nothing fits.
- [x] 3. Death screen: the old art had YOU DIED baked in; KitMap ribbonTitle("YOU DIED") (Play read-back).
- [x] 4. Weapon HUD: PC bottom left above the minimap, slides in on equip and out on dequip; phones and tablets: a small ammo count by the fire button.
- [x] 5. OBT motions: slot 1 on the back (reach draw, slide back), other slots from the right hip, aim glide; OBT's sounds; group clip ids.
- [x] 6. Weapon info page reworked from online references.
- [x] 7. Player card rebuilt in the kit with an X.
- [x] 8. A to Z GUI audit in Claude Design: kit look, X on every panel, no old pieces, Edit = Play, same pop/fade/blur, fits phone (844 x 390) and tablet.
- [x] 9. Phones and tablets: HUD column folds into one MENU button; a small round minimap (tap for the map).
- [x] 10. (added mid-batch) One STORE: the cash shop and gamepass shop as one panel, one STORE column button, a STORE ribbon with CASH and GAMEPASSES tabs and the balance; pages slide and fade into each other.
- [x] 11. Verify, mirrors, save, vault, commit; camera to the spawn plots.

## NEWEST request (2026-12-01): the GUI icons in, interactive. DONE, see [[2026-12-01 GUI Icons Placed and Interactive]]
Prompt and picks: [[2026-12-01 GUI Icons In and Interactive]]. Garage icon: prompt sent, waits for the developer. Plan (done): map the 53 icons to their slots (the "Used in" column of [[GUI Revamp Icon Prompts]]), trim and upload, `UI.Icons` (name to id) + `UI.IconFx` (hover pop, press squash, a themed flourish per icon; status icons react to their value), place them, HUD column hover labels; verify in Play; vault, commit.

## NEWEST request (2026-12-01 night, developer asleep): the big batch. DONE, see [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]
Prompt and 8 picker answers: [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]. The developer is asleep: no more questions, decide and write each call down as a ruling. Never publish; save to the local file `Crimelife city.rbxl`.

Plan (tick as done, note the batch note each part lands in):
- [x] 0. Baseline (Play, 2026-12-01 night, spawn plot): server workspace 145,131 instances, 107,010 parts (11,563 MeshParts, 5,760 unions), 78,135 cast shadows (36,845 of them small, size magnitude < 4), 29,784 CanTouch, 1,224 lights (2 with shadows), 6,200 decals/textures, 75 emitters, 59 humanoids, 62 billboards, 72 SurfaceGuis; streaming on, min 128 / target 512; Studio process memory 12.3 GB (OBT is open too). Client: 32,937 instances streamed in, 10,900 parts, 136 enabled lights (134 SpotLights range 20), 452 batches, 16 FPS unfocused, PlayerGui 5,524 instances. Server profile (5 s): heist `ZoneService.Update` -> `Zone.GetOccupants` -> `GetPartsInPart` leads, then `LocationServer.Tick`, Casino/Heist servers; client Lua is tiny (GuideArrow, Footsteps, Movement). Lighting: Bloom on, `MenuBlur` enabled at size 0 (a blur pass for nothing), two Sky objects.
- [x] A1. Ammo readout: fixed 236 x 92 card, name centred on top, count and magazine on one baseline (list layout bottom-aligned, magazine padded 10 up), the weapon's diagonal icon faint behind (`WeaponArt`, transparency 0.8); melee: the name alone in a 64-tall card. Template `Blaster.Scripts.GuiController.BlasterGui` + Edit copy `StarterGui.BlasterGui`. Not yet seen in Play.
- [x] A2. 61 diagonal icons (`Art/WeaponIconsDiagonal`, rotated 38 degrees, square 512, uploaded) in `UI.WeaponIconsDiagonal`; every Tool's `TextureId` (hotbar, inventory, shop via `iconId`), crate cards and the ammo card use them. Not yet seen in Play.
- [x] A3. The map already panned; the route was drawn once and never trimmed. Now `CityMapController`: the route starts at you every frame (head segment), the part behind you is gone (`next` point), and leaving it by 45 studs asks for a new route (every 3 s at most). Not yet seen in Play.
- [x] A4. `UI.Panels` owns the HUD's away state: every top-level piece of 12 HUD ScreenGuis slides past its nearest edge and fades together (out 0.24 Quad In, back 0.34 Quint Out), Interactable off while away; removed the five old hides (HudButtonEffects slide, Enabled toggles, minimap fade, tracker and stars cut, admin button). `Transitions.refresh` and `Transitions.swap(from, to, dir)` (page drift and fade); admin tabs use it. Crate and weapon pages: with D2 and C. Not yet seen in Play.
- [x] B. Cause: the old padlock's shackle ran past its sheet cell, so slicing cut it flat. New `tools/guikit/puzzles.py` exports full canvases (edge alpha checked 0): LockDial2, ZoneArc60/45/32/22, PickHand, DialHub (one 240 box), Shackle, PadlockBody2, GlassTube, ScreenPlain, WireEnd, Socket (uploaded, in `UI.Kit`). Lockpick rebuilt as stacked layers (Track no longer clips), the pick turns about the dial centre, zone arcs centred at 12, shackle springs up on solve, glass tube progress, title and hint. Wire splice: drawn plugs (tinted), ported sockets with names, picked plug slides out. Hints shortened (no cut). Safe keypad, hack code, scramble: titles and button words restored (the old art had them baked in); small screens use ScreenPlain (no stray dot). Seen in Edit; not played.
- [x] C. Weapon info page: hero stage with the rarity glow, diagonal swaying model, dark chips, stat plates (on the GuiTemplates copy). Web references searched (no Pinterest results); no Claude Design board this time (the Artifacts server failed to connect).
- [x] D1. Admin CRATES tab, tested (forced Legendary).
- [x] D2. `Gacha.CrateStage`, seen mid-spin and at a Legendary flip.
- [x] D3. Crate cards tilt and lift (not seen in Play).
- [x] E. Cars, garage, placement, driving: tested buy, paint, ghost, spawn, drive, park. [[Vehicles and Garage]]
- [x] F. Shadows 78,135 to 50,755, CanTouch 29,784 to 11,865, tiny colliders 38,439 to 24,008; menu blur off between menus. FPS on a device not measured.

## NEWEST request (2026-12-01, during the gadget batch): gun icons in, gacha as rolling cards. DONE, see [[2026-12-01 Weapon Icons and Gacha Card Ring]]
Developer: "Here's the icons: '/Users/luqpic/Downloads/Crimelife Guns Icons/Transparent'. For the gacha, I want it like rolling cards that goes in circles, rolling clockwise, then flip the card kinda style. Use particles and VFX by first creating them and implementing them." Picks: 3D ring with the front card biggest; x10 is one spin then ten flips; rarity-scaled VFX; icons everywhere a weapon shows. Done: icons in (61), the card ring, `UI.UiParticles`, drawn card backs, white text on coloured buttons. Saved to the local file, not published.

## Earlier request (2026-12-01): broken GUIs, notifications, crate slot, puzzle gadgets. DONE, see [[2026-12-01 Heist Card Prompts Notifications Crate Slot Puzzle Gadgets]]

## NEWEST request (2026-11-30, night): full GUI revamp in the reference style. DONE (parts 1 and 2), icons wait for Google Flow
Prompt and 4 picker answers: [[2026-11-30 Full GUI Revamp]] (original art in that style, dark navy and gold, Fredoka One, images uploaded to the developer's account, icons stay placeholders until the developer sends Google Flow icons from Claude's prompts). Workflow: inventory every GUI, Claude Design board (components + each screen), render the component images as PNG, upload, rebuild each GUI from images, verify no cut / overlap / sudden cut, icon prompts list for the developer.

### Progress
- 2026-11-30 night: the Mac went offline (DNS: `getaddrinfo ENOTFOUND`, Studio `HttpError: DnsResolve`), so Claude Design and Roblox uploads wait. Offline work: inventory, the component kit drawn as SVG and rendered to PNG locally (Chrome Dev headless, `/Applications/Google Chrome Dev.app`; Pillow in the scratchpad venv), icon prompt list.
- **Inventory (Play, 2026-11-30):**
  - HUD: `Custom Inventory` (column of 7 buttons incl. ADMIN and CRATES, cash, hotbar), `LevelingGui` (Lv bar, level-up popup), `StaminaGui`, `WantedHud` (5 stars), `QuestTracker` (quest rows, FIRST SCORE card), `MinimapGui`, `NotificationGui` (cards from `GuiTemplates.Notification`), `HeistHUD` (timer, getaway, duffel per heist, toast, drop button; UITheme Figma slices), `BlasterGui` / `ReticleGui` / `BlasterTouchGui` (ammo, reticle, touch buttons), `CombatHint`, `StealthVignette` (eye bar), `DamageDirectionIndicator`, `PromptUiGui` (custom prompt billboards).
  - Panels and modals: `WeaponaryShopGui`, `SkinsCardGui`, `CrateGui`, `CashShopGui`, `GamepassShopGui`, `QuestLogGui`, `PlayerCardGui`, `AdminPanelGui`, `CityMapGui`, `DeathScreenGui`, `QuestResponsesGui` (dialogue billboard), `DuffelUpgradeGui`, `HeistModals` (safe keypad), `LockpickGui`, `HackCodeGui`, `WordScrambleGui`, `HeistPuzzleGui` (3 puzzles), `CasinoJackpot`, `CasinoFade`.
  - Overheads (world): robbery `StatusBillboard` x5 (badge + ring), quest-giver `gui` x7 (name - LV tag), `EnemyGUI` (enemy name + bar, template in GuiTemplates), `UploadBillboard` x3 (casino), `SupplyCountdownGui`, C4 `CountdownGui`, player name plates (`PlayerNameplates`), prompts (`PromptUiController`).
- **DONE offline:** the component kit, 43 PNG slices rendered at 4x (`CrimeLifeRoblox/Art/GUIKit/*.png`, `kit.json` = size and 9-slice centre per slice at 4x: use `SliceScale` 0.25; generator `CrimeLifeRoblox/tools/guikit/kit.py` + `crop.py`, render with Chrome Dev headless at scale 4, window 1100 x 540). Slices: Panel, Card, Well, ButtonGold/Lime/Red/Navy/Grey (chamfered), PillGold/Lime/Red/Navy, SquareNavy/Gold, Slot, SlotSelected, RoundRed/Lime/Navy, Close, TabOn/Off, BarTrack, FillGold/Lime/Red/Cyan/White, ShieldBadge, Tag (tint per rarity), Plate, RingOpen/Active/Sealed, StarOn/Off, Tooltip, ToggleOn/Off, Knob, Ribbon, Divider, HudCard. Icon prompts for the developer: [[GUI Revamp Icon Prompts]] (51 subjects, one style line).
- 2026-11-30 night (online again): Claude Design canvas "CrimeLife GUI Kit" https://claude.ai/artifact/PGZ628PL6cwHWwYcTHUNmS, boards Main (kit), HUD, Panel (weapons pattern), Crates published; Modals and Overheads next. Kit images are artifact assets (blob ids in the scratchpad `guikit/blobs.json`, CSS in `guikit/kit.css`).
- 2026-11-30 night, developer mid-batch: centre every text both ways and pad every text inside its frame and HUD element (see [[Developer Statements]] GUI). Boards reworked to match; `UI.Kit` labels must default to centre X/Y + `UIPadding`.
- 2026-11-30 night, part 1 DONE ([[2026-11-30 GUI Kit Revamp Part 1]]): kit uploaded (46 images), `UI.Kit` / `UI.KitMap` / `KitSkinner` skin 31 GUIs, Edit pass run, HUD + weapons + crates verified in Play. **NEXT:** overheads (world BillboardGuis), HUD re-layout to the board (shield level badge, stars), verify the other panels in Play, phones.
- 2026-11-30 night, part 2 DONE ([[2026-11-30 GUI Kit Revamp Part 2 Map Corners Weapon Sideshots]]): overheads, level badge, stars, admin, city map states. **Queued request DONE too:** map corners clipped round, 61 weapon side shots in `Art/WeaponSideshots/`, [[Weapon Icon Prompt]]. **NEXT:** the developer's Google Flow icons (HUD set + weapons) to key, upload and swap in; phones and gamepad check.
- (done) **QUEUED after the revamp** (developer, mid-batch): [[2026-11-30 Map Corners Gun Sideshots Icon Prompt]]: minimap's pointed corners poke over the map; side shots of every gun; one universal Google Flow prompt for cartoon low poly weapon icons.
- (older) **NEXT when online:** (a) publish the Claude Design canvas "CrimeLife GUI Kit" (the kit + HUD, each panel, overheads) for the screens; (b) upload the 43 slices to the developer's account (`upload_image`), record the ids in a `ReplicatedStorage.UI.KitAssets` module; (c) `UI.Kit` helpers (skin a frame with a 9-slice image, Fredoka One text with a dark stroke) and rebuild GUI by GUI, HUD first; (d) measure each (no cut, no overlap) and screenshot; (e) swap icons when the developer sends them.
- Plan: (1) kit of 9-slice images: panel, inset card, header ribbon, buttons (gold primary, lime confirm, red danger, navy secondary; angled ends, glossy top, dark outline, bottom lip), round close, square icon button, tabs, bar track + fills, shield level badge, currency pill, rarity tags, toggle, slider, tooltip, notification card, hotbar slot, star, badge ring, name plate; (2) Claude Design board "CrimeLife GUI Kit" + one board per screen when online; (3) upload kit to the developer's account; (4) a shared `UI.Kit` module that skins a frame from the kit (ImageLabel 9-slice behind, Fredoka One text with a dark stroke) and each GUI rebuilt on it; (5) icon prompts for Google Flow.

## Earlier request (2026-11-30, night): arrow, crates button, crouch, guards and cops, transitions, Edit layout, admin, melee gangs, new puzzles. DONE, see [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]] (batch note)
Prompt and all 10 picker answers: [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]. Local file, Claude saves, never publishes.

### Progress
- Prompt and answers saved. Design canvas "Heist Puzzles" https://claude.ai/artifact/178Qpkjek2JjXKxyx6tkcQ (wire, memory, fingerprint, crates button + transition).
- Built and verified in Play: crouch (solid-only headroom, stand when clear), cops 15 to 40 studs, baton guards chase in the building, melee gangs 60 past their circle, OBT arrow (GuideArrow, lime), crates button (box icon image 93508506483480; ADMIN one slot up), pop-and-fade (UI.Transitions opts.pop, HUD slide in HudButtonEffects; fixed: rest re-read only at rest, running tweens cancelled, hidden trees rest at their own look), 3 puzzles (HeistPuzzles + PuzzlePrompt + HeistPuzzleGui; Bank terminals, vault door fingerprint, casino computers 2 and 3), admin layout pass (760 x 520, Casino card, aligned edges; build file updated), map templates hidden, minimap Edit place.
- Edit copies built and swept; suites city 421 / 421, heist 783 / 0; saved to the local file; mirrors, vault and commit done.



## Earlier request (2026-11-30, late evening): Phase 1, the first minute. DONE, see [[2026-11-30 Phase 1 First Minute]] (batch note)
Prompt: [[2026-11-30 Phase 1 First Minute]]. Scope: [[CrimeLife Game Plan]] Phase 1 (1.1 map + minimap with robbery state and a route line, 1.2 guided first robbery, 1.3 wire existing street ATMs/registers). Workflow: survey first, all questions in pickers, Claude Design boards before Studio, World > Store > Blender, Statement check.

### Progress
- Prompt saved; survey done; **all 12 answers in** [[2026-11-30 Phase 1 First Minute]] (full map + minimap drawn from the roads; robberies + state, friends, quest givers + supplier; map line + world trail; spawn on your own plot, plots given 3, 1, 2, 4, 5, 6, respawn there; plots safe only with 0 stars; guided SlowFoods run, auto steps + route, reward one free Standard crate roll; 5 street ATMs wired off the map; Claude saves the local file after each part).
- Developer mid-batch: map/minimap pins use the overhead badges' logos (🏦 🍔 ⛽ 📰 🎰 in the state ring sprite); friends use their profile picture. Quest givers / supplier have name plates only: their pins use the name plate text (Claude's ruling).
- Claude Design canvas DONE: https://claude.ai/artifact/CJr5CqvMLZy1QWQmybDXap (Main full map from the real road/building data, HUD minimap + guide card + ground trail, Phone 844x390, Reward). Pins: overhead badge logos; friends: profile picture; quest/supplier: name tags. Minimap doubles as the map button (no new HUD button). Next: Studio.
- Build order: Claude Design boards -> plots, spawn, safe zone -> robbery state feed + map data + full map + minimap -> route (server path, map line, world trail) -> guided run + free roll + onboarding funnel -> street ATMs -> tests, Play, suites, save, mirrors, vault, commit.

## Earlier request (2026-11-30, evening): genre study and the training workflow. DONE AND APPROVED (developer: "Approved", 2026-11-30), see [[2026-11-30 Genre Study and Training Workflow]]
Verbatim and picker answers: [[2026-11-30 Genre Study and Training Workflow]]. **No Studio changes.** Ends with a read-back the developer approves before any feature work.

### Parts and order
1. Research: Criminal Tycoon (roblox.com/games/14218711698), Jailbreak, Mad City, Emergency Hamburg, street PvP (Da Hood, Criminality, BlockSpin). Sources: wikis, articles, trackers, YouTube via `watch-youtube` (named for this study). All four depths: core loop and roles; map, vehicles, travel; economy and progression; social and retention.
2. Vault: one note per game, a comparison, a gap list against CrimeLife, the plan (objectives: first minute, core loop, return reasons, friends; NPC police only; the base planned after the city loop).
3. Developer Statements note: everything the developer has said before, quoted and grouped, so they never repeat it.
4. New workflow: World > Creator Store > Blender; Claude Design for screens and prop concept boards; working copy = whichever copy is up to date.
5. Comparison page (private artifact). 6. Read-back for approval. 7. Batch note, Batch Log, one commit.

### Progress
- Prompt and answers saved.
- Research DONE (raw transcripts in the session scratchpad `yt/`, not kept): Criminal Tycoon (27 Interactive, DevForum log t/3035671, videos -4vwe2SJchE, rNOohs9n51c), Jailbreak (videos eCjkfpARknM, wpmi-l7VZlM; Rolimons; 2026 seasons paused after S33), Mad City Ch2 (video ETa66_9SLgE; 147 playing), Emergency Hamburg (DevForum beginner's guide t/4812499; 85K peak 2026-03-29), Da Hood (CLqEw-kWKLk), Criminality (phYfzKwOaW0), BlockSpin (j1XWaZs3Bfk). Fandom wikis return 402; use DevForum, Rolimons, transcripts. Next: gap list against CrimeLife systems, Developer Statements, notes.
- DONE: [[Genre Study 2026-11]] + 5 game notes, [[CrimeLife Gap List]], [[CrimeLife Game Plan]], [[Developer Statements]], [[Design and Asset Workflow]], Batch Workflow / rules / MOCs / decisions / open items / prompt index updated, comparison page https://claude.ai/artifact/36Z9Fv6r4tokKLTMD6PHAz, batch note. **Approved by the developer ("Approved", 2026-11-30).** Next: the first feature batch from [[CrimeLife Game Plan]] (Phase 1, the first minute), pickers first, when the developer says go.

## Earlier request (2026-11-30): casino redo (reuse the world), gacha UI, all new weapons replaced, smooth guards. ALL FOUR PARTS DONE, see [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]
Verbatim and picker answers: [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]. Local file `Crimelife city.rbxl` (Studio id `05dda6b3-...`), Claude saves, never publishes. **New standing rule: reuse the world, add nothing unasked** ([[Building Rules]]).

### Parts and order
1. **Casino redo:** remove CasinoLoot (2 ATMs, 2 registers, counter, 9 chip stacks), CasinoObby (23 pads), CasinoAlarmLights (7 beacons), every Highlight / glow marker; computers back to their original floor spots (originals in `ServerStorage.CityQuarantine.Duplicates.CasinoMain`); wire the existing 5 ATMs; billboard labels world-sized (60 studs, not through walls); badge icon 🎰. Lift, cameras, door lamps, underground hazards remade from Creator Store models or Blender (reference images).
2. **Guards:** smooth walking with walk/run clips; short beats when idle (Bank style).
3. **Weapons:** all 26 of 2026-11-28/29 replaced by stylised low-poly Creator Store models (like RabiMaster9's), same names/tabs/prices/rarities, new PNGs.
4. **Gacha UI:** Claude Design mock-up first; upgraded case strip (blur, rarity burst, flip and zoom, ten-roll one by one, skip), no overlapping frames; blur behind every menu in the game.

### Progress
- Rule noted in [[Building Rules]] and memory. Backup before the redo: `Roblox Games/Crimelife city BACKUP pre-casino-redo 2026-11-30.rbxl`.
- **Part 1 casino DONE and saved (Play-verified):**
  - Removed: CasinoLoot (2 ATMs, 2 registers, counter, 9 chips), CasinoObby (23 pads), CasinoAlarmLights (7 beacons), 21 glow objects, 3 computer desks; 51 slot parts recoloured to the original; the computers back on their original spots (verified 0 parts off); the balcony ghost walls back to the original collision.
  - Wired: the casino's own 6 ATMs (`CasinoATM`, Bank ATM's highlight/emitter/sound copied, highlight off in Edit); standard highlights back on slots, computers, gold piles, Jewel (the shared components require one).
  - Labels world-sized (4 x 1 studs, 60 studs, not through walls); badge 🎰.
  - Creator Store: cameras 15289577049 (head model turns about `Spin`; prompt on the wall plate `HackBox`, `HackReach` 14), elevator doors 12332039513 (upstairs in the 3.5-stud recess on the back wall; underground on the left wall's clear stretch, the diamonds untouched), alarm lights 108259453712638 x3 above the door (geometry only: the model carried a hidden Script, LocalScript, RemoteFunction and ScreenGui), laser emitters 73295810497789 x4 (plates on the corridor walls). Tiles/platform restyled to the catwalk's Bright violet Fabric, 0.25 thick, tops flush. All checked with GetPartsInPart: no overlaps. Sources kept in `ServerStorage.CasinoSources`.
  - Code: CasinoServer (no registers/chips/beacons; ATMCount 6; templights = the casino's own lights; lamps as models; sounds on LiftPromptPart), Config, CasinoCamera (head model, recursive HackBox, HackReach), CasinoClient (PivotTo the head). Cube3D "stylised" store models are ProceduralModels that fail to generate (sandboxed) -> use static models.
  - `StarterGui.ShowDevelopmentGui` is false for captures: **set it back to true before the final save.**
- **Part 2 guards DONE and saved (Play-verified).** Beats already existed (GuardPost `_patrol`, 8 studs at 6). Causes found: the walk clip played at rate 1 at 6 studs/s (Animate2 plays it at speed / 14.5) so feet slid; `_face` snapped the guard with PivotTo 10 Hz against AutoRotate. Fixes: `EnemyAI._updateLocomotionAnimation` scales walk (speed / 14.5, 0.35..1.6) and run (1.3) like Animate2 (enemies too); GuardPost turns through a Facing AlignOrientation (Responsiveness 30, AutoRotate off; released with no target, while moving, on death). Measured: walk 6.1 studs/s at clip 0.40; gun guard tracking a robber teleporting 36 deg every 0.6 s: 3 of 355 frames over 15 deg.
- **Part 3 weapons DONE and saved.** Note: the 2026-11-28/29 batches added 20 guns + 3 melee (23, not 26 as the picker said). No free Creator Store set in the Silenced Pistol's chunky painted style covers rifles/shotguns (RabiMaster9 has pistols + knife only); cube3D "stylised" models are ProceduralModels that fail here. Used one consistent flat low-poly set: "Low Polygon Gun Pack" 131804714236369 (TastyTony) for 18 guns (PBX-45, Gyrojet, Geist 17 Tactical, PP7, AceShot .45, 50AE, XRK M-10, M4A1, FAL, SL7, U-100 MK II, MP-5, UMP-45 LW, Kalash-200, SCAR L, M1014, DBShotgun, 1887; muzzles -X, turned when staged), revolvers 12859517858 (Magnum, Metal -> SmoothPlastic + steel grey) and 8522513057 (Snub, low-poly .44), melee 5610047334 axe (Metal/Wood -> SmoothPlastic), 133686678022625 bat, 419208985 machete (Metal -> SmoothPlastic, levelled -11 deg; spec roll removed). Rejected: MegaEquip revolvers and 9765999683 axe (hundreds of wedge parts), the photo-textured snub 17349787726 and grunge axe 77306195709797. Old sources in `WeaponSources.Replaced20261129`. Specs (descriptions adjusted) in BuildNewPistolsShotguns / BuildMeleeFromCrowbar. PNGs: `Documents/Roblox/Loadout Shots 2026-11-30/` (23, drift 0; matte now blanks a 30 px border). Play: all 23 equip with 0 errors, muzzles 0.93 to 1.00 along the look.
- **Part 4 crate screen DONE and saved (Play-verified):** Claude Design canvas "Weapon Crate Roll" (https://claude.ai/artifact/3pZiEAUMj2NJrGTBKmxwGT, 4 boards); `CrateGui` rebuilt as four pages in one panel (select, rolling strip with skip, rarity burst + flip reveal, ten cards flipping one by one), `UI.Panels` + `MenuFovBlur`; `GachaService.publish` sets the pity counters. Every other menu already blurred. City 407 / 407, heist 783 / 0. `ShowDevelopmentGui` back on. Saved to the local file, not published.

## Earlier request (2026-11-29): polish the casino robbery + 10 more guns. BOTH PARTS DONE, see [[2026-11-29 Casino Polish and Ten More Guns]]
Verbatim: [[2026-11-29 Casino Polish and Ten More Guns]]. No questions (developer asleep): Claude decides, records rulings. Same window and save rule as 2026-11-28 (local file, Claude saves, never publishes). Guns: same pipeline (BuildNewPistolsShotguns rows, gacha bands, PNG side shots, no icons).

### Progress
- Guns: 10 built, 2 rebuilt upright, 10 PNGs in `Documents/Roblox/Loadout Shots 2026-11-29/`. Done.
- Casino polish: guards on the floor, toast, HACK billboards, button display, alarm hosts, beacons, red underground, sounds. Done; Play-verified; suites 407 / 407 and 783 / 0; saved to the file.

## Earlier request (2026-11-28): new guns + the casino heist. BOTH PARTS DONE, see [[2026-11-28 New Guns and Casino Heist]]
Verbatim: [[2026-11-28 New Guns and Casino Heist]]. Window: the developer picked **the LOCAL file `Crimelife city.rbxl`** (Studio id `05dda6b3-...`, PlaceId 0, it carries the 11-21 work); Claude saves the file after each part, never publishes. The copy `Crimelife city copy.rbxl` (id `c56585cd-...`) is the read-only source of `UnderGroundCasino`.

### Parts
1. **10 new low-poly guns** from the Creator Store through the gun pipeline ([[Add a Gun]]), filling the existing tabs (SMGs/LMGs under AutoRifle), **plus a few melee**; gacha Rarity attributes; side-profile **transparent PNGs only** (muzzle right, 2048 px) for the developer's loadout photo; no in-game icon upload.
2. **Casino heist** on `Workspace.Map.Robbery.CasinoMain` with the underground from the copy.

### Answers (pickers, 2026-11-28)
- **Studio:** local file, Claude saves it (the cloud place was not opened).
- **Guns:** 10; "Fill existing tabs" + "Melee too"; shots "PNG only".
- **Door:** "Hack 3 computers": each hack lights a lamp on the door panel; all 3 lit, the button opens the door.
- **Hack:** "Puzzle, then defend": a short puzzle starts a 30 s upload that pauses with no robber within 12 studs (like the broadcast desk).
- **Way down:** "Elevator behind door": a lift to an underground sealed far below the city (like the Bank vault, no sky).
- **Reward:** "About 2x Bank": duffel cap 25,000, a heavy Jewel carry ~15,000, slot jackpots; ~50k a full run.
- **Machines:** "Both kinds": most marked machines Crack Open (hold, cash to bag); 2 to 3 golden machines Rig Jackpot (reel-stop minigame; a miss sounds the alarm).
- **Hazards below:** laser grids, collapsing tiles, moving platforms (no fuse box). The pit kills.
- **Guards:** "Heavy": ~10 upstairs (Security batons on the obby, armed on balconies), hostile once the robbery starts or to wanted players; 4 below plus police waves after the door opens.
- **PvP access:** "Anyone, door stays open".
- **Upstairs obby:** computers on obby tops (a fall upstairs costs time only); chip stacks on routes; security cameras (crouch hides; spotted = guards alerted, +heat; hack a camera to blind it 30 s). No lockdown shutters.
- **Pit loot:** "Drops at the pit edge": the bag on the last solid ground for 2 minutes, for anyone; a Jewel carry goes back to its plinth.
- **Heat/time:** "Bank-like, longer": alarm 4 stars, police kills to 5; session 12 min, cooldown 40 min.

### Progress
- **Part 1 DONE (saved to the local file 15:15).** 10 guns + 3 melee built: Silenced Pistol, Smart Pistol (Burst), Machine Pistol, MAC-10, AR Carbine, Battle Rifle, DMR, M249, Pump Action, Double Barrel; Fire Axe, Baseball Bat, Machete. Guns through `BuildNewPistolsShotguns.luau` (rows added, donors Glock 17 / AK47 / Mossberg 590), melee through the new `BuildMeleeFromCrowbar.luau` (hand measured in Play: Tool (0, 0.13, 0.98), viewmodel (-0.29, -0.04, 0)). Staged sources in `ServerStorage.WeaponSources.NewGuns`. Profiles added to `WeaponViewmodelMotion` in Studio (the disk mirror is far behind Studio; refresh at batch end). Stray parts removed (MAC-10 Mesh6 line, Pump Action sight wire, machete floating wedges; machete re-staged 15 degrees straight and rolled 90). City 407 / 407. Catalog has all 13; 0 client and server errors equipping each. PNGs: `Documents/Roblox/Loadout Shots 2026-11-28/` (13 transparent 2048-wide, difference matte from white and black backdrops, previews in `previews/`). Sources: RabiMaster9 110602808776017, ouraneox MAC10 6169371009, Leadership_Day 12914191488, ComradeMaz M249 4985579146, ThatNotTooDumbGuy 15339653213, gorebuster bat+machete 506014597.
- **Part 2 DONE (saved to the local file).** The casino heist end to end in Play; city 407 / 407, heist 781 / 0. Waiting on the developer: a look and a play (captures stopped working mid-session), icons, two-player run, local file vs cloud place ([[Open Items]], casino block).

## Earlier request (2026-11-21, after the serious faces batch): ALL TEN PARTS DONE, see [[2026-11-21 Vault Police Realistic Heat Quest HUD Patrols Sneak Camera Cleanup Underground]]
Nothing in progress. Only the gacha Robux products of an earlier request still wait (the developer must approve `open_cloud_invoke`).
Verbatim: [[2026-11-21 Vault Police Realistic Heat Quest HUD Wall Patrols Sneak Camera Cleanup Underworld]]. Parts:
1. **More police in the Bank vault** (the gold room, Image 3).
2. **Realistic heat:** stores (Gas2Go, NewsStation, SlowFoods) max 2 to 3 stars by police kills, the Bank 4 to 5; robbing every place must not leave 5 stars.
3. **Quest HUD:** an active quest (like the police quests) shows on the side HUD.
4. **Bug: armed police walked through a lobby wall** (Image 4: a wall with two potted palms).
5. **Patrols nearer the colourful side buildings all over the map** (Image 5).
6. **Sneak attack (takedown) on police too.**
7. **Eye level bar** showing sneak visibility, on top of the faint vignette.
8. **Fluid camera:** no sudden cuts with weapons; glide on aim, third to first person, etc. (Image 6).
9. **Clean up everything outside the map** (behind the scenes).
10. **No underworld view underground** (Image 7: under the Bank the sky and outside show).

### Answers (pickers)
- **Rob stars:** "Alarm floor + kills": the alarm sets stores to 2 stars, the Bank to 4; police kills in the robbery add only the last star (stores max 3, Bank max 5); a non-lethal hit adds nothing; robbing every store still tops at 3.
- **Street stars:** "Biggest robbery sets cap": street violence alone tops at 3; after robbing the Bank in this wanted spell the cap is 5.
- **Vault cops:** "Waves into the gold room": from the vault door opening, normal police come in through the vault door: 3 at once, +2 every 60 s, at most 6 in the gold room, on top of today's waves.
- **Quest HUD:** "Right side, under stars": each active quest's name and objective with progress (Kill Bandits 2 / 5), up to 3, a tick and fade when done; hidden with none.
- **Cop sneak:** "Heat only if seen": unseen no stars; seen by a witness or officer it counts as a police kill (+1, within the caps); pays the takedown bonus.
- **Eye bar:** "Above crosshair, crouched": an eye icon with a bar above the crosshair filling as the nearest enemy, cop or guard nears noticing you (white, amber, red when seen); only while crouched.
- **Glide speed:** "Quick 0.2 s": aim zoom, first / third person, shoulder swap (and sprint, crouch) ease over about 0.2 s.
- **Cleanup:** "Archive in ServerStorage": outside-the-city stuff no script uses moves to `ServerStorage.OutsideMapArchive`; list what moved.
- **Underground:** "Seal it in": matching dark ceilings and walls close every underground space, built in Edit.
- **Patrol walk:** "Hug buildings, whole map": legs end on the pavement 3 to 6 studs from a colourful building's wall, picked across the whole city.

### Status
| Part | Status |
|---|---|
| 1 Vault police | **built, live OK** (v108): `Config.HeistPoliceGold` 3 + 2 / 60 s, cap 6, at `HeistMarkers.HeistPoliceGoldSpawn1..3` (just inside the vault door, Edit rigs) from the vault opening; live: 3 stood up and targeted the robber |
| 2 Realistic heat | **built, live OK** (v108): `ALARM_LEVELS` stores 2 / Bank 4, `HEAT_CAPS` 3 / 5, `STREET_HEAT_CAP` 3 (capOf per spell), police kill floor 1 then +0.25, hits nothing; live SlowFoods 2 (cap 3), Bank 4 (cap 5) |
| 3 Quest HUD | **done** (v108): `StarterPlayerScripts.QuestTracker`; live: two quests under the stars (screenshot), a handed-in one faded |
| 4 Wall bug | **fixed** (v108): cause `EnemyMoves.measureLedge` read a planter behind a tall wall as a vault and tweened the anchored body through; now the way over must be open; 202 such spots on the Bank upper floor rejected |
| 5 Patrols by buildings | **built, live OK** (v108): legs and spawns 3..6 studs from a wall, anywhere in the city, no far despawn; live 6 patrols, all legs by a wall, 7 map cells |
| 6 Cop sneak attack | **done** (v108): `Finishers.unaware`, GuardPost Aware and TakenDown, heat only if seen; live: a lobby guard taken down (seen by guards, 1 star); unseen case by unit test |
| 7 Eye bar | **done** (v108): `StealthVignette.EyeBar` + controller; live: far empty white, inside the range full red, hidden standing |
| 8 Camera glide | **done** (v108): live: V 8.5 -> 0.5 studs over about 0.25 s and back over 0.2 s, no errors |
| 9 Cleanup | **done** (v110): 106 units, 1,679 parts south of the border fence (z < 751) and Plot7 / Plot8 to `ServerStorage.OutsideMapArchive`; the baseplate kept (city ground) |
| 10 Underworld | **done** (v110): `Map.UndergroundShells.BankVault`, six dark slabs; 0 of 5,640 rays escape |

## Previous request (2026-11-20 night, after the faces batch): ALL SIX PARTS DONE 2026-11-21, see [[2026-11-21 Serious Faces Killable Civilians Priority Gang Areas]]
Only the gacha Robux products of an earlier request still wait (the developer must approve `open_cloud_invoke`).
Verbatim: [[2026-11-20 Serious Faces Killable Civilians Grey NPCs Priority Gang Areas]]. Parts:
1. **Faces:** police and criminals serious / angry / fearful (the 16 classic faces were too silly); civilians neutral or happy, scared or fearful while their place is being robbed.
2. **Killable civilians:** shop and bank NPCs can be killed, ragdoll like everyone, stay until the robbery ends, then disappear; they respawn alive at the next opening session.
3. **Grey civilians:** the store and bank NPCs showed grey (no clothes or accessories) in the test run.
4. **Priority:** police prioritise players; criminals still prioritise police (the mutual NPC priority backfired).
5. **Patrols away from gang areas** (they fought the gangs players want to fight).
6. **Criminals never leave their area**, but still attack from a distance.

### Answers (pickers)
- **Fight faces:** "Reacts to the fight": serious or stern on patrol, angry once they have a target, scared when wounded or badly hurt; a small serious set for each mood.
- **Civilians:** "Heat only, no pay": a kill a witness or guard sees gives the usual +0.5 heat; no cash, XP or quest credit; NPC fire still cannot hurt them.
- **Gang area:** "Their 70-stud wander circle": they chase only to its edge (melee Thugs wait there), shoot beyond it when in weapon range.
- **Patrol gap:** "Out of sight: 200 studs": no patrol leg ends within 200 studs of a gang pad, and their paths avoid that circle; patrols still answer a wanted player nearby.

### Status
| Part | Status |
|---|---|
| 1 Faces | **done**: `NpcFaces` v2, four pools (calm 7, serious 8, angry 7, scared 7); fighters serious / angry with a target / scared when hurt or wounded, civilians calm / scared while robbed, others serious; live: 49 fighters all matching, a gang member at 20 % scared |
| 2 Killable civilians | **done**: Invulnerable off the 14 civilian rigs and templates, `NoKillReward`; `NPCReactionAnimator` ragdolls via `RagdollController`, a dead body goes at `Seal`; `FleeingManager` (the SlowFoods Manager) the same, key stays on his body; live: cashier and Manager killed, ragdolled, no pay, gone at the robbery's end, back at the reopening |
| 3 Grey civilians | **done**: cause: `NPCSpawnManager` cloned the plain template, not the dressed Edit rig; now the rig; live: all 10 dressed at the four places |
| 4 Priority | **done**: police a player first, criminals a police NPC first; `_preferBetterTarget` switches both ways mid-fight; live: a cop on a gang member switched to a wanted player in 0.5 s |
| 5 Patrol gap | **done**: no leg end or spawn within 200 studs of a gang pad, "GangTurf" boxes cost 50 a stud; live: closest patrol 185 studs while answering a wanted player near a pad |
| 6 Gang leash | **done**: `leashRadius` 70 on every gang move goal and roll; live: furthest 62 to 74 studs from their pads, shooting from the edge |

City 402 / 402, heist 770 / 0; saved as version 101, not published. Vault and commit done.

## Previous request (2026-11-20 night, after the push): ALL SEVEN PARTS DONE, see [[2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces]]
Verbatim: [[2026-11-20 Bank Police Patrol Paths Vault Shots Knockback Faces Trees]]. Seven parts:
1. **Bank heist police and security guards stuck in the air, not moving**: they must move around.
2. **Patrols walk along buildings only**, not across the open platforms.
3. **Vault: shots blocked at the open vault door** (an invisible part suspected).
4. **Kill knockback too weak**: stronger, from the hit part, noticeable like OBT.
5. **Faction priority**: police facing a criminal and a player take the criminal first; criminals take police first.
6. **Trees on the empty grass block** beside the park, like the park.
7. **NPC faces**: replace the one default animated head with a variety of faces.

### Answers (pickers)
- **Knockback:** "OBT's numbers": 20 to 80 studs/s by the size of the killing blow (blow / MaxHealth x 2, clamped), 35 % upward, the hit part first (OBT `EnemyService` death fling: `20 + 60 * clamp(blow / maxHealth * 2, 0, 1)`, every part the same velocity).
- **Faces:** "Classic faces, random": static classic decal faces on a plain mesh head, a random one each time an NPC spawns or stands.
- **Patrols:** "Footpaths by buildings": legs only to footpath points with a building beside them; paths avoid empty plot plates and open plazas (high path cost).
- **Trees:** "Same mix as the park": the park's own models (leafy trees, palms, bushes, a couple of ponds), about the same density, kept off the road edges.

### Status
| Part | Status |
|---|---|
| 1 Bank police stuck | **done** (version 88): they were the Bank's 4 guards. Cause 1: the 6 `HeistMarkers.CoverPoint` markers (and the 4 `GuardPost` markers) were invisible SOLID 2x1x2 blocks 2.7 studs above the vault floor; a gun guard walked to its cover point and stood on it, root 6.38 above the floor. Made non-colliding in Edit. Cause 2: in a robbery a gun guard held its cover and a Baton guard its post with nobody in sight. `GuardPost`: with no robber in sight for 4 s a guard walks a beat 14 studs round its post at its own pace (cover given back); a gun guard ending a burst moves to another free cover point (40 %); sight through `ShotResolver.hasLineOfSight` (a plain ray stopped at the zone boxes). Live: unseen, the 4 walked 25 to 58 studs in 15 s; seen, 47 hits in 20 s, cover CoverPoint4 -> 3, roots at most 3.96 above the floor |
| 2 Patrol paths | **done**: legs end beside buildings (`PolicePatrols.besideBuilding`: BaseBrick or footpath ground, a building within 12 studs, none on the spot); "OpenLot" PathfindingModifier on 6 empty BaseBricks and 8 plots, patrol `pathCosts` OpenLot 25 (`EnemyAI:_computePath` reads `config.pathCosts`). Live 240 samples: 160 beside a building, 53 roads, 12 open platforms |
| 3 Vault shots | **done**: cause: the zone boxes. `HeistZones.VaultZone` (the vault room) meets `BankVaultZone3` exactly at the door (z 2585); `castRays` spherecasts hit any queryable part, so a shot leaving the room stopped on the corridor's invisible box. 302 such parts in the city (zones, prompt anchors, spawn pads). Fix once in `Blaster.Utility.castRays` (new mirror): a hit on an invisible (T >= 0.95), non-collidable part that is nobody's body is filtered and the cast runs again (at most 8). Players' and NPCs' shots, the client's and enemy sight all route through it. Edit: zone2 -> zone3 cast stopped at BankVaultZone3 z 2505 before, at the real Barrier after; door open in Play: shot from the vault room stopped at z 2585.0 before, flies 56 studs out (z 2543.8) after |
| 4 Knockback | **done**: `ShotResolver.killPushFor(weapon, blow, maxHealth)` = OBT's 20 + 60 x clamp(blow / MaxHealth x 2, 0, 1) studs/s, the blow = health when this shot first hit (`healthAtShot`, a shotgun volley counts whole); body share 0.75 -> 1 (OBT), hit part 1.6x, 35 % up; `killPush` attribute still wins. Live (open ground): finishing shots at 15 hp 18.7 to 22.9 studs (before: an AUG kill 2.0); 40 hp blow 18.4; one-shot from full health 39.8 studs, 5.9 up, peak 92 studs/s |
| 5 Faction priority | **done**: `EnemyAI:_findHostileNpc` runs first in `_findVisibleTarget` (an NPC of the other faction in sight beats any player, a squad's own included); Chase and Attack call `_preferHostileNpc` (every 0.5 s while on a player); a player's shot does not pull it off a living hostile NPC. Test case in `FactionFights_Test`. Live: a cop attacking a wanted player turned to an Offender put in view within 2 s (0 deg to it, 133 from the player); the Offender faced and shot the cop, 0 hits on the player |
| 6 Trees | **done**: `Map.City.nature.GrassBlockPark` on the Terrain grass block x -395..-245 z 2275..2760: the next park's 34 models turned 180 degrees, one pond (122 columns) on 30 bed tiles over the block's concrete slab; ponds kept 25 studs from the Thug and Offender pads and the Level 1 Quest giver |
| 7 Faces | **done**: `ServerScriptService.NpcFaces` + `NpcFacesRunner`: the dynamic head hidden, a welded `ClassicHead` with a random Roblox classic face (16), every NPC entering the Workspace; 60 NPCs dressed in Edit; Play: 37 dressed, 13 faces, 0 animated left, player untouched. `NpcFaces_Test` (2); city 400 / 400, heist 767 / 0; version 93 |

## Previous request (2026-11-20 late night): ALL SEVEN PARTS DONE, see [[2026-11-20 Smooth Enemies Patrols and Dropped Duffels]]
Only the gacha Robux products of an earlier request still wait (the developer must approve `open_cloud_invoke`).
Verbatim: [[2026-11-20 Smooth Enemies Action Lock Crouch Gun Police Patrols Ragdoll]]. Five parts:
1. **Enemies jitter and lag** while running, chasing and shooting: smooth them.
2. **Robbery actions:** tween the player into place facing the object and lock him there; no sliding about.
3. **Crouch with a gun:** the gun points down; needs a fitting animation.
4. **Police patrol the city randomly**; police and criminals fight when they see each other.
5. **Death knockback** from the part last hit (a headshot kill: the head takes the impact first), more precise and realistic ragdoll.
6. **Duffel drop on death** (added mid-turn, verbatim): "Also if a player dies, tehy drop their duffelbag in which other players or themselves can carry".
7. **Level-up GUI stuck** (added mid-turn, verbatim): "Also another bug where the level up GUI sometimes gets stuck on teh screen".

### Answers (pickers)
- **Patrols:** "6, also chase wanted": 6 officers walk random routes on city roads, a new one 30 s after one dies; they shoot criminals on sight and go after wanted players like squads; criminals shoot them on sight too.
- **Death push:** "By weapon": pistols and rifles knock the body back a few studs from the hit point; shotguns and snipers launch it like OBT.
- **Crouch gun:** "The gun's own hold": crouched legs only, the arms keep the gun's normal hold.
- **Action lock:** "Locked until it ends": no walking while the prompt is held or the minigame is open; letting go or closing the minigame frees him.
- **Duffel drop:** "2 minutes": the bag lies where they died for 120 s with a pick-up prompt, then it and its cash are gone; "Anyone" can pick it up (the owner after respawning, a teammate, another player), and whoever carries it banks it.

### Status
| Part | Status |
|---|---|
| 1 Smooth enemies | **done** (version 70): in Attack a `Facing` AlignOrientation (Responsiveness 30) replaces the 4 Hz root snaps, AutoRotate off; released leaving Attack, when stunned, on death. Client: facing snaps over 12 deg/frame 10 of 10 moving frames (up to 55) -> 0 (max 4); chasing Thugs 16.5 to 17.6 of 18 studs/s, 0 to 1 stalls in 11 s. EnemyAI 59,066 / 566881909 |
| 2 Action lock | **done** (version 73): `StarterPlayerScripts.InteractionAnimations` `lock(prompt)` turns the PlayerModule controls off and eases the root over 0.25 s (Quad Out, Heartbeat lerp) to 2.2 to 3.2 studs from the prompt's part, facing it; `unlock()` in `stop()`; a minigame opening locks without moving. Live: from 4.9 studs, held E: 3.20 studs, facing 0 deg off; W while held moved 0.00; after release S walked 12. InteractionAnimations 6,930 / 2625369882 |
| 3 Crouch gun | **done** (version 74): cause: the crouch clips (idle 89055632668771 Action2, walk 107107589904731 Action3) pose the whole body over the Blaster hold (`Idle` 6170771161 at Action, arms + UpperTorso + Head), so the arms took the crouch pose. Fix in `StarterCharacterScripts.Crouching` `setCrouchPriority`: while a Tool is held both crouch clips drop to Movement (Movement.lua steps aside while crouched, so nothing else is under them); without a tool they keep their own priorities. Live with the AUG: barrel pitch -20, 46 deg to the side -> 0 / 2 deg (standing 8 / 2), idle and crouch walk at 8 studs/s; Crowbar keeps its hold; no tool: Crouching@Action2 as before. Untested: how other players see it (needs the developer's 2-player test). Crouching 13,448 / 1676318611 |
| 4 Police patrols + faction fights | **done** (version 77): new `ServerScriptService.Wanted.PolicePatrols` (WantedRunner starts it; numbers `Wanted.Constants` PATROL_*): 6 loose Police (`PoliceDispatcher.spawnLoose`, attribute `Patrol`) stand up on road ground 120 to 300 studs from a random player, out of every player's sight and path-reachable (the dispatcher's `_findSpawn`, now also without a player), walk legs to road points 60 to 200 studs away, a replacement 30 s after a death, recycled near a player when 600+ studs from all and unseen; a wanted player believed (`PoliceDispatcher.believedPosition`, the squads' rule) within 250 studs draws them (investigate). Faction fights: `EnemyAI` targets are a Player or a hostile NPC's Model (`characterOf`, `_hostileTo` by the models' `Faction`: Police against Criminal), the nearest wins; `onDamagedBy` retaliates against a hostile NPC; tokens on a dead NPC cleared. `canDamageHumanoid`: an AI shot hurts the other faction, never a `WitnessRole` Guard. NPC-on-NPC kills pay nobody (every Eliminated listener needs a Player). Live: 6 patrols in 1 s at 270 to 306 studs, walking legs at 12 studs/s; an officer put 40 studs from Offenders: both in Attack at once, the officer killed in 4 s; patrols fought gangs on their own (hp 73 / 87, one killed); with 2 stars and seen, a patrol at 256 studs went to Search and closed in, another engaged. Tests: `FactionFights_Test` (3); city 397 / 397, heist 764 / 0. EnemyAI 60,996 / 669938887; canDamageHumanoid 3,083 / 3019973295; PoliceDispatcher 27,019 / 2174252459; Wanted.Constants 4,957 / 1098450189; WantedRunner 748 / 3920101510; PolicePatrols 5,320 / 3216108942 |
| 5 Death knockback | **done** (version 72): every killing shot flings the ragdoll from the part it hit (`ShotResolver.flingRagdoll(..., hitPart, hitPosition)`: the hit part 1.6x, the body 0.75x, the torso spun by the off-centre lever; a hat or hair counts as the part it is worn on); push by weapon (`killPushFor`: Pistol 18, AutoRifle 22, Melee 20, Shotgun 55, semi-auto rifles 42, a `killPush` attribute wins). Live: AUG kill 2.0 studs (hit hand first, 24 studs/s), S&W 29 4.3 studs (head first, 36), Remington 870 12.8 studs (hit hand first, 54). ShotResolver 43,510 / 245144580 |
| 6 Duffel drop on death | **done** (version 78): new `Heist.Services.DuffelDrop`, called from the `Died` handlers of `LocationServer` and `HeistServer` after `Forfeit:Die`: the bag lies on the floor where they fell with "Pick up bag" (hold 0.5) for `HeistShared.Config.DroppedBagSeconds` 120 or until the run ends; a living picker joins the robbery and gets the cash over the cap (`AddBonus`), banked by the normal getaway. Live: SlowFoods 2,000 dropped on the floor, picked up after the respawn, +2,000 at 230 studs; an unclaimed Gas2Go bag gone after 121 s. `DuffelDropSpec` (3); heist 767 / 0, city 397 / 397 |
| 7 Level-up GUI stuck | **done**: reproduced (a level-up, then a death: after the respawn the popup stayed at 0.88 / 0.94). Cause: `ReplicatedStorage.UI.Transitions` fades the HUD back in after the death screen and restores each element to the transparency it had when it joined the GUI; the popup joins with its template's near-visible values. Fix: `popup:SetAttribute("UITransitionIgnore", true)` before parenting (LevelingHud 13,711 / 2819421582); after the fix nothing visible after a respawn |

## Earlier request (done) (2026-11-20 late evening): bugs, interaction clips, enemy moves, takedown prompt
Verbatim: [[2026-11-20 Combat Bugs Interaction Animations Takedown Prompt]]. Six parts:
1. **Bug: Thugs freeze when shot** with health left.
2. **Bug: police stutter while chasing** ("as if they have high ping"); they must move fluidly.
3. **Bug: police never enter SlowFoods / Gas2Go** during a robbery; there should be gunfights inside.
4. **Interaction animations** other players can see.
5. **Enemies climb ledges and roll.**
6. **Silent takedown prompt** with a takedown animation.

### Answers (pickers, 2026-11-20 late evening)
- **New clips:** "Upload straight away". Make them in Blender on the OBT player rig (`Blender/Player/Player.rest.blend`) and upload to group 4998611 with `Blender/_pipeline/upload_anims.py` and `~/.roblox_key` (never print it); no preview stop; the developer reviews in game.
- **Which interactions:** "Every interaction": cash registers (stores and bank), safes, the computer hack (MasterComputer / broadcast desk), plus ATMs, deposit boxes, lockpicking doors, planting C4, picking up supplies.
- **Takedown:** "Prompt + chokehold": a ProximityPrompt "Takedown" (E / pad X / tap) on the enemy's back, only when crouched behind an unaware enemy; a paired 1.6 s chokehold (both locked, silent, the enemy goes limp). Mid-takedown spotted: "It still finishes".
- **Enemy moves** (all four): climb ledges 3.8 to 8 studs when chasing; vault walls under 3.8; roll to dodge (gun enemies, sometimes when shot, cooldown); roll to reach cover. Reuse the player's group clips `LedgeClimb` 91136281858672 and `Roll` 96743750031591 (enemies are R15).
- **Store police:** "Squads follow + a store wave": wanted squads path through the front door, and each SlowFoods / Gas2Go robbery sends a timed wave (2 officers about 60 s in, +1 every 60 s, at most 3) through the door.

### Findings (measured in Play, 2026-11-20 late evening)
- **Stutter (police and every EnemyAI):** 5 Thugs chasing (WalkSpeed 18): 13 to 35 % of chase frames under 2 studs/s, 2 to 4 stops over 0.05 s each, longest 0.82 s, mean speed 11 to 14. Cause: `_followPath` issues the next waypoint only on the 0.25 s think, and a 4-stud waypoint takes a runner 0.2 s; also the `ComputeAsync` yield with nothing issued. Network ownership is already the server's (`EnemyRig`). Fix: advance on `Humanoid.MoveToFinished`, and head straight for the goal while a first path computes.
- **Thug freeze:** AUG shots at charging Thugs: still (away from melee) at most 0.63 s, from path stalls, the 0.5 s headshot stagger (a stun with nothing visible), and the wound. The wound's kneel clip (89055632668771) plays at Action, the same priority as the Thug's two Crowbar hold clips (6170792878, 6783954162), so it blends to almost nothing: a wounded Thug stands still 6 s = "frozen with health left". Fix: kneel at Action4, a real stagger clip, the pathing fix.
- **Police in stores:** SlowFoods: `ComputeAsync` with EnemyAI's `AgentRadius` 2 = NoPath to every interior point (register, kiosks, tables, cashier); radius 1 = Success. Gas2Go: radius 2 paths in from all four sides, so police there stay out by behaviour (engaging from outside). Fix: a smaller agent radius plus the store wave entering through the door.
- `WantedService.setStars(player, 2)` at the spawn produced no squad in 40 s (no valid spawn spot near spawn?); not investigated.

### Status
| Part | Status |
|---|---|
| 1 Thug freeze | **done** [[2026-11-20 Enemy Movement and Store Police]] (no standing on the last seen spot, search sweep, kneel at Action4; the headshot stagger gets a clip with the Blender set) |
| 2 Police stutter | **done** [[2026-11-20 Enemy Movement and Store Police]] |
| 3 Police in stores + wave | **done** [[2026-11-20 Enemy Movement and Store Police]] |
| 4 Interaction clips | **done** [[2026-11-20 Interaction Animations and Takedown Prompt]] (the 5 Crime clips uploaded on the second try, ids in `Combat.Clips`, version 69) |
| 5 Enemy climb / vault / roll | **done** [[2026-11-20 Enemies Climb Vault and Roll]] |
| 6 Takedown prompt + chokehold | **done** [[2026-11-20 Interaction Animations and Takedown Prompt]] (CrimeChoke uploaded and playing) |

### Design for parts 5 and 6, and the clip set (Claude, 2026-11-20 late evening; build from this)
- **Part 5, enemy moves** (new server module `ServerScriptService.Enemy.Scripts.EnemyMoves`, EnemyAI glue; clips are the player's group clips read from `ReplicatedStorage.PlayerMovement.Animations.Roll` / `.LedgeClimb`, played on the NPC's Animator at Action4):
  - stuck detection in `EnemyAI:think`: a moving state (Chase / Search / Attack closing in) with a MoveTo goal over 3 studs away and under 1.5 studs/s for 0.6 s, then look for an obstacle within 3 studs ahead
  - the obstacle's top (a downward ray 2.5 studs ahead, from 8.5 studs above the feet): 3.8 to 8 studs up = climb (LedgeClimb clip, 1 s); 1.5 to 3.8 = vault (the same clip at 1.6x)
  - the move anchors the root and tweens it up and over, then unanchors; a `moveLockUntil` makes `think` skip the AI while it runs
  - roll to dodge: a gun enemy hit by a player in Attack or Chase, 30 % chance, 4 s cooldown, not stunned or wounded: 12 studs sideways (the side with a clear line and ground; else the other; else none), WalkSpeed 24 for 0.62 s with the Roll clip
  - roll to cover: `_maybeTakeCover` rolls to the cover spot when it is 6 studs or more away
- **Part 6, takedown prompt + chokehold:**
  - a ProximityPrompt "Takedown" (E / pad X / tap, HoldDuration 0) made on the client on the enemy's root, shown only while `CombatActions` judges a takedown possible (crouched, behind, unaware); the current hint stays for FINISH only
  - server `Finishers.request(Takedown)` then plays a paired 1.6 s chokehold: the player's clip on their character, the victim's clip on the enemy; both rooted (the player anchored, CFrame placed behind the enemy, facing the same way), the enemy stunned; the kill lands at the end ("it still finishes" if spotted)
- **Clip set (Blender, OBT player rig `Blender/Player/Player.rest.blend`, upload with `Blender/_pipeline/upload_anims.py 4998611 --prefix Crime_`, ids recorded in the vault):** RobRegister (loop), CrackSafe (loop, crouched dial), Hack (loop, typing), Lockpick (loop, crouched), PlantC4 (one-shot, kneel), PickUp (one-shot), Takedown_Attacker + Takedown_Victim (paired, 1.6 s), HitStagger (enemy headshot stagger, 0.5 s). ATMs use RobRegister, deposit boxes use Lockpick.

### Clip plan (decided while building, 2026-11-20 late evening)
- **Reuse uploaded group clips** (in `Blender/_enemies/ids.json`, group 4998611, they load in the city):
  - `Player_Choked` 84852849800147 = the takedown victim
  - `Player_Repair_Kneel` 121944371724979 + `Player_Repair_Loop` 90730140087815 = safe, lockpick, deposit boxes, C4
  - `Player_DeviceBrowse` 115684067438169 kept as a fallback for hacking
- **New clips** in `Blender/_pipeline/animate_player.py`, a section built only with `--only` like Repair:
  - `CrimeRegister` (loop, both hands grabbing from a drawer)
  - `CrimeType` (loop, typing at a desk)
  - `CrimePickUp` (one-shot squat and lift)
  - `CrimeChoke` (one-shot 48 f = 1.6 s, the attacker's chokehold from behind)
  - `CrimeStagger` (one-shot 15 f, an enemy's headshot stagger)
  - Names have no underscore (the bake loop special-cases names with one).
- **Pipeline:** back up `Player/Player.blend` as `Player.before_crime.blend`, then:
  1. `Blender -b Player/Player.blend --python _pipeline/animate_player.py -- --only CrimeRegister,...`
  2. `Blender -b Player/Player.blend --python _pipeline/export.py -- Player --anims-only`
  3. `make_rbxmx.py`
  4. `split_motor_anims.py <file> Player_Motor6D Player`
  5. `upload_anims.py 4998611 --prefix Player_Crime` (only new names go up)
- **Hook:** a client LocalScript plays the clip on the local character (it replicates) while a robbery prompt is held and while its minigame is open. Clips by the robbable object's tag:
  - registers and ATMs: CrimeRegister
  - safes, lockpicks, deposit boxes, C4: Repair_Kneel then Repair_Loop
  - the computer hack and the broadcast desk: CrimeType
  - supplies: CrimePickUp

## Previous request (2026-11-20 evening): all done except the gacha Robux products (scope)
Verbatim: [[2026-11-20 Quest NPCs Combat Stealth Gacha]]. Five parts:
1. **Police quest NPCs follow the criminals.** The developer moved the criminal Edit rigs to their designated areas; move the police quest NPCs alongside.
2. **Combat more interactive.** Propose ideas, the developer approves, then build.
3. **Hit registration bug.** Moving while hitting or shooting enemies sometimes deals no damage; the same when enemies hit the player.
4. **Crouch is stealth.** Crouched and surrounded by objects (not in the open), police and criminals see the player less; standing is more visible.
5. **Gacha.** Build the weapon gacha (decided 2026-11-20 morning: weapons come from a gacha instead of buying; no free starter gun).

Rules in force: Edit is the truth (rigs in Edit), native work only (no subagents), vault skills only, ask first in pickers then build, save after each part (never publish, never push unless asked), record everything here and in the vault.

## Status
| Part | Status |
|---|---|
| 1 Quest NPCs | **done** [[2026-11-20 Quest NPCs by Their Criminals]] |
| 2 Combat | **done**: feel (A, B, C) [[2026-11-20 Combat Feel]]; D [[2026-11-20 Smarter Enemies]]; E [[2026-11-20 Melee Combos and Block]] |
| 3 Hit registration | **done** [[2026-11-20 Hit Registration]] |
| 4 Crouch stealth | **done** [[2026-11-20 Crouch Stealth]] |
| 5 Gacha | **built** [[2026-11-20 Weapon Gacha]]; Robux products **blocked**: the Studio Assistant lacks the Open Cloud scope `developer-product:write` (asked the developer to grant it in Studio, Assistant, MCP Permissions) |

## Answers from the developer
- **Combat, feel (all four):** richer hit feedback (red hit marker on headshots, X on kills, heavier sounds, floating damage numbers); enemy hit reactions (visible flinch on every hit, stagger on headshots, close shotgun knockdown); wounded and finishers (an enemy below about 20 % may kneel for a few seconds, E for a melee finisher with bonus cash and XP, or it crawls away); stealth takedowns (crouched behind an unaware enemy, E for a silent one-hit takedown). Plus, verbatim: "Add animations if necessary for better visuals on teh combat, use the animation pipeline we built".
- **Combat, depth:** smarter enemies (criminals take cover between bursts, flank, back off when badly hurt, call nearby allies when they spot you); melee combos and block (a 3-hit combo with timing, a charged heavy swing, block or parry with a melee weapon). Not chosen: throwables, new enemy types.
- **Stealth:** "Strong": crouched among objects, noticed only within 25 studs; crouched in the open, 70; standing unchanged (criminals 120, police `SEEN_RANGE` 150); hiding near police lets the stars drain. Hidden = solid objects within 6 studs on at least 3 of 8 directions at waist height. Breaks it (fully visible for a few seconds): firing a gun (3 s; melee and takedowns stay quiet), sprinting or rolling (counts as standing), getting hit, within 8 studs and in front of an enemy. HUD: a soft dark screen vignette while hidden (no eye icon).
- **Gacha:** "Cash and Robux": cash rolls (300 a roll, 2,700 for 10) plus Robux crate keys; odds shown before buying; Robux rolls hidden where paid random items are restricted (`PolicyService` `ArePaidRandomItemsRestricted`). Weapons are no longer bought; owned weapons stay. Odds "4 rarities": Common 60 % (12 weapons up to 450 cash), Rare 28 % (11, 475 to 700), Epic 10 % (9, 750 to 950), Legendary 2 % (4, 1,050+); a `Rarity` attribute on each weapon Tool in Edit (defaults by price, the developer can change any); a 10-roll gives at least one Rare; pity: an Epic by roll 30, a Legendary by roll 100. Duplicates pay cash: Common 60, Rare 150, Epic 400, Legendary 1,000. Where: the HUD gun button's weapon panel, its buy page becomes a Crate page with a reel of weapon cards that spins and slows onto the prize, coloured by rarity.
- **Gacha, Robux (follow-up round):** keep Premium Robux keys: a key opens a Premium crate (Rare 72 %, Epic 22 %, Legendary 6 %), 49 R$ for 1, 399 R$ for 10; cash rolls keep the normal odds. Players where paid random items are restricted (`PolicyService` `ArePaidRandomItemsRestricted`) get no gacha (Roblox rule: cash can be bought with Robux, so cash rolls count as paid random items) and see the old buy page instead. Claude creates the developer products through Studio's Open Cloud tool (vault skill `roblox-open-cloud`), the developer confirming each in its dialog: the 2 key products and the 6 cash bundles in `ReplicatedStorage.Monetization.Constants` that still have `productId = 0`.
- **Quest NPCs:** edge of each area: about 80 studs from its criminals' pad, outside their 70-stud wander, on open ground facing them.

## Findings
- **Quest NPCs:** `Workspace.Quests` holds 6 police quest givers ("Level 1 Quest" Thug, "Level 10 Quest" Smuggler, "Level 20 Quest" Offender, "Level 35 Quest" Bandits, "Level 50 Quest" Disrupters, "Level 70 Quest" Saboteur; `ReplicatedStorage.Quests.QuestConfig` npcName / objectiveEnemyTemplate), in one row at z 2477.5, x -44.9 to -114.9, y 2. The developer moved the 6 criminal pads (rig and pad together): Thug (-320.2, 1.5, 2638.6), Offender (-324.4, 2.5, 2368.4), Smuggler (-90.3, 5.2, 1797.1), Bandits (980.1, 2.7, 3429.3), Disrupters (-550.9, 5.4, 1329.4), Saboteur (-46.0, 1.5, 956.0). Criminals wander `PATROL_RADIUS` 70 round their pad and notice players within `DETECTION_RADIUS` 120.
- **Hit registration (suspects, not yet measured):** `Blaster.validateShot` refuses a shot whose client timestamp is even slightly ahead of the server clock (`timestamp > now`), older than 1 s, or whose origin is more than 5 + 0.4 x speed studs from the root. `ShotResolver.validateTag` refuses a claimed hit when the target's pivot is more than atan(10 / distance) off the ray direction (at melee range a target whose centre is behind the weapon tip, e.g. when walking into it, fails), or when static geometry stops the server ray 5 studs short. NPC shots are server raycasts against the server's copy of the player, and a moving player widens the NPC aim cone by design (`movement` 5.5). To do: measure in Play with counters on each refusal reason.
- **Crouch:** `StarterCharacterScripts.Crouching` (C key, speed 8) sets `IsCrouching` on the root from the client only, so the server never sees it (RollAuthority's check reads nil). Stealth needs a server-checked crouch state (a remote, refused when moving faster than crouch speed).
- **Combat today:** hitscan Blaster with spread, recoil, headshots, a crosshair hit marker with sound, melee backstab and bleed, Baton stun, roll, crouch, sprint, ledge climb, shoulder camera; NPCs with shooter tokens, wind-up aim line, bursts, focus ramp, flinch, falloff, level armor.
- **Weapons for the gacha:** 38 Tools in `ServerStorage.Weapons`: 36 with a Price (200 to 1,300 cash: 14 AutoRifle, 12 Pistol, 8 Shotgun, Knife 350, Baton 500), Crowbar (starter, `WeaponShopService.STARTING_WEAPON`), RPG (gamepass). Shop: `WeaponShopService`, client `WeaponaryShopController` (HUD gun button). Starting cash 500.

## Notes
- Combat clips found (2026-11-20): OBT's group-owned melee set `PLAYER_SWORD` in `Documents/Roblox/studio-mirror/ReplicatedStorage/MeleeEngine/Sets.lua` (Hold 108243579707637, Slash1 127462674626273, Slash2 134523728388679, Slash3 132607297852668, Charge 103447955916892, Heavy 74911061348171; hit windows Slash1 7-13, Slash2 5-11, Slash3 9-15, Heavy 3-12 frames at 30 fps) loads in the city (same group). Use them for the combo and heavy. Hit reactions, kneel, finisher, takedown and block have no clip yet: use short stuns, the existing ragdoll, and code poses first; new clips need the Blender pipeline plus an upload (Open Cloud `asset:write`, not granted).
- Combat A done (2026-11-20): `Blaster.Scripts.GuiController` marks a body hit white, a server-confirmed headshot red (DamageIndicator isHeadshot) with a higher ding, a kill as a bigger red X (KillConfirmed) with a lower, louder sound; floating damage numbers already existed (`IndicatorClient`). GuiController 8,430 / 151342320. Verified in Play by firing the two remotes.
- Combat B done (2026-11-20): new `ServerScriptService.Enemy.Scripts.HitReaction` (3,671 / 4239444562), called from `ShotResolver.applyDamage` (38,919 / 2033886659) once per shot per NPC hit by a player: a red Highlight flash (0.12 s) and a 6 studs/s push away from the shooter; a headshot staggers (StunnedUntil +0.5 s, at most once per 1.5 s); a shotgun within 8 studs knocks down (FallingDown, stun 1.6 s, push 22, once per 3 s). Test `HitReaction_Test` (2). City 380 / 380, heist 764 / 0. Live: a Glock shot dealt 22, flashed and pushed the Thug 0.97 studs.
- Combat C design (Claude, 2026-11-20): one server module `ServerScriptService.Enemy.Scripts.Finishers` and one client `StarterPlayerScripts.CombatActions`. Wounded: an EnemyAI NPC dropped below 20 % by a player hit has a 40 % chance (once per life) to kneel 6 s (EnemyAI stunned via StunnedUntil, WalkSpeed 4 crawl away, the crouch clip 89055632668771 from Animate2, attribute `Wounded` true on the model); then it gets up. E within 8 studs of a wounded enemy = Finish. E crouched (Stealth) within 4 studs behind an enemy with no target (attribute `Aware` false, look dot toward the player below -0.5) = Takedown (silent: no expose). Remote `ReplicatedStorage.Combat.Remotes.Finish(model)`, server-checked (alive, distance, state). The kill fires Blaster's Tagged and Eliminated with the player as shooter (normal XP, cash drop, quest credit) plus a bonus (Finisher +50 % of the kill XP and a +50 % cash drop, Takedown the same). Client hint: "E  FINISH" / "E  TAKEDOWN" near the crosshair, a TextButton on touch.
- Combat C done (2026-11-20): as designed, except no crawl (EnemyAI's stun holds WalkSpeed 0; a wounded enemy kneels in place) and the takedown range is 5. Live: takedown, finish and the 40 % wound roll all verified; city 382 / 382, heist 764 / 0; version 51. Details in [[2026-11-20 Combat Feel]].
- Combat build order: A hit feedback, B hit reactions, C wounded / finishers / takedowns, D smarter enemies, E melee combos and block. Commit and save after each. A to E all done (2026-11-20 evening).
- Combat E done (2026-11-20): `Combat.MeleeRules`, `Blaster.Scripts.MeleeMoves` (server), `Blaster.Scripts.MeleeController` (client); combo x1 / x1.2 / x1.5, heavy x2 + 0.8 s stagger after holding 0.8 s past a swing, block F / L1 / touch BLOCK (-70 % front), parry in the first 0.25 s (attacker stunned 1 s, one parry per press, presses 1 s apart); OBT sword clips. City 391 / 391, heist 764 / 0; version 55. Details in [[2026-11-20 Melee Combos and Block]].
- **What is left of the request:** only the gacha's Robux products, blocked until the developer grants `developer-product:write` (Studio, Assistant, MCP Permissions). Then create the 8 products and fill `Gacha.Config.KEY_PRODUCTS` and `Monetization.Constants`.
- Combat D done (2026-11-20): new `Enemy.Scripts.Tactics` + EnemyAI glue: alert (60 studs, same faction, `_accepts`), back off below 30 % (then hold; fixed after a Play run showed it flanking back in), cover after a burst (50 %, 2 s), flank 60 to 90 degrees for later attackers; `Tactic` attribute; melee unchanged. City 387 / 387, heist 764 / 0; version 53. Details in [[2026-11-20 Smarter Enemies]].
- 2026-11-20: the universe (10777869898) had no developer products. Create with `open_cloud_invoke` POST `/developer-products/v2/universes/10777869898/developer-products` (multipart fields name, description, isForSale, price; scope `developer-product:write`): Premium Key 49, 10 Premium Keys 399, and the 6 cash bundles in `Monetization.Constants` (5,000 for 49 up to 1,000,000 for 5,999); then put the ids in `Gacha.Config.KEY_PRODUCTS` and `Monetization.Constants`. The first try was refused: scope not granted.
- 2026-11-20: `StarterGui.AdminHudGui` was found switched on in Edit (Claude left it off; the developer probably ticked it). Left as the developer set it; the game switches it on anyway.

## Design for the remaining parts (Claude, 2026-11-20 evening; build from this)
**Gacha (do next, before combat: it is self-contained; combat needs animation assets checked first).**
- Data: a `Rarity` attribute on every weapon Tool in `ServerStorage.Weapons` (Edit; defaults: Common up to 450 cash, Rare 475 to 700, Epic 750 to 950, Legendary 1,050+; Crowbar and RPG get none and are not in the pool). Config module `ReplicatedStorage.Gacha.Config`: roll price 300, ten-roll 2,700 (one Rare+ guaranteed), odds Common 60 / Rare 28 / Epic 10 / Legendary 2, Premium odds Rare 72 / Epic 22 / Legendary 6, pity Epic by 30 and Legendary by 100 (counters per player, saved in the profile), duplicate cash Common 60 / Rare 150 / Epic 400 / Legendary 1,000, Robux products: Premium key 49 R$, 10 keys 399 R$ (product ids filled after creation).
- Server `ServerScriptService.Gacha.GachaService`: `Roll(player, count, crate)` remote (RemoteFunction), validates cash or keys, draws with pity, grants through `WeaponShopService`'s grant path (owned set + profile), pays duplicates, returns the results for the reel; `PolicyService:GetPolicyInfoForPlayerAsync` `ArePaidRandomItemsRestricted` true = gacha refused and the client shows the old buy page (the existing buy path stays for those players only). Keys: a `GachaKeys` count in the profile; `MonetizationService` ProcessReceipt grants keys for the 2 new products (idempotent, like the cash bundles).
- Client: the weapon panel (`WeaponaryShopController`, HUD gun button) buy page becomes a Crate page: Roll 1 / Roll 10 (cash), Open Premium (keys) and Buy keys (Robux), odds shown on the page, a horizontal reel of weapon cards (rarity colours) that spins and eases onto the prize. GUI built in Edit (Edit rule), no text clipped, phone layout.
- Products: create the 2 key products and the 6 cash bundles (`Monetization.Constants`, productId 0) through Studio's Open Cloud tool, vault skill `roblox-open-cloud`, the developer confirming each.
**Combat (after the gacha).** Approved: richer hit feedback, enemy hit reactions, wounded and finishers, stealth takedowns, smarter enemies, melee combos and block; animations through [[Animation Pipeline]] if needed (first check which clips exist: OBT group clips, the templates' clips; uploads need the developer or Open Cloud).
- Hit feedback: server `ShotResolver` tells the shooting player each applied hit (damage, headshot, kill) through a new remote; client: damage numbers at the hit point, red hit marker on headshots, an X on kills, heavier sounds.
- Hit reactions: EnemyAI plays a hit-react clip (or a short stun from its existing stun state) on every player hit; headshot = 0.5 s stagger; a shotgun blast within 8 studs = knockdown (longer stun plus a push).
- Wounded: below 20 % health, 40 % chance an enemy kneels for 6 s (no attacks, slow crawl away); a ProximityPrompt "Finish" (server-checked range) kills it with +50 % XP and cash; else it gets up.
- Takedowns: crouched, within 4 studs behind an enemy that has no target (look dot below -0.5), prompt E: silent kill, no expose.
- Smarter enemies: between bursts move to a nearby spot with cover from the target; when another enemy already engages, take a flank point 60 to 90 degrees around the target; below 30 % health back off; on spotting a player, alert same-faction enemies within 60 studs.
- Melee: 3-hit combo (clicks within 0.6 s: damage x1, x1.2, x1.5), hold 0.8 s for a heavy swing (x2, staggers), hold F to block (front melee damage -70 %), a block started within 0.25 s before an enemy swing lands parries (stuns the enemy 1 s).

## Next (work order)
All questions are answered (2026-11-20 evening). Build in this order; after each part: tests, an Edit read-back, a batch note in `70 Batches/`, the Batch Log line, the touched system notes, this note's status, one commit, a Studio save (never publish).
1. **Hit registration:** measure first (refusal-reason counters in `validateShot` / `validateTag` during a Play run of moving while shooting and swinging, and NPC hits on a moving player), then fix the cause.
2. **Quest NPCs:** move each `Workspace.Quests` model to about 80 studs from its criminals' pad, on open ground, facing the pad.
3. **Crouch stealth:** a server-checked crouch state; detection ranges 25 / 70 / unchanged; the 3-of-8 cover rule; the four breakers; the vignette.
5. **Combat (after the gacha):** hit feedback, hit reactions, wounded and finishers, stealth takedowns, smarter enemies, melee combos and block; clips through [[Animation Pipeline]] if needed.
4. **Gacha (next):** `Rarity` attributes, the Crate page and reel, cash rolls, Premium keys, odds display, pity, duplicates to cash, restricted-player buy page, the Robux products.

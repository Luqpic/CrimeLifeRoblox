---
type: batch
tags: [batch, phase-1, map, plots, onboarding, street-atm, gacha]
updated: 2026-11-30
sources: ["The developer's picker answers and follow-up: [[2026-11-30 Phase 1 First Minute]]", "Claude Design canvas 'City Map': https://claude.ai/artifact/CJr5CqvMLZy1QWQmybDXap", "Play sessions in Crimelife city.rbxl (Studio id 05dda6b3-...), 2026-11-30"]
---

# 2026-11-30 Phase 1 First Minute

## Asked for
Phase 1 of [[CrimeLife Game Plan]] (developer: "Start Phase 1 now"): a city map and minimap with robbery state and a route, a guided first robbery, and the street ATMs. Twelve picker answers ([[2026-11-30 Phase 1 First Minute]]), plus mid-batch: "For the minimap, please ensure to use the logos corresponding to teh overheadGUIs. Also for friends, use their profile picture."

## What changed
Place: the local file `Roblox Games/Crimelife city.rbxl` (the up-to-date copy), saved by Claude, not published.

- **Design first:** Claude Design canvas "City Map" with four boards (full map drawn from the place's real road, building and plot data; HUD with minimap, guide card and ground trail; phone 844 x 390; the reward), then built to match. CrimeLife's own `UITheme` colours and fonts, as the crate screen.
- **Plots and spawning** (`ServerScriptService.CityMap.PlotService`): each player gets a plot on join in the order Plot3, Plot1, Plot2, Plot4, Plot5, Plot6 (nearest to SlowFoods first; `MapMath.pickPlot`), attribute `Plot`, kept until leaving; spawn and respawn on it facing SlowFoods (a stable per-player offset). **Safe zone:** an invisible ForceField `PlotShield` while on any plot with 0 stars and no weapon in hand; attribute `PlotSafe`. Every player's `MapPos` once a second (friends on the map).
- **The map** (`StarterGui.CityMapGui`, `StarterGui.MinimapGui`, built in Edit by the re-runnable `ServerStorage.BuildScripts.BuildCityMapGui`): 69 roads, 6 district slabs, 110 highway pieces, 194 building footprints and the 6 plots as Frames in 0..1 fractions of one square (`ReplicatedStorage.CityMap.Config.MAP`), so one art serves both maps. Full map on M or a tap on the minimap (blur, `UI.Panels`, HUD hidden, X closes); side list of the five robberies with their logo, state in words (OPEN, BEING ROBBED, SEALED m:ss), distance and ROUTE; people chips.
- **Pins** (developer's mid-batch rule): each robbery wears **its own overhead badge**, the `StatusBillboard.Badge` cloned (🍔 SlowFoods, ⛽ Gas2Go, 🎰 Casino, 🏦 Bank, 📰 NewsStation) with the ring sprite following Idle / Active / Cooldown like the badge; quest givers their name-plate tag (LV 1 ... LV 70), the supplier SUPPLIER; **friends their profile picture** (`rbxthumb://type=AvatarHeadShot`); you an arrow turned with the camera. Tags that collide with a robbery's pin or name are nudged clear.
- **Minimap** (`CityMapController`): centred on you at 0.44 px a stud; **bottom left just above the cash display, at the HUD's ClusterScale (at least 0.75)** on mouse and gamepad (the bottom right is the notification stack's: `NotificationController` says "bottom-right belongs to this"); top right at 0.6 on touch (clear of the jump button and thumbstick). An edge marker points at an off-map route target.
- **Routes** (`ServerScriptService.CityMap.RouteService`, remote `CityMap.Remotes.RequestRoute`): the client sends a target id only; the server resolves it (robbery door = the location's `*ExitSpawn` marker, quest giver, supplier), computes a path (one `Path` per request), returns waypoints every 8 studs (straight line if no path). Drawn on both maps and as a ground trail of client Beams 160 studs ahead; clears within 30 studs of the goal; a second tap clears it.
- **The guided first robbery** (`ServerScriptService.CityMap.FirstScoreService`, card in `QuestTracker`): a new profile starts at step 1; 1 "Head to SlowFoods" (ends within 110 studs, route set by itself), 2 "Hold your Crowbar and start the robbery", 3 "Fill your bag at the registers", 4 "Get clear of the building to bank it", 5 done: **one free Standard crate roll** (the roll's 300 cash where paid random items are restricted), a FIRST SCORE notification, the card says so and fades. SKIP on the card. Steps come from the new server signal `Heist.Services.HeistEvents` ("started", "bag", "banked", fired by `LocationServer`). Each step is an onboarding funnel step in Creator Hub (`LogOnboardingFunnelStepEvent`). Profiles from before the guide (level above 1, XP, or any quest completion) never get it.
- **Free rolls** (`GachaService`): `freeRolls` in the gacha state, saved as `gachaFreeRolls`, attribute `GachaFreeRolls`; a single Standard roll uses one before cash; a failed non-duplicate free roll gives the free roll back; `GachaService.grantFreeRolls`. The crate page's Standard button reads ROLL FREE.
- **Street ATMs** (`ServerScriptService.CityMap.StreetATMs`): the 5 ATMs in `Workspace.Map.Props` (attribute `StreetATM`) get the heist ATM prompt ("Rob ATM machine", 8 s hold; so `InteractionAnimations` plays the grab and locks the player), pay 250 straight into Cash, add 1 heat (1 star), then sleep 300 s (attribute `ReadyAt`). The casino ATM's `ATMRobSound` and `CashBurstEmitter` copied into each in Edit; no highlight. Not on the map (picker).
- **Late joiners see the real robbery state:** `Heist.Services.Net:BroadcastState` also writes `HeistShared.LocationState` attributes (`<Location>State`, `EndsAt`, `CooldownEndsAt`); `HeistClient` seeds its badges from them. Before, a player who joined during a cooldown saw every badge Idle until the next change.
- **Saves:** `Persistence.Schema` gains `gachaFreeRolls = 0` and `firstScoreStep = 0` (no version bump: ProfileStore Reconcile fills new fields).
- **Test:** `ServerStorage.UnitTest.Cases.CityMapMath_Test` (6 cases: plot order, full plots, projection, footprint rotation, edge-on parts, route thinning).

## Decisions
Developer (pickers, quoted in [[2026-11-30 Phase 1 First Minute]]): full map + minimap; drawn from the real roads; robberies + state, friends, quest givers + supplier (not ATMs); map line + world trail; "They will spawn in their tycoon base which is teh blue baseplate"; SlowFoods; auto steps + route; one free crate roll; nearest to SlowFoods first; plots safe only with 0 stars; wire street ATMs off the map; Claude saves the local file. Mid-batch: overhead logos on the map, profile pictures for friends.

Claude's rulings, each with its cost if wrong:
- **No new HUD button: the minimap is the map button** (plus M). Cost: one button if wanted.
- **Minimap bottom left above the cash display on desktop** (the design board had bottom right; the notification stack owns it and covered it in Play). Cost: one position.
- **A player holding a weapon is not protected on a plot**, so nobody shoots out of a safe zone. Cost: one condition.
- **Quest givers and the supplier show their name-plate text as tags** (they have no logo overhead); SUPPLIER rather than ILLEGAL SUPPLIER to fit. Cost: wording.
- **Routes end at each robbery's door marker** (`*ExitSpawn`): the registers behind counters have no walking path (measured NoPath). Cost: none.
- **The guide's route is set by itself only on step 1**, quietly, every 5 s at most (on arrival it would loop otherwise).
- **Street ATM: 250 cash, 1 heat, 300 s, reach 16 studs, cash straight in.** Cost: Config lines.
- **Restricted accounts get the roll's price (300) instead of the free roll.** Cost: one branch.
- **Friends' positions come from a server attribute** (`MapPos`, 1 Hz) because far characters stream out. Every client can read every player's position (characters mostly replicate anyway). Cost: an exploiter radar is no easier than before.

## Asset sources
- World: the city's roads, buildings and plots (drawn, not modelled); the 5 street ATMs; the overhead badges (cloned); the casino ATM's sound and cash burst; the heist ATM prompt template; the crate screen's close button; each robbery's exit-spawn marker.
- Creator Store: none. Blender: none. Uploads: none (profile pictures are Roblox thumbnails).

## Statement check
| Statement | Met? |
|---|---|
| Full map + minimap, drawn from the real roads | Yes |
| Robberies + state, friends, quest givers + supplier on the map; ATMs not | Yes |
| "use the logos corresponding to teh overheadGUIs" | Yes: the badge itself is cloned, ring sprite included |
| "for friends, use their profile picture" | Built (headshot thumbnail); **not seen**: needs a friend in the server |
| Map line + world trail | Yes |
| "They will spawn in their tycoon base which is teh blue baseplate" | Yes: join and respawn on the plot |
| Plot order nearest SlowFoods; safe only with 0 stars | Yes (measured) |
| Guided SlowFoods run, auto steps + route, one free crate roll | Yes, end to end in Play |
| Street ATMs wired, off the map | Yes (measured) |
| Reuse the world; no overlaps; no glow | Yes: nothing added to the world but prompts and two functional children per ATM; no highlight |
| Frames never overlap; no GUI cut; every menu blurs | Yes for the minimap and card (measured); one overlap found and fixed (notifications) |
| Claude Design first | Yes, four boards before Studio |
| Never publish; Claude saves the local file | Yes |

## Verified (Play, 1100 x 679)
- **Spawn:** joined on Plot3, 10 studs from its centre; a respawn again on Plot3 in 1.3 s. Before the fix the character stayed at the old spawn (-7, 5, 2497): `CharacterAdded` fires before the character is in the world ([[Physics and Character Traps]]).
- **Safe zone:** on the plot, 0 stars: shield on, `TakeDamage(30)` left 100 / 100; 1 star: shield off, 100 -> 90; stars cleared: shield back; off the plot: off.
- **Routes:** all 12 targets path (robbery doors 43 to 174 waypoints, quest givers 29 to 221, supplier 109; 0.05 to 1.2 s). The registers inside SlowFoods: NoPath (why routes end at the door). In Play: 25 route segments on the minimap, 11 trail beams, the edge marker on.
- **Map:** opens from the minimap click, closes on M; menu blur 0 -> back to 0, FOV 70; the HUD hidden while open; the map pins show 🍔 ⛽ 🎰 🏦 📰 in their rings, LV tags, SUPPLIER, your plot outlined, the route; LV 10 no longer sits on SLOWFOODS (screenshot).
- **Minimap placement:** (72, 386) 165 x 165, its bottom 10 px above the cash display (72, 561); 0 overlaps with any visible HUD element; the notification stack at (820, 331) 280 x 290 is clear. It overlapped the stack before (screenshot).
- **Guide, real path:** step 1 -> 2 at the SlowFoods door; walking in with the Crowbar drawn started the robbery (`SlowFoodsState` Active, 119 s left, read from the new `LocationState` attributes), step 3, 2 stars; an 8 s register hold, step 4; 253 studs clear, banked 750 -> 2,750, step 5, `GachaFreeRolls` 1; the card "Banked! Your free crate roll is ready." (screenshot). Through the module: a Gas2Go start is ignored; a second bank gives no second roll; the free roll gave a DMR (Epic) at 500 -> 500 cash; the next roll cost 300.
- **Street ATM, real hold:** a 2 s hold then release paid nothing; an 8.7 s hold paid 500 -> 750, 1 star, the prompt off for 297 s. Before the fix nothing paid: the server sees `PromptButtonHoldEnded` just before `Triggered` ([[Luau and Scripting Traps]]).
- **Suites:** city 413 / 413 (407 + 6 new), heist 783 passed, 0 failed (3 `LocationServer` spec failures fixed: the spec loads a parentless copy, so `script.Parent.HeistEvents` was nil); no client errors; no new server errors after the analytics guard.

## Not verified
- **Friends' profile pictures on the map**: needs a friend in the same server (the developer's two-player Start, [[Two-Player Test]]).
- **Touch placement** (minimap top right at 0.6) and phone readability: the device emulator toggle is the developer's ([[Phone Testing]]).
- **Gamepad:** no gamepad key opens the map yet (M and the minimap tap only).
- **Walking a whole route by hand**, and the trail's look from a player's view over a long route.
- The `LogOnboardingFunnelStepEvent` events reach Creator Hub only in a published game.

## Left open
In [[Open Items]]: the two-player friend check, the phone check, a gamepad map key, a walk of a full route by hand.

## Links
[[CrimeLife Game Plan]] · [[City Map and Navigation]] · [[City Map and Plots]] · [[Robbery Heists and Getaway]] · [[Weapon Shop and Upgrades]] · [[Developer Statements]]

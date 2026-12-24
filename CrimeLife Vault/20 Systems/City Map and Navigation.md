---
type: system
tags: [system, map, minimap, routes, onboarding, phase-1]
updated: 2026-12-23
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "[[2026-11-30 Phase 1 First Minute]] (batch note and prompt)", "CrimeLifeRoblox/CityScripts/StarterGui.CityMapGui.CityMapController.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.CityMap.*.luau", "Claude Design canvas 'City Map': https://claude.ai/artifact/CJr5CqvMLZy1QWQmybDXap"]
---

# City Map and Navigation

**Skills:** `roblox-ui`, `roblox-npc-ai` (pathfinding), `roblox-analytics-liveops` (the onboarding funnel)

## What it does
The city map (M or a tap on the minimap), the always-on minimap, routes to a picked place (a line on both maps and a trail on the ground), and the guided first robbery ("FIRST SCORE") that a new player gets on their first join. Built 2026-11-30 as Phase 1 of [[CrimeLife Game Plan]] ([[2026-11-30 Phase 1 First Minute]]). Plots and spawning are in [[City Map and Plots]].

## Where it lives
- `ReplicatedStorage.CityMap.Config` (map square, plot order, robberies and their door markers, street ATM numbers, route numbers, the guide's steps), `ReplicatedStorage.CityMap.MapMath` (pure: projection, footprints, plot pick, route thinning), `ReplicatedStorage.CityMap.Remotes` (`RequestRoute` RemoteFunction, `SkipFirstScore` RemoteEvent).
- `StarterGui.CityMapGui` (the full map: `Panel` with `MapFrame.Art`, `Side` with the robbery `List`, `People` chips; `Templates` pins; the `CityMapController` LocalScript) and `StarterGui.MinimapGui` (`Minimap` with its own `Art`, `You`, `Edge`, `Open`; a `UIScale` named `OptOut` on the ScreenGui and one named `UIScale` on the frame). Both built in Edit by `ServerStorage.BuildScripts.BuildCityMapGui` (re-runnable: `require(game.ServerStorage.BuildScripts.BuildCityMapGui)()`; it keeps the controller).
- Server: `ServerScriptService.CityMap.RouteService` (`FirstScoreService` is retired, in `ServerStorage.CityQuarantine.QuestsScrapped`; [[Quests and Dialogue]]) (and `PlotService`, `StreetATMs`: [[City Map and Plots]]).
- The guide's card: `StarterPlayer.StarterPlayerScripts.QuestTracker` (a `FirstScore` CanvasGroup above the quest rows).
- The robbery state: `ReplicatedStorage.HeistShared.LocationState` attributes, written by `Heist.Services.Net:BroadcastState` ([[Robbery Heists and Getaway]]).
- Mirrors: `CrimeLifeRoblox/CityScripts/*CityMap*.luau`, `...QuestTracker.luau`.

## How it works
- **The art** is the place's own geometry drawn as Frames in 0..1 fractions of one square (`Config.MAP`: X0 -1480, Z0 700, SPAN 3120; north up): `Map.City.Roads` (parts over 150 sq studs; over 200 by 200 = district slabs), the two highways (parts over 400 sq studs, under 6 thick), each building model's bounding footprint, the six plots. 69 roads, 6 districts, 110 highway pieces, 194 buildings (2026-11-30). One art serves the full map (620 px) and the minimap (1,373 px for the whole square, 0.44 px a stud).
- **Pins:** each robbery's pin is its own overhead `StatusBillboard.Badge`, cloned (logo plus ring sprite); the ring follows `LocationState` (`UITheme.Assets.StatusIdle` / `StatusActive` / `StatusCooldown`, as `HeistClient` does for the badge). Quest givers: the text after the dash of their name plate ("LV 10"); the supplier: SUPPLIER. Friends (`Player:IsFriendsWith`): `rbxthumb://type=AvatarHeadShot&id=<userId>&w=48&h=48` at the server's `MapPos` attribute. Tags that collide with a robbery pin or label (or another tag) are nudged down or up in 24 px steps (`declutter`, on open and 6 s after join).
- **Minimap placement:** mouse and gamepad: bottom left, its bottom 10 px above `Custom Inventory.cashDisplay`, at `Custom Inventory.ClusterScale` clamped to 0.75..1; touch (`UserInputService.PreferredInput`): top right at 0.6. Re-placed every 0.25 s. Hidden while any `UI.Panels` panel is open.
- **Routes:** the client sends an id (`robbery:<name>`, `quest:<giver>`, `supplier`); the server resolves it (robbery doors are the `*ExitSpawn` markers), one `Path` per request (radius 2.5, height 5, jump on, climb off, spacing 8), at most one request a second per player, returns `{ id, goal, points, walked }`. The client draws the segments (Frames rotated in the square's fractions), a trail of Beams on `workspace.Terrain` up to 160 studs ahead (redrawn every 0.5 s), and the minimap edge marker; it clears within 30 studs of the goal or on a second tap.
- **The guide:** `firstScoreStep` in the profile; 1 to 4 the step, 5 done, -1 skipped, -2 a profile from before the guide. Steps move on server evidence only: arrival within 110 studs of SlowFoods' anchor; `HeistEvents` "started" / "bag" / "banked" at SlowFoods. Step 5 grants one free Standard roll ([[Weapon Shop and Upgrades]]). While on step 1 the client asks for the SlowFoods route by itself every 5 s at most.

## Extend it
- A new robbery on the map: a `Config.ROBBERIES` row (`name`, `markers`, `door`) and a row in the side list (re-run the build script). Its pin is its badge automatically.
- New map art after map changes: re-run the build script.
- Another guided chain: new `Config` steps and a service shaped like `FirstScoreService`; keep the funnel step numbers sequential.

## Watch out
- `CharacterAdded` fires before the character is in the world; moving it then is undone ([[Physics and Character Traps]]).
- The registers behind counters have no walking path: routes go to doors ([[2026-11-30 Phase 1 First Minute]]).
- `UIScaleController` scales any ScreenGui without a `UIScale` child: keep the `OptOut` scale on `MinimapGui` ([[UI Layout Traps]]).
- The bottom right is the notification stack's (`NotificationController`); nothing else goes there.
- Friend pictures and touch placement are not seen in Play yet ([[Open Items]]).

## The world arrow (2026-11-30)
The Phase 1 ground strip is replaced by OBT's guide beam in lime (`StarterPlayerScripts.GuideArrow`): a glowing line from the upper torso straight to the player attribute `GuidePoint` (the route's goal, set and cleared by `CityMapController`), flowing chevrons, fading ends, a pulsing ring and halo on the ground at the target; hidden within 6 studs and while a panel is open. The map panel pops and fades; the minimap fades out while a panel is up; the pin `Templates` are a hidden Frame; the minimap is authored at its Play place, centred on Plot3. [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]

## Live route (2026-12-01)
The route is drawn from the point you are heading for (`route.next`), plus a head segment from you to it placed every frame; passing a point drops it; 45 studs off the segment you are on asks for a new route (at most every 3 s, `ask(id, true, true)` never clears it). The minimap leaves with the HUD (UI.Panels) and `placeMinimap` waits while `Panels.hudAway()`. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## Minimap rim (2026-12-01)
`placeMinimap` gives the minimap's UIStroke the kit's dark outline at the HUD buttons' weight (`5 x Kit.hudScale() / its UIScale`), square or round. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## History
- 2026-12-23: the City Map Wall in the tycoon shows this map live and opens it (`UI.OpenMap`); a tip shows as +25 % on its robbery. [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]
- 2026-12-01 (evening): minimap rim. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]
- 2026-12-01: phones and tablets: a small round minimap top right, the route's edge marker on the circle; the quest log says what to do when empty. [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]
- 2026-11-30: OBT's arrow in lime replaces the ground trail; pop and fade; templates hidden; Edit place. [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]
- 2026-11-30: built. [[2026-11-30 Phase 1 First Minute]]

## Inner frames and the flicker (2026-12-01 late night)
The right column: `RobberiesWell` and `PeopleWell` (kit Wells, ALWAYS) fill it to the legend; rows 486 x 62; pills share the width (HorizontalFlex Fill). A route redraw now swaps only the lines (`clearLines`): it used to hide the minimap's edge marker, destroy its badge (remade a quarter second later) and set GuidePoint nil and back on every point passed. `resetEdge` runs on a new target or a cleared route. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

## Turf pins with the holder's head (2026-12-08)
`CityMapController`: a claimed turf's pin shows the holder's headshot in a ringed bubble over the tag's left end, green for yours and gold for another player's (`Crew.TurfLook.COLOR`); a gang turf keeps the skull. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

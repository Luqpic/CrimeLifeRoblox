---
type: batch
tags: [batch, world, props, z-fighting, day-night, lighting, admin]
updated: 2026-12-11
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-11 Creator Store Props Z-Fighting Day Night|the prompt]]", "CityMerge/builds/2026-12-11-atmosphere-props-templates.luau", "CityMerge/builds/2026-12-11-atmosphere-2-grime.luau", "CityMerge/builds/2026-12-11-atmosphere-4-street-props.luau", "CityMerge/builds/2026-12-11-atmosphere-5-day-night.luau", "CityMerge/builds/2026-12-11-zfight-fix.luau"]
---

# 2026-12-11 Creator Store Props, Z-Fighting, Day and Night

Place: Crimelife City, local file `Crimelife city.rbxl`, **saved by Claude** (allowed: "Stop Play now", save after each verified part). Never published. The save also holds the driving-polish session's checked vehicle edits (that session agreed).

## Asked for
"The objects you put around the town, ensure to find from creator store, not create it yourself. Also remove the flower pots decoration"; "I notice z-fighting in the map, fix that and ensure it never happens again in the future"; "add a day and night cycle with a GUI of it at the same row as the roblox menu". Picks: pigeons, puddles and kerb props from the Creator Store; living sky; 24 min, short night. [[90 Reference/Original Prompts/Tycoon/2026-12-11 Creator Store Props Z-Fighting Day Night|prompt]]

## What changed
**Creator Store props, no flower pots**
- `ServerStorage.AtmosphereProps` rebuilt from `ServerStorage.AtmosphereStaging` (the raw inserts) by `2026-12-11-atmosphere-props-templates.luau`: scripts, sounds, cameras and AnimationControllers stripped, each model turned to face its LookVector, scaled to real size, pivot at the base centre.
- Kerb props re-placed by part 4 (`look = -out`, wall rays reach 60, buildings only): 145 spots, 183 models: 43 bins, 40 parking meters, 26 hydrants, 13 bike racks, 19 bollard rows of three, 2 vending machines, 2 bus stops. No planters or flower pots anywhere (0 in the world).
- 22 puddles are the Creator Store puddle (SmoothPlastic, reflectance 0.18, never the sky-blue Glass), stepped onto the road so none climbs the kerb.
- Pigeons are two Creator Store models in `ReplicatedStorage.CityLifeAssets`: `PigeonStand` on the ground (pecks by tilting), `PigeonFly` (wings spread) once they scatter. `CityLife` swaps one for the other at take-off.

**Z-fighting: fixed, and guarded**
- `ServerStorage.WorldChecks.ZFight`: `scan(roots)` finds the pairs that can be seen; `fix(pair, quarantine)` mends one. The rule:
  - faces that point the same way and overlap, and either sit exactly together (under 0.005 studs) or are both big (16 square studs or more) and under 0.05 apart;
  - not counted when a solid part covers the shared patch.
- The fix grows the smaller face 0.06 in front of the larger one, at most 0.25 in all. Past that cap it recedes the face 0.06 behind instead. An exact duplicate part goes to `ServerStorage.CityQuarantine.Duplicates`. Every changed part keeps its first Size and CFrame in `ZFightSize` / `ZFightCFrame` (undo).
- The first rule (every face pair under 0.05) found 32,122 pairs. Fixing them by growth cascaded through stacks of thin plates: a pile of 0.033-stud sheets in the Bank grew to 1 stud. So:
  - the 1,831 parts grown past 0.25 were put back;
  - the rule became exact-or-big;
  - covered patches were left out;
  - result: 2,232 → 82 → 0 pairs.
- The last ~30 pairs traded places between thin trims; a settle pass receded them. In all, 18,608 parts changed by at most 0.36 studs (most 0.06 to 0.15), and 33 duplicates were quarantined. Re-run with `CityMerge/builds/2026-12-11-zfight-fix.luau`.
- The gang pad `EnemySpawns.OffenderSpawner` moved back into the brick in Play: `EnemySpawner` puts each pad under its Edit rig (pad top = rig root − 3.2). Its rig was raised 0.07; all six gang pads now sit at the same height in Edit and Play.
- **Guard:** `ServerStorage.UnitTest.Cases.ZFighting_Test`, in every city suite run, in Play:
  - a synthetic stripe on a floor is found and fixed;
  - the whole world (`ZFight.roots()`) must hold 0 pairs.

  Any build that adds a flicker fails the suite with the parts named. The rule note: [[No Coplanar Faces]].

**Day and night**
- `ReplicatedStorage.World.DayCycle`: the clock. A day is 24 minutes: 06:00 to 18:00 takes 16 min, the night 8. Every client works the clock out from `Workspace:GetServerTimeNow()` and `Workspace.DayOffset`, so nothing is sent each frame and all clients agree. `ServerScriptService.DayCycleStart` starts a server at 07:30.
- `StarterPlayerScripts.DayNight` is the single writer of the light while playing:
  - The sun moves (latitude 0) under Roblox's living sky (`Lighting.LivingSky`: 3,000 stars, sun and moon). The painted Honey Sun Sky waits in `ServerStorage.LightingSpares`.
  - Keyframes: night, blue hour, golden sunrise (Edit's own look, read at start), morning, noon, afternoon, golden sunset, blue hour, night. They blend Lighting, Atmosphere, `CinematicGrade`, Bloom, SunRays and Clouds.
  - Rain lies over whatever the hour gives (fades over 6 s); `CityLife` no longer writes the light.
  - Street lamps (336 lights tagged `StreetLamp`, 359 glowing heads `StreetLampGlow`) come on at 18:21 and go off at 05:39. Lamps that stream in take the hour's state.
- `StarterGui.DayClock`: a dark pill in the Roblox top-bar row (`ScreenInsets` TopbarSafeInsets) holding the sun or the moon (Creator Store decals 5012125463 and 5012126128, shown through `rbxthumb`) and the time ("7:57 AM").
- Admin **SKIP TIME** (SERVER tab, owner): jumps everyone to the next sunrise, noon, sunset or midnight. Owner-only actions: 25.

## Decisions
- Kerb props, puddles and pigeons come from the Creator Store, made script-free; the skyline stays self-built (picked).
- The cycle's state is one attribute plus the server clock, not a value sent every frame.
- One writer of the light at runtime (`DayNight`); Edit keeps the golden-hour look as the reference keyframe.
- Night is lit enough to play: characters and trees went black at 0.8 brightness, so night is 1.4 with outdoor ambient (100, 108, 140).
- Z-fighting: the world guard counts only flickers a player can see (exact, or big and close, and not covered); a part never grows past 0.25 studs.

See [[Enemy and World Decisions]].

## Asset sources
All from the Creator Store (World first: nothing in the world fitted). Every model checked script-free after stripping.

| Asset | Asset id |
|---|---|
| Trash can | 135586002829822 |
| Hydrant | 11452670349 |
| Parking meter (`SM_Prop_ParkingMeter_01` of the Polygon City pack; cube3D's 108526530258653 was dropped, an empty frame without its generator scripts) | 14047517631 |
| Bus stop | 12408068940 |
| Bollard ("City Bollard 1") | 115942669533764 |
| Bike rack | 16963566733 |
| Vending machine (its duplicate body mesh removed) | 9554118875 |
| Puddle | 14871452506 |
| Pigeon standing (kyloren1134) | 130289378938249 |
| Pigeon flying (Karimos2111) | 137833851387818 |
| Sun and moon icons (WOOFER137, decals) | 5012125463, 5012126128 |

## Statement check
- "find from creator store, not create it yourself": met for every object placed round the town (props, puddles, pigeons). The grime decals and the skyline silhouettes are still the earlier batch's own (the picker kept the skyline).
- "remove the flower pots": met (0 planters or pots).
- "fix that [z-fighting] and ensure it never happens again": the world reads 0 visible pairs in Edit and in Play; `ZFighting_Test` fails any build that adds one; rule [[No Coplanar Faces]] updated.
- "day and night cycle with a GUI of it at the same row as the roblox menu": met (24-min cycle, lamps, living sky; clock pill in the top-bar row right of Roblox's buttons).
- [[Common Sense Completeness]]: SKIP TIME so admins can test the night; lamps follow streaming; rain at night; the clock shows the moon at night; pigeons shelter from rain.
- [[Design and Asset Workflow]] (World first): the lamps are the city's existing lamps, tagged, not new lights.

## Verified
- Z-fight scan of the whole world: 0 pairs in Edit, 0 in Play (`ZFighting_Test` 2 / 2). The Bank screenshot after the revert looks normal.
- City suite 496 / 496 (fresh Play, temporary Script); heist `RunAll` 788 / 0 (Server). New suites: `DayCycle_Test` 6 / 6, `ZFighting_Test` 2 / 2; `Admin_Test` 27 / 27 (owner-only 25).
- In Play, read back:
  - the pill sits at x 164 (where Roblox's buttons end, `GuiService.TopbarInset`), y 7 to 51 of the 58 px bar;
  - morning: "7:57 AM" with the sun icon, lamps off;
  - midnight: the moon, 104 of 104 streamed lamps lit, 107 heads Neon;
  - 21:00 with rain: brightness 0.77, haze 2.5, cloud cover 0.88, rain emitter 700;
  - SKIP TIME 10:00 PM → 12:00 AM;
  - two pigeon flocks (8 `PigeonStand` models) landed.
- Screenshots: morning; night before and after the brighter night; night in the rain.
- Every changed script byte-matched between the repo and Studio. Workspace parts 109,927 (111,759 at the end of the atmosphere batch).

## Not verified
- On a real phone: the pill against the phone's top bar. The Studio capture does not draw Roblox's own buttons; the inset says the pill starts where they end.
- Two players: each client computes the same clock from the server time (by design; not tried with two clients).
- Every one of the 18,608 changed parts seen by eye: only the Bank and the scan.

## Left open
- [[Open Items]]: look at the day and night on PC and phone (length, night brightness, lamps); say if any part of the city now reads thicker or offset after the z-fight fix (undo per part from its `ZFightSize` / `ZFightCFrame`).
- `ServerStorage.AtmosphereStaging` (the raw Creator Store inserts) stays so the templates build can be re-run.

## Links
[[World Look and Lighting]] · [[Admin Panel]] · [[No Coplanar Faces]] · [[Enemies and Spawner]] · [[Unit Test Runner]] · [[2026-12-11 Map Atmosphere Realism Lively]]

---
type: system
tags: [system, lighting, world, cinematic]
updated: 2026-12-18
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "70 Batches/2026-12-02 Police Squad AI Golden Hour Robbery Triggers.md", "70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle.md", "CityMerge/builds/2026-12-03-interior-lights.luau"]
---

# World Look and Lighting

**Skills:** `roblox-world-building`, `roblox-performance` (load these for work here)

## What it does
The city's look: the golden hour, the film grade, the soft far blur and the interior lights of the robbery places live in Edit. Since 2026-12-11 a 24-minute day and night cycle runs in Play (`StarterPlayerScripts.DayNight`, the single writer of the light at runtime), with Edit's golden hour as its sunrise and sunset keyframe.

## Where it lives
- `Lighting`: `LightingStyle` Realistic, `EnvironmentDiffuseScale` and `EnvironmentSpecularScale` 1 (from 2026-12-11; were 0.55 and 0.75), `ClockTime` 12 at latitude -48 (the low warm sun toward the Honey Sun Sky's painted sun), `Brightness` 3.4, `ColorShift_Top` (1, 0.839, 0.627), `ColorShift_Bottom` (0.14, 0.2, 0.25), `OutdoorAmbient` (0.5, 0.48, 0.49), `Ambient` (0.204, 0.180, 0.204), `ExposureCompensation` 0.1, `ShadowSoftness` 0.18.
- Effects: `SunRays` 0.14; `Atmosphere` density 0.27, haze 1.05; `Bloom` 0.55 / size 30 / threshold 1.15; `CinematicGrade` (ColorCorrection) contrast 0.22, saturation 0.04, brightness 0.01, tint (1, 0.949, 0.886); `DepthOfField` on: far 0.1, near 0, focus 80, in-focus radius 150; `MenuBlur` (made by `MenuFovBlur`, off unless a menu is up).
- Interior lights: `InteriorLights_<Zone>` models under each place (`SlowFoods`, `Gas2Go`, `Bank`, `BankVault`, `NewsStation`, `Map.Robbery.CasinoMain`, `CasinoUnderground`, the Warehouse), built by `CityMerge/builds/2026-12-03-interior-lights.luau`.

## How it works
- Teal and orange: the sun side keeps the warm `ColorShift_Top`; shade (`ColorShift_Bottom`) and sky fill (`OutdoorAmbient`) lean cool; the grade adds contrast and calms the colour.
- The depth of field keeps about 230 studs sharp (fights, streets) and softens only the far city. `DeathScreen` borrows it for the death blur and restores `Enabled`, `FarIntensity` and `InFocusRadius` from what it read at start.
- Interior lights: one tiny invisible part (0.2 studs, no collide, query or touch, no shadow) per PointLight so each streams in with its room (`StreamingEnabled`, target 512). A grid of columns over each place's zone (28 to 40 studs); down each column every visible top surface is a candidate floor, the first visible surface above it its ceiling (6+ studs up, else it is furniture); overlapping spans merge, so each storey under a roof gets one light at min(ceiling - 1.5, floor + 11), range spacing + 4, brightness 0.8 to 1.1, shadows off. Colours per place: SlowFoods warm diner, Gas2Go clean, Bank cool marble, vaults cooler, News Station bright studio, Casino gold and purple, Warehouse dim amber. 179 lights.
- Camera feel (not lighting, listed for the look): `StarterGui.Bobbing Camera` sways on walk, strafe and mouse; Sprint claims FOV + 15 through [[Camera Authority]].

## Extend it
- A new interior: add a row to `PLAN` in the build script (zone or bounding box, home, colours, brightness, spacing, `maxFloor` for floors players never reach), run it in Edit; it clears every `InteriorLights_*` model first.
- Grade knobs: `CinematicGrade.Contrast` and `Saturation`, `ColorShift_Bottom`, `OutdoorAmbient`. Far blur: `DepthOfField.FarIntensity`.

## Watch out
- A column whose top is under open sky skips its first surface (the roof's top), or lights land on roofs. Places whose zone top sits inside the building (the Bank, the vaults, the underground) must not skip it, or their floor is lost.
- A building mesh's bounding box covers its whole interior: use `GetPartsInPart` (exact), not `GetPartBoundsIn*`, to test "inside a wall". [[Physics and Character Traps]]
- The depth of field shows in the Edit viewport too (an aerial view is soft).

## History
- 2026-12-02 night: the fixed golden hour, bloom, sun rays, haze, the grade. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]
- 2026-12-03: interior lights (a mood per place), the stronger grade (teal shade), the soft far blur. [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## The death blur's focus (2026-12-03, round 4)
`DeathScreen` now also tweens `DepthOfField.FocusDistance` (80 in Edit) to 0 and restores it; with the focus left at 80 a death after a run was not blurred. [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]

## Anime VFX from Blender (2026-12-08)
- **Sheets:** `CrimeLifeRoblox/tools/vfx/build_vfx.py` (headless Blender) renders 4x4 flipbooks with a toon material: Explosion, Puff, Impact, Sparkle, Slash, Flame, Ring (`Documents/Roblox/Blender/CrimeLife_VFX/`).
- **`Combat.AnimeFX`:** recipes of sheet layers; `at` (server) drops a tagged, invisible, anchored marker with FX, FXColor, FXSize, FXSeconds, FXAt; `AnimeFXRunner` (client) builds the emitters on it and emits (`Grid4x4`, `OneShot`, LightInfluence 0 for flat anime colour); markers older than their life are skipped. `aura` is a replicated Flame emitter.
- **Extend:** a new effect is a recipe in `AnimeFX.RECIPES`; a new sheet is a `build_vfx.py` effect, uploaded once, its id in `SHEETS`.
- **Turf walls** (`Crew.TurfLook`): Beams with LightEmission, motes from Rei's Particle Pack. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## Far cuts and mesh detail (2026-12-08 late)
- Every MeshPart in the place uses `RenderFidelity` Automatic (34,301 were Precise); 4,210 tiny or invisible parts cast no shadow.
- `StarterPlayerScripts.FarCuts` (client): civilians and traffic cars past 300 studs (170 on touch) hidden with `LocalTransparencyModifier`; on touch also no shadows on props under 4 studs and half the particle rate. Aerial view 2.06 M to 932 k triangles, 1,388 to 908 draw batches. [[70 Batches/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]]

## Map atmosphere: real materials, grime, skyline, props, life, rain (2026-12-11)
From the YorusDevs realism video ([[70 Batches/2026-12-11 Map Atmosphere Realism Lively|2026-12-11 Map Atmosphere Realism Lively]]). Four re-runnable Edit builds in `CityMerge/builds/2026-12-11-atmosphere-*.luau` and one client script.
- **Materials** (`MaterialService.CrimeLifeAtmosphere`): CC0 AmbientCG scans built by `Art/Materials/build_materials.py` (AO baked into colour, OpenGL normal, roughness), uploaded by `upload_materials.py` (`Art/Materials/ids.json`). CL_Asphalt (roads, colour 140 grey), CL_Pavement (footpaths), CL_Concrete (highways, the ground skirt), CL_Plaster / CL_PlasterP (city walls: a bright neutral map the part colour tints, so colours and pattern Textures stay), CL_AsphaltWet (rain, puddles). The robbery places keep their own materials.
- **Grime and puddles** (`Map.Atmosphere.Grime`, `.Puddles`): wall-foot dirt (the fake contact shadow), rain streaks, manholes (14 steaming with `SteamHiss`), road patches, oil, 22 kerb puddles. Invisible carrier parts, nothing collides, queries or touches.
- **Skyline** (`Map.Atmosphere.Skyline`, Persistent): far silhouettes in three rings, a ground skirt round the city and fill strips in the city's empty cells. SLIM on the 194 `Map.City.Buildings` models.
- **Street props** (`Map.Atmosphere.StreetProps`, templates `ServerStorage.AtmosphereProps`): kerb furniture placed by rays and an overlap test. Since 2026-12-11 all Creator Store models, no planters (see below).
- **Billboards:** `LightInfluence` 0.45 and a `ScreenLight_<Face>` SurfaceLight on each screen.
- **`StarterPlayerScripts.CityLife`** (client): dust, leaves and litter round the camera; pigeon flocks that scatter; rain drops, splashes, sound and wet roads while `Workspace.Weather == "Rain"` (set by the admin `weather` action). Since 2026-12-11 the rain's light is `DayNight`'s ([[Admin Panel]]).

### Extend it
- A new material: a `material(...)` line in `build_materials.py`, upload, a row in part 1's `IDS` and `VARIANTS`, rerun part 1.
- A new prop: insert it into `ServerStorage.AtmosphereProps` (check it is script-free), add a weight in part 4, rerun.
- Rain light: `rained()` in `DayNight` (laid over the hour's look).

### Watch out
- A part's `Color` multiplies its MaterialVariant colour map: the roads' "Black" made the asphalt scan near black ([[Tween and Render Traps]]).
- A glossy scan on a wide flat surface mirrors the sky at a low angle (the asphalt read navy until its roughness went 0.52 → 0.9).
- The roads' `NIghtLights` are huge invisible parts at y 14: rays for ground or roofs must skip see-through parts.
- Neon walls ignore light entirely; lit, their colours darken in the shade (the 326 Neon facades were kept Neon, [[Open Items]]).

## Day and night, Creator Store props, z-fighting (2026-12-11)
[[70 Batches/2026-12-11 Creator Store Props Z-Fighting Day Night|2026-12-11 Creator Store Props Z-Fighting Day Night]]
- **The clock:** `ReplicatedStorage.World.DayCycle` (24 min: day 06:00 to 18:00 in 16 min, night in 8). Clients read `Workspace:GetServerTimeNow()` and `Workspace.DayOffset` (a phase); `ServerScriptService.DayCycleStart` starts a server at 07:30; the admin SKIP TIME moves `DayOffset`. Lamps on 18:21 to 05:39.
- **`StarterPlayerScripts.DayNight`** (client), the only runtime writer of `Lighting` (ClockTime, latitude 0, brightness, ambients, colour shifts, environment scales), `Atmosphere`, `CinematicGrade`, `Bloom`, `SunRays` and `Terrain.Clouds`. Keyframes: NIGHT, BLUE, GOLDEN (Edit's look, read at start), MORNING, NOON; smoothstepped. Rain is laid over the hour (`rained`, 6 s fade).
- **Sky:** `Lighting.LivingSky` (a default Sky: sun, moon, 3,000 stars). The painted Honey Sun Sky waits in `ServerStorage.LightingSpares` (move it back to undo).
- **Lamps:** the city's own lamps, tagged by part 5 (`CityMerge/builds/2026-12-11-atmosphere-5-day-night.luau`): lights `StreetLamp` (336), Neon heads `StreetLampGlow` (359, SmoothPlastic by day).
- **Clock:** `StarterGui.DayClock` (TopbarSafeInsets, DisplayOrder 2), a 44 px pill: sun or moon icon (Creator Store decals through `rbxthumb`) and the time.
- **Props:** kerb props, the 22 puddles and the pigeons are Creator Store models (ids in the batch note), templates in `ServerStorage.AtmosphereProps` built from `ServerStorage.AtmosphereStaging`; pigeons in `ReplicatedStorage.CityLifeAssets` (`PigeonStand`, `PigeonFly`). No flower pots or planters.
- **Z-fighting:** 18,608 parts stepped clear (at most 0.36), 33 duplicates quarantined; `ZFighting_Test` guards the world. [[No Coplanar Faces]]

### Watch out
- Any other script that writes `Lighting` in Play fights `DayNight` every frame: extend `DayNight` (a keyframe, an overlay like `rained`) instead.
- The Edit look is the GOLDEN keyframe: changing Edit's lighting changes sunrise and sunset in Play.
- A new lamp needs the tags (`StreetLamp` on its light, `StreetLampGlow` on its Neon head) or it stays on all day.

## Street originals (2026-12-11, later)
The kerb `Hydrant` and `TrashCan` are copies of the map's own `FireHydrant` and `BinDesign_1` (69 swapped; templates in `ServerStorage.AtmosphereProps`, attribute `Original`; `CityMerge/builds/2026-12-11-street-originals.luau`). A Bank ceiling slab left 0.005 from its neighbour by the z-fight sweep was set back to its original bottom (attribute `Why`); world scan 0 pairs. [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## 2026-12-18: world level of detail (optimisation)
- **Edit pass** (`tools/optimise/shadow_fidelity_lod.luau`, UNDO flag): small or thin visible parts cast no shadow (attribute `ShadowLOD`; 22,769 parts, casters 46,600 to 23,831); Precise meshes and unions Automatic (`FidelityLOD`, 198). Characters untouched. New props: set CastShadow off on small parts or rerun the pass.
- **`StarterPlayerScripts.WorldLOD`:** map lights farther than 160 studs from the camera get Range 0 on this screen, back within 160 with a 0.5 s brightness fade (not alarm lights with `DefaultBrightness`); `Enabled` is never written (the server's alarms keep their state). Characters past 90 studs cast no shadow on this screen. Far characters' animation: Roblox's ClientAnimatorThrottling. [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

---
type: batch
tags: [batch, lighting, night, day-night, neon, admin, z-fighting, slim, streaming]
updated: 2026-12-19
sources: ["The developer's request, 2026-12-18 night: [[90 Reference/Original Prompts/Tycoon/2026-12-18 Neon Night Ambience Revamp|prompt]]", "CityMerge/builds/2026-12-18-neon-night.luau", "CityMerge/builds/2026-12-18-zfight-far.luau", "CityScripts/StarterPlayer.StarterPlayerScripts.DayNight.luau", "CityScripts/StarterPlayer.StarterPlayerScripts.WorldLOD.luau", "CityScripts/ServerStorage.WorldChecks.ZFight.luau"]
---

# 2026-12-18 Neon Night Ambience Revamp

Place: the local file `Roblox Games/Crimelife city .rbxl` (Studio "Crimelife city .rbxl", id 93f1d95e). **Saved by Claude** after the verified parts (picker "Yes, save after each part"). Never published.

## Asked for
- "Research how neon vibrant nights look like", with three references: a stylised purple night, a cyberpunk city and a painted neon street. Then the pasted brief "NIGHTLIFE AMBIENCE REVAMP — NEON CITY ATMOSPHERE", verbatim in the prompt note:
  - A deep purple and indigo sky, never black and never cartoonish.
  - Purple and indigo ambient light, cyan and blue on the architecture, magenta and pink accents, warm amber windows and a little red. "Do not let the entire map become purple", and roads stay readable.
  - Warmly lit windows that vary between buildings, distinctive landmarks, controlled bloom.
  - "**DO NOT BUILD NEW LIGHTS.**"
  - "Do not break or compromise daytime visuals", no duplicated lighting controllers, no heavy per-frame work, no unrelated changes.
  - "Ensure tehre's a night toggle in admin for testing purposes".
- Mid-batch: "I notice the buildings have some z-fighting".
- Pickers:
  - Facades: "Mix: neon landmarks + lit windows".
  - Sky: "Purple glow on the living sky".
  - Admin: "Jump to midnight only".
  - Save: "Yes, save after each part".
  - Far buildings (asked once SLIM showed up): "Mix everywhere, kept loaded".

## What changed

### The night look (`StarterPlayerScripts.DayNight`, still the only runtime writer of the light)
- **NIGHT keyframe:**
  - Brightness 1.25, exposure 0.4.
  - Lilac moonlit outdoor ambient (112, 102, 142) and ambient (70, 62, 92).
  - Atmosphere colour (150, 72, 168), decay (22, 16, 62) and haze 2.2, so the sky glows violet and magenta at the skyline over an indigo top.
  - Purple clouds (132, 86, 200).
  - Diffuse 0.45, which keeps the sky's purple fill off the streets.
  - A slightly vivid grade.
  - Bloom 0.9 at size 24, threshold 0.95.
- **BLUE (the twilight):** leans violet and pink, bridging the golden hour and the night.
- **Bloom blending:** bloom size and threshold now blend between keyframes too. NOON copies GOLDEN's bloom, so the day is unchanged.
- **Lamp heads:** take their `LitColor` while lit and their `DayColor` by day.
- **NightSwap:** a new section, tag `NightSwap`.
  - Every tagged part or Texture carries `Night*` and `Day*` values (material, colour, transparency) and `NightOrder`.
  - Buildings fall into 8 groups. They light up one after another from 18:06 to 19:18 and go dark from 04:54 to 05:42.
  - Only a group whose state changes is walked: a few hundred instances, twice a day. An instance that streams in takes its group's state.

### The buildings at night (`CityMerge/builds/2026-12-18-neon-night.luau`, Edit, re-runnable, UNDO flag)
No new lights and no new parts: the build only gives existing parts, Textures and lights their night values. It first undoes everything it set before.
- **Building roles.** Each building (LowerCity, UpperCity, Hood) gets a role from a hash of its position:
  - **Landmark:** a third of the neon buildings. They stay full Neon all night.
  - **Lit:** the neon walls go SmoothPlastic at half their colour, so warm window Textures glow against a dark wall. Pattern Textures take an accent at a soft glow.
  - **Plain** (no neon): window Textures glow. With no windows, the horizontal ledges glow as light bands.
  - **Dark:** 1 in 10 of the rest, an empty block with dimmed walls, for contrast.
- **Colour schemes:** warm amber 34 %, golden 20 %, cyan 20 %, magenta 16 %, violet 10 %.
  - Window Textures: colour × 2.2 (above 1 glows) at transparency 0.25 at most.
  - Accent Textures: × 2.0 at 0.35.
- **Counts (last run):** 195 buildings (landmark 50, lit 72, plain 56, dark 17). 240 neon walls, 1,692 Textures and 421 ledges tagged.
- **Far buildings:** 139 buildings that change at night are `LevelOfDetail` Disabled and `ModelStreamingMode` Persistent, marked with attribute `NightSlimOff`. The landmarks keep SLIM. The undo restores both settings.
- **Road light planes:** the 23 `Map.City.Roads.NIghtLights` SurfaceLights, which the map shipped switched off, are tagged `StreetLamp`, so they come on with the lamps.
  - Brightness 0.9, range 22.
  - Colour by district: Hood magenta, north blue, downtown cyan, the rest violet.
- **Lamps:** the 336 `StreetLamp` lights are warm sodium (255, 186, 116). Their heads get `LitColor` (255, 210, 150).

### `StarterPlayerScripts.WorldLOD`
- A light's distance is now measured from the nearest point of its part, not the part's centre. The road planes are hundreds of studs long, so measured from the centre they went dark while you stood on them.

### Admin NIGHT
- `night` (owner role) in `Admin.Actions` sets `Workspace.DayOffset` so every clock reads midnight, and answers "Time: 12:00 AM.".
- The button `Pages.SERVER.Night` sits in one row with SKIP TIME and RAIN: (308, 94), (411, 94) and (514, 94), each 94 × 28. The same positions are in `CityMerge/builds/2026-11-20-admin-panel-gui.luau`.
- `Admin_Test`: 26 owner-only actions, and the case "night puts every clock at midnight".

### Z-fighting from afar (the developer: "I notice the buildings have some z-fighting")
- **Cause:** the 2026-12-11 fix stepped faces 0.06 apart. That holds up close, but slab edges, trim bands and roof caps 0.06 off a wall still flicker a few hundred studs away. A scan at 0.19 found 2,854 pairs on the buildings, 816 on the skyline blocks, and 6,111 world-wide.
- **`ServerStorage.WorldChecks.ZFight`:**
  - `FAR_GAP` 0.19 and `farRoots()` (the city's buildings and `Map.Atmosphere.Skyline`).
  - `scan(roots, yieldEvery, gap)` and `fix(pair, quarantine, gap)` take an optional gap.
  - `MAX_GROW` 0.25 to 0.5.
  - The near rule (`GAP` 0.05) is unchanged for the rest of the world.
- **The fix:** `CityMerge/builds/2026-12-18-zfight-far.luau`, one call per pass, with a `settle` mode for pairs that trade places.
  - Far pairs per pass: 3,584, 1,693, 420, 191, 143, then stalled near 130.
  - Settle passes: 125, 73, 27, 6, 2, 0.
  - 7 building bottoms on ground slabs were then fixed under the near rule. That left 6 far pairs on the RestrictedArea blockers, settled in 2 passes.
  - End state: far 0 and world 0.
  - Parts carrying `ZFightSize` (the undo) went from 18,608 to 18,964: 3,395 on the buildings and 494 on the skyline. The largest change on one axis is 0.50 studs. No duplicates.
- **`ZFighting_Test`:** two new cases.
  - The far rule catches big plates 0.06 apart, and its fix stands them 0.2 clear.
  - No pair on the buildings or the skyline is under 0.19.
- **A dropped first try:** my first pass was a separate script that moved faces without rescanning. It left 4 exactly flush faces on Hood Building_4 and duplicated the module. It was reverted (527 parts) and deleted, and the fix was moved into the module.

## Decisions
- The far buildings get "Mix everywhere, kept loaded": SLIM off and Persistent only on buildings that change at night. Landmarks keep SLIM.
- Buildings and the skyline are held to 0.2 studs. The rest of the world stays at 0.06, which is enough up close.
- Lit neon walls go matte and dark at night, so the windows read. Full neon is kept for the landmarks.
- In [[Enemy and World Decisions]].

## Asset sources
None new. Every change is to the map's own parts, Textures and lights: the 23 road planes the map already had, the 336 lamps and the window Textures. No light, part or asset was added.

## Statement check
- "DO NOT BUILD NEW LIGHTS": met. 0 lights created. The 23 road planes and 336 lamps are the map's own.
- Sky "deep-purple / indigo ... not completely black ... avoid cartoonish": met in Play; the developer has not yet seen it.
- "Do not let the entire map become purple" and "roads must remain readable": met in street and spawn views. The Hood's magenta road wash is strong: left open.
- "Do not break or compromise daytime visuals": met. At noon, 0 of 2,353 tagged items differ from their day values, 0 lamps are on and the light matches GOLDEN and NOON.
- "Avoid conflicting scripts or duplicated lighting controllers": met. `DayNight` is still the only writer, and the z-fight fix lives in the existing module.
- "no heavy per-frame updates": met. Facades switch per group (8 steps at dusk and 8 at dawn). The 10 Hz blend is unchanged.
- "a night toggle in admin": met. NIGHT on the SERVER tab, clicked with the mouse in Play.
- "I notice the buildings have some z-fighting": met by measurement (0 pairs under 0.19) and an Edit view. Not re-checked in a far night view in Play.
- [[No Coplanar Faces]]: the guard now holds two rules.

## Verified
- **Night, street view in Play** (SLIM off, Persistent): 2,341 / 2,341 tagged items in night state. Draw calls 433 and 196 k triangles, against 485 and 299 k with SLIM on before. Characters readable.
- **Night at camera home:** 798 draw calls, 462 k triangles, render CPU 22.9 ms (Studio). The whole city is filled.
- **Dusk 18.8:** 1,228 items lit and 1,113 still in day state, 120 lamps on: the stagger works. **Dawn 6.25:** 0 lit, 0 lamps.
- **Noon:** brightness 3.00, exposure 0, bloom 0.45 / 30 / 1.15. Matches the look from before.
- **Admin:** F2, SERVER, NIGHT by mouse. The clock reads 12:03 AM; the log line is "night Time: 12:00 AM.".
- **Z-fight:** far scan 0 and world scan 0, and the build file re-runs to "far 0, world 0". An Edit view of a street shows clean slab bands.
- **Tests:**
  - City suite 561 / 561, from a temporary Script in Play (removed before saving).
  - Heist `RunAll` 791 / 0.
- **Mirrors:** 7 scripts extracted from the saved file, with lengths and checksums equal to Studio: DayNight, WorldLOD (new), Admin.Actions, AdminPanelController, Admin_Test, ZFight, ZFighting_Test.

## Not verified
- **Phone layout of the NIGHT row.** Studio's device toggle is the developer's to press. The button shares its row and size with SKIP TIME and RAIN.
- **Phone frame rate at night**, with 139 Persistent buildings.
- **A far night view after the z-fight fix.**
- **Two players.** The night is client-side from the shared clock, so it should match on both.

## Left open
- The plot pads (bright blue Plastic) glare at night. They are pre-existing and were not touched (no unrelated changes).
- The Hood's magenta road wash may be too strong: `HOOD` brightness in the build.
- 9 building pairs that are only partly covered were left by the first try. The module's rule does not count them.
- A placeholder billboard reading "[W: 2500px ...] Billboard Style" in the city.
- **Re-running `neon-night.luau` re-picks roles for any building that moved.** The hash uses the bounding-box centre, and the z-fight fix moved some parts after the last run. The current state is the one checked in Play.

## Links
[[World Look and Lighting]] · [[Admin Panel]] · [[No Coplanar Faces]] · [[Tween and Render Traps]] · [[Enemy and World Decisions]] · [[Open Items]] · [[Developer Statements]]

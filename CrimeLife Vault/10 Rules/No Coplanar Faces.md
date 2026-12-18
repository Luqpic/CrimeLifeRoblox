---
type: rule
tags: [rule, building, z-fighting]
updated: 2026-12-19
sources: ["developer message 2026-12-18: [[90 Reference/Original Prompts/Tycoon/2026-12-18 Neon Night Ambience Revamp|the prompt]]", "developer message 2026-12-05 evening: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build|the prompt]]", "developer message 2026-12-11: [[90 Reference/Original Prompts/Tycoon/2026-12-11 Creator Store Props Z-Fighting Day Night|the prompt]]", "CrimeLifeRoblox/CityScripts/ServerStorage.BuildTools.ZFightCheck.luau", "CrimeLifeRoblox/CityScripts/ServerStorage.WorldChecks.ZFight.luau", "CrimeLifeRoblox/CityScripts/ServerStorage.UnitTest.Cases.ZFighting_Test.luau"]
---

# No Coplanar Faces

## Rule
No two visible faces of a build lie in one plane where they overlap. Where parts meet, make them different sizes or step one face clear by **at least 0.06 studs** (a floor 0.06 over the room's floor, a trim 0.06 out from its wall, a side 0.1 shorter than the panel it meets). Run the checker on every new or changed build before calling it done, and put the check at the end of the build file so a re-run reports it. **Buildings and the skyline (anything seen from a few hundred studs): at least 0.2 studs** (2026-12-18). The whole world must pass `ZFighting_Test` (every city suite run).

## Why
Developer, 2026-12-05 evening: "There were z-fighting in the elevator models you created, fix this and ensure no builds have this issue in the future". The lift cabs had 46 flickering face pairs (sides flush with the floor's underside 0.01 apart, the floor flush with the room's floor, indicators flush on the walls).

Developer, 2026-12-11: "I notice z-fighting in the map, fix that and ensure it never happens again in the future". The city held 32,122 face pairs under 0.05 apart (most from the imported map); 18,608 parts were stepped, and the world is now guarded by a test.

Developer, 2026-12-18: "I notice the buildings have some z-fighting". The 0.06 steps still flickered on buildings from afar (2,854 pairs under 0.19 on the buildings, 816 on the skyline); both are now held to 0.2. [[70 Batches/2026-12-18 Neon Night Ambience Revamp|2026-12-18 Neon Night Ambience Revamp]]

## How to apply
- Studio command bar or the MCP's `execute_luau` (Edit):
  `local Z = require(game.ServerStorage.BuildTools.ZFightCheck); print(Z.text(Z.scan(workspace.Lifts)))`
  It scans every visible block under the root against every visible block near it (its own build and the world round it); "no coplanar faces" is the pass. Options: `tolerance` (studs, default 0.02), `minArea` (default 0.01).
- Blocks only: wedges' slopes, meshes and unions are not checked; look at those in a screenshot from close up.
- Faces 0.01 apart still flicker at a distance; on big faces 0.03 flickers too from a few hundred studs (2026-12-11), so step 0.06.
- **The whole world** (2026-12-11): `ServerStorage.WorldChecks.ZFight.scan(ZFight.roots())` lists the pairs a player can see: faces that point the same way and overlap, either exactly together (under 0.005) or both big (16 square studs or more) and under 0.05 apart, and not covered by a third solid part. `ServerStorage.UnitTest.Cases.ZFighting_Test` asserts 0 in every city suite run (in Play) and names the parts when it fails. `ZFight.fix(pair, quarantine)` steps the smaller face 0.06 out (at most 0.25 in all, else 0.06 behind); re-run `CityMerge/builds/2026-12-11-zfight-fix.luau` pass by pass (one or two passes a call: a long call drops the MCP link). Undo a part from its `ZFightSize` / `ZFightCFrame` attributes.
- **From afar (2026-12-18):** `ZFight.farRoots()` (Map.City.Buildings, Map.Atmosphere.Skyline) are scanned with `ZFight.FAR_GAP` (0.19): `scan(ZFight.farRoots(), n, ZFight.FAR_GAP)`, `fix(pair, q, ZFight.FAR_GAP)` steps 0.2 (`MAX_GROW` 0.5). `CityMerge/builds/2026-12-18-zfight-far.luau` runs both rules a pass a call, with a `settle` mode for pairs that trade places; `ZFighting_Test` checks both rules.
- **Never grow every layer of a stack:** stepping each face of a pile of thin plates in turn pushes the pile apart until a 0.033 sheet is 1 stud thick. Cap the growth and recede instead.
- **Pads under Edit rigs** (gang pads, heist NPC spawners) are moved under their rig in Play: fix such a pad by moving its rig.
- Two tools: `BuildTools.ZFightCheck` for one new build against its surroundings (strict, every face within 0.02); `WorldChecks.ZFight` and its test for the whole world.
- Related: [[Building Rules]], [[Verify in Edit and by Screenshot]], [[Common Sense Completeness]].

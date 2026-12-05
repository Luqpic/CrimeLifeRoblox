---
type: rule
tags: [rule, building, z-fighting]
updated: 2026-12-06
sources: ["developer message 2026-12-05 evening: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build|the prompt]]", "CrimeLifeRoblox/CityScripts/ServerStorage.BuildTools.ZFightCheck.luau"]
---

# No Coplanar Faces

## Rule
No two visible faces of a build lie in one plane where they overlap. Where parts meet, make them different sizes or step one face clear by at least 0.03 studs (a floor 0.03 over the room's floor, a trim 0.05 out from its wall, a side 0.1 shorter than the panel it meets). Run the checker on every new or changed build before calling it done, and put the check at the end of the build file so a re-run reports it.

## Why
Developer, 2026-12-05 evening: "There were z-fighting in the elevator models you created, fix this and ensure no builds have this issue in the future". The lift cabs had 46 flickering face pairs (sides flush with the floor's underside 0.01 apart, the floor flush with the room's floor, indicators flush on the walls).

## How to apply
- Studio command bar or the MCP's `execute_luau` (Edit):
  `local Z = require(game.ServerStorage.BuildTools.ZFightCheck); print(Z.text(Z.scan(workspace.Lifts)))`
  It scans every visible block under the root against every visible block near it (its own build and the world round it); "no coplanar faces" is the pass. Options: `tolerance` (studs, default 0.02), `minArea` (default 0.01).
- Blocks only: wedges' slopes, meshes and unions are not checked; look at those in a screenshot from close up.
- Faces 0.01 apart still flicker at a distance; 0.03 is the smallest step that does not.
- Related: [[Building Rules]], [[Verify in Edit and by Screenshot]], [[Common Sense Completeness]].

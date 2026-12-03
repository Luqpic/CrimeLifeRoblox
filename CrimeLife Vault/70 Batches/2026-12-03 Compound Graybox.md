---
type: batch
tags: [batch, tycoon, building, graybox]
updated: 2026-12-03
sources: ["CrimeLifeRoblox/docs/crimelife-compound-plan.html", "CrimeLifeRoblox/tools/graybox/gen.js", "CrimeLife Vault/90 Reference/Original Prompts/Tycoon/2026-11-17 Compound Floor Plan.md"]
---

# 2026-12-03 Compound Graybox

## Asked for

"Connect to my place1, build the graybox following the exact same measurement according to the artifact of the floor plan of the building. Ensure to color code all of them." Earlier the same day, for the builder: a numbered room list for labelling the grey box (28 enclosed rooms), the measurements rule (shell and room zones exact, interiors free), and one isometric Google Flow prompt per room (`CrimeLifeRoblox/docs/compound-views/flow-room-prompts.md`).

## What changed

- **Place1** (a blank, unsaved Studio place, not the City): `Workspace.CompoundGraybox`, 575 parts, built from the plan's own room data (`SHEETS` in `docs/crimelife-compound-plan.html`) by `CrimeLifeRoblox/tools/graybox/gen.js`, so every footprint is the plan's.
- **Mapping:** plan (x, z) → world (x − 180.5, Y, z − 150): the plot is centred on the origin, north is −Z, and Y is the plan's Y (bunker −24, ground 0, upper 20, roof 40, parapet 44).
- **Layout:** one Folder per level (`Site`, `B1 Bunker`, `G Ground`, `F2 Upper`, `Roof`) and one Model per room. Each room Model has a 1-stud floor slab under its level, 0.5-thick walls inside its outline (two rooms make one 1-stud partition), and door gaps from the plan's doors (10 tall, roll-ups 14) with lintels above. Each room has a floor label with its name and size, and the attributes `Kind`, `Level`, `X`, `Z` and `Size`. The cut corner, the yard octagon and the roof slabs are built from wedge triangles.
- **Colour code:** walls and floors take the room's kind: money green, social pink, weapons red, executive blue, vehicles teal, security orange, utility tan, circulation light grey, core slate, towers dark slate, outdoor grass, road asphalt, spare white. There are also yellow fixture markers (droppers, presses, furnaces, fight pit), black conveyors and a cyan spawn pad. A `Legend` board south of the plot holds the key.
- **Site:** a blue plot plate with the bunker footprint cut out, the perimeter wall (2 thick, 16 tall, gate x 268–300), towers T1–T3 (48), the Watchtower (60, F2 deck and skybridge door), the gatehouse, lanes, parking and the front walk. **Upper floor:** a 3.5-high railing round the yard on the gallery. **Roof:** a 4-high parapet on the building outline and on the edge of the roof opening over the gallery (x 56–216, z 80–228). Follow-up: the first build ran the inner roof parapet round the yard octagon. The roof does not reach the yard there, because the plan leaves the whole gallery ring open to the sky, so that railing floated over the gallery. It was moved to the real roof edge. The skybridge is covered.
- Follow-up: every yellow fixture marker (79: Site 9, bunker 15, ground 30, upper 17, roof 8) carries a `MarkerLabel` child, a see-through part with dark text on top showing the marker's name. Text runs along the marker's long side and reads north-up on wide markers. These labels were added in Studio only, not by `gen.js`. Next follow-up: the yellow markers became 4-stud blocks (the fight pit 1.5), as in the plan's 3D view, at Transparency 0.5, with each label on the block's new top. They keep CanCollide off.
- Follow-up (the developer, asking for an entrance in front of the front walk so players can leave easily): a 24-wide **walk-in entrance** in the south perimeter wall at X 118–142, in line with the Reception doors. It was added to the plan too: the S-00 wall line, the ENTRANCE label, the 3D wall, the perimeter row, the Front walk note and stage 8. The standalone HTML, the PDF (still 15 pages, checked on page 4) and the artifact (version 10) were all updated. The graybox wall was split the same way, with a front-walk strip through the opening and the colour key board moved east out of the path.
- The default Baseplate first went down to a top of Y −26, so it no longer buried the bunker. Players could not walk out that way (a 26-stud drop), so it is now four slabs with their tops at Y −0.15: street level everywhere except the bunker footprint (plan x 4–216, z 80–228). The SpawnLocation sits on the plan's spawn pad.
- No change to the City place, the plan, the PDF or the artifact.

## Decisions

- The walls sit inside each room's outline, so the outline (the plan's measurement) is exact and the clear interior is 0.5 smaller on each side. Claude's call, so the builder can read every room's size off the floor.

## Statement check

- "exact same measurement": met. A read-back of all 47 room models against the plan's X/Z ranges gave 47 / 47. The angled rooms were checked by vertices and floor area: Showroom and Meeting Office 3008 (52 × 80 minus the 48 × 48 cut), Yard 14048, Roof Terrace 16008, Service roof 21496.
- "color code all of them": met. Every room takes its plan kind colour, with a legend board.

## Verified

- Read-back as above. Screenshots: top view of each level (roof and upper hidden for the ground, ground hidden for the bunker) and an isometric view. Every label reads north-up.

## Not verified

- Not walked in play mode. Doorways and stairs are not tested for player fit. The core has no stairs yet, only the stair and lift markers.
- **Place1 is not saved.** It has no file, so the graybox is lost if Studio closes before the developer saves it (File → Save to File).

## Left open

- Save Place1, and send it to the builder as an `.rbxl` file or a team-create place.
- The 4th-tower question (see Open Items) still stands. The graybox follows the plan, with three corner towers.

## Links

[[Compound Floor Plan]] · [[2026-11-17 Compound Floor Plan]] · [[Batch Log]] · [[Open Items]]

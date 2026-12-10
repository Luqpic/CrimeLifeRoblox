---
type: batch
tags: [batch, vehicles, art]
updated: 2026-12-11
sources: ["Art/Cars/Blueprints/gen_car.py", "Art/Cars/Sculta/to_fbx.py", "Art/Cars/rig_cars.luau", "Art/Cars/car_review_lowpoly_prompts.txt", "the developer's messages, 2026-12-11"]
---

# 2026-12-11 Low-Poly Car Fleet From Design Review

## Asked for
- The developer's "CAR DESIGN REVIEW + LOW-POLY GOOGLE FLOW PROMPTS" (kept in `Art/Cars/car_review_lowpoly_prompts.txt`): one body shell with big flat faces, no door seams or panel gaps; one soft chamfer the same on every car; flat shading; bumpers moulded in; details as flat coloured shapes, not geometry; grilles of 2 or 3 thick slats; lights as big flat glowing shapes; 300-1,200 body triangles and 100-200 a wheel; bigger wheels that fill the arches; no floating, bolted-on or thin flickering parts; glass without interior clutter. Per car: the muscle car's scoop in body colour, the supercar's wing on thick fins, the van's rack as thick bars, the tow truck's boom and hook thicker, the unmarked car's giveaway lights in its grille, the ambulance stripe straight.
- Pickers: fix all 19 now, re-trace when the Flow sheets come; the review's low-poly look; keep current colours; add the luxury sedan.
- Mid-build, the off-roader: "it has double lights. Please rework teh textures in here". [[90 Reference/Original Prompts/Cars/2026-12-11 Car Design Review Low-Poly|2026-12-11 Car Design Review Low-Poly]]

## What changed
- **A low-poly mode in `gen_car.py`** (`CAR_STYLE=low`, the default; `CAR_STYLE=detailed` rebuilds the 2026-12-10 look). The silhouettes are opened and simplified (a jagged traced underside no longer hangs spikes under the sills). The raised panels, stacked bumper skins, lamp pockets and lenses, handles, exhausts and the underside shave are gone.
- **Details painted flat** (`low_assembly`): a 0.03 cut-in whose floor takes the colour (0.05 for plates and trim over a band): the dark lower band round both ends to the arches (silver on the luxury car), plates, police door panels, the ambulance's one straight red stripe, the luxury car's silver belt line.
- **Lamps are glowing panels**, their own parts `LampHead` and `LampTail` (Neon in the rig; no housing, lens or fog lamp). Each panel stays on its own face: run to the car's end it also lay on a bumper's sloping top in front of the lamp, the off-roader's "double lights". `to_fbx.py` also keeps only the biggest piece of a panel where two overlap seen from the end. The off-roader's drawn wing flares no longer read as spikes beside the hood.
- **Grilles**: a dark recess with 2 thick bars (3 vertical ones on the luxury car).
- **Wheels 8 % bigger**, filling the arches; the wheel is about 180 triangles (12-sided tyre, one chamfer, the rim a shallow pocket, a hub).
- **Finish in `to_fbx.py`**: coplanar boolean fans merged, one soft 0.08 chamfer on the body colour's own corners (Blender, clamped per edge), triangulated, flat shading on every part.
- **Per car**: the muscle car's scoop in body colour; the supercar's wing on two thick body-colour fins; the van's drawn rack cut off and a low rack of two rails and three bars put on; the tow boom 0.7 and hook 0.35 thick; the unmarked car's red and blue lights in its grille (`LightRed` / `LightBlue`, so the rig makes a `LightBar`: the siren flashes them and `PoliceCars.dress` no longer adds a roof pair); mirrors one chunky block on a stalk through its centre.
- **Simple insides**: a bench a row and a plain dash; the glass stays see-through (0.6) so the crew shows.
- **New car: Executive Sedan** (`Luxury`), from the unmarked sheet: wine red, a tall grille of three thick vertical bars, wide slim headlights, silver bumper band and belt line. 45,000 in the garage (order 13, between the Mobster Muscle and the Stretch Limo; the three after it moved down one). Tune 100 / 46 / 1.4 / 30. Palette `Factory_Luxury` 92001378005560.
- Uploads: two rounds (the second after the double-lights fix); the replaced ids are in `Art/Cars/ids_replaced.json` (`@2026-12-10`, `@2026-12-11a`).

## Decisions
- Picked: the low-poly look, current colours kept, the luxury sedan added; the review's stripes and checker bands not added.
- Claude's calls: the chamfer is Blender's (Sculta clamps one width for the whole body, 0.12 became 0.002); the cabin stays hollow (bodies come out at 1,360-2,690 triangles, above the review's 1,200, because of the cabin and the chamfer); the luxury car is the Executive Sedan at 45,000.

## Asset sources
Every body is built from the developer's own blueprint sheets in Sculta and Blender (no Creator Store parts). Uploaded to the group's inventory through Open Cloud.

## Statement check
- One shell, flat faces, no seams: met (no panels, handles or skins left).
- One chamfer, same size: met (0.08 on every car).
- Bumpers moulded, details flat: met.
- 2 or 3 thick slats: met.
- Big flat glowing lights: met (Neon panels).
- 300-1,200 body triangles: **not met**, 1,362 (coupe) to 2,686 (police SUV); wheels about 180, met.
- Bigger wheels filling the arches: met.
- No floating or thin parts: met (every car "dropped 0 loose shells"; mirrors, boom, hook and racks thickened).
- Glass without clutter: met (benches and a plain dash).
- Keep current colours: met.
- "It has double lights": met (one pair; checked in Studio from the same angle).

## Verified
- All 20 rigs build; each Catalog row (16) has its rig, stock rim and factory palette.
- Studio lineup on a test plate: lamps, grilles and wheels read from the front, the three-quarter and behind; the off-roader from the developer's angle shows one pair of lamps.
- Driving in Play on a straight road: Cruiser 0 to 73 studs/s in 2.8 s, Executive Sedan 94 of 100, Ridge Runner 88 of 88, Box Truck 59 of 70 in 3.5 s, all upright. A first sedan run flipped after hitting a traffic car at 64 studs/s (a clear road: none).
- Place saved to the local file, never published; camera home.

## Not verified
- The other 16 cars were not driven this batch (same chassis and tune; only the wheel radius changed).
- Phones: no device test (no GUI changed).
- The luxury palette was still "Reviewing" at upload; the rig uses it (check it loads).

## Left open
- The Box Truck bobs as it is unanchored and hops a little at launch (it tipped about 18° for a moment, never over).
- The review's triangle budget (300-1,200): only reachable without the hollow cabin; say if it matters more than seeing the crew.
- When the Flow turnaround sheets come: trace them for the new shapes (the pick lists stay).
- Motorcycles still deferred.

## Links
[[Vehicles and Garage]] · [[Traffic and Police Cars]] · [[Vehicle and Traffic Decisions]] · [[Sound and Asset Traps]] · [[2026-12-10 Sculta Car Fleet From Blueprints]]

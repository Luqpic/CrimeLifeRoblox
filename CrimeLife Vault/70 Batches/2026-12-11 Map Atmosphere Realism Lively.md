---
type: batch
tags: [batch, world, lighting, atmosphere, audio, admin]
updated: 2026-12-11
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-11 Map Atmosphere Realism Lively|2026-12-11 Map Atmosphere Realism Lively]]", "CityMerge/builds/2026-12-11-atmosphere-1-light-materials.luau", "CityMerge/builds/2026-12-11-atmosphere-2-grime.luau", "CityMerge/builds/2026-12-11-atmosphere-3-skyline.luau", "CityMerge/builds/2026-12-11-atmosphere-4-street-props.luau", "Art/Materials/build_materials.py"]
---

# 2026-12-11 Map Atmosphere Realism Lively

## Asked for
"Watch this video and implement the advice on to our map, I want the map to feel realism and lively" (YorusDevs, "Make the most REALISTIC Roblox games with AI", 27 steps; summary in [[90 Reference/Original Prompts/Tycoon/2026-12-11 Map Atmosphere Realism Lively|the prompt note]]). Picks: real walls, keep the colours; all four lively extras (dust and leaves, street props, birds and steam, rain switch); dry with a few puddles; wait for the other Claude session's Play to end, then build to the end while the developer sleeps (no save).

## What changed
The video's steps mapped to the city (step numbers are the video's):
- **5 Environment light:** `EnvironmentDiffuseScale` 0.55 → 1, `EnvironmentSpecularScale` 0.75 → 1.
- **2 to 7 Real scans:** CC0 AmbientCG scans (`Art/Materials/build_materials.py`: colour with its AO baked in, OpenGL normal, roughness; 1K) as MaterialVariants in `MaterialService.CrimeLifeAtmosphere`: **CL_Asphalt** (Asphalt031, roughness ×1.75: the scan at 0.52 mirrored the blue sky navy at a low angle) on all 82 road parts, **CL_Pavement** (PavingStones136) on the 950 footpath parts, **CL_Concrete** (Concrete048) on the 1,493 highway parts, **CL_Plaster** / **CL_PlasterP** (Plaster001, a bright neutral grey map the part colour tints) on 6,548 + 130 city building walls, so every building keeps its colour and its pattern Textures. **CL_AsphaltWet** (Asphalt025C) is the rain look. Roads recoloured from "Black" (27, 42, 53), which multiplied the scan to near black, to asphalt grey 140 (albedo about 0.25); old colour kept in a `WasColor` attribute.
- **14 + 16 Contact shadows and grime** (`atmosphere-2-grime`): 447 dirt gradients where city walls meet the ground (rays find each flat run of wall), 25 rain streaks under rooflines, 75 manholes (14 steaming, each with a quiet `SteamHiss` loop), 84 road patches (tinted 0.42, the untinted scan read as a pasted square), 72 oil stains. All on invisible carrier parts nothing collides with, queries or touches.
- **20 Wet floor (picker: dry, a few puddles):** 22 kerb puddles (2 or 3 flat discs of CL_AsphaltWet each).
- **11 A skyline** (`atmosphere-3-skyline`, `Map.Atmosphere.Skyline`, **Persistent**): 665 haze silhouettes in three rings 260 to 1,300 studs past the city; a ground skirt round the city to 2,600 studs out (28 tiles) and 513 strips filling the voids inside the city's footprint (22,935 empty 16-stud cells). The floating Baseplate and the pink void no longer show from high spots. **SLIM** set on the 194 city building models (works once the place runs in the cloud with Team Create).
- **19 Street furniture** (`atmosphere-4-street-props`, `Map.Atmosphere.StreetProps`): 144 props along the kerbs, never within 32 studs of a road end, only where the pavement is clear: trash cans 38, parking meters 34, hydrants 26, planters 17, bollard rows 13, bike racks 12, bus stops 2, vending machines 2.
- **23 Glowing signs:** the 12 billboard screens glow a little (`LightInfluence` 0.45) and each lights the street (a SurfaceLight, no shadow).
- **26 Wind and dust + lively extras** (`StarterPlayerScripts.CityLife`, client only): dust motes round the camera, leaves and paper litter on `GlobalWind` along the ground (outdoors only); pigeon flocks (2, 1 on phones) on open flat ground near you that peck, turn and hop, and scatter with a wing flap when you come within 8 studs, run within 14, drive within 28 or fire within 45.
- **27 Rain as a switch:** admin action `weather` (owner) and a **RAIN** toggle on the panel's SERVER tab set `Workspace.Weather = "Rain"`. Clients tween to a rain look over 6 s (Brightness 1.8, haze, grey clouds, desaturated grade, no sun rays), rain and splashes round the camera (none under a roof), the rain bed and thunder every 20 to 50 s, roads to CL_AsphaltWet (puddles stay wet), pigeons take off; clear tweens every value back.
- **Sounds** (Openverse, picked by earshot's listening model, `Art/Audio/openverse.py`): `AmbRain` (z 5.04), `SteamHiss` (z 4.78), `PigeonFlap1/2`, `Thunder1/2`; three CC BY credits added to SOUND CREDITS (dobroide's pigeon wings, Bidgee's thunder, and zimbot's boom, which was missing).

Not done from the video, and why: 1 render fidelity Precise (the road paint is parts, not meshes; the 2026-12-08 optimisation set meshes to Automatic), 8 to 10 sun, sky and atmosphere (already the golden hour picked 2026-12-02), 12 shadow softness (0.18 already), 13 light parts for bounce light (left out for phones; environment light 1 lifts the shade), 15 bevels and 18 leaf-card trees (Blender work on 7,263 meshes and 3,720 canopies), 17 per-building shades (against "keep the colours"), 21 and 22 gloss and glass (the walls' glass is pattern Textures), 25 and 24 (already there).

## Decisions
- The 326 **Neon facades stay Neon.** Lit plaster in their colour was tried and undone the same night: in the shade yellow read olive and magenta dark purple, against "keep the colours". Offered to the developer.
- Roads are asphalt grey, not "Black": the scan needs a light tint to show.
- The ground skirt and skyline collide with nothing, so falling off the map behaves as before.

## Asset sources
- **World:** the city's own roads, pavements, walls and billboards carry the new materials, grime and lights.
- **Creator Store:** AD Supply's free plain-part props (TrashCan 119942855656665, Vending 91536927319213, Bollard 107496408059808, BikeRack 124711894300229, ParkingMeter 131655168314506, BusStop 127531858332896, Planter 76501758898493) and a low-poly Hydrant (4686745493, Feline_Developer, scaled ×1.8); all checked script-free; templates in `ServerStorage.AtmosphereProps`.
- **CC0 scans:** AmbientCG (Asphalt031, Asphalt025C, PavingStones136, Concrete048, Plaster001, ManholeCover005, AsphaltDamage001, Leaking019C). Drawn in code: wall-foot dirt, oil, dust, leaves, litter, rain, splash, steam. Uploaded to the group (`Art/Materials/ids.json`, 27 images).
- **Sounds:** Openverse (CC0, CC BY), as the 2026-12-10 revamp.

## Statement check
- "implement the advice on to our map": 15 of the 27 steps applied, 7 already in place, 5 left out with reasons (above). Met, with the gaps named.
- "feel realism": real scans on roads, pavements, highways and walls; grime; puddles; skyline; furniture. Met.
- "lively": dust, leaves, litter, pigeons, steam, rain switch, thunder. Met.
- Picker "Real walls, keep the colours": the scans tint by the part colour; Neon walls left glowing to keep their colour. Met.
- Picker "Dry, a few puddles": 22 kerb puddles, dry roads. Met.
- Studio: worked only after the other session's Play ended; nothing saved. Met.
- [[Developer Statements]] "teh maps looks weird when it's cut off" (2026-12-02): the skyline and ground skirt. Met.
- "Keep it optimised" / phones first: the particles halve and pigeon flocks drop to one on touch; small props cast no shadow; screen lights have no shadow. Partly: 1,206 Persistent skyline parts are always loaded (see Left open).
- "Reuse the world first": the city's own parts carry the look; props came from the Creator Store, which the ladder allows ("More street props" picked). Met.
- Camera home at the end. Met.

## Verified
- **Before:** 107,745 parts, 1,410 lights, 91 emitters; environment light 0.55 / 0.75; from a high spot past the south edge, the floating Baseplate and the pink void (screenshot E2).
- **After:** 111,759 parts (+4,014: grime 703, puddles 56, skyline 1,206, props 2,049), 1,422 lights, 105 emitters; environment light 1 / 1. From the same spot the skyline in haze and ground to the horizon (E2c). Street views: asphalt grain and paving stones in sun; a kerb with a trash can, a meter and bollards (P1).
- **Play (local file):** CityLife ran with no errors; dust, leaves and litter emitters follow the camera; a flock of 5 landed 53 studs away, heads moved up to 1.2 studs in 4 s; moved beside the flock it scattered: the flap at 0.1 s, a bird rising 1.3 → 32 studs in 2 s. Rain on: brightness 1.8, atmosphere 0.42 / 2.4, clouds 0.88, saturation −0.18, rain 700 / s, splashes 160 / s, 62 streamed roads wet, the rain bed playing at 0.55 (seen in screenshot R1). Rain off: every value back (3.40, 0.27 / 1.05, 0.42, 0.04, sun rays 0.14, bloom 0.55), the bed stopped. Puddles stay wet after it (fixed after the first run dried them).
- **Suites (fresh Play):** city 488 / 488 from a temporary Script (`Admin_Test` owner-only count 24 with `weather`), heist 788 / 0.
- **Scripts:** CityLife (19,303 bytes), SoundIds, SoundCredits, Admin.Actions, Admin_Test and the admin controller match their mirrors byte for byte.
- The RAIN button sits at 648, 186 (120 × 28) on the SERVER page, clear of the log (216) and its caption (ends 460).

## Not verified
- **Not seen on a phone or tablet** (no emulator this session): the rain, the particle halving and the one-flock rule are by code.
- The RAIN button clicked in Play (the attribute path was tested from the server; the button wires the same `weather` action through `act`).
- SLIM (needs the cloud place with Team Create); the skyline from street level far from spawn in Play (streaming).
- Thunder heard (its 20 to 50 s wait was longer than the check); the steam hiss heard in Play.
- The pigeon wings after the fold-and-darken tweak (changed after the last Play).

## Left open
- **Developer's call:** the 326 Neon facades as lit plaster (more real, but the shade darkens their colours) or as they are.
- 1,206 Persistent skyline and ground parts on every client: cheap boxes, but watch phone memory; the 513 in-city fill strips could stream normally if needed.
- Trees as leaf cards, bevels, building interiors behind glass (Blender work, steps 15, 18, 22).
- Only 2 vending machines found a wall facing the road; 2 bus stops.
- `AmbCity` (113356549160785) "not approved for the requester" in this Play's log: the city ambience may be silent (from the 2026-12-10 revamp, not this batch).

## Links
[[World Look and Lighting]] · [[Admin Panel]] · [[Audio]] · [[Open Items]] · [[Batch Log]]

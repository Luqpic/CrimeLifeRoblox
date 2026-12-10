---
type: batch
tags: [batch, vehicles, art]
updated: 2026-12-11
sources: ["Art/Cars/Blueprints/gen_car.py", "Art/Cars/Sculta/to_fbx.py", "Art/Cars/rig_cars.luau", "the developer's messages, 2026-12-10"]
---

# 2026-12-10 Sculta Car Fleet From Blueprints

## Asked for
- "creating car models ... Build a variety of cars including the police cars ... wheels and body separated ... windows have low opacity"; then "Actually stop, the models look terrible ... try using this tool https://github.com/wrong-nebula/sculta.git" (pickers: crisp low-poly, one car first, keep the garage and swap bodies).
- "Let's try to rebuild again, perhaps you need better references. Here, build one of these and if it's good, we can build all of them" (24 blueprint sheets in `~/Downloads/Dec 10 - 14_38`).
- Corrections on the first sedan: no drawn outlines (raised and recessed panels instead), a proper door handle, the tail lamps as one, no floating parts, no z-fighting; two headlight briefs ("Automotive Headlight Modelling – Quality Correction", "HEADLIGHT REWORK – SECOND ITERATION"); a bumper brief ("VEHICLE BODYWORK REFINEMENT – FRONT & REAR BUMPERS", picker: body colour + dark lower trim).
- "Perfect, looks good. Save all teh criticism into your memory modelling pipeline so it applies to all the car midels you make without having me to repeat myself to correct you. Now do all the cars in the folder I showed you previously". Pickers: the six new sheets go to the garage and traffic (the second police car into the police pool as an unmarked car); motorcycles skipped for now.

## What changed
- **19 vehicles, all sculpted from the sheets** (`Art/Cars/Blueprints/gen_car.py` → Sculta → `Art/Cars/Sculta/to_fbx.py` → Open Cloud → `Art/Cars/rig_cars.luau`): the 13 existing keys replaced in place (Hatch, Wagon, Pickup, Cruiser, BoxTruck, Cab, CrewVan, Coupe, Mobster, Supercar, PoliceCruiser, PoliceSUV, SWAT; saved cars stay owned) and six new: Offroad, TowTruck, Ambulance, Limo, Armored, PoliceUnmarked.
- Every car to the standard the developer set on the sedan: lamp assemblies (dark housing pocket, one lens part, crescent indicator, projector in a chrome ring), moulded bumpers (body-colour bar, dark valance, ends arcing round the arches), raised panels, chunky handles, exhaust tips in sockets, dark underside, rounded plan corners.
- The generator learnt trucks and specials: a cab and a box with separate cross-sections (`rear_split`, the rear view for the box), cabs and boxes drawn apart in the top view (`join_pieces`), a crane's mast, boom and hook (`beams`), a spare wheel on the tailgate, a pickup's load bed, push bars, roof items (light bars split red and blue for the rig, a taxi sign, a hood scoop, a supercar's wing on posts), hollow ambulance and armoured boxes with real rear and side windows.
- Brand cues left out: the limousine's tall slatted grille and mascot and the off-roader's seven-slot grille became generic barred grilles; the Rolls-Royce-like sedan sheet was not used.
- Game: `Vehicles.Catalog` has 15 garage cars (Ridge Runner 14,000, Hook Tow Truck 17,000, Rescue Ambulance 22,000, Stretch Limo 50,000, Armoured Truck 60,000 added; orders renumbered); traffic picks from the same rows; `PoliceCars.templateFor` sends the unmarked car for the cut-in role (2) below 5 stars; `CarHealth.setup` reads `BaseHealth` (Armored 250, SWAT 200, set by the rig).
- New factory palettes for the six (`palettes.py`); the rig picks `Factory_<key>`, else the police palette for marked police cars.
- `to_fbx.py` drops any body shell that does not touch the car (Sculta keeps disjoint unions as separate shells) and reports it.

## Decisions
- Picked: garage + traffic for the new ones, unmarked car in the police pool, motorcycles later.
- Claude's calls: the unmarked car takes role 2 (cut in ahead); the armoured truck takes 2.5x damage and SWAT 2x; prices and tunes by class; generic grilles where a sheet copied a maker's signature.

## Asset sources
Blender/Sculta from the developer's own blueprint sheets (`Art/Cars/Blueprints/*.jpg`, traced by `extract.py`). Model ids in `Art/Cars/ids.json` (`Model/SC_<Key>`), replaced ones in `ids_replaced.json`.

## Statement check
- "no floating parts": every body is one shell after `to_fbx` (dropped shells listed by the converter: the muscle car's dash was fixed at the source instead).
- "consider z-fighting": skins stand 0.05 to 0.14 proud, plates 0.14 over a bumper bar, glass edge to edge.
- "don't literally draw the outlines": no line decals anywhere; parts are raised or recessed.
- "a proper door handle", "rear lights connect", the two headlight briefs, the bumper brief: applied to all 19 through the shared generator.
- "Save all the criticism into your memory": `memory/model-from-references.md` rewritten as the standard (all corrections + the QA views).

## Verified
- Studio (Edit): all 19 rigs build and swap transactionally; every Catalog row has a rig, every rig its stock rim and factory palette; a lineup of all 19 looked at from two angles.
- Play (server, the real `Chassis`): each of the 19 driven 4 s full throttle, 3 s full lock, 2 s handbrake: all stay upright (min up 1.00), top speeds match their tunes (Hatch 76.6 … Supercar 119.8); the cruiser's first run flipped after hitting its neighbour, alone it ran clean (97.6, upright).
- Play (client): the garage lists 15 cars with thumbnails and prices; the Stretch Limo (30.6 studs) fits the showroom.
- Repo `CityScripts` copies match Studio byte for byte (Catalog, CarHealth, PoliceCars and the four earlier car scripts).

## Not verified
- Not driven by a person on PC or phone; not seen in live traffic or a police chase.
- Six-view close-ups were done for the sedan only; the other 18 were checked on Sculta renders (front, rear, side, iso) and the Studio lineup.
- The four new factory palettes still "Reviewing" at upload (solid colours; they load once approved).

## Left open
- Motorcycles (chopper, dirt bike, sport bike, police bike): need a two-wheel rig and riding poses.
- The rim pack is still the Blender one; each car's own Sculta wheel is its Stock rim.
- Big vehicles (limo, trucks) in traffic at the same odds as small cars.

## Links
[[Vehicles and Garage]] · [[Traffic and Police Cars]] · [[Vehicle and Traffic Decisions]] · [[Sound and Asset Traps]]

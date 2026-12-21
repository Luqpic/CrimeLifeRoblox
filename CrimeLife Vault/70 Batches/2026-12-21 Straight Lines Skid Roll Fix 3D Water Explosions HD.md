---
type: batch
tags: [batch, vfx, movement, world, explosions, meshes]
updated: 2026-12-21
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-21 Straight Sprint Lines Crouch Roll Reference Water Splash 3D VFX HD Explosions|original prompt]]", "Live Studio work, `Crimelife city .rbxl` (Studio a8a7e337), 2026-12-21 late", "CrimeLifeRoblox/tools/vfx/niagara/pack.py (--hd), wind_trail.py"]
---

# 2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD

## Asked for

Six bullets and a mid-batch addition ([[90 Reference/Original Prompts/Tycoon/2026-12-21 Straight Sprint Lines Crouch Roll Reference Water Splash 3D VFX HD Explosions|prompt]]): straight sprint lines, not sideways unless moving sideways; lines when the player swiftly crouches; a roll like a reference clip (none was seen); water like a toon-water Blender tutorial; 3D VFX, not only images; HD for every effect (they looked enlarged); more variety of 3D explosions (three reference images). Pickers: "Crouch out of a sprint", "Own look per source", "White wind lines", "Big ones HD + 3D, small crisp".

## What changed

- **Sprint lines (`Combat.AnimeFX` `watchMover`):** the torso wake (particles thrown back from the swaying `UpperTorso`, drawn from a sheet with arcs) is gone. Seven white `Trail`s (phones 4) hang from spots over the body on the `HumanoidRootPart`, which does not bob or lean, so each line is the path the body took: straight when running straight, sideways only when moving sideways. A soft head, full in the middle, gone at the tail; staggered lengths (about 8 studs at a sprint). On only while sprinting on the ground at 18 studs/s or more within 160 studs. The heel dust and the SprintKick / Skid puffs stay.
- **Crouch out of a sprint:** a crouch within 0.6 s of running fast (`IsCrouching` on your own root, the server's `Stealth` on everyone's character) keeps the lines on 0.5 s more and plays `R.CrouchSkid` (dust, smoke and white streaks thrown back the way you came).
- **Roll fixed:** `RollAuthority` stamps `RollingUntil` with the server's `os.clock()`; the client compared it with `GetServerTimeNow()`, which never matched, so **no player roll ever played its effect**. Any new stamp is now a roll. On a roll: white ribbons from both hands and both feet for 0.75 s (the reference's long lines), `R.Roll` (swirls, wind, dust, streaks) and the 3D `RollWind` (two faint white crescents turning in the body's plane, a ring across it, a ring on the ground).
- **New module `ReplicatedStorage.Combat.MeshFX` (3D VFX):** toon meshes built at run time with `EditableMesh` (this place cannot upload a mesh: see Decisions). Ten shapes built once in the background at the client's start (0.34 s): three lumpy puffs with an ink outline (an inverted hull), a glow blob, a spike, a ring, a crescent, a water column, crown and bell. Faces are cel-toned in three tones from one light (multiplied by the part's colour); one RenderStepped stepper grows, moves, spins, wobbles, ramps colour (fireball: white, yellow, orange, red, grey) and fades every piece. Budget 160 pieces (phones 70), counts halved on phones. A recipe layer `{ mesh = "Style" }` plays a style.
- **Explosions, one look per source:** grenade and crew blasts (`Blast`) the cartoon orange puff cluster with sparks; the RPG (`BlastRPG`, `ShotResolver.explode`) a tall dark smoke stack with fire inside and long spike lines; a car (`BlastCar`, `CarHealth.boom`) puffs rolling out along the ground with low glow streaks; a petrol pump (`PumpBlow`) the biggest fireball on a smoke stem; a heist C4 (`BlastC4`, `Heist.Components.C4Charge`) the blue anime blast (dark smoke, blue fire, blue rings). Each keeps the Unreal sheet explosion under it; the finisher's kill and the crate burst add 3D spike lines and shock rings (`Shock`).
- **Water (`WorldHazards.hydrant`, `R.Geyser`):** the stretched Unreal sprite is replaced by the 3D toon water: a lumpy turning column (deep blue, cyan, white), a torn crown and an umbrella bell at its top, a splash crown at its foot, rings running down the column and out over the ground, for the 8 s; the droplet and streak particles stay.
- **HD (`tools/vfx/niagara/pack.py`):** Roblox shows a texture at 1024 px at most (a 4096 upload came back 1024), so a 4x4 sheet's frame is 256 px however big it is drawn. The packer now downsamples with Lanczos (crisp, was a box average) and `--hd` packs every other frame at 512 px in 2x2 sheets (a loop: 4 frames, one seamless sheet): 23 sheets for Explosion, SmokeColumn, Burst, Column, Ring, Pow, Smoke, FireTall, Aura, Fire, Gas, FocusLines. `AnimeFX.HD` / `HD_SHEETS` / `hdSheets`: a layer drawn 12 studs or wider plays its 512 px sheets (Grid2x2) once **all** of them have ids, else its 4x4 sheet. Uploaded in the follow-up (below).
- **Fire loops:** a looping sheet ran at `FlipbookFramerate` 1 (the default): each flame showed one frame for its whole life. Auras and the car fire now play the loop through once per flame from a random frame.
- **Wind-line texture:** `tools/vfx/niagara/wind_trail.py` draws `sheets/WindTrail.png` (a hot core, a soft wisp, two breaks). Uploaded in the follow-up: `AnimeFX.SHEETS.UWindTrail`.

## Decisions

- 3D VFX are runtime `EditableMesh` on each client ([[80 Decisions/Weapon and Combat Decisions|Weapon and Combat Decisions]]): Blender or Sculta meshes need an upload, and this place (a local file) has no `asset:write`. A published game needs Game Settings > Security > "Allow Mesh / Image APIs" on; without it the shapes fail once, quietly, and the particle layers still play.
- The roblox-vfx skill's first lesson says never 3D puffs; the developer asked for them by name with three references, so the request wins. They are made to read as effects: cel tones and an ink line, fire colour ramps, layered with the sheet explosion, sparks and rings, growing fast and shrinking as they clear (not turning to glass).
- Sprint lines are Trails on the root, not particles on a limb: a Trail draws the actual path, so straight and sideways are right by construction.

## Verified

- Tests (fresh Play, Server): 574 / 577 (the 3 known `ProfileAdoption_Test`); the new `AnimeFX_Test` case (every mesh layer names a style, the per-source recipes, the HD map, the HD swap falls back while not uploaded, the server never draws) passes.
- Play, client: all 10 shapes built, none failed; 7 lines on the root, the old wake gone. A real sprint (Shift + W, 35.8 studs/s): 7 lines on, straight behind the runner in the capture. A real crouch out of the sprint (C): the lines still on 0.3 s later, the skid burst with its streaks. A real roll (Q): one RollingUntil stamp seen, 4 limb ribbons on (LeftHand, RightHand, LeftFoot, RightFoot), the crescents in the capture. A hydrant burst through `WorldHazards.hydrant`: 8 to 9 water pieces alive through its life. No script errors in the output.
- Looks (captures, pieces frozen mid-life): the grenade cluster, the RPG stack, the blue C4 blast, the car's ground puffs, the pump fireball, the water column. Puffs then made rounder (icosphere level 3), streaks thicker, shrinking as they clear; the crescents fainter.

## Follow-up (same night, "continue")

- **Uploads done:** after Studio restarted (new id `4e076048`) `upload_image` worked again. All 24 uploaded one at a time, each read back with `CreateEditableImageAsync`: 23 HD sheets at 1024 x 1024, WindTrail 128 x 512. Ids in `AnimeFX.HD_SHEETS`, `SHEETS.UWindTrail` and `tools/vfx/niagara/sheets/roblox_ids.json`.
- **Three bugs the HD swap exposed, fixed in `AnimeFX.playOn`:**
  - A sheet row (the explosion is 6 sheets in a row, one emitter each) faded each sheet in and out on its own, so a blast pulsed at every hand-over. Now (`sequenceFade`) only the first fades in and only the last fades out, the middle ones stay solid, and each sheet lives exactly its slot (the usual ±10 % left a blink or an overlap).
  - A row could hand over smoothly only for one still particle; HD rows now play only for a `steady` layer (one particle, no speed, rise, spread box, grow or spin). A moving cloud keeps its 4x4 sheet.
  - Every unturned particle got a random turn, so a smoke column, a tall fire or the geyser could stand sideways or upside down (older than this batch). `AnimeFX.UPRIGHT` (Explosion, SmokeColumn, Column, FireTall, Fire, Aura, Geyser, Dust, their HD sheets too) keeps them upright; round sheets still turn, one turn for the whole row.
- **Verified:** tests 574 / 577 (the 3 known `ProfileAdoption_Test`), the AnimeFX case with new checks for `steady`, `upright` and an upright emitter's `Rotation`. Play (client): a grenade blast logged its emitters as `UExplosionHD_1..6`, `USmokeColumnHD_1/2`, `URingHD_1/2`, all `Grid2x2`, explosion and column at rotation 0, the row's transparency first-in / solid / last-out; captures of the blast show the HD smoke column and rings with crisp ink edges, the 3D puffs in front. The wind-line texture loads (fetch Success) and, on a test rig with the character's own trail settings, reads as a bright head with broken streaks fading back, straight along the motion. Saved; camera home.

## Not done / not verified
- A real sprint capture with the textured lines (traffic and walls got in the way: checked on a test rig instead). A real grenade, RPG, car blow-up, pump and C4 in play (the styles were played directly and through the recipes). Phone, two players, frame rate with several blasts at once.

## Links

[[Anime VFX Plan]] · [[70 Batches/2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX|previous batch]] · [[Batch Log]] · [[Open Items]]

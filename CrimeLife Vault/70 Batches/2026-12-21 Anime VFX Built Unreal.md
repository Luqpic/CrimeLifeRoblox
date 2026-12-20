---
type: batch
tags: [batch, vfx, anime, unreal]
updated: 2026-12-21
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Build Unreal Installed|2026-12-21 Anime VFX Build Unreal Installed]]", "CrimeLifeRoblox/tools/vfx/niagara/ (bake project, effects, sheets/roblox_ids.json)", "Live Studio work, `Crimelife city .rbxl` (Studio 8918f2f9), 2026-12-21"]
---

# 2026-12-21 Anime VFX Built (Unreal)

## Asked for

"Done, I installed Unreal": build [[Anime VFX Plan]] by [[Unreal Niagara VFX Pipeline]]. Mid-run: "If Unreal has a problem, just solve it for me and run it as I want to sleep". Picks: **all 110, to the end**; OBT Studio **left open**; **save after each section**; Unreal windows allowed.

## What changed

**Unreal side** (`CrimeLifeRoblox/tools/vfx/niagara/`, UE 5.9 at `/Users/Shared/Epic Games/UE_5.9`):
- `CrimeLifeVFX.uproject` (Python, Editor Scripting, Niagara, Cascade converter), run headless as a commandlet: `UnrealEditor-Cmd CrimeLifeVFX.uproject -run=pythonscript -script="ue_bake.py <effects...>" -AllowCommandletRendering -unattended -nosplash -nopause`. All 39 effects bake in about 90 s (most of it engine start).
- `ue_materials.py`: the anime materials built by script. `M_Toon` (real 3D spheres and cones: three flat tones lit from the upper left, a noisy terminator, an ink rim, noise holes that eat in, a lumpy surface); `M_Shape` (flat cards drawn in the material: star, ring, crescent, radial lines, streak, cross, hexagon, petal, glint, lumpy disc, rounded rect); `M_Glow` (additive flash); `M_Back` (the black / white backdrop). Every value rides Custom Primitive Data, set per particle per frame.
- `ue_bake.py`: a pooled stage of mesh "particles" Python-simulated per frame (seeded, deterministic), filmed by an orthographic scene capture twice per frame, on black and on white (the video's cut-out), as linear EXR.
- `pack.py`: the cut-out (`alpha = 1 - mean(white - black)`, `colour = black / alpha`, in sRGB), a premultiplied 1024 to 256 px downsample, 4 x 4 sheets of 1024 px, review strips on a dark and a light street colour.
- `effects/`: 39 recipes on a shared kit (`fxlib.py`: the 5-colour fire cool-down, stepped tones, ease curves, puffs, cones, shapes). 23 animated (one 48-frame explosion in 3 sheets), 12 stills.
- **38 sheets uploaded** (Studio `upload_image`), ids in `tools/vfx/niagara/sheets/roblox_ids.json`; all load (`CreateEditableImageAsync` 38 / 38 in Edit; `ContentProvider` fetch status Success 38 / 38 in Play).

**Roblox side** (Studio, mirrored in `CityScripts/`):
- `ReplicatedStorage.Combat.AnimeFX` v2 (11,112 to 49,365 chars): the Unreal sheets (`U<effect>`); 86 recipes (the 10 old ones now lead with Unreal layers, their 2026-12-08 layers kept as `unless` fallbacks); new layer fields (`ink`, `flat`, `streak`, `rot`, `dir`, `box`, `bright`, `rich`, `lock`, `fade`, `lightPart`, `decal`, `unless`, sheet sequences); Size is half the drawn width (the video's size trap); `AnimeFX.burst` (client, skipped past 300 studs, 40 alive at most) and `AnimeFX.attach` (on a moving muzzle or hand); phones (PreferredInput Touch) get half the counts and no `rich` layers; `aura` takes a sheet (the looping toon aura; a molotov burns with `UFire`).
- New `ReplicatedStorage.Blaster.Utility.muzzleFx`: the recipe per gun (pistol, rifle, shotgun, silenced; a shell for pistols and rifles), on your viewmodel and on everyone else's guns.
- Hooks (each falls back to the old effect while its sheet is missing): `impactEffect` (hits by surface: world, metal, wood, glass; body; melee blade / blunt / heavy), `ShotReplication` + `ViewModelController` (muzzle), `laserBeamEffect` (tracer streak), `MeleeController` (swing arc per combo step, coil, heavy arc; `_HeavyHit` marks the heavy's hit), `FinisherClient` (blows: pow, heavy, ground slam), `LevelUpVFX` (gold column), `Throwables` (molotov splash + fire loop), `CarHealth` (cel smoke, looping toon fire), `CarCrashClient` (crash burst), `CrateStage` (reveal by rarity), `CameraFXClient` (landing dust, hard landing crack, stagger stars, block hex / parry starburst, respawn column), `GuiController` (ink X on a kill), `WantedHud` (star gained / escaped), `ArrestClient` (BUSTED), `RobbableObject` / `StreetATMs` (cash pop every client sees), `Safe` (vault column), `C4Charge` (explosion), `PuzzlePrompt` (solved), `LockedDoor` (splinters), `Injuries.sever` (sever spray), `CrewAbilities` (decoy rings, camera jam, vanish), `CrewService` (revive column), `VehicleFX` (tyre dust). Every `AnimeFX.at "Blast"` (grenades, RPG, cars, Tony's volley, signature blasts) now plays the 48-frame explosion.
- `AnimeFX_Test` rewritten for v2 (6 cases).

## Decisions

- **Python-driven 3D particles in Unreal, not Niagara systems** (Claude, under "just solve it"). Unreal's Python cannot author Niagara systems, and a headless commandlet does not tick a world, so Niagara would not advance there. Instead each particle is a real 3D mesh moved by a seeded Python simulation, shaded by the anime material and filmed by Unreal's renderer: the video's look (flat tones, holes, ink, real 3D lobes flattened by the camera) with frame-exact control. Niagara can come in later for simulation-heavy effects.
- **The roster's 110 interactions run on 39 sheets** (tinted white sheets are reused per ability and colour), not 110 bakes.
- **Store base layers: not used tonight.** The two clean packs' textures are other creators' assets and their best layers duplicated what the bake now draws (smoke, sparks, debris, rings); the Unreal set covers the base layers too. The vetted packs stay listed in [[70 Batches/2026-12-21 Anime VFX Study and Plan|the study batch]].
- Sheets 1024 px (256 px cells), Roblox's limit.

## Asset sources

- **Unreal (made here):** all 38 sheets (`tools/vfx/niagara/effects/`, review strips in `sheets/review/`).
- **World:** the game's coin image (`AnimeFX.SHEETS.Coin`) in the cash pops, jackpot and bank; the 2026-12-08 Blender sheets as fallbacks.
- **Creator Store:** none placed.

## Statement check

| Line | Result |
|---|---|
| "If Unreal has a problem, just solve it for me and run it" | Met: the missing Metal toolchain installed (`xcodebuild -downloadComponent MetalToolchain`), black captures fixed (static meshes still compiling had no render proxy), a duplicate shader helper fixed, the Studio push moved to `http://localhost` |
| "Create each individually vfx for each interaction. and then import to our game" | Met for the plan's rows that have a hook in the game (list above); the rows with no event to hang on yet are in Left open |
| "anime VFX ... every interaction feels chaotic and immersive" | Built with the video's rules; judged on stills and contact sheets only (see Not verified) |
| "get 3d vfx from creator store and combine" | Not used (Decisions) |
| 2026-12-17 "Lower effects on phones" | Phones: half counts, no rich layers |
| 2026-12-08 "I don't like the roblox particles" | Every hooked effect now draws the Unreal sheets; Roblox's built-in textures stay only as fallbacks |

## Verified

- Bake: 39 / 39 effects, contact sheets reviewed twice (aura, fire, lightning, slash, sparkle redone after the first review).
- Upload: 38 / 38 ids load in Edit and fetch Success in Play.
- Pushes: every script compared by length and Adler-32 after the push; modules required in fresh copies without error.
- Tests (fresh Play, Server): 572 run, 569 passed, 3 failed: the 3 are `ProfileAdoption_Test`'s documented `execute_luau` failures (not this batch). `AnimeFX_Test` 6 / 6.
- Live in Play: the AK47 fired through the real path played 2 anime bursts and the muzzle emitters; `impactEffect` plays the world and body hits; 18 server markers fire without error; every recipe named by a script exists; a respawn plays the spawn column; no errors from any touched script on client or server.
- Look: a row of 14 effects captured from the player's camera in Play (hits, pow, slash, heavy, block hex, parry, cash pop, muzzle flashes, the explosion with debris, level-up column, epic lightning).

## Not verified

- Effects watched at full speed (only frozen stills captured), on a phone, with a gamepad, or with a second player.
- A real melee fight, a finisher, a crate opening, a car crash, a robbery, an arrest and a crew ability triggered by play (their hooks were read back and required, not triggered).
- Frame rate in a 30-attacker fight before and after.

## Left open

- Plan rows with no hook yet: G6 shell on other players' guns only (yours only shows on your viewmodel muzzle), P1 sprint kick, P3 roll skid, P4 crouch slide, R5 alarm pulse, R7 casino jackpot, R8 pickup glint, R9 supply crate, R10 turf claim, R11 spray mist, L2 purchase, L4 forge, L5 quest star, L6 equip glint, C1 Dead Eye mark, C6 Don's offer petals, C9 Kiryu's dragon flare, C21 Marv's taunt ring, C24 feud KO / WON, C25 recruit column, V6 speed lines. Their recipes exist in `AnimeFX.RECIPES`; each needs its one call where the event happens.
- The anime look of every effect needs the developer's eye at full speed.

## Links

[[Anime VFX Plan]] · [[Unreal Niagara VFX Pipeline]] · [[2026-12-21 Anime VFX Study and Plan]] · [[Batch Log]] · [[Open Items]]

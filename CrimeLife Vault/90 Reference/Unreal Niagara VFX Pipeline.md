---
type: reference
tags: [reference, pipeline, vfx, unreal]
updated: 2026-12-21
sources: ["YouTube DKJsMwCeQRM (transcript + 1080p frames, 2026-12-21): the Niagara-to-Roblox bake", "The developer's pick 2026-12-21: 'Wait for Unreal'", "CrimeLifeRoblox/tools/vfx/build_vfx.py (the 2026-12-08 Blender route)", "~/.claude/skills/roblox-vfx/references/vfx-rendered-flipbooks.md"]
---

# Unreal Niagara VFX Pipeline

How CrimeLife's anime effects get made, the video's way: built in Unreal's Niagara, filmed frame by frame, packed into 4 x 4 flipbook sheets, played by `Combat.AnimeFX`. Status 2026-12-21: **in use** (Unreal 5.9 installed by the developer; the first 39 effects baked and shipped: [[70 Batches/2026-12-21 Anime VFX Built Unreal|2026-12-21 Anime VFX Built Unreal]]). The section **As built** below wins over the plan above it where they differ. What gets made: [[Anime VFX Plan]].

## Why Unreal (the video's case)

Roblox has no custom shaders and cannot run Niagara, but it can play pictures. Niagara gives real 3D lobes, domes and petals, a per-particle anime material and noise edges; the camera flattens them into frames. Roblox only ever sees the sheet.

## What the developer installs (once)

1. **Unreal Engine 5** (latest 5.x) from the Epic Games Launcher (installed at `/Applications/Epic Games Launcher.app`; no engine yet). Sign-in is the developer's. About 40 to 60 GB; the Mac has 108 GB free (2026-12-21).
2. In the project's Plugins: **Python Editor Script Plugin** (on), **Niagara** (on by default), **Cascade To Niagara Converter** (on). The video: "Unreal's Python can't build Niagara effects on its own. So it found Unreal's converter for the old effect system and builds every effect through that."
3. Close the OBT Studio while baking: the Mac has 16 GB (M1 Pro) and swapped 11 GB on 2026-12-17 with two Studios open.

Claude then makes the project `CrimeLifeRoblox/tools/vfx/niagara/` (project, bake tool, one settings file and build script per effect) and checks one effect end to end before the rest.

## The bake, step by step (the video's pipeline)

1. **A real video as the reference.** Watch it frame by frame every 0.1 s and write down what each frame shows (roblox-vfx `scripts/clip_frames.py`). Aim at the reference's quality, never copy it.
2. **One build script per effect.** The effect is a list of emitter specs (the explosion: Smoke, Outer, Inner, Dome, Tongues, Ink, Specks, Flash, each with `wide`, `tall`, `lift` and more), built through the Cascade converter into a Niagara system.
3. **One anime material on every particle:** three flat tones lit from one side; a 5-colour cool-down over life (white, yellow, orange-red, dark red, near black); a lumpy noise edge with holes that grow; full light on the first frame, then a cut, never a fade.
4. **A settings file per effect** (the video's explosion): `{"width": 512, "height": 512, "fps": 30, "frames": 50, "sub": 3, "cam": {"pos": [-2600, 0, 445], "target": [0, 0, 330], "fov": 24}, "offset": [0, 0, 195], "black": "/Game/Bake/M_BakeBlack", "white": "/Game/Bake/M_BakeWhite", "seed": 11}`. Fixed seed so a re-bake matches; `sub` steps per frame.
5. **The bake tool, headless:** Unreal opens, builds the effect, plays it, stops time and films every frame, then closes; about 30 s an effect. Every take is kept (`take_001`, `take_002` ...) so any can be picked again. It must close Unreal's crash-reporter window each time (the video: it left one on screen every run until the tool cleaned up after itself).
6. **Film every frame twice, on black and on white.** Where the two differ is how see-through the pixel is: `alpha = 1 - (white - black)` per channel (averaged), `colour = black / alpha`. A clean cut-out on any background, soft glow and dark streaks both kept.
7. **Pack 16 frames into one 4 x 4 sheet** (1024 px: 256 px cells; Roblox's image limit). Longer effects use several sheets in a row (the explosion: 48 frames, 3 sheets). A one-shot starts on its **second** frame; a loop blends its last frames into its first so it never jumps; an aura's edge is new every frame so it crackles.
8. **Check before upload:** roblox-vfx `vfxtex.py check / review / preview` (preview plays the sheet in Studio without uploading).
9. **Upload** the settled sheets in one batch through Studio `upload_image` (the Roblox_Studio MCP; it worked on 2026-12-09), ids into `AnimeFX.SHEETS`, recipes into `AnimeFX.RECIPES`.
10. **In Roblox the particle's Size is half its width.** Every recipe states its width in studs; `AnimeFX` sets `Size = width / 2`.

## Traps the video hit (so we don't)

- Unreal's Python cannot make Niagara systems directly: build through the Cascade converter.
- The crash-reporter window after every Unreal close: the bake script ends the reporter process.
- "You are doing it spiky": an aura's edge is noise (static, sound waves), not spikes; too thin reads as lines; copying a reference picture too literally.
- The size bug: a 4-stud Size draws 8 studs wide; the aura's feet went under the floor.
- A slash must ride the blade: trace the tip and guard through the swing, lay the slash between them every frame.
- A flat wave is a line from behind: make wave pieces 3D and switch them to a new shape every few frames.

## The fallback that exists today

`CrimeLifeRoblox/tools/vfx/build_vfx.py` (2026-12-08) renders cel flipbooks headless in Blender: the 7 sheets now in `AnimeFX.SHEETS` (all load as of 2026-12-21). If Unreal can't run on the Mac, the same steps 3, 6, 7 and 10 work in Blender (the developer chose to wait for Unreal instead).

Related: [[Anime VFX Plan]], [[Blender Pipeline]], [[Reference MOC]].

## As built (2026-12-21)

- **Run:** `cd CrimeLifeRoblox/tools/vfx/niagara`, then `"/Users/Shared/Epic Games/UE_5.9/Engine/Binaries/Mac/UnrealEditor-Cmd" "$PWD/CrimeLifeVFX.uproject" -run=pythonscript -script="$PWD/ue_bake.py <Effect> ..." -AllowCommandletRendering -unattended -nosplash -nopause`, then `.venv/bin/python pack.py <Effect> ...`. Headless, no window. All 39 effects in about 90 s.
- **Not Niagara systems:** Unreal's renderer films Python-simulated 3D mesh particles (spheres, cones, shaped cards) carrying the anime materials (`ue_materials.py`); each particle's tones, erosion, seed and shape ride Custom Primitive Data. Seeded, so a re-bake matches.
- **A new effect:** add `effects/<Name>.py` with `FRAMES`, `WIDTH`, `SEED`, `draw(f, t, rng)` built from `fxlib` (`blob`, `cone`, `shape`, `glow`, `puff_cloud`, `fire_tones`), bake, pack, read `sheets/review/<Name>.png`, upload `sheets/<Name>.png` through Studio `upload_image` (serve the repo at `http://localhost:8774`), add the id to `sheets/roblox_ids.json` and `AnimeFX.SHEETS` as `U<Name>`, then a recipe in `AnimeFX.RECIPES`.
- **First-run costs:** the Metal toolchain (`xcodebuild -downloadComponent MetalToolchain`, 839 MB) and about 70 min of engine shader compiles with two Studios open; later runs start in under a minute.

### Traps met on the way
- **Missing Metal toolchain:** the first launch stops with "cannot execute tool 'metal' due to missing Metal Toolchain". Install it with the command above.
- **Black captures:** a freshly loaded static mesh is still compiling asynchronously and has no render proxy, so the capture is empty. Run the console commands `Editor.AsyncStaticMeshCompilationFinishAll` and `Editor.AsyncTextureCompilationFinishAll` before capturing (`Stage.flush`).
- **`show_only_actors` "cannot be edited on templates"** through `set_editor_property`: assign the attribute directly (`cap.show_only_actors = [...]`).
- **Two Custom nodes with the same preamble** redefine the helpers ("redefinition of clv_h31"): guard the preamble with `#ifndef`.
- **A card's U runs up the frame** (the Plane pitched to face the camera): swap UV in the shape material so x is across.
- **`RecompileMaterial` blocks** until shaders and texture-streaming debug shaders finish: slow the first time only.

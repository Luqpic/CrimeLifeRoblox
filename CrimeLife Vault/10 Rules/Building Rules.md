---
type: rule
tags: [rule, building, blender, assets, viewmodels]
updated: 2026-12-11
sources: ["CLAUDE.md (Systems: Weapons / blaster)", "CrimeLifeRoblox/FPSSystem/Blaster/BuildNewPistolsShotguns.luau", "70 Batches/FPS System/FPS-Knife-Bleed-Melee.md", "70 Batches/FPS System/FPS-RPG-Gamepass-Launcher.md", "70 Batches/FPS System/FPS-Viewmodel-KeyframeSequence-Export.md", "OBT Vault/10 Rules/Building Rules.md (generic parts)"]
---

# Building Rules

## Rule

- **Reuse the world; never add objects the developer did not ask for (2026-11-30).** A feature is wired and scripted onto what the place already has: its buttons, computers, ATMs, registers, slot machines, doors, obby, lights. Before placing anything, search the map (and `ServerStorage.CityQuarantine.Duplicates`, which holds the original copies) for an existing one. Build something new only when nothing like it exists **and** the developer asked for it; then take a Creator Store model, else model it in Blender (`roblox-blender-modelling`) from reference images, never as a pile of Studio parts. The full ladder (World > Creator Store > Blender) and the Claude Design step are in [[Design and Asset Workflow]]. Never set a new object into or onto an existing one (no overlaps), and add no glowing extras (Highlights, Neon markers) to show what is robbable.
- **Edit-time builds are re-runnable scripts.** ViewModels and new guns are built by a build script that can run again (for example `CrimeLifeRoblox/FPSSystem/Blaster/BuildNewPistolsShotguns.luau`). It **copies raw meshes rather than consuming them**, so the sources stay usable.
- **Donor-skeleton swap: add a mesh to the core part, never replace it.** The core part is the rig hub: the arm Motor6Ds, the tool weld, `MuzzleAttachment` and the trail hang off it. Swap the mesh, keep the part ([[FPS-Knife-Bleed-Melee]]).
- **Every gun carries a `MuzzleAttachment`** in both its world model and its viewmodel; melee carries an empty one. Without it the weapon setup stops before wiring equip, fire and reload ([[FPS-New-Guns-Missing-MuzzleAttachment-Fix]]).
- **Anchor only a rig's root part.** Anchoring a Motor6D-driven part freezes it ([[FPS-Viewmodel-KeyframeSequence-Export]]).
- **Keep the source models** a build script reads. When sources are deleted the build script must skip those weapons and say so, as it now does for the eight pistols and shotguns ([[FPS-RPG-Gamepass-Launcher]]).
- **Blender work** (meshes for weapons and props): load `roblox-blender-modelling` ([[Roblox Skills]], [[Blender Pipeline]]). Never fuse touching parts with a boolean union; keep each part a closed solid; check with backface culling (carried from OBT).
- **Never pose a template rig in Edit** to test an animation: pose a throwaway clone (carried from OBT).
- **No z-fighting, ever (2026-12-05, 2026-12-11).** Layers that touch sit at least 0.06 apart or differ in size; every build is checked with `BuildTools.ZFightCheck`, and the whole world must pass `ZFighting_Test` in the city suite. [[No Coplanar Faces]]
- **Objects placed round the town come from the Creator Store (2026-12-11),** made script-free; no flower pots or planters. [[Design and Asset Workflow]]

## Why

- The developer, 2026-11-30, after looking at the casino heist of 2026-11-28/29 (two new ATMs set into the existing row of five, two new registers and a counter, nine glowing chip stacks, neon obby pads laid over the lounges, the casino's own three computers moved onto those pads): "reuse the assets from the world, don't create new assets unless it doesn't exist. Such as buttons, computers, etc. ... You're just meant to wire and script the robbery and make use of what we have in the game, not build something in the game unless I said so ... please don't overlay objects with objects ... STOP CREATING NEW OBJECTS ... REUSE THE ASSETS."
- `CLAUDE.md`: "ViewModels are built by a re-runnable build script that copies raw meshes rather than consuming them, using a donor-skeleton swap (add a mesh to the core part, never replace it)."
- [[FPS-New-Guns-Missing-MuzzleAttachment-Fix]]: ten new guns lacked the marker and were held as ordinary objects.

## How to apply

- Recipes: [[How-To MOC]]. Animation: [[Animation Pipeline]]. Weapons: [[Weapons and Blaster]], [[Viewmodels and Weapon Animation]].
- Verify a build by reading the result (joint names, part sizes, attachment presence on every weapon), not by the script's exit ([[Verify in Edit and by Screenshot]]).

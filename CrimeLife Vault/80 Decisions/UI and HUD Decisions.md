---
type: decision
tags: [decision, ui, hud]
updated: 2026-12-01
sources: ["CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Shop-Hover-Sound.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass-3.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass-4.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass-5.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Banner-Title-Centring-And-UI-Fades.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Death-Screen-You-Died-And-Alignment.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Landing-Camera-Jolt.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/Notification-Card-Fix-And-Weapon-HUD-Move.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/Notification-Queue-While-Panel-Open.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Kill-Toast-Title-Buy-To-Equip-Knife-Backstab.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Kill-Toast-XP-Line-Gun-Icons-Leveling-Icons.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/Shared-UI-Effects-FOV-Blur-And-Sounds.md", "CLAUDE.md (How to work in this project, rule 6; Systems, UI)"]
---

# UI and HUD Decisions

Calls about panels, the HUD, toasts and the camera. The code is in [[HUD and UI Shell]], [[Notifications]], [[Death Screen]], [[Inventory and Hotbar]] and [[Camera Authority]].

## Standing rules

- **Prefer the shared module over a local rebuild.** If a behaviour exists in `ReplicatedStorage.UI.*` or `ReplicatedStorage.Modules.*`, route through it; most historical UI bugs came from five panels each reimplementing one widget. (`CLAUDE.md`, rule 6)
- **Panel art is Figma-exported slices at 4x**; titles are baked into the banner artwork, so re-centring a title is an export change. (`CLAUDE.md`, Systems)

## Newest first
- 2026-12-01 (developer asleep, recorded calls): the whole HUD leaves and returns in one motion owned by `UI.Panels`; pages move with `Transitions.swap`; weapon images are diagonal everywhere; puzzle pieces are separate full-canvas drawings; the crate roll plays on a 3D stage; the garage and crate rooms are client-only builds above the city. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]
- **2026-12-01: icons are full colour and never tinted; interactivity by attributes.** A tint multiplies the drawn colours dark, so a selected state shows on the plate. `IconName` / `IconStatus` / `IconOnShow` / `HoverLabel` let templates and runtime clones animate with no code; hover labels sit beside a column button and above a row of tabs. [[2026-12-01 GUI Icons Placed and Interactive]]
- **2026-11-30 (night): every GUI pops and fades; the HUD slides; Edit shows the HUD as Play; a CRATES button tops the column.** Pickers "Pop and fade" (0.92 -> 1 with a Back overshoot in 0.22 s, back in 0.15 s; the column slides off the left, the hotbar down), "Edit matches Play" (Edit copies of run-time GUIs, flagged EditPreview and swept at server start; panels switched off), "HUD column, box icon" (Creator Store 'Open Box', lime). Claude: ADMIN one slot above CRATES, beside it where the column would not fit (phones); the admin panel 760 x 520 with aligned edges and the Casino card (picker "Audit and fix all of it"); OBT's guide arrow in lime points straight at the route's goal (picker "OBT shape, CrimeLife lime"). [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]
- **2026-11-30 (late): a city map and minimap, drawn from the real roads; pins are the overhead badges; friends are their profile pictures.** Pickers "Full map + minimap", "Drawn from the real roads", "Map line + world trail"; developer: "use the logos corresponding to teh overheadGUIs ... for friends, use their profile picture". Claude: the minimap doubles as the map button; bottom left above the cash display on desktop (the bottom right is the notification stack's: the first placement covered a toast in Play), top right on touch. [[2026-11-30 Phase 1 First Minute]]
- **2026-11-30: the crate screen is pages, not stacked frames** (developer: "ensure each frame doesn't overlap with each other. They have a blur background, this applies to all frames"; pickers "Case strip, upgraded", "Every menu in the game"). One panel, four pages, one visible at a time; it joins `UI.Panels` (one panel at a time, HUD hidden) and `MenuFovBlur` like every other menu. Weapons without an icon show their model in a ViewportFrame rather than a blank card. Mock-up first in Claude Design, built with CrimeLife's `UITheme` tokens (the account's "Design System" type was not used). [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]

- **2026-11-21: a quest tracker under the stars, an eye bar over the crosshair, a gliding camera.** Pickers "Right side, under stars" (up to 3 quests, tick and fade), "Above crosshair, crouched" (white, amber, red), "Quick 0.2 s" (every camera change). [[2026-11-21 Vault Police Realistic Heat Quest HUD Patrols Sneak Camera Cleanup Underground]]
- **2026-11-18: one notification style.** The heist cards render through the city's notification stack. [[2026-11-18 Open Items Pass]]
- **2026-11-18: `DeathScreenGui` is renumbered and runs `ZIndexBehavior.Sibling`** like the other flipped ScreenGuis. [[2026-11-18 Open Items Pass]]
- **2026-11-18: the failed-load kick text stays specific** and tells the player to rejoin (it already ends "Please rejoin in a moment."). [[2026-11-18 Open Items Pass]]
- **2026-09-24: the kill toast reads "KILLED <Name>"**; the XP line appears only on the Spraypaint kill toast. [[FPS-Kill-Toast-Title-Buy-To-Equip-Knife-Backstab]] [[FPS-Kill-Toast-XP-Line-Gun-Icons-Leveling-Icons]]
- **2026-09-23: notifications queue while a panel is open** instead of being dropped, and flush on close. [[Notification-Queue-While-Panel-Open]]
- **2026-09-23: the weapon HUD moves to middle-right**, "at the user's request". [[Notification-Card-Fix-And-Weapon-HUD-Move]]
- **2026-09-19: the death banner reads "YOU DIED"**, not "YOU WERE ELIMINATED". [[FPS-Death-Screen-You-Died-And-Alignment]]
- **2026-09-19: the landing jolt fix stays light.** Two heavier options (remove the camera bob; strip its roll terms) were declined. [[FPS-Landing-Camera-Jolt]]
- **2026-09-19: FPS and Robbery UI behave the same.** Title centring and fades came over from Robbery; the shared modules stay byte-identical across the two places because they are meant to merge later; the close button is defined once in `UI.Effects`. [[FPS-Banner-Title-Centring-And-UI-Fades]] [[Shared-UI-Effects-FOV-Blur-And-Sounds]] [[Close-Button-Unified-With-Robbery]]
- **2026-09-18: notifications slide in from the top-centre** (later moved; see [[Notifications]]). [[FPS-Figma-UI-Bugfix-Pass-5]]
- **2026-09-18: no death scrim**: in game it dimmed the whole HUD and read as a fault. [[FPS-Figma-UI-Bugfix-Pass-4]]
- **2026-09-18: panels close with the X button**, "as asked". [[FPS-Figma-UI-Bugfix-Pass-3]]
- **2026-09-16: inventory slots and category tabs stay silent on hover** (crossing the panel chimed several times). [[FPS-Shop-Hover-Sound]]

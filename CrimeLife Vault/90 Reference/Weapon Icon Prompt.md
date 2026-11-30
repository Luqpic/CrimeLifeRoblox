---
type: reference
tags: [ui, icons, weapons, prompts, google-flow]
updated: 2026-11-30
sources: ["[[2026-11-30 Map Corners Gun Sideshots Icon Prompt]] (developer: \"give me sideshots fot all teh guns, I wanna recreate the icons but in a more cartoonihs low poly way. I need a universal prompt for it too\")"]
---

# Weapon Icon Prompt (Google Flow)

One prompt for every CrimeLife weapon. In Google Flow: attach the weapon's side shot from `CrimeLifeRoblox/Art/WeaponSideshots/<Weapon>.png` (61 files: 55 guns + 6 melee, transparent background, barrel or tip pointing right), paste the prompt below unchanged, generate. It reads the weapon from the picture, so nothing in it needs editing per weapon. It shares the HUD icons' look ([[GUI Revamp Icon Prompts]]): thick navy outline, glossy cel shading, magenta background that Claude keys out.

## The prompt (paste as is)
> Game weapon icon redrawn from the attached reference image: the same weapon, same silhouette, same parts and the same colour layout, seen exactly from the side and facing right. Cartoonish low poly style: chunky simplified shapes with slightly exaggerated proportions (a bit bigger grip, magazine, muzzle and stock), visible flat-shaded polygon facets, no tiny details, no engraved text or logos. Thick dark navy outline (#0B0E1C) around the whole weapon and around its main parts, flat cel shading with one soft glossy highlight along the top edge, light from the top left. Keep the reference's colours, a little more saturated: metal is cool gunmetal grey, wood is warm brown, polymer is matte. Centered, filling 85% of the width, no hands, no people, no text, no letters, no background scene, no drop shadow. Plain solid magenta background (#FF00FF) everywhere outside the weapon. Square 1024 x 1024.

## If a result drifts
- Wrong weapon or extra parts: add "Match the reference image's outline exactly." to the front.
- Too realistic: add "Toy-like, like a mobile game icon, not a photo." to the end.
- Tilted: add "Perfectly horizontal, barrel level." to the end.

## After Flow
Send the images back; Claude keys out the magenta, crops, uploads them to the developer's account and swaps them into the weapon cards, the hotbar and the crate reels.

## Side shots
`CrimeLifeRoblox/Art/WeaponSideshots/` holds one transparent PNG per weapon (named exactly like the tool in `ServerStorage.Weapons`) and `pages/page1-6.png`, the six contact sheets they were cut from. Made 2026-11-30 in Studio: each tool posed the way the hand holds it (its `Grip`), melee laid flat, scaled to fill its cell, near-orthographic camera (FOV 30), backdrop keyed out.

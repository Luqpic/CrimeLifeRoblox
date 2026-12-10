---
type: reference
tags: [prompt, world, lighting, atmosphere]
updated: 2026-12-11
sources: ["The developer's request, 2026-12-11 night"]
---

# 2026-12-11 Map Atmosphere: Realism and Lively

## The prompt (verbatim)

> For crimelife, I want to improve the map atmosphere. Watch this video and implement teh advice on to our map, I want teh map to feel realism and lively https://www.youtube.com/watch?v=fE1D4aqGnn4

## The video

"Make the most REALISTIC Roblox games with AI" (YorusDevs, 11:44). A Tokyo map taken from a plain import to "peak realism" in 27 steps, each with the line to tell the AI. Transcribed locally (Whisper large-v3 turbo; YouTube refused the captions, HTTP 429), frames read every 12 s.

| # | Step | The video's line |
|---|---|---|
| 1 | Render fidelity | Precise on the map, so far road paint does not thin out |
| 2 | Colour maps | Every material its colour map |
| 3 | Normal maps | A normal map on every textured surface |
| 4 | Roughness and metalness | Roughness and metalness maps on every material |
| 5 | Environment light | `EnvironmentDiffuseScale` and `EnvironmentSpecularScale` to 1 |
| 6 | Real scans | Road, pavement and wall textures from CC0 scans (AmbientCG, Poly Haven) with all their maps |
| 7 | A rougher road | A flat normal map rebuilt from the height map at the size it is used |
| 8 | The golden sun | Clock and latitude until the sun sits low |
| 9 | Your own sky | A warm sky that matches the sun; Roblox's 3D clouds off under a painted sky |
| 10 | Atmosphere | A light haze in the sunset's colour |
| 11 | A skyline | Far buildings in the haze, so no street ends in empty sky |
| 12 | Sharper shadows | `ShadowSoftness` 0.2 |
| 13 | Light parts | Soft invisible lights in the shaded streets, no shadows, to fake bounce light |
| 14 | Contact shadows | Ambient occlusion baked in Blender, laid on the ground |
| 15 | Rounded edges | Bevel every hard edge 2.5 cm in Blender |
| 16 | Grime | Dirt at the feet of walls, rain streaks, road patches, manholes, oil, worn paint |
| 17 | Every building its own shade | Each building its own shade of each wall material |
| 18 | Trees | Crowns of leaf cards round the old blobs |
| 19 | Street furniture | Rails, poles with wires, lamps, signals, vending machines along the kerbs, gaps at crossings |
| 20 | The wet floor | Wet asphalt, puddles where the road sags |
| 21 | A bit of gloss | Walls a little glossier, metals smoother |
| 22 | The glass | Darker and glossier, still see-through |
| 23 | Glowing signs and lights | Signs at 55 %, real lights in front of the big screens |
| 24 | Camera effects | Bloom, sun rays, a light colour grade |
| 25 | Depth of field | Focused on what the camera looks at, no blur up close |
| 26 | Wind and dust | Wind, with dust floating in the sunlight |
| 27 | The edit | Motion blur, grain and a vignette in the video edit; city sound; rain as a switch |

Roblox's limits the video names: it reflects only the sky, has no volumetric light, no bounce light, no contact shadows, textures max 1024 px.

## Picker answers (2026-12-11)

- **Buildings:** "Real walls, keep the colours" (scanned textures, every building keeps its colour and pattern).
- **Lively extras:** all four: dust and leaves in the wind; more street props; birds and steam (pigeons that scatter, manhole steam, flags); rain as a switch.
- **Wet roads:** "Dry, a few puddles".
- **Studio:** "I suggest wait until it stops by itself (since another claude session is using it), then you do your task. I won't be around as I want to sleep". So: wait for Edit, build to the end with no questions, nothing saved (saving was not given).

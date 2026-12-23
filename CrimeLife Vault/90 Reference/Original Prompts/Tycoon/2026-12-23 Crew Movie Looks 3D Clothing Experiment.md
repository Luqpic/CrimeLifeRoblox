---
type: prompt
tags: [prompt, crew, looks, layered-clothing, blender]
updated: 2026-12-23
sources: ["The developer's request, 2026-12-23 (separate chat)"]
---

# 2026-12-23 Crew movie looks and a 3D clothing experiment

## The prompt (verbatim)

> For crimelife, I believe the crew doesn't look like their movie counterparts. What I want you to do is study teh looks of each character from the internet, scout the roblox marketplace to find themost suitable, hair, accessories (including side, front and back if necessary) and for clothing, I was thinking of doing abit of 3d clothing in them but we'll experiment first with one character and if it looks good, we'll go with that route, but if not then we stick with classic shirt and pants.
>
> To make the 3d clothing, I found this video and i need you to study this video: https://youtu.be/HyRNYkxUO2Q?si=vZ4OERcIlk5wrKPx
> It teaches how to make good 3d models and I need you to use the necssary tools, I have blender, nano banana 2.1 via google flow in chrome.
>
> Please ensuer all characters looks 1:1 to their real counterparts (I'll change the names of the characters later)

Skills named: `superpowers:using-superpowers`, `watch-youtube`.

## The pickers

| Question | Answer |
|---|---|
| Test character | "Thomas Shelby (Recommended)" |
| What is 3D | "Outer layers only (Recommended)": coat, waistcoat and collar as one piece; the rest classic |
| Faces | "Calmer Roblox heads (Recommended)": animated Roblox heads, serious ones that fit; beards, brows, scars from accessories |
| The other 44 | "Test first, then all (Recommended)": stop after the test for the developer's verdict |
| Where to dress and photograph him (the Mac was out of memory, 24.4 of 25.6 GB swap) | "I'll close a window first", then a small lab place |
| The painting (Dia closed every tab, so no Flow) | "Current cloth is good": keep the code-painted cloth, no Flow |

## The video's method (YorusDevs, "UV-guided texturing")
Code places, the image model paints. 1 model in Blender from the reference with small rounded edges; 2 unwrap with no
overlaps, export the UV layout; 3 an edge guide on the same layout (ivory where an edge sticks out, red where it folds in);
4 a style picture; 5 send layout, edge guide, style, in that order, and ask for the whole sheet flat; 6 put it on the model;
7 a grey height map in the same spot, then normal, roughness, gloss; 8 render every side, repaint what was missed.
Their fixes: brush size in pixels, uneven pressure, broken edges; connected planes; wear across corners; 4K for close-ups.

## The verdict and the second prompt (2026-12-23, verbatim)

> In terms of faces, I don't mind some of them sharing similar faces. Fix some part of Thomas Shelby's cloth and continue for the rest of the batch. Also save this pipeline as a skill so it can easily be reused

| Question | Answer |
|---|---|
| What to fix on Thomas | "Neck gap at the collar" and "Coat tails" (sleeves, shoulders, cuffs and chest were offered and not picked: they stay) |
| Where the 45 go | "Lab first, then the game (Recommended)": all in the Crew Look Lab with before and after sheets, the developer says who needs changes, then the main game |

## Third message (2026-12-23, verbatim)

> You can use subagents for this session for more effective output

## Fourth message, the review (2026-12-23, verbatim)

> - Find a workaround to improve the blurry clothes, maybe can use google flow. Or any other method for textures or can use blender
> - For the names, I still want some reference to their real counterparts but just subtle hints only
> - Trevor has different color for his hair and beard, I don't liek that. Change it and check for other characters too
> - Grive has his hat floating and not touching his scalp, fix this anc check for other characters
> - Eye patch dude doesn't even havehsi eye patch aligned with his eyes
> - Not a big fan of joker because you can see his original skin color with his face bit on it covered with teh joker mask, just make his face white
> - I love these characters, I want you to brainstorm, find 30 more characters and  build them. Use the same pipeline as well thatwe just did.

---
type: reference
tags: [prompt, original]
updated: 2026-12-01
sources: ["developer message, 2026-12-01 night, before sleeping"]
---

# 2026-12-01 Big Batch: Cinematic Crates, Cars, Puzzles, Optimisation

Verbatim:

> Additions:
> - Add rolls for admins to control
> - The rolling GUI looks meh, it doesn't feel climatic. I like OBT's one because it feels cinematic, I wnat that too for Crimelife.
> - I want to add cars, we can reuse the system from OBT where you see your own customised car on a garage (use a placeholder for now), find in creator store for low poly car mesh. Find variants. However what makes this different is that you can buy different cars and you can spawn where you want (put your cursor anywhere in the viewport, if its green it can spawn, if its red, something is blcoking them from spawning), use pinterest to find interesting layouts for the garage game UI to see how to build the garage menu.
>
> Bugs:
> - fix the UI for teh puzzles, they don't look clean, their GUI are cropped out and have their edges trimmed. I want individual elements added on top of each other. Rework on the puzzle GUIs again especially the lockpick
> - fix teh UI of the weapon info page, it looks awful. Just revamp it to your own liking. take inspiration from pinterest and the internet to see better examples of how tehy strcuture it [Image #8]
> - I want the cards to be 3d
> - The map is teh only to slide when I opena  new frame, I want all teh GUIs to be synchronised when fade out and fade in
> - There's no transitions between changing frames such as pchanging teh page and whatnot, add interactove transitions between them.
> - Map is not updated real time, [Image #9]
> - The game feels quite laggy and low fps, I need you to do heavy optimisation on this game
> - [Image #10] Fix the alignment of teh words and numbers on teh GUI, also add a small logo of teh weapon behind teh GUI
> - I don't like the weapons being compressed or stretched out, I suggest make all teh weapon images diagonal [Image #11]
>
> This is a big batch because I wanna sleep now so if you ahev questions, ask me now

Images: `assets/2026-12-01-big-batch-8.png` (weapon info page: AK47 detail, tiny upright model in a black well, plain stat bars), `-9.png` (minimap), `-10.png` (ammo readout: "AR-18" crowded at the left of "30 /30"), `-11.png` (hotbar: Crowbar and MP9 icons squeezed into square slots).

Picker answers:
- Admin rolls: all four: give rolls and keys; force the next roll (rarity or weapon); reset pity; server-wide free roll.
- Roll stage: "A 3D crate stage (Recommended)": the menu slides away, letterbox bars, the camera cuts to a lit crate room; the crate shakes and bursts open, real 3D cards circle clockwise and the winner flips in front of the camera.
- 3D cards: "Crate roll cards (Recommended)" and "Crate select cards" (the Standard and Premium cards tilt and lift in 3D).
- Lockpick: "Same game, redrawn (Recommended)": today's timing game rebuilt from separate drawn pieces stacked on each other, with motion.
- Car price: "Cash only (Recommended)".
- Car spawn: "Near you, one car (Recommended)": ground within about 150 studs, one car out at a time (a new spawn removes the old), short cooldown, never inside a building or on another car.
- Garage: "OBT's full set": paint, rims, underglow and upgrades (engine, tyres, handling).
- Optimisation: "Small visual trades OK (Recommended)": code and network first, then streaming, fewer shadows on small parts, distance culling, cheaper lights; the city looks the same at a glance.

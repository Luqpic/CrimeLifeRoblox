---
type: reference
tags: [prompt, original, tycoon, vehicles, police, civilians, animation, arrests, bank]
updated: 2026-12-05
sources: ["The developer's message, 2026-12-05 night, with two picker rounds and one follow-up"]
---

# 2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props

Verbatim:

> Bugs:
> - You shoudl break out of any GUI or menu when you are in handcuffed mode
> - When you are in arrested mode, hide all of your GUIs, zoom in teh camera slightly to focus that you got handcuffed
> - You can hurt other cars but not your car
> - Teh car collide with objects is very sensitive, even when I believe the car hasn't collided yet, it has collided with teh objects especially wehn I am driving in narro wareas like behind teh slowfoodds
> - When I aim using my weapons, teh camera would not glide (equip then right click, teh amera imemdiately zooms wihtout glide)
> - When you crash into anotehr car, that car will bug
> - You can get out of teh car when you crash into a car that explodes (the player must stay in the car)
> - WhenI was inside of teh vault in teh bank, teh polices spawn right inside o fthe vault, it should spawn outof the vault. (change teh open and close vault prompt from 15 secs to 5 seconds)
> - I saw a floating police cars duieng  the chaotic chase
>
> Aniamtion:
> - Add crawl animation for enemies/police/civilians when they are crawling
> - Add a stomp finisher (only happens when they are in teh ground or crawling)
>
> Changes to police:
> - Armed police comes once you are in 4 stars or abive
> - Police can't do roll, only the armed one can
>
> Additions:
> - Add more props to civilians, than just suitcases
>
> Then do bugs finding and fixing, ensure to ask yourself whether the decisions and teh output is fun and as intended as our vision and not buggy too
>
> I wanna sleep so ask me questions now

Follow-up, after the pickers: "Also hitting civilians/police/enemies by your car does minor damage, way lesser than objects".

Picker answers (2026-12-05 night):
- Clips: "Animation skill, GIFs after (Recommended)" (Route C in the open Blender, Claude's own plan with no check-in, uploaded to group 4998611, GIFs for the morning).
- Crawling: "Crawl away, then get up (Recommended)" (civilians, police and gangs at low health drop and crawl slowly away; civilians beg, police and gangs cannot shoot while down; any hit or a stomp finishes them; left alone about 8 s they get up: civilians run, police and gangs fight on).
- Stomp: "Finisher prompt on bodies (Recommended)" (the existing finisher prompt over anyone on the ground or crawling; same XP and cash bonus as the other finishers).
- Cuffed view: "Only the break-free puzzle (Recommended)" (any open menu closes, the camera moves in a little, HUD hidden, the puzzle stays).
- Civilian props: all four: "Phone and coffee", "Shopping bags", "Backpack and handbag", "Umbrella and newspaper".
- Saving: "Yes, save the local file (Recommended)" (save `Crimelife city.rbxl` at the end, then refresh the git mirrors; never publish).
- Armed police: "A mix from 4 stars (Recommended)" (regular police only below 4 stars; from 4, about half of each new squad Armed Police; only they roll).
- Own car hit: "Half of it" (your car loses half of what the car you hit loses).
- Ram damage: "Your car takes little (Recommended)" (running people over costs your car only a little health, far less than walls, trees or cars).

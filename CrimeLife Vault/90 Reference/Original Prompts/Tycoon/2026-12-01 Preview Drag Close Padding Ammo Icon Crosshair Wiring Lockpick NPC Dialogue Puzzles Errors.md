---
type: reference
tags: [prompt, original, tycoon]
updated: 2026-12-01
sources: ["The developer's message, 2026-12-01 (night)"]
---

# 2026-12-01 Preview Drag, Close Padding, Ammo Icon, Crosshair, Wiring, Lockpick, NPC Dialogue, Puzzles, Errors

Verbatim:

> For the icons, just give me in this chat, easy fo rme to navigate
> Bugs:
> - Let me drag and rotate the cars and weapons in tehir preview
> - The x is too big inside of the circle, please ensure there's some space and padding inside of it.
> - The cards overlap with the invnetory[Image #21]
> - [Image #22] Put the bullet icon on the left side of teh box, and mak eit big and clear
> - After some extensive gameplay, the crosshair disappeared
> - When I right click, while trying to spawn the car, it disappeared
> - [Image #23] There's a bug with teh wiring gui
> - Make the lockbogger but keep teh circle same size, also the meter, the bottom edges of the fill isn't teh same shap as its container [Image #24]
> - When I carry an item, teh yellow gui is blank
> - The logos for teh notification is too small
>
> Changes:
> - For pattern memory, start the pattern sequence atleast 1 second, not imemdiately when opening the GUI. Also be forgiving
> - For teh NPC interactives, slide the camera behind teh player and teh npc's head looks at the player (only if teh player is infront of the npc), the player cannot interact with the npc from behind, tryna put some realism
> - Revamp the overhead GUI for the npc, I thought about making it on teh side like a side chat GUI but overhead for them, then your cursor becomes free (because your camera will be locked on to teh NPC from behind your character) and select teh choices, also please ensure the overhead gui o fthe text of teh NPC doesn't scale as I go further or nearer [Image #25]
> - add hints for guessing word puzzle, also fix thsi awkward UI, ensure to check all teh puzzle UI and their logo and title doesn't become awkward like this [Image #26]
> - Make the overheadGUI of the robbery places can be seen from far away 'but becomes small as fixated'
> - When tehre's a error like lwo money to purchase, make it red, turn it into a notification taht comes form the bottom right side

Image #21: the weapon shop, the weapon cards' grid running over the loadout slots on the left. `assets/2026-12-01c cards overlap inventory.png`
Image #22: the weapon card (MP5-SD, 30 / 30), a small bullet beside the count. `assets/2026-12-01c ammo card bullet.png`
Image #23: the wire splice, a plug with its cable and a tiny dragged wire far to its right. `assets/2026-12-01c wiring bug.png`
Image #24: the lockpick padlock with the dial. `assets/2026-12-01c lockpick.png`
Image #25: an NPC dialogue: a big gold bubble over the screen top, three small choices with green dots on the right. `assets/2026-12-01c npc dialogue.png`
Image #26: a puzzle title bar, MASTER COMPUTER, the laptop icon stuck on the frame's top left edge. `assets/2026-12-01c puzzle title.png`

Picker answers:
- NPC chat: "Chat thread": the NPC's line is a bubble beside their head; your choices are reply bubbles on the right side of the screen, like a messaging app.
- Robbery overheads: "Shrink to a fixed small size (Recommended)": full size up close, shrinking with distance to a small fixed size, then visible across the whole map; name and status hide when small, the logo and state ring stay.
- Pattern memory: "3 tries, replays on a miss (Recommended)": a wrong press flashes red, the pattern replays slower, costs one of 3 tries; slower flashes; about 1.2 s before the pattern starts.
- Word scramble hints: "Clue + reveal letters (Recommended)": a clue line under the letters, plus a HINT button revealing one letter in place, up to 2 per word.

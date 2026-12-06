---
type: batch
tags: [batch, crew, gui, camera, world]
updated: 2026-12-06
sources: ["CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.CrewStage.luau", "CrimeLifeRoblox/CityScripts/StarterGui.CrewGui.CrewController.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.CrewService.luau", "[[2026-12-06 Crew Preview Room]]"]
---

# 2026-12-06 Crew Preview Line-Up

## Asked for
A background behind the crew menu "just like the garage" (later swapped for the tycoon) showing all the characters ([[90 Reference/Original Prompts/Tycoon/2026-12-06 Crew Preview Room|2026-12-06 Crew Preview Room]]). It went through three shapes in one session:
1. **Tiers** (first pickers: all 25 with unowned silhouettes, a police line-up wall, slots on podiums and the rest on tiers, existing idles). Built and shown in Play, then replaced: the developer meant "one by one".
2. **A row the camera slides along** (pickers: camera slides, all 25, your 5 slots first). Built and shown, then replaced by the developer's fuller description.
3. **One at a time, up close, walking on and off** (final): the camera stays on one mark; Next walks the one in front off to the side until hidden and the next walks in; the whole screen is background; the mugshot height chart is *built* (strips on a lit wall), not a flat picture.

## What changed
**Room** (`Workspace.CrewRoom`, built in Edit, `ModelStreamingMode` Persistent, at -600, 2600, 0 next to the garage room at 600 and the crate stage at 0):
- A closed room (floor, ceiling, four walls) lit only by its own strip lights, so it looks the same by day and by night.
- The back wall is concrete plaster with the height chart built of strips: one every 2 cm (1 stud = 30 cm), a heavier one every 10 cm, 40 to 260 cm, numbers painted each side (`HeightChart`). Baseboard and moulding.
- `Spots.Center`: the mark (a tape strip), its pivot the feet facing out, with a `StandIn` rig (The Boss's look) for Edit. `Crew.CrewService` removes every `StandIn` at start.

**Looks for the client** (`Crew.CrewService.buildLooks`): each dressed look is also copied, stripped of weapon, sounds, ragdoll joints and AI values, into `ReplicatedStorage.CrewLooks`.

**Stage** (`ReplicatedStorage.Crew.CrewStage`, client, new):
- `order` puts your 5 slots first (their member, or nobody), then every other character by rarity, Legendary first.
- The camera frames one character from the knees up into the free part of the screen (`frame`: centred in a screen rectangle by sliding, not turning), FOV 40.
- Next: the one in front walks off to the left past the screen's edge, the next walks in from behind the sheet (Prev: the other way), turns to the camera and shows off once (its ability clip, or a wave or cheer). A press mid-walk finishes the walk at once.
- Only the one in front and the one walking exist; unowned ones are black with a "?" plaque on the chest in the rarity's colour.
- The camera keeps its own CFrame, so `UI.CameraShake` no longer reaches the menu. A key light and a shadowing top light follow the mark.

**Menu** (`CrewGui.CrewController`):
- `<` and `>` buttons (new in Edit, styled as RECRUIT); also a swipe, Q / E, the arrow keys and L1 / R1.
- The sheet shows the one in front: a slot as before; another owned character with TO SLOT n (a swap into the first empty slot, else the selected one, else the first open one); an unowned one as "???" with its rarity and RECRUIT, or HIRE $ for players without the crate.
- No slot card is highlighted while a non-slot character is in front. The old over-the-shoulder camera is gone.

## Decisions
Claude's calls, to confirm ([[CrimeLife Tycoon Decisions]]):
- **Empty and locked slots are empty marks** in the line (the sheet says how to fill or open them).
- **No number placard:** only one suspect shows at a time; the sheet and the < > buttons carry the place.
- **Drag to turn was dropped** for the line-up: a swipe moves along it instead.
- **Idles:** the player's own idle plus the civilians' standing loops (queue wait, look around, device, phone) by roster order.

## Asset sources
No new assets: the room is Parts and SurfaceGui text; clips are existing ones (the 7 crew clips, Roblox's wave and cheer, the civilians' loops).

## Statement check
- **"Common sense, the whole feature":** every input reaches every character (buttons, swipe, keys, pad); empty and locked slots explain themselves; an unowned one says how to get it; a look still loading on the server walks in when it arrives.
- **Edit is the truth:** the room, its Center and a stand-in rig, and the < > buttons exist in Edit; the game reads the Center (move it and the game follows).
- **Mobile first:** the frame fits the free rectangle measured from the GUI each frame; the buttons are 44 x 64 px; swipe works on touch.
- **Camera home:** set before saving and again after.

## Verified
**In Play** (test roster set by attributes: Brick, Titan and Echo in slots 1 to 3, Goldie and Viper owned):
- Opening: Brick up close in the free area, mid-shove (screenshot); no sky or floor edge in view.
- Next: Titan walking in side-on mid-transition, then square to the camera (facing dot 1.000, offset 0) playing his slam.
- Four quick presses reach The Boss (locked): silhouette with a gold "?" plaque, the sheet "??? · LEGENDARY · NOT IN YOUR CREW · RECRUIT".
- Prev: he walks off right behind the sheet; slot 5 shows an empty mark and "SLOT 5 · LOCKED · Buy slot 4 first."
- Camera shake: a strength 3 shake moved the camera 0.181 studs before the crew camera's step and 0.0000 after it.
- A tap on a neighbour (row version) and the GUI inset fix measured by screenshots.

**Tests:** city suite 471 / 471 (`Crew_Test` one new case: the order, the framing projects the box centre to the rectangle's centre and fits it, the Center exists). Heist `RunAll` 788 / 0 earlier this session (heist code not touched since).
**Console:** no crew warnings or errors, server or client.
**Pushes:** CrewStage, CrewController, CrewService and Crew_Test equal in Studio and in the saved file (length and Adler-32; `rbxl_sources.py` 4 / 4).

## Not verified
- A phone-sized viewport and a pad (L1 / R1 and Q / E untested; the < > buttons and the mouse swipe path tested).
- The swipe with a real touch drag (mouse drag only).
- Two players opening the menu at once (each sees their own local actors; the room is shared).
- No mutation run.

## Left open
- Portraits, "rob with me", B7.
- Swapping the room for the tycoon later: a `Center` in the tycoon and `CrewStage.ROOM_NAME`.

## Links
[[Crew]] · [[Vehicles and Garage]] · [[2026-12-06 Crew Ability Clips]] · [[Camera and Input Traps]] · [[UI Layout Traps]] · [[Billboard and World GUI Traps]]

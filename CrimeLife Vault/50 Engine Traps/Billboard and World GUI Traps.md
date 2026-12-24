---
type: trap
tags: [trap, ui, billboard, surfacegui, prompts]
updated: 2026-12-24
sources: ["CLAUDE.md (Known traps)", "70 Batches/FPS System/FPS-Dialogue-Responses-Clickable-Fix.md", "70 Batches/FPS System/FPS-Billboard-Scale-And-Cash-Drop-System.md", "70 Batches/Robbery System/Prompt-Closes-When-Disabled.md", "OBT Vault/50 Engine Traps/Billboard and World GUI Traps.md (generic traps)"]
---

# Billboard and World GUI Traps

BillboardGuis, SurfaceGuis, custom ProximityPrompt UI and GUIs placed in the 3D world. Systems: [[Nameplates and Billboards]], [[Quests and Dialogue]], [[Robbery Prompts]].

### A GUI parented into the world is never clicked (Known trap)
- **Symptom:** dialogue replies were visible but ignored hovering and clicking, with or without a weapon in hand.
- **Cause:** only GUIs under the player's own PlayerGui are hit-tested for the mouse. A BillboardGui or SurfaceGui parented on a world object is drawn but never put in front of the mouse.
- **Fix:** host the GUI in `StarterGui.QuestResponsesGui` (PlayerGui) and point its `Adornee` at the current quest giver.
- **Disproved first:** the weapon's mouse lock swallowing the click (the replies were just as dead with nothing equipped; that change was reverted), and drawing through walls bypassing the click test (turned back on).
- **Bit us:** [[FPS-Dialogue-Responses-Clickable-Fix]].

### BillboardGui size: Scale is studs, Offset is pixels (Known trap)
- A Scale size grows and shrinks with distance like a world object; an Offset size stays the same on screen. Pick deliberately for nameplates and stat billboards (the stat billboard was scaled up 25% for legibility in [[FPS-Billboard-Scale-And-Cash-Drop-System]]).

### A BillboardGui in PlayerGui resets on spawn
- `ResetOnSpawn` defaults to true, so a billboard parented into PlayerGui is replaced on death and code holding the old reference fails. Set `ResetOnSpawn = false` ([[UI Layout Traps]]).

### A custom prompt UI must react to Enabled itself
- **Symptom:** a prompt's face stayed on screen indefinitely after the prompt was switched off.
- **Fix:** the custom `PromptUI` now fades out and destroys its billboard when `Enabled` goes false (measured: 1 billboard mid-fade, 0 after). General to every prompt the game gates by `Enabled`. [[Prompt-Closes-When-Disabled]] (Robbery System).

### StudsOffsetWorldSpace follows the Adornee's axes (OBT)
- On a rotated part the board sits off to the side. Convert first: `part.CFrame:VectorToObjectSpace(worldOffset)`.

### SurfaceGui on a Top face runs along Z (OBT)
- Turn the part 90 degrees for text along X.

### SurfaceGui.MaxDistance uses the editor camera (OBT)
- A capture from a far camera shows no text. See [[Screen Captures]].

### Glass hides transparent things behind it (OBT)
- A BillboardGui or transparent part behind Glass is not drawn: put signs in front of the glass.

### A cloned billboard brings its old scripts (OBT)
- A template with Scripts inside runs them once the clone is in Workspace and overwrites your labels. Destroy every `LuaSourceContainer` in the clone, or keep templates script-free.

### ApplyDescription replaces a dynamic head (OBT)
- `Humanoid:ApplyDescriptionAsync` swaps a MeshPart head for a new instance; tags adorned to the old head point at nothing. Re-point after applying (relevant to [[FPS-Enemy-Marketplace-Outfits]]-style outfit changes).

### Captures skip some billboards (OBT)
- Client captures skip AlwaysOnTop BillboardGuis and BillboardGuis held in PlayerGui. Judge by properties ([[Screen Captures]]).

### A Custom style ProximityPrompt has no touch target (2026-12-01)
With `Style = Custom` Roblox draws nothing, so a phone has nothing to tap: no prompt in the city could be used on touch. The custom face must call `prompt:InputHoldBegin()` on a touch and `InputHoldEnd()` when it ends (`UI.PromptUI`). [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

### Captures skip run-time billboards (re-hit 2026-12-01)
The car's prompt face (and a plain green test billboard) never showed in a client capture though every property read right. Judge prompts by pressing the key and reading the result. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

Related: [[Engine Traps MOC]] · [[UI Layout Traps]] · [[Camera and Input Traps]]

## An always-on-top billboard never showed in the Studio screen captures (2026-12-02)
The FINISH THEM pill (a BillboardGui in PlayerGui, `AlwaysOnTop = true`) read as enabled, visible, sized and skinned, yet two `screen_capture`s showed nothing; with `AlwaysOnTop = false` it drew at once. Whether a live client draws it was not tested: keep world labels not always on top (like the nameplates), or check on a real screen. A billboard's children report `AbsolutePosition` in the billboard's own canvas, so compare two billboards by their shared anchor, not by those numbers. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## A UIScale under a BillboardGui scales Offset only (2026-12-02)
Parented to the BillboardGui itself, a UIScale 0.5 halved an Offset-sized child (50 x 20 to 25 x 10) but left a Scale-sized frame at the full 170 x 40 canvas. To scale a whole plate, put the UIScale on its root element, anchored at its centre (it then scales about that centre; 0.5 gave 85 x 20 at 42.5, 10). Stud sizes (Size's Scale) alone do not keep a kit plate in proportion either: the kit's padding is pixels and ate the text (11 x 4 px of text in a 99 px plate at 16 studs). [[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

## The MCP mouse tool does not press a BillboardGui button (2026-12-03)
`user_mouse_input` clicks at the billboard's projected screen point (by coordinates or `instance_path`) did not fire the cuff prompt's button (five tries), and `user_keyboard_input` lands 15 to 23 s late. A flow behind a world-space button cannot be walked by the tools; test its pure parts (the pin maths) and ask the developer for the live run. [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## A ViewportFrame inside a SurfaceGui draws nothing (2026-12-08)
The crate stage's card faces (a SurfaceGui, Face Back, `LightInfluence` 0) were to show a 3D bust. A ViewportFrame there drew only its border: no character, no plain test part, not even a green `BackgroundColor3`. The same copy in a ScreenGui drew at once. Show 3D characters in a ScreenGui (the reveal panel) or as real parts in the world (the pedestal hero). [[70 Batches/2026-12-07 Night Real Names Idles Props Police Crew Polish|2026-12-07 Night Real Names Idles Props Police Crew Polish]]

## A kit-skinned plate ignores its frame colour (2026-12-06)
`UI.Kit` lays a `KitSkin` image over the frames its `KitMap` rule names. A piece like `FillRed` is a fixed picture: the crew plate's fill, set green on the server and green on the client, still drew red. To recolour a skinned frame, map it to a `*White` piece with `TINT` (the image then takes the frame's own `BackgroundColor3`); for a copy of a shared plate, rename the copy (here `CrewGUI`) and give it its own `Billboard:<name>` rule, so the original keeps its look. [[70 Batches/2026-12-06 Crew B2 One Follower|2026-12-06 Crew B2 One Follower]]
- **A BillboardGui adorned to a client clone's `UpperTorso` did not draw** (Enabled, AlwaysOnTop, sized, on screen, still nothing); a clear Part welded to the torso with a SurfaceGui did. [[70 Batches/2026-12-06 Crew Preview Line-Up|2026-12-06 Crew Preview Line-Up]]

## StudsOffset leans with the camera (2026-12-10)
- **Symptom:** a plate over a head sits off to one side or behind it from a high or low camera ("isn't vertically centered on top").
- **Cause:** `BillboardGui.StudsOffset` is in the camera's frame: its Y lifts toward the screen's up, not the world's.
- **Fix:** lift with `StudsOffsetWorldSpace`. [[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]

## `screen_capture` leaves out always-on-top BillboardGuis (2026-12-24)
- **Symptom:** signs, prompt faces and price tags are missing from the picture although the player sees them.
- **Cause:** the capture does not draw BillboardGuis with `AlwaysOnTop = true`.
- **Fix:** set `AlwaysOnTop = false` on the client for the picture only. [[70 Batches/2026-12-24 Crew Stays At Work And First Roll|2026-12-24 Crew Stays At Work And First Roll]]

## Two prompts on one key, side by side (2026-12-24)
- **Symptom:** E at the free crate ripped scrap off the wreck beside it.
- **Fix:** give one of them the key alone: hide the other by a player attribute (`HideIfPlayerAttribute`). [[70 Batches/2026-12-24 Crew Stays At Work And First Roll|2026-12-24 Crew Stays At Work And First Roll]]

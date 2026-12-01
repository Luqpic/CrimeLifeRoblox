---
type: batch
tags: [batch, gui, npc, dialogue, puzzles, vehicles, weapons, notifications]
updated: 2026-12-01
sources: ["[[2026-12-01 Preview Drag Close Padding Ammo Icon Crosshair Wiring Lockpick NPC Dialogue Puzzles Errors]] (prompt, 4 picker answers)", "Studio session 2026-12-01 night (local file Crimelife city.rbxl)"]
---

# Drag Previews, NPC Chat Thread, Puzzle Fixes, Red Errors

## Asked for
Drag and rotate the car and weapon previews; room inside the close X; the weapon cards no longer over the loadout slots; a big, clear bullet on the left of the ammo card; the crosshair that vanished after long play; right click no longer ending car placement; the wiring GUI bug; a bigger lock with the same dial and a meter fill shaped like its tube; the blank yellow GUI while carrying; bigger notification logos. Pattern memory waiting at least a second and forgiving; NPC talks with the camera behind you, the NPC's head on you when you are in front, no talking from behind; the NPC's speech as a side chat overhead that never scales with distance, the cursor free for the replies; word puzzle hints and tidy puzzle titles and logos everywhere; robbery overheads seen from far away, small; errors (not enough cash) as red notifications from the bottom right. Icon prompts in the chat. Picks: NPC chat "Chat thread", overheads "Shrink to a fixed small size", pattern "3 tries, replays on a miss", hints "Clue + reveal letters". Prompt: [[2026-12-01 Preview Drag Close Padding Ammo Icon Crosshair Wiring Lockpick NPC Dialogue Puzzles Errors]].

## What changed
**Previews**: `UI.DragSpin` (new): drag a GUI (or any free spot of the screen) to turn a model, mouse or touch, with a little spin after the release. The weapon page turns and tilts the weapon (the sway fades while you hold it and returns after), with a DRAG TO ROTATE pill on the stage until the first drag. The garage turns the car from any free spot; its slow show turn resumes 2 s after.

**Close X**: the kit's Close art redrawn with a smaller X (`kit.py` close_btn, d 6), uploaded 136856886761213, 15 Edit images swapped.

**Weapon cards over the slots**: cause in `UI.Transitions.swap`: closing a panel mid-swap cancelled the old page's fade, so its "back at rest" step ran while the 36 px drift was still moving, and the drift then left the page 36 px left (the grid and tabs over the loadout slots). The step now cancels the drift first. Reproduced (open a weapon, close at once, reopen) and gone after the fix.

**Ammo card**: the bullet is the card's own (out of the count's row), 48 px at the left, turned a little; hidden for melee (`GuiController`).

**Crosshair**: each weapon in the backpack has its own `ReticleGui` and `BlasterGui`; `UI.Panels` looked them up by name and found only the first. A weapon that arrived while a panel was open (bought in the shop, won from a crate) was sent away and never brought back: no crosshair or ammo card for it. Panels now walks every HUD GUI, duplicates included, and returns everything it sent away. Seen: a gun given with the shop open has its crosshair after closing.

**Car placement**: right mouse turns the camera (it used to end placing); Q, the pad's B or the new CANCEL button end it; R or the new ROTATE button turn the car (phones had no way to rotate or cancel). The placing bar is narrower and left of the quest card (it covered it).

**Wire splice**: the kit rule for the plugs (`WireSplice.Body.L*`) also matched the dragged wire `Live` and drew a plug squeezed into a 6 px line; the wire's own rule now comes first (a cable, 10 px like the placed wires).

**Lockpick**: padlock 334 x 268 and shackle 183 x 173 around the same 200 px dial, the window 520 tall so nothing crowds the title or hint; the meter is a clip inside the glass (7 px in) holding a gold capsule pinned to the bottom, so the fill's bottom is the tube's round bottom and its top is level (`HeistClient.applyProgress`).

**Carrying**: the DROP SUPPLIES button's words were baked into the old picture; it is now gold kit button with the duffel icon, DROP SUPPLIES and the key (BACKSPACE, Roblox's own drop key, which now drops), 300 px wide, above the XP bar (it sat on it). It was also a "clear" element, so the kit hid its skin.

**Notifications**: the card's left badge is the logo (34 px, was an 18 px inline icon) on a navy square; a second icon stays inline at 20 px. `NotificationController.error` (red badge and title, shown at once even with a panel open, in front of panels) and `notEnoughCash(missing)` ("You need $X more."). Wired: weapon BUY or UPGRADE without the cash, gamepass weapons, skins without Spraypaint, crate rolls (cash, keys), garage purchases and upgrades, refused parking, failed hacks.

**Pattern memory**: 1.2 s before the first pattern (0.8 s before later ones), slower steps (0.55 s lit, 0.15 s gap), 3 tries, a miss replays the same pattern slower (0.75 / 0.2) and says when it is the last try.

**Word scramble**: every word has a clue line; HINT (2 a word, a server request) reveals one letter of the server's word in its place, shown as a pattern (T _ _ F T); typing is kept across a hint; HINT and RANDOMISE share the bottom row. `MasterComputer` merged with Studio's 2026-11-28 casino changes (they were never mirrored).

**Puzzle titles**: every puzzle title's icon sits 8 px left of its drawn text, centred on it, inside the frame (`IconFxBinder` aligns any `TitleIcon` beside a `Title` in Play, from the text as drawn); Edit copies grouped too.

**Robbery overheads**: visible across the whole map (MaxDistance infinite), 100 px up to 120 studs, shrinking to 44 px by 700 studs and staying that size (`HeistClient`).

**NPC conversations** (`ReplicatedStorage.DialogModule` rewritten, same API; now mirrored): the NPC's line types into a chat bubble beside their head (`StarterGui.NpcChatBubble`, a pixel-sized BillboardGui: never grows or shrinks with distance); your replies are reply bubbles on the right (`StarterGui.NpcChatGui`: YOUR REPLY, numbered kit buttons that turn lime on hover, LEAVE); the camera glides over your left shoulder onto the NPC, you turn to face them and stand still, your weapon is put away, the cursor is free, the HUD steps away (Panels "Dialogue"); 1 to 9 answer (bound above the hotbar, so they no longer equip weapons), Q or B or LEAVE leave; on leaving the camera glides back. NPC heads follow you while you are in front within 16 studs (through `ShoulderCamera.joint`, which handles the AnimationConstraint necks these rigs use); from behind the prompt does not show and talking is refused.

## Decisions
- NPC talk is a chat thread: bubble beside the head, replies on the right; the camera over the left shoulder.
- Errors are red notifications at the bottom right that never wait for a panel; everything else still waits.
- Number keys and Q belong to the conversation while it is open.
- Robbery overheads never disappear with distance; they stop shrinking at 44 px.
- Pattern memory: 3 tries, slower; the word scramble gives a clue and up to 2 letters.

## Asset sources
Nothing modelled or bought. The close button is the kit's own art redrawn (Pillow and Chrome headless, `tools/guikit/kit.py`). Icons: the developer's Flow icons (stand-ins listed in the report's icon prompts).

## Statement check
- "Let me drag and rotate the cars and weapons in their preview": met (weapon turned edge-on by a drag; car turned 130 degrees by a drag).
- "The x is too big inside of the circle": met (art compared side by side, smaller X).
- "The cards overlap with the inventory": met (reproduced, fixed at the root, same steps clean).
- "Put the bullet icon on the left side of the box, and make it big and clear": met (screenshot).
- "After some extensive gameplay, the crosshair disappeared": cause found and fixed (screenshot of the crosshair on a gun given with the shop open).
- "When I right click, while trying to spawn the car, it disappeared": met (right drag kept placing; ROTATE and CANCEL tested).
- "There's a bug with the wiring gui": met (screenshot, the cable follows the pointer).
- "Make the lock bigger but keep the circle same size ... the bottom edges of the fill": met (screenshot).
- "When I carry an item, the yellow gui is blank": met (screenshot; BACKSPACE sends the drop).
- "The logos for the notification is too small": met (34 px logo in the badge).
- Pattern memory "atleast 1 second ... be forgiving": met (first pad lit about 1.2 s after opening; 3 tries).
- NPC "camera behind the player", "head looks at the player (only if in front)", "cannot interact from behind": met (prompt off behind, on in front; head facing dot 1.00 from 45 degrees, rest from behind; camera behind the shoulder).
- NPC "side chat ... cursor becomes free ... select the choices ... doesn't scale": met by properties (bubble 358 x 82 px whatever the distance, cursor free, replies by key and click); the bubble itself is not in Studio's captures (runtime billboards never are).
- "add hints ... fix this awkward UI ... all the puzzle UI ... logo and title": met (screenshots of the scramble, lockpick, fingerprint; icons 8 px from their titles).
- "overheadGUI of the robbery places can be seen from far away 'but becomes small as fixated'": met (44 px at 883 to 1,408 studs, 85 px at 271).
- "When there's an error like low money ... red ... from the bottom right": met (screenshots).
- "For the icons, just give me in this chat": the prompts are in the report.
- [[Developer Statements]]: no dash punctuation in new text; no overlaps (placing bar, drop button, price line moved); phones (ROTATE, CANCEL, tap prompts, LEAVE, touch hides key badges).

## Common sense extras
ROTATE and CANCEL buttons and Q for car placement (phones); BACKSPACE drops supplies; DRAG TO ROTATE hint; the weapon is put away while you talk and the number keys stop equipping weapons; LEAVE on every conversation; the HUD steps away while talking; a hint keeps what you typed; "last try" warning in pattern memory; `notEnoughCash` says how much more; the weapon page's upgrade line moved off the stats card; Studio's unmirrored casino changes to MasterComputer kept (merged, not overwritten).

## Verified
Play: weapon page drag and hint, grid after a mid-swap close, crosshair and ammo card on a gun given with a panel open, garage drag, placement right drag, ROTATE, CANCEL, wire splice drag, pattern memory start delay, lockpick layout, scramble layout with clue, pattern and buttons, error cards and logos, overhead sizes at distance, NPC talk (quest giver and supplier: prompt hidden behind, camera, replies by key, second node, closing quip, hand back), head tracking, carry button and its key, fingerprint title gap. Mirrors: 19 changed or new scripts match Studio. Saved to the local file.

## Not verified
The chat bubble on screen (runtime billboards are not in Studio's captures; checked by properties); phones and tablets (reply sizes fit by code, LEAVE, tap prompts); a real supplies pickup and drop; pattern memory's 3 tries end to end (the test opened puzzles from a fresh module copy, so presses were not judged); the HINT request end to end (the payload and the reveal checked on the server, the button not clicked in a real hack); other players seeing an NPC's head turn (it is local to each viewer).

## Left open
- Icons still on stand-ins (knockback, bleed, stun; optional fire rate, range, swing speed, reach): prompts in the report.
- Head tracking is local: each player sees NPCs look at themselves.
- The quest givers' bubble name is the quest's name ("Lockdown"), not a person's name.

## Links
[[2026-12-01 Preview Drag Close Padding Ammo Icon Crosshair Wiring Lockpick NPC Dialogue Puzzles Errors]] · [[Quests and Dialogue]] · [[Robbery Puzzles]] · [[HUD and UI Shell]] · [[Notifications]] · [[Vehicles and Garage]] · [[Weapon Shop and Upgrades]] · [[Weapons and Blaster]] · [[Robbery Heists and Getaway]] · [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

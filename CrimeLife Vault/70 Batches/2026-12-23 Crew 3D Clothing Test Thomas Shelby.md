---
type: batch
tags: [batch, crew]
updated: 2026-12-23
sources: ["[[2026-12-23 Crew Movie Looks 3D Clothing Experiment]]"]
---

# 2026-12-23 Crew 3D Clothing Test Thomas Shelby

## Asked for
The crew should look like their film counterparts: hair, accessories and clothes, with 3D clothing tried on one character first. Prompt and picks: [[2026-12-23 Crew Movie Looks 3D Clothing Experiment]]. **Waiting for the developer's verdict: 3D or classic. The other 44 are not started.**

## What changed
Nothing in the game. A lab place, `Roblox Games/Crew Look Lab.rbxlx` (saved), holds the old look, the new look and two running copies. `Art/Crew/Sheets/thomas_first_test.jpg` is the before and after sheet.

The new look (to go in `Crew.Config.LOOKS.RazorTom` after a yes):

| Piece | Id | Fit |
|---|---|---|
| Coat, waistcoat, collar, tie, watch chain (one skinned mesh, 3,028 triangles, one 1024 texture) | model 78025180429352 | `Accessory` (Front), `BodyFrontAttachment` at the torso's own minus (0, -0.752, 0), no `WrapLayer` |
| Shirt / trousers and boots (own classic templates) | 80437014970340 / 91654740464296 | image ids, set as `ShirtTemplate` / `PantsTemplate` |
| Head, blue eyes (Roblox) | 128202565043011 | brows lowered 1, eyes closed .3, lip corners down .25. **Gus Fring wears it today: he needs another** |
| Hair, slick back undercut | 90331259686566 | size x (1, .96, .985), 0.03 lower |
| Tweed newsboy cap | 123135507074348 | size x .85, attachment (0, -.075, -.03) |

Pipeline: `build_coat.py` (Blender, by code) > `paint.py` (cloth on the UV sheet) > `classic.py` (shirt, trousers) > `export.py` > `../upload.py GROUP Name file`.

## Decisions
- The developer kept the code-painted cloth (no Google Flow) and chose a separate lab place.
- No photo faces of real actors: Roblox heads only.
- Skinned mesh without `WrapLayer`: every crew member has the same body, so nothing needs stretching.

## Asset sources
Creator Store: head, hair, cap. Blender: coat. Drawn by code: shirt and trousers. Unused uploads left in the group: models 140210417426883, 101027852009917; images 85334664471875, 121956230931026, 140564817146242.

## Statement check
- "looks 1:1 to their real counterparts": costume, cap, hair and eye colour follow the costume notes; the face stays a Roblox face.
- "experiment first with one character": done, stopped here.

## Verified
- The lab body and `EnemyTemplates.Offender` have the same 15 part sizes and positions.
- Seen in Edit from the front, side and back; in Play with Roblox's run clip on three copies: sleeves, cuffs and tails follow the limbs.

## Not verified
- In the main place: the game's own clips, a gun in the hands, riding in a car, the crew menu's busts, `look.width` / `look.height` other than 1, ragdoll.
- Frame cost on a phone.

## Left open
- The verdict; then the 44 others. `CrewService.dress` needs a slot for an own mesh, the two template images and accessory scales.
- Small: a sliver of neck shows behind the collar when he leans far forward; a swinging hand passes through the coat tail.
- The homage names must land before any public ad ([[Tycoon Plan]]): a closer likeness makes that matter more.

## Links
[[Crew]], [[Sound and Asset Traps]]

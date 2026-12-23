---
type: batch
tags: [batch, crew]
updated: 2026-12-23
sources: ["[[2026-12-23 Crew Movie Looks 3D Clothing Experiment]]"]
---

# 2026-12-23 Crew Sharp Clothes Names And 30 Newcomers

## Asked for
The developer's review of the 45 ([[70 Batches/2026-12-23 Crew 3D Clothes All 45|batch before]]), seven points: blurry clothes; names as subtle hints; Trevor's hair and beard differ; a floating hat; the eye patch off the eye; the Joker's own skin round his mask; 30 more characters. Picks: film hitmen 9, games 8, villains and masks 7, TV and anime 6; names a mix of both kinds; lab first again.

## What changed
Nothing in the game. In `Roblox Games/Crew Look Lab.rbxlx`: 75 characters, five a row; the 45 have today's game look on the shelf above.
- **Blur:** classic shirts and trousers are gone. Trousers, shoes, socks, shirt front and gloves are part of the 3D mesh now (`K.under` in `kit.py`).
- **Names:** `who(KEY, 'Hint name', of='Counterpart')` in `specs.py`; keys unchanged. The lab's signs show both.
- **Heads:** hair and beard in one flat colour (`tint`) where they differed: Trevor, Marv, Badger, Skinny Pete, Niko, the Professor, Gus. Hats, hair, glasses and patches refitted, looked at from the front, side and back.
- **The Joker:** his whole head is white under the paint.
- **30 newcomers:** list with counterparts in `specs.py`, from `Twist` on. New garment pieces: hood on a coat, gloves as a mesh, backpack, half-face scar, two-colour suit, dalmatian fur, printed question marks.
- **Soles and boots:** closed under the foot, boots end under the knee. Heel and glove corners closed (the leg's colour showed as thin slits).

## Decisions
[[Cosmetics and Monetisation Decisions]]: all clothes in the mesh; hint names; head rules; the 30.

## Asset sources
Creator Store: heads, hair, hats, glasses, masks (ids in `specs.py`; 135, none on two members, heads repeat). Blender by code: 75 meshes with one 1024 texture each, uploaded to the group. Costumes from costume write-ups and wikis; part of the facts from memory. Unused uploads stay in the group (older versions of the meshes, the old shirts and trousers).

## Statement check
- "Find a workaround to improve the blurry clothes, maybe can use google flow ... or can use blender": done with Blender; Flow not needed.
- "subtle hints only": done for all 75; the developer may swap any.
- "check for other characters too" (hair and beard, hats): every head looked at from the front and side, every row from behind.
- "just make his face white": done.
- "find 30 more characters and build them": built and dressed.

## Verified
- Lab, Edit: 75 looks, 75 different meshes, none without a mesh, no classic clothes left; all 75 clothes textures load (`PreloadAsync`, 0 failed); every row photographed from the front (`Art/Crew/Sheets/crew_1.jpg` to `crew_15.jpg`; 1 to 9 with today's game look above).
- Lab, Play, all 75: frozen mid-run seen from behind, and sitting seen from the front. Clothes, coats, hoods and hats follow; soles, heels, knees, gloves closed. Found there and fixed: hair tips through the collar or coat on Kyoto, Mombasa and Carmen (refitted; looked at again standing, front and back, not running).
- `specs.py`: 75 characters, 135 accessories, none shared. Meshes 1,832 to 4,647 triangles, 3,352 on average, 88 to 159 texture pixels a stud.

## Not verified
- Nothing in the main game: no gun, car, bust, ragdoll or shop card with the new clothes.
- No phone, and no measurement of what 75 meshes and 1024 textures cost there.
- Of the clips only the standard run and sit; the crew's own clips not on these meshes.
- Nobody but Claude has compared the likenesses.

## Left open
- The second review, then the game: [[Crew]], last section.
- Likenesses of real films and games can still be taken down, hint names or not.

## Links
[[Crew]], [[Sound and Asset Traps]], [[Open Items]]

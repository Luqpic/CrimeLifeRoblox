---
type: batch
tags: [batch, crew]
updated: 2026-12-23
sources: ["[[2026-12-23 Crew Movie Looks 3D Clothing Experiment]]"]
---

# 2026-12-23 Crew 3D Clothes All 45

## Asked for
After the Thomas Shelby test ([[70 Batches/2026-12-23 Crew 3D Clothing Test Thomas Shelby|test]]): "I don't mind some of them sharing similar faces. Fix some part of Thomas Shelby's cloth and continue for the rest of the batch. Also save this pipeline as a skill". Picks: fix the neck gap and the coat tails; all 45 in the lab first, the game only after the developer's review. **Waiting for that review.**

## What changed
Nothing in the game. In `Roblox Games/Crew Look Lab.rbxlx` (saved): all 45, today's look on the shelf, the new look under it.
- **Sheets:** `Art/Crew/Sheets/crew_1.jpg` to `crew_9.jpg`, before and now, with names.
- **Thomas:** a neck band closes the gap at the collar, the coat tails hang straight.
- **Every member:** one skinned mesh for the outer clothes (896 to 3,646 triangles, 2,231 on average, one 1024 texture), own classic shirt and trousers, a Roblox head, hair, hat and face pieces from the Creator Store. 79 pieces, none on two members; heads repeat.
- **Kit:** `Art/Crew/kit/` (`specs.py` = who wears what, `make.sh` = build, `lab.py` = dress), upload ids in `Art/Crew/ids.json`. The folders per character are made again by the kit and are not in git. The first test's one-off scripts are gone (in git before this batch).
- **Skill:** `roblox-character-looks` (project skill), listed in [[Roblox Skills]].

## Decisions
[[Cosmetics and Monetisation Decisions]]: 3D outer clothes for all; heads may repeat; one famous outfit per character.

## Asset sources
Creator Store: heads, hair, hats, glasses, beards (ids in `specs.py`). Blender by code: the 45 meshes. Drawn by code: cloth, shirts, trousers. Costumes checked against photo sheets and costume write-ups (bamfstyle, the GTA, Red Dead and Yakuza wikis, Prop Store, V&A). Unused uploads stay in the group (first versions of the rebuilt meshes and pictures).

## Statement check
- "looks 1:1 to their real counterparts": costume, colours, hair and facial hair follow the source; faces stay Roblox faces. Two rounds by an independent reviewer; the last one still marks Harry, Badger, Nairobi and Franklin low (2 of 5), before no further change to them.
- "Fix some part of Thomas Shelby's cloth": both picks done.
- "save this pipeline as a skill": done.

## Verified
- Edit: every member from the front and from behind.
- Play: all 45 played Roblox's run and sit clips and the game's own aim clip. Looked at closely: 15 running (rows 1, 7, 9), 10 aiming (rows 1, 8), 10 sitting (rows 1, 6). No tearing there, sleeves and tails follow. The other rows were not looked at in motion. The last four changes (Berlin, Michael, Fredo, Danny Ocean) were seen in Edit only.

## Not verified
- The main place: a gun in the hands, cars, the crew menu's busts, ragdoll, carrying, the fade when a member covers you.
- Frame cost and memory on a phone (up to one more 1024 texture per member on screen).

## Left open
- The review. Then `Crew.Config.LOOKS` and `CrewService.dress` need: an own mesh id, two template images, `fit` per piece; and `Crew_Test`'s "one head each, none a civilian's" rule relaxed (two women's heads are also on civilians).
- Names and likenesses of real films and games must change before any public ad.
- With 90 dressed characters in the lab some classic shirts and trousers look blurry, old and new; cause not found.

## Links
[[Crew]], [[Sound and Asset Traps]], [[Open Items]]

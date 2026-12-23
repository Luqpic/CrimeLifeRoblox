---
type: batch
tags: [batch, crew, animation]
updated: 2026-12-24
sources: ["[[2026-12-23 Newcomer Animation Sets And Crew Skill]]"]
---

# 2026-12-24 Newcomer Animation Sets And Crew Skill

## Asked for
"ensure the new Crew members have their own sets of animation just like the exisiting ones are ... make a crimelife skill in adding a crew member ... Use teh aniamtion blender route ... including when tehy are passive mode." Picks: all 75 into the game this round; new abilities for the new Legendaries; go straight through.

## What changed
- **Moves of the 30:** own idle, combat walk, run and passive walk each (120 clips), six ability clips, own weapon holds and shots (116 clips). All made in the open Blender, all in the game's group.
- **The 30 are members now:** 7 Common, 8 Rare, 9 Epic, 6 Legendary; role, plus, minus, trade, numbers, nine lines each. The crate holds 75.
- **Six new signatures:** whirlwind, bullet stop, knife storm, red light, body throw, hands up ([[Crew]] has the table). Each with its own special hit, label and colour.
- **All 75 wear the 3D clothes and the hint names** in the game. `Crew.Looks` and `ServerStorage.CrewClothes` are new; `Config.LOOKS` is gone. Lines, roles and shouts that named an original were reworded.
- **For the clothes:** a dressed member loses only the head; `RiderFit` leaves the clothes on in a car; two faces of crew women left the civilians' pool.
- **All 75 sets of clothes rebuilt** so they hold in motion: seen on the new clips, thighs came through hems, the waist's corners through jackets, shoes through cuffs. The cloth now bends where the body bends, and a closed coat opens like one ([[Physics and Character Traps]], 2026-12-24).
- **Skill:** `crimelife-add-crew-member`. **Tools:** `tools/studio.py` (compile, compare, push scripts from disk), `Art/Crew/kit/game.py`, `clothes.py`, `motion_ids.py`.
- **Found while testing in the main place, and fixed:**
  - Whoever has an ability turns to the enemy first (`ai:_faceTowards` before bullet stop, knives, red light, body throw); the stopped rounds travel with Mister Anders and fly back.
  - The recruit in a crate waits behind the camera from the start of the roll, so its clothes are loaded when it steps out (`Gacha.CrateStage`).
  - 3D portraits fade with the rest of the HUD (`UI.Transitions`): on a small phone the crew strip's three faces lay over the crew page.
  - Broad members sit at normal width in a car and get their width back outside (`RiderFit`).
  - Clothes: a lining behind the elbows on all 75, a shirt tuck behind the belt on the 30 open-neck members. Two pictures made again after a failed upload.
  - 75 tiles in the admin CREW tab.

## Decisions
- All 75 go into the game now; new Legendaries get new abilities, not reused ones; no review stop before the end (developer, pickers, 2026-12-23).
- A dressed member loses only its head (Claude: the clothes are one mesh).
- The CREW sign over "RECRUITED" on small phones is left to the GUI chat (shared layout of all six menus).

## Asset sources
Animations and clothes: Blender. Hair, hats, faces: Creator Store (ids in `Art/Crew/kit/specs.py`). No new world objects. [[Design and Asset Workflow]]

## Statement check
- "their own sets of animation just like the exisiting ones": yes, idle, combat walk, run, weapon holds and shots each.
- "including when tehy are passive mode": yes, a passive walk each.
- "Use teh aniamtion blender route": yes, all in the open Blender.
- "a crimelife skill in adding a crew member": yes, `crimelife-add-crew-member`.
- Never published; Edit is the truth (clothes, tiles, scripts are in the saved file); camera home.

## Verified
- Saved file read back without Studio: 15 scripts equal the repo, 75 outfits, 75 admin tiles.
- Unit suite in Play on the final scripts: 73 modules, 628 of 628.
- All 75 wear their own clothes in Play (`Art/Crew/Sheets/all_75_in_game.jpg`); bend test (22 degrees back, elbows 95) shows no skin on ten open-neck members.
- All six abilities seen in a fight; facing within a few degrees of the foe after 0.2 to 0.4 s; bullet stop 90 to 66 damage.
- Car with Big Pain, The Puffin and Vinnie: doors clean, widths back to 1.30, 1.35, 1.30. Knockdown and head off with clothes on.
- Crew page on PC and on a Galaxy A06 view, before and after the portrait fix. Crate reveal right after joining: fully dressed.
- Cost: about 3,515 triangles a member, 4,887 at most (Globe); GraphicsTexture 332 MB with all 75 loaded in Studio.

## Not verified
- A real phone and a gamepad. Loading time on a live server: in Studio a member first seen is bare for about 0.5 s and grey for 1 to 4 s until its picture is there.
- Two or more real players with crews at once.

## Left open
- The developer's look: [[Open Items]].
- `Civilians_Test` "a walk that climbs the furniture is not on foot" failed in one run and passed in the last (known since 2026-12-17, comes and goes).
- Old map meshes 83972724398180 and 92864196173609 and sound 113356549160785 do not load (not from this batch).

## Links
[[Crew]] · [[Physics and Character Traps]] · [[Sound and Asset Traps]] · [[Tween and Render Traps]] · [[70 Batches/2026-12-23 Crew Sharp Clothes Names And 30 Newcomers|2026-12-23 Crew Sharp Clothes Names And 30 Newcomers]]

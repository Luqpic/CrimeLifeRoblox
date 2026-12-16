---
type: rule
tags: [rule, workflow, assets, design, blender, creator-store]
updated: 2026-12-17
sources: ["The developer's request and picker answers, 2026-11-30 (evening): [[2026-11-30 Genre Study and Training Workflow]]", "The developer's request, 2026-11-30: [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]"]
---

# Design and Asset Workflow

How anything visible is made for CrimeLife: a screen, a prop, a weapon, a wired robbery. Set on 2026-11-30 after the casino had to be redone.

## Rule

1. **Know what the developer already said.** Read [[Developer Statements]] and the request's own prompt. For a new system, read how the genre does it ([[Genre Study 2026-11]]) and where it sits in [[CrimeLife Game Plan]].
2. **The asset ladder: World > Creator Store > Blender** (picker "World > Store > Blender"). Stop at the first step that works.
   1. **The world.** Search the place for an object that already does the job (buttons, computers, ATMs, registers, doors, lights, screens, crates, cars), including `ServerStorage.CityQuarantine.Duplicates`. Wire and script it where it stands. Do not move it unless asked.
   2. **The Creator Store**, only when the world has nothing and the developer asked for the thing: a low-poly, cartoon model in the game's style. Strip it to geometry (free models hide scripts, GUIs and remotes; [[Sound and Asset Traps]]). Keep the source in `ServerStorage`.
   - **Props the store does not have: Sculta** (developer, 2026-12-17: "use a low poly grenade or molotov from creator store but if you can't find, sculpt using sculta"; the cars since 2026-12-10). `.sculta` in `Art/Props/<Name>/`, GLB straight to Open Cloud (`Art/Props/upload_props.py`). Not Studio's mesh generator. [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]
   3. **Blender**, only when the store has nothing that fits: model it from online reference images with `roblox-blender-modelling` ([[Blender Pipeline]]), never as a pile of Studio parts.
   - Guns and melee: always the Creator Store, low-poly (developer, 2026-11-30).
3. **Design first in Claude Design** (picker "Screens + prop concepts"):
   - **Every new or changed screen** (menu, HUD piece, popup) is mocked on a Claude Design board with CrimeLife's `UITheme` colours and fonts before Studio. The board shows every state (empty, full, error, phone width).
   - **Every new prop** that reaches step 2.3 gets a concept board first: the reference images, its size in studs, its colours, where it stands. Blender models from the board.
   - Share the board link in the report.
4. **Placement rules for anything new:** no part inside or on top of another object (check with `GetPartsInPart`); no Highlights, Neon or glow markers to show what is robbable; nothing the developer did not ask for.
5. **Before reporting, check the result against the developer's words**: every line of the request and of [[Developer Statements]] that the batch touched, one by one, in the batch note ("Statement check"). A request redone because a statement was missed is the failure this rule exists to stop.

## Why
- 2026-11-30: the casino got new ATMs beside the old ones, new registers, chip stacks, neon obby pads over the lounges and glow markers; the guns came out realistic or self-made. The developer: "reuse teh assets from the word, don't create new assets unless it doesn't exist", "please don't overlay objects with objecys", "find low poly guns from the creator store, not create your own or find realistic mesh", and "rebuild what you have build, except use Claude desaign and blender for the modellings".
- 2026-11-30 (evening): "Reuse assets or from creator store, build using Blender while designing them using Claude design, ect. Let's train you first before we add more features." Picker answers: World > Store > Blender; Claude Design for screens and prop concepts.

## How to apply
- [[Batch Workflow]] step 1 reads the statements; step 3 runs the ladder; step 5's batch note carries the Statement check.
- Record in the batch note which step of the ladder each asset came from (for example "World: the casino's own 6 ATMs", "Store: 15289577049, stripped", "Blender: concept board link").
- [[Building Rules]] keeps the build-script and rig rules; this note owns where assets come from.

Related: [[Building Rules]] · [[GUI Rules]] · [[Developer Statements]] · [[Rules MOC]]

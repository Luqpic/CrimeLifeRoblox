---
type: batch
tags: [batch, crew, civilians, faces, animation, robbery]
updated: 2026-12-08
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Animation|prompt]]", "Studio Edit and Play read-back, Crimelife city.rbxl (local file)", "CrimeLifeRoblox/CityScripts (5 scripts)"]
---

# 2026-12-08 night: marketplace heads for civilians, workers and crew; Sweet's moves

## Asked for
"For the civilians, I want the roblox animated faces (the one with meshes) from teh creator store. Apply this to the NPC clerks and cashiers and managers too. Also sweet's animation is weird, find something else for him." Then, with a screenshot of the Marketplace Heads category: "Get a vareity of them from teh head catalogs", and "Also apply to the crew recruitments".

## What changed
**Heads, 85 in all:** Marketplace dynamic heads (MeshPart heads with FaceControls) from many creators, picked by thumbnail. Each was built once in Studio to check that it loads with FaceControls and takes the skin tint; all 85 passed. Civilian, worker and crew heads never overlap (tested).

- **Civilians** (`Civilians.CivilianService`):
  - `HEADS` holds everyday faces: `n` 25 (anyone), `m` 5, `f` 10.
  - `headFor(style)` draws from the outfit style's own list `HEAD_STYLED` of the time (m 30 %, f 70 %), otherwise from `n`. A stored player (no style) gets `n`.
  - The service no longer requires `Crew.Config`; the old loop took the crew's heads.
- **Robbery workers:** the 12 Edit rigs under the `NPCSpawners` were re-headed in Edit (`ApplyDescriptionAsync`, the old head colour kept, marked `OwnFace`):
  - SlowFoods: 3 cashiers and the Manager.
  - Gas2Go: 2 cashiers. Bank: 2 clerks. Casino: 2 cashiers.
  - NewsStation: 2 workers. The woman with a bun has a woman's face (Classic Woman Face).
  - Caps and headsets stayed on. `NpcFaces` leaves an `OwnFace` head alone, so the spawned clones keep it.
- **Crew** (`Crew.Config.LOOKS`): a new head for all 45 recruits, one per character. They are expressive faces picked for each character (smirks, scars, sneers, grins), with women's faces for the six women. Ghost (Gus) took Sweet's old Stern Guy head; Sweet now has a frowning one.
- **Faces** (`Crew.Faces`): the civilian face picker now runs for anyone with no `Faction`, not only for models with a `CivMood`. A worker rests neutral, blinks, looks scared while robbed (`Scared`) and winces when hit.
- **Head placement fix** (`Crew.CrewService.settleHead`):
  - The looks are dressed in ServerStorage, where nothing simulates, so every new head stayed where its asset file left it: 3.6 to 745 studs off the neck (all 45, the morning's heads included).
  - Live clones snapped back through their joints. The still copies (the crew menu busts, the admin tiles, the crate's ten grid) showed bodies without heads, and the hats floated.
  - `dress` now puts the head on the neck by the two `NeckRigAttachment`s and moves every part joined to it (`AccessoryRigidConstraint`, welds) with it.
- **Sweet** (`Config.MOTION.Grove`):
  - **Now:** Gangster Animation Pack (NGC 1976): idle `120200682930806`, walk `84103049940688`, run `88888639001909`.
  - **Why the old one looked weird:** the Realistic Male walk held both feet 0.5 to 1.3 studs off the ground, toes pointed down, and bobbed his torso half a stud. He floated.
- **Tests** (`Crew_Test`, new case "marketplace heads"):
  - one head per crew member, and no civilian head is a crew head;
  - `headFor` draws from the right lists;
  - every look's head sits on its neck, and every head accessory on its head (within 0.05 studs);
  - the 12 workers wear an `OwnFace` head with FaceControls;
  - a model with no Faction rests neutral and turns scared.

## Decisions
- **Variety from the catalog** (the developer's screenshot). This replaces "Faces from one creator's series". Civilians and workers get calm everyday faces, the crew get expressive ones, and no head is in both groups (Claude's call).
- **Male, female and neutral civilian lists** (Claude's call). Outfit style `f` draws a woman's face 70 % of the time, and `m` a man's 30 % of the time. The neutral heads read as anyone, so a male face on a dress stays rare.
- **Sweet: NGC Gangster over Confident Chill Guy** (Claude's call). Confident Chill Guy's run is its walk clip. NGC keeps the planted foot on the ground (-3.0 from the root) in idle, walk and run, the head stays upright, and it suits Grove Street.
- **The head fix lives in `CrewService.dress`**, the one source every copy clones from. Fixing it in `Portrait.copy` would leave the stored look broken.

## Asset sources
- **Creator Store / Marketplace:** 85 dynamic head bundles (Marketplace Heads category, all creators; ids in `Crew.Config.LOOKS` and `CivilianService.HEADS`). The head asset comes from `AssetService:GetBundleDetailsAsync`.
- **Creator Store / Marketplace:** the Gangster Animation Pack (NGC 1976) animation bundle.
- Nothing was built or modelled.

## Statement check
- "the roblox animated faces (the one with meshes) from the creator store": met. They are MeshPart dynamic heads from the Marketplace.
- "Apply this to the NPC clerks and cashiers and managers too": met. All 12 worker rigs, with the scared face read back live.
- "sweet's animation is weird, find something else for him": met. The new pack keeps his feet on the ground; measured and seen side by side with the old one.
- "Get a variety of them from the head catalogs": met. 85 different heads from many creators.
- "Also apply to the crew recruitments": met. 45 new heads, none shared with a civilian.
- Developer Statements, Store first and reuse ([[Developer Statements]]): met. Every head and the pack come from the Marketplace.

## Verified
- **All 85 heads:** each built from a HumanoidDescription. A MeshPart Head with FaceControls, tinted, size 0.8 to 1.8.
- **Crew line-up:** 45 still copies (`Portrait.copy(key, false)`, as the busts use) in Play. 45 of 45 heads on the neck and 0 loose accessory joints (each was 3.6 to 745 studs off before the fix). Looked at in 6 screenshots: faces in place, plus hats, hair, Majima's eyepatch, Kiryu's scar, Denver's mask and Agent 47's tie. The women have women's faces.
- **Civilians in Play:** 42 of 42 wear an `OwnFace` head with FaceControls, all from the pools.
- **Workers in Play:** 12 of 12 clones (NewsWorker 2, BankClerk 2, CasinoCashier 2, Gas2GoCashier 2, Cashier 3, Manager 1) keep the `OwnFace` head, with no ClassicHead and no Faction.
- **Scared Manager:** set `Scared` on the SlowFoods Manager. The client posed it (brows 1.0, jaw 0.3, lids 0.8, lip stretch 0.6); on screen, a sweaty, nervous grin.
- **Sweet:** the old pack, NGC and Confident Chill Guy were frozen at 8 phases each. Feet, torso and head heights were read on the server and the client, with a side view screenshot. NGC idle, walk and run: planted foot -3.03 to -2.96, head 1.28 to 1.51 over the root.
- **City suite:** 468 / 472 from a temporary Script in Play. The fails:
  - the 2 `AnimeFX_Test` upload checks (still blocked);
  - 2 `ProfileGateway_Test` 5 s timeouts, which passed 22 / 22 on a rerun (timing).
- **Heist suite:** `RunAll` 787 / 1 (the `UITransitions` SlideIn timing case), then 788 / 0 on a rerun.

## Not verified
- **The new test was not seen failing.** Before the fix its neck check would have read 0 of 45 (measured), but it never ran red.
- **Not on a phone.** No GUI changed; the busts use the same viewports.
- **Sweet on a live member's walk:** not watched; the pack was checked on a still copy.
- **Female civilians:** counted, not looked at one by one.
- **Cost:** the 42 civilian heads were not measured. The same 15 Hz face loop runs within 80 studs.

## Left open
- **Faces:** say which head doesn't suit its character or crowd (`head` in `Crew.Config.LOOKS`, `CivilianService.HEADS`).
- **VFX upload:** still blocked ([[Open Items]]).

## Links
[[Crew]] · [[Civilians]] · [[Robbery Heists and Getaway]] · [[Physics and Character Traps]] · [[Studio MCP Gotchas]] · [[CrimeLife Tycoon Decisions]] · [[Developer Statements]]

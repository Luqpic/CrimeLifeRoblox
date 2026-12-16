---
type: reference
tags: [prompt, combat, ragdoll, gore, faces, npc]
updated: 2026-12-17
sources: ["The developer's request, 2026-12-17"]
---

# 2026-12-17 Realistic Injuries Purple Blood Limb Loss Wound Faces

## The prompt (verbatim)

> For crimelife, I want to add more realism. Analyse and study those ragdoll games wehre they simulate real injuries with pruple blood. Apply those realistic ragdoll engine to our NPCs (enemies, polices and civilians). Limbs can also be cut with teh right melee weapons, and you see can see gunshot wounds on the people you shoot, tehir aniamted faces also react to it too.

## Found before asking
- Study: [[90 Reference/Genre Study/Injury Ragdoll Study|Injury Ragdoll Study]] (Hyper Realistic Ragdoll's per-part damage, gore engines, Roblox's content ratings).
- Every NPC hit already routes through `Enemy.Scripts.HitReaction.react` (called once per shot per NPC from `ShotResolver`), with the part and point hit. Ragdoll: R15 AnimationConstraints with a BallSocketConstraint behind 14 of 15 joints. Faces: `Crew.Faces` poses FaceControls client side (wince on a health drop, scared while Wounded).
- [[Content Maturity Rules]] said ask before realistic blood, severed parts or gore; the knife's `ReplicatedStorage.VFX.BloodParticle` was red.

## The pickers

| Question | Answer |
|---|---|
| Gore level | "Stylised (Recommended)": purple blood, dark purple wound holes, a clean purple stump (no bone, no meat); likely a Moderate label |
| Weapons that cut limbs | Machete, Fire Axe, Knife, and blasts and point-blank shotguns (all four) |
| When a limb can come off | "Alive or dead (Recommended)": a blade hit on a badly hurt limb cuts it even if the NPC lives (lost leg: falls and crawls; lost arm: drops the gun); any killing blade blow takes the limb it hit |
| Injury depth | "Per-limb injuries (Recommended)": shot leg limps, ruined leg crawls, shot arm hangs and aims worse, ruined arm drops the gun, blunt weapons break bones (floppy limb), head hits daze, hurt NPCs hold the wound; total health unchanged |
| Faces | "Full pain cycle (Recommended)": grimace or scream by hit size, a lasting pained face while hurt or bleeding, terror on a lost limb, eyes half shut and jaw slack once dead |
| World blood | "Spurts, drips, pools, splats (Recommended)": capped, fade after 30 s |
| Who | "All NPCs incl. crew (Recommended)": enemies, police, civilians, guards, robbery workers, the hired crew |
| Gore setting | "Setting, on by default (Recommended)": off = no blood, no wounds, limbs never come off |
| Saving | "Local file, you save it (Recommended)", with the note: "Apply for finishers too." |

## Added mid-batch (verbatim)

> Add any injured animation to ensure the injury transition becomes seamless and consider situations where you cut their hands that holds weapons or both legs where they can' twalk and all that. Get creatove and explore possibilities, then create aniamtions for that

> Also along the way, improve teh VFX for the projectile warning, the player should be flinged from teh explosion while ragdolled, use a low poly grenade or molotov from creator store but if you can't find, scult using sculta

## Read as
- The clips: Claude chose the set (no picker: "Get creative"): ArmLoss and MaimedRun per side, Limp per side, DragCrawl, ArmlessWorm, BleedOut; a leg lost is a ragdoll fall into the crawl.
- "sculta": the developer's Sculta modelling tool (`Art/Cars/Sculta`, 2026-12-10), found after a first try with Studio's mesh generator; the molotov was remade in Sculta.

Batch: [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

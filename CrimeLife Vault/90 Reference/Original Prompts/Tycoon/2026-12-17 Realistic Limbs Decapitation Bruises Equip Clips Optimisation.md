---
type: reference
tags: [prompt, combat, gore, animation, performance]
updated: 2026-12-17
sources: ["The developer's request, 2026-12-17 (night)"]
---

# 2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation

## The prompt (verbatim)

> The limb system need to be more realistic, you can also decapitate teh head by slicing off the head or shotgun on the head. Add bruises to teh game as well (from strong hits like melee or finishers or crashed by a car). Also when teh body gets too much bullet at once, you can have a chance to shoot of the limb (like real life).
>
> Also tehre needs to be an equiping and dequiping animation, the weapons just slide in and out as of now

## Added (verbatim)

> After you are done with this, do heavy optimisation as I notice the game became laggier. Also ask me questions now if you have as I want to sleep now

## Found before asking
- The "slide in and out": the 2026-12-09 sound overhaul (commit 690e6d9) replaced `BackHolsterClient`'s four reach clip ids (Player_DrawBack 118493053629758, Player_Holster 91951139932565, Player_DrawHip 97325774339378, Player_HolsterHip 79490172117922) with sound ids (`HouseSounds.Equip`, `GetUp`, `Crouch`): every put-away and every melee draw failed to load ("Asset type does not match", the open item since 2026-12-16).

## The pickers

| Question | Answer |
|---|---|
| Limbs, more realistic | Cut at the nearest joint; limbs fly with the blow; a bleeding trail (not: bodies and limbs staying longer) |
| Decapitation | "Stylised, like the limbs (Recommended)": a clean purple cap on the neck, a spurt, the dead face on the fallen head |
| Gun dismemberment | "Concentrated fire (Recommended)": a third of the body's health on one limb within about half a second, 35 %, alive or on the kill |
| Bruises | "NPCs, kept with Gore off (Recommended)": melee, finishers, car hits, sized by the hit |
| Equip clips | "Fix + new clips per type (Recommended)": restore the ids; put-aways per gun type, draws and put-aways for blades, blunt, fists; first person too |
| Optimisation | Code and effects first; lower effects on phones; fewer NPCs far away (not: shorter-lived bodies) |
| Lag where | Big fights |
| Saving | "Yes, save after each part (Recommended)" |

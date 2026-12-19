---
type: reference
tags: [prompt, bugs, animation, police, arrest, crew, viewmodel, vehicles, gore, outlines]
updated: 2026-12-19
sources: ["The developer's request, 2026-12-19, and three picker rounds"]
---

# 2026-12-19 Carry Slot, Rims, Corpse Gore, Tackle, Cuff Scene, Police and Crew Passive, Viewmodels, Car Doors

## The prompt (verbatim)

> Bugs:
> - Fix the part wehre when I hold an item, tehre's liek a new slot on my loadout. Also I can't equip guns or weapons when I am holding an item
> - I don't see tyres when I buy new rims
> - Gore system still apply to corpse (can still shoot, hurt or decapitate them)
> - Soemtimes killing a civilian or enemy and decpaitate their limb, tehy would no clip and drop to bewlo teh world
> - When I am in first person and do a finisher, my player is facing teh camera
> - Sicne highlights have a limit, prioritise highlighst for criminals, police, crew and player
>
> Animations:
> - Create animations for police tackling a player down and arrest, they have a chance of tackling us down to arrest.
> - Create a cutscene where when a police gets too close to you, they will grab ypur hands and put on a handcuffs, with a close up of your face and teh polce hbehind you, then tarsnition to teh arrested mode
> - Create animation for when a player tries to carry each supplying objects from each robbery places
> - create animation for a police set, also include an animation for them wher ethey walk without a gun (when in passive mode) and only draw out their guns when they need to (same for security)
> - Add aniamtion for each crew member for a passive mode where tehy don't use guns (simulates realism when you walk to a robbery place without having to rob while having them not pull out their weapons)
> - Fix all teh viewmodel animation for all weapons
> - Add aniamtion to open doors and get in and get out from teh vehicles

## Picker answers

| Question | Answer |
|---|---|
| Picking a gun while carrying a supply | **Set it down, gun out** (no hotbar slot for the carry; the item goes down at your feet with its prompt) |
| Police tackles | **Fleeing at 1-2 stars, 30%** (an officer within about 6 studs while you run away) |
| Cuffing cutscene | **Every arrest, about 3 s** (third person for the shot, then the cuffed pose and puzzle) |
| Supply carry clips | **Own pick-up + own hold each** (six pick-ups, six holds) |
| Police and security set | **Own full set via the skill** (replaces the UGC packs: unarmed idle and walk, draw, holster, armed idle, walk and run) |
| Crew draw | **Mirror you + any threat** (away while you have no weapon out and nobody shoots; drawn when you draw, rob or a threat shows) |
| Crew passive clips | **Own calm walk for every member** (45 walks) |
| Viewmodels | **Audit every weapon, you judge** |
| Car doors | **Cut real front doors that swing** (both front doors on all 20 bodies; open, hop in, shut; open, climb out, shut; crew and police too) |
| Blender | **Free, use it** |
| Saving | **Yes, save after each part** |
| Outline limit | **Civilians first, then the farthest** |

---
type: prompt
tags: [prompt, tycoon, crew, enemies, combat, npc-ai]
updated: 2026-12-09
---

# 2026-12-09 afternoon: AI combat responsive, chaotic and entertaining

Verbatim, after [[70 Batches/2026-12-09 Crew Weapon Animations|2026-12-09 Crew Weapon Animations]], with a screen recording (`/private/tmp/Screen Recording 2026-12-09 at 1.55.12 PM.mov`, 17 s: two Smugglers huddled at their turf edge at 57 and 78 health the whole time, Agent 47 beside the player with the pistol up, no damage dealt by anyone):

> You need study and improve teh AI combat system, it feels sluggish, unresponsive and not chaotic enough. Take a look into this video /private/tmp/Screen\ Recording\ 2026-12-09\ at\ 1.55.12 PM.mov
> I need you to improve teh responsiveness of the combat between AI, find more ideas on how we can make teh ai combat feel more entertaining to watch

## Measured before asking (Play, 3 crew against the Smugglers)
- **First shot:** 2 to 3 s after spotting. Brick's first swing came at 9 s.
- **Fire rate:** Agent 47 fired 0.75 shots a second.
- **Shooter cap:** at most 2 NPCs shoot one target.
- **Kill time:** an 85-health Smuggler took 9 to 12 s to die.
- **Movement:** gunmen stand still once in range.
- **Reactions:** NPC hits on NPCs show no reaction at all.

## Picker answers
- **Speed:**
  - "Instant reactions (Recommended)": between NPCs, no red wind-up; the AI decides 10 times a second while fighting; shorter burst pauses. Players keep their warning line.
  - "Everyone shoots": no 2-shooter cap between NPCs; players keep it.
  - "Hit reactions between NPCs".
  - "Faster kills" was not ticked, but the kill-time question was answered: see below.
- **Movement:**
  - "Strafe and dodge (Recommended)";
  - "Melee lunges";
  - "Gangs leave turf in a fight";
  - "Spread out, no stacking".
- **Spectacle:**
  - "Crew finishers (Recommended)";
  - "Callouts and taunts";
  - "Throwables".
  - Gang wars between turfs was not picked.
- **Kill time:** "About 4 s (Recommended)": one gang member lasts about 4 s against a crew of 3.

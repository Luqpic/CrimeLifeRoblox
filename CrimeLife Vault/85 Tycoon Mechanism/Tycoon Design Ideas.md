---
type: reference
tags: [tycoon, design, crew, tycoon-mechanism, proposal]
updated: 2026-12-22
sources: ["[[Top 10 Tycoon Study 2026-12]]", "[[Why Outbreak Tycoon Lost Players]]", "[[Compound Floor Plan]]", "[[Crew]]", "[[Economy and Cash]]", "[[City Map and Plots]]", "[[CrimeLife Tycoon Decisions]]"]
---

# Tycoon Design Ideas

**Claude's proposals, not decisions.** Working notes for [[Tycoon Mechanism]]; the developer picks in interview round 2, then the plan note replaces this one.

## What already exists and matters here
- **The compound's stages** ([[Compound Floor Plan]]): 0 Plot, Reception, Yard. 1 Scrap Foundry (money line 1), Dispatch, Warehouse. 2 Bar and Stage, Tailor. 3 Upper floor: Printers, Cash Counting (line 2). 4 Weapons: Shop, Armory, Workshop, Range. 5 Garage: Chop Shop (line 3), Bays, Showroom. 6 Executive suite. 7 Bunker: Gold Refinery (line 4), Vault, Cells. 8 Roof, fight pit, watchtower, walls. No prices yet.
- **The crew** ([[Crew]]): 45 characters (10 Common, 11 Rare, 14 Epic, 10 Legendary), a recruit crate at $300, a free recruit roll for new players, 5 slots (3 follow, 2 guard). **Everyone not in a slot does nothing today.**
- **Money** ([[Economy and Cash]]): $500 start, street ATM $250 per 300 s, robberies, enemy drops, turfs $150 a minute.
- **The city** ([[City Map and Plots]]): six plots; the guided first robbery is SlowFoods, 362 studs from the nearest plot.

## The core idea
**Do the crime by hand, hire crew to do it for you, then go out and bring back more.** The crew are the workers of the tycoon. A pull from the crate is a new face at a station, so the developer's three hooks (one more buy, watching them work, rare pulls) are one loop.

1. **Work a station by hand** (feed the Foundry, print a sheet, strip a car).
2. **Assign a crew member to it.** They walk there and work; their rarity, level and trait set the rate.
3. **Go out** for a short robbery or a car. The loot is what the stations process into more money.
4. **Come home** to a full collector, spend it on the next machine, room or recruit.

Two halves feed each other: the city supplies the material, the base multiplies it. That is the 50/50 split.

## Opening, first draft (targets, not measured)
| Time | What happens |
|---|---|
| 0:00 | Spawn in the yard with control. A pile of scrap sits by the Foundry. |
| 0:10 to 0:30 | Load scrap by hand, cash drops out, collect it. |
| 0:45 | First buy: a better press. Income visibly rises. |
| 1:00 to 1:30 | Free recruit roll. The recruit walks in, salutes, takes the press. |
| 2:00 to 3:00 | Two or three more buys, each a short wait. |
| 3:00 to 5:00 | "We need more scrap": a short trip to SlowFoods or a parked car, with the recruit along. The haul goes into the Foundry and pays more than cash. |
| 5:00 to 10:00 | A second station, a second recruit, a choice of one of three upgrades, the next room shown behind a plastic sheet with its price. |
| 30 to 45 min | First prestige: the ground floor only. |

## Rules taken from the evidence
- Every buy in the first ten minutes raises income or puts something alive in the room. Walls, lights and floors come free with the room they belong to.
- The next buy, its price and the money still missing are always on screen.
- No raids or player attacks on a new player's base.
- One new system at a time.
- First buys must be one tap on a phone.
- Offline earnings with a cap, collected on return.

## Decisions this would reopen
1. **"BUILD menu only, no floor buttons."** OBT's phone players bought half as much through a menu. Options: floor prompts all the way, prompts for the first stage then the menu, or the menu alone.
2. **"The base earns a trickle, heists are the main income."** The 50/50 pick needs the base to earn about half.
3. **Crew slots.** Workers need places at stations as well as the five fighting slots.

## Questions for interview round 2
- Which engine: crew-run stations, classic droppers, or haul and process?
- How buying works in the opening (prompts, menu, or both).
- What the very first action is (scrap press, robbery, or a customer at the bar).
- Can a worker also be a fighter, or is it one job at a time?
- First prestige: when, and what it keeps.
- Base defence: police raids, rival gangs (NPC), other players, or none at first.
- Offline earnings: on, and for how many hours.
- Which activities at the base fill the other half of a session.

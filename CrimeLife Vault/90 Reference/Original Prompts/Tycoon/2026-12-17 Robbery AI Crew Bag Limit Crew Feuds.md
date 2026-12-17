---
type: reference
tags: [prompt, robbery, crew, npc-ai, monetisation, gamepass]
updated: 2026-12-17
sources: ["The developer's request, 2026-12-17 (night)"]
---

# 2026-12-17 Robbery AI Crew Bag Limit Crew Feuds

## The prompt (verbatim)

> There were alot of inconsistencies to teh robbery, you still need to continuously imrpove the AI system of the enemeis and the crew, there. Also set a limit to duffelbag size for crew, however you can upgrade their duffelsize by gaempass. Also I need you to add more ideas and sharpen the crew system. Especially what happens when a crew engages with another crew

## Found before asking
- A crew member's bag was `bank:GetDuffelCap(owner) x Config.bagShare` (Common 0.5, Rare 0.75, Epic 1, Legendary 1.5): the owner's own Duffel X2 / X4 passes stretched it, and three Legendaries carried 4.5 of the owner's bags.
- Two players' crews fought only in the same turf or a challenge (`Crew.Rivals.rivals`). PvP between players is allowed anywhere outside the bases, but a player's crew never defended them from a player, and nobody could hurt a crew outside a turf or a challenge.

## The pickers

| Question | Answer |
|---|---|
| Crew bag limit and pass | "By rarity, x2 pass (Recommended)": each member carries a share of the robbery's base bag (Common 25 %, Rare 35 %, Epic 50 %, Legendary 75 %); the owner's own X2 / X4 no longer stretch it; a new CREW DUFFELS X2 pass doubles every member's bag |
| When crews fight each other | "Feud on any hit (Recommended)": anyone who hurts you or your crew starts a feud; both sides (players and crews) are fair game to each other for 30 s, renewed by each hit; bases stay safe |
| Crew fight extras | all four: "Standoff and callouts", "Smarter crew fights", "Bag stakes", "Retreat and rewards" |
| Testing and saving | "Playtest agent, you save (Recommended)": the Sonnet playtest agent breaks the enemy and crew AI at each place, Claude fixes, the agent replays; Claude saves the local file after each verified part; never published |

## Added mid-batch (2026-12-17 night, verbatim)
> Also please do ensure the physics in teh game line up, have an agent study all teh physics in the game, report what's wrong and seems unlogical such as objects floating liike duffelbags, ect. Then fix it.

No pickers (defaults): the static world (props floating or sunk) and runtime physics (dropped duffels, carried and worn items, ragdolls, cars, NPC feet); Claude fixes the obvious ones and lists the intentional ones (signs, wall lamps); a Sonnet agent audits read-only, after the Gas2Go round (one Play at a time).

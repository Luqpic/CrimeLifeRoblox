---
type: reference
tags: [reference, plan, genre-study, roadmap]
updated: 2026-12-03
sources: ["[[CrimeLife Gap List]]", "[[Genre Study 2026-11]]", "[[Developer Statements]]", "The developer's picker answers, 2026-11-30: [[2026-11-30 Genre Study and Training Workflow]]", "CrimeLifeRoblox/.claude/skills/roblox-analytics-liveops, roblox-game-systems"]
---

# CrimeLife Game Plan

**Approved as the direction** (developer, 2026-11-30: "Approved"). Nothing here is built until the developer answers that feature's pickers ([[Ask First Then Build]]). Each item says why (the genre evidence), how it would be built in CrimeLife (the system it extends, what is reused), and how it is measured.

## Objectives (developer, 2026-11-30, all four picked)
1. **Clear first minute:** a new player knows what to do and gets a payoff in under 60 seconds (Roblox ranks bounce under 60 s, [[Tycoon Market Research 2026-11]]).
2. **A complete core loop:** rob, escape, get paid, spend, upgrade, rob bigger, with every step working end to end.
3. **Reasons to come back:** daily and weekly goals, timers, a ladder that never runs out.
4. **Playing with friends:** things only a group can do; Roblox counts friends playing together.

## Fixed by the developer (not reopened)
- NPC police only; the player is a criminal ("A criminal; givers go rogue"). Caught = die, lose the haul. Escape before banking.
- The base is studied now, planned after the city loop (2026-11-30); when it returns: BUILD menu, haul loot home, trickle income, safe plots, one base per player, crew HQ later.
- Weapons by gacha, no free gun. Cartoon, low-poly look. Six players a server.
- Every build follows [[Design and Asset Workflow]]: reuse the world, then the Creator Store, then Blender from reference images; screens and prop concepts in Claude Design first; no overlaps, no glow markers.

## Phase 1: the first minute
**Built 2026-11-30** ([[2026-11-30 Phase 1 First Minute]], [[City Map and Navigation]]): the map and minimap, the guided SlowFoods run with a free crate roll, the street ATMs (off the map, by picker). Players now spawn on their own plot.

| Item | Why | How in CrimeLife | Measure |
|---|---|---|---|
| **1.1 City map and minimap** with each robbery's state (open, being robbed, cooling down), shops, quest givers, and a route line to the picked target | Every studied game has it (Jailbreak, EH, Criminal Tycoon) | A new panel through `UI.Panels` (blur, one panel at a time); state read from the attributes the heist locations already publish for their status badges; route drawn on the client from a server-computed path. Screens in Claude Design first | Onboarding funnel step "opened map", "set a route" |
| **1.2 A guided first robbery** for a new profile: get a weapon, rob Gas2Go's register, get clear, see the cash land | Jailbreak's escape gives a win in minute one | A first-time quest chain on the existing quest system and quest tracker HUD; the existing Gas2Go heist, no new building; a badge at the end | `LogOnboardingFunnelStepEvent` per step; time to first cash |
| **1.3 Small always-on income** in the street | Da Hood, Criminality, EH: ATMs and registers between heists | Wire ATMs and registers **already in the map** (survey first; none added) as quick robs with a short cooldown and 1 star | Cash per minute in the first 5 minutes |

## Phase 2: the complete core loop
| Item | Why | How in CrimeLife | Measure |
|---|---|---|---|
| **2.1 Vehicles**: a starter car, a garage to spawn it, cars bought with cash, upgrades later | The biggest gap; every studied game has them | Survey the place for vehicles first; the custom chassis in `Place1` was built for OBT, so using it here is the developer's call; else Creator Store low-poly cars; one shared vehicle module, cars as data | Time from spawn to first robbery |
| **2.2 Top-star escalation**: roadblocks at 4 stars, a police helicopter at 5 | EH; fits NPC police | Extends [[Police and Wanted]] (the squad table already scales by stars); barricades and the helicopter from the Creator Store | Escape rate by star |
| **2.3 Second exits** (a vent, a roof hatch) where the building already has one | Criminal Tycoon's vent, EH's roof hatch | Wire openings the buildings already have; no new geometry | Escape rate per location |
| **2.4 More robberies from buildings already in the map** (the warehouse is still art with no heist) | 9 to 12 robberies in the leaders | The shared `LocationServer` and components; one location per batch | Robberies per session |
| **2.5 A clear "next goal"** after each payout (next weapon, next car, next rank) | Mad City's mid-game wall | A line in the payout toast and the player card, from existing prices and levels | Spend rate after payout |

## Phase 3: reasons to come back
| Item | Why | How in CrimeLife | Measure |
|---|---|---|---|
| **3.1 Daily contracts**: three a day (rob X, escape with 3 stars, win a gunfight) | Jailbreak contracts, Da Hood weekly challenges | The quest system with a UTC-day seed; claims saved in the profile (forward-only schema) | D1 and D7 retention |
| **3.2 City drops**: a cash or key crate lands somewhere in the city every 10 to 15 minutes, announced on the map, contested | Criminal Tycoon airdrops | A crate model from the world or the Creator Store; the notification stack; the map | Players at the drop |
| **3.3 Bounty and a Top Criminals board** | Jailbreak, Criminal Tycoon, Criminality | Bounty grows with heat and kills; paid to whoever downs the player; a board on a screen or sign already in the map (survey first) | Kills on bountied players |
| **3.4 A weekly hot robbery** (+50 % at one rotating location) | Live cadence holds games (RoWatcher) | `ConfigService` values with defaults, no republish | Robberies per location |

## Phase 4: playing with friends
| Item | Why | How in CrimeLife | Measure |
|---|---|---|---|
| **4.1 Two-player steps** in the big heists (two terminals held together at the Casino; two keys at the Bank) | Jailbreak museum and tomb | New optional components on the existing heist engine; solo still possible on a slower route | Group robberies share |
| **4.2 Downed, then revived by a friend or finished** | EH, Da Hood | Extends [[Ragdoll]] and [[Death Screen]]; enemies and police finish downed players | Revives per session |
| **4.3 Crews**: invite, shared payout, no friendly fire, crewmates on the map | Criminality teams, Jailbreak crews | A crew service (server state, no chat needed: pings and invites) | Co-play sessions |

## Restructure proposed: the crew (2026-12-03)
The developer's restructure: the selling point becomes **hiring and upgrading your own criminal crew** (up to 5 slots, a second gacha with 25 characters across the rarities, training at the tycoon, the crew using the rolled weapons, a loadout menu over the base, fights with police and other players' crews). Plan and brainstorm only, nothing built: [[Crew Roster Plan]]. When it starts it reshapes Phase 5 (the base becomes the crew's home) and Phase 4 (crew vs crew).

## Phase 5: the base (after the city loop)
**Replaced on 2026-12-22 by [[Tycoon Plan]].** The text below is the older idea.

Criminal Tycoon's model mapped onto the calls already on record: income per second collected at the base, upgrades through OBT's BUILD menu, a loot drop-off at your base that pays more, passive income paused during and just after a robbery (so robbing always beats idling), rebirths as the long ladder. Plan written when the developer un-parks it.

## Not planned (from the study)
Player police; superpowers (Mad City's balance problem); seasons as the main return reason (Jailbreak paused them); losing weapons on death or weapon durability (CrimeLife owns weapons permanently); jail.

## Proposed order
Phase 1 first (it decides whether new players stay), then 2.1 vehicles and 2.2 escalation, then Phases 3 and 4 alternating one item per batch, then the base. Each item is one batch with its own pickers.

## Questions for later batches (not asked yet)
Vehicles: which cars, free starter or bought, upgrades. The map: full-screen, minimap or both. The first robbery: Gas2Go or another. Contracts: rewards in cash, keys or Spraypaint. Bounty: who pays it. Downed: how long, who can finish. Crews: size, payout split. Trading: wanted or not.

Related: [[CrimeLife Gap List]] · [[Genre Study 2026-11]] · [[Developer Statements]] · [[Design and Asset Workflow]]

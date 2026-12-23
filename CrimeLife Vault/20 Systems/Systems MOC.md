---
type: moc
tags: [moc, system]
updated: 2026-12-23
sources: ["CLAUDE.md (Instance tree, Systems)", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Batch Log.md"]
---

# Systems MOC

What exists in CrimeLife and where it lives, one note per system. Each note has a `Skills:` line naming the `roblox-*` skills to load for work there. **Crimelife City** is the primary place from 2026-11-15 (the FPS systems below were ported into it; the **FPS System** place is frozen as the reference); the **Robbery System** place shares UI modules with it but is a separate project: never edit it unless it is named.

## FPS combat

- [[Weapons and Blaster]]: data-driven guns, `ShotResolver` hit authority, knockback, the RPG, the third-person shoulder camera (2026-11-20), NPC shots with falloff and armor (2026-11-20).
- [[Viewmodels and Weapon Animation]]: first-person rigs, donor-skeleton swap, linear KeyframeSequences.
- [[Melee]]: Crowbar, Baton stagger, Knife bleed and backstab.
- [[Audio]]: the house UI sounds (synthesized, `UI.Sounds` / `UI.SoundIds`), the licensed realistic ones, VoiceStudio voices (2026-12-09).
- [[Damage Direction]]: the on-screen hit-direction indicator.
- [[Ragdoll]]: player and enemy ragdolls.
- [[Injuries and Gore]]: NPC wounds, per-limb damage, cut limbs, purple blood, pain faces, injury clips, the Gore setting (2026-12-17).

## Progression and economy

- [[Economy and Cash]]: `CashService`, `leaderstats.Cash`, cash drops, the coin bursts.
- [[Weapon Shop and Upgrades]]: the Weaponary, permanent ownership, loadout slots, damage upgrades; the crates and the 3D crate stage (2026-12-01).
- [[Vehicles and Garage]]: cars bought with cash, the garage (paint, rims, underglow, upgrades), point-to-spawn, OBT's chassis (2026-12-01); drift, boost, car effects (2026-12-04).
- [[Traffic and Police Cars]]: NPC traffic on a road graph read from the map, police cars at 3+ stars (2026-12-04).
- [[Leveling and Renown]]: kill XP, level cap 70, seven criminal ranks, max health +4 a level, level armor and regen (2026-11-20).
- [[Spraypaint]]: the earned currency (once called Renown).
- [[Cosmetics and Skins]]: tint palettes and the Skins card.
- [[Gamepasses]]: passes, Cash products, the RPG pass.
- [[Persistence and Saves]]: ProfileStore saves, forward-only schema.

## UI

- [[HUD and UI Shell]]: `UI.Panels`, `UI.Effects`, `UI.Transitions`, Figma slices.
- [[Inventory and Hotbar]]: custom inventory, hotbar, slot picking.
- [[Notifications]]: stacked toast cards, the queue behind panels.
- [[Death Screen]]: "YOU DIED", HUD hiding, respawn.
- [[Player Card]]: the player card panel.
- [[Nameplates and Billboards]]: player and enemy overheads, weapon stat billboard.
- [[Camera Authority]]: camera claims, FOV and blur.

## World and NPCs

- [[Enemies and Spawner]]: enemy types, spawner, AI, shooter tokens, wind-up aim line, bursts (2026-11-20).
- [[Police and Wanted]]: wanted stars, police squads, witnesses, Bank and NewsStation guards, the star meter (city, 2026-11-17), timed heist police and the squad hold (2026-11-20).
- [[Crew]]: a player's own crew members (faction Crew): follow in formation, ride in your car, fight gangs and (while you are wanted) police; back at your plot 60 s after going down (B2); roster of 25, five slots and the recruit crate (B3, 2026-12-06).
- [[Quests and Dialogue]]: quest givers, dialogue replies, quest log.
- [[Civilians]]: about 20 street civilians with borrowed blocky avatars, landmark queues, lines and E talk, crime reactions (hold-ups, witness calls, panic, fear) (2026-12-03).
- [[World Look and Lighting]]: the golden hour, the film grade, the soft far blur, the robbery interiors' lights (2026-12-03).
- [[Movement and Stamina]]: sprint, stamina, landings, lean.
- [[Character Movement and Animation]]: the OBT clip set, roll (Q), ledge climb, the fallback clips (2026-11-20).

## Tycoon

- [[Tycoon]]: the compound on each plot, scrap by hand, 26 buys, crew at posts, hauls, shelf goods, Go Bigger (run 1, 2026-12-23).

## Staff

- [[Admin Panel]]: the F2 staff panel, roles by group rank, 31 actions, the hooks into the owning systems (2026-11-20).

## City map

- [[City Map and Plots]]: the cleaned Crimelife City map, the eight plots, streaming, the quarantine folders; plots handed out and spawned on, the 0-star safe zone, the street ATMs (2026-11-30).
- [[City Map and Navigation]]: the city map and minimap (drawn from the real roads, overhead-badge pins, friends' pictures), routes with a ground trail, the guided first robbery (2026-11-30).

## Robbery heists (running in Crimelife City since 2026-11-16; the Robbery place is the frozen reference)

- [[Robbery Prompts]]: the liquid-fill proximity prompt (shared with the FPS place).
- [[Robbery Heists and Getaway]]: locations (now at the city's buildings, Bank vault underground), duffel bag, getaway distance, supplier, location status, the bridge onto `leaderstats.Cash`, heist police and the Bank's Security and Police guards (2026-11-20).
- [[Robbery Puzzles]]: lockpicking, word-scramble hack, safe keypad, Bank gauntlet.

Related: [[Decisions MOC]] · [[Open Items MOC]] · [[Batch Log]]

---
type: batch
tags: [batch, vfx, anime, creator-store, gore, robbery]
updated: 2026-12-21
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Hooks Store Mix Crates Gore Bigger Fire Robbery|2026-12-21 Anime VFX Hooks Store Mix Crates Gore Bigger Fire Robbery]]", "Live Studio work, `Crimelife city .rbxl` (Studio b5b56602 after a reopen), 2026-12-21", "CrimeLifeRoblox/tools/vfx/niagara/"]
---

# 2026-12-21 Anime VFX: Store mix, bigger fire, gore, crates, robbery, fades

## Asked for

"continue the hook, also I want a combination with the creator store packs. Also give a VFX for unboxing crates and gore system too. Also I need fire and explosion vfx much bigger. Also VFx for robbery too". Mid-batch: "Also, ensure all VFX and particles fade in and out. Keep it optimised." Picks: blasts **about 2.5x**, **Store layers under ours**, crates **charge, burst, beam**, **save each section**.

## What changed

- **Unreal:** 4 new sheets (`GoreSpray` directional spurt, `GoreBurst`, `SmokeColumn`, `FireTall` loop) and the 48-frame explosion rebaked with headroom (`WIDTH` 250, drawn 40 lower: its smoke no longer touches the top of a cell, measured 0 opaque pixels on every cell's top rows). 7 uploads, ids in `sheets/roblox_ids.json`.
- **Creator Store layers:** `ReplicatedStorage.VFX.Store`, 90 emitter copies in 14 groups (ExplosionBase, HeavyPunch, Punch, SlashBase, GuardBreak, ParryBase, ParryBurst, BlockBase, Shockwave, HealRing, FireJet, CrushLines, Lightning, HakiImpact) from three packs vetted in memory (`71206469044927`, `13295712552`, `12529893220`); no part, no script (checked, and a test case). 54 of 56 textures fetch in Play; the 2 that do not were removed. A recipe layer `store = "<Group>"` draws the group under the Unreal layer; phones skip them (`rich`). Six more packs were rejected for the disguised loader (`CoreTextureSystem` / `PoseLink`).
- **Bigger fire and explosions (2.5x):** `R.Explosion` 1.6 to 4 x the marker (a grenade's 13.2-stud marker: about 53 studs wide; a car's 22: about 88), raised off the ground (`lift`), with the smoke column, Store fire and rings, more debris and embers, an 8 s scorch, a 90-stud light. Every `Blast` caller grows with it. `CameraFX.BLAST_REACH` 110 to 170. Molotov splash 2x and its burn the tall fire loop at 2x; car fire 2x.
- **Gore:** a purple spurt along every shot or slash hit (`GoreClient`), a wide purple burst on a blast kill, `Decap` for a head off and `Sever` for a limb (`Injuries.sever`). With Gore off (SETTINGS), `AnimeFX.NO_GORE` swaps each for a clean hit or nothing.
- **Crate unboxing:** `CrateCharge` while the crate shakes, `CrateBurst` (light, rings, Store shockwave, confetti) and `CrateBeam` in the best roll's colour as the lid blows, `GoldRain` and a screen flash on a Legendary, then each card's rarity reveal (last batch).
- **Robbery:** the alarm sweep (`RobberyStart`, from `Net:NotifyRobberyTriggered`), laser zap (`HeistServer` laser damage), vault door (`VaultDoor`), deposit-box loot (`DepositBoxes`), jackpot (`CasinoJackpot`), ATM rip-out (`ATMRipOut`), any supply or loot lifted (`SupplyObject`), a drop (`SuppliesServer`), the haul banked (`BagBanked` with `Bank`); with last batch's cash pops, vault column, solved puzzle and forced door.
- **The remaining hooks:** Dead Eye marks, Don's offer petals, Kiryu's dragon flare, the cover taunt ring (`CrewAbilities`), turf claim (`TurfService`), crew-fight win confetti (`ChallengeService`), sprint kick and roll skid (`CameraFXClient`), crouch slide (`Crouching`), equip glint (`BlasterController`), upgrade forge sparks (`WeaponaryShopController`), purchase sparkle (`StoreController`), speed lines at 90+ studs/s (`VehicleClient`).
- **Fades (developer, mid-batch):** `AnimeFX.soften` multiplies any transparency by a fade-in over the first 8 % of a particle's life and a fade-out after 75 %. AnimeFX's own and Store emitters get it at creation; all 476 placed emitters in the place were softened once in Edit; `AnimeFX.start` softens any other emitter a script builds as it enters the workspace. Once per emitter (attribute `SoftEdges`), no per-frame cost.
- `AnimeFX_Test` 6 to 9 cases (Store library script-free and every `store` layer names a group; every gory recipe has a stand-in; the explosion's size).

## Decisions

- The video's "full light on frame one, then cut" rule is replaced by the developer's fade in and out (2026-12-21).
- Store layers sit under the Unreal layer and are the first thing phones drop.
- A placed emitter is softened in Edit; one a script builds is softened on arrival by one client listener (cheaper than editing 12 scripts' emitter code, and covers future ones).

## Asset sources

- **Unreal:** the 4 new sheets and the rebaked explosion.
- **Creator Store:** `71206469044927` "Resources explosion", `13295712552` "Anime VFX Pack", `12529893220` "SUPREME HAKI PUNCH" (emitters only, scripts stripped).
- **World:** the game's coin image (cash, jackpot, gold rain).

## Statement check

| Line | Result |
|---|---|
| "continue the hook" | Met: the 21 rows left open last batch are hooked |
| "a combination with the creator store packs" | Met: Store layers under the Unreal layers on hits, blocks, parries, slams, heals, stuns, dashes, explosions, crates, robbery |
| "VFX for unboxing crates" | Met: charge, burst, beam, gold rain |
| "gore system too" | Met: spurts, bursts, decapitation, severs; Gore off respected |
| "fire and explosion vfx much bigger" | Met: 2.5x explosions, 2x fire |
| "VFx for robbery too" | Met: 13 robbery moments |
| "ensure all VFX and particles fade in and out. Keep it optimised" | Met: every particle (new, placed, script-built) fades; done once per emitter; caps (40 bursts, 300 studs, phones half) unchanged |

## Verified

- Tests (fresh Play, Server): AnimeFX 9 / 9; full suite 571 / 575: `ProfileAdoption_Test` 3 (the known `execute_luau` cases) and `Civilians_Test` "a walk that climbs the furniture is not on foot" (failing since 2026-12-17's Studio restart, listed in Open Items; not this batch). The run before the fade change was 572 / 575, the Civilians case passing then: it flips between runs.
- 19 server markers (explosion, gore, robbery, crew) fire without error; no errors from any touched script.
- Pushes: all 24 scripts landed by length (the push call timed out on a require check that yields in Edit; read back after).
- Fades: a script-built emitter is soft on entering the workspace; AnimeFX emitters run 1 to 0 to 1; 0 unsoftened emitters left in the Play workspace.
- Look, from the player's camera in Play: the 2.5x explosion (fireball over the street, smoke column, debris), the crate burst and beam, the gore burst; the raised explosion and its fade at 0.9 s.

## Not verified

- Full-speed look, a phone, a real robbery, a real crate opening, a real gore kill in a fight, two players.
- Frame rate in a big fight with the 2.5x explosions and Store layers.

## Left open

- Beams and trails were not given the fade (only particles were asked); most already taper.

## Links

[[Anime VFX Plan]] · [[Unreal Niagara VFX Pipeline]] · [[70 Batches/2026-12-21 Anime VFX Built Unreal|2026-12-21 Anime VFX Built Unreal]] · [[Batch Log]] · [[Open Items]]

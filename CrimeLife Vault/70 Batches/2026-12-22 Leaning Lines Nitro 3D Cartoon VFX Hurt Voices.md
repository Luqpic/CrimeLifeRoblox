---
type: batch
tags: [batch, vfx, audio, vehicles, crew, gore, crates, ui]
updated: 2026-12-22
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-22 Leaning Sprint Lines Trail Fades Nitro VFX Crate Lines Crew Labels Explosion Fade Decap Corpse More 3D VFX Enemy Hurt Sounds|original prompt]]", "Live Studio work, `Crimelife city .rbxl` (Studio 4e076048), 2026-12-22", "CrimeLifeRoblox/Art/Audio/store.py (licensed Creator Store search)"]
---

# 2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices

## Asked for

Nine points ([[90 Reference/Original Prompts/Tycoon/2026-12-22 Leaning Sprint Lines Trail Fades Nitro VFX Crate Lines Crew Labels Explosion Fade Decap Corpse More 3D VFX Enemy Hurt Sounds|prompt]]): sprint lines on the leaning torso; sprint and roll lines fade out; nitro VFX; no screen lines when a crate opens; crew order labels too big; explosions last longer and fade; a decapitated corpse lies longer; more 3D cartoon VFX around the map; hurt voices for enemies by kind of hit, from the Creator Store.

Pickers: "Cartoon jets + burst"; cars, weapons, robbery, movement and world (all four); "A voice per hit type"; "2x longer".

## What changed

- **Sprint lines** (`AnimeFX`): each line's start follows the UpperTorso's real lean (`followLines`, `LINE_BACK`, `LEAN_SMOOTH`), about 0.17 studs inside the back at every lean. On stop the lines fade over `LINE_FADE` 0.35 s; the roll's ribbons over `RIBBON_FADE` 0.4 s.
- **Nitro** (`VehicleFX`, `MeshFX` NitroJet / NitroBurst): two 3D flame jets off the back, a ring and puffs as it kicks in, wind streaks, speed lines on the driver's own screen (`AnimeFX.speedLines`).
- **Crate:** its screen focus lines are gone. The finisher keeps its own.
- **Crew order labels** (`CrewStrip`): text 13, padding 16/12 on PC and 8/8 on touch.
- **Explosions:** 3D puffs live `BLAST_TIME` 2 s and fade at the end; the flipbooks 1.9 to 2.3 s.
- **Corpse:** `DECAPITATED_LINGER_DURATION` 8 s (a normal enemy 4 s). Civilians already lie more than 16 s.
- **More 3D cartoon VFX** (`Combat.MeshFX` styles Dust, Crash, Pow, MuzzleSmoke, ShotgunCone, Chunks, Rubble, Cash, Glass, TyrePuff, Scrape): one table in `AnimeFX` adds them to the existing recipes.
  - Cars: crash puffs and stars (your own crash too, at 25 studs/s and up), drift tyre puffs, jump landing dust (`AIR_MIN` 0.25 s), wall scrape, dust at a knocked prop's foot.
  - Weapons: muzzle smoke, shotgun cone, POW stars, chunks off a shot wall, glass shards.
  - Robbery: rubble and cash at the vault, ATM and C4. Movement: hard landings, slams, the police tackle (hit and miss, `Arrests`).
- **Hurt voices** (`CombatAudio.HURT_VOICES`, 25 Pro Sound Effects clips from the Creator Store): blunt oof, shot grunt, head yelp, blade cry, blast and fire yell; male and female sets; at most one per body each 0.6 s. The server names the kind (`HitReaction.tell` / `cry`), each client plays it.

### Found and fixed on the way
- **Muzzle effects blew back at the shooter:** no gun's `MuzzleAttachment` faces down its barrel (79 guns measured). `muzzleFx.aimed` makes a second attachment that does; shells and smoke now leave the right way.
- **Flat dust with a square cut:** the `UDust` sheet was filmed too tight, so its puffs were sliced at the frame edge. The 3D dust replaces it in every recipe but `Roll` and `Skid`, the roll's puff the developer asked back.
- **Drive panel:** the key hint ran out of the panel and NOS read "No". The panel is 264 px wide on PC, unchanged on touch.
- **Black patches in fading 3D shapes:** see [[Tween and Render Traps]].

## Decisions

- Glass shards play on shot glass: the game has no store-case smash.
- No player dive exists; the roll was left as it is.
- Muzzle smoke and the shotgun cone are skipped within 4 studs of the camera (first person).

## Verified

| Check | Result |
|---|---|
| Unit tests | 585 run, 581 passed; the 3 known `ProfileAdoption_Test` and the known `Civilians_Test` furniture walk ([[Open Items]]) |
| Client and server log | no script errors |
| Muzzle aim | 359 gun copies, all down the barrel |
| Corpses, live | normal 4.1 s, headless 8.1 s |
| Crate, a full opening | no line overlay |
| Car, live | real crash 1 burst, jump landing 13 pieces, all cleared |
| Crew labels | PC 45 / 44 / 34 px in 69; iPhone 7 (device simulator) 49 / 52 / 34 px in 63 |
| Studio against the repo | 18 of 18 scripts the same length |

**Not verified:** the boost key itself (keys can't reach Studio in the background; the nitro was driven by `VehicleFX` on a moving car), the police tackle in a live arrest, the voices by ear, a real phone.

## Saved

Saved to the local file `Crimelife city .rbxl`. NOT published.

---
type: batch
tags: [batch, vfx, movement, world, gacha, finishers, audio]
updated: 2026-12-21
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-21 Torso Wind Roll Crawl Ground Marks Hydrant Petrol Fire Sound Crate Suck Finishers|original prompt]]", "Live Studio work, `Crimelife city .rbxl` (Studio a8a7e337; b5b56602 before Studio restarted itself mid-batch), 2026-12-21 evening", "CrimeLifeRoblox/tools/vfx/niagara/effects/FocusLines.py, Geyser.py"]
---

# 2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX

## Asked for

Eight bullets ([[90 Reference/Original Prompts/Tycoon/2026-12-21 Torso Wind Roll Crawl Ground Marks Hydrant Petrol Fire Sound Crate Suck Finishers|prompt]]): the sprint's white lines from the whole torso (dust at the legs, smaller); a roll VFX; a crawl-transition VFX; scorch marks of a blown car stuck on the ground, not floating; a water geyser from a knocked or shot fire hydrant and an explosion from a shot petrol pump; sounds on raging fire; the crate shaking = air sucked in with anime lines behind, then a huge festive explosion by rarity; finisher VFX. Pickers: pump "Hurts + pump wrecked 60 s"; hydrant "Geyser 8 s, launches people"; finishers "Each move its own effect".

## What changed

- **Sprint (`Combat.AnimeFX` `watchMover`):** the wake emitter now sits on `UpperTorso` (`Torso` on R6), box-shaped, volume: it streams back from the whole torso, size 3.2 (was 4.2 from the heels). The dust stays at the heels at half size (1 from 2), rate 3 (phones 1.5).
- **Roll (`R.Roll`):** bigger swirl plus a second counter-spinning swirl, wind puffs, more streaks, smaller dust; a roll also emits a burst of the torso's white lines (8, phones 4).
- **Crawl (`R.CrawlDown`):** pow, dust wave, flat ring, grit and dazed stars where the body hits the floor: an NPC going into its crawl (`Enemy.Scripts.Downed.start`) and a player downed (`Crew.PlayerRevive`), as a server marker.
- **Ground marks (`AnimeFX.groundDecal`):** the ray (now 40 studs) skips a car, a wreck, a body or any loose part, up to 6 times, so a scorch lands on the road under the car. Checked: an explosion over a `TrafficCar` roof (y 8.6) put its decal at y 1.03 on the Road (ground 1.00).
- **New module `ServerScriptService.Vehicles.WorldHazards`:** `hydrant(obj)` (8 s geyser: the Unreal `Geyser` loop as a water column, streaks, droplets and foam rings, the water sound; anyone in a 4.5-stud column is thrown 70 studs/s up through `RagdollController.stagger`, once a second each; 60 s before that hydrant bursts again). `pump(model, by)` (the 2.5x `Blast` plus a fuel fireball, 45 damage at the centre to 40 % at 14 studs, push 55, cars in range take 120; a fuel fire burns 14 s with its roar; the pump goes burnt-dark and can blow again after 60 s). Credit and crew rules: `canDamageHumanoid`, `ShotResolver.hurt`.
- **Hooks:** `Vehicles.Knockables.down` bursts a hydrant a car knocks; `Blaster.Scripts.ShotResolver` checks every ray of a shot for a hydrant (`CarKnock` named hydrant) or a petrol pump (new tag `PetrolPump` on the six Gas2Go pumps, renamed `PetrolPump`).
- **Fire sounds (`AnimeFX.loop` / `stopLoop`, `AnimeFX.SOUND`):** looped Creator Store audio in the `Main.Ambience` group, faded in and out, heard to 120 studs: `FireBig` 2787093357 (a car on fire, while `DamageFx.Fire` is on, in `CarHealth`; a burning pump), `FireSmall` 122433901600398 (a molotov's burn, `Throwables`), `Water` 9120552550 (a geyser). All fetch Success in Play.
- **Crate (`Gacha.CrateStage`):** while it shakes, `AnimeFX.suck` (streaks and specks born on a 14-stud sphere flying into the crate, in the best roll's colour) and `AnimeFX.focusLines` (manga lines from the screen edges toward a clear centre, a new set 24 times a second, behind the HUD). On the burst, fireworks by rarity (`R.Firework`: Common 2, Rare 4, Epic 6, Legendary 9, bigger and higher each tier, mixed colours), and an impact frame from Epic up.
- **Finishers (`FinisherClient`):** at Begin a charge, ring and wind on the player (`R.FinisherStart`, with the Unreal focus lines) plus screen focus lines for 0.7 s; every blow plays the move's own recipe from `AnimeFX.FINISHER` (by stamp name: LIGHTS OUT dark pow and ink X, SLAP OF SHAME pink, TO THE MOON launch, SPARTAN KICK shock cone, ONE INCH PUNCH release, TIMBER! slash then ground slam, SPIN TO WIN spin rings, AURA FARM gold column, SUPERHERO LANDING crater, the ground moves slams, and so on); the killing blow adds `R.FinisherKill` (biggest pow, rings, Store shockwave and crush lines) and an impact frame on the finisher's screen. Bloodless, as the finishers' rule.
- **Unreal:** two sheets: `FocusLines` (tintable manga lines, loop) 106444498606683, `Geyser` (toon water column, baked colours, loop) 122224327995803. The geyser loop draws unlit (no glow), or it washes out white.
- **Fix:** `AnimeFX.emitter` took a negative `spin` as an invalid `NumberRange` (it errored the whole burst); the range is now ±|spin|.

## Decisions

- A shot hydrant or pump is found from the shot's rays (any part of the model), not a new collision: no cost when nothing is hit.
- Pumps rearm after 60 s (the picker); the burnt look lasts until then. Hydrants also wait 60 s between bursts, so a crowd shooting one does not stack geysers.
- The finisher effects key on the move's stamp name, so a renamed move needs its row in `AnimeFX.FINISHER` (the test checks every move has one).

## Verified

- Tests (fresh Play, Server): 573 / 576 (the 3 known `ProfileAdoption_Test`); the new `AnimeFX_Test` case (every finisher move, the new recipes, the sound ids, a negative spin) passes.
- Play, server: a hydrant burst made the marker, the column and the water sound, and threw the player 10.2 studs up; `hydrantOf` / `pumpOf` find the model from a part; a pump blast took the player from 100 to 68 and ragdolled them, started the fire roar and darkened the pump; a second blast inside 60 s did nothing; a car under 20 % got its fire roar; `Downed.start` on an NPC dropped one `CrawlDown` marker. No script errors in the output.
- Play, client: the wake is on `UpperTorso` (Box, Volume), the dust at the heels (end size 0.5, rate 3); 11 / 11 new recipes burst; a SLAP OF SHAME fired from the server's own remote played 8 bursts, the focus lines and the kill impact frame.
- Looks (player camera): the geyser (toon water column after the unlit fix), the pump's fireball, the crate's suction and focus lines.

## Not verified

- A real hydrant knocked by a driven car and real gunshots at a hydrant or pump (the module was called directly; the ray hook is read, not fired). A real crate opened through the shop (the helpers were fired in place). A full finisher with its clip (the remote was fired by hand). Phone, two players, frame rate in a big fight.

## Links

[[Anime VFX Plan]] · [[70 Batches/2026-12-21 Sprint Wake and Roll Swirl VFX|previous batch]] · [[Batch Log]] · [[Open Items]]

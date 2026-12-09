---
type: batch
tags: [batch, finishers, crew, animation, turf, vehicles, vfx, camera, arrest]
updated: 2026-12-09
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Anims Legend Damage Kiryu]] (prompt, picker answers, mid-task message)", "Studio session 2026-12-09 overnight (local file Crimelife city.rbxl)", "Blender/_skill/CrimeLife/Finishers/ (finish4 to finish13 remade, Finishers_work.blend)", "Blender/_skill/CrimeLife/Civilians/ground_clips.py"]
---

# 2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage

## Asked for
The overnight list ([[90 Reference/Original Prompts/Tycoon/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Anims Legend Damage Kiryu|prompt]]):
- a fast stomp and more crawling finishers;
- your own body seen in first person during a finisher;
- a smooth handcuffed-to-BUSTED transition;
- no slow-motion last hit;
- turfs spread out, with the Saboteurs under the bridge;
- no cars in the air;
- Big Smoke and every crew member unique and accurate from the marketplace;
- a better cuff puzzle look;
- per-crew weapon animations;
- legendary signature damage;
- Kiryu's VFX and speed.

Mid-task: "remake the last 10 finishers with our blender skill /animate-roblox-characters. This will be our official route for animation from now on."

The per-crew weapon animation sets are the next batch: they are not in this one. They were done in [[70 Batches/2026-12-09 Crew Weapon Animations|2026-12-09 Crew Weapon Animations]].

## What changed

**Finishers.**
- **Stomp.** The stomp is remade: the knee is up at frame 5 and the heel lands on frame 7 (0.23 s). `FinisherMoves.STOMP`, `Clips.CivStomp`.
- **Five new ground finishers.** `FinisherMoves.GROUND`, picker 5:
  - HAMMER TIME
  - KNEE DROP
  - TAKE A SEAT
  - TAP DANCE
  - SUPERHERO LANDING

  They come from `Blender/_skill/CrimeLife/Civilians/ground_clips.py` (`Clips.Ground1` to `Ground5`). A crawling enemy now gets one of six moves, never the same one twice running.
- **No slow motion.** Every finisher runs at the clips' speed. The slow-mo last hit is gone.
- **The body is held to the end of the move.** The body used to slide a stud while the player sat on it.

**Moves 4 to 13 remade through animate-roblox-characters** (the official route from now on). The fixes were whatever audits failed:
- **11:** the blade went through the enemy at 32 to 35. The enemy now staggers back after the fourth cut, arms flinching, and the blade sits straight down at the side.
- **12:** the bat swing missed by 0.36 studs. It now strikes, from a wide stance with the left arm kept in FK.
- **13:** the hands now sit at the belt. Crossed arms clipped 0.5 studs on block R15 arms.

The gaps widened on moves 4, 5, 6, 9 and 10 (`FinisherMoves`). All 20 clips were uploaded as new versions of the same asset ids, so `Combat.Clips` is unchanged. The GIFs are in `Finishers/gif/`.

**First person.** `CameraAuthority` puts the character's fade back to 0 while the camera is Scriptable. Roblox's camera stops updating `LocalTransparencyModifier` then, so finishers, dialogue, the crew and crate stages, the death screen and car shots all filmed an invisible player in first person. Any future Scriptable shot gets this for free ([[Developer Statements]]: consider first person actions).

**Cuffs to BUSTED.**
- `ArrestClient` pops the puzzle panel in and shrinks it away (`FitScale`), so it no longer cuts.
- `DeathScreen` keeps the cinematic bars through the switch; they used to vanish in one frame.

**Cuff puzzle look.** It is now a real pin tumbler:
- a brass key pin under a steel driver and a coil spring, in clipping slots;
- a gold shear line over a soft band;
- a gold marker over the active slot;
- the how-to shortened to two lines.

**Turfs.** The six turfs are spread over the city:

| Gang | Turf centre |
|---|---|
| Bandits | (1000, 3510) |
| Saboteurs | (1086, 2938), under the CityHighway1 east overpass, a 24-stud-high box |
| Thugs | (-320, 2510) |
| Offenders | (-785, 2055) |
| Smugglers | (-120, 1615) |
| Disrupters | (-560, 1360) |

`TurfService.inside` now checks height too, so a car on the deck above is not on the Saboteurs' turf.

**Cars never in the air.**
- `Vehicles.Placement.park` sets a car down upright on the ground under it before anchoring. It is used by `VehicleService`, `TrafficService`, `PoliceCars` and a 2 s sweep of every anchored car.
- Before this, a crashed traffic car was found anchored 23 studs over a road.

**Crew looks.**
- All 45 looks were redone from the Avatar Shop by thumbnail: each character's own hair and signature items, and no id is used on two characters (`Crew_Test`).
- Slots take several ids (glasses plus a beard both go in face). Items go in the slot of their catalog type.
- **Big Smoke:** bald, bowler, square glasses, goatee, a green short-sleeve shirt over white, blue jeans.

**Legendary signature hits.** `CrewAbilities.SIGNATURE`, picker "signature effect each":
- Every hit a Legendary lands pops a number in its colour.
- Every third hit on one target is its signature: a label, a bonus, a themed VFX and one effect (stun, push or splash). For example, DEAD EYE, HA HA HA, SAY HELLO, DRAGON and CALLING CARD.
- It is bloodless. `ShotResolver.hitHook` applies it before the damage, so a kill is credited.

**Kiryu.**
- The seven anime VFX sheets were uploaded through Studio `upload_image`; `AnimeFX.SHEETS` was empty before, which is why there was no VFX.
- Kiryu is faster: speed 1.3, and the melee rate 1.6 drives both `EnemyAI:_shotCooldown` and the swing clip's speed (`CharacterAnimationController:playShootAnimation`).

**Explosion sheet.**
- The Explosion sheet (115996111330046) does not load. A re-upload returns the same id, so it is held, not lost.
- `AnimeFX.RECIPES.Blast` uses the Flame sheet tinted orange until it loads (marked `ponytail:` in the file).

## Decisions
- **Animation route.** Every clip goes through animate-roblox-characters, the developer's official route since this batch. The route picker is retired ([[Admin, Animation and Camera Decisions]], [[Animation Skill and Blender MCP]]).
- **Ground finishers.** They run at clip speed, and a body is held until its move ends ([[Weapon and Combat Decisions]]).
- **Legendary damage.** One signature per Legendary, on every third hit on the same target ([[Weapon and Combat Decisions]]).
- **Cars.** A parked or flung car is always set down on the ground before it is anchored ([[Vehicle and Traffic Decisions]]).
- **Moderated uploads.** A held sheet is never re-uploaded as an altered copy to get it past moderation. The fallback is an approved sheet.

## Asset sources
- Crew hair and accessories: Avatar Shop, chosen by thumbnail; the ids are in `Crew.Config.LOOKS`.
- Finisher and ground clips: Blender, through the animate-roblox-characters skill.
- VFX sheets: Blender (`Blender/CrimeLife_VFX`), uploaded with Studio `upload_image`.

## Statement check

| Statement | Result |
|---|---|
| Stomp strike fast, no slow-mo on landing | Met: the heel lands at 0.23 s, at clip speed. |
| More crawling finishers | Met: 5 new, 6 in all. |
| First person, see my character | Met for every Scriptable shot (CameraAuthority). Not watched on screen. |
| Smooth cuffs to BUSTED | Met in code: the panel shrinks and the bars carry on. Not watched on screen. |
| Remove the slow-mo last hit | Met. |
| Turfs spread, Saboteurs under the bridge | Met: read back in Play. |
| No cars in the air | Met: a car lifted 12 studs was set down within 3 s in Play. |
| Big Smoke like the game | Met by the look's items (read back in Play). Not seen on screen. |
| Unique accessories, no shared glasses | Met: `Crew_Test` checks that no id is on two characters. |
| Cuff puzzle look | Built. Not seen on screen. |
| Per-crew weapon animations | Not in this batch: done in [[70 Batches/2026-12-09 Crew Weapon Animations|2026-12-09 Crew Weapon Animations]]. |
| Legendary special damage | Met: Kiryu's third hit is 1.5× with its VFX (read back in Play). |
| Kiryu VFX and faster | Sheets uploaded and loading (6 of 7; Explosion held, with the Flame fallback). Speed 1.3, rate 1.6. |
| [[Developer Statements]]: Edit is the truth | Mirror and place match (`diff.py`: 0 changed). |

## Verified
- City unit suite in Play from a temporary Script: **473 / 473**. Run from the MCP thread instead, the three `ProfileAdoption` cases fail because they need the game's own module instances. In Edit, 16 Play-only cases fail as expected.
- Turf boxes, the saboteur spawner and the car sweep were read back in Play (12-stud lift test).
- The signature hit hook is set, and three hits give multipliers 1, 1 and 1.5, plus one VFX.
- The crew's Play accessories:
  - Big Smoke: glasses, bowler, goatee.
  - Lupin: hair and sideburns.
  - Polly Gray: bob and pearls.
- The six AnimeFX sheets load (`CreateEditableImageAsync` 1024 × 1024). Explosion fails.
- The ten remade finisher clips: `KeyframeSequenceProvider` on the new versions matches the exported rbxmx (move 13: 80 keyframes, frame 20 matches).

## Not verified
- Nothing was watched on screen: `screen_capture` hung in Play and then in Edit this session. The new finishers, ground finishers, first-person view, cuff puzzle look and BUSTED transition need the developer's eyes.

## Left open
- The Explosion sheet: put it back in `AnimeFX.RECIPES.Blast` once it loads.
- The per-crew weapon animation sets and the legendary custom clips (done in [[70 Batches/2026-12-09 Crew Weapon Animations|2026-12-09 Crew Weapon Animations]]).

## Links
[[Crew]] · [[Melee]] · [[Death Screen]] · [[Camera Authority]] · [[Robbery Puzzles]] · [[Traffic and Police Cars]] · [[Vehicles and Garage]] · [[Enemies and Spawner]] · [[Animation Skill and Blender MCP]] · [[Developer Statements]] · [[Unit Test Runner]]

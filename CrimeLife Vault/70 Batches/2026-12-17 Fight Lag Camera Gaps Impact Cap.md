---
type: batch
tags: [batch, performance, camera, combat]
updated: 2026-12-17
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-17 Fight Lag After Audio and Camera.md", "CityScripts/ReplicatedStorage.Combat.CameraFX.luau", "CityScripts/StarterPlayer.StarterPlayerScripts.CameraFXClient.luau", "CityScripts/ReplicatedStorage.Blaster.Effects.impactEffect.luau"]
---

# Fight Lag: Camera Gaps and Impact Cap

City place, local file `Crimelife city .rbxl`, saved by Claude; never published.

## Asked for
"The game was very laggy when we had fights and gun fights" ([[90 Reference/Original Prompts/Tycoon/2026-12-17 Fight Lag After Audio and Camera|prompt]]).

Picks:
- Where: Studio Play on the Mac.
- What: choppy the whole fight, freezes at moments.
- Since when: after today's batches.
- Trade-offs: code first, keep the look; lighter effects in big fights.

Mid-batch, the developer chose to leave OBT alone, and restarted CrimeLife Studio.

## What was found
- **The Mac was overloaded.** Measured at the start:
  - Two Studios on a 16 GB Mac: CrimeLife 8.6 GB, plus OBT 7.6 GB **in Play**.
  - Swap 10.5 of 11.3 GB.
  - OBT's Play took 1.5 CPU cores, `kernel_task` 1.6 (later 2.5, with swap at 11.3 GB), CrimeLife 1.2.
  - A freshly restarted CrimeLife Studio climbs to about 9 GB once Play starts (the Edit, server and client copies).
  - The same quiet scene ran anywhere from 43 fps to under 10 fps from one minute to the next. Stalls of 60 to 590 ms came with or without a fight; most lined up with nothing in the game.
- **The client is render-bound.** In a fight: RenderAverage 42 ms, render thread 18.9 ms, GPU 12.5 ms. Client Lua was about 5 ms a frame (2.6 to 3.0 s per 20 s).
  - Studio's graphics were pinned at quality level 21 (automatic off) at 2166 × 1358, with Depth of field and Bloom on.
  - No light casts shadows near the fight.
- **Today's code is a small share of the time.** In a 30-attacker gunfight, the shot path (ShotReplication, impact effects, tracers, CombatAudio) took about 1 ms a frame on the client. CameraFX took under 0.01 s per 20 s.
- **Server, a long 46-enemy fight:**
  - physics 24 ms a step (33 Hz) and heartbeat 15 ms, all of it on the same overloaded Mac;
  - Lua 3.4 s per 20 s without Studio's own plugins: EnemyAI, CarDriver, CivilianService, castRays.
  - None of the leaders is from today's batches.
- **What today did add, and what makes a fight feel choppy: the camera never settled under fire.**
  - Every hit on you kicked the view; 30 attackers hit about 6 to 9 times a second. Every whiz and every round striking within 8 studs flinched it as well.
  - Quick hits added up: drops arriving inside the 0.15 s wait for the hit's direction count as one hit, so two light hits became a big one, with its 2.2° kick, FOV punch and blur.
  - The near-miss shakes (18 to 28 Hz) look like jitter at 30 to 40 fps.
  - Recorded live, the view jolted more than 0.3° on 46 frames in 12 s, and the FOV changed on 66 frames, with the player still.
- **Effects:** others' rounds built 26.6 environment and 3.8 character impact rigs a second, plus 37 tracers. Each impact clones a particle rig, and environment impacts leave a hole.
- **Enemy arrivals:** a new enemy reaches the client as about 300 instances at once (template scaling values and ragdoll no-collisions, old). Some freezes followed an arrival, but in a run with only arrivals, none of the freezes lined up with one.

## What changed
- **`Combat.CameraFX`: gaps.** A preset may carry `gap` (seconds) and `group`. A repeat inside the gap is dropped, and `reset()` forgets the gaps; `CameraFX._lastPlayed` is exposed for tests.
  - **Incoming fire** (`hurt`, `flinch`, `impactNear`, group "incoming"): at most once per 0.45 s.
  - **Near misses** (`flinch`, `impactNear`): now a smooth nudge away, with no shake.
  - **Big hits** (`hurtHeavy`): their own gap of 0.9 s.
  - **Body-hit tick** (`hitConfirm`): 0.25 s, so a full-auto burst no longer pulses the FOV every round.
  - **Screen:** every hit still reddens the edges.
- **`CameraFXClient`:** the hit blur waits at least 1.2 s (`BLUR_GAP`) before blurring again.
- **`impactEffect`:** for someone else's round past 250 studs (`GUN_MAX_DISTANCE`), or with 12 gun impact effects already alive (`GUN_MAX_CONCURRENT`), no effect is built. Its sound and the near flinch still play. Your own rounds always show. This extends the melee impact cap that was already there.
- **Test:** `CameraFX_Test` has a 14th case: incoming fire shares one gap, a big hit still kicks, and the gap ends and resets.

## Decisions
See [[Weapon and Combat Decisions]] (Fight lag, 2026-12-17 evening).
- No camera reaction was removed; repeats inside a gap are dropped. The first hit of a burst kicks fully, as picked ("Punchy, aim stays easy").
- Tracers stay: they show where fire comes from.
- OverheadFixedSize (the top client script in a fight, 0.24 s per 15 s) was left alone: its glued sizing was picked by the developer, and the gain would be about 0.5 ms a frame.
- The Mac is the developer's call (OBT left open, by their pick); the report says what it costs.

## Asset sources
None.

## Statement check
- **"Code first, keep the look":** met. Nothing visible was removed for your own actions. Others' impacts beyond the cap play their sound only.
- **"Lighter effects in big fights":** met. Others' impact effects are capped at 12 alive.
- **"Ensure all camera movements are fluid, no sudden cuts":** improved. The fast near-miss shakes were the jerkiest motion, and they are gone.
- **"Punchy, aim stays easy":** the first hit and big hits still kick; under sustained fire the aim is steadier.

## Verified
- **Replay of fixed fire** (the decisive check, because live timings swung with the Mac). One seeded stream: 8 hits a second (30 % big), 3 whizzes and 3 near impacts a second, for 8 s, through the real CameraFX at a fixed 60 Hz in real time.

  | | Before (no gaps, old shakes) | After |
  |---|---|---|
  | Events that moved the view | 110 of 110 | 22 of 110 |
  | View travel | 93.2°/s | 12.0°/s |
  | FOV travel | 10.5°/s | 3.6°/s |
  | Frames pushed over 0.2° | 88 % | 33 % |
  | Jerky frames (>0.15° at 60 Hz) | 49.4 a second | 16.8 a second |
- **Live gunfight, impacts** (about 25 to 35 attackers): impact effects built went from 30.4 a second (26.6 environment, 3.8 character) to 10.2 (7.3 and 2.9) under a similar fight.
- **Suites:**
  - city 548 / 549, the new CameraFX case passing; the one failure is in Open Items;
  - heist 789 / 0 (the first run had one UITransitions slide-in timing flake on the stalled Mac; the re-run passed).
- **Edit after Play:** no leftovers (TmpFight, TmpGunfight, the test runner, the shield, bullet holes). The sources hold the gaps, the cap and the blur gap; mirrors synced from the saved file.

## Not verified
- **Live frame rate before against after:** not comparable on this Mac. The same fight measured 29 to 50 fps, and once 9.8 fps, with swap full and `kernel_task` on 1.6 to 2.5 cores.
- **The feel by hand,** on PC and on a phone.
- **A melee brawl:** the hit-stop (45 / 80 ms, picked) was left as it was, but it may read as a freeze on a stalling Mac.

## Left open
In [[Open Items]]:
- the developer's feel pass in a gunfight, ideally with OBT's Studio closed;
- `Civilians_Test` "a walk that climbs the furniture is not on foot" fails since the Studio restart (casino pathfinding, not this batch's code);
- the remaining fight leaders (OverheadFixedSize, Crew Faces, server EnemyAI / CarDriver / CivilianService, enemy arrival size);
- Studio's quality level 21.

## Links
[[Performance Measurement]] · [[Camera Authority]] · [[Weapons and Blaster]] · [[Damage Direction]] · [[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]] · [[Batch Log]]

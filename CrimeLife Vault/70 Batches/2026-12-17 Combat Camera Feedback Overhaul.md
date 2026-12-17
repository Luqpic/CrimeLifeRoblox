---
type: batch
tags: [batch, camera, combat, weapons, melee]
updated: 2026-12-17
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-17 Combat Camera Feedback Overhaul.md", "CityScripts/ReplicatedStorage.Combat.CameraFX.luau", "CityScripts/StarterPlayer.StarterPlayerScripts.CameraFXClient.luau", "CityScripts/ServerStorage.UnitTest.Cases.CameraFX_Test.luau"]
---

# Combat Camera Feedback Overhaul

City place, local file `Crimelife city .rbxl`, saved by Claude after each part; never published.

## Asked for
The developer's brief: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]]. The camera reacts to combat with the sound design:
- **Audit and layering:** audit the camera first, avoid unnecessary replacement, and layer without fighting over the CFrame.
- **Recoil:** per weapon, with sustained patterns, a shotgun kick, deliberate snipers, softer suppressors and subtle reloads.
- **Impacts:** a different shake per event (melee light and heavy, crits, explosions, near misses, damage, block and parry, crashes).
- **Melee:** anticipation, swing direction, hit versus miss, stagger and combo rhythm.
- **Shake system:** a reusable shake (intensity, frequency, duration, fades, direction, variation, presets, combining), directional impulses, FOV with restraint, and movement motion.
- **Damage and explosions:** directional damage, a low-health effect, explosions by distance.
- **Sync and architecture:** share each event with its sound; one controller with requests, stacking, damping and cleanup; mobile and QA.

**Picks:**
- "Punchy, aim stays easy"
- "Kick, then mostly recover"
- Extras: "Shake slider", "Melee hit-stop", "FOV punches", "Damage screen effects"

## The audit (before)
- **Three camera writers, no coordination:**
  - `UI.CameraShake`: undo at Camera-1, apply at Camera+2. One shake at a time (the stronger wins), random per-frame jitter, no frequency, direction or fade-in.
  - `Blaster.Scripts.CameraRecoiler`: at Camera+1, turns the camera by `recoil * dt` and decays at 10/s. Each shot left about recoil / 10 degrees on the aim for good (an AK: about 0.6° a round, 7.2° in 12 rounds), at a random size and with no pattern.
  - `StarterGui."Bobbing Camera"`: bob, sway, strafe lean (kept).
- **The viewmodel was placed at Camera+1, before the +2 shake,** so the gun jittered against the view.
- **Invisible engine `Explosion`s** existed only as the shake's cue (CarHealth, CrewAbilities, Throwables). The car's RPGBlast clone cued a second shake.
- **No hit direction on the client** for damage other than the arrow (`DamageDirectionIndicator`, shots only). No hit-stop, no melee camera, no reload motion, no low-health effect.
- **Kept untouched:** `CameraAuthority` (FOV claims: Menu > Cuffed > Dialogue > ADS > Sprint > Crouch > Shoulder), the shoulder camera, the sprint FOV, `Bobbing Camera`, the finisher / crew / crate / dialogue / death / garage shots (Scriptable, priority +10 and up), and the damage arrow.

## What changed
- **`ReplicatedStorage.Combat.CameraFX`** (new), the one controller. Requests go in, and one bind pair writes the camera: undo at Camera-2, apply at Camera+2 (the default camera rebuilds from the current CFrame at 200, so a persistent offset would add up).
  - **Springs:** a fast one (w 30, z 0.72) and a heavy one (w 16, z 0.6), stepped exactly (closed form, the same at any frame rate). A preset's number is the peak it reaches.
  - **Shakes:** Perlin, with amplitude, frequency, duration, fade in and out, per-axis weights and optional position. Up to 12 stack.
  - **Holds:** eased leans (the melee coil, a long fall).
  - **Caps:** everything sums under a tanh soft cap (4° / 4° / 5°, 0.35 studs, 8° FOV), times the CAMERA SHAKE slider.
  - **Undo guard:** last frame's offset comes off only if the camera is still where it was left, so a scripted shot that set the camera owns it.
  - **Presets (26):** swing, swingDown, heavySwing, meleeHit, meleeHeavyHit, swingBlocked, block, parry, stagger, finisher (3) and finisherNear, hitConfirm, headshot, kill, flinch, impactNear, hurt, hurtHeavy, blast, blastFar, jump, land, landHard, crashNear.
- **Recoil by gun class,** from the guns' existing attributes (Category, fireMode, damage, rate, magazine, recoil): pistol, magnum, machine pistol, SMG, rifle, battle rifle, LMG, marksman, shotgun, launcher.
  - **Kick:** a spring kick (fast spring for light guns, heavy spring with push for the heavy ones), roll, an FOV punch for magnums, marksmen, shotguns and the launcher, and a small fire shake on autos.
  - **Climb:** a share of the old climb stays on the aim, 0.2 to 0.32 of it on the first round, +0.025 per round up to +0.25. It is put on smoothly (63 % in 40 ms) and never scaled by the slider.
  - **Pattern:** each gun has its own seeded noise (learnable, different per gun), and the first rounds go nearly straight up.
  - **Softer:** aiming ×0.75; a suppressor ×0.65 and no FOV punch.
  - **Reload:** mag out, mag in and the charging handle nudge the heavy spring with their sounds, weighted by class.
- **Melee** (`MeleeController`, `BlasterController`):
  - **Swing:** each combo step nudges the view along its slash (step 2 mirrored, step 3 overhead) when the whoosh plays.
  - **Coil:** while held, it leans back and narrows the FOV by 3 (anticipation); the heavy lunges with an FOV punch.
  - **Hit:** a hit lands with its sound: a kick, an FOV punch, a short shake and a **hit-stop** (45 ms, 80 ms heavy). It freezes the animation tracks of you, the viewmodel and the bodies hit. A miss gets only the swing.
  - **Weight:** everything is scaled by weapon damage against a bat's 40 (0.7 to 1.5).
  - **Guard and stagger:** block and parry on your guard, your swing bouncing off a guard, and a rolling wobble when staggered (`IsRagdolled`).
- **Hits you land:**
  - a body hit is a tiny FOV tick;
  - a headshot and a kill punch in with their marks and sounds (`GuiController`).
- **Others' rounds:**
  - a whiz flinches you at its closest point (`CombatAudio.flyby` now returns it);
  - another's round striking within 8 studs flinches you away from it (`impactEffect`; never your own).
- **Hits on you** (`StarterPlayerScripts.CameraFXClient`, new): `Wanted.DeathCause.note` (every damage path already calls it) now leaves `HitFrom`, `HitKind` and `HitAt` on a player's Humanoid.
  - **Camera:** a kick away from the hit, harder at a quarter of health or more.
  - **Screen:** red screen edges with that side strongest, and a short blur from 35 % of health in one hit. The arrow stays `DamageDirectionIndicator`'s; a second pointer, the HitArc built mid-batch, was removed as a duplicate.
  - **Exceptions:** a bleed tick only reddens the edges; a blast's camera is its cue's.
  - **Low health:** the edges pulse slowly and the colour drains a little (`CombatAudio.LOW_HEALTH`).
- **Explosions:** each source now sends one `CombatCue` explosion with a power. It drives the boom (CombatAudio) and the camera together: the RPG at power 1, a car at 1.3, a crew blast by radius, a grenade at 0.9. The three invisible engine `Explosion`s are gone.
  - **Near:** a turn and push away from the blast, an FOV punch and a shake, falling off with (1 - d / reach)², reach 110 studs × power.
  - **Far:** a slow rumble out to three reaches, then nothing.
- **Movement:**
  - a jump nudges the view;
  - a landing dips it by fall speed, with a hard-landing shake;
  - a long fast fall slowly widens the view.
  - The bob, strafe lean and sprint FOV were kept as they were.
- **World:** a car crashing within 50 studs or a tree knocked down nearby shakes bystanders by distance. Riders keep their own kick, and lifts keep theirs (now through CameraFX).
- **Order:** the viewmodel binds moved from Camera+1 to Camera+3, so the gun moves with the kicked view. `FinisherClient` (Camera+1, Scriptable) still gets its blows on top.
- **Settings:**
  - the card's SOUND button and panel are now **SETTINGS**, with a fourth slider, **CAMERA SHAKE** (0 to 100, player attribute `CamShake`, saved as `camShake` through `SetVolume` / `GoreSetting`, Schema default 1);
  - a long slider label now shrinks to fit its column (the Kit pads labels 8 px a side).
- **Removed:** `UI.CameraShake`, `StarterPlayerScripts.CameraShakeClient`, `Blaster.Scripts.CameraRecoiler`, and the Constants `RECOIL_BIND_NAME` / `RECOIL_STOP_SPEED` / `RECOIL_ZOOM_RETURN_SPEED`. Comments in ShoulderCamera, CrewStage and Throwables were updated.
- **Test:** `ServerStorage.UnitTest.Cases.CameraFX_Test` (13 cases).

## Decisions
See [[Weapon and Combat Decisions]] (Combat camera, 2026-12-17) and [[Admin, Animation and Camera Decisions]].
- One controller on one bind pair. The FOV goes on top of CameraAuthority's value as an offset with its own undo guard, never as a claim, so ADS, sprint and menus are untouched.
- The recoil classes come from the guns' own attributes (no new data). The aim keeps a third to a half of the old climb ("mostly recover").
- Hit direction comes from DeathCause notes (one place, every damage kind), not a new remote. The existing arrow stays; the screen edges complement it.
- No camera move without its sound's event: shots, hits, whiz, impacts, cues, reload steps and swings all fire where their sound fires.

## Asset sources
None: no new assets (code, a ScreenGui and two Lighting effects made by the client).

## Statement check
- **"Ensure all camera movements are fluid, no sudden cuts" (2026-11-21):** met. Every move is a spring, an eased hold or an enveloped shake. Recorded traces show no frame jumps beyond the designed kicks, and the FOV always returned to its claim (72.00).
- **"Avoid using one generic camera shake for everything":** met. There are 26 presets with their own frequency, duration and direction, plus 10 recoil classes.
- **"A successful hit should feel substantially more impactful":** met. Measured, a miss is a 0.8° nudge; a hit adds -0.9° pitch, FOV -1 and a 45 ms freeze.
- **"Do not trigger camera shake independently from the actual gameplay event":** met (see Decisions).
- **"Avoid excessive FOV pulsing":** met. Punches are small (a body hit 0.35, a headshot 1.2, a blast 5 at point blank); the sprint FOV is unchanged; everything sits under an 8° cap.
- **"Do not sacrifice aiming precision":** met. Shots read `camera.CFrame` after the offset, so a round goes where the crosshair shows. The climb is a third to a half of the old one, and aiming softens it.
- **Mobile first, free cursor on frames:** the slider uses the existing touch-ready row; nothing new on the HUD. The red edges are behind the HUD (DisplayOrder -5) and never take input.
- **Cinematic look picked without the vignette:** the red edges show only on a hit or at low health (never at rest).

## Verified
- **Suites:**
  - city **548 / 548** (535 before plus 13 CameraFX) from a temporary Script in Play, then deleted;
  - heist **789 / 0**.
- **AK burst** (12 rounds, recorded each frame after every camera writer):
  - each round kicks about 0.5 to 0.6° and springs back;
  - the aim kept about 3.2° of climb against the old recoiler's 7.2°;
  - FOV ticks -0.35 on each body hit and is back to 72.00.
- **Bat:**
  - a swing nudges +0.67° yaw / +0.76° roll, step 2 mirrored, step 3 overhead;
  - a hit adds a -0.9° pitch kick and FOV -1 with a 45 ms freeze (5 tracks at speed 0, then thawed);
  - the slashes' directions were checked against the bat's real path in the clips.
- **Axe heavy:**
  - the coil eases in (+0.94° pitch, FOV 72 to 69.1);
  - the release lunges (-1.4°, FOV 74.2), then settles.
- **Explosion 20 studs to the right** (the real server cue): +2.3° yaw away, +1° roll, 0.17 studs pushed left, FOV +3, about 0.6 s of shake, settled.
- **Hit from the left** (DeathCause note + 40 damage): the left and top edges strongest, a kick away (-1.8° yaw), FOV -1.45, blur 7 to 0 in 0.45 s.
- **Hit from the right:** the right edge strongest (0.31).
- **Landing from 90 studs:** FOV widened to 74.5 in the fall, the landing dipped 2.4°, recovered.
- **Reload:** mag out, mag in and charger nudges of 0.7° or less with their sounds.
- **Slider 0:** a point-blank blast left the FOV at exactly 72; the turn measured was only the existing idle sway.
- **SETTINGS panel:** all four labels fit (`TextFits`), CAMERA SHAKE on two lines.
- **Edit after Play:** no leftovers; the three old scripts are gone; CameraFXClient is present. The client console is clean apart from the known `AmbCity` asset permission.

## Not verified
- **Feel by hand:** the developer's call on the strength (one number each in `CameraFX.PRESETS` / `RECOIL`).
- **Never triggered in Play:**
  - a real block and parry, a real stagger;
  - a car crash near a bystander;
  - a finisher, a grenade, a crew blast;
  - another player's whiz.
- **Devices:** a phone and a gamepad, and the device emulator (Claude cannot press it).
- **Damage arrow:** the HitFrom path was tested with direct health changes on the spawn plot (its ForceField blocks `TakeDamage`), not real enemy fire; the arrow itself was not re-checked.
- **Two players.**

## Left open
In [[Open Items]]: the developer's feel pass; the triggers not seen in Play; phone and pad.

## Links
[[Camera Authority]] · [[Weapons and Blaster]] · [[Melee]] · [[Damage Direction]] · [[Audio]] · [[Player Card]] · [[Persistence and Saves]] · [[Viewmodels and Weapon Animation]] · [[Batch Log]]

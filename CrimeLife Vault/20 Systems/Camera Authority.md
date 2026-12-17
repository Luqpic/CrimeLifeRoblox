---
type: system
tags: [system, camera, input]
updated: 2026-12-17
sources: ["CLAUDE.md (Systems, Known traps)", "CrimeLifeRoblox/FPSSystem/ViewmodelAnimations/BlasterController.luau", "CrimeLifeRoblox/FPSSystem/ViewmodelAnimations/ViewModelController.luau", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-UltimateUIPack-Effects-Integration.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Landing-Camera-Jolt.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Landing-Jolt-Root-Cause.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Rifle-Enemy-Balance-Death-Camera-Cleanup.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Monetization-Cosmetics-Spec.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/Shared-UI-Effects-FOV-Blur-And-Sounds.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-review.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/progress.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Camera Authority

**Skills:** `roblox-input`, `roblox-architecture` (load these for work here)

## What it does
Arbitrates every claim on camera and mouse properties (field of view, camera offset, mouse sensitivity, mouse behaviour, zoom distance) so aiming, sprinting, crouching, menus and the bob script do not overwrite each other. The highest-priority claim wins; clearing a claim hands the property back.

## Where it lives
- `ReplicatedStorage.Modules.CameraAuthority` (built on `ReplicatedStorage.Modules.PropertyAuthority`).
- `ReplicatedStorage.Modules.MenuFovBlur` (claims as "Menu").
- Claimants: `ReplicatedStorage.Blaster.Scripts.BlasterController` ("ADS"), `ReplicatedStorage.Blaster.Scripts.ViewModelController` ("Blaster"), `StarterGui."Bobbing Camera"`, sprint/crouch.
- Test: `ServerStorage.UnitTest.Cases.PropertyAuthority_Test` (8/8 on 2026-09-23).
- Robbery place: same modules, ported verbatim on 2026-09-19.

## How it works
- Each property is a channel: `CameraAuthority.<Property>:Set(source, value)` / `:Clear(source)`. Seen in code: `FieldOfView`, `CameraOffset`, `MouseDeltaSensitivity` (ADS), `MouseBehavior` (`LockCenter` while a gun is equipped), `MinZoomDistance` / `MaxZoomDistance` (Blaster; Bobbing Camera sets 0.5 / 128).
- The authority's default `MaxZoomDistance` is 30; deleting `Bobbing Camera` would drop the max zoom to that.
- `MenuFovBlur` is reference-counted and hands back a one-shot release, so one menu closing never cancels another's blur or FOV pull.
- On death the blaster resets the camera the same way as on unequip.
- **Third-person shots read the camera, they do not claim it (2026-11-18).** The aim comes from `Blaster.Utility.thirdPersonAim`: a ray along `camera.CFrame`'s look, started level with the head so the shoulder camera (5.79 studs behind the character) cannot send the shot backwards, with the aim point at the crosshair hit or 1000 studs out (`CROSSHAIR_FAR_DISTANCE`). No `CameraAuthority` channel is involved ([[Weapons and Blaster]]). The third-person rig keeps rebuilding the camera from the head, so a test aims by turning the camera.
- Source priorities are not recorded in the change logs; read `CameraAuthority` before relying on an order.

## The "Shoulder" source (2026-11-20)
`CameraAuthority` gained a character-scoped **"Shoulder"** source on top of `CameraOffset` (applied at once, not tweened, so the wall clamp and the swap never lag) and `MinZoomDistance` / `MaxZoomDistance`; `PropertyAuthority.Get(source)` was added and the applier now also receives the winning source. `ShoulderCamera` writes it, `exit()` clears CameraOffset, Min and Max, and `CharacterAdded` clears every "Shoulder" claim. The 5.79-stud shoulder camera mentioned under 2026-11-18 was replaced by this one. Detail: [[Weapons and Blaster]].

## Extend it
- A feature that needs the player's aim in third person calls `thirdPersonAim` (pure, `cast` injected) rather than starting from the muzzle or the camera position.
- Any new panel raises/lowers `MenuFovBlur` and routes camera claims through the authority rather than writing `Camera.FieldOfView` directly (cosmetics spec rule).

## Watch out
- UltimateUIPack's demo blur wrote FOV directly; copying it would have fought ADS and sprint.
- `MouseBehavior = LockCenter` while equipped pins the cursor; click-versus-drag tests must measure cursor movement.
- `Bobbing Camera` rotates by an angle times frame time; its frame time is clamped to the 30 fps value, and its lean divides by `max(WalkSpeed, MovementConstants.WALK_SPEED_BASELINE)` (landing set `WalkSpeed` to 0 and the lean exploded). See [[Movement and Stamina]].

## History
- 2026-11-21: tweens 0.2 s (were 0.3); the "Glide" zoom source and `CameraAuthority.glideZoom(to, done)`; the shoulder view blends its aim offset and glides out into first person (`ShoulderCamera.leave`); equip into first person and unequip glide. [[2026-11-21 Vault Police Realistic Heat Quest HUD Patrols Sneak Camera Cleanup Underground]]
- 2026-11-20: "Shoulder" source and `PropertyAuthority.Get` added for the shoulder camera; `SmoothShiftLock` stands aside while `ShoulderCam` or `MoveAction` is set. [[2026-11-20 Admin Animations Third Person]]
- 2026-11-18: third-person shots cast from the head toward the crosshair (`thirdPersonAim`), with a far-distance aim point for a miss; no change to the authority channels. [[2026-11-18 Open Items Pass]]
- 2026-09-19 (Robbery): `PropertyAuthority`, `CameraAuthority`, `MenuFovBlur` ported verbatim. [[Shared-UI-Effects-FOV-Blur-And-Sounds]]
- 2026-09-19: landing camera jolt: real cause was the lean divisor at `WalkSpeed` 0; frame-time clamp kept. Zoom registrations untouched. [[FPS-Landing-Jolt-Root-Cause]], [[FPS-Landing-Camera-Jolt]]
- 2026-09-16: "Menu" entry added; `MenuFovBlur` created. [[FPS-UltimateUIPack-Effects-Integration]]
- 2026-09-11: camera reset on death fixes the stuck first-person view. [[FPS-Rifle-Enemy-Balance-Death-Camera-Cleanup]]
- When `CameraAuthority` itself was first written is not recorded in the change-log archive.

See [[Batch Log]].

## Shoulder FOV (2026-12-02)
`FieldOfView` gained the lowest source "Shoulder": the shoulder view claims `Blaster.Constants.SHOULDER_FOV` 72 while it runs; the aim zoom ("ADS", 50) outranks it. [[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

## Aim glide and the Cuffed source (2026-12-05 night)
ADS zoom: 0.4 s Quad in-out (`AIM_IN_TIME`), the offset 0.36 s; ShoulderCamera's AIM_TIME 0.35. FieldOfView priority now Menu > Cuffed > Dialogue > ADS > Sprint > Crouch > Shoulder (`ArrestClient`'s 56 while cuffed). [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]

## BodyFacing (2026-12-05 evening)
`ReplicatedStorage.Modules.BodyFacing.owned(character)`: true while something scripted owns the body (`MoveAction`, `TakingDown`, `BodyLocked`, the player's `Cuffed`, an anchored root, PlatformStand). `ShoulderCamera` and `SmoothShiftLock` ask it before turning the body to the camera; the shoulder camera then also leaves the waist and neck alone. A new scripted move sets `BodyLocked` on the character while it runs (`InteractionAnimations` does for robbery holds). [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]

## Your body in every Scriptable shot (2026-12-09)
While the camera is Scriptable, `CameraAuthority` puts `LocalTransparencyModifier` back to 0 on the character's own parts, accessories and face. In first person, Roblox's camera had left it at 1, so finishers, dialogue, the crew and crate stages, the death screen and car shots filmed you invisible. Back holsters, pocket copies and Tools keep their own handling. A new first-person action needs nothing more. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## The Panel claim and the mouse icon (2026-12-16)
[[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]. Developer: a frame GUI on screen frees the cursor even with a weapon out, in every module from now on.
- `MouseBehavior` priorities Panel > Blaster > ShiftLock; new channel `CameraAuthority.MouseIconEnabled` (default true, Panel > Blaster). `UI.Panels` holds "Panel" (Default, icon shown) while any panel or modal card is up; `Blaster.Scripts.GuiController` hides the icon through the channel (it wrote `UserInputService.MouseIconEnabled` directly).
- Measured: gun out LockCenter / hidden; a panel open Default / shown; closed LockCenter / hidden, the gun still out. The shoulder camera already stands aside while a panel is open.

## CameraFX: every kick, shake and punch (2026-12-17, latest)
[[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]]. `ReplicatedStorage.Combat.CameraFX` (started by `StarterPlayerScripts.CameraFXClient`) is the only code that moves the gameplay camera for feedback. It replaced `UI.CameraShake`, `CameraShakeClient` and `Blaster.Scripts.CameraRecoiler`.
- **Requests:**
  - `play(preset, {scale, from, side, models})` and `near(preset, at, range)` (falloff (1 - d / range)²);
  - `explosion(at, power)`;
  - `recoil(blaster, aiming)` and `reloadStep(name, blaster)`;
  - `hold(source, rot?, fov?)` (eased; nil clears);
  - `shake(amount, time)` (the old CameraShake call);
  - `hitStop(seconds, models)`, `reset()` (respawn and death).
- **Inside:** two springs, fast (w 30, z 0.72) and heavy (w 16, z 0.6), stepped exactly; a preset is the peak in degrees. Then Perlin shakes (up to 12) and eased holds. The sum goes through tanh caps (`MAX_ROT` 4 / 4 / 5°, `MAX_POS` 0.35, `MAX_FOV` 8) and is scaled by `slider` (player attribute `CamShake`).
- **Order:** undo at Camera-2 (only if the camera is still where it was left), apply at Camera+2. The recoil climb goes on at +2 without an undo (it is meant to stay). The FOV offset sits on top of CameraAuthority's claimed value with its own undo guard. The viewmodel follows at +3.
- **Extend:** a new effect adds a preset to `CameraFX.PRESETS` and calls `play` / `near` where its sound plays. Never write `Camera.CFrame` for feedback directly.
- **Test:** `ServerStorage.UnitTest.Cases.CameraFX_Test` (13).

## Gaps under fire (2026-12-17, evening)
[[70 Batches/2026-12-17 Fight Lag Camera Gaps Impact Cap|2026-12-17 Fight Lag Camera Gaps Impact Cap]]. A preset may carry `gap` and `group`; `play` drops a repeat inside the gap (`CameraFX._lastPlayed`, cleared by `reset`).
- **Incoming fire** ("incoming": hurt, flinch, impactNear): 0.45 s. Near misses are a smooth nudge with no shake.
- **Big hits** (hurtHeavy): 0.9 s.
- **Body-hit tick** (hitConfirm): 0.25 s.
- **Blur:** `CameraFXClient` blurs at most every 1.2 s (`BLUR_GAP`).
- **Measured** on a fixed replay of heavy fire: view travel 93.2 to 12.0°/s.
- **Extend:** a new reaction that can fire many times a second gets a gap (or joins "incoming").

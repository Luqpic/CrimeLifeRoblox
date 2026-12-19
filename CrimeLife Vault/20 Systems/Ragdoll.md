---
type: system
tags: [system, combat, physics, ragdoll]
updated: 2026-12-19
sources: ["CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Baton-Stun-Becomes-A-Stagger.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Shotgun-Kill-Knockback.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-RPG-Gamepass-Launcher.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Upgrade-Button-Sounds-Recoil-Respawn-Hotbar-PFP-Landing.md", "CrimeLifeRoblox/CrimeLife Vault/90 Reference/Original Prompts/FPSSystem/FPS-Rifle-Enemy-Balance-Death-Camera-Cleanup.md", "CrimeLifeRoblox/CrimeLife Vault/90 Reference/Original Prompts/FPSSystem/FPS-Death-Screen-Stuck-Crowbar-Desync-Lean-Turning-Errors.md", "CrimeLifeRoblox/FPSSystem/Blaster/ShotResolver.luau"]
---

# Ragdoll

**Skills:** `roblox-physics`, `roblox-characters-animation` (load these for work here)

## What it does
Death presentation for players and enemies: the body goes limp instead of the engine breaking its joints. Since 2026-09-21 it also does a recoverable stagger (Baton stun, RPG survivors), and kill flings (shotguns, RPG) are applied after the body is ragdolled.

## Where it lives
- `ReplicatedStorage.Modules.RagdollController`: `prepare`, `ragdoll`, `isRagdolled`, `stagger`, `recover`.
- `ServerScriptService.Ragdoll.Scripts.PlayerRagdoll` (player death hold, raises `Players.RespawnTime` to match).
- Callers: `ServerScriptService.Blaster.Scripts.ShotResolver` (`flingRagdoll`, stun -> `stagger`, `explode`), the enemy death path ([[Enemies and Spawner]]).

## How it works
- `prepare` sets `BreakJointsOnDeath = false`. The character rig's R15 joints (`Root`, `Waist`, `Neck`, hips) are `AnimationConstraint`s, not Motor6Ds; `ragdoll` disables them, sets `PlatformStand`, adds a `RagdollRootWeld`, sets `IsRagdolled`, and zeroes every part's velocity (deliberate: kills death-lunge momentum). For an enemy this runs a frame after the humanoid dies.
- Corpses use a collision group that does not self-collide (the same mechanism the spawner uses for live enemies).
- `stagger(character, duration)` captures per-part `CanCollide` and `CollisionGroup` before ragdolling and schedules `recover`, which restores them, re-enables the constraints, restores `PlatformStand` / `AutoRotate` / `WalkSpeed` / `JumpPower`, asks for `GettingUp`, clears `IsRagdolled` and returns network ownership to a player. No-op on a body already down; refuses on one that died while down.
- `ragdoll`'s `onFinished` / `holdDuration` scheduling sits above its already-ragdolled guard, so a body killed mid-stagger is still cleaned up.
- `flingRagdoll` waits (up to `FLING_RAGDOLL_WAIT` 0.5 s) for `isRagdolled`, waits one more frame, then sets velocity on every BasePart except those in a carried Tool.
- Player respawn: the visible countdown went 2 -> 5 s on 2026-09-12 with `PlayerRagdoll`'s duration adjusted to stay longer than the death sequence ([[Death Screen]]).

## Extend it
Any knock-down effect should call `RagdollController.stagger` (it restores captured state). A post-death impulse must go through `flingRagdoll`'s wait, never inline with `Died`.

## Watch out
- `AnimationConstraint.C0` can be read but not assigned: old `StarterCharacterScripts.Lean` / `.Turning` errored every frame on this rig and were disabled (2026-09-11); a rewrite is outstanding. `Lean` line 25 still errored on respawn on 2026-09-24 (direct `HumanoidRootPart` index; a `WaitForChild` would fix it).
- Because `BreakJointsOnDeath` is off, dying does not unequip a Tool; the camera reset on death is explicit in `BlasterController`.
- An impulse in the same frame as death is erased by the zeroing pass; pushing only the root moves a ragdoll about 2 studs (14 assemblies drag it back).
- Restore captured values, never defaults: alive rigs had 4 colliding parts, ragdolled 19.
- A server push on another player's character may land softer (client physics ownership); not verified.
- Settled distance varies with terrain (16.5 vs 41 studs at the same speed in one test).

## History
- 2026-12-04: down until still, keepMomentum and push, the get-up clip for NPCs. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
- 2026-11-21: the robbery civilians use it too (`NPCReactionAnimator._ragdoll`, `FleeingManager._die`): their root is anchored while alive and unanchored just before `RagdollController.ragdoll`, so the kill push (`ShotResolver.flingRagdoll`) throws them like anyone; settle-anchor after 4 s. [[2026-11-21 Serious Faces Killable Civilians Priority Gang Areas]]
- 2026-09-24: RPG uses `flingRagdoll` for the killed and `stagger` (1.2 s) for survivors. [[FPS-RPG-Gamepass-Launcher]]
- 2026-09-21: `stagger` / `recover`; onFinished moved above the guard. [[FPS-Baton-Stun-Becomes-A-Stagger]]
- 2026-09-20: `flingRagdoll` waits for the ragdoll and pushes every part. [[FPS-Shotgun-Kill-Knockback]]
- 2026-09-19: enemies get a non-self-colliding group, as corpses already had. [[Enemies-Climbing-Each-Other-And-Nameplate-Gap]]
- 2026-09-12: respawn countdown 2 -> 5 s. [[FPS-Upgrade-Button-Sounds-Recoil-Respawn-Hotbar-PFP-Landing]]
- 2026-09-11: camera resets on death (joints are not broken). [[FPS-Rifle-Enemy-Balance-Death-Camera-Cleanup]]
- 2026-09-11: Lean / Turning disabled for the AnimationConstraint rig. [[FPS-Death-Screen-Stuck-Crowbar-Desync-Lean-Turning-Errors]]
- 2026-09-11: velocity zeroing noted as by design. [[FPS-Loadout-Melee-Shotgun-Sniper]]

## Players thrown, gore parts (2026-12-17)
- `RagdollController.push(character, velocity)`: every body part (not a Tool's) takes it; for a player it goes to that player's client (remote `Combat.Remotes.RagdollPush`, `StarterPlayerScripts.RagdollPushClient`, after `IsRagdolled` arrives and a frame): a player's ragdoll keeps their own physics (keepOwner), so server writes never showed. `stagger`'s push and `ShotResolver.flingRagdoll` go through it. Measured on a grenade: 0.9 studs before, 12.7 and 2.8 up after.
- `ragdoll` leaves anything tagged `Gore` (wounds, stump caps) out of its collision pass.
- Cut limbs and the crawl styles: [[Injuries and Gore]]. [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

See [[Batch Log]].

## Player staggers (2026-12-02 afternoon)
`RagdollController.ragdoll(..., { keepOwner = true })` for a player's stagger keeps the player's own network ownership (the server took it for a second and the player rubber-banded), and recovery restores at least `Movement.Constants.WALK_SPEED_BASELINE` (a stale server walk speed left the player slow). The module is now in the mirror. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## Bodies don't trip players (2026-12-03)
`RagdollController` tags every dead body `Corpse` (`CORPSE_TAG`, `CORPSE_GROUP`); `CorpseClient` moves its parts into the `Corpse` collision group on each screen. The group is registered in the place (off with Default, Corpse, Ragdoll, CarrierLedge), so a player or a driven car passes through, the server keeps the bodies on the floor, and shots still hit them. Developer: "I would suddenly jump high (or fling idk) when I run top of their dead corpse". [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## Down until still, getting up with a clip (2026-12-04)
- `stagger(character, duration, options?)`: `options.keepMomentum` (no zeroing: a trip carries on) and `options.push` (a velocity given to every body part once limp). After `duration` it waits until the LowerTorso is under 3 studs/s for 0.3 s (4 s more at most): bodies thrown by a car stood up mid-flight.
- `recover` on a non-player: the root is set upright where the hips lie, facing along the body (feet forward when on its back, head forward on its belly), anchored, and `Combat.Clips` GetUpBack or GetUpFront plays from its lying pose before the constraints come back; attribute `GettingUp` until the clip ends, then the root is unanchored and server-owned again. Without a clip id it gets up the old way (the GettingUp state); since later on 2026-12-04 both clips exist (section below). Players get up as before.
- A body killed mid get-up is unanchored first. `ragdoll` options also take `keepMomentum`. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]

## The get-up clips in (2026-12-04, later)
`Combat.Clips` GetUpBack 77697685320693 and GetUpFront 111525987826309 (made in Blender: [[Animation Skill and Blender MCP]]). `startGetUp`: the clip by the chest (`UpperTorso.LookVector.Y < 0` = face down), the root `GETUP_HIPS_BEHIND` (1.5 / 0.75) studs ahead of the LowerTorso along the facing and at `lower.Y - GETUP_HIPS_UP` (0.46 / 0.77) + HipHeight + half the root, clamped within `GETUP_FLOOR_SLACK` 0.8 of the floor under it. `readFirstPose`: each clip's first pose as joint Transforms, once per server, off a hidden copy at y 2000. `recover` writes those Transforms, waits for `PreSimulation`, then switches the joints on; holds the root for the rest of the clip; at the end `ChangeState(GettingUp)`. Measured: 0.00 to 0.22 studs into the clip, 0.12 at most at the hand-back, held 1.38 s. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]

## Players get up with the clip (2026-12-05)
`RagdollController.recover` plays the get-up clip for players too (run over by a car: down, clip with the root held, then `SetNetworkOwner(player)`). Measured: ragdolled 3.2 s into the test, the clip at 4.7 s, back to the player in the Running state. Not seen on the player's own screen frame by frame. [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]

## Recover into the crawl (2026-12-05 late)
A character with attribute `CrawlNext` (set by `Enemy.Scripts.Downed` while it is still a ragdoll) is recovered into the Combat.Clips `Crawl` loop instead of a get-up clip: facing along the body, the hips `GETUP_HIPS_BEHIND.Crawl` 1.1 behind and `GETUP_HIPS_UP.Crawl` 0.5 up, the root let go after 0.05 s. `RagdollController.clipCache(humanoid)` shares the get-up tracks with `Downed` (one Crawl track per body). [[70 Batches/2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk|2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk]]

## 2026-12-18: dead bodies fall
- Only body parts (direct children of the character) are switched to collide when limp; accessories are made non-colliding. A scythe or a back-holstered gun used to dig into the floor and hold the dead body up.
- The `Ragdoll` group does not collide with `EnemyCharacter` or `Players` (`separateFromLiving`, set once each group exists): a crew member beside you propped your body.
- **Topple:** a dead body (not one flung or already low) is leant `TOPPLE_STEP` 8 degrees over the outer edge of its soles on the falling side and turned at `TOPPLE_RATE` 2.4 rad/s, `TOPPLE_AFTER` 0.15 s after death and every `TOPPLE_EVERY` 0.12 s (`TOPPLE_TRIES` 8) until the torso leans past `TOPPLE_LEAN` (up-vector 0.85). Direction: away from the Humanoid's `HitFrom`, else backward. Measured 6 / 6 flat in 1.5 s. [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## Corpses rest on the floor (2026-12-19)
The Corpse group collides with Default (the world) and not with Players (`RagdollController`, also in `separateFromLiving`): with Default off, a client-owned cut piece fell through the floor (a head to -507). [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

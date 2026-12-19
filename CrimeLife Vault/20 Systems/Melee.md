---
type: system
tags: [system, melee, combat]
updated: 2026-12-19
sources: ["CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Knife-Bleed-Melee.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Baton-Stun-Becomes-A-Stagger.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Melee-Shop-View-And-Bleed-Effect.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Melee-Hit-And-LevelUp-VFX.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Crowbar-*.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Weaponary-Melee-Display-Fixes-And-Baton.md", "CrimeLifeRoblox/FPSSystem/Blaster/ShotResolver.luau", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-review.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/progress.md"]
---

# Melee

**Skills:** `roblox-game-systems`, `roblox-physics`, `roblox-characters-animation` (load these for work here)

## What it does
Crowbar, Baton and Knife swing on the shared blaster ([[Weapons and Blaster]]) as weapons flagged melee: no ammo, a forgiving multi-ray cone, damage at the moment of visual contact, knockback on every swing, plus per-weapon stun (Baton), bleed and backstab (Knife).

## Where it lives
- Tools: `ServerStorage.Weapons.Crowbar`, `.Baton`, `.Knife`; enemy copies `ServerStorage.EnemyTemplates.Thug.Crowbar`, `.Security.Baton`.
- Viewmodels: `ReplicatedStorage.Blaster.ViewModels.Crowbar`, `.Baton`, `.Knife` ([[Viewmodels and Weapon Animation]]).
- `ServerScriptService.Blaster.Scripts.ShotResolver` (stun stamp, `applyBleed`, `clearBleedEffect`, `isBackstab`).
- VFX: `ReplicatedStorage.Blaster.Objects.MeleeImpact` (8 emitters, `EmitCount` attributes), `ReplicatedStorage.VFX.BloodParticle`; unwired stub `ReplicatedStorage.VFX.Hiteffect`.
- Stun readers: `ServerScriptService.Movement.Scripts.SprintAuthority` ([[Movement and Stamina]]), `ServerScriptService.Enemy.Scripts.EnemyAI` ([[Enemies and Spawner]]); stagger in `ReplicatedStorage.Modules.RagdollController` ([[Ragdoll]]).

## How it works
- Melee = `infiniteAmmo` + `meleeHitEffect`; an empty `MuzzleAttachment` is expected.
- Swing is a multi-ray cone; damage is capped at the configured value however many rays connect. On-hit sound / VFX once per target per swing.
- `swingDelay` resolves damage at visual contact, for players and (since 2026-09-11) enemies. Read in Studio on 2026-11-18: Crowbar 0.2 (on `ServerStorage.Weapons.Crowbar` and the enemy copy `ServerStorage.EnemyTemplates.Thug.Crowbar`), Knife 0.2, Baton 0.2; the older 0.25 in the 2026-09-20 easing log is not current.
- **The shot is stamped at the press (2026-11-18).** `BlasterController:shoot` takes `now` (the timestamp and the spread seed) before `resolveHit`, so a `swingDelay` no longer moves the stamp; guns have no delay and are unchanged. Live: Knife pressed at server time 524.387 and 525.220, the Shoot events claimed exactly those and arrived 0.233 and 0.217 s later. With the receive clock a swing tolerates about 0.167 s of hitch plus jitter (0.667 minus 0.5 s) where the contact stamp tolerated 0.067 s ([[Weapons and Blaster]]).
- **Third-person aim.** A third-person swing starts at the head and aims at the crosshair point (`thirdPersonAim`); a miss aims along the camera look (0.30 degrees off with the camera pitched 30 degrees up, 25.92 before). Live: a Knife swing at a dummy about 3.5 studs ahead landed (100,000 to 99,950) from an origin 1.40 studs from the root.
- Tuning as recorded: Crowbar and Baton `damage` 45, `knockbackForce` 90, `range` 6; Knife `damage` 30, `knockbackForce` 20, Price 350, `rateOfFire` 90. Baton Price 500. Security guard's Baton `knockbackForce` 15 (deliberate).
- **Baton stun:** `stunDuration` 1 s stamps `StunnedUntil` on the root part and calls `RagdollController.stagger` for the same duration. Only the Baton (player and Security guard) stuns; the Crowbar does not.
- **Knife bleed:** five ticks of 4 (20 total) over 5 s through the same `TakeDamage` / `Tagged` / `Eliminated` path, so bleed kills pay. `BleedingUntil` on the root part; a new cut refreshes, never stacks. A server-side `BloodParticle` on `UpperTorso`; each tick shows a damage number.
- **Knife backstab:** `backstabMultiplier` 2 replaces the headshot rule: back half of the upper torso, height tight (+0.15), attacker within 60° of straight behind. The label "Backstab!" holds through the 3 s merge window.
- Hit VFX: `MeleeImpact` emits each emitter's `EmitCount`, lives 1.4 s, culled past 250 studs; past 12 concurrent impacts particles drop but part and sound stay.
- Shop preview stands melee upright and spins it at half a gun's rate ([[Weapon Shop and Upgrades]]).

## Combos, heavy, block and parry (2026-11-20)
- **Combo:** a press within the cooldown + 0.6 s of the last swing is the next step, x1, x1.2, x1.5, then over again. The server keys it on the swings' timestamps (`Blaster.Scripts.MeleeMoves.onSwing`, `resolveShot{damageMultiplier}`).
- **Heavy:** hold after a swing; past the cooldown the weapon coils (`Combat.Remotes.MeleeCharge` with that swing's timestamp); let go 0.8 s or more after the swing: x2 and a 0.8 s stagger.
- **Block:** hold F, gamepad L1 or touch BLOCK (replaces RELOAD for melee) with a melee weapon. A melee hit from the front takes 30 % and does not stun or bleed. In the block's first 0.25 s it is a parry: nothing, and the attacker is stunned 1 s. One parry per press; presses must start 1 s apart.
- **Clips:** OBT `PLAYER_SWORD`: Slash1 to 3, Charge, Heavy, and Hold as the guard, Action4 on the character, preloaded on equip.
- **Code:** numbers in `ReplicatedStorage.Combat.MeleeRules`; client `ReplicatedStorage.Blaster.Scripts.MeleeController`.

[[2026-11-20 Melee Combos and Block]]

## Fire Axe, Baseball Bat, Machete (2026-11-28)
Built by `FPSSystem/Blaster/BuildMeleeFromCrowbar.luau` on the Crowbar skeleton. The hand, measured in Play: the equipped Tool's right hand at Body (0, 0.13, 0.98), the viewmodel's at (-0.29, -0.04, 0); the Tool's `Handle` part (z -2.03) is not where the hand is. The mesh's handle end sits just behind each hand and the blade runs toward Body -Z. Axe 60 damage, 60 swings a minute; Bat 40, knockback 140; Machete 35, 110 a minute, a 3 s bleed. [[2026-11-28 New Guns and Casino Heist]]

## Thirteen finishers (2026-12-08 late)
- The moves live in `ReplicatedStorage.Combat.FinisherMoves` (`MOVES[1..13]`, `STOMP`): name, gap, blow frames, length, launch frame, `unarmed` or `weapons`, `push` (back, up, side) and `spin`, and `cues` (frame, sound id or "hit" or "swing", volume, pitch, "player" to play at the finisher). Frames are 30 fps, 0-based (Blender frame - 1).
- `pick(tool, last)`: the tool's own moves weigh 2, unarmed moves fit anyone, never `last` (kept per player in `Finishers`).
- One server `timeline` runs every finisher and the stomp: slow-mo 0.3 from 6 frames before the last blow to 3 after (never past the launch), the launch (`RagdollController.ragdoll` with momentum, then push and spin, then the kill) and the end.
- `FinishFx("Move", model, finisher, key, hitId, swingId)` replaced "Blows": `FinisherClient.playMove` plays the cues and blows against the finisher's loaded track (clock fallback after 0.3 s, a cue over 0.2 s late skipped) and stamps "FINISHER" with the move's name on the finisher's screen at the last blow.
- `Finishers` calls `CivilianService.film` at the start (see [[Civilians]]).
- Add a move: a Blender script and `make_ks.py` entry, the upload, the ids in `Combat.Clips` (`Finish<n>`, `Finished<n>`), a `MOVES` entry; `Finishers_Test` checks the rest. [[70 Batches/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]]

## Extend it
New melee: clone the Baton / Crowbar Tool and viewmodel, keep `Body` as the invisible rig hub, weld a cloned MeshPart blade (not a `SpecialMesh` scale), add a `profiles` entry, set `Category = Melee` and a `Price`. Stun, bleed, backstab are attributes.

## Watch out
- `SpecialMesh.Scale` is in the mesh's native units: a scale copied from another mesh means nothing (giant Knife, 2026-09-21).
- Seat a blade against the live posed grip, not the arm joint's rest transform.
- `RagdollController.ragdoll` must schedule `onFinished` above its already-ragdolled guard, or a body killed mid-stagger is never cleaned up.
- A stunned enemy must restart its automatic fire loop when the stun lifts (fixed 2026-09-15).
- Stun and the landing slowdown share one release in `SprintAuthority`; a server-only zero speed would freeze a player forever.
- Melee viewmodels ship the gun `Shoot` ids (recoil); the swing is procedural.
- `ServerStorage.EnemyTemplates.Security.Baton` has no `swingDelay` (it hits at once). Not changed.
- Melee acceptance under a real frame hitch was not reproduced live (melee has infinite ammo, so the ammo read-back does not work); the server side is covered by the `ShotRate_Test` Knife case, stamped at the press versus at contact.
- Not verified by eye: Knife blade roll and third-person hold, the bleed damage number, `MeleeImpact` look in motion, the procedural swing from a real click.

## History
- 2026-12-03 (later): one clean weapon hit on people (no body thud), hit volumes raised. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]
- 2026-11-20: combo, heavy, block and parry; OBT sword clips on the character; touch BLOCK. [[2026-11-20 Melee Combos and Block]]
- 2026-11-18: the melee shot is stamped at the press, not at contact; third-person melee aims from the head at the crosshair; Crowbar, Knife and Baton `swingDelay` read as 0.2 in Studio; `Security.Baton` has none. [[2026-11-18 Open Items Pass]]
- 2026-09-24: Knife backstab ×2. [[FPS-Kill-Toast-Title-Buy-To-Equip-Knife-Backstab]]
- 2026-09-21: Knife upright in the shop, visible bleed, tick numbers. [[FPS-Melee-Shop-View-And-Bleed-Effect]]
- 2026-09-21: the Knife, with bleed. [[FPS-Knife-Bleed-Melee]]
- 2026-09-21: Baton stun becomes a stagger. [[FPS-Baton-Stun-Becomes-A-Stagger]]
- 2026-09-21: swings stop hitting the target's carried gun. [[FPS-Carried-Weapons-Absorbed-Hits]]
- 2026-09-20: procedural viewmodel swing. [[FPS-Melee-Viewmodel-Swing]]
- 2026-09-19: authored `MeleeImpact` VFX. [[FPS-Melee-Hit-And-LevelUp-VFX]]
- 2026-09-19: melee keeps per-swing knockback when shotguns move theirs to the kill. [[FPS-Shotgun-Kill-Knockback]]
- 2026-09-16: Baton viewmodel real mesh. [[FPS-Baton-Viewmodel-Real-Mesh-Fix]]
- 2026-09-15: Baton icon cleared; enemy stun recovery. [[FPS-Weaponary-Tab-Overflow-EmptyLabel-BatonIcon-EnemyStun-Fixes]]
- 2026-09-15: Baton rebuilt as a Crowbar duplicate. [[FPS-Weaponary-3D-Display-Fixes-Baton-Rebuild-Owned-Tab]]
- 2026-09-15: stun attribute and the Baton. [[FPS-Weaponary-Melee-Display-Fixes-And-Baton]]
- 2026-09-11: enemy melee respects `swingDelay`. [[FPS-Death-Screen-Stuck-Crowbar-Desync-Lean-Turning-Errors]]
- 2026-09-11: `swingDelay`, explicit swing sound. [[FPS-Equip-Sound-Fix-And-Crowbar-Hit-Sync]]
- 2026-09-11: swing variants and trail. [[FPS-Melee-Combo-And-Shotgun-Reload-Refactor]]
- 2026-09-11: Crowbar knockback 15 -> 90. [[FPS-Crowbar-Knockback-Tune]]
- 2026-09-11: multi-ray cone. [[FPS-Crowbar-Hitbox-And-Shotgun-Cooldown-Fix]]
- 2026-09-11: Crowbar sounds and impact, flash removed. [[FPS-Loadout-Bugfixes-Sounds-VFX]]
- 2026-09-11: Crowbar added. [[FPS-Loadout-Melee-Shotgun-Sniper]]

## Cutting and breaking (2026-12-17)
- `SeversLimbs` (Machete 1, Fire Axe 1.25, Knife 0.6) cuts a limb; `BreaksBones` (Baseball Bat, Crowbar, Baton: every copy in the place) lets the elbow or knee go. The knife's bleed particle is purple (`ReplicatedStorage.VFX.BloodParticle`, tagged Gore). Finishers: `Injuries.finish` on the killing blow (a blade may take a limb). [[Injuries and Gore]] [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## Melee sounds in the mix (2026-12-17, later)
- A weapon's own Hit plays pooled in the Bodies group (one clean hit, no thud). Under it, with Gore on, a quiet wet layer by blade: knife stab, machete slash, axe chop (pitched down); a blunt bone break cracks.
- Block and parry: a cue from `ShotResolver` once a swing (Block on the guard, Parry rings). [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

See [[Batch Log]].

## Finishers (2026-12-02 afternoon)
The three finishers show the player's melee weapon (in hand, else the first in the backpack, else the Baseball Bat) as a welded copy, never an equip: a copy of the tool's parts welded RightHand to Handle with C0 = RightGripAttachment.CFrame and C1 = tool.Grip, exactly the engine's own grip (an equip would start the weapon's shoulder camera, crosshair and viewmodel). The same weapon's back copy (`BackWeapon`) is hidden meanwhile. The clips hold the wrist neutral, so the weapon stands square to the forearm like a held gear. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## Own sounds per weapon; shield while finishing (2026-12-03)
Each melee weapon has its own swing and hit on its `Sounds` (Crowbar metal pipe hit; Baseball Bat wood whoosh, 2x4 body hit; Fire Axe heavy whoosh, the axe hit; Machete sword swish, machete slash; the Thug's crowbar as the player's; ids in the batch note). A finisher's last blow plays a plain hit (it played the weapon hit twice at half speed: the "crash"). While `TakingDown` is set the player wears an invisible ForceField `FinisherShield` (developer: "Enemies can't hurt you when you are performing a finish off mode"). [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## One clean hit (2026-12-03, later)
A melee hit on a person plays only the weapon's own `Sounds.Hit`; the body thud stays for bullets (`HitReaction` sends `melee`, `NpcHitReact` skips the thud). Hit volumes raised: Crowbar 0.7, Baseball Bat 0.7, Fire Axe 0.5, Machete 0.65, Baton 0.45, Knife 0.45 (`ServerStorage.Weapons`). The developer's "loud shotgun like sound" is taken to be the thud stacked on the hit (not heard by me). [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]

## The stomp (2026-12-05 night)
`Finishers.request(player, model, "Stomp")` (CombatActions shows "E  STOMP" for the nearest body on the ground within 8 studs: ENEMY_TAG or Civilian, Downed or IsRagdolled, alive): the player is anchored 1.55 studs from the torso, facing it, plays Combat.Clips Stomp (104787083803484); at 13/30 s an Impact (FinishFx, the body thud) and `kill` (reward and bonus as a finisher). [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]

## Stomp only crawling, blows on the clip (2026-12-05 late)
- Stomp candidates: attribute `Crawling` (set by `Enemy.Scripts.Downed` only while the crawl plays), in `CombatActions` and `Finishers.onGround` (`Downed.isCrawling`); knocked-down bodies are no longer offered. `Downed.hold` freezes the crawl (speed 0, anchored) until the heel at 13/30 s, then the root is let go and the kill ragdolls it.
- `FinishFx("Blows", model, finisher, use, times, soundId)` replaces the per-blow "Impact" timers for finishers and the stomp: `FinisherClient` plays each blow when its own copy of the finisher's Combat.Clips `use` reaches the time (by the clock if not found in 1 s) and preloads the finisher, stomp, crawl and get-up clips at join; the server waits up to 0.6 s for its tracks to load (`loaded`) before playing. A stomp's hit effect sits on the UpperTorso. "Impact" is still handled. [[70 Batches/2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk|2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk]]

## The stomp's camera (2026-12-05)
`Finishers` sends Begin with "Stomp" and STOMP_HIT + 0.7 s; `FinisherClient.stompGoal` (picker "Low at their face"): a cut to the ground in front of the victim's face, 0.2 under the head and 0.7 to a side, 2.9 to 1.9 studs out over the shot, looking at a point 40 % of the way from the head to the stomper's waist; kept 0.4 over the floor; if neither side is clear of walls, the side shot. The heel's shake is 1.8 for 0.5 s on the stomper's screen. [[70 Batches/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts]]

## Hit sounds, no gun marker on melee (2026-12-05 evening)
Crowbar Hit 111155812664366 (the axe's old one; the shop's, `EnemyTemplates.Thug` and the ThugSpawner's crowbars), Fire Axe Hit 9119746592 (Pro Sound Effects "Sword Hit 2"). `GuiController:showHitmarker` plays the laser-tag marker sound for guns only (a tool with the melee hit-effect attribute plays only its own Hit, and the headshot sound). [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]

## Fast stomp, six ground finishers, clip speed (2026-12-09)
- **The stomp.** It is remade: the knee is up at frame 5 and the heel lands on frame 7 (0.23 s, `Clips.CivStomp`).
- **`FinisherMoves.GROUND`.** It holds the stomp and five more: HAMMER TIME, KNEE DROP, TAKE A SEAT, TAP DANCE and SUPERHERO LANDING (`Clips.Ground1` to `Ground5`, `Blender/_skill/CrimeLife/Civilians/ground_clips.py`). A crawling body gets one of the six, never the same one twice running, and is held until its move ends.
- **Clip speed.** All finishers run at clip speed (no slow-mo last hit).
- **Moves 4 to 13.** They were remade through animate-roblox-characters, with new gaps on moves 4, 5, 6, 9 and 10.
[[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## The camera in a fight (2026-12-17, latest)
[[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]]. All through `Combat.CameraFX`, scaled by `MeleeController:_weight()` (damage / 40, 0.7 to 1.5).
- **Swing:** each combo step nudges the view along its slash ("swing", step 2 mirrored; step 3 "swingDown"), with the whoosh. The directions were checked against the clips.
- **Coil:** a hold, "meleeCoil": it leans back and narrows the FOV by 3; `_dropCoil` clears it.
- **Heavy:** the release lunges ("heavySwing"). `MeleeController.heavyShot` marks the shot so its hit lands as "meleeHeavyHit".
- **Hit or miss:** a hit gets a kick, an FOV punch, a shake and a hit-stop (45 / 80 ms); a miss gets only the swing.
- **Guard:** block and parry cues on your guard play "block" / "parry". Your swing bouncing off a guard within 0.7 s plays "swingBlocked". A stagger (`IsRagdolled`) plays "stagger". `CameraFX.lastSwingAt` tells these apart.

## First-person finisher camera (2026-12-19)
`FinisherClient`'s side shot takes the pair's direction and midpoint at the start (`dir`, `mid`) instead of following them, so a thrown body no longer swings the camera round and the player's body no longer faces it (0.99 -> 0.08). [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

---
type: system
tags: [system, weapons, combat, blaster]
updated: 2026-12-22
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "70 Batches/2026-11-17 Known Issues Pass.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Loadout-*.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Shotgun-Kill-Knockback.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Carried-Weapons-Absorbed-Hits.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-RPG-*.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Eight-New-Pistols-And-Shotguns.md", "CrimeLifeRoblox/FPSSystem/Blaster/ShotResolver.luau", "CrimeLifeRoblox/FPSSystem/Blaster/BuildNewPistolsShotguns.luau", "CLAUDE.md (Systems)", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-review.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/progress.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Weapons and Blaster

**Skills:** `roblox-game-systems`, `roblox-networking`, `roblox-security` (load these for work here)

## What it does
Every gun, melee weapon and the RPG runs on one shared, data-driven blaster: stats are attributes on the Tool, one client controller and one server resolver drive every weapon. The server is the authority for hits, damage, headshots, knockback, stun, bleed and explosions.

## Where it lives
- Weapon Tools: `ServerStorage.Weapons.*` (moved out of `StarterPack`; granted by the shop, see [[Weapon Shop and Upgrades]]). Enemy copies live under `ServerStorage.EnemyTemplates.<Type>.<Weapon>`.
- `ReplicatedStorage.Blaster.Constants` (attribute names), `Blaster.Scripts.BlasterController`, `Blaster.Scripts.ViewModelController`, `Blaster.Scripts.WeaponViewmodelMotion` (see [[Viewmodels and Weapon Animation]]).
- `ReplicatedStorage.Blaster.Utility.castRays`, `.drawRayResults`, `.findOwningHumanoid`, `.canDamageHumanoid`; `Blaster.Effects` (`impactEffect`, `laserBeamEffect`, `projectileEffect`); `Blaster.Objects` (`MeleeImpact`, `RPGRocket`); `Blaster.ViewModels.*`; `Blaster.Remotes` (`DamageDirection`, `KillConfirmed`).
- Server: `ServerScriptService.Blaster.Scripts.ShotResolver`, `.DamageDirectionService` ([[Damage Direction]]).
- Repo copies: `CrimeLifeRoblox/FPSSystem/Blaster/ShotResolver.luau`, `FPSSystem/Blaster/BuildNewPistolsShotguns.luau` (re-runnable build for the eight 2026-09-24 guns and the RPG).

## How it works
- **Attributes, not forks.** Per-weapon behaviour is opt-in data: `damage`, `rateOfFire`, `magazineSize`, `range`, spread, `raysPerShot`, `rayRadius`, `reloadTime`, fire mode (semi / auto / burst), `infiniteAmmo`, `knockbackForce`, `knockbackOnKill`, `swingDelay`, `meleeHitEffect`, `stunDuration`, bleed (`BLEED_DURATION_ATTRIBUTE` / `BLEED_DAMAGE_ATTRIBUTE`), `backstabMultiplier`, `Category`, `Price`, `Gamepass`, `ShopViewRotation`, `viewModel`, and the RPG's `explosionRadius` / `explosionEdgeDamage` / `explosionKnockback` / `explosionFlingSpeed` / `projectile`. Every unset attribute leaves the weapon on the original path.
- **Shots.** The client casts, the server re-validates every shot in `ShotResolver`. A hit resolves to its owner with `findOwningHumanoid` (walks up through a carried Tool), so a carried weapon no longer absorbs hits. Headshot ×2 on `Head`; a weapon with `backstabMultiplier` uses that rule instead.
- **Kills and rewards.** Damage goes through `TakeDamage` + `Tagged` / `Eliminated`; cash, XP and quest credit all listen to `Eliminated` (see [[Economy and Cash]], [[Leveling and Renown]], [[Quests and Dialogue]]). `KillConfirmed` tells the killer the victim's name for the kill toast ([[Notifications]]).
- **Knockback.** Per-ray push `knockbackForce / raysPerShot`; with `knockbackOnKill` (all shotguns, `knockbackForce` 38) the full force goes on the killing ray only, through `flingRagdoll` ([[Ragdoll]]). Melee keeps the per-ray push on every swing.
- **Tracers.** A miss is drawn only `MISS_TRACER_LENGTH` = 150 studs (0.75 s); hits draw to the impact point. `LASER_BEAM_VISUAL_SPEED` is 200 studs/s.
- **Burst fire** is client-side (server validates each shot). The shotgun reloads shell by shell and can be cancelled by firing.
- **Muzzle.** Every weapon must carry `MuzzleAttachment` in both its Tool and viewmodel; melee carries an empty one. It sets flash, tracer start, sound origin and shop preview orientation, not aim (in third person not even the shot origin, since 2026-11-18, below).
- **Third-person shots (2026-11-18).** In third person (the toggle-view key) `BlasterController.shoot` casts from the head toward the point the crosshair hits, through the new pure module `ReplicatedStorage.Blaster.Utility.thirdPersonAim(camera, head, range, cast)`. The crosshair ray runs along the camera's look starting level with the head (projected onto the look line, so nothing between the shoulder camera, 5.79 studs behind, and the character counts), through the existing `castRays` (radius `CROSSHAIR_RAY_RADIUS` 0.05). With no hit within range the aim point is `CROSSHAIR_FAR_DISTANCE` 1000 studs along the camera look, so only the direction counts (a melee miss was 25.92 degrees off the camera look before, 0.30 after). A hit level with the head keeps the camera's direction; range 0 or nil casts nothing; `CFrame.lookAt` takes the camera's up vector so a straight-up look stays defined. The tracer still starts at the muzzle and the flash stays on the muzzle's `FlashEmitter`. First person is unchanged and `validateShot`'s origin check is unchanged (`POSITION_BUFFER_CONSTANT` 5). Why: [[Camera and Input Traps]].
- **RPG** (Category `Launcher`, `Gamepass = "RPG"`, no `Price`): its ray only finds the landing point; `ShotResolver.explode` fires after `distance / PROJECTILE_SPEED` (250), 200 damage at centre to 60 at the 16-stud rim, never the shooter. The blast burst numbers live in `Blaster.Constants` since 2026-11-18: `RPG_BLAST_RATE` 60, `RPG_BLAST_EMIT_SECONDS` 0.25, `RPG_BLAST_LIFETIME` 2 (same values as before; read back live: emitter Rate 60 at 0.1 s, Enabled true at 0.15 s and false by 0.40 s, blast removed after 2.02 s). Engine `Explosion` is flash only (BlastPressure 0). The killed are flung, survivors get `RagdollController.stagger` 1.2 s plus a push. `HideWhenEmpty` parts (the loaded rocket) follow `_ammo`. Pass id is `Monetization.Constants` RPG `gamepassId` ([[Gamepasses]]).
- **APS is a machine pistol (developer decision, 2026-11-18).** Category Pistol (was AutoRifle), Auto, 750 rpm kept (the real cyclic rate), magazine 20 (26), damage 18 (14), range 700 (750), spread 2.2 (3.5), reload 1.8 kept, recoil and impulse as the Glock 18, Price 650 (600), `Description` "Full-auto machine pistol, 20 rounds, steadier fire". Against the Glock 18 (1000 rpm, mag 33, Price 850): 225 versus 300 damage per second, 360 versus 594 per magazine. Kill-reward tier keys on fire mode, so the APS stays in the AutoRifle tier for rewards, like the Glock 18. The mesh is still the rifle-sized underwater-rifle mesh (7.02 x 2.26 x 0.58 studs against 1.57 to 2.72 for the other pistols), with the rifle hold clips; the developer decides on a mesh.
- **Roster** (as recorded): starters plus loadout batches 2026-09-11 (M1911, Mateba 2006M, AKM, HCAR, Kriss Vector, Scar L, six more unnamed in the log), 2026-09-15/16 (M14 EBR, AR-18, HK G3, APS, PB, MP443, Glock 17, S&W 29, Itacha Mag-10, Benelli M4, Spas 12), 2026-09-24 (Glock 18, SIG M17, M45A1, USP Compact, Remington 870, Sawed-Off 870, MP-153, SPAS-13, RPG). Melee: Crowbar, Baton, Knife ([[Melee]]). One log counts 34 guns in its sweep (2026-09-24).

- In the city, `ServerScriptService.Blaster.Scripts.Blaster.validateFireInterval` (pure, `(record?, timestamp, rateOfFire, receivedAt)`, returns the new record or nil when refused) is called last by `validateShot`, which stores the record per player and weapon name and passes its own `GetServerTimeNow()`. Since 2026-11-18 a shot must keep pace on **two clocks**, each with `INTERVAL_TOLERANCE` 0.9 (both numbers in `Blaster.Constants`): (1) the claimed timestamp, at least 0.9 x 60 / rateOfFire after the last accepted one, as before; (2) the server receive time: each accepted shot pushes `due` on by 0.9 x interval from max(due, receivedAt), and a shot that arrives more than `ARRIVAL_SLACK` 0.25 s before `due` is refused. Idle time therefore banks at most 0.25 s: an idle burst of 12 back-dated shots at once now passes 3 at 600 rpm and 6 on the MP9 (1200 rpm), 1 + floor(0.25 / (0.9 x interval)), where all 12 passed before (also at 750, 1000 and 1200 rpm; 90 rpm 2, 30 rpm 1). Honest fire with +-30 ms jitter loses nothing at 600, 1200 and 90 rpm (0 refused of 100); an honest 600 rpm stream through a 250 ms stall loses 0 shots, through a 600 ms stall 4 (pinned as the accepted loss). Live: AK47 held 1.25 s after 3 s idle, 11 sent, 11 accepted; APS full auto 12 of 12. A nil or non-number rate-of-fire attribute is accepted. `validateShootArguments` refuses non-canonical hit keys. Tests `ShotRate_Test` (13 cases, pinning the 0.85-of-an-interval refusal, the stall cases and the idle burst; they go red if the arrival clock is removed), `ThirdPersonAim_Test` (8 cases), `BlasterGuard_Test` ([[2026-11-15 FPS Hardening In City]]).

## Low-poly guns (2026-11-28)
Ten more guns from the Creator Store through `BuildNewPistolsShotguns.luau` (rows with `nativeFwd`/`nativeUp`, no icon): Silenced Pistol, Smart Pistol (Burst), Machine Pistol, MAC-10, AR Carbine, Battle Rifle, DMR, M249, Pump Action, Double Barrel. Staged sources in `ServerStorage.WeaponSources.NewGuns`. Side-profile PNGs in `Documents/Roblox/Loadout Shots 2026-11-28/`. [[2026-11-28 New Guns and Casino Heist]]

## Weapons redo (2026-11-30)
All 23 weapons of 2026-11-28/29 (20 guns, 3 melee) rebuilt from one flat low-poly Creator Store set, same names, tabs, prices and rarities: TastyTony's "Low Polygon Gun Pack" 131804714236369 (18 guns, muzzles -X), revolvers 12859517858 and 8522513057, axe 5610047334, bat 133686678022625, machete 419208985. Old sources in `ServerStorage.WeaponSources.Replaced20261129`. PNGs in `Documents/Roblox/Loadout Shots 2026-11-30/`. Still no icons (the crate screen draws them in ViewportFrames). [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]

## Ten more low-poly guns (2026-11-29)
Same pipeline: Compact Pistol, Competition Pistol, Heavy Pistol, Magnum Revolver, Snub Revolver (Pistol tab), MP5, MP5-SD, Classic Rifle, Tactical Carbine (AutoRifle tab), Trench Shotgun. Classic Rifle and Tactical Carbine were staged upside down and rebuilt after the side shots showed it. PNGs in `Documents/Roblox/Loadout Shots 2026-11-29/`. [[2026-11-29 Casino Polish and Ten More Guns]]

## Third person over the shoulder (2026-11-20)
Built on the developer's brief "Add a third person POV for the FPS system (can toggle); reuse OBT's weaponry system". Decision: OBT's shoulder camera ported into CrimeLife's blaster, not OBT's gun engine ([[Admin, Animation and Camera Decisions]]).
- **Modules:** `ReplicatedStorage.Blaster.Scripts.ShoulderCamera` (render step `Camera-1`), `Blaster.Utility.shoulderMath` (pure: `clampSide`, `pitchOf`, `acceptPitch`, `due`, `smooth`), `ViewModelController` (third person is now the shoulder camera; the old fixed-offset camera and its root turn are gone), `BlasterController` (keys), `TouchInputController` (VIEW and SWAP buttons, SWAP only in third person), `Blaster.Constants` (`SHOULDER_*`, `AIM_PITCH_*`, swap and pad keys). Server `ServerScriptService.Blaster.Scripts.AimPitch` writes the character attribute `AimPitch`; client `AimPitchView` eases other players' waist and neck to it. Test: `ShoulderMath_Test` (5).
- **Behaviour:** a gun that comes out starts in third person; **V** switches to first person and the choice is remembered across equips and respawns (module `preferThird`, player attribute `ViewMode`). **Z** or pad R3 swaps the shoulder (the equipped Tool's controller only), DPadUp toggles the view on a pad. A wall clamp pulls the offset in. Aim (RMB) is the shoulder zoom: tighter offset, FOV 50, sensitivity 0.5. Measured: equip offset (1.75, 1.40), zoom 9; wall 1.7 studs right gives offset 1.20; aim gives (1.10, 1.30); crouch plus aim Y 0.30; looking 45 up gives neck 18 degrees and server `AimPitch` 0.79; a gun at a dummy 50 studs ahead, right shoulder 6 rounds 90 damage, left shoulder 6 rounds 80. No gun here has a scope, so "scoped guns go to first-person sights" has nothing to apply to (no bob or shake in the port: `Bobbing Camera` and `CameraRecoiler` own those).
- **Facing:** while the shoulder camera runs it is the only writer of `AutoRotate` and the root yaw (`SmoothShiftLock` returns early); a roll or ledge climb (`MoveAction`) wins the facing, and `exit()` turns `AutoRotate` on only with no `MoveAction`. Strafe 2.5 s: facing within 0.1 degrees of the camera.
- **Panels and states:** a panel, dialogue, seat, PlatformStand or death releases the shoulder view and it returns after; a held aim comes back (module `wantAiming`).
- **Shots** still start at the head (2026-11-18 `thirdPersonAim`); the camera moved, the rule did not. Same tracer and flash from the muzzle.
- **Fixed bug:** every Tool's `BlasterController` heard Z, so two tools swapped twice and cancelled out; only the equipped controller now acts ([[Camera and Input Traps]]). The touch Reload button had no callback (a tap did nothing); it has one now.
- Camera layering and the "Shoulder" source: [[Camera Authority]]. Movement and rolls: [[Character Movement and Animation]]. The admin spectate unequips the tool first so the shoulder lets go ([[Admin Panel]]).

## NPC shots through ShotResolver (2026-11-20)
Details: [[2026-11-20 Readable Gunfights and Level Toughness]].
- `ShotResolver.applyDamage`: when the shooter is an NPC, the hit goes through `Combat.npcDamage` (range falloff x1 to 25 studs, x0.5 at 90 and beyond, then the victim player's level armor). Player shots are unchanged.
- Guards (`Heist.Components.GuardPost`) now fire through `ShotResolver.resolveShot` from their weapon's muzzle with no `claimedTags`, so the server raycast decides, and every client sees the tracer, flash and sound. Their weapon's damage is `GuardDamage` (6), set at spawn; the magazine is topped up before each shot.
- A hit on an NPC shooter flinches it (once a second at most). The fast-semi recoil trap that this batch found is in [[Physics and Character Traps]].

## Hit registration (2026-11-20)
- `validateTag` accepts a claimed hit when the ray passes within 10 studs of the target's pivot measured sideways, the pivot at most 3 studs behind the ray's start (was an angle that refused close hits while moving). [[2026-11-20 Hit Registration]]
- Player accessories and tools are `RayExclude` (`AccessoryFiltering`, template rule): incoming bullets pass through hair, hats and coats.

## Extend it
- New gun: run the donor-skeleton build (`BuildNewPistolsShotguns.luau`): same-class donor, keep its `Body` as a hidden anchor, hang the new mesh off it, never replace the core part. Add a `profiles` entry in `WeaponViewmodelMotion` or first person never starts. Give it `Category` (+ `Price` or `Gamepass`) and the shop picks it up. Upload a `TextureId` icon.
- New behaviour: add an opt-in attribute to `Blaster.Constants` and read it in the shared code; never branch per weapon.

## Watch out
- A missing `MuzzleAttachment` aborts the weapon's setup before equip/fire/reload connect; the Tool then behaves as a plain held object.
- A missing `profiles` entry asserts in `WeaponViewmodelMotion.new` and kills `BlasterController.new` (no first person).
- Copying a weapon does not redirect welds that point outside the copied subtree: rebuild viewmodel joints against the viewmodel's own `Body`.
- Reference rigs disagree where the left hand hangs (body vs magazine); assume nothing.
- `raysPerShot` is only listed explicitly on shotguns; a clone can inherit nothing.
- The Glock 17, Benelli M4 and Spas 12 Tool `MuzzleAttachment` sits at the barrel end (measured to 0.000 of the barrel-end point, 2026-11-17) and carries a `FlashEmitter`. Since 2026-11-18 the other 12 guns (APS, AR-18, Glock 18, HK G3, Itacha Mag-10, M14 EBR, M45A1, MP443, PB, S&W 29, SIG M17, USP Compact) have a barrel-end muzzle (Orientation 0, -90, 0) and a same-class `FlashEmitter` (Glock 17's or the Mateba 2006M's; all 26 existing emitters are identical: texture 14364353606, Rate 2, life 0.125, size to 1.25). The barrel end came from a raycast front-face map; the method matched the 2026-11-17 capture points (Benelli 0.49 versus 0.48, Spas 12 0.29 versus 0.28, Glock 17 0.43 versus 0.47); MP443's height is estimated from the Glock 17 (+-0.05). The flashes were not seen by eye. The 5 long guns (APS, AR-18, HK G3, M14 EBR, Itacha Mag-10) could only be moved once the third-person origin no longer came from the muzzle.
- The RPG's blast is no longer an engine `Explosion` (its bang cannot be silenced): `ShotResolver.explode` clones `ReplicatedStorage.Blaster.Objects.RPGBlast`, a particle burst. Damage, `Tagged` / `Damaged` / `Eliminated` are unchanged. The burst is smaller than the old fireball and was not judged by eye.
- Mossberg 590 and Spas 12 have no `Pump` part or `PumpJoint`: their fore-ends are fused into long meshes, so they cannot rack. The fix is a mesh split in Blender plus an upload (the developer); `WeaponViewmodelMotion` already moves any `Pump` joint.
- Every Tool has a `Description` (38 of 38, longest 53 characters); `WeaponShopService.CATALOG_ATTRIBUTES` carries it to the shop's detail card.
- A shotgun's ammo readout counts shells up through the shell-by-shell reload (`GuiController.updateAmmoText`); magazine weapons keep the dashes while reloading.
- Dry-fire cue: a press that the client's own fire-rate cooldown holds back plays `GuiController.DryFire` for Semi fire only (`startShooting`; never for Auto, Burst or melee), once per press. Burst re-press fixed 2026-11-18: M16A1 re-pressed 0.08 s into a burst gave 0 cues, the Glock 17 Semi control 1. The server never answers a refused shot, so the cue cannot play for one.
- **No ammo resync after a refused shot.** The server writes the Tool's replicated `_ammo` only when a shot is accepted or a reload finishes, and no remote answers a refusal, so a refused shot leaves the client one round lower (it reloads one round early; the client never shows more rounds than the server has; the next equip resyncs). Nothing was built for it. This is why `ARRIVAL_SLACK` is 0.25 s: a hitch of about 250 ms on a phone must cost no round.
- Studio cannot load the Tools' hold clips (6170771161 and 6170792878), so a hold pose measured in Studio is the default tool hold ([[Sound and Asset Traps]]); a published place may hold guns differently, not measured.
- Parked: no spec pins `validateShot`'s wiring of the receive clock, the controller's press stamp or its `thirdPersonAim` call (Play read-backs only). A target the shoulder camera sees but the head does not is hit on the wall in front of the head, by design, not measured. The revolvers' left-hand drift is not real (Mateba 2006M, S&W 29, Glock 17, Deagle, M1911 all 0.000 after a shot from a settled equip; a shot during the draw blend reads 0.56 to 0.68, the same for every weapon).
- Seen in passing: 1,645 `SetPrimaryPartCFrame` warnings per heist suite run, source not traced (Task 3 report).
- The repo copy `FPSSystem/Blaster/ShotResolver.luau` was last committed with per-weapon Spraypaint and has no `explode()`; Studio holds the newer code.
- Never reuse the old prop-impulse formula on characters (range-scaled; once flung a corpse at 584 studs/s).
- The `StarterCharacterScripts.Lean` line 25 error (direct `HumanoidRootPart` index) shows up in weapon testing; unfixed as of 2026-09-24.
- Third person (2026-11-20), open Minors from the review: the `AimPitch` server rate limit lets a 0 through at any rate, and the server cannot know the shoulder camera is on (cosmetic only); `ShoulderCamera.enter` calls `lockBuiltIn` unprotected, so a throw would leave the state set; crouching in third person snaps the camera instead of easing; the `ViewMode` attribute is not cleared on unequip; a per-frame cost the review wants trimmed (one raycast and a filter re-assign each frame). No pure test covers the remembered-mode logic. [[Open Items]]

## Aim lean and back holster fit (2026-12-01)
`ShoulderCamera.tilt(waist, neck, pitch, hips, roll)`: aiming leans the head `AIM_ROLL` 12 degrees toward the right shoulder by the aim blend; the AimPitch remote carries the aim state (boolean, rate limited) into character attribute `Aiming`, which `AimPitchView` eases on other players. `BackHolster.restPose` sizes the back pose from visible parts only (an invisible Handle had held the weapon off the back). [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## Ammo bullet, crosshair after panels (2026-12-01 night)
The ammo card's bullet is a child of the card (48 px, left), hidden for melee. `UI.Panels` returns every HUD piece it sent away, across duplicate ReticleGui/BlasterGui (one per weapon), so a weapon got while a panel was open keeps its crosshair and card. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## History
- 2026-12-17 (night): draw and put-away clips per gun type, blade and blunt; the four reach ids restored. [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]]
- 2026-12-02 (night): category clips for AutoRifle, Pistol, Shotgun, Launcher and the new sprint (`Blaster.CategoryClips`, `CharacterAnimationController`, `BackHolsterClient`; see the section above). [[2026-12-02 Weapon Clips Per Category and Sprint Remake]]
- 2026-12-01 (night): ammo bullet, crosshair after panels. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]
- 2026-12-01 (evening): aim lean and back holster fit. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]
- 2026-12-01: slot 1 on the back (`Weapons.Scripts.BackHolster`, `BackHolsterClient`), hip draw for the rest, OBT's equip sounds by kind, OBT's aim glide in `CameraAuthority`; the ammo card bottom left with a slide (touch: pill by fire); the viewmodel no longer plays the tool's equip sound. [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]
- 2026-11-20 night: `castRays` skips ghost parts (invisible, non-collidable, nobody's body: zone boxes, prompt anchors) and casts again (the vault door bug); the kill push is OBT's (`killPushFor(weapon, blow, maxHealth)`: 20 + 60 x clamp(blow / MaxHealth x 2), the blow = health at this shot's first hit, the body the full push). [[2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces]]
- 2026-11-20: every killing shot flings the body from the part it hit, by weapon (`killPushFor`, a `killPush` attribute overrides); before only shotguns (`knockbackOnKill`) flung. Also: an AI shot hurts an NPC of the other faction (`canDamageHumanoid`, guards excluded). [[2026-11-20 Smooth Enemies Patrols and Dropped Duffels]]
- 2026-11-20: `ShotRequest` gains `damageMultiplier` and `heavy` (melee combos); `applyDamage` asks `MeleeMoves.defend` for melee hits on players; `BlasterController.lastShotTime`. [[2026-11-20 Melee Combos and Block]]
- 2026-11-20: hit marker white on a body hit, red on a headshot, a red X on a kill (`GuiController`); `ShotResolver.applyDamage` calls `HitReaction` per NPC hit. [[2026-11-20 Combat Feel]]
- 2026-11-20: NPC hits get range falloff and level armor in `applyDamage`; guards fire real shots through `resolveShot`. [[2026-11-20 Readable Gunfights and Level Toughness]]
- 2026-11-20: third person is OBT's shoulder camera in the blaster (V toggles, Z swaps, shoulder zoom aim, remembered across equips and respawns, VIEW and SWAP touch buttons), other players' upper body follows the aim pitch; review fixes for aim lost across exit and enter, a reliable `AimPitch` remote, streaming-safe `AimPitchView` and a single `AutoRotate` writer. Not seen: NPC dialogue mid-shoulder, a phone. [[2026-11-20 Admin Animations Third Person]]
- 2026-11-18: two-clock rate of fire (`ARRIVAL_SLACK` 0.25 and `INTERVAL_TOLERANCE` 0.9 in `Blaster.Constants`; idle burst 12 to 3 at 600 rpm); melee stamps at the press; third-person shots start at the head and aim at the crosshair (`Blaster.Utility.thirdPersonAim`, `CROSSHAIR_FAR_DISTANCE` 1000); 12 barrel-end muzzles with `FlashEmitter`; RPG blast numbers in `Blaster.Constants`; the APS becomes a machine pistol; Burst never plays the dry-fire cue. City suite 288 / 288. [[2026-11-18 Open Items Pass]]
- 2026-11-17: descriptions on all 38 Tools, shotgun reload readout, dry-fire cue, RPG blast as a particle burst, three muzzles moved to the barrel end. [[2026-11-17 Known Issues Pass]]
- 2026-09-25: the RPG reload carries the rocket in the hand. [[FPS-RPG-Reload-Hand-Carries-Rocket]]
- 2026-09-24: RPG preview upright (`ShopViewRotation` 180,0,0), stand-in pass id 10904398, own sounds and icon. [[FPS-RPG-Preview-Flip-Real-Pass-Sounds-Icons]]
- 2026-09-24: RPG gamepass launcher with explosive rounds. [[FPS-RPG-Gamepass-Launcher]]
- 2026-09-24: pistol magazines and pump fore-ends move. [[FPS-New-Guns-Magazines-And-Pump-Forends]]
- 2026-09-24: eight new pistols and shotguns. [[FPS-Eight-New-Pistols-And-Shotguns]]
- 2026-09-24: Knife backstab replaces its headshot; `KillConfirmed` remote. [[FPS-Kill-Toast-Title-Buy-To-Equip-Knife-Backstab]]
- 2026-09-22: miss tracers cut to 150 studs. [[FPS-Miss-Tracers-And-Spawn-Cap]]
- 2026-09-21: `findOwningHumanoid`: carried weapons stop absorbing hits. [[FPS-Carried-Weapons-Absorbed-Hits]]
- 2026-09-19/20: `knockbackOnKill`, `flingRagdoll`, shotgun knockback 38. [[FPS-Shotgun-Kill-Knockback]]
- 2026-09-16: eleven new weapons, donor-skeleton swap; AK47 preview upright. [[FPS-AK47-Display-Fix-11-New-Guns-Integration]]
- 2026-09-15: ten new guns lacked `MuzzleAttachment`. [[FPS-New-Guns-Missing-MuzzleAttachment-Fix]] / [[FPS-Loadout-Expansion-10-New-Guns]]
- 2026-09-11: world pickups and Custom Inventory. [[FPS-Weapon-Pickups-And-Inventory-Integration]]
- 2026-09-11: equip sound explicit, `swingDelay`. [[FPS-Equip-Sound-Fix-And-Crowbar-Hit-Sync]]
- 2026-09-11: shotgun shell-by-shell reload, swing variants. [[FPS-Melee-Combo-And-Shotgun-Reload-Refactor]]
- 2026-09-11: sniper removed with its per-weapon zoom. [[FPS-Remove-Sniper]] / [[FPS-Loadout-Bugfixes-Sounds-VFX]]
- 2026-09-11: burst fire, renames, six weapons. [[FPS-Loadout-Rename-Burst-Expansion]]
- 2026-09-11: three models rotated 180°. [[FPS-Loadout-Orientation-Fix]]
- 2026-09-11: six weapons as pure content. [[FPS-Loadout-Expansion]]
- 2026-09-11: `infiniteAmmo`, `knockbackForce`, Crowbar / Mossberg / sniper. [[FPS-Loadout-Melee-Shotgun-Sniper]]

## Ammo card and gun swaps (2026-12-01 late night)
Bullet centred (0.5 Y); the weapon picture in `ArtClip`, 6 px inside the rim (`GuiController` finds `WeaponArt` recursively). A gun to gun swap keeps the camera: see [[Viewmodels and Weapon Animation]]. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

## Injuries on every ray (2026-12-17)
`ShotResolver.applyDamage` calls `Injuries.hit` for every ray on an NPC (after the damage), `explode` calls `Injuries.blast`; `flingRagdoll` pushes a player through `RagdollController.push`. [[Injuries and Gore]] [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## Combat audio (2026-12-17, later)
Shots, impacts, flybys and reloads play through `Combat.CombatAudio` ([[Audio]]):
- `ShotReplication`: others' shots by distance and room, and flybys.
- `ViewModelController`: your shots and mechanics.
- `impactEffect`: surfaces, players' bodies, a melee weapon's own Hit.
- Others' reloads from the Tool's `_reloading`.
- New Tool attribute `Suppressed` (MP5-SD, Silenced Pistol): never booms far.
- The kill ding gets a low thump (`GuiController`); every hit mark is in the Interface group. [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

See [[Batch Log]].

## Combat feel (2026-12-02 evening)
- **Spread by stance:** `Blaster.Utility.stanceSpread` (pure) multiplies `spread`: aim 0.6, crouch 0.72, moving up to 1.5 at 20 studs/s, sprint 1.8, air 2.2, floor 0.35 (`SPREAD_*`). `BlasterController` fires with it; `ShotResolver` rebuilds a player's rays with the same multiplier from the server's view (attribute `Aiming`, `Stealth.isCrouched`, speed, air, `IsSprinting`). Melee and NPC shots unchanged. First-person aim reports to `AimPitch` too. Test `StanceSpread_Test` (4).
- **Crosshair bloom:** `GuiController:setBloom` grows the reticle box by the multiplier, eased (`RETICLE_BLOOM_SPEED`).
- **Tracers:** a `TRACER_LENGTH` 10 stud streak at `LASER_BEAM_VISUAL_SPEED` 900 (was 200); LaserBeam beams 0.1 and 0.3 wide (were 1 and 3).
- **Impacts:** `EnvironmentImpact.DustEmitter`; bullet holes (`BULLET_HOLE_*`, picture 126796234963380, 40 at most, 8 s, anchored visible non-character parts, never melee; `impactEffect` takes the hit part, passed by `drawRayResults`); character sparks in a 28 degree cone.
- **Audio:** every gunshot pitched within `SHOT_PITCH_JITTER` +-6 % (`playRandomSoundFromSource` / `playSoundFromSource(pitch)`); a headshot adds `GuiController.Headshot` (Creator Store 118799613600209).
- **Aiming:** local attribute `AimSlow` while zoomed (Animate2 caps the walk, [[Movement and Stamina]]); the shoulder view's FOV 72 and see-through head accessories ([[Camera Authority]]).
[[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

## Category clips (2026-12-02 night)
Third-person clips per gun category, made with the animate-roblox-characters skill (Route C) on Offender clones ([[2026-12-02 Weapon Clips Per Category and Sprint Remake]]). `ReplicatedStorage.Blaster.CategoryClips` holds one row per Tool attribute `Category`: AutoRifle, Pistol, Shotgun, Launcher (Melee keeps its own clips). `CharacterAnimationController` uses the row for **player** characters only (NPCs through `EnemyAI` / `GuardPost` keep `Tool.Animations`): Idle = Hold (Action), Aim (Action2, while the local attribute `AimSlow` is on, 0.15 s fade; a `RaiseToShoot` row also while shooting and 1 s after, the first shot from the low Hold fading up 0.08 s), SprintArmed (Action2, at Movement's `SprintLegs` weight, speed and time, resynced past 0.04 s), Shoot = Fire, or FirePump for the guns in the row's `Pump` list, and Reload (Action3; Reload scaled to `reloadTime`, per shell for shotguns). The clips carry the waist, neck and arms only (weight-0 root and LowerTorso containers, no legs). The aim's head lean stays `ShoulderCamera.AIM_ROLL` (the clips carry none). `BackHolsterClient` draws a category gun with its EquipBack / EquipHip at 1x to the end (they finish in Hold), the back slide on `BackGrab` / `BackDrawn`, the hip draw with the Tool hidden (local `Transparency`) until `HipGrab`; the category clips are preloaded at spawn.
- **AutoRifle / Shotgun / Launcher:** bladed (chest turned 50 deg), high-ready Hold, the left hand at its furthest clean reach (rifle: the magazine well; shotgun: just ahead of the trigger guard, pump stroke 0.3; RPG: under the tube). Reloads: rifle magazine swap (no handle rack), shotgun one shell per call, RPG mimed (rocket pushed along the tube; it loads 6 studs ahead).
- **Pistol:** Hold a low one-handed carry, Aim a two-handed raise (developer: "hands down ... only when you aim (hands up)"); `RaiseToShoot`. Reload racks the slide from its left flank. Since 2026-12-05 late the Hold (92236529238673) keys the torso, head and right arm only (`make_ks.py` mask `upper_r`): the left arm swings with the walk (developer: "the left hand stays stagnant while you walk with a pistol"). [[70 Batches/2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk|2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk]]
Play check (local file): all 30 clips load; draws, holds, Aim, Fire / FirePump (Remington pumps, Benelli does not), reloads (shells chain), raise to shoot, armed sprint in step with the legs.

## Draw and put-away clips (2026-12-17 night)
The developer: "the weapons just slide in and out". The cause: the 2026-12-09 sound overhaul put sound ids into `BackHolsterClient`'s four reach clips (Player_DrawBack 118493053629758, Player_Holster 91951139932565, Player_DrawHip 97325774339378, Player_HolsterHip 79490172117922); restored. Then 16 new upper-body clips (Action4, group 4998611, `Blender/_skill/CrimeLife/Weapons/equip_clips.py` + `make_ks.py`, review GIFs in `Blender/_skill/CrimeLife/Weapons/gif/`):

| Clip | Id | Clip | Id |
|---|---|---|---|
| AR HolsterBack | 103368242752831 | AR HolsterHip | 132816652298748 |
| PI HolsterBack | 79115763690763 | PI HolsterHip | 129800563192120 |
| SG HolsterBack | 132304054433092 | SG HolsterHip | 98010892035343 |
| RL HolsterBack | 96022314243090 | RL HolsterHip | 84981611616983 |
| MeleeBlade EquipBack | 78324489940201 | MeleeBlade EquipHip | 127406396796630 |
| MeleeBlade HolsterBack | 137445482797073 | MeleeBlade HolsterHip | 128627711175728 |
| MeleeBlunt EquipBack | 114607624448118 | MeleeBlunt EquipHip | 83629204822035 |
| MeleeBlunt HolsterBack | 79551902895195 | MeleeBlunt HolsterHip | 131840751490839 |

- `Blaster.CategoryClips` rows carry `HolsterBack` / `HolsterHip` and `BackStow` / `HipStow` (seconds until the weapon leaves the hand: AR, SG, RL 0.6 / 0.433; Pistol 0.433 / 0.333).
- `BackHolsterClient` has a local `MELEE` table (Blade, Blunt: Equip/Holster ids, BackGrab 0.2, BackDrawn 0.367, HipGrab 0.167, BackStow, HipStow, Fade 0.25); `clipsOf(tool)` = the category row, else the melee row by kind. The stowed copy rides the hand until `BackStow - 0.15`, then settles on the back (or the pocket at `HipStow`); without a row the old timer.
- The melee put-aways are their draws played backwards. Players have no fists tool, so no fist clips were made for them.
- First person: [[Viewmodels and Weapon Animation]] (the arm lowers before the camera leaves).

## Shot event, streaming guard, holster timing (2026-12-03)
`ShotResolver` fires the BindableEvent `ServerScriptService.Blaster.Events.Shot(shooter, origin)` for every resolved gunshot (never a melee swing); civilians scatter from it ([[Civilians]]). `ShotReplication` checks for the Handle and Sounds: a far shooter's Tool can stream in before its Handle. `BackHolsterClient` clones the back and pocket copies at `ChildRemoved`: a step later the server's out-of-step part update had moved the bat's Body 5 studs off its Handle and the copy floated (developer: "the bat would be in teh air"). [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## Shapecast length (2026-12-03, round 3)
`castRays.MAX_SHAPECAST_DISTANCE` 1023 (was 1024): a 1024-stud shapecast built from floats came out 1024.000122 and threw. [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## Shot carries the impacts (2026-12-03, round 4)
`ShotResolver` fires `Shot(shooter, origin, impacts)` with the first 8 ray end positions; civilians jump back from a landing within 8 studs. [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]

## The RPG blast is an anime marker (2026-12-08)
`Blaster.Objects.RPGBlast` lost its Store 8x8 flipbook emitter: it is tagged `AnimeFX` (FX `Blast`, FXSize 16) and `ShotResolver.explode` stamps `FXAt`, so every client plays the Blender Blast recipe (`Combat.AnimeFX`). `RPG_BLAST_RATE` and `RPG_BLAST_EMIT_SECONDS` are gone. Shows nothing until the sheets are uploaded ([[Open Items]]). [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## Sounds (2026-12-09 evening)
Every weapon has its own sounds since the overhaul: 3 synthesized shots per gun (9 class recipes, a seeded voice per gun), earshot mechanics per family (pistol, rifle, shotgun), melee swings and body hits with the weapon's material, the RPG's launch and blast. One volume per role. `Art/Audio/weapons.py`; every Tool copy re-pointed in Studio (124 Tools). [[70 Batches/2026-12-09 Sound Overhaul earshot Voices|2026-12-09 Sound Overhaul earshot Voices]] · [[Audio]]

## Recoil by class and hit feedback (2026-12-17, latest)
[[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]].
- **Recoil:** `BlasterController:recoil()` calls `CameraFX.recoil(blaster, aiming)`; melee is excluded. The class comes from the gun's attributes:
  - Shotgun category or several rays: shotgun. Launcher: launcher.
  - Pistol: an auto is a machine pistol; damage 33+ or pitch 17+ is a magnum.
  - Semi: marksman. Magazine 80+: LMG. Pitch 13+: battle. Damage 13 or less and 800+ rpm: SMG. Otherwise: rifle.
  - A new gun needs no new data.
- **The aim:** keeps 0.2 to 0.32 of the old climb (recoil / 10) on round 1, +0.025 a round. Each gun has its own seeded pattern. Aimed ×0.75, `Suppressed` ×0.65 with no FOV punch.
- **Hit feedback:**
  - `resolveHit`, on a tag: a gun plays "hitConfirm"; a melee blow plays "meleeHit" / "meleeHeavyHit" with a hit-stop on you, the viewmodel and the bodies hit.
  - `GuiController`: "headshot" and "kill" with their marks.
  - `ShotReplication`: a whiz flinches you at its closest point.
  - `impactEffect`: another's round within 8 studs flinches you.
- **Removed:** `Blaster.Scripts.CameraRecoiler` and the three RECOIL_* constants.

## Impact cap in big fights (2026-12-17, evening)
[[70 Batches/2026-12-17 Fight Lag Camera Gaps Impact Cap|2026-12-17 Fight Lag Camera Gaps Impact Cap]]. `impactEffect`: someone else's gun impact past `GUN_MAX_DISTANCE` 250 studs, or with `GUN_MAX_CONCURRENT` 12 alive, builds no rig and leaves no hole. Its sound (CombatAudio) and the near flinch still play. Your own rounds always show; melee keeps its own cap. Measured: 30.4 to 10.2 rigs a second with about 30 attackers.

## 2026-12-18: shots pass your own side
`Blaster.Utility.castRays` adds the shooter's own side to the exclude list (`addOwnSide`: crew models tagged `CrewSide` with the shooter's `CrewOwner`, and a crew member's owner). One rule for the client tracer and crosshair, `ShotResolver` and `EnemyAI` line of sight. [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## Guns in cars; the phone's ammo count (2026-12-22)
- `BlasterController:activate` in a car first calls `DriveBy.raise()` (lean out), then fires; a tap let go meanwhile still fires one round. `validateShot` asks `DriveByServer.mayShoot`. A new small SMG gets the Tool attribute `OneHanded`.
- Each gun has its own `BlasterTouchGui`: find it through `touchInputController.gui`, never by name (the first one found is usually a hidden one).
- Blasts call `Vehicles.WorldBlast.surroundings(at, radius, by, opts)`; fires call `fire(...)`. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

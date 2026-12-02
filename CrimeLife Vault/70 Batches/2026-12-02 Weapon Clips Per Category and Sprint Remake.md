---
type: batch
tags: [batch, animation, weapons, movement, route-c]
updated: 2026-12-02
sources: ["The developer's request and eight picker rounds, 2026-12-02 evening to night: [[2026-12-02 Sprint and Weapon Animations Remake]]", "Blender/_skill/CrimeLife/Weapons (wa.py, wclip.py, ar_clips.py, cat_clips.py, make_ks.py, compose_views.py, build_rigs.luau)"]
---

# 2026-12-02 Weapon Clips Per Category and Sprint Remake

**The sprint and every gun category's third-person clips are remade with the animate-roblox-characters skill (Route C) by the animation quality audit, uploaded to group 4998611 and wired for players. AutoRifle was tried in Play first ("Good, do the rest"), then Pistol, Shotgun and Launcher were reviewed as GIFs ("Approved, wire them in"). Saved to the local file; nothing published.**

## Asked for
"Actually I want to remake the sprint animation, alongside with all teh weaponary animations (equip, hold, draw out (aim) fire, reload) for each gun category. Please do consider the rules that was mentioned to make the "finish off" animations (the roblox aniamtion quality audit)". Picks (prompt note, eight rounds): Route C, third person only, unarmed sprint plus an armed sprint per category, back and hip draws per category (slot 1 off the back), AutoRifle first, upload after approval, save the local file; "Keep sizes, shoulder anyway"; "Allow 0.15 brush"; Hold "High ready"; "Show me in Studio first"; "Swap only is fine"; pistol two-handed, shotgun pump at reach, RPG's left hand on the tube at reach; mid-build: "For the pistol, I suggest when you are not shooting, hands down (while holding gun) and only when you aim (hands up)".

## What changed
**Clips (30, group 4998611, `Blender/_enemies/ids.json`).** Built on five Offender clones exported from Studio (`build_rigs.luau`: unarmed, AK47, Glock 17, Remington 870, RPG on the game's RightGrip), baked in Blender (`Weapons_work.blend`), packaged by `make_ks.py` (upper-body clips: the waist, neck and arms with weight-0 root and LowerTorso containers, no legs; the unarmed sprint full body; its legs layer root and legs only).

| Category | Clips | Notes |
|---|---|---|
| Unarmed | Sprint (21 f loop), SprintLegs | Planted foot 0.6 stud/frame straight back (18 studs/s); the passing leg 6 deg out (the shin was crossed) |
| AutoRifle | Hold, Aim, Fire, Reload (54 f magazine swap), EquipBack (25 f), EquipHip (19 f), SprintArmed | Bladed stance, chest 50 deg (the waist's limit); Hold high ready (muzzle -10); no handle rack |
| Pistol | Hold (low, one hand), Aim (two hands), Fire, Reload (48 f), EquipBack (20 f), EquipHip (16 f), SprintArmed | Aim: left hand cups at (0.6, 0, 0.1), chest 15 deg; reload racks the slide from its left flank |
| Shotgun | Hold, Aim, Fire, FirePump (17 f), Reload (one shell, 15 f), EquipBack, EquipHip, SprintArmed | Left hand at reach just ahead of the trigger guard, pump stroke 0.3 back |
| Launcher | Hold, Aim, Fire (14 f), Reload (58 f, mimed), EquipBack, EquipHip, SprintArmed | Left hand under the tube at reach; the reload pushes a rocket along the tube |

**Game (Studio, local file; mirrors in `CityScripts/`, Adler-32 matched after each push).**
- New `ReplicatedStorage.Blaster.CategoryClips`: one row per Tool `Category` (AutoRifle, Pistol, Shotgun, Launcher): clip ids, draw timings (`BackGrab`, `BackDrawn`, `HipGrab`), `RaiseToShoot` (pistol), `FirePump` + `Pump` (Remington 870, Pump Action, Mossberg 590, Sawed-Off 870, Trench Shotgun, Spas 12).
- `Blaster.Scripts.CharacterAnimationController`: for player characters with a row (NPCs keep `Tool.Animations`): Idle = Hold (Action), Aim (Action2, while `AimSlow`, or for `RaiseToShoot` while shooting and 1 s after; the first shot from the low Hold fades up 0.08 s), SprintArmed (Action2 at Movement's `SprintLegs` weight, speed and time), Shoot = Fire or FirePump and Reload (Action3).
- `StarterPlayerScripts.BackHolsterClient`: a category gun draws with its EquipBack / EquipHip at 1x to the end, the back slide timed to the row, the hip-drawn Tool hidden on every screen until `HipGrab` (local `Transparency`), the category clips preloaded at spawn.
- `PlayerMovement.Animations.Sprint` / `SprintLegs` = the new sprint (old ids in attribute `PreviousAnimationId`); `Config.BaseSpeed.Sprint` 38 -> 16.4.

**Tooling (`Blender/_skill/CrimeLife/Weapons`).** IK solved only at the keys, in-betweens on the Catmull-Rom arc of the key rotations (`wclip.frame_fk`), the left hand re-solved onto the gun only between two gun contacts with the arc's elbow; `wa.audit` = qc mesh audit + the 0.15 brush + gun against head, left upper arm, hips and legs + one-frame kinks; `wa.soft` reach; `wclip.search` (grid probes), `wclip.chest_relative`, `lkeep`, `rest` and `free` keys; `compose_views.py` (three-view GIF frames). Details in [[Animation Skill and Blender MCP]].

## Decisions
- Two-handed long guns brush up to 0.15 studs, forearm to chest and forearm to hand (developer). Everything else keeps 0.06. [[Weapon and Combat Decisions]]
- The bladed stance (chest turned 50 deg) for rifle, shotgun and RPG holds: the only way both 1-stud hands reach a gun this size; Hold is high ready (the low-ready carry sank the forearm 0.3 to 0.44).
- The pistol is held low in one hand and raised in two to aim and while shooting (developer).
- Reloads mime what the hands cannot reach: no AK handle rack, the pistol slide racked from its side, the RPG's rocket pushed along the tube.
- The aim's head lean stays the game's (`ShoulderCamera.AIM_ROLL`); no clip carries one.
- The new clips are for players only for now; enemies and guards keep the Laser Tag kits.

## Asset sources
No new world or store assets: the guns and the Offender rig are the game's own (Studio export), the clips are made in Blender.

## Statement check
- "remake the sprint animation": the unarmed sprint and an armed sprint per category, in game. Met.
- "all teh weaponary animations (equip, hold, draw out (aim) fire, reload) for each gun category": equip (back and hip), hold, aim, fire, reload for AutoRifle, Pistol, Shotgun, Launcher; melee kept its clips (guns only). Met.
- "consider the rules ... (the roblox aniamtion quality audit)": every frame audited (joint limits, self-penetration, gun clearance, kinks, the skill's FINAL audit); the residuals below are the measured exceptions. Met with the listed exceptions.
- "For the pistol ... hands down ... only when you aim (hands up)": low Hold, raised Aim, raised while shooting (measured). Met.

## Verified
- Skill FINAL audit: all 30 clips pass (loop seams 0.0 deg, feet drift 0 on the upper-body clips). qc mesh audit: clean except the residuals in Left open.
- Play (local file): all 30 load; AutoRifle hip and back draws (slide 0.2 to 0.57 s, hip hide), Hold under the draw, Aim fade 0.15 s, a burst through Fire, Reload at 1.18x, armed sprint in step with the legs at 2.2x; pistol: draw, low Hold, two shots raise Aim within 0.2 s and lower it ~1 s after; Remington plays FirePump, Benelli plays Fire, two shells loaded with the shell clip chaining; RPG fire then its reload.
- Tests: city 427 / 427 (temporary Script), heist 784 passed, 0 failed.

## Not verified
- By eye in a live session on the developer's avatar (proportions differ from the Offender rig the clips were built on), on a phone, with a gamepad, and as seen by a second player.
- Every gun in each category (tested: AK47, Glock 17, Remington 870, Benelli M4, RPG).

## Left open
- Residuals (measured): the pistol reload brushes 0.16 on one frame and touches the strict 0.06 on another; the launcher reload touches 0.06 on one frame; the back draw (rifle, shotgun, launcher) creases an elbow 0.09 on two frames.
- At the 38 studs/s sprint the clip plays at Movement's 2.2x cap (feet slip 1 to 2 %).
- The put-away clips are still OBT's; enemies and guards still use the Laser Tag kits.

## Links
[[2026-12-02 Sprint and Weapon Animations Remake]] (prompt) · [[Weapons and Blaster]] · [[Character Movement and Animation]] · [[Animation Skill and Blender MCP]] · [[Weapon and Combat Decisions]]

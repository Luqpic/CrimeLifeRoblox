---
type: decision
tags: [decision, weapons, combat, melee]
updated: 2026-11-30
sources: ["CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Remove-Sniper.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Loadout-Melee-Shotgun-Sniper.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Loadout-Expansion-10-New-Guns.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Shotgun-Kill-Knockback.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Knife-Bleed-Melee.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Eight-New-Pistols-And-Shotguns.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Kill-Toast-Title-Buy-To-Equip-Knife-Backstab.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-RPG-Gamepass-Launcher.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Viewmodel-KeyframeSequence-Export.md", "CLAUDE.md (How to work in this project, rule 7)"]
---

# Weapon and Combat Decisions

Calls about guns, melee and how hits land. The code is in [[Weapons and Blaster]], [[Melee]] and [[Viewmodels and Weapon Animation]]. Only calls a log attributes to the developer say "developer"; the rest are what the log recorded, without guessing who chose.

## Standing rules
- **2026-11-20 night: the kill push is OBT's, picker "OBT's numbers".** 20 to 80 studs/s by the size of the killing blow (the health the shot took), the hit part first; replaces the by-weapon table of the late night. Ghost parts (invisible, non-collidable) stop no shot. [[2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces]]
- **2026-11-20 late night: every killing shot knocks the body back from the part it hit, "By weapon".** Pistols and rifles a few studs, shotguns and semi-auto rifles (the nearest this game has to snipers) launched like OBT; a weapon's `killPush` attribute overrides (extend by attribute). [[2026-11-20 Smooth Enemies Patrols and Dropped Duffels]]

- **Extend weapons by attribute, not by fork.** Weapon behaviour is data on the Tool (`infiniteAmmo`, `knockbackForce`, ADS zoom, burst mode, ray count); the shared blaster code reads an opt-in attribute and is never branched per weapon. (`CLAUDE.md`, rule 7)
- **Viewmodels add a mesh to the core part, never replace it** (donor-skeleton swap; the build script copies raw meshes). See [[Viewmodels and Weapon Animation]].

## Newest first
- **2026-11-30: one flat low-poly store set for the 23 redone weapons** (picker "Replace all, stylised"). No free set in the Silenced Pistol's chunky painted style covers rifles and shotguns, and the cube3D "stylised" results do not generate here, so Claude chose TastyTony's "Low Polygon Gun Pack" for all 18 of its guns plus close matches for the two revolvers and three melee, over a mix of styles. Names, tabs, prices and rarities unchanged. [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]
- **2026-11-29: ten more guns, same pipeline, no questions.** Claude's picks: five handguns (Compact Pistol 350 Common, Snub Revolver 525 Rare, Heavy Pistol 575 Rare, Competition Pistol 800 Epic, Magnum Revolver 875 Epic), two SMGs (MP5 400 Common, MP5-SD 525 Rare), two rifles (Classic Rifle 600 Rare, Tactical Carbine 825 Epic) and the Trench Shotgun (675 Rare), inside the gacha bands; no Legendary this time. PNGs only, no icons. [[2026-11-29 Casino Polish and Ten More Guns]]
- **2026-11-28: ten low-poly guns and three melee from the Creator Store**, picker "10", "Fill existing tabs" + "Melee too", shots "PNG only" (no in-game icons; the developer makes the loadout art). Names, stats, prices and rarities are Claude's inside the existing bands; the Smart Pistol is burst, the DMR semi, the M249 the one Legendary (100 rounds, 4.5 s reload); the Machete bleeds 3 s (the Baton stays the only stun). [[2026-11-28 New Guns and Casino Heist]]

- **2026-11-20: enemy gunfights are made readable instead of reworking the shooting.** The developer: "players are increbly weak to the enemies that uses gun ... Provide a creative solution ... You decide." Picker answers: a new player should "win 1v2 comfortably"; "Health + armor by level"; "Yes, save after each task". Claude's rulings: tokens, at most 2 shooters a player; a wind-up (0.6 s semi, 0.8 s auto) with a plain red aim line; a focus ramp (x2.5 to x1 over 2 s, widest while the target rolls); bursts of 3 to 5 with a 0.8 to 1.2 s pause and semi at most one shot per 0.45 s; NPC range falloff x1 to 25 studs, x0.5 from 90; a flinch on a hit, at most once a second; guards fire real shots; Security strikes only in reach; Police `DamageOverride` 12 to 9, Bandits 3 to 1.5 a pellet. PvP is unchanged. [[2026-11-20 Readable Gunfights and Level Toughness]]
- **2026-11-20: third person is OBT's shoulder camera inside CrimeLife's blaster** (not OBT's gun engine), shown first whenever a gun comes out, V toggles and is remembered, aim is a shoulder zoom. Developer picker answers 3, 4 and 5; the full set is in [[Admin, Animation and Camera Decisions]]. [[2026-11-20 Admin Animations Third Person]]
- **2026-11-18: the APS is the Stechkin machine pistol**, not the underwater rifle: Pistol category, full-auto 750 rpm, magazine 20, Price 650. Its mesh is still a 7.02-stud rifle with rifle hold clips; a pistol mesh is the developer's call. Reverses the 2026-09-15 rifle reading. [[2026-11-18 Open Items Pass]]
- **2026-11-18: the default fall and climb animations stay**; the original 2026-09-19 ones were not custom work, so nothing is re-uploaded. [[2026-11-18 Open Items Pass]] [[FPS-Fall-Animation-Dead-Asset]]
- **2026-09-24: the RPG is a gamepass weapon.** Unlocked by a R$499 pass, never buyable with Cash; the shop's All tab became a Gamepass tab and the shop opens on Melee. [[FPS-RPG-Gamepass-Launcher]] (pass ids: [[Cosmetics and Monetisation Decisions]])
- **2026-09-24: the two clashing new guns ship as Glock 18 and SPAS-13**, "at the user's direction"; the Glock 18 got the real gun's full-auto. [[FPS-Eight-New-Pistols-And-Shotguns]]
- **2026-09-24: the Knife gets a x2 backstab instead of the x2 headshot.** A hit on the Smuggler's duffel bag counting as "back" is kept on purpose. [[FPS-Kill-Toast-Title-Buy-To-Equip-Knife-Backstab]]
- **2026-09-21: a carried gun is no shield.** A bullet that strikes a carried weapon damages its holder (it used to be absorbed). [[FPS-Carried-Weapons-Absorbed-Hits]]
- **2026-09-21: the Baton stun becomes a stagger**: the target drops instead of freezing. [[FPS-Baton-Stun-Becomes-A-Stagger]]
- **2026-09-21: the Knife** reuses the Crowbar's animations; damage 30, a bleed of 5 ticks of 4, price 350. [[FPS-Knife-Bleed-Melee]]
- **2026-09-20: viewmodel animations use linear easing**, and the KeyframeSequence export covers viewmodel animations only, not player animations. [[FPS-Viewmodel-Animation-Linear-Easing]] [[FPS-Viewmodel-KeyframeSequence-Export]]
- **2026-09-19 (retuned 2026-09-20): shotguns spend their knockback only on the killing shot**, 38 on all of them; melee still pushes on every swing. Reverses 2026-09-11's "a kill does not fling the corpse". [[FPS-Shotgun-Kill-Knockback]]
- **2026-09-15: the APS is full-auto and the M14 EBR semi-auto only**, both on purpose. [[FPS-Loadout-Expansion-10-New-Guns]]
- **2026-09-15: the Baton is the only weapon that stuns**; it costs 500. [[FPS-Weaponary-Melee-Display-Fixes-And-Baton]]
- **2026-09-11: the sniper (Snipex Alligator) and its per-weapon zoom are removed.** [[FPS-Remove-Sniper]]
- **2026-09-11: the FN P-90 is left unbuilt** (no mesh). [[FPS-Loadout-Expansion]]
- **2026-09-11: backpack and ammo HUD show weapon names, not icons**; a kill does not fling the corpse (reversed for shotguns on 2026-09-19). [[FPS-Loadout-Melee-Shotgun-Sniper]]

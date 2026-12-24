---
type: reference
tags: [reference, index, prompts]
updated: 2026-12-24
sources: ["CrimeLifeRoblox/CrimeLife Vault/90 Reference/Original Prompts/ (listing and first headings, 2026-11-14)", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/ (listing)", "CLAUDE.md (How to work, rule 5)"]
---

# Original Prompts

An index of every file in `90 Reference/Original Prompts/` (moved there from `Documents/Roblox/PromptFolder/`), one line each.

**These are what was ASKED for. `70 Batches` is what HAPPENED.** Read a prompt when you need the original intent behind a system, the full specification, or a requirement the change log does not repeat; read the change log for what was actually built and verified.

## Rules
- **Never delete, never overwrite, never "dedupe" this folder**, and never put change logs into it. The vault notes do not edit its contents.
- **The same file name can mean two different documents.** `FPS-Kill-Leveling-System.md` is a 20,374-byte specification here and a 1,062-byte change log in `70 Batches`. Compare sizes before assuming a duplicate.
- Eleven FPS files are byte-identical copies of their change logs (marked below); the rest are distinct prompts.
- **Seven files exist nowhere else** (marked **prompt only**): five FPS prompts and the two Robbery getaway documents.
- The `.sdd-getaway/` ledger names its plan by the old `PromptFolder/` path; the plan now lives beside it here.

## FPS System (`FPSSystem/`, 67 files)

| File | Bytes | What was asked for | What happened (`70 Batches`) |
|---|---|---|---|
| `FPSSystem/FPS-AK47-Display-Fix-11-New-Guns-Integration.md` | 19,721 | AK47 Shop-Display Upside-Down Fix + Integrate 11 New Guns | [[FPS-AK47-Display-Fix-11-New-Guns-Integration]] (3,337 B) |
| `FPSSystem/FPS-Baton-Rig-Weld-Fixes-Applied.md` | 6,554 | Baton Viewmodel Hands + Third-Person Gear Appearance Fix | **prompt only** |
| `FPSSystem/FPS-Baton-Viewmodel-Real-Mesh-Fix.md` | 7,405 | Give Baton Its Own First-Person Viewmodel (Real Mesh, Not Crowbar's) | [[FPS-Baton-Viewmodel-Real-Mesh-Fix]] (1,988 B) |
| `FPSSystem/FPS-Billboard-Scale-And-Cash-Drop-System.md` | 7,317 | Scale Up Stat Billboard, Replace Direct Cash Reward with Tiered Drops | [[FPS-Billboard-Scale-And-Cash-Drop-System]] (1,121 B) |
| `FPSSystem/FPS-Crowbar-Hitbox-And-Shotgun-Cooldown-Fix.md` | 7,439 | Fix Crowbar Hit Reliability, Speed Up Shotgun Fire Rate | [[FPS-Crowbar-Hitbox-And-Shotgun-Cooldown-Fix]] (1,381 B) |
| `FPSSystem/FPS-Crowbar-Knockback-Tune.md` | 3,799 | Crowbar Knockback Is Undertuned, Not Missing | [[FPS-Crowbar-Knockback-Tune]] (623 B) |
| `FPSSystem/FPS-Damage-Direction-Indicator-And-Prompt-Range.md` | 8,773 | Damage Directional Indicator, Match Weapon Prompt Range to Billboard | [[FPS-Damage-Direction-Indicator-And-Prompt-Range]] (1,235 B) |
| `FPSSystem/FPS-Death-Screen-Leveling-Tween-LevelUp-VFX.md` | 17,211 | Death Screen, Tweened Leveling Bar, Level-Up Shine VFX | [[FPS-Death-Screen-Leveling-Tween-LevelUp-VFX]] (1,215 B) |
| `FPSSystem/FPS-Death-Screen-Stuck-Crowbar-Desync-Lean-Turning-Errors.md` | 15,835 | Death Screen Stuck / Button Z-Order, Stale Enemy Crowbar, Enemy Melee Timing, Lean+Turning Error Spam | [[FPS-Death-Screen-Stuck-Crowbar-Desync-Lean-Turning-Errors]] (1,665 B) |
| `FPSSystem/FPS-Death-Screen-Text-Stuck-Fix-V2.md` | 10,796 | Death Screen Text Stuck After Respawn — Real Root Cause | [[FPS-Death-Screen-Text-Stuck-Fix-V2]] (994 B) |
| `FPSSystem/FPS-Dialogue-Responses-Billboard-Refactor.md` | 12,649 | Refactor Dialogue Responses from Screen GUI to a Per-NPC BillboardGui | [[FPS-Dialogue-Responses-Billboard-Refactor]] (1,916 B) |
| `FPSSystem/FPS-Dialogue-Responses-Clickable-Fix.md` | 12,872 | Fix Unclickable Dialogue Response Billboard (Move to PlayerGui + Adornee) | [[FPS-Dialogue-Responses-Clickable-Fix]] (2,842 B) |
| `FPSSystem/FPS-Enemy-AI-6-Types.md` | 14,062 | Six Enemy Types with Dedicated Debug Spawners | [[FPS-Enemy-AI-6-Types]] (1,891 B) |
| `FPSSystem/FPS-Enemy-Marketplace-Outfits.md` | 19,514 | Dress the 6 Enemy Templates Using Scouted Marketplace Accessories + BodyColors | [[FPS-Enemy-Marketplace-Outfits]] (3,146 B) |
| `FPSSystem/FPS-Enemy-Overhead-GUI-Integration.md` | 12,362 | Wire the Prebuilt "EnemyGUI" Billboard onto All 6 Enemies, Replacing the Default Nameplate | [[FPS-Enemy-Overhead-GUI-Integration]] (2,806 B) |
| `FPSSystem/FPS-Enemy-Roster-Rework-3-New-Recruits.md` | 23,025 | Enemy Roster Rework — Retire Enforcement From Quests, 3 New Recruits, Per-Type Spawn Cap | [[FPS-Enemy-Roster-Rework-3-New-Recruits]] (3,357 B) |
| `FPSSystem/FPS-Enemy-Search-State-Spin-Fix.md` | 8,838 | Fix Enemy Search-State Behavior — Stop Spinning, Stop Chasing a Dead Target | [[FPS-Enemy-Search-State-Spin-Fix]] (2,607 B) |
| `FPSSystem/FPS-Equip-Bug-Diagnosis-And-Inventory-Button.md` | 8,667 | Diagnose Equip-Does-Nothing Bug, Redesign the Inventory Toggle Button | [[FPS-Equip-Bug-Diagnosis-And-Inventory-Button]] (1,412 B) |
| `FPSSystem/FPS-Equip-Sound-Fix-And-Crowbar-Hit-Sync.md` | 11,815 | Fix Missing Equip Sounds, Sync Crowbar Animation/Sound/Damage | [[FPS-Equip-Sound-Fix-And-Crowbar-Hit-Sync]] (1,323 B) |
| `FPSSystem/FPS-Figma-1to1-Image-Export-And-Font-Fix.md` | 7,051 | Figma → Roblox 1:1 Export + The Font Bug That Caused the Mismatch | [[FPS-Figma-1to1-Image-Export-And-Font-Fix]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Figma-Frame-Layer-Archive.md` | 3,825 | Figma Frame → Layer Archive | **prompt only** |
| `FPSSystem/FPS-Figma-Image-Export-Pipeline.md` | 11,121 | Figma → Roblox Studio: Image-Asset Export & Wiring Pipeline | **prompt only** |
| `FPSSystem/FPS-Figma-UI-Bugfix-Pass-2.md` | 4,998 | Figma UI — Bug Fix Pass 2 | [[FPS-Figma-UI-Bugfix-Pass-2]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Figma-UI-Bugfix-Pass-3.md` | 5,811 | Figma UI — Bug Fix Pass 3 | [[FPS-Figma-UI-Bugfix-Pass-3]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Figma-UI-Bugfix-Pass-4.md` | 4,092 | Figma UI — Bug Fix Pass 4 | [[FPS-Figma-UI-Bugfix-Pass-4]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Figma-UI-Bugfix-Pass-5.md` | 4,979 | Figma UI — Bug Fix Pass 5 | [[FPS-Figma-UI-Bugfix-Pass-5]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Figma-UI-Bugfix-Pass.md` | 6,242 | Figma UI — 9-Bug Fix Pass | [[FPS-Figma-UI-Bugfix-Pass]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Gui-Template-Conversion-Cash-Sound-Static-Leveling-Bar.md` | 31,681 | GUI Templates (Clone, Not Instance.new), Cash Pickup Sound, Static Leveling Bar | [[FPS-Gui-Template-Conversion-Cash-Sound-Static-Leveling-Bar]] (1,089 B) |
| `FPSSystem/FPS-Hotbar-Icon-Clash-And-Drag-Drop-Feel.md` | 11,921 | Hotbar Icon/Text Clash Fix, Drag-and-Drop Feel (Glow, Drop Feedback, Mouse-Follow Fix) | [[FPS-Hotbar-Icon-Clash-And-Drag-Drop-Feel]] (2,565 B) |
| `FPSSystem/FPS-Inventory-Button-Fix-And-Hotbar-Slot-Count.md` | 6,273 | Fix Invisible Inventory Button, Reduce Hotbar to 6 Slots | [[FPS-Inventory-Button-Fix-And-Hotbar-Slot-Count]] (813 B) |
| `FPSSystem/FPS-Kill-Leveling-System.md` | 20,374 | Kill-Based Leveling System (XP, Level-Up Rewards, HUD) | [[FPS-Kill-Leveling-System]] (1,062 B) |
| `FPSSystem/FPS-Loadout-Bugfixes-Sounds-VFX.md` | 15,002 | Sniper Fire-Rate Fix, Weapon Sounds, Crowbar VFX Rework | [[FPS-Loadout-Bugfixes-Sounds-VFX]] (1,666 B) |
| `FPSSystem/FPS-Loadout-Expansion-10-New-Guns.md` | 21,680 | Loadout Expansion — 10 New Weapons | [[FPS-Loadout-Expansion-10-New-Guns]] (3,090 B) |
| `FPSSystem/FPS-Loadout-Expansion.md` | 14,073 | Expand FPS Loadout with 6 New Weapons | [[FPS-Loadout-Expansion]] (1,330 B) |
| `FPSSystem/FPS-Loadout-Melee-Shotgun-Sniper.md` | 17,576 | Add Melee, Shotgun, and Sniper Weapon Types + Name-Only Inventory Icons | [[FPS-Loadout-Melee-Shotgun-Sniper]] (2,036 B) |
| `FPSSystem/FPS-Loadout-Orientation-Fix.md` | 5,822 | Fix Backwards Gun Orientation (AKM, Scar L, Kriss Vector) | [[FPS-Loadout-Orientation-Fix]] (780 B) |
| `FPSSystem/FPS-Loadout-Rename-Burst-Expansion.md` | 15,709 | Rename Starter Weapons, Add Burst-Fire, Expand Loadout with 6 More Weapons | [[FPS-Loadout-Rename-Burst-Expansion]] (1,671 B) |
| `FPSSystem/FPS-Melee-Combo-And-Shotgun-Reload-Refactor.md` | 15,976 | Melee Combo Animation System + Shell-by-Shell Shotgun Reload | [[FPS-Melee-Combo-And-Shotgun-Reload-Refactor]] (1,861 B) |
| `FPSSystem/FPS-Nameplate-Scaling-And-Death-Hud-Hide.md` | 3,178 | Nameplate Scaling, Own-Plate Hiding, Death HUD Hide | [[FPS-Nameplate-Scaling-And-Death-Hud-Hide]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-New-Guns-Missing-MuzzleAttachment-Fix.md` | 11,545 | Fix the 10 New Guns — Missing `MuzzleAttachment` Crashes the Controller | [[FPS-New-Guns-Missing-MuzzleAttachment-Fix]] (3,709 B) |
| `FPSSystem/FPS-Pistol-3D-Display-Fix-Persistent-Loadout-Slots.md` | 33,686 | Pistol 3D Display Rotation Fix + Persistent Ownership with Explicit Loadout Slots | [[FPS-Pistol-3D-Display-Fix-Persistent-Loadout-Slots]] (3,050 B) |
| `FPSSystem/FPS-Player-Card-System.md` | 17,372 | Player Card (Button, Card GUI, /view Chat Command) | [[FPS-Player-Card-System]] (865 B) |
| `FPSSystem/FPS-Player-Nameplates-And-LevelUp-Fix.md` | 4,429 | Player Nameplates, Level-Up Fix, MultiExport | [[FPS-Player-Nameplates-And-LevelUp-Fix]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Player-Overhead-GUI-Integration.md` | 10,425 | Reuse the Enemy Name/Health Billboard on Players Too, Suppress Their Built-In Nameplate | **prompt only** |
| `FPSSystem/FPS-Quest-Expansion-5-New-Levels-Admin-SetLevel.md` | 17,444 | 5 More Quest NPCs (Levels 10/20/35/50/70) + Raise Level Cap + Admin `/setlevel` | [[FPS-Quest-Expansion-5-New-Levels-Admin-SetLevel]] (2,152 B) |
| `FPSSystem/FPS-Quest-Feedback-NPC-Polish.md` | 16,519 | Quest Completion Feedback (Toast + Banner + VFX + Sound) and NPC Polish | [[FPS-Quest-Feedback-NPC-Polish]] (3,041 B) |
| `FPSSystem/FPS-Quest-Overflow-And-Dead-Code-Removal.md` | 4,688 | Quest Bar Overflow (real cause) + Dead Code Removal | [[FPS-Quest-Overflow-And-Dead-Code-Removal]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Quest-System-Level1-KillThugs.md` | 33,954 | Quest System (Level 1 — Defeat 10 Thugs), Built on Your Dialogue Template | [[FPS-Quest-System-Level1-KillThugs]] (4,248 B) |
| `FPSSystem/FPS-Remove-Sniper.md` | 3,433 | Fully Remove the Sniper (Snipex Alligator) | [[FPS-Remove-Sniper]] (888 B) |
| `FPSSystem/FPS-Rifle-Enemy-Balance-Death-Camera-Cleanup.md` | 9,012 | Rifle Enemy Accuracy/Damage Rebalance, Death Camera Fix, Remove Old Templates | [[FPS-Rifle-Enemy-Balance-Death-Camera-Cleanup]] (1,148 B) |
| `FPSSystem/FPS-Shop-Hover-Sound.md` | 8,751 | Reuse the Dialogue Hover Tick Sound on the Shop and Weapon Card Buttons | [[FPS-Shop-Hover-Sound]] (3,108 B) |
| `FPSSystem/FPS-Shop-Overflow-Fixes.md` | 10,846 | Fix Three Shop GUI Overflow Bugs (Baton 3D View, Weapon Grid, Upgrade/Equip Buttons) | [[FPS-Shop-Overflow-Fixes]] (2,195 B) |
| `FPSSystem/FPS-Shop-Polish-And-Denied-Feedback.md` | 4,670 | Shop Polish, Slot/Card Outlines, Denied Feedback | [[FPS-Shop-Polish-And-Denied-Feedback]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Spawner-Rework-Enemy-Nerf-Death-Inventory.md` | 13,593 | Spawner Directory Rework, Deeper Enemy Nerf + Recoil, Lock Inventory on Death | [[FPS-Spawner-Rework-Enemy-Nerf-Death-Inventory]] (2,327 B) |
| `FPSSystem/FPS-UltimateUIPack-Effects-Integration.md` | 16,004 | Wire Up UltimateUIPack Effects on the Shop, Player Card, and Weapon Buttons | [[FPS-UltimateUIPack-Effects-Integration]] (2,664 B) |
| `FPSSystem/FPS-Upgrade-Button-Sounds-Recoil-Respawn-Hotbar-PFP-Landing.md` | 18,480 | Upgrade Button Style, Pickup/Equip/Cash Sound Tuning, Enemy Recoil, Respawn Timing, Hotbar Restyle, Player Card PFP Fix, Landing Slowdown | [[FPS-Upgrade-Button-Sounds-Recoil-Respawn-Hotbar-PFP-Landing]] (2,015 B) |
| `FPSSystem/FPS-Upgrade-Damage-CashBurst-SlotAnim-Baton-Sound-SpinFix.md` | 19,402 | +5 Damage Per Upgrade Level, Cash Burst FX, Slot Equip Animation, Baton Sound Fix, Stop the Shop's 3D Preview Resetting | [[FPS-Upgrade-Damage-CashBurst-SlotAnim-Baton-Sound-SpinFix]] (2,562 B) |
| `FPSSystem/FPS-Weapon-Grid-Overflow-And-Detail-Tweaks.md` | 2,835 | Weapon Grid Overflow, Price Row Move, Melee Stats | [[FPS-Weapon-Grid-Overflow-And-Detail-Tweaks]] (byte-identical copy of the change log) |
| `FPSSystem/FPS-Weapon-Icon-Decals.md` | 8,437 | Weapon Icon Decals — Upload and Wire Into Hotbar + Billboard | [[FPS-Weapon-Icon-Decals]] (2,118 B) |
| `FPSSystem/FPS-Weapon-Pickups-And-Inventory-Integration.md` | 11,997 | Weapon Pickup System + Custom Inventory Integration | [[FPS-Weapon-Pickups-And-Inventory-Integration]] (1,886 B) |
| `FPSSystem/FPS-Weapon-Stat-Billboard-And-Cash-Upgrade-System.md` | 17,941 | Weapon Stat Billboard + Cash Currency + Damage Upgrades | [[FPS-Weapon-Stat-Billboard-And-Cash-Upgrade-System]] (1,983 B) |
| `FPSSystem/FPS-Weaponary-3D-Display-Fixes-Baton-Rebuild-Owned-Tab.md` | 13,412 | 3D Display Orientation/Framing Fixes, Baton Rebuilt as a True Crowbar Duplicate, "Owned" Shop Tab | [[FPS-Weaponary-3D-Display-Fixes-Baton-Rebuild-Owned-Tab]] (3,373 B) |
| `FPSSystem/FPS-Weaponary-Catchup-Owned-Tab-Baton-Viewmodel-Tab-Layout-Stun-Recovery.md` | 18,133 | Catch-Up Pass — Owned Tab, Baton Viewmodel, Tab Width, Empty Label, Icon Guards, Stun Recovery | **prompt only** |
| `FPSSystem/FPS-Weaponary-Melee-Display-Fixes-And-Baton.md` | 14,024 | Shop Melee Visibility, Detail-View Tabs, 3D Display Orientation, Stun Mechanic + Baton | [[FPS-Weaponary-Melee-Display-Fixes-And-Baton]] (3,757 B) |
| `FPSSystem/FPS-Weaponary-Persistence-Sorting-Sounds-3D-Display.md` | 20,352 | Weapon Ownership Persistence, Price-Sorted Shop, Purchase/Upgrade Sounds, 3D Rotating Weapon Display | [[FPS-Weaponary-Persistence-Sorting-Sounds-3D-Display]] (3,189 B) |
| `FPSSystem/FPS-Weaponary-Shop-Refactor.md` | 45,460 | Weaponary Shop — Replace World Pickups with a Purchase/Upgrade Shop, 4-Weapon Ownership Cap | [[FPS-Weaponary-Shop-Refactor]] (3,660 B) |
| `FPSSystem/FPS-Weaponary-Tab-Overflow-EmptyLabel-BatonIcon-EnemyStun-Fixes.md` | 15,457 | Weaponary Shop Overflow, Empty-Slot Text, Baton Icon, and Enemy Stun Enforcement | [[FPS-Weaponary-Tab-Overflow-EmptyLabel-BatonIcon-EnemyStun-Fixes]] (3,298 B) |

## Robbery System (`RobberySystem/`, 7 files)

| File | Bytes | What was asked for | What happened (`70 Batches`) |
|---|---|---|---|
| `RobberySystem/Getaway-Distance-Claim-And-GUI.PLAN.md` | 49,961 | Getaway Distance Claim + Escape GUI — Implementation Plan | **prompt only**; outcome in [[Getaway-Distance-Replaces-Claim-Zone]] |
| `RobberySystem/Getaway-Distance-Claim-And-GUI.md` | 22,017 | Replace the Claim Zone With a Getaway Distance + Escape GUI | **prompt only**; outcome in [[Getaway-Distance-Replaces-Claim-Zone]] |
| `RobberySystem/Global-Notifications-And-Location-Status-Billboards.md` | 14,897 | Global Robbery Notifications + Per-Location Status Billboards | [[Global-Notifications-And-Location-Status-Billboards]] (2,668 B) |
| `RobberySystem/NewsStation-Hacking-Randomize-Word-Button.md` | 8,335 | Add a "Randomise Word" Button to the NewsStation Hacking Puzzle (3 chances per attempt) | [[NewsStation-Hacking-Randomize-Word-Button]] (1,980 B) |
| `RobberySystem/Performance-Optimization-And-Unification.md` | 12,688 | Optimize, Unify, and Clean Up the Robbery System (Bank / SlowFoods / Gas2Go / NewsStation) | [[Performance-Optimization-And-Unification]] (2,450 B) |
| `RobberySystem/Post-Move-Fixes-And-GUI-Polish.md` | 12,555 | Fix Stale DuffelBag Path + Duffel/Cash/Notification GUI Polish | [[Post-Move-Fixes-And-GUI-Polish]] (2,806 B) |
| `RobberySystem/Timer-Hourglass-And-Duffel-Upgrade-GUI.md` | 11,093 | Timer Hourglass Icon + Duffel Bar Redesign with Gamepass Upgrade Button | [[Timer-Hourglass-And-Duffel-Upgrade-GUI]] (2,422 B) |

## Robbery getaway ledger (`RobberySystem/.sdd-getaway/`, 41 files)

The working ledger of the getaway change: briefs, reports, fix rounds, pre-change source snapshots of the Robbery scripts, and a reconstruction of `LocationServer` / `LocationServerSpec`. Outcome: [[Getaway-Distance-Replaces-Claim-Zone]]. The `.lua` files are snapshots for rollback and review, not live code.

| File | Bytes | What was asked for | What happened (`70 Batches`) |
|---|---|---|---|
| `RobberySystem/.sdd-getaway/deferred-minors.txt` | 1,451 | Minor review findings deferred during the getaway work | ledger |
| `RobberySystem/.sdd-getaway/final-fix-report.md` | 14,051 | Final fix wave — report | ledger |
| `RobberySystem/.sdd-getaway/final-fix.md` | 5,661 | Final fix wave — one dispatch, seven items | ledger |
| `RobberySystem/.sdd-getaway/progress.md` | 59,551 | SDD ledger — plan: /Users/luqpic/Documents/Roblox/PromptFolder/RobberySystem/Getaway-Distance-Claim-And-GUI.PLAN.md | ledger |
| `RobberySystem/.sdd-getaway/reconstructed/LocationServer.lua` | 18,450 | Reconstructed `LocationServer` source | ledger |
| `RobberySystem/.sdd-getaway/reconstructed/LocationServerSpec.lua` | 20,539 | Reconstructed `LocationServerSpec` source | ledger |
| `RobberySystem/.sdd-getaway/reconstruction-report.md` | 11,920 | Reconstruction report — `LocationServer` + `LocationServerSpec` | ledger |
| `RobberySystem/.sdd-getaway/snapshots/Gas2GoServer.before.lua` | 12,560 | Snapshot of `Gas2GoServer` source before the first change | ledger |
| `RobberySystem/.sdd-getaway/snapshots/HeistClient.before.lua` | 50,280 | Snapshot of `HeistClient` source before the first change | ledger |
| `RobberySystem/.sdd-getaway/snapshots/HeistClient.final.before.lua` | 64,796 | Snapshot of `HeistClient` source before the final fix wave | ledger |
| `RobberySystem/.sdd-getaway/snapshots/HeistClient.fix1.before.lua` | 61,572 | Snapshot of `HeistClient` source before fix round 1 | ledger |
| `RobberySystem/.sdd-getaway/snapshots/HeistServer.before.lua` | 45,249 | Snapshot of `HeistServer` source before the first change | ledger |
| `RobberySystem/.sdd-getaway/snapshots/HeistServer.final.before.lua` | 47,480 | Snapshot of `HeistServer` source before the final fix wave | ledger |
| `RobberySystem/.sdd-getaway/snapshots/HeistServer.fix1.before.lua` | 47,213 | Snapshot of `HeistServer` source before fix round 1 | ledger |
| `RobberySystem/.sdd-getaway/snapshots/LocationServer.before.lua` | 17,507 | Snapshot of `LocationServer` source before the first change | ledger |
| `RobberySystem/.sdd-getaway/snapshots/LocationServer.final.before.lua` | 18,450 | Snapshot of `LocationServer` source before the final fix wave | ledger |
| `RobberySystem/.sdd-getaway/snapshots/LocationServerSpec.before.lua` | 18,065 | Snapshot of `LocationServerSpec` source before the first change | ledger |
| `RobberySystem/.sdd-getaway/snapshots/LocationServerSpec.final.before.lua` | 20,539 | Snapshot of `LocationServerSpec` source before the final fix wave | ledger |
| `RobberySystem/.sdd-getaway/snapshots/LocationServerSpec.fix1.before.lua` | 19,188 | Snapshot of `LocationServerSpec` source before fix round 1 | ledger |
| `RobberySystem/.sdd-getaway/snapshots/NewsStationServer.before.lua` | 19,013 | Snapshot of `NewsStationServer` source before the first change | ledger |
| `RobberySystem/.sdd-getaway/snapshots/SlowFoodsServer.before.lua` | 10,020 | Snapshot of `SlowFoodsServer` source before the first change | ledger |
| `RobberySystem/.sdd-getaway/snapshots/WorldSpec.final.before.lua` | 47,531 | Snapshot of `WorldSpec` source before the final fix wave | ledger |
| `RobberySystem/.sdd-getaway/task-1-brief.md` | 8,058 | Task 1 brief — Figma design, export, and UITheme pinning | ledger |
| `RobberySystem/.sdd-getaway/task-1-report.md` | 15,260 | Task 1 report — Figma design, export, and `UITheme` pinning | ledger |
| `RobberySystem/.sdd-getaway/task-2-brief.md` | 19,721 | Task 2 brief — the Getaway service (TDD) | ledger |
| `RobberySystem/.sdd-getaway/task-2-report.md` | 13,693 | Task 2 report — the `Getaway` service (TDD) | ledger |
| `RobberySystem/.sdd-getaway/task-3-brief.md` | 5,086 | Task 3 brief — EscapeDistance = 200 in all four configs | ledger |
| `RobberySystem/.sdd-getaway/task-3-report.md` | 15,236 | Task 3 Report — `EscapeDistance = 200` in all four configs | ledger |
| `RobberySystem/.sdd-getaway/task-4-brief.md` | 14,184 | Task 4 brief — wire Getaway into LocationServer (SlowFoods, Gas2Go, NewsStation) | ledger |
| `RobberySystem/.sdd-getaway/task-4-fix-1.md` | 4,268 | Task 4 — fix round 1: two Important findings from review | ledger |
| `RobberySystem/.sdd-getaway/task-4-report.md` | 9,726 | Task 4 — fix round 1 report | ledger |
| `RobberySystem/.sdd-getaway/task-5-brief.md` | 8,636 | Task 5 brief — wire Getaway into HeistServer (the Bank) | ledger |
| `RobberySystem/.sdd-getaway/task-5-fix-1.md` | 6,111 | Task 5 — fix round 1: three items, all in `ServerScriptService.HeistServer` | ledger |
| `RobberySystem/.sdd-getaway/task-5-report.md` | 26,662 | Task 5 report — wire `Getaway` into `HeistServer` (the Bank) | ledger |
| `RobberySystem/.sdd-getaway/task-6-brief.md` | 15,625 | Task 6 brief — the getaway widget in HeistClient | ledger |
| `RobberySystem/.sdd-getaway/task-6-fix-1.md` | 6,657 | Task 6 — fix round 1: four items, all in `StarterPlayer.StarterPlayerScripts.HeistClient` | ledger |
| `RobberySystem/.sdd-getaway/task-6-report.md` | 28,213 | Task 6 report — the getaway widget in `HeistClient` | ledger |
| `RobberySystem/.sdd-getaway/task-7-brief.md` | 6,634 | Task 7 brief — retire the Claim zones (SCRIPT-SIDE ONLY) | ledger |
| `RobberySystem/.sdd-getaway/task-7-report.md` | 19,401 | Task 7 report — retire the Claim zones (untag, do not delete) | ledger |
| `RobberySystem/.sdd-getaway/task-8-brief.md` | 5,431 | Task 8 brief — play-mode verification | ledger |
| `RobberySystem/.sdd-getaway/task-8-report.md` | 20,133 | Task 8 report — play-mode verification | ledger |

## Tycoon (added 2026-11-14)

| File | Bytes | What it asks for | Kind |
|---|---|---|---|
| `Tycoon/2026-11-14 CrimeLife Tycoon Kickoff.md` | not recorded | The kickoff for CrimeLife Tycoon: research tycoon retention, plan the merge into Crimelife City, build new systems | prompt only |
| `Tycoon/2026-11-17 Compound Floor Plan.md` | not recorded | A new tycoon floor plan and builder artifact on a 361 × 300 plot, inspired by a yard-compound screenshot, keeping the HQ blueprint's rooms; then a 3D view | [[2026-11-17 Compound Floor Plan]] |
| `Tycoon/2026-11-20 Quest NPCs Combat Stealth Gacha.md` | 940 | Quest NPCs by their criminals, more interactive combat, hit registration, crouch stealth, the gacha, record everything in the vault | [[2026-11-20 Quest NPCs by Their Criminals]] |
| `Tycoon/2026-11-20 Combat Bugs Interaction Animations Takedown Prompt.md` | 937 | Frozen thugs, laggy police, police inside small stores; robbery animations others see, enemy climb and roll, a silent takedown | [[2026-11-20 Interaction Animations and Takedown Prompt]] |
| `Tycoon/2026-11-20 Smooth Enemies Action Lock Crouch Gun Police Patrols Ragdoll.md` | 1,261 | Smooth enemies, the player locked in place during actions, crouch with a gun, random police patrols, hit-part ragdoll | [[2026-11-20 Smooth Enemies Patrols and Dropped Duffels]] |
| `Tycoon/2026-11-20 Bank Police Patrol Paths Vault Shots Knockback Faces Trees.md` | 1,340 | Bank guards stuck, patrols by buildings, shots blocked at the vault door, stronger knockback, NPC priorities, trees, mesh faces | [[2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces]] |
| `Tycoon/2026-11-20 Serious Faces Killable Civilians Grey NPCs Priority Gang Areas.md` | 1,326 | Serious faces, killable civilians, grey NPCs dressed, police take players first, gangs stay in their area | [[2026-11-21 Serious Faces Killable Civilians Priority Gang Areas]] |
| `Tycoon/2026-11-21 Vault Police Realistic Heat Quest HUD Wall Patrols Sneak Camera Cleanup Underworld.md` | 2,031 | More vault police, realistic stars, quest HUD, wall-walking police, patrols by buildings, sneak attacks, eye bar, fluid camera, map cleanup, hide the underworld | [[2026-11-21 Vault Police Realistic Heat Quest HUD Patrols Sneak Camera Cleanup Underground]] |
| `Tycoon/2026-11-28 New Guns and Casino Heist.md` | 1,526 | Low-poly Creator Store guns with side shots; the casino heist (guards, obby, hack to open, machines, underground, pit kills) | [[2026-11-28 New Guns and Casino Heist]] |
| `Tycoon/2026-11-29 Casino Polish and Ten More Guns.md` | 379 | Polish the casino robbery, 10 more guns, no questions | [[2026-11-29 Casino Polish and Ten More Guns]] |
| `Tycoon/2026-11-30 Casino Redo Gacha UI Weapons Redo Guards.md` | 3,421 | Casino redone by reusing the world, gacha UI, weapons redone low-poly, smooth guards, Claude Design and Blender | [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]] |
| `Tycoon/2026-11-30 Genre Study and Training Workflow.md` | 2,886 | Study Criminal Tycoon, Jailbreak and other criminal x cop games; the new workflow; acknowledge every earlier statement; train before features | [[2026-11-30 Genre Study and Training Workflow]] |
| `Tycoon/2026-11-30 Phase 1 First Minute.md` | 3,261 | Phase 1 of the game plan: map and minimap, guided first robbery, street ATMs; 12 picker answers and the overhead-logo / profile-picture follow-up | [[2026-11-30 Phase 1 First Minute]] |
| `Tycoon/2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles.md` | 4,300 | Bugs (OBT arrow, crates button, crouch after a takedown, guards backing off), changes (transitions, Edit layout and the admin GUI, melee gangs leaving their post), new puzzles; 10 picker answers | [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]] |
| `Tycoon/2026-11-30 Full GUI Revamp.md` | 2,100 | Revamp every GUI (HUD, panels, overheads) in a reference art style, images not shapes, Claude Design, icon prompts for Google Flow; 4 picker answers (original art in that style, navy and gold, Fredoka One, uploads to the developer's account) | [[2026-11-30 Full GUI Revamp]] |
| `Tycoon/2026-11-30 Map Corners Gun Sideshots Icon Prompt.md` | 330 | Queued after the revamp: the minimap's pointed corners poke over the map; side shots of every gun to recreate the icons cartoonish low poly; one universal Google Flow prompt for all weapon icons | [[2026-11-30 Map Corners Gun Sideshots Icon Prompt]] |
| `Tycoon/2026-12-01 Broken GUIs Notifications Crate Slot Puzzle Gadgets.md` | 480 | Fix broken heist HUD, revamp notifications, crate cards get a crate icon slot, puzzles redrawn as heist gadgets with full feedback, no trace of the old UI; 4 picker answers | [[2026-12-01 Broken GUIs Notifications Crate Slot Puzzle Gadgets]] |
| `Tycoon/2026-12-01 GUI Icons In and Interactive.md` | 212 | The 53 Flow GUI icons placed everywhere their prompt said, interactive (shared pop and themed flourish), status icons react to changes, hover labels on the HUD column; 4 picker answers | [[2026-12-01 GUI Icons In and Interactive]] |
| `Tycoon/2026-12-01 Gacha Crate Death Banner Weapon HUD OBT Motions GUI Sync.md` | 213 | Gacha reward screen stuck, a better crate, death banner text, camera back to the spawn plots, weapon HUD bottom left with a slide (phones by fire), OBT back holster, hip draw and aim glide, weapon page rework, the player card, every GUI synced A to Z in Claude Design, phones and tablets not crowded; 7 picker answers | [[2026-12-01 Gacha Crate Death Banner Weapon HUD OBT Motions GUI Sync]] |
| `Tycoon/2026-12-01 Skins Frame Hex Stats Crate Hover Card Back Avatar Holster Tilt Car Prompt.md` | 214 | Skins card inner frame, weapon stats as a hexagon radar like the reference, crate button shrinking on hover, card faces seen in the spin, avatar frame, back weapon gap, head tilt on aim, car prompts; the common sense rule; 2 picker answers | [[2026-12-01 Skins Frame Hex Stats Crate Hover Card Back Avatar Holster Tilt Car Prompt]] |
| `Tycoon/2026-12-01 Preview Drag Close Padding Ammo Icon Crosshair Wiring Lockpick NPC Dialogue Puzzles Errors.md` | 3738 | Drag and rotate car and weapon previews, padding in the close X, cards over the inventory, big bullet on the ammo card, the crosshair vanishing, right click ending car placement, wiring bug, bigger lock, carry GUI blank, notification logos; pattern memory delay and forgiveness, NPC camera and look-at with no talking from behind, side chat overhead dialogue with a free cursor, word puzzle hints and puzzle titles, robbery overheads seen far away, red error notifications bottom right; icon prompts in chat; 4 picker answers | [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]] |
| `Tycoon/2026-12-01 Notification Layer Card Gaps Gun Swap Baton Skins Inner Frames Heist Card Cinematic Bars.md` | 3316 | Notifications behind every GUI, gap under the store cards' buttons, ammo card bullet centred and the gun behind the frame, 3D card edges, car drag delay, camera readjusting on a gun swap, map PEOPLE space, stats badges margin, skins palette clip, baton colour; inner frames in the store and every GUI, heist card divider and its + (empty dialog), crate textures, cash logos everywhere, NPC dialog on the left with no "Your reply", other GUIs hidden and cinematic bars while talking and rolling; 3 picker answers | [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]] |
| `Tycoon/2026-12-02 Car Crashes Car Health Menu Lock Purchase Feedback Tabs Crate Cards Police Casino Timer.md` | 4448 | Car crashes (people, trees, road objects), car health from gunfire with an explosion and a HUD bar, menus put the weapon away and stop you, rewarding car and upgrade purchases; tabs joined without a bounce, inner frame bottom gap, gamepass cards like the cash ones, crates ribbon and card layout with a rolling card preview, getaway counting inside SlowFoods, police ignoring wanted players at the casino and news station, ACCESS CODE title, new cash icon in the burst, overhead text fixed size, radar fill lines, upgrade label overlap, casino timer stalling; 4 picker answers; 2 follow-ups (pass cards like cash, crate buttons' inner frame, bigger rarity letters and stat icons, hexagon centred) | [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]] |
| `Tycoon/2026-12-02 Police AI Cinematic Graphics Robbery Triggers Car Explosions Upload Ring.md` | 3913 | Crate card hover duplicating the strip, robberies triggered by shooting NPCs inside from outside, trees stop the car with a camera shake, police turn hostile when aimed at, NPC overheads fixed size, dialogue speed-up on any click, car explosions hurting the surroundings, a green/red upload ring at the casino computers, carried objects back at their spot, casino cooldown barrier, pill text centring; optimise; cinematic realistic graphics; a smarter, chaotic police AI (research, backup radio with an earpiece animation, OBT hit reactions); 4 picker answers | [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]] |
| `Tycoon/2026-12-02 Crates Gone Thug Facing Upload Radius Guard Baton Finishers Dazed.md` | 3919 | The crate button gone and weapons bought instead of rolled, thugs running without turning, a smaller casino upload radius, the guard's huge baton hitbox, the player slow after a baton flinch; a hovering FINISH THEM overhead, a dazed clip and dazed particles, three melee finishers from YouTube references with the Blender pipeline, hit reactions on criminals; later: the crate hover glow on the weapons menu, the chokehold closer, swing polish (no weapon through the head, the enemy feeling it, elbow pivots, a charged second blow, a realistic collapse, feet planted), hit VFX, the weapon square to the palm like gears; 7 picker answers | [[2026-12-02 Crates Thug Facing Guard Baton Finishers]] |
| `Tycoon/2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation.md` | 211 | Admin roll controls, cinematic 3D crate stage with 3D cards, cars (store meshes, garage with OBT's full set, point-to-spawn), puzzles redrawn as layered pieces, weapon info page, synced fades, page transitions, live minimap, ammo readout, diagonal weapon images, heavy optimisation; 8 picker answers | [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]] |
| `Tycoon/2026-12-01 Gun Icons and Gacha Card Ring.md` | 210 | Weapon icons from Google Flow wired in everywhere; gacha as a clockwise 3D card ring with a flip reveal and drawn particle VFX; 4 picker answers | [[2026-12-01 Gun Icons and Gacha Card Ring]] |
| `Tycoon/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation.md` | 520 | Robbed clerks' grey arms; Roblox's own animated heads on civilians, cops, criminals and the rest; 10 more finishers with sound synced to the animation, made to be clipped; heavy optimisation; 6 picker answers | [[70 Batches/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]] |
| `Tycoon/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Anims Legend Damage Kiryu.md` | 447 | Overnight list: fast stomp, more crawling finishers, first person in finishers, smooth cuffs to BUSTED, no slow-mo, turfs spread (Saboteurs under the bridge), no cars in the air, Big Smoke and unique crew accessories, cuff puzzle look, per-crew weapon animations, legendary damage, Kiryu VFX and speed; 7 picker answers; mid-task: animate-roblox-characters is the official animation route | [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]] |
| `Tycoon/2026-12-21 Anime VFX Study Unreal Niagara.md` | 21 | Study the Niagara-to-Roblox VFX video and the game; one anime effect per interaction, Store base + our flipbooks; picks: wait for Unreal, all four areas, max chaos phones scaled | [[70 Batches/2026-12-21 Anime VFX Study and Plan|2026-12-21 Anime VFX Study and Plan]] |
| `Tycoon/2026-12-21 Anime VFX Build Unreal Installed.md` | 1 | Unreal installed: build the anime VFX plan; picks all 110, OBT left open, save per section, Unreal windows allowed; "just solve it" | [[70 Batches/2026-12-21 Anime VFX Built Unreal|2026-12-21 Anime VFX Built Unreal]] |
| `Tycoon/2026-12-21 Anime VFX Hooks Store Mix Crates Gore Bigger Fire Robbery.md` | 1 | The rest of the hooks, Store packs mixed in, crate unboxing, gore, much bigger fire and explosions, robbery; later: every particle fades in and out | [[70 Batches/2026-12-21 Anime VFX Store Mix Bigger Fire Gore Crates Robbery Fades|2026-12-21 Anime VFX Store Mix Bigger Fire Gore Crates Robbery Fades]] |
| `Tycoon/2026-12-21 Sprint and Roll VFX Replace Trail.md` | 1 | A sprinting VFX replacing the trail, the same for rolling; no questions | [[70 Batches/2026-12-21 Sprint Wake and Roll Swirl VFX|2026-12-21 Sprint Wake and Roll Swirl VFX]] |
| `Tycoon/2026-12-21 Sprint and Roll Puff Back.md` | 1 | Put the sprint and roll dust puffs back | [[70 Batches/2026-12-21 Sprint Wake and Roll Swirl VFX|2026-12-21 Sprint Wake and Roll Swirl VFX]] |
| `Tycoon/2026-12-21 Torso Wind Roll Crawl Ground Marks Hydrant Petrol Fire Sound Crate Suck Finishers.md` | 8 | Torso sprint lines, roll, crawl, grounded scorch, hydrant geyser, petrol blast, fire sounds, crate suction + rarity fireworks, finisher VFX; picks: pump hurts + 60 s, geyser 8 s throws, each move its own | [[70 Batches/2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX|2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX]] |
| `Tycoon/2026-12-21 Roll Three HD Effects Torso Lines Carjack Realistic Car Entry Crew NPC Car Damage Deep Sounds.md` | 6 | The roll in three HD effects like the reference clip, sprint lines from the torso's back, carjacking, realistic car entry and exit for player and crew, NPC shots and grenades hurting cars, deeper bassier gun and hurt sounds; picks: torso's back, traffic + police +1 star, rear doors too, deep punch | [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]] |
| `Tycoon/2026-12-22 Effects Affect People And Objects Around Them.md` | 2 | Two messages sent during the heads and drive-by batch: explosions and fire affect people and objects round them and in contact; the guns moved as if glitching, and first person must work in a car | done, [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]] |
| `Tycoon/2026-12-22 Heads Inside Every Vehicle Drive By Shooting Lean Out Break Window Player And Crew.md` | 2 | Riders fit inside every vehicle (slouch, hat off, slight shrink); drive-by shooting: smash the window, lean out, for you and the crew | done, [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]] |
| `Tycoon/2026-12-22 Leaning Sprint Lines Trail Fades Nitro VFX Crate Lines Crew Labels Explosion Fade Decap Corpse More 3D VFX Enemy Hurt Sounds.md` | 9 | Sprint lines on the leaning torso, sprint and roll lines fade out, nitro VFX, no crate screen lines, crew labels fit, explosions fade and last longer, decapitated corpse longer, more 3D cartoon VFX, enemy hurt sounds per hit; picks: cartoon jets + burst, all four areas, a voice per hit type, 2x | done, [[70 Batches/2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices|2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices]] |
| `Tycoon/2026-12-22 Place Four Icons Fix GUI Overflow Alignment Declutter Menu.md` | 2 | Place the Nitro, Armor, Speaker and CameraShake icons; fix text and icons that spill out of buttons or sit off centre; declutter the menu; no questions | done: [[70 Batches/2026-12-22 GUI Overflow Alignment and Menu Declutter|2026-12-22 GUI Overflow Alignment and Menu Declutter]] |
| `Tycoon/2026-12-22 New Icon Set For The New GUI Google Flow Gun Style.md` | 1 | A full new icon set that fits the new GUI, in the gun icons' style, made one by one in Google Flow (Nano Banana 3), with the logo and the raccoon; put in the game | done, [[70 Batches/2026-12-22 New GUI Icon Set Logo and Mascot\|2026-12-22 New GUI Icon Set Logo and Mascot]] |
| `Tycoon/2026-12-22 Explosion 2D Smoke Fade Boost Strips On Car Owned Cars Tougher Police Drive Up.md` | 4 | The explosion's 2D particles and smoke fade out too; the white boost strips sit on the car; owned vehicles 3x more durable; police drive up in a police car instead of appearing | done, [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up\|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]] |
| `Tycoon/2026-12-22 Tycoon Mechanism Research.md` | 2 | Study the current top 10 tycoons, learn from OBT, plan how the tycoon starts, sells, grows and uses the crew; interview; no build; round 1 picks inside | plan written, [[70 Batches/2026-12-22 Tycoon Mechanism Research and Plan\|2026-12-22 Tycoon Mechanism Research and Plan]] |
| `Tycoon/2026-12-21 Straight Sprint Lines Crouch Roll Reference Water Splash 3D VFX HD Explosions.md` | 7 | Straight sprint lines, crouch-from-sprint lines, a roll like a reference clip, anime water splash, 3D VFX (Blender or Sculta), HD for every effect, more 3D explosion variety (three reference images) | [[70 Batches/2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD|2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD]] |
| `Tycoon/2026-12-23 Build The Tycoon Run 1.md` | 2 | Build the approved tycoon in the city: graybox rooms with old HQ props, T1 then all of run 1; new clips through the animation skill; the first recruit is any Common | built, [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]] |
| `Tycoon/2026-12-23 Car Prices Gold Bar Sharpen The Flow Stress Test.md` | 1 | Car prices by run, a gold bar that looks like gold in the bank vault, a sharper flow, a stress test for bugs and loopholes | built, [[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]] |
| `Tycoon/2026-12-24 Gun Prices Follow The Runs.md` | 1 | Gun prices follow the runs like the cars; picks: the weapon crate climbs, ten upgrade levels | built, [[70 Batches/2026-12-24 Gun Prices By Run\|2026-12-24 Gun Prices By Run]] |
| `Tycoon/2026-12-24 Crew Stays At Work And First Roll.md` | 1 | Crew stay at the post they are sent to; the first crew member is rolled, right at the start, at the crate's real odds; one agent hunts for bugs | built, [[70 Batches/2026-12-24 Crew Stays At Work And First Roll\|2026-12-24 Crew Stays At Work And First Roll]] |

Related: [[Docs Index]], [[Batch Log]], [[Reference MOC]].

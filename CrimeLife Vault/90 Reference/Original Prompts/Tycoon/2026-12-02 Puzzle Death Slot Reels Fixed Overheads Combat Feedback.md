---
type: reference
tags: [prompt, original, tycoon]
updated: 2026-12-02
sources: ["The developer's message, 2026-12-02 (evening), with a pasted brief the developer got from Gemini from their gameplay"]
---

# 2026-12-02 Puzzle Death, Slot Reels, Fixed Overheads, Combat Feedback

Verbatim:

> For Crimelife Tycoon, there's some bugs that needs to be addressed
> - When you die with teh puzzle frames, they are still attached even after dyring
> - improve the slot machine UI, instead of words, use icons and numbers, make them all tween like an actual rolling then just sudden changes
> - The overheadGUI of the NPCs and the healthbar of the enemies, please ensure that they don't scale based on distance, They stay a fixated size
>
> I want you to improve the combat feedback, I got this prompt from Gemini based on our gameplay so use it as reference:

The pasted Gemini brief (verbatim, a reference, not the developer's own words):

> ### Step 1: Codebase Audit (Do This First)
> Before writing or editing any code:
> 1. Explore the repository to locate the existing camera controller, weapon/gunplay modules (e.g., MP5K firing, raycasting, tracers, recoil/spread), character movement/animation scripts, and enemy AI scripts (e.g., `SMUGGLER` NPCs and the downed/`FINISH THEM` state).
> 2. Summarize the existing file structure and architecture, and outline your refactoring plan so we cleanly extend existing modules rather than creating conflicting duplicate scripts.
>
> ### Step 2: Core Engineering Deliverables
>
> #### 1. OTS / ADS Camera State Machine & Sightline Protection
> Replace the static, permanently locked over-the-shoulder camera with a responsive state machine:
> - **Hip-Fire / Exploration State (Default):** Wider FOV (`~72`), looser third-person follow offset, and full sprint mobility.
> - **Over-the-Shoulder (OTS) ADS State (Hold RMB):** Smoothly interpolate (via spring damper or `TweenService`) `Camera.FieldOfView` down to `~50`, shift `CameraOffset` to a clean right-shoulder offset (e.g., `Vector3.new(2.2, 0.6, 0)`), and reduce player movement speed while aiming.
> - **Optional Optic/Iron-Sight ADS Toggle (Tap RMB — PUBG style):** Support snapping `Camera.CFrame` to the weapon's aim attachment (`FOV ~40`) and returning to hip-fire on tap/release.
> - **Shoulder Swap (`Q` or `E`):** Smoothly mirror the horizontal camera offset (`+X` <-> `-X`) so players can peek around left-hand cover without exposing their entire hitbox.
> - **Cosmetic / Accessory Sightline Clearing:** Dynamically set `LocalTransparencyModifier = 1` on local character head accessories/hats/antlers whenever the camera zooms into ADS or pitches sharply upward, preventing avatar cosmetics from blocking the center of the screen.
>
> #### 2. Two-Stage Parallax Raycasting, Recoil Springs & Ballistics
> Fix diagonal close-range parallax shots, weightless laser-beam tracers, and zero-recoil firing:
> - **Two-Stage Parallax Raycast:**
>   1. Cast Ray 1 from `Camera.CFrame.Position` along the camera's forward look vector to find the intended `TargetPoint`.
>   2. Cast Ray 2 from the weapon's `Muzzle` attachment toward `TargetPoint`. If cover/geometry blocks the muzzle's line of fire, impact the obstructing surface realistically so bullets never shoot through walls.
> - **Spring-Damper Camera Recoil & Dynamic Spread:**
>   - Implement a spring-damper recoil module that applies upward vertical climb and subtle horizontal kick to camera pitch/yaw per shot, smoothly recovering when firing stops.
>   - Calculate dynamic bullet spread cones based on stance and state: tightest while crouching + ADS, moderate in OTS ADS, wider while moving/strafing, and widest while airborne/sprinting.
> - **Ballistic Tracers & Surface Impacts:**
>   - Replace thick, lingering yellow beam tracers with fast, narrow ballistic streaks (`0.08–0.12` width, short lifetime).
>   - Spawn surface impact particles (sparks, dust puffs) and bullet-hole decals on world geometry, plus directional hit-sparks on enemy impacts.
>
> #### 3. Upper-Body Aim IK, Strafe-Locked Locomotion & Crouch
> Eliminate frozen horizontal aiming and sideways "ice-skating" movement:
> - **Procedural Upper-Body Pitch/Yaw (`Motor6D`):** In `RunService.RenderStepped`, drive the character's `Waist`, `Neck`, and `RightShoulder` `Motor6D.Transform` (or `C0`) from the camera's pitch angle so the character's torso, head, and weapon physically aim upward at high ground or downward from elevation.
> - **Strafe-Locked Combat Orientation:** When entering OTS/ADS (or firing), disable `Humanoid.AutoRotate` and smoothly align `HumanoidRootPart` yaw to the camera's horizontal look vector while driving directional movement parameters so the character strafes cleanly instead of playing a forward sprint cycle sideways.
> - **Crouch Mechanics (`C` or `LeftControl`):** Add a crouch toggle/hold that smoothly lowers camera/hip height, reduces the player's hitbox profile behind low cover, and tightens weapon spread by ~25–30%.
>
> #### 4. Tactile Weapon Audio & Hit Feedback
> - Randomize gunshot pitch (`math.random(94, 106) / 100`) per shot so full-auto bursts don't sound like a robotic loop.
> - Add distinct audio differentiation between standard body hits and headshots, plus reload Foley hooks (mag-out, mag-in, bolt release).
>
> #### 5. Enemy AI Combat Loop, Hit Reactions & Finisher Execution
> Fix non-lethal enemy attacks, single-file pathfinding clumps, and the unfinished downed state:
> - **Additive Hit Reactions & Separation Steering:** When enemies take bullet damage, apply a brief hit-flinch animation/impulse and slight movement slowdown, and add lateral separation/flanking offsets to their pathfinding so they don't clump in a single-file conga line.
> - **Interactive Finisher Execution (`F` or `E`):** When an enemy enters the downed/`FINISH THEM` state, enable a close-range melee execution prompt/input that triggers a quick finisher animation, kills the target cleanly with ragdoll/directional impulse, and rewards the player with a small burst of HP/ammo.
>
> ### Step 3: Implementation & Studio Handoff
> - Write clean, modular, strictly typed Luau (`--!strict` where appropriate) following existing project conventions.
> - Keep tunable combat constants (FOV values, shoulder offsets, recoil spring stiffness/damping, spread angles, crouch modifiers) organized in a central configuration table.
> - At the end, list any Roblox Studio setup steps required (e.g., `Attachment` names on weapons, `AnimationId` placeholders, or `SoundId` properties to assign).

Found before asking (live read of `Crimelife city.rbxl`, Play): `HeistPuzzleGui` and the jackpot reels (`CasinoJackpot` ScreenGui) are `ResetOnSpawn = false` and nothing closes them on death on the client; `HeistClient` closes the lockpick and safe only on `CharacterRemoving` (at respawn); `CasinoJackpot` (server) never ends an attempt on death. The reels are text (`7`, `BAR`, `CHERRY`, `BELL`, `LEMON`, `STAR`, `GRAPE`, `DIAMOND`) that jump symbol to symbol, in the old Gotham panel. Every world overhead read in pixels in Play (17 EnemyGUI 170 x 40, 7 quest givers 170 x 34, `OverheadFixedSize`). Of the Gemini list most already exists (shoulder camera with RMB zoom FOV 50, Z swap, V first person, head-to-crosshair shots that hit walls, `CameraRecoiler`, `AimPitch` upper body, crouch stealth, hit flinch and stagger, FINISH THEM with three finishers); missing: hats and antlers hidden while aiming, spread by stance, thin fast tracers (now 1 and 3 studs wide at 200 studs/s), dust and bullet holes, shot pitch variety, a headshot sound, legs that follow the move direction, enemy spacing, a finisher reward.

Picker answers (two rounds):
- Scope: all four: "Camera and sightline", "Gun feel", "Legs follow movement", "Enemy spacing + finisher reward", with the note "Just dont remove the player accessories".
- Accessories (follow-up on that note): "See-through, not hidden": your own hats and antlers fade to about 70 % see-through on your screen while aiming or looking sharply up; nothing removed, others always see them.
- Strafe route: "New strafe clips (skill)" (animate-roblox-characters, Route C); set: "3 clips, sped up to run" (walk left, right, backwards); review: "GIFs first, then wire".
- Slot icons: "Flow prompts, stand-ins until then" (Google Flow prompts in the report; plain drawn stand-ins in the reels meanwhile).
- Overheads seen scaling in: "Studio Play".
- Saving: "Yes, save the local file" after each finished part; never publish.

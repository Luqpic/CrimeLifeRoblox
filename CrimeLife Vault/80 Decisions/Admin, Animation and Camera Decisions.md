---
type: decision
tags: [decision, admin, animation, camera, third-person, workflow]
updated: 2026-12-19
sources: [".superpowers/sdd/2026-11-20-admin-anim-thirdperson/progress.md", ".superpowers/sdd/2026-11-20-admin-anim-thirdperson/admin-design.md", ".superpowers/sdd/2026-11-20-admin-anim-thirdperson/task-1-report.md", ".superpowers/sdd/2026-11-20-admin-anim-thirdperson/task-3-4-report.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Admin, Animation and Camera Decisions

Calls from 2026-11-20 ([[2026-11-20 Admin Animations Third Person]]). The request, quoted: "Design an admin panel I can use in the game (you design). Ensure there's animations to character; reuse the animations from the group animations. Add a third person POV for the FPS system (can toggle); reuse OBT's weaponry system." Code: [[Admin Panel]], [[Character Movement and Animation]], [[Weapons and Blaster]], [[Camera Authority]].

## Animation route per clip (developer, 2026-12-02)
- **Civilian reaction clips: "Reuse + skill for new" (picker, 2026-12-03).** Existing clips for activities, Route C for scared, get down, hands up and phone. GIFs go to the developer first; upload only after approval. The skill's one plan confirmation was folded into that GIF review. [[2026-12-03 Eight Bug Fixes and Street Civilians]]
- **Superseded 2026-12-09: animate-roblox-characters is the one route** (developer: "This will be our official route for aniamtion from now on"); no route picker. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]
- ~~**Ask which route makes each new clip.**~~ (2026-12-02 to 2026-12-09) After the `animate-roblox-characters` skill and the Blender MCP were installed, the developer answered the role picker with "Next time, can ask the user to choose which route/pipeline when making animation." No route is the default: every animation task opens with a picker (Route A code, Route B `_pipeline` scripts, Route C the skill). [[Animation Skill and Blender MCP]] [[2026-12-02 Animation Skill and Blender MCP]]
- **Route C runs on Cautioned's Blender add-on v3.1.3 (2026-12-02, pickers).** The skill pins v2.6.3, which cannot read the .rbxm rigs today's RBXMonkey exports; importing a rig needs the developer's Roblox login in Blender. [[2026-12-02 Finisher and Dazed Rework With Animation Skill]]
- **Every Route C clip passes the joint and contact QC (2026-12-02, the developer's animation quality audit brief).** Per frame: elbow a hinge 5-78 degrees, forearm roll inside the measured `roll_cap` for its bend, wrist -35 ulnar to +20 radial with no twist, knees, waist and neck in range (`qc.audit`); no part of a character inside another of its own beyond the rest overlap, none inside the other character, the weapon in neither (`pair_checks`); keys checked from front, side and three-quarter. Arms come from `arms.py` (the R15 arm model), in-betweens baked joint by joint. [[Animation Skill and Blender MCP]] [[2026-12-02 Finisher and Dazed Rework With Animation Skill]]

## The eight picker answers (developer, 2026-11-20), binding
1. **Animations unblock.** The developer publishes the city privately into SolarArc Studios (File > Publish to Roblox As > group > a new place, kept private); Claude adds a Roblox-default fallback for any clip that fails to load. Done the same day: the cloud place "Crimelife Tycoon" (placeId 128488619644399) ([[Which Project This Is]]).
2. **Clip set.** OBT's `Player_` set plus roll and ledge climb: idle, walk, jog and run in four directions, sprint, jump, fall, land and hard land, climb, swim, a legs layer under a held tool, roll, ledge climb. CrimeLife's crouch, lean and stamina stay.
3. **Third person.** OBT's shoulder camera ported into CrimeLife's blaster, not OBT's gun engine: shoulder offset, Z swaps the shoulder, wall clamp, the upper body pitches with the aim; V toggles; the choice is remembered across equips and respawns; a phone button.
4. **Start view when a gun comes out:** third person. V switches to first person and that is remembered.
5. **Third-person aim:** shoulder zoom (camera tight over the shoulder, FOV narrows); scoped guns go to first-person sights while aiming. CrimeLife has no scoped gun, so the second half has nothing to apply to yet.
6. **Admin access:** owner plus group helpers. SolarArc Studios rank 255 and any Studio session get everything; rank 252 and up get a limited set (look up, teleport, kick, short ban, announce). **No account ids in code.**
7. **Admin tool sets:** all four. Players (find, set level, give or take cash and Spraypaint, give weapon, heal, respawn, teleport to or bring, freeze); Heists and police (reset heist cooldowns, set or clear stars, spawn police or enemies, clear enemies, teleport to each heist); My tools (fly and noclip, god mode, invisible, walk speed, spectate); Server and moderation (announce, kick, timed ban through the Ban API, server stats, action log).
8. **Admin look:** a CrimeLife panel on F2 with tabs down the left (Players, Heists, Me, Server), the shared close and sounds, a HUD button only admins see, works on phones. It replaces the old F2 "Set Level" panel.

## Crouch and robbery actions (developer, 2026-11-20 late night)
- **Crouching with a gun: "The gun's own hold".** The crouch poses the legs only and the arms keep the held tool's pose; done by priority (the crouch clips drop under the hold while a Tool is held), no new clip. [[2026-11-20 Smooth Enemies Patrols and Dropped Duffels]]
- **Robbery actions: "Locked until it ends".** Holding a robbery prompt or with its minigame open, the player is eased into place facing the object and cannot walk until they let go or the minigame closes. [[2026-11-20 Smooth Enemies Patrols and Dropped Duffels]]

## Run mode and saving (developer, 2026-11-20)
- **Run mode "Hybrid".** Task 1 finishes as a subagent; Task 2 (the camera) natively by the controller; Tasks 3 and 4 (admin server and panel) merged into one Opus implementer; one Sonnet review per feature (animations, camera, admin) plus a security review of the admin server; no more surveys ([[Model Assignment]]).
- **"Yes, save after each task."** The controller saves the cloud place with `save_place` (Save, never Publish) only after a task passes its tests; implementers never save. A one-night permission ([[Save and Publish Rules]]). It made place versions 10, 15, 21 and 23.

## Claude's rulings (recorded in the briefs and reports)
- Roll key Q: C is crouch, Z is the shoulder swap. No roll or ledge climb while carrying, crouching, stunned, ragdolled or frozen. Roll stamina (12.3) is server-owned through a `Roll` remote. Cost if wrong: a key to move.
- Jog base speed 12 so every gait plays at one rate; feet slip about a fifth to a quarter of the speed.
- Remote pitch relayed through a remote, 10 Hz, clamp 70 degrees; made a reliable `RemoteEvent` after review so the closing 0 arrives.
- Admin GUI delivered from `ServerStorage` only to role holders; admin hooks exposed from the owning scripts through `Admin.Hooks`, not copied; the heist reset lives on `BankInstance`.
- Roles from group rank, not account ids; the quarantined `AdminLevelController` has its account number replaced by 0; the role rides on the delivered GUIs, not on the Player (staff were named to every client otherwise).
- God is an invisible ForceField plus a death-pit check plus a void guard; spawned police are loose officers; a cash gift is capped at 1,000,000 per call.
- Kick and ban reasons are filtered like announcements and fall back to fixed text if the filter fails; helper announcements are held 5 s apart (owners not).

## The body, the camera and builds (2026-12-05 evening)
- Developer: "Please ensure this problem doesn't arise again" (the body following the camera in a stomp). Claude: one module (`BodyFacing`) answers for every camera that turns the body; a new scripted move sets `BodyLocked` or anchors the root.
- The death camera stops at anchored world only, never at a body or a car.
- Developer: "ensure no builds have this issue in the future" (z-fighting): rule [[No Coplanar Faces]], checker `ServerStorage.BuildTools.ZFightCheck` run at the end of every build.
- Police roasts while cuffed: picker "Cheeky, kid-safe roasts" (no swearing, no threats). [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]

## Crew motion from OBT where it exists; Ryder's walk is a strut (2026-12-11 night)
- The crew's jump and fall and the car hop in / climb out reuse OBT's player uploads (same group) instead of new clips.
- Ryder's "walk" is a strut timed to the crew follow speed (14.5 studs/s): a true walking pace would slide at that speed.
- The look-alike redesign was declined by Claude (no copies of film or game characters, renamed or not); original looks by role were offered. [[70 Batches/2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm|2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm]]

Related: [[Weapon and Combat Decisions]], [[Vault and Documentation Decisions]], [[Decisions MOC]].

## Camera layering (2026-12-17, latest)
Render-step order for the gameplay camera: CameraFX undo (Camera-2), ShoulderCamera (Camera-1), the default camera and AimAssist (Camera), CameraFX apply (Camera+2), the viewmodel and its put-away (Camera+3). Scripted shots sit at +10 and up and own the camera; CameraFX's undo guard stands aside for them. Details: [[Camera Authority]]. [[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]]

## 2026-12-19
- **Two-handed holds at the chest:** the R15 arm reaches 1.73 studs and its blocks cut the torso when the hands come in low, so every carry hold sits at the chest (hands 1.35 to 1.45 out, 1.2 to 1.35 forward); a carried item follows both hands through `CarryGrips`, not the Tool's Grip alone.
- **Reuse before new:** the police and crew draw and holster use the player's `CategoryClips`; the tackle's fall is the ragdoll plus GetUpFront.
- **Personality by parameters:** the 45 crew calm walks come from one gait generator with 15 styles and per-member changes, each on the treadmill audit. [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

---
type: tool
tags: [tool, skills, animation, blender, mcp]
updated: 2026-12-24
sources: ["70 Batches/2026-12-02 Finisher and Dazed Rework With Animation Skill.md", ".claude/skills/animate-roblox-characters/SKILL.md and references/*.md (github.com/dillydog580/animate-roblox-characters, commit 9f73625)", ".mcp.json", "OBT Vault/40 Tools/Animation Skill and Blender MCP.md (same setup)", "70 Batches/2026-12-02 Animation Skill and Blender MCP.md"]
---

# Animation Skill and Blender MCP

The `animate-roblox-characters` skill hand-keys **one** Roblox R6 or R15 clip at a time in an open Blender window that Claude drives through the Blender MCP: inspect the rig, plan the key poses, block, polish curves in the Graph Editor, audit loops and foot contacts, export `.rbxanim` (Motor6D rigs) or FBX (skinned rigs), and render a GIF preview. It is Route C in [[Animation Pipeline]], next to the code-authored viewmodel motion (Route A) and the scripted, headless Blender `_pipeline` (Route B); it replaces neither.

## The official route (developer, 2026-12-09)

Every clip goes through this skill. The developer, 2026-12-09: "remake the last 10 finishers wiht our blender skill /animate-roblox-characters This will be our official route for aniamtion from now on". There is no route picker any more. It replaced the 2026-12-02 rule ("Next time, can ask the user to choose which route/pipeline when making animation"). Routes A and B below stay as history and for what this skill cannot make (the first-person viewmodel motion is code). Decision: [[Admin, Animation and Camera Decisions]]. First use: finishers 4 to 13, [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]].

| | Route C: skill (`animate-roblox-characters`) | Route B: script (`Blender/_pipeline`) | Route A: code |
|---|---|---|---|
| Blender | One GUI window kept open, driven by the Blender MCP; never `-b` | Headless `$B -b ... --python` | None |
| Suits | A single hand-keyed character clip: an emote, a finisher, an interaction, a takedown | Clip sets on the shared player rig (`Crime*` in `animate_player.py`), many rigs at once | First-person viewmodel motion in `WeaponViewmodelMotion` |
| Out | `.blend`, `.rbxanim` or FBX, GIF, audit summary | `.rbxmx` KeyframeSequences, preview page, `upload_anims.py` ids | Code, plus KeyframeSequence export for editing |

## What is installed (2026-12-02)

Shared with OBT: one install in `Documents/Roblox`, reached from this repo through the `CrimeLifeRoblox/.claude/skills` symlink.

- **Skill:** `Documents/Roblox/.claude/skills/animate-roblox-characters/` (MIT; the bundled Cautioned add-on zip is GPL-3.0). Upstream commit `9f73625`. `python3 -I <skill>/scripts/toolchain.py --repository-only` passes; the add-on zip's SHA-256 matches its pin.
- **Blender MCP:** the `blender` server in `Documents/Roblox/.mcp.json`: `uvx --with "mcp[cli]<2" blender-mcp==1.6.4`, `localhost:9876`, `DISABLE_TELEMETRY=true`. 1.6.4 does not cap its `mcp` dependency and mcp 2.x removed `FastMCP`, so the `mcp<2` pin is required. Start Claude Code in `Documents/Roblox`, where that `.mcp.json` lives, for this route.
- **Blender add-on:** `addon.py` (blender-mcp repo commit `3ab8925`, byte-identical `server.py` to the 1.6.4 release), enabled in Blender 5.2.2 LTS. Its socket server binds `localhost` only and starts by itself when Blender opens with a window; under `-b` it refuses to start, so headless runs are unaffected. Keep telemetry consent and the Poly Haven, Hyper3D, Sketchfab and Hunyuan boxes off.
- **Pillow** (GIF encoder) is not installed: run the skill's Python as `uv run --no-project --with "Pillow>=10,<13" python -I <skill>/scripts/build_animation_preview.py ...`.
- **Not fetched:** the R6 IK + FK V2.22 rig. CrimeLife's characters are R15.
- **Cautioned add-on v3.1.3** installed as a Blender extension on 2026-12-02 (see step 5 below); the skill's bundled v2.6.3 is no longer registered.

## Each session on Route C

1. Claude Code started in `Documents/Roblox`, with the `blender` server approved (first time only).
2. The developer opens Blender (GUI); the BlenderMCP tab in the N sidebar shows the server running.
3. Load the skill and follow its phases with the CrimeLife rules below. Working files go to `Blender/_skill/CrimeLife/<Clip>/`, apart from OBT's folders ([[Blender Pipeline]]).
4. Studio side: the **RBXMonkey - Blender Animations** plugin by CAUTlONED (installed 2026-12-02). It now exports rigs only as `.rbxm` (Rigging tab, **Export Rig (RBXM)**, or right-click the model, **Save to File**), which needs add-on v3+. Select a clone of the city's own character; clear any Tool you do not want imported. Several rigs can go in one `.rbxm` (a folder of models).
5. Blender: the add-on is **Cautioned v3.1.3** (extension `bl_ext.user_default.roblox_animations_importer_exporter`, SHA-256 `83b4d296...7a9f2f`, GitHub's digest; skill archive audit passed). Importing an `.rbxm` downloads the body meshes, so it needs Blender's **Allow Online Access** and **Log In to Roblox** in the RBXMonkey tab (OAuth `legacy-asset:manage`, token in Blender's config folder): the developer's clicks. Then `bpy.ops.object.rbxanims_import_rbxm(filepath=...)`. Do not call the skill's `enable_bundled_addon()` (it would register the pinned v2.6.3 over v3); pass around it in `export_rbxanim` only.
6. From the `.rbxanim` to an id (walked 2026-12-02 night): `make_ks.py` in the working folder turns each `.rbxanim` (zlib JSON, `kfs`: per frame `t` and `kf` = joint name to `[12 CFrame numbers, easing, direction]`; Roblox Motor6D transforms, checked in Studio) into a KeyframeSequence `.rbxmx` with only the 15 body joints and the markers, saved as `Blender/_enemies/Player/Player_<Clip>.rbxmx`; `Blender/_pipeline/upload_anims.py 4998611 --prefix Player_Crime` uploads it to the group (Open Cloud, key in `~/.roblox_key`, never printed) and records the id in `Blender/_enemies/ids.json`. Wait for the ids to load in a fresh Play (`Length > 0`).

## Where CrimeLife differs from the skill

CrimeLife's rules win ([[Roblox Skills]]).

| Topic | The skill says | CrimeLife does |
|---|---|---|
| Motion style | Exaggerated, stylized Roblox motion | Route B clip rules: faithful to the rig; one-shots start and end on the idle's first pose; attacks move the upper body only ([[Animation Pipeline]]) |
| Planted feet | Drift up to 0.02 studs | Feet flat, 0.00 above the floor in planted moves, measured |
| Rig | Studio rig builder R15, or the user's character | The city's own character rig, never a stock dummy |
| Questions | One confirmation after the plan and key poses | No route picker since 2026-12-09 (the skill is the route); the plan confirmation is the developer's OK before keys, or the overnight go-ahead |
| Saving and publishing | Asks for publish permission when needed | Never publish; the developer saves ([[Save and Publish Rules]]) |
| Phones | Not covered | Clips that drive touch-visible actions are checked on the emulator like any batch ([[Phone Testing]]) |

## Learned on the first run (2026-12-02)

- **Authenticity:** v3 puts each rig's `__<Name>Meta` empty in a collection named `<rig>.model Rig`; the skill only looks in `RIG:` collections. Set `meta["armature"] = "<armature name>"` (the skill's explicit association); v3 never reads that key. Body parts follow their bones by CHILD_OF constraints, which the skill's `_driven_meshes` misses (its renders framed only the head): patch it at runtime to `authentic_rig._mesh_uses_armature`.
- **City NPC rigs have no Motor6Ds in Edit** (only rig attachments; joints are made at spawn). For a Studio playback check, make the 15 Motor6Ds on a throwaway clone from its `*RigAttachment`s (C0 and C1 = the two attachments).
- **The game's bat grip:** the weapon is square to the forearm. Unrolled (the rest grip) it points 90 degrees ahead of the forearm; with the fist turned over, 90 degrees behind. A level blow lands only up to about 3.8 studs high unrolled; higher needs the turned-over fist, and a standing head puts that fist at the player's own face, so finishers hit low heads (kneeling) or come in on a diagonal. The R15 arm reaches 1.73 studs shoulder to wrist (0.92 + 0.81).
- **Floors:** a side-lying R15 rests on its arm block about 0.9 studs off the floor; lie bodies face down or on their back.
- **Check every frame, not only keys:** most overlaps (bat through the player's own head, arms brushing) appeared in between keys or when the fist rolled; the working folder's `pair_checks` sweeps a whole clip in about 15 s.
- **Swings with a held wrist (round 2):** `cl_anim.swing_arm` places the fist by IK, turns the forearm so the bat's plane faces the swing and bends the wrist (pure flexion) until the bat points along the wanted line, even straight along the arm; `swing_hit` iterates the fist until the bat's point sits on the head's surface. On the frame after a blow, half the head snap and a bat bounce (up, not on through), or the bat goes into the head between keys.
- **The Documents folder is synced:** files rewritten in quick succession (GIF frames, exports) can leave macOS conflict copies named `<name> 2.<ext>`; the GIF encoder counts them. Delete `* 2.*` in the working folder and check exports by keyframe count.
- **A module reload keeps old attributes:** `importlib.reload` re-runs a move file but keeps names the new version no longer sets (a stale `TWO_HANDS` glued the off hand to the bat); every move file states `TWO_HANDS` and `GRIP_HANDS`, even as None.
- **Working folder:** `Documents/Roblox/Blender/_skill/CrimeLife/Finishers/`: `cl_anim.py` (frame-relative posing, IK, bat aim, checks), `clipspec.py` (specs to keys, bake, audits, renders), `pairmove.py` (paired-move pipeline), `arms.py` (the R15 arm model), `qc.py` (joint and self-contact audit), one file per clip, `export/` and `gif/`.

## Learned in round 3 (2026-12-02, the quality audit)

- **Measure joints the anatomist's way** (`qc.audit`): each joint's rotation relative to its parent in the character's rest axes, split into elbow flexion / side / roll, wrist deviation / flexion / twist, knee, waist, neck; self-contact as penetration beyond what the rest pose already shares, the shoulder and elbow regions (0.6 studs) skipped. Round 2's swings, which looked fine, needed 135-176 degrees of forearm roll.
- **The R15 arm:** the shoulder-to-elbow line is 33 degrees off the upper-arm block (treat the block as the bone and every elbow looks bent sideways); the elbow is a hinge about the character's R axis; the wrist reaches 1.657 studs. A 1-stud forearm or fist held in front of the chest needs its centre about a stud in front of the chest's face.
- **Forearm roll is capped by the bend** (measured with qc's mesh depth): any roll up to 35 degrees of bend; past about 45 the rolled block's corner sinks into the upper arm (55 degrees of bend with 10 of roll: 0.17 studs). `arms.roll_cap`.
- **Bake arms joint by joint:** blending the fist's facing between two keys as a direction collapses when they roll the forearm ~150 degrees apart (the bat flips in one frame); interpolate the roll and wrist cock as numbers (`solve_roll`) and the wrist arc and elbow direction in the torso's frame (`arc_wrist_t`, `elbow_t`), or the arm lags behind a twisting torso and cuts into it.
- **Search, then check the blocks:** a point-sampled torso test misses a 1-stud block sinking 0.2; the arm search keeps its best 40 and re-ranks them on every vertex of the arm blocks against the torso, pelvis and head boxes (`arm_clip`; R15 parts are boxes, so the test is exact). For a key that keeps clashing, a small grid over its hand target and bat direction, judged on the baked in-betweens, beats hand-tuning.
- **Targets must be reachable:** the arm search drops an unreachable hand target silently (a deep bend leaves no roll for the bat), and the arm ends somewhere else; check the hand error (`pen`).
- **Two-handed bat grips on R15:** the bat's knob sits in the right fist with 0.09 studs of handle below, so a right-handed two-hand grip holds air; the left fist fits only up the handle (a left-handed grip), and then every searched pose sinks a forearm 0.19-0.45 into the chest or head. `grip_left` / `two_hand` do the joint search when a two-handed clip is wanted anyway.
- **One-handed swing anatomy that works:** forehand: the bat lags back and up (roll about +55 to +78), the forearm rolls palm-up to palm-down over the last 3 frames (about 50 degrees a frame) to about -66 at contact; one-handed backhand: the shoulders stay closed (about 65 degrees turned) at contact with the bat rising into the head; after contact the bat lifts off the head on the next frame (the head is still in the bat's path).
- **R15 feet touch at rest** (32 crossing triangles between the two feet): count foot overlaps against the rest pose.
- **Long Blender MCP calls drop:** a call past ~2 minutes may come back "No data received" though Blender finished; split searches and renders into chunks (50 GIF frames a call) and write results to a file.

## Learned on the gun clips (2026-12-02 night)

- **Working folder `Blender/_skill/CrimeLife/Weapons/`:** `build_rigs.luau` (Offender clones with the game's guns, exported from Studio through the transfer server), `wa.py` (rigs, renders, gun geometry, the arm solvers, `audit`), `wclip.py` (specs -> keys -> bake, `probe`, `search`, `chest_relative`), `ar_clips.py` / `cat_clips.py` (the clip specs), `make_ks.py` (KeyframeSequences: upper / full / legs joint sets), `compose_views.py` (front | side | 3/4 GIF frames). [[2026-12-02 Weapon Clips Per Category and Sprint Remake]]
- **A gun on RightHand is not the hand:** the importer hangs the gun's meshes on the RightHand bone, so `cl_anim.geo` filed them under the hand: the "hand" box was the whole gun and two-handed holds looked unsolvable. Clip tests use body-only geometry (`wa.body_geo`).
- **qc reads only rendered parts:** a hidden rig audits clean with nothing checked; `wa.audit` solos its rig first and refuses fewer than 15 parts.
- **The arm model's elbow preference** (`arms.arm_frames`) is the upper arm's rest "back" axis carried by its rotation (`wa.elbow_dir`), not the elbow's offset from the shoulder-wrist line (47 degrees apart on R15); and the solve keeps only the part of a preference across the arm: a preference nearly along it flips the elbow.
- **IK on every frame flips elbows and breaks wrists between distant keys:** solve at the keys only (clean solvers: arm search re-ranked on the blocks, left elbow scored by where it actually points, down-ish candidates only); in-betweens follow the Catmull-Rom arc of the key rotations; the left hand is re-solved onto the gun only between two gun contacts, with the arc's own elbow. A key with `lkeep` keeps the previous key's left elbow; `rest` keys use the idle's exact arms; `free` keys reach with a neutral wrist.
- **Near full stretch the elbow chatters** (25 to 5 degrees of bend over 0.04 studs of target): a soft reach (`wa.soft`) eases the last 0.17 studs; the hand may fall up to ~0.07 short.
- **No overshoot:** interpolated values stay between their two keys, held values stay put, loops weld their seam frame bit for bit (a hand near 180 degrees from rest read 359.99998 degrees apart in the FINAL audit).
- **Kinks, not speed:** a frame's turn far off the mean of its neighbours' is a pop (a stop then a fast start, chatter); a fast eased swing is not. An "out" or "snap" segment straight after a stop makes one.
- **Blocky hands on guns:** the hand is a 1 x 0.3 x 1 block: a wrist target sits a hand-length off what the fingers touch; long guns' fore-ends are out of the left hand's reach at their size (rifle well 0.7, shotgun pump ~1.2, RPG grip ~2 studs ahead of the trigger hand).

Related: [[Animation Pipeline]] · [[Roblox Skills]] · [[Tools MOC]]

## Learned on the civilian clips (2026-12-03)
- **Working folder `Blender/_skill/CrimeLife/Civilians/`:** `civ.py` patches `clipspec.build` with `"ik": {"Right" / "Left": ("head" | "char", point, elbow_dir[, flex])}` (hand targets in the head bone's frame, X right, Y up, Z back, or the character frame from the root's ground point), `search_hand` / `probe_hand` (arm sinking, hand-to-head gap, arm against arm), `make` (bake + FINAL audit + qc), `make_audit`; `civ_clips.py` holds the four specs and `tremble` (fear shake in whole cycles so the loop seam stays welded). `Civilians_work.blend` (rig `__CL_Unarmed_Armature`), `export/`, `gif/`. Packaging: `Weapons/make_ks.py Player_Civ` (full body rows).
- **Hands on the head:** the R15 wrist can't come within ~1.3 studs of the shoulder; hands behind the head need the head bowed (35 degrees) to touch without sinking; the ear is aimed at with `flex`.
- **A tremble at a non-integer cycle count breaks the seam** (1.7x looked fine mid-clip): use whole cycles.
- **The left arm's absolute clip depth reads 0.19 at rest** (arms flush with the torso): judge by qc's rest-relative self-penetration. [[2026-12-03 Eight Bug Fixes and Street Civilians]]
- **Arrest and civilian hit clips (2026-12-03):** `Civilians/arrest_clips.py` (CopCuff, Cuffed, CivHitBack, CivHitSpin, CivHitGut, CivFlinchDuck, CivFlinchTurn) on the same rig and `civ.make`; GIFs rendered with `civ.review(action, frames, "gif_<Clip>", size=300)` into `Weapons/review/gif_<Clip>/`, then `Weapons/compose_views.py` and the skill's `build_animation_preview.py` (30 fps) into `Civilians/gif/`. About 0.58 s a view at 300 px: keep one call under 2 minutes (about 60 frames). [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## Learned on the get-up clips (2026-12-04)
- **Whole-body clips from lying to standing:** `Civilians/getup_clips.py` wraps `clipspec.build` with per-side plants (`plantLeft` / `plantRight` = (dr, df, du, yaw, pitch), `kneeLeft` / `kneeRight` = a direction) that every frame solves by IK; `derive` turns a key written as joint angles into those numbers (grounding first, with the planted legs when both feet stay on a spot). The shared `wclip.sample` blends `feet` plants only between two planted keys, switches at half-way otherwise and drops knee vectors.
- **A clip cannot move the root:** end on the rest pose and let the game place the root from the first frame's hip offset, measured on the clip in Studio (the part's centre, not Blender's joint: 1.5 vs 1.3 studs).
- **Review cameras for a lying body:** `getup_clips.review` frames a wider orthographic view (scale 8.4) centred behind the root; `wa.cameras` is fixed for a standing body.
- **Arms near a reclined or folded body:** keep hands planted wide of the shoulders (±1.8 studs) and route arms out and up between keys (an extra key with the arms out to the sides): swung forward low they cut the thighs, straight behind they graze the back. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]

## Learned on the crawl, stomp and phone clips (2026-12-05 night)
- `crawl_clips.py` on `Crawl_work.blend` (a copy of Civilians_work.blend) reuses `getup_clips.derive` / `review`; export with the `enable_bundled_addon` bypass, `make_ks.py` entries (Crawl full / Action4 loop, Stomp full / Action4, PhoneEar `rarm` / Action2 loop), `upload_anims.py 4998611 --prefix Player_Civ...`.
- A lying body's hands by IK in the character frame never got ahead of the head (the arm model's elbow range): the crawl's arms are joint angles (a forward raise of about 160 points along the floor when face down). [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]

## Learned on the crew ability clips (2026-12-06)
- `crew_clips.py` on `Crew_work.blend`: helpers `pose(body, ik, knees, **arm_kw)`, `UP(torso, head)` for upper-body clips, `TOOL_ARM` keeps the right hand's Tool low; `KNEES_OUT` for squats (knees over the toes, not into each other).
- **A hand to the mouth puts the forearm through the head** at Roblox proportions: the whistle became point and wave. Keep IK hand targets in front of the face (Forward about 4.1 or more at head height).
- **A hip lift of a few hundredths in a raise pose shows as foot drift** in the audit (0.04 on the slam): keep hips at 0 in poses with planted feet.
- **The waist breaks past about -30 degrees** of UpperTorso pitch on a squat: the slam uses -28 plus LowerTorso -20.
- GIFs on a budget: `civ.review` every second frame at 240 px (7 clips in two calls, 49 s and 79 s), `compose_views.py`, then `build_animation_preview.py --fps 15`. [[70 Batches/2026-12-06 Crew Ability Clips|2026-12-06 Crew Ability Clips]]

## Learned on the crew prop idles and the sprint legs (2026-12-07 night)
- **The prop idles:** `crew_idle_clips.py` on `Crew_work.blend` builds CrewCountCash, CrewCoinFlip, CrewCards and CrewFlask as arm layers. `STILL = UP((0, 0, 0))` leaves the torso and head to the idle underneath.
- **Hand height:** hands first sat too high and tight on the chest. Measure the rig's real body heights, then aim the hands at the belt with bent elbows.
- **The flask:** a lift to the eye covered the face. The hand goes to the chin beside the face instead, and the prop itself rises to eye level.
- **A flying prop:** the coin is keyed on its own `Coin` Motor6D (a hook in `make_ks`), so the clip flies it about 2 studs and catches it. At the wait pose the torso's up is the hand's -Z, so the coin flies along that.
- **Grips are measured in Studio, not Blender:** freeze the clip on a bench rig at its hold frame, then set the prop upright on top of the fist (`Crew.Config.PROP_IDLE`, `HeldProps.GRIPS`).
- **A legs-only copy without Blender:** the stock rig uses AnimationConstraints, so read Attachment0 and Attachment1 as C0 and C1. Pull the legs joints' keyframes out of Studio as quaternions and write a KeyframeSequence with `make_ks`'s pose writer, then upload. Done for `SprintLegs`, from the civilians' run.
- [[70 Batches/2026-12-07 Night Real Names Idles Props Police Crew Polish|2026-12-07 Night Real Names Idles Props Police Crew Polish]]

## Learned remaking finishers 4 to 13 (2026-12-09)
- **Block R15 arms can't cross the chest.** Crossed arms clipped 0.5 studs, and a search found 0.206 at best. Hands on the hips clip as well. Use hands at the belt with the thumbs in (finisher 13).
- **Keep a limb in one mode for the whole clip.** An arm that switches FK to IK between keys pops or flips (101 to 157 degrees on finisher 12's left arm). Keep the free arm FK throughout.
- **The thighs touch at the crotch when the hips yaw.** The R15 thigh blocks always meet there, about 0.07 studs, hidden. Accept it; don't chase it.
- **The solver clamps a swing's direction `b`, so `swing_hit` can miss.** Re-measure the hand and the bat tip (`HAND`, `BAT`) after any change to an impact key. Finisher 12 missed by 0.36 studs until then.
- **Body checks count the enemy's gear.** The vest, mask and tactical knife are counted. Lower its arms or stagger it rather than move the blade through them.
- **A forward push needs `hold`.** A keyfix's forward push only holds with `hold`. A smoothed push swings a held blade, so use `keep_hand` with it.
- **Reloading the specs.** `importlib.reload` keeps stale module attributes. Re-exec the spec file when a constant is renamed or removed.
- **Blender temp textures.** Temp textures are cleaned away between sessions, so re-make review materials. The bat mesh sits on RightHand. The `rf` flex does nothing.
- **The MCP namespace is per call.** Re-import the modules in every `execute_blender_code`.
[[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## Learned on the driving clips (2026-12-11)
- **Seated clips on the standing rig:** make them waist-and-neck layers (make_ks "torso") over the game's seated pose; the seated legs and lap can't be posed on the standing rig (hands on the lap put the forearms 0.2-0.3 into the belly).
- **Hands on a steering wheel are the game's IK,** not the clip's: the preview arms only stand in. R15 hands and forearms are a stud wide, so two hands on a 0.5 rim meet in the middle; grip 0.62 out at 70 degrees.
- **Sign check by numbers:** the rig's side angle leans right when positive (the head 0.21 studs right of the waist at +7); the head bone's -Z is its facing.
- **Renders cost about 1 s a view at 200 px:** 88 frames x 3 views took three calls of 60-120 s. `Drive_work.blend`, `drive_clips.py`, `gif/DriveClips.gif`. [[70 Batches/2026-12-11 Driving Polish Reset Self-Righting Drive Animations|2026-12-11 Driving Polish Reset Self-Righting Drive Animations]]

## Learned on Ryder's locomotion and the carry (2026-12-11 night)
- `ryder_clips.py` on `Ryder_work.blend` (a copy of Crew_work.blend). Importing `crew_clips` / `getup_clips` makes
  `CS.build` getup_clips' version: it **ignores a `"feet"` field** (forced FK); plant feet with `plantLeft` / `plantRight`
  `(dr, df, du, yaw, pitch)` plus `kneeLeft` / `kneeRight`. The first walk drifted 2.0 studs because of this.
- **In-place locomotion audit:** a walk's planted foot slides backward in the rig's own space by design. Parent the
  armature to an empty keyed forward at the clip's ground speed (`treadmill_audit`), so a planted foot stands still in
  world space for `audit_action`; remove the empty after.
- Match the ground speed to the game: EnemyAI plays the walk at speed / 14.5 and the run at x1.3, so the feet travel
  14.5 and 19 studs/s per clip second. Roblox's 14.5 to 16 studs/s is a jog for a 5-stud rig: a "walk" there reads as a strut.
- **Two-hand carry:** hands nearer than R 1.4 or lower than U 3.6 clip the forearms into the UpperTorso (0.05 to 0.21);
  `civ.search_hand` found R 1.4, F 1.3, U 3.6 (elbows about 65°).
- The R15 elbow joint sits outboard of the shoulder at rest (33° from vertical): a measured "abduction" there is the
  block geometry, not a bad pose.
- Run QC: knee flex over 150° and the elbow crease limit (78°) are what fail first; soften the swing points and keep the
  elbow plus swing under 78.

## Learned on the injury clips (2026-12-17)
- `injury_clips.py` on `Injury_work.blend` (a copy of Crawl_work.blend); `mirror(spec)` turns a right-side key into the left one (names swapped, side and twist negated, plants' dr and yaw, knees' r, IK points' x).
- **No hand across the chest:** every free-hand target on the other shoulder, the chest or a cradle in front of the belly sank the forearm 0.19 to 0.34 studs into the torso (qc, rest-relative), whatever the hunch or twist. Hands stay on their own side, in front of the face (CivScared's warding spot) or behind the bowed head (CivGetDown's).
- **Gait speed is capped by reach:** a stance long in time at a fast treadmill asks for a step longer than the R15 leg (4.4 studs at 6 studs/s slid 1.24); one foot must be down all the time (hurt + good stance >= cycle) and each stance <= 1.8 studs, so the limp runs at 3.6 studs/s and the game scales its rate.
- **A jolt from rest pops:** a reversal right after a fast start flags `pop`; an "out" ease into the jolt over 3 frames passed. [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## Seat clips (2026-12-22)
- `DriveBy_work.blend` and `driveby_clips.py` (`Blender/_skill/CrimeLife/Civilians`) made `SeatSlouch`, `WindowSmashL`, `WindowSmashR` and `LeanOut`. A clip meant to be played over another one exports only the joints it owns (the `noarms` set), or it fights the arms of the clip below. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## Learned on the tycoon clips (2026-12-23)
- `Civilians/tycoon_clips.py` made `TycoonPress`, `TycoonLoad`, `TycoonBar`, `TycoonSort`, `TycoonRadio` and `TycoonRip`. **Pose for the machine, then measure in Play:** the hand's world position against the button, wheel or tub, and move the worker's step from the marker (`TycoonWorkers.POST`), not the clip.
- **A machine needs something to hold.** The press got a button and a valve wheel, the loader a low crate, the bar a glass: hands in the air read as broken.
- **A part that is ripped off changes hands at a moment of the clip** (`ScrapService.OFF_AT` 0.65 s), with the carry pose already playing under it. [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]

## Learned on the thirty newcomers' sets (2026-12-24)
- **Queue long work.** An MCP call gives up after two minutes while Blender works on, and its answer is lost. `Civilians/queue_jobs.py`: `Q.add([(label, fn, args)])`, results in `queue_log.json` (read the LAST job's `left`).
- **A member is one row each** in `crew_motion.IDLES` / `RUNS`, `crew_walk_clips.MEMBERS` (passive walk) and `crew_holds.STYLE` or `LEGEND`; `M.make('Key')` bakes, audits and exports. Skill: `crimelife-add-crew-member`.
- **Hands in the CHEST frame** ride the breathing and the lean. A hand nearer than 1.35 studs to its own shoulder puts the forearm in the chest at any elbow angle: move the hand forward, do not turn the elbow. A torso lean over 30 degrees opens the waist.
- **Holds were slow because every bad grip was audited in full.** `crew_holds.make` now rejects on a coarse pass and audits a clean one whole; `wa.clip_depth` runs on numpy; `right_grip_clean` stops when no later candidate can win. About 5 minutes a member became about one.
- **See clips on dressed bodies without Play:** in Edit, `track:Play(0)`, set `TimePosition`, `AdjustSpeed(0)`, `animator:StepAnimations(0.0001)`, then a capture. The skinned clothes follow in Edit too.

---
type: batch
tags: [batch, finishers, animation, blender, skill, route-c, enemies, melee]
updated: 2026-12-02
sources: ["[[2026-12-02 Rework Finisher and Dazed With Animation Skill]] (prompt, picker answers, the developer's later message)", "Blender/_skill/CrimeLife/Finishers/ (Finishers_work.blend, cl_anim.py, clipspec.py, pairmove.py, dazed.py, finish1-3.py, export/, gif/, review/)", "Studio session 2026-12-02 (local file Crimelife city.rbxl): rig export helper, pose check on a throwaway clone"]
---

# Finisher and Dazed Rework With Animation Skill

**Round 2 (redo) built and exported; waiting for the developer's review of the GIFs. Nothing uploaded, nothing wired into the game.**

## Round 2: the redo (after the developer's references)
The developer on the round 1 GIFs: the old swings were already wrong and round 1 copied them ("you hit starting from the rise and to the bottom and you hold the bat downwards"); swings should look like a baseball swing, a golf follow-through and sword sweeps ("redo from your own ways"). Pickers: bend the wrist to hold the bat along the arm line (the weld stays the game's gear weld; arcs from hips, shoulders and elbows); swings 1 forehand sweep, 2 forehand then a slow charged backhand, 3 two-handed home run with a high finish; the enemy takes the hit standing, is spun, then falls. Dazed unchanged.
**New solver** (`cl_anim.swing_arm` / `swing_hit` / `left_grip`): the fist placed by IK, the forearm turned so the bat's plane faces the swing, the wrist bent in pure flexion until the bat points where the arc needs it (along the arm when swung out); impacts iterate until the bat's point 2.3 studs out sits on the head's surface. The two-handed grip stacks the left fist under the right (a right-handed batter's grip).

| Clip | Frames | Gap | Impact frames | Enemy still at | What it does |
|---|---|---|---|---|---|
| CrimeFinish1 / CrimeFinished1 | 70 / 100 | 3.9 | 22 | 61 | Forehand sweep: coiled sword-style (arm extended back, the bat continuing it, the left arm forward); unwinds, the arm and bat swing out wide on the right and round level onto the left temple; the follow-through rises up and over to the left and is held while the enemy goes down. Enemy: head snapped round, spun to its right, the left foot crosses, falls face down away from the player |
| CrimeFinish2 / CrimeFinished2 | 82 / 100 | 3.3 | 13, 46 | 74 | A quick forehand onto the left temple; the follow-through folds the arm across the chest into the backhand coil; held, trembling (26 to 38); the backhand sweeps back out onto the right temple and rises. Enemy: snapped to its right, a stagger and a wobble on its feet, straightens; the backhand spins it left, it stumbles back and falls onto its back |
| CrimeFinish3 / CrimeFinished3 | 76 / 100 | 3.6 | 24 | 54 | Home run: a batting stance (bat up and back over the right shoulder, both fists); loads, hips fire, shoulders follow, the bat lags then comes round level onto the temple; bounces off and rises into a high finish behind the left shoulder (both hands). Enemy: launched back and spun to its right, a step, over onto its back |

On the frame after each blow the enemy's head is already half snapped and the bat bounces up instead of carrying on through: without that the bat went into the head between keys. Round 1's specs and GIFs are kept as `finish1_v1.py` to `finish3_v1.py` and `gif/v1/`.
Round 2 verified: FINAL audits pass for all six finisher clips (player feet drift at most 0.012 studs in the home run, where the hips turn furthest; the rest under 0.00005); `pair_checks` on every frame of all three: no bat in the enemy or in the player's own body, no body in the other; bat to head at the impacts 0.022 (1), 0.014 and 0.042 (2), 0.010 (3); exports re-made and checked by keyframe count; GIFs read back (100 frames each, 3.33 s, loop 0, disposal 2). Not verified: the swinging arm peaks at 75 to 86 degrees a frame on the bounce right after each blow (a strike); the in-game look (no upload yet).

## Round 1 (superseded by round 2)

## Asked for
Rework the finisher and dazed animations with the `animate-roblox-characters` skill (Route C). Pickers: the same three moves redone; Dazed as "stumbling dizzy"; GIF previews before anything goes into the game, new ids. Mid-task the developer: "work on all 7 animations, then I'll review then you can export it into the game". Full wording: [[2026-12-02 Rework Finisher and Dazed With Animation Skill]].

## What changed
**Toolchain (Route C made to work with today's plugin).** RBXMonkey (Studio) now exports rigs only as `.rbxm`, which the skill's pinned Cautioned add-on v2.6.3 cannot read. Picker: update. Cautioned v3.1.3 downloaded from GitHub (SHA-256 `83b4d29659963a2d552cb3069b27436c4c6409ce154e1cf484f1fec1127a9f2f`, equal to GitHub's published digest), passed the skill's `--audit-archive` (no dynamic code, no process calls; network only in OAuth, mesh fetch and the localhost live-sync files), installed as a Blender extension (user_default); the runtime v2.6.3 unregistered. The `.rbxm` import downloads body meshes, so it needs a Roblox login inside Blender (OAuth scope `legacy-asset:manage`, token in Blender's config folder): the developer logged in (picker). Live sync stayed off. See [[Animation Skill and Blender MCP]].
**Rigs.** Two Offender clones exported from Studio in one `.rbxm` (`AnimRigs_Export`, removed afterwards): `CL_Enemy` (with its accessories) and `CL_Player` (no accessories, the Baseball Bat welded exactly as an equip: RightGripAttachment and the tool's Grip). Imported as `__CL_Enemy_Armature` (origin, faces +Y) and `__CL_Player_Armature` (faces -Y). Both pass the skill's `inspect_authenticity` as `studio-motor6d-import` once each `__*Meta` empty carries an `armature` key (v3 names the collection `<rig>.model Rig`, not `RIG:`). 1 Blender unit = 1 stud (root at 3.19 in both). The tool Handle and the dynamic Head mesh are hidden (Transparency 1 in the game).
**Posing helpers** (working folder, not the game): `cl_anim.py` turns angles in the character's own frame into pose-bone quaternions and keys through the skill's `apply_pose`; exact two-bone IK for planted feet and the off hand; `bat_exact` aims the bat (square to the forearm, wrist neutral) onto a contact point; `pair_checks` tests the bat against the enemy and against the player's own body, the two bodies, and the floor on every frame. `clipspec.py` (spec to keys, per-frame bake with overlap and IK feet, sharp impact handles, audits, review renders), `pairmove.py` (the shared pipeline for moves 2 and 3).
**The seven clips** (30 fps; frame 1 = time 0):

| Clip | Frames | Gap | Impact frames | Enemy still at | What it does |
|---|---|---|---|---|---|
| CrimeDazed | 1-120 (+121 seam) | | | | Woozy; sways forward-left, arms out, a catching half step at 31; back right and shakes the head (42-56); steps home at 75; hip circle while the left hand rubs the temple (84-96) |
| CrimeFinish1 / CrimeFinished1 | 70 / 96 | 4.0 | 22 | 84 | Skull crack: the enemy's knees give and it drops onto both knees as the bat goes up; the fist turns over, the bat is cocked behind the head (off hand up front), the elbow pivots it over onto the crown, angled 38 degrees in from the right; recoil; the enemy sways on its knees and falls face down to its right |
| CrimeFinish2 / CrimeFinished2 | 80 / 112 | 3.3 | 13, 46 | 80 | Two blows: a level swing in from the right onto the left temple; the enemy staggers a step and goes down on its right knee; the bat goes up behind the head and is held trembling (30-38), then the charged blow comes over onto the crown over 8 frames; the enemy falls back onto its back |
| CrimeFinish3 / CrimeFinished3 | 76 / 104 | 3.4 | 24 | 63 | Home run: a wide stance, coiled right with the bat upright by the head in both hands; hips fire, then shoulders; level onto the temple; the follow-through rises over the left shoulder; the enemy is spun and driven back, its left foot crosses, it falls face down away from the player |

Every player clip starts and ends on the same ready hold (right arm forward, bat upright), the game's tool hold, so the hand-back after the Kill frame does not snap. Every Finished clip starts on CrimeDazed's first pose.
**Exports:** seven `.rbxanim` in `export/` through the skill's `export_rbxanim` (its `enable_bundled_addon` call bypassed for the call because v3.1.3 is registered; everything else the skill's own code). Format: zlib JSON, a CFrame per joint per frame. Checked in Studio: finisher 1's impact frame built as a KeyframeSequence (15 body joints) and played on a throwaway clone of the player rig with Motor6Ds made from its rig attachments: the right hand, left hand, head and right foot land where Blender has them to three decimals. The files also carry face and accessory bones (strip them before upload: they would hold dynamic-head faces neutral).
**Previews:** `gif/Dazed.gif` (120 frames, 4.00 s), `Finisher1.gif` (96, 3.20 s), `Finisher2.gif` (112, 3.73 s), `Finisher3.gif` (104, 3.46 s): 512 px, three-quarter side view of both rigs, shared palette, loop 0, disposal 2, 30 fps (read back).

## Decisions
- Round 2 (pickers): the wrist bends to hold the bat along the arm line, the weld unchanged; finishers are sweeping arcs (forehand; forehand then charged backhand; two-handed home run with a high finish), never top-to-bottom chops; the enemy takes the hit standing, is spun, then falls (face down or on its back; never on its side: an R15 arm block props it); every finisher ends on the ready hold; gaps 3.9, 3.3, 3.6. Round 1's kneeling skull crack is dropped. [[Weapon and Combat Decisions]]
- The Blender add-on for Route C is Cautioned v3.1.3 (the skill pins v2.6.3, which today's RBXMonkey cannot feed). [[Admin, Animation and Camera Decisions]]

## Asset sources
World: the Offender NPC (`Workspace.EnemySpawns.OffenderSpawner.Offender`) cloned for both rigs; the Baseball Bat (`ServerStorage.Weapons`). No Creator Store or new meshes. Tools: Cautioned Blender add-on v3.1.3 (GPL-3.0, GitHub release 3.1.3).

## Statement check
- "rework the finisher and dazed animation ... use the animate roblox character github skill": all seven made in the skill's GUI Blender through the Blender MCP, with its phases (inspect, plan, block, blocking audit, Bezier polish, final audit, export, GIF). Met; the plan and key poses were not confirmed by the developer before keys (the developer left and asked for all seven, then review): they are in this note and in the GIFs.
- "Same 3 moves, redone": skull crack, two blows with a charged second, home run. Met, with the skull crack restaged on a kneeling enemy (geometry, see Decisions).
- "Stumbling dizzy": a half step, arms out for balance, head shakes, back to the same spot. Met.
- Earlier statements: "the melee weapon would go through the head and body": `pair_checks` on every frame of every finisher: no bat inside the enemy or the player's own body, no body inside the other. Met. "make the enemy feel that feedback hit": hard impact handles, head driven down or snapped round on the frame. Met. "Use your elbow as the pivot, not the wrist": wrist neutral on every frame; the chops pivot at the elbow. Met. "make him collapse realistically, no max duration": every enemy falls fully and lies still before its Kill frame. Met. "The second swing is more slow like a charged hit": held and trembling 30-38, the swing over 8 frames. Met. "don't spin the whole torso ... legs stay in the stance": player feet planted on every frame (drift under 0.00005 studs). Met. "welded where the weapon is perpendicular to the palm, just like other gears": the bat is welded by the game's grip in Blender, so every frame shows what the game will show. Met.
- "GIF previews first": four GIFs; nothing uploaded or wired. Met.

## Verified
- Skill audits: BLOCKING and FINAL `audit_action` pass for all seven (loop seam for Dazed; planted-foot drift at most 0.00005 studs; all curves Bezier, none on meshes).
- `pair_checks` on every frame (finisher 1: 96 frames, 2: 112, 3: 104): no bat-in-enemy, bat-in-self or body-in-body. Bat surface to head at the impact frames: 0.013 (1), 0.015 and 0.048 (2), 0.044 (3) studs (touching).
- Planted soles at 0.00 above the floor (measured); bat reach error 0 at every key.
- Studio pose check (above): export convention equals Roblox Motor6D transforms.
- GIF metadata read back (frames, size, duration, loop, disposal).
- Studio left as found: `AnimRigs_Export` removed, camera home, nothing saved by me.

## Not verified
- The clips in game: no KeyframeSequence import, upload or Play test yet (after the review).
- Joint speed: the strikes peak at 45 to 55 degrees a frame on the swinging arm (finisher 1 frames 18 and 22; a bat strike), above the 35 degree guide; the enemies' head snaps at 53. Everything else is under 35 to 45.
- Shin corners dip up to 0.2 studs under the floor at deep knee bends with flat feet, and a few in-between frames of the falls dip a foot or hand 0.1 to 0.2 (hidden by the floor); the enemy's knife accessory sinks under the lying body (ignored for grounding on purpose).

## Left open
- The developer reviews the four GIFs. Then: strip face and accessory bones, build KeyframeSequences (`.rbxmx`), upload under group 4998611 with new ids (old ids kept in a comment), update `Combat.Clips` and `Enemy.Scripts.Finishers.MOVES` (gap, impacts, length, kill: proposed kills 90, 86, 70), test in Play.
- The skill's pin still names add-on v2.6.3 and its `export_rbxanim` re-registers it: the pin wants updating (with the developer) if Route C stays on v3.
- The Roblox login in Blender stays saved until the developer logs out in the RBXMonkey tab (and can revoke the app in Roblox account settings); Blender's "Allow Online Access" is on.

## Links
[[Enemies and Spawner]] · [[Melee]] · [[Animation Skill and Blender MCP]] · [[Animation Pipeline]] · [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

---
type: batch
tags: [batch, bugs, civilians, npc-ai, animation, sound, ragdoll, prompts, overheads]
updated: 2026-12-03
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-03 Eight Bugs and Civilians.md", "CrimeLifeRoblox/CityScripts (the mirrors changed in this batch)", "Blender/_skill/CrimeLife/Civilians/ (civ.py, civ_clips.py, Civilians_work.blend, export/, gif/)"]
---

# 2026-12-03 Eight Bug Fixes and Street Civilians

Place: Crimelife City, local file `Roblox Games/Crimelife city.rbxl` (saved; never published). Blender: `Blender/_skill/CrimeLife/Civilians/Civilians_work.blend` (saved).

## Asked for
Eight bugs, then street civilians. Verbatim request and the picker answers: [[2026-12-03 Eight Bugs and Civilians]].

## What changed

### The eight bugs
1. **F and E overlapping on the SlowFoods back door.** The key holder now sees only "Use Key" and everyone else sees only the lockpick: the prompts carry `ShowIfPlayerAttribute` / `HideIfPlayerAttribute` = `SlowFoodsKey`, and `PromptUiController` hides a prompt per player by those attributes. [[Robbery Prompts]]
2. **A jump or fling when running over a corpse.** `RagdollController` tags every dead body `Corpse`; the new `CorpseClient` moves its parts into the `Corpse` collision group on each screen. `Corpse` doesn't collide with Default, Corpse, Ragdoll or CarrierLedge. The bodies still lie on the floor and shots still hit them. A client-side `CanCollide = false` didn't hold, because the Humanoid writes the torso's CanCollide back every step. [[Ragdoll]]
3. **Each melee weapon gets its own sound** (swing / hit, ids under Asset sources): Crowbar metal pipe hit, Baseball Bat wood whoosh and 2x4 body hit, Fire Axe heavy whoosh with the axe hit, Machete sword swish and machete slash; the Thug's crowbar matches the player's. [[Melee]]
4. **The crash sound when an enemy dies** was the finisher's last blow playing the weapon hit twice at half speed. It's now a plain hit, and the new `Enemy.Scripts.DeathGrunt` plays a short grunt on every enemy and officer death (picker "Short grunt"). [[Enemies and Spawner]]
5. **Enemies hurt you during a finisher.** `Finishers.takingDown` adds an invisible ForceField `FinisherShield` while `TakingDown` is set. [[Melee]]
6. **The bat left floating after a quick unequip while turning.** The back or pocket copy was cloned one step late, after the server's out-of-step part update had moved the bat's Body 5 studs off its Handle. It's cloned at `ChildRemoved` now (worst gap 5.44 to 0.98 studs). Other weapons use the same path. `BackHolsterClient`.
7. **Unreadable health number on enemy overheads.** The kit padded the 10 px number 4 + 4 px, leaving 2 px of text. It has its own UIPadding now, and the bar went from 0.25 to 0.36 (text 2 to 9 px at 24 studs). [[Nameplates and Billboards]]
8. **Health bars going sideways.** A low fill shrank the kit's pill art into an upright capsule. The fill now keeps the track's width inside a clipping `Healthbar` holder (enemy and player plates). `HealthManager` is event-driven. `KitMap` points at `Healthbar.Fill`.

### Street civilians (new system: [[Civilians]])
- **Looks:** `Civilians.AvatarPool` holds 230 user ids of blocky, dressed avatars, screened in Studio from 1,831 random ids (picker "Stored pool"). A civilian takes the look only: no username is ever shown, the head is the classic one, the scale is evened out. They get first names from a list ("Taylor", "Lucia").
- **Crowd:** `Civilians.CivilianService` (one server brain, `CivilianRunner` starts it) keeps about 20 around the players (picker). They appear out of every player's sight on a footpath 70 to 190 studs away and are gone past 320 studs. They walk with the player's own idle, walk, run and jump clips.
- **Street life:** legs along the footpaths (`PolicePatrols.walkway`, now shared, any footpath); at a leg's end something to do: look round, a phone call, a wave at a passing player; sometimes a chat with another civilian (one talks, the other listens).
- **Landmark visits:** SlowFoods, Bank, Gas2Go and NewsStation. Civilians walk in and take a place in a staff member's queue on arrival, play the landmark's own counter clips (Bank: lean, typing; Gas2Go: counter, lean; SlowFoods: lean, counter; NewsStation: lecturing, alert), and the staff answer. Then they step aside to an after spot for the landmark's after clips and walk out. Casino: no visits (no counter staff).
- **Talking:** police-style bubble lines over the head (through `PoliceRemotes.Callout`, `PoliceClient`'s bubble) and E talk (`CivilianClient`, picker "Lines + short talk"). The talk uses the NPC chat thread (`DialogModule`): a greeting, then "Heard about any easy money?" (the robbery states, as the city map reads them), "Seen any cops around?" (the nearest officer, compass and distance), or goodbye. A player with 2 stars or more is turned away. The civilian stands still and faces you while it lasts. `DialogModule` gained an `ended` signal and `destroy()` for NPCs that come and go.
- **Crime reactions (all four picked):**
  - Robbery: civilians indoors at the robbed landmark cower until it's over, then leave. Indoors means under the landmark's roof and within 45 studs of its staff. Civilians near the entrance flee.
  - Aimed at: a gun from up to 60 studs makes them duck, scared, and they flee once the gun is off them. A gun from 20 studs or less means hands up; held for 1.6 s it's a hold-up and cash drops (15 to 45, through `CashService`). Once the gun is off, they phone the police.
  - Panic scatter: gunfire within 80 studs (`ShotResolver` fires a new `Shot` event for every resolved gunshot, never a melee swing) and kills make them run.
  - Witnesses call the police: a civilian who sees a player's crime moves off a little and phones. 6 s later that player's heat rises by 0.5, unless the caller was stopped first (killed or held up). A 25 s cooldown per caller.
  - Fear by reputation: at 2 stars civilians within 22 studs walk off quickly; at 4 stars, within 45 studs, they run.
  - Bystanders leave after a robbery (city idea pick).
- **Killable:** a civilian dies like any NPC (ragdoll, `Corpse` tag, the grunt, the talk prompt removed) and is cleared after 20 s. Hurting one is a crime within 45 studs and a kill one within 70 (others scatter; one may call). Gang and police stray shots don't hurt them (`canDamageHumanoid`). `NpcFaces` gives them the civilian faces.
- **Collision:** the `Civilians` group is registered in the place itself and doesn't collide with Civilians, Corpse, Ragdoll or CarrierLedge. It still collides with Default, so players bump them.
- **New clips (Route C, animate-roblox-characters):** CivScared (61 f loop: crouched, warding off, glancing round, a flinch), CivGetDown (61 f loop: on both knees, hands on the back of the head, peeking), CivHandsUp (49 f loop: hands up beside the head), CivPhone (91 f loop: phone at the ear, weight on one leg, nods and free-hand gestures). Built on `__CL_Unarmed_Armature` through the weapon clips' pipeline plus `civ.py` (hand targets in the head or character frame; `flex` aims a hand that sits inside the arm's shortest reach, like the ear), with a fear tremble (whole cycles, so the seam stays welded). **Not uploaded:** the GIFs go to the developer first. Until then, CivilianService uses interim ids: the heist civilians' Scared clip for scared, get down and hands up, and a standing idle for the phone.
- **Fix on the way:** `ShotReplication` guards a far shooter's Tool that streams in before its Handle (it errored at the Bank).

## Decisions
- Picker answers: see [[2026-12-03 Eight Bugs and Civilians]] and [[Enemy and World Decisions]].
- Claude's numbers: 20 civilians, spawn 70 to 190 studs, gone at 320; walk 7, hurry 11, run 19; hold-up within 20 studs for 1.6 s, duck within 60; panic 80; call after 6 s for 0.5 heat; fear 2 stars / 22 studs (walk off), 4 stars / 45 studs (run); cash 15 to 45; a body stays 20 s.
- Queues: a place is taken on arrival, not when setting off (a place held from across the city stalled the queue at Gas2Go).
- Indoors is roof plus staff, not the landmark model's box: the model also holds the lot outside, trees and parking (177 by 233 studs at SlowFoods), and nearly every civilian cowered.
- The plan confirmation for the four new clips is folded into the GIF review: the developer approves the GIFs, then they're uploaded and the four ids swapped.

## Asset sources
- **Avatars:** stored Roblox user ids (looks only), screened in Studio. No usernames shown.
- **Melee sounds (Roblox library, set on each tool's `Sounds` in `ServerStorage.Weapons` and the Thug template):** Crowbar swing 6241709963, hit 9113500380; Baseball Bat swing 9120972444 / 9120972321, hit 9113502506; Fire Axe swing 9120972689, hit 111155812664366 (the axe hit every melee used to share, now at 0.3); Machete swing 9119750035, hit 9116334387.
- **Death grunt:** Pro Sound Effects "Male Scream Short Yelling Bursts Death Cries" 4, 22 and 6 (9125652443, 9125653559, 9125652427), Roblox's licensed library.
- **Civilian activity clips:** the group's OBT `NPC_` clips (standing, visitor, gleeful, lean, counter, typing, eating, inspecting, lecturing, alert; ids in `Blender/_enemies/ids.json`) and Roblox's default emotes (wave, point, cheer, laugh).
- **New clips:** Blender, Route C (`Blender/_skill/CrimeLife/Civilians/`).

## Statement check
- "overlapping of F and E in teh door at the back": one prompt per player. Met.
- "jump high (or fling idk) when I run top of their dead corpse": corpses don't collide with players; ran through one with a rise of 0 and a vertical speed of 0. Met.
- "Each melee weapon gets their own weapon sound": four weapons, own swing and hit. Met.
- "weird crash sound ... just use a normal death sound": the crash removed, a short grunt (picker). Met.
- "Enemies can't hurt you when you are performing a finish off mode": shield while taking down. Met.
- "the bat would be in teh air ... Fix this and other weapons": the shared clone path, all weapons. Met.
- "I can't see the text o fthe health left number": 9 px at 24 studs. Met.
- "the health GUI ... woudl go sideways": the fill clips, the pill keeps its shape. Met.
- "walk around the city, usually by the roadside, or just at random locations": footpaths citywide. Met.
- "go to the robbery landmarks to interact with teh NPCs": four landmarks with staff. Met. Casino has no counter staff (open item).
- "speaking, aniamtions of them doing random stuff (each landmarks have its own sets of animation)": lines, talk, per-landmark counter and after sets. Met.
- "reuse the normal walk and jump animation": the player's own locomotion clips. Met.
- "scared and get down animation ... being robbed or when you point a weapon at them": made; **interim ids in game until the GIFs are approved**. Partly met.
- "their own sets of random lines just like teh polices": police-style bubbles. Met.
- "reuse random players across the roblox IDs as long as they have a blocky avatar": 230 screened. Met.
- "come up with more ideas": the crime and city ideas the developer picked, all built. Extras in the report.
- [[Developer Statements]]: Edit is the truth (civilians are spawned at runtime only, like enemies away from players; the Edit preview Thug's crowbar hit synced to the template); never publish (local file saved); only vault skills; no subagents; no " - " in player text (unit test); mobile first (E talk uses the existing chat thread and its touch path; hold-ups and ducks are triggered by aiming, so they work on touch too).

## Verified
- The eight bugs in Play, as listed under What changed (mirrors pushed, Adler-32 12 / 12).
- Civilians in Play: all 20 up, walking the footpaths, chatting in pairs, waving; avatars read well (own face, hair, classic clothes).
- E talk: greeting with three replies; police tip ("Saw a patrol about 500 studs to the southwest."); robbery tip ("Word is the bank is wide open. Just saying."); closes cleanly; the civilian walks again.
- Hold-up: hands up after about a second at 12 studs with the Glock on them; cash dropped; once the gun was lowered the civilian phoned (Calling) and heat stood at 0.5, then they fled.
- Gunfire: civilians within 80 studs fled (19 studs/s), one became a witness caller.
- A killed civilian: Corpse tag, grunt, talk prompt removed, gone after 21 s.
- Robbery at SlowFoods: indoor civilians cower, outdoor ones don't; Cooldown sends them out (leave).
- Fear: 2 stars, a civilian stepped aside at 15 studs; 4 stars, one ran at 19 studs/s from 39 studs. Duck at 35 studs, flee 2.5 s after the aim was off.
- Visits: Bank (queue with the visitor clip, lean and typing at the counter, stepping aside), Gas2Go counter turnover after the arrival-order fix, NewsStation 11 counter clips with no two civilians on one place.
- Suites: city 431 / 431 (4 new civilian tests), heist 784 / 0.
- Clips: all four pass the skill's FINAL audit (seams welded, planted contacts drift up to 7.2e-6 studs) and the qc joint and self-penetration audit with no fails or pops. Worst elbow bends (right / left): GetDown 71.9 / 69.1, Scared 74.7 / 48.5, HandsUp 55.2 / 61.8, Phone 72.0 / 56.6 (limit 78). GIF frames looked at: each reads as planned.
- Exports: `Civilians/export/*.rbxanim` (61 / 61 / 49 / 91 keyframes); KeyframeSequences built by `Weapons/make_ks.py Player_Civ` into `Blender/_enemies/Player/Player_Civ*.rbxmx` (16 poses a frame).
- Saved to the local file; Edit camera home.

## Not verified
- Two players (a civilian's talk and reactions as the other player sees them; per-player prompt filtering on the SlowFoods door with two players).
- Phone or emulator: the E talk on touch, the bubbles' size, hold-ups with touch aim.
- A full Bank or NewsStation robbery with civilians inside (SlowFoods only).
- The new clips in game (not uploaded).
- Server cost over a long session with 20 civilians and pathfinding (not profiled).

## Left open
- The developer reviews the four GIFs (`Blender/_skill/CrimeLife/Civilians/gif/`); on approval: `python3 Blender/_pipeline/upload_anims.py 4998611 --prefix Player_Civ`, then swap `CivilianService.CLIPS` scared / getDown / handsUp / phone.
- Casino has no visits (no counter staff); no benches or seats for sitting and no road crossings (ambient life is pairs, phones and waves); `HeistServer`'s comment lists only EnemyCharacter and Ragdoll as place-registered groups (Corpse and Civilians are too now). See [[Open Items]].

## Links
[[Civilians]] · [[Police and Wanted]] · [[Quests and Dialogue]] · [[Ragdoll]] · [[Melee]] · [[Enemies and Spawner]] · [[Weapons and Blaster]] · [[Nameplates and Billboards]] · [[Robbery Prompts]] · [[Animation Skill and Blender MCP]] · [[Batch Log]]

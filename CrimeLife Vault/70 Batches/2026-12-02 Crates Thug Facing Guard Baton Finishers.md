---
type: batch
tags: [batch, crates, gacha, enemies, npc-ai, casino, guards, ragdoll, finishers, animation, blender, gui, tests]
updated: 2026-12-02
sources: ["[[2026-12-02 Crates Gone Thug Facing Upload Radius Guard Baton Finishers Dazed]] (prompt, 7 picker answers, the later messages)", "Studio session 2026-12-02 (local file Crimelife city.rbxl)", "Blender/_pipeline/animate_player.py, render_pair.py (finisher section)", "Blender/Player/preview_finish/ (previews, rounds 1 to 4)"]
---

# Crates, Thug Facing, Guard Baton, Finishers

## Asked for
Bugs: the crate button gone (and weapons suddenly bought, not rolled); thugs chasing without turning their bodies; the casino computer upload radius smaller; the security guard's huge hitbox; the player glitching and slow after a baton flinch. Changes: a hovering FINISH THEM overhead on a dazed enemy (design rules), a dazed, swaying clip instead of the crouch, dazed particles; three melee finishers when you get close, made with the Blender pipeline from video-game finisher references; hit reactions on the criminals too. Later: the crate menu's white hover glow and card reaction on the weapons menu too; the chokehold closer; the finisher swings polished (no weapon through the head or body, the enemy feeling the hit), elbow pivots, a charged second blow, a realistic collapse, feet planted, hit VFX on top; finally the weapon welded square to the palm "just like other gears". Full wording: [[2026-12-02 Crates Gone Thug Facing Upload Radius Guard Baton Finishers Dazed]].

## What changed
**Crates back** (`Gacha.GachaService`, `GachaServer`, `CityMap.FirstScoreService`, `CrateGui.CrateController`): Roblox's PolicyService answers `ArePaidRandomItemsRestricted = true` in Studio, and the game hid crates for restricted players. Now Studio always counts as allowed (`GachaAllowed`); on live servers a restricted player still sees the crate button and the menu, opens the Standard crate with free rolls only ("FREE ROLLS ONLY"), cannot buy keys or roll for cash (server refuses), and buys weapons directly in the shop. The first-score quest always pays its free roll (it paid cash to restricted players).
**Thugs turn to where they run** (`Enemy.Scripts.EnemyAI`): every state change releases the facing lock left by the open-space glances, and a search sweep or chase releases it before walking a path.
**Casino upload ring 12 studs** (`CasinoShared.Config.UploadRange`, `CasinoSpec`).
**Guard baton** (`Heist.Components.GuardPost`): a melee guard's swing is `GUARD_SWING = { reach 4, range 5.5, spread 8, rays 3, radius 0.5 }` and it only swings with the player within 4 studs measured flat between the roots (the baton tip is held 3 studs over the root, so a 3D range let it hit from too far).
**Baton flinch** (`Modules.RagdollController`, newly mirrored): a player's stagger keeps the player's own network ownership (`keepOwner`; the server took it for a second and the player rubber-banded) and the recovery restores at least the movement baseline walk speed (it restored a stale server value).
**Criminal hit reactions** (`Enemy.Scripts.EnemyMoves`, `Finishers`): climbing, vaulting and the chokehold unanchor the root, which hands its physics to a nearby client, so the server's joint-spring hit reactions were invisible; the root goes back to the server (`SetNetworkOwner(nil)`) after each.
**Weapons menu hover** (`UI.Effects.bindCard`, new): the crate cards' reaction as one shared helper: a soft white glow behind the art and the art scaling to 1.1 with a tilt; the crate cards and every weapon shop card use it.
**Dazed** (`Finishers.wound`): a wounded enemy (40 %, 6 s, unchanged) plays the new Dazed loop (hips rocking and circling, head lolling, knees dipping, a hand rubbing the head once a loop); the crouch clip is only the fallback.
**FINISH THEM and stars** (`StarterPlayerScripts.FinisherClient`, new): a red kit pill (PillRed, Fredoka, 20 px) in the nameplate's own anchor (Head, 2.1 studs up), hovering 12 to 18 px above the nameplate, popping in; three kit stars (StarOn) circling the crown, bigger in front, faded behind. Hidden once the finisher starts. Police callouts skip a dazed or finished officer (the pill holds that spot).
**Three finishers** (`Finishers.finisher`, `Combat.Clips` Dazed, Finish1 to 3, Finished1 to 3): E within 8 studs picks one at random. Both stand on their marks (`Finishers.stand`: the player `gap` studs out on his side, turned 90, -90 or 180 degrees if a wall is in the way, on the enemy's floor), anchored, facing each other; the gun or tool in hand goes away and a copy of the player's melee weapon (in hand, else in the backpack, else a Baseball Bat) is welded exactly as the engine holds a tool (RightGripAttachment and the tool's Grip; verified equal to an equip). The same weapon on the back is hidden meanwhile. The paired clips play; at each blow every client gets `FinishFx("Impact")`: a flash, a shockwave, an upward spark spray, dust, a warm light and the weapon's own hit sound slowed and doubled; the finisher's camera kicks, others near shake by distance. The finisher gets `FinishFx("Begin")`: a side-on camera pushing in from 9.5 to 7.5 studs with the cinematic bars and every other GUI hidden (a swept sphere picks the clear side, else closer), then a glide back. On the enemy's Kill frame (it lies on the ground) both are released, the enemy is killed (bonus +50 % as before) and the previous tool comes back. The player holds his last pose until then.
1. Skull crack (Kill 88): up over the left shoulder behind the head in both hands, the elbows bring it over and down level onto the top of the head (Impact 22), held upright by the shoulder after.
2. Two blows (Impact1 13, Impact2 46, Kill 102): high from the right across the upper left of the head, then drawn back up and held, trembling (charged), down on the other side.
3. Home run (Impact 24, Kill 92): a batting stance (fist by the right of the head, weapon straight up), the body unwinds over planted feet, level onto the side of the head.
**The weld, round 4** (`animate_player.py`): the wrist stays neutral, so the weapon stands square to the forearm on every frame (90 degrees measured; rounds 1 to 3 had it 0 to 40 degrees from the forearm's line, lying along it under the hand). To still bring it down onto the head, the fist turns over about the forearm (`r` roll) during the lift. Impacts refitted (`--fit`, new `FIT_*` options and an aim mode for wind-ups): contact 0.78 to 0.93 studs from the head's centre, measured; nothing in the enemy, the player's own head or chest, or the floor on any frame (`render_pair.py --check --self`, new self and floor checks).
**Chokehold closer** (`Finishers.CHOKE_BEHIND` 1.6 to 1.15): chest to back; measured with the new `render_pair.py --behind --bodies`: the torsos graze by 0.03, the forearm across the throat sits as deep as it did at 1.6 (0.38). A gun or tool in hand goes away for the hold and comes back.
**Cinematic helper** (`UI.CinematicBars.hideOthers`): the NPC talk's "hide every other GUI" moved here, owner-keyed, shared by the talk and the finisher camera (`DialogModule` calls it).
**Mirror catch-up:** four scripts Studio had and the mirror missed since the casino port (2026-11-28): `HeistShared.Config` (Casino label), `Wanted.Constants` (Casino alarm level 4, heat cap 5), `Heist.Tests.RunAll` (CasinoSpec), `Wanted.PoliceDispatcher` (casino markers, zones, dotted model path). Copied from Studio unchanged.
**Studio clean-up:** three test models from the star search removed (`ReplicatedStorage.DizzyStarsA` twice, `Workspace.DizzyPreview`); `ShowDevelopmentGui` back on; camera home.

## Decisions
- Studio always shows and opens crates; restricted live players open free rolls only and buy weapons directly (picker). [[Economy and Progression Decisions]]
- The casino upload ring is 12 studs (picker). A melee guard swings only within 4 studs flat. [[Robbery Decisions]]
- Finishers: three paired moves, random; a welded copy of the melee weapon, never an equip; the weapon square to the forearm like a gear; seen by all, +50 % kept (pickers and the developer's notes). [[Weapon and Combat Decisions]]
- The chokehold stands 1.15 studs behind. [[Weapon and Combat Decisions]]
- The FINISH THEM pill is not always on top (like the nameplate under it). [[UI and HUD Decisions]]

## Asset sources
World: the kit's StarOn star (`rbxassetid://130290007073349`) for the dazed stars, the kit's PillRed for FINISH THEM, each melee weapon's own Hit sound for the blows, the engine's built-in particle textures (`rbxasset://textures/particles/` core, shockwave, sparkles, smoke). Creator Store (searched for dazed stars, not used): 30328356 carried a face-changing pad script (destroyed), meshes 4953685028 and 4953675870 did not load. Blender pipeline (group 4998611): CrimeDazed 129139917730735, CrimeFinish1 122149489055396, CrimeFinished1 134744080532383, CrimeFinish2 111825125202596, CrimeFinished2 93965207021840, CrimeFinish3 101185573265287, CrimeFinished3 126376196149465 (ids in `Blender/_enemies/ids.json`). References: the developer asked for YouTube clips; the `watch-youtube` skill was refused by the session's auto mode, so the reference pass used web search instead.

## Statement check
- "The crate button disappeared ... suddenly we have to buy weapons": the button and the rolls are back in Studio (seen in Play); restricted live players keep a free path. Met.
- "they don't change their body direction yet run to me": the facing lock is released on every state change and before walking a path. Met in code; not watched live (see Not verified).
- "Make the radius smaller for the computer upload": 12 studs, CasinoSpec passes. Met.
- "The security guard has such a huge hitbox": the baton stuns only from 0.9 to 3.9 studs now (measured). Met.
- "Player glitches and walkspeed becomes slow when you get flinched": the player keeps ownership through the stagger and stands at 20+ walk speed after (measured). Met.
- "overheadGUI ... finish them that hovers (use our design rules)": kit pill, Fredoka, 12 to 18 px over the nameplate (read back), hovering. Met.
- "dazed and spinning (instead of crouching)", later "the lower hip moves while his hand would sometimes rub the head": the Dazed loop. Met.
- "put some dazed particles around them (find in creator store)": store candidates failed (one carried a script, two meshes would not load); the kit's star circles the head instead. Met with a World asset, not a store one.
- "finishes them off with a melee weapon when you get close, add 3": three moves, random. Met.
- "Use videos in Youtube": the `watch-youtube` skill was refused by auto mode; web search was the reference instead. Partly met.
- "the melee weapon would go through the head and body": measured per frame, nothing inside, also against the player's own body. Met.
- "make the enemy feel that feedback hit (head shakes)": damped head and chest jolts after each blow. Met.
- "Use your elbow as the pivot, not the wrist": the wrist is held neutral; arcs come from shoulder and elbow. Met.
- "make him collapse realistically, no max duration": each enemy falls all the way and is killed on the ground. Met.
- "The second swing is more slow like a charged hit": held and trembling, frames 30 to 40. Met.
- "don't spin the whole torso ... legs stay in the stance": feet planted on all three. Met.
- "ensure to add the finishing hit VFX on top of the animation": flash, shockwave, sparks, dust, light, sound, camera kick at every blow. Met.
- "welded where the weapon is perpendicular to the palm, just like other gears": 90 degrees to the forearm on every frame, and the game welds the real weapon's copy exactly like an equip. Met (read as: square to the hand and forearm, the way gears sit; see Left open).
- "the cursor white glow ... on the weapons menu, and the cards will also react": the shared hover on all six weapon cards (seen). Met.
- "the silent kill (choke), I want the player to get closer": 1.6 to 1.15 studs. Met.
- "Apply the hit reactions to the criminals as well": ownership back to the server after climbs, vaults and holds. Met in code; not watched live (see Not verified).
- Golden rule, no weird overlaps: checked for the finisher (weapon, bodies, floor) and the pill over the nameplate. Met.

## Verified
- Play: crates visible and rollable in Studio; restricted path opens crates with FREE ROLLS ONLY.
- Play: baton stuns only within 0.9 to 3.9 studs; the player keeps network ownership through a stagger and walks at 20+ after.
- Play: a dazed thug shows the pill and stars (screenshot; pill 12 px over the nameplate at its lowest, read back in billboard space).
- Play: a finisher run end to end: roots 4.40 studs apart, both facing (dot 1.000), same floor (0.00), both anchored, the copy in hand, the gun put away, the back copy hidden; after: released, enemy dead, the crowbar back in hand, the back copy restored; camera Scriptable for the whole move, side on (look along the pair 0.15), 10.3 to 8.2 studs as it pushes in; frozen on the impact frame the crowbar lies on top of the head (screenshot). Clips load (all Success).
- Play: the welded copy equals the engine's grip: hand to handle = RightGripAttachment x Grip inverse (Crowbar: 0, -0.58, -3.01, turned 180 about Y).
- Play: a chokehold at 1.15 studs, both anchored, the kill after.
- Play: the weapons menu card hover (Knife) and the crate menu hover (screenshots).
- Blender: weapon to forearm 90 degrees on every frame of the three moves; contact 0.78 to 0.93 at every impact; nothing inside the enemy, the player or the floor (one 0.08 graze on a single frame of the skull crack's lift).
- Tests: city 423 / 423 (from a temporary Script; `Finishers_Test` adds `stand` and `MOVES`), heist `RunAll` 784 / 0.
- Mirrors: 299 scripts match Studio by length and hash; the 4 that differed were taken from Studio.

## Not verified
- A thug chasing the player, watched for its body turning (the lock release is in code and the tests pass).
- A criminal's hit reaction right after it climbed or vaulted (the ownership hand-back is in code).
- A finisher on a phone (the camera and the hidden touch controls), and a second player watching another's finisher (the VFX are sent to all; not seen from a second client).
- The Dazed clip's look in game from close up (it plays at Action4; seen only at a distance in the captures).
- A finisher by a player with no melee weapon at all (the Baseball Bat stand-in path; the code path is the same as the crowbar's).

## Left open
- The weld note was read as "the weapon square to the hand and forearm, like a gear"; if the developer meant something else (a different grip point), the fix is in `animate_player.py` (`FIN_GRIP`, the `r` roll) and the clips re-upload.
- A red targeting triangle (an existing marker) overlaps enemy nameplates' text in the alley capture; not from this batch.
- The police callout bubble is always on top like the FINISH THEM pill was; an always-on-top billboard never showed in the screen captures, so check the callouts on screen.
- Empty files named with spaces in `CityScripts/` (27, untracked, 0 bytes): leftovers of an earlier tool; harmless.

## Links
[[Enemies and Spawner]] · [[Melee]] · [[Robbery Heists and Getaway]] · [[Weapon Shop and Upgrades]] · [[Economy and Cash]] · [[Ragdoll]] · [[HUD and UI Shell]] · [[Nameplates and Billboards]] · [[Police and Wanted]] · [[Blender Pipeline]] · [[Animation Pipeline]]

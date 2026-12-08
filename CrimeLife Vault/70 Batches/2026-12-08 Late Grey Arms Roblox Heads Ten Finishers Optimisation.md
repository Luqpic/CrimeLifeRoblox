---
type: batch
tags: [batch, finishers, faces, civilians, performance, blender]
updated: 2026-12-08
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]] (prompt, picker answers)", "Studio session 2026-12-08 late (local file Crimelife city.rbxl)", "Blender/_skill/CrimeLife/Finishers/ (finish4 to finish13, make_ks.py, Finishers_work.blend)", "Blender/_skill/CrimeLife/Civilians/film_clips.py", "Blender/_enemies/ids.json"]
---

# 2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation

## Asked for
Fix the robbed clerks' grey arms and anything related; Roblox's own animated heads for civilians, cops, criminals and the rest; ten more finishers, varied, every one with sound synced to the animation, built to be clipped and shared; heavy optimisation for lag on PC. Prompt and picker answers: [[90 Reference/Original Prompts/Tycoon/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|the original prompt]].

## What changed

**Grey arms.** The 12 robbery-worker rigs (cashiers, clerks, managers) had a skin-tinted head over grey limbs: arms, hands and torso, their `BodyColors` and their `HumanoidDescription` were all 127, 127, 127. The shirts leave the arms bare, so the grey showed (most of all with the hands up when robbed). Nothing in the robbery reaction code touches colours. Every limb now takes the head's skin tone, and the grey fallback `ModelTemplates` got the same fix.

**Roblox heads.** 111 Roblox-made dynamic heads were checked by thumbnail, then built once to check they load with `FaceControls` and take the skin tint (all about 1.16 × 1.18 × 1.17).
- Crew: 45 new ones, each named in `Crew.Config.LOOKS`.
- Civilians: `CivilianService.HEADS` (`n`, `m`, `f`).
- Police, criminals and others: `NpcFaces.HEADS` (police 8, criminal 15, civilian fallback 4, other 1). `NpcFaces.dress` swaps the rig's real Head through `ApplyDescriptionAsync` in Edit; 86 rigs and templates carry one now.
- `Crew.Faces` poses them all (blink, a frown in a fight, a wince when hit), and since this batch also scared while `Wounded` (the new `wounded` argument of `Faces.mood`).

**Optimisation** (picker: small far-away cuts).
- Measured first. Server Lua was about 3 ms over a 48 s window. The client averaged 72 ms a frame in Studio, with 36 hitches of 100 to 518 ms. The Mac had 23.7 of 24.6 GB of swap in use, with two Studios open.
- In Edit: 34,301 MeshParts moved from `RenderFidelity` Precise to Automatic, and 4,210 tiny or invisible parts stopped casting shadows.
- New `StarterPlayerScripts.FarCuts`:
  - civilians and traffic cars past 300 studs (170 on touch) hidden by `LocalTransparencyModifier`;
  - phones also drop the shadows of props under 4 studs and halve particle rates.

| View | Triangles before | Triangles after | Draw batches before | Draw batches after |
|---|---|---|---|---|
| Aerial | 2.06 M | 932 k | 1,388 | 908 |
| Street | 1.91 M | 1.31 M | 1,328 | 1,099 |

**Thirteen finishers.** Ten new moves were made with the Blender scripts route (`Finishers/finish4.py` to `finish13.py`, exported by `make_ks.py`, uploaded by `upload_anims.py`; ids in `Combat.Clips`). They sit beside the three from 2026-12-02, in a new shared module, `ReplicatedStorage.Combat.FinisherMoves`.

| # | Name | Kind | Blows (frame) | Launch |
|---|---|---|---|---|
| 4 | SLAP OF SHAME | unarmed, comedic | 11, 25, 51; claps at 69, 77 | spun sideways |
| 5 | TO THE MOON | unarmed | uppercut 25; rocket sound | straight up |
| 6 | HEADBUTT x3 | unarmed | 13, 27, 43 | back |
| 7 | SPARTAN KICK | unarmed, cinematic | 23 | far back (75) |
| 8 | ONE INCH PUNCH | unarmed, cinematic | 29 | far back (95) |
| 9 | FLICK OF DISRESPECT | unarmed, comedic | 23 (golf tick); creak, fall | down |
| 10 | TIMBER! | Fire Axe | 17, 33; creaks and fall | topples |
| 11 | SLICE AND DICE | Machete, Knife | 11, 17, 23, 30 | back |
| 12 | SPIN TO WIN | Baseball Bat, Crowbar, Baton, Fire Axe, Machete | 21 | spun away |
| 13 | AURA FARM | unarmed, meme | 35 (bass boom) | falls |

Every finisher, and the stomp, now runs on one server timeline (`Finishers` `timeline`):
- **Slow-mo last hit:** the tracks play at 0.3 from 6 frames before the last blow to 3 after, never past the launch.
- **Move name stamp:** "FINISHER" over the move's name, only on the finisher's own screen (`FinisherClient` `stamp`). It is capped at 760 × 170 and its text is never under `Kit.MIN_TEXT`.
- **Ragdoll launch:** at the launch frame the body ragdolls with its momentum kept, takes each move's `push` and `spin`, then dies.
- **Civilians film it:** up to 4 calm civilians within 45 studs who can see it hold a phone up in both hands. They play `CivFilm` (137966278538313), shout a line ("This is going viral!", "Somebody clip that!"), flash a light with a shutter sound, then run.

**Sound sync.**
- Each move lists its sounds by frame (`cues`); "hit" and "swing" mean the weapon's own `Hit` and `Swing`.
- `FinisherClient` plays each cue and blow against the finisher's own track `TimePosition`. Where the clip hasn't loaded within 0.3 s it falls back to the clock (`FinisherMoves.at`, which counts the slow-mo), and skips a cue more than 0.2 s late. Slowed cues are pitched down to 0.8.

**Choosing a move:** the held weapon's own moves weigh 2, unarmed moves suit anyone, and a player never gets the same move twice in a row (`FinisherMoves.pick`).

**Fixed during the live walk:**
- `FinisherClient` took a track that never loaded (length 0) as found, so it waited on time 0 forever: no stamp and no sounds. It now takes loaded tracks only.
- The kill at the launch reports a crime, and the cop call picked the civilian already filming, which swapped the camera phone for a call. `crime` now skips civilians that are filming.

## Decisions
- **FORE! (golf drive) dropped, AURA FARM in its place.** The hammer grip can't point a club down at a low ball (25 degrees up at best), and the flatter rebuild still missed.
- **Accepted as they are:**
  - SLICE AND DICE's blade passes through the body on the last cut;
  - SPIN TO WIN keeps a 0.175 stud gap at the bat's contact;
  - HEADBUTT x3's fists sink into the puffy vest they grip.
- **The film grip** (`CivilianService.FILM_GRIP`) comes from forward kinematics on CivFilm's own keyframes. The clip can't play in this signed-out Studio. The phone lies across both fists at chin height, flush on their front faces, landscape, with its back to the action.
- Weapon moves weigh 2 against unarmed ones, so the weapon in hand shows most of the time.

## Asset sources
- **Blender:** the 10 finisher pairs (Player and Enemy clips each) and CivFilm, from Blender scripts on the city rigs. Uploaded to group 4998611; ids in `Blender/_enemies/ids.json` and `Combat.Clips`.
- **Creator Store (Roblox):** the 111 Roblox dynamic heads (by catalog thumbnail; ids in `Crew.Config.LOOKS`, `CivilianService.HEADS`, `NpcFaces.HEADS`).
- **Creator Store audio (licensed):** the cue sounds (slap 9114771792, rocket 12222065, boom 9125484367, shutter 9113678227 and the rest; ids in `FinisherMoves`).

## Statement check
- "Fix this and find any related issues": met. Every worker limb is skin-toned, and so are the grey fallback templates.
- "use the ones under roblox ... civilians, cops, criminals and whatnot": met for civilians, workers, crew, police, criminals and the supplier.
- "10 more finishers ... vareity": met. There are 10 new (13 in all): 6 unarmed, 4 for weapons, mixing cinematic and comedic.
- "all finishers have their sound sync to teh aniamtion": met in code; the old three got the same cue system. Heard by ear: not yet (see Not verified).
- "make our game viral": the name stamp, slow-mo, launches and filming civilians are the clip-worthy beats.
- "heavy optimisation": half the triangles in the aerial view, plus the far cuts. The freezes need a check off a swapping Mac.
- [[Content Maturity Rules]]: no blood was added.
- Player text has no " - ".

## Verified
- **SPARTAN KICK (server, Play):**
  - the enemy is held anchored, then launched at frame 23 at (0, 7, -75) studs/s and lands 60.9 studs away;
  - the player is freed and `TakingDown` cleared at the end;
  - the `FinisherShield` is on throughout.
- **SLAP OF SHAME (client):**
  - `Begin` and `Move` 4 arrive;
  - the slaps and claps sound at their frames;
  - the stamp reads "SLAP OF SHAME" at the last slap;
  - `Reward` comes at the launch.
- **SLICE AND DICE:**
  - 4 swing and hit pairs at 0.35, 0.55, 0.75 and 1.37 s (the last inside the slow-mo);
  - the launch at 2.3 s.
- **Stomp:** killed at the heel, released after.
- **Filming, through the real remote:** a calm civilian was in film mode with the phone 0.4 s after the request, held it through the kill, then ran.
- **FarCuts:**
  - 14 of 15 far civilians and 7 of 7 far cars hidden (the 15th was crossing the line; a recheck found every far part hidden);
  - nothing near hidden;
  - no script errors.
- **Tests:**
  - `Finishers_Test` 7 / 7 (13 moves, cue ranges, unique names with no " - ", weighted pick, no repeats);
  - city 469 / 471 from a temporary Script in Play (the 2 failures are `AnimeFX_Test`'s upload checks; the upload is on hold).
- **Mirror:** matches the saved place.

## Not verified
- **Any clip on screen.** This Studio session is signed out: animations, most sounds and uploads answer 401 "User is not authenticated". No finisher clip, CivFilm or face pose played here, and the weapon hit sounds didn't load. Timing was checked by the clock path; the film grip by the maths above.
- **The stamp on a phone.** It needs the Device Simulator, which the developer sets.
- **The heist suite.** No heist code was touched.

## Left open
In [[Open Items]]: watch every finisher and a filming crowd once Studio is signed in; the freezes off a swapping Mac; the VFX upload (on hold).

## Links
[[Melee]] · [[Civilians]] · [[Crew]] · [[World Look and Lighting]] · [[Weapon and Combat Decisions]] · [[Developer Statements]] · [[Sound and Asset Traps]] · [[Unit Test Runner]]

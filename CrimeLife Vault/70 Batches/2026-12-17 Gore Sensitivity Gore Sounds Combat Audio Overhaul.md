---
type: batch
tags: [batch, gore, audio, combat, ui]
updated: 2026-12-17
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-17 Gore Sensitivity Gore Sounds Combat Sound Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Sound Overhaul]]", "CityScripts/ReplicatedStorage.Combat.CombatAudio.luau", "CityScripts/ServerScriptService.Enemy.Scripts.Injuries.luau", "Art/Audio/store.py"]
---

# 2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul

Place: local file `Roblox Games/Crimelife city .rbxl`, **saved by Claude** after each part. Never published.

## Asked for
"The gore system is not sensitive enough, I meant by the limbs doesn't come off easily, teh decapitation is quite rare and you have to aim it precisely to get it. Also I need gore sounds to each type of hit and their injury sounds. Also do this:" and a long combat sound brief (layered per-weapon gunfire, surfaces, flybys, indoor / outdoor and distance, melee, hit and kill confirmation, damage taken, low health, block / parry, mixing and spatialisation, sync, no duplication, pooled playback, QA). Mid-batch: "You can also use sounds from creator store too if there's better sounds". Full wording and the audit: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Gore Sensitivity Gore Sounds Combat Sound Overhaul|the prompt]].

Pickers: "Generous", "Real recorded voices", "Punchy, not gross", "Sliders on the player card" (all the recommended ones).

## What changed

### 1. Gore sensitivity (`Injuries`, "Generous")
- **Torso blows cut too:** `Injuries.cutJoint(model, part, at)`. The upper torso's top half cuts at the nearest of the Neck and the shoulders, its lower half at the shoulder on that side; the lower torso at the hip on that side. Only joints still on. Before, a torso hit (most hits) could cut nothing.
- **A blade cuts a living limb after about two solid hits:** cut damage now adds up per joint (`s.cut[joint]`); `SEVER_AT` 0.75 to **0.6**. The machete takes an arm in two chops on 100 health, the axe in one.
- **A blade kill nearly always takes something:** chance = the blade's power (Machete 1, Fire Axe 1.25 = always; Knife 0.6). A blow high on the chest takes the head (the Neck is nearest). The finisher's blade chance is now `min(power, 1)` (was x 0.85).
- **Shotguns:** `POINT_BLANK` 7 to **15** studs; on a kill the head its pellets crossed at `SHOTGUN_HEAD_CHANCE` 0.9, else the joint nearest the blast at `SHOTGUN_LIMB_CHANCE` 0.8.
- **Heavy headshots:** a killing headshot from a gun with base damage >= `HEAVY_GUN` 35 (DMR, revolvers, heavy pistols) takes the head at `HEAVY_HEAD_CHANCE` 0.7. A Glock's never does.
- **Bursts:** `BURST_WINDOW` 0.5 to 0.8 s, `BURST_SHARE` 1/3 to **1/5**, `BURST_CHANCE` 0.35 to **0.6**, and at least **two rounds** (one 22-damage pistol round met the fifth on its own). Shotguns keep their own stricter line: 1/3, 0.35.
- **Blasts:** a kill within `BLAST_CUT_SHARE` 0.75 of the radius cuts (was half).
- Living heads still never come off; no crew limb alive.

### 2. The sounds (Creator Store, Roblox's licensed library)
- **New `Art/Audio/store.py`:** searches the Creator Store through the public toolbox API v2 and keeps only Roblox's licensed libraries (creator ProSoundEffects or Roblox): free in every experience, not user uploads. The v1 marketplace endpoint leaves those libraries out. Most user uploads were rips of other games, so they're never used.
- **53 Store takes plus 8 house sounds in 29 sets** (`CombatAudio.SETS`, 61 ids). Each take was loaded and measured in Studio with an AudioAnalyzer: length, peak, rms, and where its hit lands. A slow lead-in gets an `offset` so the hit lands on the frame, and each take is levelled to its set's `target` rms. The Open Cloud key has no asset-delivery scope, so the files could not be downloaded and ranked with earshot. Some sets reuse house sounds (grunts, thud, splash, explosions).
- Sets:
  - **Flesh:** FleshBullet, FleshHeavy, FleshSlash, FleshStab, Thud (with Gore off).
  - **Gore:** BoneCrack, Sever, Spurt.
  - **Surfaces:** Concrete, Metal, Wood, Glass, Dirt, Water, Ricochet.
  - **Flyby.**
  - **Voices:** GruntM (house), HurtF, AgonyM, AgonyF, Gasp, Moan.
  - **Melee defence:** Block, Parry.
  - **Explosions:** Boom, Debris, BoomFar.
  - **Your own body:** Hurt, KillThump.
- **Openverse moans rejected:** the best two scored 6.1, but earshot heard speech in them (0.37 and 0.53, "a man shouting"). The licensed library's breaths and moans replaced them; Moan was removed from `openverse.py`, `OV/chosen.json` and the credits.

### 3. The mix and `Combat.CombatAudio` (client)
- **Static SoundGroups under `SoundService.Main`** (built in Edit):
  - **Combat** carries the Combat slider. Glue compresses a big fight; LowHealth is an EQ that muffles the fight under 25 % health.
  - Inside Combat: **Outdoor** (a short Slap echo), **Indoor** (a Room reverb), **Far** (an Air EQ takes the highs, a 2.4 s Tail), and Impacts, Bodies, Voices.
  - **Ambience** ducks under Combat (Duck compressor, side chain Combat).
  - **Interface** holds the menu sounds and hit marks.
- **`ReplicatedStorage.Combat.CombatAudio`, playback:**
  - Pooled Sounds: at most 32 3D on Terrain attachments and 12 2D. A full pool takes over its oldest sound of no higher priority; no Sound is made per play.
  - Each set keeps a minimum gap between plays and never repeats a take twice running; pitch jitter on every play.
  - Gore sets are silent with Gore off.
- **Where sounds go:**
  - **Indoors:** a ray up 70 studs meets a slab (area >= 60) or terrain; cached per 8-stud cell for 3 s.
  - **Others' shots:** past 90 studs they go through Far at x 1.6. Suppressed guns (new Tool attribute `Suppressed` on MP5-SD and Silenced Pistol) never boom far: InverseTapered 6 to 160.
  - **Your own shots:** on screen, through Indoor or Outdoor by where you stand.
  - **Flybys:** a round passing within 7 studs of your camera from a shooter over 14 studs away whizzes once at its closest point.
  - **Bullets on the world:** a set by material (terrain's under the point), out to 140 studs; 12 % ricochet off metal and concrete; a melee blow on a wall at 0.6.
  - **Voices:** at most 3 at once, one per body per 1.3 s.
  - **Women's voices:** a woman's look (model attribute `Voice` "f", set by `CivilianService`) hurts and dies in a woman's voice.
  - **Moans:** a downed, maimed or crawling body hit lately moans at most every 5 to 9 s. QA first heard one every 1.6 s, near constant.
- **Server cues:** a new UnreliableRemoteEvent `Combat.Remotes.CombatCue` (`CombatAudio.cue`, to players within range) carries "block", "parry" and "explosion".
- **Others' reloads** come from their Tool's `_reloading` attribute (players and NPCs already set it; no new remote). MagOut, MagIn and Charger play at 0.12 / 0.55 / 0.82 of the reload time (shotguns: shells), within 70 studs, and stop if the reload is cut.
- **Your own body:**
  - A muffled thump when you lose 4 or more health.
  - Under 25 %, the LowHealth EQ and a looping heartbeat (Interface).
  - A kill lands a low thump under its ding (guns; `GuiController`).
- **Started by** `StarterPlayerScripts.CombatAudioClient`. The takes are preloaded as Sound instances. (Bare id strings load as images; the trap was already in [[Sound and Asset Traps]] and was hit again.)

### 4. Wiring (no doubled sounds)

| Script | Now |
|---|---|
| `Blaster.Scripts.ShotReplication` | `CombatAudio.shot` (others' and NPCs' shots, pooled, by distance and room) and `CombatAudio.flyby` |
| `Blaster.Scripts.ViewModelController` | your Shoot via `CombatAudio.shot(own)`; equip and reload sounds pooled in Combat |
| `Blaster.Effects.impactEffect` | world: `CombatAudio.surface`; a player's body: `playerHit` (NPCs are NpcHitReact's); a melee weapon's own Hit pooled in Bodies (was a clone per hit) |
| `NpcHitReact` | `CombatAudio.body` (flesh with Gore on, the thud with it off, grunts; its own Sound-per-hit helper is gone) |
| `GoreClient` + `Injuries` | the Gore remote carries the sound kind and the body: "hit" stab (knife) / slash (machete) / chop (axe) / blast; "sever" carries the joint (the Neck: crack and choke; alive: a scream); new "bone" (a blunt weapon breaks a bone) |
| `ShotResolver` | a block or parry cue once a swing; the RPG's explosion cue (its own Impact stays) |
| `Throwables` | the grenade boom as a cue (each client: boom + debris near, the far boom past 160) instead of one server Sound |
| `DeathGrunt` | in Voices; a woman's look cries out in a woman's voice |
| `GuiController`, `UI.Sounds` | hit marks, dry fire and every UI sound in Interface; the kill thump |

### 5. Volume sliders
- The player card's SOUND CREDITS button is now **SOUND**. It opens the old credits panel with **COMBAT, AMBIENCE, INTERFACE** sliders (0 to 100) on top. Tap or drag on mouse or touch: a 34 px tall grab strip, and the list doesn't scroll while you hold a slider.
- The sound follows at once. The server keeps the value on release: `Combat.Remotes.SetVolume(attribute, value)`, checked (name, number, not NaN, 0.1 s rate limit) in `Persistence.Scripts.GoreSetting` and saved as `volCombat` / `volAmbience` / `volInterface` (Schema, default 1). They reach the player as attributes `VolCombat` / `VolAmbience` / `VolInterface` at load.

### Tests
- New `CombatAudio_Test` (11):
  - every set's group is in the mix and each take is in level range;
  - levelling and no repeats; gaps; the pool cap;
  - Gore off gates gore and keeps voices;
  - surfaces;
  - flyby geometry (pass, stop short, wide, close shooter, blade);
  - indoors (slab and lamp);
  - each gore event's sounds;
  - NPC hit tiers and melee.
- `Injuries_Test` +4:
  - the torso's nearest joint;
  - two machete chops on the chest's side take the arm, and a killing chop high on the chest takes the head;
  - a shotgun kill at 15 cuts, at 20 it doesn't;
  - a Magnum's killing headshot takes the head, a Glock's doesn't.
- The burst test was updated to a fifth within 0.8 s; the limp test turns bursts off.

## Decisions
- **Classic Sound + SoundGroups, not the Audio API:** the project's whole audio is classic, and the skill says not to mix the two for one feature. Acoustic simulation (Audio API only) is left for later.
- **Distance and rooms by bus, not new files:** each gun keeps its own recording (its identity); far and indoor are EQ, reverb and level on the same file. No new gun assets.
- **Creator Store: only Roblox's licensed libraries** (ProSoundEffects, Roblox), measured in Studio. Openverse stays the source for everything else.
- **One clean weapon hit kept** (2026-12-03): a blade's gore sound is a quiet wet layer under the weapon's own Hit, never a second thud.
- **No armour sound:** the game has no armour (the knock-down revive isn't armour).
- **No dry-fire, swap or empty-mag rework:** `GuiController.DryFire` and the equip clips already cover them.
- Recorded in [[Weapon and Combat Decisions]].

## Asset sources
- **Creator Store,** Roblox's licensed Pro Sound Effects library: the 53 ids in `CombatAudio.SETS` (search with `Art/Audio/store.py`).
- **World:** house sounds through `UI.SoundIds` (BodyHit, Grunt1 to 4, Splash, Explosion, ExplosionFar, Heartbeat).
- No Blender, no uploads.

## Statement check
- "limbs doesn't come off easily": torso blows now cut; two blade hits; blade kills always (machete, axe). Met.
- "decapitation is quite rare and you have to aim it precisely": a blade kill high on the chest, a point-blank shotgun kill through the head, a heavy gun's headshot kill. Met: 5 / 5 in a same-frame kill check and a real machete swing took the head.
- "gore sounds to each type of hit and their injury sounds": stab, slash, chop, blast, bullet, bone, sever, decapitation; grunts, screams, a choke, moans. Met.
- The brief: audit (in the prompt), per-weapon identity kept, surfaces, flybys, indoor / outdoor, distance, suppressed, reloads in third person, block / parry, hit / kill / damage / low health, mix groups and ducking, pooled client playback, no duplication, server cues. Met, except no armour (none exists).
- "Each melee weapon gets their own weapon sound", "One clean weapon hit", the hit marker only for guns: kept.
- "Remove the voice line, they are hideous": no voices added; the pain sounds are real recordings, no words.
- Free cursor on frames: the SOUND panel is inside the card (a `UI.Panels` panel).
- Mobile first: the sliders take touch; the panel sits in the card.

## Verified
- **Suites:**
  - City 535 / 535: a temporary Script in Play. A first run from `execute_luau` showed 3 ProfileAdoption failures, because Script hydrators aren't in that VM's module copy ([[Luau and Scripting Traps]]).
  - Heist 789 / 0. The first run had 1 CashClaimVFX timing flake.
  - CombatAudio 11 / 11, Injuries 19 / 19.
- **On the client:** all 61 takes load (IsLoaded, TimeLength > 0); the volume attributes load at 1; the UI sounds are in Interface.
- **Server-driven fight (client log of every pooled play):**
  - NPC gun hits: flesh by tier, a woman's hurt voice.
  - An AK shot past the head: a flyby at 4 studs. Into the floor: Concrete.
  - 10 shots of full auto, each with its impact and pitch varied.
  - MP5-SD through Outdoor. An AK at 250 studs through Far (vol 0.88).
  - An NPC reload: three steps at 0.24 / 0.87 / 1.27 s.
  - Knife: stab. Machete: slash, an arm off alive (sever, spurt, AgonyM).
  - Bat: a bone crack.
  - Block, parry, a near explosion (boom and debris), a far one (BoomFar).
  - A woman's death cry in Voices.
- **Real input:**
  - An AK held down: your shots 2D Outdoor, surface impacts out to 140 studs, a ricochet.
  - R: reload sounds in Combat.
  - Two real machete swings: the swing, the weapon's Hit in Bodies, a grunt and the slash layer (no thud); the killing swing took the head (sever, bone crack, spurt, gasp).
- **Your own body:** a 50 health drop thumped; at 20 % the LowHealth EQ turned on and the heartbeat looped; on heal both stopped.
- **Slider:** dragged COMBAT to 40 (attribute 0.4, Combat group 0.4, the server attribute 0.4); the list scrolls again on release.
- **Same-frame kills:** a killing axe chop in the same frame as death took the head 5 / 5, with or without a lost arm.
- **Pool:** 18 3D and 8 2D after the fights (caps 32 / 12).
- Edit is clean after Play (no QA objects, no pool attachments). Camera home. Saved.

## Not verified
- **Listening:** levels are set by measurement, not by ear. The developer should play a fight and say what's too loud or too quiet (each set's `target` in `CombatAudio.SETS`, each group's volume).
- **Two players:** another player's shots, hits and reloads; needs the developer's Start.
- **Phone:** the sliders by touch on the emulator; the SOUND panel on a phone screen.
- **A real building:** the Indoor reverb (only a test slab).
- **Real fights:** block and parry, the RPG cue, and the kill thump on a real gun kill (the cue and thump functions ran; the trigger paths didn't).
- **Slider after a rejoin:** Studio has no DataStore access. The path is the GORE button's (`ProfileGateway.mirror`).
- **Performance:** no MicroProfiler run. The module has no per-frame loop (events, a 1.6 s moan check, cached raycasts).
- A 30-damage `TakeDamage` right after spawn made no thump (most likely the spawn protection absorbed it).

## Left open
- `AmbCity` (113356549160785) is "not approved for the requester", and some placed Sound with id 1541634 also isn't. Both predate this batch: the city ambience bed doesn't play in Studio. [[Open Items]]
- The developer's listening pass on levels.
- Acoustic simulation (Audio API) if walls should muffle shots; a full move to the Audio API first.

## Links
[[Injuries and Gore]] · [[Audio]] · [[Player Card]] · [[Weapons and Blaster]] · [[Melee]] · [[Persistence and Saves]] · [[Weapon and Combat Decisions]] · [[Sound and Asset Traps]] · [[UI Layout Traps]] · [[Batch Log]]

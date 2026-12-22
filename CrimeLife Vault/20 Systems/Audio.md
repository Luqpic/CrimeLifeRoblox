---
type: system
tags: [system, audio, ui]
updated: 2026-12-22
sources: ["[[2026-12-09 Sound Pass House UI Set]]", "[[2026-12-09 Sound Overhaul earshot Voices]]", "[[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio]]", "CrimeLifeRoblox/Art/Audio/", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.UI.Sounds.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.UI.SoundIds.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.UI.VoiceLines.luau"]
---

# Audio

**Skills:** `roblox-audio`, `roblox-ui` (load these for work here)

**Since 2026-12-10 every SFX comes from Openverse** ([[70 Batches/2026-12-10 Openverse Sound Revamp|2026-12-10 Openverse Sound Revamp]]; developer: "find from this ... openverse. Apply to all SFX"). `Art/Audio/openverse.py` searches CC0, public-domain and CC BY sound effects (nearly all Freesound), cuts each recording into events, has earshot's listening model rank the cuts against the slot's description, and writes the best over the slot's file. 158 slots come from Openverse; 13 keep their earlier sound (no recording scored +2): Baton_Hit, RPG_Equip, Open, Busted, Wasted, PuzzleSuccess, FinisherStamp, WantedUp, WantedClear, CrewRecruit and three footstep jump sets. CC BY sources are credited on the player card (SOUND CREDITS, `UI.SoundCredits`, no links in game); every source and its page is in `Art/Audio/OV/credits.json`, and every choice and its score in `OV/chosen.json`.

The table below names each family's folder; "made by" is how the file was first made (the earshot and synth batch, [[2026-12-09 Sound Overhaul earshot Voices]]). Each slot's file is now Openverse's unless kept.

| Family | Made by (before 2026-12-10) | Folder |
|---|---|---|
| UI stingers | Synthesized: `synth_ui.py` | `Art/Audio/UI` |
| Menu sounds | earshot's ui set | `Art/Audio/SFX/UIFoley` |
| Weapons | Synthesized shots, earshot mechanics and melee | `Art/Audio/SFX/Weapons` |
| World | earshot, synthesis, VoiceStudio grunts | `Art/Audio/SFX/World` |
| Ambience | earshot | `Art/Audio/SFX/Ambience` |
| Footsteps (new 2026-12-10) | Openverse only; `foot_luau.py` writes the Footsteps system's Default lists | `Art/Audio/SFX/Footsteps` |

## Pipeline (all in `Art/Audio/`)
1. **Make:** `openverse.py [slot ...]` (every SFX since 2026-12-10; `Footsteps` by name; `--again` redoes a chosen slot; `OV/exclude.json` bars recordings), `foot_luau.py` (footstep lists). The older makers stay for kept slots: `synth_ui.py`, `weapons.py`, `world.py`. Python runs as `uv run --no-project --with numpy --with scipy [--with soundfile] python ...`.
2. **Upload:** `python3 upload_audio.py 4998611 <Folder>` (Open Cloud Assets API, the group, key in `~/.roblox_key`). Resumable through `ids.json` ("<Folder>/<Name>"). `--update Name` uploads a changed file as a **new** asset (Open Cloud: "Updating Audio is not supported yet") and keeps the old id in `ids_replaced.json`. The account is ID verified: 2,000 audio uploads a month (about 400 used on 2026-12-09).
3. **Generate:** `python3 gen_luau.py` writes `UI.SoundIds` (every house sound by name; UIFoley overrides the synthesized UI of the same name; world names; ambience as `Amb<Name>`), `UI.VoiceLines` (each voice's file id and each line's start and length) and `Crew.Lines` (each crew character's lines by event). Never edit those three by hand.
4. **Push** the generated modules and any script that changed; Sound objects placed in the world are re-pointed by id in Studio (the maps are in the batch note).

## Voices (removed 2026-12-10)
The VoiceStudio voices (police, gangs, 45 crew) were removed at the developer's word ("they are hideous"): `UI.VoiceLines`, `PoliceClient.speak`, the recruit hello, `Art/Audio/Voices` and `voices.py` are gone. The speech bubbles stay; the crew's own lines (`crew_voices.json`, `Crew.Lines`) show unvoiced. The way it was built and checked is in [[2026-12-09 Sound Overhaul earshot Voices]]. [[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]

## Where each sound plays
| Sound | Where |
|---|---|
| Menu foley | `UI.Sounds` (every dialog button, `UI.Panels` Open/Close, Store tabs, notifications, dialogue letters); the weapon shop hover scripts and the inventory equip hold the foley ids as literals (sandboxed packages) |
| Stingers | as [[2026-12-09 Sound Pass House UI Set]]: LevelUp, CashOut, crate reveals, Hitmarker, Headshot, FinisherStamp, WantedUp/Clear, Busted/Wasted, puzzles, timers, keypad, lockpick |
| Weapons | each Tool's `Sounds`: `Shoot` folder (3 shots, or 3 swings for melee), `Hit` folder (2 hits, melee), `Equip`, `MagOut`, `MagIn`, `Charger`, `Impact` (RPG); `GuiController.DryFire`. Volumes by role: shot 0.55, swing 0.5, hit 0.7, equip 0.5, mechanics 0.6 |
| Doors, vaults, lifts | placed Sounds (DoorOpen, DoorClose, VaultDoorOpen, VaultLock, LockedDoorOpen, BarrierSlide, Buzzer, LiftDing); `Lifts.Lift` and `LiftClient` (LiftHum, BarrierSlide, LiftDing) |
| Alarms | the vault's bell (AlarmBell), the bank's alarm (AlarmLoop) |
| Robbery props | RobKaching (registers, ATMs, slots, the supplier), SupplyPickup (gold, safes, supply pickups), SupplyDrop, ButtonPress; a dropped duffel picked up: Pickup (`DuffelDrop`) |
| The law | `PoliceCars` (SirenLoop), `PoliceClient` (SirenShort for backup, Squelch on radio lines) |
| Cars | `VehicleFX` (EngineLoop, Skid, Whoosh), `CarCrashClient` (CarCrash, WoodSnap, Brush, MetalClang, BodyHit), horns (`VehicleService`, `TrafficService`) |
| Bodies | `NpcHitReact` through `CombatAudio.body` (flesh with Gore on, BodyHit with it off, Grunt1 to 4 or a woman's hurt; since 2026-12-17, later), `DeathGrunt` (Death1 to 3; a woman's look: HurtF; group Voices), `Finishers` cues (`FinisherMoves`: FinPunch1 to 3, FinSlap, FinBoom1/2, FinZoom, FinSwish, FinFlick, FinClub1/2, Whoosh, WoodSnap, BodyFall) |
| The player's body | `RbxCharacterSounds` (Death1, Fall, GetUp, Splash); jumps and landings stay the Footsteps system's |
| Crew and gangs | `CrewAbilities` (Laugh, GlassBreak, Explosion, Whoosh, Heartbeat, LiftDing), `Throwables`, `EnemyMoves` lunge (Whoosh) |
| Ambience | `AmbienceClient`: the camera's zone picks one bed, crossfaded over 1.6 s; SoundGroup `Main.Ambience` |
| Footsteps | `FootstepModule` (kept) |

## Watch out
- A Sound created on the server replicates to everyone; UI sounds play on the client (`UI.Sounds` in SoundService).
- A baked `SoundId` in a GUI, a placed Sound or a Tool does not follow `UI.SoundIds`: re-point those in Studio too.
- `ContentProvider:PreloadAsync` with a sound id **string** loads it as an image and logs "Asset type does not match requested type": preload Sound instances (fixed in `FinisherClient`).
- Open Cloud cannot update an Audio asset: a changed file is a new upload with a new id; re-run `gen_luau.py` and push.
- A Sound with `PlaybackRegionsEnabled` returns `TimePosition` 0 once it ends: "not playing at 0" does not mean it never played (read `Played` / `Ended`).
- Several scripts that run VoiceStudio and write `Voices/manifest.json` at once: `voices.main` reads the manifest again just before it writes.
- **VoiceStudio garbles teenage and high-pitched designs** (2026-12-09): Disrupters (young, high) mumbled 5 then 8 of 31 lines over two designs; Glitch (teenager) 10 of 10, Rocket (teenager) 6, five high-pitched crew 4 each. Adult designs at a moderate or low pitch read cleanly. Design new voices adult, moderate or low.
- Transcription is slow when two Whisper or VoiceStudio jobs share the GPU (16 s a line against about 1.5 s alone): run one at a time.

## Map atmosphere sounds (2026-12-11)
`AmbRain` (the rain bed, `CityLife`), `SteamHiss` (looped in the 14 steaming manholes, 40-stud roll-off), `PigeonFlap1/2` (a flock taking off), `Thunder1/2` (every 20 to 50 s in the rain): Openverse slots in `Art/Audio/openverse.py`, uploaded with `upload_audio.py`, ids through `gen_luau.py`. Three CC BY credits joined SOUND CREDITS. Seen in this Play's log: `AmbCity` (113356549160785) "not approved for the requester" (from the 2026-12-10 revamp; check the street ambience plays). [[70 Batches/2026-12-11 Map Atmosphere Realism Lively|2026-12-11 Map Atmosphere Realism Lively]]

## Softer alarm (2026-12-11, later)
The bank alarm was heard map-wide (`AlarmSpeaker.AlarmSound` Inverse roll-off to 10,000 studs). Now InverseTapered 15 to 150 at Volume 0.35, the vault's `Spinnyspin.Alarm` 12 to 61 at 0.45 (both cloned per robbery by `Heist.Services.AlarmEffects`). New `AlarmLoop` slot: a soft bell ring (CC0, freesound 572529), `ALERT.flac` barred in `OV/exclude.json`; the wav is ready, its upload waits for the network. [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## Softer alarm uploaded (2026-12-11 night)
`AlarmLoop` is 125237394837551 (was 86264239118051) in `ids.json`, `UI.SoundIds` and `HeistShared.Config.Sounds`; and on the
place's `BankVault.AlarmSpeaker.AlarmSound`. In the local file the vault door's `Spinnyspin.Alarm` is the bell (`AlarmBell`). `upload_audio.py --update`
records a replaced id only after its upload succeeds. [[70 Batches/2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm|2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm]]

## Gun shots by label (2026-12-12)
`openverse.py guns` builds each class's pool only from recordings labelled as that gun type (`gun_label_ok`: the title,
or a generic title's tags; tested in `test_gun_labels.py`), gives every gun its own recording first, then three shots
(own cuts, the same session's spare recordings, else +-4 % pitch); no file is shared. Each gun's source:
`OV/gun_sources.json`. Re-run with `~/.local/share/uv/tools/earshot/bin/python openverse.py guns` (it keeps every gun
whose recording is still labelled right), then `upload_audio.py --update` the changed files and re-point the place's
Sounds old id to new. [[70 Batches/2026-12-12 Gunshot Sounds Recheck|2026-12-12 Gunshot Sounds Recheck]]

## Shots and hits mastered (2026-12-12)
Every gun shot and the hit feedback (Hitmarker, Headshot, BodyHit) pass `openverse.py`'s `master()`: low-mids down,
presence and air up, a harder attack, a short sub thump under the onset (per class in `GUN_MASTER`, per hit in
`HIT_MASTER`), gentle saturation. Shots level at -10.5 dB RMS (silenced -14.5). Change the feel in those two tables,
then `openverse.py guns-remaster` (the hits: re-run their slots), upload with `--update`, re-point the Sounds. Hit
volumes: `UI.Sounds` Hitmarker 0.6, Headshot 0.7; `NpcHitReact` thud 0.6 + 0.2 t. [[70 Batches/2026-12-12 Sharper Punchier Gunshots and Hits|2026-12-12 Sharper Punchier Gunshots and Hits]]

## Combat audio (2026-12-17, later)
`ReplicatedStorage.Combat.CombatAudio` plays every combat sound on the client (started by `StarterPlayerScripts.CombatAudioClient`):
- **The mix:** static SoundGroups under `SoundService.Main`:
  - **Combat** (Glue compressor; LowHealth EQ under 25 % health) holds Outdoor (Slap echo), Indoor (Room reverb), Far (Air EQ + Tail reverb), Impacts, Bodies and Voices.
  - **Ambience** ducks under Combat (side chain).
  - **Interface** (UI.Sounds, hit marks).
  - The player's sliders COMBAT / AMBIENCE / INTERFACE set the three group volumes (attributes `VolCombat`, `VolAmbience`, `VolInterface`; [[Player Card]]).
- **The sets:** 29 sets, 53 Store takes from Roblox's licensed Pro Sound Effects library (`Art/Audio/store.py`, measured in Studio, levelled by `target` rms, `offset` to the hit) plus 8 house sounds. Gore sets are silent with Gore off.
- **Playback:** pooled (32 3D, 12 2D; a full pool takes its oldest sound of no higher priority), a gap per set, no take twice running, pitch jitter.
- **Where it plays:**
  - Shots: others' through Far past 90 studs, Indoor or Outdoor nearer (a roof ray); suppressed guns (Tool attribute `Suppressed`) never far; yours 2D.
  - Rounds: flybys within 7 studs; surfaces by material.
  - Bodies and voices: NPC hits (`CombatAudio.body`), gore (`CombatAudio.gore`), voices capped 3 at once; a woman's look (attribute `Voice` "f") in a woman's voice; moans every 5 to 9 s when down.
  - Others' reloads from `_reloading`.
  - Server cues over `Combat.Remotes.CombatCue` (block, parry, explosion).
  - Your own body: hurt thump, low health heartbeat, kill thump.
- **Change a level:** the set's `target` in `CombatAudio.SETS`; a new take: measure its rms in Studio (AudioAnalyzer) and add it. [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

## Shared with the camera (2026-12-17, latest)
[[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]].
- **The cue:** `CombatAudio.cue(name, at, range, extra, power)` passes `power` on. The explosion cue now also kicks each camera by distance (`CameraFX.explosion`), and every blast source sends it: RPG 1, car 1.3, crew blast by radius, grenade 0.9. The unseen engine `Explosion`s that cued the old shake are gone.
- **The whiz:** `CombatAudio.flyby` returns the whiz point, and ShotReplication flinches the camera there.
- **Settings:** the card's SOUND panel is now SETTINGS, with the CAMERA SHAKE slider under the three volumes.

## The deep punch (2026-12-22)
- Four synthesised sub-bass thuds (`Art/Audio/thuds.py`, `Art/Audio/SFX/World/`): BodyThud 82599980935562, HurtThud 122857026049223, ShotThud 139280678728984, ShotThudHeavy 138553341399302. `CombatAudio` plays one under every shot (heavy guns: ShotThudHeavy), every hit on a body, and the hit you take (HurtThud, volume 0.6 to 1.4 with the damage). Sub-bass share of a shot: Glock 0.008 to 0.361, AK47 0.057 to 0.498, Remington 0.459 to 0.537; the crack's energy kept (0.96 to 1.03). Test `CombatAudio_Test` 12/12. [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]]

## Hurt voices by kind of hit (2026-12-22)
- `CombatAudio.HURT_VOICES[kind]` = { male set, female set }; kinds blunt, shot, head, blade, blast, fire. The kind travels as the last argument of `HitReaction.tell`; `HitReaction.cry` is a voice with no hit (blast, fire). `VOICE_EVERY` 0.6 s per body. [[70 Batches/2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices|2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices]]

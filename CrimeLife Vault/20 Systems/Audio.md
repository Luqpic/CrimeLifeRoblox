---
type: system
tags: [system, audio, ui]
updated: 2026-12-09
sources: ["[[2026-12-09 Sound Pass House UI Set]]", "[[2026-12-09 Sound Overhaul earshot Voices]]", "[[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio]]", "CrimeLifeRoblox/Art/Audio/", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.UI.Sounds.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.UI.SoundIds.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.UI.VoiceLines.luau"]
---

# Audio

**Skills:** `roblox-audio`, `roblox-ui` (load these for work here)

The game's sounds and where each comes from. Since 2026-12-09 evening the whole game is on our own sounds: every gun, melee weapon, door, alarm, robbery prop, car, siren, finisher, grunt, menu click and stinger; none of the old library ids is left in a script or a placed Sound (checked by sweep, [[2026-12-09 Sound Overhaul earshot Voices]]). The footsteps are the one family kept (the developer did not pick "Footsteps remade").

| Family | Made by | Folder |
|---|---|---|
| UI stingers (rewards, level up, reveals, cash out, BUSTED, puzzles, timers) | Synthesized: `Art/Audio/synth_ui.py` | `Art/Audio/UI` |
| Menu foley (Hover, Click, Back, Tab, Open, Close, Confirm, Toggle, Notify, Alert, Denied, Type, Equip, Pickup, Drop) | earshot's ui set: a key, a page, a drawer, a shutter, knocks | `Art/Audio/SFX/UIFoley` |
| Weapons (62 weapons, 216 files) | Shots synthesized (`weapons.py shot()`); mechanics, swings and hits from earshot | `Art/Audio/SFX/Weapons` |
| World (doors, vaults, alarms, sirens, radio, cars, props, bodies, finishers, grunts) | earshot, or synthesized where it has no such thing (alarm bell, bank alarm, sirens, radio, engine, lift hum); grunts in VoiceStudio | `Art/Audio/SFX/World` |
| Ambience beds | earshot (`city/street`, `city/distant`, `room_tone/quiet`, `cafe/busy` with slot chimes, a low-passed underground) | `Art/Audio/SFX/Ambience` |
| Voices (police, gangs, 45 crew characters) | VoiceStudio, original designed voices | `Art/Audio/Voices` |

**earshot** (github.com/Leonxlnx/earshot, Leon Lin, MIT): renders sounds from code, the realistic ones learned from CC0 / public-domain recordings; what it renders is ours for any use. Installed as a uv tool with its listening models (`uv tool install "earshot[images,listen,measure] @ ..."`, about 2.2 GB in `~/.cache/earshot`). Every new sound was scored with `earshot rank "<description>" files` (its CLAP model); the numbers are in the batch note.

## Pipeline (all in `Art/Audio/`)
1. **Make:** `synth_ui.py` (UI), `weapons.py` (weapons), `world.py [World|UIFoley|Ambience]`, `voices.py [Voice ...]` (voices), `voices.py --grunts`. Python runs as `uv run --no-project --with numpy --with scipy [--with soundfile] python ...`.
2. **Upload:** `python3 upload_audio.py 4998611 <Folder>` (Open Cloud Assets API, the group, key in `~/.roblox_key`). Resumable through `ids.json` ("<Folder>/<Name>"). `--update Name` uploads a changed file as a **new** asset (Open Cloud: "Updating Audio is not supported yet") and keeps the old id in `ids_replaced.json`. The account is ID verified: 2,000 audio uploads a month (about 400 used on 2026-12-09).
3. **Generate:** `python3 gen_luau.py` writes `UI.SoundIds` (every house sound by name; UIFoley overrides the synthesized UI of the same name; world names; ambience as `Amb<Name>`), `UI.VoiceLines` (each voice's file id and each line's start and length) and `Crew.Lines` (each crew character's lines by event). Never edit those three by hand.
4. **Push** the generated modules and any script that changed; Sound objects placed in the world are re-pointed by id in Studio (the maps are in the batch note).

## Voices
- **Who:** police (PoliceA, PoliceB, PoliceC: one per officer, picked per client), the six gangs (Thug, Offender, Disrupters, Smuggler, Bandits, Saboteur, by `EnemyTemplate`), and every crew character in its own voice (`Crew_<CrewKey>`). Civilians: none.
- **What they say:** the police say `PoliceBrain.LINES`, the gangs `Callouts.LINES` gang*, the crew their own lines from `Art/Audio/crew_voices.json` (original lines in each character's spirit, no quotes from the source; kid-safe; events Spot, Taunt, Reload, Hurt, Kill, Finish, Cheer, Rob, Recruit). A crew member's event without its own line (Throw) falls back to the shared crew line, unvoiced.
- **Made:** each voice designed in VoiceStudio (`/design/describe` then `POST /profiles` kind design; the crew and Disrupters with a fixed seed for a distinct identity), every line spoken with `engine=omnivoice` (the app's active engine csm-1b is gated), levelled to -16 dB RMS, the police radio lines band-passed, packed into one file per voice with 0.3 s gaps. **Never** a clone of a real actor or of the developer's own voice profiles.
- **Unvoiced:** a line every take of which misread goes into `Voices/skip.json`; `voices.py` leaves it out of the file, so its bubble shows without a voice (22 lines on 2026-12-09).
- **Checked:** every line transcribed back by Whisper large-v3 turbo (mlx, local) and compared word for word (contractions and numbers normalized); a wrong line is made again with other seeds, then with "!" spoken as "." (`scratchpad line_check.py --fix`, the method is in the batch note). Grunt lines (Ugh!, Ow!) are not transcribed.
- **Played:** `PoliceClient.speak` on each callout bubble: a Sound in the speaker's Head with the voice's file and `PlaybackRegion` = the line, 3D, RollOff 12 to 140 studs, a new line from the same speaker cuts the last. `CrateStage.hero` plays a new recruit's Recruit line 0.9 s after its sting.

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
| Bodies | `NpcHitReact` (BodyHit, Grunt1 to 4 at random), `DeathGrunt` (Death1 to 3), `Finishers` cues (`FinisherMoves`: FinPunch1 to 3, FinSlap, FinBoom1/2, FinZoom, FinSwish, FinFlick, FinClub1/2, Whoosh, WoodSnap, BodyFall) |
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

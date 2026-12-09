---
type: batch
tags: [batch, audio, ui, crew, enemies, weapons]
updated: 2026-12-09
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio]] (prompt, the mid-task message and picker answers)", "Studio session 2026-12-09 evening (local file Crimelife city.rbxl)", "CrimeLifeRoblox/Art/Audio/ (voices.py, weapons.py, world.py, crew_voices.json, upload_audio.py, gen_luau.py, ids.json)", "github.com/Leonxlnx/earshot @ 7a7f7c5 (MIT)"]
---

# 2026-12-09 Sound Overhaul earshot Voices

The fourth batch of the evening's sound request ([[2026-12-09 Sound Pass House UI Set]] was the third), grown by the developer's message mid-task into the whole game's sound.

## Asked for
> "connect to voicestudio to create sounds for teh game ... to crew to NPCs" (picker voices: "Police", "Gangs")

Mid-task:
> "The idea is that we will revamp the whole sound design in teh game. Change every single existing sound too. Use this repo too to enhance the sfx experience https://github.com/Leonxlnx/earshot.git
> Also for the crew members, use real voice lines from their fictional counterparts"

**Refused: real voice lines.** Clips from the games and films are copyrighted audio, and the voices belong to real actors. Roblox removes such uploads and can strike the account; cloning an actor's voice is the same problem. Claude said so and offered original lines in each character's spirit instead.

**Picker answers (mid-task):**
- Crew voices: "Original lines, own voices (Recommended)".
- Guns: "earshot, shaped per gun (Recommended)".
- UI: "Foley clicks, keep stingers (Recommended)".
- Extras: "Listening models", "City ambience" (not "Footsteps remade").

## What changed
**Voices (VoiceStudio, `Art/Audio/voices.py`)**
- 9 police and gang voices (PoliceA, B, C; Thug, Offender, Disrupters, Smuggler, Bandits, Saboteur) speak all 94 of their lines; 45 crew characters speak 450 original lines (`crew_voices.json`, 10 a character over 9 events).
- Each voice is one packed file; `UI.VoiceLines` (generated) holds each line's start and length; `PoliceClient.speak` plays the line over the speaker with `PlaybackRegion`; `Callouts` registers each crew character's lines as `crew_<Key>_<Event>` and picks the member's own; `CrateStage.hero` plays a recruit's Recruit line.
- Seven grunts and death cries in gang voices (`voices.py --grunts`) replace the library grunts.

**earshot** (cloned, read, installed as a uv tool with the listening models; MIT, renders from CC0-learned designs, no audio in the repo)
- **Weapons (`weapons.py`, 216 files):** every gun gets 3 shots of its own. earshot's two shot designs read to its own model as a kick drum or a door slam ("a gunshot" best z +1.8, no match), so the shots are synthesized here (crack, driven body, thump, action click, slapback, tail) with 9 class recipes tuned over three rounds against that model, a seeded per-gun voice, suppressed guns muffled with the slide's clack left bright. Mechanics per family (pistol, rifle, shotgun) and the melee swings and hits from earshot (each hit a body punch with the weapon's material on top); the RPG launch and its explosion.
- **World (`world.py`, 59 files):** doors, vault door and lock, lift ding and hum, buzzer, barrier, robbery props (a cash register, a bag zip), explosions, glass, crouch and get-up cloth, body hit and fall, car crash, skid, horn, wood snap, brush, metal clang, laugh, heartbeat, the finishers' 11 cues; synthesized where earshot has nothing (police siren wail and yelp, radio beep and static, alarm bell, building alarm, engine idle, lift hum).
- **Menu foley (15):** earshot's ui set (a mechanical key for a click, a page for a tab, a drawer for open and close, a shutter for confirm, knocks for notify, alert and denied); the synthesized stingers stay.
- **Ambience (6 beds, `AmbienceClient` new):** city street, distant city above 90 studs, bank lobby room, casino floor (crowd and slot chimes), vault rumble; zones from `HeistZones` and `CasinoZones` and the vault shells; crossfaded; SoundGroup `Main.Ambience`.

**In Studio**
- 124 weapon Tools (every copy of the 62 weapons), 822 sounds; melee `Hit` became a 2-sound folder (`impactEffect` already picks one); `GuiController.DryFire`.
- 166 placed Sounds re-pointed by id or name (map below); `RbxCharacterSounds` death, fall, get-up and splash (now mirrored).
- 28 scripts moved from literal library ids to `UI.SoundIds` (`HouseSounds.<Name>`): `PoliceClient`, `CarCrashClient`, `CrewAbilities`, `NpcHitReact`, `Throwables`, `VehicleFX`, `LiftClient`, `FinisherClient`, `BackHolsterClient`, `VehicleService`, `TrafficService`, `PoliceCars`, `Lifts.Lift`, `EnemyMoves`, `DeathGrunt`, `CivilianService`, the weapon shop hovers, the inventory equip, `FinisherMoves` (cue names), and the documentation tables in `HeistShared`, `RestaurantShared` and `Gas2GoShared` Config.
- Earlier in the batch: the heist puzzles (WireCut, a pitch per memory pad, KeypadWrong, Toggle, PuzzleSuccess and PuzzleFail), the safe keypad (KeypadBeep a digit), the lockpick (LockpickClick a pin), the heist clock's last ten seconds (TimerTick, TimerUrgent), a dropped duffel picked up (Pickup).
- `UI.Sounds.VOLUME`: the foley names sit higher (levelled 4 dB under the synthesized set).
- `Finishers_Test` checks cue names against `UI.SoundIds` instead of bare numbers.

**Placed Sounds map (old id → new):** 101175803696900 and 140448992532889 BarrierSlide; 106586585181583 SupplyPickup; 111982320099998 RobKaching (GoldGrab and SafeRob: SupplyPickup); 129370429767776 PuzzleFail (WordScrambleIncorrect: KeypadWrong); 132766738478006 PuzzleSuccess (Hacked: HackChirp); 138533090376585 Explosion; 140635119444127 LockedDoorOpen; 145453683 AlarmBell; 195315577 Buzzer; 250821032 and 2957082165 VaultLock; 2957083203 VaultDoorOpen; 3746956704 Crouch; 5549916349 DoorOpen; 5762208048 SupplyDrop; 6058561501 DoorClose; 6431334087 LiftDing; 7041558418 AlarmLoop; 7309103844 ButtonPress; 73112081989507 TimerTick; 9113468907 GetUp; 930700226 Buy; 83608520 (the quarantined Uzi) the MAC-10's shot; the dialogue ticks Type.

## Decisions
- Gunshots are synthesized, not earshot's (its own model hears its shots as drums); everything else earshot first, synthesis where it has no such thing. [[Weapon and Combat Decisions]]
- The crew speak original lines in their own designed voices; never real clips or cloned actors. [[Enemy and World Decisions]]
- Menu sounds are foley; rewards and stingers stay musical (the picker).
- Footsteps kept; jumps and landings stay the Footsteps system's (the developer did not pick them).

## Asset sources
- earshot renders (ours, MIT tool, CC0-learned designs) and our own synthesis; VoiceStudio voices designed from words (never cloned). Uploaded to the group: 216 weapon, 59 world, 15 foley, 6 ambience, 9 voice files plus the crew's 45 and the voices remade (about 400 of the month's 2,000).
- No Creator Store or library audio is left in a script or placed Sound.

## Statement check
- "Change every single existing sound too": every Tool, placed Sound and script id swept (0 left); footsteps kept by the picker.
- "Use this repo": earshot made the weapon mechanics and melee, the world, the menu foley and the ambience, and its listening model scored every sound.
- "for the crew members, use real voice lines": not done (copyright, actors' voices); original lines voiced instead, by the picker.
- [[Developer Statements]] mobile first: no new UI. Never publish: not published.

## Verified
- **Scores (`earshot rank`, its CLAP model; z ≥ 3 strong, 2.5 to 3 plausible):**
  - "a gunshot": 52 guns, 50 strong and 2 plausible (best +4.0); "a silenced pistol shot": 6 of 6 strong; RPG "a rocket launcher firing" +3.1, its impact "an explosion" +3.2.
  - Melee "a weapon hitting a person": 12 of 14 strong or plausible, the knife's and the crowbar's second hits weak; swings "a weapon swung through the air" 7 of 7 strong; mechanics "a gun being reloaded": 3 strong, 2 plausible of 16 (latches and cloth, not reload sounds; see Not verified).
  - World: police siren +5.1 (loop) and +5.2 (short), glass +5.1, horn +4.8, skid +4.6, vault door +6.6, car crash +3.4, engine +3.4, building alarm +3.7, lift hum +3.0, cash register +2.7, alarm bell +2.6, radio +2.9, explosion +2.9, laugh +5.1, heartbeat +4.2, grunts and death cries 7 of 7 strong; finisher punches 4 strong, clubs plausible and weak, whooshes strong.
- **Voices:** every line transcribed by Whisper large-v3 turbo (local) and compared word for word. Police and gangs: after the retries, all 94 read right but one ("Ugh, my head!", PoliceB). Disrupters needed two redesigns (the high-pitched designs garbled 5 and 8 of 31). The crew: 66 of 439 read wrong on the first pass; the teenage, high-pitched and young-moderate designs garbled (Glitch 10 of 10), so 10 characters were redesigned (young adults at a low pitch, middle-aged at a moderate one). **804 lines are voiced; 21 crew lines and 1 police line are left unvoiced** (`Voices/skip.json`: every take misread; their bubbles still show; some are likely right but spelled otherwise, as "Forty Seven" heard "47"). In Play, a crew Dragon line and a police line played to the end of their regions from the speakers' heads.
- **In Play:** all 105 `UI.SoundIds` entries and the voice files load (`PreloadAsync`, 0 failed); a gang callout made a `Voice` Sound in the speaker's head with the right region, and a test sound played 14.57 s to 15.22 s of the file and stopped; the ambience switched to the bank lobby bed and the casino bed when the player was moved there.
- **Sweeps:** 0 Tool sounds and 0 placed Sounds off the new set; no script holds a library sound id (images, animations and the quarantined `QuestFeedbackController` aside).
- **Suites:** city 480 / 484, the 4 (`Finishers` 2 fixed, `PassOwnership`, `PoliceSpawnPoint` timeout) 85 / 85 on a rerun; heist `RunAll` 787 / 1 then 788 / 0.

## Not verified
- **Not heard by a person.** Everything was measured and scored by a model; taste, loudness balance in a real fight, and whether the crew voices fit each character need the developer's ears.
- The reload mechanics score weakly as "reload"; they are earshot latches and cloth.
- The ambience on a phone, the crew lines in a live crew fight, the recruit hello in the crate stage.

## Left open
- Listen pass: guns, crew voices, ambience levels (Open Items).
- 22 unvoiced lines (`Art/Audio/Voices/skip.json`), 7 of them Recruit lines (Ace, Goldie, Mumbles, Rookie, Thorn and two more say nothing when won): reword or remake them.
- 11 house sounds still unwired (Back, Confirm, Reward, CashGain, XpTick, KeypadOk, HackChirp, CrewRecruit, CrewLevelUp, Drop and Pickup in menus); world Jump, Land, LandHard, Park bed and Swimming unused.
- A volume slider for the ambience (the group exists).

## Links
[[Audio]] · [[Crew]] · [[Enemies and Spawner]] · [[Weapon and Combat Decisions]] · [[2026-12-09 Sound Pass House UI Set]]

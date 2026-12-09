---
type: batch
tags: [batch, audio, ui]
updated: 2026-12-09
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio]] (prompt and picker answers)", "Studio session 2026-12-09 evening (local file Crimelife city.rbxl)", "CrimeLifeRoblox/Art/Audio/ (synth_ui.py, upload_audio.py, gen_luau.py, ids.json)"]
---

# 2026-12-09 Sound Pass House UI Set

## Asked for
> "connect to voicestudio to create sounds for teh game, I need you to design a SFX for each sound in teh game stretching from GUI buttons, to fights to objects to crew to NPCs, ect."

**Picker answers:**
- "Mix (Recommended)": GUI, rewards, stingers and alerts synthesized in code; realistic sounds from the licensed library.
- Voices "Police", "Gangs" (the next batch).
- "Yes, verified" (2,000 uploads a month).
- "Real world, punchy UI".

**VoiceStudio** (0.5.7, local API on port 3900) makes voices only, so it is used for the voice batch.

## What changed
- **51 house sounds** synthesized (`Art/Audio/synth_ui.py`), uploaded to the group as Audio (`upload_audio.py`) and listed in a generated `UI.SoundIds`. In seven groups:
  - **menus:** Hover, Click, Back, Tab, Open, Close, Confirm, Denied, Toggle, Notify, Alert, Type;
  - **money:** Buy, Upgrade, Equip, CashGain, CashPickup, Reward, LevelUp, XpTick, BagFull, BagStart, CashOut;
  - **crates:** CrateTick, CrateOpen, four rarity reveals;
  - **robbing:** TimerTick, TimerUrgent, PuzzleSuccess, PuzzleFail, LockpickClick, three keypad sounds, WireCut, HackChirp, C4Tick;
  - **stingers:** Hitmarker, Headshot, FinisherStamp, WantedUp, WantedClear, Busted, Wasted;
  - **crew:** CrewRecruit, CrewLevelUp;
  - **items:** Pickup, Drop.
- **`UI.Sounds`** is the one library: `play` / `get` / `VOLUME`, the old `hover` / `click` / `denied` / `bind` kept.
- **Re-pointed to the house set:**
  - **Scripts:** `WeaponaryShopController`, `VehicleClient`, `Gacha.CrateStage` (reel tick, reveal stings at 0.6 + 0.1 a rank), `Leveling.Constants`, `CashService`, and the six unmirrored ones (the shop's hover scripts and the inventory's equip, now mirrored).
  - **Sound objects** (15, in Edit): the dialog ticks, Hitmarker and Headshot, the bag and cash-out sounds, C4 tick, lockpick fail, the word scramble, the casino computers' hack success.
- **New hooks** where nothing sounded:
  - menus open and close (`UI.Panels`);
  - a notification card (`NotificationController`, Alert for errors);
  - wanted star up and all clear (`WantedHud`);
  - BUSTED and death titles (`DeathScreen`);
  - the finisher name stamp (`FinisherClient`);
  - Store tabs (`StoreController`);
  - the melee lunge's whoosh (`EnemyMoves`).
- **Broken sounds fixed:** the footstep module's Water set (Carpet steps, 9 private ids from another creator, "User is not authorized" every Play) now uses Creator Store puddle steps and Pro Sound Effects splashes.

## Decisions
- **Ids:** the house sounds' ids live in one generated module. A script reads them there; a baked Sound object gets its id in Edit (the remap below).
- **Realistic sounds kept:** guns, impacts, cars, doors and alarms were licensed and working. This pass replaced only the broken ones and added the lunge's.
- **Remap** (old id to house sound):
  - 10066931761 Hover, 10066936758 Type, 8816939097 Click, 138405257788302 Denied;
  - 17161225362 Buy, 127170375041015 Upgrade, 111258886624386 Equip, 134821092416328 LevelUp;
  - 127722178646940 CashPickup, 112283037672337 CashOut, 17208380755 BagFull, 9114203006 BagStart;
  - 107785733040651 C4Tick, 136518625715192 and 3774415505 PuzzleFail, 128170212983132 and 88357789399562 PuzzleSuccess;
  - 17686647820 Hitmarker, 118799613600209 Headshot, 95148743653937 Reward.

## Asset sources
- **The 51 house sounds:** made in code (Art/Audio), uploaded to group 4998611.
- **Water steps:** Creator Store "mud_puddle_step" 01, 02, 03, 05, 06, 04 (111519254638959, 106873508623266, 77036358585945, 108574512542351, 123731349920567, 114315562002356). Pro Sound Effects 9120582975 (water slosh), 9113361614 (light water slap), 9117940837 (puddle impact).

## Statement check

| Statement | Result |
|---|---|
| A SFX for each sound, GUI to NPCs | Partly. Every UI sound slot is the house set and every broken sound is replaced; realistic ones kept; 19 house sounds wait for hooks (Open Items); NPC voices next batch. |
| Punchy UI, real world | Met by design (see [[Audio]]). |

## Verified
- **Every sound by measure:** length, -1 dBFS peak, no clipping, RMS -14 to -22 dB, a spectrogram sheet. A first sheet caught a bug: `tone()` without a glide gave a constant, so 8 beeps were silent. Fixed and re-rendered.
- **All 51 load on the client in Play** (none failed).
- **In Play these played:** a panel's Open and Close, a notification card's Notify, WantedUp at 2 to 4 stars, WantedClear at 0.
- **Water ids:** none of the 9 left in the footstep module.
- **Suite:** city 484 / 484. **Mirror:** `diff.py --write` synced the one Studio-side change (the heist config's reference table).

## Not verified
- **Not heard:** the sounds were checked by measure and spectrogram, not listened to. Your ears decide the taste.
- **Not played in this pass:** the crate reveal, a purchase, level up, BUSTED, death.

## Left open
- **19 house sounds not yet wired:** Back, Confirm, Toggle, Reward, CashGain, XpTick, TimerTick, TimerUrgent, LockpickClick, KeypadBeep, KeypadOk, KeypadWrong, WireCut, HackChirp, CrewRecruit, CrewLevelUp, Pickup, Drop.
  - They belong in the puzzles (lockpick, keypad, wires, hack), the heist timer, the crew menu, and dropped bags and supplies.
  - Each is a one-line `Sounds.play` at its spot.
- **Voices** for police and gangs: the next batch.

## Links
- [[Audio]]
- [[HUD and UI Shell]]

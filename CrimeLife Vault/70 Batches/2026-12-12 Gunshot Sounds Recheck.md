---
type: batch
tags: [batch, audio, weapons]
updated: 2026-12-12
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-12 Gunshot Sounds Recheck|the prompt]]", "Art/Audio/openverse.py (guns, gun_label_ok, gun_family)", "Art/Audio/test_gun_labels.py", "Art/Audio/OV/gun_sources.json", "Art/Audio/OV/gun_sources_before.json"]
---

# 2026-12-12 Gunshot Sounds Recheck

Place: the local file `Roblox Games/Crimelife city .rbxl`, saved by Claude, never published.

## Asked for
- Recheck every gun's shot sound: "some shotgun sounded like rifle and some vice versa"; redo the weird and unsuitable ones.
- (A note about music, "Never Say Never", was withdrawn at the picker.)

Picker: "Fix wrong ones + 3 varied shots": every wrong gun gets a recording labelled as its type, every gun three
different shots, no file shared between guns.

## What was wrong
The 2026-12-10 revamp ranked each class pool with CLAP alone, from 8 search results a query. CLAP does not tell a
shotgun from a rifle (it scores most gunshots as "rifle"), and the searches let other recordings in: "Machine Gun.wav"
is tagged Shotgun, for one. Found by matching every gun's file to its source cut (waveform correlation) and reading the
source's own title and tags:
- 6 of 11 shotguns were not shotgun recordings: SPAS-13 "Hand Gun 6", MP-153 "9mm_gunshot" (the PB's file),
  Sawed-Off 870 "Machine Gun" (the M249's file), Remington 870 and Trench Shotgun "Bullet Impact", Double Barrel
  "Silenced Shot".
- Battle Rifle "barreta M9 shot" (a pistol), M16A1 a suppressed rifle, AR-18 and Machine Pistol one "Gun Battle Short"
  file, M1911 a flare pistol, Competition Pistol an AR-15 pistol, MP443 a .357 revolver, Tactical Carbine "Ak47 or
  pistol gunfire identify", DMR a file tagged 12-gauge, 9mm and rifle at once, Classic Rifle / HCAR / AMB-17 pitched
  copies of other guns.
- 49 of 54 guns played one identical file as all three shots; 5 files were shared by two guns.

## What changed
`openverse.py` (the guns section):
- **`gun_label_ok`:** a recording joins a class pool only if its uploader labelled it that type. A title that names a
  gun type must name the class's type and no other; a generic title ("Gunshot001") falls back to the tags. Barred
  outright: reloads, racks, clicks, impacts, ricochets, silenced, flare, toy, air guns, battles, shootouts, headshots.
  `test_gun_labels.py` holds 16 label cases and 6 session cases.
- **Pools:** 8 to 10 searches a class at 20 results (tags kept), shared by classes of one type (Rifle with Battle,
  SMG with PistolAuto), up to 40 labelled recordings.
- **Assignment, two passes:** every gun first gets its own recording (a correctly labelled current one is kept; the
  rest take the best free one, a session no other gun plays first), then its three shots: the recording's own cuts,
  then the same session's unused recordings (same uploader and title stem, `gun_family`), then +-4 % pitch.
- `OV/gun_sources.json` records each gun's recording and three takes; `gun_sources_before.json` the old ones.

Result: **31 guns kept** their recording (now three files each), **23 got a new one**:

| Gun | Class | Was | Now | Shots |
|---|---|---|---|---|
| Compact Pistol | PistolLight | Gunshots | 9 mm blend pistol with added omph.wav | own, pitch 0.96, pitch 1.04 |
| MP443 | PistolLight | 357 Magnum Ext.wav | [SEMI-RAW] P38 AC42 Shot (4) | own, pitch 0.96, pitch 1.04 |
| M1911 | PistolLight | Flare Pistol- Gunshot | Vektor CP1 | own, pitch 0.96, pitch 1.04 |
| Competition Pistol | PistolLight | AR15 pistol shot | handgun-one-shot.wav | own, pitch 0.96, pitch 1.04 |
| Machine Pistol | PistolAuto | Gun Battle Short.wav | Uzi burst.mp3 | own, pitch 0.96, pitch 1.04 |
| APS | PistolAuto | Gunshot001 | MP5 submachine gun down the street.aif | own, same session, pitch 0.96 |
| Snub Revolver | PistolHeavy | Gunshot Revolver 22.wav | 357 Magnum Ext.wav | own, own cut, own cut |
| Kriss Vector | SMG | PPSh Shooting.wav (the Glock 18's) | hv_uzi.wav | own, pitch 0.96, pitch 1.04 |
| AR-18 | Rifle | Gun Battle Short.wav | M16 Single Shot 4.flac | own, pitch 0.96, pitch 1.04 |
| M16A1 | Rifle | Assault rifle suppressor gunshot. | Izhmash Saiga MK-106.wav (an AK-pattern rifle) | own, pitch 0.96, pitch 1.04 |
| AR Carbine | Rifle | Gunshot (tagged pistol and rifle) | S05-12 Rifle shot at some distance.wav | own, pitch 0.96, pitch 1.04 |
| Tactical Carbine | Rifle | Ak47 or pistol gunfire identify | zak.mp3 (an AK47 field recording) | own, pitch 0.96, pitch 1.04 |
| Classic Rifle | Rifle | a pitched copy of another gun | M16 Single Shot 5.flac | own, pitch 0.96, pitch 1.04 |
| AMB-17 | Rifle | a pitched copy of another gun | Medium AR 8.wav | own, pitch 0.96, pitch 1.04 |
| HCAR | Battle | a pitched copy of another gun | M16 Single Shot 1.flac | own, pitch 0.96, pitch 1.04 |
| Battle Rifle | Battle | barreta M9 shot | Medium AR 1.wav | own, pitch 0.96, pitch 1.04 |
| DMR | Battle | REC_1_H4NFAR_STR.wav | Medium AR 9.wav | own, pitch 0.96, pitch 1.04 |
| SPAS-13 | Shotgun | a pitched copy of another gun | Coachgun_Fire2.wav | own, same session, same session |
| MP-153 | Shotgun | 9mm_gunshot.wav | Shotgun Shot 01.wav | own, pitch 0.96, pitch 1.04 |
| Remington 870 | Shotgun | Bullet Impact 21 | Unrelenting Shotgun | own, pitch 0.96, pitch 1.04 |
| Sawed-Off 870 | Shotgun | Machine Gun.wav | shotgun Gunshot.mp3 | own, pitch 0.96, pitch 1.04 |
| Trench Shotgun | Shotgun | Bullet Impact 14 | Shotgun Shot | own, pitch 0.96, pitch 1.04 |
| Double Barrel | Shotgun | Silenced Shot | R11-57-Shotgun Blast.wav | own, pitch 0.96, pitch 1.04 |

Kept (labelled right): Glock 17, PB, USP Compact, SIG M17, M45A1, Smart Pistol, Glock 18, Deagle, Mateba 2006M,
S&W 29, Magnum Revolver, Heavy Pistol, Silenced Pistol, MP5-SD, MP9, MP5, MAC-10, Sig MPX, FN P-90, AK47, AKM,
AUG A-3, Scar L, HK G3, M14 EBR, M249, Mossberg 590, Benelli M4, Itacha Mag-10, Spas 12, Pump Action.

**Into the game:** 130 changed files uploaded as new assets (old ids in `ids_replaced.json`); 200 Sounds re-pointed in
the place (one ChangeHistory step), 0 left on an old id; `UI.SoundCredits` regenerated (+14 CC BY sources) and
pushed. No script holds a shot id.

## Decisions
- A gun's type comes from its recording's own label, not from CLAP's score (Weapon and Combat Decisions).
- Correct type before variety: every gun gets its own recording before any session's spare takes are handed out.

## Asset sources
Openverse (Freesound) recordings, CC0 / PDM / CC BY; CC BY ones listed in the game's SOUND CREDITS. Per gun in
`OV/gun_sources.json`.

## Statement check
| Line | Result |
|---|---|
| "recheck the sound of every gunshots that each weapon makes" | Met: all 54 guns traced to their source recording |
| "some shotgun sounded like rifle and some vice versa ... redo for those that sound weird and unsuitable" | Met by label: every shotgun now plays a shotgun recording, every rifle a rifle; 23 guns redone. Not heard by Claude |
| Picker "3 varied shots" | Partly: 3 different files per gun, but most recordings hold one shot. 4 guns have three real shots (Snub Revolver, AKM, AUG A-3, SPAS-13), 3 have two (APS, Mateba 2006M, MP5-SD); for the other 47 shots 2 and 3 are the first at -4 % / +4 % pitch, on top of the game's own per-shot pitch jitter |

## Verified
- Label rule: `test_gun_labels.py` 22 cases pass; applied to the old sources it flags exactly the guns above.
- No two gun files identical (md5); 130 changed, 33 unchanged (kept guns' first shots).
- CLAP re-score: the shotgun class's mean "shotgun" z rose from 3.81 to 4.68.
- All 107 gun Tools in the place hold exactly their own three new ids; all 184 distinct "Shoot" sounds fetch and have a
  length (moderation passed).
- `UI.SoundCredits` matches the repo byte for byte (Adler-32), 126 credits.

## Not verified
- By ear: Claude cannot listen. CLAP still rates most gunshots "rifle" over "shotgun", so the labels are the evidence.
- Sessions shared between guns (different files, same gun recorded): "Medium AR" (AKM, AUG A-3, AMB-17, Battle Rifle,
  DMR), "M16 Single Shot" (AR-18, Classic Rifle, HCAR), "SMG Firing" (MP9, MP5, MAC-10), "Gunshot_00x" (M45A1, Smart
  Pistol), "Shotgun_A" (Benelli M4, Spas 12): the labelled CC0 / CC BY pool ran short.
- Openverse answered some searches with HTTP 403 (rate limit); those queries returned nothing this run.

## Left open
In [[Open Items]]: listen to each gun (the shotguns first) and name any that still sound off; whether battle rifles
should sound heavier than the assault rifles they share a session with.

## Links
[[Audio]] · [[Weapons and Blaster]] · [[Batch Log]]

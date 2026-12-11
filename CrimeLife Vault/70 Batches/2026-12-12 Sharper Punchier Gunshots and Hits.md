---
type: batch
tags: [batch, audio, weapons]
updated: 2026-12-12
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-12 Sharper Punchier Gunshots and Hits|the prompt]]", "Art/Audio/openverse.py (master, GUN_MASTER, HIT_MASTER, gun_remaster)"]
---

# 2026-12-12 Sharper Punchier Gunshots and Hits

Place: the local file `Roblox Games/Crimelife city .rbxl`, saved by Claude, never published. Follows
[[70 Batches/2026-12-12 Gunshot Sounds Recheck|the gunshot recheck]] (same recordings: "Sound choices are good").

## Asked for
- Sharper gunshots ("it sounds muffled").
- A stronger feedback from the impact. Pickers: "Both" (each shot's punch and the hit feedback), "Clear but natural".

## What changed
`openverse.py`, a mastering stage used by every gun write and the hit slots:
- `master()`: the boxy low-mids down (-4 dB at 350 Hz), presence up (+5 dB at 3.5 kHz), air (+4 dB shelf over 5 kHz),
  a transient shaper (up to +6 dB on the attack), a short falling-sine thump under the onset, gentle tanh saturation.
- `GUN_MASTER` per class: the thump heaviest for shotguns (110 to 42 Hz, 90 ms, -14 dB under the shot's peak), then
  battle rifles, heavy pistols, LMG, rifles; lightest for light pistols and SMGs; silenced guns half the attack and
  -24 dB. Shots level at -10.5 dB RMS (was -12; silenced -14.5, was -16).
- `HIT_MASTER`: Hitmarker sharper (no thump), Headshot a small thump, BodyHit a solid thump (95 to 40 Hz, 70 ms).
- `openverse.py guns-remaster` re-renders every gun from `OV/gun_sources.json`'s takes (the same cuts and pitches).
- In-game volumes: `UI.Sounds` Hitmarker 0.45 to 0.6, Headshot 0.55 to 0.7; `NpcHitReact` thud 0.45 + 0.2 t to 0.6 + 0.2 t.

The first settings (thump -6 dB under the peak, 150 ms) were rejected by measurement: the 40-120 Hz share went from
0.036 to 0.261 and, levelled to the same loudness, the crack fell (shotguns, battle rifles and heavy pistols darker).

**Into the game:** 165 new uploads (162 shots, Hitmarker, Headshot, BodyHit; old ids in `ids_replaced.json`), 324
Sounds re-pointed (one ChangeHistory step, 0 left on an old id), `UI.SoundIds`, `UI.Sounds`, `NpcHitReact` pushed.

## Decisions
- Sharpness and punch are made offline in the files, not with SoundEffects on the Sounds (no runtime cost, phones too).
- Hits got louder as well as punchier (small volume raises), the guns 1.5 dB.

## Asset sources
The same Openverse recordings as the recheck; processing only.

## Statement check
| Line | Result |
|---|---|
| "add sharpness to the sound since it sounds muffled" | Met by measurement: energy over 3 kHz 0.077 to 0.200 (median), centroid 1,138 to 1,794 Hz, higher in all 162 files |
| "that impact sound to simulate a stronger feedback" (picker "Both") | Shots: 40-120 Hz punch 0.036 to 0.069 and 1.5 dB louder; hits: BodyHit thump 0.007 to 0.314 of its energy, Hitmarker brighter, both louder in game |

## Verified
- Measured over all 162 shots (before vs after, median): over-3 kHz share 0.077 to 0.200; centroid 1,138 to 1,794 Hz;
  40-120 Hz 0.036 to 0.069; level -12.0 to -10.55 dB RMS; peaks -1.2 dB at most; 0 clipped samples.
- CLAP: "muffled gunshot" 2.41 to 2.30, "sharp crisp gunshot" 3.54 to 3.59, "punchy powerful gunshot" 4.70 to 4.57.
- All 107 gun Tools re-pointed; 187 sounds (shots and hits) fetch with a length; the three scripts match the repo (Adler-32).

## Not verified
- By ear (Claude cannot listen). A before/after file was made for the developer (shotguns, rifles, pistols, the hits).
- CLAP's "punchy" fell slightly; it did not track the punch the spectrum shows, so it was not used to tune.

## Left open
In [[Open Items]]: listen in game; say if the guns want more or less snap or thump (one table, `GUN_MASTER`).

## Links
[[Audio]] · [[Weapons and Blaster]] · [[Batch Log]]

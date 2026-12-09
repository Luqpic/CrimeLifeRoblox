---
type: batch
tags: [batch, audio]
updated: 2026-12-10
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-10 Remove Voices Openverse SFX Car Sound Crew AI Overheads Highlights]] (prompt, picker 'Also CC BY (credits list)')", "Studio session 2026-12-10 (local file Crimelife city.rbxl)", "CrimeLifeRoblox/Art/Audio/openverse.py, foot_luau.py, OV/credits.json, OV/chosen.json"]
---

# 2026-12-10 Openverse Sound Revamp

## Asked for
> "Also I decided for sound, find from this https://github.com/WordPress/openverse.git. Apply to all SFX, you are in charge of revamping teh whole sound effects and design of teh game."

Picker: "Also CC BY (credits list)": CC0, public-domain and CC BY sounds; a credits list for the CC BY ones.

Openverse (openverse.org, the WordPress project) is a search engine over openly licensed media; its public API (`api.openverse.org/v1/audio/`) works without a key (100 requests a minute, 1,000 a day). The repo is the engine itself, so the API was used, not the code.

## What changed
- **`Art/Audio/openverse.py`:**
  - **Per slot:** it searches Openverse for CC0, PDM and CC BY sound effects and downloads the candidates. These are almost all Freesound previews (OV/cache, git-ignored).
  - **Cutting:** each recording is cut at its onsets into single events; loops become a seamless stretch.
  - **Choosing:** earshot's listening model ranks every cut against the slot's description. It takes the best (z of at least 2, different recordings first), trims, fades and levels it to the same loudness the old file had, and writes it over the slot's file. The upload and id pipeline therefore carried it into the game unchanged.
- **Guns:** a class pool each (pistol, heavy pistol, machine pistol, suppressed, SMG, rifle, battle rifle, LMG, shotgun). Each gun gets its own recording; when the pool runs short a recording is shared at another pitch. Three shots a gun. The best scores ran from +4.99 (light pistol) to +6.93 (SMG).
- **All the rest:** gun mechanics, melee swings and hits, the world (doors, vault, alarms, sirens, radio, engine, cars, props, explosions, glass, bodies, grunts, death cries, finisher cues), the menu sounds, the stingers and the six ambience beds.
- **Footsteps (new, `foot_luau.py`):** 8 steps for each of 15 surfaces (metal covers the four Metal lists) and landings by ground. They replace the Footsteps system's Default lists; the Bass layer and the jumps are kept.
- **Totals:** 158 slots chosen, 13 kept (no recording scored 2): Baton_Hit, RPG_Equip, Open (menu), Busted, Wasted, PuzzleSuccess, FinisherStamp, WantedUp, WantedClear, CrewRecruit, three jump sets. 287 takes, median z +4.14.
- **Uploads:** 319 sounds replaced as new assets (old ids in `ids_replaced.json`), 130 new footsteps.
- **Re-pointed:** 977 Sounds in the place (804 on weapon Tools), the literal ids in the sandboxed shop and inventory scripts, `UI.SoundIds`, the footstep modules. A sweep found no Sound on a replaced id and none that isn't ours.
- **Credits:**
  - **Where:** SOUND CREDITS on your own player card (where CHALLENGE CREW sits on others'), from `UI.SoundCredits`. It lists title, creator and licence for each of the 109 CC BY sources and says they were trimmed and levelled.
  - **No links in game:** Roblox doesn't allow off-platform links in an experience; every source's page is in `OV/credits.json`.
  - **Sources:** 293 in all, 184 CC0 and 109 CC BY.
- **Speech check:** every chosen file was transcribed by Whisper. The words it "heard" were noise (average confidence -5 to -8); only two ambience beds hold real distant voices, which fit a street and a tunnel.

## Decisions
- CC BY is credited on the player card without links (Roblox's off-platform link rules); the links stay in the repo. [[UI and HUD Decisions]]
- A slot with no recording scoring at least +2 keeps its earlier sound rather than take a poor match.

## Asset sources
Openverse → Freesound (292) and Wikimedia (1), CC0 and CC BY, trimmed and levelled. Every source: `Art/Audio/OV/credits.json`.

## Statement check
- "find from this ... openverse": every slot searched there; 158 of 171 slots now come from it.
- "Apply to all SFX": guns, melee, world, menus, stingers, ambience and footsteps. The 13 kept slots are listed; the voices were removed at the developer's word.

## Verified
- Every choice was scored against its description (above).
- In Play, all 338 unique sounds load (`PreloadAsync`, 0 failed): every house id, the replicated Sounds and every footstep list.
- Sweep: 0 stale or foreign Sound ids. Mirror against the saved place: 0 changed.

## Not verified
- **Not heard by a person:** levels and fit need the developer's ears (guns especially).
- Freesound previews are 128 kbps MP3s, a little dull next to the originals.
- The credits list includes sources picked on an earlier pass and later replaced (it over-credits; none are missing).

## Left open
- A listen pass. The 13 kept slots could be searched with other words.
- Jumps kept their old sounds (no shoe-scuff recordings scored).

## Links
[[Audio]] · [[2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]

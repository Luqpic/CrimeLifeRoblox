---
type: system
tags: [system, audio, ui]
updated: 2026-12-09
sources: ["[[2026-12-09 Sound Pass House UI Set]]", "[[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio]]", "CrimeLifeRoblox/Art/Audio/synth_ui.py", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.UI.Sounds.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.UI.SoundIds.luau"]
---

# Audio

**Skills:** `roblox-audio`, `roblox-ui` (load these for work here)

The game's sounds and where each comes from. Since 2026-12-09 evening ([[2026-12-09 Sound Pass House UI Set]]), the developer's pickers set the sources:
- **House set** ("Mix"): the GUI, reward, stinger and alert sounds are synthesized in code (`Art/Audio/synth_ui.py`), one style throughout.
- **Licensed library:** the realistic ones (guns, impacts, glass, cars, explosions, doors, alarms) come from Roblox's licensed library (Pro Sound Effects and the Creator Store).
- **Voices:** police and gangs are voiced through VoiceStudio.
- **Style:** "Real world, punchy UI".

## The house set
- **Made:** `uv run --no-project --with numpy --with scipy python Art/Audio/synth_ui.py [Name ...]` writes `Art/Audio/UI/<Name>.wav`.
  - The palette: a bright pluck on a C-major pentatonic, noise transients, a sub thump, a short room.
  - Levels: every sound at -14 dB RMS under a -1 dBFS peak.
- **Uploaded:** `python3 Art/Audio/upload_audio.py 4998611 UI [--only N] [--update N]` (Open Cloud, the group, key in `~/.roblox_key`).
  - Resumable: the ids are kept in `Art/Audio/ids.json`.
  - The account is ID verified: 2,000 audio uploads a month.
- **In game:**
  - `python3 Art/Audio/gen_luau.py` writes `ReplicatedStorage.UI.SoundIds` (generated, never by hand).
  - `UI.Sounds` plays them: `Sounds.play(name, volume?)`, `get`, `VOLUME[name]`, and as before `hover` / `click` / `denied` / `bind`.
- **Checked by measure, not by ear:** `scratchpad sfx_qa.py` gives length, peak, RMS, centroid and a spectrogram sheet.

| Sound | Where it plays |
|---|---|
| Hover, Click, Denied | Every dialog's buttons (`UiButtonEffects` through `UI.Sounds`), the weapon shop's hover scripts |
| Open, Close | `UI.Panels.opened` / `closed` (every full menu) |
| Tab | The Store's tabs (`StoreController.showTab`) |
| Notify, Alert | A notification card (`NotificationController.displayNow`; Alert for an error card) |
| Type | Dialogue letters (`DialogModule.sounds.tick`) |
| Buy, Upgrade, Equip | Weapon shop, garage (`VehicleClient`), the inventory's equip (`InventoryController.SETTINGS`) |
| CashPickup | A cash drop picked up (`CashService`, 3D) |
| LevelUp | `Leveling.Constants.LEVEL_UP_SOUND_ID` (LevelingHud) |
| BagStart, BagFull, CashOut | The heist's bag cues (`StarterCharacterScripts` sounds, `HeistShared.SoundTemplates`) |
| C4Tick, PuzzleSuccess, PuzzleFail | The heist sound templates, the casino computers' hack sounds, the crate stage |
| CrateTick, RevealCommon / Rare / Epic / Legendary | `Gacha.CrateStage`: the reel and the rarity stings |
| Hitmarker, Headshot | `Blaster.Scripts.GuiController` |
| FinisherStamp | `FinisherClient.stamp` |
| WantedUp, WantedClear | `WantedHud.render`: a star gained, all stars gone |
| Busted, Wasted | `DeathScreen`: BUSTED and every death title |
| Back, Confirm, Toggle, Reward, CashGain, XpTick, TimerTick, TimerUrgent, LockpickClick, KeypadBeep, KeypadOk, KeypadWrong, WireCut, HackChirp, CrewRecruit, CrewLevelUp, Pickup, Drop | Made and uploaded, ready in `UI.Sounds`; not wired yet (see Open Items) |

## Licensed sounds (kept, by system)
- **Weapons:** each Tool's `Sounds` folder (Shoot, Hit, Equip, MagIn/Out).
- **People:** NPC hits (`NpcHitReact`: thud, grunt), the death grunt (`DeathGrunt`).
- **Cars:** `VehicleFX` engine, skid, whoosh; `CarCrashClient`.
- **The law and the heists:** sirens (`PoliceCars`, `PoliceClient`); heist doors, alarms, registers and ATMs (pre-placed Sounds).
- **Crew and gangs:** crew abilities (`CrewAbilities`); the gang throwables (`Throwables`).
- **Footsteps:** `FootstepModule`. Its Water set's Carpet steps were another creator's private sounds (9 ids, "User is not authorized"); since 2026-12-09 they are Creator Store puddle steps and Pro Sound Effects splashes.
- **The melee lunge:** the cars' whoosh, quick (`EnemyMoves.lunge`, 2026-12-09).

## Watch out
- A Sound created on the server replicates to everyone; UI sounds play on the client (`UI.Sounds` in SoundService).
- A baked `SoundId` in a GUI or a pre-placed Sound does not follow `UI.SoundIds`: change both (the remap list is in the batch note).
- `ContentProvider:PreloadAsync` on a sound id string logs "Asset type does not match requested type" (16 Pro Sound Effects ids each Play); the sounds still play.

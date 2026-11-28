---
type: batch
tags: [batch, weapons, heists, casino, guards, sound]
updated: 2026-11-29
sources: ["90 Reference/Original Prompts/Tycoon/2026-11-29 Casino Polish and Ten More Guns.md", "FPSSystem/Blaster/BuildNewPistolsShotguns.luau", "CityScripts/ServerScriptService.CasinoServer.luau", "tools/rbxl_sources.py"]
---

# 2026-11-29 Casino Polish and Ten More Guns

Crimelife City, **local file** `Roblox Games/Crimelife city.rbxl` (same window and save rule as [[2026-11-28 New Guns and Casino Heist]]). Saved to the file, never published.

## Asked for
Verbatim: [[2026-11-29 Casino Polish and Ten More Guns]]. Polish the casino robbery (the developer has not played it yet) and add 10 more guns through the same pipeline. No questions: the developer was asleep, so every call below is Claude's ruling.

## What changed

### Part 1: ten more guns
- **10 guns** in `ServerStorage.Weapons` + `Blaster.ViewModels`, built by 10 new `SPECS` rows in `FPSSystem/Blaster/BuildNewPistolsShotguns.luau` (no icons, PNG shots only, as on 2026-11-28):

| Gun | Tab | Donor | Price / Rarity | Fire | Sounds from |
|---|---|---|---|---|---|
| Compact Pistol | Pistol | Glock 17 | 350 Common | Semi, 10 | Glock 17 |
| Competition Pistol | Pistol | Glock 17 | 800 Epic | Semi, 12 | SIG M17 |
| Heavy Pistol | Pistol | Glock 17 | 575 Rare | Semi, 9 | Deagle |
| Magnum Revolver | Pistol | Glock 17 | 875 Epic | Semi, 6 | Mateba 2006M |
| Snub Revolver | Pistol | Glock 17 | 525 Rare | Semi, 5 | S&W 29 |
| MP5 | AutoRifle | AK47 | 400 Common | Auto, 30 | MP9 |
| MP5-SD | AutoRifle | AK47 | 525 Rare | Auto, 30 | Sig MPX |
| Classic Rifle | AutoRifle | AK47 | 600 Rare | Auto, 30 | AKM |
| Tactical Carbine | AutoRifle | AK47 | 825 Epic | Auto, 30 | Scar L |
| Trench Shotgun | Shotgun | Mossberg 590 | 675 Rare | Semi, 5 | Mossberg 590 |

- **Sources** (Creator Store, free, no scripts kept), staged in `ServerStorage.WeaponSources.NewGuns`: RabiMaster9 110602808776017 (Compact, Competition, Heavy), drypineapple6 "FPS Low Poly Gun Pack" 70800512632649 (both revolvers, Classic Rifle, Tactical Carbine), GunsInBlender MP5 4964689566, ViruXex MP5-SD 1701971236, SUPERMEOWguys shotgun 102599014388952.
- `WeaponViewmodelMotion.profiles`: 10 rows (revolvers on the "revolver" profile, the Classic Rifle on "rock", the Trench Shotgun on "pump").
- **The drypineapple6 models come in every orientation.** The Magnum was staged 180 degrees about X, the Snub -90 about Z, and the side shots showed the **Classic Rifle and Tactical Carbine upside down** (magazine and grip up) after their first build: both sources turned 180 degrees about the barrel axis and the two guns rebuilt (same scale, k 1.150 and 1.067; mesh now -0.94 to +0.72 / -1.51 to +0.72 around a bore at +0.40 in Body space).
- **Side-profile PNGs**: `Documents/Roblox/Loadout Shots 2026-11-29/` (10 transparent, 2048 wide, muzzle right; `previews/` on green plus `contact_sheet.jpg`), the 2026-11-28 difference matte. Gun-pixel drift 0 to 1 / 255.

### Part 2: casino polish
- **Floating guards fixed.** Guard posts 5 to 10 (floor and door) had been snapped onto an invisible, non-solid slab (`CasinoMain.Model.Part`, 157 x 1 x 68, top y 9.0) and stood 5.6 studs above the carpet (y 3.25 to 3.38). Markers and rigs moved down onto the first solid, visible floor.
- **The objective reads in the world.** 1.5 s after the alarm starts, everyone inside is told "Hack the three security computers on the obby tops, then open the vault door." The computers' billboards (AlwaysOnTop, 90 studs) read **HACK** while a robbery runs (they read LOCKED all robbery long before); then START UPLOAD, UPLOAD 0:30, HACKED as before. The button post's little display (`OpenBTN`'s "OPEN" label) counts **0/3** (red), 1/3 and 2/3 (amber), **PRESS** (green), **OPEN** (green).
- **The alarm reaches the whole casino.** `LocationServer` hosts the alarm sound in one interior zone, the last one the tag returns, so one wing and the underground barely heard it. The casino passes all three zones as `soundHosts` through `alarmExtras`.
- **Alarm lights.** 7 red beacon balls high on the wing walls (`CasinoMain.CasinoAlarmLights`, y 40): plain at rest, Neon plus a red light flashing with the alarm (`AlarmEffects` `lights`, 0.4 s). The underground's 8 surface lights fade red for the session (`templights`).
- **Sounds** (pre-placed, existing place assets, all checked loaded in Play): the door buzzer and vault-door sound from the Bank vault (`CasinoVaultDoor.LiftBack.DoorBuzzer` / `DoorOpen`), an elevator ding at each end of the lift (`LiftDing`, played at the arrival end after the move), the lockpick success chime on each computer when its upload completes (`HackedSound`).
- **Shared module opt-in**: `BroadcastDesk` `texts.waiting` (a locked desk during a running robbery shows it; idle and sealed keep `texts.off`). Two new `BroadcastDeskSpec` cases.
- **Looked at and kept**: the door, the slot floor, the obby, a computer on the tower top, the underground corridor, the laser straight, the platform and the vault (screen captures). The obby is jumpable by geometry: every pad rises 4 studs against a 7.2 jump height, edge gaps 0 to 1.5 studs at WalkSpeed 25.

### Tooling
- **`tools/rbxl_sources.py`** (repo root): writes script Sources straight out of a saved binary place (LZ4 or zstd chunks, names and parents), so mirrors never have to pass through the chat. Used for the mirrors below.
- **Mirrors refreshed from the saved place**: `CityScripts/` BroadcastDesk, BroadcastDeskSpec, WeaponViewmodelMotion, and the new `CityScripts/ServerScriptService.CasinoServer.luau`; `FPSSystem/ViewmodelAnimations/WeaponViewmodelMotion.luau` is now an exact copy of Studio (it lagged since 2026-09-24).

## Decisions
- Polish rulings (no questions): the five items above, all reusing existing systems and assets. No new mechanics, no number changes: the developer has not played it yet, so tuning waits for that. Added to [[Robbery Decisions]].
- The ten guns' names, tabs, stats and rarities: [[Weapon and Combat Decisions]].

## Verified
- **Play, through `Admin.Hooks.casino` from a Script**: idle display 0/3 and LOCKED; robbery Active with the player a participant; computers HACK; alarm sound playing in all three zones; beacon Material seen Neon and SmoothPlastic within 1 s; an underground surface light red (1, 0, 0); three uploads completed: display 1/3 (255, 190, 40), 2/3, PRESS (60, 255, 120), each chime playing (0.48 s, loaded); the button: door open, display OPEN, buzzer (1.16 s) and door sound (2.68 s) playing; Ride Down to y -316 with the ding (3.05 s), Ride Up to y 6.4 with the ding.
- The floor and door guards at runtime: roots 3.07 to 3.30 above their markers (feet on the carpet).
- The Classic Rifle equipped in Play: mesh below the bore in Body space, Body up = world up (0.07, 0.98, -0.18).
- Heist suite **783 / 0** (Play), city suite **407 / 407** (Play). In Edit the heist suite shows 4 failures that need runtime cashiers or a real death; they pass in Play.
- 0 new errors in the console. All 10 guns, their viewmodels and sources present; the shot rig and staging leftovers removed; Lighting, FOV and the Studio HUD restored.

## Not verified
- Nobody played the polish by hand: how the toast, the HACK billboards, the beacons and the sounds feel; the obby jumps by a person; the reel GUI on a phone.
- The upside-down check for the 10 guns rests on the side shots and the Body-space numbers for the two rebuilt rifles; only the Trench Shotgun and Snub Revolver were looked at in first person (2026-11-29 morning).
- Two players: the toast and the button display for a second robber.

## Left open
- In [[Open Items]]: the casino by hand; client sounds under `SoundService.Main.Character` not authorized on the local file.

## Links
[[Robbery Heists and Getaway]] · [[Weapons and Blaster]] · [[Add a Gun]] · [[Physics and Character Traps]] · [[Studio MCP Gotchas]] · [[2026-11-28 New Guns and Casino Heist]]

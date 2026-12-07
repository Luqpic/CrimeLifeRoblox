---
type: batch
tags: [batch, crew, characters, tycoon]
updated: 2026-12-07
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-07 Crew Icons|2026-12-07 Crew Icons (prompt)]]", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Config.luau"]
---

# 2026-12-07 Crew Icons

Place: the local file `Roblox Games/Crimelife city.rbxl` (the up-to-date copy). NOT saved / NOT published.

## Asked for
Ten iconic film and TV criminals as an attraction, dressed from the marketplace. Picks: crew recruits, homage names, the mixed roster (no game characters), Epic and Legendary reusing built abilities. Verbatim and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-07 Crew Icons|2026-12-07 Crew Icons (prompt)]].

## What changed
**Ten new characters in `Crew.Config`** (35 now: 8 Common, 8 Rare, 11 Epic, 8 Legendary). Each has a homage name, a look, traits, and one of the 16 built abilities:

| Name (inspired by) | Key | Tier | Role | Reuses | Traits | Look (Avatar Shop ids) |
|---|---|---|---|---|---|---|
| Jester (Joker) | `Jester` | Legendary | Agent of chaos | Echo's decoy | HP 0.8, damage 1.35 | shirt 121482281509706, pants 11394132756, hair 6995506044, face 15230039096 |
| The Chemist (Heisenberg) | `Chemist` | Legendary | Chemist | Blaze's smoke | HP 0.85, accuracy 1.4 | shirt 107010493778401, pants 9564266051, hat 16125335835, face 72464627038195; bald |
| The Don (Don Corleone) | `TheDon` | Legendary | Family boss | The Boss (lift, rally) | HP 1.2, speed 0.85 | shirt 4057671967, pants 16839368361, hair 128977425250405, face 130614891529816; height 1.03 |
| Baba Yaga (John Wick) | `BabaYaga` | Legendary | Hitman | Viper's dash strike | HP 0.85, damage 1.4, accuracy 1.4 | shirt 4850822395, pants 4128128295, hair 91885259763321, face 4995497755 |
| Big Tony (Tony Montana) | `BigTony` | Legendary | Heavy gunner | Dozer (draws police fire) | HP 1.7, damage 1.3, speed 0.85, taunt | shirt 86077032689305, pants 4788264977, hair 93415801256469 |
| Mayhem (Harley Quinn) | `Mayhem` | Epic | Brawler | Knuckles' third-hit stun | HP 0.9, damage 1.15, speed 1.15; melee only | shirt 6303229244, pants 6303247203, hair 72314113490658 |
| Razor Tom (Thomas Shelby) | `RazorTom` | Epic | Bookmaker | Goldie (ATM, banked bonus) | damage 0.8 | shirt 13977457465, pants 13977371312, hair 6505853283, hat 118338186275464 |
| Red Mask (Money Heist) | `RedMask` | Epic | Heist robber | Whisper (hidden from cameras) | HP 0.8 | shirt 5162159542, pants 5167301634, hat 111596370016845; bald |
| Nitro (Dom Toretto) | `Nitro` | Epic | Getaway driver | Rocket's shake-off | HP 1.4, speed 0.9 | shirt 85182195583343, pants 10567403270, neck 129055253489985; bald; width 1.2 |
| Jackdaw (Jack Sparrow) | `Jackdaw` | Epic | Pirate captain | Ghost (invisible briefly) | damage 0.8, speed 1.15 | shirt 5992730458, pants 4901317948, hair 118017309853334, face 121575537832873 |

- **Abilities by alias.** `Config.ABILITY_OF` maps an icon to the built ability it runs, and `Config.ability(key)` returns it (a key not listed is its own ability). Every ability check goes through it:
  - `CrewService`: Patch's revive, and the Patch, The Boss and Lookout Lou branches of `abilities`.
  - `CrewAbilities.step`.
  - `RosterService.outInCity`: now returns the member and its key, so Goldie's news names the right member ("Razor Tom doubled that ATM").
  - `Config.memberStats`: the boss damage lift.
  - `ABILITY_LIVE` lists the ten, so no line reads "· SOON".
- **Bald looks:** `Look.h` is optional; `CrewService.dress` clears the hair when it is nil.
- **Mayhem is melee only** (`GEAR_RULE`): her default is the Crowbar, not a free Baseball Bat, because the bat is sold.
- **Long names fit the crew menu.** `fitText` in `CrewController` steps a title's TextSize down from its own size until `TextFits`. It runs on the five slot cards (after every paint, so "SLOT n" returns to full size) and on the picker tiles. This also fixed "Lookout Lou", which was clipped to "LOOKOUT" before (now size 12).
- **"Captain Jackdaw" became "Jackdaw"** (role "Pirate captain"). At 15 letters the card needed size 9 to fit.
- **`Crew_Test`:** the roster case checks 35, 11 Epic and 8 Legendary, and that every alias names a built, live, non-alias ability. `ability("TheDon")` is "TheBoss" and `ability("Patch")` is "Patch". The look count is 35, and `h` is no longer required.
- **Unchanged:** the crate odds, the prices, the 16 abilities' code, the clips.

## Decisions
Claude's calls to confirm, also listed in [[CrimeLife Tycoon Decisions]]:
- Homage names only. No actor-likeness faces: the faces are generic Avatar Shop faces.
- Five Legendary (Jester, The Chemist, The Don, Baba Yaga, Big Tony) and five Epic. With the odds unchanged, each Legendary is now 3/8 as likely as before, and each Epic 6/11.
- An icon and the original whose ability it reuses can be out together; both act. The boss damage lift does not stack: it is one lift while any The Boss-type member is out, and it never lifts that member itself.
- "Captain Jackdaw" shortened to "Jackdaw" so the slot card stays readable.

## Asset sources
- **World:** the Offender rig (`ServerStorage.EnemyTemplates.Offender`) and the line-up room, unchanged.
- **Avatar Shop (catalog):** every shirt, pant, hair, hat, face and neck item in the table. They were found with the catalog search API, picked from thumbnail contact sheets, and checked on the rig. Two picks were wrong and replaced: Nitro's first "tank top" was a lace crop top, and his first jeans were also wrong.
- **Creator Store, Blender:** none.

## Statement check
- "iconic criminals from the movies and tv shows or games": ten film and TV icons. Game characters were left out by the picker.
- "Add like 10 of them": 10.
- "Characters has to be iconic": each look was built to read as its icon, and all ten were seen on the rig. The developer judges the result.
- "Use the marketplace to find the appropiate accessories and clothing": every item is from the Avatar Shop.
- [[Common Sense Completeness]]: hire, slot, follow, plate, menu card, line-up and live abilities all work; long names fit.
- [[Phones First and Keep Optimised]]: the name fit works against the card's real size at any scale. NOT seen in a phone emulator.

## Verified
- All ten looks build with no "[Crew] the look of" warning. In Play, `ServerStorage.CrewLooks` and `ReplicatedStorage.CrewLooks` hold 35 each. Each icon was seen on the rig.
- **Play walk**, through `RosterService.manage` from a temporary Script:
  - Hired Razor Tom, Jester, The Don, Jackdaw, The Chemist, Big Tony and Baba Yaga.
  - Jester followed at 6.4 studs with 72 HP (90 × 0.8) and the plate "JESTER · SOLAR'S CREW".
  - With Razor Tom out, a $100 ATM payout gave $100 more, and the news read "Razor Tom doubled that ATM: $100 more."
- **Crew menu.** The cards for Jester, The Chemist and Jackdaw read tier, role, plus, minus and ability, with no SOON. The line-up showed each look.
- **Name fit (TextSize):** THE CHEMIST 13, LOOKOUT LOU 12, JACKDAW 15, BIG TONY 15, SLOT n 15.
- **Suites.** City 455 / 455 (fresh Play, temporary Script) and heist `RunAll` 788 / 0. The alias case fails when an alias points at an alias (17 / 18) and passes when restored.
- The six mirrors match Studio line for line (line-hash check).

## Not verified
- Phone and pad: Claude cannot switch the device emulator.
- Each icon's ability in a live fight. Only the Goldie alias was driven, by an ATM payout. The others share the same dispatch through `Config.ability`, which the test covers.
- A recruit crate roll landing an icon. The hire path was used, and the odds code is unchanged.
- Two players. Saves: Play uses the Mock store.

## Left open
- Portraits: the card shows letters (JS, TC, ...). Ten Google Flow prompts are in the report.
- The developer's view of the looks, and the calls above.

## Links
[[Crew]] · [[Crew Roster Plan]] · [[CrimeLife Tycoon Decisions]] · [[Luau and Scripting Traps]] · [[UI Layout Traps]] · [[Unit Test Runner]]

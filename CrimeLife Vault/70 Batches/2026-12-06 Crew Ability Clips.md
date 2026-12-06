---
type: batch
tags: [batch, crew, npc, ai, animation]
updated: 2026-12-06
sources: ["CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.CrewAbilities.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.CrewService.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.RosterService.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Combat.Clips.luau", "Blender/_skill/CrimeLife/Civilians/crew_clips.py", "[[2026-12-06 Crew Ability Clips]]"]
---

# 2026-12-06 Crew Ability Clips

## Asked for
The 13 crew abilities B6 left marked SOON, on a tight usage budget ("Do the 13 clips, just budget my usage for this round only", [[90 Reference/Original Prompts/Tycoon/2026-12-06 Crew Ability Clips|2026-12-06 Crew Ability Clips]]). Picker answers:
- **Clip route:** "Skill for all that move" (Route C, the Blender animation skill).
- **Robbery ones:** "With you at a robbery" (Glitch, Professor, Goldie and Whisper act while their owner robs, or near the place).

## What changed
**Clips** (`Blender/_skill/CrimeLife/Civilians/crew_clips.py`, `Crew_work.blend`, on the city's unarmed R15 rig; the right hand keeps the Tool, so moves use the left hand or both). Uploaded to group 4998611, ids in `Combat.Clips` (`Clips.ids` / `Clips.uses`):

| Clip | Who | Frames | Body | Id |
|---|---|---|---|---|
| CrewShove | Brick | 24 | upper | 78638477937117 |
| CrewUppercut | Knuckles | 22 | upper | 84649742417799 |
| CrewWhistle | Echo | 30 | upper | 104425646871965 |
| CrewThrow | Blaze | 26 | upper | 79885944182341 |
| CrewDash | Viper | 22 | upper | 95193932749725 |
| CrewSlam | Titan | 30 | full | 105913049146035 |
| CrewBrace | Tank Tina | 49, loop | full | 101822189808139 |

**Abilities** (`Crew.CrewAbilities`, new; `CrewService`'s loop calls `step` each tick per owner, pcalled apart from the B6 abilities; numbers in `CrewAbilities.TUNING`). A stun is EnemyAI's own `StunnedUntil` on the root (no firing, no moving) plus the Dazed clip:
- **Brick:** its target within 7 studs, every 12 s: CrewShove; at 0.37 s pushed 8 studs (stops short of walls) and stunned 1.5 s.
- **Knuckles:** counts its swings (a per-instance wrap of `_tryFire`); every third, close up: CrewUppercut, a hit and a 2.5 s stun.
- **Echo:** owner wanted, police on the owner within 60 studs, every 25 s: CrewWhistle; they drop the owner and walk to a spot 25 studs off his side for 4 s. News.
- **Blaze:** in a fight within 40 studs, every 30 s: CrewThrow; at 0.4 s a smoke cloud at the target (radius 14, 8 s) stuns hostiles inside each second (not crew, not heist guards).
- **Viper:** a target 8 to 25 studs away in a clear line, every 15 s: CrewDash; slides to 3 studs short in 0.25 s and hits for 2.5 × her weapon damage.
- **Tank Tina:** owner wanted, police within 50 studs of the owner, every 30 s: steps between them, CrewBrace looped with a riot shield on her chest for 6 s, drawing police fire (`Taunt`). News.
- **Rocket:** riding in the owner's car with 2+ stars and a police car chasing within 250 studs, every 25 s: sets the owner's `ShakeOff`; `Traffic.PoliceCars` makes the first car chasing that player leave (`ShakeOffDone`, within 3 s). News only once a car took it.
- **Ghost:** below half health, every 30 s: see-through (0.85) and plate hidden for 5 s, `CrewHidden` (EnemyAI `_hostileTo` refuses her; targets on her drop).
- **Titan:** a hostile within 10 studs, every 20 s: CrewSlam; at 0.43 s a dust burst, 25 damage, pushed 6 studs and stunned 1.2 s within 10.
- **Glitch:** owner robbing (a `HeistEvents` "started" or "bag" in the last 120 s, cleared on "banked"), every 60 s: the nearest `CasinoCamera` or `NewsStationCamera` within 70 studs goes blind 30 s (`BlindUntil`). News.
- **Professor:** robbing the NewsStation, or within 50 studs of `BankVault`: news with the safe code, once per place per 5 min. `HeistEvents.codes` (new) is set by HeistServer (`safeCode:GetCode()`) and NewsStationServer (`masterComputer:GetCode()`); no code before a robbery starts.
- **Whisper:** the owner crouched (`Stealth` set) within 15 studs of her: owner attribute `CameraHidden`; `CasinoCamera:Update` skips that player.
- **Goldie** (`RosterService`): `StreetATMs` fires `HeistEvents` "atm"; while she is out, that ATM pays double, then not again for 5 min (`GOLDIE_ATM_EVERY`). News.

`Config.ABILITY_LIVE` now lists all 16 characters with an ability line, so no sheet reads SOON.

## Decisions
Claude's calls, to confirm ([[CrimeLife Tycoon Decisions]]):
- **Knockback by pivot steps, not velocity** (a standing humanoid cancelled 45 studs/s to 4 in the test).
- **"Goldie's first ATM each time"** became once every 5 min while she is out.
- **The Bank has no camera tags and fires no `HeistEvents`:** Glitch works at the Casino and NewsStation; Professor finds the Bank by distance to the vault.
- **Rocket's news waits for a car** to take the shake-off, so it never claims one that did not happen.
- **Tuning numbers are first guesses** (ranges, cooldowns, stun times) in one table.

## Asset sources
7 clips made in Blender on the city rig (Route C), uploaded by `upload_anims.py` to group 4998611. Smoke, dust and the shield are made in code (ParticleEmitter, a Part).

## Statement check
- **"Common sense, the whole feature" (2026-12-01):** every ability acts on its own (no new button), says what it did in the news where it happens off screen, and the sheet drops SOON. Missing: portraits; "rob with me".
- **Phones and tablets:** no new GUI.
- **No dash in player text:** the news lines use ":" and "!".
- **Budget:** one Play round for all abilities plus a retest; GIFs at every second frame.
- **Camera home:** set before saving and again after.

## Verified
**In Play** (a temporary server Script calling `CrewAbilities.step` with a real Criminal NPC as the member and a Police NPC as its foe, 16 Criminal and 6 Police active):
- All 7 clips load (lengths 0.69 to 1.6 s).
- Titan: 25 damage, stunned. Brick (after the fix): pushed 4.6 studs (a wall cut the 8), stunned. Blaze: a cloud by the target, stunned. Viper: from 15 studs to 2, 22.5 damage (9 × 2.5).
- Ghost: hidden, the police NPC no longer hostile to her, back after 5 s. Whisper: `CameraHidden` on while crouched, off when standing.
- Glitch: a casino camera blind for 29 s, news. Echo: the police officer dropped the owner and was move-locked, news. Tank Tina: the shield on, `Taunt` 60, news.
- `HeistEvents.codes.Bank` and `.NewsStation` answer (nil, no robbery running).

**Tests:** city suite 470 / 470 (`Crew_Test` 16, one new: Knuckles' third swing, `CrewHidden`, every ability line live). Heist `RunAll` 788 / 0 from the Server command bar (786 / 2 from a temporary Script: two specs read script source, which needs plugin rights).
**Console:** no `[Crew]` warnings; only the known unauthorized sounds and the heist specs' failure-path lines.
**Pushes:** 13 sources (12 by hunks, CrewAbilities new), equal in Studio and in the saved file (length and Adler-32; `rbxl_sources.py` 13 / 13).
**GIFs:** `Blender/_skill/CrimeLife/Civilians/gif/Crew*.gif` (front, side, 3/4; every second frame at 15 fps).

## Not verified
- With real hired members in a real fight (the members were stand-ins); Knuckles' swing count in a fight; Rocket with a police car chase; Goldie on a street ATM; Professor with a code showing (a robbery running).
- No mutation run this round (budget).
- A phone, two players.

## Left open
- **Portraits** (25 Google Flow prompts in the B6 report).
- **"Rob with me"** and the robbery strengths.
- **B7:** crew vs crew.

## Links
[[Crew]] · [[Crew Roster Plan]] · [[2026-12-06 Crew B6 Characters Looks Traits Abilities]] · [[Animation Skill and Blender MCP]] · [[Physics and Character Traps]]

---
type: batch
tags: [batch, crew, npc, ai]
updated: 2026-12-06
sources: ["CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Config.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.CrewService.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.RosterService.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Enemy.Scripts.EnemyAI.luau", "CrimeLifeRoblox/CityScripts/StarterGui.CrewGui.CrewController.luau", "[[2026-12-06 Night Crew Until B6]]"]
---

# 2026-12-06 Crew B6 Characters Looks Traits Abilities

## Asked for
Phase B6 of [[Crew Roster Plan]], the 25 characters, in the same night run as B5 ("Do until B6, I am gonna sleep now", [[2026-12-06 Night Crew Until B6]]). Picker answers that night:
- **Scope:** "B5 and B6". B6 as far as possible: 25 looks, trait stats, abilities; the Google Flow portrait prompts go in the report.
- **Clips:** "No new clips tonight". Only abilities that need no new clip; the rest are listed for later.

## What changed
**Data** (`Crew.Config`, pure):
- **`LOOKS`:** per character a classic shirt, pants, a hair, at most two accessories (hat, face, neck, back), a skin tone (CivilianService's 10 tones) and an optional body scale (`width`, `height`: Brick, Dozer, Knuckles, Vinnie, Tank Tina and Titan bigger; Twitch, Whisper, Viper and Ghost slimmer; The Boss taller). Every item is one the civilians' screened catalog outfits already use ([[Civilians]], `AvatarPool.outfits`); no crew look repeats a civilian's shirt and pants pair, and each shirt is used once.
- **`TRAITS`:** the strengths and trade-offs that are numbers, as multipliers on top of level and stars: `hp`, `damage`, `speed`, `accuracy`, plus `noFight` (Penny, Professor: "Can't fight") and `taunt` (Dozer, Echo: draw police fire). Examples: Brick hp 1.5 speed 0.85; Twitch hp 0.7 speed 1.3; Titan hp 2.5 damage 1.5 speed 0.7; Ace accuracy 1.6.
- **`memberStats(key, level, stars, bossOut)`:** `statMult` × the trait; while The Boss is out in the city, the others' damage × `BOSS_DAMAGE` (1.15).
- **Ability constants** (Patch, The Boss, Lou, Goldie, taunt range) and `ABILITY_LIVE` (Patch, The Boss, Dozer: their ability line is built).

**World** (`Crew.CrewService`):
- **Looks:** at start, `buildLooks` clones the Offender rig once per character into `ServerStorage.CrewLooks` (`Crew_<key>`) and dresses it (`GetAppliedDescription`, accessories cleared, the look's items, skin, scale, `ApplyDescription`; pcall, a warning if one fails). A member spawns from its look (the Offender while one is still loading). The body parts stay, so the hand grip and the rig are unchanged.
- **Traits:** speed scales walk and chase, accuracy divides the aim errors, `taunt` sets the model's `Taunt` attribute (60 studs), `noFight` makes it peaceful like Stay out. Health and damage come from `memberStats`.
- **Abilities with no clip** (`abilities`, from the main loop, pcalled):
  - **Patch:** heals the crew within 30 studs 2 % of max health every 2 s; a member downed while Patch is up is back in 15 s instead of 60, once per life of Patch, with news.
  - **The Boss:** while he fights, every 40 s: the crew within 40 studs heals 30 % and runs × 1.25 for 6 s (a gold burst), news "The Boss rallies the crew!". His presence lifts the others' damage 15 %.
  - **Lookout Lou:** while the owner is wanted, warns once when police (not guards) come within 120 studs, then waits 20 s: "Lookout Lou: police close by!".
- **Drawing fire** (`EnemyAI:_findTaunter`): police take a crew member with `Taunt` in range and sight first, before the player, also mid-fight; only while its owner is wanted (`crewWanted`).

**Roster** (`Crew.RosterService`):
- **Goldie:** a banked robbery pays 20 % more while she is out in the city, with news.
- **News fix:** lines from one frame go out together (one per line), flushed from a Heartbeat in `start()`. Before, two news lines in one frame lost the first (see Engine trap below).

**Screen** (`CrewController`): the sheet's ability line reads "· SOON" when it is not built yet; news shows one CREW card per line.

## Decisions
Claude's calls, to confirm ([[CrimeLife Tycoon Decisions]]):
- **Looks recombine the civilians' catalog items** (already screened as kid-safe and loading), with body scale for big and slim roles. Portraits stay letters until the developer makes them in Google Flow.
- **Traits are numbers.** Sparky's slow reload and Viper's from-behind bonus are folded into damage; Tank Tina's shield into health.
- **"Can't fight" is forced peaceful;** "Pulls police aggro" is the taunt.
- **Live now:** Patch heal and revive, The Boss lift and rally, Dozer and Echo drawing fire, Lou's warnings, Goldie's 20 %.
- **SOON (need clips or robbery work):** Brick shove, Glitch blinds a camera, Knuckles third-hit stun, Echo decoy noise, Blaze smoke grenade, Viper dash strike, Professor vault code, Tank Tina cover, Rocket shake-off, Ghost invisible, Goldie doubles an ATM, Titan ground slam, Whisper hidden from cameras.
- **Strengths that need "rob with me"** wait for that order: Penny's registers, Slick's safes, Glitch's hacking, Professor's puzzles, Ghost's vault, Blaze's doors, Mumbles and Rocket driving.

## Asset sources
No new assets: every look item comes from `AvatarPool.outfits` (ids checked with `MarketplaceService:GetProductInfo`). The gold burst is a `ParticleEmitter` made in code.

## Statement check
- **"Common sense, the whole feature" (2026-12-01).** A look per character; a refusal-free path (nothing new to press); an unbuilt ability is marked SOON instead of looking broken; news for every ability that does something off screen (revive, rally, warning, cash). Missing: the clip abilities, the portraits.
- **"Phones and tablets count":** only the ability line changed (same label, same Fit scale). News cards stack as before.
- **No dash in player text:** the new lines use ":" and "!".
- **Camera home:** set before saving and again after.

## Verified
**In Play, by read-back and screenshots:**
- **Looks:** `ServerStorage.CrewLooks` held all 25 models; no `[Crew]` warning. Echo, The Boss and Patch spawned in their own outfits, pistols in hand (screenshot), The Boss 1.05 tall.
- **Stats:** Patch 90 HP and damage 6.44 (8 × 0.7 × 1.15 with The Boss out); The Boss 108 HP (90 × 1.2) and 8 (no lift for himself); Echo 6.44 and `Taunt` 60.
- **Patch heal:** Echo at 40 HP rose 40, 41.8, 43.6, 45.4 (2 % of 90 every 2 s).
- **Patch revive:** Echo killed with Patch up: back in 15.0 s, news "Patch is patching up Echo: back in 0:15."; killed again in the same life of Patch: 60.0 s.
- **The Boss rally:** with 2 Offenders spawned: news "The Boss rallies the crew!", Patch's chase speed 19 to 23.8 (× 1.25), back to 19 after 6 s; Patch's heal kept ticking in the fight.
- **Goldie:** a $1,000 banked robbery (temporary Script firing `HeistEvents`) gave +$200 and news "Goldie got you $200 more from the job."
- **Drawing fire and Lou:** 2 stars and 2 police: Echo fell 73 to 5 HP while the player stayed at 156; news "Lookout Lou: police close by!".
- **SOON:** Echo's sheet read "ABILITY: Decoy noise · SOON" (screenshot).
- **News fix:** before, "first line" and "second line" in one frame reached the client as only "second line"; after, both arrived as two cards, a later line too, and one from a script destroyed right after calling.

**Tests:**
- City suite 469 / 469 (`Crew_Test` 15, `FactionFights_Test` 5; one new case each).
- Heist `RunAll`: 788 / 0.
- Mutations: a repeated shirt, a trait of 5, no Boss lift (after the case was changed to compare with the number 1.15), `ABILITY_LIVE` on Rookie, and `_findTaunter` returning nil each fail their case; clean 15 / 15 and 5 / 5.
- Console: no crew, kit or HUD errors (only the existing unauthorized sounds and the heist specs' own failure-path lines).

**Pushes:** 7 sources by hunks, equal on both sides (length and Adler-32); the saved file matches all 7 mirrors.

## Not verified
- A phone-sized viewport and gamepad.
- The Boss rally when his target is a police officer (only Offenders tried); Dozer's taunt (Echo's only).
- All 25 looks on screen (3 seen; 25 built without a warning).
- Two players.

## Left open
- **The clip abilities** (13, list above): each starts with the animation route picker ([[Admin, Animation and Camera Decisions]], "Animation route per clip").
- **Portraits:** 25 Google Flow prompts are in the report; the card shows letters until they are uploaded.
- **"Rob with me"** and the robbery strengths.
- **B7:** crew vs crew.

## Links
[[Crew]] · [[Crew Roster Plan]] · [[2026-12-06 Crew B5 Training and Upgrades]] · [[Civilians]] · [[Streaming and Replication Traps]] · [[Luau and Scripting Traps]]

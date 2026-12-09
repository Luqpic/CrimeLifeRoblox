---
type: batch
tags: [batch, crew, ai, ui, audio]
updated: 2026-12-10
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-10 Remove Voices Openverse SFX Car Sound Crew AI Overheads Highlights]] (prompt, critique, picker answers)", "Studio session 2026-12-10 (local file Crimelife city.rbxl)"]
---

# 2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines

## Asked for
> "Remove the voice line, they are hideous ... Also teh car had no sound ... The crew member AI is kinda stupid, I was robbing the bank and one of them totally disappeared despite me telling them to follow me. Also during teh obby, they just fell straight down the pit and were no help, they need to be professional in Obbies and puzzles. Also when I fought the police at the underground right after the lasers, the crew didn't even help me. Sometimes the health bar and overhead gUI isn't vertically centered on top of the crew members and enemies, fix this. The manager at slowfoods had a humanoid viewer, hide teh label. Also if a crew can't fight, don't give them weapons. ... I just don't feel teh crew being useful ... Overcome this. Please improve the AI system of teh crew, suggest ways ... after you study and criticise the crew system you built. Also ... add highlights to ... every Humanoid in teh game."

The critique and the picker answers are in the prompt note. Picks: "Bodyguard reflex", "Heist roles", "Tougher in fights", "Revive you", kinds on the crew (typed), "Quick commands", "Crew status strip", "Abilities on their own", outlines "Outline by side, nearest 31".

## What changed
**Fixes**
- **Voices removed:** `PoliceClient.speak`, the recruit hello in `CrateStage`, `UI.VoiceLines`, `Art/Audio/Voices` and `voices.py` gone; the speech bubbles stay (the crew's own lines, unvoiced).
- **Plates straight over the head:** the plate template `GuiTemplates.EnemyGUI` and the bubbles, FINISH THEM pill, dazed stars, player nameplates and downed civilians' bars use `StudsOffsetWorldSpace`; a `StudsOffset` lifts toward the camera's up, so from a high or low camera the plate sat off the head.
- **NPC labels hidden:** `CharacterOutlines` sets `DisplayDistanceType` None on every non-player Humanoid it sees (the SlowFoods manager's name and health).
- **Can't fight, no gun:** Penny and the Professor (`noFight`) hold their weapon holstered for good (`EnemyAI:setHolstered`).
- **The car's engine:** it played, at 0.22 volume on a quiet synthesized loop; now 0.6 plus up to 0.35 with speed (`VehicleFX`); the Openverse batch replaces the loop.
- **Guards:** a crew fights its owner's heist guards (`EnemyAI._hostileTo` / `crewInHeist`, `canDamageHumanoid`); player attribute `InHeist` from `Heist.BankInstance` (added, removed, sealed). Guard deaths count as before (any death in the session).
- **The member that "disappeared":** a member that can't rob held the bank's entrance (`CrewRobbery.post`) however far its owner went; now only within `GUARD_LEASH` (60 studs) and the owner's floor, else it follows.
- **Pits and obbies:** `CrewService.rescue`: a member in free fall 0.6 s, down in a pit 14 studs below its owner, or not closer to its spot in 3 s is put beside the owner in smoke (only while it walks to its spot, never mid-fight or at a post).

**The crew AI (`Crew.CrewTactics`, `Crew.PlayerRevive`, `CrewService`)**
- **Bodyguard reflex:** whoever hurts the owner or a member (Blaster `Tagged`, an NPC or a rival crew) is every member's first target for 10 s (`rankWithThreats`); a member that can't see it goes to it; fights against a threat last up to `DROP_AT` 110 studs from the owner, any other `DROP_NEAR` 60.
- **Tougher:** police and gang damage on crew x1 (was x1.5); a downed member back in 20 s (was 60).
- **Revive you:** players can now be knocked down. A hit that would kill you, with a member within 90 studs, leaves you on 1 health, crawling at 4 studs/s with tools put away (`PlayerDowned`, `CarrySpeedCap`). The nearest member runs over and kneels 2.5 s (a hit starts it over) and you're up at 35%. 20 s to bleed out; once a minute; never through a force field. `ShotResolver` passes every damage through `PlayerRevive.absorb`.
- **Heist roles:** a Hacker or Thief near you helps with a heist puzzle (`HeistPuzzles.helper`): more time (half again, at least 8 s), one more mistake, "<name> is helping" on the puzzle, and it stands by the terminal. A strong member (Tank, Juggernaut, Bruiser, the heavy ones) within 40 studs carries part of a heavy load: your carry cap x1.3 (`CrewPorter`, `Animate2`). In your heist the first Support member calls the police coming in.
- **Kinds:** `Config.classOf` (FIGHTER, TANK, HEALER, HACKER, THIEF, DRIVER, SUPPORT) on each plate ("DENVER · FIGHTER") and the strip.
- **Quick commands:** ATTACK (T, D-pad left: the one under your crosshair), REGROUP (Y, D-pad right: fights dropped 4 s, far ones put beside you), HOLD (U, D-pad down); `CrewCommand` remote, checked and rate-limited on the server.
- **Status strip (`CrewStrip`):** top left (under MENU on a touch screen): the orders, then a card per member near you or down: kind colour, name, kind, what it's doing (`CrewState`), health, ability-ready dot (`AbilityReadyAt`), "DOWN 12s".
- **Abilities on their own:** healers give you a big heal (25%) under 60% health within reach, once every 10 s.

**Outlines (`CharacterOutlines`)**
- **Outlines:** the nearest 24 characters within 120 studs: your crew green, others' crews pale green, police blue, gangs red, players white, everyone else faint grey.
- **Limits:** occluded (never through walls); your own only in third person; the stage rigs left alone. 24 of Roblox's 31 Highlights, leaving room for hit flashes, ability marks and prompts.

## Decisions
- Players can be downed, by their crew only (no crew near: death as before). [[Weapon and Combat Decisions]]
- Crew and guards fight in the owner's heist; guard deaths by crew count. [[Enemy and World Decisions]]
- Outlines are occluded and capped at 24. [[UI and HUD Decisions]]

## Asset sources
No new assets: Kit pieces (HudCard, ButtonRed, ButtonNavy), existing clips (Crawl, KneelDown), AnimeFX Smoke and Heal.

## Statement check
- "one of them totally disappeared despite me telling them to follow me": the entrance post now holds only near the owner; the catch-up and rescue put members beside you.
- "fell straight down the pit ... professional in Obbies and puzzles": rescue from falls and pits; puzzle helpers.
- "the crew didn't even help me" (guards after the lasers): guards fair game in your heist, plus the bodyguard reflex.
- "health bar and overhead gUI isn't vertically centered": world-space offsets.
- "hide teh label": every NPC's Humanoid label hidden.
- "if a crew can't fight, don't give them weapons": holstered for good.
- "add highlights to ... every Humanoid": nearest 24, by side.
- Mobile first: the strip sits under MENU on touch, buttons at least 44 px, nothing near the thumbstick or the fire buttons. Never publish: not published.

## Verified
- Live probe (temp Script, live modules): a member dropped 120 studs up was beside its owner after 0.4 s. A lethal hit downed the player and a member revived them after 3.5 s; a second within the minute was not absorbed.
- Threats: a gang member hurting the player 40 studs off had two members on it within 1 s and all three in 3 s, and was down in 2 s.
- Commands (client remote): HOLD kept all three within 7 studs of the spot while the player walked 60 away; REGROUP had them beside the player within 0.5 s.
- Screens: the strip with three cards and the orders; green outlines on the crew; plates "ROOKIE · FIGHTER" in world space; the SOUND CREDITS list on the card.
- Suites: city 487 / 487 (new `Crew_Test` cases: threats, kinds, absorb, guards in a heist); heist `RunAll` 769 / 19 (`markHeist` declared after `_seal`: nil), fixed, 788 / 0.

## Not verified
- A real heist with guards (none spawn outside a session); a real obby run; a puzzle with a helper; the porter under a heavy load; phone touch of the strip on a device.
- Whether 24 outlines stay smooth on a low-end phone.

## Left open
- Getaway driver (not picked). Lockpick, safe code and word scramble get no helper yet (only `HeistPuzzles`).
- The strip shows members out with you (not the two guarding your plot).

## Links
[[Crew]] · [[HUD and UI Shell]] · [[Enemies and Spawner]] · [[Audio]] · [[Vehicles and Garage]]

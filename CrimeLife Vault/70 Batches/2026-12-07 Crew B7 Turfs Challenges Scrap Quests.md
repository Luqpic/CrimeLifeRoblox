---
type: batch
tags: [batch, crew, pvp, quests, leveling, gui]
updated: 2026-12-07
sources: ["CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.TurfService.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.ChallengeService.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Rivals.luau", "CrimeLifeRoblox/CityScripts/StarterGui.CrewFightGui.CrewFightHud.luau", "[[2026-12-07 Crew B7 Turfs Challenges Scrap Quests]]"]
---

# 2026-12-07 Crew B7 Turfs Challenges Scrap Quests

## Asked for
"do b7 now" ([[Crew Roster Plan]] phase 7, set as turf zones + challenges). In the first picker the developer turned it into a direction for the whole game: the gangs' locations are the turfs, and the quest module goes, "I want this game to be easily straight forward, hire crew, fight other gangs, and polices, rob places, ect. That's how you level up" ([[90 Reference/Original Prompts/Tycoon/2026-12-07 Crew B7 Turfs Challenges Scrap Quests|2026-12-07 Crew B7 Turfs Challenges Scrap Quests]]). Picks:
- **Turf:** take it over.
- **Targets:** rival crews and players.
- **Challenges:** fight where you stand.
- **Stakes:** renown (the rank) + 10 % of their cash.
- **Scrap:** all of it, plus a one-time hint.
- **Slot 1:** open from the start + a free recruit.
- **XP:** banked robberies, taking a turf, winning a challenge, your crew's kills.

## What changed
**Turfs** (`Crew.TurfService`, new; `Crew.Config.TURFS` and `TURF_*`):
- The six gangs' `GangTurf` squares (400 x 400, `Workspace.PatrolKeepOut`, already what keeps police patrols out): Thugs, Offenders, Smugglers, Disrupters, Saboteurs, Bandits.
- **Taking:** your crew alone in one (no gang member alive, no other player's crew) for 8 s takes it. Its gang's spawn points pause (attribute `TurfHeld`, `Enemy.Scripts.EnemySpawner`) while it is held and while any crew is inside: the gang refills its 5 at once, so it could never be cleared otherwise (measured).
- **Holding:** a held turf pays $150 and 10 XP a minute (one news line for all of a player's turfs). It stays yours until another player's crew takes it the same way (your crew not there) or you leave the server.
- **For the HUD and map:** player and crew-model attribute `Turf`, and `ReplicatedStorage.Crew.Turfs.<id>` (Name, Center, Size, OwnerId, OwnerName, TakerId, Progress).

**Rivals** (`Crew.Rivals`, new, shared): two players' sides (each player and their crew, `CrewOwner`) fight only in the same turf or in a challenge between them. `canDamageHumanoid` (crew to player, crew to crew, player to crew) and `EnemyAI` (`_accepts`, `_hostileTo` crew to crew) read it. Elsewhere a crew still never hurts a player and nobody hurts a crew.

**Challenges** (`Crew.ChallengeService`, new; remote `Crew.Remotes.Challenge`; `CHALLENGE_*`):
- **Sending:** CHALLENGE CREW on another player's card (new button on `GuiTemplates.PlayerCard`, the card 640 tall). Needs both crews out and the players within 150 studs; one challenge every 10 s.
- **Answering:** the other player has 15 s (ChallengeInvite; ACCEPT / DECLINE card).
- **The fight:** a red ForceField ring of 80 studs on the ground between them (`ServerStorage.CrewChallengeRing`). It ends when one crew is all down, at 2 min (more standing wins, a tie draws), when a player is more than 25 studs out of the ring for 5 s, or when a player leaves.
- **Stakes:** the winner takes 10 % of the loser's cash (`CurrencyService:Take`, new) and 150 XP. No heat: WantedService counts kills of police and NPCs only.

**HUD** (`StarterGui.CrewFightGui`, built in Edit from the kit's FIRST SCORE card and the crew menu's prompt panel; `CrewFightHud`):
- **Turf card:** "SMUGGLERS' TURF" / "THUGS · YOURS" / "THUGS · NAME'S", a line on what to do, the take bar.
- **Fight card:** the timer, both sides' counts.
- **Invite card:** ACCEPT / DECLINE with a countdown.
- **How-to-play card:** shown once.
- **Map:** the six turfs are pins (gang red, holder gold, YOUR TURF green) in place of the quest givers; a tap routes there (`RouteService` "turf:<id>").

**Quests scrapped** (moved to `ServerStorage.CityQuarantine.QuestsScrapped`, easy to bring back):
- **Moved:** `Workspace.Quests` (the six givers), `ServerScriptService.Quests`, `ReplicatedStorage.Quests`, `StarterGui.QuestTracker` (with the FIRST SCORE card), `QuestLogGui`, the HUD's `questsButton`, `GuiTemplates.QuestLog`, the four Quest* client scripts, `CityMap.FirstScoreService`, and the tests `QuestReach_Test` and `QuestSave_Test` (plus three quest cases cut from `ProfileAdoption_Test`).
- **Kept:** `QuestResponsesGui` and `DialogModule` (the Illegal Supplier's dialogue), and `GuideArrow` (the map's routes). The `GrantXp` event moved to `ServerScriptService.Weapons.Events` first (LevelingService listens to it).
- **Clean-up:** the HUD lists drop questsButton and QuestLogGui; the map drops the first-score auto-route; the HUD column moved down one slot to close the gap. That also ends the CREW button sitting under the admin button.

**Progression without quests:**
- **Slots:** crew slot 1 is open from the start (`Config.slotOpen(slot, level, bought)`).
- **New players:** a new profile starts with one free recruit roll (`Schema.crewFreeRolls = 1`) and sees the one-time card (`Schema.hintSeen`; player attribute `ShowHint`; remote `HintSeen`).
- **XP:** a banked robbery (Bank and Casino 120, NewsStation 80, Gas2Go and SlowFoods 40; `Leveling.Constants.ROBBERY_XP`). The Bank now fires `HeistEvents` "banked" like the other places, so the crew's robbery XP and Goldie's bonus apply there too. A crew member's kill gives its owner half its XP (`CREW_KILL_SHARE`). Plus taking and holding turfs and winning challenges.

## Decisions
Claude's calls, to confirm ([[CrimeLife Tycoon Decisions]]):
- **Only crews take turfs** (a player alone does not); a turf stays yours while you are away.
- **A crew inside pauses its gang's respawns** (else a turf could never be cleared).
- **Renown is the rank** (XP); no new number.
- **Gone with the quests:** the first-score free weapon crate roll; new players now start with a free recruit only.
- **Everyone sees the how-to-play card once**, existing players included (their saves have no hintSeen yet).
- **The fight's "police stay out"** is no heat from it; police still chase a wanted player who walks in.

## Asset sources
No new assets: the ring, cards and buttons are Parts and clones of the kit's own GUI pieces.

## Statement check
- **"Common sense, the whole feature":**
  - Every state has its words: turf card, take bar, invite countdown, fight timer and counts, a news line for every result, and refusals that say why.
  - Map pins route to the turfs.
  - A new player gets a free member and a card that says what to do.
- **Edit is the truth:** CrewFightGui, the card button, the ring template and the remotes exist in Edit. Turf state is runtime data.
- **Mobile first:** the cards sit where the FIRST SCORE card was (same size class); the invite card is 400 x 196 like the crew prompt; the two text lines wrap (`TextFits` read back true).
- **Camera home:** set before saving and again after.

## Verified
**In Play** (one player):
- Hint card shown, kit-styled. All 6 turfs registered. No server or client errors or warnings beyond the known unauthorized sounds.
- The free recruit roll cost $0 and put Slick, then Mumbles, in slot 1, following.
- In the Thugs' turf, the player and the crew member were flagged `Thug`. The first attempt never took it (the gang refilled 5 at once, measured), so the fix pauses spawns while a crew is inside.
- After the fix: the spawn point paused, the turf was taken in 7.5 s (bar to 90 %), +100 XP, news, no gang back 3 s later. The first payout was +$150 with the news line.
- A banked Bank job (the real listener) gave 120 XP; a crew member's kill (the real Eliminated event) gave its owner 7 XP.
- Screenshots: YOUR TURF on the card and as a green minimap pin; SMUGGLERS in red. The turf card's lines fit (read back).

**Tests:** city suite 455 / 455 (471 before; 17 quest cases went with the quests; 1 new crew case: rivals in and out of turfs, own side never, `TurfService.taker`, `ChallengeService.outcome`). Heist `RunAll` 788 / 0.
**Pushes:** 25 scripts (21 changed by hunks, 4 new) equal in Studio and in the saved file (`rbxl_sources.py` 25 / 25).

## Not verified
- **Anything between two players** (rival crews fighting, a crew shooting a rival player, a takeover from another player, a challenge end to end) needs a 2-player test started by the developer. The rule itself is unit-tested and runs on the real damage and AI paths.
- A phone and a pad (the invite card's pad selection is set, not tried). No mutation run.

## Left open
- The 2-player test of turfs and challenges.
- Portraits; "rob with me".

## Links
[[Crew]] · [[Quests and Dialogue]] · [[Leveling and Renown]] · [[Enemies and Spawner]] · [[Crew Roster Plan]]

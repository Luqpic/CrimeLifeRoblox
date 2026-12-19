---
type: system
tags: [system, ui, billboard, nameplate]
updated: 2026-12-19
sources: ["70 Batches/2026-11-17 Known Issues Pass.md", "CLAUDE.md (Known traps)", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Enemy-Overhead-GUI-Integration.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass-5.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Player-Nameplates-And-LevelUp-Fix.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Nameplate-Scaling-And-Death-Hud-Hide.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Shop-Polish-And-Denied-Feedback.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Quest-Overflow-And-Dead-Code-Removal.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/Enemies-Climbing-Each-Other-And-Nameplate-Gap.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Criminal-Ranks-Overhead-Health-Icons-Toast-Icons.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Weapon-Stat-Billboard-And-Cash-Upgrade-System.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Billboard-Scale-And-Cash-Drop-System.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/Global-Notifications-And-Location-Status-Billboards.md", "CrimeLifeRoblox/CrimeLife Vault/90 Reference/Original Prompts/FPSSystem/FPS-Player-Overhead-GUI-Integration.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Nameplates and Billboards

**Skills:** `roblox-ui`, `roblox-characters-animation` (load these for work here)

## What it does
World-space overheads: one name + health plate design shared by enemies and players (players also show their criminal rank), a View Card prompt on other players, and Robbery's location status badges. Quest-giver dialogue billboards belong to [[Quests and Dialogue]]; the weapon stat billboard over world pickups was retired with the shop refactor ([[Weapon Shop and Upgrades]]).

## Where it lives
- `ReplicatedStorage.GuiTemplates.EnemyGUI` (`GUI.Info.Name`, `GUI.HealthGUI`, `HealthIcon`, `HealthManager` script); cloned onto each enemy head by `ServerScriptService.Enemy.Scripts.EnemySpawner`.
- `StarterPlayer.StarterPlayerScripts.PlayerNameplates` (client): player plates, `ViewCardPrompt`, rank line.
- `ReplicatedStorage.UI.OpenPlayerCard` (BindableEvent) -> `PlayerCardController.openCard(target)` ([[Player Card]]).
- Ranks: `ReplicatedStorage.Leveling.Constants.RANKS`, `rankForLevel(level)` ([[Leveling and Renown]]).
- Legacy: `Workspace.Dev.UI.OverheadGui` (a Part template). In the city nothing clones it: `IndicatorClient` draws only the floating damage number on the shooter's client, and the template's own per-frame Script returns early. Removal is the developer's call.
- Robbery: per-location `StatusBillboardAnchor` parts in each `*Markers` folder; colour driven from `HeistClient`'s `LOCATIONS` loop ([[Robbery Heists and Getaway]]).

## How it works
- Plate: name in white display type with a dark shadow; track `#0E1016` with `#2A2F3C` hairline; fill `#FF4B4B`; remaining health alone, right-aligned (`90`, not `90 / 90`); white Health icon at the bar's left end.
- Size `UDim2.fromScale(5, 1.6)` studs for players (1.2 before ranks were added; name and bar keep their stud sizes), enemy `{5,0},{1.2,0}`; `MaxDistance` 50; `AlwaysOnTop = false`.
- Enemy plates show the real type: the spawner writes `enemyType` to the label (models stay named `"Enemy"` because targeting keys on it). Plate hides at 0 health. Attached after spawn because spawned enemies have their scripts stripped.
- Default Roblox overhead suppressed: `Humanoid.DisplayDistanceType = None` on every `CharacterAdded` (enemies: off in the templates).
- You never see your own plate (does not block aim in third person); rank shows on your card.
- Health refreshes on `HealthChanged` and `MaxHealth`. Rank listens to the Player's `Level`.
- `ViewCardPrompt` on every other player's `HumanoidRootPart`: `E`, 12 studs, no line of sight. All prompts disable while a panel is open (`UI.Panels.onChanged`, weak-key registry).
- Robbery status badge: emoji logo with a `UIStroke` green / yellow / red for Idle / Active / Cooldown, sized in Offset (constant on screen by design).

## Extend it
- Change a rank's name or colour: one line in `RANKS`.
- Restyle plates in the `EnemyGUI` template; mirror stud sizes in `PlayerNameplates` so both match.

## Watch out
- `BillboardGui` size in Scale is studs, in Offset pixels; the first player plate (`fromOffset(250, 64)`) ballooned with distance.
- `info.Name` returns the instance's name string; use `FindFirstChild("Name")`. The label "Name" and script "Text" collide with properties.
- Wait for the Head (10 s) before building a plate; under streaming it can land after `CharacterAdded`.
- A world GUI is drawn but never hit-tested; clickable UI must live in `PlayerGui`.
- No double name (read 2026-11-17): only `PlayerNameplates` draws a name over a player (and turns Roblox's default name off, yours included). A second player has still not looked.

## History
- 2026-12-02 (night): Edit overheads in pixels, police callout bubbles. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]
- 2026-11-20: no plate and no View Card prompt while the character has `AdminInvisible` (first mirror of `PlayerNameplates` in `CityScripts/`). [[Admin Panel]] [[2026-11-20 Admin Animations Third Person]]
- 2026-11-17: checked for a double name over a player: none, only `PlayerNameplates` draws one; every NPC overhead kept. [[2026-11-17 Known Issues Pass]]
- 2026-09-24: criminal ranks on player plates; Health icon in every overhead bar; plate waits for the Head. [[FPS-Criminal-Ranks-Overhead-Health-Icons-Toast-Icons]]
- 2026-09-19: enemy nameplate gap (bar starts at 0.640, +0.071 gap). [[Enemies-Climbing-Each-Other-And-Nameplate-Gap]]
- 2026-09-18: prompts stand down while a panel is open. [[FPS-Shop-Polish-And-Denied-Feedback]]
- 2026-09-18: possible `OverheadGui` duplication flagged; its per-frame error fixed. [[FPS-Quest-Overflow-And-Dead-Code-Removal]]
- 2026-09-18: plates sized in studs to match `EnemyGUI`; no plate over your own head. [[FPS-Nameplate-Scaling-And-Death-Hud-Hide]]
- 2026-09-18: player nameplates + View Card prompt. [[FPS-Player-Nameplates-And-LevelUp-Fix]]
- 2026-09-18: enemies show their real type; health bar to the Figma. [[FPS-Figma-UI-Bugfix-Pass-5]]
- 2026-09-16: `EnemyGUI` moved to `GuiTemplates` and onto every enemy. [[FPS-Enemy-Overhead-GUI-Integration]]
- 2026-09-12 (Robbery): location status billboards. [[Global-Notifications-And-Location-Status-Billboards]]
- 2026-09-11: weapon stat billboard over pickups, later scaled 1.25x. [[FPS-Weapon-Stat-Billboard-And-Cash-Upgrade-System]], [[FPS-Billboard-Scale-And-Cash-Drop-System]]

See [[Batch Log]].

## Fixed-size overheads (2026-12-02)
`StarterPlayerScripts.OverheadFixedSize` turns any BillboardGui sized in studs into pixels on each client (34 px a stud, about its look at 15 studs) and gives one with no view distance 120 studs, so text and frame keep one size at any distance (developer: "every overhead gui, the text label will scale but the background would stay fixated"). Re-done when a script sets a stud size again. [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

## Edit in pixels, callout bubbles (2026-12-02 night)
Edit now holds the overheads in pixels as Play shows them (`OverheadFixedSize`'s rule, 34 px a stud, 120 studs where no view distance was set): the 6 quest givers and the supplier (170 x 34), `ReplicatedStorage.GuiTemplates.EnemyGUI` (170 x 40), the casino upload labels (136 x 34), the C4 countdown (136 x 68) and `StarterGui.QuestResponsesGui` (108 x 61); the archived and quarantined copies left as they were. Police callouts (`PoliceClient`, bubble `PoliceCallout` in `PlayerGui`) share the nameplate's Head anchor and sit 16 px above it at any distance. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]

## FINISH THEM and stars (2026-12-02 afternoon)
`FinisherClient` puts a red kit pill FINISH THEM on every dazed enemy within 60 studs: a 240 x 160 px BillboardGui on the Head at the nameplate's own offset (2.1), the pill's centre hovering between 24 and 30 px down, so it stays 12 to 18 px over the 40 px nameplate at any distance. Not always on top (an always-on-top billboard never showed in the screen captures; the nameplate is not either). Three kit stars circle the crown in a studs-sized billboard. Police callouts skip a dazed or finished officer. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## Glued to the character (2026-12-02 evening)
Developer pick "Glued to the NPC": an overhead on any character (NPCs and players; FINISH THEM by attribute `OverheadGlued`) grows and shrinks with the character. `OverheadFixedSize` keeps the plate's pixel design (34 px a stud, its look at about 15 studs) and gives each root element a `Glue` UIScale, set each frame to how big a stud looks from the camera over 34 px, its place scaled about the plate's centre; `UI.Kit` treats `Glue` as transient, so the rims scale with it. Capped at 1.6x (closer than about 9 studs), drawn to 60 studs. The dazed stars stay native studs (`OverheadStuds`). PlayerGui bubbles (NPC talk, police callouts, prompts) and place badges keep a fixed screen size. Measured 236 / 120 / 60 px wide at 10 / 20 / 40 studs, text 47 x 16 / 24 x 9 / 13 x 5. Why not plain stud sizes: the kit's pixel padding ate the text. [[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

## Health number and bar (2026-12-03)
The enemy health number has its own UIPadding (the kit's 4 + 4 px left 2 px of text) and the bar is 0.36 of the plate (was 0.25): 9 px text at 24 studs. The fill sits in a clipping `Healthbar` holder and keeps the track's width, so a low fill no longer squeezes the pill art into an upright capsule ("go sideways"); `KitMap` skins `Healthbar.Fill`. `HealthManager` updates on health changes only. [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## Damage numbers, downed bars, kill pops (2026-12-05)
- `IndicatorClient`: one billboard per hit ("DamageNumber", 200 x 60 px, text up to 40, pops from 1.9, drifts up 2.6 studs and aside, gone in 0.95 s); the server's merged total (3 s window) becomes the hit by difference; the hit that turned it into a headshot is gold with its label. Downed civilians get a "DownedBar" (78 x 10 px, red fill by health, within 120 studs).
- `KillPops` (new): "+N XP" off the body (from `KillConfirmed`'s new xp and position arguments), "$N" bursts (`CashBurst`), and the streak banner (top middle, scale 0.6 x 0.09, capped 560 x 72, text 18 to 52, rotated -4). [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]

## Crew plate (2026-12-06)
A crew member wears the enemy plate renamed `CrewGUI`, reading "<OWNER>'S CREW". `UI.KitMap` has a `Billboard:CrewGUI` rule: the fill is `FillWhite` tinted by the fill's own colour (green 155, 225, 93). The `EnemyGUI` rule's `FillRed` skin drew red whatever the frame's colour ([[Billboard and World GUI Traps]]). [[Crew]] [[70 Batches/2026-12-06 Crew B2 One Follower|2026-12-06 Crew B2 One Follower]]

## Crew level chip (2026-12-11 night)
The crew plate shows "LV n" in the member's rarity colour left of the name (`CrewService.showLevel`; the name moved to
X 0.6, width 0.76). Read back: chip 47 x 24 px, name 178 px, text fits. [[70 Batches/2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm|2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm]]

## Outlines past the limit (2026-12-19)
`CharacterOutlines` sorts bystanders (side "other") last, then by distance, so criminals, police, crew and players keep their outlines when civilians crowd the limit (6 / 6 among 31 near civilians). [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

---
type: system
tags: [system, crew, npc-ai, enemies]
updated: 2026-12-24
sources: ["[[2026-12-09 AI Combat Speed Movement Spectacle]]", "[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "[[2026-12-06 Crew B2 One Follower]]", "[[2026-12-06 Crew B3 Roster and Recruit Crate]]", "[[2026-12-06 Crew B4 Crew Menu]]", "[[2026-12-06 Crew B5 Training and Upgrades]]", "[[2026-12-06 Crew B6 Characters Looks Traits Abilities]]", "[[2026-12-07 Crew Icons]]", "[[2026-12-07 Night Real Names Idles Props Police Crew Polish]]", "[[Crew Roster Plan]]", "[[2026-12-09 Crew Weapon Animations]]", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.CrewService.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.WeaponAnims.luau"]
---

# Crew

**Skills:** `roblox-npc-ai`, `roblox-game-systems`, `roblox-physics`, `roblox-monetization` (load these for work here)

A player's own criminal crew: NPCs who follow you, ride in your car and fight police and gangs. Built in phases from [[Crew Roster Plan]]. **Built so far: B2 one follower, B3 the roster and recruit crate, B4 the crew menu, B5 training and levels, B6 the 25 characters with every ability (2026-12-06), B7 turfs and challenges (2026-12-07), the 10 icons (2026-12-07), real names for all 35, own idles, prop idles and the Legendary eight's signature abilities (2026-12-07 night).** The admin panel's CREW tab previews all 35 in 3D and gives one to a player (`RosterService.adminGive`, [[70 Batches/2026-12-07 Admin Character Preview|2026-12-07 Admin Character Preview]]). Next: homage names when the developer asks, "rob with me".

## Where it lives
| Thing | Path |
|---|---|
| Service | `ServerScriptService.Crew.CrewService` (ModuleScript), started by `Crew.CrewServer` |
| AI | `ServerScriptService.Enemy.Scripts.EnemyAI` (the `follow` hook, `_accepts`, `_hostileTo`, `crewWanted`) |
| Damage rule | `ReplicatedStorage.Blaster.Utility.canDamageHumanoid` |
| Plate skin | `ReplicatedStorage.UI.KitMap` rule `Billboard:CrewGUI` |
| Test | `ServerStorage.UnitTest.Cases.Crew_Test` |
| Roster and crate | `ServerScriptService.Crew.RosterService` (ModuleScript); data and rules `ReplicatedStorage.Crew.Config`; remotes `ReplicatedStorage.Crew.Remotes` (Roll, BuySlot, BuyKeys, Manage), wired in `Crew.CrewServer` |
| Crate screen | `StarterGui.CrateGui` RECRUITS tab (shared with the weapon crate; [[Weapon Shop and Upgrades]]) |
| Crew menu | Since 2026-12-24 `StarterGui.CrewStreetGui` (`BuildScripts.BuildCrewStreetGui`; tabs ROSTER, ORDERS, GEAR, WORK), [[Comic GUI Kit]]; before that `StarterGui.CrewGui` + its `CrewController` (LocalScript, removed); HUD button `Custom Inventory.crewButton` (in `HudTouchLayout`'s tray on touch); skin `KitMap` `CrewGui` rules; actions through the `Manage` RemoteFunction (`RosterService.manage`) |
| Save | profile `crew*` fields ([[Persistence and Saves]]) |
| 3D portraits | `ReplicatedStorage.Crew.Portrait`: look, copy, aim, animate and fill a ViewportFrame; used by the crate (`Gacha.CrateStage`, `CrateGui.CrateController`), the crew menu (slot cards, picker tiles) and the admin CREW tab |
| Hand props | `ReplicatedStorage.HeldProps` (models and grips, `attach`, `clear`); the crew's in `Config.PROP_IDLE` |
| Turf look | `ReplicatedStorage.Crew.TurfLook` (client: walls, motes, overhead), run by `StarterPlayerScripts.TurfVisuals`; `TurfService` publishes each turf's `Floor` |
| Faces | `ReplicatedStorage.Crew.Faces` (FaceControls poses and the mood pick), run by `StarterPlayerScripts.CrewFacesRunner` |
| Ability VFX | `ReplicatedStorage.Combat.AnimeFX` (Blender flipbook recipes, markers), played by `StarterPlayerScripts.AnimeFXRunner` |
| Crew fade | `StarterPlayer.StarterPlayerScripts.CrewFade`: your own member covering you on screen fades for you |
| Demo switch | Workspace attribute `CrewDemo`: that many Rookies per player instead of the roster (a load test; at most 18; nil or 0: the roster; off in the saved place) |

## How it works

**Crew against crew (B7, [[70 Batches/2026-12-07 Crew B7 Turfs Challenges Scrap Quests|2026-12-07 Crew B7 Turfs Challenges Scrap Quests]]):**
- **Rivals:** `Crew.Rivals` is the one rule (since 2026-12-23 with `Rivals.shielded`: a new player's side and any other's leave each other alone, both ways): two players' sides fight only in the same turf (attribute `Turf`) or in a challenge between them (attribute `Challenge`). It is used by `canDamageHumanoid` and `EnemyAI`.
- **Turfs:** `Crew.TurfService` over the six gangs' squares (`Config.TURFS`). A crew alone in one for 8 s takes it; the gang's spawn points pause (`TurfHeld`) while it is held or any crew is in it. It pays $150 and 10 XP a minute until another player's crew takes it or you leave. Data in `ReplicatedStorage.Crew.Turfs`.
- **Challenges:** `Crew.ChallengeService` (remote `Crew.Remotes.Challenge`). From the player card, 150 studs, a 15 s answer, an 80-stud ring (`ServerStorage.CrewChallengeRing`), 2 min. The winner takes 10 % of the loser's cash and 150 XP, once in ten minutes for the same two (`ChallengeService.pays`, 2026-12-23); new players are left out.
- **HUD:** `StarterGui.CrewFightGui` (turf, fight, invite and how-to-play cards); map pins per turf.
- **Slots and new players:** slot 1 is open from the start; a new profile has one free recruit roll.
**Roster and slots** (B3, `Crew.Config` + `RosterService`).
- 75 characters (17 Common, 19 Rare, 23 Epic, 16 Legendary; ten came 2026-12-08, thirty 2026-12-24), one of each per player: a duplicate is a star (1 to 5), past 5 the weapon crate's duplicate cash.
- Five slots: 1 opens once the guided first robbery is over (or skipped, or a profile from before it), 2 at level 5, 3 at level 15, 4 ($15,000) and 5 ($50,000) bought in order (`BuySlot`, from the crew menu's locked cards).
- Slots 1 to 3 come out with you; 4 and 5 guard your plot (posts in a line of five at the plot, `homeSpot`).
- **Workers are never slotted** (2026-12-24): who is at a tycoon post, waiting for theirs to be bought again or away training stays out of `autofill`; while the tycoon's save loads (`staff` nil) nobody is slotted. A character on loan stands in the first place without a member.
- Empty open slots take the best members in no slot (`autofill`), on a recruit, a level up or the end of the guided robbery.
- Player attributes: `CrewKeys`, `CrewSinceEpic`, `CrewSinceLegendary`, `CrewFreeRolls`, `CrewSlots` ("key,key,,,"), `CrewSlotsOpen`, `CrewRoster` (the roster as JSON, for the menu), `CrewBought`, `CrewBack<slot>` (server time a downed member is back).

**The recruit crate.** The weapon crate's prices, odds and pity rules, its own keys (products `RecruitKey1` / `RecruitKey10`, 49 / 399 Robux, ids 0 until created), pity counters and free rolls. Restricted players (`GachaAllowed` false) open free rolls only. The first robbery's reward adds one free recruit roll. Admins: the CRATES page toggle ([[Admin Panel]]).

**A member.** Each member is an `EnemyAI` built by `EnemyRig` from its look (B6: `ServerStorage.CrewLooks.Crew_<key>`, the Offender dressed at start; the Offender itself while a look loads), with:
- attributes `Faction = "Crew"`, `CrewOwner = <UserId>` and `EnemyTemplate = "Crew"` (so no gang kill counts for quests or weapon XP);
- `leashRadius` nil;
- the plate named `CrewGUI`, reading "<NAME> · <OWNER>'S CREW" with a green bar;
- `CrewService.sync` spawns all five slots (`RosterService.slotMember`: key, order, target, gear, name, hold spot), replaces a member whose character changed, respawns it in place carrying new gear (not while seated), and renames its plate in place.

**Following** runs from `EnemyAI:_thinkPatrol` (after the target search, so a member still spots enemies).
- **Spot.** Rows of three, 4 studs apart, the first row 5 studs behind the owner (`formationSpot`).
- **Moving owner.** It never stops: `paceSpeed` is the owner's speed ±1.5 studs/s per stud of distance from 2 studs, between 4 and the owner's speed + 8. It aims 0.5 s ahead.
- **Still owner.** It stands within 7 studs of its spot (3 once walking) and faces the owner's way.
- **Route.** In sight and under 40 studs: `MoveTo` straight at the spot. Otherwise `_followPath`.
- **Catch-up.** Past 120 studs from the owner, it is put on the ground at its spot.

**Cars.** Owner in a car (a seat whose model has a `DriveSeat`):
- The member sits in a free passenger `Seat` within 40 studs, with the seated clip, and its AI is held (no fights).
- It gets out (a jump) when the owner leaves that car. Its body is set back to server ownership once it is off the seat.
- With no free seat it waits, then catches up.

**Fights.**
- **Players.** Never: `_accepts` refuses players, and `canDamageHumanoid` blocks damage both ways.
- **Gangs.** On sight, both ways.
- **Police.** Only while the owner has 1 star or more (`EnemyAI.crewWanted`). Police still put players first.
- **Heist guards.** Never, either way.
- **Breaking off.** A member breaks off at 80 studs from its anchor (its post, or the owner), and goes back to its order instead of searching.

**Down.** Killed (ragdoll as any enemy), it is back at the owner's plot 60 s later (`BACK_AFTER`) and follows again. Nothing is lost.

**The crew menu** (B4, picker answers in [[70 Batches/2026-12-06 Crew B4 Crew Menu|2026-12-06 Crew B4 Crew Menu]]). Per member:
- **Rename:** TextService-filtered (public chat), 20 characters; "" resets.
- **Orders** (`Config.ORDERS`): Follow; Guard base (stands at its plot post); Hold spot (where you stood; not saved across a rejoin); Stay out (`ai.peaceful`: starts no fight, does not fire back). Slots 4 and 5 always guard.
- **Fights first** (`Config.TARGETS`, `EnemyAI:_findHostileNpc`'s `rank`): nearest, police, gangs (Criminal faction), weakest (health, then distance), protect me (nearest to the owner).
- **Gear:** a weapon the owner owns, shared by type, never the RPG, and of a kind its trade-off allows (`Config.GEAR_RULE`: Brick, Knuckles, Tank Tina, Mayhem melee only with the Crowbar as default; Glitch guns only); the rest default to the template's M1911 (`EnemyRig.build`'s weapon).
- **Swap:** any roster member into an open slot; one already slotted trades places.
- **Fire:** a 1.2 s hold; refunds `Config.refund` (rarity base, a quarter more per star past the first); the slot refills with the best free member.
- **Hire** (restricted players only, `GachaAllowed` false): `Config.HIRE_PRICE` 1,500 / 4,000 / 12,000 / 45,000, 20 % more after each paid recruit like the crate (`Config.hirePrice`, 2026-12-23); owned already, a star up.
- Slots 4 and 5 are bought from their cards (`BuySlot`); RECRUIT opens the crate's recruit tab.
- **The line-up behind it** (2026-12-06, [[70 Batches/2026-12-06 Crew Preview Line-Up|2026-12-06 Crew Preview Line-Up]]): (Since 2026-12-24 the member stands on the painted street, `UI.StreetSet`; the room is removed.) `Workspace.CrewRoom` (a closed room with a built height chart, `Spots.Center`, Persistent) and `Crew.CrewStage` (client). One character at a time, up close; < >, a swipe, Q / E, the arrow keys or L1 / R1 walk the next one on. The order is your 5 slots, then everyone else by rarity; the sheet follows the one in front (TO SLOT n for a free member, RECRUIT or HIRE for an unowned one). Looks come from `ReplicatedStorage.CrewLooks` (stripped copies made by `CrewService.buildLooks`). The camera keeps its own CFrame, so shake does not reach it.

**Levels and training** (B5, picker answers in [[70 Batches/2026-12-06 Crew B5 Training and Upgrades|2026-12-06 Crew B5 Training and Upgrades]]):
- **XP:** a member's own kill gives `Config.XP_KILL` (10; `Blaster.Events.Eliminated` with its model, tagged `CrewKey`, as the attacker); a banked robbery gives `XP_SCORE` (40) to each member in an open city slot. `xpToNext(level)` is 50 + 25 × level, up to the rarity's cap (`LEVEL_CAP` 20 / 25 / 30 / 40).
- **Training:** TRAIN in the sheet takes `trainCost` ($150 / $300 / $600 / $1,200 × the level; `TRAIN_MULT` Rookie 0.5, The Boss 1.5) and `trainSeconds` (120 × the level). The member is away from the crew (`slotMember` returns nil) until `crewTrainEnds`; one at a time; the timer runs offline. FINISH takes `rushCost` ($60 a minute left, rounded up). Firing a trainee clears it.
- **Stats:** `statMult` = 1 + 3 % a level past the first + 10 % a star past the first, on MaxHealth (keeping the share) and the Tool's `damage` attribute (`CrewService.applyStats`, in place on a change).
- **News:** the player attribute `CrewNews` ("line\nline|n") shows a CREW notification per line (level ups, B6 abilities). `RosterService.news` queues; a Heartbeat in `start()` sends each frame's lines at once ([[Streaming and Replication Traps]]).

**Characters** (B6, [[70 Batches/2026-12-06 Crew B6 Characters Looks Traits Abilities|2026-12-06 Crew B6 Characters Looks Traits Abilities]]):
- **Looks** (`Config.LOOKS`): shirt, pants, hair, up to two accessories, a skin tone and a body scale, all from the civilians' catalog items; no civilian's shirt and pants pair, one shirt each. Built once at start (`buildLooks`, pcalled; a failed look warns and the member wears the Offender). `h` (hair) is optional: nil is bald, and `dress` clears the hair.
- **The icons** (2026-12-07, [[70 Batches/2026-12-07 Crew Icons|2026-12-07 Crew Icons]]): the last 10 keys (Jester to Jackdaw), Avatar Shop items.
- **Real names** (2026-12-07 night, [[70 Batches/2026-12-07 Night Real Names Idles Props Police Crew Polish|2026-12-07 Night Real Names Idles Props Police Crew Polish]]): all 35 carry the real TV, film and game names (Lamar, Jesse Pinkman, Thomas Shelby, Joker...; the list is in the batch note). **The keys are unchanged** (`Goldie` is Agent 47, `Rookie` is Lamar), so saved rosters need no remap and the homage names later are a data edit of `name`. 26 new Avatar Shop looks; `dress` paints the welded block head (`Head.ClassicHead`) with the look's skin (the description leaves it light orange). Four Epic icons still reuse a built ability: `Config.ABILITY_OF` (Mayhem Knuckles, RedMask Whisper, Nitro Rocket, Jackdaw Ghost). **Every ability check goes through `Config.ability(key)`** (CrewService, CrewAbilities, `RosterService.outInCity`, `memberStats`): a new ability check that compares `member.key` directly misses the icons.
- **Traits** (`Config.TRAITS`, `memberStats`): health, damage, speed (walk and chase) and accuracy (aim errors divided) multiply on top of level and stars; `noFight` is forced peaceful; `taunt` sets `Taunt` = 60 and police take that member first while its owner is wanted (`EnemyAI:_findTaunter`).
- **Abilities without clips** (`CrewService.abilities`): the healers in `Config.HEALERS` (Saul 2 % every 2 s within 30 studs and a 15 s revive; since 2026-12-08 Nairobi, Polly Gray with an 8 s revive, Poison Ivy) heal everyone near them with a green pulse, the fastest revive up wins, once per healer life; The Boss (Arthur Morgan) lifts the others' damage 15 % while out (the rally went 2026-12-07 night: he has Dead Eye); Lookout Lou warns once when police come within 120 studs while the owner is wanted (20 s apart); Thomas Shelby (`RazorTom`, Goldie's until 2026-12-07 night) adds 20 % to a banked robbery (`RosterService`). Lines not built read "· SOON" in the sheet (`Config.ABILITY_LIVE`; all 16 built since 2026-12-06).
- **Abilities with clips and at robberies** (`Crew.CrewAbilities.step`, after `abilities` each tick, numbers in `TUNING`): Brick shove, Knuckles' third-hit uppercut, Echo's decoy, Blaze's smoke, Viper's dash strike, Titan's slam (EnemyAI's `StunnedUntil` plus Dazed; pushes by pivot steps), Tank Tina's shield cover (`Taunt`), Rocket's shake-off (owner `ShakeOff`, read by `Traffic.PoliceCars`), Ghost's 5 s `CrewHidden` (`EnemyAI:_hostileTo`), Glitch blinds a casino or NewsStation camera while the owner robs, Professor tells the safe code (`HeistEvents.codes`), Whisper's `CameraHidden` while the owner crouches near her (`CasinoCamera:Update`). Thomas Shelby doubles a street ATM every 5 min (`RosterService`, `HeistEvents` "atm"). Clips: `Combat.Clips` uses `CrewShove` to `CrewBrace`. [[70 Batches/2026-12-06 Crew Ability Clips|2026-12-06 Crew Ability Clips]]
- **The Legendary eight** (2026-12-07 night, `CrewAbilities`, own keys, VFX made in code): Joker's laughing gas (stun, can't shoot), Heisenberg's blue flask (blast and stun), Don Corleone's offer (a gang member joins for 15 s), John Wick's dash (downs up to 3), Tony Montana's grenade volley, Trevor's rampage (slam, 2x damage, push), Agent 47's ghost (`Ghosted`: `Stealth.noticeRange` 0, `CameraHidden`), Arthur Morgan's Dead Eye (4 marked shots that never miss). Numbers and cooldowns in `TUNING` and the batch note.

**Idles, moves and props** (2026-12-07 night; moves 2026-12-08):
- **Own moves:** `Config.MOTION` (`Config.IDLE` until 2026-12-08), one UGC marketplace pack's `{ idle, walk, run }` per character, through EnemyAI's `AnimIdle`, `AnimWalk`, `AnimRun` (`Config.motion`); the crate, line-up and admin viewer play the idle (`Config.idleAnimation`), the line-up walk the pack walk. Sweet: NGC Gangster since 2026-12-08 night (the Realistic Male walk floated him on his toes).
- **Relaxed:** calm and still for `RELAX_AFTER` (1.5 s), a member puts the gun away (`EnemyAI:setHolstered`) and plays its idle; it draws the moment it sets off (`follow`, `keepPost`) or fights.
- **Prop idles:** `Config.PROP_IDLE` and `Config.holdProp`: Tony Montana's cash count, Thomas Shelby's coin flip (a `Coin` Motor6D the clip keys), Danny Ocean's cards, Heisenberg's flask, Saul and The Professor's phones. Arm layers at Action over the idle; Route C clips (`Blender/_skill/CrimeLife/Civilians/crew_idle_clips.py`).

**The ten more** (2026-12-08, [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]): Nairobi, Sweet, Polly Gray, Mike Ehrmantraut, Catwoman, Poison Ivy, Goro Majima, Hans Gruber, Kiryu Kazuma, Lupin III. Mike, Catwoman, Majima and Gruber reuse built abilities (`ABILITY_OF`); Kiryu's Heat (opener, blue aura, half damage taken; shares `rage` with Trevor), Lupin's Calling card (daze, $25 a gang member) and Ivy's Bloom (heal 30 %, root) are new in `CrewAbilities` (`TUNING` `HEAT_*`, `CARD_*`, `BLOOM_*`).

**Faces** (2026-12-08; since 2026-12-08 night a variety from the Marketplace Heads catalog, an expressive face per character, women's faces for the six women, none a civilian's, [[70 Batches/2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves|2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves]]): each look's `head` is a marketplace dynamic head, put on by `dress`, tinted the skin, the model marked `OwnFace` (`NpcFaces` skips it). `dress` runs in ServerStorage, where nothing simulates, so `settleHead` puts the head on the neck by the two `NeckRigAttachment`s and moves what is joined to it (`AccessoryRigidConstraint`); without it the still copies (busts, admin tiles) were headless. `Crew.Faces` poses FaceControls within 80 studs: blink every 2 to 5 s, frown while `Aware`, grin after an ability (`AbilityAt`), wince when hit; `Portrait` smiles in the crate.

**Ability VFX** (2026-12-08): every crew effect is a `Combat.AnimeFX` recipe (Blender flipbooks); the server drops a tagged marker and each client plays it. Live once the sheet ids are in `AnimeFX.SHEETS` (blocked on the upload, [[Open Items]]).

**Turf look** (2026-12-08): `Crew.TurfLook` gives each turf a light wall up its edges with rising motes (Rei's Particle Pack textures) and an overhead with the holder's head (the skull while the gang holds it), red for the gang, green yours, gold another player's; the city map's turf pins show the same head and colour. Since 2026-12-08 night the overhead is a 36 px badge (`TurfLook.BADGE`) with a 14 px label (`LABEL`), 110 studs up (`OVERHEAD_UP`): always smaller than a robbery marker (44 to 100 px) ([[70 Batches/2026-12-08 Night Turf Overhead Smaller and Higher|2026-12-08 Night Turf Overhead Smaller and Higher]]).

**Crate reveal** (2026-12-07 night): a single roll, or a ten with an Epic or better best, ends on a hero step: the character rises on the pedestal with its idle and prop, the ring and a spotlight in the tier colour, sparks, a tier sting (APM, `CrateStage` `STINGS`), shake and coins for a Legendary. The reveal card plays the character; the ten grid shows still busts. The card faces on the stage keep letters (a ViewportFrame draws nothing in that SurfaceGui).

**Crew menu polish** (2026-12-07 night): round busts in the slot cards and picker tiles (`face` in `CrewController`); `CrewFightGui` is in `UI.Panels`' HUD list, so it steps aside for every menu; the line-up arrows hide while the picker is up (`paintArrows`); the line-up lamps are key 1.4, top 2.2.

**Crew fade** (2026-12-07 night, `CrewFade`): each frame, your own members' screen boxes (feet to head, 1.4 studs either side) against yours; one covering a twelfth (`COVER` 0.12) or more of you, nearer the camera, eases to 0.7 transparency for you only and its plate hides.

**Own crew is not a target for you.** These skip crew members: the stomp, finish and takedown picks (`CombatActions`), the finisher mark (`FinisherClient`), the stealth vignette, and `Finishers.request`.

## Menu icons, firing, own weapons, one each (2026-12-08 evening)
- **Icons:** every crew menu button is an icon over one word from `Crew.Config.MENU` (`icon`: an `UI.Icons` name, `word`: the label). `CrewController.tile(button, key, word?, picture?)` sets the text and the `KitIcon` attribute; `UI.Kit` draws the tile. To add or revamp an icon: add it to `UI.Icons`, point its `MENU` entry at it. Revamped 2026-12-22, each order and target with its own picture; a locked slot shows `Portrait.Lock` (a padlock picture) [[70 Batches/2026-12-22 New GUI Icon Set Logo and Mascot|2026-12-22 New GUI Icon Set Logo and Mascot]].
- **Firing:** hold FIRE (a tap says to hold). `fireSelected` asks `CrewStage.dismiss()`: the front member waves you off (emote 507770239, `WAVE_OFF` 0.9 s), turns, droops its neck and walks out at `SULK` 0.45 pace; the card fades out and back to the empty slot. If the server refuses, the line-up repaints.
- **Own weapons:** `Config.OWN_WEAPON` gives each Legendary a locked game gun (Kiryu: `ServerStorage.CrewWeapons.Fists`). Gear shows SIGNATURE with the weapon's picture; a tap explains, no picker.
- **One each:** `Config.oneEach` lets an owned weapon go to one member only; the others carry `defaultGear` (the free pistol, or the crowbar for a brawler). The player keeps theirs. [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]

## Cost
Measured 2026-12-06: about 0.25 ms of server time a second per member (18 members: 4.56 ms/s of think time). The heartbeat went from 0.80 to 0.99 ms on average. Table in [[2026-12-06 Crew B2 One Follower]].

## Traps
- A kit-skinned plate ignores its frame colour; see [[Billboard and World GUI Traps]].
- Run the suites from the right context; see [[Unit Test Runner]].
- `ai.currentLocomotionSet` lags the real velocity by about a second: test `member.moving` (set in `follow` and `keepPost`), not the set, for anything that must react at once (the prop drop).
- The looks in `ReplicatedStorage.CrewLooks` are named `Crew_<key>`.
- Studio Play starts each session with an empty roster: give members with `RosterService.adminGive` and `manage("swap")` from a temporary server Script (an `execute_luau` require is a separate module copy), and set `Level` 20 for slots 2 and 3.
- `HeldProps` finds its prop models among its own children: a fresh clone of it (the Edit cache trick) attaches nothing once the clone is destroyed; require the real module.
- Slots 2 and 3 open by the player's `Level` attribute, not the profile: set it in Play tests.
- A name longer than the slot card wraps out of it: titles go through `fitText` (CrewController), not `TextScaled` ([[UI Layout Traps]]).
- Hints shown while the menu is open use `report(false, …)` (the red card): `NotificationController.show` waits for the panel to close ([[UI Layout Traps]]).

## History
- 2026-12-24: workers stay at their posts; a reviver takes a path and is put beside you after 5 s (`CrewService.REVIVE_RUN`); REGROUP and HOLD stop a robbing crew; a new weapon keeps the bag; the first member is rolled and comes by cab. [[70 Batches/2026-12-24 Crew Stays At Work And First Roll|2026-12-24 Crew Stays At Work And First Roll]]
- 2026-12-23: jobs at the tycoon's five posts (CREW > WORK, SEND TO WORK), a Standard recruit costs 20 % more each paid roll, turfs pay 4 s of income a minute, the first recruit is a random Common, a Legendary comes on loan for eight minutes; the HOW TO PLAY card is retired. [[Tycoon]] [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]
- 2026-12-03: planned ([[Crew Roster Plan]]).
- 2026-12-06: B1 screens on the Claude Design canvas.
- 2026-12-06: B2 one follower, measured ([[2026-12-06 Crew B2 One Follower]]).
- 2026-12-06: B3 roster, slots and the recruit crate ([[70 Batches/2026-12-06 Crew B3 Roster and Recruit Crate|2026-12-06 Crew B3 Roster and Recruit Crate]]).
- 2026-12-06: B4 the crew menu ([[70 Batches/2026-12-06 Crew B4 Crew Menu|2026-12-06 Crew B4 Crew Menu]]).
- 2026-12-06 night: B5 training and levels ([[70 Batches/2026-12-06 Crew B5 Training and Upgrades|2026-12-06 Crew B5 Training and Upgrades]]).
- 2026-12-06: the 13 clip and robbery abilities, 7 clips ([[70 Batches/2026-12-06 Crew Ability Clips|2026-12-06 Crew Ability Clips]]).
- 2026-12-06 night: B6 looks, traits and the abilities without clips ([[70 Batches/2026-12-06 Crew B6 Characters Looks Traits Abilities|2026-12-06 Crew B6 Characters Looks Traits Abilities]]).
- 2026-12-07: the 10 icons ([[70 Batches/2026-12-07 Crew Icons|2026-12-07 Crew Icons]]).
- 2026-12-08: the turf look, UGC moves for all 45, prop grips, phone packs, ten more (three healers), marketplace faces, Blender VFX ([[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]).
- 2026-12-07 night: real names, own idles, prop idles, the Legendary eight, the crate hero, busts and the crew fade ([[70 Batches/2026-12-07 Night Real Names Idles Props Police Crew Polish|2026-12-07 Night Real Names Idles Props Police Crew Polish]]).
- 2026-12-08 evening: icon menu, the walk-off, own weapons, one weapon each, melee members swing ([[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]).
- 2026-12-09: each member's own weapon holds and fire, the Legendaries' own ([[70 Batches/2026-12-09 Crew Weapon Animations|2026-12-09 Crew Weapon Animations]]).

## Roblox heads (2026-12-08 late)
(Until 2026-12-24.) All 45 `Config.LOOKS` heads are Roblox's own dynamic heads, one per character by thumbnail (named at the end of each line); none is a civilian's or an NPC's (`Crew_Test`). `Crew.Faces.mood` also looks scared while `Wounded`. [[70 Batches/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]]

## Unique looks, Legendary signatures, Kiryu, turfs (2026-12-09)
- **Looks** (until 2026-12-24, now `Crew.Looks`)**.** All 45 `Config.LOOKS` were redone from the Avatar Shop: each character's own hair and signature items, and no id on two characters (`Crew_Test`).
  - A slot holds one id or a list (`Slot`); glasses plus a beard both go in face.
  - An item goes in the slot of its catalog type: many "hair" items are Face (42) or Hat (8) assets.
  - Big Smoke: bald, bowler, square glasses, goatee, a green short-sleeve shirt over white, blue jeans.
- **Signature hits.** `CrewAbilities.SIGNATURE`: each Legendary's hits pop in its colour; every `SIG_EVERY` (3)rd hit on one target is its signature, with a label, a bonus, a VFX and one effect (stun, push or splash). Wired through `ShotResolver.hitHook`.
- **Kiryu.** `TRAITS.Dragon`: speed 1.3, `rate` 1.6. `rate` becomes `config.attackRate`, which shortens `EnemyAI:_shotCooldown` and speeds the swing clip (`CharacterAnimationController:playShootAnimation(name, speed)`).
- **Turfs.** The six turfs are spread out, with the Saboteurs under the CityHighway1 east overpass. `TurfService.inside` checks height, so the deck above is not the turf.
[[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## Weapon holds per member (2026-12-09)
Every fighter holds and fires its weapon its own way, close to its own idle. [[70 Batches/2026-12-09 Crew Weapon Animations|2026-12-09 Crew Weapon Animations]]
- **In game.** `ServerScriptService.Crew.WeaponAnims` holds `CLIPS[key][group] = { Hold, Fire }`. The groups are Rifle (AutoRifle and Shotgun), Pistol and Melee. `CrewService.spawnMember` calls `WeaponAnims.apply(member.key, weapon)` before `EnemyAI.new`: on the member's own Tool clone, Idle becomes the Hold and every `Shoot*` becomes the Fire. Melee keeps the Tool's swings; Launchers keep the Tool's clips.
  - The group comes from the Tool's `Category`. A crew look's free M1911 has none; `WeaponAnims.categoryOf` takes it from the armoury's Tool of the same name.
  - The NPC path loads every Tool clip at one priority, so the Hold and the Fire play half and half. The Fire is therefore the Hold plus a kick, never a different pose.
  - `EnemyAI.setHolstered` fades the Idle, so the hold shows in a fight. Holds point near the target, because the hold is the shooting pose.
- **Generated, never edit by hand.** `Blender/_skill/CrimeLife/CrewHolds/crew_luau.py` writes the module from `crew_clips.json` and `_enemies/ids.json`.
- **Made in Blender** (`Weapons/crew_holds.py`, the animate-roblox-characters route):
  - Each member has a carry style per group (`STYLE`): rifle high, tactical, low, lazy, hip or cant; pistol one-handed low, one-handed up, side (rolled), two-handed ready or two-handed up; melee low, point, raise or guard.
  - Its own idle's lean, tilt, head and breathing go on top, measured from its marketplace idle into `CrewHolds/idle_raw.txt`, with a seeded per-member jitter.
  - A search finds a spot where no limb passes through another, and the audit checks every frame (melee: the blade too).
  - The Hold is a loop at the idle's breathing period (1.6 to 3.2 s). The Fire is the Hold with a kick.
  - 159 clips, all clean.
  - One-handed carries leave the left arm to the walk and idle (joint set `upper_r`).
- **Legendaries** (`LEGEND`): their own carry for their own weapon only.
  - Arthur: the Cattleman at the hip, one-handed, with a wrist flip.
  - 47: two hands, compact, head down.
  - Trevor: the sawed-off at the hip, hunched.
  - Joker: arm out, the Glock rolled, head cocked.
  - Heisenberg: the M249 at the hip, short bursts.
  - The Don: the snub close to the chest.
  - Wick: two hands, canted, a double tap.
  - Tony: the M16 at the hip, chin up, the biggest kick.
  - Lupin: the duelist, arm out at eye level.
  - Kiryu: a brawler's guard; his punches stay the Fists' own.
- **Change a member's carry:** edit `STYLE` or `LEGEND`, then `CH.run({key: [groups]})` in the GUI Blender. Then `make_ks.py Player_CW_`, `upload_anims.py 4998611 --prefix Player_CW_` (`--update` for an existing clip), and `crew_luau.py`. Push the module.

## Crew finishers, callouts, the fight pace (2026-12-09 afternoon)
[[70 Batches/2026-12-09 AI Combat Speed Movement Spectacle|2026-12-09 AI Combat Speed Movement Spectacle]]
- **Finishers:** `CrewService.finishStep` (each tick, before relaxing):
  - one member claims a hostile within `FINISH_LOOK` 30 studs that is down and crawling or dazed (`FINISH_CHANCE` 0.75, once a body);
  - it runs to the body (it drives the walk, `moveLockUntil`) and calls `Finishers.npcFinish`;
  - it gives up if the body gets up, dies, is taken by someone else or ends up 50 studs off.
- **Lines** (`Enemy.Scripts.Callouts`):
  - spot, taunt, reload, hurt and kill (EnemyAI);
  - "Finish" (`finishStep`) and "Cheer" when its fight ends (`member.fought`);
  - on a green plate.
- **Damage:** a gang's hit on a crew member deals x1.5 (`Combat.NPC_ON_CREW_DAMAGE`); the crew's on a gang x2.5. A crew member never goes down to crawl (`Downed.willDown`).

## Getting out of the car (2026-12-09 evening)
`getOut` removes the member's `SeatWeld` on the server and stands it beside the car (`besideCar`: 2.5 studs outside on its seat's side, on the ground): the driver's device simulates the car, so `Sit = false` and a jump from the server never let go. [[70 Batches/2026-12-09 Crew Car Exit Store Icon Own Car Damage|2026-12-09 Crew Car Exit Store Icon Own Car Damage]]

## Robbing with you (2026-12-09 evening)
`Crew.CrewRobbery` (from the tick, before finishers), with `Heist.Services.CrewBags` and `RobbableObject.live` / `IsOpenFor` / `CrewRob`:
- **Robbers** (`Config.canRob`; Follow or Passive) rob open objects within 90 studs of their owner into their own bag (owner's cap x `Config.bagShare` by rarity), wearing the duffel.
- **Guards** (Marv, Trevor) hold the entrances.
- **Bags** bank with the owner's getaway; dropped on death or removal.
[[70 Batches/2026-12-09 Crew Rob With You Own Duffels|2026-12-09 Crew Rob With You Own Duffels]]

## Voices (2026-12-09 evening)
Each character speaks in its own designed voice (VoiceStudio, `Crew_<Key>`): 10 original lines over Spot, Taunt, Reload, Hurt, Kill, Finish, Cheer, Rob and Recruit (`Art/Audio/crew_voices.json`, generated into `Crew.Lines`). `Callouts.keyFor` picks the member's own line by its `CrewKey` (`crew_<Key>_<Event>`), `PoliceClient` plays the voice with the bubble, `CrateStage.hero` plays the Recruit line when it is won. Real lines from the games and films were asked for and refused (copyright, actors' voices). [[70 Batches/2026-12-09 Sound Overhaul earshot Voices|2026-12-09 Sound Overhaul earshot Voices]] · [[Audio]]

## The AI pass (2026-12-10)
[[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]. `Crew.CrewTactics` (threats, commands, puzzle helpers) and `Crew.PlayerRevive` (you knocked down, picked up) beside `CrewService`.
- **Threats first:** whoever hurts you or a member is everyone's target for 10 s; a member goes to one it can't see; fights against a threat last to 110 studs from you, others 60.
- **Never lost:** falling 0.6 s, in a pit 14 studs under you, or stuck 3 s while following: put beside you in smoke. The entrance guard holds the door only while you're within 60 studs on its floor.
- **Guards:** fair game in your heist (`InHeist`).
- **Revive:** a lethal hit with a member within 90 studs downs you instead (crawl, no tools, 20 s to bleed out, once a minute); the nearest member kneels 2.5 s and you're up at 35%.
- **Heists:** a Hacker or Thief helps with puzzles (more time, one more mistake); a strong member carries your load (x1.3); the Support member calls police coming in.
- **Kinds:** `Config.classOf` on plates and the strip. **Orders:** ATTACK / REGROUP / HOLD (`CrewCommand`, T Y U, D-pad, the strip's buttons). **Strip:** `CrewStrip`, top left.
- **Tougher:** x1 damage from police and gangs, back in 20 s. **Healers** heal you under 60%. **Can't fight:** no gun shown. **Voices** removed (bubbles stay).

## Fixes after the AI pass (2026-12-10)
[[70 Batches/2026-12-10 Crew Strip Menus Register Loop Attack Order Alarm|2026-12-10 Crew Strip Menus Register Loop Attack Order Alarm]]: the strip hides with the HUD in menus; members never rob the object their owner is at (`CrewRobbery.OWNER_SPARE` 10 studs); ATTACK makes the target fair game for 20 s (`EnemyAI.ordered`; gangs and police, guards only in your heist, never civilians or crews) and an officer fights back (`AggroUntil`); HOLD ends past 250 studs.

## Riding clip (2026-12-11)
A crew passenger plays RideIdle (`Vehicles.Catalog.SEAT_CLIPS`, Action2 over the sit clip: leaning back, looking out and around), stopped with the sit clip when they get out (`CrewService.sitIn`). [[70 Batches/2026-12-11 Driving Polish Reset Self-Righting Drive Animations|2026-12-11 Driving Polish Reset Self-Righting Drive Animations]]

## Never carried off mid-rob; jump and fall (2026-12-11, later)
`CrewService.rescue` counts a member stuck only while it follows (`not member.rob`, AI in Patrol): the follow flags (`moving`, `toSpot`) outlive the walk, and a member robbing 60 studs away was put beside its owner still in its rob clip. Any put-beside (`besideOwner`) now calls `CrewRobbery.stop` first. Jump and fall: `Crew.Config.JUMP` -> attributes `AnimJump` / `AnimFall` -> `EnemyAI:_airState` (the gait stops in the air; a Freefall under 0.2 s keeps it). Ids `""` until the clips are made; Ryder's new idle, walk and run likewise. [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## Levels on the plate and the strip; Ryder's own clips; jump and fall (2026-12-11 night)
- **Levels:** `RosterService.SlotMember.level` feeds `CrewService.showLevel`: a chip "LV n" in the rarity's `Gacha.COLORS`
  colour left of the name on `CrewGUI.Info` (`KitSkip`), set again when the roster's level changes. `CrewStrip` cards
  are 272 px wide (`W`, was 240): a 32 x 15 chip before the name, a 3 px XP line along the bottom.
- **Ryder (`Sparky`):** `MOTION` is his own `RyderIdle` 135706227507070, `RyderWalk` 77393569313926 (a strut timed to
  EnemyAI's 14.5 studs/s), `RyderRun` 133248838870714 (19 studs/s x1.3); source `Blender/_skill/CrimeLife/Civilians/ryder_clips.py`.
- **Jump and fall:** `Config.JUMP` = OBT's player Jump 91554855671102 and Fall 72913075022443 (EnemyAI `AnimJump` / `AnimFall`).
[[70 Batches/2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm|2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm]]

## Guards, threats and the leash (2026-12-16)
[[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]. The developer: "my crew won't attack ready made polices that are in the new station place" (picker "When they fight you").
- **Guards are seen:** posted guards are `GuardPost` rigs, not EnemyAIs, so `EnemyAI:_findHostileNpc` now also weighs Witness-tagged rigs with `WitnessRole` "Guard" for a crew member.
- **One guard rule:** `Crew.Rivals.crewMayFightGuard(crew, guard)`: the owner `InHeist`, or the guard's `Foe<UserId>` attribute (server time until; `Rivals.guardFoeKey`, `markGuardFoe`) is live. Marked by `GuardPost` (it targets the owner: 10 s after; provoked: 30 s; a crew member's hit provokes it against the owner) and `CrewTactics` (a guard's hit on the owner or a member: 10 s; ATTACK: 20 s). Seam `EnemyAI.crewMayFightGuard` (was `crewInHeist`); `canDamageHumanoid` uses the same rule. ATTACK may name a guard anywhere.
- **Threats are fair game:** the `EnemyAI.ordered` hook (set by `CrewTactics.start`) answers ordered OR threat: whoever hurt the owner or a member in the last `THREAT_FOR` s is fought, police with no stars included (civilians have no faction: never).
- **Robbing stops under fire:** `CrewRobbery.step` drops the job while `CrewTactics.threats(owner)` has anyone near, and goes back after.
- **Another floor:** a threat more than `CrewService.OTHER_FLOOR` (7) studs above or below sends the member to its owner's side (no path up a ladder or to a balcony); the stuck rescue does the rest.
- **The leash:** the break-off (`DROP_AT` against a threat, `DROP_NEAR` else) clears the target with the state (it used to resume the chase forever), and `rankWithThreats` refuses targets farther from the owner than the leash.
- Measured: no robbery, a provoked News Station guard: engaged in 1 s, down in 3 s; unprovoked guards left alone 10 s; robbing member to Fighting 0.4 s after the first hit; SlowFoods store police with stars cleared: both down in 10 s; a member fighting 1,750 studs from its teleported owner: beside the owner in 0.5 s. `Crew_Test` 37 (new: guard foes, threats are fair game).

## Injuries (2026-12-17)
Crew members take wounds, the limp, the aim penalty and the pain faces, but never lose a limb alive and are never disarmed (their revive would bring them back short of one). [[Injuries and Gore]] [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## Bag limit, feuds, sharper fights, bag stakes (2026-12-17 night)
[[70 Batches/2026-12-17 Robbery AI Crew Bag Limit Crew Feuds|2026-12-17 Robbery AI Crew Bag Limit Crew Feuds]]. The developer: "set a limit to duffelbag size for crew, however you can upgrade their duffelsize by gaempass", "add more ideas and sharpen the crew system. Especially what happens when a crew engages with another crew", and "continuously imrpove the AI system of the enemeis and the crew".
- **Bags:** `Config.BAG_SHARE` of the place's base bag (`BankInstance:GetBaseDuffelCap`) by rarity, `Config.bagMult` x2 with `CrewDuffelX2`; `CrewRobbery.capFor`; a member robs while below its cap (the last take may top it over). The crew sheet shows the share and the pass.
- **Feuds:** `Crew.FeudService` and `Crew.Rivals` (`FEUD_FOR` 30, `feuding`, `markFeud`, `PlotSafe`); a player may hurt another player's crew (`canDamageHumanoid`); bounties, WON / LOST, the CREW FEUD card (`CrewFightHud`), orange rival outlines (`CharacterOutlines`). A player who hurts you or a member is a `CrewTactics` threat.
- **Fights (`CrewService`):** `rankWithThreats` SPREAD 25 / FINISH 40 / DUEL 60; `spreadStep` re-spreads once a second (EnemyAI never re-picks an NPC target); `bodyguardOf` (GUARD_NEAR 22, "Covering you"); outnumbered TIGHT 30 (`CrewOutnumbered`); `fallBackStep` (30 %, 4 s, a healer patches 20 %); `standoffOf` ("Squaring off", "Rival crew!"); `EnemyAI.tightLeash`. Callouts `crewRival`, `crewFeud`, `crewFallBack`, `crewGrab`.
- **AI fixes from the agent rounds:** a guard aiming at the owner is a threat (`CrewTactics.isThreat` reads its `Foe<UserId>`); a downed threat stays one `DOWNED_GRACE` 15 s; finishers take every downed hostile and posted guards (`FINISH_CHANCE` 1); another floor: `follow` and `rescue` count the height (put beside the owner in about 3 s); a despawned target is let go; robbing and grabbing walks give up after `WALK_STUCK` 4 s.
- **Bag stakes:** `CrewRobbery` grab step, `DuffelDrop.live` / `TakeSome`, `GRAB_RANGE` 45.
- Tests: `Crew_Test` 37 (feuds, bodyguard, spread / finish / duel ranks, other-floor rescue, guard foe threats, downed grace), `CrewRobbery_Test` 5 (the limit, never stuck walking), heist `DuffelDrop` 4 (TakeSome).

## 2026-12-18: own side, dialogue, no drivers
- **Shots pass your own side:** crew models carry the tag `CrewSide` (`CrewService.spawnMember`; Don Corleone's offer while it lasts). `Blaster.Utility.castRays` leaves out the shooter's side (a player's crew; a member's owner and crew), so the tracer, the server's hit and `EnemyAI`'s line of sight agree. A feud's rival crew still blocks and takes shots.
- **Hidden in a dialogue:** `DialogModule` hides every `CrewSide` model on your screen (LocalTransparencyModifier, plates and effects off, attribute `TalkHidden` read by `CharacterOutlines`) and restores exactly that.
- **No drivers:** Fredo (`Mumbles`) Bag man, trait `bag` 1.6 (`Config.bagShare` x the trait's bag: 40 %); CJ (`Rocket`) Street soldier (speed 1.15, accuracy 1.3, `ABILITY_OF` Blaze: smoke); Dom (`Nitro`) Bodyguard (hp 1.6, taunt, `ABILITY_OF` TankTina: covers you). Runner is THIEF; Bodyguard TANK and strong; Street soldier FIGHTER; the DRIVER kind is gone, as is the police-car shake-off. [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## Passive mode, calm walks, car doors (2026-12-19)
- **Passive** (`CrewService`, picker "Mirror you + any threat"): no fight, target, standoff or threat to the side and the owner holding no weapon (a Tool with the Blaster damage attribute: `CrewService._ownerArmed`): the weapon stays away walking too (`relax` and the tick's own `setHolstered`); robbing, finishing and falling back are never passive.
- **Calm walks:** `Crew.Config.CALM_WALK` (45, `Blender/_skill/CrimeLife/Civilians/crew_walk_clips.py`: 15 styles, each member's own changes, a fixed spread), set as `AnimWalkCalm` at spawn; EnemyAI walks it while holstered, up to 23.2 studs/s, so it shows at the owner's pace.
- **Doors:** a member sitting in a front seat swings that door open and pulls it shut (DoorShut); getting out, the door opens and shuts behind. [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

## Through the doors, taking turns (2026-12-22)
- Members get in and out with the player's clips (CarEnter, CarLeave, DoorClose) through `SeatHop.wayIn`'s door; a back seat of a two-door body through the front door on its side. `freeSeat` ranks: own free door 0, a back seat through a free front door 1, no door 2, +3 when the door is busy (`doorBusy`: another member at it, the `Door<side>` open, or a seat sharing the door being hopped into). A member waits 2.5 studs back from a busy door (up to `DOOR_WAIT` 3 s more). A member that the Seat auto-sat at the end of its carry counts as seated (`board` accepts its own occupancy; `follow` adopts a member found in a seat of the boss's car). [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]]

## Order labels (2026-12-22)
- `CrewStrip` ATTACK / REGROUP / HOLD: text 13, `KitPad` 16/12 on PC, 8/8 on touch. `liftText` owns the label padding: change it there. [[70 Batches/2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices|2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices]]

## Shooting from the car (2026-12-22)
- `CrewService.rideFight`: a member with a gun and a window leans out at the nearest of `CrewTactics.threats` in its arc, in sight and within 130 studs; bursts of 3 to 5; in to reload, and 1.5 s after the last target. HOLD, melee members and seats with no window stay in.
- Out of a car, whoever you hit becomes a threat (`CrewTactics`, Tagged). `member.passive` is only kept on foot: do not read it for riders. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## Shared door code (2026-12-23)
Getting in and out of cars lives in `Vehicles.SeatHop` (`npcEnter`, `npcOut`), shared with the police. [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]

## 3D clothes, hint names, the thirty (2026-12-24)
All 75 members wear 3D clothes in the game, under names that hint at their character. [[70 Batches/2026-12-24 Newcomer Animation Sets And Crew Skill|2026-12-24 Newcomer Animation Sets And Crew Skill]]
- **To add a member, or redo one:** the skill `crimelife-add-crew-member`. It lists every table, script and check in order.
- **Look.** `ServerScriptService.Crew.Looks` (generated by `Art/Crew/kit/game.py` from `specs.py`, never by hand): head, hair, hat, face, neck, skin, size, the body colours that show under the cloth, `tint` (hair and beard in one colour) and `fit` (a piece resized and moved). `CrewConfig.LOOKS` is gone.
- **Clothes.** `ServerStorage.CrewClothes.<Key>`: one skinned mesh as an accessory, attribute `Rise`. Made by `Art/Crew/kit/clothes.py` from `Art/Crew/ids.json`. `CrewService.dress` puts it on (`wear`), then `tint` and `refit`. No classic shirt or trousers.
- **Only the head comes off** a dressed member (`Injuries.sever`), and `RiderFit` leaves `Clothes3D` alone: [[Physics and Character Traps]].
- **Loading.** A member first seen is bare for about 0.5 s, then grey for 1 to 4 s until its picture is there. `Gacha.CrateStage` therefore builds the recruit at the start of the roll, behind the camera; do the same for any other big entrance.
- **An ability faces its foe:** `ai:_faceTowards(foe.rootPart.Position)` before `play(...)`.
- **Faces** may repeat among the crew; none is a civilian's or an NPC's (`Crew_Test`).
- **Names.** The real counterpart is only in `specs.py` (`of=`) and code comments. Keys never change: they are in saves.
- **Moves of the thirty.** Own idle, combat walk, run and passive walk, all made in Blender (`Civilians/crew_motion.py`, `crew_walk_clips.py`); ids written into `Config.MOTION` and `CALM_WALK` by `Art/Crew/kit/motion_ids.py`. Own holds and shots per weapon group (`Weapons/crew_holds.py`).
- **The six new Legendaries' signatures** (`CrewAbilities`):

| Member | Weapon | Ability |
|---|---|---|
| The Fiancee (`Katana`) | Machete | Whirlwind: three cuts all round, the last throws them back |
| Mister Anders (`Chosen`) | MP5 | Bullet stop: 4 s no shot hurts him, twelve rounds hang before his palm, then fly at up to six |
| The Fifth (`Fifth`) | Knife | Knife storm: a blade at up to five within 40 studs |
| The Host (`Host`) | S&W 29 | Red light: every hostile within 35 studs freezes mid-step for 4 s |
| Big Pain (`Venom`) | Fists | Body throw: one hostile overhead, then into the nearest other; those near fall too |
| Lucy Bonnie (`Bonnie`) | SIG M17 | Hands up: hostiles ahead within 28 studs hold their hands up for 4 s |

- Earlier batches: [[70 Batches/2026-12-23 Crew Sharp Clothes Names And 30 Newcomers|2026-12-23 Crew Sharp Clothes Names And 30 Newcomers]], [[70 Batches/2026-12-23 Crew 3D Clothes All 45|2026-12-23 Crew 3D Clothes All 45]], [[70 Batches/2026-12-23 Crew 3D Clothing Test Thomas Shelby|2026-12-23 Crew 3D Clothing Test Thomas Shelby]]. Skill for outfits: `roblox-character-looks`.
